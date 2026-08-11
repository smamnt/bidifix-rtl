import Foundation

final class CDPPipeController {
    enum ControllerError: LocalizedError {
        case launchFailed(Int32)
        case invalidFileDescriptor
        case pipeClosed

        var errorDescription: String? {
            switch self {
            case .launchFailed(let code): return "اجرای ChatGPT با خطای \(code) ناموفق بود."
            case .invalidFileDescriptor: return "ایجاد ارتباط خصوصی با ChatGPT ناموفق بود."
            case .pipeClosed: return "ارتباط خصوصی با ChatGPT بسته شد."
            }
        }
    }

    var onActivation: (() -> Void)?
    var onActivationError: ((String) -> Void)?
    var onError: ((Error) -> Void)?
    var onFontStatus: ((_ desired: Bool, _ active: Bool, _ detail: String?) -> Void)?

    private let queue = DispatchQueue(label: "app.bidifix.cdp-pipe")
    private var readHandle: FileHandle?
    private var writeHandle: FileHandle?
    private var readBuffer = Data()
    private var nextCommandID = 1
    private var pending: [Int: ([String: Any]) -> Void] = [:]
    private var attachedTargets = Set<String>()
    private var sessionsByTargetID: [String: String] = [:]
    private var childPID: pid_t = 0
    private var vazirmatnEnabled: Bool
    private let fontBase64: String?
    private let fontChunkSize = 12_000
    private var fontTransferGeneration: [String: Int] = [:]
    private var fontStatuses: [String: (active: Bool, detail: String)] = [:]
    private var activationGeneration: [String: Int] = [:]
    private var sessionAttachedAt: [String: Date] = [:]
    private var readinessStableSince: [String: Date] = [:]
    private var readinessLastLogAt: [String: Date] = [:]
    private var directionStartedSessions = Set<String>()
    private var diagnosticPollCounts: [String: Int] = [:]
    private var initialRefreshSessions = Set<String>()
    private var injectedSessions = Set<String>()
    private var primarySessionID: String?
    private let startupGraceSeconds: TimeInterval
    private let readinessStableSeconds: TimeInterval

    init(
        vazirmatnEnabled: Bool = false,
        fontData: Data? = nil,
        startupGraceSeconds: TimeInterval = 12,
        readinessStableSeconds: TimeInterval = 1.5
    ) {
        self.vazirmatnEnabled = vazirmatnEnabled
        self.fontBase64 = fontData?.base64EncodedString()
        self.startupGraceSeconds = startupGraceSeconds
        self.readinessStableSeconds = readinessStableSeconds
    }

    func launch(executablePath: String) throws {
        var pid: pid_t = 0
        var writeFD: Int32 = -1
        var readFD: Int32 = -1
        let result = bidifix_spawn_chatgpt(executablePath, &pid, &writeFD, &readFD)
        guard result == 0 else { throw ControllerError.launchFailed(result) }
        guard writeFD >= 0, readFD >= 0 else { throw ControllerError.invalidFileDescriptor }

        childPID = pid
        writeHandle = FileHandle(fileDescriptor: writeFD, closeOnDealloc: true)
        readHandle = FileHandle(fileDescriptor: readFD, closeOnDealloc: true)
        startReading()

        queue.async { [weak self] in
            self?.sendLocked(method: "Target.setDiscoverTargets", params: ["discover": true])
            self?.discoverTargetsLocked()
        }
    }

    func refresh() {
        queue.async { [weak self] in
            self?.discoverTargetsLocked()
            self?.refreshAttachedTargetsLocked()
        }
    }

    func setVazirmatnEnabled(_ enabled: Bool) {
        queue.async { [weak self] in
            guard let self else { return }
            self.vazirmatnEnabled = enabled
            self.sessionsByTargetID.values.forEach { sessionID in
                self.configureFontLocked(sessionID: sessionID)
            }
        }
    }

