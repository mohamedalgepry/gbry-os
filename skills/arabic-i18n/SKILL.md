---
name: arabic-i18n
description: Make an interface work in Arabic: locale generation, fonts, right-to-left layout, translations and how to verify them.
---

# Arabic and right to left

## How it works

- A locale must be generated (`/etc/locale.gen`, then `locale-gen`) before a program
  can use it; `LANG=ar_EG.UTF-8` alone does nothing if the locale is missing.
- Arabic needs a font with real coverage and correct shaping: Noto Naskh Arabic,
  Noto Sans Arabic, or Kacst. A font without Arabic coverage renders boxes.
- RTL is a layout direction, not a translation: `Qt`/`GTK` mirror layouts when the
  locale is RTL, but images, numbers, paths and code must stay LTR inside the
  mirrored layout.
- Desktop translations come from the desktop's own `.mo` files; text we ship
  ourselves needs our own translation files.

## Diagnosing

A screenshot is the only proof. Missing glyphs, disconnected letters or an
unmirrored panel are all visible and none of them appear in a log.

## In our project

- The image generates `ar_EG.UTF-8` in the tour hook and runs one application under
  `LANG=ar_EG.UTF-8` to show translation coverage.
- Arabic is not the default language yet, and nothing we ship ourselves (welcome
  window, installer strings) is translated yet.
- Verify with two frames: an Arabic interface right to left with no broken shaping,
  and one screen we ship ourselves in Arabic.
