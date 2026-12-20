---
name: dde-theming
description: Configure the Deepin/GXDE desktop (dde-dock / gxde-dock panel, its settings, icon theme, Start icon) on the Gbry image or any DDE-based system. Use when a request touches the bottom bar, its modes, position, size, transparency, the Start button, the launcher, or DDE default settings.
---

# DDE theming: the panel and its settings

Everything here was read from the packages and sources that the GXDE archive ships
for Debian 13, not from memory. The dock is a fork: upstream Deepin's `dde-dock`
is `gxde-dock` here, the launcher is `gxde-launcher`, and the settings daemon is
`gxde-dock-daemon` inside `gxde-daemon`.

## What ships, and where it comes from

- Archive: `https://repo.gxde.top/gxde-os/lizhi` (flat repo, no `Contents` file).
  Find a package with `grep -A20 '^Package: <name>$' Packages`.
- `gxde-dock` 6.0.24 is the only version in the archive. Source:
  `github.com/GXDE-OS/gxde-dock`, tags `6.0.24` (what ships) and `6.0.51`
  (upstream, much newer, not in the archive).
- The dock package ships **no themes, no QSS files, no icons**: the panel's
  appearance is drawn in code and the only stylesheet is compiled in
  (`frame/qss/frame.qrc` -> `:/qss/frame.qss`, four rules that set padding per
  edge). No version loads an external theme file, 6.0.24 or 6.0.51.

## Settings: schema, keys, defaults

Schema `com.deepin.dde.dock`, path `/com/deepin/dde/dock/`, shipped by
`gxde-desktop-schemas` (`/usr/share/glib-2.0/schemas/com.deepin.dde.dock.gschema.xml`):

| key | type | default | values |
| --- | --- | --- | --- |
| `display-mode` | enum | `fashion` | `fashion`, `efficient`, `classic` |
| `position` | enum | `bottom` | `top`, `right`, `bottom`, `left` |
| `icon-size` | uint | `36` | menu offers 48 / 36 / 30 |
| `hide-mode` | enum | `keep-showing` | `keep-showing`, `keep-hidden`, `smart-hide` |
| `docked-apps` | string list | `[]` | pinned app ids |
| `window-split` | bool | `true` | |
| `show-timeout` / `hide-timeout` | uint | `100` / `0` | ms |
| `plugin-settings` | string | `{}` | JSON |

Not in this schema but needed for the whole picture:

- `com.deepin.dde.appearance` `opacity` (double, default 0.4, 0.0-1.0): global DDE
  transparency; the dock reads it, so it moves the dock, launcher and panels together.
- `com.deepin.dde.appearance` `icon-theme` and
  `com.deepin.wrap.gnome.desktop.interface` `icon-theme`: default `deepin`. This is
  what the dock's Start icon is looked up in.

The dock writes these itself through `QGSettings`; `gxde-dock-daemon`
(`top.gxde.daemon.dock`) owns the entry list, the hide state and the window list
over DBus.

## The three shapes, and the geometry behind them

`frame/util/docksettings.cpp` `calculateWindowConfig()` and `windowRect()`:

- `efficient` / `classic`: panel width = full screen width, items from the left,
  item height = icon x 1.2, item width = height x 1.4. Classic is deprecated but
  has the same geometry.
- `fashion`: panel width = item count x item width (capped at screen width minus
  2 x 30), centred on the screen by `offsetX = (screenWidth - dockWidth) / 2`,
  item height = icon x 1.5, item width = height x 1.1, tray inside the same bar.

Item order is fixed in `frame/controller/dockitemcontroller.cpp`: launcher, then
app entries, then a `StretchItem` (expanding), then the tray container, then
plugins (clock etc.), then the show-desktop item. That order is why efficient mode
puts Start and the apps at the left and the tray at the right.

## The dock's own menu

`docksettings.cpp` builds it: **Mode** (Fashion / Efficient), **Location** (Top /
Bottom / Left / Right), **Size** (Large 48 / Medium 36 / Small 30), **Status**
(Keep Shown / Keep Hidden / Smart Hide), **Plugins**. The Mode submenu is disabled
while `~/.config/GXDE/gxde-dock/mac-mode` exists.

## The Start icon

