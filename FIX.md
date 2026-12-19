# FIX.md: the repair and audit order

This is a work order: fix what is broken, then check everything that is claimed.
It is written for an agent that has not seen the conversation that produced it, so
it carries the rules and the known faults itself. For the project's background,
read `AGENTS.md`; for the audit method and the report format, `REVIEW.md`; for the
owner's mark and its assets, `branding/README.md`. Do not re-derive what those say.

---

## 1. Rules that are not open for discussion

These come from the owner. They are not preferences and not up for a better idea.

1. **The owner's mark is untouchable.** `branding/emblem.svg`,
   `branding/app-icon/gbry-app-icon.svg`, `branding/app-icon/png/*`, and every
   image derived from the emblem are never deleted, renamed, moved, redrawn,
   restyled, recoloured or replaced. Its md5 on `main` is
   `8a5607ad60e31becb3086ab5d8d79f0c`; check it before and after your work and
   report both values. The wordmark is the text "Gbry" **beside** the mark, never
   inside it and never instead of it.
2. **Do not delete files that are not yours.** No file, branch, tag, repository or
   artifact. If something looks superseded, say so in your report and leave it. A
   cleanup of your own is a separate branch, and the owner approves it first.
3. **Every change goes on a branch.** No merge into `main`, and no repository
   update of any kind, until the owner has seen the work itself and approved it.
   What you send is three things together: the branch, a picture or a frame of the
   result, and the diff of what changed. Then you wait. Approval of the idea is not
   approval of the result.
4. **Never force-push**, never rewrite pushed history.
5. **Do not touch** the repositories `moalgebry-os` or `moalgebry-os-legacy`.
6. **No secrets** in the repository, in a commit message, or in a build log.
7. **Do the heavy work on CI.** The owner's connection is small: build, download
   and boot on GitHub Actions, never on his machine.
8. **Proof, not adjectives.** A claim needs a frame you opened yourself, a log line
   or a measurement. A green job is not proof: read the step's `conclusion`, not
   its `status`, and open the picture.

---

## 2. Known faults, with the evidence

Fix these first. Each one is already diagnosed; do not re-investigate from zero.

### 2.1 Autologin uses a session name that does not exist

**Fault:** a change on `review/autologin-and-asset-cleanup` sets
`autologin-session=gxde` in `/etc/lightdm/lightdm.conf.d/50-autologin.conf`.

**Why it is wrong:** the GXDE archive's `startgxde 4.0.18` package ships exactly one
session file, `/usr/share/xsessions/deepin.desktop`. The name is `deepin`. There is
no `gxde` session; `gxde-session-ui` ships none either. With a name that does not
exist, lightdm silently falls back to the greeter, which is exactly the failure the
change was meant to fix.

**Correct behaviour:** the session name is read from the image, not typed:
take the first `/usr/share/xsessions/*.desktop`, basename it, drop `.desktop`, and
prefer one matching `gxde|dde|deepin`. `main` already does this in
`ci/build-iso.sh` (`0100-autologin.hook.chroot`). Keep it that way.

**Not the cause:** Debian's lightdm does **not** require the user to be in an
`autologin` group; that is Ubuntu. `/etc/pam.d/lightdm-autologin` from
`lightdm 1.32.0-6+deb13u1` has no group condition. An earlier note in `REVIEW.md`
said otherwise and has been corrected. Do not "restore" the group line as a fix.

**Evidence a fix worked:** a frame showing a desktop session without a password
being typed, and a build log line naming the session that was chosen.

### 2.2 BIOS boot lands in a busybox initramfs shell

**Fault:** under BIOS, the ISO stops at `(initramfs)` instead of starting the live
system. UEFI reaches the login screen from the same ISO, so the image is sound and
the fault is in the legacy boot path.

**Where to look:** the kernel console is not on the serial port yet, which is why
the failure has no message. Add `console=ttyS0,115200` to the live boot append
(`--bootappend-live`) so `frames-*/serial.log` carries the kernel output, then read
it. Likely families of cause: the live medium not being found (missing storage or
CD driver in the initramfs), or the root filesystem not being mounted.

**Evidence a fix worked:** a BIOS run whose frames show a desktop, plus the serial
log line that shows the live medium was found.

### 2.3 Branding exists but is not in the image

**Fault:** `branding/` holds the mark, the lockup, the app icon and the greeter and
installer backgrounds, and nothing copies any of it into the ISO. The greeter still
shows GXDE's branding and the desktop is stock GXDE.

**Evidence a fix worked:** a frame of the Gbry greeter, and the build log lines
showing which files were installed to which paths.

### 2.4 No store

