# Working in this repository

The briefing for anyone, human or AI, working on Gbry: what the project is, what
has already been decided, and the rules that are not open. Read it before touching
anything. What is being worked on right now, and what "finished" means for it,
lives in `PROMPT.md`; how work is audited lives in `REVIEW.md`.

## 1. What this is

**Gbry** is a Linux distribution: a Debian 13 (`trixie`) live image carrying the
Deepin desktop environment, with its own name, branding, installer and defaults.
The repository is `mohamedalgepry/gbry-os`; the default branch is `main`. The owner
is Mohamed algepry, and he is the only person who decides what Gbry is.

Two things it is not:

- **Not Ubuntu.** No Ubuntu base, no Ubuntu sources, no Ubuntu packages, no snap.
- **Not an official Deepin product.** The desktop comes from GXDE, a third-party
  continuation of the Deepin desktop built for Debian 13. Never describe Gbry as
  "Deepin 25" or as a Deepin release.

## 2. Decisions already made

Do not reopen these without the owner saying so.

| Decision | Why |
| --- | --- |
| Base is Debian 13 `trixie` | The owner's choice. Everything else follows from it. |
| Desktop comes from the GXDE archive `https://repo.gxde.top/gxde-os/lizhi` | Debian 13 does not ship the Deepin desktop: it has the Deepin applications but not `dde-daemon`, `startdde`, `dde-dock`, `dde-launcher`, `dde-desktop` or `dde-control-center`, and no `dde` metapackage in `trixie` or `sid`. Verified against the Debian package indexes. |
| The GXDE archive is pinned, not trusted wholesale | It carries 183 package names Debian also ships, 178 at a different version. `grub-common` and `grub-efi-amd64` come as `3:2.12-1deepin20`, whose epoch outranks Debian's, and `calamares` and `ffmpeg` differ too. Without a pin, apt takes the highest version and silently swaps Debian's boot loader for Deepin's fork. |
| The archive's signing key is imported, not skipped | Fingerprint `BCC6 D7F0 7130 C0FA 3266 9066 FD6E EA1F 20CD 4B27`, uid `gfdgd_xi <3025613752@qq.com>`, fetched from Ubuntu's keyserver rather than from the archive it signs, and the build refuses to continue on a mismatch. |
| No KDE | Upstream GXDE documentation says installing KDE alongside GXDE breaks the desktop. |
| The owner's mark stays exactly as it is | Owner decision, 19 December 2026. `branding/emblem.svg`, `branding/app-icon/` and every image derived from the emblem are never deleted, redrawn, restyled or replaced. The wordmark is the text "Gbry" **beside** the mark. Its md5 is `8a5607ad60e31becb3086ab5d8d79f0c`; check it before and after your work. |
| The lockup is Jost Light, wide spacing, white | Owner's pick, 20 December 2026, from three options. The word stays `#F2F7F8`, not the mark's cyan. |
| Calamares for the installer | Standard, configurable, and its branding module is how the installer will look like Gbry. |

## 3. Rules of work

1. **Every change goes on a branch, and `main` waits for the owner.** Nothing is
   merged into `main`, and no repository update of any kind happens, until he has
   seen the work itself and approved it. What you send is three things together:
   the branch, a picture or frame of the result, and the diff. His approval of the
   idea is not approval of the result.
2. **Never delete** a file, branch, tag, repository or artifact that is not yours.
   If something looks unused, say so and leave it.
3. **Never force-push** and never rewrite pushed history.
4. **Do not touch** `moalgebry-os` or `moalgebry-os-legacy`. They are an earlier
   Ubuntu attempt and its archive, frozen on purpose.
5. **No secrets** in the repository, in a commit message, or in a build log.
6. **Heavy work belongs on CI.** The owner's connection is small: build, download
   and boot on GitHub Actions; a laptop only needs `git push` and `git pull`.
