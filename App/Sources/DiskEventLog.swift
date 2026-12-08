// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation
import Observation
import SwiftUI

struct DiskEvent: Identifiable {
    let id = UUID()
    let date = Date()
    let title: String
    let detail: String
    let symbol: String
}

/// In-memory history of disk events (connections, volume mounts, SMART and
/// backup problems) since the app opened. Capped so it never grows unbounded.
@MainActor
@Observable
final class DiskEventLog {
    static let shared = DiskEventLog()
    private(set) var events: [DiskEvent] = []
    private static let cap = 500

    func record(title: String, detail: String, symbol: String) {
        events.insert(DiskEvent(title: title, detail: detail, symbol: symbol), at: 0)
        if events.count > Self.cap { events.removeLast(events.count - Self.cap) }
    }

    func clear() { events.removeAll() }
}

struct DiskEventLogView: View {
    @State private var log = DiskEventLog.shared

    var body: some View {
        Group {
            if log.events.isEmpty {
                ContentUnavailableView(
                    "No events yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Plug in or remove a disk, or mount a volume, and it appears here.")
                )
            } else {
                List(log.events) { event in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: event.symbol).frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.title).font(.headline)
                            Text(event.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(event.date, format: .dateTime.hour().minute().second())
                            .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(minWidth: 460, minHeight: 300)
        .toolbar {
            Button("Clear") { log.clear() }.disabled(log.events.isEmpty)
        }
    }
}
