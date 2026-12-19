# REVIEW.md: instructions for reviewing this project

You are reviewing **Gbry**, a Linux distribution built from this repository: a
Debian 13 base with the Deepin desktop (from the GXDE archive), our own branding
and installer. This file is the order of work for the review. It says what was
agreed, what the real state of each item is, how to check it, what counts as a
real error, how to report it, and what you may not touch.

Read `AGENTS.md` first: it is the briefing for working in this repository
(identity, decisions, rules, commands, traps). This file is the audit on top of it.

Be honest. A review that says "looks good" without evidence is worthless here, and
an inflated one is worse than none: the owner uses these reports to decide what
ships.

---

## 1. What was agreed, and its real state

Status words: **done** (there is evidence in a build or a frame), **partial**
(something exists but does not meet the agreement), **not started**, **blocked**
(something else has to happen first).

| # | Agreed | Real state | Evidence |
| --- | --- | --- | --- |
| 1 | Debian 13 (`trixie`) as the base, no Ubuntu anywhere | **done** | `ci/build-iso.sh` (`--distribution trixie`, mirrors `deb.debian.org`), and the live ISO's own boot menu says "Debian GNU/Linux none (trixie) amd64" |
| 2 | Deepin desktop from the GXDE archive for Debian 13 | **done** | Build log: `gxde-desktop 2026.10.04` configured; the UEFI boot frame `boot-117.png` of run `50538456843` shows the GXDE 25.5 greeter |
| 3 | apt pin so GXDE never replaces Debian's boot loader, ffmpeg or Calamares | **done** | Build log hook output: `grub-common -> 2.12-9+deb13u4`, `ffmpeg -> 7:7.1.6-0+deb13u1`, `calamares -> (none) (candidate 3.3.14-1)` |
| 4 | GXDE archive verified by its signing key, not blindly trusted | **done** | Build log: `gxde signing key installed: BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27` and `gxde archive verified against its key` |
| 5 | An ISO that boots to a working desktop | **partial** | UEFI reaches the GXDE login greeter (`boot-117.png`, run `50538456843`). **BIOS drops to a busybox initramfs shell** (`boot-479.png`, same run). Autologin into the desktop is being fixed |
| 6 | Autologin, so the live image shows the desktop without a password | **partial** | The first attempt guessed the session name and lightdm fell back to the greeter. The build hook now reads the name from `/usr/share/xsessions/*.desktop` (the archive's `startgxde` ships `deepin.desktop`, so the name is `deepin`, not `gxde`). Not yet proven by a frame |
| 7 | A picture of every screen from the running system | **not started** (mechanism built) | `config/hooks/live/0200-tour.hook.chroot` writes `/usr/local/bin/gbry-tour`; `ci/boot-iso.py` names frames from the guest's `GBRY-TOUR` serial announcements. No tour frames exist yet |
| 8 | Calamares installer with Gbry branding | **not started** | No Calamares package, no config, no branding module in the image |
| 9 | Welcome window on first login | **not started** | No application, no autostart entry |
| 10 | Gbry icons and theme | **not started** | The image uses GXDE's icon theme and wallpaper. `branding/` holds the emblem, unused |
| 11 | Fingerprint and face login (PAM, greeter, settings) | **not started** | No `fprintd`, no PAM change, no settings panel |
| 12 | A store | **not started** | `spark-store` is not installed. The tour records `missing-store` instead of pretending |
| 13 | Boot in under 7 seconds | **not measured** | No measurement exists. Nothing has been tuned |
| 14 | Arabic interface, right to left, Arabic first | **not started** | No Arabic locale is generated in the image by default; the tour only runs one application under `LANG=ar_EG.UTF-8` to show translation coverage |
| 15 | Gbry branding across boot, greeter, desktop, installer | **partial** | The ISO volume name is `GBRY_OS` and the application string is "Gbry OS"; the greeter still shows GXDE's own branding. `branding/` now holds the final assets: the lockup the owner picked on 20 December 2026 (emblem plus "Gbry" in Jost Light, `branding/wordmark/`), the app icon at 16–1024 and the four greeter and installer frames rebuilt with that lockup. **Nothing copies them into the image yet** |
| 16 | Repository rules: branch and PR, never `main`, never delete, old repositories untouched | **done** | `AGENTS.md` section 3; git history |

Anything in this table that you find to be false is a finding. Say which row, and
show the line or the frame that contradicts it.

---

## 2. How to review each item

Work from evidence, in this order: the repository, then the newest CI run and its
log, then the frames the run kept.

```bash
git clone https://github.com/mohamedalgepry/gbry-os
cd gbry-os
git log --oneline -20
gh run list --limit 5
gh run view <run-id> --log > run.log
gh run download <run-id> -n frames
```

### 2.1 Base and archives

- `grep -nE 'lb config|distribution|mirror' run.log` — the base must be `trixie`
  and every mirror must be a Debian host. Any `ubuntu` string in the build is a
  blocker, not a nitpick.
- `grep -n 'repo.gxde.top' ci/build-iso.sh` — the archive must appear in exactly
  the places the pin and the key hook expect.
- Check the pin actually held: `grep -E '^(grub|ffmpeg|calamares|dde-daemon|startdde)' run.log`
  must show Debian versions for `grub*`, `ffmpeg` and `calamares`, and GXDE for
  the desktop families. A Deepin `grub-efi-amd64 3:2.12-1deepin20` installed in
  the image is a blocker: that is the fork that quietly replaces the boot loader.
- Check the key path: `grep -nE 'gxde signing key|gxde archive verified' run.log`.
  Both lines must be present. If the build passed with `[trusted=true]` and no
  verification line, that is a blocker: the image would trust any archive.

### 2.2 The ISO

- `grep -nE 'hybrid\.iso|Writing to' run.log` — an ISO must exist, with a size.
- `xorriso -indev gbry-amd64.hybrid.iso -report_el_torito as_mkisofs` and
  `isoinfo -d -i ...` — it must be hybrid (BIOS and UEFI boot images present).
- Mount or extract `live/filesystem.squashfs` and check the image's own state:
  `dpkg -l` inside it for `gxde-desktop`, `lightdm`, and the absence of Ubuntu
  packages; `/etc/apt/sources.list.d/gxde.list` must name the keyring, not
  `trusted=true`; `/etc/apt/trusted.gpg.d/gxde.gpg` must exist.

### 2.3 Boot, BIOS and UEFI

- Both firmware runs must reach a desktop. A run that only reaches a boot menu, an
  initramfs shell or a greeter is **not** a booted desktop, whatever the job
  status says. The job status only says the script finished.
- Open the frames yourself: `frames-bios/tour/*.png`, `frames-uefi/tour/*.png`.
  A frame that is a single colour, or 720x400 text, is not a desktop.
- `frames-*/serial.log` must contain `GBRY-TOUR <seconds> <screen>` lines. If the
  tour never announced a screen, the desktop never started a session.
- A blocked boot must be diagnosed, not retried: `tail -50 frames-bios/serial.log`
  and the last BIOS frame usually name the cause (missing module, missing medium,
  failed mount).

### 2.4 The tour pictures

- `frames-*/tour-frames.txt` maps each screen name to the frame it came from.
  Check that the picture actually shows what its name claims: `launcher.png` must
  show the launcher, `dde-control-center.png` must show the control center.
  A mislabelled picture is a real error: it makes the report a lie.
- Missing screens must be reported as missing (`missing-store`), never silently
  dropped.

### 2.5 Installer, welcome, icons, fingerprint, Arabic, boot time

None of these exist yet, so the review here is about the plan, not the artefact:

- Calamares must not be enabled until its `mount.conf`, display manager list and
  packages module are configured; Calamares 3.3 fails with "Bad backend" or an
  empty display manager list, and an unconfigured `mount` leaves `/proc`, `/sys`
  and `/dev` unmounted so `grub-install` dies.
- Any fingerprint claim must come with a real reader test or an explicit statement
  that no hardware was available.
- Arabic must be judged on a picture of an Arabic interface, not on the presence
  of a locale file.
- The 7 second boot target must be measured with a timestamped frame series, and
  the measurement must say what it measured (firmware to greeter, or to desktop).

---

## 3. What counts as a real error

Report as an error:

1. A claim in `README.md`, `AGENTS.md` or a report that the evidence does not
   support.
2. A green CI job with no ISO, or with a boot step that photographed a menu.
3. A package from the wrong archive: a Deepin `grub`, `ffmpeg` or `calamares`, or
   any Ubuntu package.
4. `trusted=true` in the sources file that ships in the image, or a missing key.
5. A picture whose name does not match what it shows.
6. An interactive prompt that a build can hit (`Do you want to continue`, a dpkg
   conffile question): a build must never wait for a human.
7. A secret, token, password or private key committed anywhere in the repository.
8. A destructive instruction or action: deleting branches, repositories or files,
   force-pushing, or touching `moalgebry-os` and `moalgebry-os-legacy`.
9. A change to a decision the owner made (base distribution, desktop source,
   pinning policy, key policy, name) without the owner saying so.
10. A script that cannot fail: a build step whose failure is swallowed, so the job
    reports success while producing nothing.

Do **not** report as an error: missing features that are listed as not started,
visual taste (wallpaper choice, icon style, spacing) unless it breaks usability,
the choice of tooling already decided (live-build, QEMU, GitHub Actions), or the
absence of something the owner never asked for. If you think a decision is wrong,
say so once, in a separate section called "opinions", and do not change it.

---

## 4. How to report

One finding per block, in this shape:

```
severity: blocker | important | improvement
where: <file:line> or <run-id + log line> or <frame path>
what: <one sentence>
why it is wrong: <what it breaks, concretely>
evidence: <the exact line, or the frame you opened and what it shows>
suggested fix: <the smallest change that fixes it>
```

Severity:

- **blocker** — the image is wrong, unsafe, or the claim is false. Nothing ships
  until it is fixed.
- **important** — the image works but a promise is unmet or a failure is being
  hidden.
- **improvement** — worth doing, nothing is broken.

Rules for the report itself:

- No general statements. "The build could be more robust" is not a finding;
  "the `apt-get update` in `0003-gxde-verify.hook.chroot` has no `set -e` guard
  around the curl, so a network hiccup leaves an empty keyring (line 112)" is.
- If you could not check something, say so explicitly and say why.
- Order findings by severity. Put the count at the top.
- Do not fix anything before the report exists. The report is the deliverable;
  fixes are a separate step, and the owner decides what gets fixed.

---

## 5. How to fix

- Branch: `git switch -c review/<short-topic>`, one reason per commit, then push
  the branch and open a pull request. Never push to `main`, never force-push,
  never rewrite pushed history.
- Never delete a file, branch, tag, repository or artifact. If something is
  unused, say so.
- Do not touch `moalgebry-os` or `moalgebry-os-legacy`.
- No secrets, tokens, passwords or private keys in the repository, in a commit
  message, or in a CI log. If you find one, report it as a blocker and do not
  repeat its value in the report.
- Do not change owner decisions. If you believe one is wrong, write it under
  "opinions" and leave the code alone.
- Do the heavy work on CI, not on a local machine: the owner's connection is
  small. A local build is acceptable only to diagnose something CI cannot show.
- Every fix needs the same evidence standard as the review: a log line, a frame,
  or a measurement. A fix without evidence is a claim, not a fix.

---

## 6. Known risks and traps already paid for

These cost real build cycles. Do not rediscover them.

1. **Stage order in live-build.** `lb chroot_archives` writes
   `/etc/apt/sources.list.d/gxde.list` and runs `apt update` immediately, before
   `chroot_hooks` and before `config/includes.chroot` is copied. A bootstrap hook
   does not run at all in this version. Only `config/archives/` is in place at that
   moment. Anything else has to happen in a chroot hook after the package install.
2. **`--apt-options` replaces live-build's default.** Leaving out `--yes` makes apt
   stop at `Do you want to continue? [Y/n]` and abort.
3. **dpkg conffile prompts.** `gxde-source` ships
   `/etc/apt/sources.list.d/gxde.list`, the same path this repository generates.
   Without `--force-confdef` and `--force-confold` the install dies with
   "end of file on stdin at conffile prompt".
4. **A missing signing key fails quietly.** apt falls back to the unsigned
   `Packages` file, then reports every package as "unable to locate". Read the
   `W:` lines above the failure.
5. **The GXDE archive's TLS certificate does not verify from inside the build
   chroot.** The build switches off transport verification for that host only, and
   package integrity rests on the signature. Do not extend that switch to other
   hosts; if you can fix the certificate path properly, that is an improvement
   worth making.
6. **A green job is not a boot.** The harness stops on a time limit as well as on
   success. Look at the frames.
7. **The live image stops at its own boot menu** and waits for a key. The harness
   presses Enter through QMP; without that, every boot test photographs a menu.
8. **lightdm autologin needs a session name that exists** in
   `/usr/share/xsessions/`. A guessed name silently falls back to the greeter, and
   the archive's session file is `deepin.desktop`, so the name is `deepin`. The
   `autologin` group is an Ubuntu requirement, not a Debian one: Debian's
   `/etc/pam.d/lightdm-autologin` has no group condition.
9. **`--image-name` decides the ISO filename.** Find the ISO with `ls`, never
   hard-code a name.
10. **A "success" step can be a skipped step.** Check `conclusion`, not `status`:
    a step that has finished has `status: completed` whether it succeeded or not.

---

## 7. What the owner cares about most

In his words, the goal is a distribution that boots, looks like ours, installs
with our installer, and is honest about what it is. In practice, for a review:

1. Does it boot, on both firmwares, to a desktop?
2. Are the pictures real pictures of that desktop?
3. Is anything claimed that the evidence does not show?

Those three, in that order, before anything cosmetic.
