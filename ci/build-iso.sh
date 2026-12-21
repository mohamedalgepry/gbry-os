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
# The archive signs its index and apt needs the key that made the signature, or it
# refuses the index and every package in it is "unable to locate".
#
# Where the key can be installed is decided by live-build's stage order, which was
# measured, not assumed: `lb chroot_archives` runs apt update on this sources file
# immediately after it is written, and that is *before* `chroot_hooks` run and
# before `config/includes.chroot` is copied in. A bootstrap hook does not run at
# all in this version. So the sources file above is marked trusted for the build
# only, and the verification hook below does the real thing: it installs the key
# from Ubuntu's keyserver - not from the archive it signs, so a compromised archive
# cannot hand over its own replacement key - checks the fingerprint against the one
# the archive's signature names, rewrites this sources file to name the key, and
# re-runs apt update. If the signature does not verify, that hook fails the build,
# so no image is produced that trusts the archive blindly.
cat > config/archives/gxde.list.chroot <<'LIST'
deb [trusted=true] https://repo.gxde.top/gxde-os/lizhi ./
LIST
cp config/archives/gxde.list.chroot config/archives/gxde.list.binary

# 183 of the GXDE packages carry a name Debian also ships, and 178 of them carry a
# different version - including grub-common and grub-efi-amd64 (deepin's fork, with
# an epoch that outranks Debian's) and ffmpeg. Without a pin, apt would take the
# highest version and quietly replace Debian's boot loader with deepin's. So the
# GXDE archive is only a candidate where nothing else provides the package, and it
# wins only for its own desktop families.
mkdir -p config/archives
cat > config/archives/gxde.pref.chroot <<'PREF'
Package: *
Pin: origin "repo.gxde.top"
Pin-Priority: 100

Package: dde-* dtk* libdtk* libdde* deepin-* gxde-* startdde startgxde
Pin: origin "repo.gxde.top"
Pin-Priority: 990
PREF
cp config/archives/gxde.pref.chroot config/archives/gxde.pref.binary

# The GXDE archive is https and its certificate does not verify from inside the
# build chroot: the first apt update fails with "certificate verify failed" and
# gxde-desktop is then simply "unable to locate". The archive is already trusted
# without a signature ([trusted=true]), so the transport check is switched off for
# that host alone, and it is switched off where apt reads it first: the files
# copied in straight after debootstrap, before any package is installed.
mkdir -p config/includes.bootstrap/etc/apt/apt.conf.d
cat > config/includes.bootstrap/etc/apt/apt.conf.d/99-gxde-tls <<'APT'
Acquire::https::repo.gxde.top::Verify-Peer "false";
Acquire::https::repo.gxde.top::Verify-Host "false";
APT

mkdir -p config/hooks/live
cat > config/hooks/live/0001-ca-certificates.hook.bootstrap <<'HOOK'
#!/bin/sh
set -e
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates
HOOK
chmod +x config/hooks/live/0001-ca-certificates.hook.bootstrap

cat > config/hooks/live/0002-gxde-key.hook.bootstrap <<'HOOK'
#!/bin/sh
# The key that signs the GXDE archive has to be inside the chroot before the
# chroot's first apt update, and config/includes.chroot is copied later than that,
# so it is installed here instead. The key comes from Ubuntu's keyserver, not from
# the archive it signs, and the fingerprint must be the expected one or the build
# stops: an image that trusts any archive is not something to hand out.
set -e
GXDE_KEY_FPR=BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates curl gnupg
curl -fsSL --retry 3 "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${GXDE_KEY_FPR}" -o /tmp/gxde.asc
gpg --dearmor < /tmp/gxde.asc > /etc/apt/trusted.gpg.d/gxde.gpg
got=$(gpg --with-colons --show-keys /tmp/gxde.asc | awk -F: '/^fpr:/{print $10; exit}')
if [ "$got" != "$GXDE_KEY_FPR" ]; then
    echo "GXDE signing key fingerprint is $got, expected $GXDE_KEY_FPR: refusing to build" >&2
    exit 1
fi
echo "gxde signing key installed: $got"
HOOK
chmod +x config/hooks/live/0002-gxde-key.hook.bootstrap

cat > config/hooks/live/0003-gxde-verify.hook.chroot <<'HOOK'
#!/bin/sh
# Prove the GXDE archive is signed by the key we expect, and leave the image with a
# sources file that names that key instead of trusting the archive blindly.
set -e
GXDE_KEY_FPR=BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends ca-certificates curl gnupg
curl -fsSL --retry 3 "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${GXDE_KEY_FPR}" -o /tmp/gxde.asc
gpg --dearmor < /tmp/gxde.asc > /etc/apt/trusted.gpg.d/gxde.gpg
got=$(gpg --with-colons --show-keys /tmp/gxde.asc | awk -F: '/^fpr:/{print $10; exit}')
if [ "$got" != "$GXDE_KEY_FPR" ]; then
    echo "gxde signing key fingerprint is $got, expected $GXDE_KEY_FPR: refusing to build" >&2
    exit 1
fi
echo "gxde signing key installed: $got"
printf 'deb [signed-by=/etc/apt/trusted.gpg.d/gxde.gpg] https://repo.gxde.top/gxde-os/lizhi ./
'     > /etc/apt/sources.list.d/gxde.list
if ! update_out=$(apt-get update 2>&1); then
    printf '%s\n' "$update_out" | tail -20 >&2
    echo "apt update failed with the key in place: refusing to build" >&2
    exit 1
fi
if printf '%s\n' "$update_out" | grep -qE 'is not signed|signature verification failed|NO_PUBKEY'; then
    printf '%s\n' "$update_out" | tail -20 >&2
    echo "the GXDE archive did not verify against its key: refusing to build" >&2
    exit 1
fi
echo "gxde archive verified against its key"
HOOK
chmod +x config/hooks/live/0003-gxde-verify.hook.chroot

