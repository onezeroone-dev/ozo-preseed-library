# Status: resume here

Last handoff: 2026-12-09

The library holds one published example (D15): `ozo-debian-13-guest.cfg`, a
general Debian 13 virtual machine for BIOS and UEFI, the counterpart of the
AlmaLinux 10 guest in ozo-kickstart-library. It's a starting point for people
to write their own, more secure, preseed. The OZO Linux Lab's preseed moved
to OZO-Lab on 2026-12-09.

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL
`Debian`). Contesta's official run on 2026-12-09: **green, OK to merge**,
exit 0, self-test 234/234. Reviews the same day: Commela (README rewritten),
PaulBlart (safe to merge; no critical or high).

## Blocker

None.

## Next steps

1. **Test follow-ups (Linny unless noted)**, from Contesta's audit; none
   blocks. Mutant IDs are in [KNOWLEDGE.md](KNOWLEDGE.md).
   - PS-1 missing: removing the guest's `set -e` passes. Port the kickstart
     suite's errexit rule; keep p01's chage-last point.
   - PS-2 missing: nothing checks that the layout and `guided_size` fit the
     header's minimum disk (30 GB on 22 GiB passes).
   - PS-3 missing: sudo. Assert nothing writes `sudoers.d` or drops the user
     from sudo.
   - PS-4 missing: self-test cases for the pins get_hostname, user-password
     and permit-root-login, and for a drop-in that omits
     `PasswordAuthentication`.
   - B-1 hollow: r08 changes the header URL as well as the name.
   - B-2: `run-tests.ps1` should require the `SUMMARY: all checks passed`
     line (Pshelly); add a negative control for `expect` and pin the case
     count.
   - Older: self-test cases for a run-time command name and the exact
     one-sector boundary.
2. **Readability (Commela, low):** about 29 `if`/loop lines in `pscheck.py`
   lack a comment above.

## Done but unverified

- Installing the guest with `url=` from the web server.
- The parser emulation in `tests/pscheck.py` hasn't been compared with the
  real parser (KNOWLEDGE.md, "Cross-check").

## Open questions

- Should the cross-check against the real d-i `debconf-set-selections` be
  done (a pinned, reviewed copy, run unprivileged)? Needs the human's approval.
- Per-file copyright/SPDX header in the published cfg (Lawra, optional).
