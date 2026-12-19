---
name: debian-packaging
description: Build a clean Debian package with debhelper, including control fields, dependencies and reproducible installs.
---

# Debian packaging

## How it works

- `debian/control` holds the source stanza (`Source`, `Build-Depends`) and binary
  stanzas (`Package`, `Architecture`, `Depends`, `Description`).
- `debian/rules` is a makefile; with `debhelper` it is usually just
  `%: dh $@`.
- `debian/changelog` carries the version and distribution; `debian/install` lists
  files to ship.
- `dpkg-buildpackage -us -uc -b` builds a binary package; `sbuild` or `pbuilder`
  build in a clean chroot, which is the only way to catch a missing
  `Build-Depends`.
- Conffiles (files under `/etc`) get dpkg's conffile handling: on upgrade dpkg may
  ask a question. In an unattended build that is a hang, so pass
  `--force-confdef --force-confold`.

## Diagnosing

- `dpkg-deb -c pkg.deb` lists contents; `dpkg-deb -I pkg.deb` prints control.
- `dpkg -S /path` says which package owns a file.
- "Bad backend" and "unable to locate" in an installer usually mean a package is
  missing from the list, not that packaging is wrong.

## In our project

- We ship no packages of our own yet: Gbry is assembled from Debian plus the GXDE
  archive. When we do package something (the welcome window, a branding package),
  build it in CI, not on a laptop, and install it from a chroot hook.
- `gxde-source` ships `/etc/apt/sources.list.d/gxde.list`, the same path our build
  generates; that is a conffile collision and the reason for the `--force-confold`
  flags above.
- Never vendor a `.deb` into the repository.
