import AppKit
import Foundation
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let chatGPTBundleID = "com.openai.codex"
    private let chatGPTAppURL = URL(fileURLWithPath: "/Applications/ChatGPT.app")
    private lazy var chatGPTExecutableURL = chatGPTAppURL.appendingPathComponent("Contents/MacOS/ChatGPT")
    private var statusItem: NSStatusItem!
    private var statusMenuItem: NSMenuItem!
    private var loginItemMenuItem: NSMenuItem!
    private var vazirmatnMenuItem: NSMenuItem!
    private var controller: CDPPipeController?
    private var connectionMonitor: Timer?
    private var automaticRecoveryHistory: [Date] = []
    private var connectionCandidateSince: Date?
    private var manualConnectionPending = false
    private var active = false
    private var relaunchInProgress = false
    private let firstRunPromptKey = "BidiFixDidAskAboutLaunchAtLogin"
    private let vazirmatnEnabledKey = "BidiFixUseVazirmatn"

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults: [vazirmatnEnabledKey: true])
        DiagnosticLog.shared.write("BidiFix نسخهٔ \(localizedVersion) شروع شد؛ وزیرمتن: \(isVazirmatnEnabled ? "روشن" : "خاموش")")
        setupMenu()
        monitorChatGPTLaunches()
        startConnectionMonitor()
        offerLaunchAtLoginOnce()
        startSafely()
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        connectionMonitor?.invalidate()
        controller?.close()
    }

    private func setupMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "Bidi"
        statusItem.button?.toolTip = "BidiFix RTL"

        let menu = NSMenu()
        menu.userInterfaceLayoutDirection = .rightToLeft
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

        vazirmatnMenuItem = NSMenuItem(title: "استفاده از فونت وزیرمتن", action: #selector(toggleVazirmatn), keyEquivalent: "")
        vazirmatnMenuItem.target = self
        menu.addItem(vazirmatnMenuItem)
        updateVazirmatnMenu()

        loginItemMenuItem = NSMenuItem(title: "اجرای خودکار هنگام ورود", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        loginItemMenuItem.target = self
        menu.addItem(loginItemMenuItem)
        updateLoginItemMenu()

        menu.addItem(.separator())
        let privacy = NSMenuItem(title: "حریم خصوصی: بدون شبکه و بدون ذخیرهٔ متن", action: nil, keyEquivalent: "")
        privacy.isEnabled = false
        menu.addItem(privacy)

        let version = NSMenuItem(title: "نسخهٔ نصب‌شده: \(localizedVersion)", action: nil, keyEquivalent: "")
        version.isEnabled = false
        menu.addItem(version)

        let showLogs = NSMenuItem(title: "نمایش گزارش خطاها…", action: #selector(showDiagnosticLog), keyEquivalent: "")
        showLogs.target = self
        menu.addItem(showLogs)

        let clearLogs = NSMenuItem(title: "پاک‌کردن گزارش‌ها", action: #selector(clearDiagnosticLog), keyEquivalent: "")
        clearLogs.target = self
        menu.addItem(clearLogs)

        let quit = NSMenuItem(title: "خروج از BidiFix", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)
        statusItem.menu = menu
    }

    private func setStatus(_ status: String, isActive: Bool? = nil) {
        DispatchQueue.main.async {
            if let isActive { self.active = isActive }
            self.statusMenuItem.title = status
            self.statusItem.button?.title = self.active ? "Bidi ✓" : "Bidi"
        }
    }

    private func monitorChatGPTLaunches() {
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(workspaceDidLaunchApplication),
            name: NSWorkspace.didLaunchApplicationNotification,
            object: nil
        )
    }

    private var localizedVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "نامشخص"
        let digits = ["0": "۰", "1": "۱", "2": "۲", "3": "۳", "4": "۴", "5": "۵", "6": "۶", "7": "۷", "8": "۸", "9": "۹"]
        return version.reduce(into: "") { result, character in
            result += digits[String(character)] ?? String(character)
        }
    }

    private func startConnectionMonitor() {
        connectionMonitor?.invalidate()
        connectionMonitor = Timer.scheduledTimer(
            timeInterval: 1.5,
            target: self,
            selector: #selector(connectionMonitorTick),
            userInfo: nil,
            repeats: true
        )
        RunLoop.main.add(connectionMonitor!, forMode: .common)
        DiagnosticLog.shared.write("پایش دوره‌ای اتصال ChatGPT فعال شد")
    }

    @objc private func connectionMonitorTick() {
        guard controller == nil, !relaunchInProgress,
              (SMAppService.mainApp.status == .enabled || manualConnectionPending) else { return }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: chatGPTBundleID)
        guard !running.isEmpty else {
            connectionCandidateSince = nil
            return
        }
        guard let firstSeen = connectionCandidateSince else {
            connectionCandidateSince = Date()
            setStatus("در حال آماده‌شدن ChatGPT…", isActive: false)
            DiagnosticLog.shared.write("ChatGPT شناسایی شد؛ شش ثانیه برای آماده‌شدن سرویس‌های داخلی صبر می‌کنیم")
            return
        }
        guard Date().timeIntervalSince(firstSeen) >= 6 else { return }
        connectionCandidateSince = nil
        manualConnectionPending = false
        attemptAutomaticConnection(to: running, reason: "پردازش ChatGPT بدون Pipe شناسایی شد")
    }

    private func openChatGPTNormallyThenReconnect() {
        manualConnectionPending = true
        connectionCandidateSince = nil
        setStatus("در حال آماده‌سازی ChatGPT…", isActive: false)
        DiagnosticLog.shared.write("برای آماده‌سازی سرویس‌ها، ابتدا اجرای عادی ChatGPT درخواست شد")
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at: chatGPTAppURL, configuration: configuration) { _, error in
            if let error {
                DiagnosticLog.shared.write("اجرای عادی ChatGPT ناموفق بود: \(error.localizedDescription)")
                self.setStatus("اجرای ChatGPT ناموفق بود", isActive: false)
            }
        }
    }

    private func attemptAutomaticConnection(to applications: [NSRunningApplication], reason: String) {
        let cutoff = Date().addingTimeInterval(-300)
        automaticRecoveryHistory = automaticRecoveryHistory.filter { $0 >= cutoff }
        guard automaticRecoveryHistory.count < 3 else {
            DiagnosticLog.shared.write("بازیابی خودکار متوقف شد؛ سه تلاش در پنج دقیقه انجام شده است")
            setStatus("اتصال ناپایدار؛ راه‌اندازی دوباره را بزنید", isActive: false)
            return
        }
        automaticRecoveryHistory.append(Date())
        DiagnosticLog.shared.write("بازیابی خودکار: \(reason)")
        terminateThenLaunch(applications)
    }

    private func offerLaunchAtLoginOnce() {
        guard !UserDefaults.standard.bool(forKey: firstRunPromptKey) else { return }
        UserDefaults.standard.set(true, forKey: firstRunPromptKey)

        NSApplication.shared.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "BidiFix خودکار همراه ChatGPT فعال شود؟"
        alert.informativeText = "با اجازهٔ شما BidiFix هنگام ورود به macOS در پس‌زمینه آماده می‌ماند. ChatGPT خودکار باز نمی‌شود؛ فقط وقتی خودتان آن را باز کنید، اصلاح فارسی فعال خواهد شد."
        alert.addButton(withTitle: "فعال‌کردن")
        alert.addButton(withTitle: "بعداً")
        if alert.runModal() == .alertFirstButtonReturn {
            setLaunchAtLogin(enabled: true)
        }
    }

    private func updateLoginItemMenu() {
        guard loginItemMenuItem != nil else { return }
        switch SMAppService.mainApp.status {
        case .enabled:
            loginItemMenuItem.state = .on
            loginItemMenuItem.title = "اجرای خودکار هنگام ورود"
        case .requiresApproval:
            loginItemMenuItem.state = .mixed
            loginItemMenuItem.title = "تأیید اجرای خودکار در Settings…"
        default:
            loginItemMenuItem.state = .off
            loginItemMenuItem.title = "اجرای خودکار هنگام ورود"
        }
    }

    private var isVazirmatnEnabled: Bool {
        UserDefaults.standard.bool(forKey: vazirmatnEnabledKey)
    }

    private func updateVazirmatnMenu() {
        guard vazirmatnMenuItem != nil else { return }
        vazirmatnMenuItem.state = isVazirmatnEnabled ? .on : .off
        vazirmatnMenuItem.title = "استفاده از فونت وزیرمتن"
        vazirmatnMenuItem.toolTip = nil
    }

    private func loadVazirmatnData() -> Data? {
        guard let url = Bundle.main.url(forResource: "Vazirmatn-Regular", withExtension: "woff2") else {
            NSLog("BidiFix could not find bundled Vazirmatn font")
            DiagnosticLog.shared.write("خطا: فایل فونت وزیرمتن داخل بسته پیدا نشد")
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            DiagnosticLog.shared.write("فایل فونت خوانده شد؛ اندازه: \(data.count) بایت")
            return data
        } catch {
            DiagnosticLog.shared.write("خطا در خواندن فایل فونت: \(error.localizedDescription)")
            return nil
        }
    }

    private func setLaunchAtLogin(enabled: Bool) {
        do {
            if enabled {
                if SMAppService.mainApp.status == .notRegistered {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled || SMAppService.mainApp.status == .requiresApproval {
                try SMAppService.mainApp.unregister()
            }
            updateLoginItemMenu()
            if enabled && SMAppService.mainApp.status == .requiresApproval {
                showLoginApprovalAlert()
            }
        } catch {
            updateLoginItemMenu()
            showError("تنظیم اجرای خودکار ناموفق بود", error.localizedDescription)
        }
    }

    private func showLoginApprovalAlert() {
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "تأیید در تنظیمات macOS لازم است"
        alert.informativeText = "در بخش Login Items، اجرای BidiFix RTL را مجاز کنید."
        alert.addButton(withTitle: "بازکردن تنظیمات")
        alert.addButton(withTitle: "بعداً")
        if alert.runModal() == .alertFirstButtonReturn {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    private func startSafely() {
        guard FileManager.default.isExecutableFile(atPath: chatGPTExecutableURL.path) else {
            showError("ChatGPT پیدا نشد", "نسخهٔ جدید ChatGPT باید در /Applications/ChatGPT.app نصب شده باشد.")
            return
        }

        let running = NSRunningApplication.runningApplications(withBundleIdentifier: chatGPTBundleID)
        if running.isEmpty {
            DiagnosticLog.shared.write("ChatGPT هنوز اجرا نشده؛ BidiFix در حالت انتظار است")
            setStatus("منتظر اجرای ChatGPT…", isActive: false)
            return
        }

        if SMAppService.mainApp.status == .enabled {
            DiagnosticLog.shared.write("ChatGPT از قبل باز است؛ پس از پایدارشدن به Pipe منتقل می‌شود")
            connectionCandidateSince = Date()
            setStatus("در حال آماده‌شدن ChatGPT…", isActive: false)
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
        guard !relaunchInProgress else { return }
        relaunchInProgress = true
        setStatus("در حال بستن ChatGPT…")
        DiagnosticLog.shared.write("درخواست بستن \(applications.count) پردازش اصلی ChatGPT ارسال شد")
        applications.forEach { $0.terminate() }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var deadline = Date().addingTimeInterval(10)
            while Date() < deadline {
                if NSRunningApplication.runningApplications(withBundleIdentifier: self.chatGPTBundleID).isEmpty { break }
                Thread.sleep(forTimeInterval: 0.25)
            }
            var remaining = NSRunningApplication.runningApplications(withBundleIdentifier: self.chatGPTBundleID)
            if !remaining.isEmpty {
                DiagnosticLog.shared.write("خروج عادی ChatGPT کامل نشد؛ خروج اجباری امن درخواست شد")
                remaining.forEach { $0.forceTerminate() }
                deadline = Date().addingTimeInterval(5)
                while Date() < deadline {
                    if NSRunningApplication.runningApplications(withBundleIdentifier: self.chatGPTBundleID).isEmpty { break }
                    Thread.sleep(forTimeInterval: 0.25)
                }
                remaining = NSRunningApplication.runningApplications(withBundleIdentifier: self.chatGPTBundleID)
            }
            guard remaining.isEmpty else {
                DiagnosticLog.shared.write("خطا: پردازش قبلی ChatGPT بسته نشد؛ برای جلوگیری از اجرای بدون Pipe، راه‌اندازی لغو شد")
                DispatchQueue.main.async {
                    self.relaunchInProgress = false
                    self.setStatus("بستن ChatGPT ناموفق بود؛ دوباره تلاش کنید", isActive: false)
                }
                return
            }
            DiagnosticLog.shared.write("پردازش قبلی بسته شد؛ دو ثانیه برای آزادشدن سرویس‌های کمکی صبر می‌کنیم")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { self.launchWithPrivatePipe() }
        }
    }

    private func launchWithPrivatePipe() {
        controller?.close()
        let newController = CDPPipeController(
            vazirmatnEnabled: isVazirmatnEnabled,
            fontData: loadVazirmatnData()
        )
        newController.onActivation = { [weak self] in
            DiagnosticLog.shared.write("اسکریپت اصلاح جهت فعال شد")
            self?.setStatus("اصلاح امن فعال است", isActive: true)
        }
        newController.onActivationError = { [weak self] detail in
            self?.setStatus("رابط ChatGPT هنوز آماده نیست", isActive: false)
            DiagnosticLog.shared.write("خطای فعال‌سازی رابط: \(detail)")
            NSLog("BidiFix renderer activation error: \(detail)")
        }
        newController.onFontStatus = { [weak self] desired, active, detail in
            DiagnosticLog.shared.write("وضعیت فونت — درخواستی: \(desired)، فعال: \(active)، جزئیات: \(detail ?? "ندارد")")
            DispatchQueue.main.async {
                guard let self else { return }
                self.updateVazirmatnMenu()
                if desired && !active {
                    self.vazirmatnMenuItem.state = .mixed
                    let message = (detail ?? "خطای نامشخص").replacingOccurrences(of: "\n", with: " ")
                    self.vazirmatnMenuItem.title = "خطای فونت: \(String(message.prefix(72)))"
                    self.vazirmatnMenuItem.toolTip = detail
                    self.setStatus("RTL فعال است؛ خطا در فونت وزیرمتن", isActive: true)
                } else if active {
                    self.setStatus("RTL و فونت وزیرمتن فعال است", isActive: true)
                } else {
                    self.setStatus("RTL فعال است؛ فونت پیش‌فرض", isActive: true)
                }
            }
        }
        newController.onError = { [weak self] error in
            DiagnosticLog.shared.write("خطای ارتباط خصوصی: \(error.localizedDescription)")
            DispatchQueue.main.async {
                self?.controller = nil
                self?.manualConnectionPending = true
                self?.connectionCandidateSince = nil
                self?.setStatus("منتظر اجرای دوبارهٔ ChatGPT…", isActive: false)
            }
            NSLog("BidiFix pipe error: \(error.localizedDescription)")
        }
        controller = newController

        do {
            try newController.launch(executablePath: chatGPTExecutableURL.path)
            DiagnosticLog.shared.write("ChatGPT با Pipe خصوصی اجرا شد")
            relaunchInProgress = false
            setStatus("در انتظار رابط ChatGPT…")
        } catch {
            DiagnosticLog.shared.write("راه‌اندازی ChatGPT ناموفق بود: \(error.localizedDescription)")
            relaunchInProgress = false
            controller = nil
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
    @objc private func toggleVazirmatn() {
        let enabled = !isVazirmatnEnabled
        UserDefaults.standard.set(enabled, forKey: vazirmatnEnabledKey)
        updateVazirmatnMenu()
        controller?.setVazirmatnEnabled(enabled)
    }
    @objc private func toggleLaunchAtLogin() {
        if SMAppService.mainApp.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        setLaunchAtLogin(enabled: SMAppService.mainApp.status != .enabled)
    }
    @objc private func workspaceDidLaunchApplication(_ notification: Notification) {
        guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              application.bundleIdentifier == chatGPTBundleID,
              controller == nil,
              !relaunchInProgress else { return }

        manualConnectionPending = true
        connectionCandidateSince = nil
        DiagnosticLog.shared.write("رویداد اجرای ChatGPT دریافت شد؛ اتصال پس از پایدارشدن انجام می‌شود")
        setStatus("در حال آماده‌شدن ChatGPT…", isActive: false)
    }
    @objc private func restartChatGPT() {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: chatGPTBundleID)
        running.isEmpty ? openChatGPTNormallyThenReconnect() : terminateThenLaunch(running)
    }
    @objc private func showDiagnosticLog() {
        DiagnosticLog.shared.ensureFileExists()
        NSWorkspace.shared.open(DiagnosticLog.shared.fileURL)
    }
    @objc private func clearDiagnosticLog() {
        DiagnosticLog.shared.clear()
        setStatus("گزارش‌ها پاک شدند", isActive: active)
    }
    @objc private func quitApp() { NSApplication.shared.terminate(nil) }
}