    func close() {
        queue.sync {
            readHandle?.readabilityHandler = nil
            try? readHandle?.close()
            try? writeHandle?.close()
            readHandle = nil
            writeHandle = nil
            pending.removeAll()
            attachedTargets.removeAll()
            sessionsByTargetID.removeAll()
            fontTransferGeneration.removeAll()
            fontStatuses.removeAll()
            activationGeneration.removeAll()
            sessionAttachedAt.removeAll()
            readinessStableSince.removeAll()
            readinessLastLogAt.removeAll()
            directionStartedSessions.removeAll()
            diagnosticPollCounts.removeAll()
            initialRefreshSessions.removeAll()
            injectedSessions.removeAll()
            primarySessionID = nil
        }
    }

    private func startReading() {
        readHandle?.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else {
                self?.readHandle?.readabilityHandler = nil
                self?.onError?(ControllerError.pipeClosed)
                return
            }
            self?.queue.async { self?.consumeLocked(data) }
        }
    }

    private func consumeLocked(_ data: Data) {
        readBuffer.append(data)
        while let separator = readBuffer.firstIndex(of: 0) {
            let messageData = readBuffer.subdata(in: readBuffer.startIndex..<separator)
            readBuffer.removeSubrange(readBuffer.startIndex...separator)
            guard !messageData.isEmpty,
                  let object = try? JSONSerialization.jsonObject(with: messageData),
                  let message = object as? [String: Any] else { continue }
            handleLocked(message)
        }
    }

    private func handleLocked(_ message: [String: Any]) {
        if let id = message["id"] as? Int, let completion = pending.removeValue(forKey: id) {
            completion(message)
            return
        }

        guard let method = message["method"] as? String,
              let params = message["params"] as? [String: Any] else { return }

        switch method {
        case "Target.targetCreated":
            if let targetInfo = params["targetInfo"] as? [String: Any] {
                attachIfNeededLocked(targetInfo)
            }
        case "Target.targetInfoChanged":
            if let targetInfo = params["targetInfo"] as? [String: Any] {
                attachIfNeededLocked(targetInfo)
            }
        case "Target.targetDestroyed":
            if let targetID = params["targetId"] as? String {
                attachedTargets.remove(targetID)
                if let sessionID = sessionsByTargetID.removeValue(forKey: targetID) {
                    fontTransferGeneration.removeValue(forKey: sessionID)
                    fontStatuses.removeValue(forKey: sessionID)
                    activationGeneration.removeValue(forKey: sessionID)
                    sessionAttachedAt.removeValue(forKey: sessionID)
                    readinessStableSince.removeValue(forKey: sessionID)
                    readinessLastLogAt.removeValue(forKey: sessionID)
                    directionStartedSessions.remove(sessionID)
                    diagnosticPollCounts.removeValue(forKey: sessionID)
                    initialRefreshSessions.remove(sessionID)
                    injectedSessions.remove(sessionID)
                    if primarySessionID == sessionID {
                        primarySessionID = nil
                        sessionsByTargetID.values.forEach { scheduleActivationWhenReadyLocked(sessionID: $0) }
                    }
                }
            }
        case "Page.loadEventFired":
            if let sessionID = message["sessionId"] as? String,
               sessionsByTargetID.values.contains(sessionID) {
                sessionAttachedAt[sessionID] = Date()
                readinessStableSince.removeValue(forKey: sessionID)
                scheduleActivationWhenReadyLocked(sessionID: sessionID)
            }
        default:
            break
        }
    }

    private func discoverTargetsLocked() {
        sendLocked(method: "Target.getTargets", params: [:]) { [weak self] message in
            guard let self,
                  let result = message["result"] as? [String: Any],
                  let targets = result["targetInfos"] as? [[String: Any]] else { return }
            targets.forEach { self.attachIfNeededLocked($0) }
        }
    }

    private func attachIfNeededLocked(_ targetInfo: [String: Any]) {
        guard targetInfo["type"] as? String == "page",
              let targetID = targetInfo["targetId"] as? String,
              let url = targetInfo["url"] as? String,
              isTrustedChatGPTSurface(url),
              !attachedTargets.contains(targetID) else { return }

        attachedTargets.insert(targetID)
        sendLocked(method: "Target.attachToTarget", params: ["targetId": targetID, "flatten": true]) { [weak self] message in
            guard let self,
                  message["error"] == nil,
                  let result = message["result"] as? [String: Any],
                  let sessionID = result["sessionId"] as? String else {
                self?.attachedTargets.remove(targetID)
                return
            }
            self.sessionsByTargetID[targetID] = sessionID
            self.sessionAttachedAt[sessionID] = Date()
            self.sendLocked(method: "Page.enable", params: [:], sessionID: sessionID)
            self.scheduleActivationWhenReadyLocked(sessionID: sessionID)
        }
    }

    private func isTrustedChatGPTSurface(_ url: String) -> Bool {
        guard let components = URLComponents(string: url) else { return false }
        return components.scheme == "app" && (components.host == "-" || components.host == nil)
    }

    private func scheduleActivationWhenReadyLocked(sessionID: String) {
        guard primarySessionID == nil || primarySessionID == sessionID else { return }
        let generation = (activationGeneration[sessionID] ?? 0) + 1
        activationGeneration[sessionID] = generation
        activateWhenReadyLocked(sessionID: sessionID, generation: generation, attemptsRemaining: 280)
    }

    private func activateWhenReadyLocked(sessionID: String, generation: Int, attemptsRemaining: Int) {
        guard activationGeneration[sessionID] == generation else { return }
        guard primarySessionID == nil || primarySessionID == sessionID else { return }
        let readinessExpression = """
        (() => {
          const composer = document.querySelector("#prompt-textarea,[contenteditable='true'][role='textbox'],textarea");
          const main = document.querySelector("main,[role='main']");
          const loadingSelector = [
            "[aria-busy='true']",
            "[data-loading='true']",
            "[data-testid*='skeleton']",
            "[class*='skeleton']",
            "[class*='animate-pulse']",
            "[role='status'] [aria-hidden='true']"
          ].join(",");
          const loadingCount = Array.from(document.querySelectorAll(loadingSelector))
            .filter(element => element.getClientRects().length > 0).length;
          const sidebar = document.querySelector("aside,nav,[data-testid*='sidebar'],[class*='sidebar']");
          const geometricPlaceholderCount = sidebar ? Array.from(sidebar.querySelectorAll("div,span")).filter(element => {
            if (element.childElementCount || (element.textContent || "").trim()) return false;
            const rect = element.getBoundingClientRect();
            if (rect.width < 24 || rect.width > 230 || rect.height < 6 || rect.height > 26) return false;
            const style = getComputedStyle(element);
            const background = style.backgroundColor || "";
            return element.getClientRects().length > 0 &&
              background !== "transparent" && background !== "rgba(0, 0, 0, 0)" &&
              parseFloat(style.borderRadius || "0") >= 2;
          }).length : 0;
          const documentComplete = document.readyState === "complete";
          const visible = document.visibilityState === "visible";
          const sized = window.innerWidth >= 700 && window.innerHeight >= 450;
          const hasInterface = Boolean(main && composer);
          return {
            ready: documentComplete && visible && sized && hasInterface && loadingCount === 0 && geometricPlaceholderCount < 3,
            documentComplete,
            visible,
            sized,
            hasInterface,
            loadingCount,
            geometricPlaceholderCount
          };
        })()
        """
        sendLocked(
            method: "Runtime.evaluate",
            params: ["expression": readinessExpression, "returnByValue": true, "awaitPromise": false],
            sessionID: sessionID
        ) { [weak self] message in
            guard let self, self.activationGeneration[sessionID] == generation else { return }
            let snapshot = self.dictionaryResult(message)
            let interfaceReady = snapshot?["ready"] as? Bool ?? false
            let now = Date()
            let graceElapsed = now.timeIntervalSince(self.sessionAttachedAt[sessionID] ?? now) >= self.startupGraceSeconds
            if interfaceReady && graceElapsed {
                if self.readinessStableSince[sessionID] == nil {
                    self.readinessStableSince[sessionID] = now
                }
            } else {
                self.readinessStableSince.removeValue(forKey: sessionID)
            }
            let stableElapsed = now.timeIntervalSince(self.readinessStableSince[sessionID] ?? now) >= self.readinessStableSeconds
            if interfaceReady && graceElapsed && stableElapsed {
                guard self.primarySessionID == nil || self.primarySessionID == sessionID else { return }
                self.primarySessionID = sessionID
                self.injectedSessions.insert(sessionID)
                DiagnosticLog.shared.write("صفحهٔ اصلی ChatGPT آماده شد؛ تزریق آغاز می‌شود")
                self.evaluateDirectionLocked(DirectionScript.source, sessionID: sessionID, attemptsRemaining: 8)
                return
            }
            if self.shouldLogReadinessLocked(sessionID: sessionID, now: now), let snapshot {
                let loadingCount = snapshot["loadingCount"] as? Int ?? 0
                let placeholders = snapshot["geometricPlaceholderCount"] as? Int ?? 0
                let hasInterface = snapshot["hasInterface"] as? Bool ?? false
                let graceRemaining = max(0, Int(ceil(self.startupGraceSeconds - now.timeIntervalSince(self.sessionAttachedAt[sessionID] ?? now))))
                DiagnosticLog.shared.write("انتظار برای بارگذاری کامل — رابط: \(hasInterface)، loader: \(loadingCount)، placeholder: \(placeholders)، مهلت امن: \(graceRemaining) ثانیه")
            }
            guard attemptsRemaining > 1 else {
                DiagnosticLog.shared.write("یک صفحهٔ داخلی بدون دست‌کاری رها شد؛ رابط اصلی در آن پیدا نشد")
                return
            }
            self.queue.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                self?.activateWhenReadyLocked(
                    sessionID: sessionID,
                    generation: generation,
                    attemptsRemaining: attemptsRemaining - 1
                )
            }
        }
    }

    private func booleanResult(_ message: [String: Any]) -> Bool? {
        guard javaScriptErrorDetail(message) == nil,
              let protocolResult = message["result"] as? [String: Any],
              let remoteObject = protocolResult["result"] as? [String: Any] else { return nil }
        return remoteObject["value"] as? Bool
    }

    private func dictionaryResult(_ message: [String: Any]) -> [String: Any]? {
        guard javaScriptErrorDetail(message) == nil,
              let protocolResult = message["result"] as? [String: Any],
              let remoteObject = protocolResult["result"] as? [String: Any] else { return nil }
        return remoteObject["value"] as? [String: Any]
    }

    private func shouldLogReadinessLocked(sessionID: String, now: Date) -> Bool {
        guard now.timeIntervalSince(readinessLastLogAt[sessionID] ?? .distantPast) >= 5 else { return false }
        readinessLastLogAt[sessionID] = now
        return true
    }

    private func evaluateDirectionLocked(_ source: String, sessionID: String, attemptsRemaining: Int) {
        let startedAt = Date()
        DiagnosticLog.shared.write("مرحلهٔ ۱/۳: ارسال Bootstrap ایمن به رابط")
        sendLocked(
            method: "Runtime.evaluate",
            params: ["expression": source, "returnByValue": true, "awaitPromise": false],
            sessionID: sessionID
        ) { [weak self] message in
            guard let self else { return }
            let elapsed = Int(Date().timeIntervalSince(startedAt) * 1_000)
            DiagnosticLog.shared.write("مرحلهٔ ۱/۳: پاسخ Bootstrap پس از \(elapsed) میلی‌ثانیه دریافت شد")
            if let detail = self.javaScriptErrorDetail(message) {
                guard attemptsRemaining > 1 else {
                    if self.primarySessionID == sessionID {
                        self.primarySessionID = nil
                        self.injectedSessions.remove(sessionID)
                    }
                    self.onActivationError?(detail)
                    return
                }
                self.queue.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                    guard let self, self.sessionsByTargetID.values.contains(sessionID) else { return }
                    self.evaluateDirectionLocked(source, sessionID: sessionID, attemptsRemaining: attemptsRemaining - 1)
                }
                return
            }
            DiagnosticLog.shared.write("Bootstrap نصب شد؛ در این مرحله هنوز فونت و RTL شروع نشده‌اند")
            self.configureFontLocked(sessionID: sessionID)
        }
    }

    private func configureFontLocked(sessionID: String, attemptsRemaining: Int = 8) {
        guard injectedSessions.contains(sessionID) else { return }
        let generation = (fontTransferGeneration[sessionID] ?? 0) + 1
        fontTransferGeneration[sessionID] = generation
        guard vazirmatnEnabled else {
            fontStatuses.removeAll()
            evaluateJavaScriptLocked(
                DirectionScript.fontConfigurationSource(enabled: false),
                sessionID: sessionID
            ) { [weak self] _ in
                guard self?.fontTransferGeneration[sessionID] == generation else { return }
                self?.scheduleFontStatusCheckLocked(sessionID: sessionID)
                self?.startDirectionLocked(sessionID: sessionID)
            }
            return
        }
        guard let fontBase64, !fontBase64.isEmpty else {
            onFontStatus?(true, false, "فایل فونت وزیرمتن داخل برنامه پیدا نشد")
            return
        }

        DiagnosticLog.shared.write("انتقال فونت وزیرمتن به رابط آغاز شد")
        let transferID = "\(sessionID)-\(generation)"
        let encodedTransferID = DirectionScript.javascriptString(transferID)
        var expressions = ["""
        if (typeof window.__bidiFixBeginFontTransfer !== "function") throw new Error("BidiFix font runtime is unavailable");
        window.__bidiFixBeginFontTransfer(\(encodedTransferID), true);
        """]
        var index = fontBase64.startIndex
        while index < fontBase64.endIndex {
            let end = fontBase64.index(index, offsetBy: fontChunkSize, limitedBy: fontBase64.endIndex) ?? fontBase64.endIndex
            let chunk = String(fontBase64[index..<end])
            expressions.append("window.__bidiFixAppendFontChunk(\(encodedTransferID), \(DirectionScript.javascriptString(chunk)));")
            index = end
        }
        expressions.append("window.__bidiFixFinishFontTransfer(\(encodedTransferID));")
        evaluateSequenceLocked(
            expressions,
            sessionID: sessionID,
            generation: generation,
            attemptsRemaining: attemptsRemaining,
            index: 0
        )
    }

    private func evaluateSequenceLocked(
        _ expressions: [String],
        sessionID: String,
        generation: Int,
        attemptsRemaining: Int,
        index: Int
    ) {
        guard fontTransferGeneration[sessionID] == generation else { return }
        guard index < expressions.count else {
            DiagnosticLog.shared.write("انتقال فونت وزیرمتن کامل شد؛ بررسی نتیجه زمان‌بندی شد")
            scheduleFontStatusCheckLocked(sessionID: sessionID)
            startDirectionLocked(sessionID: sessionID)
            return
        }
        let stepName: String
        if index == 0 {
            stepName = "آماده‌سازی حافظه فونت"
        } else if index == expressions.count - 1 {
            stepName = "ساخت FontFace"
        } else {
            stepName = "قطعه \(index) از \(expressions.count - 2)"
        }
        let stepStartedAt = Date()
        DiagnosticLog.shared.write("مرحلهٔ ۲/۳ فونت: ارسال \(stepName)")
        evaluateJavaScriptLocked(expressions[index], sessionID: sessionID) { [weak self] error in
            guard let self else { return }
            guard self.fontTransferGeneration[sessionID] == generation else { return }
            let elapsed = Int(Date().timeIntervalSince(stepStartedAt) * 1_000)
            DiagnosticLog.shared.write("مرحلهٔ ۲/۳ فونت: پاسخ \(stepName) پس از \(elapsed) میلی‌ثانیه؛ نتیجه: \(error == nil ? "موفق" : "خطا")")
            if let error {
                if error.contains("font runtime is unavailable"), attemptsRemaining > 1 {
                    self.queue.asyncAfter(deadline: .now() + 0.25) { [weak self] in
                        self?.configureFontLocked(sessionID: sessionID, attemptsRemaining: attemptsRemaining - 1)
                    }
                    return
                }
                self.recordFontStatusLocked(sessionID: sessionID, active: false, detail: error)
                return
            }
            self.evaluateSequenceLocked(
                expressions,
                sessionID: sessionID,
                generation: generation,
                attemptsRemaining: attemptsRemaining,
                index: index + 1
            )
        }
    }

    private func startDirectionLocked(sessionID: String) {
        guard injectedSessions.contains(sessionID), !directionStartedSessions.contains(sessionID) else { return }
        directionStartedSessions.insert(sessionID)
        let startedAt = Date()
        DiagnosticLog.shared.write("مرحلهٔ ۳/۳: فرمان شروع RTL و ناظر محدود ارسال شد")
        evaluateJavaScriptLocked("window.__bidiFixStartDirection?.()", sessionID: sessionID) { [weak self] error in
            guard let self else { return }
            let elapsed = Int(Date().timeIntervalSince(startedAt) * 1_000)
            if let error {
                self.directionStartedSessions.remove(sessionID)
                DiagnosticLog.shared.write("مرحلهٔ ۳/۳ پس از \(elapsed) میلی‌ثانیه خطا داد: \(error)")
                self.onActivationError?(error)
                return
            }
            DiagnosticLog.shared.write("مرحلهٔ ۳/۳ پس از \(elapsed) میلی‌ثانیه فعال شد")
            self.onActivation?()
            self.pollDiagnosticsLocked(sessionID: sessionID)
        }
    }

    private func pollDiagnosticsLocked(sessionID: String) {
        guard directionStartedSessions.contains(sessionID), sessionsByTargetID.values.contains(sessionID) else { return }
        let poll = (diagnosticPollCounts[sessionID] ?? 0) + 1
        diagnosticPollCounts[sessionID] = poll
        let startedAt = Date()
        DiagnosticLog.shared.write("Heartbeat رابط #\(poll) ارسال شد")
        sendLocked(
            method: "Runtime.evaluate",
            params: [
                "expression": "window.__bidiFixDiagnosticsSnapshot?.() || { stage: 'diagnostics-unavailable' }",
                "returnByValue": true,
                "awaitPromise": false
            ],
            sessionID: sessionID
        ) { [weak self] message in
            guard let self, self.directionStartedSessions.contains(sessionID) else { return }
            let elapsed = Int(Date().timeIntervalSince(startedAt) * 1_000)
            if let error = self.javaScriptErrorDetail(message) {
                DiagnosticLog.shared.write("Heartbeat رابط #\(poll) پس از \(elapsed) میلی‌ثانیه خطا داد: \(error)")
            } else if let snapshot = self.dictionaryResult(message),
                      let data = try? JSONSerialization.data(withJSONObject: snapshot, options: [.sortedKeys]),
                      let json = String(data: data, encoding: .utf8) {
                DiagnosticLog.shared.write("Heartbeat رابط #\(poll) پس از \(elapsed) میلی‌ثانیه: \(json)")
            } else {
                DiagnosticLog.shared.write("Heartbeat رابط #\(poll) پس از \(elapsed) میلی‌ثانیه بدون جزئیات برگشت")
            }
            if poll == 1 {
                self.triggerInitialRefreshLocked(sessionID: sessionID)
            }
            self.queue.asyncAfter(deadline: .now() + 2) { [weak self] in
                self?.pollDiagnosticsLocked(sessionID: sessionID)
            }
        }
    }

    private func triggerInitialRefreshLocked(sessionID: String) {
        guard directionStartedSessions.contains(sessionID), !initialRefreshSessions.contains(sessionID) else { return }
        initialRefreshSessions.insert(sessionID)
        let startedAt = Date()
        DiagnosticLog.shared.write("اسکن اولیهٔ امن پس از Heartbeat سالم زمان‌بندی شد")
        evaluateJavaScriptLocked("window.__bidiFixRefreshBurst?.()", sessionID: sessionID) { error in
            let elapsed = Int(Date().timeIntervalSince(startedAt) * 1_000)
            DiagnosticLog.shared.write("فرمان اسکن اولیه پس از \(elapsed) میلی‌ثانیه برگشت؛ نتیجه: \(error == nil ? "موفق" : "خطا")")
        }
    }

    private func evaluateJavaScriptLocked(
        _ expression: String,
        sessionID: String,
        completion: @escaping (String?) -> Void
    ) {
        sendLocked(
            method: "Runtime.evaluate",
            params: ["expression": expression, "returnByValue": true, "awaitPromise": false],
            sessionID: sessionID
        ) { [weak self] message in
            completion(self?.javaScriptErrorDetail(message))
        }
    }

    private func javaScriptErrorDetail(_ message: [String: Any]) -> String? {
        if let error = message["error"] as? [String: Any] {
            return error["message"] as? String ?? "خطای ارتباط با رابط ChatGPT"
        }
        guard let result = message["result"] as? [String: Any],
              let exception = result["exceptionDetails"] as? [String: Any] else { return nil }
        if let exceptionObject = exception["exception"] as? [String: Any],
           let description = exceptionObject["description"] as? String {
            return description
        }
        return exception["text"] as? String ?? "اجرای فونت در رابط ChatGPT ناموفق بود"
    }

    private func scheduleFontStatusCheckLocked(sessionID: String) {
        queue.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self, self.sessionsByTargetID.values.contains(sessionID) else { return }
            let expression = "window.__bidiFixFontStatus?.() || { desired: false, enabled: false, error: 'status unavailable' }"
            self.sendLocked(
                method: "Runtime.evaluate",
                params: ["expression": expression, "returnByValue": true, "awaitPromise": false],
                sessionID: sessionID
            ) { [weak self] message in
                guard let self,
                      self.javaScriptErrorDetail(message) == nil,
                      let protocolResult = message["result"] as? [String: Any],
                      let remoteObject = protocolResult["result"] as? [String: Any],
                      let value = remoteObject["value"] as? [String: Any] else {
                    self?.recordFontStatusLocked(sessionID: sessionID, active: false, detail: "وضعیت فونت از رابط ChatGPT دریافت نشد")
                    return
                }
                let desired = value["desired"] as? Bool ?? false
                let active = value["enabled"] as? Bool ?? false
                let explicitError = value["error"] as? String ?? ""
                let faceStatus = value["faceStatus"] as? String ?? "unknown"
                let computedFamily = value["computedFamily"] as? String ?? "unknown"
                let detail = explicitError.isEmpty ? "FontFace: \(faceStatus) — computed: \(computedFamily)" : explicitError
                NSLog("BidiFix font status — desired: \(desired), active: \(active), \(detail)")
                if self.vazirmatnEnabled {
                    self.recordFontStatusLocked(sessionID: sessionID, active: active, detail: detail)
                } else {
                    self.onFontStatus?(false, false, detail)
                }
            }
        }
    }

    private func recordFontStatusLocked(sessionID: String, active: Bool, detail: String) {
        fontStatuses[sessionID] = (active, detail)
        if fontStatuses.values.contains(where: { $0.active }) {
            onFontStatus?(true, true, fontStatuses.values.first(where: { $0.active })?.detail)
        } else {
            onFontStatus?(true, false, detail)
        }
    }

    private func refreshAttachedTargetsLocked() {
        let expression = "window.__bidiFixRefreshBurst?.();"
        injectedSessions.forEach { sessionID in
            sendLocked(
                method: "Runtime.evaluate",
                params: ["expression": expression, "returnByValue": true, "awaitPromise": false],
                sessionID: sessionID
            )
        }
    }

    private func sendLocked(
        method: String,
        params: [String: Any],
        sessionID: String? = nil,
        completion: (([String: Any]) -> Void)? = nil
    ) {
        guard let writeHandle else { return }
        let id = nextCommandID
        nextCommandID += 1
        var payload: [String: Any] = ["id": id, "method": method, "params": params]
        if let sessionID { payload["sessionId"] = sessionID }
        if let completion { pending[id] = completion }

        guard var data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        data.append(0)
        do {
            try writeHandle.write(contentsOf: data)
        } catch {
            onError?(error)
        }
    }
}
