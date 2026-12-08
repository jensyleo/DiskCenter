// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import DiskCenterCore
import Foundation
import SignalCore

/// Floating-banner notices for disk events, delivered through SignalCore:
/// a disk appearing or disappearing, SMART turning to Failing, and a scheduled
/// backup that failed. Nothing here touches a disk — it only reports.
@MainActor
final class DiskNotifier {
    static let shared = DiskNotifier()

    private let dispatcher = NotificationDispatcher(
        pipeline: [DuplicateSuppressionMiddleware(), FlapDetectionMiddleware()],
        delivery: BannerDelivery()
    )
    /// Disks already reported as failing, so a refresh does not repeat the notice.
    private var reportedFailing: Set<String> = []

    private func fire(_ name: String, subject: String, title: String, body: String, symbol: String) {
        DiskEventLog.shared.record(title: title, detail: body.replacingOccurrences(of: "\n", with: " · "), symbol: symbol)
        let event = NotificationEvent(
            name: name, subject: subject, category: "Disks",
            title: title, body: body, icon: .symbol(symbol)
        )
        let dispatcher = dispatcher
        Task { await dispatcher.fire(event) }
    }

    /// Compares two successive disk lists. Synthesized APFS containers are
    /// ignored: they are not physical devices.
    func notifyChanges(from old: [Disk], to new: [Disk]) {
        let oldIDs = Set(old.filter { !$0.isVirtual }.map(\.id))
        let newIDs = Set(new.filter { !$0.isVirtual }.map(\.id))
        for disk in new where !disk.isVirtual && !oldIDs.contains(disk.id) {
            fire("DiskConnected", subject: disk.id, title: "Disk Connected",
                 body: "\(disk.model ?? disk.id) (\(disk.id))\n\(DisksViewModel.humanSize(disk.size))",
                 symbol: "externaldrive.badge.plus")
        }
        for disk in old where !disk.isVirtual && !newIDs.contains(disk.id) {
            fire("DiskDisconnected", subject: disk.id, title: "Disk Disconnected",
                 body: "\(disk.model ?? disk.id) (\(disk.id))",
                 symbol: "externaldrive.badge.minus")
        }
    }

    func notifySMART(diskID: String, status: SMARTStatus) {
        if status == .failing {
            guard reportedFailing.insert(diskID).inserted else { return }
            fire("SMARTFailing", subject: diskID, title: "Disk Health Failing",
                 body: "\(diskID): SMART reports the disk is failing. Back up its data now.",
                 symbol: "exclamationmark.triangle.fill")
        } else {
            reportedFailing.remove(diskID)
        }
    }

    func notifyBackupFailed(diskID: String, reason: String) {
        fire("ScheduledBackupFailed", subject: diskID, title: "Scheduled Backup Failed",
             body: "\(diskID): \(reason)", symbol: "xmark.octagon.fill")
    }
}
