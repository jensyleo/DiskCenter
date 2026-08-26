# Security Policy

## Supported versions

Only the latest release on the `main` branch is supported. Older tags do not receive security fixes.

## Scope

DiskCenter is a local disk administration app. It:

- Runs only **native macOS command-line tools** (`diskutil`, `dd`, and optionally
  `smartctl`/`gzip`/`xz`/`zstd`) and does not send data over the network.
- Requires elevated privileges (admin relaunch) for operations that need raw
  device access — imaging, cloning, restore, secure erase, GPT backup.
- Performs destructive operations (secure erase, restore, clone, create
  bootable USB) only after a red confirmation screen that requires typing the
  exact disk identifier or "ERASE", and always shows the exact command before
  it runs.

Relevant report categories for this project:

- A code path that lets a destructive operation (secure erase, restore, clone,
  create bootable USB) run **without** the red confirmation screen, or target
  a disk other than the one confirmed (e.g. a stale/mismatched device path).
- A flaw that lets the **system/boot disk** be offered or accepted as a
  destructive target, bypassing the system-disk exclusion.
- Privilege escalation beyond what the admin relaunch is meant to grant, or
  unsafe handling of the admin password (e.g. logged in plaintext, passed via
  an inspectable process argument instead of stdin).
- Unsanitized input reaching a shell command (path traversal, command
  injection via a volume name, destination path, or similar).
- A flaw that makes checksums (SHA256) or verification results report a false
  match/pass on corrupted or tampered data.

**Out of scope:** the app needing elevated privileges to write to raw devices
is by design, not a vulnerability on its own.

## Reporting a vulnerability

Please report privately using **GitHub's "Report a vulnerability" feature**
(Security tab → *Report a vulnerability*) on this repository, instead of
opening a public issue. Include:

- The affected version/commit and macOS version/architecture.
- Steps to reproduce, and the expected vs. actual behavior.
- Impact (what an attacker could do, or what data/disk could be corrupted or
  destroyed).

You should get an initial response within a few days. Confirmed issues will
be fixed and credited in the fix's release notes unless you request
otherwise.
