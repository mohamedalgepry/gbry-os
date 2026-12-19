# Gbry OS: Debian with the Deepin desktop

A Debian 13 (`trixie`) live image with the Deepin desktop environment, built here
and proved by booting it: the CI builds the ISO, boots it in a virtual machine
under BIOS and UEFI, and keeps the frames.

## Status

Early. The first milestone is an ISO that boots to a working desktop, with no
customisation at all. Branding, the installer, the welcome window, icons and
fingerprint support come after that.

The desktop does not come from Debian: trixie ships the Deepin applications but
not the desktop itself (no `dde-daemon`, `startdde`, `dde-dock`, `dde-launcher`,
`dde-desktop`, `dde-control-center`, no `dde` metapackage). The desktop packages
come from the GXDE archive for Debian 13, `https://repo.gxde.top/gxde-os/lizhi`,
which is a third-party repository and a continuation of the Deepin desktop.

The archive's signing key (fingerprint `BCC6 D7F0 7130 C0FA 3266 9066 FD6E EA1F 20CD
4B27`, uid `gfdgd_xi <3025613752@qq.com>`) is built into the image from Ubuntu's
keyserver, and the build refuses to run if the fingerprint does not match. The key
is not published by GXDE itself - their own instructions add the archive with
`trusted=true` and no key - so it is cross-checked against the email that signs
GXDE's git commits.

## Build

    bash ci/build-iso.sh dist build

That runs Debian's `live-build` inside a `debian:trixie` container and writes an
ISO into `dist/`. It needs Docker and a good network connection: most of the time
is spent downloading packages. Prefer running it on GitHub Actions (the
`Build and boot the image` workflow) rather than on a laptop.

## Boot it

    GBRY_CI_FIRMWARE=bios python3 ci/boot-iso.py dist/*.iso frames-bios

Frames land in `frames-bios/`, one every couple of seconds, each stamped with the
second since power-on; `boot-frames.txt` is the index and `serial.log` is the
guest's console.

## Working on it with an AI assistant

See `AGENTS.md`. The short version: branches and pull requests, never `main`,
never delete, and do the heavy work on CI.