`spark-store` is not installed. The screenshot tour records `missing-store` instead
of showing an empty screen. The owner counts the store as part of the product.

### 2.5 Nothing else has been started

No installer, no welcome window, no fingerprint or face login, no Arabic default,
no boot-time measurement against the 7 second target. These are not faults yet;
they are unstarted work. Do not report them as breakage.

---

## 3. The full check list

Work down the list. For each item: what to verify, and the evidence that counts.

### 3.1 The build

- Verify: a CI run from your branch builds `gbry-amd64.hybrid.iso` and the step's
  `conclusion` is `success` (not merely `status: completed`).
- Verify the base: every mirror is a Debian host, distribution `trixie`, and the
  string `ubuntu` appears nowhere in the build.
- Verify the archive: the log contains `gxde signing key installed:` with
  fingerprint `BCC6D7F07130C0FA32669066FD6EEA1F20CD4B27`, and
  `gxde archive verified against its key`. If the build passed with
  `[trusted=true]` and no verification line, that is a blocker.
- Verify the pin: `grub-common` and `ffmpeg` are Debian versions, `calamares` is
  Debian's, and the desktop packages come from GXDE. A Deepin `grub-efi-amd64`
  (`3:2.12-1deepin20`) in the image is a blocker.
- Evidence: the ISO name and size from the log, and the exact log lines.

### 3.2 BIOS boot

- Verify: the run's frames show a desktop, not a boot menu, not an initramfs shell,
  not a greeter that nobody logs into.
- Evidence: the frame path and what is visibly on it, plus the serial log line that
  shows the live medium was found.

### 3.3 UEFI boot

- Same standard as BIOS. Both firmwares, or it is not done.

### 3.4 The tour and its pictures

- Verify: `frames-*/tour-frames.txt` lists the screens, and each `tour/*.png` shows
  what its name claims. A mislabelled picture is a real error.
- Verify: screens that could not be captured are reported as missing
  (`missing-store`, `missing-<app>`), not silently absent.
- Evidence: the list of screens with the frame that proves each.

### 3.5 Branding inside the image

- Greeter: the Gbry background and the Gbry app icon, in a frame.
- Desktop: wallpaper, panel, icon theme, window corners, accent colour. In frames,
  with a menu open.
- App icon: visible in at least two places (application menu, window list, About).
- Evidence: frames, plus the installed paths from the build log.

### 3.6 The store

- Verify: a store application is installed and opens, in a frame. If it cannot be
  installed from the archives in use, say so and say what it would need; do not
  ship a placeholder.

### 3.7 Calamares

- Verify before enabling: `mount.conf` present, a display manager list naming a
  session that exists, a packages module pointing at a real list. Calamares 3.3
  fails with "Bad backend" or an empty display manager list, and an unconfigured
  mount leaves `/proc`, `/sys`, `/dev` unmounted so `grub-install` dies.
- Verify: frames of the first page and one later page, showing Gbry branding.
- Verify: a full install in the VM reaches a bootable installed system, or the
  report says plainly that it was not attempted.

### 3.8 The welcome window

- Verify: it appears on first login, in Arabic and English, and can be dismissed
  without breaking the session. Evidence: a frame.

### 3.9 Arabic

- Verify: the interface in Arabic, right to left, in a frame. A locale file is not
  evidence; a picture of the Arabic interface is.
- Verify: Arabic text renders without missing glyphs or broken shaping.

### 3.10 Boot time

- Verify: a measured number, with the measurement defined (firmware to greeter, or
  firmware to desktop). The target is under 7 seconds.
- Evidence: the timestamped frame series and the arithmetic that produced the
  number. "Feels fast" is not evidence.

---

## 4. How to report

Use the format in `REVIEW.md`, section 4: severity (`blocker`, `important`,
`improvement`), where (`file:line`, run id with the log line, or the frame path),
what, why it is wrong, the evidence, and the smallest suggested fix. One finding
per block. Order by severity, put the count at the top. If you could not check
something, say so and say why.

Do not fix anything before the report exists. The report is the deliverable; fixes
are a separate step and the owner decides their order.

---

## 5. What "finished" means

For every item in section 3, finished means all five:

1. The change is on a branch, in commits that each say what was wrong before.
2. A CI run built an ISO from that branch.
3. You opened the frame that proves the item, and it shows what the item promised.
4. `AGENTS.md` "State right now" and `REVIEW.md`'s status table say the new truth.
5. Anything still unproven is written down as unproven, in the same report.

If you cannot reach all five, the item is not finished: report where it stopped and
what would unblock it. A clear blocked report is worth more than a hopeful push.
