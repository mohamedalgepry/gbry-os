# apt pinning: Debian against GXDE

## The problem

The GXDE archive carries package names Debian also ships, and some of its versions
are higher. `grub-common` and `grub-efi-amd64` come as `3:2.12-1deepin20`; the
epoch `3:` outranks Debian's `2.12-9+deb13u4` no matter what follows it. Without a
pin, apt installs Deepin's boot loader fork into a Debian image, and the only
symptom is a machine that does not boot.

Measured: 183 shared package names, 178 of them at a different version, including
`calamares` (3.4.2 against Debian's 3.3.14) and `ffmpeg`.

## The right fix

`config/archives/gxde.pref.chroot` (generated in `ci/build-iso.sh`):

    Package: *
    Pin: origin "repo.gxde.top"
    Pin-Priority: 100

    Package: dde-* dtk* libdtk* libdde* deepin-* gxde-* startdde startgxde
    Pin: origin "repo.gxde.top"
    Pin-Priority: 990

The catch-all pin keeps the archive below Debian's default (500) so it only wins
where nothing else provides the package; the second stanza lifts the desktop
families above Debian so GXDE's own components are installed from GXDE.

## The mistake we keep making

Adding a package to the list and letting the pin decide silently. Every build prints
`grub-common -> ... (candidate ...)` lines from the `0005-report-pinning` hook for
exactly this reason: read them.

## How to verify

In the build log: `grep -E '^(grub-common|grub-efi-amd64|calamares|ffmpeg|dde-daemon|startdde) ->'`.
Debian versions for grub, ffmpeg and calamares; GXDE for the desktop families. If
`grub-efi-amd64` shows `3:2.12-1deepin20`, stop: the pin is not working.
