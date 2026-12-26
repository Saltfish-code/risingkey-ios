import SwiftUI
import ActivityKit
import CoreBluetooth
import Security

final class KeySession: IccdSessionKeyProvider {
    var k2: Data?
    var iv: Data?
}

struct KeyPresenceAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
    }
    var mode: String
}

@main
struct KeyPresenceApp: App {
    @StateObject private var model = PresenceModel()

    var body: some Scene {
        WindowGroup {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("凡凡车控 · iOS 验证版")
                        .font(.title2.bold())

                    GroupBox("账号与车辆") {
                        VStack(alignment: .leading, spacing: 8) {
                            TextField("手机号", text: $model.phone)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.phonePad)
                            TextField("短信验证码", text: $model.vcode)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.numberPad)
                            TextField("VIN（17 位）", text: $model.vin)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                            TextField("车广播名后 12 位（可留空记录全部）", text: $model.suffix)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                        }
                        .padding(.vertical, 4)
                    }

                    GroupBox("接口验证") {
                        VStack(spacing: 8) {
                            HStack(spacing: 8) {
                                Button("短信登录") { model.run { try await model.login() } }
                                Button("token 交换") { model.run { _ = try await model.api.swapToken() } }
                                Button("获取车辆") { model.run { _ = try await model.api.getUserVehicles() } }
                            }
                            HStack(spacing: 8) {
                                Button("白盒初始化") { model.run { try await model.whiteBoxInit() } }
                                Button("查询钥匙") { model.run { try await model.queryKey() } }
                                Button("下载钥匙") { model.run { try await model.downloadKey() } }
                            }
                            HStack(spacing: 8) {
                                Button("时间同步") { model.run { try await model.timeSync() } }
                                Button("重置设备号") { model.resetDevice() }
                            }
                        }
                        .buttonStyle(.bordered)
                        .padding(.vertical, 4)
                    }

                    GroupBox("后台蓝牙") {
                        VStack(spacing: 8) {
                            HStack {
                                Button(model.running ? "停止扫描" : "开始验证") { model.toggle() }
                                    .buttonStyle(.borderedProminent)
                                Text(model.stateText)
                                    .foregroundStyle(.secondary)
                                    .font(.footnote)
                            }
                            HStack(spacing: 8) {
                                Button("连接 ICCE") { model.connectIccd() }
                                Button("RKE 挑战") { model.sendRkeChallenge() }
                                Button("解锁") { model.sendRKE(.unlock) }
                                Button("上锁") { model.sendRKE(.lock) }
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.vertical, 4)
                    }

                    Text("日志").font(.headline)
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(model.logs, id: \.self) { line in
                            Text(line)
                                .font(.footnote.monospaced())
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                .padding()
            }
        }
    }
}

@MainActor
final class PresenceModel: ObservableObject {
    @Published var phone = ""
    @Published var vcode = ""
    @Published var vin = ""
    @Published var suffix = ""
    @Published var running = false
    @Published var stateText = "未启动"
    @Published var logs: [String] = []

    var api = RisingKeyAPI()
    private let whitebox = PlaceholderWhitebox()
    private let keySession = KeySession()
    private var scanner: BlePresenceScanner?
    private var iccd: IccdBleClient?
    private var handshake: IccdHandshake?
    private var targetPeripheral: CBPeripheral?
    private var activity: Activity<KeyPresenceAttributes>?

    func append(_ line: String) {
        logs.insert("\(Date().formatted(date: .omitted, time: .standard)) \(line)", at: 0)
        if logs.count > 300 { logs.removeLast() }
    }

    func run(_ work: @escaping @MainActor () async throws -> Void) {
        Task {
            do {
                try await work()
            } catch {
                append("失败: \(error.localizedDescription)")
            }
        }
    }

    func resetDevice() {
        api = RisingKeyAPI()
        append("已生成新 deviceId: \(api.session.deviceId)")
        append("白盒 UUID: \(api.session.udid)")
    }

    // MARK: - 接口步骤

