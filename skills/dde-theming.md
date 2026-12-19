# DDE theming and branding

## The problem

The image carries GXDE's own branding: its greeter, its wallpaper, its icon theme.
Gbry's assets exist in `branding/` and nothing installs them.

## Where things live

- Icons: `/usr/share/icons/hicolor/<size>/apps/` for the app icon, and the icon
  theme directories under `/usr/share/icons/` for a theme.
- Wallpapers: `/usr/share/wallpapers/` (GXDE keeps its own set under
  `deepin/`).
- The greeter: lightdm with `lightdm-deepin-greeter`; its background comes from the
  greeter's own config, and its logo from the greeter theme.
- DDE's settings are stored per user in `~/.config/` and system-wide in
  `/usr/share/dde-daemon/` and `/etc/xdg/`; the panel and dock read from
  `dde-dock`/`gxde-dock` config.

## The right fix

Install files by path in a chroot hook, then set the defaults so a fresh live user
gets them: the live session runs as `user` with `/etc/skel` as its starting home, so
both the system paths and `/etc/skel/.config/...` matter. Never patch binaries, and
never edit a package's files in place; add a config that overrides it.

## The mistake we keep making

Copying an asset into `/usr/share/...` and calling the job done. Nothing reads it
until the setting that points at it is also set, for the user who will log in.

## How to verify

A frame of the greeter with Gbry's background, and a frame of the desktop with the
panel, the wallpaper and a menu open. Plus the build log lines naming each installed
path.
