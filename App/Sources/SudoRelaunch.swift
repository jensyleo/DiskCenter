// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import AppKit
#if canImport(Darwin)
import Darwin
#endif

/// Elevates via the app's own password field: validates the password with
/// `sudo -S -k` (fed through stdin — never in argv or logs) and, if correct,
/// relaunches the app as root, detached and inside the GUI session (so it shows
/// its window). Continuous — no periodic re-prompt.
///
/// This mirrors TCPV4MAC's approach: no paid Developer ID, no `SMAppService`
/// helper (that path requires stable code-signing this app doesn't have). The
/// destructive-operation helper described in the spec (§2, decision #1) is
/// deferred until that constraint changes; until then, elevated reads (e.g.
/// SMART on devices that need it) go through this relaunch instead.
@MainActor
enum SudoRelaunch {
    enum Outcome: Sendable { case success, wrongPassword, failed(String) }

    /// Relaunches as root using the typed password (piped via stdin). If this Mac
    /// has Touch-ID-for-sudo, sudo may still show the biometric prompt first; the
    /// typed password remains a working fallback, so we always ask for it.
    nonisolated static func relaunchAsRoot(password: String) async -> Outcome {
        guard let exec = Bundle.main.executableURL?.path else { return .failed("No executable path.") }
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
                // -S: read password from stdin · -k: ignore cached creds · -p "":
                // no prompt text. The root copy stays a child of this one: a
                // detached (orphaned) process makes macOS list the app as
                // running in the background.
                process.arguments = ["-S", "-k", "-p", "", exec]
                let stdin = Pipe(), stderr = Pipe()
                process.standardInput = stdin
                process.standardError = stderr
                process.standardOutput = FileHandle.nullDevice
                // Drained for the whole life of the root copy, or it would
                // block once the pipe buffer fills.
                let output = ErrorOutput()
                stderr.fileHandleForReading.readabilityHandler = { handle in
                    let data = handle.availableData
                    if data.isEmpty { handle.readabilityHandler = nil } else { output.append(data) }
                }
                process.terminationHandler = { _ in
                    Task { @MainActor in
                        if isHostingRootCopy { NSApp.terminate(nil) }
                    }
                }
                do {
                    try process.run()
                } catch {
                    continuation.resume(returning: .failed(error.localizedDescription)); return
                }
                if let data = (password + "\n").data(using: .utf8) {
                    stdin.fileHandleForWriting.write(data)
                }
                try? stdin.fileHandleForWriting.close()

                while process.isRunning {
                    if rootInstanceRunning(excluding: getpid()) {
                        continuation.resume(returning: .success)
                        return
                    }
                    Thread.sleep(forTimeInterval: 0.3)
                }
                let message = output.text
                let lower = message.lowercased()
                if lower.contains("incorrect password") || lower.contains("try again") || lower.contains("sorry") {
                    continuation.resume(returning: .wrongPassword)
                } else {
                    continuation.resume(returning: .failed(message.isEmpty ? "sudo exited \(process.terminationStatus)." : message))
                }
            }
        }
    }

    /// True while this (normal-user) instance is only waiting, hidden, for the
    /// root copy it started to quit.
    @MainActor private(set) static var isHostingRootCopy = false

    /// Removes this instance's window and Dock icon once the elevated one is up.
    @MainActor
    static func hideWhileRootRuns() {
        isHostingRootCopy = true
        // Let the password sheet close first.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            NSApp.windows.forEach { $0.orderOut(nil) }
            NSApp.setActivationPolicy(.prohibited)
        }
    }

    private nonisolated static func rootInstanceRunning(excluding selfPID: Int32) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pgrep")
        process.arguments = ["-x", "DiskCenter"]
        let pipe = Pipe()
        process.standardOutput = pipe
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let pids = String(decoding: data, as: UTF8.self)
            .split(whereSeparator: \.isNewline)
            .compactMap { Int32($0.trimmingCharacters(in: .whitespaces)) }
        return pids.contains { $0 != selfPID }
    }
}

private final class ErrorOutput: @unchecked Sendable {
    private let lock = NSLock()
    private var data = Data()
    func append(_ more: Data) { lock.withLock { if data.count < 4096 { data.append(more) } } }
    var text: String { lock.withLock { String(decoding: data, as: UTF8.self) } }
}
