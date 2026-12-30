"""Offline source checks for app wiring outside the standalone Swift policy."""
from pathlib import Path
import re
import unittest

SOURCE = (Path(__file__).resolve().parents[1] / "ios-spike/KeyPresenceApp.swift").read_text()


API = (Path(__file__).resolve().parents[1] / "ios-spike/RisingKeyAPI.swift").read_text()


def method(name):
    match = re.search(r"^    (?:private )?func " + name + r"\(.*?^    }", SOURCE, re.M | re.S)
    if not match:
        raise AssertionError("Missing login method")
    return " ".join(match.group().split())


class LoginFlowChecks(unittest.TestCase):
    def ordered(self, name, *steps):
        body = method(name)
        offset = 0
        for index, step in enumerate(steps):
            position = body.find(step, offset)
            if position < 0:
                self.fail(f"{name} failed at step {index + 1}")
            offset = position + len(step)

    def test_session_storage(self):
        for setting in ("private let transport: URLSession", "URLSessionConfiguration.ephemeral",
                        "config.urlCache = nil", "config.urlCredentialStorage = nil"):
            self.assertTrue(setting in API)
        self.assertFalse(re.search(r"URLSession.shared|UserDefaults|SecItem|httpCookieStorage\s*=", API))
        self.assertEqual(API.count("transport.data(for: req)"), 4)
        self.assertFalse(re.search(r"UserDefaults.*(?:session|token|vcode|validate)", SOURCE, re.I))

    def test_login_logs(self):
        flow = " ".join(method(name) for name in ("sendCode", "login", "exchange", "queryKey", "downloadKey"))
        self.assertFalse(re.search(r"\b(?:print|debugPrint|NSLog|os_log|dump)\(", API + flow))
        for argument in flow.split("append(")[1:]:
            if argument.startswith("codeStatus)"):
                continue
            literal = re.match(r'"([^"]*)"\)', argument)
            self.assertIsNotNone(literal)
            for expression in re.findall(r"\\\(([^)]*)\)", literal.group(1)):
                self.assertTrue(expression in ("response.status", "sent", "r.status", "swap.status", "code"))

    def test_logout_and_reset(self):
        self.ordered("cancelLogin", "guard !busy else { return }", "clearLogin()")
        self.ordered("resetDevice", "UserDefaults.standard.removeObject", "clearLogin()")

    def test_sms(self):
        self.ordered("sendCode", "guard !busy, showCaptcha, secondsLeft == 0",
                     "response.reply?.sent == true", "guard sent else { return",
                     "self.clearLogin()", "self.stage = .codeSent", "self.startCountdown()")

    def test_code_consumed_on_error(self):
        self.ordered("login", "guard stage.canLogin(code: vcode)", 'defer { vcode = "" }',
                     "try await api.quickLogin", "let token = reply.credential else",
                     "return append", "api.session.capiToken = token",
                     "stage = .awaitingExchange", "try await exchange()")

    def test_timeout_retry(self):
        self.ordered("run", "defer {", "busy = false", "triggerAutoPrepareKey(forceRetry: resetAuto)",
                     "try await work()",
                     "stage.requestFailure(timedOut: (error as? URLError)?.code == .timedOut)")
        for name in ["run", "login", "exchange"]:
            self.assertFalse("clearLogin()" in method(name))

    def test_exchange(self):
        self.ordered("exchange", "guard stage == .awaitingExchange, !api.session.capiToken.isEmpty",
                     "try await api.swapToken()", "guard acceptsSession(swap) else { return }",
                     'if let token = swap.reply?.string("zoneToken") ?? LoginReply.findString("zoneToken", in: swap.body)',
                     'api.session.tspToken = token', "stage = .ready")
        self.assertEqual(method("exchange").count("stage = "), 1)
        self.assertEqual(method("exchange").count("api.session.tspToken = "), 1)

    def test_expiry_and_forbidden(self):
        self.ordered("acceptsSession", "if stage.sessionExpired(status: response.status) { clearLogin()",
                     "return false", "if response.status == 403", "return false", "return true")
        self.assertEqual(method("acceptsSession").count("clearLogin()"), 1)

    def test_identity_invalidation(self):
        self.assertIn("didSet { invalidateIdentity(previousPhone: oldValue, previousVIN: vin)", SOURCE)
        self.assertNotIn("previousVIN: oldValue", SOURCE)
        self.ordered("invalidateIdentity", "device: api.session.deviceId", "identity.requiresLogout", "clearLogin()")
        self.ordered("run", "invalidateIdentity(", "guard session === api", "try await work()")
        self.ordered("sendCode", "verification.consume(requestID)", "try await sender.sendVCode", "guard self.api === session", "guard sent else", "self.api = sender", "self.stage = .codeSent")

    def test_step_failures(self):
        self.assertIn("CaptchaSheet(model: model, requestID: requestID)", SOURCE)
        view = (Path(__file__).resolve().parents[1] / "ios-spike/CaptchaView.swift").read_text()
        callback = view.split("func userContentController", 1)[1].split("func webViewWebContent", 1)[0]
        self.assertLess(callback.index('case "onValidate":'), callback.index("finished = true"))
        self.assertLess(callback.index("!value.isEmpty"), callback.index("finished = true"))
        self.assertEqual(callback.count("parent.onValidate(value)"), 1)
        self.assertIn("guard id == attempt, !expired, model.showCaptcha", view)
        self.assertNotIn("model.codeError(", view)
        self.ordered("unconfirmedSend", "startCountdown()", "codeError(", "LoginStep.send.guidance")
        self.ordered("run", "try await work()", "guard session === api", "activeStep.guidance")
        for name, step in [("login", "login"), ("exchange", "swap"),
                           ("queryKey", "queryKey"), ("downloadKey", "downloadKey")]:
            self.ordered(name, "activeStep = ." + step, "try await api.", "guard session === api",
                         "LoginStep." + step + ".guidance")
        self.ordered("downloadKey", "guard hasKeyID", "try await api.downloadKey", "guard let key",
                     "api.session.keyId = id", "rememberLoadedKey(IccdHandshake")
        # E13: download no longer clears an existing matching key before success; stale/other-VIN result is dropped.
        self.assertNotIn("clearHandshake()", method("downloadKey"))
        self.assertIn("guard session === api, stage == .ready, normalizedVIN == startVin", method("downloadKey"))

    def test_diagnostic_isolation(self):
        view = (Path(__file__).resolve().parents[1] / "ios-spike/CaptchaView.swift").read_text()
        diagnostic = view.split("struct CaptchaDiagnostic: View", 1)[1].split("struct CaptchaSheet:", 1)[0]
        self.assertIn("onValidate: { _ in", diagnostic)
        self.assertIn("guard id == attempt, !stopped", diagnostic)
        self.assertNotRegex(diagnostic, r"PresenceModel|sendCode|sendVCode|RisingKeyAPI|URLSession")
        self.assertNotRegex(view, r'parent\.(?:progress|onError)\(result')
        self.assertIn("mobile.v2.10.1.html", view)
        self.assertIn('URLQueryItem(name: "os", value: "android")', view)
        self.assertIn('URLQueryItem(name: "mode", value: "popup")', view)
        self.assertIn("window.popupCaptcha", view)
        self.assertIn('case "onValidate":', view)
        self.assertIn('case "onError":', view)
        self.assertIn("parent.onError(", view)
        self.assertNotIn("JSON.stringify(err)", view)
        self.assertNotIn("raw.prefix(", view)

    def test_diagnostic_history(self):
        self.assertIn("loginEvents.suffix(23)", method("recordLogin"))
        for line in SOURCE.splitlines():
            if "recordLogin(" in line:
                self.assertNotRegex(line, r"\.body|vcode|phone|validate|token|\.vin|localizedDescription")
        self.assertIn("ShareLink(item: model.smsSummary)", SOURCE)
        self.assertNotIn("isSend=\\\\(sent)", SOURCE)

    def test_widget_and_request_share_id(self):
        view = (Path(__file__).resolve().parents[1] / "ios-spike/CaptchaView.swift").read_text()
        self.assertIn('URLQueryItem(name: "captchaId", value: captchaId)', view)
        self.assertIn("SMSVerification.payload(encryptedMobile: encrypted, validation: validate, captchaId: captchaId)", API)

    def test_form_and_attempt_scope(self):
        self.assertIn("req.httpBody = try LoginForm.body(payload: payload, timestamp: ts)", API)
        self.assertIn("verification.cancel()", method("clearLogin"))
        self.assertIn("verification.cancel()", method("codeError"))
        self.assertEqual(method("sendCode").count("try await sender.sendVCode"), 1)
        self.assertEqual(method("sendCode").count("self.api = sender"), 1)

    def test_link_state_transitions(self):
        # E03: local completion only after the send succeeds; async failures revoke it; late frames ignored.
        frame = method("handleIccdFrame")
        send = frame.find("try iccd.send(msgId: 0x01, cmdId: 0x01, tlv: result.payload")
        done = frame.find("if result.done {")
        ack = frame.find("field.localResponseReturned()")
        self.assertTrue(0 < send < done < ack)
        self.assertIn("guard running, linkUp, !fieldSnap.ended else { return }", frame)
        self.assertIn("guard !authFailed, payload.count >= 2, payload[0] == 0x01, payload[1] == 0x01,", frame)
        catch = frame.split("} catch {", 1)[1]
        self.assertIn("authDone = false", catch)
        self.assertIn("authFailed = true", catch)
        self.assertIn("field.asyncFailure(domain: \"本地\"", catch)
        failure = method("handleIccdFailure")
        self.assertIn("field.iccdFailure(phase: phase, domain: domain, code: code)", failure)
        self.assertIn("!suppressIccdFailure", failure)
        self.assertNotIn("field.asyncFailure", failure)
        self.assertNotIn("field.disconnect", failure)
        self.ordered("disconnect", "authDone = false", "field.userCancelledConnection()", "iccd?.disconnect(notifyingVehicle: notifyVehicle)")
        self.ordered("sendRKE", "guard canRKE", "iccd.startRKE")
        self.ordered("sendRkeChallenge", "guard canRKE", "iccd.startRKE")
        # R01: scanner becoming inactive revokes freshness and local auth and records the system state.
        self.assertIn("self.targetFresh = false", SOURCE)
        self.assertIn("self.targetFresh = false\n                    self.authDone = false", SOURCE)
        self.assertIn("self.field.bluetooth(available: false)", SOURCE)
        self.assertIn("self.field.permissionLost()", SOURCE)
        # E04: single connect request, cancel entry while connecting, no green check for local send.
        connect = method("startIccdConnect")
        self.assertIn("guard canConnectIccd", connect)
        self.assertIn("guard let client = iccd, !connecting, !linkUp, !fieldSnap.ended", connect)
        self.assertIn("guard field.requestConnect(keyReady: currentKeyReady) else", connect)
        self.assertIn("currentKeyReady", connect)
        self.assertIn(".disabled(!model.canConnectIccd)", SOURCE)
        self.assertIn('Button(model.connecting ? "取消连接" : "断开连接") { model.disconnect() }', SOURCE)
        self.assertNotIn('step(3, "连接并完成蓝牙认证", ok: model.linkUp && model.authDone', SOURCE)
        self.assertIn("if model.linkUp && model.authDone { return .pending }", SOURCE)
        self.assertIn(".onDisappear {\n            hidePairingCodeNow()\n            model.noteGuideClosed()\n        }", SOURCE)
        self.assertIn("关闭本页不会停止扫描或断开连接", SOURCE)
        self.assertIn('Button("停止并保存后关闭"', SOURCE)
        self.assertIn('Button("继续运行并关闭")', SOURCE)
        # E01/E02: engine calls exist for target, failures, stop, background and escalation.
        for call in ("field.startRound(keyMaterialReady: currentKeyReady)", "field.userStop()",
                     "field.markTargetSeen()", "field.markTargetStale()", "field.markTargetAmbiguous()",
                     "field.linkReady()", "field.userCancelledConnection()", "field.appBackground()",
                     "field.appForeground()", "field.logout()", "field.noteGuideDismissed()"):
            self.assertIn(call, SOURCE)
        self.assertIn("FieldDiagnosticsView(model: model)", SOURCE)

    def test_review_e02_e05_e06(self):
        # E02: BLE failure callback entry maps timeout to timeout first-cause, not generic disconnect.
        failure = method("handleIccdFailure")
        self.assertIn("guard running, !suppressIccdFailure else { return }", failure)
        self.assertIn("field.iccdFailure(phase: phase, domain: domain, code: code)", failure)
        self.assertNotIn("field.disconnect(domain: domain, code: code)", failure)
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        entry = re.search(r"    func iccdFailure\(.*?\n    \}", session, re.S)
        self.assertIsNotNone(entry)
        body = entry.group()
        self.assertIn('if phase == "超时"', body)
        self.assertIn("deadline()", body)
        self.assertIn('asyncFailure(domain: domain ?? "异步", code: code, source: source, waiting: r.waitingStep)', body)
        self.assertIn('r.linkState == "连接中" || r.linkState == "已就绪" || r.linkState == "本地已发送"', body)
        self.assertIn("if isTerminal(r)", body)
        policy = (Path(__file__).resolve().parents[1] / "ios-spike/ScanPolicy.swift").read_text()
        self.assertIn("static func freshnessWait(age: TimeInterval) -> TimeInterval", policy)
        # E05: expiry timer reschedules from lastSeen until stale, foreground re-checks, no one-shot return.
        self.ordered("startExpiry", "while !Task.isCancelled",
                     "ScanPolicy.freshnessWait(age: Date().timeIntervalSince(self.lastSeen))",
                     "self.expireTarget()")
        self.assertNotIn("15_000_000_000", method("startExpiry"))
        self.ordered("expireTarget", "observationGeneration += 1", "field.markTargetStale()")
        self.assertIn("else if !ScanPolicy.fresh(Date().timeIntervalSince(lastSeen))", method("recordPhase"))
        self.assertIn("expireTarget()", method("recordPhase"))
        # E06: pending candidate must still exist in the current candidate table and clears on stop.
        self.assertIn("if let pickedName = pendingPick, pendingEpoch == model.candidateEpoch,", SOURCE)
        self.assertIn("model.candidates[pickedName] != nil {", SOURCE)
        self.assertIn("guard pendingEpoch == model.candidateEpoch,", SOURCE)
        self.assertIn(".onChange(of: model.running) { _, _ in pendingPick = nil }", SOURCE)

    def test_review_e06_followup_e07(self):
        # E06 后续：扫描轮次/蓝牙中断代号变化后，旧待确认候选必须失效，需重新点选。
        self.assertIn("@Published private(set) var candidateEpoch = 0", SOURCE)
        self.assertGreaterEqual(SOURCE.count("candidateEpoch += 1"), 3)
        self.assertIn("self.candidateEpoch += 1", SOURCE)
        self.assertIn("pendingEpoch = model.candidateEpoch", SOURCE)
        self.assertIn("pendingEpoch == model.candidateEpoch", SOURCE)
        self.assertIn(".onChange(of: model.candidateEpoch) { _, _ in pendingPick = nil }", SOURCE)
        self.assertIn("guard pendingEpoch == model.candidateEpoch,", SOURCE)
        # E07：官方副卡钥匙状态仅按用户目视记录、标来源、切账号/换车重置、不影响车辆确认。
        self.assertIn("field.resetOfficialKeyState(reason: \"accountChanged\")", method("clearLogin"))
        self.assertIn("field.resetOfficialKeyState(reason: \"vehicleChanged\")", SOURCE)
        self.assertIn("field.noteOfficialKeyState(token: token)", method("noteOfficialKeyState"))
        diag = (Path(__file__).resolve().parents[1] / "ios-spike/FieldDiagnosticsView.swift").read_text()
        for token in ("notActivated", "notConnectedUnknown", "activatedNotConnected", "connected", "replacePrompt"):
            self.assertIn('model.noteOfficialKeyState("%s")' % token, diag)
        self.assertIn('Button("未连接（激活未知）")', diag)
        self.assertIn('Button("已激活未连接")', diag)
        self.assertIn("只有官方明确显示已激活才选「已激活未连接」", diag)
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        self.assertIn("官方副卡状态: \\(keyState) · 来源 \\(keySource)", session)
        self.assertIn("未连接（激活未知）", session)
        self.assertIn("已激活，当前未连接/已关闭", session)
        self.assertIn("private var stagedOfficialToken: String?", session)
        self.assertIn("officialKeyStateCarried", session)
        self.assertIn("if let token = stagedOfficialToken,", session)
        self.assertIn("!isTerminal(r), r.phase != \"恢复受限\"", session)
        self.assertIn("let shownOfficial = terminal ? stagedLabel : (r.officialKeyState ?? stagedLabel)", session)
        self.assertIn("stagedOfficialToken = nil", session)
        self.assertIn("官方显示已连接不代表自研 App 车辆确认或可执行 RKE", diag)

    def test_review_e08_e09(self):
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        diag = (Path(__file__).resolve().parents[1] / "ios-spike/FieldDiagnosticsView.swift").read_text()
        # E08: clear history rejected during active round/scan/connection; no state/file mutation on reject.
        self.assertIn("var hasActiveRound: Bool", session)
        self.assertIn("func clearHistory() -> Bool {", session)
        self.assertIn("guard !hasActiveRound else { return false }", session)
        self.assertIn("stagedOfficialToken = nil\n        store.clearAll()\n        report = nil\n        recordReset()", session)
        self.assertIn("var canClearFieldHistory: Bool", SOURCE)
        self.assertIn("!running && !connecting && !linkUp && !busy && !field.hasActiveRound", SOURCE)
        self.assertIn("return field.clearHistory()", method("clearFieldHistory"))
        self.assertNotIn("fieldSnap = .empty", method("clearFieldHistory"))
        self.assertIn(".disabled(!model.canClearFieldHistory)", diag)
        self.assertIn("当前轮仍在进行，已拒绝清除", diag)
        self.assertIn("if model.clearFieldHistory() {", diag)
        self.assertIn("clearRejected = true", diag)
        # E09: build success snapshot before encoding; commit to memory only after store success.
        pm = re.search(r"    private func persist\(.*?\n    \}", session, re.S)
        self.assertIsNotNone(pm)
        p = pm.group()
        self.assertIn("let next = previous.saveSeq + 1", p)
        self.assertIn("candidate.saveSeq = next", p)
        self.assertIn("candidate.saveSeqPersisted = next", p)
        self.assertIn("candidate.saveFailed = false", p)
        self.assertIn("candidate.saveNotice = nil", p)
        self.assertIn("switch store.save(candidate)", p)
        self.assertLess(p.find("candidate.saveSeqPersisted = next"), p.find("store.save(candidate)"))
        self.assertIn("failed.saveSeq = previous.saveSeq", p)
        self.assertIn("failed.saveSeqPersisted = previous.saveSeqPersisted", p)
        self.assertIn("failed.saveFailed = true", p)
        self.assertNotIn("report?.saveSeqPersisted = seq", session)
        self.assertNotIn("report?.saveFailed = false", session)

    def test_review_e10_e11(self):
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        ble = (Path(__file__).resolve().parents[1] / "ios-spike/IccdBleClient.swift").read_text()
        # E10: progress/ failure source/ waiting recorded as fixed enums; late progress ignored after terminal.
        self.assertIn("var lastMilestone: String?", session)
        self.assertIn("var waitingStep: String?", session)
        self.assertIn("var source: String?", session)
        self.assertIn("var waiting: String?", session)
        self.assertIn("func noteProgress(milestone: String? = nil, waiting: String? = nil)", session)
        self.assertIn("milestoneWhitelist", session)
        self.assertIn("waitingWhitelist", session)
        self.assertIn("private static func failureSource(for phase: String) -> String", session)
        self.assertIn('case "服务发现", "发现服务": return "服务发现失败"', session)
        self.assertIn('case "断开": return "系统断开"', session)
        self.assertIn("失败来源 \\(c.source ?? \"未知\") · 失败时等待 \\(c.waiting ?? \"未知\")", session)
        self.assertIn("进度: 最后成功", session)
        self.assertIn("var onProgress: ((_ milestone: String?, _ waiting: String?) -> Void)?", ble)
        self.assertIn('onProgress?("连接请求已发出", "等待连接回调")', ble)
        self.assertIn('onProgress?("系统已连接", "等待服务发现")', ble)
        self.assertIn('onProgress?("服务发现完成", "等待特征发现")', ble)
        self.assertIn('onProgress?("GATT完整就绪", "等待认证帧")', ble)
        self.assertIn("client.onProgress = { [weak self] milestone, waiting in", SOURCE)
        self.assertIn('field.noteProgress(milestone: "Step1响应已发送", waiting: "等待第二步帧")', SOURCE)
        # E11: readiness gate separated from notify subscription; no early ready; bounded wait kept.
        self.assertIn("struct LinkReadiness: Equatable", session)
        self.assertIn("var keepTimeoutActive: Bool", session)
        self.assertIn("missingWrite, ready, closed", session)
        self.assertIn("private var readiness = LinkReadiness()", ble)
        self.assertIn("private func evaluateReadiness(_ peripheral: CBPeripheral)", ble)
        self.assertIn("case .publishReady:", ble)
        self.assertIn("case .missingBounded:", ble)
        self.assertIn('onLog("写特征仍缺失，保留连接超时等待；未发布完整就绪")', ble)
        self.assertIn("readiness.markClosed()", ble)
        self.assertNotIn("completeReadyIfNeeded", ble)
        pm = re.search(r"    private func evaluateReadiness\(.*?\n    \}", ble, re.S)
        self.assertIsNotNone(pm)
        body = pm.group()
        self.assertLess(body.index("case .publishReady:"), body.index("ready = true"))
        self.assertNotIn("ready = true", body.split("case .publishReady:")[0])

    def test_review_e11_wiring_e12(self):
        ble = (Path(__file__).resolve().parents[1] / "ios-spike/IccdBleClient.swift").read_text()
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        diag = (Path(__file__).resolve().parents[1] / "ios-spike/FieldDiagnosticsView.swift").read_text()
        # E11 wiring: production service discovery uses LinkReadiness.servicesDiscovered; missing-write restored after 2nd discovery.
        self.assertIn("readiness.servicesDiscovered(count: services.count)", ble)
        self.assertIn("pendingServices = readiness.pendingServices", ble)
        self.assertIn("if readiness.state == .waitingNotify {", ble)
        self.assertNotIn('if pendingServices == 0 { onProgress?("特征发现完成", "等待通知订阅结果") }', ble)
        self.assertNotIn('onProgress?("通知已订阅", nil)', ble)
        # E12: official status optional (notTested), popup observation after round, no codes, link to current round.
        self.assertIn('("notTested", "本次未测（可跳过，不影响步骤）")', session)
        self.assertIn("static let pairingObservations", session)
        self.assertIn("func notePairingObservation(token: String)", session)
        self.assertIn("var pairingObservation: String?", session)
        self.assertIn("弹窗目视补充:", session)
        self.assertIn("func notePairingObservation(_ token: String)", SOURCE)
        for token in ("noneSeen", "directConfirm", "numberMatched", "codeRequired", "replacePrompt", "unsure"):
            self.assertIn('model.notePairingObservation("%s")' % token, diag)
        self.assertIn('model.noteOfficialKeyState("notTested")', diag)
        self.assertIn("本次未测（跳过，不影响步骤）", diag)
        self.assertIn("官方 App 状态可跳过（本次未测）", SOURCE)
        self.assertIn("PairingNotice.policy + PairingNotice.record", diag)
        self.assertNotIn("不猜码、不输入、不截图", diag)
        self.assertNotIn("先取消并停止；本轮结束后在此补选", diag)
        self.assertIn("不收配对码", session + diag)

    def test_review_e13_key_prep_e12_followup(self):
        ble = (Path(__file__).resolve().parents[1] / "ios-spike/IccdBleClient.swift").read_text()
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        diag = (Path(__file__).resolve().parents[1] / "ios-spike/FieldDiagnosticsView.swift").read_text()
        panel = (Path(__file__).resolve().parents[1] / "ios-spike/SnapshotPanel.swift").read_text()
        # E13: single shared gate for button and actual request; key identity bound to current account/VIN.
        self.assertIn("static func canConnect(running: Bool, linkUp: Bool, connecting: Bool, conflict: Bool", session)
        self.assertIn("FieldSession.canConnect(running: running, linkUp: linkUp, connecting: connecting, conflict: conflict", SOURCE)
        self.assertIn("keyReady: currentKeyReady)", SOURCE)
        self.assertIn("struct KeyPrepGate", session)
        self.assertIn("func requestConnect(keyReady: Bool = true) -> Bool", session)
        self.assertIn("guard keyReady else {", session)
        self.assertIn("rr.keyReadyAtConnect = false", session)
        self.assertIn("func noteKeyMaterialReady(_ ready: Bool)", session)
        self.assertIn("var keyReadyAtConnect: Bool?", session)
        self.assertIn('var loadedKeyId = ""', SOURCE)
        self.assertIn('var loadedKeyVin = ""', SOURCE)
        self.assertIn("loadedKeyId == api.session.keyId && loadedKeyVin == normalizedVIN", SOURCE)
        self.assertIn("func triggerAutoPrepareKey(forceRetry: Bool = false)", SOURCE)
        self.assertIn("struct KeyPrepController", session)
        self.assertIn("mutating func startAuto(identity: String, isReady: Bool, eligible: Bool, forceRetry: Bool) -> StartDecision", session)
        self.assertIn("mutating func startManual(identity: String, eligible: Bool) -> StartDecision", session)
        self.assertIn("mutating func finish(identity: String, attempt: Int, result: Result) -> Bool", session)
        self.assertIn("if forceRetry && !gate.inFlight { gate.allowRetry() }", session)
        self.assertIn("guard eligible && !blocked else { return .refusedIneligible }", session)
        self.assertIn("guard case .started(let attempt) = keyPrepController.startAuto(identity: identity, isReady: currentKeyReady, eligible: eligible, forceRetry: forceRetry)", SOURCE)
        self.assertIn("let eligible = stage == .ready && normalizedVIN.count == 17 && hasKeyID && !busy", SOURCE)
        self.assertIn("self.keyPrepController.gate.isCurrent(identity: identity, attempt: attempt)", SOURCE)
        self.assertIn("self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: .stale)", SOURCE)
        self.assertIn("case .blocked(let message), .offline(let message):", SOURCE)
        self.assertNotIn("keyPrepGate.", SOURCE)
        self.assertIn("invalidateKeyPrepForIdentityChange()", SOURCE)
        self.assertIn("keyPrepController.invalidate()", SOURCE)
        self.assertIn("mutating func invalidate()", session)
        # E13 blocker fix: manual and auto share the same in-flight lock (KeyPrepController); manual never re-triggers auto after finishing.
        self.assertIn("guard case .started(let attempt) = keyPrepController.startManual(identity: identity, eligible: eligible) else {", method("downloadKey"))
        self.assertIn("let result: KeyPrepController.Result = r.status == 403 ? .blocked : .stale", method("downloadKey"))
        self.assertIn("keyPrepController.finish(identity: identity, attempt: attempt, result: offline ? .offline : .blocked)", method("downloadKey"))
        self.assertIn("let resetAuto = activeStep == .login || activeStep == .swap || activeStep == .queryKey", method("run"))
        self.assertNotIn("downloadKey", method("run"))
        self.assertIn(".disabled(!model.hasKeyID || model.keyPrepInFlight)", SOURCE)
        self.assertIn(".disabled(!model.hasKeyID || model.busy || model.keyPrepInFlight)", SOURCE)
        # E13 follow-up (REVIEW 12:33): query entry shares the in-flight guard; clearKey no longer clears in-flight; post-query text matches state.
        self.assertIn("func canStartQuery() -> Bool { !gate.inFlight }", session)
        query = method("queryKey")
        self.assertIn("guard keyPrepController.canStartQuery() else {", query)
        self.assertLess(query.index("guard keyPrepController.canStartQuery() else {"), query.index("clearKey()"))
        self.assertLess(query.index("clearKey()"), query.index("try await api.queryKey"))
        self.assertNotIn("keyPrepController.invalidate()", method("clearKey"))
        self.ordered("clearLogin", "clearKey()", "keyPrepController.invalidate()", "syncKeyPrepPublished()", "stage = .idle")
        self.assertIn(".disabled(model.stage != .ready || model.normalizedVIN.count != 17 || model.keyPrepInFlight)", SOURCE)
        self.assertIn("let wasQuery = activeStep == .queryKey", method("run"))
        self.assertIn("if wasQuery && hasKeyID { queryPrepIdentity = keyPrepIdentity }", method("run"))
        self.assertIn("var queryPrepIdentity: String?", SOURCE)
        self.assertIn("static func queryStatusVisible(queryIdentity: String?, currentIdentity: String) -> Bool {", session)
        self.assertIn("guard KeyPrepController.queryStatusVisible(queryIdentity: queryPrepIdentity, currentIdentity: keyPrepIdentity) else { return nil }", SOURCE)
        self.assertIn("private func clearQueryPrepStatus() {", SOURCE)
        self.assertIn("clearQueryPrepStatus()\n                invalidateKeyPrepForIdentityChange()", SOURCE)
        self.assertIn("let startVin = vin", query)
        self.assertIn("guard normalizedVIN == startVin else {", query)
        self.assertLess(query.index("let startVin = vin"), query.index("try await api.queryKey"))
        self.assertLess(query.index("try await api.queryKey"), query.index("guard normalizedVIN == startVin else {"))
        self.assertIn("车辆已变更，已丢弃旧查询结果", SOURCE)
        self.assertIn("queryPrepIdentity = nil", method("clearLogin"))
        self.assertIn("var queryPrepStatusText: String? {", SOURCE)
        self.assertIn("var displayStatusText: String { queryPrepStatusText ?? codeStatus }", SOURCE)
        self.assertIn("Text(model.displayStatusText)", SOURCE)
        self.assertIn("func queryStatusText(isReady: Bool) -> String {", session)
        self.assertNotIn('codeStatus = "查询成功，正在自动准备钥匙…"', SOURCE)
        self.assertNotIn('codeStatus = "查询成功，已暂停', SOURCE)
        self.assertNotIn('codeStatus = "查询成功，钥匙已载入', SOURCE)
        self.assertNotIn('codeStatus = "查询成功，缺网络', SOURCE)
        self.assertIn('codeStatus = "查询成功，尚未下载钥匙。"', SOURCE)
        self.assertNotIn("查询成功，正在自动准备钥匙…", SOURCE)
        for text in ("查询成功，正在自动准备钥匙…", "查询成功，已暂停自动准备（请先确认绑定或授权）。",
                     "查询成功，钥匙已载入（车辆未确认）。", "查询成功，缺网络：联网回到前台后自动准备。",
                     "查询成功，尚未自动准备钥匙（可手动下载或回前台重试）。"):
            self.assertIn(text, session)
        connect = method("startIccdConnect")
        self.assertIn("guard let client = iccd, !connecting, !linkUp, !fieldSnap.ended, currentKeyReady else", connect)
        self.assertIn("guard field.requestConnect(keyReady: currentKeyReady) else", connect)
        self.assertIn(".task { model.triggerAutoPrepareKey() }", panel)
        self.assertIn("model.recordPhase(value)", panel)
        self.assertIn(".onAppear {\n            model.triggerAutoPrepareKey()", SOURCE)
        self.assertIn("var keyPrepStatusText: String", SOURCE)
        for text in ("正在准备钥匙…", "需要登录、查询钥匙或选择车辆", "需确认绑定或授权（已停止自动准备）",
                     "缺网络：联网回到前台后自动准备", "本机钥匙已载入（车辆未确认）"):
            self.assertIn(text, SOURCE)
        # E12 follow-up: pairing preflight/capability list before connect, no fabricated code, detail enums without codes.
        self.assertIn("本机计算的配对码（默认遮挡，仅屏幕临时显示，不写日志/摘要/磁盘）", SOURCE)
        self.assertIn("尚未计算（需先扫描到本车广播且 VIN 为 17 位）", SOURCE)
        self.assertNotIn("本机未收到可显示的配对码", SOURCE)
        self.assertNotIn("本版本无法提供配对码", SOURCE)
        self.assertIn("出发前能力清单", SOURCE)
        self.assertIn("不读取、不代填、不主动调出 iOS 配对框", SOURCE)
        self.assertIn("连接后可能自动交换数据", SOURCE)
        self.assertIn("未安排门锁动作", SOURCE)
        self.assertIn("未补记不等于未弹出", SOURCE)
        self.assertIn("static let pairingDetails", session)
        self.assertIn("func notePairingDetail(kind: String, token: String)", session)
        self.assertIn("var pairingDetailSummary: String", session)
        self.assertIn("PairingNotice.codePrivacy", diag)
        self.assertIn("PairingNotice.policy + PairingNotice.record", diag)
        self.assertNotIn("本机未收到可显示的配对码", diag)
        self.assertNotIn("本版本无法提供配对码", diag)
        for kind, token in (("source", "ios"), ("source", "car"), ("source", "unknown"),
                            ("codeLocation", "carScreen"), ("codeLocation", "iosSystem"),
                            ("codeLocation", "appUnverified"), ("codeLocation", "notSeen"),
                            ("inputSide", "ios"), ("inputSide", "car"), ("inputSide", "unsure"),
                            ("outcome", "confirmed"), ("outcome", "entered"),
                            ("outcome", "cancelled"), ("outcome", "expired"), ("outcome", "unknown")):
            self.assertIn('model.notePairingDetail(kind: "%s", token: "%s")' % (kind, token), diag)
        self.assertIn("func notePairingDetail(kind: String, token: String)", SOURCE)
        self.assertIn("弹窗细节:", session)
        self.assertIn("弹窗细节补记（仅选固定类别，不收配对码）", diag)

    def test_review_e15_offline_and_late(self):
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        workflows = [(Path(__file__).resolve().parents[1] / ".github/workflows" / name).read_text() for name in ("build-ios.yml", "offline-cases.yml")]
        # E15 cold-start offline: shared offline code list; DNS/host failures count as offline retry, not blocked.
        self.assertIn("static func isOfflineNetworkCode(_ code: URLError.Code) -> Bool", session)
        for code in (".notConnectedToInternet", ".networkConnectionLost", ".timedOut", ".cannotConnectToHost",
                     ".cannotFindHost", ".dnsLookupFailed", ".dataNotAllowed", ".internationalRoamingOff"):
            self.assertIn(code, session)
        self.assertIn("return FieldSession.isOfflineNetworkCode(urlError.code)", SOURCE)
        self.assertNotIn("return [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost].contains(urlError.code)", SOURCE)
        # E15 late disconnect: isLate reflects terminal state; terminal branch keeps localResponseSent; summary shows late flag.
        self.assertIn("isLate: wasTerminal", session)
        self.assertIn('迟到 \\(e.isLate ? "是" : "否")', session)
        start = session.index("if wasTerminal {")
        end = session.index("if rr.firstCause == nil { rr.firstCause = err } else", start)
        terminal_branch = session[start:end]
        self.assertNotIn("localResponseSent = false", terminal_branch)
        self.assertIn('rr.linkState = "未连接"', terminal_branch)
        # E15B: ordinary (non-terminal) disconnect keeps historical localResponseSent too; real async write failure still revokes it.
        first_disc = session.index("if rr.firstCause == nil { rr.firstCause = err } else", start)
        first_disc_end = session.index("rr.authFailed = false", first_disc)
        first_branch = session[first_disc:first_disc_end]
        self.assertNotIn("localResponseSent = false", first_branch)
        self.assertIn("E15B", first_branch)
        async_part = session[session.index("func asyncFailure"):session.index("func deadline()")]
        self.assertIn("rr.localResponseSent = false", async_part)
        # E15A recovery: ended report keeps historical localResponseSent; snapshot live fields are zeroed for terminal rounds.
        loaded = session[session.index("case .loaded(var r):"):session.index("case .restricted(let previous):")]
        ended_part = loaded.split("} else {", 1)[1]
        self.assertNotIn("localResponseSent = false", ended_part)
        self.assertIn("localResponseSent: !terminal && r.localResponseSent && !r.authFailed,", session)
        self.assertNotIn("localResponseSent: r.localResponseSent && !r.authFailed,", session)
        self.assertIn('let linkUp = !terminal && (r.linkState == "已就绪" || r.linkState == "本地已发送")', session)
        self.assertIn('let connecting = !terminal && r.linkState == "连接中"', session)
        self.assertIn("r.vehicleConfirmed = false", ended_part)
        # workflows mount source read-only per REVIEW 21:52
        for wf in workflows:
            self.assertIn('-v "$PWD":/src:ro -w /src', wf)

    def test_review_e16_e17(self):
        ble = (Path(__file__).resolve().parents[1] / "ios-spike/IccdBleClient.swift").read_text()
        framer = (Path(__file__).resolve().parents[1] / "ios-spike/IccdFramer.swift").read_text()
        session = (Path(__file__).resolve().parents[1] / "ios-spike/FieldSession.swift").read_text()
        # E16 notify diagnostics: fixed sources/subscribe/diag events; no raw bytes in temporary logs or short headerHex.
        for token in ("onNotifyDiag", "notifyRoundToken", "notifySource",
                      ".subscribeOK(source: source)",
                      ".subscribeFailed(source: source, domain: ns.domain, code: ns.code)",
                      ".received(source: source, length: data.count, parse: .complete)",
                      ".receiveFailed(source: source, domain: ns.domain, code: ns.code)"):
            self.assertIn(token, ble)
        self.assertNotIn("headerHex(data)", ble)
        self.assertIn("onNotifyDiag?(.subscribeRequested(source: notifySource(c)), notifyRoundToken)", ble)
        self.assertIn("onLog(FieldSession.notifyLogLine(source: source, length: data.count, parse: outcome))", ble)
        self.assertIn("onLog(FieldSession.notifyLogLine(source: source, length: data.count, parse: .complete))", ble)
        self.assertNotIn('onLog("分片已缓存', ble)
        self.assertNotIn('onLog("帧校验失败', ble)
        self.assertIn('guard raw.count >= 5 else { return "" }', framer)
        for token in ("enum NotifyParseOutcome", "struct NotifySourceDiag", "var notifyDiag: [NotifySourceDiag]?",
                      "func noteNotify(_ event: NotifyDiagEvent, roundToken: String? = nil)",
                      "var currentRoundId: String?", "通知诊断 \\(d.source): \\(status)", "收到但含义未知",
                      "订阅后未收到", "未订阅", "接收错误", "请求订阅后未收到结果", "请求未返回",
                      "static func notifyLogLine(source: String, length: Int, parse: NotifyParseOutcome) -> String",
                      "subscribeRequested", "firstParsed", "firstBuffered", "firstFailed"):
            self.assertIn(token, session)
        self.assertIn("client.onNotifyDiag = { [weak self] event, token in self?.field.noteNotify(event, roundToken: token) }", SOURCE)
        self.assertIn("client.notifyRoundToken = field.currentRoundId", SOURCE)
        self.assertIn('append("收到 ICCE 完整帧 msg=', SOURCE)
        self.assertIn('onLog("FFE1 状态 \\(String(format: "%02x", data[0]))")', ble)
        self.assertNotIn("收到 ICCE 帧 flags=", SOURCE)
        self.assertIn("「取消连接 / 断开连接」只结束本次连接尝试并重置尝试计数", SOURCE)
        # E17 userStop keeps historical localResponseSent; live snapshot still terminal-zeroed; asyncFailure still revokes.
        ustart = session.index("func userStop()")
        uend = session.index("func cancelRound()", ustart)
        stop_body = session[ustart:uend]
        self.assertNotIn("localResponseSent = false", stop_body)
        self.assertIn("E17", stop_body)
        stopdisc_start = session.index("if rr.userStopRequested {")
        stopdisc_end = session.index("if wasTerminal {", stopdisc_start)
        self.assertNotIn("localResponseSent = false", session[stopdisc_start:stopdisc_end])
        self.assertIn("E17", session[stopdisc_start:stopdisc_end])
        async_part = session[session.index("func asyncFailure"):session.index("func deadline()")]
        self.assertIn("rr.localResponseSent = false", async_part)
        # setOffline is not called in production; network stays unknown by default.
        self.assertNotIn("setOffline(", SOURCE)

    def test_review_e18_pairing_code(self):
        base = Path(__file__).resolve().parents[1]
        pairing = (base / "ios-spike/PairingCode.swift").read_text()
        ble = (base / "ios-spike/IccdBleClient.swift").read_text()
        scanner = (base / "ios-spike/BlePresenceScanner.swift").read_text()
        diag = (base / "ios-spike/FieldDiagnosticsView.swift").read_text()
        session = (base / "ios-spike/FieldSession.swift").read_text()
        workflow = (base / ".github/workflows/offline-cases.yml").read_text()
        project = (base / "project.yml").read_text()
        # E18 official AlgorithmUtil reproduction
        for token in ("enum PairingCode", "static func sha256(_ input: [UInt8]) -> [UInt8]",
                      "static func generateDF(suffix: String) -> [UInt8]",
                      "Array(suffix.utf8.reversed())", "static func xorByteArray",
                      "static func generatePairCode(rnd: [UInt8], df: [UInt8]) -> Int?",
                      "raw % 1_000_000", "if code < 100_000 { code += 100_000 }",
                      "static func broadcastRandom(manufacturerData: Data?) -> [UInt8]?",
                      "if bytes.count == 5 { return Array(bytes.prefix(4)) }",
                      "bytes.count == 7, bytes[0] == 6, bytes[1] == 0xFF",
                      "static func pairingCode(vin: String, manufacturerData: Data?) -> Int?",
                      "static func displayText(_ code: Int) -> String"):
            self.assertIn(token, pairing)
        # Scanner passes manufacturerData; model computes in memory only and displays on guide page
        self.assertIn("CBAdvertisementDataManufacturerDataKey", scanner)
        self.assertIn("onTargetSeen: (CBPeripheral, String, Int, Data?) -> Void", scanner)
        self.assertIn("onTargetSeen(peripheral, name, RSSI.intValue, manufacturer)", scanner)
        self.assertIn("var onPairingCodeHint: (() -> Void)?", ble)
        self.assertIn('if source == "FFE1", data.count == 1 {', ble)
        self.assertIn('if data[0] == 0x20 { onPairingCodeHint?() }', ble)
        self.assertIn("client.onPairingCodeHint = { [weak self] in self?.refreshPairingCode() }", SOURCE)
        self.assertIn("PairingCode.pairingCode(vin: normalizedVIN, manufacturerData: mfg)", SOURCE)
        self.assertIn("PairingCode.displayText(value)", SOURCE)
        self.assertIn("private func refreshPairingCode()", SOURCE)
        self.assertIn("@Published private(set) var computedPairingCode: String?", SOURCE)
        self.assertIn("Text(code).font(.system(size: 46, weight: .bold, design: .monospaced))", SOURCE)
        self.assertIn("本机计算的配对码（默认遮挡，仅屏幕临时显示，不写日志/摘要/磁盘）", SOURCE)
        # E18 fix 1: guide + diagnostics share one policy/record text; old contradictory diagnostic wording removed
        self.assertIn("static let policy =", pairing)
        self.assertIn("若出现 iOS 系统配对弹窗：核对数字一致或系统直接确认时，可按系统提示确认一次", pairing)
        self.assertIn("只手动输入系统或车机明确显示的本次码一次（App 不读取、不代填、不自动输入、不猜码）", pairing)
        self.assertIn("出现替换/解绑/覆盖提示立即取消并停止；失败或码失效不重试", pairing)
        self.assertIn("本轮结束后在下方「弹窗目视补充」记录弹窗类型", pairing)
        self.assertIn("「已手动确认」「已输入一次」「取消未输入」", pairing)
        self.assertIn("PairingNotice.policy + PairingNotice.record", SOURCE)
        self.assertIn("PairingNotice.policy + PairingNotice.record", diag)
        self.assertNotIn("不猜码、不输入", diag)
        self.assertNotIn("先取消并停止", diag)
        self.assertNotIn("先取消并停止", SOURCE)
        # E18 fix 2: record actual manual actions without digits
        for token in ('("outcome", "confirmed", "已手动确认")', '("outcome", "entered", "已手动输入配对码一次")'):
            self.assertIn(token, session)
        self.assertIn('Button("已手动确认") { model.notePairingDetail(kind: "outcome", token: "confirmed") }', diag)
        self.assertIn('Button("已输入一次") { model.notePairingDetail(kind: "outcome", token: "entered") }', diag)
        self.assertIn("本轮实际操作（仅选固定类别，不收数字）", diag)
        # E18 fix 3: masked by default, explicit 15s reveal, privacySensitive, no digits in accessibility, background cover
        self.assertIn('Text("••••••")', SOURCE)
        self.assertIn("@State private var pairingCodeRevealed = false", SOURCE)
        self.assertIn("@State private var pairingCodeHideTask: Task<Void, Never>?", SOURCE)
        self.assertIn("@Environment(\\.scenePhase) private var scenePhase", SOURCE)
        self.assertIn('if pairingCodeRevealed && scenePhase != .background {', SOURCE)
        self.assertIn('Button(pairingCodeRevealed ? "隐藏配对码" : "显示配对码（15 秒后自动隐藏）")', SOURCE)
        self.assertIn("private func togglePairingCodeReveal()", SOURCE)
        self.assertIn("Task.sleep(nanoseconds: 15_000_000_000)", SOURCE)
        self.assertIn("private func hidePairingCodeNow()", SOURCE)
        self.assertIn("if phase == .background { hidePairingCodeNow() }", SOURCE)
        self.assertIn(".onChange(of: model.computedPairingCode) { _, _ in hidePairingCodeNow() }", SOURCE)
        self.assertIn(".onDisappear {\n            hidePairingCodeNow()", SOURCE)
        self.assertIn("if scenePhase == .background {", SOURCE)
        self.assertIn("RisingKey 已进入后台，敏感内容已遮挡", SOURCE)
        self.assertIn(".accessibilityLabel(\"六位配对码已显示在屏幕，不会自动朗读\")", SOURCE)
        self.assertIn(".accessibilityLabel(\"配对码已遮挡\")", SOURCE)
        self.assertNotIn("code.map { String($0) }.joined", SOURCE)
        self.assertNotIn("accessibilityLabel(\"本机计算的配对码", SOURCE)
        self.assertIn(".privacySensitive()\n                            Button(pairingCodeRevealed", SOURCE)
        self.assertIn("static let codePrivacy =", pairing)
        self.assertIn("默认用圆点遮挡", pairing)
        self.assertIn("点按「显示配对码」后显示 15 秒并自动隐藏", pairing)
        self.assertIn("进入后台、离开页面或换轮立即遮挡", pairing)
        self.assertIn("不自动朗读数字", pairing)
        # Pairing code must never enter FieldSession summary/log/persistence or be logged by app
        self.assertNotIn("computedPairingCode", session)
        self.assertNotIn("PairingCode", session)
        self.assertNotIn("PairingCode", diag)
        self.assertNotRegex(SOURCE, r"append\([^\n]*computedPairingCode")
        self.assertNotRegex(SOURCE, r"append\([^\n]*PairingCode")
        # checks wired into offline CI and prebuild
        self.assertIn("cat ios-spike/PairingCode.swift Tests/PairingChecks.swift > /tmp/pairing-main.swift && swift /tmp/pairing-main.swift", workflow)
        self.assertIn("cat ios-spike/PairingCode.swift Tests/PairingChecks.swift | xcrun --sdk macosx swift -", project)
        self.assertTrue((base / "Tests/PairingChecks.swift").is_file())

    def test_review_handshake_keyid_long_tlv(self):
        base = Path(__file__).resolve().parents[1]
        hs = (base / "ios-spike/IccdHandshake.swift").read_text()
        self.assertIn("static func buildGetProcessDataResponse(keyId: String, prnd: Data,", hs)
        self.assertIn("krHex: String, s1: Data) throws -> Data {", hs)
        self.assertIn("keyId.count % 2 == 0, keyId.allSatisfy({ $0.isHexDigit }), let decoded = Data(hexStr: keyId)", hs)
        self.assertIn("keyIdBytes = decoded", hs)
        self.assertIn("let longKR = kr.count > 127", hs)
        self.assertIn("Data([0x9F, 0x05, 0x81, UInt8(kr.count)]) + kr", hs)
        self.assertIn("Data([0x77, 0x81, UInt8(inner.count)]) + inner", hs)
        self.assertIn("tail.count > 127 ? Data([0x01, 0x81, UInt8(tail.count)]) : Data([0x01, UInt8(tail.count)])", hs)
        self.assertIn("guard keyIdBytes.count <= 127, kr.count <= 255, s1.count <= 127 else { throw IccdError.noSessionKey }", hs)
        self.assertIn("guard inner.count <= 255 else { throw IccdError.noSessionKey }", hs)
        self.assertIn("guard tail.count <= 255 else { throw IccdError.noSessionKey }", hs)
        self.assertIn("let payload = try Self.buildGetProcessDataResponse(keyId: keyId, prnd: prnd, krHex: krHex, s1: s1)", hs)
        # 0.67: official getK2 AESUtils(data, iv=zero16, key=ks)
        self.assertIn("let zeroIV = Data(repeating: 0, count: 16)", hs)
        self.assertIn("CryptoUtils.aesCBCCryptICCE(vrnd + prnd, key: ks, iv: zeroIV, encrypt: true)", hs)
        self.assertNotIn("CryptoUtils.aesCBCCryptICCE(vrnd + prnd, key: zeroKey, iv: ks, encrypt: true)", hs)

    def test_review_raw_diag(self):
        base = Path(__file__).resolve().parents[1]
        ble = (base / "ios-spike/IccdBleClient.swift").read_text()
        diag = (base / "ios-spike/FieldDiagnosticsView.swift").read_text()
        self.assertIn("var onRawDiag: ((String) -> Void)?", ble)
        self.assertIn('onRawDiag?("RX \\(source) len=\\(data.count) hex=\\(data.hexString)")', ble)
        self.assertIn('onRawDiag?("TX msg=\\(msgId) cmd=\\(cmdId) frames=\\(frames.map { $0.hexString }.joined(separator: " "))")', ble)
        self.assertIn("RisingKeyRawDiag.log", SOURCE)
        self.assertIn("client.onRawDiag = { [weak self] line in self?.recordRawDiag(line) }", SOURCE)
        self.assertIn("func recordRawDiag(_ line: String)", SOURCE)
        self.assertIn("rawNotifyText", SOURCE)
        self.assertIn("原始收发诊断（仅本机，不进安全摘要）", diag)
        self.assertIn("复制原始收发诊断", diag)
        self.assertIn("保存 / 分享原始收发诊断", diag)
        session = (base / "ios-spike/FieldSession.swift").read_text()
        self.assertNotIn("rawNotifyText", session)
        self.assertNotIn("onRawDiag", session)

    def test_review_icce_version_response(self):
        base = Path(__file__).resolve().parents[1]
        cmds = (base / "ios-spike/IccdCommands.swift").read_text()
        self.assertIn("static func icceVersionResponse()", cmds)
        self.assertIn('let apdu = Data([0x00, 0x01, 0x00]) + IccdFramer.tlv(tag: 0x01, hex: "0100")', cmds)
        self.assertIn("return (0x02, 0x08, apdu, false, false)", cmds)
        self.assertIn("if payload.count >= 2, payload[0] == 0x02, payload[1] == 0x08 {", SOURCE)
        self.assertIn('field.noteProtocol("icceVersionRequest", detail: "msg=2/8")', SOURCE)
        self.assertIn('field.noteProtocol("icceVersionResponseSent", detail: "msg=2/8")', SOURCE)
        self.assertIn('append("已回发 ICCE 版本响应")', SOURCE)
        self.assertIn("let r = IccdCommands.icceVersionResponse()", SOURCE)
        # 0.68: encrypted single-frame decrypt + 03/02 stats auth notify ack
        ble = (base / "ios-spike/IccdBleClient.swift").read_text()
        cmds = (base / "ios-spike/IccdCommands.swift").read_text()
        session = (base / "ios-spike/FieldSession.swift").read_text()
        self.assertIn("if flags & IccdFramer.Flags.encrypted != 0,", ble)
        self.assertIn("let plain = try? CryptoUtils.aesCBCCryptICCE(payload, key: key, iv: iv, encrypt: false)", ble)
        self.assertIn("static func carStatsAck(kind: UInt8)", cmds)
        self.assertIn("let tlv = Data([0x00, 0x01, 0x00, kind, 0x01, 0x00])", cmds)
        self.assertIn("return (0x03, 0x02, tlv, kind != 0x03, false)", cmds)
        self.assertIn("if payload.count >= 4, payload[0] == 0x03, payload[1] == 0x02 {", SOURCE)
        self.assertIn("field.noteCarAuthNotify(ok: valueHex == \"00\", valueHex: valueHex)", SOURCE)
        self.assertIn("func noteCarAuthNotify(ok: Bool, valueHex: String)", session)
        self.assertIn('lines.append("车端认证通知: \\(auth) · 车辆确认与车控仍未知")', session)
        # 0.72: 02/06 terminal info response using auxiliaryInfo / calibration data
        self.assertIn("if payload.count >= 4, payload[0] == 0x02, payload[1] == 0x06 {", SOURCE)
        self.assertIn('field.noteProtocol("carInfoRequest", detail: "msg=2/6 type=\\(tag) ask030100=\\(askTerminal ? "yes" : "no")")', SOURCE)
        self.assertNotIn("收到车端移动终端信息请求（无标定/个性化数据", SOURCE)
        aux = (base / "ios-spike/AuxiliaryInfo.swift").read_text()
        self.assertIn("struct AuxiliaryInfo: Equatable", aux)
        self.assertIn("static func fromKeyResponse(body: String, keyId: String, vin: String) -> AuxiliaryInfo?", aux)
        self.assertIn("static func fromCalibrationResponse(body: String, base: AuxiliaryInfo?) -> AuxiliaryInfo?", aux)
        self.assertIn("var mobileTerminalMissingReason: String?", aux)
        self.assertIn("var mobileTerminalBody: Data?", aux)
        self.assertIn("static func isExtraCalibrationRequest(_ valueHex: String) -> Bool", aux)
        self.assertIn("static func mobileTerminalResponse(_ info: AuxiliaryInfo)", cmds)
        self.assertIn("let tlv = Data([0x00, 0x01, 0x00, 0x01, UInt8(body.count)]) + body", cmds)
        self.assertIn("static func extraCalibrationResponse(_ info: AuxiliaryInfo)", cmds)
        self.assertIn("let tlv = Data([0x00, 0x01, 0x00, 0x04, UInt8(body.count)]) + body", cmds)
        api = (base / "ios-spike/RisingKeyAPI.swift").read_text()
        self.assertIn("func generateBleCalibration(vin: String, payload: [String: Any]) async throws -> Response", api)
        self.assertIn('path: "car/btk/generate", query: ["vin": vin]', api)
        self.assertIn("private var auxiliaryInfo: AuxiliaryInfo?", SOURCE)
        self.assertIn("private func handleLoadedAuxiliary(_ base: AuxiliaryInfo?, vin: String, keyId: String, session: RisingKeyAPI)", SOURCE)
        self.assertIn("private func startCalibrationFetch(vin: String, keyId: String, base: AuxiliaryInfo?, session: RisingKeyAPI)", SOURCE)
        self.assertIn("let baseAux = AuxiliaryInfo.fromKeyResponse(body: r.body, keyId: keyId, vin: vin)", SOURCE)
        self.assertIn("let baseAux = AuxiliaryInfo.fromKeyResponse(body: r.body, keyId: id, vin: startVin)", SOURCE)
        self.assertIn('field.noteProtocol("auxiliaryInfoLoaded", detail: ready ? "base=ready" : "base=partial")', SOURCE)
        self.assertIn('field.noteProtocol("calibrationGenerate", detail: "model=\\(candidate.token) ok=ready")', SOURCE)
        # 0.73: car-side passive entry advertising + expanded diagnostics for both routes
        yml = (base / "project.yml").read_text()
        self.assertIn("UIBackgroundModes: [bluetooth-central, bluetooth-peripheral, location]", yml)
        self.assertIn("CBPeripheralManagerDelegate", ble)
        self.assertIn("func startRangingAdvertise(localName: String)", ble)
        self.assertIn('let service = CBUUID(string: "0000FFFD-0000-1000-8000-00805f9b34fb")', ble)
        self.assertIn("CBAdvertisementDataLocalNameKey", ble)
        self.assertIn("func peripheralManagerDidStartAdvertising(_ peripheral: CBPeripheralManager, error: Error?)", ble)
        self.assertIn('onRawDiag?("ADV started service=FFFD")', ble)
        self.assertIn("stopRangingAdvertise()", ble)
        self.assertIn("var onRangingAdvertise: ((String) -> Void)?", ble)
        self.assertIn("iccd.startRangingAdvertise(localName: UIDevice.current.name)", SOURCE)
        self.assertIn("client.onRangingAdvertise = { [weak self] event in", SOURCE)
        self.assertIn('field.noteProtocol("rangingAdvertiseRequested", detail: "msg=2/1")', SOURCE)
        self.assertIn('field.noteProtocol("rangingAdvertiseStarted", detail: "service=FFFD")', SOURCE)
        self.assertIn('field.noteProtocol("rangingAdvertiseFailed", detail: "stage=start")', SOURCE)
        self.assertIn('field.noteProtocol("rangingAdvertiseStopped", detail: "service=FFFD")', SOURCE)
        self.assertIn("车端测距广播（02/01 触发）", SOURCE)
        self.assertIn('Button(quickLogCopied ? "已复制最近日志" : "复制最近日志")', SOURCE)
        self.assertIn("model.logs.prefix(120).joined(separator: \"\\n\")", SOURCE)
        self.assertIn('recordRawDiag("RSSI adv=\\(rssi) hits=\\(hits) bg=\\(inBackground ? 1 : 0) fresh=\\(targetFresh ? 1 : 0)")', SOURCE)
        self.assertIn('let candidates: [(brand: String, model: String, token: String)] = [', SOURCE)
        self.assertIn('(brand: "iPhone", model: "iPhone14,5", token: "known13")', SOURCE)
        self.assertIn('(brand: "iPhone", model: "iPhone15,4", token: "fallback15")', SOURCE)
        self.assertIn('(brand: "iPhone", model: "iPhone16,1", token: "official15Pro")', SOURCE)
        # 0.76: RTC/whitelist 03/04 + 03/05 and status 08/kind4 logging, extra calibration Supp merge
        self.assertIn("static func rtcResSync(type: UInt8)", cmds)
        self.assertIn("let tlv = Data([0x00, 0x01, 0x00, 0x01, 0x03, type, 0x01, 0x00])", cmds)
        self.assertIn("static func rtcResAsync(type: UInt8, signatureHex: String)", cmds)
        self.assertIn("let tlv = Data([0x01, UInt8(inner.count)]) + inner", cmds)
        self.assertIn("if payload.count >= 4, payload[0] == 0x03, payload[1] == 0x04 {", SOURCE)
        self.assertIn("private func requestRtcAsync(type: UInt8, rndHex: String, client: IccdBleClient)", SOURCE)
        self.assertIn('field.noteProtocol("rtcRequest", detail: "type=\\(type)")', SOURCE)
        self.assertIn('field.noteProtocol("rtcSyncAckSent", detail: "type=\\(type)")', SOURCE)
        self.assertIn('field.noteProtocol("rtcAsyncSent", detail: "type=\\(type) src=\\(fallback ? "fallback" : "cloud")")', SOURCE)
        self.assertIn('field.noteProtocol("rtcAsyncFailed", detail: "type=\\(type)")', SOURCE)
        self.assertIn("let inner = IccdFramer.parseTLV(Data(first.value))", SOURCE)
        self.assertIn('field.noteProtocol("carStatusDisconnect", detail: "msg=3/2 value=08")', SOURCE)
        self.assertIn('field.noteProtocol("carStatusData", detail: "kind=4")', SOURCE)
        self.assertIn("for profile in profiles { result.fillMissing(from: profile) }", aux)
        self.assertIn("if let direct { result.fillMissing(from: direct) }", aux)
        # 0.77: RKE 02/04 response with flags=0x18 (isRequest bit) accepted, real challenge parsing
        rke_src = (base / "ios-spike/RKEFlow.swift").read_text()
        self.assertNotIn("guard flags & IccdFramer.Flags.isRequest == 0 else { return false }", rke_src)
        self.assertIn("实车 02/04 响应 flags=0x18 也带 isRequest 位", rke_src)
        rkechecks = (base / "Tests/RKEChecks.swift").read_text()
        self.assertIn("let realChallenge = Data([2, 4, 0, 1, 0, 1, 4, 0x95, 0xE3, 0x28, 0x83])", rkechecks)
        self.assertIn("IccdFramer.Flags.encrypted | IccdFramer.Flags.isRequest", rkechecks)
        self.assertNotIn('candidates.append((brand: "Apple", model: "iPhone17,1", token: "device"))', SOURCE)
        self.assertIn("if let info = auxiliaryInfo, let r = IccdCommands.mobileTerminalResponse(info) {", SOURCE)
        self.assertIn('field.noteProtocol("mobileTerminalInfoSent", detail: "type=030100")', SOURCE)
        self.assertIn('field.noteProtocol("mobileTerminalInfoMissing", detail: "reason=\\(reason)")', SOURCE)
        self.assertIn("if let info = auxiliaryInfo, let r = IccdCommands.extraCalibrationResponse(info) {", SOURCE)
        self.assertIn('field.noteProtocol("extraCalibrationSent", detail: "type=extra")', SOURCE)
        self.assertIn('field.noteProtocol("extraCalibrationMissing", detail: "reason=\\(reason)")', SOURCE)
        self.assertIn('field.noteProtocol("carInfoRequestUnknown", detail: "type=\\(tag)")', SOURCE)
        self.assertIn('field.noteProtocol("auxiliaryState", detail: "state=\\(auxiliaryInfo?.mobileTerminalReady == true ? "ready" : "notReady") src=\\(auxiliaryInfo?.source ?? "none") model=\\(calibrationModelToken ?? "none") trace=\\(calibrationTrace)")', SOURCE)
        # 0.78: log every calibration model attempt and selected model token
        self.assertIn("private var calibrationModelToken: String?", SOURCE)
        self.assertIn("private var calibrationAttemptLog: [String] = []", SOURCE)
        self.assertIn('self.append("标定尝试 \\(step)/\\(candidates.count) model=\\(candidate.token)")', SOURCE)
        self.assertIn('let result = "\\(candidate.token):http=\\(r.status)"', SOURCE)
        self.assertIn('let result = "\\(candidate.token):partial=\\(reason)"', SOURCE)
        self.assertIn('let result = "\\(candidate.token):parse=fail"', SOURCE)
        self.assertIn('let result = "\\(candidate.token):error=\\(code)"', SOURCE)
        self.assertIn('self.append("标定资料已生成（model=\\(candidate.token)，仅本机安全保存）")', SOURCE)
        self.assertIn('self.append("标定资料生成失败（尝试记录 \\(trace)），保留现有基础数据")', SOURCE)
        # 0.79: stop calibration attempts on auth/risk/rate-limit/server/network errors; do not re-fetch for same key
        self.assertIn("private var calibratedKeyId: String?", SOURCE)
        self.assertIn("if calibratedKeyId == keyId, auxiliaryInfo?.mobileTerminalReady == true {", SOURCE)
        self.assertIn("field.noteProtocol(\"calibrationGenerate\", detail: \"reused model=\\(calibrationModelToken ?? \"none\")\")", SOURCE)
        self.assertIn("if r.status == 401 || r.status == 403 || r.status == 429 || (500...599).contains(r.status) {", SOURCE)
        self.assertIn('self.append("标定尝试因 HTTP \\(r.status) 停止后续机型")', SOURCE)
        self.assertIn("if error is URLError {", SOURCE)
        self.assertIn('self.append("标定尝试因网络错误停止后续机型")', SOURCE)
        self.assertIn("self.calibratedKeyId = keyId", SOURCE)
        # 0.80: slice-safe parseTLV (fix 0.79 crash on 03/04 nested TLV)
        framer = (base / "ios-spike/IccdFramer.swift").read_text()
        self.assertIn("var i = data.startIndex", framer)
        self.assertIn("while i + 2 <= data.endIndex {", framer)
        self.assertIn("Data(data[valueStart..<valueEnd])", framer)
        framer_checks = (base / "Tests/FramerChecks.swift").read_text()
        self.assertIn("let nestedTLV = Data([0x01, 0x06, 0x03, 0x04, 0xD3, 0x6A, 0x11, 0x23])", framer_checks)
        self.assertIn("let sliceFields = IccdFramer.parseTLV(dataSlice)", framer_checks)
        # 0.81: one-tap scan + auto ICCE connect with remembered vehicle suffix
        self.assertIn("func oneTapScanConnect()", SOURCE)
        self.assertIn("func rememberConfirmedSuffix(_ picked: String)", SOURCE)
        self.assertIn('private static let lastConfirmedSuffixKey = "lastConfirmedSuffix"', SOURCE)
        self.assertIn('Button("一键扫描并连接 ICCE（自动）") { model.oneTapScanConnect() }', SOURCE)
        self.assertIn('self.append("一键连接：已命中本车广播，自动连接 ICCE")', SOURCE)
        self.assertIn("model.rememberConfirmedSuffix(picked)", SOURCE)
        self.assertIn("private var autoConnectTask: Task<Void, Never>?", SOURCE)
        self.assertIn("calibrationTask?.cancel()", SOURCE)
        # 0.82: passive loop - auto disconnect/reconnect ICCE after away then approach
        rearm = (base / "ios-spike/RearmPolicy.swift").read_text()
        self.assertIn("struct RearmPolicy", rearm)
        self.assertIn("mutating func observe(rssi: Int, at now: TimeInterval) -> Event?", rearm)
        self.assertIn("mutating func forceAway() -> Event?", rearm)
        self.assertIn("farThreshold: Int = -80, nearThreshold: Int = -66, farHold: TimeInterval = 6", rearm)
        self.assertIn("nearHold: TimeInterval = 1.5", rearm)
        self.assertIn("@Published var autoRearmEnabled = false", SOURCE)
        self.assertIn("@Published private(set) var autoRearmStatus = \"未启用\"", SOURCE)
        self.assertIn("private var autoRearmEligible: Bool", SOURCE)
        self.assertIn("&& connectionRangingStarted && !rkeBusy && !rkeActionUsed", SOURCE)
        self.assertIn("func observeAutoRearm(rssi: Int)", SOURCE)
        self.assertIn("func performAutoRearm()", SOURCE)
        self.assertIn("iccd.disconnectForReconnect(notifyingVehicle: notifyVehicle) { [weak self] in", SOURCE)
        self.assertIn("self?.finishAutoRearmDisconnect(token: token, count: n)", SOURCE)
        self.assertIn("field.noteProtocol(\"autoRearmStart\", detail: \"n=\\(n)\")", SOURCE)
        self.assertIn("field.noteProtocol(\"autoRearmConnect\", detail: \"n=\\(count)\")", SOURCE)
        self.assertIn("field.noteProtocol(\"autoRearmAway\", detail: \"farHold=6s\")", SOURCE)
        self.assertIn("field.noteProtocol(\"autoRearmNear\", detail: \"nearHold=1.5s\")", SOURCE)
        self.assertIn("private static let maxAutoRearmsPerRound = 12", SOURCE)
        self.assertIn("func disconnectForReconnect(notifyingVehicle: Bool = false, _ completion: @escaping () -> Void)", ble)
        self.assertIn("if cancelCompletion != nil { finishCancel(); return }", ble)
        self.assertIn("private func finishCancel()", ble)
        self.assertIn("observeAutoRearm(rssi: rssi)", SOURCE)
        self.assertIn("if let last = lastRearmSampleAt, now - last > 15, let event = rearm.forceAway() {", SOURCE)
        self.assertIn('Toggle("无感循环（实验兜底）：走远再返回时自动重连 ICCE", isOn: $model.autoRearmEnabled)', SOURCE)
        self.assertIn('Text("无感循环状态：\\(model.autoRearmStatus)")', SOURCE)
        self.assertIn("使用过 RKE 动作后本轮不再自动重连", SOURCE)
        rearm_checks = (base / "Tests/RearmChecks.swift").read_text()
        self.assertIn("sustained far emits exactly one away", rearm_checks)
        self.assertIn("sustained near after away emits one approach", rearm_checks)
        self.assertIn("approach after forceAway", rearm_checks)
        # 0.83: official UAES SDK 03/01 motion status reporting (APP_MOVE 05 / APP_STOP_MOVE 04 every 5s)
        appstatus = (base / "ios-spike/AppStatusPolicy.swift").read_text()
        self.assertIn("struct AppStatusPolicy", appstatus)
        self.assertIn("static let reportInterval: TimeInterval = 5", appstatus)
        self.assertIn("static func status(userAccelerationX x: Double, y: Double, z: Double) -> Status", appstatus)
        self.assertIn("if floor(ax) == 0 && floor(ay) == 0 && floor(az) == 0 { return .stopMove }", appstatus)
        self.assertIn("case stopMove = \"04\"", appstatus)
        self.assertIn("case move = \"05\"", appstatus)
        self.assertIn("import CoreMotion", SOURCE)
        self.assertIn("private let motionManager = CMMotionManager()", SOURCE)
        self.assertIn("private func startMotionReporting()", SOURCE)
        self.assertIn("private func stopMotionReporting()", SOURCE)
        self.assertIn("private func maybeSendAppStatus()", SOURCE)
        self.assertIn("startDeviceMotionUpdates(to: .main)", SOURCE)
        self.assertIn("let value: UInt8 = status == .move ? 0x05 : 0x04", SOURCE)
        self.assertIn("field.noteProtocol(\"appStatusSent\", detail: \"status=\\(status == .move ? \"move\" : \"stop\")\")", SOURCE)
        self.assertIn("static func appStatusNotify(_ status: UInt8) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)", cmds)
        self.assertIn("return (0x03, 0x01, tlv, true, true, true)", cmds)
        self.assertIn('Text("03/01 运动状态上报（原厂逻辑）：\\(model.appStatusText)")', SOURCE)
        appstatus_checks = (base / "Tests/AppStatusChecks.swift").read_text()
        self.assertIn("1 m/s^2 on x is move", appstatus_checks)
        self.assertIn("due at 5s", appstatus_checks)
        # 0.83 (94): official APP_BLE_DISCONNECT(03) sent before local GATT disconnect
        self.assertIn("func disconnect(notifyingVehicle: Bool = false)", ble)
        self.assertIn("private func sendAppBleDisconnectIfPossible() -> Bool", ble)
        self.assertIn("let cmd = IccdCommands.appStatusNotify(0x03)", ble)
        self.assertIn("private var pendingAppDisconnectGeneration = 0", ble)
        self.assertIn("private func noteBleDisconnectAppStatus() -> Bool", SOURCE)
        self.assertIn("field.noteProtocol(\"appStatusSent\", detail: \"status=disconnect\")", SOURCE)
        self.assertIn("iccd?.disconnect(notifyingVehicle: notifyVehicle)", SOURCE)
        self.assertIn("iccd.disconnectForReconnect(notifyingVehicle: notifyVehicle) { [weak self] in", SOURCE)
        # 0.86: persistent passive mode + Keychain key restore + CoreBluetooth state restoration + official personalized setting
        passive = (base / "ios-spike/PassivePolicy.swift").read_text()
        self.assertIn("struct PassivePolicy", passive)
        self.assertIn("static let maxConsecutiveFailures = 3", passive)
        self.assertIn("static func shouldConnect(", passive)
        self.assertIn("static func canRestartRound(", passive)
        vault = (base / "ios-spike/KeyVault.swift").read_text()
        self.assertIn("enum KeyVault", vault)
        self.assertIn("struct Record: Codable, Equatable", vault)
        self.assertIn("kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly", vault)
        self.assertIn("static func save(_ record: Record)", vault)
        self.assertIn("static func clear()", vault)
        self.assertIn("static let shared = PresenceModel()", SOURCE)
        self.assertIn("@Published private(set) var passiveEnabled", SOURCE)
        self.assertIn("private static let passiveEnabledKey = \"passive.enabled\"", SOURCE)
        self.assertIn("func bootPassiveRuntime()", SOURCE)
        self.assertIn("func setPassiveEnabled(_ enabled: Bool)", SOURCE)
        self.assertIn("private func restoreKeyVaultIfPossible()", SOURCE)
        self.assertIn("private func persistKeyVault()", SOURCE)
        self.assertIn("private func passiveTick()", SOURCE)
        self.assertIn("private func restartPassiveRound()", SOURCE)
        self.assertIn("private func sendPersonalizedIfPossible()", SOURCE)
        self.assertIn("KeyVault.clear()", SOURCE)
        self.assertIn("KeyVault.save(KeyVault.Record", SOURCE)
        self.assertIn("static func personalizedRequest(", cmds)
        self.assertIn("return (0x80, 0x10, tlv, true, true, false)", cmds)
        self.assertIn("if kind == 0x02 && valueHex == \"00\" { sendPersonalizedIfPossible() }", SOURCE)
        self.assertIn('Button("启动常驻无感") { model.setPassiveEnabled(true) }', SOURCE)
        self.assertIn("RESTORE icce peripherals=", ble)
        self.assertIn("系统恢复 ICCE 旧连接，取消后等待重新认证", ble)
        delegate = (base / "ios-spike/GarageShortcuts.swift").read_text()
        self.assertIn("didFinishLaunchingWithOptions", delegate)
        self.assertIn("PresenceModel.shared.bootPassiveRuntime()", delegate)
        panel = (base / "ios-spike/SnapshotPanel.swift").read_text()
        self.assertIn("PresenceModel.shared", panel)
        self.assertIn(".task { model.bootPassiveRuntime() }", panel)
        passive_checks = (base / "Tests/PassiveChecks.swift").read_text()
        self.assertIn("third failure stops automatic retries", passive_checks)
        project = (base / "project.yml").read_text()
        self.assertIn('CFBundleShortVersionString: "0.88"', project)
        self.assertIn('CFBundleVersion: "97"', project)
        self.assertIn("ios-spike/PassivePolicy.swift Tests/PassiveChecks.swift", project)
        # 0.87: connected-RSSI rearm + known-peripheral pending connect for locked screen + hex personalizedData + raw diag tail fix
        self.assertIn("private var rearm = RearmPolicy(farThreshold: -80, nearThreshold: -70, gapReset: 6.0)", SOURCE)
        self.assertIn('private static let knownPeripheralKey = "passive.peripheralID"', SOURCE)
        self.assertIn("client.onConnectionRSSI = { [weak self] rssi in self?.handleConnectionRSSI(rssi) }", SOURCE)
        self.assertIn("private func handleConnectionRSSI(_ rssi: Int)", SOURCE)
        self.assertIn('recordRawDiag("RSSI conn=\\(rssi) bg=\\(inBackground ? 1 : 0) link=1")', SOURCE)
        self.assertIn("requestConnectionRSSIIfNeeded(force: true)", SOURCE)
        self.assertIn("requestConnectionRSSIIfNeeded()", SOURCE)
        self.assertIn("private func connectIccdByKnownPeripheral()", SOURCE)
        self.assertIn("client.connect(peripheralID: identifier, timeout: nil)", SOURCE)
        self.assertIn("connectIccdByKnownPeripheral()", SOURCE)
        self.assertIn("autoRearmDisconnecting", SOURCE)
        self.assertIn("let hasKnown = knownPeripheralID != nil", SOURCE)
        self.assertIn("guard let cmd = IccdCommands.personalizedRequest(bits) else {", SOURCE)
        self.assertIn("static func binaryPersonalized(_ raw: String) -> String?", aux)
        self.assertIn("var personalizedDataText: String", aux)
        self.assertIn("guard let p = central.retrievePeripherals(withIdentifiers: [peripheralID]).first else {", ble)
        self.assertIn("func connect(peripheralID: UUID, timeout: TimeInterval? = 20) -> Bool", ble)
        self.assertIn("func requestConnectionRSSI()", ble)
        self.assertIn("func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?)", ble)
        self.assertIn("onConnectionRSSI?(RSSI.intValue)", ble)
        self.assertIn("rawNotifyText = String(rawNotifyText.suffix(400_000))", SOURCE)
        self.assertIn("走远后返回用已连接 RSSI 判定", SOURCE)
        self.assertNotIn("observeAutoRearm(rssi: rssi)\n        updateLiveActivity", SOURCE)
        # 0.88: state consistency fixes from review
        self.assertIn("func requestPassiveConnect(keyReady: Bool = true) -> Bool", session)
        self.assertIn("func beginConnectAttempt(keyReady: Bool, requireFreshTarget: Bool) -> Bool", session)
        self.assertIn("r.targetFresh || !requireFreshTarget", session)
        self.assertIn("guard field.requestPassiveConnect(keyReady: currentKeyReady) else", SOURCE)
        self.assertIn("let outcome = scanAttempt ? startIccdConnect() : connectIccdByKnownPeripheral()", SOURCE)
        self.assertIn("private enum PassiveConnectOutcome", SOURCE)
        self.assertIn("case .rejected:", SOURCE)
        self.assertIn("case .started, .failedToStart:", SOURCE)
        self.assertIn("passiveConnectRejected", SOURCE)
        self.assertIn("passiveLinkLost", SOURCE)
        self.assertIn("if passiveEnabled { markPassiveDisabled(reason: \"userDisconnect\") }", SOURCE)
        self.assertIn("guard !running, !connecting, !linkUp, !conflict else {", SOURCE)
        self.assertIn("if model.currentKeyReady && !model.running && !model.linkUp && !model.connecting {", SOURCE)
        self.assertIn("var passiveDisplayStatus: String", SOURCE)
        self.assertIn("Text(\"常驻无感：\\(model.passiveDisplayStatus)\")", SOURCE)
        self.assertIn("private func showPassiveQuotaPause()", SOURCE)
        self.assertIn('setPassiveStatus("已连接（等待车端认证）")', SOURCE)
        self.assertIn('setPassiveStatus("已连接（等待测距广播）")', SOURCE)
        self.assertIn('setPassiveStatus("已连接（无感就绪）")', SOURCE)
        self.assertIn('let businessReady = linkUp && fieldSnap.carAuthNotify?.hasPrefix("成功") == true && connectionRangingStarted', SOURCE)
        self.assertIn("var passiveHealthSummary: String", SOURCE)
        self.assertIn("func passiveHealthCheck(reason: String)", SOURCE)
        self.assertIn("private func passivePhaseToken(at now: Date = Date()) -> String", SOURCE)
        self.assertIn("passiveLoopRestart", SOURCE)
        self.assertIn("passiveStaleLink", SOURCE)
        self.assertIn("passiveNeedsFreshRound", SOURCE)
        self.assertIn("复制常驻健康摘要", SOURCE)
        self.assertIn("passiveLoopToken", SOURCE)
        snapshot_src = (base / "ios-spike/SnapshotPanel.swift").read_text()
        self.assertIn('model.passiveHealthCheck(reason: "foreground")', snapshot_src)
        self.assertIn('Text("常驻无感：\\(model.passiveDisplayStatus)")', snapshot_src)
        self.assertIn("model.passiveHealthOK", snapshot_src)
        offline_cases = (base / "Tests/OfflineCases.swift").read_text()
        self.assertIn("E18P", offline_cases)
        self.assertIn("E18P2", offline_cases)
        self.assertIn("requestPassiveConnect", offline_cases)
        # 0.69: 02/01 ranging response implemented
        self.assertIn("if payload.count >= 4, payload[0] == 0x02, payload[1] == 0x01 {", SOURCE)
        self.assertIn("let r = kind == 0x01 ? IccdCommands.rangingLocationResponse() : IccdCommands.rangingNotSupportResponse()", SOURCE)
        self.assertIn("static func rangingLocationResponse()", cmds)
        self.assertIn("return (0x02, 0x01, Data([0x00, 0x01, 0x00, 0x01, 0x01, 0x00]), false, false)", cmds)
        self.assertIn("static func rangingNotSupportResponse()", cmds)
        self.assertIn("return (0x02, 0x01, Data([0x00, 0x01, 0x03]), false, false)", cmds)
        self.assertIn('return "车端认证通知：\\(carAuth)；本地流程已完成，但车辆确认与车控授权仍未知（未发送任何 RKE/门锁动作）。"', SOURCE)
        # 0.70: foolproof guide dashboard, 120s observation timer, disabled RKE section, quick copy
        self.assertIn("@State private var authSuccessAt: Date?", SOURCE)
        self.assertIn("@State private var quickSummaryCopied = false", SOURCE)
        self.assertIn("private var guideHeadline: String", SOURCE)
        self.assertIn("private var guideInstruction: String", SOURCE)
        self.assertIn("TimelineView(.periodic(from: .now, by: 1))", SOURCE)
        self.assertIn("建议至少 120 秒", SOURCE)
        self.assertIn("达到 2 分钟", SOURCE)
        self.assertIn('Button(quickSummaryCopied ? "已复制安全摘要" : "复制安全摘要")', SOURCE)
        self.assertIn('Button(quickRawCopied ? "已复制原始诊断" : "复制原始诊断")', SOURCE)
        self.assertNotIn(".disabled(!model.canRKE || model.armed || model.probing)", SOURCE)
        # 0.71: controlled single-shot RKE test after car auth success
        self.assertIn("static func rkeChallenge(challengeType: UInt8 = 1) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)", cmds)
        self.assertIn("return (0x02, 0x04, tlv, true, true, false)", cmds)
        self.assertIn("static func rke(action: RKEAction, rnd: Data) -> (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)", cmds)
        self.assertIn("return (0x02, 0x03, tlv, true, true, true)", cmds)
        self.assertIn("static func rkeToken(_ action: RKEAction) -> String", cmds)
        self.assertIn("static func rkeLabel(_ action: RKEAction) -> String", cmds)
        rkeflow = (base / "ios-spike/RKEFlow.swift").read_text()
        self.assertIn("typealias Command = (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)", rkeflow)
        self.assertIn("case result(ok: Bool, valueHex: String)", rkeflow)
        self.assertIn("func expireResult()", rkeflow)
        self.assertIn("guard body.starts(with: [0x02, 0x03]) else { return false }", rkeflow)
        self.assertIn("RKE 本次连接已发送过动作，请重新连接后再试", rkeflow)
        self.assertIn("var onRKE: ((RKEFlow.Event) -> Void)?", ble)
        self.assertIn("isAsync: command.isAsync)", ble)
        self.assertIn("&& fieldSnap.carAuthNotify?.hasPrefix(\"成功\") == true", SOURCE)
        self.assertIn("private func handleRKEEvent(_ event: RKEFlow.Event)", SOURCE)
        self.assertIn("client.onRKE = { [weak self] event in", SOURCE)
        self.assertIn("field.noteProtocol(\"rkeChallengeOk\", detail: \"action=\\(IccdCommands.rkeToken(action))\")", SOURCE)
        self.assertIn("field.noteProtocol(\"rkeActionSent\", detail: IccdCommands.rkeToken(action))", SOURCE)
        self.assertIn("field.noteProtocol(\"rkeResult\", detail: ok ? \"value=ok\" : \"value=fail\")", SOURCE)
        self.assertIn("field.noteProtocol(\"rkeTimeout\", detail: \"stage=\\(stage)\")", SOURCE)
        self.assertIn("field.noteProtocol(\"rkeFailed\", detail: \"stage=\\(stage)\")", SOURCE)
        self.assertIn('DisclosureGroup("受控 RKE 单次测试（需车端认证成功；可选）")', SOURCE)
        self.assertIn('Toggle("我确认现场安全，允许发送一次 RKE 命令", isOn: $rkeConfirm)', SOURCE)
        self.assertIn('Button("仅 RKE 挑战（不动作）") { model.sendRkeChallenge() }', SOURCE)
        self.assertIn('Button("解锁一次") { model.sendRKE(.unlock) }', SOURCE)
        self.assertIn('Button("上锁一次") { model.sendRKE(.lock) }', SOURCE)
        self.assertIn(".disabled(!rkeConfirm || !model.canRKE || model.rkeBusy || model.rkeActionUsed)", SOURCE)
        self.assertIn('DisclosureGroup("手动车控实验（已禁用，请用引导页受控 RKE 测试）")', SOURCE)
        guide = SOURCE[SOURCE.index("struct UnlockGuideView"):]
        self.assertIn("每轮连接只允许发送一次门锁动作", guide)
        self.assertIn("onRawDiag?(\"RX-DEC len=\\(plain.count) hex=\\(plain.hexString)\")", ble)
        self.assertIn('field.noteProtocol("carStatsAckSent", detail: "kind=\\(kind)")', SOURCE)
        self.assertIn("let ack = IccdCommands.carStatsAck(kind: kind)", SOURCE)

    def test_cleanup(self):
        self.ordered("clearLogin", "countdown?.cancel()", "countdown = nil", "secondsLeft = 0",
                     "clearKey()", "stage = .idle", 'vcode = ""', "api = RisingKeyAPI(")
        self.ordered("clearKey", 'api.session.keyId = ""', 'api.session.vin = ""', "clearHandshake()")
        self.ordered("clearHandshake", "handshake = nil", "keySession.k2 = nil", "keySession.iv = nil")


if __name__ == "__main__":
    unittest.main()
