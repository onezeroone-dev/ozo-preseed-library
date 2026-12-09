# Status: resume here

Last handoff: 2026-12-08

The library has one preseed, `ozo-linux-lab-debian-13-vm.cfg`, for the OZO
Linux Lab's Debian 13 VM `OZO Linux Lab Debian` (static 172.16.1.4/24,
disk guard on `sda`, keys-only root SSH, automatic updates with no reboot).

The **lab improvements** (D9-D12) were **merged to `main` on 2026-12-09**
(PR #2, `819373f`, no release), with a new `SECURITY.md`. The preseed turns on `contrib`,
installs the test tooling, MariaDB (Debian's localhost default), ZFS with
DKMS and headers (ARC 512 MiB) and the Debian packaging tools, and sets the
host name `ozo-lab-debian13`, which must also be on the GRUB line
(`netcfg/hostname=ozo-lab-debian13`; README Usage). PaulBlart found nothing
to fix; Lawra passed the README (GPL-2.0-only wording, D11). Contesta's
final official run: **Green and sound, OK to merge**:
`pwsh tests/run-tests.ps1` exit 0, self-test 203/203, 97 s. Her mutants
are in [KNOWLEDGE.md](KNOWLEDGE.md).

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL
`Debian`).

## Blocker

None.

## Next steps

1. **After the 2026-12-09 merge** (tracked as OZO Lab to-dos in the
   Orchestrator's `claude/global-projects/ozo-lab/STATUS.md`, "Linux lab";
   private reporting is on): the human confirms the web server has pulled
   `main`. At 01:11 MST on 2026-12-09,
   `https://repositories.onezeroone.dev/preseed/ozo-linux-lab-debian-13-vm.cfg`
   gave 200 but still served the previous `main`; compare it with
   `git show origin/main:ozo-linux-lab-debian-13-vm.cfg`.
2. **Reinstall and check** `OZO Linux Lab Debian` from the live URL (the
   human, or the next lab rebuild), with the README's boot line. Linny
   checks over SSH: tooling, `dkms status`, ZFS loaded with the ARC cap,
   MariaDB on localhost, host name, static network with the AD lab DC off,
   OS on `sda` with data disks untouched, about 6 GB left free in the VG,
   EFI boot, console login forces root's password change, firewalld (only
   ssh), the unattended-upgrades file and `apt-daily-upgrade.timer`. Then
   remove the README's "hasn't yet been used for a real install".
3. **Test-suite follow-ups (Linny), not blocking:** self-test cases for a
   run-time command name and the exact one-sector boundary; `tests/run-tests.sh`
   still runs ShellCheck on `preseed/include_command` (README explains it).
   P33 (`in-target sh -c 'apt-get install ...'`) is a documented limit.

## Done but unverified

- The d-i parser emulation in `tests/pscheck.py` hasn't been compared with
  the real parser (KNOWLEDGE.md, "Cross-check").
- The disk guard has run under dash on the test host, not under the
  installer's busybox ash.

## Open questions

- Should the cross-check against the real d-i `debconf-set-selections` be
  done (a pinned, reviewed copy, run unprivileged)? Needs the human's approval.
- Per-file copyright/SPDX header in the published cfg (Lawra, optional; see
  ozo-kickstart-library STATUS for the suggested block).
