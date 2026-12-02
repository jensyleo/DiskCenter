// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import AppKit
import Darwin

/// Guarantees a single running instance **per user**, so two copies can never
/// operate on the same disk. Per-uid on purpose: the "Run as Administrator"
/// flow launches a second instance as root while the normal one quits.
enum SingleInstance {
    static func enforceOrExit() {
        let selfPID = getpid()
        guard let otherPID = sameUserInstances().first(where: { $0 != selfPID }) else { return }
        NSRunningApplication(processIdentifier: otherPID)?.activate()
        exit(0)
    }

    private static func sameUserInstances() -> [pid_t] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = ["-x", "-U", "\(getuid())", "DiskCenter"]
        let pipe = Pipe()
        process.standardOutput = pipe
        guard (try? process.run()) != nil else { return [] }
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .compactMap { pid_t($0.trimmingCharacters(in: .whitespaces)) }
    }
}
