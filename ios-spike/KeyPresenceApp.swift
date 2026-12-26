import SwiftUI
import ActivityKit
import CoreBluetooth

final class KeySession: IccdSessionKeyProvider {
    var k2: Data?
    var iv: Data?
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
                            SecureField("短信验证码", text: $model.vcode)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.numberPad)
                            TextField("VIN（17 位）", text: $model.vin)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                            TextField("车广播名后 12 位（留空仅浏览）", text: $model.suffix)
                                .disabled(model.running)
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
                                Button("发状态通知") { model.sendAppStatus() }
                                Button("RKE 挑战") { model.sendRkeChallenge() }
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.vertical, 4)
                    }

                    if !model.candidates.isEmpty {
                        Text("附近广播（仅本机显示，截图时请遮挡）").font(.headline)
                        ForEach(model.candidates.keys.sorted(), id: \.self) { name in
                            Button {
                                model.toggle()
                                model.suffix = String(name.suffix(12))
                            } label: {
                                Text("\(name) · \(model.candidates[name] ?? 0) dBm")
                            }
                            .disabled(name.count < 12)
                        }
                        Text("点选已确认的车辆会停止浏览并填入后缀，再点开始验证。").font(.caption)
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
    @Published var candidates: [String: Int] = [:]
    @Published var running = false
    @Published var stateText = "未启动"
    @Published var logs: [String] = []

    var api = RisingKeyAPI()
    private let whitebox = PlaceholderWhitebox()
    private let keySession = KeySession()
    private var scanner: BlePresenceScanner?
    private var iccd: IccdBleClient?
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
                append("失败: 错误码 \((error as NSError).code)")
            }
        }
    }

    func resetDevice() {
        api = RisingKeyAPI()
        append("已生成新设备号")
    }

    // MARK: - 接口步骤

    func login() async throws {
        let r = try await api.quickLogin(phone: phone, vcode: vcode)
        append("短信登录 HTTP \(r.status)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any],
           let data = obj["data"] as? [String: Any] {
            if let token = data["token"] as? String { api.session.tspToken = token }
            if let access = data["accessToken"] as? String, api.session.tspToken.isEmpty { api.session.tspToken = access }
            if let tenant = data["tenantCode"] as? String { api.session.tenantCode = tenant }
            append("已保存 token=\(api.session.tspToken.isEmpty ? "空" : "有")")
        }
        let swap = try await api.swapToken()
        append("token 交换 HTTP \(swap.status)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(swap.body.utf8)) as? [String: Any],
           let data = obj["data"] as? [String: Any],
           let swapToken = data["swapToken"] as? String {
            api.session.tspToken = swapToken
            append("已使用 swapToken")
        }
    }

    func whiteBoxInit() async throws {
        let r = try await api.whiteBoxInit()
        append("whiteBoxInitalize HTTP \(r.status)")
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
                append("初始化响应缺少可解析的数据")
            }
        }
    }

    func queryKey() async throws {
        let r = try await api.queryKey(vin: vin.uppercased())
        append("queryKey HTTP \(r.status)")
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any],
           let data = obj["data"] as? [String: Any],
           let keyId = data["keyId"] as? String {
            api.session.keyId = keyId
            append("已收到钥匙编号")
        }
    }

    func downloadKey() async throws {
        guard !api.session.keyId.isEmpty else {
            append("请先查询钥匙拿到 keyId")
            return
        }
        let r = try await api.downloadKey(keyId: api.session.keyId)
        append("downloadKey HTTP \(r.status)")
    }

    func timeSync() async throws {
        guard !api.session.keyId.isEmpty else {
            append("请先查询钥匙拿到 keyId")
            return
        }
        let r = try await api.timeSync(keyId: api.session.keyId, rnd: CryptoUtils.randomNonce(length: 8))
        append("timeSync HTTP \(r.status)")
    }

    // MARK: - ICCE 蓝牙握手

    func connectIccd() {
        guard running, let p = targetPeripheral else {
            append("先开始扫描并靠近车辆，等发现车广播后再连接")
            return
        }
        iccd?.connect(to: p)
    }

    func sendAppStatus() {
        let c = IccdCommands.appStatusNotify(0x07)
        run {
            _ = try self.iccd?.send(msgId: c.msgId, cmdId: c.cmdId, tlv: c.tlv,
                                    encrypted: c.encrypted, isRequest: c.isRequest)
        }
    }

    func sendRkeChallenge() {
        let c = IccdCommands.rkeChallenge()
        run {
            _ = try self.iccd?.send(msgId: c.msgId, cmdId: c.cmdId, tlv: c.tlv,
                                    encrypted: c.encrypted, isRequest: c.isRequest)
        }
    }

    // MARK: - 后台蓝牙扫描 + Live Activity

    func toggle() {
        if running {
            scanner?.stop()
            targetPeripheral = nil
            candidates.removeAll()
            if let a = activity { Task { await a.end(dismissalPolicy: .immediate) } }
            activity = nil
            running = false
            stateText = "已停止"
        } else {
            suffix = suffix.trimmingCharacters(in: .whitespacesAndNewlines)
            guard suffix.isEmpty || suffix.count == 12 else {
                append("请输入 12 位广播后缀，或留空浏览")
                return
            }
            targetPeripheral = nil
            lastUpdate = .distantPast
            if scanner == nil {
                scanner = BlePresenceScanner(
                    onLog: { [weak self] line in self?.append(line) },
                    onTargetSeen: { [weak self] peripheral, _, rssi in
                        self?.targetPeripheral = peripheral
                        self?.updateLiveActivity("发现车辆 · \(rssi) dBm")
                    }
                )
            }
            if iccd == nil {
                iccd = IccdBleClient(onLog: { [weak self] line in self?.append(line) })
                iccd?.keyProvider = keySession
                iccd?.onFrame = { [weak self] flags, seq, payload in
                    self?.append("收到 ICCE 帧 flags=0x\(String(flags, radix: 16)) seq=\(seq) 字节数=\(payload.count)")
                }
            }
            scanner?.onCandidate = { [weak self] name, rssi in
                guard let self, self.running else { return }
                if self.candidates.count < 80 || self.candidates[name] != nil {
                    self.candidates[name] = rssi
                }
            }
            startLiveActivity()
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
                contentState: KeyPresenceAttributes.ContentState(status: suffix.isEmpty ? "浏览附近广播" : "等待车辆广播"),
                pushType: nil
            )
            append("Live Activity 已启动")
        } catch {
            append("Live Activity 启动失败: 错误码 \((error as NSError).code)")
        }
    }

    private var lastUpdate = Date.distantPast

    private func updateLiveActivity(_ status: String) {
        guard Date().timeIntervalSince(lastUpdate) >= 3 else { return }
        lastUpdate = Date()
        stateText = status
        Task { [activity] in await activity?.update(using: KeyPresenceAttributes.ContentState(status: status)) }
        append(status)
    }
}
