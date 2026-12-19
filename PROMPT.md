# PROMPT.md: your assignment

This file is a piece of work handed to you. It is written for an agent that has
not seen the conversation that produced it, so it carries everything you need to
start. It does not repeat the repository's other documents: it points at them.

Read this file once, then follow it in order.

---

## 1. Who you are, and what this project is

You are working on **Gbry**, a Linux distribution: a Debian 13 (`trixie`) base
carrying the Deepin desktop environment (from the GXDE archive for Debian 13),
with its own name, branding, installer and defaults. The repository is
`mohamedalgepry/gbry-os`; the default branch is `main`.

The owner is **Mohamed algepry**. He is the reason the project exists and the only
person who decides what it is. What he cares about, in his own priorities:

- It boots, and it boots **fast** (his target: under 7 seconds).
- It **looks** the way he wants: a desktop that feels close to Windows 11 in its
  arrangement and neatness, not a stock Deepin look.
- It speaks **Arabic**, properly, not as an afterthought.
- It carries **his own mark**, unchanged. He drew it; it is not to be redrawn,
  restyled or replaced, and nobody is to propose a different one.

You are one of several agents who have worked here. Everything you need to know
about how the work is done is in the repository, not in anyone's memory.

## 2. Read these first, in this order

1. **`AGENTS.md`** — the briefing: identity, the decisions already made (base,
   desktop source, apt pin, signing key, no KDE), the rules of work, the current
   state, the next steps, the commands, and the traps that have already cost
   build cycles. Follow it.
2. **`REVIEW.md`** — how work here is audited: what was agreed and its real state,
   what to check for each item, what counts as a real error rather than taste, the
   reporting format, and the fixing rules.
3. **`branding/README.md`** — the owner's mark, the lockup (the mark with the word
   "Gbry" beside it), the app icon, the backgrounds, and what is still missing.

Do not skip them. They are short, and every one of them was written after a
mistake that this file is trying to stop you from repeating.

## 3. The real state, as of this file

Verify this before you build on it (`git log -1`, the newest CI run, the frames);
it is a snapshot, not a promise.

- **Last commit:** `d393aae` on `main` — the owner's lockup, applied to
  `branding/`.
- **The ISO builds.** `ci/build-iso.sh` produces `gbry-amd64.hybrid.iso`
  (about 2.87 GiB) in CI. The GXDE archive is verified against its signing key
  during the build, and the apt pin holds: Debian keeps `grub`, `ffmpeg` and
  `calamares`; GXDE supplies the desktop.
- **UEFI boots to the GXDE login screen.** A frame of it exists
  (`frames-uefi/boot-117.png` of run `50538456843`).
- **Not yet proven: a desktop session.** Autologin was fixed (the session name is
  now read from `/usr/share/xsessions`, and the live user is added to the
  `autologin` group) but no run has yet shown a desktop frame.
- **BIOS boot is broken.** Under BIOS the image drops to a busybox initramfs shell
  instead of the live system. Undiagnosed; the kernel console is not on the serial
  port yet, which is why the failure has no message.
- **The screenshot tour exists but has never run.** The image carries
  `/usr/local/bin/gbry-tour` (autostart) which walks through the desktop screens
  and announces each on the serial console; `ci/boot-iso.py` turns those
  announcements into named frames under `frames-*/tour/`.
- **Branding is not in the image.** `branding/` holds the mark, the lockup, the app
  icon and the greeter and installer backgrounds, but **nothing copies them into
  the ISO**. The greeter still shows GXDE's own branding, the desktop is stock
  GXDE, and there is no installer.
- **No store.** `spark-store` is not installed; the tour records `missing-store`
  rather than showing an empty screen.
- **No installer, no welcome window, no fingerprint support, no Arabic default.**
- **Boot time is not measured.** Nothing has been tuned for the 7 second target.

## 4. Your job now: the appearance

The desktop must first be proven to boot (see step 0). After that, your task is to
move Gbry's appearance into the image, in this order. Each step is small enough to
be judged on its own, and each has an output that can be photographed.

