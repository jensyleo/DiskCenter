# Changelog

All notable changes to DiskCenter are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/); versions follow SemVer.

## [1.0.3] — 2026-12-22

### Fixed
- Clone, Restore and Create Bootable USB unmount the destination before writing, instead of failing with "Resource busy".
- Progress now shows during imaging, cloning, restoring and erasing, with percentage, speed and time left.
- Cancelling an operation says it was cancelled, not that it failed.
- Run as Administrator keeps a single app instance and no longer triggers the background activity notice.

### Changed
- Larger action buttons, readable result summaries and a proportional font in messages.

## [1.0.2] — 2026-12-22

### Fixed
- A due scheduled backup now runs when the app opens, not 15 minutes later.
- The command preview shows exactly what runs; it no longer adds a `sudo` that is never used.
- Errors are shown as readable sentences with a suggested action instead of internal error values.
- Selecting a synthesized APFS container lists its volumes instead of "No partitions".

## [1.0.1] — 2026-12-22

### Fixed
- Security: every APFS container on the system disk (including the iBoot and Recovery containers, for example `disk1` and `disk2`) is now treated as a system disk. They were offered, and preselected, as destinations for Restore Image, Clone and Create Bootable USB.
- Log integrity check no longer reports logs from early versions as tampered with; their unchained lines are reported as unverifiable.
- Disk images are reported as "Disk Image" instead of "HDD".

## [1.0.0] — 2026-12-08

### Added
- Standalone image checksum verification (More ▸ Verify Image Checksum…), with an optional expected SHA256 to compare against.
- Log integrity check (More ▸ Verify Log Integrity) over the hash-chained logs.
- Tamper-evident HTML disk report (Export Report…): identity, SMART health and volumes, with a SHA256 of the content in the footer.
- Floating banners for a disk being connected or removed, SMART turning to Failing, and a failed scheduled backup.
- Automatic refresh when a volume is mounted or unmounted.
- Live Disk Events window (Help ▸ Disk Events, ⌘⌥L).
- Help window with a searchable sidebar.
- Advisory warnings on the red confirmation screens when the destination has local APFS snapshots or is in use.
- Single-instance guard and an Uninstall DiskCenter… menu item.
- SECURITY.md security policy.

### Fixed
- Security: system-disk detection now fails closed. If the boot disk cannot be determined, every disk is treated as a system disk instead of none.
- Security: the synthesized APFS container that hosts the live system volumes (for example `disk3`) is now treated as a system disk and can no longer be offered as an erase, clone or bootable-USB destination.
- A failed compressed image no longer leaves a partial file behind.
- The administrator relaunch now escapes install paths containing a quote.
- Recent Activity on the Dashboard now renders when history exists.

### Changed
- The app now depends on a notification Swift package for banners, resolved by Swift Package Manager on first build.

## [0.1.0] — 2026-07-14

- Initial release.
