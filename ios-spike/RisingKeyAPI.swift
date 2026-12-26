import Foundation

/// CAPI / 作者后台客户端。请求头与签名按 classes.dex 的 o0/C0402b.java、o0/llI0.java 复刻。
final class RisingKeyAPI {

    struct Session {
        var deviceId: String
        var udid: String
        var tspToken: String = ""
        var vin: String = ""
        var keyId: String = ""
        var tenantCode: String = "R_Tenant"
    }

    var session: Session

    init(deviceId: String = CryptoUtils.randomUUID()) {
        self.session = Session(deviceId: deviceId, udid: CryptoUtils.whiteBoxUUID(deviceId: deviceId))
    }

    struct Response {
        let status: Int
        let body: String
    }

    enum APIError: LocalizedError {
        case sms(String)
        case invalidURL
        case http(Int, String)
        var errorDescription: String? {
            switch self {
            case .sms(let message): return message
            case .invalidURL: return "URL 无效"
            case .http(let code, let body): return "HTTP \(code): \(body)"
            }
        }
    }

    // MARK: - CAPI 请求（x-sign 等请求头）

    func capi(method: String,
              path: String,
              query: [String: String] = [:],
              form: [String: String] = [:],
              json: String? = nil) async throws -> Response {
        let base = NativeConfig.capiBase
        var url = URL(string: base + path)!
        if !query.isEmpty {
            var comps = URLComponents(url: url, resolvingAgainstBaseURL: false)!
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            url = comps.url!
        }

        let ts = String(Int(Date().timeIntervalSince1970 * 1000))
        let nonce = ts + CryptoUtils.randomNonce(length: 20)
        let signText = [nonce, ts, method.uppercased(), path, NativeConfig.capiAppKey].joined(separator: "\n")
        let sign = CryptoUtils.hmacSHA256(key: NativeConfig.capiHmacKey, message: signText).base64EncodedString()

        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(session.tspToken, forHTTPHeaderField: "x-token")
        req.setValue(ts, forHTTPHeaderField: "x-timestamp")
        req.setValue(nonce, forHTTPHeaderField: "x-nonce")
        req.setValue(NativeConfig.capiAppKey, forHTTPHeaderField: "x-appkey")
        req.setValue(sign, forHTTPHeaderField: "x-sign")
        req.setValue(path, forHTTPHeaderField: "path")
        req.setValue(session.vin, forHTTPHeaderField: "vin")
        req.setValue("2", forHTTPHeaderField: "t-devicetype")
        req.setValue(session.deviceId, forHTTPHeaderField: "t-deviceid")
        req.setValue("26", forHTTPHeaderField: "t-deviceversion")
        req.setValue("iPhone17,1", forHTTPHeaderField: "t-devicename")
        req.setValue("APP", forHTTPHeaderField: "t-channel")
        req.setValue("2", forHTTPHeaderField: "t-usertype")
        req.setValue("yzc", forHTTPHeaderField: "t-username")
        req.setValue("R_Tag", forHTTPHeaderField: "t-name")
        req.setValue("1", forHTTPHeaderField: "t-devicescreen")
        req.setValue("1", forHTTPHeaderField: "t-osversion")
        req.setValue("Android", forHTTPHeaderField: "t-platform")
        req.setValue("1", forHTTPHeaderField: "t_vehicletype")
        req.setValue("", forHTTPHeaderField: "t-bmdeviceid")
        req.setValue("111", forHTTPHeaderField: "os-version")
        req.setValue("app", forHTTPHeaderField: "x-source")
        req.setValue("1.0", forHTTPHeaderField: "x-v")
        req.setValue("2.5.0", forHTTPHeaderField: "sdk-version-name")
        req.setValue("793", forHTTPHeaderField: "sdk-version-code")
        req.setValue(session.tenantCode, forHTTPHeaderField: "t-tenantcode")

        if let json = json {
            req.httpBody = Data(json.utf8)
        } else if !form.isEmpty {
            let pairs = form.map { key, value in
                let v = value.addingPercentEncoding(withAllowedCharacters: .alphanumerics
                    .union(CharacterSet(charactersIn: "-_.~"))) ?? value
                return "\(key)=\(v)"
            }
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.httpBody = pairs.joined(separator: "&").data(using: .utf8)
        }

        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        let body = String(data: data, encoding: .utf8) ?? data.hex
        return Response(status: status, body: body)
    }

