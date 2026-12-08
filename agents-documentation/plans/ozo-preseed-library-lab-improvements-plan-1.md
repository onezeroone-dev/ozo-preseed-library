# ozo-preseed-library: lab improvements, plan 1

**Status: Implemented on `development`, live-tested in a nested guest, not
merged** (Linny, 2026-12-08). Drafted 2026-12-06; approved by the human
2026-12-08 (D9) and revised the same day from the hand restore (see
"Revision 2026-12-08"). It reaches `main` only through merge-release without
a release.

## Revision 2026-12-08 (Linny)

The human reinstalled the lab VM from the unchanged preseed, and Linny
restored the tooling by hand (kernel 6.12.121+deb13-amd64), which re-checked
every step below. Changes to the plan from that evidence:

- **`acl` and `attr` added** to `pkgsel/include`: added to the lab VM on
  2026-12-07 for ozo-rdiff-backup's ACL tests. Parity with the kickstart.
- **MariaDB confirmed:** Debian's `50-server.cnf` line 27 sets
  `bind-address = 127.0.0.1` on the reinstalled VM, so no extra file.
- **Header: ZFS test-pool pitfall** (`zpool labelclear -f <file>` before
  deleting a file vdev), as in the kickstart (parity).
- **Unchanged findings:** `vgs` still shows `VFree 0` on the reinstalled VM
  (see "Other things noticed"); the host name stays `debian`.
