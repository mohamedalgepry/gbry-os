# Moalgebry OS on Debian, with the Deepin desktop

A Debian 13 (trixie) live image with the Deepin desktop environment, built so the
first thing it does is prove itself: the CI builds the ISO, boots it in a virtual
machine and keeps the frames.

## What is in here

- `ci/build-iso.sh` builds the ISO with Debian's own live-build, inside a
  `debian:trixie` container so the build tools match the distribution being built.
- `ci/boot-iso.py` boots the ISO under QEMU and photographs the boot, so "it works"
  is a picture and a serial log, not a claim.
- `.github/workflows/build-iso.yml` runs both on every push and keeps the frames.

## Where the desktop comes from

Debian 13 ships the Deepin applications but not the desktop itself: there is no
`dde-daemon`, `startdde`, `dde-dock`, `dde-launcher`, `dde-desktop` or
`dde-control-center` anywhere in trixie or sid, and no `dde` metapackage. The
desktop components come from the GXDE archive for Debian 13 (`lizhi`), which is a
third-party repository and a continuation of the Deepin desktop rather than the
Deepin project's own build. That is a deliberate, visible choice, recorded here so
nobody has to rediscover it.
