// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import CryptoKit
import Foundation

/// Builds a self-contained HTML report for one disk: identity, SMART health and
/// volumes. The footer carries the SHA256 of everything above it, so a later
/// edit of the report is detectable (chain-of-custody use). Pure and testable.
public enum DiskReport {
    public static func html(disk: Disk, smart: SMARTInfo?, generatedAt: Date = Date()) -> String {
        var rows: [(String, String)] = [
            ("Identifier", disk.id),
            ("Model", disk.model ?? "Unknown"),
            ("Capacity", disk.size.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "Unknown"),
            ("Media", disk.mediaKind.rawValue),
            ("Internal", disk.isInternal ? "Yes" : "No"),
            ("Removable", disk.isRemovable ? "Yes" : "No"),
            ("System disk", disk.isSystemDisk ? "Yes" : "No"),
        ]
        if let smart {
            rows.append(("SMART status", smart.status.rawValue))
            if let t = smart.temperatureCelsius { rows.append(("Temperature", "\(t) °C")) }
            if let h = smart.powerOnHours { rows.append(("Power-on hours", "\(h)")) }
            if let r = smart.reallocatedSectorCount { rows.append(("Reallocated sectors", "\(r)")) }
            if let why = smart.unavailableReason { rows.append(("SMART detail", why)) }
        } else {
            rows.append(("SMART status", "Not available"))
        }

        let details = rows.map { "<tr><th>\(esc($0.0))</th><td>\(esc($0.1))</td></tr>" }.joined(separator: "\n")
        let volumes = disk.partitions.map { p in
            let size = p.size.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "—"
            return "<tr><td>\(esc(p.id))</td><td>\(esc(p.volumeName ?? p.content ?? "—"))</td>"
                + "<td>\(esc(p.fileSystem ?? "—"))</td><td>\(esc(size))</td><td>\(esc(p.mountPoint ?? "not mounted"))</td></tr>"
        }.joined(separator: "\n")

        let stamp = ISO8601DateFormatter().string(from: generatedAt)
        let body = """
        <!doctype html>
        <html><head><meta charset="utf-8"><title>DiskCenter report — \(esc(disk.id))</title>
        <style>body{font-family:-apple-system,sans-serif;margin:2em;max-width:50em}
        th{text-align:left;padding-right:1em}td,th{padding:2px 8px;border-bottom:1px solid #ddd}
        code{font-size:.85em}</style></head><body>
        <h1>Disk report — \(esc(disk.id))</h1>
        <p>Generated \(esc(stamp)) by DiskCenter (read-only).</p>
        <table>\(details)</table>
        <h2>Volumes</h2>
        <table><tr><th>ID</th><th>Name</th><th>Filesystem</th><th>Size</th><th>Mount point</th></tr>
        \(volumes)</table>
        """
        return body + "\n<hr><p>SHA256 of the content above: <code>\(sha256Hex(body))</code></p></body></html>\n"
    }

    /// Whether the report's footer hash still matches its content.
    public static func isIntact(_ report: String) -> Bool {
        guard let range = report.range(of: "\n<hr><p>SHA256 of the content above: <code>") else { return false }
        let body = String(report[..<range.lowerBound])
        let tail = report[range.upperBound...]
        guard let end = tail.range(of: "</code>") else { return false }
        return String(tail[..<end.lowerBound]) == sha256Hex(body)
    }

    private static func sha256Hex(_ s: String) -> String {
        SHA256.hash(data: Data(s.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func esc(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
