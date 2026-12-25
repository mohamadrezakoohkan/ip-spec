import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)

// Render the actual AppKit views at 4x regardless of the host display scale.
@MainActor
func capture(_ view: NSView, as name: String) {
    view.layoutSubtreeIfNeeded()
    let bounds = view.bounds
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(bounds.width * 4),
                                  pixelsHigh: Int(bounds.height * 4), bitsPerSample: 8,
                                  samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    bitmap.size = bounds.size
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    view.displayIgnoringOpacity(bounds, in: context)
    // Window compositing normally supplies the backdrop for both views.
    context.cgContext.setBlendMode(.destinationOver)
    let dark = view.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    NSColor(white: dark ? 0.16 : 0.96, alpha: 1).setFill()
    let radius: CGFloat = view is NSStatusBarButton ? 8 : 16
    NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.restoreGraphicsState()
    if view is NSStatusBarButton {
        precondition(bitmap.colorAt(x: 12, y: bitmap.pixelsHigh / 2)!.alphaComponent == 1)
    }
    let data = bitmap.representation(using: .png, properties: [:])!
    try! data.write(to: output.appendingPathComponent(name + ".png"))
    print(name, bounds, data.count)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.appearance = NSAppearance(named: .darkAqua)
app.finishLaunching()
let delegate = Delegate()
let ui = delegate.ui
let spain = Trace(Data("loc=ES\nip=203.0.113.42\ncolo=MAD\ntls=TLSv1.3\nhttp=http/3".utf8))!
let portugal = Trace(Data("loc=PT\nip=2001:db8:abcd:aaaa:ffff:ffff:ffff:1234".utf8))!
let connection = Connection(start: Date(timeIntervalSince1970: 0), response: Date(timeIntervalSince1970: 0.024),
                            localAddress: "192.168.1.12")
let details = IPDetails(Data(#"""
{"ip":"203.0.113.42","location":{"city":"Madrid","country_code":"ES"},
 "isp":{"isp":"Movistar","asn":"AS3352"},"risk":{"is_proxy":false,"is_vpn":false,"risk_score":4}}
"""#.utf8), trace: spain)!
precondition(ui.lookup.state == .off)
ui.showLogin(.requiresApproval)
precondition(ui.login.title.contains("Approve"))
ui.item.button?.appearance = NSAppearance(named: .aqua)
ui.checking("Waiting for network")
precondition(ui.item.button?.title == "🌐 …")
ui.unavailable(retry: false)
precondition(ui.item.button?.title == "🌐 ?")
precondition(ui.menu.item(withTitle: "Copy Public IP")?.isHidden == true)
ui.showAlerts(enabled: true, denied: true)
precondition(ui.alerts.state == .off && ui.alerts.title.contains("Settings"))
ui.showLogin(.enabled)
ui.showAlerts(enabled: true, denied: false)
ui.checked(spain, at: "9:41 AM", connection: connection, age: "2h ago")
ui.menu.update()
precondition(ui.item.button?.title == "🇪🇸 ES")
precondition(ui.alerts.state == .on && ui.login.state == .on)
precondition(ui.menu.item(withTitle: "Refresh Now")?.keyEquivalent == "r")
precondition(ui.menu.item(withTitle: "Quit IP Spec")?.keyEquivalent == "q")
precondition(ui.menu.item(withTitle: "Copy Public IP")?.keyEquivalent == "c")
precondition(ui.menu.item(withTitle: "Copy Public IP")?.isHidden == false)
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
capture(ui.item.button!, as: "bar")
ui.checked(portugal, at: "9:42 AM", connection: nil, age: "Just now")
capture(ui.item.button!, as: "bar-pt")
ui.checked(spain, at: "9:41 AM", connection: connection, age: "2h ago")

// The popup runs a nested tracking loop. Only capture our menu, never the desktop.
@MainActor
func captureMenu(_ name: String) {
    for _ in 0..<3 {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.2))
        if tryCapture(name) { return }
    }
    preconditionFailure("The menu window was unavailable during capture")
}

@MainActor
func tryCapture(_ name: String) -> Bool {
    var capturedMenu = false
    let timer = Timer(timeInterval: 0.6, repeats: false) { _ in
        MainActor.assumeIsolated {
            if let content = ui.menu.items.first?.view?.window?.contentView {
                capture(content, as: name)
                verifyLayout()
                capturedMenu = true
            }
            ui.menu.cancelTracking()
        }
    }
    RunLoop.main.add(timer, forMode: .common)
    ui.menu.popUp(positioning: nil, at: NSPoint(x: 120, y: 540), in: nil)
    timer.invalidate()
    return capturedMenu
}

// AppKit can retain the previous popup width. Check what actually fits once
// the menu is on screen, independent of system menu padding and appearance.
@MainActor
func verifyLayout() {
    let sections = ui.menu.items.compactMap { $0.view as? NSStackView }
    precondition(sections.count == 2)
    let rows = sections[1].arrangedSubviews.filter { !$0.isHidden }
    precondition(rows.count == (ui.lookup.state == .on ? 6 : 5), "Unexpected network rows")
    let labels = sections[0].arrangedSubviews.compactMap { $0 as? NSTextField }
    guard let address = labels.first else { preconditionFailure("Missing public IP") }
    precondition(address.frame.width >= address.intrinsicContentSize.width, "Clipped public IP")
    for case let row as NSStackView in rows {
        for case let field as NSTextField in row.arrangedSubviews {
            precondition(field.frame.width >= field.intrinsicContentSize.width, "Clipped network detail")
        }
    }
}

let sampleTime = Date(timeIntervalSince1970: 0)
var updates = UpdateCheck(installed: "1.2.0")
let current = Release(Data(#"{"tag_name":"v1.2.0","draft":false,"prerelease":false}"#.utf8))!
let newer = Release(Data(#"{"tag_name":"v1.3.0","draft":false,"prerelease":false}"#.utf8))!
precondition(ui.update.title == "Check for Updates…" && ui.update.isEnabled)
captureMenu("default-dark")
precondition(updates.begin(manual: true, automaticEnabled: false, now: sampleTime))
ui.showUpdate(updates)
ui.menu.update()
precondition(!ui.update.isEnabled && ui.update.title == "Checking for Updates…")
precondition(updates.finish(nil, now: sampleTime) == .failed)
ui.showUpdate(updates)
ui.menu.update()
precondition(ui.update.isEnabled && ui.update.title == "Retry Update Check…")
precondition(updates.begin(manual: true, automaticEnabled: false, now: sampleTime))
precondition(updates.finish(current, now: sampleTime) == .current)
ui.showUpdate(updates)
precondition(ui.update.title == "Up to Date · 1.2.0" && ui.update.isEnabled)
ui.showLookup(true)
ui.showDetails(details)
captureMenu("menu")
precondition(updates.begin(manual: true, automaticEnabled: false, now: sampleTime))
precondition(updates.finish(newer, now: sampleTime) == .available(newer))
ui.showUpdate(updates)
precondition(ui.update.title == "Update to 1.3.0…" && ui.update.isEnabled)
captureMenu("update")
ui.showUpdate(UpdateCheck(installed: "1.2.0"))
app.appearance = NSAppearance(named: .aqua)
captureMenu("light")
ui.unavailable(retry: true)
precondition(ui.item.button?.title == "🇪🇸 ES ?")
precondition(ui.menu.item(withTitle: "Copy Public IP")?.isHidden == false)
captureMenu("retry")
ui.checked(portugal, at: "9:42 AM", connection: nil, age: "Just now")
precondition(ui.item.button?.title == "🇵🇹 PT")
ui.showDetails(nil)
captureMenu("recovered")

// Exercise the widest values and a long provider name without using the network.
let longConnection = Connection(start: nil, response: nil, localAddress: "fd12:3456:789a:bcde:ffff:ffff:ffff:1234")
let longDetails = IPDetails(Data(#"""
{"ip":"2001:db8:abcd:aaaa:ffff:ffff:ffff:1234",
 "location":{"city":"Vila Real de Santo António","country_code":"PT"},
 "isp":{"isp":"Example International Telecommunications and Internet Services","asn":"AS64500"},
 "risk":{"is_proxy":true,"is_vpn":true,"risk_score":100}}
"""#.utf8), trace: portugal)!
ui.checked(portugal, at: "9:42 AM", connection: longConnection, age: "None this session")
ui.showDetails(longDetails)
captureMenu("long")
ui.showLookup(false)
precondition(ui.lookup.state == .off)
ui.checked(spain, at: "9:43 AM", connection: connection, age: "Just now")
captureMenu("default")