**Step 0 (only if it is still true): get a desktop on screen.**
Confirm from the newest run's frames that a desktop session appears. If it does
not, that is your work: read `frames-*/serial.log` and the last frame, fix the
smallest thing, and say what it was. Do not start on appearance until a desktop
frame exists.

**Step 1: the login screen.**
The greeter must show Gbry's own background (`branding/backgrounds/greeter-*.png`)
and the Gbry app icon in place of GXDE's mark. Output: a frame of the Gbry
greeter, and a line in the build log showing which files were installed where.

**Step 2: the desktop's own look.**
The wallpaper, the panel, the icon theme, the window corners and the accent
colour, so the session reads as Gbry rather than stock GXDE. The owner wants
something close to Windows 11 in arrangement: a centred or left panel that is
tidy, round corners, a calm accent. Use DDE's own settings mechanisms; do not
patch binaries. Output: frames of the desktop with the panel and a menu open, and
a list of the exact settings changed with their files.

**Step 3: the app icon everywhere it is visible.**
Application menu, window list, greeter, About dialog. Output: frames showing the
icon in at least two places, plus the installed paths.

**Step 4: the installer.**
Calamares, carrying Gbry's branding (`branding/backgrounds/installer-*.png`, the
lockup, the product name). It must be configured before it is enabled:
`mount.conf` present, a display manager list that names a session that exists, and
a packages module that points at a real list. Calamares 3.3 fails with "Bad
backend" or an empty display manager list, and an unconfigured mount leaves
`/proc`, `/sys` and `/dev` unmounted so `grub-install` dies. Output: frames of the
installer's first page and of one later page, showing Gbry's branding.

**Step 5: the welcome window.**
A first-login window, in Arabic and English, that says what Gbry is, where the
settings are, and how to get help. Output: a frame of the window.

Steps beyond these (fingerprint and face login, the store, the 7 second boot
target, Arabic as the default language) are listed in `AGENTS.md`; take them only
when the owner asks, or when the step you are on is finished and proven.

## 5. How to work

- **Every change goes on a branch, and `main` waits for the owner.** This is
  stricter than "branch and pull request": nothing is merged into `main`, and no
  repository update of any kind happens, until the owner has seen the work itself
  and said yes. What you send him is three things together: the branch, a picture
  or a frame of the result, and the diff of what changed. Then you wait. His
  approval of the idea is not approval of the result; only his yes to what you
  showed him is. If he asks for a change, change the branch and show it again.
- **Never delete** a file, branch, tag, repository or artifact. If something looks
  unused, say so and leave it.
- **Never force-push**, never rewrite pushed history.
- **Never touch** the repositories `moalgebry-os` or `moalgebry-os-legacy`.
- **No secrets** in the repository, in a commit message, or in a build log.
- **Heavy work on CI.** The owner's connection is small: build, download and boot
  on GitHub Actions, not on his machine.
- **Proof, not adjectives.** A step is finished when there is a frame you opened
  yourself, a log line, or a measurement. A green job is not proof: check the
  step's `conclusion`, not its `status`, and open the picture.
- **Never say "done" about something you have not seen.** If you installed a
  wallpaper, look at the wallpaper. If you enabled the installer, boot it.
- **One step at a time.** Do not bundle "and also" changes; a review cannot tell
  which change broke what.

## 6. How to report

Use the format in `REVIEW.md`, section 4: severity (`blocker`, `important`,
`improvement`), where (`file:line`, run id with the log line, or the frame path),
what, why it is wrong, the evidence, and the smallest suggested fix. No general
statements. If you could not check something, say so and say why.

## 7. What "finished" means, per step

A step is finished when all of these are true:

1. The change is on a branch, in commits that each say what was wrong before.
2. A CI run built an ISO from that branch, and the run's frames were opened by
   you, not merely downloaded.
3. The frame that proves the step is named in your report, and what it shows is
   what the step promised. A picture whose name does not match its content is a
   failure, not a near miss.
4. `AGENTS.md`'s "State right now" section and `REVIEW.md`'s status table say the
   new truth, in the same commit or the next one.
5. Anything still unproven is written down as unproven.

If you cannot reach all five, the step is not finished; report where it stopped.
A clear blocked report is worth more than a hopeful push.
