import AppKit
import ServiceManagement

@MainActor
final class CountryMenu {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let alerts = NSMenuItem()
    let login = NSMenuItem()
    let lookup = NSMenuItem()
    private let header = NSView(frame: NSRect(x: 0, y: 0, width: 328, height: 78))
    private let summary = NSMenuItem()
    private let symbol = NSTextField(labelWithString: "")
    private let name = NSTextField(labelWithString: "")
    private let ip = NSTextField(labelWithString: "")
    private let provider = NSTextField(labelWithString: "")
    private let copyButton = NSButton()
    private let copyAction = NSMenuItem(title: "Copy Public IP", action: #selector(copyIP), keyEquivalent: "c")
    private let dot = NSTextField(labelWithString: "●")
    private let status = NSTextField(labelWithString: "")
    private let checkedAt = NSTextField(labelWithString: "")
    private let transport = NSTextField(labelWithString: "")
    private let server = NSTextField(labelWithString: "")
    private let local = NSTextField(labelWithString: "")
    private let age = NSTextField(labelWithString: "")
    private let indicators = NSTextField(labelWithString: "")
    private var code: String?
    private var lastTime = ""
    private var lookupPending = false

    init(target: Delegate) {
        let identity = NSMenuItem()
        identity.view = header
        menu.addItem(identity)
        menu.addItem(.separator())
        summary.view = makeSummary()
        summary.isHidden = true
        menu.addItem(summary)
        menu.addItem(.separator())
        let refresh = menu.addItem(withTitle: "Refresh Now", action: #selector(Delegate.refresh), keyEquivalent: "r")
        refresh.target = target
        refresh.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: nil)
        menu.addItem(.separator())
        lookup.target = target
        lookup.action = #selector(Delegate.toggleDetails)
        lookup.image = NSImage(systemSymbolName: "network", accessibilityDescription: nil)
        menu.addItem(lookup)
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
        makeHeader()
        copyAction.target = self
        copyAction.isHidden = true
        copyAction.allowsKeyEquivalentWhenHidden = true
        menu.addItem(copyAction)
        showLookup(false)
        item.menu = menu
    }

    private func place(_ label: NSTextField, in view: NSView, x: CGFloat, y: CGFloat, width: CGFloat,
                       font: NSFont = .systemFont(ofSize: 12), color: NSColor = .secondaryLabelColor) {
        label.font = font
        label.textColor = color
        label.lineBreakMode = .byTruncatingTail
        label.frame = NSRect(x: x, y: y, width: width, height: ceil(font.ascender - font.descender) + 2)
        view.addSubview(label)
    }

    private func makeHeader() {
        place(symbol, in: header, x: 14, y: 22, width: 46, font: .systemFont(ofSize: 34), color: .labelColor)
        symbol.setAccessibilityElement(false)
        place(name, in: header, x: 64, y: 46, width: 248, font: .systemFont(ofSize: 16, weight: .semibold),
              color: .labelColor)
        place(ip, in: header, x: 64, y: 26, width: 220, font: .monospacedSystemFont(ofSize: 13, weight: .regular),
              color: .labelColor)
        ip.lineBreakMode = .byTruncatingMiddle
        place(provider, in: header, x: 64, y: 7, width: 248)
        copyButton.frame = NSRect(x: 286, y: 22, width: 28, height: 26)
        copyButton.isBordered = false
        copyButton.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: "Copy public IP")
        copyButton.toolTip = "Copy public IP (⌘C)"
        copyButton.target = self
        copyButton.action = #selector(copyIP)
        copyButton.isHidden = true
        header.addSubview(copyButton)
    }

    @objc private func copyIP() {
        guard code != nil else { return }
        let board = NSPasteboard.general
        board.clearContents()
        board.setString(ip.stringValue, forType: .string)
        menu.cancelTracking()
    }