    // MARK: - 登录（app-mp/uais/1.0/quickLoginByVcodeV3）

    func sendVCode(phone: String, neCaptchaValidate: String) async throws -> Response {
        let mobile = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let validate = neCaptchaValidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard mobile.count >= 11 else { throw APIError.sms("请输入正确的 11 位手机号") }
        guard !validate.isEmpty else { throw APIError.sms("请先完成安全滑块验证") }
        guard let encrypted = CryptoUtils.aesCBCEncryptWithIVPrefix(mobile, key: NativeConfig.capiAesKey) else {
            throw APIError.sms("手机号加密失败")
        }
        return try await loginForm(path: "app-mp/uais/1.1/graphicVerificationV2", phone: mobile,
                                   payload: ["mobilePhone": encrypted, "NECaptchaValidate": validate],
                                   requestCode: true)
    }

    func quickLogin(phone: String, vcode: String) async throws -> Response {
        let encPhone = CryptoUtils.aesCBCEncryptWithIVPrefix(phone, key: NativeConfig.capiAesKey) ?? ""
        let payload: [String: Any] = [
            "appPlatform": "Android",
            "appType": "mp4NRapp",
            "appVersion": "飞凡汽车_4.3.0",
            "deviceId": session.deviceId,
            "mobileBrand": "Apple",
            "mobileType": "iPhone17,1",
            "osVersion": "26",
            "phone": encPhone,
            "phoneName": "",
            "platformType": "Android",
            "sid": "",
            "userInfo": "",
            "uuid": session.deviceId,
            "vcode": vcode
        ]
        return try await loginForm(path: "app-mp/uais/1.0/quickLoginByVcodeV3", phone: phone, payload: payload)
    }

    private func loginForm(path: String, phone: String, payload: [String: Any],
                           requestCode: Bool = false) async throws -> Response {
        let data = try JSONSerialization.data(withJSONObject: payload)
        let dataStr = String(data: data, encoding: .utf8) ?? ""
        let ts = String(Int(Date().timeIntervalSince1970 * 1000))

        let query = requestCode ? "?brandCode=4" : ""
        var req = URLRequest(url: URL(string: NativeConfig.capiBase + path + query)!)
        if requestCode {
            req.setValue("watchManLoginApi", forHTTPHeaderField: "watch-man-id")
        }
        req.httpMethod = "POST"
        req.setValue(phone, forHTTPHeaderField: "watch-man-mobile")
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        // 该登录接口在 CAPI 上带同一套 x-sign 头
        let nonce = ts + CryptoUtils.randomNonce(length: 20)
        let signText = [nonce, ts, "POST", path, NativeConfig.capiAppKey].joined(separator: "\n")
        req.setValue(ts, forHTTPHeaderField: "x-timestamp")
        req.setValue(nonce, forHTTPHeaderField: "x-nonce")
        req.setValue(NativeConfig.capiAppKey, forHTTPHeaderField: "x-appkey")
        req.setValue(CryptoUtils.hmacSHA256(key: NativeConfig.capiHmacKey, message: signText).base64EncodedString(),
                     forHTTPHeaderField: "x-sign")
        req.setValue(path, forHTTPHeaderField: "path")
        req.setValue(session.deviceId, forHTTPHeaderField: "t-deviceid")
        req.setValue(session.tenantCode, forHTTPHeaderField: "t-tenantcode")

        let pairs = [
            "data=" + pct(dataStr),
            "brandCode=4",
            "timestamp=" + ts
        ]
        req.httpBody = pairs.joined(separator: "&").data(using: .utf8)

        let (respData, resp) = try await URLSession.shared.data(for: req)
        return Response(status: (resp as? HTTPURLResponse)?.statusCode ?? 0,
                        body: String(data: respData, encoding: .utf8) ?? "")
    }

    func swapToken() async throws -> Response {
        let r = try await capi(method: "GET",
                               path: "api/validation/toc/token/swap",
                               query: ["types": "2", "deviceId": session.deviceId])
        return r
    }

    func getUserVehicles() async throws -> Response {
        let encPhone = "" // 由服务端按 x-token 识别用户
        return try await capi(method: "GET",
                              path: "app-mp/vowner/1.0/getUserVehiclesV2",
                              query: ["data": encPhone, "brandCode": "4"])
    }

