# Rounded window corners: what we tried, why it stopped, what it needs

Status: **not shipped.** Every window in Gbry has square corners. This file records
the evidence so the work can be picked up without repeating it.

## What the desktop offers

- The compositor is `gxde-kwin-x11`, version `4:5.25.27.6-kwin.5.24.5`: a fork of
  deepin-kwin, which is a fork of KWin 5.24. It is started by `startdde` through
  `/usr/bin/kwin_no_scale`.
- Decorations come from `/etc/xdg/kwinrc` (`[org.kde.kdecoration2] library=com.dde.chameleon`),
  and the chameleon decoration reads its radius from
  `/etc/xdg/deepin-decoration/{light,dark}/decoration.json` (`"rounded-corner-radius"`).
  The image ships 12,12 there.
- dtk applications (file manager, control center, terminal) draw their own window
  frame and take the radius from `DTK/WindowRadius`, which `kwin_no_scale` sets from
  the personalization daemon over D-Bus. The daemon answers `Radius()` and returned 8
  in the live session; the wrapper is ours and falls back to the decoration file when
  the daemon is silent.

Neither path rounds the window: the frames show a hard rectangle, measured pixel by
pixel at the top corner (row 99 empty, row 100 filled to the edge).

## What a standalone effect would need

The usual solution is a KWin effect that cuts the corners out of the window's quad
list (`kwin4_effect_roundedcorners`, `LightlyShaders`, `ShapeCorners`). ShapeCorners
was adapted to the fork (three `deepin_*` header names) and built in the image build.
It does not compile against this fork:

```
shapecorners.cpp:210:21: error: 'class KWin::WindowPrePaintData' has no member named 'quads'
shapecorners.cpp:238:23: error: 'const class KWin::WindowQuad' has no member named 'type'
shapecorners.cpp:36:41: error: expected type-specifier before 'ShapeCornersFactory'
```

The reason is in the fork's own header: `/usr/include/deepin_kwineffects.h` exposes no
`quads` / `WindowQuadList` on `WindowPrePaintData`, `WindowPaintData` or `PaintData`,
and its effect factory macro takes four arguments where upstream takes five. The fork
removed the quad API that every rounded-corners effect is written against, so an
effect plugin cannot do this job on this compositor.

## The two remaining routes

1. **Patch the compositor.** Build `gxde-kwin` from source with the quad API restored
   (or with corner rounding done in its own scene code), ship the patched package like
   the dock. Cost: a full KWin build, 2 to 3 hours of build cycles, and the usual risk
   of a fork whose sources drift from KWin 5.24.
2. **Accept square corners for now** and finish the rest of the interface: Calamares,
   the welcome window, the installer flow. Revisit if the owner asks again.

The image keeps the effect source in `image/effects/shapecorners/` and the build keeps
trying it, but the attempt is non-fatal: a failed build logs
`shapecorners-build-failed: the image keeps square corners` and the image is produced
without it. `ci/verify.sh` reports the same thing in about five minutes, without
building an ISO.