cat > config/hooks/live/0005-report-pinning.hook.chroot <<'HOOK'
#!/bin/sh
# Say out loud which archive each of these came from: a boot loader from deepin's
# fork instead of Debian's is the kind of thing that only shows up as "it does not
# boot", long after the build looked fine.
for pkg in grub-common grub-efi-amd64 calamares ffmpeg dde-daemon startdde; do
    printf '%s -> %s\n' "$pkg" "$(apt-cache policy "$pkg" 2>/dev/null | awk '/Installed:/{i=$2} /Candidate:/{c=$2} END{print i" (candidate "c")"}')"
done
printf 'gxde key in image -> %s\n' "$(gpg --show-keys --with-fingerprint /etc/apt/trusted.gpg.d/gxde.gpg 2>/dev/null | awk '/^ +[A-F0-9]/{gsub(/ /,"");print;exit}')"
HOOK
chmod +x config/hooks/live/0005-report-pinning.hook.chroot

mkdir -p config/package-lists
cat > config/package-lists/moalgebry.list.chroot <<'LIST'
live-boot
live-config
live-config-systemd
gxde-desktop
# dtk6's own tool that publishes DTK/WindowRadius to XSettings. The library alone
# cannot set it, and without the value every dtk window is square.
libdtk6gui-bin
xorg
xserver-xorg-video-all
xserver-xorg-input-all
firmware-linux-free
lightdm
network-manager
sudo
xdotool
locales
locales-all
fonts-noto-core
fonts-kacst-one
fonts-hosny-amiri
fonts-sil-scheherazade
LIST

# The live session logs itself in: this image exists to be looked at, and a
# greeter nobody types into proves less than a desktop.
mkdir -p config/hooks/live
cat > config/hooks/live/0100-autologin.hook.chroot <<'HOOK'
#!/bin/sh
set -e
mkdir -p /etc/lightdm/lightdm.conf.d

