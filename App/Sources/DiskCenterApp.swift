// DiskCenter — a disk administration center for macOS.
// Copyright (C) 2026 Jensy Leonardo Martínez Cruz
//
// This program is free software under the GNU General Public License v3.0
// or later. It comes with ABSOLUTELY NO WARRANTY. See the LICENSE file.

import AppKit
import SwiftUI

@main
struct DiskCenterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings = AppSettings()
    /// Owned here (not inside `ContentView`) so the separate `Settings` scene
    /// can also see the live disk list (for the scheduled-backup disk picker).
    @State private var disksModel = DisksViewModel()

    init() {
        SingleInstance.enforceOrExit()
    }

    var body: some Scene {
        WindowGroup {
            ContentView(model: disksModel)
                .frame(minWidth: 720, minHeight: 460)
                .preferredColorScheme(settings.appearance.colorScheme)
                .environment(settings)
        }
        .commands {
            // Replace the default About item with a GPLv3-aware panel.
            CommandGroup(replacing: .appInfo) {
                Button("About DiskCenter") { showAboutPanel() }
            }
            CommandGroup(replacing: .help) {
                HelpMenuButton()
                Divider()
                EventsMenuButton()
                Button("Uninstall DiskCenter…") { Uninstaller.confirmAndUninstall() }
            }
        }

        Settings {
            SettingsView(settings: settings, availableDisks: disksModel.disks)
        }

        // A single window (not a WindowGroup): reopening brings the existing
        // one to the front instead of duplicating it.
        Window("DiskCenter Help", id: "help") {
            HelpView()
        }

        Window("Disk Events", id: "events") {
            DiskEventLogView()
        }
    }
}

/// When the app runs as root (launched directly by the "Run as Administrator"
/// flow, not via LaunchServices), it doesn't grab focus on its own — pull it to
/// the front a few times once the normal instance has quit.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard getuid() == 0 else { return }
        for delay in [0.2, 1.0, 2.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                // `ignoringOtherApps:` is deprecated but it's the only reliable
                // way to force a directly-launched root app to the foreground.
                NSApp.activate(ignoringOtherApps: true)
                NSApp.windows.first?.makeKeyAndOrderFront(nil)
            }
        }
    }

    /// Quit the whole app when its window is closed (single-window utility, so
    /// lingering with no window serves no purpose).
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !SudoRelaunch.isHostingRootCopy
    }
}

/// Standard About panel with a GPLv3 notice + license link in the credits.
/// (Name, version and copyright come from the Info.plist automatically.)
@MainActor
func showAboutPanel() {
    let credits = NSMutableAttributedString(
        string: "A disk administration center for macOS: imaging, cloning, "
            + "verification, SMART and secure erase, built on the system's own "
            + "tools with safety first.\n\n"
            + "Free software under the GNU General Public License v3.0 — with NO WARRANTY.\n",
        attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.secondaryLabelColor,
        ]
    )
    credits.append(NSAttributedString(
        string: "gnu.org/licenses/gpl-3.0",
        attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .link: URL(string: "https://www.gnu.org/licenses/gpl-3.0.html")!,
        ]
    ))
    NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
    NSApp.activate(ignoringOtherApps: true)
}

private struct HelpMenuButton: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("DiskCenter Help") { openWindow(id: "help") }
    }
}

private struct EventsMenuButton: View {
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("Disk Events") { openWindow(id: "events") }
            .keyboardShortcut("l", modifiers: [.command, .option])
    }
}
