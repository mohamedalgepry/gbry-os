---
name: vm-testing
description: Test a bootable image in QEMU, drive it with QMP keystrokes, capture screenshots and read its logs.
---

# Testing in a VM

## How it works

- QEMU boots the image: `-cdrom image.iso -boot d` with `-m` memory and
  `-display none` when you only need frames.
- Firmware: default is BIOS; UEFI needs OVMF (`-drive if=pflash,format=raw,
  readonly=on,file=OVMF_CODE.fd` plus a writable `OVMF_VARS.fd` copy).
- QMP is a JSON control socket (`-qmp unix:/path,server=on,wait=off`). Useful
  commands: `screendump` (PNG of the screen), `send-key` (keystrokes),
  `quit`.
- A live image usually stops at its own boot menu and waits for a key. Nothing
  presses it unless you do.
- Serial output: add `console=ttyS0,115200` to the kernel command line and QEMU
  writes it to a file; that is where a silent failure becomes readable.

## Diagnosing

Frames tell you *what* is on screen; the serial log tells you *why*. Take both.
A frame's colour count and resolution are a cheap filter: a single-colour frame or
640x480 text is not a desktop.

## In our project

- `ci/boot-iso.py` does all of this: boots, takes a frame every 2.5 seconds with the
  second since power-on, presses Enter through QMP (`send-key`), and stops on guest
  poweroff, on three desktop-looking frames after 300 seconds, or at
  `BOOT_WAIT_SECONDS` (default 1200).
- The image's `gbry-tour` writes `GBRY-TOUR <uptime> <screen>` to the serial console;
  the harness matches each to the first frame at or after that second and saves it
  as `frames-*/tour/<screen>.png`, indexed in `tour-frames.txt`.
- `gbry-diag.service` writes a `GBRY-DIAG` block to the serial console 90 seconds
  after boot: failed units, lightdm log, session log, xsessions, autologin config.
- A green job is not a boot. Open the frames. Check the step's `conclusion`, not its
  `status`.
