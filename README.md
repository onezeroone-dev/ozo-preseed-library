# OZO Preseed Library

The OZO Preseed Library is a small collection of preseed files for unattended Debian installs. A preseed file answers every question the Debian installer (debian-installer) would otherwise ask, so a machine installs from start to finish without anyone at the keyboard. It's the Debian counterpart of [the OZO Kickstart Library](https://github.com/onezeroone-dev/ozo-kickstart-library), which does the same for AlmaLinux.

The files are examples and lab builds for the OZO Linux Lab. None of them is meant to build a production server as it stands. Read a file before you use it, and copy and adapt it for your own needs.

## Preseeds

| File | Target | Purpose |
| --- | --- | --- |
| `ozo-linux-lab-debian-13-vm.cfg` | Debian 13 (trixie) Hyper-V Generation 2 VM | The OZO Linux Lab's Debian virtual machine, `OZO Linux Lab Debian` (host name `ozo-lab-debian13`), with a static address, SSH by key only, automatic updates and the lab's test tools. |

The file installs a base system (an SSH server, `sudo`, the Hyper-V guest daemons, `firewalld`, `chrony`, AppArmor, `joe`, `screen`, `bzip2`, `curl`, `ca-certificates`, `bash-completion` and `unattended-upgrades`) and the lab's tools: test tools, MariaDB, OpenZFS and the Debian packaging tools (see [What the install does](#what-the-install-does)). The file starts with a header that lists its hostname, release, network, disk and address settings.

The file name includes the Debian release, because the file is tied to Debian 13 (trixie). Debian 14 will need a new file.

