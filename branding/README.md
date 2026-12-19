# Branding assets

The owner's decision (19 December 2026): **the emblem stays exactly as it is**,
because it is his own mark. It is never redrawn, restyled, recoloured or replaced.
Where the name is needed next to it, the wordmark is the text "Gbry" beside the
mark, never inside it and never instead of it.

## The mark

- `emblem.svg` — the source, unchanged.
- `png/emblem-{16,24,32,48,64,128,256,512}.png` — raster exports of that SVG on a
  transparent background, generated from the SVG.

## The app icon

- `app-icon/gbry-app-icon.svg` — the emblem placed on a rounded square, with a
  soft cyan glow. The emblem inside it is the content of `emblem.svg`, scaled and
  translated; it is not traced or redrawn.
- `app-icon/png/gbry-app-icon-{16,24,32,48,64,128,256,512,1024}.png` — the same
  icon rendered at the sizes an icon theme needs
  (`/usr/share/icons/hicolor/<size>/apps/`).

## Backgrounds

- `backgrounds/greeter-1920x1080.png`, `greeter-2560x1440.png` — the lockup
  (mark plus wordmark) on a dark gradient, a little above centre so a greeter
  panel has room.
- `backgrounds/installer-1920x1080.png`, `installer-2560x1440.png` — the same
  language with the lockup low and to the right, because Calamares draws its own
  panel down the left side.

## Wordmark

- `wordmark/gbry-wordmark-light.png` — "Gbry" in Noto Sans Bold, light, on
  transparent, for dark backgrounds.
- `wordmark/gbry-wordmark-dark.png` — the same in dark, for light backgrounds.
- `wordmark/gbry-wordmark.svg` — the same as text; it depends on the font being
  installed, so the PNGs are the authoritative rendering.

## What is still missing

- A boot splash (Plymouth) built from these.
- Any of this being **applied** to the image: nothing in `ci/build-iso.sh` copies
  these files into the ISO yet. Branding the greeter, the desktop and Calamares is
  the step after the desktop boots reliably.

Do not stretch, recolour, add effects to, or re-letter the mark. Compose around it.
