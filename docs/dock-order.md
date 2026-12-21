# The bar: what works, and the one thing left

State after run 50678674523 (image build, frames in `frames-uefi/tour/`):

- Full width: yes. `display-mode='efficient'` reaches the dock, and the bar spans
  x=0..1279.
- Bottom of the screen: yes. `gsettings get com.deepin.dde.dock position` returns
  `bottom` and the frame shows the panel at y=745..800.
- App icons centred: yes. The centring patch in `gxde-dock 6.0.24-gbry1` computes
  `margin = (panel length - icon group) / 2 - width of everything before the group`.
- Start icon: the Gbry mark, because `/etc/skel` and the icon theme now land in the
  image (`gbry-interface: Start icon present`, `icon-theme = 'Gbry'`).
- Removed plugins: `libtrash`, `libsys_monitor`, `libnotify`, `system-trays/libpower`,
  `libshutdown` (hook 0910).

## What is still wrong

The order inside the bar is the dock's own: `[clock and tray plugins][apps][launcher]`.
Windows 11 wants `[launcher][apps]` in the middle and the clock and tray at the far
right. The dock does not mirror this in a right to left session either: the Arabic pass
produced the same left to right order, so it is a fixed order, not a direction bug.

## Where the order comes from

`DockItemController::itemList()` holds the order, `sortPluginItems()` (in
`frame/controller/dockitemcontroller.cpp`) sorts only the plugin part by each plugin's
`itemSortKey()`, and `MainPanel` adds the items to one `QBoxLayout` in that order
(`mainpanel.cpp`, the loop that calls `m_itemLayout->addWidget(item)`).

## The change to make

In the same place the centring margin is computed, reorder the layout once:

1. Collect the items by type: `DockItem::Launcher`, then `DockItem::App`, then
   everything else (`Plugins`, `TrayPlugin`, `Stretch`, `Container`).
2. Remove every widget from `m_itemLayout` and re-insert them in that order, keeping
   the stretch item after the apps so the tray stays at the far edge.
3. Keep it behind the same `center-items` flag, so the Windows 10 shape (stock order,
   start at the left) is still one file away.

Guard it: the layout is rebuilt by `manageItem()` when plugins load, so the reorder has
to run from `adjustItemSize()` (where `updateCenterMargin()` already runs) and only when
the order it computes differs from the current one, or it will fight the controller.

Verify with `ci/verify.sh` (it does not render), then one image build, and look at
`frames-uefi/tour/desktop.png`: launcher first in the middle group, clock and tray at
the right edge.

## What the reorder attempt showed (run 50690521148)

`reorderItemsForWindows11()` is in the built package (`dock-patch-reorder: 2` in the
build log, and `installed dock: gxde-dock 6.0.24-gbry1`), and the bar still reads
`[clock and tray][apps][launcher]` in both the English and the Arabic pass. So the
reorder either returns before touching the layout or is undone right after it.

Two things to check before changing the code again:

1. Log the order it sees. In `reorderItemsForWindows11()` print
   `m_itemController->itemList()` types and the current layout widget order with
   `qDebug()`, which lands in the session log.
2. `DockItemController` builds `m_itemList` itself: `m_itemList.append(new LauncherItem)`
   at `dockitemcontroller.cpp:275`, app items inserted at a computed index (lines 375
   and 451), and `sortPluginItems()` (line 563) sorts everything from the first plugin
   to the end. Any of those can put the launcher last regardless of the layout.

If the controller is the authority, the change belongs there (or in the daemon's stored
item order), not in `mainpanel.cpp`.

## The order was mirrored, not reordered (found 21 Dec)

The bar read `[tray][apps][launcher]` in both the English and the Arabic pass of
the same boot, which is the exact reverse of the controller's list
(`LauncherItem`, the apps, the stretch, the container, the plugins) and of the
panel's own layout. That is Qt mirroring: the session runs with an Arabic
locale, `QGuiApplication::isRightToLeft()` is true, and every `LeftToRight` box
is laid out backwards. Nothing was wrong with the item order, so no amount of
reordering the list could change what the frame showed.

The fix pins the direction instead of the order:

* `frame/main.cpp` calls `QGuiApplication::setLayoutDirection(Qt::LeftToRight)`
  and logs `gbry-dock-layout-direction` with the direction it replaced.
* `MainPanel` pins its own `layoutDirection` and its item layout as well.
* The centring margin from `updateCenterMargin()` then applies to the physical
  left, which is what makes the launcher and the apps land in the middle of the
  screen with the tray at the far right.
* `adjustItemSize()` logs `gbry-dock-order:` with the item types, the margin and
  the layout direction, so the session log shows what the bar was built from.

Translations, fonts and text are untouched: only the direction of the bar
changes.
