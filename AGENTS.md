# Gbry: workspace briefing

Everything an AI assistant needs to work in this repository, in one file. Read it
before touching anything. It is kept current by whoever last worked here, and its
"State right now" section is the truth about where the build actually stands.

## 1. What this is

**Gbry** (pronounced "gabry") is a Linux distribution: a Debian 13 (`trixie`) live
image carrying the Deepin desktop environment, with our own name, branding,
installer and defaults.

- Repository: `mohamedalgepry/gbry-os` (default branch `main`).
- Owner: Mohamed algepry.
- The image is built from this repository and nowhere else. No hand-made chroots,
  no "it worked on my machine": every claim about the image comes from a build that
  ran in CI and a machine that booted the result.

Two things this project is **not**:

- It is not Ubuntu. There is no Ubuntu base, no `apt` sources pointing at Ubuntu,
  no Ubuntu packages, no `snap`. Gbry is Debian.
- It is not a remix of Deepin's own distribution. The desktop comes from GXDE (see
  below), which is a third-party continuation of the Deepin desktop built for
  Debian 13. Do not describe Gbry as "Deepin 25" or as an official Deepin product.

## 2. Decisions already made (do not reopen without the owner)

| Decision | Why |
| --- | --- |
| Base is Debian 13 `trixie` | Chosen by the owner. Everything else follows from it. |
| Desktop comes from the GXDE archive `https://repo.gxde.top/gxde-os/lizhi` | Debian 13 does not ship the Deepin desktop. It ships the Deepin *applications* (`deepin-terminal`, `deepin-image-viewer`, `dde-calendar`, the icon themes) but not `dde-daemon`, `startdde`, `dde-dock`, `dde-launcher`, `dde-desktop` or `dde-control-center`, and there is no `dde` metapackage in `trixie` or in `sid`. Verified against the Debian package indexes, not from memory. |
| The GXDE archive is pinned, not trusted wholesale | It carries 183 package names Debian also ships, 178 of them at a different version. `grub-common` and `grub-efi-amd64` come as `3:2.12-1deepin20`, whose epoch outranks Debian's `2.12-9+deb13u4`, and `calamares` and `ffmpeg` also differ. Without a pin, apt takes the highest version and silently swaps Debian's boot loader for Deepin's fork. The pin lives in `config/archives/gxde.pref.chroot` (see `ci/build-iso.sh`). |
| The archive's signing key is imported, not skipped | Key fingerprint `BCC6 D7F0 7130 C0FA 3266 9066 FD6E EA1F 20CD 4B27`, uid `gfdgd_xi <3025613752@qq.com>`. It is fetched from Ubuntu's keyserver, not from the archive it signs, and the build refuses to continue if the fingerprint does not match. GXDE's own instructions add the archive with `trusted=true` and publish no key; the key was cross-checked against the email that signs GXDE's git commits. |
| No KDE | Upstream GXDE documentation says installing KDE alongside GXDE breaks the desktop. |
| The owner's emblem stays as it is | Owner decision, 19 December 2026: it is his own mark. Never redraw, restyle or replace it; the wordmark is the text "Gbry" beside it, never inside it. Assets and their provenance are in `branding/README.md`. |
| Calamares for the installer | Standard, configurable, and its branding module is how the installer will look like Gbry. |

## 3. Rules of work

1. **One step at a time.** Make the smallest change that can be tested, test it,
   report it. Do not bundle "and also" changes into the same commit.
2. **Proof, not adjectives.** A step is done when there is a build log line, a
   package version, or a boot frame that shows it. "Should work", "looks fine" and
   "the job is green" are not proof. A green job that produced no ISO is a failure
   with better manners.
3. **Open the picture.** When the image boots, open the frames and look at them.
   A frame that is one flat colour, or 640x480 text, means the desktop never
   started, whatever the log says. Never report a desktop you have not seen.
4. **Never push to `main` from an assistant's own initiative.** Branch, commit,
   push the branch, open a pull request. The owner merges. The only exception is a
   human explicitly asking for a direct push in that conversation.
