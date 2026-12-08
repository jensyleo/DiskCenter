# DiskCenter

A native macOS disk administration center. DiskCenter performs advanced storage
tasks — imaging, cloning, restore, verification, SMART, repair and secure erase —
through a modern, safety-first graphical interface built on the system's own
tools (`diskutil`, `dd`, and optionally `smartctl` for detailed SMART attributes
and `gzip`/`xz`/`zstd` for image compression).

It does not replace those tools; it unifies them so operations are transparent
and never a memorized command.

![DiskCenter dashboard](Screenshots/dashboard.png)

## Features

- Disk and partition discovery, SMART status, mount/unmount, and a Dashboard
  overview.
- Disk imaging with checksums, GPT backup, disk verification and repair.
- Media-aware secure erase, disk cloning, image restore, and bootable USB
  creation.
- Benchmarking, image compression, operation history, preferences, and
  scheduled backups.
- Standalone image checksum verification, log integrity verification, and a
  tamper-evident HTML disk report.
- Banner notices when a disk is connected or removed, SMART turns to Failing,
  or a scheduled backup fails, plus a live Disk Events window.
- Every destructive operation (secure erase, restore, clone, create bootable
  USB) requires a red confirmation screen and shows the exact command before
  anything runs.

## Design principles

1. Safety above everything — destructive operations require multiple validations.
2. Transparency — the exact command is shown before it runs.
3. Modularity and extensibility.

The boot/system disk is never offered as a destructive target.

## Architecture

- Swift 6, SwiftUI, MVVM (`Views → ViewModels → Services → system tools`).
- `DiskCenterCore`: an AppKit-free Swift package (models, services, CLI harness).
- Notification banners come from a Swift package dependency, resolved by Swift
  Package Manager on first build.
- The app target is generated with XcodeGen from `project.yml`.
- Distributed outside the Mac App Store (writing to `/dev/rdiskN` is incompatible
  with the App Sandbox); ad-hoc signed for development.

## Build

```sh
Scripts/build.sh          # generate + build + install to /Applications
Scripts/build.sh --run    # …and launch
swift test --package-path DiskCenterCore   # run the core unit tests
```

## Download

Prebuilt `.dmg` and `.zip` files are attached to each
[GitHub Release](https://github.com/jensyleo/DiskCenter/releases).

## License

Free software under the [GNU General Public License v3.0](LICENSE) — with no
warranty. Copyright © 2026 Jensy Leonardo Martínez Cruz.

`smartctl` (smartmontools, GPL) is invoked as an external process the user
installs; it is not bundled, to avoid extending its license terms to this app.
