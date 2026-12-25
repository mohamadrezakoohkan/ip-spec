import AppKit
import Network
import ServiceManagement
import UserNotifications

@MainActor
final class Delegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    lazy var ui = CountryMenu(target: self)
    private let defaults = UserDefaults.standard
    private let monitor = NWPathMonitor()
    private var receivedInitialPath = false
    private var tracker = CountryTracker()
    private var addresses = AddressTracker()
    private var detailsEnabled: Bool {
        get { defaults.bool(forKey: "ipQueryEnabled") }
        set { defaults.set(newValue, forKey: "ipQueryEnabled") }
    }
    private var request: Task<Void, Never>?
    private var timer: Timer?
    private var retry = false
    private var denied = false
    private var alertsEnabled: Bool {
        get { !defaults.bool(forKey: "muteCountryChanges") }
        set { defaults.set(!newValue, forKey: "muteCountryChanges") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        ui.menu.delegate = self
        ui.showLookup(detailsEnabled)
        UNUserNotificationCenter.current().delegate = self
        updateAlerts(requestPermission: alertsEnabled)
        if !defaults.bool(forKey: "configured") {
            if SMAppService.mainApp.status == .notRegistered { try? SMAppService.mainApp.register() }
            defaults.set(true, forKey: "configured")
        }
        updateLogin()
        for event in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
                      NSWorkspace.sessionDidBecomeActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(networkChanged),
                                                             name: event, object: nil)
        }
        monitor.pathUpdateHandler = { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                // The first path is delivered immediately, alongside the launch check.
                if self.receivedInitialPath { self.networkChanged() }
                self.receivedInitialPath = true
            }
        }
        monitor.start(queue: .main)
        refresh()
    }

    func menuWillOpen(_ menu: NSMenu) {
        ui.updateAge(addresses.elapsed(at: Date()))
        updateLogin()
        updateAlerts()
    }

    @objc func toggleDetails() {
        if !detailsEnabled {
            let alert = NSAlert()
            alert.messageText = "Enable IP & VPN details?"
            alert.informativeText = """
            IPQuery will see your public IP after each successful check. It estimates the network city, provider, VPN or proxy use and risk. These estimates can be wrong.
            """
            alert.addButton(withTitle: "Enable")
            alert.addButton(withTitle: "Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
        }
        detailsEnabled.toggle()
        ui.showLookup(detailsEnabled)
        refresh()
    }

    private func updateLogin() {
        let status = SMAppService.mainApp.status
        ui.showLogin(status)
        defaults.set(status == .enabled, forKey: "loginEnabled")
    }

    @objc func toggleLogin() {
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

    private nonisolated static func authorization() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    private func updateAlerts(requestPermission: Bool = false) {
        ui.showAlerts(enabled: alertsEnabled, denied: denied)
        Task {
            let center = UNUserNotificationCenter.current()
            if requestPermission {
                do { _ = try await center.requestAuthorization(options: [.alert]) }
                catch { NSAlert(error: error).runModal() }
            }
            let status = await Self.authorization()
            denied = status == .denied
            ui.showAlerts(enabled: alertsEnabled && status != .notDetermined,
                          denied: denied)
        }
    }

    @objc func toggleAlerts() {
        if denied {
            alertsEnabled = true
            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)
            return
        }
        alertsEnabled = ui.alerts.state != .on
        updateAlerts(requestPermission: alertsEnabled)
    }

    private func notify(_ change: CountryChange) {
        let content = UNMutableNotificationContent()
        content.title = "Public IP country changed"
        content.body = change.description
        let notification = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(notification) { _ in }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }

    private func schedule(_ delay: TimeInterval) {
        timer?.invalidate()
        let next = Timer(timeInterval: delay, target: self, selector: #selector(refresh), userInfo: nil, repeats: false)
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    @objc private func networkChanged() {
        request?.cancel()
        ui.checking("Waiting for network")
        retry = false
        schedule(2)
    }

    @objc func refresh() {
        request?.cancel()
        ui.checking("Checking connection…")
        schedule(300)
        request = Task {
            let config = URLSessionConfiguration.ephemeral
            config.urlCache = nil
            config.timeoutIntervalForResource = 12
            let session = URLSession(configuration: config)
            defer { session.finishTasksAndInvalidate() }
            let metrics = CheckMetrics()
            var result: Trace?
            let url = URL(string: "https://www.cloudflare.com/cdn-cgi/trace")!
            if let (data, response) = try? await session.data(from: url, delegate: metrics),
               (response as? HTTPURLResponse)?.statusCode == 200 {
                result = Trace(data)
            }
            guard !Task.isCancelled else { return }
            defaults.set(result != nil, forKey: "checkSucceeded")
            if let change = tracker.record(result?.code, alertsEnabled: alertsEnabled) {
                notify(change)
            }
            if let trace = result {
                retry = false
                let now = Date()
                addresses.record(trace.address, at: now)
                ui.checked(trace, at: now.formatted(date: .omitted, time: .shortened),
                           connection: metrics.connection, age: addresses.elapsed(at: now))
                guard detailsEnabled else { return }
                // Ask about the caller only. Never put an address in a URL.
                let endpoint = URL(string: "https://api.ipquery.io/?format=json")!
                var details: IPDetails?
                if let (body, response) = try? await session.data(from: endpoint, delegate: CheckMetrics()),
                   (response as? HTTPURLResponse)?.statusCode == 200 {
                    details = IPDetails(body, trace: trace)
                }
                guard !Task.isCancelled, detailsEnabled else { return }
                ui.showDetails(details)
            } else {
                ui.unavailable(retry: retry)
                if !retry { schedule(15) }
                retry = true
            }
        }
    }
}
