# Branding assets

What is here, and what is not.

## What is here

- `emblem.svg` — the only vector mark that exists. It is the emblem made for the
  earlier Ubuntu attempt of this project, kept unchanged.
- `png/emblem-{16,24,32,48,64,128,256,512}.png` — raster exports of that SVG on a
  transparent background, generated from the SVG (not redrawn), for icon themes,
  the greeter and the installer.

The mark is drawn in one colour, `#12d8ee` (cyan), on transparent, so it reads on
both light and dark backgrounds. There is no separate light or dark version
because none is needed yet.

## What is not here

- **No Gbry wordmark.** The name was chosen on 19 December 2026, after this mark
  was drawn, and no lettering has been made for it.
- **No Gbry app icon.** An application icon is the emblem in a rounded square with
  a background, which does not exist yet.
- **No installer artwork**, no greeter background of our own, no boot splash
  artwork.
- **The emblem's letterforms are from the old name.** They read as an angular "M"
  and "A". They were not drawn for "Gbry", and nobody has decided yet whether this
  mark stays with the new name or is replaced.

## Using these files

Nothing in the image uses them yet. When branding starts, these are the sources to
build from: `emblem.svg` for anything vector, the PNG set for icon directories
(`/usr/share/icons/hicolor/<size>/apps/`), the greeter, and Calamares branding.

Do not stretch, recolour or add effects to the mark without the owner's decision.
