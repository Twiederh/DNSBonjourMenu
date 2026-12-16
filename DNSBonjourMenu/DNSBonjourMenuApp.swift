import SwiftUI
import AppKit

@main
struct DNSBonjourMenuApp: App {
    var body: some Scene {
        MenuBarExtra("DNS & Bonjour", systemImage: "network") {
            MenuContent()
        }
        .menuBarExtraStyle(.menu)
    }
}

struct MenuContent: View {
    @State private var status = "Bereit"

    var body: some View {
        Text("Cache zurücksetzen").font(.headline)

        Button("DNS-Cache leeren") {
            privileged("DNS", command: "/usr/bin/dscacheutil -flushcache")
        }
        Button("Bonjour / mDNS-Cache leeren") {
            privileged("Bonjour", command: "/usr/bin/killall -HUP mDNSResponder")
        }
        Button("Beide Caches leeren") {
            privileged("DNS + Bonjour", command:
                "/usr/bin/dscacheutil -flushcache; /usr/bin/killall -HUP mDNSResponder")
        }

        Divider()
        Text(status).font(.caption).foregroundStyle(.secondary).lineLimit(3)
        Divider()
        Button("Beenden") { NSApplication.shared.terminate(nil) }
    }

    private func privileged(_ label: String, command: String) {
        let escaped = command.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let source = "do shell script \"\(escaped)\" with administrator privileges"
        var error: NSDictionary?
        if NSAppleScript(source: source)?.executeAndReturnError(&error) != nil {
            status = "\(label): erfolgreich"
        } else {
            status = "\(label): \(error?[NSAppleScript.errorMessage] as? String ?? "abgebrochen")"
        }
    }
}