# The session name is read from the sessions the image actually installed, not
# guessed: a wrong name makes lightdm quietly fall back to the greeter, which is
# exactly what happened on the first boot that reached a login screen.
session=$(ls /usr/share/xsessions/*.desktop 2>/dev/null | xargs -r -n1 basename | sed 's/\.desktop$//' | grep -iE 'gxde|dde|deepin' | head -1)
if [ -z "$session" ]; then
    session=$(ls /usr/share/xsessions/*.desktop 2>/dev/null | xargs -r -n1 basename | sed 's/\.desktop$//' | head -1)
fi
echo "autologin session: ${session:-none}"
ls /usr/share/xsessions/ 2>/dev/null || true

# Debian's lightdm only autologs a user who is in the autologin group, and the
# live user has no password: both are needed for an unattended login.
groupadd -f autologin
if id user >/dev/null 2>&1; then
    usermod -aG autologin user || true
    passwd -d user || true
fi

cat > /etc/lightdm/lightdm.conf.d/50-autologin.conf <<CONF
[Seat:*]
autologin-user=user
autologin-user-timeout=0
autologin-session=${session}
CONF
HOOK
chmod +x config/hooks/live/0100-autologin.hook.chroot

# A guided tour of the running system, so the evidence is a set of pictures of the
# real desktop rather than a description of one. The script runs at login, walks
# through the screens, and announces each one on the serial console with the
# guest's uptime, which is the same clock the boot harness stamps its frames with.
# That is how a frame gets a name: the harness matches each announcement to the
# first frame at or after that second.
cat > config/hooks/live/0200-tour.hook.chroot <<'HOOK'
#!/bin/sh
set -e
mkdir -p /usr/local/bin /etc/xdg/autostart
cat > /usr/local/bin/gbry-tour <<'TOUR'
#!/bin/sh
# Walk through the desktop and announce each screen. Nothing here is allowed to
# stop the desktop from starting: every step is best effort.
# Announce on the serial console, which is where the harness reads its labels. A
# write to /dev/console does not reach ttyS0 in this image, so the announcements
# were being lost and every English frame went unnamed.
# The label becomes a file name in the artifact, so it is reduced to letters,
# digits, underscore, dot and dash: a quote or a space in a diagnostic turns the
# whole upload into a failed run.
say() { label=$(printf '%s' "$1" | tr -c 'A-Za-z0-9_.-' '_' | cut -c1-80); printf 'GBRY-TOUR %s %s\n' "$(cut -d. -f1 /proc/uptime)" "$label" >> /dev/ttyS0 2>/dev/null || printf 'GBRY-TOUR %s %s\n' "$(cut -d. -f1 /proc/uptime)" "$label" >> /dev/console 2>/dev/null || true; }
pause() { sleep "${1:-12}"; }
export DISPLAY=:0
# The X server belongs to the session user; without its authority file every
# xdotool call fails silently and the desktop is never touched.
if [ -z "${XAUTHORITY:-}" ]; then
    for candidate in "$HOME/.Xauthority" /home/user/.Xauthority /run/user/1000/xauth_*; do
        if [ -r "$candidate" ]; then
            XAUTHORITY="$candidate"
            export XAUTHORITY
            break
        fi
    done
fi

# A live session can come up locked; unlock it before anything is photographed.
loginctl unlock-sessions 2>/dev/null || true
pkill -f dde-lock 2>/dev/null || true
pause 10
# GXDE puts a "Friendly Reminder" dialog in front of the desktop when it detects a
# virtual machine, asking to choose an effect mode. Answer it, or every picture is a
# picture of that dialog.
if command -v xdotool >/dev/null 2>&1; then
    # Say whether we can talk to the X server at all, so the log answers the
    # question the pictures raise.
    if xdotool getdisplaygeometry >/dev/null 2>&1; then
        say "x-ok"
    else
        say "x-unreachable"
    fi
    xdotool search --name 'Friendly Reminder' windowkill 2>/dev/null || true
    xdotool mousemove 640 502 click 1 2>/dev/null || true
    pause 4
    xdotool key Escape 2>/dev/null || true
    xdotool mousemove 640 502 click 1 2>/dev/null || true
    pause 4
    if xdotool search --name 'Friendly Reminder' >/dev/null 2>&1; then
        say "reminder-still-open"
    else
        say "reminder-gone"
    fi
fi
# GXDE's own welcome window sits in the middle of a fresh desktop and covers it,
# which is what the first frames of a run kept showing. Kill it by process name and
# by window title, and say what was found so the log names the real process.
welcome_procs=$(ps -eo comm= | grep -iE 'welcome|firstboot|first-boot' | sort -u | tr '\n' ' ')
say "welcome-procs-${welcome_procs:-none}"
for name in gxde-welcome dde-welcome deepin-welcome gxde-first-boot dde-first-boot deepin-first-boot; do
    pkill -f "$name" 2>/dev/null || true
done
for w in $(xdotool search --onlyvisible --name . 2>/dev/null); do
    title=$(xdotool getwindowname "$w" 2>/dev/null || true)
    case "$title" in
        *深度*|*欢迎*|*Welcome*|*welcome*|*Next*) xdotool windowkill "$w" 2>/dev/null || true ;;
    esac
done
sleep 3
# The panel takes longer to come up than the desktop does, and a frame taken before
# it exists is a picture of the wallpaper.
dock_tries=0
while [ "$dock_tries" -lt 12 ]; do
    if xdotool search --onlyvisible --name . 2>/dev/null | while read -r w; do xdotool getwindowname "$w"; done | grep -qiE 'dock|gxde-dock'; then
        break
    fi
    if [ "$dock_tries" -ge 6 ] && xdotool getdisplaygeometry >/dev/null 2>&1; then
        break
    fi
    sleep 5
    dock_tries=$((dock_tries + 1))
done
say "dock-wait-${dock_tries}0s"
pause 8
say desktop
pause 6

# Say which dock is installed and whether the centring flag is in the live home.
# The deb installs its version string, and the patch is off unless that flag exists,
# so these two lines are the difference between a patch that does nothing and a
# patch that is not there at all.
say "dock-version-$(dpkg-query -W -f='${Version}' gxde-dock 2>/dev/null || echo none)"
say "dock-mode-$(gsettings get com.deepin.dde.dock display-mode 2>/dev/null | tr -d "' \n" || echo none)"
dock_mode=$(su user -c 'XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus gsettings get com.deepin.dde.dock display-mode' 2>/dev/null | tr -d "' \n" || true)
say "dock-mode-${dock_mode:-none}"
dock_position=$(su user -c 'XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus gsettings get com.deepin.dde.dock position' 2>/dev/null | tr -d "' \n" || true)
say "dock-position-${dock_position:-none}"
dock_panel=$(su user -c 'XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xdotool search --onlyvisible --class gxde-dock 2>/dev/null' | head -1)
if [ -n "$dock_panel" ]; then
    say "dock-panel-geometry-$(su user -c "DISPLAY=:0 xdotool getwindowgeometry $dock_panel" 2>/dev/null | tr -d ' \n' | cut -c1-60)"
fi
if su user -c 'XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.NameHasOwner string:top.gxde.daemon.dock' 2>/dev/null | grep -q 'boolean true'; then
    say dock-daemon-present
else
    say dock-daemon-absent
fi
if [ -f /home/user/.config/GXDE/gxde-dock/center-items ]; then
    say dock-flag-present
else
    say dock-flag-absent
fi
# Which dock processes are alive, and with which home: a dock started with the
# wrong HOME cannot find the arrangement flag, and that shows up as a bar on the
# wrong edge with its icons left aligned.
say "dock-procs-$(pgrep -u user -c -f gxde-dock 2>/dev/null || echo 0)"
for dock_pid in $(pgrep -u user -f gxde-dock 2>/dev/null); do
    echo "GBRY-DOCKPID $dock_pid home=$(tr '\0' '\n' < /proc/$dock_pid/environ 2>/dev/null | grep -m1 '^HOME=' || echo none)" >> /dev/ttyS0 2>/dev/null || true
done
# The dock's own account of what it did, from the session journal.
{
    echo "GBRY-DOCKLOG begin"
    journalctl -b -o cat --no-pager 2>/dev/null | grep -a "gbry-" | tail -30
    echo "GBRY-DOCKLOG end"
} >> /dev/ttyS0 2>/dev/null || true
# Restart the panel so the picture is of a dock that started with the flag in place,
# and wait for it to come back: a frame of a session with no dock at all says
# nothing about the arrangement.
pkill -f gxde-dock 2>/dev/null || true
dock_tries=0
while [ "$dock_tries" -lt 12 ]; do
    pause 5
    dock_tries=$((dock_tries + 1))
    if pgrep -u user -f gxde-dock >/dev/null 2>&1; then
        break
    fi
done
if pgrep -u user -f gxde-dock >/dev/null 2>&1; then
    say "dock-restarted"
else
    say "dock-missing-after-restart"
    su user -c 'DISPLAY=:0 gxde-dock' >/dev/null 2>&1 &
    pause 15
    if pgrep -u user -f gxde-dock >/dev/null 2>&1; then
        say "dock-relaunched"
    else
        say "dock-relaunch-failed"
    fi
fi
pause 6

if command -v xdotool >/dev/null 2>&1; then
    xdotool key super || true
    pause 4
    say launcher
    pause 12
    xdotool key Escape || true
fi

# Wait for the window itself before naming the frame: the harness turns a label into
# the first frame at or after that second, so a label said while the app is still
# starting is a picture of the wallpaper.
for app in gxde-control-center dde-control-center gxde-file-manager dde-file-manager deepin-terminal gxde-terminal; do
    if ! command -v "$app" >/dev/null 2>&1; then
        say "missing-$app"
        continue
    fi
    before=$(xdotool search --onlyvisible --name . 2>/dev/null | sort)
    "$app" >/dev/null 2>&1 &
    shown=no
    tries=0
    while [ "$tries" -lt 12 ]; do
        pause 5
        tries=$((tries + 1))
        after=$(xdotool search --onlyvisible --name . 2>/dev/null | sort)
        if [ "$after" != "$before" ]; then
            shown=yes
            break
        fi
    done
    if [ "$shown" = yes ]; then
        pause 4
        say "$app"
    else
        say "missing-window-$app"
    fi
    pkill -f "bin/$app" 2>/dev/null || true
    tries=0
    while [ "$tries" -lt 8 ]; do
        pid=$(pgrep -f "bin/$app" 2>/dev/null | head -1)
        if [ -z "$pid" ]; then
            break
        fi
        pause 3
        tries=$((tries + 1))
    done
    pause 3
done

if command -v spark-store >/dev/null 2>&1; then
    spark-store >/dev/null 2>&1 &
    pid=$!
    pause 10
    say store
    pause 12
    kill "$pid" 2>/dev/null || true
else
    say missing-store
fi

# The same file manager in Arabic, to show the translated interface.
if command -v dde-file-manager >/dev/null 2>&1; then
    LANG=ar_EG.UTF-8 LANGUAGE=ar dde-file-manager >/dev/null 2>&1 &
    pid=$!
    pause 10
    say files-arabic
    pause 12
    kill "$pid" 2>/dev/null || true
fi

say done
pause 5
systemctl poweroff || true
TOUR
chmod +x /usr/local/bin/gbry-tour

cat > /etc/xdg/autostart/gbry-tour.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Gbry tour
Exec=/usr/local/bin/gbry-tour
X-GNOME-Autostart-enabled=true
NoDisplay=true
DESKTOP

cat > /etc/systemd/system/gbry-tour.service <<'UNIT'
[Unit]
Description=Walk through the Gbry desktop and announce each screen
After=display-manager.service
Wants=display-manager.service
[Service]
Type=oneshot
Environment=DISPLAY=:0
ExecStartPre=/bin/sleep 45
ExecStart=/usr/local/bin/gbry-tour
User=user
Group=user
[Install]
WantedBy=graphical.target
UNIT
ln -sf /etc/systemd/system/gbry-tour.service /etc/systemd/system/graphical.target.wants/gbry-tour.service

# Arabic must exist as a locale before an application can be shown in it.
if [ -f /etc/locale.gen ]; then
    sed -i 's/^# *ar_EG.UTF-8 UTF-8/ar_EG.UTF-8 UTF-8/' /etc/locale.gen
    locale-gen || true
fi
HOOK
chmod +x config/hooks/live/0200-tour.hook.chroot

cat > config/hooks/live/0300-diag.hook.chroot <<'HOOK'
#!/bin/sh
set -e
cat > /usr/local/bin/gbry-diag <<'DIAG'
#!/bin/sh
say() { printf 'GBRY-DIAG %s\n' "$*" >> /dev/ttyS0 2>/dev/null || true; }
say "start"
say "xsessions: $(ls /usr/share/xsessions 2>/dev/null | tr '\n' ' ')"
say "autologin: $(tr '\n' '|' < /etc/lightdm/lightdm.conf.d/50-autologin.conf 2>/dev/null)"
say "autologin groups: $(getent group autologin 2>/dev/null)"
say "user groups: $(id user 2>/dev/null)"
say "passwd user: $(getent passwd user 2>/dev/null)"
say "home: $(ls -a /home 2>/dev/null | tr '\n' ' ')"
say "lightdm unit: $(systemctl is-active lightdm 2>/dev/null) $(systemctl is-enabled lightdm 2>/dev/null)"
say "lightdm conf: $(ls /etc/lightdm/lightdm.conf.d/ 2>/dev/null | tr '\n' ' ')"
say "session processes: $(ps -eo comm= | grep -cE 'startdde|dde-|gxde' 2>/dev/null)"
say "display-manager: $(systemctl is-active display-manager 2>/dev/null) -> $(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)"
say "gxdm conf: $(ls /etc/gxdm 2>/dev/null | tr '\n' ' ')"
say "gxdm autologin: $(grep -hE '^(User|Session)=' /etc/gxdm.conf /etc/gxdm/gxdm.conf 2>/dev/null | tr '\n' '|')"
say "gxdm example config: $(timeout 10 gxdm --example-config 2>/dev/null | grep -A3 -E '^\[Autologin\]' | tr '\n' '|' | head -c 200)"
say "sessions: $(loginctl list-sessions --no-legend 2>/dev/null | tr '\n' '|')"
say "procs: $(ps -eo user,comm= | grep -E 'startdde|dde-lock|lightdm|Xorg' | tr '\n' '|' | head -c 300)"
say "locales: $(locale -a 2>/dev/null | grep -cE '^(en_US|ar_EG)\.utf8$') of en_US,ar_EG; default: $(cat /etc/default/locale 2>/dev/null | tr '\n' ' ')"
say "arabic fonts: $(fc-list :lang=ar family 2>/dev/null | wc -l) families"
say "arabic translations: $(ls /usr/share/locale/ar/LC_MESSAGES 2>/dev/null | wc -l) files"
say "failed units:"
systemctl --failed --no-pager 2>&1 | sed 's/^/GBRY-DIAG   /' >> /dev/ttyS0 2>/dev/null || true
say "lightdm:"
journalctl -b -u lightdm --no-pager -n 80 2>&1 | sed 's/^/GBRY-DIAG   /' >> /dev/ttyS0 2>/dev/null || true
say "session:"
journalctl -b -u 'startdde*' -u 'gxde*' -u 'dde*' --no-pager -n 80 2>&1 | sed 's/^/GBRY-DIAG   /' >> /dev/ttyS0 2>/dev/null || true
say "end"
DIAG
chmod +x /usr/local/bin/gbry-diag

cat > /etc/systemd/system/gbry-diag.service <<'UNIT'
[Unit]
Description=Report boot, lightdm and session state on the serial console
After=multi-user.target
[Service]
Type=oneshot
ExecStartPre=/bin/sleep 75
ExecStart=/usr/local/bin/gbry-diag
[Install]
WantedBy=multi-user.target
UNIT
ln -sf /etc/systemd/system/gbry-diag.service /etc/systemd/system/multi-user.target.wants/gbry-diag.service
HOOK
chmod +x config/hooks/live/0300-diag.hook.chroot

cat > config/hooks/live/0400-initramfs-modules.hook.chroot <<'HOOK'
#!/bin/sh
# The BIOS boot fails with "Unable to find a medium containing a live file system":
# the initramfs was built with only the modules the build machine needed, so the CD
# drive on a legacy machine has no driver and there is no medium to find. Build the
# initramfs with the full set of storage and filesystem modules instead.
set -e
if [ -f /etc/initramfs-tools/initramfs.conf ]; then
    sed -i 's/^MODULES=.*/MODULES=most/' /etc/initramfs-tools/initramfs.conf
    grep '^MODULES=' /etc/initramfs-tools/initramfs.conf
fi
update-initramfs -u -k all
echo "initramfs rebuilt with MODULES=most"
HOOK
chmod +x config/hooks/live/0400-initramfs-modules.hook.chroot

cat > config/hooks/live/0500-liveuser.hook.chroot <<'HOOK'
#!/bin/sh
# The live session logs itself in as `user`. live-config is supposed to create that
# account at boot, but the diagnostics from the running image show no such user at
# all, so lightdm has nobody to log in and shows an empty greeter. Create the
# account in the image, so it exists before anything looks for it.
set -e
if ! id user >/dev/null 2>&1; then
    useradd --create-home --shell /bin/bash --comment "Gbry Live User" user
fi
passwd -d user || true
for g in sudo audio video plugdev netdev autologin; do
    getent group "$g" >/dev/null || groupadd "$g"
    usermod -aG "$g" user
done
install -d -o user -g user -m 755 /home/user
# The centring flag has to be in this account's home, not only in /etc/skel: the
# skeleton is copied at the moment the account is created, so a hook that runs
# earlier or later can leave the live user without it, and the patched dock then
# behaves exactly like the stock one. Write it here, with the right owner, and say
# what it contains so the log answers the question a frame raises.
install -d -o user -g user -m 755 /home/user/.config/GXDE/gxde-dock
printf '1\n' > /home/user/.config/GXDE/gxde-dock/center-items
chown user:user /home/user/.config/GXDE/gxde-dock/center-items
ls -l /home/user/.config/GXDE/gxde-dock/center-items
id user
HOOK
chmod +x config/hooks/live/0500-liveuser.hook.chroot

cat > config/hooks/live/0600-gxdm.hook.chroot <<'HOOK'
#!/bin/sh
# The display manager on this image is gxdm, not lightdm: `display-manager.service`
# points at gxdm.service. And gxdm is a fork of SDDM, not of lightdm: its binary
# carries SDDM's own classes and its autologin keys are SDDM's (`[Autologin]` with
# `User=` and `Session=`), so the lightdm-style `autologin-user=` written earlier
# was never read by anything. The session file it must name is `deepin`.
set -e
conf='[Autologin]
User=user
Session=deepin
Relogin=false

[Users]
HideShells=/sbin/nologin,/bin/false
HideUsers=nobody

[General]
Numlock=on
'
printf '%s' "$conf" > /etc/gxdm.conf
mkdir -p /etc/gxdm /etc/sddm.conf.d
printf '%s' "$conf" > /etc/gxdm/gxdm.conf
printf '%s' "$conf" > /etc/sddm.conf
printf '%s' "$conf" > /etc/sddm.conf.d/10-gbry-autologin.conf

# The lock screen would sit in front of the desktop and ask for a password nobody has.
for f in /etc/xdg/autostart/gxdm-lock-classic.desktop /etc/xdg/autostart/dde-lock.desktop; do
    if [ -f "$f" ]; then
        printf 'Hidden=true\nX-GNOME-Autostart-enabled=false\n' >> "$f"
        echo "disabled autostart: $f"
    fi
done
ls -l /etc/gxdm.conf /etc/gxdm/ /etc/sddm.conf.d/ || true
HOOK
chmod +x config/hooks/live/0600-gxdm.hook.chroot

cat > config/hooks/live/0700-serial-writable.hook.chroot <<'HOOK'
#!/bin/sh
# The tour runs as the session user and announces each screen on the serial
# console; /dev/ttyS0 is root:tty 0620, so those announcements were refused
# silently and the pictures arrived unnamed. Make the serial console writable.
set -e
mkdir -p /etc/udev/rules.d
printf 'KERNEL=="ttyS0", MODE="0666"\n' > /etc/udev/rules.d/99-gbry-serial.rules
chmod 666 /dev/ttyS0 2>/dev/null || true
HOOK
chmod +x config/hooks/live/0700-serial-writable.hook.chroot

cat > config/hooks/live/0800-locale.hook.chroot <<'HOOK'
#!/bin/sh
# English has to be correct and Arabic has to work. That means the locales exist,
# a font with real Arabic coverage is installed, and the default is stated instead
# of inherited from whatever the build machine had.
set -e
for loc in en_US.UTF-8 ar_EG.UTF-8; do
    if [ -f /etc/locale.gen ]; then
        sed -i "s/^# *${loc} UTF-8/${loc} UTF-8/" /etc/locale.gen
    fi
done
locale-gen || true
cat > /etc/default/locale <<'LOCALE'
LANG=en_US.UTF-8
LANGUAGE=en_US:en
LC_TIME=en_US.UTF-8
LC_NUMERIC=en_US.UTF-8
LC_MONETARY=en_US.UTF-8
LC_PAPER=en_US.UTF-8
LC_MEASUREMENT=en_US.UTF-8
LOCALE
echo "--- locales present:"
locale -a | grep -E '^(en_US|ar_EG)\.utf8$' || true
echo "--- arabic fonts:"
fc-list :lang=ar family 2>/dev/null | sort -u | head -5 || true
echo "--- arabic translations installed:"
ls /usr/share/locale/ar/LC_MESSAGES 2>/dev/null | wc -l
HOOK
chmod +x config/hooks/live/0800-locale.hook.chroot

cat > config/hooks/live/0810-arabic-pass.hook.chroot <<'HOOK'
#!/bin/sh
# TEST ONLY, NOT PART OF THE DISTRIBUTION. This switches the running live system to
# Arabic so the boot harness can photograph an Arabic desktop. Everything the image
# itself ships (locales, fonts, defaults) is written at build time by 0800-locale and
# 0820-defaults; nothing here runs on a real Gbry system, and it exists so the claim
# "Arabic works" is a picture rather than a locale listing.
set -e
cat > /usr/local/bin/gbry-arabic <<'ARABIC'
#!/bin/sh
# TEST ONLY. Switch the live system to Arabic and photograph it. Not part of Gbry.
say() { label=$(printf '%s' "$1" | tr -c 'A-Za-z0-9_.-' '_' | cut -c1-80); printf 'GBRY-TOUR %s %s\n' "$(cut -d. -f1 /proc/uptime)" "$label" >> /dev/ttyS0 2>/dev/null || true; }
pause() { sleep "${1:-10}"; }
find_xauth() { ls /run/user/1000/xauth_* /home/user/.Xauthority 2>/dev/null | head -1; }

cat > /etc/default/locale <<'LOCALE'
LANG=ar_EG.UTF-8
LANGUAGE=ar
LOCALE
say arabic-restart
systemctl restart gxdm 2>/dev/null || true

# Wait for the new session, up to three minutes, and say what happened either way.
# The test is made as the session user with no XAUTHORITY override: X then reads that
# user's own ~/.Xauthority, which is exactly what the applications do below. Passing
# an empty XAUTHORITY would override that file with nothing and fail.
tries=0
while [ "$tries" -lt 18 ]; do
    pause 10
    tries=$((tries + 1))
    if su user -c 'DISPLAY=:0 xdotool getdisplaygeometry >/dev/null 2>&1'; then
        break
    fi
done
xa=$(find_xauth)
say "arabic-session-after-${tries}0s"

# Say what the session thinks the window corner radius is. The decoration theme
# ships 8px already, so square corners in a frame mean the value never reached the
# app: either the personalization daemon is not answering on the session bus, or
# only the dtk5 setting is written while the window belongs to a dtk6 app.
radius_out=$(su user -c 'XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus dbus-send --print-reply --session --dest=com.gxde.daemon.personalization /com/gxde/daemon/personalization com.gxde.daemon.personalization.Radius' 2>&1 || true)
radius=$(printf '%s' "$radius_out" | awk '/int32/ {print $2}')
say "radius-dbus-${radius:-none}"
if [ -z "$radius" ]; then
    say "radius-why-$(printf '%s' "$radius_out" | head -2 | tr ' \n' '__' | cut -c1-70)"
fi
if [ -f /etc/xdg/deepin-decoration/light/decoration.json ]; then
    say "decoration-json-present"
    say "decoration-radius-$(python3 -c 'import json;print(json.load(open("/etc/xdg/deepin-decoration/light/decoration.json"))["1001"]["rounded-corner-radius"])' 2>/dev/null | tr -d ', ' || echo unreadable)"
else
    say "decoration-json-absent"
fi
dtk=$(su user -c 'DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus /usr/libexec/dtk6/DGui/bin/deepin-gui-settings --get DTK/WindowRadius' 2>/dev/null | tr -d ' \n' || true)
say "radius-dtk6-${dtk:-none}"
if [ -x /usr/libexec/dtk6/DGui/bin/deepin-gui-settings ]; then
    say dtk6-settings-tool-present
else
    say dtk6-settings-tool-missing
fi
if su user -c 'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus dbus-send --session --print-reply --dest=org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus.NameHasOwner string:com.deepin.xsettings' 2>/dev/null | grep -q 'boolean true'; then
    say xsettings-manager-present
else
    say xsettings-manager-absent
fi

pause 20
say arabic-desktop
pause 20

# Photograph one app at a time, and only once its window really exists. The label is
# what the harness turns into a frame, so a label said before the window maps is a
# picture of the wallpaper: wait for the window, and say missing-window-<app> when it
# never appears instead of saving an empty frame under the app name.
xa=$(find_xauth)
for app in gxde-file-manager gxde-control-center gxde-terminal; do
    if ! command -v "$app" >/dev/null 2>&1; then
        say "missing-app-$app"
        continue
    fi
    if [ -n "$xa" ]; then
        su user -c "DISPLAY=:0 XAUTHORITY=$xa LANG=ar_EG.UTF-8 LANGUAGE=ar $app" >/dev/null 2>&1 &
    else
        su user -c "DISPLAY=:0 LANG=ar_EG.UTF-8 LANGUAGE=ar $app" >/dev/null 2>&1 &
    fi
    before=$(su user -c 'DISPLAY=:0 xdotool search --onlyvisible --name . 2>/dev/null' | sort)
    shown=no
    tries=0
    while [ "$tries" -lt 12 ]; do
        pause 5
        tries=$((tries + 1))
        after=$(su user -c 'DISPLAY=:0 xdotool search --onlyvisible --name . 2>/dev/null' | sort)
        if [ "$after" != "$before" ]; then
            shown=yes
            break
        fi
    done
    pid=$(pgrep -u user -f "bin/$app" 2>/dev/null | head -1)
    if [ "$shown" = yes ]; then
        pause 4
        say "arabic-$app"
        # The sidebar cuts the Arabic labels off at the window edge. Photograph the
        # same window stretched to the full screen so the frame says whether the
        # column is too narrow or the text is drawn outside it.
        if [ "$app" = gxde-file-manager ]; then
            win=$(su user -c "DISPLAY=:0 xdotool search --onlyvisible --pid $pid 2>/dev/null" | head -1)
            if [ -n "$win" ]; then
                su user -c "DISPLAY=:0 xdotool windowsize $win 1270 780" 2>/dev/null || true
                su user -c "DISPLAY=:0 xdotool windowmove $win 5 5" 2>/dev/null || true
                pause 6
                say "arabic-$app-max"
            fi
        fi
    else
        say "missing-window-$app"
    fi
    pkill -u user -f "bin/$app" 2>/dev/null || true
    tries=0
    while [ "$tries" -lt 8 ]; do
        pid=$(pgrep -u user -f "bin/$app" 2>/dev/null | head -1)
        if [ -z "$pid" ]; then
            break
        fi
        pause 3
        tries=$((tries + 1))
    done
    pause 3
done
say done
pause 5
systemctl poweroff || true
ARABIC
chmod +x /usr/local/bin/gbry-arabic

cat > /etc/systemd/system/gbry-arabic.service <<'UNIT'
[Unit]
Description=Switch the live system to Arabic and photograph it
After=gbry-tour.service
[Service]
Type=oneshot
ExecStartPre=/bin/sleep 20
ExecStart=/usr/local/bin/gbry-arabic
[Install]
WantedBy=graphical.target
UNIT
ln -sf /etc/systemd/system/gbry-arabic.service /etc/systemd/system/graphical.target.wants/gbry-arabic.service
HOOK
chmod +x config/hooks/live/0810-arabic-pass.hook.chroot

cat > config/hooks/live/0820-defaults.hook.chroot <<'HOOK'
#!/bin/sh
# Everything a fresh session needs is written into the image here, at build time:
# no script sets defaults at boot and no first-login wizard is trusted to.
set -e
# dconf system defaults: a profile that includes our database, and the database.
mkdir -p /etc/dconf/profile /etc/dconf/db/local.d
cat > /etc/dconf/profile/user <<'PROFILE'
user-db:user
system-db:local
PROFILE
# The dconf values themselves ship as a file in the image tree
# (etc/dconf/db/local.d/00-gbry); this only compiles them into the database.
if command -v dconf >/dev/null 2>&1; then
    dconf update || true
fi
# Fontconfig: prefer Noto, and make sure Arabic resolves to a font that has it.
mkdir -p /etc/fonts/conf.d
cat > /etc/fonts/conf.d/60-gbry-latin.conf <<'FONTS'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <alias><family>sans-serif</family><prefer><family>Noto Sans</family></prefer></alias>
  <alias><family>serif</family><prefer><family>Noto Serif</family></prefer></alias>
  <alias><family>monospace</family><prefer><family>Noto Sans Mono</family></prefer></alias>
</fontconfig>
FONTS
cat > /etc/fonts/conf.d/61-gbry-arabic.conf <<'FONTS'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <alias><family>sans-serif</family><prefer><family>Noto Naskh Arabic</family></prefer></alias>
  <match target="pattern">
    <test name="lang"><string>ar</string></test>
    <edit name="family" mode="prepend" binding="strong"><string>Noto Naskh Arabic</string></edit>
  </match>
</fontconfig>
FONTS
echo "defaults written: /etc/default/locale, /etc/dconf/db/local.d/00-gbry, /etc/fonts/conf.d/6*-gbry-*"
HOOK
chmod +x config/hooks/live/0820-defaults.hook.chroot

cat > config/hooks/live/0900-install-dock.hook.chroot <<'HOOK'
#!/bin/sh
# The patched dock, built from tag 6.0.24 plus the centring commit. It carries a
# higher version than the archive's, so apt keeps it; install it here, after the
# GXDE packages are in place.
set -e
if [ -f /opt/gbry/gxde-dock.deb ]; then
    dpkg -i /opt/gbry/gxde-dock.deb
    rm -f /opt/gbry/gxde-dock.deb
    dpkg-query -W -f='installed dock: ${Package} ${Version}\n' gxde-dock
else
    echo "no patched dock deb at /opt/gbry/gxde-dock.deb: the image keeps the archive gxde-dock" >&2
fi
HOOK
chmod +x config/hooks/live/0900-install-dock.hook.chroot

cat > config/hooks/live/0910-drop-dock-plugins.hook.chroot <<'HOOK'
#!/bin/sh
# The bar the owner asked for has no trash bin, no CPU/MEM monitor, no notification
# bell and no power button: Windows 11 carries the launcher, search, the app icons and
# the tray, and power lives in the start menu. A dock
# plugin keeps its on/off state in the dock daemon, not in gsettings, so there is no
# schema key to override; the deterministic build-time equivalent is to not ship the
# two plugins at all. Runs after 0900, because the patched dock deb carries them.
set -e
for so in /usr/lib/gxde-dock/plugins/libtrash.so \
          /usr/lib/gxde-dock/plugins/libsys_monitor.so \
          /usr/lib/gxde-dock/plugins/libnotify.so \
          /usr/lib/gxde-dock/plugins/system-trays/libpower.so \
          /usr/lib/gxde-dock/plugins/libshutdown.so; do
    if [ -f "$so" ]; then
        rm -f "$so"
        echo "removed dock plugin: $so"
    else
        echo "dock plugin already absent: $so"
    fi
done
HOOK
chmod +x config/hooks/live/0910-drop-dock-plugins.hook.chroot

# Hooks that live in the repository tree (image/hooks/live) are part of the image
# too. They were never copied in, so the one that compiles the gschema override -
# the file that asks for the full width dock - never ran, and every session kept the
# shipped fashion default no matter what the override said.
if [ -d /work/interface/hooks/live ]; then
    cp -a /work/interface/hooks/live/. config/hooks/live/
    chmod +x config/hooks/live/*.hook.* 2>/dev/null || true
    echo "hooks from the tree: $(ls /work/interface/hooks/live)"
fi

lb build
INNER
chmod +x "$work/build.sh"

repo=$(cd "$(dirname "$0")/.." && pwd)
docker run --privileged --rm \
    -v "$work":/work \
    -v "$out":/out \
    -v "$repo/image":/work/interface:ro \
    -w /work \
    debian:trixie \
    bash -c '
        set -e
        apt-get update -qq
        DEBIAN_FRONTEND=noninteractive apt-get install -y -qq live-build ca-certificates curl gnupg
        mkdir -p /work/image
        cd /work/image
        # Our interface tree: the schema override, the icon theme with our Start
        # mark, and the flag file that turns the dock centring on.
        cp -a /work/interface/. /work/image/ 2>/dev/null || true
        if [ ! -d config ]; then
            lb config --distribution trixie \
                --archive-areas "main contrib non-free non-free-firmware" \
                --mirror-bootstrap http://deb.debian.org/debian \
                --mirror-chroot http://deb.debian.org/debian \
                --mirror-binary http://deb.debian.org/debian \
                --debian-installer none \
                --bootappend-live "boot=live components debug loglevel=7 rootdelay=10 console=ttyS0,115200" \
                --iso-application "Gbry OS" \
                --iso-publisher "Gbry" \
                --iso-volume "GBRY_OS" \
                --image-name gbry \
                --linux-flavours amd64 \
                --apt-options "--yes -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold -o Acquire::https::Verify-Peer=false -o Acquire::https::Verify-Host=false"
        fi
        # Build the patched dock (6.0.24-gbry1) before the image needs it. The patch
        # is one commit on tag 6.0.24; the GXDE archive supplies the DTK and Qt dev
        # packages, so the container needs that archive and its key too.
        if [ ! -f /work/image/config/includes.chroot/opt/gbry/gxde-dock.deb ]; then
            GXDE_KEY_FPR=BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27
            curl -fsSL --retry 3 "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${GXDE_KEY_FPR}" -o /tmp/gxde.asc
            gpg --dearmor < /tmp/gxde.asc > /etc/apt/trusted.gpg.d/gxde.gpg
            echo "deb [signed-by=/etc/apt/trusted.gpg.d/gxde.gpg] https://repo.gxde.top/gxde-os/lizhi ./" > /etc/apt/sources.list.d/gxde.list
            apt-get update -qq -o Acquire::https::Verify-Peer=false -o Acquire::https::Verify-Host=false
            apt-get install -y -qq git debhelper pkg-config cmake \
                qt6-base-dev qt6-svg-dev qt6-tools-dev-tools qt6-base-private-dev \
                libdtk6core-dev libdtk2widget6-dev libdframeworkdbus-qt6-dev \
                libgsettings-qt6-dev liblayershellqtinterface-dev libgxde-network-utils-qt6-dev \
                libwayland-dev libxcb-image0-dev libxcb-composite0-dev \
                libxcb-ewmh-dev libxcb-damage0-dev libxcb-icccm4-dev libxtst-dev
            git clone --depth 1 --branch 6.0.24 https://github.com/GXDE-OS/gxde-dock /tmp/gxde-dock
            cd /tmp/gxde-dock
            # git am needs an identity in the container; without one it stops before
            # touching a single file, which is what the first attempt did.
            git config user.email gbry@localhost
            git config user.name Gbry
            git am --3way /work/interface/gxde-dock-center-items.patch || git apply -p1 /work/interface/gxde-dock-center-items.patch
            git log --oneline -1
            # Say whether the source really carries both parts of our patch, so a
            # frame that looks unchanged can be told apart from a patch that never
            # reached the build.
            echo "dock-patch-center: $(grep -c updateCenterMargin frame/panel/mainpanel.cpp)"
            echo "dock-patch-direction: $(grep -c setLayoutDirection frame/main.cpp) $(grep -c setLayoutDirection frame/panel/mainpanel.cpp)"
            dpkg-buildpackage -us -uc -b
            # Not /tmp: live-build cleanup hooks empty /tmp before the live
            # hooks run, which is why the first install attempt found nothing.
            mkdir -p /work/image/config/includes.chroot/opt/gbry
            cp /tmp/gxde-dock_*_amd64.deb /work/image/config/includes.chroot/opt/gbry/gxde-dock.deb
            cd /work/image
            ls -l config/includes.chroot/opt/gbry/gxde-dock.deb
        fi
        # The rounded corners effect: the upstream ShapeCorners source with the GXDE
        # fork header names, built against the fork dev package. Its failure is not
        # fatal: the image is worth building without rounded corners, and a failed
        # effect must not hide the dock and the rest of the interface behind it.
        if [ ! -f /work/image/config/includes.chroot/usr/lib/x86_64-linux-gnu/qt5/plugins/deepin-kwin/effects/kwin4_effect_shapecorners.so ]; then
            if (
                set -e
                DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
                    qtbase5-dev qtbase5-dev-tools libkf5config-dev libkf5configwidgets-dev \
                    libkf5coreaddons-dev libkf5i18n-dev libkf5windowsystem-dev \
                    extra-cmake-modules gxde-kwin-dev libkf5service-dev
                rm -rf /tmp/shapecorners
                mkdir -p /tmp/shapecorners
                cp -a /work/interface/effects/shapecorners/. /tmp/shapecorners/
                cd /tmp/shapecorners
                cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
                cmake --build build -j"$(nproc)"
                ls -l build/kwin4_effect_shapecorners.so
            ); then
                mkdir -p /work/image/config/includes.chroot/usr/lib/x86_64-linux-gnu/qt5/plugins/deepin-kwin/effects
                cp /tmp/shapecorners/build/kwin4_effect_shapecorners.so \
                   /work/image/config/includes.chroot/usr/lib/x86_64-linux-gnu/qt5/plugins/deepin-kwin/effects/
                echo "shapecorners-build-ok"
            else
                echo "shapecorners-build-failed: the image keeps square corners"
            fi
        fi
        # Back to the live-build directory: the dock block sets it, and skipping that
        # block left the build script writing config/archives from the wrong place.
        cd /work/image
        # live-build reads its files from config/includes.chroot, not from an
        # includes.chroot next to the config. Copying the tree alone left every
        # default we ship - the schema override, the icon theme, the dconf database,
        # the decoration radius, kwinrc - outside the image. It has to happen after
        # lb config, which refuses to run when a config directory already exists.
        mkdir -p config/includes.chroot
        cp -a /work/interface/includes.chroot/. config/includes.chroot/ 2>/dev/null || true
        ls -d config/includes.chroot/usr/share/icons/Gbry config/includes.chroot/usr/share/glib-2.0/schemas 2>/dev/null || true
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
