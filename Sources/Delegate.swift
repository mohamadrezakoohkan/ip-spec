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
        updateLogin()
        updateAlerts()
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

    private func updateAlerts(requestPermission: Bool = false) {
        ui.showAlerts(enabled: alertsEnabled, denied: denied)
        Task {
            let center = UNUserNotificationCenter.current()
            if requestPermission {
                do { _ = try await center.requestAuthorization(options: [.alert]) }
                catch { NSAlert(error: error).runModal() }
            }
            let settings = await center.notificationSettings()
            denied = settings.authorizationStatus == .denied
            ui.showAlerts(enabled: alertsEnabled && settings.authorizationStatus != .notDetermined,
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

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                             willPresent notification: UNNotification,
                                             withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .list])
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
        ui.checking("Via Cloudflare")
        schedule(300)
        request = Task {
            let config = URLSessionConfiguration.ephemeral
            config.urlCache = nil
            config.timeoutIntervalForResource = 12
            let session = URLSession(configuration: config)
            defer { session.finishTasksAndInvalidate() }
            var result: String?
            let url = URL(string: "https://www.cloudflare.com/cdn-cgi/trace")!
            if let (data, response) = try? await session.data(from: url),
               (response as? HTTPURLResponse)?.statusCode == 200 {
                result = country(data)
            }
            guard !Task.isCancelled else { return }
            defaults.set(result != nil, forKey: "checkSucceeded")
            if let change = tracker.record(result, alertsEnabled: alertsEnabled) {
                notify(change)
            }
            if let code = result {
                retry = false
                let time = Date().formatted(date: .omitted, time: .shortened)
                ui.checked(code, at: time)
            } else {
                ui.unavailable(retry: retry)
                if !retry { schedule(15) }
                retry = true
            }
        }
    }
}
