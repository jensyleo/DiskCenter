// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation

/// Turns an error into a sentence a person can act on. The raw error still goes
/// to the log.
public enum UserMessage {
    public static func describe(_ error: Error) -> String {
        if let lock = error as? DiskOperationLockError,
           case .alreadyInProgress(let diskID, let operation) = lock {
            return "\(operation) is already running on \(diskID). Wait for it to finish first."
        }
        if let validation = error as? ValidationError { return describe(validation) }

        // Most service errors wrap the tool's own output in their first value.
        let detail = Mirror(reflecting: error).children.first?.value as? String
        let text = (detail ?? String(describing: error)).trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = text.lowercased()

        let hint: String? = if lower.contains("permission denied") || lower.contains("operation not permitted") {
            "Permission denied. Use More ▸ Run as Administrator… and try again."
        } else if lower.contains("resource busy") {
            "The disk is in use. Unmount its volumes, close any app using them, and try again."
        } else if lower.contains("no space left") || lower.contains("end of device") {
            "There is not enough space on the destination."
        } else if lower.contains("invalid argument") && lower.contains("/dev/") {
            "The disk rejected the write. The image size may not be a multiple of the disk's sector size."
        } else {
            nil
        }
        // The tool's first line keeps the detail without the transfer statistics.
        let firstLine = text.split(separator: "\n").first.map(String.init) ?? text
        guard let hint else { return firstLine.isEmpty ? "The operation failed." : firstLine }
        return "\(hint)\n(\(firstLine))"
    }

    private static func describe(_ error: ValidationError) -> String {
        let size = { (bytes: Int64) in ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file) }
        return switch error {
        case .insufficientSpace(let available, let required):
            "Not enough free space: \(size(required)) needed, \(size(available)) available."
        case .destinationNotWritable(let path): "The destination is not writable: \(path)"
        case .sameDisk(let id): "The source and the destination are the same disk (\(id))."
        case .isSystemDisk(let id): "\(id) is part of the system and cannot be overwritten."
        case .isRecoveryPartition(let id): "\(id) is a Recovery partition and cannot be overwritten."
        case .hasLocalSnapshots(let id, _): "\(id) has local snapshots."
        }
    }
}
