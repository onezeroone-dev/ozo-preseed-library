# Status: resume here

Last handoff: 2026-12-05

The library has one preseed, `ozo-linux-lab-debian-13-vm.cfg`, for the OZO
Linux Lab's Debian 13 (trixie) Hyper-V VM `OZO Linux Lab Debian`. It uses a
static address (172.16.1.4/24, gateway 172.16.1.1, DNS 1.1.1.1). It erases
only `/dev/sda`, behind a disk guard. Root has the dictionary password
`password`, expired at first login, and SSH takes keys only. Automatic updates
install everything and never reboot (D4). The test suite has a 181-case
self-test. Contesta's final verdict on 2026-12-05 was **green and sound, fit
to report at merge**: exit 0, 84 s. The README documents everything,
including the known limits of the checks. Lawra passed the licence and
disclosure wording. Nothing has been installed for real yet.

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL `Debian`). Details in KNOWLEDGE.md.

## Blocker

None. The first real install needs the human to merge to `main`.

## Next steps

0. **Lab improvements plan (D9): implemented on `development`, not merged**
   (Linny, 2026-12-08). The lab preseed now turns on `contrib` and installs the test
   tooling, MariaDB (Debian's default localhost bind) and ZFS with DKMS, kernel
   headers and an ARC cap of 512 MiB; the suite has new z01-z05 and p12 cases
   (187/187, exit 0). A nested install of the committed file on `ozo-lab-alma10`
   passed every check in the plan ("Results 2026-12-08"), and DKMS built for the
   installed kernel inside d-i. The human answered the open questions (D10): the
   file now sets the host name `ozo-lab-debian13` (pinned, and required on the GRUB
   line, because d-i asks for it before fetching the file; a nested install without
   it came up as `debian`) and installs the Debian packaging tools (r09-r13, p13;
   193/193). Next: the consultant runs merge-release **without a release**. Step 4
   below is covered by this plan once merged. Contesta hasn't audited the new cases
   yet.

1. **Check the server after the merge.** Before the merge, `https://repositories.onezeroone.dev/preseed/` and a missing file under it both returned 302 to https://onezeroone.dev/. Run `curl -sI https://repositories.onezeroone.dev/preseed/ozo-linux-lab-debian-13-vm.cfg`. Expect `200` with the file. A 302 means `/preseed/` isn't served yet: ask the human to check the web server's pull job.
2. **First real install** on the VM `OZO Linux Lab Debian`, from `debian-13.8.0-amd64-netinst.iso`. The human installed it from the live URL on 2026-12-05, and the lab is ready: Linny checks the items below over SSH as root (`ssh ozo-lab-debian13`). Already **Verified** by the consultant on 2026-12-05: root logs in with a key and a password is refused. Use the boot line in the README's Usage section (also in the file's header). Check and record in KNOWLEDGE.md:
   - the static network works with the AD lab DC off;
   - the OS lands on `sda` and the two data disks are untouched;
   - partman leaves about 6 GB free in the VG rather than growing an LV;
   - the ISO ejects, or note that `Set-VMDvdDrive -VMName 'OZO Linux Lab Debian' -Path $null` is needed;
   - the system boots from the EFI entry; the NIC name;
   - console login forces root's password change; SSH as root works with a key and refuses a password;
   - `firewall-offline-cmd` worked (only ssh in the public zone);
   - `/etc/apt/apt.conf.d/52ozo-linux-lab-unattended-upgrades` is in place and `apt-daily-upgrade.timer` is enabled.

   Then remove the README's "hasn't yet been used for a real install" sentence (and the matching one in ozo-kickstart-library, if its install is done too).
3. **Test-suite follow-ups (Linny), from Contesta's final audit.** None blocks the merge:
   - **F1:** the guard's PATH can be bypassed with `PATH=...` or `command -p` (`tests/pscheck.py:1090-1135`). Fail on both, or add them to README Known limits (Commela). The same applies to ozo-kickstart-library.
   - Add self-test cases for a command name worked out at run time and for the exact one-sector boundary. Today d05 lowers the threshold coarsely.
   - `tests/run-tests.sh` still runs ShellCheck on `preseed/include_command`, which now always fails. Drop it from the extraction, or have Commela clarify step 3 of the README's test list.
4. **Lab software setup** (git, shellcheck, bats, podman, ZFS, the Debian packaging tools) after the install. It's not in the preseed (D3). ZFS needs `linux-headers-amd64` and must not use a backports kernel (KNOWLEDGE.md).

## Done but unverified

- No real install. Validation is `debconf-set-selections --checkonly`, ShellCheck and the policy checks only.
- The d-i parser emulation in `tests/pscheck.py` was written from the d-i source. It hasn't been compared with the real parser (KNOWLEDGE.md, "Cross-check").
- The disk guard has been run under dash on the test host, not under the installer's busybox ash.

## Open questions

- Should the cross-check against the real d-i `debconf-set-selections` be done? It would use a pinned, reviewed copy, run unprivileged, probably in the Linux lab. It needs the human's approval.
