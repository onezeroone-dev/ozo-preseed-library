# Security policy

## Supported versions
This library isn't versioned. Only the files on `main`, which are the ones served from `repositories.onezeroone.dev`, get security fixes.

## Reporting a vulnerability
Please report security problems privately, not in a public issue:

- **Preferred:** use GitHub's private vulnerability reporting: on this repository's **Security** tab, select **Report a vulnerability**.
- **Or by email:** alievertz@onezeroone.dev.

Say which preseed you used, what you found and how to reproduce it. This is a one-person project maintained in spare time: reports are read and answered as soon as possible, but there's no guaranteed response time, and fixes come with no warranty (see [License](README.md#license)).

## Using it safely
The installer runs a preseed's `early_command` and `late_command` as `root`, so fetch preseeds only over `https://` from a source you trust, and read one before you use it.

Every preseed here erases the target disk and creates an account with a published name and password, `user` and `password`, that works over SSH until someone logs in and changes it. Install only on an isolated network or one behind network address translation (NAT), never on a cloud or public network, and log in as soon as the install finishes. The published password is deliberate, so a report about it alone isn't treated as a vulnerability. See [Passwords and first login](README.md#passwords-and-first-login).