There is no setting for it. `frame/item/launcheritem.cpp` asks the icon theme for
the icon named **`deepin-launcher`** on every repaint, at about
`icon-size x 0.7` and `x 0.9` (efficient) or `x 0.6` / `x 0.8` (fashion). So the
Start icon is an icon-theme file, and shipping our own means:

```
/usr/share/icons/<our theme>/apps/scalable/deepin-launcher.svg
```

Do **not** overwrite the copy in the `deepin` theme or in hicolor: those are
dpkg-owned (`deepin-icon-theme`, `gxde-launcher`). Ship a theme that inherits
`deepin,hicolor` and carries only this icon, then point
`com.deepin.dde.appearance icon-theme` at it. That is additive and reversible.

At dock sizes (22-32 px for icon-size 36) the emblem's hairlines vanish: stroke
the emblem's own path (`stroke-width` 20-32 in the 696 unit box) or use the app
icon construction (mark on its rounded tile) with that stroke. Same geometry, only
the line fattened.

## The Start menu is a different program

`gxde-launcher` is a separate fullscreen app whose stylesheet is compiled into the
binary (`:/skin/qss/fullscreenframe.qss`, `miniframe.qss`). No external theme, no
layout key. Restyling it means patching and rebuilding `gxde-launcher`; a
Windows-11-style popup menu does not exist anywhere in GXDE and would be a new
component.

## The panel's own look

`frame/panel/mainpanel.cpp`: a `DBlurEffectWidget` with blur plus the appearance
opacity. Corner radius is hardcoded: 0 on X11, 5 on Wayland
(`setBlurRectXRadius`). A branded bar (colour, radius, a hairline) is a patch to
gxde-dock, not a theme.

## Build-time defaults (the way the owner wants it)

Values are set during the image build, never by a first-boot script:

1. `/usr/share/glib-2.0/schemas/99_gbry.gschema.override` with the
   `[com.deepin.dde.dock]` and `[com.deepin.dde.appearance]` blocks. It sorts after
   GXDE's own `90_deepin-default-gsettings.gschema.override` (which pins
   `docked-apps` and `hide-mode`), and a higher number wins.
2. `glib-compile-schemas /usr/share/glib-2.0/schemas` in a live-build hook.
3. `gtk-update-icon-cache -f -t <theme dir>` for the icon theme.

A fresh user has no dconf value, so the compiled default is what the session
reads. Verify, do not assume:

```
GSETTINGS_SCHEMA_DIR=<dir with the schemas> gsettings get com.deepin.dde.dock display-mode
```

Compiling the real schema package with the override dropped in and reading the
keys back is the only proof that a default landed.

## Centring the icon group (Windows 11) on 6.0.24

6.0.24 cannot centre the group inside a full-width bar: `fashion` centres the whole
(short) bar, `efficient` left-aligns. Upstream 6.0.51 has a fourth mode, `V23`,
with an "Align Center" action (`updateV23Alignment()` in
`frame/panel/mainpanel.cpp`), but that mode is threaded through 91 source files
and a 62,616-line diff, so it is a merge, not a backport.

The small way: give the panel's item layout a start margin of
`(panel length - launcher and app icons) / 2`, recomputed in `adjustItemSize()`
(which already walks the item list and knows `m_destSize`). The stretch item after
the icons keeps the tray and clock at the right edge, so the icon group lands
centred on the screen. Gate it on a flag file, the way the dock already gates
`mac-mode`; ship the flag in `/etc/skel/.config/GXDE/gxde-dock/center-items` to
make it the default and let a user delete it to opt out.

## Traps

- The archive ships exactly one gxde-dock version; anything newer means building
  and owning the package. Its plugin API (`DOCK_PLUGIN_API_VERSION`) is `1.2.1` in
  both 6.0.24 and 6.0.51, so archive plugins keep loading across that jump.
- `hide-mode` has an `auto-hide` value in the C++ enum but not in the schema enum,
  so it cannot be stored; the menu offers keep-shown / keep-hidden / smart-hide.
- Per-monitor docks do not exist: the dock is always on the primary screen.
- The dock is a Qt app; a missing `deepin` icon theme makes every icon blank, and
  `QIcon` only falls back through the theme's `Inherits` chain.
- `docked-apps` from GXDE's override lists apps the image may not ship
  (spark-store, gxde-music...). Write our own list once the app set is fixed.
