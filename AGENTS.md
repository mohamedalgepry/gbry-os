# Working in this repository

Read this before touching anything. It is the whole briefing for an AI assistant
working on this project, and it is kept current by the agent that owns the build.

## What this project is

Gbry OS: a Debian 13 (`trixie`) live image with the Deepin desktop, our own
branding and installer, built from this repository.

Debian 13 does **not** contain the Deepin desktop. It ships the Deepin
applications (`deepin-terminal`, `deepin-image-viewer`, `dde-calendar`, the icon
themes) but not `dde-daemon`, `startdde`, `dde-dock`, `dde-launcher`,
`dde-desktop` or `dde-control-center`, and there is no `dde` metapackage in trixie
or in sid. The desktop components come from the GXDE archive for Debian 13:

    deb [signed-by=/etc/apt/trusted.gpg.d/gxde.gpg] https://repo.gxde.top/gxde-os/lizhi ./

GXDE is a third-party repository and a continuation of the Deepin desktop, not
the Deepin project's own build. Do not present it as upstream Deepin.

## Layout

    ci/build-iso.sh        builds the ISO with Debian's live-build, in a container
    ci/boot-iso.py         boots the ISO under QEMU and photographs the boot
    .github/workflows/     runs both on every push and keeps the frames
    README.md              the short version, for people

## The two commands that matter

Build (needs Docker; about 20-40 minutes, most of it downloading packages):

    bash ci/build-iso.sh dist build

Boot the result and photograph it (needs `qemu-system-x86`, `ovmf`, `python3-pil`):

    GBRY_CI_FIRMWARE=bios python3 ci/boot-iso.py dist/*.iso frames-bios

`frames-bios/boot-frames.txt` lists every frame with its second since power-on.
`frames-bios/serial.log` is the guest's console. A run that reached a desktop
stops on its own after three desktop-looking frames.

## Work on the CI, not on the laptop

The person this project belongs to has a small network connection. Anything that
downloads or builds belongs on GitHub Actions, which has the bandwidth and the
disposable machines:

- push a branch, or start the workflow by hand (`gh workflow run build-iso.yml`,
  or the "Run workflow" button in the Actions tab);
- read the result from the run's `frames` artifact;
- do not build ISOs, install packages, or pull large images on a local machine.

## Rules that are not negotiable

1. **Never push to `main`.** Work on a branch and open a pull request:
   `git switch -c ai/<short-topic>`, commit, `git push -u origin ai/<short-topic>`,
   then open the PR. A human or the owning agent reviews it.
2. **Never delete anything**: no files, no branches, no repositories, no releases.
   If something looks unused, say so instead of removing it.
3. **Never force-push**, never rewrite history that is already pushed.
4. **Do not touch the other repositories** `moalgebry-os` or
   `moalgebry-os-legacy`. They are a separate project, kept as an archive.
5. **Do not add build outputs to git**: no ISOs, no `build/`, no `dist/`, no
   downloaded packages. `.gitignore` covers them; keep it that way.
6. **Watch the archives.** The GXDE archive carries 183 package names Debian also
   ships, 178 of them at a different version, including `grub-common`,
   `grub-efi-amd64`, `calamares` and `ffmpeg`. The apt pin in
   `config/archives/gxde.pref.*` keeps Debian's versions for those and lets GXDE
   win only for its own desktop families. If you change it, say why in the PR and
   read the "report pinning" lines in the build log.
7. **A green job is not proof.** A frame with a desktop in it, or a serial log
   that says so, is proof. Open the picture before saying it works.
8. **Small, explained changes.** One reason per commit, and the commit message
   says what was wrong before it.

## If you are stuck

Write down what you ran, what you expected, and what happened, in the pull
request. A clear blocked note is worth more than a guess pushed to a branch.
