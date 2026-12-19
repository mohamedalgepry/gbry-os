# PROMPT.md: your assignment

This is a piece of work handed to you. It is written for an agent that has not seen
the conversation that produced it. It carries the state of the build and the work
you are to do; the rules, the decisions and the traps are in `AGENTS.md`, and are
not repeated here.

## 1. Read these first, in this order

1. **`AGENTS.md`** — identity, the decisions already made, the rules of work, the
   traps, the commands. Follow it.
2. **`REVIEW.md`** — how work here is audited and the report format.
3. **`branding/README.md`** — the owner's mark, the lockup, the app icon, the
   backgrounds, and what is still missing.
4. **`skills/`** — one directory per area, each with a `SKILL.md` whose frontmatter
   says when it applies (boot, distribution building, apt repositories, packaging,
   Calamares, DDE theming, VM testing, Arabic, shell). Read the one for the area you
   are about to touch before you touch it; `skills/SOURCES.md` lists the external
   skills we borrow from.

## 2. Who the owner is and what he wants

Mohamed algepry. He wants a distribution that boots fast (under 7 seconds), looks
the way he wants (close to Windows 11 in arrangement: tidy, round corners, calm
accent), speaks Arabic properly, and carries his own mark, unchanged. He is the
only person who decides what Gbry is.

## 3. The real state, as of this file

Verify before building on it (`git log -1`, the newest CI run, its frames).

- **The ISO builds.** `gbry-amd64.hybrid.iso`, about 2.87 GiB, from
  `ci/build-iso.sh`. The GXDE archive is verified against its key during the build,
  and the pin holds: Debian keeps `grub`, `ffmpeg` and `calamares`.
- **UEFI reaches the GXDE login screen.** A frame of it exists
  (`frames-uefi/boot-117.png` of run `50538456843`). The most recent run reached a
  black login screen with only the GXDE bar, which is not the same thing and is not
  understood yet.
- **Not yet proven: a desktop session.** Autologin has not produced a desktop in
  any run so far.
- **BIOS boot is broken.** Under BIOS the image stops at a busybox initramfs shell.
  The kernel console is now on the serial port (`console=ttyS0,115200`) and the
  image reports its own failures there (`GBRY-DIAG` lines), so this is diagnosable.
- **The screenshot tour exists but has never run.** The image carries
  `/usr/local/bin/gbry-tour`, which walks the desktop screens and announces each on
  the serial console; `ci/boot-iso.py` turns those announcements into named frames
  under `frames-*/tour/`.
- **Branding is not in the image.** `branding/` holds the mark, the lockup, the app
  icon and the greeter and installer backgrounds, and nothing copies any of it into
  the ISO.
- **No store** (`spark-store` is not installed), **no installer**, **no welcome
  window**, **no fingerprint support**, **no Arabic default**, **no boot-time
  measurement**.

## 4. Your job now: the appearance

**Step 0.** Confirm from the newest run's frames that a desktop session appears. If
it does not, that is the work: read `frames-*/serial.log` (including the
`GBRY-DIAG` block) and the last frame, fix the smallest thing, and say what it was.
Do not start on appearance before a desktop frame exists.

**Step 1: the login screen.** Gbry's own background and app icon in place of
GXDE's. Output: a frame of the Gbry greeter and the log lines naming the installed
files.

**Step 2: the desktop's look.** Wallpaper, panel, icon theme, window corners,
accent colour, so the session reads as Gbry rather than stock GXDE, arranged the
way the owner wants. Use DDE's own settings mechanisms; never patch binaries.
Output: frames with the panel and a menu open, and the exact settings files
changed.

**Step 3: the app icon everywhere it shows.** Application menu, window list,
greeter, About dialog. Output: frames from at least two places and the installed
paths.

**Step 4: the installer.** Calamares with Gbry branding, configured before it is
enabled: `mount.conf`, a display manager list naming a session that exists, a
packages module pointing at a real list. Output: frames of its first page and one
later page.

**Step 5: the welcome window.** First login, Arabic and English, dismissable.
Output: a frame.

Later work (fingerprint and face login, the store, the 7 second target, Arabic as
the default) is listed in `AGENTS.md` and `REVIEW.md`; take it when the owner asks.

## 5. What "finished" means

A step is finished when all of these hold:

1. The change is on a branch, in commits that each say what was wrong before.
2. A CI run built an ISO from that branch.
3. You opened the frame that proves the step, and it shows what the step promised.
4. `PROMPT.md`'s state section and `REVIEW.md`'s status table say the new truth.
5. Anything still unproven is written down as unproven.

If you cannot reach all five, the step is not finished: report where it stopped and
what would unblock it. A clear blocked report beats a hopeful push.