**Warning:** the preseed erases the disk `/dev/sda`. It writes a new GUID Partition Table (GPT) and removes any Logical Volume Manager (LVM) or RAID setup already on that disk. It doesn't touch the VM's other disks, and it stops before partitioning if `/dev/sda` is missing or smaller than 36 GiB (see [Troubleshooting](#troubleshooting)). Check which disk is `/dev/sda` before you boot it. These files are provided as they are, without any warranty; see sections 11 and 12 of [the LICENSE file](LICENSE).

The lab VM preseed passes the test suite but hasn't yet been used for a real install.

## Prerequisites

- A Hyper-V Generation 2 VM (UEFI firmware) with Secure Boot off. The lab VM has 2 virtual processors and 4 GB of static memory.
- An OS disk of at least 36 GiB at SCSI LUN 0, so that it's `/dev/sda`. The lab VM has a 40 GiB OS disk and two 10 GiB data disks for ZFS, which the install leaves blank.
- The `OZO Lab NAT` virtual switch (named `OZO AD Lab NAT` on hosts set up before 5 December 2026).
- A Debian 13 netinst ISO image. The file was checked against `debian-13.8.0-amd64-netinst.iso`; any Debian 13 netinst image should work.
- Network access from the installer, over HTTPS, to `https://repositories.onezeroone.dev` (for the preseed) and `https://deb.debian.org` (for the packages).

[The OZO-Linux-Lab-Create-VMs project](https://github.com/onezeroone-dev/OZO-Linux-Lab-Create-VMs) creates the VM with all of these settings. The address is static, so the lab's Active Directory (AD) domain controller doesn't need to be running during the install.

## Usage

The installer sets up the network and asks for the host name before it fetches the preseed, so the URL, the static network settings and the host name all go on the installer's kernel command line, in the GRUB boot menu. Add these arguments:

```text
auto=true priority=critical url=https://repositories.onezeroone.dev/preseed/ozo-linux-lab-debian-13-vm.cfg netcfg/disable_autoconfig=true netcfg/get_ipaddress=172.16.1.4 netcfg/get_netmask=255.255.255.0 netcfg/get_gateway=172.16.1.1 netcfg/get_nameservers=1.1.1.1 netcfg/confirm_static=true netcfg/hostname=ozo-lab-debian13
```

To add them:

1. Boot the VM from the Debian 13 netinst ISO.
2. In the boot menu, use the arrow keys to highlight **Install** (not **Graphical install**). Don't press `i`, because that starts the install straight away.
3. Press `e`.
4. On the line that starts with `linux`, put the cursor just after `vga=788`, then type a space and the arguments above. They must come before `---`.
5. Press `Ctrl+X` or `F10` to start the install.

The line then reads:

```text
linux /install.amd/vmlinuz vga=788 auto=true priority=critical url=https://repositories.onezeroone.dev/preseed/ozo-linux-lab-debian-13-vm.cfg netcfg/disable_autoconfig=true netcfg/get_ipaddress=172.16.1.4 netcfg/get_netmask=255.255.255.0 netcfg/get_gateway=172.16.1.1 netcfg/get_nameservers=1.1.1.1 netcfg/confirm_static=true netcfg/hostname=ozo-lab-debian13 --- quiet
```

What the arguments do:

- `auto=true` holds the language and keyboard questions until the preseed has loaded, so the preseed can answer them.
- `priority=critical` hides every question below critical priority.
- `url=` names the preseed.
- The `netcfg/` arguments set the static address: 172.16.1.4/24, with the Hyper-V host's network address translation (NAT) at 172.16.1.1 as the gateway. The address is outside the AD lab's DHCP range.
- `netcfg/hostname=` sets the host name, `ozo-lab-debian13`. Without it on the GRUB line, the installer names the VM `debian`, because it asks for the host name before the preseed loads.

The arguments go before `---`, because the installer copies anything after `---` into the installed system's kernel command line.

The VM uses Cloudflare's public resolver (1.1.1.1) for DNS. To use another resolver, change `netcfg/get_nameservers` both on the GRUB line and in your own copy of the preseed.

### What the install does

- Sets the locale to `en_US.UTF-8`, the keyboard to US and the time zone to UTC. It syncs the clock over NTP during the install, and `chrony` keeps it in sync afterwards.
- Sets the host name to `ozo-lab-debian13`, with no domain.
- Installs from `https://deb.debian.org/debian` (trixie), with the security and updates repositories and the `contrib` component (for OpenZFS).
- Partitions `/dev/sda` with GPT: a 600 MB EFI system partition, a 1,024 MB `/boot`, and an LVM volume group named `debian` with these ext4 volumes and swap:

  | Mount point | Size (MB) |
  | --- | --- |
  | `/` | 10,000 |
  | `/var` | 10,000 |
  | `/var/log` | 2,000 |
  | `/var/tmp` | 2,000 |
  | `/tmp` | 2,000 |
  | `/home` | 4,000 |
  | `/srv` | 1,000 |
  | swap | 4,000 |

  Sizes are in MB (1,000,000 bytes). The layout totals 36,624 MB, which is meant to leave about 6 GB free in the volume group on a 40 GiB disk. `/tmp` is on disk rather than in memory, to leave the VM's memory for ZFS.

  **Known issue:** the file lets partman size the volume group with `max`, and partman then probably gives every free extent to the last volume, swap. If so, swap is about 10 GB and nothing is left free. This hasn't yet been checked on an installed VM; run `vgs` and `lvs` to see the real sizes.
- Installs the base packages listed above and the lab's tools, then installs all available updates. Building the ZFS module and downloading the extra packages (about 220 MB) make the install several minutes longer. The lab's tools are:
  - **Test tools:** `git`, `rsync`, `acl`, `attr`, `shellcheck`, `bats` with the `bats-support`, `bats-assert` and `bats-file` helper libraries (Debian's packages, in `/usr/lib/bats`), and `rdiff-backup`.
  - **MariaDB:** `mariadb-server` and `mariadb-client`, with Debian's default settings: enabled, listening on 127.0.0.1 only, and root logging in through the local socket, with no database password.
  - **OpenZFS:** `zfs-dkms` and `zfsutils-linux` from `contrib`, built with Dynamic Kernel Module Support (DKMS) against `linux-headers-amd64`. The ARC (ZFS's memory cache) is capped at 512 MiB in `/etc/modprobe.d/zfs.conf`, and Debian's `zfs-load-module.service` loads the module at boot.

    OpenZFS is licensed under the Common Development and Distribution License (CDDL), and the Linux kernel under the GNU General Public License, version 2. The two licences are generally considered incompatible within one binary, so the installed VM builds or installs the ZFS module separately. Before you share a disk image or export of an installed lab VM, check what these licences require.

  - **Debian packaging tools:** `devscripts`, `debhelper`, `lintian`, `piuparts`, `mmdebstrap`, `qemu-user-static` (to run arm64 and other foreign binaries) and `podman`.
- Sets up the firewall (`firewalld`) to allow SSH only.
- Turns on automatic updates (see [Automatic updates](#automatic-updates)).
- Installs the GRUB boot loader to the EFI system partition, and also to the removable-media path, in case the firmware loses its boot entry.
- Ejects the ISO and restarts.

### Passwords and first login

The preseed is public, so it uses the well-known password `password` on purpose. A real password would be published too, and even a hashed password can be cracked offline. The preseed therefore expires that password during the install, so the first login must change it.

- There is no regular user. The host name is `ozo-lab-debian13`, with no domain.
- The root account has the password `password`.
- SSH accepts root logins by key only (`PermitRootLogin prohibit-password`), never by password.

An expired password also blocks SSH logins that use a key, so log in first at the Hyper-V console (VMConnect) and change the password. Then add your public key, from the console:

```sh
install -d -m 700 /root/.ssh
```

Put your public key in `/root/.ssh/authorized_keys`, and give that file mode 600 (`chmod 600 /root/.ssh/authorized_keys`).

Don't use this file unchanged for any machine that holds private data or can be reached from the internet.

### Automatic updates

The lab VM installs every update automatically, once a day, with `unattended-upgrades`: all updates from the `trixie`, `trixie-security` and `trixie-updates` suites, not only the security updates and point releases that Debian's default installs. It never restarts by itself: a new kernel takes effect the next time the VM is turned off and on, which in the lab happens often enough. The settings are in `/etc/apt/apt.conf.d/52ozo-linux-lab-unattended-upgrades` (`APT::Periodic::Unattended-Upgrade "1"` and `Unattended-Upgrade::Automatic-Reboot "false"`), and APT's daily timer runs it.

The file names the release (`trixie`) literally. After an upgrade to Debian 14, edit that file, or the automatic updates won't follow the new release.

**ZFS and new kernels:** ZFS's kernel module must match the kernel it runs on. Debian's ZFS packages rebuild the module with DKMS, which needs each kernel's headers; without them, after the next restart, the VM runs the new kernel without ZFS and the pools don't import. The preseed installs `linux-headers-amd64`, so every new kernel brings its headers. Keep ZFS from Debian 13's `contrib` component (or from backports for ZFS alone), and don't use a backports kernel. If the pools don't import after a restart onto a new kernel, no data is lost: the previous kernel normally stays installed, so choose it under **Advanced options** in the GRUB menu. After an automatic update, check `dkms status`, `dpkg --audit` and the logs in `/var/log/unattended-upgrades/`. Keep a Hyper-V checkpoint to fall back on.

### Troubleshooting

- **The install stops at "Starting up the partitioner".** The disk guard found that `/dev/sda` is missing or smaller than 36 GiB, which usually means the disks were detected in a different order. Nothing was partitioned. Press `Alt+F4` to read the reason on the log console, then turn off the VM and check that the OS disk is at SCSI LUN 0.
- **"Failed to run preseeded command" appears.** Read the message before you press **Continue**: the SSH and password settings may not be complete.
- **The VM boots back into the installer.** The ISO wasn't ejected. Remove it in PowerShell on the Hyper-V host with `Set-VMDvdDrive -VMName 'OZO Linux Lab Debian' -Path $null`.
- **The installed VM is called `debian`.** `netcfg/hostname=ozo-lab-debian13` was missing from the GRUB line. Add it next time, or change the name after the install with `hostnamectl set-hostname ozo-lab-debian13` (and update `/etc/hosts`).
- **ZFS test pools stop the next boot in emergency mode.** Run `zpool labelclear -f <file>` before you delete a file used as a pool device. Labels left behind in freed space can make `blkid` see two signatures on a volume; the volume then gets no `/dev/disk/by-uuid` link, and the boot stops.
- **The installer reports a bad preseed file.** Check the URL; see [How the server answers](#how-the-server-answers).

### How the server answers

The `main` branch of this repository is published at `https://repositories.onezeroone.dev/preseed/` within a few minutes of each merge. Type the URL exactly:

- A correct file name returns the preseed.
- Any other request (a wrong file name, or `/preseed/` with no file name) is sent on to [the One Zero One website](https://onezeroone.dev) by the repository's `index.html` page. The installer then reports a bad preseed file rather than "not found", so check the URL first when you see one.

The web server lists no folders. That only makes a file harder to stumble on; it doesn't protect it. This repository is public, so anyone can read every file in it, and a preseed here never holds a secret: no real password, and only public keys.

## Running the tests

The tests need a Debian 13 system with `debconf` (installed on every Debian system), ShellCheck and Python 3:

```sh
apt install shellcheck python3
```

On a Debian host, run the suite from the repository root:

```sh
sh tests/run-tests.sh
```

On Windows, the suite runs in the Windows Subsystem for Linux (WSL) distribution `Debian`, with the same packages installed. To install it, run `wsl --install Debian`, then run the `apt` command above inside it. Run the wrapper script from the repository root with PowerShell 7:

```powershell
pwsh tests/run-tests.ps1
```

In an open PowerShell 7 session, `.\tests\run-tests.ps1` does the same. Windows PowerShell 5.1's default execution policy blocks that form, so in Windows PowerShell 5.1 use:

```powershell
powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

The wrapper checks that WSL and the `Debian` distribution are installed, runs the suite from the repository root, and passes its exit code through.

A full run, with the self-test, takes about 90 seconds. The suite gives `debconf-set-selections` a private database, so parallel runs, and `apt` in the same distribution, don't collide.

To test the preseeds in another folder instead, without the self-test, pass that folder as an argument. A lab file there needs its own entry in `REQUIREMENTS` too (see [What the tests check](#what-the-tests-check)). On a Debian host, the argument is a Linux path:

```sh
sh tests/run-tests.sh /path/to/preseeds
```

With the wrapper, use `-Path` (or give the folder as the first argument). The folder is a Windows path, either absolute or relative to your current folder, not to the repository:

```powershell
pwsh tests/run-tests.ps1 -Path C:\path\to\preseeds
```

The suite prints a result for each check and a summary, and exits with one of these codes:

| Exit code | Meaning |
| --- | --- |
| 0 | Every check passed. |
| 1 | At least one check or self-test case failed, or no `*.cfg` files were found. |
| 2 | A required tool or input is missing: `debconf-set-selections`, `shellcheck` or `python3`; or, with the wrapper, WSL, the `Debian` distribution, or a `-Path` folder that doesn't exist or can't be translated to a WSL path. |

### What the tests check

The suite checks every preseed in the repository: every file whose name ends in `.cfg`, in upper or lower case, including symbolic links and files in subfolders. For each one, it:

1. reads the Debian release from the `# Version : Debian N (codename)` header line, and checks it against the `mirror/suite` setting;
2. checks the file with `debconf-set-selections --checkonly`, treating warnings as errors;
3. checks each shell command setting (`preseed/early_command`, `partman/early_command` and `preseed/late_command`) with ShellCheck; it also checks `preseed/include_command`, although step 4 always fails a file that uses it (see "No unchecked files" below);
4. runs the policy and regression checks in `tests/pscheck.py`, which read the shell command settings with a small shell reader.

Together, these checks mean every preseed must meet these rules:

- **Header and release.** The file has a header line such as `# Version : Debian 13 (trixie)`, and `mirror/suite` names the same release.
- **The installer's own parser.** The debian-installer reads preseed files with its own parser, which differs from `debconf-set-selections`. So comments start in column 1 (an indented `#` line is a setting, not a comment); no blank or comment line follows a line that ends in a backslash; a backslash appears only at the very end of a line, with no spaces after it; setting lines contain none of the characters `*`, `?` or `[` (the parser expands them as file names); lines end in LF, not CRLF; and no question is set twice.
- **Valid settings and shell.** `debconf-set-selections --checkonly` accepts the file with no warnings, and ShellCheck finds no problems in its shell command settings.
- **Shell the checks can follow.** Each shell command setting must be one the checks' shell reader can follow. These fail anywhere in a command setting, including behind `command`, `in-target` or another wrapper, because the checks can't vouch for them: `case`, here-documents and function definitions; `eval`, `.`, `source`, `alias` and `trap`; unbalanced keywords, such as an `if` with no `fi`, and unterminated quotes; and redirections to a file name worked out at run time.
- **No unchecked files.** `preseed/include`, `preseed/include_command` and `preseed/run` fail, because the files and scripts they load are never checked.
- **Pinned requirements (lab files).** A lab file's required values are listed under its file name in `REQUIREMENTS` in `tests/pscheck.py`. For the lab VM, they are a static address (automatic configuration off), the address 172.16.1.4, netmask 255.255.255.0, gateway 172.16.1.1 and name server 1.1.1.1; the host name `ozo-lab-debian13`, in both `netcfg/get_hostname` and `netcfg/hostname`; and `/dev/sda` for both partitioning and the boot loader. A change to one of these fails even when it's made consistently everywhere in the file. A lab file is one whose file name or header URL starts with `ozo-linux-lab-`, or whose first header line names the OZO Linux Lab. A lab file with no entry in `REQUIREMENTS` fails, including when you test another folder, so a renamed copy can't drop the requirements. Other files need no entry.
- **Password expiry.** Every account that has a password is expired with `in-target chage -d 0 <account>` (or `chroot /target chage -d 0 <account>`) in `preseed/late_command`; `-d0`, `--lastday 0` and `--lastday=0` count too. That command must be at the top level (not inside an `if` or a loop, and not conditional), and either be the last command or come after a top-level `set -e`, so a failed `chage` stops the install; `set -- -e` doesn't count as `set -e`. Before it, nothing turns `set -e` off (`set +e`, `set +o errexit` or `command set +e`, at any depth), and no `exit`, `return` or `exec` ends the script. After it, any command with a word naming a password or ageing command (`passwd`, `chage`, `chpasswd`, `chgpasswd`, `usermod`, `useradd`, `newusers`, `lpasswd`, `lchage`, `lusermod`, `pwconv`, `pwunconv`, `vipw` or `pwck`) fails, even through a wrapper such as `in-target`, `sudo`, `xargs`, `timeout`, `setsid` or `runuser`, and inside `sh -c` or `$(...)`; `chage -d 0` for another account is allowed. Each password matches its `-again` copy.
- **No other way to set a password.** No command sets, removes or unlocks a password with `chpasswd`, `newusers`, `passwd --stdin`, `passwd -d`, `passwd -u`, `usermod -p`, `usermod -U`, `useradd -p` or `useradd --password` (or their other long forms), whether written with a full path or with the flag's value attached.
- **HTTPS only.** The mirror uses HTTPS and names a host, and no `http://` or `ftp://` URL appears anywhere in the file.
- **Boot line and network.** The header URL matches the file name. The header's boot lines carry `auto=true` and `priority=critical` (or their long names) and the URL, all before `---`; with a static address, they also carry the same network values as the file and `netcfg/confirm_static`. The static address, netmask, gateway and name servers are valid, the gateway is in the subnet, and all agree with the header. When the file forces a host name with `netcfg/hostname`, the boot lines carry the same `netcfg/hostname=`, `netcfg/get_hostname` (if set) names the same host, and so does the header's Hostname field.
- **One target disk and a working guard.** `partman-auto/method` is set. The file installs to exactly one disk under `/dev/`, and puts the boot loader on the same disk. No command setting may run `debconf-set` or `debconf-set-selections` in any form that names `partman-auto/disk` or `grub-installer/bootdev`. The header names the disk and its minimum size, as in `# OS disk : /dev/sda, at least 36 GiB`. The `partman/early_command` disk guard reads the disk's size from `/sys/block/<disk>/size`; run against a simulated `/sys`, it must stop for a missing disk, a 10 GiB disk and a disk one sector under the minimum, and let a disk of the minimum size through. A guard that also reads another disk's size must stop when that disk is as big as the minimum, and not when it's 10 GiB. The guard runs in a sandbox: as the user `nobody` when the suite runs as root, with an empty environment, a minimal `PATH`, a 10-second limit and, where `unshare` works, no network. It may use only `sleep`, `logger`, the shell's built-ins and `cat`, `cut`, `expr`, `grep`, `head`, `sed`, `tail`, `tr` and `wc`, called by name. A command named by its path, or worked out at run time, fails without running the guard. A command the shell reports as not found fails, even if `|| true` hides its exit code 127. A guard that runs past the limit fails. The guard stops the install by waiting, not by exiting, because the debian-installer carries on after a failed command; Anaconda stops on a failed `%pre --erroronfail`, so the OZO Kickstart Library's guard exits instead.
- **LVM size.** When `partman-auto/method` is `lvm` and `partman-auto-lvm/guided_size` is a number with a decimal unit (kB, MB, GB or TB), it's at least the total of the recipe's logical volumes. A smaller size makes the installer ask again at a priority that a critical-priority install never shows, so the install would stop there (inferred from the installer's source). `max` and percentages aren't checked, and any other form fails.
- **SSH and APT configuration.** Nothing touches `/etc/ssh` or `/etc/apt/apt.conf.d` (with or without `/target`) except top-level, unconditional `echo` writes (`echo '...' > file` or `{ echo ...; } > file`) to an SSH drop-in, `/etc/ssh/sshd_config.d/<name>.conf`, or to a file in `/etc/apt/apt.conf.d`; `mkdir -p` of `sshd_config.d`; and a `chmod` of those files that doesn't make them group- or world-writable. These `echo` writes are the only file contents the checks read. Nothing may write `/etc/apt/apt.conf`. Paths are normalised (`//` and `/./`) before they're checked.
- **SSH by key only.** Wherever the `openssh-server` questions are preseeded, they're set to keys only. When an SSH server is installed, `preseed/late_command` writes an SSH drop-in that sets `PermitRootLogin prohibit-password` (or its old name `without-password`, or `no`), `PasswordAuthentication no` and `KbdInteractiveAuthentication no`. `ChallengeResponseAuthentication` counts as `KbdInteractiveAuthentication`, and as in sshd, the first value set wins. `Match` and `Include` fail.
- **Automatic updates.** `unattended-upgrades` is installed and not turned off. An APT file written by `preseed/late_command`, named `52` or later so it's read after the package's own files, sets `APT::Periodic::Update-Package-Lists` and `APT::Periodic::Unattended-Upgrade` to `"1"` and `Unattended-Upgrade::Automatic-Reboot` to `"false"` (or `"0"`). Its `Origins-Pattern` entries cover the release and its `-security` and `-updates` suites, using only `origin=Debian`, `codename=` and, optionally, the matching `label=`. Keys are compared without regard to case. Keys the checks don't know, such as `Unattended-Upgrade::Package-Blacklist` and `APT::Periodic::Enable` (either can quietly stop updates), and lines in any other form fail. An `Automatic-Reboot` set to anything but `false` or `0`, anywhere, counts as turning automatic reboots on. No command may name `unattended-upgrades` or the `apt-daily` units (for example `systemctl disable` or `mask`, or `apt-get purge`).
- **OpenZFS with DKMS.** The ZFS checks apply when the file installs `zfs-dkms` or `zfsutils-linux` (which recommends `zfs-dkms`, so the installer installs both): in `pkgsel/include`, or with `apt-get`, `apt` or `aptitude` `install` in `preseed/late_command`, with or without `in-target`. A package counts with an architecture, version or release attached, such as `zfsutils-linux:amd64`. Then `pkgsel/include` also has `linux-headers-amd64`, `apt-setup/contrib` is `true`, and `preseed/late_command` writes `options zfs zfs_arc_max=` to `/target/etc/modprobe.d/zfs.conf` with `echo`, with a cap of at least 64 MiB (67,108,864 bytes), because OpenZFS ignores a smaller one. That cap must also be the last value read: the checks read the `echo`-written `/target/etc/modprobe.d/*.conf` files in file-name order, as modprobe does, and the last `zfs_arc_max` wins, so a later smaller value, appended to `zfs.conf` or in a later file, fails. A `zfs.zfs_arc_max=` on the kernel command line overrides `modprobe.d`, so anywhere in the file it must also be at least 64 MiB. Only the top-level `echo` writes the checks read may change `modprobe.d`: any other command that names it in any command setting fails, including `printf`, `tee`, `rm`, `sed -i` and even `mkdir`.
- **Firewall commands that work during the install.** No command runs `firewall-cmd` (the firewall service isn't running yet) or `firewall-offline-cmd --permanent` (there is no such option), and `firewall-offline-cmd` runs only through `in-target`.

### The self-test

When the suite tests the repository (with no folder argument), it then runs a self-test, `tests/self-test.sh`, with 210 cases. The self-test proves the checks still catch the bugs they're meant to catch: it copies the real preseed into a temporary folder, breaks each copy in one known way, and confirms the suite fails it with the expected message. Nothing broken is ever saved in the repository. It's skipped when you test another folder. To run it on its own, from the repository root:

```sh
sh tests/self-test.sh
```

Run on its own, the self-test exits 0 if every case passes, 1 if any case fails, and 2 if a case couldn't be built (for example, because the preseed changed and a known bug can no longer be inserted). When the full suite runs it, any self-test failure makes the suite exit 1.

### Known limits

The checks are heuristics against honest mistakes. They aren't a full shell parser, and they aren't protection against hostile input: someone who sets out to hide a change can get past them. Passing them doesn't prove a preseed is safe. They don't follow:

- commands inside `$(...)`, backquotes, `sh -c` or scripts run from files, which are scanned only for password command names after the `chage`; that scan can fail a harmless script, which is the safe direction;
- a `cd` followed by a relative path (`cd /target/etc && rm -rf ssh`), or a change to a parent folder (`rm -rf /target/etc/apt`);
- code run after the `chage` through `find -exec`, `awk`'s `system()`, `chroot DIR <<EOF` or a background job;
- commands other than `exit`, `return` and `exec` that end the install early, such as `kill $$` or `reboot`;
- file contents written with anything but `echo`; a `printf`, `tee` or here-document that touches the SSH, APT or `modprobe.d` configuration fails instead;
- SSH settings outside the `preseed/late_command` drop-ins, or APT settings outside its files (such as the package's own `50unattended-upgrades`); no SSH drop-in is required when no SSH server is installed, and the list of allowed APT keys is a judgement call;
- SSH options set through `SSHD_OPTS` in `/etc/default/ssh`, or an `openssh-server` installed from `preseed/late_command`, which skips the SSH checks;
- a disk guard command whose "not found" message is hidden with `2>/dev/null`;
- a disk guard that sets its own `PATH` (`PATH=...`) or runs `command -p`, either of which can reach commands outside the sandbox's minimal `PATH`;
- ZFS packages installed from `preseed/early_command` or `partman/early_command`, which don't count as installing ZFS;
- the `modprobe.d` defaults that Debian's `zfsutils-linux` package installs itself, which aren't read.

Also:

- The pinned requirements cover the network, the target disk and the boot loader's disk, but not the 36 GiB minimum.
- The ARC cap isn't compared with the VM's memory or with `zfs_arc_min`.
- The header's Hostname, IP, GATEWAY, SUBNET MASK and NAMESERVER fields are compared by their first word only, so a Hostname field of `ozo-lab-debian13 (no domain)` passes.
- There's no MariaDB check, unlike in the OZO Kickstart Library. Debian's packaged default listens on 127.0.0.1 only, but a file added to `/etc/mysql/mariadb.conf.d/` (such as a `99-*.cnf`) that opens MariaDB to every address isn't caught.
- The disk guard is tested with `dash`, not with the installer's BusyBox `ash`.
- The suite runs each disk guard in a sandbox built to catch mistakes, not to contain hostile code, so test only files you'd be willing to run.
- The settings parser was written to match the installer's parser, but hasn't been compared against it by running both.

## License

Copyright (C) 2026 Andy Lievertz

This project is licensed under the GNU General Public License, version 2 only (GPL-2.0-only). See [the LICENSE file](LICENSE) for the full text.

## Acknowledgements

This project was made with AI assistance: Claude, an AI model by Anthropic, used through Claude Code. Claude worked as a consultant and as the agents the consultant coordinated, each given its own instructions: Linny (server engineering: the preseed, the lab VM's test tooling and the test suite), Pshelly (the PowerShell test wrapper, adapted from the one in the OZO Kickstart Library), Commela (documentation), Lawra (licensing review), Contesta (test audit) and PaulBlart (supply-chain security review). The maintainer directed and reviewed this work and remains responsible for it.

Please visit [One Zero One](https://onezeroone.dev) to learn more about the maintainer's other work.
