# live-build

## The problem

live-build runs in stages, and the order decides what exists when. Most of the
build failures in this project came from putting a file where it was read too late.

## The order, as measured from our own build log

    lb bootstrap            debootstrap: the base system
    lb chroot_prep          preparation
    lb chroot_apt           /etc/apt/apt.conf, /etc/apt/sources.list
    lb chroot_archives      writes config/archives/*.list.chroot and runs apt update
    lb chroot_install-packages
    lb chroot_hooks         runs config/hooks/live/*.hook.chroot
    lb binary_*             the image, squashfs, the ISO

`config/includes.chroot` is copied in during the chroot stage, after the first
`apt update`. `config/includes.bootstrap` and bootstrap hooks do not run at all in
this version.

## The right fix

- Anything the **first chroot `apt update`** needs goes in `config/archives/`
  (sources lists, pin files). Nothing else is in place that early.
- Anything that needs packages installed goes in a **chroot hook**
  (`config/hooks/live/NNNN-name.hook.chroot`), numbered so the order is explicit.
- Keep `--apt-options` non-interactive: live-build's default includes `--yes`, and
  setting `--apt-options` at all replaces that default, so `--yes` must be spelled
  out again. Add `-o Dpkg::Options::=--force-confdef -o
  Dpkg::Options::=--force-confold` or a conffile question will abort the build.
- Find the ISO with `ls`; `--image-name` decides its filename.

## The mistake we keep making

Putting a file in `config/includes.chroot` and assuming it is there when apt first
runs. It is not, and the failure looks like something else entirely: apt reports
"unable to locate package" or "is not signed", not "your file was copied too late".

## How to verify

`grep -nE 'lb (bootstrap|chroot|binary)' run.log` shows the real order for that run.
Then check the thing you installed exists at the moment it is used, by having the
hook print what it wrote.
