---
name: shell-scripting
description: Write and review shell scripts that fail loudly, quote correctly and survive being run unattended in CI.
---

# Shell scripting for build scripts

## How it works

A build script is unattended code with root powers: nobody watches it, and a silent
success is worse than a loud failure. The rules that matter, in order of what they
cost when broken:

- **Strict mode**: `set -euo pipefail`. Without `-e` a failing command is ignored;
  without `-u` an empty variable becomes an empty argument; without `pipefail` a
  pipeline reports only its last command.
- **Quote every expansion**: `"$var"`, `"$@"`, `"$(cmd)"`. Unquoted expansions
  split on spaces and glob. `$@` unquoted also loses the argument boundaries.
- **`printf` over `echo`**: `echo` varies between shells on escapes and leading
  dashes; `printf '%s\n'` does not.
- **Check what you run**: `if ! out=$(cmd 2>&1); then ... fi` keeps the message and
  the exit status. A command whose failure you cannot see is a command you did not
  run.
- **No `eval`, no unquoted input in a command line**: build argument lists as
  arrays and pass them, and use `--` before user-supplied values.
- **Traps for cleanup**: `trap 'rm -f "$tmp"' EXIT` so a failure does not leave
  mounts, temp files or loops behind.
- **Heredocs are literal or they are code**: `<<'EOF'` quotes everything; `<<EOF`
  expands. A nested heredoc inside an unquoted one is how a script writes a script
  by accident.
- **`shellcheck` before review.** It catches the quoting and error-handling
  mistakes faster than a reader does.

## In our project

- `ci/build-iso.sh` is a shell script that writes a live-build config by nesting
  heredocs inside a heredoc. Quoting inside it is load-bearing: the inner scripts
  must stay literal (`<<'HOOK'`), and a stray expansion writes a broken hook that
  fails an hour later.
- `--apt-options` is passed as one string; leaving out `--yes` turns an unattended
  build into a prompt that aborts.
- Hooks run with `set -e` and must fail the build when the thing they check is
  wrong, for example `0003-gxde-verify.hook.chroot`, which refuses to build if the
  archive's key does not match.
- Diagnostics go to `/dev/console` with a marker (`GBRY-TOUR`, `GBRY-DIAG`) so the
  harness can find them in the serial log.

Distilled from the `shell` skill in `pproenca/dot-skills`, see `skills/SOURCES.md`.
