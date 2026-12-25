import AppKit
import ServiceManagement

@MainActor
final class CountryMenu {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let alerts = NSMenuItem()
    let login = NSMenuItem()
    let lookup = NSMenuItem()
    let update = NSMenuItem()

    private let copyAction = NSMenuItem(title: "Copy Public IP", action: #selector(copyIP), keyEquivalent: "c")
    private let header = NSMenuItem()
    private let summary = NSMenuItem()
    private static let inset: CGFloat = 18
    private static let minimumWidth: CGFloat = 354
    private var sectionWidths: [NSLayoutConstraint] = []
    private let summarySeparator = NSMenuItem.separator()
    private let flagLabel = label(.systemFont(ofSize: 22))
    private let name = label(.systemFont(ofSize: 15, weight: .semibold))
    private let ip = label(.monospacedSystemFont(ofSize: 13, weight: .medium))
    private let provider = label(color: .secondaryLabelColor)
    private let statusIcon = NSImageView()
    private let status = label(.systemFont(ofSize: 12, weight: .medium))
    private let server = label()
    private let transport = label()
    private let local = label(.monospacedSystemFont(ofSize: 12, weight: .regular))
    private let age = label()
    private let checkedAt = label()
    private let indicators = label()
    private lazy var riskRow = row("VPN & risk", indicators)
    private var code: String?
    private var lastTime = ""
    private var lookupPending = false

    init(target: Delegate) {
        flagLabel.setAccessibilityElement(false)
        statusIcon.setAccessibilityElement(false)
        statusIcon.symbolConfiguration = .init(pointSize: 12, weight: .medium)
        name.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let identity = NSStackView(views: [flagLabel, name, statusIcon, status])
        identity.distribution = .fill
        identity.setCustomSpacing(4, after: statusIcon)
        name.setContentHuggingPriority(.defaultLow, for: .horizontal)
        ip.lineBreakMode = .byTruncatingMiddle
        ip.setAccessibilityLabel("Public IP")
        provider.lineBreakMode = .byTruncatingMiddle
        provider.isHidden = true

        header.view = section([identity, ip, provider], spacing: 3)
        menu.addItem(header)
        menu.addItem(summarySeparator)
        summary.view = section([
            row("Cloudflare", server), row("Protocols", transport), row("Private IP", local),
            row("Last IP change", age), row("Last checked", checkedAt), riskRow
        ], spacing: 6)
        menu.addItem(summary)
        summary.isHidden = true
        summarySeparator.isHidden = true

        menu.addItem(.separator())
        copyAction.target = self
        copyAction.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)
        copyAction.isHidden = true
        menu.addItem(copyAction)
        let refresh = menu.addItem(withTitle: "Refresh Now", action: #selector(Delegate.refresh), keyEquivalent: "r")
        refresh.target = target
        refresh.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: nil)
        menu.addItem(.separator())
        lookup.target = target
        lookup.action = #selector(Delegate.toggleDetails)
        menu.addItem(lookup)
        alerts.target = target
        alerts.action = #selector(Delegate.toggleAlerts)
        menu.addItem(alerts)
        login.target = target
        login.action = #selector(Delegate.toggleLogin)
        menu.addItem(login)
        menu.addItem(.separator())
        update.target = target
        menu.addItem(update)
        showUpdate(target.updates)
        menu.addItem(withTitle: "Quit IP Spec", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        showLookup(false)
        item.menu = menu
    }

    private static func label(_ font: NSFont = .systemFont(ofSize: 12), color: NSColor = .labelColor) -> NSTextField {
        let field = NSTextField(labelWithString: "")
        field.font = font
        field.textColor = color
        field.lineBreakMode = .byTruncatingTail
        return field
    }

    private func row(_ title: String, _ value: NSTextField) -> NSStackView {
        let key = Self.label(color: .secondaryLabelColor)
        key.stringValue = title
        key.setContentCompressionResistancePriority(.required, for: .horizontal)
        value.alignment = .right
        value.setContentHuggingPriority(.defaultLow, for: .horizontal)
        value.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let stack = NSStackView(views: [key, value])
        stack.distribution = .fill
        return stack
    }

    private func section(_ views: [NSView], spacing: CGFloat) -> NSStackView {
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = spacing
        stack.edgeInsets = NSEdgeInsets(top: 8, left: Self.inset, bottom: 8, right: Self.inset)
        let width = stack.widthAnchor.constraint(equalToConstant: Self.minimumWidth)
        width.isActive = true
        sectionWidths.append(width)
        for view in views {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -2 * Self.inset).isActive = true
        }
        stack.setFrameSize(stack.fittingSize)
        return stack
    }

    @objc private func copyIP() {
        guard code != nil else { return }
        let board = NSPasteboard.general
        board.clearContents()
        board.setString(ip.stringValue, forType: .string)
    }

    func showLookup(_ enabled: Bool) {
        lookup.title = enabled ? "IPQuery Details" : "IPQuery Details…"
        lookup.state = enabled ? .on : .off
        if let code { setName(countryName(code)) }
        provider.isHidden = true
        provider.stringValue = ""
        provider.toolTip = nil
        lookupPending = enabled
        riskRow.isHidden = !enabled
        indicators.stringValue = enabled ? "Checking…" : ""
        indicators.toolTip = nil
        resizeSections()
    }