    private func makeSummary() -> NSView {
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 328, height: 112))
        place(dot, in: view, x: 17, y: 88, width: 14)
        dot.setAccessibilityElement(false)
        place(status, in: view, x: 33, y: 87, width: 166, font: .systemFont(ofSize: 13, weight: .medium),
              color: .labelColor)
        place(checkedAt, in: view, x: 199, y: 87, width: 113)
        checkedAt.alignment = .right
        place(transport, in: view, x: 16, y: 66, width: 190)
        place(server, in: view, x: 206, y: 66, width: 106)
        server.alignment = .right
        place(local, in: view, x: 16, y: 46, width: 296)
        place(age, in: view, x: 16, y: 26, width: 296)
        place(indicators, in: view, x: 16, y: 6, width: 296)
        return view
    }

    func showLookup(_ enabled: Bool) {
        lookup.title = enabled ? "IPQuery Details" : "IPQuery Details…"
        lookup.state = enabled ? .on : .off
        if let code {
            setName(countryName(code))
            provider.stringValue = "Public IP · Cloudflare"
            provider.toolTip = nil
        }
        lookupPending = enabled
        indicators.stringValue = enabled ? "Checking IPQuery…" : "VPN & risk · IPQuery off"
        indicators.toolTip = nil
    }

    func showDetails(_ details: IPDetails?) {
        guard let code else { return }
        lookupPending = false
        if let city = details?.city { setName(countryName(code) + " · " + city) }
        if let text = details?.provider, !text.isEmpty {
            provider.stringValue = text
            provider.toolTip = text
        }
        indicators.stringValue = details == nil ? "IPQuery unavailable or IP differs" : "VPN & risk unavailable"
        if let text = details?.indicators, !text.isEmpty { indicators.stringValue = text }
        indicators.toolTip = "IPQuery estimates for this address. VPN and proxy flags can be wrong."
    }

    func updateAge(_ text: String) {
        age.stringValue = "Last IP change · " + text
    }

    func checking(_ detail: String) {
        pending(detail, short: "…", message: "Checking network…")
    }

    func unavailable(retry: Bool) {
        pending(retry ? "Retry in 5 min" : "Retry in 15 sec", short: "?", message: "Check failed")
    }

    private func pending(_ detail: String, short: String, message: String) {
        if let code {
            dot.textColor = .systemOrange
            status.stringValue = message
            checkedAt.stringValue = detail
            if lookupPending { showDetails(nil) }
            provider.stringValue = "Last result · " + lastTime
            provider.toolTip = nil
            display(code + " " + short, detail: message + " · " + detail)
        } else {
            symbol.stringValue = "🌐"
            setName(message)
            provider.stringValue = detail
            display(short, detail: detail)
        }
    }

    func checked(_ trace: Trace, at time: String, connection: Connection?, age: String) {
        code = trace.code
        lastTime = time
        symbol.stringValue = flag(trace.code)
        // Long IPv6 addresses use the full row below the flag.
        let long = trace.address.text.count > 27
        symbol.font = .systemFont(ofSize: long ? 20 : 34)
        symbol.frame.origin.y = long ? 30 : 22
        ip.font = .monospacedSystemFont(ofSize: long ? 10 : 13, weight: .regular)
        ip.frame.origin.x = long ? 16 : 64
        ip.frame.size.width = long ? 270 : 220
        provider.frame.origin.x = long ? 16 : 64
        name.frame.origin.x = long ? 46 : 64
        ip.stringValue = trace.address.text
        ip.toolTip = trace.address.text
        copyButton.isHidden = false
        showLookup(lookup.state == .on)
        summary.isHidden = false
        dot.textColor = .systemGreen
        status.stringValue = "Connected" + (connection?.milliseconds.map { " · \($0) ms" } ?? "")
        status.toolTip = "Cloudflare request to first response byte"
        checkedAt.stringValue = "Checked " + time
        transport.stringValue = trace.transport
        server.stringValue = "Cloudflare" + (trace.server.map { " " + $0 } ?? "")
        local.stringValue = "Private IP · " + (connection?.privateIP ?? "Unavailable")
        local.toolTip = connection?.privateIP
        updateAge(age)
        display(trace.code, detail: status.stringValue + " · " + checkedAt.stringValue)
    }

    private func setName(_ title: String) {
        name.stringValue = title
        name.toolTip = title
    }

    private func display(_ short: String, detail: String) {
        item.button?.title = symbol.stringValue + " " + short
        let text = name.stringValue + " · " + detail
        item.button?.toolTip = text
        item.button?.setAccessibilityLabel("IP Spec, " + text)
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