7. **Proof, not adjectives.** A claim needs a frame you opened yourself, a log line
   or a measurement. A green job is not proof: read the step's `conclusion`, not
   its `status`.
8. **One step at a time**, one reason per commit, and the commit message says what
   was wrong before it.
9. **No build outputs in git**: no ISOs, no `build/`, no `dist/`, no `.deb` files.
10. **Skills live in `skills/`** — read the relevant file before working in its
    area.

## 4. Layout

    ci/build-iso.sh        builds the ISO with Debian's live-build, in a container
    ci/boot-iso.py         boots the ISO under QEMU, photographs it, names the frames
    .github/workflows/     runs build and boot on every push to main
    branding/              the owner's mark, the lockup, the app icon, backgrounds
    skills/                one file per area, written from mistakes already paid for
    AGENTS.md              this file: identity, decisions, rules
    PROMPT.md              the current assignment and the real state of the build
    REVIEW.md              how work here is audited, and the report format
    FIX.md                 the repair order for what is known to be broken
    README.md              the short version, for people

`ci/build-iso.sh` generates the live-build `config/` tree at build time, so the
sources list, the apt pin, the hooks and the package list all live inside it.

## 5. Commands

Build (needs Docker; 20 to 40 minutes, mostly downloading):

    bash ci/build-iso.sh dist build

Boot the result and photograph it (needs `qemu-system-x86`, `ovmf`, `python3-pil`):

    GBRY_CI_FIRMWARE=bios python3 ci/boot-iso.py dist/*.iso frames-bios
    GBRY_CI_FIRMWARE=uefi python3 ci/boot-iso.py dist/*.iso frames-uefi

Start a build on CI for a branch, and read it:

    gh workflow run build-iso.yml --ref <branch>
    gh run list --limit 5
    gh run view <run-id> --log
    gh run download <run-id> -n frames

`frames*/boot-frames.txt` lists every frame with its second since power-on;
`frames*/serial.log` is the guest's console; `frames*/tour-frames.txt` maps the
screens the in-image tour announced to the frames that show them.

## 6. Traps already paid for

1. **Stage order in live-build.** `lb chroot_archives` writes the archives and runs
   `apt update` immediately, before `chroot_hooks` and before
   `config/includes.chroot` is copied in; a bootstrap hook does not run at all in
   this version. Only `config/archives/` is in place at that moment.
2. **`--apt-options` replaces live-build's default.** Leaving out `--yes` makes apt
   stop at `Do you want to continue? [Y/n]` and abort.
3. **dpkg conffile prompts** stop a build: `gxde-source` ships
   `/etc/apt/sources.list.d/gxde.list`, the same path this repository generates, so
   `--force-confdef` and `--force-confold` are required.
4. **A missing signing key fails quietly**: apt falls back to the unsigned
   `Packages` file and reports every package as "unable to locate". Read the `W:`
   lines above the failure.
5. **The GXDE archive's certificate does not verify inside the build chroot**, so
   transport verification is off for that host only; integrity rests on the
   signature. Do not extend that to other hosts.
6. **A green job is not a boot.** The harness stops on a time limit as well as on
   success.
7. **The live image waits at its own boot menu**; the harness presses Enter through
   QMP. Without that, every boot test photographs a menu.
8. **lightdm autologin needs a session name that exists** in
   `/usr/share/xsessions/`; the archive's `startgxde` ships `deepin.desktop`, so the
   name is `deepin`. Debian does **not** require an `autologin` group; that is
   Ubuntu.
9. **`--image-name` decides the ISO filename.** Find the ISO with `ls`.
10. **A "success" step can be a skipped step.** Check `conclusion`.

## 7. How to report

Short, in this order: what changed with the commit hash; the evidence, quoted
exactly (log lines, frame paths); what is still unproven; the next step. Never
present a plan as a result, and if a step failed, the first line says so. The full
finding format is in `REVIEW.md`, section 4.
