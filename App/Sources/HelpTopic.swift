// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import Foundation

/// One page of the Help window — a sidebar of topics rather than one long
/// scrolling page, so a question has a place to be looked up rather than
/// scrolled to. Mirrors the `HelpTopic`/`HelpView` pattern used across
/// jensyleo's other apps (HardwareSentry, ROMForge): same `HelpSection`/`Row`
/// shape, same searchable sidebar, same term-row styling for enumerable
/// actions/settings.
struct HelpTopic: Identifiable, Hashable {
    let id: String
    let title: String
    let symbol: String
    let sections: [HelpSection]

    static func == (lhs: HelpTopic, rhs: HelpTopic) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct HelpSection: Identifiable, Hashable {
    let id = UUID()
    var heading: String?
    var paragraphs: [String] = []
    /// Term-and-explanation rows, for actions/statuses enumerated one after
    /// another (every toolbar action, every SMART status, every erase level).
    var rows: [Row] = []

    struct Row: Identifiable, Hashable {
        let id = UUID()
        let term: String
        let detail: String
        /// A quiet tag beside the term — e.g. a risk level or default.
        var note: String?
    }
}

enum HelpLibrary {
    static let topics: [HelpTopic] = [
        HelpTopic(id: "what-it-does", title: "What DiskCenter does", symbol: "sparkles", sections: [
            HelpSection(paragraphs: [
                "DiskCenter performs advanced storage tasks — imaging, cloning, restore, verification, SMART, repair and secure erase — through a graphical interface built on the system's own tools (diskutil, dd, and optionally smartctl/gzip/xz/zstd). It doesn't replace those tools; it unifies them so operations are transparent and never a memorized command.",
                "Every destructive operation (Secure Erase, Restore Image, Clone Disk, Create Bootable USB) requires a red confirmation screen and shows the exact command before anything runs. The boot/system disk is never offered as a destructive target.",
            ]),
            HelpSection(heading: "Elevated privileges", paragraphs: [
                "Operations that need raw device access (imaging a whole disk, secure erase, clone, restore) require the app to relaunch as root. The Dashboard's admin panel asks for your password once, fed directly to sudo — it's never stored, logged, or passed as a command-line argument.",
            ]),
        ]),
        HelpTopic(id: "dashboard", title: "Dashboard", symbol: "gauge", sections: [
            HelpSection(paragraphs: [
                "An overview of every connected disk: disk count, total capacity (excluding synthesized APFS container whole-disks, which share physical bytes with the real disk backing them), mounted-volume count, and a SMART health summary.",
                "A red \"Failing\" banner appears if any disk's SMART status isn't healthy — check the Disk explorer for which one.",
            ]),
        ]),
        HelpTopic(id: "explorer", title: "Disk explorer & SMART", symbol: "internaldrive", sections: [
            HelpSection(heading: "Disk list", paragraphs: [
                "Shows every whole disk and its real volumes — for an APFS container, that means the actual named volumes (Macintosh HD, Data, Preboot…), not the opaque container itself. The boot disk carries a \"SYSTEM\" badge and can never be picked as a destination for a destructive operation.",
            ]),
            HelpSection(heading: "Mount / unmount", rows: [
                .init(term: "Mount", detail: "Reversible — remounts a volume that was previously unmounted."),
                .init(term: "Unmount", detail: "Reversible — ejects a single volume from Finder without touching its data."),
                .init(term: "Eject", detail: "Unmounts every volume on a whole disk and spins it down, safe to physically remove."),
            ]),
            HelpSection(heading: "SMART", paragraphs: [
                "Basic health status (Verified/Failing) works without any extra tools. Installing smartmontools (`brew install smartmontools`) unlocks detailed attributes — temperature, power-on hours, reallocated sectors. A drive whose USB bridge doesn't pass SMART data through shows a clear message instead of a wrong status.",
            ]),
        ]),
        HelpTopic(id: "imaging", title: "Imaging & GPT backup", symbol: "doc.badge.arrow.up", sections: [
            HelpSection(heading: "Create Image", paragraphs: [
                "Copies a whole disk or volume, byte for byte, to an image file with a SHA256 checksum computed as it goes. Optionally compresses the result with gzip, xz, or zstd (whichever is installed) — progress is estimated from the growing destination file's size rather than dd's own progress output.",
                "Cancelling mid-copy stops the process and releases the disk lock so a new operation can start right away.",
            ]),
            HelpSection(heading: "Backup GPT", paragraphs: [
                "Saves just the leading bytes of a disk that hold its GPT partition table — a small, fast safety net before any partition-level change, not a full disk image.",
            ]),
            HelpSection(heading: "Verify & Repair Disk", paragraphs: [
                "Verify Disk runs `diskutil verifyDisk` and reports pass/fail purely from its exit code, with the real diagnostic text shown on failure. Repair Disk attempts a fix for whatever Verify found. Both are blocked from running twice at once on the same disk.",
            ]),
        ]),
        HelpTopic(id: "destructive", title: "Destructive operations", symbol: "exclamationmark.triangle", sections: [
            HelpSection(paragraphs: [
                "Secure Erase, Restore Image, Clone Disk, and Create Bootable USB all share the same safety pattern: a red confirmation screen that requires typing the exact disk identifier (or literally \"ERASE\") before the button enables, followed by a screen showing the exact command that's about to run.",
            ]),
            HelpSection(heading: "Secure Erase levels", rows: [
                .init(term: "SSD / USB flash", detail: "A single quick zero-fill — multiple overwrite passes are pointless and needlessly wear the media.", note: "No level picker"),
                .init(term: "HDD", detail: "A choice of erase levels, from a quick single pass to a slower multi-pass overwrite.", note: "Picker shown"),
            ]),
            HelpSection(heading: "Destination safety", paragraphs: [
                "The destination picker for Clone/Restore/Bootable USB always excludes the system disk, and Clone additionally excludes the source disk itself. Two operations can never target the same destination disk at once.",
            ]),
        ]),
        HelpTopic(id: "extra", title: "Benchmark, compression, scheduling", symbol: "speedometer", sections: [
            HelpSection(heading: "Benchmark", paragraphs: [
                "Writes and reads a temporary test file on the selected disk to measure real throughput, then cleans the file up automatically.",
            ]),
            HelpSection(heading: "Scheduled backups", paragraphs: [
                "Settings → Backups lets you schedule a recurring GPT backup for a disk. A schedule only runs while the app is open and due; if the interval elapsed while the app was closed, it runs once shortly after reopening.",
            ]),
            HelpSection(heading: "History & logging", paragraphs: [
                "\"Recent Activity\" on the Dashboard tracks the last operations run, with a Clear button to empty it. Every operation is also written to a hash-chained log file under ~/Library/Application Support/DiskCenter/logs/, so a tampered entry breaks the chain — useful for chain-of-custody purposes.",
            ]),
        ]),
    ]
}
