# Status: resume here

Last handoff: 2026-12-09

The library has one preseed, `ozo-linux-lab-debian-13-vm.cfg`, for the OZO
Linux Lab's Debian 13 VM `OZO Linux Lab Debian` (static 172.16.1.4/24,
disk guard on `sda`, keys-only root SSH, automatic updates with no reboot,
test tooling, MariaDB, ZFS, host name `ozo-lab-debian13`). The public
library now holds lab and example preseeds only (D14): a production
preseed (the R210 II, started here on 2026-12-09) moved to the private
repo ozo-customize-linux-isos before it was ever committed. What stayed
from that work are checker improvements for the lab file: a numeric
`guided_size` must fit the LVs, a guard that reads a second disk must stop
for a big one, and the `/sys` test sandbox fails closed for plain paths.

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL
`Debian`). Contesta's official rerun on 2026-12-09: **green and sound**,
exit 0, self-test 218/218. Linny then fixed her two weak cases (p17, l04):
exit 0, 218/218. Mutants in [KNOWLEDGE.md](KNOWLEDGE.md).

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
4. **Lab preseed LVM bug, very likely (found 2026-12-09, Linny).**
   `ozo-linux-lab-debian-13-vm.cfg` uses `partman-auto-lvm/guided_size max`
   with swap as the last LV. partman then gives the last LV every free
   extent (see the Orchestrator's `claude/knowledge/linux-pitfalls.md`,
   "Installers"), so swap is probably about 10 GB and the VG has 0 free,
   not 4 GB swap and "about 6 GB free" as the header and KNOWLEDGE.md
   ("Disk layout") claim. Check `vgs` and `lvs` on `ozo-lab-debian13`
   first; if confirmed, set a numeric `guided_size`, add a `REQUIREMENTS`
   pin and a self-test case (the checker's `check_lvm_size` now catches a
   too-small number, not `max`), and correct
   the docs. Ties in with step 2's "about 6 GB left free in the VG" check.
   Parity: check ozo-kickstart-library for an equivalent issue (probably
   none; Anaconda's `logvol` sizes are fixed).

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
