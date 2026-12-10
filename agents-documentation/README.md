# Agent documentation: ozo-preseed-library

ozo-preseed-library is a collection of debian-installer preseed files for
unattended Debian installs. It's the Debian counterpart of
ozo-kickstart-library (`~/Git/Orchestrator/ozo-kickstart-library`), which
holds the AlmaLinux kickstarts. It holds published examples only (D15); today
that's one file, a general Debian 13 virtual machine.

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
- [../index.html](../index.html): the redirect page for `/preseed/` (a wrong file name gives 404). Commela's accessibility fixes were approved by the human on 2026-12-09; ask before other changes.
- `../ozo-debian-13-guest.cfg`: the example guest. The lab VM's preseed moved to `OZO-Lab` on 2026-12-09.
- `../tests/`: the test suite (see KNOWLEDGE.md).

Related: ozo-kickstart-library (sibling, kept at parity, see DECISIONS.md D6),
and the lab notes at `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md` (the
lab's AlmaLinux VM runs the nested test installs).

## Project handoff rules

- **`main` is live.** It's pulled to the public web server every 5 minutes (the human, 2026-12-09), and files are served at `https://repositories.onezeroone.dev/preseed/<file>`. A merge to `main` publishes within minutes. Treat merging as publishing, and don't rename or remove a preseed without checking for links to it.
- **Keep parity with ozo-kickstart-library.** When a policy, test rule, README section or licence detail changes here, check whether the kickstart library needs the same change (and the other way round). Real Debian-versus-EL differences are fine; accidental ones aren't.
- **No lab files.** The suite fails a lab preseed here (D15); they live in `OZO-Lab`. A file that allows password SSH must declare it in its `REQUIREMENTS` entry in `tests/pscheck.py`.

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
- Linny, Commela, PaulBlart, Contesta (2026-12-09): the Debian 13 guest example, README rewrite, security review, official run
