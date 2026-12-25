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
    // The menu bar normally supplies the backdrop for its transparent buttons.
    if view is NSStatusBarButton {
        context.cgContext.setBlendMode(.destinationOver)
        NSColor(white: 0.94, alpha: 1).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 8, yRadius: 8).fill()
    }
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
ui.item.button?.appearance = NSAppearance(named: .aqua)
ui.checking("Waiting for network")
precondition(ui.item.button?.title == "🌐 …")
ui.unavailable(retry: false)
precondition(ui.item.button?.title == "🌐 ?")
ui.showAlerts(enabled: true, denied: true)
precondition(ui.alerts.state == .off && ui.alerts.title.contains("Settings"))
ui.showLogin(.enabled)
ui.showAlerts(enabled: true, denied: false)
ui.checked("ES", at: "9:41 AM")
ui.menu.update()
precondition(ui.item.button?.title == "🇪🇸 ES")
precondition(ui.alerts.state == .on && ui.login.state == .on)
precondition(ui.menu.item(withTitle: "Refresh Now")?.keyEquivalent == "r")
precondition(ui.menu.item(withTitle: "Quit IP Spec")?.keyEquivalent == "q")
RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
capture(ui.item.button!, as: "bar")
ui.checked("PT", at: "9:42 AM")
capture(ui.item.button!, as: "bar-pt")
ui.checked("ES", at: "9:41 AM")

// The popup runs a nested tracking loop. Only capture our menu, never the desktop.
var capturedMenu = false
let timer = Timer(timeInterval: 0.6, repeats: false) { _ in
    MainActor.assumeIsolated {
        if let content = ui.menu.items.first?.view?.window?.contentView {
            capture(content, as: "menu")
            capturedMenu = true
        }
        ui.menu.cancelTracking()
    }
}
RunLoop.main.add(timer, forMode: .common)
ui.menu.popUp(positioning: nil, at: NSPoint(x: 120, y: 540), in: nil)
precondition(capturedMenu, "The menu window was unavailable during capture")
