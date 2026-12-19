#!/bin/bash
# Build a Debian 13 live image with the Deepin desktop.
#
# live-build is run inside a debian:trixie container: the build tools and the
# distribution being built are then the same version, and nothing on the runner's
# own distribution leaks into the image.
set -euo pipefail

out=${1:-dist}
work=${2:-build}
mkdir -p "$out" "$work"
out=$(cd "$out" && pwd)
work=$(cd "$work" && pwd)

cat > "$work/build.sh" <<'INNER'
#!/bin/bash
set -euo pipefail
cd /work/image

# The desktop itself is not in Debian 13: trixie ships the Deepin applications
# (deepin-terminal, deepin-image-viewer, dde-calendar, the icon themes) but not
# dde-daemon, startdde, dde-dock, dde-launcher, dde-desktop or dde-control-center.
# The GXDE archive carries those for Debian 13.
cat > config/archives/gxde.list.chroot <<'LIST'
deb [trusted=true] https://repo.gxde.top/gxde-os/lizhi ./
LIST
cp config/archives/gxde.list.chroot config/archives/gxde.list.binary

mkdir -p config/package-lists
cat > config/package-lists/moalgebry.list.chroot <<'LIST'
live-boot
live-config
live-config-systemd
gxde-desktop
xorg
xserver-xorg-video-all
xserver-xorg-input-all
firmware-linux-free
lightdm
network-manager
sudo
LIST

# The live session logs itself in: this image exists to be looked at, and a
# greeter nobody types into proves less than a desktop.
mkdir -p config/hooks/live
cat > config/hooks/live/0100-autologin.hook.chroot <<'HOOK'
#!/bin/sh
set -e
mkdir -p /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/50-autologin.conf <<'CONF'
[Seat:*]
autologin-user=user
autologin-user-timeout=0
autologin-session=gxde
CONF
# The live user has no password set by default in some live-build versions; an
# autologin that cannot complete is a black screen with a cursor.
if id user >/dev/null 2>&1; then
    passwd -d user || true
fi
HOOK
chmod +x config/hooks/live/0100-autologin.hook.chroot

lb build
INNER
chmod +x "$work/build.sh"

docker run --privileged --rm \
    -v "$work":/work \
    -v "$out":/out \
    -w /work \
    debian:trixie \
    bash -c '
        set -e
        apt-get update -qq
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq live-build ca-certificates
        mkdir -p /work/image
        cd /work/image
        if [ ! -d config ]; then
            lb config --distribution trixie \
                --archive-areas "main contrib non-free non-free-firmware" \
                --mirror-bootstrap http://deb.debian.org/debian \
                --mirror-chroot http://deb.debian.org/debian \
                --mirror-binary http://deb.debian.org/debian \
                --debian-installer none \
                --bootappend-live "boot=live components quiet splash" \
                --iso-application "Moalgebry OS" \
                --iso-publisher "Moalgebry" \
                --iso-volume "MOALGEBRY_DDE" \
                --image-name moalgebry-dde \
                --linux-flavours amd64
        fi
        bash /work/build.sh
        # live-build names the file after --image-name, so it is found rather than
        # assumed: a hard-coded name silently wrote nothing and the job failed at
        # the copy instead of at the build.
        iso=$(ls -1 *.hybrid.iso | head -1)
        test -s "$iso"
        cp -v "$iso" /out/
    '

echo "ISO written to $out"
ls -l "$out"
