do {
    func parse(_ payload: String) -> LoginReply? {
        LoginReply(status: 200, body: "{\"data\":\(payload)}")
    }

    let nested = parse(#"{"loginData":{"token":"a","tenantCode":"b","userId":"001","swapToken":"unused"}}"#)
    precondition(nested?.credential == "a")
    precondition(nested?.tenantCode == "b")
    precondition(nested?.userId == "001")
    precondition(nested?.string("swapToken") == nil)

    let encoded = parse(#""{\"loginData\":{\"tenantCode\":\"b\",\"userId\":\"c\"}}""#)
    precondition(encoded?.tenantCode == "b" && encoded?.userId == "c")

    let direct = parse(#"{"tenantCode":"d","userId":"e","loginData":{"tenantCode":"b","userId":"c"}}"#)
    precondition(direct?.tenantCode == "d" && direct?.userId == "e")
    let fallback = parse(#"{"tenantCode":" ","userId":null,"loginData":{"tenantCode":"b","userId":"c"}}"#)
    precondition(fallback?.tenantCode == "b" && fallback?.userId == "c")

    for payload in [#"{"loginData":[]}"#, #"{"loginData":{"tenantCode":false,"userId":{}}}"#,
                    #"{"loginData":{"tenantCode":"a\r\nb","userId":" "}}"#] {
        let invalid = parse(payload)
        precondition(invalid != nil && invalid?.tenantCode == nil && invalid?.userId == nil)
    }
}

do {
    for stage in [LoginStage.idle, .codeSent, .awaitingExchange, .ready] {
        precondition(stage.sessionExpired(status: 401) == (stage == .awaitingExchange || stage == .ready))
        for status in [0, 200, 403, 500] {
            precondition(!stage.sessionExpired(status: status))
        }
        precondition(stage.requestFailure(timedOut: true).contains("超时"))
        precondition(stage.requestFailure(timedOut: false).contains("网络"))
    }
    precondition(LoginStage.awaitingExchange.requestFailure(timedOut: true).contains("重试凭证交换"))
    precondition(LoginStage.codeSent.requestFailure(timedOut: false).contains("重新输入验证码"))
    precondition([60.0, 0.01, 0, -1].map(LoginStage.remaining) == [60, 1, 0, 0])
    for body in ["", "null", "[]", #"{"data":"invalid"}"#, #"{"data":null}"#] {
        precondition(LoginReply(status: 200, body: body) == nil)
    }
    let malformed = LoginReply(status: 200, body: #"{"data":{"isSend":1,"token":false,"swapToken":" "}}"#)
    precondition(malformed?.sent == false && malformed?.credential == nil)
    precondition(malformed?.string("swapToken") == nil)
    precondition(LoginReply(status: 401, body: #"{"data":{"isSend":true}}"#) == nil)
}

do {
    // A retry must direct the user back to the failed step.
    for timedOut in [true, false] {
        let reason = timedOut ? "请求超时" : "请求失败，请检查网络"
        precondition(LoginStage.codeSent.requestFailure(timedOut: timedOut) == reason + "，请重新输入验证码后重试")
        precondition(LoginStage.awaitingExchange.requestFailure(timedOut: timedOut) == reason + "，请重试凭证交换")
    }

    func reply(_ payload: String, status: Int = 200) -> LoginReply? {
        LoginReply(status: status, body: "{\"data\":\(payload)}")
    }

    precondition(reply(#"{"isSend":"TrUe"}"#)?.sent == true)
    precondition(reply(#"{"isSend":"true "}"#)?.sent == false)
    precondition(reply(#"{"isSend":true}"#, status: 504) == nil)
    precondition(reply(#"{"loginData":{"isSend":true}}"#)?.sent == false)

    let partial = reply(#"{"tenantCode":"fixture","userId":"fixture","swapToken":"fixture"}"#)
    precondition(partial != nil && partial?.credential == nil)
    let quick = reply(#"{"token":" ","loginData":{"accessToken":"fixture"}}"#)
    precondition(quick?.credential == "fixture" && quick?.userId == nil && quick?.tenantCode == nil)
    precondition(quick?.string("swapToken") == nil)
    let invalid = reply(#"{"swapToken":"bad\nvalue","loginData":{"swapToken":"fixture"}}"#)
    precondition(invalid != nil && invalid?.string("swapToken") == nil)
    let exchanged = #"{"swapToken":"fixture"}"#
    for status in [401, 403, 408, 503] {
        precondition(reply(exchanged, status: status) == nil)
    }
    precondition(reply(exchanged)?.string("swapToken") == "fixture")
}

// The Foundation-only runner cannot instantiate the iOS model. Check ordering
// within each production method separately from the runtime policy checks above.
do {
    let source = try String(contentsOfFile: "ios-spike/KeyPresenceApp.swift", encoding: .utf8)
    func checkOrder(_ method: String, _ steps: [String]) {
        guard let start = source.range(of: "func " + method + "("),
              let end = source.range(of: "\n    }", range: start.upperBound..<source.endIndex) else {
            preconditionFailure("Missing login method")
        }
        var rest = source[start.upperBound..<end.lowerBound]
        for step in steps {
            guard let match = rest.range(of: step) else {
                preconditionFailure("Unexpected login transition in \(method)")
            }
            rest = rest[match.upperBound...]
        }
    }

    checkOrder("sendCode", ["secondsLeft == 0", "try await sender.sendVCode", "guard sent else",
                            "self.clearLogin()", "self.stage = .codeSent", "self.startCountdown()",
                            "let detail = (error as? URLError)?.code == .timedOut", "self.codeError("])
    checkOrder("run", ["guard !busy", "busy = true", "defer {", "busy = false",
                       "triggerAutoPrepareKey(forceRetry: resetAuto)", "try await work()",
                       "stage.requestFailure(timedOut: (error as? URLError)?.code == .timedOut)"])
    checkOrder("login", ["guard stage.canLogin(code: vcode)", "defer { vcode = \"\" }",
                         "try await api.quickLogin", "let token = reply.credential else",
                         "api.session.capiToken = token", "stage = .awaitingExchange", "try await exchange()"])
    checkOrder("exchange", ["guard stage == .awaitingExchange, !api.session.capiToken.isEmpty",
                            "try await api.swapToken()", "guard acceptsSession(swap) else { return }",
                            "if let token = swap.reply?.string(\"zoneToken\")",
                            "api.session.tspToken = token", "stage = .ready"])
    checkOrder("acceptsSession", ["if stage.sessionExpired(status: response.status)", "clearLogin()",
                                  "return false", "if response.status == 403", "return false", "return true"])
    checkOrder("cancelLogin", ["guard !busy else { return }", "clearLogin()"])
    checkOrder("clearLogin", ["countdown?.cancel()", "countdown = nil", "secondsLeft = 0",
                              "clearKey()", "stage = .idle", "vcode = \"\"", "api = RisingKeyAPI("])
    checkOrder("clearKey", ["api.session.keyId = \"\"", "api.session.vin = \"\"", "clearHandshake()"])
    checkOrder("clearHandshake", ["handshake = nil", "keySession.k2 = nil", "keySession.iv = nil"])
}

do {
    let phone = String(repeating: "0", count: 11)
    precondition(LoginStage.validPhone(phone))
    for invalid in [String(phone.dropLast()), phone + "0", " " + String(phone.dropFirst()),
                    String(repeating: "０", count: 11)] {
        precondition(!LoginStage.validPhone(invalid))
    }
    for stage in [LoginStage.idle, .codeSent, .awaitingExchange, .ready] {
        precondition(stage.canLogin(code: "01") == (stage == .codeSent))
    }
    for invalid in ["", " ", "1\n", "1a", "０"] {
        precondition(!LoginStage.codeSent.canLogin(code: invalid))
    }
    for timeout in [true, false] {
        let reason = timeout ? "请求超时" : "请求失败，请检查网络"
        precondition(LoginStage.codeSent.requestFailure(timedOut: timeout) == reason + "，请重新输入验证码后重试")
        precondition(LoginStage.awaitingExchange.requestFailure(timedOut: timeout) == reason + "，请重试凭证交换")
    }
}

do {
    func reply(_ payload: String, status: Int = 200) -> LoginReply? {
        LoginReply(status: status, body: "{\"data\":\(payload)}")
    }

    for flag in ["true", #""TrUe""#] {
        precondition(reply("{\"isSend\":\(flag)}")?.sent == true)
    }
    for flag in ["false", "1", "null", #"" true ""#] {
        precondition(reply("{\"isSend\":\(flag)}")?.sent == false)
    }

    let partial = reply(#"{"tenantCode":"x","token":" ","loginData":{"accessToken":"a\nb"}}"#)
    precondition(partial != nil && partial?.credential == nil)
    let quick = reply(#"{"accessToken":"a","loginData":{"token":"b","swapToken":"c"}}"#)
    precondition(quick?.credential == "a" && quick?.string("swapToken") == nil)
    precondition(reply(#"{"token":false,"loginData":{"accessToken":"b"}}"#)?.credential == "b")

    let exchanged = reply(#"{"swapToken":"c"}"#, status: 299)
    precondition(exchanged?.string("swapToken") == "c" && exchanged?.credential == nil)
    for value in ["null", "1", #""a\rb""#, #"" ""#] {
        let incomplete = reply("{\"swapToken\":\(value)}")
        precondition(incomplete != nil && incomplete?.string("swapToken") == nil)
    }
    for status in [199, 300, 401, 403, 408, 500] {
        precondition(reply(#"{"isSend":true,"token":"a","swapToken":"b"}"#, status: status) == nil)
    }
}

do {
    let scope = ProvisioningScope(account: UUID(), vehicle: UUID(), device: UUID())
    let gate = ProvisioningGate(scope: scope)
    precondition(gate.state == .unknown && gate.begin(uptime: 0) == nil)
    let initial = gate.revision
    for other in [
        ProvisioningScope(account: UUID(), vehicle: scope.vehicle, device: scope.device),
        ProvisioningScope(account: scope.account, vehicle: UUID(), device: scope.device),
        ProvisioningScope(account: scope.account, vehicle: scope.vehicle, device: UUID())
    ] {
        gate.confirm(.absent, for: other, revision: initial)
        precondition(gate.state == .unknown)
    }
    gate.confirm(.absent, for: scope, revision: initial)
    precondition(gate.state == .unprovisioned)
    let first = gate.begin(uptime: 10)!
    gate.confirm(.absent, for: scope, revision: initial)
    precondition(gate.state == .provisioning && gate.begin(uptime: 71) == nil)
    gate.lostResponse(for: first)
    precondition(gate.state == .unknown && gate.pendingID == first)
    precondition(gate.begin(uptime: 72) == nil)
    gate.confirm(.absent, for: scope, revision: gate.revision)
    let second = gate.begin(uptime: 73)!
    precondition(second != first)
    gate.lostResponse(for: first)
    precondition(gate.pendingID == second && gate.state == .provisioning)
    gate.confirm(.absent, for: scope, revision: gate.revision)
    precondition(gate.begin(uptime: 132) == nil)
    precondition(gate.begin(uptime: 133) != nil)
    gate.confirm(.installedAndReady, for: scope, revision: gate.revision)
    precondition(gate.state == .provisioned && gate.pendingID == nil)
    precondition(gate.begin(uptime: 200) == nil)
    gate.confirm(.revoked, for: scope, revision: gate.revision)
    precondition(gate.state == .invalid && gate.begin(uptime: 201) == nil)
    print("Provisioning gate offline checks passed")
}

do {
    var checks = 0
    func check(_ condition: Bool, line: UInt = #line) {
        precondition(condition, "Login policy regression", line: line)
        checks += 1
    }
    let identity = LoginIdentity(phone: "a", vin: "ABC", device: "d")
    check(!identity.requiresLogout(comparedTo: identity))
    check(!LoginIdentity(phone: "a", vin: " abc ", device: "d").requiresLogout(comparedTo: identity))
    for changed in [
        LoginIdentity(phone: "b", vin: "ABC", device: "d"),
        LoginIdentity(phone: "a", vin: "XYZ", device: "d"),
        LoginIdentity(phone: "a", vin: "ABC", device: "e")
    ] {
        check(changed.requiresLogout(comparedTo: identity))
    }

    let expectations: [(LoginStep, String, String)] = [
        (.slider, "重新验证", "未发送短信"),
        (.send, "先查收", "勿连续发送"),
        (.login, "重新输入", "过期后重新获取"),
        (.swap, "重试凭证交换", "无需重发短信"),
        (.queryKey, "核对车辆", "只读查询"),
        (.downloadKey, "核实钥匙状态", "请勿重复下载")
    ]
    check(expectations.count == LoginStep.allCases.count)
    for (step, next, safety) in expectations {
        check(step.guidance.contains(next))
        check(step.guidance.contains(safety))
    }
    print("Login identity and guidance: \(checks) assertions")
}

do {
    for (status, body, expected) in [
        (403, "", "拒绝"), (429, "", "频繁"), (503, "", "异常"),
        (200, "html", "响应格式"), (200, "{}", "缺少 data"),
        (200, #"{"err_resp":{"msg":"private"}}"#, "业务错误"),
        (200, #"{"data":{}}"#, "缺少 isSend"),
        (200, #"{"data":{"isSend":false}}"#, "未发送"),
        (200, #"{"data":{"isSend":1}}"#, "格式未识别"),
        (200, #"{"data":{"isSend":true}}"#, "确认发送")
    ] {
        let result = LoginReply.smsOutcome(status: status, body: body)
        precondition(result.contains(expected) && !result.contains("private"))
    }
    print("SMS status checks passed")
}

do {
    let cases = [
        (#"{"err_resp":{"code":-42,"msg":"图形验证码错误 private"}}"#, "错误码 -42 · 提示涉及图形验证"),
        (#"{"data":{"isSend":false},"err_resp":{"code":"E_504","desc":"操作频繁"}}"#, "错误码 E_504 · 提示涉及请求频率"),
        (#"{"err_resp":{"code":"12345678901","msg":"private"}}"#, "无可显示错误码"),
        (#"{"err_resp":{"code":true,"message":"private"}}"#, "原因未识别"),
        (#"{"err_resp":{"code":"private"},"err_code":"500","err_msg":"请求参数错误"}"#, "错误码 500 · 提示涉及请求参数"),
        (#"{"data":{"isSend":false},"err_code":0}"#, "服务端返回未发送")
    ]
    for (body, expected) in cases {
        let summary = LoginReply.smsOutcome(status: 200, body: body)
        precondition(summary.contains(expected) && !summary.contains("private") && !summary.contains("12345678901"))
    }
    print("SMS redaction checks passed")
}

do {
    let payload = SMSVerification.payload(encryptedMobile: "test+/=", validation: "fixture")
    let encoded = try JSONSerialization.data(withJSONObject: payload)
    let parsed = try JSONSerialization.jsonObject(with: encoded) as? [String: String]
    // This build omits the optional field; the reference constructor uses a default argument.
    precondition(parsed == ["mobilePhone":"test+/=", "NECaptchaValidate":"fixture"])
    precondition(SMSVerification.widgetID.count == 32)
    // Fictional responses with the same code: never infer its meaning from the number alone.
    for (body, expected) in [
        (#"{"err_resp":{"code":22002}}"#, "未找到文字提示"),
        (#"{"err_resp":{"code":"22002","errorMessage":"private"}}"#, "有文字提示"),
        (#"{"err_resp":{"code":22002,"err_desc":"验证码失效 private"}}"#, "类型未说明"),
        (#"{"err_resp":{"code":22002},"data":{"subMsg":"图形验证异常 private"}}"#, "图形验证")
    ] {
        let summary = LoginReply.smsOutcome(status: 200, body: body)
        precondition(summary.contains("22002") && summary.contains(expected) && !summary.contains("private"))
    }
    print("SMS widget and response checks passed")
}

do {
    let body = #"{"data":[{"vin":"lsvab123456789012","saleModelName":"R7","licensePlate":"fixture"},{"vin":"bad"}]}"#
    let list = LoginReply.vehicles(from: body)
    precondition(list.count == 1 && list[0].vin == "LSVAB123456789012" && list[0].label.contains("尾号 9012"))
    precondition(LoginReply.vehicles(from: #"{"data":"{\"vin\":\"LSVAB123456789012\"}"}"#).count == 1)
    print("Vehicle list checks passed")
}
precondition(LoginReply.localSMSExplanation(#"{"err_resp":{"msg":"服务暂不可用"}}"#) == "服务暂不可用")
precondition(LoginReply.hint(#"{"code":291011,"message":"设备ABC123456789未配对"}"#) == "设备*未配对")
precondition(LoginReply.hint(#"{"message":"系统错误：291011"}"#) == "系统错误：291011")
precondition(LoginReply.hint(#"{"message":"当前账号未开通钥匙"}"#) == "当前账号未开通钥匙")
precondition(LoginReply.hint(#"{"message":""}"#) == nil)
precondition(LoginReply.localSMSExplanation(#"{"err_resp":{"msg":"号码12345678901"}}"#) == nil)
precondition(LoginReply.localSMSExplanation(#"{"msg":"token=abc"}"#) == nil)

do {
    var gate = VerificationAttempt()
    gate.begin()
    let original = gate.id!
    gate.cancel()
    precondition(!gate.consume(original))
    gate.begin()
    let current = gate.id!
    precondition(!gate.consume(original) && gate.id == current)
    precondition(gate.consume(current))
    precondition(!gate.consume(current) && gate.id == nil)
    let fixture = SMSVerification.payload(encryptedMobile: "test%2B%2F%3D", validation: "demo+/=&% 例")
    let data = try LoginForm.body(payload: fixture, timestamp: "123")
    let raw = String(decoding: data, as: UTF8.self)
    let pairs = raw.components(separatedBy: "&")
    precondition(pairs.count == 3 && pairs[1] == "brandCode=4" && pairs[2] == "timestamp=123")
    precondition(pairs[0].hasPrefix("data=") && !raw.contains("+") && !raw.contains(" "))
    guard let decoded = String(pairs[0].dropFirst(5)).removingPercentEncoding else { fatalError("Malformed form") }
    let object = try JSONSerialization.jsonObject(with: Data(decoded.utf8)) as? [String: String]
    precondition(object == fixture)
    let invalid = try? LoginForm.body(payload: fixture, timestamp: "1&extra=2")
    precondition(invalid == nil)
    let result = LoginReply.smsOutcome(status: 200, body: #"{"err_resp":{"code":22002,"msg":"校验失败"}}"#)
    precondition(result.contains("未说明哪一项") && !result.contains("安全校验"))
    print("Form round trip and stale callback checks passed")
}
