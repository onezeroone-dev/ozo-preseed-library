# Knowledge

**Since 2026-12-09 (D15) this library holds published examples only.** The lab
preseed, its tests and its knowledge are in OZO-Lab (`Builds/Debian`,
`Tests/Linux/Debian`, `agents-documentation/KNOWLEDGE-DEBIAN.md`). Entries
below about the lab file are history. The current file is
`ozo-debian-13-guest.cfg`; **Verified** by nested installs on 2026-12-09
(BIOS and UEFI, 22 GiB): swap 3812 MiB, 1940 MiB free, root locked, first SSH
login forces the password change, and `virt-install --initrd-inject` works.
Fetching it with `url=` is untested. A wrong name under `/preseed/` now gives
404 (other paths 302).

Labels: **Verified** (observed or tested, with evidence), **Inferred**
(reasoned, not tested), **Hypothesis** (to test).

## Environment and commands

- **Run the tests (PowerShell, repo root):** `pwsh tests/run-tests.ps1`. Add `-Path <folder>` to test another folder, which skips the self-test. Inside Debian: `sh tests/run-tests.sh [folder]`. Exit codes: 0 all passed; 1 a check or self-test failed, or no `*.cfg` was found; 2 a tool, WSL, the distro or a folder is missing. **Verified** 2026-12-05 by Contesta: exit 0, 181/181, 84 s.
- **Current state (2026-12-09):** `pwsh tests/run-tests.ps1` exit 0, self-test **218/218** (new: `check_lvm_size` cases l01-l04, p15-p18; second-disk guard d20, d21, p14; `/sys` sandbox d22-d25). Contesta's official rerun: **green and sound**; Linny then fixed p17 and l04 (218/218). **Verified**.
- **State on 2026-12-08 (final before the first merge):** `pwsh tests/run-tests.ps1` exit 0, self-test **203/203**, 97 s. Contesta's final official run before the merge: **Green and sound** (mutants below). New since 193: z06-z15 (D12). **Verified**.
- **Earlier state on 2026-12-08:** `pwsh tests/run-tests.ps1` exit 0, self-test **187/187** (new: z01-z05 and p12 for `check_zfs` in `pscheck.py`: `zfs-dkms` in `pkgsel/include` needs `linux-headers-amd64`, `apt-setup/contrib true`, and an echo of `options zfs zfs_arc_max=<bytes>` into `/target/etc/modprobe.d/zfs.conf`), about 95 s. Linny's run; Contesta hasn't audited the new cases. **Verified**.
- **Nested test install of the lab preseed** (Linny, 2026-12-08; recipe in the lab improvements plan, "Results 2026-12-08"): on `ozo-lab-alma10`, serve a copy of the committed file over HTTP on `192.168.122.1`, change only `netcfg/get_ipaddress` and `netcfg/get_gateway` to the 192.168.122.0/24 default network (the same values on the boot line), and install with `virt-install --location https://deb.debian.org/debian/dists/trixie/main/installer-amd64/ --cpu host-passthrough,disable=tsc-deadline --boot uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=no`, the OS disk on virtio-scsi. To log in, append a test key and `in-target chage -d -1 root` to the copy's `late_command`. About 11 minutes, DKMS build included. **Verified**.
- **Test environment:** WSL distro `Debian` (13.5) on the workstation, with `shellcheck` and `python3` installed (`debconf-set-selections` comes with debconf). The wrapper runs as root (`wsl.exe -d Debian -u root`). **Verified**.
- **Parallel runs are safe:** the runner gives `debconf-set-selections --checkonly` a private debconf database (`DEBCONF_SYSTEMRC` pointing to a temporary `debconf.conf`). Without it, parallel runs fail with exit 1 and no message (debconf database lock). **Verified** 2026-12-05 (8 of 8 parallel runs pass).
- **Documentation-only changes** need no test run. Check that the `.cfg` still passes the parser rules below if a comment in it changed.

