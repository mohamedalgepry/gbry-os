#!/bin/bash
# A fast check of the two things that kept costing a full image build: that the
# defaults we ship land where live-build reads them, and that the rounded corners
# effect compiles against the fork. It mirrors the preparation in build-iso.sh and
# stops at the first thing that is wrong. Nothing here builds an ISO.
set -uo pipefail

fail=0
ok()   { printf 'VERIFY-OK   %s\n' "$*"; }
bad()  { printf 'VERIFY-FAIL %s\n' "$*"; fail=1; }
step() { printf '\n== %s\n' "$*"; }

GXDE_KEY_FPR=BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq live-build ca-certificates curl gnupg git cmake g++ pkg-config >/dev/null

step "prepare the build tree the way build-iso.sh does"
rm -rf /tmp/verify
mkdir -p /tmp/verify/image
cd /tmp/verify/image
cp -a "$GITHUB_WORKSPACE/." /tmp/verify/interface
cp -a /tmp/verify/interface/image/. /tmp/verify/image/
lb config --distribution trixie \
    --archive-areas "main contrib non-free non-free-firmware" \
    --mirror-bootstrap http://deb.debian.org/debian \
    --mirror-chroot http://deb.debian.org/debian \
    --mirror-binary http://deb.debian.org/debian \
    --debian-installer none \
    --bootappend-live "boot=live components debug loglevel=7 rootdelay=10 console=ttyS0,115200" \
    --iso-application "Gbry OS" --iso-publisher "Gbry" --iso-volume "GBRY_OS" \
    --image-name gbry --linux-flavours amd64 \
    --apt-options "--yes -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confnew" >/dev/null 2>&1
[ -d config/archives ] && ok "lb config created config/archives" || bad "lb config did not create config/archives"

mkdir -p config/includes.chroot
cp -a /tmp/verify/interface/image/includes.chroot/. config/includes.chroot/ 2>/dev/null || true

step "the shipped defaults are where live-build reads them"
for f in \
    config/includes.chroot/etc/xdg/kwinrc \
    config/includes.chroot/etc/xdg/shapecorners.conf \
    config/includes.chroot/etc/dconf/db/local.d/00-gbry \
    config/includes.chroot/etc/xdg/deepin-decoration/light/decoration.json \
    config/includes.chroot/etc/xdg/deepin-decoration/dark/decoration.json \
    config/includes.chroot/usr/share/glib-2.0/schemas/99_gbry.gschema.override \
    config/includes.chroot/usr/share/icons/Gbry/apps/scalable/deepin-launcher.svg \
    config/includes.chroot/usr/share/icons/Gbry/index.theme \
    config/includes.chroot/usr/share/deepin-kwin/effects/kwin4_effect_shapecorners/metadata.desktop \
    config/includes.chroot/etc/skel/.config/GXDE/gxde-dock/center-items ; do
    [ -s "$f" ] && ok "present: $f" || bad "missing or empty: $f"
done
grep -q "kwin4_effect_shapecornersEnabled=true" config/includes.chroot/etc/xdg/kwinrc \
    && ok "kwinrc enables the corners effect" || bad "kwinrc does not enable the corners effect"
grep -q "roundness=12" config/includes.chroot/etc/xdg/shapecorners.conf \
    && ok "shapecorners.conf carries roundness=12" || bad "shapecorners.conf does not carry roundness=12"
grep -q "display-mode='efficient'" config/includes.chroot/usr/share/glib-2.0/schemas/99_gbry.gschema.override \
    && ok "override asks for the efficient dock" || bad "override does not ask for the efficient dock"

step "the schema override compiles and reads back"
curl -fsSL --retry 3 "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${GXDE_KEY_FPR}" -o /tmp/gxde.asc \
    && gpg --dearmor < /tmp/gxde.asc > /etc/apt/trusted.gpg.d/gxde.gpg \
    && echo "deb [signed-by=/etc/apt/trusted.gpg.d/gxde.gpg] https://repo.gxde.top/gxde-os/lizhi ./" > /etc/apt/sources.list.d/gxde.list
apt-get update -qq -o Acquire::https::Verify-Peer=false -o Acquire::https::Verify-Host=false
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gxde-desktop-schemas libglib2.0-bin >/dev/null
cp config/includes.chroot/usr/share/glib-2.0/schemas/99_gbry.gschema.override /usr/share/glib-2.0/schemas/
glib-compile-schemas /usr/share/glib-2.0/schemas && ok "glib-compile-schemas accepted the override" || bad "glib-compile-schemas rejected the override"
mode=$(gsettings get com.deepin.dde.dock display-mode 2>/dev/null | tr -d "'")
[ "$mode" = "efficient" ] && ok "dock display-mode reads back as efficient" || bad "dock display-mode reads back as '$mode'"
theme=$(gsettings get com.deepin.dde.appearance icon-theme 2>/dev/null | tr -d "'")
[ "$theme" = "Gbry" ] && ok "icon theme reads back as Gbry" || bad "icon theme reads back as '$theme'"

step "the rounded corners effect compiles"
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
    qtbase5-dev qtbase5-dev-tools libkf5config-dev libkf5configwidgets-dev \
    libkf5coreaddons-dev libkf5i18n-dev libkf5windowsystem-dev \
    extra-cmake-modules gxde-kwin-dev libkf5service-dev >/dev/null
rm -rf /tmp/shapecorners
mkdir -p /tmp/shapecorners
cp -a /tmp/verify/interface/image/effects/shapecorners/. /tmp/shapecorners/
cd /tmp/shapecorners
if cmake -S . -B build -DCMAKE_BUILD_TYPE=Release >/tmp/cmake.log 2>&1 \
   && cmake --build build -j"$(nproc)" >/tmp/build.log 2>&1; then
    ok "kwin4_effect_shapecorners.so built"
else
    bad "the effect did not build; first error:"
    grep -m5 -E 'error:|Error' /tmp/build.log /tmp/cmake.log | head -5
fi

step "result"
if [ "$fail" -eq 0 ]; then
    echo "VERIFY-RESULT PASS"
else
    echo "VERIFY-RESULT FAIL"
fi
exit "$fail"
