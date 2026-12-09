# Agent documentation: ozo-preseed-library

ozo-preseed-library is a collection of debian-installer preseed files for
unattended Debian installs. It's the Debian counterpart of
ozo-kickstart-library (`~/Git/Orchestrator/ozo-kickstart-library`), which
holds the AlmaLinux kickstarts. Today it has one file: the OZO Linux Lab's
Debian 13 VM on Hyper-V.

These files carry project state between sessions. They're written for an
agent, but they're readable by the operator. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, pitfalls and expertise.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [SOURCES.md](SOURCES.md): research references.
6. [LOG.md](LOG.md): session history, if you need more context.

Approved plans go in `plans/` (create it with the first one), named
`<project>-<subject>-plan-<variant>.md`. There are none yet.

## Other project docs

- [../README.md](../README.md): the preseed, usage, passwords, automatic updates, troubleshooting, how to run the tests, licence and credits.
- [../LICENSE](../LICENSE): GPL-2.0-only (D11).
- [../index.html](../index.html): the human's redirect page. Requests under `/preseed/` that don't name an existing file go on to https://onezeroone.dev. Don't change or remove it.
- `../ozo-linux-lab-debian-13-vm.cfg`: the OZO Linux Lab Debian VM preseed.
- `../tests/`: the test suite (see KNOWLEDGE.md).

Related: ozo-kickstart-library (sibling, kept at parity, see DECISIONS.md D6),
OZO-Linux-Lab-Create-VMs (creates the lab VMs), OZO-Linux-Lab-Install-VMs
(planned unattended installs), and the lab notes at
`~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`.

## Project handoff rules

- **`main` is live.** It's pulled to the public web server on a short interval, and files are served at `https://repositories.onezeroone.dev/preseed/<file>`. A merge to `main` publishes within minutes. Treat merging as publishing, and don't rename or remove a preseed without checking for links to it.
- **Keep parity with ozo-kickstart-library.** When a policy, test rule, README section or licence detail changes here, check whether the kickstart library needs the same change (and the other way round). Real Debian-versus-EL differences are fine; accidental ones aren't.
- **New `.cfg` files:** a lab file (name or header URL starting `ozo-linux-lab-`) needs an entry in `REQUIREMENTS` in `tests/pscheck.py`, or the suite fails it.

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): setup, coordination, LICENSE, copyright line
- Linny: Senior Server Engineer; the Debian lab preseed and the test suite
- Pshelly: PowerShell test wrapper (`tests/run-tests.ps1`, adapted from her kickstart wrapper)
- Commela: README and comment review
- Lawra: licensing and disclosure review
- Contesta: test audits and official runs
- Linny (2026-12-08): lab VM test tooling (MariaDB, ZFS, packaging tools, host name) and checker rules
- PaulBlart: supply-chain security review of the lab preseed (2026-12-08)
- Linny (2026-12-09): `guided_size` and second-disk checks, fail-closed `/sys` sandbox (from the R210 work that moved to ozo-customize-linux-isos)