    func showDetails(_ details: IPDetails?) {
        guard let code else { return }
        lookupPending = false
        if let city = details?.city { setName(countryName(code) + " · " + city) }
        if let text = details?.provider, !text.isEmpty {
            provider.stringValue = text
            provider.toolTip = text
            provider.isHidden = false
        }
        let text = details?.indicators ?? ""
        indicators.stringValue = text.isEmpty ? "Unavailable" : text
        indicators.toolTip = details == nil ? "IPQuery unavailable or IP differs" :
            "IPQuery estimates for this address. VPN and proxy flags can be wrong."
        resizeSections()
    }

    func updateAge(_ text: String) {
        age.stringValue = text
    }

    func checking(_ detail: String) {
        pending(detail, short: "…", icon: "clock", color: .secondaryLabelColor)
    }

    func unavailable(retry: Bool) {
        pending("Check failed", short: "?", icon: "exclamationmark.triangle.fill", color: .systemOrange,
                retry: retry ? "Retry in 5 min" : "Retry in 15 sec")
    }

    private func pending(_ message: String, short: String, icon: String, color: NSColor, retry: String? = nil) {
        showStatus(message, icon: icon, color: color)
        let detail = [message, retry].compactMap { $0 }.joined(separator: " · ")
        if let code {
            checkedAt.stringValue = [lastTime, retry].compactMap { $0 }.joined(separator: " · ")
            if lookupPending { showDetails(nil) }
            display(code + " " + short, detail: detail)
        } else {
            flagLabel.stringValue = "🌐"
            setName("IP Spec")
            ip.isHidden = true
            provider.stringValue = retry ?? ""
            provider.isHidden = retry == nil
            display(short, detail: detail)
        }
        resizeSections()
    }

    func checked(_ trace: Trace, at time: String, connection: Connection?, age: String) {
        code = trace.code
        lastTime = time
        flagLabel.stringValue = flag(trace.code)
        ip.isHidden = false
        ip.stringValue = trace.address.text
        ip.toolTip = trace.address.text
        copyAction.isHidden = false
        summary.isHidden = false
        summarySeparator.isHidden = false
        showStatus("Connected", icon: "checkmark.circle.fill", color: .systemGreen)
        checkedAt.stringValue = time
        transport.stringValue = trace.transport
        let latency = connection?.milliseconds.map { "\($0) ms" }
        let values = [trace.server, latency].compactMap { $0 }
        server.stringValue = values.isEmpty ? "Unavailable" : values.joined(separator: " · ")
        server.toolTip = "Server and time from request to first response byte"
        local.font = connection?.privateIP == nil ? .systemFont(ofSize: 12) :
            .monospacedSystemFont(ofSize: 12, weight: .regular)
        local.stringValue = connection?.privateIP ?? "Unavailable"
        local.toolTip = connection?.privateIP
        updateAge(age)
        showLookup(lookup.state == .on)
        let detail = ["Connected", latency, "Checked " + time].compactMap { $0 }.joined(separator: " · ")
        display(trace.code, detail: detail)
    }

    private func resizeSections() {
        // Keep both sections aligned when a long IPv6 address needs extra room.
        var contentWidth = ip.intrinsicContentSize.width
        if let stack = summary.view as? NSStackView {
            for case let row as NSStackView in stack.arrangedSubviews where !row.isHidden {
                let widths = row.arrangedSubviews.map { $0.intrinsicContentSize.width }
                contentWidth = max(contentWidth, widths.reduce(0, +) + row.spacing)
            }
        }
        let width = max(Self.minimumWidth, ceil(contentWidth + 2 * Self.inset))
        for constraint in sectionWidths { constraint.constant = width }
        for view in [header.view, summary.view].compactMap({ $0 }) {
            view.setFrameSize(view.fittingSize)
        }
    }

    private func showStatus(_ text: String, icon: String, color: NSColor) {
        status.stringValue = text
        statusIcon.image = NSImage(systemSymbolName: icon, accessibilityDescription: nil)
        statusIcon.contentTintColor = color
    }

    private func setName(_ title: String) {
        name.stringValue = title
        name.toolTip = title
    }

    private func display(_ short: String, detail: String) {
        item.button?.title = flagLabel.stringValue + " " + short
        let text = name.stringValue + " · " + detail
        item.button?.toolTip = text
        item.button?.setAccessibilityLabel("IP Spec, " + text)
    }

    func showUpdate(_ check: UpdateCheck) {
        update.action = check.isChecking ? nil : #selector(Delegate.checkForUpdates)
        update.toolTip = "Check GitHub for a newer version of IP Spec"
        if check.isChecking {
            update.title = "Checking for Updates…"
            return
        }
        switch check.result {
        case .available(let release):
            update.title = "Update to \(release.version)…"
            update.toolTip = "View the update on GitHub"
        case .current:
            update.title = "Up to Date · \(check.installed)"
            update.toolTip = "Check GitHub again"
        case .failed:
            update.title = "Retry Update Check…"
        case nil:
            update.title = "Check for Updates…"
        }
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
