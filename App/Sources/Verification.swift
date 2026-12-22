// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import AppKit
import DiskCenterCore

/// Standalone verification tools: image checksum and log hash-chain check.
/// Both are read-only.
@MainActor
enum Verification {
    static func verifyImage() {
        let panel = NSOpenPanel()
        panel.message = "Choose a disk image to verify"
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 360, height: 24))
        field.placeholderString = "Expected SHA256 (optional)"
        let ask = NSAlert()
        ask.messageText = "Verify \(url.lastPathComponent)"
        ask.informativeText = "Computes the SHA256 of the file. Paste an expected checksum to compare, or leave empty to just compute it."
        ask.accessoryView = field
        ask.addButton(withTitle: "Verify")
        ask.addButton(withTitle: "Cancel")
        guard ask.runModal() == .alertFirstButtonReturn else { return }
        let expected = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)

        Task {
            let result: Result<String, Error> = await Task.detached {
                Result { try ChecksumService().digest(of: url, algorithm: .sha256) }
            }.value
            let alert = NSAlert()
            switch result {
            case .success(let hex):
                if expected.isEmpty {
                    alert.messageText = "SHA256 computed"
                    alert.informativeText = hex
                } else if hex.caseInsensitiveCompare(expected) == .orderedSame {
                    alert.messageText = "Checksum matches"
                    alert.informativeText = hex
                } else {
                    alert.alertStyle = .critical
                    alert.messageText = "Checksum does NOT match"
                    alert.informativeText = "Expected: \(expected)\nActual:   \(hex)"
                }
            case .failure(let error):
                alert.alertStyle = .warning
                alert.messageText = "Could not read the file"
                alert.informativeText = error.localizedDescription
            }
            alert.runModal()
        }
    }

    static func verifyLogs() {
        Task {
            let results = await Task.detached { LoggerService().verifyAllLogs() }.value
            let alert = NSAlert()
            if results.isEmpty {
                alert.messageText = "No logs yet"
                alert.informativeText = "Nothing has been logged on this Mac."
            } else if results.contains(where: { $0.status == .broken }) {
                alert.alertStyle = .critical
                alert.messageText = "Log chain broken"
                alert.informativeText = "Tampering or corruption detected in:\n"
                    + results.filter { $0.status == .broken }.map(\.name).joined(separator: "\n")
            } else if results.allSatisfy({ $0.status == .intact }) {
                alert.messageText = "Log chain intact"
                alert.informativeText = "\(results.count) log file(s) verified; no line was altered, deleted or reordered."
            } else {
                alert.alertStyle = .warning
                alert.messageText = "Log chain consistent, with unverifiable lines"
                let old = results.compactMap { result -> String? in
                    guard case .unverifiableStart(let lines) = result.status else { return nil }
                    return "\(result.name): first \(lines) line(s)"
                }
                alert.informativeText = "These lines carry no hash (written by an early version, or the hashes were removed) and cannot be verified:\n"
                    + old.joined(separator: "\n")
            }
            alert.runModal()
        }
    }

    static func exportReport(for disk: Disk) {
        guard let url = SavePanel.pickDestination(suggestedName: "DiskCenter-\(disk.id)-report.html") else { return }
        Task {
            let outcome: Result<Void, Error> = await Task.detached {
                let smart = try? SMARTService().info(for: disk.id)
                let html = DiskReport.html(disk: disk, smart: smart)
                return Result { try html.write(to: url, atomically: true, encoding: .utf8) }
            }.value
            let alert = NSAlert()
            switch outcome {
            case .success:
                alert.messageText = "Report saved"
                alert.informativeText = url.path
            case .failure(let error):
                alert.alertStyle = .warning
                alert.messageText = "Could not save the report"
                alert.informativeText = error.localizedDescription
            }
            alert.runModal()
        }
    }
}