- **Tests:** the suite gained the rules this plan suggested (z01-z05, p12);
  the live test is a nested install, not a reinstall of the lab VM (the
  human's instruction, 2026-12-08). Results are in "Results 2026-12-08".
- **Open questions:** answered by the human (D10): the packaging tools are
  added and the host name is `ozo-lab-debian13` (see "Results 2026-12-08,
  second round").
- **Parity (D6):** the deliberate differences from the kickstart are that
  Debian packages the bats helpers (no GitHub fetch), MariaDB needs no
  configuration, ZFS is built by DKMS (so no `modules-load.d` entry and no
  release RPM), the ARC cap is 512 MiB for the 4 GB VM, and there's no
  libvirt (no nested virtualization on this VM). Since D10 both files set
  the lab host name, and each installs its own distribution's packaging
  tools (RPM tools in the kickstart; devscripts, debhelper, lintian,
  piuparts, mmdebstrap, qemu-user-static and podman here).

## Goal

On 2026-12-06 Linny installed a Linux test toolchain on `OZO Linux Lab
Debian` by hand (recorded in `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`,
"Using the lab"). This plan moves every general part of that work into the
lab preseed, so a rebuilt VM comes up ready for testing with less hand work.
It's the Debian half of ozo-kickstart-library's
`plans/ozo-kickstart-library-lab-improvements-plan-1.md`; keep the two in
step (the parity rule, D6).

**Scope rule (the human, 2026-12-06):** general only, so the VM stays useful
to people outside One Zero One. No agent or personal SSH keys (the
2026-12-05 decision in `ozo-linux-lab.md`, "SSH keys", stands), no inter-VM
keys, no One Zero One repositories or packages, no `/root/work`. Those stay
manual steps in the lab notes.

Everything below was checked by hand on Debian 13 (kernel
6.12.118+deb13-amd64) on 2026-12-06 (**Verified** on the running VM), except
where it says **Untested in d-i**: a command that worked on a running system
may behave differently in the installer.

Remember the file's parser rules (its header, "Syntax"): no `*`, `?` or `[`
on setting lines, no comment or blank line after a line ending in a
backslash, and comments only in column 1.

## Changes

### 1. Turn on the `contrib` component

ZFS (`zfs-dkms`, `zfsutils-linux`) is in `contrib`. Add:

```
d-i apt-setup/contrib boolean true
```

On the VM, `contrib` was added by hand to every `deb` and `deb-src` line of
`/etc/apt/sources.list` (trixie, trixie-security, trixie-updates). Never the
backports kernel: ZFS from trixie's own `contrib` builds against the stable
kernel.

### 2. More packages in `pkgsel/include`

Extend the existing line (one line, no wildcards):

```
d-i pkgsel/include string sudo hyperv-daemons firewalld chrony apparmor joe screen bzip2 curl ca-certificates bash-completion git rsync shellcheck bats bats-support bats-assert bats-file rdiff-backup mariadb-server mariadb-client linux-headers-amd64 zfs-dkms zfsutils-linux
```

- Versions 2026-12-06: git 2.47.3, rsync 3.5.0, shellcheck 0.10.0, bats
  1.11.1, bats-support 0.3.0, bats-assert 2.1.0, bats-file 0.4.0,
  rdiff-backup 2.2.6, MariaDB 11.8.9, ZFS 2.3.9.
- The bats helpers land in `/usr/lib/bats/`, bats's default
  `BATS_LIB_PATH`, so `bats_load_library bats-support` works with no setup.
- **MariaDB needs no extra configuration here:** Debian's
  `50-server.cnf` already sets `bind-address = 127.0.0.1`, and the service
  is enabled by default. (On the VM a redundant
  `/etc/mysql/mariadb.conf.d/99-ozo-linux-lab.cnf` was added by hand;
  the preseed doesn't need it.) Root authenticates by unix socket, so no
  password goes in the public file.
- `linux-headers-amd64` must come with `zfs-dkms`, or a later kernel boots
  without the ZFS module (the 2026-12-05 note in the lab file).
- Optional, from the 2026-12-04 software list and not installed yet:
  `devscripts debhelper lintian piuparts mmdebstrap qemu-user-static podman`.
  Add them if Debian packaging tests are planned for the lab.

### 3. The zfs-dkms licence note

`zfs-dkms` shows a debconf note about the CDDL and GPL licences. At
`priority=critical` it shouldn't be shown, but to be safe preseed it as seen:

```
zfs-dkms zfs-dkms/note-incompatible-licenses note
```

(The same line was fed to `debconf-set-selections` on the VM before
`apt-get install`.)

### 4. ZFS ARC cap, in `late_command`

Add, before the final `chage` (each line ending `; \` like the others):

```
    echo '# Lab: cap the ZFS ARC at 512 MiB on this 4 GB VM' > /target/etc/modprobe.d/zfs.conf; \
    echo 'options zfs zfs_arc_max=536870912' >> /target/etc/modprobe.d/zfs.conf; \
    in-target update-initramfs -u; \
    in-target dkms status; \
```

and a numbered line in the comment block above `late_command`.

- 512 MiB suits the 4 GB build sheet (the default is half of RAM, which
  would squeeze MariaDB and the test runs).
- `in-target dkms status` only prints, so the install log shows whether the
  module built for the installed kernel.
- Debian's `zfs-load-module.service` loads the module at boot (checked after
  a reboot on 2026-12-06), so unlike AlmaLinux no `modules-load.d` entry is
  needed.

### 5. Things that can't be done at install time

- **Loading and testing ZFS.** The installer runs its own kernel, so the
  module can only be checked after the first boot: `lsmod | grep zfs`,
  `cat /sys/module/zfs/parameters/zfs_arc_max`, `dkms status`.
- **Whether DKMS builds for the right kernel in d-i.** The zfs-dkms
  post-install script builds for the kernels whose headers are present. If
  `pkgsel/upgrade full-upgrade` brings a newer kernel than the netinst's,
  the module must build for that one. **Untested in d-i**; the
  `dkms status` line in step 4 shows the result, and the first-boot check
  confirms it. If it fails, the fallback is
  `in-target dkms autoinstall -k <version>` for each installed kernel in
  `late_command`, which needs the version without wildcards.
- **Install time.** Building ZFS with DKMS on 2 vCPUs took several minutes
  on the running VM (the whole `apt-get install` ran for over 3 minutes).
  Expect the install to take that much longer.

### 6. Header comment

Update the header to list what the VM now has (test tools, MariaDB on
localhost, ZFS from `contrib` with DKMS and the ARC cap) and the expected
extra install time.

## Not for the preseed (manual, in the lab notes)

- SSH keys of any kind, including the inter-VM root keys used for ZFS send
  and receive tests.
- `/etc/hosts` names for the other lab VM, and the host name. The preseed
  sets `debian`, and the installer also writes `172.16.1.4 debian` into
  `/etc/hosts`; Linny replaced both by hand with `ozo-lab-debian13` to match
  the SSH alias. **Question for the human:** should the lab preseed use a
  more distinctive generic name (for example `debian-lab`)? Same question
  as in the kickstart plan.
- One Zero One repositories and packages.
- `/root/work`.
- The Hyper-V checkpoint.

## Other things noticed (not part of this plan's changes)

- **The volume group has no free space, and swap is 9.6 GB, not 4 GB.** The
  recipe's comment says the volumes total 35,000 MB and leave about 6 GB free
  in the volume group, but on the installed VM `vgs` shows `VFree 0` and the
  `swap` LV is 9.63 GiB (the other LVs match the recipe). **Inferred:**
  `partman-auto-lvm/guided_size max` let partman grow swap into the free
  space, or the recipe's swap maximum isn't honoured. Worth checking in the
  first-install checklist (STATUS.md steps 1-2), and fixing either the
  recipe or the comment.
- **Hyper-V file copy** (`Copy-VMFile`) doesn't work: `hyperv-daemons` is
  installed, but `hv-fcopy-daemon` is inactive. **Inferred:** on kernel 6.12
  the file-copy daemon needs a UIO-based setup that isn't done. Not needed,
  since SSH covers it.

## Tests

- The library's suite (`tests/run-tests.sh`, with `pscheck.py`) must stay
  green; it enforces the parser rules, so run it on the edited file.
  `debconf-set-selections --checkonly` in the WSL `Debian` distro as well.
- New rules worth adding: `zfs-dkms` in `pkgsel/include` implies
  `linux-headers-amd64` and `apt-setup/contrib`, and the lab preseed caps
  the ARC.
- Live test: reinstall `OZO Linux Lab Debian` (or restore the
  `tools installed 2026-12-06` checkpoint instead if a reinstall isn't
  wanted), then check after the first boot: `dpkg -l` for the packages,
  `lsmod | grep zfs`, the ARC cap, `dkms status`, a file-backed throwaway
  pool, `ss -ltn | grep 3306` (127.0.0.1 only), and a one-line bats test that
  loads all three helpers.

## Results 2026-12-08 (Linny)

- **Suite:** `pwsh tests/run-tests.ps1` exit 0, self-test 187/187 (new
  z01-z05, p12), about 95 s. It includes `debconf-set-selections --checkonly`
  and ShellCheck of `late_command`.
- **Live test, nested** (the human's instruction: don't reinstall the lab
  VM): on `ozo-lab-alma10`, `virt-install --location
  https://deb.debian.org/debian/dists/trixie/main/installer-amd64/` with
  `--cpu host-passthrough,disable=tsc-deadline`, UEFI with Secure Boot off,
  2 GiB, 2 vCPUs, a 40 GiB OS disk and two 10 GiB data disks on virtio-scsi,
  and the README's boot options with the nested addresses. The preseed was
  the committed `development` file served from the VM over HTTP, changed only
  in `netcfg/get_ipaddress` (192.168.122.4) and `netcfg/get_gateway` and in a
  test harness appended to `late_command` after the `chage` (a test key for
  root and `chage -d -1 root`, so the guest could be checked over SSH). The
  install, including the DKMS build, took about 11 minutes and rebooted on
  its own.
- **Checked in the installed guest, all as planned:** every package in
  step 2 (ZFS 2.3.9, MariaDB 11.8.9, bats 1.11.1 with its helpers 0.3.0,
  2.1.0, 0.4.0); `contrib` on all six `sources.list` lines; `dkms status`:
  `zfs/2.3.9, 6.12.121+deb13-amd64, x86_64: installed`, and the same line
  from `in-target dkms status` in `/var/log/installer/syslog` (so DKMS built
  for the installed kernel, the step 5 question); `dpkg --audit` clean; ZFS
  loaded at boot with `zfs_arc_max` 536870912; a file-backed pool created,
  destroyed and label-cleared; MariaDB enabled, active, 127.0.0.1:3306 only;
  a test loading all three bats helpers passes; `LocalRTC` no; `sshd -T`
  key-only; firewalld ssh only; the data disks blank.
- **Still seen:** `vgs` shows `VFree 0` (see "Other things noticed").

## Results 2026-12-08, second round (D10)

- **The human's answers (D10):** set the host name `ozo-lab-debian13`, and
  add the optional Debian packaging tools now.
- **Packaging tools:** `devscripts debhelper lintian piuparts mmdebstrap
  qemu-user-static podman` added to `pkgsel/include`. On the real Debian lab
  VM, `apt-get -s install` resolved all seven (296 packages with
  dependencies, about 220 MB to download and 930 MB on disk). Linny then
  installed them there too (devscripts 2.25.15+deb13u1, debhelper 13.24.2,
  lintian 2.122.0+deb13u1, piuparts 1.6.0, mmdebstrap 1.5.7-1+deb13u1,
  qemu-user-static 10.0.13, podman 5.4.2); the VM's checkpoint predates them.
- **Host name: the GRUB line is what sets it.** d-i asks for the host name
  while it sets up the network, before it fetches the file. So the file sets
  `netcfg/get_hostname` and the forcing `netcfg/hostname` (which also beats
  DHCP and reverse DNS), and the GRUB line in the header and README now ends
  with `netcfg/hostname=ozo-lab-debian13`. **Verified** with two nested
  installs of the committed file: with the documented GRUB line the guest is
  `ozo-lab-debian13` (`hostname`, `/etc/hostname`, and `/etc/hosts` with its
  address); with the same line minus that parameter it came up as `debian`,
  the file's values notwithstanding.
- **Suite:** the host name is pinned in `REQUIREMENTS`
  (`netcfg/get_hostname` and `netcfg/hostname`), and when a file forces a
  host name `check_network` requires it on every boot line before `---`, in
  `netcfg/get_hostname` and in the header. New cases r09-r13 and p13.
  `pwsh tests/run-tests.ps1` exit 0, 193/193, about 100 s.
- **The same nested guests** also had the seven tools installed and ZFS
  built by DKMS with the 512 MiB cap; the install took about 19 minutes with
  three guests running at once (about 11 for one).
- **Parity (D6):** the kickstart pins its host name the same way; the
  difference is where it must appear (Anaconda reads the `network` line
  after fetching the file; d-i needs it on the boot line). The kickstart has
  the RPM tools and this file the Debian ones.

## Open questions for the human

Both answered by the human on 2026-12-08 (D10); kept below for the record.


1. Add the optional Debian packaging tools now (step 2)?
2. Give the lab preseed a more distinctive generic host name?