    // MARK: - 白盒初始化与数字钥匙

    func whiteBoxInit() async throws -> Response {
        let payload: [String: Any] = [
            "deviceId": session.deviceId,
            "phoneBrand": "Apple",
            "phoneModel": "iPhone17,1",
            "udid": session.udid,
            "osType": "ios",
            "osVersion": "26",
            "sdkVersion": "v0.6.0",
            "dkFrameworkVersion": "v0.0"
        ]
        return try await postJSON("car/btk/whiteBoxInitalize", payload)
    }

    func queryKey(vin: String) async throws -> Response {
        let payload: [String: Any] = [
            "deviceId": session.deviceId,
            "phoneBrand": "Apple",
            "phoneModel": "iPhone17,1",
            "vin": vin
        ]
        return try await postJSON("car/btk/queryKey", payload)
    }

    func downloadKey(keyId: String) async throws -> Response {
        try await postJSON("car/btk/downloadKey", ["keyId": keyId])
    }

    func timeSync(keyId: String, rnd: String) async throws -> Response {
        try await postJSON("car/btk/timeSync", ["keyId": keyId, "rnd": rnd])
    }

    func getEncryptKey() async throws -> Response {
        try await capi(method: "GET", path: "car/api/encryptKey")
    }

    private func postJSON(_ path: String, _ obj: [String: Any]) async throws -> Response {
        let data = try JSONSerialization.data(withJSONObject: obj)
        let text = String(data: data, encoding: .utf8) ?? ""
        return try await capi(method: "POST", path: path, json: text)
    }

    // MARK: - 作者后台（rk-enc-v1）

    func authorPost(path: String, json: String) async throws -> Response {
        let ts = String(Int(Date().timeIntervalSince1970 * 1000))
        let nonce = CryptoUtils.randomNonce(length: 16)
        let secret = NativeConfig.authorSecret
        let cipher = CryptoUtils.rkEncrypt(json, secret: secret, ts: ts, nonce: nonce)
        let envelope = "{\"v\":\"v1\",\"c\":\"\(cipher)\"}"
        let sign = CryptoUtils.rkSign(secret: secret, ts: ts, nonce: nonce, cipher: cipher)

        var req = URLRequest(url: URL(string: NativeConfig.authorBase + path)!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(ts, forHTTPHeaderField: "X-RK-Timestamp")
        req.setValue(nonce, forHTTPHeaderField: "X-RK-Nonce")
        req.setValue(sign, forHTTPHeaderField: "X-RK-Sign")
        req.httpBody = Data(envelope.utf8)

        let (data, resp) = try await URLSession.shared.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        let body = String(data: data, encoding: .utf8) ?? ""
        if let respSign = (resp as? HTTPURLResponse)?.value(forHTTPHeaderField: "X-RK-Resp-Sign") {
            let expect = CryptoUtils.rkRespSign(secret: secret, nonce: nonce, body: body)
            if respSign.lowercased() != expect { return Response(status: status, body: "响应验签失败\n\(body)") }
        }
        return Response(status: status, body: body)
    }

    private func pct(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: .alphanumerics
            .union(CharacterSet(charactersIn: "-_.~"))) ?? s
    }
}

extension RisingKeyAPI.Response {
    var smsResult: (sent: Bool, message: String) {
        let object = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any]
        let data = object?["data"] as? [String: Any]
        let flag = data?["isSend"]
        let boolean = (flag as? NSNumber).map { CFGetTypeID($0) == CFBooleanGetTypeID() && $0.boolValue }
        let sent = (flag as? String)?.lowercased() == "true" || boolean == true
        if (200..<300).contains(status), sent { return (true, "") }

        // 只允许简短中文提示，避免记录服务端回显的手机号、验证码或凭证。
        let messages = ["err_message", "err_msg", "message", "msg"].compactMap { object?[$0] as? String }
        for message in messages + [data?["errMsg"] as? String].compactMap({ $0 }) {
            let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.range(of: "^[一-鿿，。！？、：]{1,80}$", options: .regularExpression) != nil {
                return (false, text)
            }
        }
        return (false, "验证码发送失败，请稍后重试")
    }
}
