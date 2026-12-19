---
name: dde-theming
description: Apply branding to the Deepin desktop (DDE): icons, wallpapers, greeter, panel and theme settings, and make them the defaults for a new user.
---

# DDE theming

## How it works

- Icons: `hicolor` theme under `/usr/share/icons/hicolor/<size>/apps/`, or a full
  theme directory under `/usr/share/icons/<theme>/`.
- Wallpapers: `/usr/share/wallpapers/`, with the session reading the user's choice
  from its own config.
- The greeter is lightdm plus a greeter theme; its background and logo come from the
  greeter's own files, not from the desktop's settings.
- DDE stores settings per user (`~/.config/`) and system-wide
  (`/usr/share/dde-daemon/`, `/etc/xdg/`). A live image's new user starts from
  `/etc/skel`, so defaults for a fresh session belong in both places.
- The panel and dock are separate components (`dde-dock`/`gxde-dock`) with their own
  config files.

## Diagnosing

Change one thing, log out and back in, and photograph the result. A file installed
but not referenced by any setting changes nothing.

## In our project

- Assets: `branding/app-icon/` (SVG and 16-1024 PNGs), `branding/backgrounds/`
  (greeter and installer, 1920x1080 and 2560x1440), `branding/wordmark/` (lockup in
  colour and mono). The mark itself is untouchable.
- Nothing is installed into the image yet: the greeter still shows GXDE branding and
  the desktop is stock. Installing them is the current step, and it needs both the
  files and the settings that point at them.
- Never patch a binary or edit a package's files in place; add an override config.
- Evidence: a frame of the greeter with Gbry's background, and a frame of the
  desktop with panel, wallpaper and a menu open.
