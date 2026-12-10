# Plan

## Goal

A public library of debian-installer preseeds, starting with the OZO Linux
Lab Debian VM. Each preseed must be safe to publish (only the intentional,
expired dictionary password, and no personal details) and valid for its
release. Each must be documented and checked by an automated test suite. The
library is kept at parity with ozo-kickstart-library.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [x] **M1: Lab VM preseed** (2026-12-05): `ozo-linux-lab-debian-13-vm.cfg` by Linny, with static network, disk guard, keys-only SSH, firewalld, and automatic updates with no reboot (D2-D4).
- [x] **M2: Automated test suite** (2026-12-05): `tests/run-tests.sh`, `tests/pscheck.py` and `tests/self-test.sh` (181 cases) by Linny, and the `tests/run-tests.ps1` wrapper by Pshelly. Contesta audited it three times; her final verdict is green and sound, fit to report at merge.
- [x] **M3: Documentation and licence** (2026-12-05): README by Commela; LICENSE (GPL-2.0); copyright line `Copyright (C) 2026 Andy Lievertz` (D5). Lawra reviewed the licence, attribution and disclosure twice and passed both.
- [x] **M4: Parity with ozo-kickstart-library** (2026-12-05): wrapper, test rules, automatic updates, disk guard, copyright and README structure aligned (D6).
- [x] **M7: Lab improvements** (2026-12-08, D9-D12): test tooling, MariaDB, ZFS with DKMS, packaging tools, host name; checker hardened (self-test 203); PaulBlart no findings; Contesta Green and sound; Lawra passed. Needs the human's merge to publish. Plan: [plans/ozo-preseed-library-lab-improvements-plan-1.md](plans/ozo-preseed-library-lab-improvements-plan-1.md)
- [x] **Published examples only, with a Debian 13 guest** (2026-12-09, D15): the lab preseed moved to OZO-Lab; Contesta: green, OK to merge.
- [x] **M5: First real install** on `OZO Linux Lab Debian`, after the merge to `main` (STATUS.md steps 1-2). **Done 2026-12-09:** reinstalled and checked by Linny; the file has since moved to OZO-Lab.
- [ ] **M6: Test-suite follow-ups** from Contesta's final audit (STATUS.md step 3).

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-preseed-library-lab-improvements-plan-1.md` | Draft | Lab preseed improvements: the general test tooling Linny installed by hand on the Debian lab VM on 2026-12-06 (contrib, test tools, MariaDB, ZFS DKMS with ARC cap). Written 2026-12-06 by Linny; two open questions for the human. Pairs with ozo-kickstart-library's lab-improvements plan 1. |