5. **Never delete anything**: no files, no branches, no tags, no repositories, no
   releases, no CI artifacts still inside their retention. If something looks
   unused, say so and leave it.
6. **Never force-push** and never rewrite pushed history.
7. **Do not touch** the repositories `moalgebry-os` and `moalgebry-os-legacy`.
   They are an earlier Ubuntu attempt and its archive, frozen on purpose.
8. **Do the heavy work in CI.** The owner has a small network connection. Builds,
   downloads and ISO work belong on GitHub Actions runners; a laptop only needs
   `git push` and `git pull`.
9. **No build outputs in git**: no ISOs, no `build/`, no `dist/`, no `.deb` files.
   `.gitignore` covers them; keep it that way.
10. **Say what you changed and why** in the commit message, and what was wrong
    before it. "fix build" is not a commit message.

## 4. State right now

This section is updated whenever a step finishes. Read it first, trust it last:
verify with `git log` and with the newest CI run before building on it.

- **The ISO builds.** `gbry-amd64.hybrid.iso`, 3,077,963,776 bytes, from commit
  `8023e21`. The archive key was installed and the archive verified against it
  during that build ("gxde archive verified against its key"). The pin held:
  `grub-common` and `ffmpeg` are Debian's, not Deepin's forks.
- **Nothing has booted to a desktop yet.** Both firmware runs reached the live
  image's own boot menu and stayed there for the whole 20 minute window, because
  nothing pressed Enter: the harness only took pictures. Fixed by making the
  harness send Enter through QMP (`ci/boot-iso.py`). The next run says whether the
  desktop comes up.
- **Proven:** in CI, inside the build chroot, `gxde-desktop 2026.10.04` and its
  dependency set (`gxde-desktop-panel`, `gxde-launcher`, `gxde-control-center`,
  `startgxde`, `deepin-daemon`, `gxde-session-ui`, `lightdm`) unpack and configure
  from the GXDE archive on top of Debian 13. The apt pin held: Debian's `grub` and
  `ffmpeg` were not replaced by the Deepin forks.
- **Not proven:** that the ISO builds end to end, that it boots, and that the
  desktop comes up. No frame of a running Gbry desktop exists.
- **Known failure being worked:** `gxde-source` (a dependency of `gxde-desktop`)
  ships `/etc/apt/sources.list.d/gxde.list`, the same path this repository
  generates, so `dpkg` stopped at an interactive conffile prompt and the install
  aborted. Fixed by making apt run dpkg non-interactively (`--force-confdef`,
  `--force-confold`), which keeps this repository's verified source file.
- **Stage order, measured from the build log** (do not guess this again):
  `lb chroot_archives` writes `/etc/apt/sources.list.d/gxde.list` and runs
  `apt update` immediately, and that happens before `chroot_hooks` run and before
  `config/includes.chroot` is copied in. A bootstrap hook does not run at all in
  this live-build version. So nothing from `config/` except `config/archives/` can
  be in place for that first update.
- **How the key is handled now:** the sources file is `[trusted=true]` for the
  build only, and a chroot hook (`0003-gxde-verify.hook.chroot`) installs the key
  from Ubuntu's keyserver, checks the fingerprint, rewrites the sources file to
  `signed-by=/etc/apt/trusted.gpg.d/gxde.gpg`, and re-runs `apt update`. If the
  archive does not verify, that hook fails the build. The image therefore carries
  the key and does not trust the archive blindly.
- **Caveat to keep in mind:** the GXDE archive's TLS certificate does not verify
  from inside the build chroot, so the build switches off transport verification
  for that one host (`Acquire::https::repo.gxde.top::Verify-Peer false`). Package
  integrity still rests on the archive's signature and the imported key. Do not
  quietly extend that switch to other hosts, and revisit it before a release.

## 5. Next steps, in order

1. **Get an ISO out.** Push, watch the run, read the failing step's log if it
   fails. No new features until an ISO file exists.
2. **Prove it boots to a desktop.** Boot under BIOS, then under UEFI, open the
   frames, confirm a Deepin panel and wallpaper are on screen, and keep the frames
   as evidence.
