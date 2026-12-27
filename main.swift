import AppKit
import ServiceManagement

let thingsID = "com.culturedcode.ThingsMac"

// "Done" means completed today, whether the to-do is still in Today or already in the Logbook.
// Canceled to-dos are ignored. The list IDs work in every language Things is available in.
let script = """
set m to current date
set time of m to 0
set doneIDs to {}
set openCount to 0
with timeout of 30 seconds
tell application id "\(thingsID)"
  set t to a reference to to dos of list id "TMTodayListSource"
  set ids to id of t
  set sts to status of t
  set cds to completion date of t
  repeat with i from 1 to count of ids
    if item i of sts is open then
      set openCount to openCount + 1
    else if item i of sts is completed then
      if item i of cds ≥ m then set end of doneIDs to item i of ids
    end if
  end repeat
  set logged to id of (to dos of list id "TMLogbookListSource" whose completion date ≥ m and status is completed)
end tell
end timeout
repeat with x in logged
  if doneIDs does not contain (contents of x) then set end of doneIDs to contents of x
end repeat
return ((count of doneIDs) as text) & " " & (openCount as text)
"""

enum FetchResult {
    case counts(done: Int, open: Int)
    case failed(String)
}

func fetchCounts() -> FetchResult {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
    p.arguments = ["-e", script]
    let out = Pipe(), err = Pipe()
    p.standardOutput = out
    p.standardError = err
    do { try p.run() } catch { return .failed(error.localizedDescription) }
    let data = out.fileHandleForReading.readDataToEndOfFile()
    let errData = err.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    let parts = String(decoding: data, as: UTF8.self).split(whereSeparator: \.isWhitespace).compactMap { Int($0) }
    guard p.terminationStatus == 0, parts.count == 2 else {
        return .failed(String(decoding: errData, as: UTF8.self))
    }
    return .counts(done: parts[0], open: parts[1])
}

func ringImage(progress: CGFloat, complete: Bool) -> NSImage {
    let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius: CGFloat = 6
        if complete {
            NSColor.black.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            let check = NSBezierPath()
            check.move(to: NSPoint(x: 4.8, y: 7.9))
            check.line(to: NSPoint(x: 7.1, y: 5.6))
            check.line(to: NSPoint(x: 11.2, y: 10.3))
            check.lineWidth = 1.7
            check.lineCapStyle = .round
            check.lineJoinStyle = .round
            NSGraphicsContext.current?.compositingOperation = .destinationOut
            NSColor.black.setStroke()
            check.stroke()
            return true
        }
        let track = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius,
                                                width: radius * 2, height: radius * 2))
        track.lineWidth = 2.5
        NSColor.black.withAlphaComponent(0.28).setStroke()
        track.stroke()
        if progress > 0 {
            let arc = NSBezierPath()
            arc.appendArc(withCenter: center, radius: radius, startAngle: 90,
                          endAngle: 90 - 360 * min(progress, 0.9999), clockwise: true)
            arc.lineWidth = 2.5
            arc.lineCapStyle = .round
            NSColor.black.setStroke()
            arc.stroke()
        }
        return true
    }
    image.isTemplate = true // adapts to light and dark menu bars
    return image
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let summary = NSMenuItem(title: "Loading…", action: nil, keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "")
    private var fetching = false
    private var shown: CGFloat = 0
    private var animation: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.imagePosition = .imageLeading
        item.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        item.button?.image = ringImage(progress: 0, complete: false)
        item.button?.title = " –"

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(summary)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Open Today in Things", action: #selector(openThings), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Refresh", action: #selector(refresh), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(NSMenuItem(title: "Quit Things Progress", action: #selector(quit), keyEquivalent: ""))
        for entry in menu.items where entry.action != nil { entry.target = self }
        item.menu = menu

        let timer = Timer(timeInterval: 15, repeats: true) { [weak self] _ in self?.refresh() }
        timer.tolerance = 3
        RunLoop.main.add(timer, forMode: .common)

        // Show and hide together with Things, and update right after you switch away from it.
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification,
                     NSWorkspace.didTerminateApplicationNotification,
                     NSWorkspace.didDeactivateApplicationNotification] {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                if app?.bundleIdentifier == thingsID { self?.refresh() }
            }
        }
        center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refresh()
        }
        refresh()
    }

    func menuWillOpen(_ menu: NSMenu) {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        refresh()
    }

    @objc private func refresh() {
        // Never launch Things; without it there is nothing to show.
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: thingsID).contains { !$0.isTerminated }
        if item.isVisible != running { item.isVisible = running }
        guard running, !fetching else { return }
        fetching = true
        DispatchQueue.global(qos: .utility).async {
            let result = fetchCounts()
            DispatchQueue.main.async {
                self.fetching = false
                self.show(result)
            }
        }
    }

    private func show(_ result: FetchResult) {
        switch result {
        case .failed(let message):
            item.button?.appearsDisabled = true
            summary.title = message.contains("-1743")
                ? "No access: System Settings › Privacy & Security › Automation"
                : "Things is not responding"
        case .counts(let done, let open):
            let total = done + open
            item.button?.appearsDisabled = false
            item.button?.title = " \(done)/\(total)"
            summary.title = total == 0
                ? "Nothing planned for today"
                : "\(done) of \(total) done (\(done * 100 / total)%)"
            animate(to: total == 0 ? 0 : CGFloat(done) / CGFloat(total))
        }
    }

    private func animate(to target: CGFloat) {
        animation?.invalidate()
        let start = shown
        guard abs(start - target) > 0.0001 else {
            item.button?.image = ringImage(progress: target, complete: target >= 1)
            return
        }
        let began = Date()
        let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            let t = min(1, CGFloat(Date().timeIntervalSince(began) / 0.8))
            self.shown = start + (target - start) * (1 - pow(1 - t, 3))
            if t >= 1 { self.shown = target; timer.invalidate() }
            self.item.button?.image = ringImage(progress: self.shown, complete: t >= 1 && target >= 1)
        }
        RunLoop.main.add(timer, forMode: .common)
        animation = timer
    }

    @objc private func openThings() {
        NSWorkspace.shared.open(URL(string: "things:///show?id=today")!)
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @objc private func quit() { NSApp.terminate(nil) }
}

// For troubleshooting: "ThingsProgress --print" writes the numbers to the terminal and exits.
if CommandLine.arguments.contains("--print") {
    print(fetchCounts())
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
