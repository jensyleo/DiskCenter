// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import AppKit

/// Self-uninstall: resets privacy grants, removes preferences, saved state and
/// caches, and moves the app to the Trash. Application Support (history, logs,
/// scheduled backups) is deliberately kept intact.
@MainActor
enum Uninstaller {
    static func confirmAndUninstall() {
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = "Uninstall DiskCenter?"
        alert.informativeText = """
        This moves DiskCenter to the Trash and removes its preferences, saved \
        state, caches and Privacy & Security permissions. Your history, logs \
        and backup schedules in Application Support are kept. This cannot be undone.
        """
        alert.addButton(withTitle: "Uninstall")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        perform()
    }

    private static func perform() {
        let bundleID = Bundle.main.bundleIdentifier ?? "com.jensyleo.diskcenter"
        let home = FileManager.default.homeDirectoryForCurrentUser
        let fm = FileManager.default

        let tcc = Process()
        tcc.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        tcc.arguments = ["reset", "All", bundleID]
        try? tcc.run()
        tcc.waitUntilExit()

        for path in ["Library/Saved Application State/\(bundleID).savedState",
                     "Library/Caches/\(bundleID)",
                     "Library/HTTPStorages/\(bundleID)"] {
            try? fm.removeItem(at: home.appendingPathComponent(path))
        }

        // Preferences are deleted AFTER quitting: cfprefsd would rewrite them
        // on termination if removed in-process.
        let sh = Process()
        sh.executableURL = URL(fileURLWithPath: "/bin/sh")
        sh.arguments = ["-c", "sleep 2; /usr/bin/defaults delete \(bundleID) 2>/dev/null; /bin/rm -f \"$HOME/Library/Preferences/\(bundleID).plist\""]
        try? sh.run()

        try? fm.trashItem(at: Bundle.main.bundleURL, resultingItemURL: nil)
        NSApp.terminate(nil)
    }
}
