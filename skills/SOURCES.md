# External skills we borrow from

Skills published on [skills.sh](https://www.skills.sh) that fit this project. We do
not copy them into the repository: a skill file is instructions an agent follows,
so it is read first and distilled second, with the source named.

## Used

### debian-linux-triage

- Source: `github/awesome-copilot`
- Page: https://www.skills.sh/github/awesome-copilot/debian-linux-triage
- Install: `npx skills add https://github.com/github/awesome-copilot --skill debian-linux-triage`
- Use when: a Debian system misbehaves and you need an order for triage rather than
  a guess.
- What we took: the triage shape, distilled into `skills/linux-boot/SKILL.md`
  ("How to triage, in order"): state the environment, gather state before changing
  anything, one layer at a time, a verification and a rollback for every change,
  report evidence. The upstream file is a short prompt template; the value is the
  order, not the text.

### shell

- Source: `pproenca/dot-skills`
- Page: https://www.skills.sh/pproenca/dot-skills/shell
- Install: `npx skills add https://github.com/pproenca/dot-skills --skill shell`
- Use when: writing or reviewing a shell script, especially an unattended build
  script.
- What we took: the rules that cost us time when broken (strict mode, quoting,
  `printf`, checking command success, no `eval`, traps, literal heredocs,
  `shellcheck`), distilled into `skills/shell-scripting/SKILL.md` with our own
  examples from `ci/build-iso.sh`.

## Listed, not used yet

### debian-ubuntu

- Source: `iuliandita/skills`
- Page: https://www.skills.sh/iuliandita/skills/debian-ubuntu
- Install: `npx skills add https://github.com/iuliandita/skills --skill debian-ubuntu`
- Use when: apt or dpkg errors, pinning, held packages, repository keys, release
  upgrades.
- Why not distilled yet: it is a broad administration guide (22 KB) and overlaps
  `skills/apt-repositories/SKILL.md` on everything we need today. Worth reading
  when we hit an apt problem our own file does not cover.

### linux-troubleshooting

- Source: `peterbamuhigire/linux-skills`
- Page: https://www.skills.sh/peterbamuhigire/linux-skills/linux-troubleshooting
- Install: `npx skills add https://github.com/peterbamuhigire/linux-skills --skill linux-troubleshooting`
- Use when: server recovery, disaster recovery, boot repair on real hardware.
- Why not distilled yet: the repository's troubleshooting material is aimed at
  server operations (recovery, backups, services), which is not where our failures
  are. Revisit if we ever have to repair an installed system rather than build one.
