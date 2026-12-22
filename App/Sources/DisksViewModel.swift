// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import DiskCenterCore
import AppKit
import Foundation
import Observation

@MainActor
@Observable
final class DisksViewModel {
    private(set) var disks: [Disk] = []
    private(set) var errorMessage: String?
    private(set) var isLoading = false
    /// SMART info per whole-disk BSD name, fetched lazily as rows appear.
    private(set) var smartInfoByDisk: [String: SMARTInfo] = [:]
    /// Error from the most recent mount/unmount action, if any.
    private(set) var volumeActionError: String?

    private var hasLoadedOnce = false
    private var mountObservers: [NSObjectProtocol] = []
    private let diskService = DiskService()
    private let smartService = SMARTService()
    private let logger = LoggerService()

    /// Refreshes automatically when a volume is mounted or unmounted (a disk was
    /// plugged in or removed). Safe to call more than once.
    func startWatchingMounts() {
        guard mountObservers.isEmpty else { return }
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didMountNotification, NSWorkspace.didUnmountNotification] {
            let mounted = name == NSWorkspace.didMountNotification
            mountObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let path = (note.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL)?.path ?? "a volume"
                Task { @MainActor in
                    DiskEventLog.shared.record(
                        title: mounted ? "Volume Mounted" : "Volume Unmounted",
                        detail: path,
                        symbol: mounted ? "externaldrive.fill.badge.checkmark" : "eject")
                    // Let diskutil settle before re-reading.
                    try? await Task.sleep(for: .seconds(1))
                    await self?.refresh()
                }
            })
        }
    }

    /// Reload the disk list off the main actor, then publish on it.
    func refresh() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let result = try await Task.detached { try DiskService().listDisks() }.value
            // First load is the baseline; only later changes are news.
            if hasLoadedOnce { DiskNotifier.shared.notifyChanges(from: disks, to: result) }
            hasLoadedOnce = true
            disks = result
            logger.log("Refreshed disk list (\(result.count) disks)")
        } catch {
            errorMessage = UserMessage.describe(error)
            disks = []
            logger.log("Failed to refresh disk list: \(error)")
        }
    }

    /// Fetch SMART info for a whole disk, off the main actor, cached afterwards.
    func loadSMARTInfo(for diskID: String) async {
        guard smartInfoByDisk[diskID] == nil else { return }
        let smartService = self.smartService
        let logger = self.logger
        let info = await Task.detached { () -> SMARTInfo? in
            try? smartService.info(for: diskID)
        }.value
        if let info {
            smartInfoByDisk[diskID] = info
            DiskNotifier.shared.notifySMART(diskID: diskID, status: info.status)
            logger.log("Read SMART info for \(diskID): \(info.status.rawValue)")
        }
    }

    func mount(_ volumeID: String) async {
        volumeActionError = nil
        let service = diskService
        let logger = logger
        do {
            try await Task.detached { try service.mount(volumeID) }.value
            logger.log("Mounted \(volumeID)")
            await refresh()
        } catch {
            volumeActionError = "Could not mount \(volumeID): \(UserMessage.describe(error))"
            logger.log("Failed to mount \(volumeID): \(error)")
        }
    }

    func unmount(_ volumeID: String) async {
        volumeActionError = nil
        let service = diskService
        let logger = logger
        do {
            try await Task.detached { try service.unmount(volumeID) }.value
            logger.log("Unmounted \(volumeID)")
            await refresh()
        } catch {
            volumeActionError = "Could not unmount \(volumeID): \(UserMessage.describe(error))"
            logger.log("Failed to unmount \(volumeID): \(error)")
        }
    }

    func clearVolumeActionError() {
        volumeActionError = nil
    }

    /// Human-readable byte size for display.
    static func humanSize(_ bytes: Int64?) -> String {
        guard let bytes else { return "—" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
