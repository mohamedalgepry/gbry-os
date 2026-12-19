---
name: apt-repositories
description: Configure third-party apt archives safely, with signing keys, pinning, priorities and epochs, and tell which archive a package really came from.
---

# apt repositories, keys and pinning

## How it works

- A source line is `deb [options] URL suite component`. Options such as
  `signed-by=/path/key.gpg` or `trusted=yes` change how apt verifies it.
- `trusted=yes` means "do not check the signature". It is not verification, it is
  the absence of it.
- A key in `/etc/apt/trusted.gpg.d/*.gpg` (dearmored) or named by `signed-by` is
  what apt checks the `InRelease` signature against. Without the key apt falls back
  to the unsigned `Packages` file and then reports every package as "unable to
  locate".
- Pinning (`/etc/apt/preferences.d/*.pref`) sets priorities. Debian's default is
  500; higher wins. `Pin: origin "host"` matches a host, `Pin: release ...` matches
  archive metadata.
- Versions compare by `epoch:upstream-revision`. An epoch beats everything:
  `3:2.12-1deepin20` is newer than `2.12-9+deb13u4` whatever follows.

## Diagnosing

`apt-cache policy <pkg>` prints installed, candidate and every source with its
priority. `apt-get install -s <pkg>` shows what would happen. In a build log, print
`apt-cache policy` for the packages you care about so the answer is recorded.

## In our project

- GXDE archive: `deb [signed-by=/etc/apt/trusted.gpg.d/gxde.gpg] https://repo.gxde.top/gxde-os/lizhi ./`.
- Key: fingerprint `BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27`, uid
  `gfdgd_xi <3025613752@qq.com>`, fetched from Ubuntu's keyserver (not from the
  archive it signs) and checked before use. GXDE publishes no key of its own.
- Pin: catch-all 100 for the archive, 990 for `dde-* dtk* libdtk* libdde* deepin-*
  gxde-* startdde startgxde`.
- The archive overlaps Debian on 183 names, 178 at different versions, including
  `grub-common`/`grub-efi-amd64` (`3:2.12-1deepin20`), `calamares` and `ffmpeg`.
- Verification is in the log: the `0005-report-pinning` hook prints
  `grub-common -> ... (candidate ...)` for each package that matters. Debian
  versions there, and GXDE for the desktop families, or the pin is broken.
- The archive's TLS certificate does not verify inside the build chroot, so
  transport verification is disabled for that host only; integrity rests on the
  signature.
