---
name: calamares
description: Configure the Calamares installer, its module order, branding and the configs it refuses to run without.
---

# Calamares

## How it works

Calamares is a Qt installer driven by `settings.conf`, which lists **modules** in
**steps** and **sequence**. Each module has a YAML config in
`/etc/calamares/modules/`. Modules run in sequence order, and several have
requirements that are not optional:

- `mount`: needs `mount.conf`; without it `/proc`, `/sys` and `/dev` are not
  mounted for the install and `grub-install` fails at the end.
- `displaymanager`: needs a list of session names that exist in
  `/usr/share/xsessions/`.
- `packages`: needs a package list that exists, or it fails with "Bad backend".
- `bootloader`: needs to know the device and whether to use EFI.
- `unpackfs`: needs the squashfs path.
- `shellprocess`: substitutes `${variables}` in command text and refuses unknown
  ones; anything with loops or `awk` fields belongs in a script invoked by path.

Branding lives in `/etc/calamares/branding/<name>/branding.desc`: product name,
version, colors, `background.png`, `logo.png`, welcome text, and the window size.

## Diagnosing

`calamares -d` in a live session prints the module sequence and the failure. A
module that fails at start says "Bad backend" or names the missing key.

## In our project

- Not enabled yet, and it must be configured before it is: `mount.conf`, a display
  manager list naming `deepin` (the session `startgxde` installs), and a packages
  module pointing at a real list.
- Branding assets are ready in `branding/backgrounds/installer-*.png` and
  `branding/wordmark/`; the lockup sits low and to the right because Calamares draws
  its own panel down the left.
- Evidence that it works: frames of the installer's first page and a later page,
  showing Gbry branding, plus a full install that boots.
