# OZO Preseed Library

The OZO Preseed Library is a collection of preseed files for unattended Debian installs; it has one file so far. A preseed file answers every question the Debian installer (debian-installer) would otherwise ask, so a machine installs from start to finish without anyone at the keyboard. It's the Debian counterpart of [the OZO Kickstart Library](https://github.com/onezeroone-dev/ozo-kickstart-library), which does the same for AlmaLinux.

The files are published examples, for people who run Linux virtual machines (guests) on a KVM host. **They're examples to learn from and a starting point for your own, more secure preseed, not finished production files.** Read a file before you use it, and see [Before you use one for real](#before-you-use-one-for-real).

> [!WARNING]
> **Until you log in and change the password, anyone who can reach a new guest over SSH can take it over.** The guest accepts the published user name `user` and password `password` over SSH (port 22), and `user` can become root with `sudo`.
>
> - Install only on an isolated network, or one behind network address translation (NAT). A guest bridged to your network may be reachable from the internet over IPv6. Never install one on a cloud or public network.
> - Log in as soon as the install finishes, and don't leave it unattended. If `password` is refused, or you aren't asked to change it, delete the guest and install it again. Being asked to change it doesn't prove that nobody logged in first.
> - If the installer shows "Failed to run preseeded command", don't use the guest: its password may not have been expired. Delete it and install it again.
> - Password logins over SSH stay on afterwards. Choose a strong password, or [switch SSH to keys only](#switch-ssh-to-keys-only).

> [!CAUTION]
> **The preseed erases the guest's disk, `/dev/vda`, without asking.** It stops first only if `/dev/vda` is missing or smaller than 22 GiB (see [Troubleshooting](#troubleshooting)), so check which disk is `/dev/vda` before you boot it. These files are provided as they are, without any warranty; see sections 11 and 12 of [the LICENSE file](LICENSE).

## Before you use one for real

Make your own copy of the file, and at least:

1. **Change the account and password.** Choose your own user name and a strong password, and update the `chage` line that expires it to match. Keep your copy somewhere private, because anyone who can read it can read the password or try to crack its hash.
2. **Add an SSH key and turn off password logins over SSH.** Commands in the preseed's `late_command` can do both during the install. Or do it by hand, with the steps in [Switch SSH to keys only](#switch-ssh-to-keys-only).
3. **Check the disk it erases.** The example erases `/dev/vda`. Change the disk name everywhere it appears, including in the disk guard (`partman/early_command`), and set the guard's minimum size to suit your disk.
4. **Decide how it gets updates.** Plan when the machine restarts, because a kernel fix takes effect only then (see [Automatic updates](#automatic-updates)).

## Preseeds

| File | Target | Purpose |
| --- | --- | --- |
| `ozo-debian-13-guest.cfg` | Debian 13 (trixie) KVM guest | A minimal, generic virtual machine on a Linux KVM host, with automatic updates. |

The file starts with a header that lists its hostname, release, network, disk and address settings. Its name includes the Debian release, because the file is tied to Debian 13 (trixie). Debian 14 will need a new file.

### What has been tested

The file passes the test suite, and has installed a guest with a 22 GiB disk on both BIOS and UEFI firmware. Those installs ran in nested virtual machines, with the preseed added to the installer's initial RAM disk (initrd). Fetching the preseed from its URL with `url=` hasn't been tested yet.

### Differences from the AlmaLinux 10 guest

The guest is the counterpart of `ozo-almalinux-10-guest-ks.cfg` in the OZO Kickstart Library. The main differences:

| Feature | Debian 13 guest | AlmaLinux 10 guest |
| --- | --- | --- |
| File system | ext4 | XFS |
| Access control | AppArmor | SELinux |
| Crash dumps (kdump) | None | Enabled |
| `/var/log/audit` volume | None | Yes |
| Firmware partition | One for BIOS and one for UEFI, both always created | Whichever one the firmware needs, added by the installer |
| Disk guard | Stops if `/dev/vda` is missing or smaller than 22 GiB | None |
| Host name | The name DHCP gives, unless one is given on the boot line; `debian` if neither | `almalinux` |

## Prerequisites

- A KVM guest with BIOS or UEFI firmware and a virtio disk of at least 22 GiB, so that it's `/dev/vda`.
- A Debian 13 installer: a netinst ISO image, or a network install source.
- DHCP on the guest's network.
- Network access from the guest to `https://repositories.onezeroone.dev` (for the preseed, if you fetch it by URL), `https://deb.debian.org` (for the packages) and `http://security.debian.org` (for security updates).

## Usage

There are two ways to give the installer the preseed. Read the warning at the top of this page first.

### Add the preseed to the installer's initrd

This is the tested way to load the file. The installer reads a file named `preseed.cfg` at the top of its initrd before it asks anything. On a KVM host, download the preseed under that name, and let `virt-install` add it:

```sh
curl -fsS -o preseed.cfg https://repositories.onezeroone.dev/preseed/ozo-debian-13-guest.cfg
virt-install --name debian-guest --memory 2048 --vcpus 2 \
    --disk size=24,bus=virtio --network network=default \
    --location /path/to/debian-13-netinst.iso \
    --initrd-inject preseed.cfg \
    --extra-args "auto=true priority=critical" \
    --osinfo detect=on,require=off
```

The command is an example to adapt. It has installed a guest in a nested virtual machine, with only the name, the paths and the guest's CPU setting changed. `network=default` is libvirt's NAT network. For a UEFI guest, add `--boot uefi`.

### Fetch the preseed by URL

This way hasn't been tested yet. Add these arguments to the installer's kernel command line, before any `---`, for example with `virt-install --extra-args`:

```text
auto=true priority=critical url=https://repositories.onezeroone.dev/preseed/ozo-debian-13-guest.cfg
```

What the arguments do:

- `auto=true` holds the language and keyboard questions until the preseed has loaded, so the preseed can answer them.
- `priority=critical` hides every question below critical priority.
- `url=` names the preseed.

The arguments go before `---`, because the installer copies anything after `---` into the installed system's kernel command line.

### Choose the host name

The guest takes the host name its DHCP server gives it, or `debian` if there's none. To choose another, add `netcfg/hostname=<name>` to the same arguments, before any `---`.

### What the install does

- Sets the locale to `en_US.UTF-8`, the keyboard to US and the time zone to UTC. It syncs the clock over the Network Time Protocol (NTP) during the install, and `chrony` keeps it in sync afterwards.
- Installs from `https://deb.debian.org/debian` (trixie and trixie-updates). Security updates come from `security.debian.org` over plain HTTP, which is Debian's default. APT, Debian's package manager, verifies the signatures on both.
- Partitions `/dev/vda` with a GUID Partition Table (GPT): a 1 MB partition for GRUB on BIOS guests, a 600 MB EFI system partition for UEFI guests, a 1,000 MB `/boot`, and a Logical Volume Manager (LVM) volume group named `debian` with swap and these ext4 volumes:

  | Mount point | Size (MB) |
  | --- | --- |
  | `/` | 5,000 |
  | `/var` | 4,000 |
  | `/var/log` | 1,000 |
  | `/var/tmp` | 1,000 |
  | `/tmp` | 2,000 |
  | `/home` | 2,000 |
  | `/srv` | 1,000 |
  | swap | 4,000 |

  Sizes are in MB (1,000,000 bytes). The layout totals 21,601 MB, which leaves about 2 GB free in the volume group on a 22 GiB disk, and more on a bigger one.
- Creates the account `user`, a member of the group `sudo`, and locks the root account (see [Passwords and first login](#passwords-and-first-login)).
- Installs an SSH server, `sudo`, `qemu-guest-agent`, `firewalld`, `chrony`, AppArmor, `joe`, `screen`, `bzip2`, `curl`, `ca-certificates`, `bash-completion` and `unattended-upgrades`, then all available updates.
- Sets up the firewall (`firewalld`) to allow SSH only.
- Turns on automatic updates (see [Automatic updates](#automatic-updates)).
- Installs the GRUB boot loader; on a UEFI guest, also to the removable-media path, in case the firmware loses its boot entry.
- Ejects any ISO and restarts.

### Passwords and first login

The preseed is public, so it uses the well-known password `password` on purpose. A real password would be published too, and even a hashed password can be cracked offline. The preseed therefore expires that password during the install, so the first login must change it. Until then, the guest is open to anyone who can reach it over SSH, as the warning at the top of this page explains.

1. As soon as the install finishes, log in as `user` with the password `password`. The account is a member of the group `sudo`, so it can use `sudo`. The root account is locked.
2. Change the password when you're asked to. If `password` is refused, or you aren't asked, delete the guest and install it again.

Don't use this file unchanged for any machine that holds private data or can be reached from the internet.

### Switch SSH to keys only

Password logins over SSH stay on after the first login. To allow only keys:

1. From your own computer, copy your public key to the guest with `ssh-copy-id user@<guest>`, and check that you can log in with it.
2. On the guest, turn off password logins:

   ```sh
   echo 'PasswordAuthentication no' | sudo tee /etc/ssh/sshd_config.d/10-keys-only.conf
   sudo systemctl reload ssh
   ```

3. Before you close that session, check from another one that the key still works.

### Automatic updates

The guest installs every update automatically, once a day, with `unattended-upgrades`: all updates from the `trixie`, `trixie-security` and `trixie-updates` suites, not only the security updates and point releases that Debian's default installs. It never restarts by itself, so a kernel update, including a security fix, takes effect only when you restart the guest. The settings are in `/etc/apt/apt.conf.d/52ozo-unattended-upgrades`.

That file names the release (`trixie`) literally. After an upgrade to Debian 14, edit it, or the automatic updates won't follow the new release.

### Troubleshooting

- **The install stops at "Starting up the partitioner".** The disk guard found that `/dev/vda` is missing or smaller than 22 GiB. Nothing was partitioned. Press `Alt+F4` to read the reason on the log console, then turn off the guest and give it a virtio disk of at least 22 GiB.
- **"Failed to run preseeded command" appears.** Don't use the guest: its password may not have been expired. Delete it and install it again.
- **The guest has an unexpected host name.** It came from DHCP; see [Choose the host name](#choose-the-host-name). To change it after the install, run `sudo hostnamectl set-hostname <name>` and update `/etc/hosts`.
- **The installer reports a bad preseed file.** Check the URL; see [How the server answers](#how-the-server-answers).

### How the server answers

The `main` branch of this repository is published at `https://repositories.onezeroone.dev/preseed/` within a few minutes of each merge. Type the URL exactly:

- A correct file name returns the preseed.
- A wrong file name under `/preseed/` returns `404 Not Found`.
- Any other wrong path, or `/preseed/` with no file name, returns an HTML page instead (a redirect to onezeroone.dev, or the directory's index page). The installer then reports a bad preseed file rather than "not found", so check the URL first when you see one.

This repository is public, so anyone can read every file in it, and a preseed here never holds a secret.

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

A full run, with the self-test, takes about two minutes. The suite gives `debconf-set-selections` a private database, so parallel runs, and `apt` in the same distribution, don't collide.

To test the preseeds in another folder instead, without the self-test, pass that folder as an argument. On a Debian host, the argument is a Linux path:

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
- **Pinned requirements.** A file's required values can be listed under its file name in `REQUIREMENTS` in `tests/pscheck.py`, so a change to one fails even when it's made consistently everywhere in the file. For `ozo-debian-13-guest.cfg`, they are the host name `debian`, a locked root account, the account `user` with the password `password`, password logins over SSH for `user` but not for root, and `/dev/vda` for both partitioning and the boot loader. A file with no entry isn't checked this way.
- **No lab files.** A file made for the OZO Linux Lab fails: one whose file name or header URL starts with `ozo-linux-lab-`, or whose first header line names the OZO Linux Lab. Those files are in [the OZO Lab repository](https://github.com/onezeroone-dev/OZO-Lab).
- **Password expiry.** Every account that has a password is expired with `in-target chage -d 0 <account>` (or `chroot /target chage -d 0 <account>`) in `preseed/late_command`; `-d0`, `--lastday 0` and `--lastday=0` count too. That command must be at the top level (not inside an `if` or a loop, and not conditional), and either be the last command or come after a top-level `set -e`, so a failed `chage` stops the install; `set -- -e` doesn't count as `set -e`. Before it, nothing turns `set -e` off (`set +e`, `set +o errexit` or `command set +e`, at any depth), and no `exit`, `return` or `exec` ends the script. After it, any command with a word naming a password or ageing command (`passwd`, `chage`, `chpasswd`, `chgpasswd`, `usermod`, `useradd`, `newusers`, `lpasswd`, `lchage`, `lusermod`, `pwconv`, `pwunconv`, `vipw` or `pwck`) fails, even through a wrapper such as `in-target`, `sudo`, `xargs`, `timeout`, `setsid` or `runuser`, and inside `sh -c` or `$(...)`; `chage -d 0` for another account is allowed. Each password matches its `-again` copy.
- **No other way to set a password.** No command sets, removes or unlocks a password with `chpasswd`, `newusers`, `passwd --stdin`, `passwd -d`, `passwd -u`, `usermod -p`, `usermod -U`, `useradd -p` or `useradd --password` (or their other long forms), whether written with a full path or with the flag's value attached.
- **HTTPS only.** The mirror uses HTTPS and names a host, and no `http://` or `ftp://` URL appears anywhere in the file. This rule doesn't reach the security updates, which Debian's installer fetches over HTTP by default.
- **Boot line and network.** The header URL matches the file name. The header's boot lines carry `auto=true` and `priority=critical` (or their long names) and the URL, all before `---`; with a static address, they also carry the same network values as the file and `netcfg/confirm_static`. The static address, netmask, gateway and name servers are valid, the gateway is in the subnet, and all agree with the header. When the file forces a host name with `netcfg/hostname`, the boot lines carry the same `netcfg/hostname=`, `netcfg/get_hostname` (if set) names the same host, and so does the header's Hostname field.
- **One target disk and a working guard.** `partman-auto/method` is set. The file installs to exactly one disk under `/dev/`, and puts the boot loader on the same disk. No command setting may run `debconf-set` or `debconf-set-selections` in any form that names `partman-auto/disk` or `grub-installer/bootdev`. The header names the disk and its minimum size, as in `# OS disk : /dev/vda, at least 22 GiB`. The `partman/early_command` disk guard reads the disk's size from `/sys/block/<disk>/size`; run against a simulated `/sys`, it must stop for a missing disk, a 10 GiB disk and a disk one sector under the minimum, and let a disk of the minimum size through. A guard that also reads another disk's size must stop when that disk is as big as the minimum, and not when it's 10 GiB. The guard runs in a sandbox: as the user `nobody` when the suite runs as root, with an empty environment, a minimal `PATH`, a 10-second limit and, where `unshare` works, no network. It may use only `sleep`, `logger`, the shell's built-ins and `cat`, `cut`, `expr`, `grep`, `head`, `sed`, `tail`, `tr` and `wc`, called by name. A command named by its path, or worked out at run time, fails without running the guard. A command the shell reports as not found fails, even if `|| true` hides its exit code 127. A guard that runs past the limit fails. The guard stops the install by waiting, not by exiting, because the debian-installer carries on after a failed command; Anaconda stops on a failed `%pre --erroronfail`, so the OZO Kickstart Library's guard exits instead.
- **LVM size.** When `partman-auto/method` is `lvm`, `partman-auto-lvm/guided_size` must suit the recipe:
  - A number with a decimal unit (kB, MB, GB or TB) must be at least the total of the recipe's logical volumes. A smaller size makes the installer ask again at a priority that a critical-priority install never shows, so the install would stop there (inferred from the installer's source).
  - A size that fills the volume group (`max`, `100%`, or none given) fails when the last logical volume has a maximum size, because the installer gives that volume all the free space anyway.
  - A smaller percentage isn't checked, and any other form fails.
- **BIOS and UEFI (guests).** A file that installs to `/dev/vda` with its own recipe has a `biosgrub` partition for BIOS and an `efi` partition for UEFI, because `virt-install` makes BIOS guests unless asked for UEFI.
- **SSH and APT configuration.** Nothing touches `/etc/ssh` or `/etc/apt/apt.conf.d` (with or without `/target`) except top-level, unconditional `echo` writes (`echo '...' > file` or `{ echo ...; } > file`) to an SSH drop-in, `/etc/ssh/sshd_config.d/<name>.conf`, or to a file in `/etc/apt/apt.conf.d`; `mkdir -p` of `sshd_config.d`; and a `chmod` of those files that doesn't make them group- or world-writable. These `echo` writes are the only file contents the checks read. Nothing may write `/etc/apt/apt.conf`. Paths are normalised (`//` and `/./`) before they're checked.
- **SSH by key only, unless the file is opted in by name.** Wherever the `openssh-server` questions are preseeded, they're set to keys only. When an SSH server is installed, `preseed/late_command` writes an SSH drop-in that sets `PermitRootLogin prohibit-password` (or its old name `without-password`, or `no`), `PasswordAuthentication no` and `KbdInteractiveAuthentication no`. A file may accept a user's password over SSH only if its entry in `REQUIREMENTS` sets `openssh-server/password-authentication` to `true` and it locks root, as for the example guest; its `openssh-server/permit-root-login` must still be `true`, which refuses passwords for root. Any drop-in it writes is checked too: none may let root in with a password, and in every file `PermitEmptyPasswords` may only be `no`. `ChallengeResponseAuthentication` counts as `KbdInteractiveAuthentication`, and as in sshd, the first value set wins. `Match` and `Include` fail.
- **Automatic updates.** `unattended-upgrades` is installed and not turned off. An APT file written by `preseed/late_command`, named `52` or later so it's read after the package's own files, sets `APT::Periodic::Update-Package-Lists` and `APT::Periodic::Unattended-Upgrade` to `"1"` and `Unattended-Upgrade::Automatic-Reboot` to `"false"` (or `"0"`). Its `Origins-Pattern` entries cover the release and its `-security` and `-updates` suites, using only `origin=Debian`, `codename=` and, optionally, the matching `label=`. Keys are compared without regard to case. Keys the checks don't know, such as `Unattended-Upgrade::Package-Blacklist` and `APT::Periodic::Enable` (either can quietly stop updates), and lines in any other form fail. An `Automatic-Reboot` set to anything but `false` or `0`, anywhere, counts as turning automatic reboots on. No command may name `unattended-upgrades` or the `apt-daily` units (for example `systemctl disable` or `mask`, or `apt-get purge`).
- **OpenZFS with DKMS.** The ZFS checks apply when the file installs `zfs-dkms` or `zfsutils-linux` (which recommends `zfs-dkms`, so the installer installs both): in `pkgsel/include`, or with `apt-get`, `apt` or `aptitude` `install` in `preseed/late_command`, with or without `in-target`. A package counts with an architecture, version or release attached, such as `zfsutils-linux:amd64`. Then `pkgsel/include` also has `linux-headers-amd64`, `apt-setup/contrib` is `true`, and `preseed/late_command` writes `options zfs zfs_arc_max=` to `/target/etc/modprobe.d/zfs.conf` with `echo`, with a cap of at least 64 MiB (67,108,864 bytes), because OpenZFS ignores a smaller one. That cap must also be the last value read: the checks read the `echo`-written `/target/etc/modprobe.d/*.conf` files in file-name order, as modprobe does, and the last `zfs_arc_max` wins, so a later smaller value, appended to `zfs.conf` or in a later file, fails. A `zfs.zfs_arc_max=` on the kernel command line overrides `modprobe.d`, so anywhere in the file it must also be at least 64 MiB. Only the top-level `echo` writes the checks read may change `modprobe.d`: any other command that names it in any command setting fails, including `printf`, `tee`, `rm`, `sed -i` and even `mkdir`.
- **Firewall commands that work during the install.** No command runs `firewall-cmd` (the firewall service isn't running yet) or `firewall-offline-cmd --permanent` (there is no such option), and `firewall-offline-cmd` runs only through `in-target`.

### The self-test

When the suite tests the repository (with no folder argument), it then runs a self-test, `tests/self-test.sh`, with 234 cases. The self-test proves the checks still catch the bugs they're meant to catch: it copies the real preseed, or a test fixture, into a temporary folder, breaks each copy in one known way, and confirms the suite fails it with the expected message. Nothing broken is ever saved in the repository. The fixture, `tests/fixtures/static-server.cfg.txt`, covers the checks that no published file reaches, such as ZFS and a static address; don't install from it. It's skipped when you test another folder. To run it on its own, from the repository root:

```sh
sh tests/self-test.sh
```

Run on its own, the self-test exits 0 if every case passes, 1 if any case fails, and 2 if a case couldn't be built (for example, because a source file changed and a known bug can no longer be inserted). When the full suite runs it, any self-test failure, or a self-test that ends without saying that every case passed, makes the suite exit 1.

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

- The pinned requirements don't cover the disk guard's 22 GiB minimum.
- The ARC cap isn't compared with the VM's memory or with `zfs_arc_min`.
- The header's Hostname, IP, GATEWAY, SUBNET MASK and NAMESERVER fields are compared by their first word only, so a Hostname field of `debian (no domain)` passes.
- The disk guard is tested with `dash`, not with the installer's BusyBox `ash`.
- The suite runs each disk guard in a sandbox built to catch mistakes, not to contain hostile code, so test only files you'd be willing to run.
- The settings parser was written to match the installer's parser, but hasn't been compared against it by running both.

## License

Copyright (C) 2026 Andy Lievertz

This project is licensed under the GNU General Public License, version 2 only (GPL-2.0-only). See [the LICENSE file](LICENSE) for the full text.

## Acknowledgements

This project was made with AI assistance: Claude, an AI model by Anthropic, used through Claude Code. Claude worked as a consultant and as the agents the consultant coordinated, each given its own instructions: Linny (server engineering: the preseed and the test suite), Pshelly (the PowerShell test wrapper, adapted from the one in the OZO Kickstart Library), Commela (documentation), Lawra (licensing review), Contesta (test audit) and PaulBlart (security review). The maintainer directed and reviewed this work and remains responsible for it.

Please visit [One Zero One](https://onezeroone.dev) to learn more about the maintainer's other work.
