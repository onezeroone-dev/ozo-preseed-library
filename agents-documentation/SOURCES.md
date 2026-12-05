# Sources

| Source | Accessed | What it established |
|---|---|---|
| `debian-13.8.0-amd64-netinst.iso` (`.disk/info` 13.8.0, built 20261121) | 2026-12-05 | GRUB entries and kernel line; the initrd's wget, HTTPS support and Hyper-V modules |
| debian-installer preseed source, https://salsa.debian.org/installer-team/preseed | 2026-12-05 | The d-i `debconf-set-selections` parser's quirks; `preseed_command` failure behaviour; HTTPS fetch checks certificates |
| Debian installation guide (trixie), example preseed: https://www.debian.org/releases/trixie/example-preseed.txt | 2026-12-05 | The question names used. Title page: GPL, no version named (Lawra: compatible, no attribution needed) |
| openssh-server 1:10.0p1 (trixie) package and sshd_config(5) | 2026-12-05 | `Include` at line 12; first value wins; ChallengeResponseAuthentication is a deprecated alias of KbdInteractiveAuthentication |
| unattended-upgrades 2.12 (trixie) package | 2026-12-05 | The default Origins-Pattern lacks -updates; config file ordering |
| firewalld 2.3.1 (trixie) `public.xml` | 2026-12-05 | The default public zone has ssh and dhcpv6-client |
| ozo-kickstart-library (`~/Git/Orchestrator/ozo-kickstart-library`) | 2026-12-05 | Conventions, password policy, test design and wrapper this project mirrors |
| OZO Linux Lab notes, `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md` | 2026-12-05 | The Debian VM build sheet (Gen 2, 2 vCPU, 4 GB, 40 GB + 2 × 10 GB, `OZO AD Lab NAT`) |
| OZO-Linux-Lab-Create-VMs `ozo-linux-lab-create-vms.ps1:115-122` | 2026-12-05 | VM sizes (PowerShell `GB` means GiB) |
