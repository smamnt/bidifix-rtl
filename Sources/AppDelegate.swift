import AppKit
import Foundation

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let chatGPTBundleID = "com.openai.codex"
    private let chatGPTAppURL = URL(fileURLWithPath: "/Applications/ChatGPT.app")
    private lazy var chatGPTExecutableURL = chatGPTAppURL.appendingPathComponent("Contents/MacOS/ChatGPT")
    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var controller: CDPPipeController?
    private var active = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenu()
        startSafely()
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller?.close()
    }

    private func setupMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "Bidi"
        statusItem.button?.toolTip = "BidiFix RTL"

        let menu = NSMenu()
        statusMenuItem = NSMenuItem(title: "آماده‌سازی…", action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)
        menu.addItem(.separator())

        let refresh = NSMenuItem(title: "اصلاح دوبارهٔ صفحه", action: #selector(refreshPage), keyEquivalent: "r")
        refresh.target = self
        menu.addItem(refresh)

        let restart = NSMenuItem(title: "راه‌اندازی دوبارهٔ امن", action: #selector(restartChatGPT), keyEquivalent: "")
        restart.target = self
        menu.addItem(restart)

        menu.addItem(.separator())
        let privacy = NSMenuItem(title: "حریم خصوصی: بدون شبکه و بدون ذخیرهٔ متن", action: nil, keyEquivalent: "")
        privacy.isEnabled = false
        menu.addItem(privacy)

        let quit = NSMenuItem(title: "خروج از BidiFix", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        statusItem.menu = menu
    }

    private func setStatus(_ status: String, isActive: Bool = false) {
        DispatchQueue.main.async {
            self.active = isActive || self.active
            self.statusMenuItem.title = status
            self.statusItem.button?.title = self.active ? "Bidi ✓" : "Bidi"
        }
    }

    private func startSafely() {
        guard FileManager.default.isExecutableFile(atPath: chatGPTExecutableURL.path) else {
            showError("ChatGPT پیدا نشد", "نسخهٔ جدید ChatGPT باید در /Applications/ChatGPT.app نصب شده باشد.")
            return
        }

        let running = NSRunningApplication.runningApplications(withBundleIdentifier: chatGPTBundleID)
        if running.isEmpty {
            launchWithPrivatePipe()
            return
        }

        NSApplication.shared.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "ChatGPT یک بار امن راه‌اندازی مجدد می‌شود"
        alert.informativeText = "BidiFix برای اصلاح ورودی و پاسخ‌ها از یک Pipe خصوصی استفاده می‌کند. هیچ درگاه شبکه‌ای باز نمی‌شود و متن گفتگو ذخیره یا ارسال نمی‌شود."
        alert.addButton(withTitle: "راه‌اندازی مجدد")
        alert.addButton(withTitle: "فعلاً نه")
        if alert.runModal() == .alertFirstButtonReturn {
            terminateThenLaunch(running)
        } else {
            setStatus("منتظر راه‌اندازی مجدد")
        }
    }

    private func terminateThenLaunch(_ applications: [NSRunningApplication]) {
        setStatus("در حال بستن ChatGPT…")
        applications.forEach { $0.terminate() }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let deadline = Date().addingTimeInterval(12)
            while Date() < deadline {
                if NSRunningApplication.runningApplications(withBundleIdentifier: self.chatGPTBundleID).isEmpty { break }
                Thread.sleep(forTimeInterval: 0.25)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { self.launchWithPrivatePipe() }
        }
    }

    private func launchWithPrivatePipe() {
        controller?.close()
        let newController = CDPPipeController()
        newController.onActivation = { [weak self] in self?.setStatus("اصلاح امن فعال است", isActive: true) }
        newController.onError = { [weak self] error in
            self?.setStatus("ارتباط خصوصی قطع شد")
            NSLog("BidiFix pipe error: \(error.localizedDescription)")
        }
        controller = newController

        do {
            try newController.launch(executablePath: chatGPTExecutableURL.path)
            setStatus("در انتظار رابط ChatGPT…")
        } catch {
            showError("اجرای امن ناموفق بود", error.localizedDescription)
        }
    }

    private func showError(_ title: String, _ message: String) {
        DispatchQueue.main.async {
            NSApplication.shared.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.alertStyle = .critical
            alert.messageText = title
            alert.informativeText = message
            alert.runModal()
        }
    }

    @objc private func refreshPage() { controller?.refresh() }
    @objc private func restartChatGPT() {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: chatGPTBundleID)
        running.isEmpty ? launchWithPrivatePipe() : terminateThenLaunch(running)
    }
    @objc private func quitApp() { NSApplication.shared.terminate(nil) }
}
