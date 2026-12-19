# Branding assets

The owner's decisions: **the emblem stays exactly as it is** (19 December 2026),
because it is his own mark. It is never redrawn, restyled, recoloured or replaced.
Where the name is needed next to it, the name is set beside the mark, never inside
it and never instead of it.

On 20 December 2026 the owner picked the lockup: the emblem with "Gbry" in **Jost
Light 300**, 0.20 em letter spacing. That arrangement is the official one from
then on, and everything here is built around it.

## The mark

- `emblem.svg` — the source, unchanged.
- `png/emblem-{16,24,32,48,64,128,256,512}.png` — raster exports of that SVG on a
  transparent background, generated from the SVG.

## The app icon

- `app-icon/gbry-app-icon.svg` — the emblem placed on a rounded square, with a
  soft cyan glow. The emblem inside it is the content of `emblem.svg`, scaled and
  translated; it is not traced or redrawn.
- `app-icon/png/gbry-app-icon-{16,24,32,48,64,128,256,512,1024}.png` — the same
  icon at the sizes an icon theme needs (`/usr/share/icons/hicolor/<size>/apps/`).
  At 16, 24, 32 and 48 px the emblem's own path carries an added stroke of 32, 20,
  12 and 6 units, so its hairlines survive the small sizes. The path, the
  proportions and the tile are unchanged and 64 px and up are the plain render:
  at 16 px the mark's three nested contours otherwise merge into one dark smudge,
  which is what the first export did.

## Backgrounds

- `backgrounds/greeter-1920x1080.png`, `greeter-2560x1440.png` — the lockup on a
  dark gradient, a little above centre so a greeter panel has room.
- `backgrounds/installer-1920x1080.png`, `installer-2560x1440.png` — the same
  language with the lockup low and to the right, because Calamares draws its own
  panel down the left side.

The four frames keep the gradient and the glow of the frames before them; only the
lockup was replaced. The emblem inside them is at the height it always had.

## The lockup (mark and name)

- `wordmark/gbry-lockup.svg` — the lockup, colour: the emblem in its own gradient,
  the word in `#F2F7F8`. For dark backgrounds.
- `wordmark/gbry-lockup-2000.png`, `gbry-lockup-360.png` — the same, on
  transparent, 2000 and 360 px wide.
- `wordmark/gbry-lockup-mono-light.svg`, `-2000.png`, `-360.png` — one colour,
  white, for places that cannot take a gradient.
- `wordmark/gbry-lockup-mono-dark.svg`, `-2000.png`, `-360.png` — one colour,
  `#0A1016`, for light backgrounds.

What makes it sit right, in `branding` units with the emblem's height as 100:

- the word's cap height is 38% of the emblem's height, so the thin mark stays the
  heavier element;
- the gap between the emblem and the word is 0.72 of the word's cap height, and it
  is measured from the emblem's right ink edge **at the word's own height band**,
  not from its bounding box: the mark is triangular, so its widest point is at its
  base and a box gap reads as a hole above the baseline;
- the emblem's base is a drawn line, so nothing in the word crosses it. The tail of
  the y sits on that line instead of hanging through it, and the word's baseline
  rises by exactly the length of that descender;
- the wordmark is outlined to paths in every SVG, so no font has to be installed.

The three old `gbry-wordmark-*.png` / `.svg` files are gone. They set "Gbry" in
Noto Sans Bold at nearly the emblem's height, which is the mismatch the owner
rejected: a bold word next to a hairline mark, with the word's baseline below the
emblem's bottom edge.

## What is still missing

- A boot splash (Plymouth) built from these.
- Any of this being **applied** to the image: nothing in `ci/build-iso.sh` copies
  these files into the ISO yet. Branding the greeter, the desktop and Calamares is
  the step after the desktop boots reliably.

Do not stretch, recolour, add effects to, or re-letter the mark. Compose around it.