3. **Brand it.** ISO volume name and application string `Gbry`, boot splash and
   Plymouth theme, wallpaper, the Gbry icon and logo, the login greeter. Keep the
   autologin for now: a live image that logs itself in shows the desktop without
   anyone typing.
4. **Installer.** Calamares with Gbry branding: a display manager list that names
   the session, `mount.conf` so `/proc`, `/sys` and `/dev` are mounted before
   `grub-install`, and the packages module pointed at the right package list.
   Calamares 3.3 refuses to run with any of those missing.
5. **Welcome window.** A first-login window in Arabic and English: what Gbry is,
   where the settings are, how to get help.
6. **Fingerprint support.** `fprintd` and the PAM wiring, plus a settings entry,
   so a supported reader can be used for login and `sudo`.
7. **Release.** Versioned ISO, checksums, a short release note that says what is
   based on Debian 13 and what comes from GXDE.

## 6. Repository layout

    ci/build-iso.sh        builds the ISO with Debian's live-build in a container
    ci/boot-iso.py         boots the ISO under QEMU and photographs the boot
    .github/workflows/     runs build and boot on every push, keeps the frames
    README.md              the short version, for people
    AGENTS.md              this file

`ci/build-iso.sh` generates the live-build `config/` tree at build time, so the
sources list, the apt pin, the hooks and the package list all live inside that
script. If you change packaging behaviour, change it there and say why.

## 7. Commands

Build (needs Docker; 20 to 40 minutes, mostly downloading):

    bash ci/build-iso.sh dist build

Boot the result and photograph it (needs `qemu-system-x86`, `ovmf`, `python3-pil`):

    GBRY_CI_FIRMWARE=bios python3 ci/boot-iso.py dist/*.iso frames-bios
    GBRY_CI_FIRMWARE=uefi python3 ci/boot-iso.py dist/*.iso frames-uefi

Start the workflow by hand instead of building locally:

    gh workflow run build-iso.yml

Read a run's log and artifacts:

    gh run list --limit 5
    gh run view <run-id> --log
    gh run download <run-id> -n frames

`frames*/boot-frames.txt` lists every frame with its second since power-on;
`frames*/serial.log` is the guest's console.

## 8. Traps already paid for

- `apt` in this build is non-interactive because of `--apt-options "--yes ..."`.
  Overriding `--apt-options` at all replaces live-build's default, so `--yes` must
  be spelled out again or apt stops at `Do you want to continue? [Y/n]`.
- `dpkg` conffile prompts also stop a build. Pass `--force-confdef` and
  `--force-confold` through apt.
- `config/includes.chroot`, `config/includes.bootstrap` and hooks are all copied
  too late for anything the first chroot `apt update` needs. Only
  `config/archives/` is in place then. Anything else has to be done by a chroot
  hook after the package install.
- `lb config --image-name` decides the ISO's file name. Find the ISO with `ls`
  instead of hard-coding a name.
- A missing signing key does not fail loudly: apt falls back to the unsigned
  `Packages` file and then reports every package as "unable to locate". Read the
  `W:` and `E:` lines above the failure, not just the last one.
- The `plymouth: label-pango.so is missing` warning is noise for now; the splash
  is a later step.
- Calamares 3.3 fails with "Bad backend" when a module is enabled without its
  config, and with an empty display manager list.

## 9. How to report work

Short, in this order:

1. What changed, in one or two sentences, with the commit hash.
2. The evidence: the log lines or the frame paths that show it, quoted exactly.
3. What is still unproven, said plainly.
4. The next step.

Never present a plan as a result. If a step failed, the first line says it failed.

## 10. Open questions for the owner

- Should the image ship GXDE's own extra packages (`gxde-desktop-extra`,
  `spark-store`, `aptss`), or only what the desktop needs to run?
- Default language and keyboard layout on the live image: Arabic first, or English
  with Arabic available?
- Which fingerprint readers matter, so that `fprintd` support is tested on
  something real rather than installed hopefully.
