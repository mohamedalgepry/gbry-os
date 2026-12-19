---
name: linux-boot
description: Diagnose and fix Linux boot failures, from firmware through GRUB, the initramfs and systemd, including black screens and busybox shells.
---

# Linux boot

## How it works

Firmware (BIOS/legacy or UEFI) loads a bootloader. GRUB (or syslinux/EFI stub)
loads a kernel and an initramfs. The initramfs finds and mounts the real root, then
execs `switch_root` into the real system, where systemd starts units and reaches a
target. A failure at any step looks like "it did not boot", so the first job is
always to find out which step failed.

- **BIOS/legacy**: the firmware reads the first sector (MBR) or the El Torito image
  of the ISO, and hands off with no filesystem driver of its own.
- **UEFI**: the firmware reads a FAT EFI System Partition and runs an EFI binary
  (`grubx64.efi`, `BOOTX64.EFI`). Different code path, different failures.
- **initramfs**: a small root with the drivers needed to reach the real root. If it
  cannot find the medium or the root filesystem, it drops to a shell
  (`busybox`, `(initramfs)`) and waits. That shell is the single most useful
  diagnostic you will get, and it usually has no network and no logs.
- **systemd**: if the kernel gets to userspace, `systemd --failed`,
  `journalctl -b -p err` and `systemctl status <unit>` answer almost everything.

## Diagnosing

1. Get a message. A screen with no text tells you nothing: add
   `console=ttyS0,115200` (and drop `quiet`) so the kernel and systemd talk to the
   serial port, which you can capture.
2. Read the last thing printed. In an initramfs shell, `cat /proc/cmdline`,
   `ls /dev`, `blkid` and `dmesg | tail` say whether the medium was seen.
3. Distinguish "medium not found" (driver or device naming) from "root not mounted"
   (filesystem, overlay, live-boot) from "userspace failed" (a unit or a session).
4. A black screen with a desktop's panel visible is a session problem, not a boot
   problem: the display manager started and the session died or never drew.

## How to triage, in order

1. **State the environment**: distribution and release, firmware, whether it is an
   installed system or a live image, and what changed last.
2. **Gather state before changing anything**: `systemctl --failed`,
   `journalctl -b -p err`, `dmesg | tail`, `cat /proc/cmdline`, `lsblk`,
   `apt-cache policy <pkg>` when a package is involved.
3. **One layer at a time**: firmware, bootloader, kernel/initramfs, root mount,
   systemd, session. Change one, verify, then move on.
4. **Every change gets a verification command and a rollback.** If you cannot say
   how to undo it, do not do it on a machine you cannot rebuild.
5. **Report the evidence, not the theory**: the command, its output, and the frame
   or log line that proves the result.

Distilled from `debian-linux-triage` in `github/awesome-copilot`, see
`skills/SOURCES.md`.

## In our project

- The harness captures `frames-*/serial.log`; the kernel console is on it because
  `--bootappend-live` carries `console=ttyS0,115200`.
- `gbry-diag.service` writes a `GBRY-DIAG` block (failed units, lightdm log, session
  log, xsessions, autologin config) to the serial console 90 seconds after boot.
- Known failure: **BIOS lands in a busybox initramfs shell** while UEFI reaches the
  login screen from the same ISO. That points at the legacy path or the initramfs,
  not at the image contents.
- A **black login screen with only the GXDE bar** means lightdm started and its
  greeter or the autologin session failed; read the `GBRY-DIAG` block before
  guessing.
