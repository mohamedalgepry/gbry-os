# Calamares

## The problem

Calamares 3.3 does not guess. It fails with "Bad backend" when a module is enabled
without its config, with an empty display manager list when nothing names a
session, and it leaves `/proc`, `/sys` and `/dev` unmounted when `mount.conf` is
missing, so `grub-install` dies at the end of an install that looked fine.

## The right fix

- Enable only modules whose config exists under `/etc/calamares/modules/`.
- `mount.conf` present and enabled; `unpackfs`, `partition`, `bootloader` and
  `packages` each need their own config.
- The display manager list must name a session that exists: read
  `/usr/share/xsessions/*.desktop` in the image and use that basename. In this image
  it is `deepin`.
- Branding goes in `/etc/calamares/branding/<name>/branding.desc` with our own
  `background.png` (from `branding/backgrounds/installer-*.png`), the lockup, and
  the product name Gbry.
- Calamares substitutes variables in `shellprocess` command text and refuses
  unknown ones; anything with loops or awk fields belongs in a script run by path.

## The mistake we keep making

Enabling the whole module list because it looks complete, then discovering at
install time that one config was missing. Enable the minimum, boot the installer,
then add modules one at a time.

## How to verify

Boot the live image, start the installer, and photograph it: the first page and one
later page, with Gbry's branding visible. A config file existing is not evidence
that the installer runs.
