# Arabic and right to left

## The problem

An Arabic interface is not a locale file. It is translations that exist, a font that
renders them, and a layout that flips. GXDE's translations cover part of the
desktop; anything we write ourselves (the welcome window, installer strings) has to
be translated, not machine-mangled.

## The right fix

- Generate the locale in the image: `ar_EG.UTF-8 UTF-8` in `/etc/locale.gen`, then
  `locale-gen`.
- Install a font with real Arabic coverage (`fonts-noto-core`,
  `fonts-noto-naskh-arabic` or `fonts-kacst`) and make it the default where DDE
  picks its UI font.
- Set the default language for the live user in `/etc/skel` and in
  `/etc/default/locale`, and set the layout so Arabic input is available without
  hunting.
- For our own strings, provide `ar` translations alongside `en`; do not rely on the
  desktop's translations for text we ship.
- Test right-to-left layout: a mirrored panel is not automatically correct, and
  numbers and paths must stay left-to-right inside RTL text.

## The mistake we keep making

Calling it done because a locale exists, or because one application shows Arabic.
The rest of the desktop can still be English, and the shaping can still be broken.

## How to verify

A frame of an Arabic interface, right to left, with no missing glyphs and no broken
joining. Then a second frame of a screen we ship ourselves (the installer or the
welcome window) in Arabic.
