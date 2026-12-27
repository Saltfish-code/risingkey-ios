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
        self.ordered("run", "defer { busy = false }", "try await work()",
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
        self.ordered("downloadKey", "clearHandshake()", "try await api.downloadKey", "guard let key",
                     "api.session.keyId = id", "handshake = IccdHandshake")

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
        # B03: local completion only after the response send succeeds; failure clears it.
        send = SOURCE.find("try iccd.send(msgId: 0x01, cmdId: 0x01, tlv: result.payload")
        done = SOURCE.find("if result.done { self.authDone = true }")
        self.assertTrue(0 < send < done)
        self.assertIn('} catch {\n                        self.authDone = false\n                        self.append("ICCE 认证失败', SOURCE)
        self.ordered("disconnect", "authDone = false", "iccd?.disconnect()")
        self.ordered("sendRKE", "guard linkUp, authDone", "iccd.startRKE")
        # R01: scanner becoming inactive revokes freshness and local auth.
        self.assertIn("self.targetFresh = false", SOURCE)
        self.assertIn("self.targetFresh = false\n                    self.authDone = false", SOURCE)

    def test_cleanup(self):
        self.ordered("clearLogin", "countdown?.cancel()", "countdown = nil", "secondsLeft = 0",
                     "clearKey()", "stage = .idle", 'vcode = ""', "api = RisingKeyAPI(")
        self.ordered("clearKey", 'api.session.keyId = ""', 'api.session.vin = ""', "clearHandshake()")
        self.ordered("clearHandshake", "handshake = nil", "keySession.k2 = nil", "keySession.iv = nil")


if __name__ == "__main__":
    unittest.main()
