# Testing on CI

## The problem

A green job proves a script finished, not that an image works. Everything here has
to be photographed.

## How the harness works

`ci/boot-iso.py` boots the ISO under QEMU (`GBRY_CI_FIRMWARE=bios|uefi`), takes a
frame every 2.5 seconds with the second since power-on, and stops when the guest
powers off, when a desktop has been on screen for three frames after 300 seconds,
or at `BOOT_WAIT_SECONDS` (default 1200).

Two things it does that are easy to miss:

- **It presses Enter** through QMP (`send-key`) because the live image waits at its
  own boot menu. Without it every run photographs a menu.
- **It names frames from the guest's own announcements.** The image runs
  `/usr/local/bin/gbry-tour`, which writes `GBRY-TOUR <uptime seconds> <screen>` to
  `/dev/console`; the harness matches each announcement to the first frame at or
  after that second and copies it to `frames-*/tour/<screen>.png`, with an index in
  `tour-frames.txt`. The guest's `/proc/uptime` and the harness's elapsed seconds
  are the same clock, which is why the mapping works.

The image also reports its own failures: `gbry-diag.service` writes a `GBRY-DIAG`
block (failed units, lightdm log, session log, xsessions, autologin config) to the
serial console 90 seconds after boot. The kernel console is on the serial port
(`console=ttyS0,115200`).

## The mistake we keep making

Reading `status: completed` as success, or downloading frames without opening them.
A single-colour frame, a 720x400 text frame, or a frame of a boot menu is not a
desktop, whatever the job says.

## How to verify

`frames-*/boot-frames.txt` for the timing, `serial.log` for `GBRY-TOUR` and
`GBRY-DIAG`, `tour-frames.txt` for the named screens, and then open the pictures.
