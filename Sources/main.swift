import AppKit
import ServiceManagement

func country(_ data: Data) -> String? {
    let lines = String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline)
    guard let line = lines.first(where: { $0.hasPrefix("loc=") }) else { return nil }
    let code = String(line.dropFirst(4))
    return code.utf8.count == 2 && code.utf8.allSatisfy({ (65...90).contains($0) }) && !["XX","T1"].contains(code) ? code : nil
}
func flag(_ code: String) -> String {
    code.unicodeScalars.map { String(UnicodeScalar(127397 + $0.value)!) }.joined()
}

@MainActor final class Delegate: NSObject, NSApplicationDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let name = NSMenuItem(), time = NSMenuItem(), login = NSMenuItem()
    let defaults = UserDefaults.standard
    var request: Task<Void, Never>?
    var retry = false
    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.addItem(name)
        menu.addItem(time)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Refresh Now", action: #selector(refresh), keyEquivalent: "r").target = self
        login.action = #selector(toggle)
        login.target = self
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit IP Country", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        if !defaults.bool(forKey: "configured") {
            if SMAppService.mainApp.status == .notRegistered { try? SMAppService.mainApp.register() }
            defaults.set(true, forKey: "configured")
        }
        updateLogin()
        for event in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(wake), name: event, object: nil)
        }
        refresh()
    }
    func updateLogin() {
        let status = SMAppService.mainApp.status
        login.title = status == .requiresApproval ? "Approve in Login Items…" : "Launch at Login"
        login.state = status == .enabled ? .on : .off
        defaults.set(status == .enabled, forKey: "loginEnabled")
    }
    @objc func toggle() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try service.register()
            }
        } catch { NSAlert(error: error).runModal() }
        updateLogin()
    }
    var timer: Timer?
    func schedule(_ delay: Double) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(timeInterval: delay, target: self, selector: #selector(refresh), userInfo: nil, repeats: false)
    }
    @objc func wake() {
        request?.cancel()
        item.button?.title = "🌐 …"
        name.title = "Checking country…"
        time.title = "Waiting for network"
        retry = false
        schedule(2)
    }
    @objc func refresh() {
        request?.cancel()
        schedule(300)
        item.button?.title = "🌐 …"
        name.title = "Checking country…"
        time.title = "Via Cloudflare"
        updateLogin()
        request = Task {
            let config = URLSessionConfiguration.ephemeral
            config.urlCache = nil
            config.timeoutIntervalForResource = 12
            let session = URLSession(configuration: config)
            defer { session.finishTasksAndInvalidate() }
            var result: String?
            if let (data, response) = try? await session.data(from: URL(string: "https://www.cloudflare.com/cdn-cgi/trace")!),
               (response as? HTTPURLResponse)?.statusCode == 200 { result = country(data) }
            guard !Task.isCancelled else { return }
            defaults.set(result != nil, forKey: "checkSucceeded")
            if let code = result {
                retry = false
                item.button?.title = flag(code) + " " + code
                name.title = Locale.current.localizedString(forRegionCode: code) ?? code
                time.title = "Checked " + Date().formatted(date: .omitted, time: .standard) + " · Cloudflare"
            } else {
                item.button?.title = "🌐 ?"
                name.title = "Country unavailable"
                time.title = retry ? "Retrying in 5 minutes" : "Retrying in 15 seconds"
                if !retry { schedule(15) }
                retry = true
            }
            item.button?.toolTip = name.title + " · " + time.title
        }
    }
}
if CommandLine.arguments.contains("--test") {
    precondition(country(Data("ip=example\nloc=ES\ntls=test".utf8)) == "ES")
    precondition(flag("ES") == "🇪🇸")
    for bad in ["loc=XX", "loc=ABC", "error", "loc=12"] { precondition(country(Data(bad.utf8)) == nil) }
    print("Tests passed")
    exit(0)
}
let app = NSApplication.shared
let delegate = Delegate()
app.delegate = delegate
app.run()