    func login() async throws {
        let r = try await api.quickLogin(phone: phone, vcode: vcode)
        append("短信登录 HTTP \(r.status): \(r.body)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any],
           let data = obj["data"] as? [String: Any] {
            if let token = data["token"] as? String { api.session.tspToken = token }
            if let access = data["accessToken"] as? String, api.session.tspToken.isEmpty { api.session.tspToken = access }
            if let tenant = data["tenantCode"] as? String { api.session.tenantCode = tenant }
            append("已保存 token=\(api.session.tspToken.isEmpty ? "空" : "有") tenant=\(api.session.tenantCode)")
        }
        let swap = try await api.swapToken()
        append("token 交换 HTTP \(swap.status): \(swap.body)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(swap.body.utf8)) as? [String: Any],
           let data = obj["data"] as? [String: Any],
           let swapToken = data["swapToken"] as? String {
            api.session.tspToken = swapToken
            append("已使用 swapToken")
        }
    }

    func whiteBoxInit() async throws {
        append("deviceId=\(api.session.deviceId) osType=ios udid=\(api.session.udid)")
        let r = try await api.whiteBoxInit()
        append("whiteBoxInitalize HTTP \(r.status): \(r.body)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any] {
            var whiteData: [String: Any]? = obj["data"] as? [String: Any]
            if whiteData == nil, let s = obj["data"] as? String,
               let d = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] {
                whiteData = d
            }
            if let d = whiteData {
                let sym = d["symList"] as? [[String: String]] ?? []
                let asym = d["asymList"] as? [[String: String]] ?? []
                let ok = whitebox.setWhiteBoxInfo(symList: sym, asymList: asym)
                append("WhiteResponse: sym=\(sym.count) asym=\(asym.count) 白盒层就绪=\(ok)")
            } else {
                append("服务端响应: \(r.body.prefix(200))")
            }
        }
    }

    func queryKey() async throws {
        let r = try await api.queryKey(vin: vin.uppercased())
        append("queryKey HTTP \(r.status): \(r.body)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any],
           let data = obj["data"] as? [String: Any],
           let keyId = data["keyId"] as? String {
            api.session.keyId = keyId
            append("keyId=\(keyId) status=\(data["status"] ?? "") ")
        }
    }

    func downloadKey() async throws {
        guard !api.session.keyId.isEmpty else {
            append("请先查询钥匙拿到 keyId")
            return
        }
        let r = try await api.downloadKey(keyId: api.session.keyId)
        append("downloadKey HTTP \(r.status): \(r.body)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any] {
            var keyJson: [String: Any]? = obj["data"] as? [String: Any]
            if keyJson == nil, let s = obj["data"] as? String {
                keyJson = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any]
            }
            if let k = keyJson, let ks = k["ks"] as? String, let krHex = k["krHex"] as? String,
               let kr = k["kr"] as? [String: Any], let kid = kr["keyId"] as? String {
                handshake = IccdHandshake(ksHex: ks, keyId: kid, krHex: krHex)
                append("已载入钥匙数据 keyId=\(kid) ks=\(ks.prefix(8))...，连接车辆后会自动走蓝牙认证")
            }
        }
    }

    func timeSync() async throws {
        guard !api.session.keyId.isEmpty else {
            append("请先查询钥匙拿到 keyId")
            return
        }
        let r = try await api.timeSync(keyId: api.session.keyId, rnd: CryptoUtils.randomNonce(length: 8))
        append("timeSync HTTP \(r.status): \(r.body)")
    }

    // MARK: - ICCE 蓝牙握手

    func connectIccd() {
        guard let p = targetPeripheral else {
            append("先开始扫描并靠近车辆，等发现车广播后再连接")
            return
        }
        iccd?.connect(to: p)
    }

    func sendRkeChallenge() {
        let c = IccdCommands.rkeChallenge()
        run {
            _ = try self.iccd?.send(msgId: c.msgId, cmdId: c.cmdId, tlv: c.tlv,
                                    encrypted: c.encrypted, isRequest: c.isRequest)
        }
    }

    func sendRKE(_ action: IccdCommands.RKEAction) {
        guard let rnd = handshake?.vrnd else {
            append("先完成蓝牙认证（车端发来 vrnd）后再发 RKE 指令")
            return
        }
        let c = IccdCommands.rke(action: action, rnd: rnd)
        run {
            _ = try self.iccd?.send(msgId: c.msgId, cmdId: c.cmdId, tlv: c.tlv,
                                    encrypted: c.encrypted, isRequest: c.isRequest)
        }
    }

    // MARK: - 后台蓝牙扫描 + Live Activity

    func toggle() {
        if running {
            scanner?.stop()
            if let a = activity { Task { await a.end(dismissalPolicy: .immediate) } }
            activity = nil
            running = false
            stateText = "已停止"
        } else {
            startLiveActivity()
            if scanner == nil {
                scanner = BlePresenceScanner(
                    onLog: { [weak self] line in self?.append(line) },
                    onTargetSeen: { [weak self] peripheral, name, rssi in
                        self?.targetPeripheral = peripheral
                        self?.updateLiveActivity("发现车辆 \(name) · \(rssi) dBm")
                    }
                )
            }
            if iccd == nil {
                iccd = IccdBleClient(onLog: { [weak self] line in self?.append(line) })
                iccd?.keyProvider = keySession
                iccd?.onFrame = { [weak self] flags, seq, payload in
                    guard let self = self else { return }
                    self.append("收到 ICCE 帧 flags=0x\(String(flags, radix: 16)) seq=\(seq) payload=\(payload.hexString.prefix(120))")
                    guard payload.count >= 2, payload[0] == 0x01, payload[1] == 0x01,
                          let handshake = self.handshake else { return }
                    do {
                        let result = try handshake.handleCarAPDU(payload.hexString)
                        if let k2 = handshake.k2, let iv = handshake.cardiv {
                            self.keySession.k2 = k2
                            self.keySession.iv = iv
                        }
                        try self.iccd?.send(msgId: 0x01, cmdId: 0x01, tlv: result.payload,
                                            encrypted: false, isRequest: false)
                        self.append(result.done ? "蓝牙认证完成，可发 RKE 解锁/上锁" : "已回发 GetProcessDataResponse（认证 step2）")
                    } catch {
                        self.append("ICCE 认证失败: \(error.localizedDescription)")
                    }
                }
            }
            scanner?.start(suffix: suffix)
            running = true
            stateText = "运行中，可锁屏走近车辆"
        }
    }

    private func startLiveActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            append("Live Activity 未启用，后台扫描可能受限")
            return
        }
        do {
            activity = try Activity.request(
                attributes: KeyPresenceAttributes(mode: "BLE 后台验证"),
                contentState: KeyPresenceAttributes.ContentState(status: "等待车辆广播"),
                pushType: nil
            )
            append("Live Activity 已启动")
        } catch {
            append("Live Activity 启动失败: \(error.localizedDescription)")
        }
    }

    private func updateLiveActivity(_ status: String) {
        Task { await activity?.update(using: KeyPresenceAttributes.ContentState(status: status)) }
        append(status)
    }
}
