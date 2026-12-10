# Decisions

Append-only. Newest at the bottom.

## D1: GPL-2.0, served from `main` under /preseed/ (2026-12-05)

- **Decision:** The project is GPL-2.0, with the LICENSE text copied verbatim from ozo-kickstart-library. `main` is pulled to the web server and served at `https://repositories.onezeroone.dev/preseed/`. `index.html` (the human's file) redirects other requests to https://onezeroone.dev.
- **Why:** Decided by the human, the same as ozo-kickstart-library.
- **Revisit if:** The hosting changes.

## D2: File name includes the release (2026-12-05)

- **Decision:** `ozo-linux-lab-debian-13-vm.cfg`. The VM name stays version-free (`OZO Linux Lab Debian`).
- **Alternatives:** A version-free file name.
- **Why:** Linny's choice: the file is tied to trixie, and Debian 14 needs a new file. It matches `ozo-linux-lab-almalinux-10-vm.cfg`.

## D3: The preseed installs the base system only (2026-12-05)

- **Decision:** It installs the ssh-server task, sudo, hyperv-daemons, firewalld, chrony, apparmor, joe, screen, bzip2, curl, ca-certificates, bash-completion and unattended-upgrades. Lab tooling (ZFS, packaging tools, podman, bats and so on) comes later, by Ansible or OZO-Linux-Lab-Install-VMs.
- **Why:** Linny's design: ZFS is deliberate work on the data disks, the tool list changes more often than the base install should, and the public file should stay generic.

## D4: Automatic updates install everything, never reboot (2026-12-05)

- **Decision:** unattended-upgrades installs all updates from trixie, trixie-security and trixie-updates, daily, with `Automatic-Reboot "false"`.
- **Alternatives:** Security only; download only (the AlmaLinux lab kickstart's earlier choice because of ZFS).
- **Why:** Decided by the human: a timed reboot would interrupt use of the lab VM, and it gets power-cycled often enough in normal use for kernels to take effect. The ZFS risk is handled by the headers note (KNOWLEDGE.md).
- **Revisit if:** A kernel update breaks ZFS in practice.

## D5: Copyright line with the human's legal name (2026-12-05)

_The rejected "GPL-2.0-only wording" alternative is adopted by D11 (2026-12-08)._

- **Decision:** `Copyright (C) 2026 Andy Lievertz` sits beside the licence statement in README. The licence wording stays "version 2 (GPL-2.0)", with no "only" and no SPDX headers.
- **Alternatives:** "One Zero One" (the placeholder); the legal name plus the brand; "GPL-2.0-only" wording (Lawra's suggestion).
- **Why:** Decided by the human: "One Zero One" isn't a legal entity. The global rule (Orchestrator `claude/CLAUDE.md`, "Copyright notices") now requires the line and sets the year range.
- **Revisit if:** The project is published in a year after 2026: extend the range.

## D6: Parity with ozo-kickstart-library (2026-12-05)

- **Decision:** Keep the two libraries at parity: the same wrapper (apart from the distro name), the same structure of test rules and fail-closed behaviour, pins keyed by file name, a disk guard in each lab file, the same automatic-update policy, the copyright line, and the same README section order and wording where the content is equal.
- **Why:** Requested by the human.
- **Revisit if:** Never silently; differences must be deliberate (Debian versus EL).

## D7: Test-suite scope: honest mistakes, fail closed (2026-12-05)

- **Decision:** The checks guard against honest mistakes. Constructs they can't follow fail closed. Adversarial bypasses (`find -exec`, awk `system()`, chroot heredocs and background jobs after the chage, `SSHD_OPTS`, openssh-server from late_command, a "not found" hidden by `2>/dev/null`) are documented in README Known limits instead of being chased.
- **Alternatives:** Keep hardening after each audit round.
- **Why:** The consultant's judgement after Contesta's third round: it's an arms race a heuristic checker can't win. The human accepted the bounded final round.
- **Revisit if:** The library takes files from contributors who aren't trusted.

## D8: Don't bake Linny's SSH key into the lab preseed (2026-12-05)

- **Decision:** `ozo-linux-lab-debian-13-vm.cfg` installs no SSH key for root. After each install, Linny's lab-VM key is added by hand (`~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`, "Putting the key on a lab VM").
- **Alternatives:** install `linny-lab-vms_ed25519.pub` for root from the preseed, so a rebuilt VM trusts Linny from first boot (the consultant's suggestion).
- **Why:** Decided by the human. The OZO Linux Lab is meant to be useful to other people too, and giving Linny keys is a One Zero One arrangement just for the human, the consultant and Linny.
- **Revisit if:** the lab files gain a way to add operator-supplied keys that others can use too.

## D9: Lab improvements plan approved (2026-12-08)

- **Decision (the human, 2026-12-08):** approve
  [plans/ozo-preseed-library-lab-improvements-plan-1.md](plans/ozo-preseed-library-lab-improvements-plan-1.md): move the general parts of the lab
  toolchain into `ozo-linux-lab-debian-13-vm.cfg`. Linny may revise the plan first, using the
  evidence from his 2026-12-08 hand restore of the rebuilt lab VMs (the
  human had reinstalled both from the unchanged cfg files).
- **Still applies:** the plan's scope rule (general only; no agent or
  personal keys, no inter-VM keys, no One Zero One repos or packages), and
  the change reaches `main` only through merge-release without a release,
  after a test install.
- **Why:** the 2026-12-08 rebuild showed how much hand work a rebuild costs.

## D10: Answers to the lab plan's open questions (2026-12-08)

- **Decision (the human, 2026-12-08):** keep the bats helpers fetched from
  GitHub at pinned tags (kickstart Q1); keep podman (kickstart Q3); **set
  the host names in the lab cfg files**, `ozo-lab-alma10` and
  `ozo-lab-debian13` (kickstart Q2, preseed Q2); **add the optional Debian
  packaging tools** to the Debian lab VM now (preseed Q1).
- **Why:** the lab doc and SSH aliases rely on the names, so a rebuild
  should need no hand step; the packaging tools prepare for future `.deb`
  work. The kickstart already carries the RPM tools, so parity holds (D6).

## D11: Licence wording "version 2 only (GPL-2.0-only)" (2026-12-08)

- **Decision:** the README states "GNU General Public License, version 2 only (GPL-2.0-only)". Supersedes the wording in D1 and the rejected alternative in D5.
- **Why:** the global rule (Orchestrator `claude/CLAUDE.md`, "Copyright notices", recorded after D5) sets this wording for every OZO project. The licence is unchanged: GPLv2 section 9 already made "version 2" mean version 2 only (Lawra, 2026-12-08).

## D12: Stricter ZFS checks (2026-12-08)

- **Decision:** `check_zfs` also triggers on `zfsutils-linux` and on apt installs in `late_command` (with or without `in-target`, with `:arch` or `=version`); the ARC cap is the last value across echo-written `/target/etc/modprobe.d/*.conf` in name order, at least 64 MiB, and not lowered on the kernel line; anything else that changes modprobe.d fails closed.
- **Why:** Contesta's mutants P2, P3, P16, P18, P19, P22, P23, P29; each rule has self-test cases the old checker misses. PaulBlart found nothing to fix in the preseed (Debian's signed archive).

## D13: The library may hold production preseeds, removed after install (2026-12-09)

- **Decision:** besides example and lab preseeds, the library may at times hold a preseed for a production system. The web server serves only exact file names under `/preseed` (and `/ks`), with no directory listings, and the human generally removes a production preseed from the library once its OS install is complete.
- **Why:** the exact-name serving limits exposure until the install is done. The human knows this is obscurity, not security, so a production preseed still never carries a secret (no real password; public keys only), and docs must not overstate the protection. Stated by the human when Linny wrote `ozo-debian-13-poweredge-r210-ii.cfg`. The same practice applies to ozo-kickstart-library.

## D14: Lab and example preseeds only; production goes into private ISOs (2026-12-09, supersedes D13)

- **Decision:** this public library holds lab and published example preseeds only. A production server's preseed is baked into a private installer ISO in the private repo ozo-customize-linux-isos and is never fetched from here. Branch protection on `main` isn't needed for that reason. The R210 II preseed and its ISO build script, started here on 2026-12-09, moved there before they were ever committed.
- **Why:** PaulBlart's H1 (2026-12-09): with a fetched preseed, whoever can get a commit onto the public, auto-served `main` (or compromise the web server) decides what runs as root on the production server, and the server's details stay public in git history (M1). The lab VMs that still fetch from here are disposable. The human, 2026-12-09; same as ozo-kickstart-library D23.

## D15: Published examples only; the lab preseed moves to OZO-Lab (2026-12-09)

- **Decision (the human):** this library holds published examples only. The lab preseed moved to OZO-Lab (`Builds/Debian`), to be baked into a customized ISO by OZO-Lab-Customize-ISOs; the web server has no part in the lab any more. Supersedes the lab part of D14; D3, D8, D9, D10 and D12 now concern OZO-Lab.
- **New example (the human):** `ozo-debian-13-guest.cfg`, combining the lab preseed's partitioning (with swap fixed at 4 GB by a numeric `guided_size`) and the AlmaLinux guest's concepts (root locked, a `user` account with the password `password`).
- **Also accepted (the human, 2026-12-09):** the example guests allow SSH with the published password `password` until the first login, given clear warnings (PaulBlart M2: whoever logs in first takes the guest over). "The intent is they will be a starting point for someone to write their own [more secure] preseed." `SECURITY.md` says the published password alone isn't a vulnerability.
- **Also:** `pscheck.py` requires password SSH to be declared in `REQUIREMENTS` together with a locked root (PaulBlart L2). `tests/fixtures/static-server.cfg.txt` keeps the lab-style checks tested; it's inert.
