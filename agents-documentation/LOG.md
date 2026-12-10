# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-09 (merge to main, published examples only)

- Agents: the consultant (merge-release).
- Squash-merged PR #4 into `main` (0f86915, "Add a Debian 13 guest example; hold published examples only"); no release, by the human's choice. `development` rebuilt from the new `main`.

## 2026-12-09 (Debian guest example, published examples only)

- Agents: the consultant, Linny, Commela, PaulBlart, Contesta.
- The lab preseed and its tests moved to OZO-Lab (D15). Linny wrote `ozo-debian-13-guest.cfg` and installed it nested on BIOS and UEFI; confirmed the lab's swap bug (`guided_size max`) and added a rule for it.
- Commela rewrote the README (PaulBlart's merge blocker: it still described key-only SSH). Linny closed L2 and a false green.
- Contesta: green, OK to merge (234/234). Follow-ups in STATUS step 1.

## 2026-12-09 (merge to main)

- Agents: the consultant (merge-release).
- Squash-merged PR #3 into `main` (49d8e15, "Hold lab and example preseeds only; stricter LVM and guard checks"); no release, by design; the web server serves the new `main` within minutes. `development` rebuilt from the new `main`.

## 2026-12-09 (R210 II work, moved out)

- Agents: the consultant, Linny, Commela, PaulBlart, Lawra, Contesta.
- Linny wrote a production preseed for a PowerEdge R210 II and an ISO build script here; PaulBlart's H1 (a fetched preseed from a public, auto-served `main`) led the human to move production work to the private ozo-customize-linux-isos (D14). Nothing R210 was committed here.
- Kept: `check_lvm_size`, second-disk guard cases, fail-closed `/sys` sandbox. Found: the lab preseed's `guided_size max` very likely leaves no free VG space (STATUS step 4).
- Commela restored the lab-only README. Contesta: green and sound (218).

## 2026-12-09 (merge to main)

- Agents: the consultant (merge-release).
- Added `SECURITY.md`, then squash-merged PR #2 into `main` (819373f, "Lab preseed installs test tooling, MariaDB, ZFS and packaging tools"); no release, by design. `development` rebuilt from the new `main`.
- The served preseed gave 200 but was still the previous `main` at 01:11 MST; the human confirms the pull.

## 2026-12-08 (lab improvements, reviews and hardening)

- Agents: consultant, Linny, Commela, Lawra, PaulBlart, Contesta
- Commela updated the README; Lawra passed it (GPL-2.0-only wording, D11;
  ZFS/CDDL sentence). PaulBlart: no findings in the preseed.
- Contesta audited three times; Linny hardened `check_zfs` (193 to 203
  cases, D12). Final: Green and sound, OK to merge.

## 2026-12-05 (OZO Linux Lab ready)

Agents: the consultant.

- Linny's lab-VM SSH key was put on both lab VMs, and the human declared the OZO Linux Lab ready. The consultant verified key login as root and that a password is refused. The first-install checks in STATUS.md are now unblocked, for Linny in another session.
- The human decided not to bake Linny's key into the lab preseed (see DECISIONS.md).

## 2026-12-05

- Agents: consultant, Linny, Commela, Lawra, Contesta, Pshelly
- Project created. The consultant added LICENSE (GPL-2.0); the human added `index.html`. Linny wrote `ozo-linux-lab-debian-13-vm.cfg` (static 172.16.1.4, disk guard, keys-only SSH, unattended-upgrades applying everything with no reboot, at the human's request) and the test suite.
- Commela wrote the README. Lawra found no licensing blockers; the human chose the copyright holder (their legal name) and kept the "version 2 (GPL-2.0)" wording.
- Contesta audited three times: "green but hollow", then "green with gaps" twice. Linny hardened the suite (84 → 144 → 181 cases); her final verdict is green and sound, fit to report at merge (exit 0, 84 s).
- Parity work with ozo-kickstart-library (Pshelly's wrapper comments in both, aligned checkers, an AlmaLinux lab disk guard and automatic updates). The parser cross-check was blocked by auto mode (KNOWLEDGE.md). No real install yet.
