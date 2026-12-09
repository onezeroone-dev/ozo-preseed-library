# Security policy

## Supported versions
This library isn't versioned. Only the files on `main`, which are the ones served from `repositories.onezeroone.dev`, get security fixes.

## Reporting a vulnerability
Please report security problems privately, not in a public issue:

- **Preferred:** use GitHub's private vulnerability reporting: on this repository's **Security** tab, select **Report a vulnerability**.
- **Or by email:** alievertz@onezeroone.dev.

Say which preseed you used, what you found and how to reproduce it. This is a one-person project maintained in spare time: reports are read and answered as soon as possible, but there's no guaranteed response time, and fixes come with no warranty (see [License](README.md#license)).

## Using it safely
The installer runs a preseed's `early_command` and `late_command` as `root`, so fetch preseeds only over `https://` from a source you trust, and read one before you use it. The lab preseed is meant for disposable lab VMs: it installs test tooling, MariaDB and ZFS, so don't point it at a machine you care about.
