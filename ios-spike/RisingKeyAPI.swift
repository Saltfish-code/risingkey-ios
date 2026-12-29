import Foundation

/// CAPI / 作者后台客户端。请求头与签名按 classes.dex 的 o0/C0402b.java、o0/llI0.java 复刻。
final class RisingKeyAPI {

    struct Session {
        var deviceId: String
        var udid: String
        var tspToken: String = ""
        var capiToken: String = ""
        // Official device_id is a dash-free 32-char lowercase UUID (KB.I00oOIl).
        var deviceHex: String { deviceId.replacingOccurrences(of: "-", with: "").lowercased() }
        var vin: String = ""
        var keyId: String = ""
        var userId: String?
        var tenantCode: String = "R_Tenant"
    }

    private let transport: URLSession = {
        // Keep authentication state scoped to this API instance.
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 45
        return URLSession(configuration: config)
    }()

    var session: Session

    init(deviceId: String = CryptoUtils.randomUUID()) {
        self.session = Session(deviceId: deviceId, udid: CryptoUtils.whiteBoxUUID(deviceId: deviceId))
    }

    struct Response {
        let status: Int
        let body: String
        var reply: LoginReply? { LoginReply(status: status, body: body) }
    }

    enum APIError: LocalizedError {
        case sms(String)
        case invalidURL
        case http(Int)
        var errorDescription: String? {
            switch self {
            case .sms(let message): return message
            case .invalidURL: return "URL 无效"
            case .http(let code): return "HTTP \(code)"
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
        guard var url = URL(string: base + path) else { throw APIError.invalidURL }
        if !query.isEmpty {
            guard var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { throw APIError.invalidURL }
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            guard let resolved = comps.url else { throw APIError.invalidURL }
            url = resolved
        }

        let ts = String(Int(Date().timeIntervalSince1970 * 1000))
        let nonce = ts + CryptoUtils.randomNonce(length: 20)
        let signText = [nonce, ts, method.uppercased(), path, NativeConfig.capiAppKey].joined(separator: "\n")
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        applyCAPIHeaders(to: &req, ts: ts, nonce: nonce, method: method.uppercased(), path: path)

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

        let (data, resp) = try await transport.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        let body = String(data: data, encoding: .utf8) ?? data.hex
        return Response(status: status, body: body)
    }

    // MARK: - 公共 CAPI 请求头（reverse/o0/C0402b.java case 0）
    private func applyCAPIHeaders(to req: inout URLRequest, ts: String, nonce: String,
                                  method: String, path: String) {
        let signText = [nonce, ts, method, path, NativeConfig.capiAppKey].joined(separator: "\n")
        let sign = CryptoUtils.hmacSHA256(key: NativeConfig.capiHmacKey, message: signText).base64EncodedString()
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
        // reverse/o0/C0402b.java case 0 (CapiApiService interceptor): roewe headers + md5 sign + token.
        let roewePath = path.hasPrefix("/") ? path : "/" + path
        req.setValue(ts, forHTTPHeaderField: "timestamp")
        req.setValue("4", forHTTPHeaderField: "brandCode")
        req.setValue("roewe", forHTTPHeaderField: "app-type")
        req.setValue("rw-app", forHTTPHeaderField: "appKey")
        req.setValue("4.3.0", forHTTPHeaderField: "versionCode")
        req.setValue("20260915", forHTTPHeaderField: "bbsVersion")
        req.setValue("android", forHTTPHeaderField: "os")
        req.setValue("14", forHTTPHeaderField: "osVersion")
        req.setValue("ehs", forHTTPHeaderField: "Model")
        req.setValue("R", forHTTPHeaderField: "channelID")
        req.setValue("APP", forHTTPHeaderField: "x-client-id")
        req.setValue(session.deviceId, forHTTPHeaderField: "DeviceID")
        req.setValue(session.deviceId, forHTTPHeaderField: "Uuid")
        req.setValue("1119", forHTTPHeaderField: "risk-version")
        req.setValue(CryptoUtils.md5Hex(roewePath + "#rw-app#" + ts + "#" + Self.roeweSignSalt), forHTTPHeaderField: "sign")
        if !session.capiToken.isEmpty {
            req.setValue(session.capiToken, forHTTPHeaderField: "token")
        }
    }

    // MARK: - TspApiService（app-es33.z-onesoft.com，C0402b case 1 头）

    private func tsp(method: String, path: String, query: [String: String] = [:], json: String? = nil) async throws -> Response {
        guard var url = URL(string: NativeConfig.acpBase + path) else { throw APIError.invalidURL }
        if !query.isEmpty {
            guard var comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { throw APIError.invalidURL }
            comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            guard let resolved = comps.url else { throw APIError.invalidURL }
            url = resolved
        }
        let ts = String(Int(Date().timeIntervalSince1970 * 1000))
        let nonce = ts + CryptoUtils.randomNonce(length: 20)
        let signedPath = path.hasPrefix("/") ? path : "/" + path
        let signText = [nonce, ts, method.uppercased(), signedPath, NativeConfig.capiAppKey].joined(separator: "\n")
        let sign = CryptoUtils.hmacSHA256(key: NativeConfig.capiHmacKey, message: signText).base64EncodedString()
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(session.tspToken, forHTTPHeaderField: "x-token")
        req.setValue(ts, forHTTPHeaderField: "x-timestamp")
        req.setValue(nonce, forHTTPHeaderField: "x-nonce")
        req.setValue(NativeConfig.capiAppKey, forHTTPHeaderField: "x-appkey")
        req.setValue(sign, forHTTPHeaderField: "x-sign")
        req.setValue(signedPath, forHTTPHeaderField: "path")
        req.setValue(session.vin, forHTTPHeaderField: "vin")
        req.setValue("2", forHTTPHeaderField: "t-devicetype")
        req.setValue(session.deviceHex, forHTTPHeaderField: "t-deviceid")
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
        if let json { req.httpBody = Data(json.utf8) }
        let (data, resp) = try await transport.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        let body = String(data: data, encoding: .utf8) ?? data.hex
        return Response(status: status, body: body)
    }

    // MARK: - 登录（app-mp/uais/1.0/quickLoginByVcodeV3）

    private static let roeweSignSalt = "KsVvA65NXW" // NativeVault.I00(6) in libnkcore.so

    func sendVCode(phone: String, neCaptchaValidate: String, captchaId: String = SMSVerification.widgetID) async throws -> Response {
        let mobile = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let validate = neCaptchaValidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard LoginStage.validPhone(mobile) else { throw APIError.sms("请输入正确的 11 位手机号") }
        guard !validate.isEmpty else { throw APIError.sms("请先完成安全滑块验证") }
        guard let encrypted = CryptoUtils.aesCBCEncryptWithIVPrefix(mobile, key: NativeConfig.capiAesKey) else {
            throw APIError.sms("手机号加密失败")
        }
        return try await loginForm(path: "app-mp/uais/1.1/graphicVerificationV2", phone: mobile,
                                   payload: SMSVerification.payload(encryptedMobile: encrypted, validation: validate, captchaId: captchaId),
                                   requestCode: true)
    }

    func quickLogin(phone: String, vcode: String) async throws -> Response {
        guard let encPhone = CryptoUtils.aesCBCEncryptWithIVPrefix(phone, key: NativeConfig.capiAesKey) else {
            throw APIError.sms("手机号加密失败")
        }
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
        let ts = String(Int(Date().timeIntervalSince1970 * 1000))

        let query = requestCode ? "?brandCode=4" : ""
        guard let url = URL(string: NativeConfig.capiBase + path + query) else { throw APIError.invalidURL }
        var req = URLRequest(url: url)
        if requestCode {
            req.setValue("watchManLoginApi", forHTTPHeaderField: "watch-man-id")
        }
        req.httpMethod = "POST"
        req.setValue(phone, forHTTPHeaderField: "watch-man-mobile")
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        // reverse/o0/C0402b.java: the same interceptor headers apply to login endpoints.
        let nonce = ts + CryptoUtils.randomNonce(length: 20)
        applyCAPIHeaders(to: &req, ts: ts, nonce: nonce, method: "POST", path: path)

        req.httpBody = try LoginForm.body(payload: payload, timestamp: ts)

        let (respData, resp) = try await transport.data(for: req)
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
            "deviceId": session.deviceHex,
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
            "deviceId": session.deviceHex,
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

    /// 0.72：按官方 TspApiService.generateBleCalibration 获取 5 档标定资料（仅用当前账号会话，同一 VIN）。
    func generateBleCalibration(vin: String, payload: [String: Any]) async throws -> Response {
        let data = try JSONSerialization.data(withJSONObject: payload)
        let text = String(data: data, encoding: .utf8) ?? ""
        return try await tsp(method: "POST", path: "car/btk/generate", query: ["vin": vin], json: text)
    }

    func getEncryptKey() async throws -> Response {
        try await tsp(method: "GET", path: "car/api/encryptKey")
    }

    private func postJSON(_ path: String, _ obj: [String: Any]) async throws -> Response {
        let data = try JSONSerialization.data(withJSONObject: obj)
        let text = String(data: data, encoding: .utf8) ?? ""
        // car/btk/* belong to TspApiService (app-es33), not CapiApiService.
        return try await tsp(method: "POST", path: path, json: text)
    }

    // MARK: - 作者后台（rk-enc-v1）

    func authorPost(path: String, json: String) async throws -> Response {
        let ts = String(Int(Date().timeIntervalSince1970 * 1000))
        let nonce = CryptoUtils.randomNonce(length: 16)
        let secret = NativeConfig.authorSecret
        let cipher = CryptoUtils.rkEncrypt(json, secret: secret, ts: ts, nonce: nonce)
        let envelope = "{\"v\":\"v1\",\"c\":\"\(cipher)\"}"
        let sign = CryptoUtils.rkSign(secret: secret, ts: ts, nonce: nonce, cipher: cipher)

        guard let url = URL(string: NativeConfig.authorBase + path) else { throw APIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(ts, forHTTPHeaderField: "X-RK-Timestamp")
        req.setValue(nonce, forHTTPHeaderField: "X-RK-Nonce")
        req.setValue(sign, forHTTPHeaderField: "X-RK-Sign")
        req.httpBody = Data(envelope.utf8)

        let (data, resp) = try await transport.data(for: req)
        let status = (resp as? HTTPURLResponse)?.statusCode ?? 0
        let body = String(data: data, encoding: .utf8) ?? ""
        if let respSign = (resp as? HTTPURLResponse)?.value(forHTTPHeaderField: "X-RK-Resp-Sign") {
            let expect = CryptoUtils.rkRespSign(secret: secret, nonce: nonce, body: body)
            if respSign.lowercased() != expect { return Response(status: status, body: "响应验签失败") }
        }
        return Response(status: status, body: body)
    }

}