## Architecture and key facts

- **Served at** `https://repositories.onezeroone.dev/preseed/<file>` from `main`. Before the first merge, `/preseed/` returned 302 to onezeroone.dev for every path (`/ks/` gives 404 for a missing file). **Verified** 2026-12-05 (pre-merge).
- **The preseed is tied to trixie** (`mirror/suite` and the literal codename in the Origins-Pattern lines). Debian 14 needs a new file (D2).
- **Boot:** the network and the preseed URL must be on the GRUB line, because d-i configures the network before it fetches the file. The options go before `---`; anything after it is copied into the installed system's kernel command line. The full line is in the file header and the README. **Verified** against the 13.8.0 netinst GRUB entries (`linux /install.amd/vmlinuz vga=788 --- quiet`).
- **The netinst initrd** has GNU wget with HTTPS and CA certificates, plus `hv_vmbus` and `hv_storvsc`; `hv_netvsc` comes from the nic-modules udeb. **Verified** from `debian-13.8.0-amd64-netinst.iso` 2026-12-05.
- **Disk layout:** `/dev/sda` only, GPT and LVM (VG `debian`), ext4. ESP 600 MB and `/boot` 1024 MB sit outside LVM. LVs are `/` 10 GB, `/var` 10 GB, `/var/log` 2 GB, `/var/tmp` 2 GB, `/tmp` 2 GB (on disk, to save RAM for ZFS's ARC), `/home` 4 GB, `/srv` 1 GB and swap 4 GB. The total is 36,624 MB (partman MB are 10^6 bytes). The guard minimum is 36 GiB (75497472 sectors).
- **Disk guard** (`partman/early_command`): it waits forever instead of exiting, because d-i only shows a "Failed to run preseeded command" dialog on a non-zero exit, and Continue would then partition anyway. The reason is logged with `logger -s -t ozo-disk-guard` (Alt+F4 console). **Verified** from the d-i source. ozo-kickstart-library's guard exits instead, because Anaconda's `%pre --erroronfail` aborts.
- **SSH keys-only, three layers:** the openssh-server debconf answers; the drop-in `/etc/ssh/sshd_config.d/10-ozo-linux-lab.conf`; and the main `sshd_config` reading `Include` at line 12, so the drop-in wins (first value wins in sshd). **Verified** in the trixie package.
- **Automatic updates:** `/etc/apt/apt.conf.d/52ozo-linux-lab-unattended-upgrades` sorts after the package's 20auto-upgrades and 50unattended-upgrades. It adds trixie-updates (the package default covers only the release and security) and sets `Automatic-Reboot "false"`. APT's `apt-daily-upgrade.timer` runs unattended-upgrade. **Verified** against unattended-upgrades 2.12.
- **APT keeps the previous kernel:** the kernel auto-removal keeps the running, the newest and the next-newest kernel, so after a bad kernel update the old one can be chosen in GRUB's Advanced options. **Inferred** (APT's standard apt-auto-removal behaviour, not checked on this VM).

## Pitfalls and fixes

