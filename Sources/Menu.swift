import AppKit
import ServiceManagement

@MainActor
final class CountryMenu {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let alerts = NSMenuItem()
    let login = NSMenuItem()
    private let symbol = NSTextField(labelWithString: "")
    private let name = NSTextField(labelWithString: "")
    private let detail = NSTextField(labelWithString: "")

    init(target: Delegate) {
        let header = NSMenuItem()
        header.view = makeHeader()
        menu.addItem(header)
        menu.addItem(.separator())
        let refresh = menu.addItem(withTitle: "Refresh Now", action: #selector(Delegate.refresh), keyEquivalent: "r")
        refresh.target = target
        refresh.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: nil)
        menu.addItem(.separator())
        alerts.target = target
        alerts.action = #selector(Delegate.toggleAlerts)
        alerts.image = NSImage(systemSymbolName: "bell", accessibilityDescription: nil)
        menu.addItem(alerts)
        login.target = target
        login.action = #selector(Delegate.toggleLogin)
        login.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit IP Spec", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
    }

    private func makeHeader() -> NSView {
        let header = NSView(frame: NSRect(x: 0, y: 0, width: 276, height: 58))
        symbol.font = .systemFont(ofSize: 30)
        symbol.setAccessibilityElement(false)
        name.font = .systemFont(ofSize: 16, weight: .semibold)
        detail.font = .systemFont(ofSize: 12)
        detail.textColor = .secondaryLabelColor
        for label in [symbol, name, detail] {
            label.translatesAutoresizingMaskIntoConstraints = false
            label.lineBreakMode = .byTruncatingTail
            header.addSubview(label)
        }
        NSLayoutConstraint.activate([
            symbol.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 14),
            symbol.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            symbol.widthAnchor.constraint(equalToConstant: 40),
            name.leadingAnchor.constraint(equalTo: symbol.trailingAnchor, constant: 8),
            name.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -12),
            name.bottomAnchor.constraint(equalTo: header.centerYAnchor, constant: 1),
            detail.leadingAnchor.constraint(equalTo: name.leadingAnchor),
            detail.trailingAnchor.constraint(equalTo: name.trailingAnchor),
            detail.topAnchor.constraint(equalTo: name.bottomAnchor, constant: 2)
        ])
        return header
    }

    func checking(_ detail: String) {
        display(title: "Checking country…", short: "…", detail: detail)
    }

    func unavailable(retry: Bool) {
        display(title: "Country unavailable", short: "?",
                detail: retry ? "Retrying in 5 minutes" : "Retrying in 15 seconds")
    }

    func checked(_ code: String, at time: String) {
        display(title: countryName(code), short: code, detail: "Checked \(time) · Cloudflare", code: code)
    }

    private func display(title: String, short: String, detail text: String, code: String? = nil) {
        symbol.stringValue = code.map(flag) ?? "🌐"
        name.stringValue = title
        detail.stringValue = text
        item.button?.title = symbol.stringValue + " " + short
        let summary = name.stringValue + " · " + text
        item.button?.toolTip = summary
        item.button?.setAccessibilityLabel("IP Spec, " + summary)
        name.toolTip = name.stringValue
    }

    func showLogin(_ status: SMAppService.Status) {
        login.title = status == .requiresApproval ? "Approve in Login Items…" : "Launch at Login"
        login.state = status == .enabled ? .on : .off
    }

    func showAlerts(enabled: Bool, denied: Bool) {
        alerts.title = denied ? "Allow Notifications in Settings…" : "Notify on Country Change"
        alerts.state = enabled && !denied ? .on : .off
    }
}
