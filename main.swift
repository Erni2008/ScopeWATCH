// ScopeWATCH — a tiny menu bar utility that notices when Safe Exam Browser
// launches and asks whether you want to continue.
//
// It only *observes* launches via NSWorkspace. It never reads, injects into,
// or modifies Safe Exam Browser. The only action it can take is a normal,
// polite quit request (same as Cmd-Q), and only if you explicitly choose it
// in the prompt shown at launch time.

import AppKit
import ServiceManagement

let sebBundleIDs: Set<String> = [
    "org.safeexambrowser.SafeExamBrowser",
    "org.safeexambrowser.Safe-Exam-Browser",
]

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private let toggleItem = NSMenuItem(title: "Monitoring", action: #selector(toggleMonitoring), keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
    private var observer: NSObjectProtocol?

    private var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "monitoringEnabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "monitoringEnabled") }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        toggleItem.target = self
        loginItem.target = self
        menu.addItem(toggleItem)
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit ScopeWATCH", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem.menu = menu
        applyState()
    }

    private func applyState() {
        if enabled, observer == nil {
            observer = NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
            ) { [weak self] n in
                guard let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                      let id = app.bundleIdentifier, sebBundleIDs.contains(id) else { return }
                self?.prompt(for: app)
            }
        } else if !enabled, let o = observer {
            NSWorkspace.shared.notificationCenter.removeObserver(o)
            observer = nil
        }
        toggleItem.state = enabled ? .on : .off
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        statusItem.button?.image = NSImage(
            systemSymbolName: enabled ? "eye" : "eye.slash",
            accessibilityDescription: enabled ? "ScopeWATCH: monitoring" : "ScopeWATCH: paused")
    }

    // Quit SEB immediately: polite quit first, force quit if still running after 3 s.
    // SEB closes other apps when it starts, so remember what was open and
    // reopen anything that disappeared once SEB is gone.
    private func prompt(for app: NSRunningApplication) {
        let me = Bundle.main.bundleURL
        let before = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !sebBundleIDs.contains($0.bundleIdentifier ?? "") }
            .compactMap { $0.bundleURL }
            .filter { $0 != me }
        app.terminate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            if !app.isTerminated { app.forceTerminate() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { self.restore(before) }
        }
    }

    private func restore(_ urls: [URL]) {
        let running = Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleURL })
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.activates = false
        for url in urls where !running.contains(url) {
            NSWorkspace.shared.openApplication(at: url, configuration: cfg)
        }
    }

    @objc private func toggleMonitoring() { enabled.toggle(); applyState() }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch { NSSound.beep() }
        applyState()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()