- **The d-i preseed parser isn't debconf's Perl parser.** Only column-1 `#` lines are comments. Comments and blank lines are removed *before* backslash lines are joined. `* ? [` in a setting line can be glob-expanded. A backslash anywhere but the end of a line breaks things. The suite enforces all of these. `debconf-set-selections --checkonly` alone doesn't catch them.
- **ZFS with automatic kernel updates:** install `linux-headers-amd64` with zfs-dkms, or a new kernel boots without the ZFS module and the pools don't import. Install ZFS from trixie contrib, or backports for ZFS only, and never use the backports kernel. After boots, check `dkms status` and `dpkg --audit`. **Inferred** (Linny, 2026-12-05).
- **The host name must be on the GRUB line:** with `url=` network preseeding, d-i asks for the host name while it sets up the network, before it fetches the file, so `netcfg/get_hostname` and `netcfg/hostname` in the file come too late. Two nested installs of the same file on 2026-12-08: with `netcfg/hostname=ozo-lab-debian13` on the boot line the guest was `ozo-lab-debian13` (`/etc/hostname`, and `/etc/hosts` with the static address); without it, `debian`. The file still sets both (the forcing `netcfg/hostname` beats DHCP and reverse DNS), and the suite requires the boot-line parameter whenever a file forces a host name (r10). **Verified**.
- **State after D10 (2026-12-08):** `pwsh tests/run-tests.ps1` exit 0, self-test **193/193** (new r09-r13 and p13 for the host name), about 100 s. Linny's run. **Verified**.
- **DKMS builds ZFS for the installed kernel inside d-i:** with `pkgsel/upgrade full-upgrade`, `in-target dkms status` in `late_command` logged `zfs/2.3.9, 6.12.121+deb13-amd64, x86_64: installed` to `/var/log/installer/syslog`, and the module loaded at first boot with the ARC cap. **Verified** 2026-12-08 (nested test install); this answers the lab plan's step 5 question.
- **Stale ZFS labels stop the boot:** delete a file vdev only after `zpool labelclear -f <file>`; labels left in freed blocks made the AlmaLinux lab VM's `/var/tmp` lose its by-uuid link and the boot stop in emergency mode (2026-12-08; details in `claude/labs/ozo-linux-lab.md`). The preseed's header says so.
- **Cross-check of the parser emulation:** comparing pscheck's parser with the real d-i `debconf-set-selections` was blocked on 2026-12-05. The draft (`crosscheck.sh`) fetched unpinned code from salsa and ran it as root. A safe version would use a pinned, reviewed copy run unprivileged, in a container or the Linux lab. It needs the human's approval.

## Developed expertise

- **The test checks are heuristics against honest mistakes**, not a shell parser and not protection against hostile input. Where the reader can't follow the shell, it fails closed with "can't vouch". The out-of-reach constructs are listed in README "Known limits". Contesta found that chasing every adversarial bypass is an arms race, so new findings of that kind go into Known limits unless they're plausible honest mistakes (D7).
- **The guard sandbox** (`run_guard` in `tests/pscheck.py`) runs the preseed's guard as `nobody`, with no network (unshare and setpriv), an empty environment, a PATH of stubs and a small tool list, and a 10 s limit. Command names given by path or worked out at run time fail. Known gap: `PATH=` assignments and `command -p` (STATUS.md step 3).

## Hypotheses to test

- The static `netcfg/*` values on the GRUB line apply at critical priority with no DHCP attempt.
- `/dev/sda` is the 40 GiB OS disk at SCSI LUN 0 on the Hyper-V VM.
- `grub-installer/force-efi-extra-removable` plus the EFI entry boots on Hyper-V Gen 2.
- The installed NIC is `eth0`.

## Contesta's mutants (2026-12-09 evening; harness in the scratchpad, not kept)

Official run: `pwsh tests/run-tests.ps1` exit 0, self-test **234/234**, 1
preseed. Verdict: green, OK to merge, no blockers. Each mutant ran in a copy.
The earlier lists below are about the lab file, now in OZO-Lab.

- **PC, the Debian guest. Killed:** 1/2 root-login true/missing; 3 `passwd -u
  root`; 4 no chage; 5 `-d 1`; 6 wrong account; 7 chage in the installer; 15
  guard off; 16 threshold low; 17/18 threshold -1/+1 sector; 19 no wait; 20
  missing disk passes; 21 wrong disk; 22 header 10 GiB; 26 max; 27 MAX; 28
  `100 %`; 29 19 GB; 31 no BIOS; 32 no UEFI; 34 empty-password drop-in; 35
  in-target sed sshd; 36 lab first line; 37 renamed; 38 auto-reboot; 39 other
  username; 40 permit-root-login; 41 password; 42 host name; 44 http; 48 two
  disks; 49 `&& chage`. **Survived:** 8 no `set -e`; 9 `sed || true`; 10
  NOPASSWD; 11 deluser sudo; 12 sudo package gone; 13 user-default-groups; 14
  no ssh-server task; 23 header+guard 12 GiB; 24 guided 30 GB; 25 same + root
  14 GB; 30 max with the last volume unbounded (as designed); 33 msdos label;
  43 harmless early_command; 45 no firewalld; 46 no partman/confirm; 47 no joe.
