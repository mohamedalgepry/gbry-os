"""Boot the built ISO and photograph it.

The point is a picture of a working desktop, not a claim about one: frames are
taken every few seconds with their second since power-on, and the run stops when
the screen has looked like a desktop for a few frames in a row, or when the time
allowed runs out.
"""
import json
import re
import shutil
import os
import socket
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image

iso = Path(sys.argv[1]).resolve()
out = Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
qmp = out / "qmp.sock"
serial = out / "serial.log"
serial.write_text("")
log = (out / "qemu.log").open("wb")

firmware = os.environ.get("GBRY_CI_FIRMWARE", "bios").strip().lower()
common = [
    "qemu-system-x86_64", "-machine", "q35", "-accel", "tcg,thread=multi",
    "-m", "4096", "-smp", "2", "-nodefaults",
    "-display", "none", "-serial", "file:" + str(serial),
    "-device", "virtio-keyboard-pci", "-device", "virtio-tablet-pci",
    "-device", "virtio-vga,xres=1280,yres=800",
]
if firmware == "uefi":
    code = next((p for p in ("/usr/share/OVMF/OVMF_CODE_4M.fd",
                             "/usr/share/OVMF/OVMF_CODE.fd",
                             "/usr/share/ovmf/OVMF.fd") if os.path.exists(p)), None)
    if not code:
        raise SystemExit("UEFI was asked for but no OVMF firmware is installed")
    vars_template = code.replace("CODE", "VARS")
    vars_file = out / "OVMF_VARS.fd"
    if os.path.exists(vars_template):
        vars_file.write_bytes(open(vars_template, "rb").read())
    else:
        vars_file.write_bytes(b"\x00" * (4 * 1024 * 1024))
    common += ["-drive", f"if=pflash,format=raw,readonly=on,file={code}",
               "-drive", f"if=pflash,format=raw,file={vars_file}"]

cmd = common + ["-cdrom", str(iso), "-boot", "d", "-no-reboot",
                "-qmp", f"unix:{qmp},server=on,wait=off"]
process = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)

sock = None
for _ in range(120):
    try:
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        sock.connect(str(qmp))
        break
    except OSError:
        time.sleep(0.5)
if sock is None:
    raise SystemExit("the QEMU control socket never appeared")
stream = sock.makefile("rwb")


def sender(payload):
    # The guest can power itself off (the tour ends with poweroff), which closes the
    # QMP connection under us. That is a normal end of run, not a crash: report it
    # and let the caller carry on with the frames already taken.
    try:
        stream.write(json.dumps(payload).encode() + b"\n")
        stream.flush()
        while True:
            line = stream.readline()
            if not line:
                raise ConnectionError("QMP closed the connection")
            message = json.loads(line)
            if "return" in message or "error" in message:
                return message
    except (BrokenPipeError, ConnectionError, OSError) as error:
        print(f"QMP connection closed ({error}): treating this as the end of the run")
        return {"error": "connection closed"}


sender({"execute": "qmp_capabilities"})
start = time.monotonic()
limit = int(os.environ.get("BOOT_WAIT_SECONDS", "1200"))
frames = []
desktop_streak = 0
index = 0
presses = 0
last_press = None
while time.monotonic() - start < limit:
    elapsed = time.monotonic() - start
    # The live image stops at its own boot menu and waits for a key. Nothing here
    # is a human, so the menu is answered: Enter, once it has had time to appear,
    # and again a few times in case the menu is slow to draw or a first press
    # lands while the firmware is still working.
    if elapsed >= 15 and presses < 12 and (last_press is None or elapsed - last_press >= 8):
        sender({"execute": "send-key", "arguments": {"keys": [{"type": "qcode", "data": "ret"}]}})
        presses += 1
        last_press = elapsed
        print(f"pressed Enter at {elapsed:.1f}s")
    index += 1
    path = out / f"boot-{index:03d}.png"
    reply = sender({"execute": "screendump",
                    "arguments": {"filename": str(path), "format": "png"}})
    if reply.get("error") == "connection closed":
        print("the guest is gone: stopping here")
        break
    elapsed = time.monotonic() - start
    colours = 1
    size = (0, 0)
    if "error" not in reply and path.exists():
        try:
            with Image.open(path) as image:
                size = image.size
                colours = len(image.convert("RGB").getcolors(maxcolors=200000) or [])
        except Exception as error:  # a half-written file is not a frame
            print(f"frame {index}: unreadable ({error})")
    frames.append((index, round(elapsed, 1), colours, size, path.name))
    print(f"frame {index:03d} at {elapsed:.1f}s: {size} {colours} colours")
    desktop_streak = desktop_streak + 1 if colours > 200 and size[0] >= 1024 else 0
    # The desktop is not the end of the run any more: the tour walks through the
    # screens afterwards, so a run only stops early once it has had time for that,
    # and otherwise when the guest shuts itself down or the time limit is reached.
    if desktop_streak >= 3 and elapsed >= 900:
        print("a desktop has been on screen for three frames: stopping here")
        break
    if process.poll() is not None:
        print("the guest powered itself off: stopping here")
        break
    time.sleep(2.5)

with (out / "boot-frames.txt").open("w") as handle:
    handle.write("index\tseconds\tcolours\twidth\theight\tfile\n")
    for row in frames:
        handle.write(f"{row[0]:03d}\t{row[1]}\t{row[2]}\t{row[3][0]}\t{row[3][1]}\t{row[4]}\n")

# The tour inside the guest announces each screen on the serial console with the
# guest's uptime, which runs on the same clock as the frames below. Each name is
# attached to the first frame at or after its announcement, so the picture kept for
# "control center" is the picture of the control center and nothing else.
tour = []
if serial.exists():
    for line in serial.read_text(errors="replace").splitlines():
        match = re.search(r"GBRY-TOUR (\d+) (\S+)", line)
        if not match:
            continue
        seconds, name = int(match.group(1)), match.group(2)
        # The label becomes a file name inside the artifact, and the upload refuses
        # a name with a quote in it. Keep it to characters a file name can hold.
        name = re.sub(r"[^A-Za-z0-9_.-]", "_", name)[:80]
        after = [row for row in frames if row[1] >= seconds] or frames[-1:]
        row = after[0]
        tour.append((name, seconds, row[1], row[4]))
tour_dir = out / "tour"
tour_dir.mkdir(exist_ok=True)
with (out / "tour-frames.txt").open("w") as handle:
    handle.write("screen\tguest seconds\tframe seconds\tfile\n")
    for name, guest_seconds, frame_seconds, filename in tour:
        handle.write(f"{name}\t{guest_seconds}\t{frame_seconds}\t{name}.png\n")
        shutil.copyfile(out / filename, tour_dir / f"{name}.png")
if tour:
    print(f"tour screens named: {', '.join(name for name, _, _, _ in tour)}")

try:
    sender({"execute": "quit"})
except Exception:
    pass
try:
    process.wait(timeout=60)
except subprocess.TimeoutExpired:
    process.kill()
print(f"serial log: {serial}")