- **PK, pscheck.py. Killed:** 1 opt-in ignores the root lock; 2 lock alone
  enough; 3 drop-ins skipped; 4/5/6 max/empty/100% ok; 7/8 always/never
  bounded; 9/10 BIOS/UEFI; 12 lab URL; 13 lab first line; 14-1/2/3/6/7/8 pins
  root-login, make-user, username, password-authentication, disk, bootdev; 15
  firmware not called; 16 empty passwords; 17 user not listed; 18 guard not
  run; 19/20/21 guard cases dropped; 22 kbd; 23 network; 24 boot-line host
  name; 25 ZFS; 27 firmware on every disk. **Survived:** 11 lab file name;
  14-0/4/5 pins get_hostname, user-password, permit-root-login; 26
  PasswordAuthentication optional.
- **PR, the runner. Killed:** 1 no early-end check; 2 code ignored; 3 exits
  early; 4 no `main`. **Survived:** 5 jumps to summary; 6 run-tests.sh last
  line lost. **PF, the fixture. Killed:** 1 password login on; 2 ZFS note gone.

## Contesta's mutants (2026-12-08; harness in the scratchpad, not kept)

Final run at caadbed; each mutant changes a copy of the lab preseed.

- **Killed:** P2/P2b zfsutils kept without dkms or headers; P3 later `>>`
  ARC 0; P5 zfs.conf overwritten; P6 host name on one boot line; P11 cap to
  `/etc`; P12 `options spl`; P13 header Hostname missing; P14/P28 contrib
  removed or false; P15 upper-case host; P16/P35 ARC below 64 MiB; P17
  second ARC 0; P18 printf into a later file; P19 `| in-target tee`; P22
  late_command apt install without cap; P23 add-kernel-opts ARC 0; P24/P30
  cap write inside a conditional; P26 dkms without headers; P29
  `zfsutils-linux:amd64`; P31 in-target sed on zfs.conf; P32 `cd` then a
  relative write; P34b `test && in-target apt-get install`; P37 aptitude
  with `=version`; P39 cp into modprobe.d; P40 `--no-install-recommends`.
- **Survived, documented limits:** P1 extra words after the header Hostname;
  P10 MariaDB opened by a 99-*.cnf (no MariaDB rule in the preseed); P33
  `in-target sh -c 'apt-get install ...'`.
- **Survived, equivalent:** P20, P21, P25, P27, P36 (exactly 64 MiB), P38.
- **Survived, not claimed rules:** P7 no update-initramfs; P8 hostname in
  late_command; P9 licence note removed.

## Contesta's mutants (2026-12-09; harness `mutants_psl.py` was in the scratchpad, not kept)

Each against `sh tests/run-tests.sh` in a copy. Killed: L01 `check_lvm_size` not called from `lint`; L02 `guided <= needed` (p16); L03 `guided < needed - 1`; L04 no "second disk as big" case; L05 second disk at minimum-1; L06 no "small second disk passes" case; L07 non-`$lvmok` entries counted; L10 size check when the method isn't lvm (p18); L11 `run_guard` ignores other disks; L12-L15 the `sys` check weakened; L16 no `/sys` rewrite (kill depends on the host's real sda). L08 (TB scale) and L09 (kB scale) survived her rerun; Linny then changed p17 to `0.035 TB` and l04 to `34999999 kB` so both depend on the unit (not re-run by Contesta). Known limit: obfuscated `/sys` paths (quotes, backslash, globs) aren't caught (documented in `run_guard`).
