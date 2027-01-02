import SwiftUI
import Combine
import UIKit
import ActivityKit
import CoreBluetooth
import CoreMotion
import Network
import Security

final class KeySession: IccdSessionKeyProvider {
    var k2: Data?
    var iv: Data?
}

@main
struct KeyPresenceApp: App {
    @UIApplicationDelegateAdaptor(GarageAppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            CarAppRoot()
        }
    }
}

struct AdvancedView: View {
    @State private var testingCaptcha = false
    @State private var unlockGuide = false
    @State private var confirmClose = false
    @ObservedObject var model: PresenceModel
    let accountOnly: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Design.gap) {
                Button("完成") {
                    if model.running || model.connecting || model.linkUp {
                        confirmClose = true
                    } else {
                        dismiss()
                    }
                }.disabled(model.busy)
                if accountOnly {
                    Text("短信登录").font(Design.title).accessibilityAddTraits(.isHeader)
                    Text("服务待验证 · 登录不代表获得车辆控制权")
                }
                account
                if !accountOnly {
                    GroupBox("后台蓝牙") {
                        Text("广播名后 12 位，留空浏览").font(Design.headline).accessibilityHidden(true)
                        TextField("广播名后 12 位，留空浏览", text: $model.suffix)
                            .accessibilityLabel("广播名后 12 位，留空浏览")
                            .controlSize(.large)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.characters)
                            .disabled(model.running)
                        VStack(spacing: Design.small) {
                            VStack(alignment: .leading, spacing: Design.small) {
                                Button(model.running ? "停止扫描" : "开始验证") { model.toggle() }
                                    .primaryAction()
                                Text(model.stateText)
                                    .font(Design.caption).foregroundStyle(Design.secondaryText)
                                Text("常驻无感：\(model.passiveDisplayStatus) · \(model.passiveHealthLabel)")
                                    .font(Design.caption)
                                    .foregroundStyle(model.passiveHealthColor)
                                    .fixedSize(horizontal: false, vertical: true)
                                if model.passiveEnabled {
                                    Text(model.passiveHealthSummary)
                                        .font(.caption2.monospaced()).foregroundStyle(Design.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            Button("车旁解锁引导") { unlockGuide = true }
                                .secondaryAction()
                                .sheet(isPresented: $unlockGuide) {
                                    NavigationStack { UnlockGuideView(model: model) }
                                }
                            VStack(alignment: .leading, spacing: Design.small) {
                                Button("连接 ICCE") { model.connectIccd() }.disabled(!model.canConnectIccd)
                                Button(model.connecting ? "取消连接" : "断开") { model.disconnect() }
                                    .disabled(!model.linkUp && !model.connecting)
                                if model.passiveEnabled {
                                    if model.manualTakeoverActive {
                                        Button("取消人工接手") { model.cancelManualTakeover() }
                                    } else {
                                        Button("人工接手：立即重连（跳过自动退避）") { model.manualTakeover() }
                                            .disabled(!model.canManualTakeover)
                                    }
                                }
                            }
                            .secondaryAction()
                            DisclosureGroup("手动车控实验（已禁用，请用引导页受控 RKE 测试）") {
                                Button("发状态通知") { model.sendAppStatus() }
                                Button("RKE 挑战") { model.sendRkeChallenge() }
                                Button("解锁") { model.sendRKE(.unlock) }
                                Button("上锁") { model.sendRKE(.lock) }
                            }
                            .secondaryAction()
                            .disabled(true)
                        }
                        .padding(.vertical, Design.compact)
                    }

                    if !model.candidates.isEmpty {
                        Text("附近广播（仅本机显示，截图时请遮挡）").font(Design.headline)
                        ForEach(model.candidates.keys.sorted(), id: \.self) { name in
                            Button {
                                model.toggle()
                                model.suffix = String(name.suffix(12))
                            } label: {
                                Text("\(name) · \(ScanPolicy.signal(model.candidates[name] ?? 127))")
                            }
                            .disabled(name.count < 12 || ScanPolicy.suffix(String(name.suffix(12))) == nil)
                        }
                        Text("点选已确认的车辆会停止浏览并填入后缀，再点开始验证。").font(Design.caption).foregroundStyle(Design.secondaryText)
                    }
                    FieldTestView(model: model)
                    ApproachView(model: model)
                    ReportView(model: model)
                    FieldDiagnosticsView(model: model)
                    Text("日志").font(Design.headline)
                    VStack(alignment: .leading, spacing: Design.compact) {
                        ForEach(Array(model.logs.enumerated()), id: \.offset) { entry in
                            Text(entry.element)
                                .font(Design.caption.monospaced())
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }.padding(Design.gap)
        }
        .buttonStyle(TouchActionStyle())
        .scrollDismissesKeyboard(.immediately)
        .onAppear { if !accountOnly { model.restoreOnce() } }
        .interactiveDismissDisabled(model.running || model.busy || model.connecting || model.linkUp)
        .confirmationDialog("扫描或连接可能仍在进行，关闭不会自动停止", isPresented: $confirmClose, titleVisibility: .visible) {
            Button("停止并保存后关闭", role: .destructive) {
                if model.running { model.toggle() } else if model.connecting || model.linkUp { model.disconnect() }
                dismiss()
            }
            Button("继续运行并关闭") { dismiss() }
            Button("返回", role: .cancel) {}
        } message: {
            Text("选「继续运行并关闭」后扫描/连接保持现状；可重新进入本页或引导页再停止。")
        }
        .background(Design.background)
    }

    private var account: some View {
        VStack(alignment: .leading, spacing: Design.gap) {
            VStack(alignment: .leading, spacing: Design.small) {
                Text("验证码由本 App 申请，短信将发送至你的手机。").font(Design.caption).foregroundStyle(Design.secondaryText)
                VStack(alignment: .leading, spacing: Design.small) {
                    Text("手机号").font(Design.headline).accessibilityHidden(true)
                    TextField("手机号", text: $model.phone)
                        .accessibilityLabel("手机号")
                        .controlSize(.large)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .privacySensitive()
                        .disabled(model.busy)
                    Button(model.secondsLeft > 0 ? "\(model.secondsLeft) 秒后可重试" : "获取验证码") {
                        model.requestCaptcha()
                    }
                    .secondaryAction()
                    .accessibilityHint("先完成安全验证，再发送短信")
                    .disabled(model.busy || model.secondsLeft > 0 || model.stage == .ready || model.stage == .awaitingExchange)
                    if model.stage == .idle {
                        Button("已有短信验证码，直接登录") { model.beginManualCode() }
                            .secondaryAction()
                            .disabled(model.busy || model.showCaptcha)
                            .accessibilityHint("使用官方 App 发到手机的验证码")
                    }
                }
                .sheet(isPresented: Binding(
                    get: { model.showCaptcha },
                    set: { if !$0 { model.cancelCaptcha() } }
                )) {
                    NavigationStack {
                        if let requestID = model.verification.id {
                            CaptchaSheet(model: model, requestID: requestID)
                            .id(requestID)
                            .navigationTitle("安全验证")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar { Button("取消") { model.cancelCaptcha() } }
                        }
                    }
                }
                if model.stage == .idle {
                    Button("仅测试易盾（不发短信）") { testingCaptcha = true }
                        .disabled(model.busy || model.showCaptcha)
                        .sheet(isPresented: $testingCaptcha) {
                            NavigationStack {
                                CaptchaDiagnostic()
                                    .navigationTitle("易盾自检")
                                    .navigationBarTitleDisplayMode(.inline)
                                    .toolbar { Button("完成") { testingCaptcha = false } }
                            }
                        }
                }
                if model.stage != .idle {
                    Button(model.stage == .ready ? "退出短信登录" : "取消本次登录") {
                        model.cancelLogin()
                    }
                }
                if !model.displayStatusText.isEmpty {
                    Text(model.displayStatusText).font(.callout).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                }
                if let explanation = model.localSMSMessage {
                    Text("服务端提示（仅本机显示）").font(.caption)
                    Text(verbatim: explanation).privacySensitive()
                }
                if !model.smsSummary.isEmpty {
                    ShareLink(item: model.smsSummary) {
                        Label("分享脱敏诊断", systemImage: "square.and.arrow.up")
                    }
                    DisclosureGroup("查看本次登录记录") {
                        Text(model.smsSummary).font(.footnote).textSelection(.enabled)
                    }
                    if !model.logs.isEmpty {
                        ShareLink(item: model.fullLog) {
                            Label("分享完整日志", systemImage: "doc.text")
                        }
                    }

                }
                Text("短信验证码").font(Design.headline).accessibilityHidden(true)
                SecureField("短信验证码", text: $model.vcode)
                    .accessibilityLabel("短信验证码")
                    .controlSize(.large)
                    .textContentType(.oneTimeCode)
                    .privacySensitive()
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
            }
            .disabled(model.busy)

            VStack(alignment: .leading, spacing: Design.small) {
                Button("短信登录") {
                    model.run { try await model.login() }
                }.disabled(!model.stage.canLogin(code: model.vcode))
                if model.stage == .awaitingExchange {
                    Button("重试凭证交换") { model.run { _ = try await model.exchange() } }
                }
                if !accountOnly {
                    Text("VIN（17 位）").font(Design.headline).accessibilityHidden(true)
                    SecureField("VIN（17 位）", text: $model.vin)
                        .accessibilityLabel("VIN（17 位）")
                        .controlSize(.large)
                        .privacySensitive()
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                    if !model.vehicleChoices.isEmpty {
                        ForEach(model.vehicleChoices) { choice in
                            Button(choice.label) { model.vin = choice.vin }
                        }
                    }
                    LazyVGrid(columns: Design.columns(for: typeSize), spacing: Design.small) {
                        Button("获取车辆") { model.run { _ = try await model.fetchVehicles() } }
                            .disabled(model.stage != .ready)
                        Button("白盒初始化") { model.run { try await model.whiteBoxInit() } }
                            .disabled(model.stage != .ready)
                        Button("查询钥匙") { model.run { try await model.queryKey() } }
                            .disabled(model.stage != .ready || model.normalizedVIN.count != 17 || model.keyPrepInFlight)
                        Button("下载钥匙") { model.run { try await model.downloadKey() } }
                            .disabled(!model.hasKeyID || model.keyPrepInFlight)
                        Button("时间同步") { model.run { try await model.timeSync() } }
                            .disabled(!model.hasKeyID)
                        Button("重置设备号") { model.confirmReset = true }
                    }
                }
            }
            .secondaryAction()
            .disabled(model.busy)
            .confirmationDialog("重置设备号将清除本次登录状态", isPresented: $model.confirmReset) {
                Button("确认重置", role: .destructive) { model.resetDevice() }
            }
            .padding(.vertical, Design.compact)
            if model.busy { ProgressView("正在请求，请稍候") }
            if model.stage == .ready { Text("已取得交换凭证 · 车辆授权待验证") }
            if !accountOnly, let latest = model.logs.first { Text(latest).font(Design.caption).foregroundStyle(Design.secondaryText) }
        }.panel().controlSize(.large)
    }
}

@MainActor
final class PresenceModel: ObservableObject {
    /// 0.86：App 级单例；AppDelegate 在后台/冷启动即可启动常驻无感，不依赖 SwiftUI 前台视图。
    static let shared = PresenceModel()
    let hasOwnerService = OwnerAccess().stage != .unavailable
    @Published private(set) var localSMSMessage: String?
    @Published private(set) var loginEvents: [String] = []
    var smsSummary: String {
        guard !loginEvents.isEmpty else { return "" }
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return (["登录诊断 \(version) (\(build))"] + loginEvents).joined(separator: "\n")
    }

    var fullLog: String {
        logs.reversed().filter { !FieldReport.isSensitive($0) }.joined(separator: "\n")
    }

    func recordLogin(_ summary: String) {
        let time = Date().formatted(date: .omitted, time: .standard)
        loginEvents = Array(loginEvents.suffix(23)) + ["\(time) \(summary)"]
        append(summary)
    }
    @Published private(set) var vehicleChoices: [VehicleChoice] = []
    @Published private(set) var verification = VerificationAttempt()
    @Published private(set) var captchaIndex = 0
    var captchaID: String {
        SMSVerification.candidates[min(captchaIndex, SMSVerification.candidates.count - 1)]
    }
    var showCaptcha: Bool { verification.id != nil }
    @Published var secondsLeft = 0
    @Published var codeStatus = ""
    @Published private(set) var stage = LoginStage.idle
    @Published var phone = "" {
        didSet { invalidateIdentity(previousPhone: oldValue, previousVIN: vin) }
    }
    @Published var vcode = ""
    // Editing VIN after login must not drop the session (VIN is chosen per vehicle).
    @Published var vin = "" {
        didSet {
            if oldValue != vin {
                field.resetOfficialKeyState(reason: "vehicleChanged")
                guard didFinishInit else { return }
                // E13 文案：换车或清空 VIN 时清掉旧查询提示及其兜底文字，旧车结果不再显示。
                clearQueryPrepStatus()
                invalidateKeyPrepForIdentityChange()
                triggerAutoPrepareKey(forceRetry: true)
                refreshPairingCode()
            }
        }
    }
    private var identity: LoginIdentity {
        LoginIdentity(phone: phone, vin: vin, device: Self.deviceID())
    }
    var normalizedVIN: String { identity.vin }

    private func invalidateIdentity(previousPhone: String, previousVIN: String) {
        let previous = LoginIdentity(phone: previousPhone, vin: previousVIN, device: api.session.deviceId)
        guard identity.requiresLogout(comparedTo: previous) else { return }
        let hadSession = stage != .idle || busy
        clearLogin()
        codeStatus = hadSession ? "身份已变更，已清除凭证。请重新获取验证码登录。" : ""
    }

    var hasKeyID: Bool {
        stage == .ready && !api.session.keyId.isEmpty && api.session.vin == normalizedVIN
    }
    var searchText: String {
        if conflict { return "标识冲突，暂停判断" }
        if targetFresh { return stateText }
        if everSawTarget { return "信号已过期（超过 15 秒未收到目标广播）" }
        if running { return suffix.isEmpty ? "浏览附近广播，点选本车" : "正在搜索车辆广播…" }
        return "未在扫描"
    }
    @Published var suffix = ""
    @Published var candidates: [String: Int] = [:]
    @Published var running = false
    @Published var stateText = "未启动"
    @Published var logs: [String] = []

    @Published var confirmReset = false
    @Published var busy = false
    private var lastSeen = Date.distantPast
    private var expiry: Task<Void, Never>?
    private var hits = 0
    private var backgroundHits = 0
    private var inBackground = false
    /// 0.95（E36）：最近一次记录的 scenePhase token，避免重复写生命周期原始诊断。
    private var lastLifecycleToken = ""
    private var lastCandidateLog = Date.distantPast
    private var lastRawRssiAt = Date.distantPast
    private var autoConnectTask: Task<Void, Never>?
    private static let lastConfirmedSuffixKey = "lastConfirmedSuffix"
    private var lastConfirmedSuffix: String {
        get { UserDefaults.standard.string(forKey: Self.lastConfirmedSuffixKey) ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: Self.lastConfirmedSuffixKey) }
    }
    @Published private(set) var sample: SignalSample?
    @Published private(set) var elapsed = 0
    @Published private(set) var results: [String: SignalSample] = [:]
    @Published private(set) var history = UserDefaults.standard.stringArray(forKey: "fieldReports") ?? []
    private var sampling: Task<Void, Never>?
    private var started = Date()
    private var hasSnapshot = false
    private var backgroundTotal = 0
    private var backgroundStart: TimeInterval?
    private var backgroundSeconds = 0

    @Published private(set) var band: SignalBand?
    @Published private(set) var zoneText = Approach.Zone.unknown.rawValue
    @Published private(set) var link = "自动连接关闭"
    @Published private(set) var probing = false
    @Published private(set) var armed = false
    @Published private(set) var handshakeLoaded = false
    @Published private(set) var loadedKeyId = ""
    @Published private(set) var loadedKeyVin = ""
    @Published private(set) var keyPrepInFlight = false
    @Published private(set) var keyPrepBlocked = false
    @Published private(set) var keyPrepOffline = false
    private var keyPrepController = KeyPrepController()
    /// E13 文案：查询成功时记录所属身份（账号|VIN|编号）；仅当仍与当前身份匹配才显示派生提示，换车/清空/换编号/退出自动失效或显式清空。
    @Published private(set) var queryPrepIdentity: String?
    private var didFinishInit = false
    @Published private(set) var authDone = false
    @Published private(set) var rkeStatus = "未测试"
    @Published private(set) var rkeBusy = false
    @Published private(set) var rkeActionUsed = false
    @Published private(set) var rangingAdvertiseStatus = "未开始"
    @Published private(set) var linkUp = false
    @Published private(set) var targetFresh = false
    @Published private(set) var everSawTarget = false
    @Published private(set) var conflict = false
    /// E18：本机按官方算法临时计算的 6 位配对码（仅内存/引导页屏幕显示；不写日志、摘要、磁盘，不自动输入）。
    @Published private(set) var computedPairingCode: String?
    private var targetManufacturerData: Data?
    /// 0.64 临时全量原始诊断（仅本机文件/此属性，不进安全摘要）：所有 RX/TX 帧十六进制。
    @Published private(set) var rawNotifyText = ""
    private let rawDiagFileURL: URL
    /// 0.96：独立后台运行记录器（只含固定 token 与数值，滚动保留最近 48 小时）。
    private let runtimeLogURL: URL
    private var runtimeLog = BackgroundRuntimeLog()
    private var runtimeObservers: [NSObjectProtocol] = []
    @Published private(set) var backgroundRuntimeRevision = 0
    /// 0.98（E59/E60）：独立停车周期统计（最近 3 个周期，只存相对时间/固定枚举/计数）。
    @Published private(set) var parkingRevision = 0
    private var parkingTracker = ParkingCycleTracker()
    private static let parkingCyclesKey = "parking.cycles.v1"
    /// 0.98（E71–E73/E78–E80）：只读影子适配层、耗电计数与保存节流（仅记录，不参与调度/门控/车控）。
    @Published private(set) var shadowRevision = 0
    private var shadowStats = PassiveShadowStats()
    private var shadowAdapter = PassiveShadowAdapter()
    private var shadowPersistGate = ShadowPersistGate()
    private var motionSampleGate = MotionSampleGate()
    private var shadowSession = 0
    private var lastShadowDigestStored: ShadowCycleSummary?
    private var shadowDigestDirty = false
    private var motionCaptureGen = 0
    private var motionSessionID = 0
    private static let shadowStatsKey = "passive.shadow.activity.v1"
    /// E74 补充：内存动作序号，仅用于 RKE 结果与人工动作配对，不写日志/导出。
    private var manualActionSeq = 0
    private var currentRKEActionID: String?
    /// 0.97（E42/E43/E45/E46/E47）：运行编号、启动来源、后台串行落盘、网络/解锁恢复与系统恢复状态。
    private let runtimeRunID = String(CryptoUtils.randomUUID().prefix(8))
    private var runtimeLaunchReason = "direct"
    private let runtimeWriteQueue = DispatchQueue(label: "com.risingkey.runtime-log", qos: .utility)
    private let networkMonitor = NWPathMonitor()
    private let networkMonitorQueue = DispatchQueue(label: "com.risingkey.network")
    private var lastNetworkSatisfied: Bool?
    private var restoreRecoveryPending = false
    private var lastRuntimeCallbackRecordAt = Date.distantPast
    /// E06 后续：扫描轮次/蓝牙中断代号；变化后旧的待确认候选必须重新点选。
    @Published private(set) var candidateEpoch = 0
    @Published private(set) var fieldSnap = FieldSnapshot.empty
    @Published private(set) var connecting = false
    @Published private(set) var authFailed = false
    let field: FieldSession
    private var attemptToken = 0
    private var observationGeneration = 0
    private var localDisconnect = false
    private var suppressIccdFailure = false
    private var bluetoothWasUnavailable = false
    /// 0.82：无感循环（自动重连）开关与状态；仅在本轮运行、已连接且测距广播已启动、未使用 RKE 动作时生效。
    /// 0.83：原厂 App 并没有按锁车状态重连；默认关闭，只作为实验兜底，先验证原厂 03/01 运动状态上报的纯同连接无感。
    @Published var autoRearmEnabled = false {
        didSet {
            if !autoRearmEnabled { rearm.reset() }
            refreshRearmStatus()
        }
    }
    @Published private(set) var autoRearmStatus = "未启用"
    /// 0.86：常驻无感（日常模式）开关与状态；开启状态持久化，冷启动/系统回收后自动恢复。
    @Published private(set) var passiveEnabled = UserDefaults.standard.bool(forKey: "passive.enabled")
    @Published private(set) var passiveStatus = "未开启"
    /// 0.90：原厂感应距离/灵敏度档位（1 最近 … 3 默认 … 5 最远）；按所选项选择 5 档标定资料并下发。
    @Published private(set) var sensitivityLevel: Int
    /// 0.90：5 档标定资料（只在内存/Keychain，不写日志/摘要/磁盘明文）。
    private var calibrationProfiles: [Int: AuxiliaryInfo] = [:]
    static let sensitivityLabels = ["最近", "较近", "默认", "较远", "最远"]
    static func sensitivityLabel(_ level: Int) -> String {
        guard (1...5).contains(level) else { return "默认" }
        return sensitivityLabels[level - 1]
    }
    /// 0.88：首页/调试页与引导页共用同一状态文案，避免开启开关后不同页面显示矛盾。
    var passiveDisplayStatus: String { passiveEnabled ? passiveStatus : "未开启" }
    var passiveLoopAlive: Bool {
        guard let task = passiveLoopTask else { return false }
        return !task.isCancelled
    }
    /// 0.93：首页/引导页/诊断页共用的健康等级，综合蓝牙、链路、认证、测距广播与车端事件新鲜度。
    var passiveHealthLevel: PassiveHealthLevel {
        let fresh: Bool
        if let frame = lastCarFrameAt {
            fresh = Date().timeIntervalSince(frame) <= 15
        } else {
            fresh = false
        }
        return PassiveHealthPolicy.level(PassiveHealthInput(
            passiveEnabled: passiveEnabled,
            keyReady: currentKeyReady,
            suffixSelected: passiveTargetSuffix != nil,
            running: running,
            loopAlive: passiveLoopAlive,
            bluetoothAvailable: !bluetoothWasUnavailable,
            connecting: connecting,
            reconnecting: autoRearmDisconnecting,
            linkUp: linkUp,
            authOK: fieldSnap.carAuthNotify?.hasPrefix("成功") == true,
            rangingStarted: connectionRangingStarted,
            eventFresh: fresh,
            fieldEnded: fieldSnap.ended,
            failures: passiveFailures,
            retryScheduled: passiveStartRetryAt != nil))
    }
    var passiveHealthLabel: String { passiveHealthLevel.label }
    var passiveHealthSymbol: String {
        switch passiveHealthLevel {
        case .normal: return "checkmark.circle.fill"
        case .waiting: return "clock"
        case .recovering: return "arrow.clockwise.circle.fill"
        case .abnormal: return "exclamationmark.triangle.fill"
        case .unavailable: return "xmark.octagon.fill"
        case .off: return "circle.dashed"
        }
    }
    var passiveHealthColor: Color {
        switch passiveHealthLevel {
        case .normal: return .green
        case .waiting: return .blue
        case .recovering: return .yellow
        case .abnormal: return .orange
        case .unavailable: return .red
        case .off: return Design.secondaryText
        }
    }
    var passiveHealthOK: Bool { passiveHealthLevel == .normal }

    /// 0.88：脱敏常驻运行摘要（只含固定阶段、布尔、计数与时间差；不含 UUID、VIN、RSSI 数值、帧内容）。
    var passiveHealthSummary: String {
        let now = Date()
        func age(_ date: Date?) -> String {
            guard let date else { return "none" }
            return String(format: "%.1fs", max(0, now.timeIntervalSince(date)))
        }
        let active = passiveHealthOK
        let level = passiveHealthLevel
        let enabled = passiveEnabled ? 1 : 0
        let loop = passiveLoopAlive ? 1 : 0
        let round = running ? 1 : 0
        let link = linkUp ? 1 : 0
        let auth = fieldSnap.carAuthNotify?.hasPrefix("成功") == true ? 1 : 0
        let ranging = connectionRangingStarted ? 1 : 0
        let known = knownPeripheralID != nil ? 1 : 0
        let bluetooth = bluetoothWasUnavailable ? 0 : 1
        let failures = passiveFailures
        let reconnects = autoRearmCount
        let lockFresh = awayRebuildArmed ? 1 : 0
        let quiet = postLeaveQuiet ? 1 : 0
        return "常驻健康: phase=\(passivePhaseToken(at: now)) active=\(active ? 1 : 0) level=\(level.rawValue) enabled=\(enabled) loop=\(loop) round=\(round) link=\(link) auth=\(auth) ranging=\(ranging) knownCar=\(known) bt=\(bluetooth) failures=\(failures) reconnects=\(reconnects) lockFresh=\(lockFresh) quiet=\(quiet) loopRestarts=\(passiveLoopRestarts) tickAge=\(age(lastPassiveTickAt)) frameAge=\(age(lastCarFrameAt)) rssiAge=\(age(lastConnRSSIAt))"
    }

    /// 0.88：实际运行阶段 token；界面状态、健康摘要和健康检查都从同一组真实状态推导。
    private func passivePhaseToken(at now: Date = Date()) -> String {
        guard passiveEnabled else { return "off" }
        guard currentKeyReady else { return "waitingKey" }
        guard passiveTargetSuffix != nil else { return "needVehicle" }
        if bluetoothWasUnavailable { return "bluetoothOff" }
        if autoRearmDisconnecting { return "reconnecting" }
        if connecting { return "connecting" }
        if linkUp {
            guard fieldSnap.carAuthNotify?.hasPrefix("成功") == true else { return "linkedWaitingAuth" }
            guard connectionRangingStarted else { return "linkedWaitingRanging" }
            if postLeaveQuiet { return "quiet" }
            if let frame = lastCarFrameAt, now.timeIntervalSince(frame) > 15 { return "staleLink" }
            return "ready"
        }
        if fieldSnap.ended { return "backoff" }
        if let retry = passiveStartRetryAt, now < retry { return "retryThrottle" }
        if !running { return "stoppedRound" }
        return "waitingVehicle"
    }
    private var passiveLoopTask: Task<Void, Never>?
    private var passiveGeneration = 0
    private var passiveInternalRestart = false
    private var passiveFailures = 0
    /// 仅作退避/最近异常时间基准（失败时更新为失败时间）；实际提交 CoreBluetooth 的时刻另存 passiveSubmittedAt。
    private var passiveLastAttemptAt: Date?
    private var passiveSubmittedAt: Date?
    private var passiveConnectedAt: Date?
    private var passiveStartRetryAt: Date?
    /// 0.91：本轮连接是否到过“认证成功 + 测距广播已启动”；用于区分正常掉线与真正连接失败。
    private var passiveLinkBusinessReady = false
    private var passiveResumeToken = 0
    /// 0.88（E18–E25）：常驻健康检查用时间戳与循环任务令牌；只在本机内存，不写摘要中任何标识或信号值。
    private var passiveLoopToken: UUID?
    private var lastPassiveTickAt: Date?
    private var lastCarFrameAt: Date?
    private var lastConnRSSIAt: Date?
    private var passiveLoopRestarts = 0
    private var passiveStaleNoticeShown = false
    private var passiveNeedsFreshRound = false
    private var passiveBackoffNoticeShown = false
    private var passiveBooted = false
    private var personalizedSentForConnection = false
    private static let passiveEnabledKey = "passive.enabled"
    /// 0.90：用户主动停止过常驻后不再自动开启；再次手动开启会清除该标记。
    private static let passiveUserDisabledKey = "passive.userDisabled"
    private static let sensitivityLevelKey = "passive.sensitivityLevel"
    /// 0.87：记住本车 CBPeripheral UUID（不写日志/摘要），用于锁屏后台不依赖广播扫描的挂起连接。
    private static let knownPeripheralKey = "passive.peripheralID"
    private var knownPeripheralID: UUID? {
        UserDefaults.standard.string(forKey: Self.knownPeripheralKey).flatMap { UUID(uuidString: $0) }
    }
    private var autoRearmDisconnecting = false
    private var lastConnRSSIRequestAt: TimeInterval?
    private var lastConnRSSILogAt = Date.distantPast
    @Published private(set) var appStatusText = "未开始"
    private let motionManager = CMMotionManager()
    private var motionMoving = false
    private var appStatusTask: Task<Void, Never>?
    private var lastAppStatusAt: Date?
    private var lastAppStatusValue: AppStatusPolicy.Status?
    private var connectionRangingStarted = false
    /// 0.87：自动重连改用已连接 RSSI 采样（不依赖关屏后停止的广播扫描）；近门限放宽到 -70 dBm，采样间隔上限 6 秒。
    private var rearm = RearmPolicy(farThreshold: -80, nearThreshold: -70, gapReset: 6.0)
    private var lastRearmSampleAt: TimeInterval?
    private var rearmGeneration = 0
    private var autoRearmCount = 0
    private static let maxAutoRearmsPerRound = 12
    /// 0.89：行车保护。本次连接收到车端 0d（上车/P 档上高压）后，必须连续远离 20 秒才确认走远，避免车内信号抖动触发重连。
    private var carInUseGuard = false
    private static let carInUseFarHold: TimeInterval = 20.0
    /// 0.89：仅用于原始诊断的心跳第 15 字节（0-based 14）变化留痕，不写摘要、不赋予控制含义。
    private var lastHeartbeatByte14: UInt8?
    /// 0.91：本连接见过解锁（0c/0d/b14=00）后，车端回锁（0b 或 b14=23）才允许“锁车走远提前重建”。
    private var connectionUnlockedOnce = false
    private var connectionUnlockedAt: TimeInterval?
    private var connectionSawCarInUse = false
    private var lastCarStatusLockNotifyAt: TimeInterval?
    private var awayRebuildArmed = false
    private var awayRebuildPolicy = AwayRebuildPolicy()
    /// 0.98：超时回锁恢复（离开证据 -> 再接近证据）
    private var timeoutRelockRecovery = TimeoutRelockRecoveryPolicy()
    /// 0.92：锁车离开后的短暂活跃窗口（默认 2 分钟）；窗口结束后进入后台静默，只保留系统 BLE 回调与挂起连接。
    private static let postLeaveActiveWindow: TimeInterval = 120.0
    private static let quietRSSIInterval: TimeInterval = 15.0
    private static let driveRSSIInterval: TimeInterval = 3.0
    private static let driveGuardIdle: TimeInterval = 60.0
    private var postLeaveActiveUntil: TimeInterval?
    private var postLeaveQuiet = false
    private var awaitingFreshConnectionAfterLock = false
    private var freshConnectionAfterLock = false
    /// 0.92：最近一次收到 0d 的时间；0d 停发超过 60 秒视为行车结束，解除 20 秒走远保护。
    private var lastCarInUseAt: Date?
    /// 0.98（E53/E54）：弱信号证据闸门、滚动自动提交预算（跨轮保留，不因单次成功/回前台/目标重见清零）。
    private var signalGate = WeakSignalGate()
    private var weakSignalHoldUntil: TimeInterval?
    private var weakSignalHoldTimer: Timer?
    private var lastScanEventResumeAt: TimeInterval = 0
    /// 活动限速沿用 4/60（0.97 同一停靠首次返回需要 3 次提交，不能被 2/60 卡死首次回程）；
    /// 2/60 新限速先以影子预算记录判定，不改变当前行为，待离线回放/实车对照后切换。
    private var autoSubmitBudget = AutoSubmitBudget(window: 60, limit: 4)
    private var autoSubmitShadowBudget = AutoSubmitBudget(window: 60, limit: 2)
    private var autoBudgetLimitLogged = false
    /// 0.98（E68 复查）：预算受限期间按系统等待来源分段计时；额度回补不等于连接恢复。
    private var autoBudgetWaitCoverage = WaitCoverageTracker()
    /// 0.98（E56）：人工接手（绕过自动退避；从点击起算独立截止时间，可取消；本次人工连接期间暂停自动重连）。
    private var manualTakeoverRequested = false
    @Published private(set) var manualTakeoverActive = false
    private var manualTakeoverWindow: ManualTakeoverWindow?
    private var manualTakeoverTimer: Timer?
    /// 0.98（E56）：人工接手尝试单独记账；失败不污染自动退避计数，也不占自动提交预算。
    private var manualAttemptInFlight = false
    private var didHandleFirstActive = false
    private var appIsInBackground: Bool {
        inBackground || UIApplication.shared.applicationState == .background
    }
    private var autoRearmEligible: Bool {
        running && autoRearmEnabled && linkUp && fieldSnap.localResponseSent && !fieldSnap.authFailed && !connecting
            && connectionRangingStarted && !rkeBusy && !rkeActionUsed
            && !fieldSnap.ended && !conflict
            && !manualTakeoverActive && !manualTakeoverRequested
    }

    /// E13：本机内存钥匙必须属于当前账号/当前 VIN 且已载入，才允许消耗本轮连接请求。
    var currentKeyReady: Bool {
        stage == .ready && handshakeLoaded && handshake != nil && !loadedKeyId.isEmpty
            && loadedKeyId == api.session.keyId && loadedKeyVin == normalizedVIN && normalizedVIN.count == 17
    }
    private var passiveTargetSuffix: String? {
        for candidate in [lastConfirmedSuffix, saved?.suffix ?? "", suffix] {
            let upper = candidate.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            if ScanPolicy.suffix(upper) == upper, !upper.isEmpty { return upper }
        }
        return nil
    }
    var passiveStartBlocker: String? {
        if stage != .ready || api.session.tspToken.isEmpty { return "需要登录并恢复会话" }
        if !currentKeyReady { return "本机钥匙尚未就绪" }
        if passiveTargetSuffix == nil { return "需先扫描并确认一次本车" }
        return nil
    }
    var canStartPassive: Bool { passiveStartBlocker == nil }
    /// 0.98：自动退避/弱信号等待/本轮已结束/自动连接挂起等状态下，允许人工立即接手重连（不关闭常驻无感）。
    var canManualTakeover: Bool {
        passiveEnabled && currentKeyReady && passiveTargetSuffix != nil
            && !conflict && !bluetoothWasUnavailable && !linkUp && !autoRearmDisconnecting
            && !manualTakeoverActive && !manualTakeoverRequested
    }
    var keyPrepStatusText: String {
        if currentKeyReady { return "本机钥匙已载入（车辆未确认）" }
        if keyPrepInFlight { return "正在准备钥匙…" }
        if stage != .ready || normalizedVIN.count != 17 || api.session.keyId.isEmpty {
            return "需要登录、查询钥匙或选择车辆"
        }
        if keyPrepBlocked { return "需确认绑定或授权（已停止自动准备）" }
        if keyPrepOffline { return "缺网络：联网回到前台后自动准备" }
        return "尚未准备钥匙（可使用高级页下载或回前台自动准备）"
    }
    /// E13 文案：查询后的提示由实时准备状态派生（与首页 keyPrepStatusText 同源）；仅对当前仍匹配的车辆/编号显示，完成/离线/暂停/就绪后不再显示“正在自动准备”。
    var queryPrepStatusText: String? {
        guard KeyPrepController.queryStatusVisible(queryIdentity: queryPrepIdentity, currentIdentity: keyPrepIdentity) else { return nil }
        return keyPrepController.queryStatusText(isReady: currentKeyReady)
    }
    var displayStatusText: String { queryPrepStatusText ?? codeStatus }
    var canConnectIccd: Bool {
        FieldSession.canConnect(running: running, linkUp: linkUp, connecting: connecting, conflict: conflict,
                                targetFresh: targetFresh, armed: armed, probing: probing,
                                hasTarget: targetPeripheral != nil, ended: fieldSnap.ended,
                                keyReady: currentKeyReady)
    }
    /// 0.71：RKE 仅允许在车端明确返回 03/02 value=00（认证成功）之后测试。
    var canRKE: Bool {
        linkUp && authDone && !authFailed && !connecting && !fieldSnap.ended
            && fieldSnap.carAuthNotify?.hasPrefix("成功") == true
    }
    var fieldSummaryText: String { field.exportSummary() }
    /// 0.92：独立诊断日志页使用的只读导出入口（系统日志按时间正序，原始诊断文件只读分享）。
    var systemLogText: String { logs.reversed().joined(separator: "\n") }
    var rawDiagFileURLForExport: URL { rawDiagFileURL }
    var diagnosticHeaderText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        let commit = Bundle.main.infoDictionary?["RKShortCommit"] as? String ?? "dev"
        return "RisingKey \(version) (\(build)) · \(commit) · iOS \(UIDevice.current.systemVersion)"
    }
    /// 0.96：后台运行分析页只读文本（不含敏感信息）。
    var backgroundRuntimeReportText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        let commit = Bundle.main.infoDictionary?["RKShortCommit"] as? String ?? "dev"
        let now = Date()
        _ = backgroundRuntimeRevision
        return runtimeLog.report(now: now.timeIntervalSince1970,
                                 lowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled)
            .text(version: version, build: build, shortCommit: commit, generatedAt: now, runID: runtimeRunID)
    }
    var backgroundRuntimeEventsText: String {
        _ = backgroundRuntimeRevision
        return runtimeLog.eventsText(now: Date().timeIntervalSince1970)
    }
    var backgroundRuntimeEventCount: Int {
        _ = backgroundRuntimeRevision
        return runtimeLog.events.count
    }
    var backgroundRuntimeLastEventAt: Date? {
        _ = backgroundRuntimeRevision
        guard let t = runtimeLog.events.map(\.t).max() else { return nil }
        return Date(timeIntervalSince1970: t)
    }
    var backgroundRuntimeEventTimes: [Date] {
        _ = backgroundRuntimeRevision
        return runtimeLog.events.map { Date(timeIntervalSince1970: $0.t) }
    }
    var backgroundRuntimeRetryPlanCount: Int {
        _ = backgroundRuntimeRevision
        return runtimeLog.tasks.count
    }
    var parkingCycleCount: Int {
        _ = parkingRevision
        _ = shadowRevision
        return parkingTracker.allCycles.count
    }
    var parkingCyclesText: String {
        _ = parkingRevision
        _ = shadowRevision
        return parkingTracker.reportText() + "\n\n" + passiveShadowText
    }
    /// 0.98（E71–E73/E78–E80）：只读影子摘要（计数/相对时长/固定枚举，仅本机），随停车周期文本一起复制导出。
    var passiveShadowText: String {
        _ = shadowRevision
        let mono = MonotonicClock.now()
        let motion = shadowAdapter.motion.summary(at: mono)
        let conn = shadowAdapter.connectionTrend.summary(at: mono)
        let scan = shadowAdapter.scanTrend.summary(at: mono)
        let lines = [
            shadowStats.reportText(poll: shadowAdapter.poll.summary),
            "运动行为：\(motion.state.rawValue) 有效样本\(motion.validSamples) 运动占比\(Int((motion.movingRatio * 100).rounded()))% · 连接趋势：\(conn.trend.rawValue) 缺桶\(conn.missingBuckets) 突发\(conn.burstSamples) 倒退\(conn.backwardsSamples) · 扫描趋势：\(scan.trend.rawValue) 缺桶\(scan.missingBuckets) 突发\(scan.burstSamples) 倒退\(scan.backwardsSamples)",
            "当前停车周期\(shadowAdapter.currentCycle.text())"
        ]
        return lines.joined(separator: "\n")
    }

    @Published var resumeScan = false {
        didSet { remember() }
    }
    private var route = Approach()
    private var gate = ProbeGate()
    private var observed: UUID?
    private var restored = false
    @Published private var manual = false
    private var events: [String] = []
    private var track: [String] = []
    private var lastTrack = Date.distantPast
    private var armTimeout: Task<Void, Never>?
    private var armDate: Date?

    private struct Profile: Codable {
        var suffix: String
        var device: UUID?
        var band: SignalBand?
    }
    private static let profileKey = "resumeScan05"
    private var saved: Profile? {
        guard let data = UserDefaults.standard.data(forKey: Self.profileKey) else { return nil }
        return try? JSONDecoder().decode(Profile.self, from: data)
    }

    func restoreOnce() {
        guard !restored else { return }
        restored = true
        guard !running, let profile = saved, !profile.suffix.isEmpty,
              ScanPolicy.suffix(profile.suffix) == profile.suffix else { return }
        suffix = profile.suffix
        toggle()
        observed = profile.device
        band = profile.band
        resumeScan = true
        append("已恢复目标扫描，单次连接未启用")
    }

    private func remember() {
        guard resumeScan, running, !suffix.isEmpty, !conflict else {
            UserDefaults.standard.removeObject(forKey: Self.profileKey)
            return
        }
        let profile = Profile(suffix: suffix, device: observed, band: band)
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: Self.profileKey)
        }
    }

    func forgetProfile() {
        guard !running else { return }
        resumeScan = false
        observed = nil
        suffix = ""
        band = nil
        results.removeAll()
        append("已清除扫描目标与标定偏好，历史报告可单独清空")
    }

    var step: String {
        if !running { return "留空浏览或填写已确认的后缀" }
        if armed || probing { return "单次连通测试" }
        if suffix.isEmpty { return "点选已核实的车辆广播" }
        if conflict { return "设备标识变化或后缀重复，请停止并核实" }
        if sample != nil { return "保持亮屏静止，等倒计时结束" }
        if results.isEmpty && band != nil { return "已恢复上次标定" }
        for name in SignalSample.positions.prefix(2) where results[name]?.median == nil {
            return "请在 " + name + " 处采样"
        }
        if band == nil { return "信号区分不足，请复测近、中、远档" }
        if results[SignalSample.positions[2]] == nil { return "有安全空间时补测 10 米" }
        return "在 3 米处等确认远处，再走回车旁"
    }

    var canArm: Bool {
        running && !suffix.isEmpty && !conflict && !manual && !probing &&
        sample == nil && band != nil && observed != nil
    }

    private func event(_ text: String) {
        events.append("+\(Int(Date().timeIntervalSince(started)))s " + text)
        if events.count > 60 { events.removeFirst() }
        append(text)
        archive()
    }

    private func clearRoute() {
        route = Approach()
        zoneText = route.zone.rawValue
    }

    func arm() {
        guard canArm else { return }
        clearRoute()
        gate.set(true)
        armed = true
        armDate = Date()
        link = "已启用 3 分钟，先在 3 米处等远处确认"
        event(link)
        armTimeout?.cancel()
        armTimeout = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 180_000_000_000) } catch { return }
            guard let self, self.armed else { return }
            self.cancelProbe()
            self.event("单次连接等待超时")
        }
    }

    func cancelProbe() {
        armTimeout?.cancel()
        gate.set(false)
        if armed { link = "单次连接已取消" }
        armed = false
        scanner?.endProbe()
        probing = false
    }

    private func processSignal(_ p: CBPeripheral, _ rssi: Int) {
        let now = Date()
        if now.timeIntervalSince(lastTrack) >= 1 {
            lastTrack = now
            let second = Int(now.timeIntervalSince(started))
            track.append("\(second)/\(inBackground ? "后" : "前")/\(ScanPolicy.signal(rssi))")
            if track.count > 360 { track.removeFirst() }
        }
        if armed, let armDate, now.timeIntervalSince(armDate) >= 180 { cancelProbe() }
        guard let band, sample == nil, !conflict,
              let change = route.observe(rssi, at: now.timeIntervalSinceReferenceDate, band: band) else {
            if zoneText != route.zone.rawValue { zoneText = route.zone.rawValue }
            return
        }
        zoneText = route.zone.rawValue
        event(change.rawValue + (inBackground ? "（后台）" : "（前台）"))
        if armed && route.zone == .far { link = "已确认远处，可锁屏走近" }
        guard canArm, armed, gate.consume(change) else { return }
        armTimeout?.cancel()
        armed = false
        probing = true
        link = "仅测试蓝牙连通性…"
        event(link)
        scanner?.testLink(p)
    }

    var report: String {
        let date = started.formatted(date: .numeric, time: .standard)
        var lines = ["\(date) · 无感验证 0.9 · iOS " + UIDevice.current.systemVersion,
                     "目标回调 \(hits) 次，后台 \(backgroundTotal) 次，已结束的后台时段合计 \(backgroundSeconds) 秒"]
        for key in SignalSample.positions {
            guard let result = results[key] else { continue }
            lines.append(result.summary)
            lines.append("逐秒 dBm（– 表示无读数） " + result.series)
        }
        if let band { lines.append(band.summary) }
        lines += events
        if !track.isEmpty { lines.append("秒/前后台/信号 " + track.joined(separator: " ")) }
        return (lines + logs.reversed().filter { !FieldReport.isSensitive($0) }).joined(separator: "\n")
    }

    private func archive() {
        guard !suffix.isEmpty else { return }
        var list = history
        if hasSnapshot && !list.isEmpty { list.removeFirst() }
        list.insert(report, at: 0)
        history = Array(list.prefix(3))
        hasSnapshot = true
        UserDefaults.standard.set(history, forKey: "fieldReports")
    }

    func clearHistory() {
        hasSnapshot = false
        history = []
        UserDefaults.standard.removeObject(forKey: "fieldReports")
    }

    func beginSample(_ position: String) {
        guard running, !suffix.isEmpty, !conflict, !armed, !probing, sample == nil else { return }
        elapsed = 0
        sample = SignalSample(position: position, start: ProcessInfo.processInfo.systemUptime)
        append("开始标定 " + position)
        sampling = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 250_000_000) } catch { return }
                guard let self, let current = self.sample else { return }
                let age = Int(ProcessInfo.processInfo.systemUptime - current.start)
                if age >= SignalSample.duration {
                    self.results[position] = current
                    self.sample = nil
                    self.clearRoute()
                    self.band = SignalBand(self.results)
                    self.remember()
                    self.append(current.summary)
                    self.archive()
                    return
                }
                if self.elapsed != age { self.elapsed = age }
            }
        }
    }

    func cancelSample() {
        guard sample != nil else { return }
        sampling?.cancel()
        sample = nil
        append("本档标定取消，保留已完成的结果")
    }

    func recordPhase(_ phase: ScenePhase) {
        // 0.95（E36）：把前后台切换写入持久原始诊断（含 App 当前状态与内部后台标志），便于还原被挂起/唤醒时间线。
        let lifecycleToken: String
        if phase == .active { lifecycleToken = "active" }
        else if phase == .background { lifecycleToken = "background" }
        else if phase == .inactive { lifecycleToken = "inactive" }
        else { lifecycleToken = "unknown" }
        if lastLifecycleToken != lifecycleToken {
            lastLifecycleToken = lifecycleToken
            recordRawDiag("LIFECYCLE scene=\(lifecycleToken) appState=\(UIApplication.shared.applicationState.rawValue) bg=\(inBackground ? 1 : 0)")
            recordRuntime("scene", detail: lifecycleToken)
        }
        // 0.100：保存进入本函数时的后台状态，块内会提前恢复前台语义，后续分支不能再看已被改写的 inBackground。
        let wasInBackground = inBackground
        let manualExpired = checkManualTakeoverDeadline()
        // 0.98（E68）：后台 Timer 不保证执行；前后台切换时也按当前单调时间核对弱信号暂停截止。
        if phase == .active || phase == .background { expireWeakSignalHoldIfNeeded() }
        if phase == .active {
            // 0.98（E58）：只有首次前台或真正从后台返回才做回前台恢复；控制中心/系统弹窗的 inactive→active 不触发重建或清退避。
            if wasInBackground || !didHandleFirstActive {
                didHandleFirstActive = true
                inBackground = false
                triggerAutoPrepareKey(forceRetry: true)
                maybeAutoEnableDailyPassive(reason: "foreground")
                if passiveEnabled, !manualExpired, !manualTakeoverActive, !manualTakeoverRequested {
                    // 0.98（E60）：回前台先落盘上一周期的停车统计数据，再做健康检查/重试。
                    let foregroundMono = MonotonicClock.now()
                    parkingTracker.accrue(at: foregroundMono)
                    if parkingTracker.current != nil { persistParkingCycles() }
                    accrueShadowObservation(at: foregroundMono)
                    persistPassiveShadow(force: true)
                    // 0.100：回前台若处于后台静默，先退出静默并重开活跃窗口，再做健康检查/重试。
                    if passiveEnabled { exitPostLeaveQuietOnForegroundIfNeeded() }
                    // 0.91：回前台清掉后台期间累积的失败退避，并立即重试/重建挂起连接。
                    passiveHealthCheck(reason: "foreground")
                    if currentKeyReady && !running {
                        startPassiveRuntimeIfNeeded(reason: "foreground")
                    }
                }
                // 0.98：后台不能新建 Live Activity（visibility code 7），回前台后补建。
                if deferredLiveActivityStart, running || passiveEnabled {
                    deferredLiveActivityStart = false
                    beginLiveActivityIfNeeded()
                }
            }
        }
        guard running else { return }
        if phase == .background && !inBackground {
            cancelSample()
            backgroundStart = MonotonicClock.now()
            inBackground = true
            backgroundHits = 0
            // 0.98（E53）：前台无活跃窗口的弱信号暂停在转后台时退出，保留系统挂起连接作为等待手段。
            if signalGate.holding, postLeaveActiveUntil == nil {
                clearWeakSignalHold()
                field.noteProtocol("weakSignalClear", detail: "background")
                recordRuntime("weakSignalClear", detail: "background")
            }
            field.appBackground()
            append("进入后台")
            archive()
            // 0.94：进入后台时若本轮已结束（退避中）或没有挂起连接，立即补一轮挂起连接，避免挂起后无蓝牙事件可等。
            if passiveEnabled { rearmBackgroundPendingConnectIfNeeded(reason: "background") }
        } else if phase == .active && wasInBackground {
            inBackground = false
            scanner?.checkScan()
            let now = MonotonicClock.now()
            let seconds = Int(now - (backgroundStart ?? now))
            backgroundSeconds += seconds
            let wasFresh = targetFresh
            field.appForeground()
            if wasFresh {
                if !targetFresh {
                    expiry?.cancel()
                    expiry = nil
                    observationGeneration += 1
                    targetPeripheral = nil
                    authDone = false
                    clearRoute()
                    append("后台空窗超过 15 秒，旧目标新鲜度已失效，等待新广播")
                } else if !ScanPolicy.fresh(Date().timeIntervalSince(lastSeen)) {
                    expireTarget()
                    append("回到前台校验：已超过 15 秒未收到目标广播，等待新广播")
                } else {
                    observationGeneration += 1
                    startExpiry(generation: observationGeneration)
                }
            }
            append("回到前台，后台 \(seconds) 秒，目标广播 \(backgroundHits) 次")
            archive()
        }
    }

    private static func deviceID() -> String {
        if let saved = UserDefaults.standard.string(forKey: "installDeviceID"), !saved.isEmpty { return saved }
        let id = CryptoUtils.randomUUID()
        UserDefaults.standard.set(id, forKey: "installDeviceID")
        return id
    }

    private var api: RisingKeyAPI

    init() {
        let storedLevel = UserDefaults.standard.integer(forKey: Self.sensitivityLevelKey)
        sensitivityLevel = (1...5).contains(storedLevel) ? storedLevel : 3
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        rawDiagFileURL = docs.appendingPathComponent("RisingKeyRawDiag.log")
        let runtimeURL = docs.appendingPathComponent("RisingKeyBackgroundRuntime.json")
        runtimeLogURL = runtimeURL
        var loadedRuntimeLog = BackgroundRuntimeLog()
        if let data = try? Data(contentsOf: runtimeURL) {
            if let snapshot = try? JSONDecoder().decode(BackgroundRuntimeSnapshot.self, from: data) {
                loadedRuntimeLog = BackgroundRuntimeLog(events: snapshot.events, tasks: snapshot.tasks)
            } else if let saved = try? JSONDecoder().decode([BackgroundRuntimeEvent].self, from: data) {
                loadedRuntimeLog = BackgroundRuntimeLog(events: saved)
            }
        }
        loadedRuntimeLog.prune(now: Date().timeIntervalSince1970)
        runtimeLog = loadedRuntimeLog
        if let data = UserDefaults.standard.data(forKey: Self.parkingCyclesKey),
           let savedCycles = try? JSONDecoder().decode([ParkingCycleRecord].self, from: data) {
            parkingTracker = ParkingCycleTracker(recent: savedCycles)
        }
        if let data = UserDefaults.standard.data(forKey: Self.shadowStatsKey),
           let savedStats = try? JSONDecoder().decode(PassiveShadowStats.self, from: data) {
            shadowStats = savedStats
            shadowStats.resetAccrualBaseline()
        }
        let fieldStore = FieldReportStore(directory: docs.appendingPathComponent("RisingKeyFieldReports", isDirectory: true).path)
        let info = FieldRunInfo(
            appVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?",
            build: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?",
            shortCommit: Bundle.main.infoDictionary?["RKShortCommit"] as? String ?? "dev",
            platform: "iOS " + UIDevice.current.systemVersion)
        let session = FieldSession(info: info, store: fieldStore)
        self.field = session
        var restored = RisingKeyAPI(deviceId: PresenceModel.deviceID())
        if let saved = SessionVault.load(), let tsp = saved["tspToken"], !tsp.isEmpty {
            if let device = saved["deviceId"], !device.isEmpty { restored.session.deviceId = device }
            if let udid = saved["udid"] { restored.session.udid = udid }
            restored.session.capiToken = saved["capiToken"] ?? ""
            restored.session.tspToken = tsp
            restored.session.userId = saved["userId"]
            restored.session.tenantCode = saved["tenantCode"] ?? "R_Tenant"
            restored.session.vin = saved["vin"] ?? ""
            restored.session.keyId = saved["keyId"] ?? ""
            api = restored
            stage = .ready
            vin = saved["vin"] ?? ""
            codeStatus = "已恢复上次登录"
        } else {
            api = restored
        }
        if stage == .ready { restoreKeyVaultIfPossible() }
        passiveEnabled = UserDefaults.standard.bool(forKey: Self.passiveEnabledKey)
        if let stored = UserDefaults.standard.stringArray(forKey: "fieldReports") {
            let cleaned = stored.map { FieldReport.scrub($0) }
            if cleaned != stored {
                history = cleaned
                UserDefaults.standard.set(cleaned, forKey: "fieldReports")
            }
        }
        session.onChange = { [weak self] snap in self?.applyField(snap) }
        _ = session.recoverOnLaunch()
        if let savedRaw = try? String(contentsOf: rawDiagFileURL, encoding: .utf8) {
            rawNotifyText = String(savedRaw.suffix(400_000))
        }
        let center = NotificationCenter.default
        runtimeObservers.append(center.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification,
                                                    object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.recordRuntime("memoryWarning") }
        })
        runtimeObservers.append(center.addObserver(forName: Notification.Name.NSProcessInfoPowerStateDidChange,
                                                    object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.recordRuntime("lowPower", detail: ProcessInfo.processInfo.isLowPowerModeEnabled ? "on" : "off")
            }
        })
        runtimeObservers.append(center.addObserver(forName: UIApplication.protectedDataDidBecomeAvailableNotification,
                                                    object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.handleProtectedDataAvailable() }
        })
        networkMonitor.pathUpdateHandler = { [weak self] path in
            let satisfied = path.status == .satisfied
            Task { @MainActor in self?.handleNetworkPath(satisfied: satisfied) }
        }
        networkMonitor.start(queue: networkMonitorQueue)
        didFinishInit = true
    }

    /// 0.97（E43）：记录事件在后台串行队列批量/异步落盘，不阻塞主线程；快照含事件与重试任务。
    private func recordRuntime(_ kind: String, detail: String = "", plannedDelay: TimeInterval? = nil) {
        AutoEventRecorder.shared.record(category: "key", event: kind,
                                        details: detail.isEmpty ? [:] : ["detail": String(detail.prefix(300))])
        let now = Date().timeIntervalSince1970
        runtimeLog.record(kind, detail: detail, plannedDelay: plannedDelay, at: now)
        let snapshot = runtimeLog.snapshot
        let url = runtimeLogURL
        runtimeWriteQueue.async {
            if let data = try? JSONEncoder().encode(snapshot) {
                try? data.write(to: url, options: .atomic)
            }
        }
        backgroundRuntimeRevision &+= 1
    }

    /// 0.97（E40）：把退避重试作为独立任务记录下来，供报告区分“计划延迟”与普通事件间隔。
    private func planRuntimeRetry(wait: TimeInterval) {
        let now = Date().timeIntervalSince1970
        _ = runtimeLog.completePendingRetries(at: now, outcome: "cancelled", reason: "superseded")
        runtimeLog.planRetry(at: now, wait: wait, reason: "failures=\(passiveFailures)")
    }

    /// 0.97 后续（E50）：只有真正提交到 CoreBluetooth 的等待阶段才算重试已执行；本地排队只记阶段。
    private func handleConnectStage(_ stage: ConnectionAttemptStage) {
        recordRuntime("connectStage", detail: "stage=\(stage.rawValue)")
        if stage == .waitingSystem {
            // 0.98（E69）：排队→实际提交→服务初始化分开计时；实际提交时刻单独保存，失败只更新退避基准。
            if passiveEnabled {
                let submitted = Date()
                passiveSubmittedAt = submitted
                passiveLastAttemptAt = submitted
            }
            recordAutoSubmitIfNeeded(stage: stage)
            completeRuntimeRetries(outcome: "executed", reason: "submitted")
        }
    }

    private func completeRuntimeRetries(outcome: String, reason: String) {
        let count = runtimeLog.completePendingRetries(at: Date().timeIntervalSince1970,
                                                      outcome: outcome, reason: reason)
        if count > 0 {
            recordRuntime(outcome == "executed" ? "retryExecuted" : "retryCancelled",
                          detail: "n=\(count) reason=\(reason)")
        }
    }

    /// 0.97（E45）：设备首次解锁/受保护数据可用后，恢复会话与本地钥匙并继续常驻，不再只靠用户回前台。
    private func reloadStoredSessionIfNeeded() {
        guard stage != .ready, let saved = SessionVault.load(),
              let tsp = saved["tspToken"], !tsp.isEmpty else { return }
        if let device = saved["deviceId"], !device.isEmpty { api.session.deviceId = device }
        if let udid = saved["udid"] { api.session.udid = udid }
        api.session.capiToken = saved["capiToken"] ?? ""
        api.session.tspToken = tsp
        api.session.userId = saved["userId"]
        api.session.tenantCode = saved["tenantCode"] ?? "R_Tenant"
        api.session.vin = saved["vin"] ?? ""
        api.session.keyId = saved["keyId"] ?? ""
        stage = .ready
        vin = saved["vin"] ?? ""
        codeStatus = "已恢复上次登录"
        restoreKeyVaultIfPossible()
    }

    private func handleProtectedDataAvailable() {
        recordRuntime("protectedData", detail: "available")
        reloadStoredSessionIfNeeded()
        if stage == .ready, !currentKeyReady { restoreKeyVaultIfPossible() }
        guard passiveEnabled else { return }
        if currentKeyReady {
            recordRuntime("keyReady", detail: "protectedData")
            resumePassive(reason: "protectedData")
        } else if stage == .ready, normalizedVIN.count == 17, hasKeyID, !busy {
            triggerAutoPrepareKey(forceRetry: true)
        }
    }

    private func handleNetworkPath(satisfied: Bool) {
        let changed = lastNetworkSatisfied != satisfied
        lastNetworkSatisfied = satisfied
        guard changed else { return }
        recordRuntime("network", detail: satisfied ? "satisfied" : "unsatisfied")
        guard satisfied else { return }
        if passiveEnabled, currentKeyReady {
            resumePassive(reason: "network")
        } else if passiveEnabled, !currentKeyReady, stage == .ready, normalizedVIN.count == 17, hasKeyID, !busy {
            recordRuntime("keyPrepRetry", detail: "network")
            triggerAutoPrepareKey(forceRetry: true)
        }
    }

    /// 0.64：全量原始收发诊断只写本机 Documents/RisingKeyRawDiag.log，保留上次崩溃前内容；不进入安全摘要。
    func recordRawDiag(_ line: String) {
        let stamped = "\(Date().formatted(date: .omitted, time: .standard)) \(line)"
        rawNotifyText += (rawNotifyText.isEmpty ? "" : "\n") + stamped
        // 0.87：只保留最近约 40 万字符，避免满 40 万后界面“复制原始诊断”停止更新。
        if rawNotifyText.count > 450_000 {
            rawNotifyText = String(rawNotifyText.suffix(400_000))
        }
        guard let data = (stamped + "\n").data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: rawDiagFileURL.path),
           let handle = try? FileHandle(forWritingTo: rawDiagFileURL) {
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
            try? handle.close()
        } else {
            try? data.write(to: rawDiagFileURL)
        }
    }

    private func applyField(_ snap: FieldSnapshot) {
        fieldSnap = snap
        if targetFresh != snap.targetFresh { targetFresh = snap.targetFresh }
        if conflict != snap.conflict { conflict = snap.conflict }
        if linkUp != snap.linkUp { linkUp = snap.linkUp }
        if connecting != snap.connecting { connecting = snap.connecting }
        if authFailed != snap.authFailed { authFailed = snap.authFailed }
        let auth = snap.localResponseSent && !snap.authFailed
        if authDone != auth { authDone = auth }
    }

    func noteGuideClosed() {
        field.noteGuideDismissed()
    }

    func latestFieldSummary() -> String {
        field.latestStoredSummary()
    }

    /// E08：仅当未在扫描/连接/忙碌且没有未结束的活动轮时允许清除历史；
    /// 被拒时不修改快照、文件或连接状态；允许时由引擎发布新快照（不手工覆盖）。
    var canClearFieldHistory: Bool {
        !running && !connecting && !linkUp && !busy && !field.hasActiveRound
    }

    @discardableResult
    func clearFieldHistory() -> Bool {
        guard canClearFieldHistory else { return false }
        return field.clearHistory()
    }

    // MARK: - 0.98（E59/E60）停车周期统计（只含相对时间/固定枚举/计数）

    private func parkingNow() -> TimeInterval { Date().timeIntervalSince1970 }

    private func persistParkingCycles() {
        if let data = try? JSONEncoder().encode(parkingTracker.allCycles) {
            UserDefaults.standard.set(data, forKey: Self.parkingCyclesKey)
        }
        parkingRevision &+= 1
    }

    // E83：普通影子摘要变更只标脏，随统一节流落盘；停车边界/停止才立即结算。
    private func markShadowCycleDigestDirty() {
        guard parkingTracker.current != nil else { return }
        if shadowAdapter.currentCycle != lastShadowDigestStored {
            shadowDigestDirty = true
        }
    }

    @discardableResult
    private func applyShadowCycleDigestInMemory() -> Bool {
        shadowDigestDirty = false
        guard parkingTracker.current != nil else { return false }
        let digest = shadowAdapter.currentCycle
        guard digest != lastShadowDigestStored else { return false }
        guard parkingTracker.noteShadowSummary(digest, at: parkingNow()) else { return false }
        lastShadowDigestStored = digest
        return true
    }

    private func flushShadowCycleDigestNow() {
        if applyShadowCycleDigestInMemory() {
            persistParkingCycles()
        }
    }

    private func noteParkingLockState(_ state: ParkingLockState, source: String) {
        // E76：真实状态切换/换周期前先结算上一段观测时长。
        guard state != .unknown else { return }
        let mono = MonotonicClock.now()
        let wall = parkingNow()
        parkingTracker.accrue(at: mono)
        var tracker = parkingTracker
        var adapter = shadowAdapter
        var stored = lastShadowDigestStored
        // E82/E83：归档前结算旧摘要、建新周期后更新摘要，都只在内存完成；变化时只落盘一次最终快照。
        let changed = ParkingShadowBoundary.applyLockState(state, source: source, linkUp: linkUp,
                                                           mono: mono, wall: wall,
                                                           tracker: &tracker, adapter: &adapter,
                                                           lastStored: &stored)
        parkingTracker = tracker
        guard changed else { return }
        shadowAdapter = adapter
        lastShadowDigestStored = stored
        shadowDigestDirty = false
        persistParkingCycles()
        persistPassiveShadow(force: true)
    }

    @discardableResult
    private func noteParkingUserAction(_ kind: String, manual: Bool, actionID: String? = nil) -> Int? {
        let cycleID = parkingTracker.recordUserAction(kind, manual: manual, actionID: actionID, at: parkingNow())
        persistParkingCycles()
        return cycleID
    }

    func noteParkingArrivalOutcome(_ token: String) {
        // E74：事后反馈绑定到最近一次解锁所属周期；重新上锁后仍写回旧周期，无法确定则留空。
        parkingTracker.setArrivalOutcome(token, cycleID: parkingTracker.lastUnlockCycleID, at: parkingNow())
        persistParkingCycles()
    }

    func noteParkingDoorAction(_ token: String) {
        parkingTracker.setDoorHandleAction(token, cycleID: parkingTracker.lastUnlockCycleID, at: parkingNow())
        persistParkingCycles()
    }

    // MARK: - 0.98（E71–E73/E78–E80）只读影子：记录用，不触发采样/重连/车控

    private func persistPassiveShadow(force: Bool = false) {
        let mono = MonotonicClock.now()
        if shadowPersistGate.shouldSaveStats(at: mono, force: force) {
            if let data = try? JSONEncoder().encode(shadowStats) {
                UserDefaults.standard.set(data, forKey: Self.shadowStatsKey)
            }
            shadowRevision &+= 1
        }
        if shadowDigestDirty, shadowPersistGate.shouldSaveCycle(at: mono, force: force) {
            flushShadowCycleDigestNow()
        }
    }

    private func accrueShadowObservation(at mono: TimeInterval) {
        let scanning = scanner?.isScanningActive == true
        let motionActive = motionManager.isDeviceMotionActive
        let motionConsumer = linkUp && fieldSnap.carAuthNotify?.hasPrefix("成功") == true
        shadowStats.accrue(at: mono, scanning: scanning, motionActive: motionActive,
                           motionConsumerActive: motionConsumer,
                           pollObserveActive: shadowAdapter.poll.isObserving(at: mono))
    }

    private func handleMotionSample(moving: Bool, at mono: TimeInterval, session: Int) {
        // E78/E83：普通状态切换只标脏（统一节流），不每次 force 保存；旧适配层内部只在完整秒桶状态变化时评估。
        _ = shadowAdapter.recordMotion(moving: moving, at: mono, motionSession: session, linkUp: linkUp)
        markShadowCycleDigestDirty()
        persistPassiveShadow()
    }

    private func recordAppStatusTaskTick() {
        shadowStats.recordAppStatus05Tick()
        accrueShadowObservation(at: MonotonicClock.now())
        persistPassiveShadow()
    }

    func noteOfficialKeyState(_ token: String) {
        field.noteOfficialKeyState(token: token)
    }

    func notePairingObservation(_ token: String) {
        field.notePairingObservation(token: token)
    }

    func notePairingDetail(kind: String, token: String) {
        field.notePairingDetail(kind: kind, token: token)
    }

    // MARK: - E13 钥匙准备（手动与自动共用 KeyPrepController 的在途锁与结果处理）

    private enum KeyPrepOutcome {
        case loaded(IccdHandshake, keyId: String, vin: String)
        case blocked(String)
        case offline(String)
        case sessionExpired
        case stale
    }

    private var keyPrepIdentity: String {
        "\(api.session.userId ?? "anon")|\(normalizedVIN)|\(api.session.keyId)"
    }

    private func syncKeyPrepPublished() {
        if keyPrepInFlight != keyPrepController.inFlight { keyPrepInFlight = keyPrepController.inFlight }
        if keyPrepBlocked != keyPrepController.blocked { keyPrepBlocked = keyPrepController.blocked }
        if keyPrepOffline != keyPrepController.offline { keyPrepOffline = keyPrepController.offline }
    }

    private func isOfflineKeyError(_ error: Error) -> Bool {
        guard let urlError = error as? URLError else { return false }
        return FieldSession.isOfflineNetworkCode(urlError.code)
    }

    private func rememberLoadedKey(_ key: IccdHandshake, keyId: String, vin: String, persist: Bool = true) {
        handshake = key
        handshakeLoaded = true
        loadedKeyId = keyId
        loadedKeyVin = vin
        authDone = false
        authFailed = false
        if persist { persistKeyVault() }
    }

    /// E13 文案：清掉查询成功留下的派生提示与兜底文字（换车/清空 VIN/开始新操作时），不覆盖其他操作提示。
    private func clearQueryPrepStatus() {
        if queryPrepIdentity != nil { queryPrepIdentity = nil }
        if codeStatus == "查询成功，尚未下载钥匙。" { codeStatus = "" }
    }

    private func invalidateKeyPrepForIdentityChange() {
        keyPrepController.invalidate()
        syncKeyPrepPublished()
        clearHandshake()
        let wasPassive = passiveEnabled
        if wasPassive { markPassiveDisabled(reason: "vehicleChanged") }
        KeyVault.clear()
        clearKnownPeripheral()
        if wasPassive && running { toggle() }
    }

    /// 冷启动/登录或查询钥匙后/回前台统一调用：已有匹配内存状态直接复用；缺失且授权有效时每次触发只自动准备一次。
    func triggerAutoPrepareKey(forceRetry: Bool = false) {
        let identity = keyPrepIdentity
        let eligible = stage == .ready && normalizedVIN.count == 17 && hasKeyID && !busy
        guard case .started(let attempt) = keyPrepController.startAuto(identity: identity, isReady: currentKeyReady, eligible: eligible, forceRetry: forceRetry) else {
            syncKeyPrepPublished()
            return
        }
        syncKeyPrepPublished()
        let session = api
        let vin = normalizedVIN
        let keyId = api.session.keyId
        Task { @MainActor [weak self] in
            guard let self else { return }
            do {
                let r = try await session.downloadKey(keyId: keyId)
                guard self.keyPrepController.gate.isCurrent(identity: identity, attempt: attempt),
                      self.api === session, self.stage == .ready, self.normalizedVIN == vin,
                      self.api.session.keyId == keyId else {
                    self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: .stale)
                    return
                }
                if self.stage.sessionExpired(status: r.status) {
                    self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: .sessionExpired)
                } else if r.status == 403 {
                    self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: .blocked("自动准备钥匙被拒绝，已停止自动重试"))
                } else if r.status == 200, let key = r.reply?.keyMaterial(id: keyId, vin: vin) {
                    let baseAux = AuxiliaryInfo.fromKeyResponse(body: r.body, keyId: keyId, vin: vin)
                    self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: .loaded(IccdHandshake(ksHex: key.ks, keyId: keyId, krHex: key.krHex), keyId: keyId, vin: vin))
                    self.handleLoadedAuxiliary(baseAux, vin: vin, keyId: keyId, session: session)
                } else {
                    self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: .blocked("自动准备钥匙未返回可用钥匙材料，已停止自动重试"))
                }
            } catch {
                let offline = self.isOfflineKeyError(error)
                self.applyKeyPrepOutcome(identity: identity, attempt: attempt, outcome: offline ? .offline("自动准备钥匙：缺网络，稍后回前台重试") : .blocked("自动准备钥匙失败，已停止自动重试"))
            }
        }
    }

    /// 自动统一收尾：先按结果更新协调器（成功清暂停、明确拒绝暂停自动、网络失败记离线），再同步界面与副作用。
    private func applyKeyPrepOutcome(identity: String, attempt: Int, outcome: KeyPrepOutcome) {
        let result: KeyPrepController.Result
        switch outcome {
        case .loaded: result = .loaded
        case .blocked: result = .blocked
        case .offline: result = .offline
        case .sessionExpired: result = .sessionExpired
        case .stale: result = .stale
        }
        let applied = keyPrepController.finish(identity: identity, attempt: attempt, result: result)
        syncKeyPrepPublished()
        guard applied else { return }
        switch outcome {
        case .loaded(let key, let keyId, let vin):
            rememberLoadedKey(key, keyId: keyId, vin: vin)
            append("已自动准备钥匙（车辆未确认）")
            field.noteKeyMaterialReady(true)
            recordRuntime("keyReady", detail: "prepared")
            if passiveEnabled { resumePassive(reason: "keyReady") }
        case .blocked(let message), .offline(let message):
            append(message)
        case .sessionExpired:
            clearLogin()
            codeStatus = "自动准备钥匙失败：登录已失效，请重新登录。"
        case .stale:
            break
        }
    }
    private let whitebox = PlaceholderWhitebox()
    private let keySession = KeySession()
    private var scanner: BlePresenceScanner?
    private var iccd: IccdBleClient?
    private var handshake: IccdHandshake?
    /// 0.72：移动终端信息/标定数据（仅内存；不写日志/摘要/磁盘）。
    private var auxiliaryInfo: AuxiliaryInfo?
    private var calibrationTask: Task<Void, Never>?
    /// 0.90：标定任务令牌；任务结束时只清理自己，避免误清后续新任务。
    private var calibrationTaskToken: UUID?
    /// 0.78：标定实际采用的机型 token 与每次候选尝试的固定结果（不含具体机型值/响应原文）。
    private var calibrationModelToken: String?
    private var calibrationAttemptLog: [String] = []
    private var calibratedKeyId: String?
    private var targetPeripheral: CBPeripheral?
    private var activity: Activity<KeyPresenceAttributes>?
    /// 0.98：后台冷启动时不能新建 Live Activity，记录待办等回前台再创建。
    private var deferredLiveActivityStart = false

    func append(_ line: String) {
        guard !FieldReport.isSensitive(line) else { return }
        logs.insert("\(Date().formatted(date: .omitted, time: .standard)) \(line)", at: 0)
        if logs.count > 1000 { logs.removeLast() }
    }

    private var activeStep: LoginStep?

    func run(_ work: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        let session = api
        invalidateIdentity(previousPhone: phone, previousVIN: vin)
        guard session === api else { return }
        busy = true
        // E13 文案：新操作开始时结束上一次查询的派生提示；同时清掉它留下的兜底文字，避免盖住后续操作提示。
        clearQueryPrepStatus()
        Task {
            defer {
                // E13：手动下载结束不再强制触发自动下载（成功已就绪；拒绝/断网由协调器记录，回前台再按一次规则重试）。
                let wasQuery = activeStep == .queryKey
                let resetAuto = activeStep == .login || activeStep == .swap || activeStep == .queryKey
                activeStep = nil
                busy = false
                triggerAutoPrepareKey(forceRetry: resetAuto)
                // E13 文案：查询成功仅记录所属身份，提示由 queryPrepStatusText 从实时准备状态派生；异步完成/离线/拒绝后自动更新，不改写 codeStatus。
                if wasQuery && hasKeyID { queryPrepIdentity = keyPrepIdentity }
            }
            do {
                try await work()
            } catch let error as IccdError {
                append(error.localizedDescription)
            } catch {
                guard session === api else { return }
                if let activeStep {
                    let reason = (error as? URLError)?.code == .timedOut ? "请求超时。" : (error is URLError ? "请检查网络。" : "")
                    if activeStep == .login || activeStep == .swap { recordLogin(activeStep.rawValue + "失败 " + reason) }
                    codeStatus = reason + activeStep.guidance
                    return
                }
                codeStatus = stage.requestFailure(timedOut: (error as? URLError)?.code == .timedOut)
                append("失败: 错误码 \((error as NSError).code)")
            }
        }
    }

    private func clearHandshake() {
        calibrationTask?.cancel()
        calibrationTask = nil
        auxiliaryInfo = nil
        calibrationProfiles = [:]
        calibrationModelToken = nil
        calibrationAttemptLog = []
        calibratedKeyId = nil
        handshake = nil
        handshakeLoaded = false
        loadedKeyId = ""
        loadedKeyVin = ""
        authDone = false
        authFailed = false
        connecting = false
        keySession.k2 = nil
        keySession.iv = nil
        field.noteKeyMaterialReady(false)
    }

    /// 0.72：钥匙下载成功后解析 downloadKey 响应里的 auxiliaryInfo，并在后台尝试用官方 btk/generate 补充标定档位。
    /// 仅在当前钥匙仍匹配时生效；数据只存内存，日志只记固定状态/缺失原因。
    private func handleLoadedAuxiliary(_ base: AuxiliaryInfo?, vin: String, keyId: String, session: RisingKeyAPI) {
        guard loadedKeyId == keyId, loadedKeyVin == vin, currentKeyReady else { return }
        // 0.79：同一把钥匙已取得完整标定资料时不再重复请求 btk/generate，减少云端调用与限流风险。
        if calibratedKeyId == keyId, auxiliaryInfo?.mobileTerminalReady == true {
            append("本机已有完整标定资料（本机安全保存），不重复请求")
            field.noteProtocol("calibrationGenerate", detail: "reused model=\(calibrationModelToken ?? "none")")
            if passiveEnabled { startPassiveRuntimeIfNeeded(reason: "keyReady") } else { maybeAutoEnableDailyPassive(reason: "keyReady") }
            return
        }
        calibrationTask?.cancel()
        calibrationTask = nil
        auxiliaryInfo = base
        calibrationModelToken = nil
        calibrationAttemptLog = []
        calibratedKeyId = nil
        persistKeyVault()
        if let base {
            let ready = base.mobileTerminalReady
            field.noteProtocol("auxiliaryInfoLoaded", detail: ready ? "base=ready" : "base=partial")
            append(ready ? "已取得基础辅助/标定数据（本机安全保存）" : "下载响应含辅助数据但不完整，将尝试生成标定资料")
        } else {
            field.noteProtocol("auxiliaryInfoLoaded", detail: "base=none")
            append("下载钥匙响应未含 auxiliaryInfo，将尝试生成标定资料")
        }
        if passiveEnabled { startPassiveRuntimeIfNeeded(reason: "keyReady") } else { maybeAutoEnableDailyPassive(reason: "keyReady") }
        startCalibrationFetch(vin: vin, keyId: keyId, base: base, session: session)
    }

    private func startCalibrationFetch(vin: String, keyId: String, base: AuxiliaryInfo?, session: RisingKeyAPI) {
        // 0.75：用户旧 iPhone 13 实测可无感，且迁移数据到 iPhone 17 后也曾可用；优先用 iPhone 13（iPhone14,5）资料，
        // 其次 iPhone 15（iPhone15,4），再尝试官方默认 iPhone 15 Pro（iPhone16,1）；均失败则保留 downloadKey 的基础资料。
        // 仅记录固定 token，日志不含具体机型值。
        let candidates: [(brand: String, model: String, token: String)] = [
            (brand: "iPhone", model: "iPhone14,5", token: "known13"),
            (brand: "iPhone", model: "iPhone15,4", token: "fallback15"),
            (brand: "iPhone", model: "iPhone16,1", token: "official15Pro")
        ]
        let personalized = base?.personalizedDataText ?? AuxiliaryInfo.defaultPersonalizedData
        calibrationTask?.cancel()
        let taskToken = UUID()
        calibrationTaskToken = taskToken
        calibrationTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                if self.calibrationTaskToken == taskToken {
                    self.calibrationTask = nil
                    self.calibrationTaskToken = nil
                }
            }
            for (index, candidate) in candidates.enumerated() {
                guard !Task.isCancelled else { return }
                let step = index + 1
                self.append("标定尝试 \(step)/\(candidates.count) model=\(candidate.token)")
                let payload: [String: Any] = [
                    "personalizedData": personalized,
                    "phoneBrand": candidate.brand,
                    "phoneModel": candidate.model,
                    "vin": vin,
                    "commonSensitivityData": true
                ]
                do {
                    let r = try await session.generateBleCalibration(vin: vin, payload: payload)
                    guard !Task.isCancelled, session === self.api, self.currentKeyReady,
                          self.loadedKeyId == keyId, self.loadedKeyVin == vin else { return }
                    guard (200..<300).contains(r.status) else {
                        let result = "\(candidate.token):http=\(r.status)"
                        self.calibrationAttemptLog.append(result)
                        self.append("标定尝试 \(step) model=\(candidate.token) 结果 http=\(r.status)")
                        // 0.79：认证失败/拒绝/限流/服务端异常时立即停止，不再换机型继续请求。
                        if r.status == 401 || r.status == 403 || r.status == 429 || (500...599).contains(r.status) {
                            self.append("标定尝试因 HTTP \(r.status) 停止后续机型")
                            break
                        }
                        continue
                    }
                    let profiles = AuxiliaryInfo.calibrationProfiles(from: r.body, base: base)
                    let chosen = profiles[self.sensitivityLevel] ?? profiles[3]
                    if let info = chosen ?? AuxiliaryInfo.fromCalibrationResponse(body: r.body, base: base) {
                        if let reason = info.mobileTerminalMissingReason {
                            let result = "\(candidate.token):partial=\(reason)"
                            self.calibrationAttemptLog.append(result)
                            self.append("标定尝试 \(step) model=\(candidate.token) 结果 字段不完整（\(reason)）")
                            self.field.noteProtocol("calibrationGenerate", detail: "model=\(candidate.token) partial=\(reason)")
                            continue
                        }
                        if !profiles.isEmpty { self.calibrationProfiles = profiles }
                        self.auxiliaryInfo = info
                        self.calibrationModelToken = candidate.token
                        self.calibratedKeyId = keyId
                        self.persistKeyVault()
                        self.calibrationAttemptLog.append("\(candidate.token):ok=ready")
                        self.append("标定资料已生成（model=\(candidate.token)，档位 \(Self.sensitivityLabel(self.sensitivityLevel))，仅本机安全保存）")
                        self.field.noteProtocol("calibrationGenerate", detail: "model=\(candidate.token) ok=ready level=\(self.sensitivityLevel)")
                        if self.linkUp, self.fieldSnap.carAuthNotify?.hasPrefix("成功") == true, self.iccd != nil {
                            self.personalizedSentForConnection = false
                            self.sendPersonalizedIfPossible()
                        }
                        return
                    }
                    let result = "\(candidate.token):parse=fail"
                    self.calibrationAttemptLog.append(result)
                    self.append("标定尝试 \(step) model=\(candidate.token) 结果 响应无法解析")
                } catch {
                    guard !Task.isCancelled else { return }
                    let code = (error as NSError).code
                    let result = "\(candidate.token):error=\(code)"
                    self.calibrationAttemptLog.append(result)
                    self.append("标定尝试 \(step) model=\(candidate.token) 结果 失败 错误码 \(code)")
                    // 0.79：网络错误/超时也立即停止，避免对后续机型连续请求或超时堆叠。
                    if error is URLError {
                        self.append("标定尝试因网络错误停止后续机型")
                        break
                    }
                }
            }
            guard !Task.isCancelled else { return }
            let trace = self.calibrationAttemptLog.isEmpty ? "none" : self.calibrationAttemptLog.joined(separator: ",")
            self.append("标定资料生成失败（尝试记录 \(trace)），保留现有基础数据")
            self.field.noteProtocol("calibrationGenerate", detail: "failed attempts=\(self.calibrationAttemptLog.count)")
        }
    }

    private func clearKey() {
        api.session.keyId = ""
        api.session.vin = ""
        clearHandshake()
        KeyVault.clear()
        clearKnownPeripheral()
    }

    private var countdown: Task<Void, Never>?

    private func clearLogin() {
        markPassiveDisabled(reason: "logout")
        localSMSMessage = nil
        verification.cancel()
        countdown?.cancel()
        countdown = nil
        secondsLeft = 0
        clearKey()
        keyPrepController.invalidate()
        syncKeyPrepPublished()
        queryPrepIdentity = nil
        computedPairingCode = nil
        targetManufacturerData = nil
        stage = .idle
        vcode = ""
        vehicleChoices = []
        vin = ""
        authDone = false
        linkUp = false
        targetFresh = false
        everSawTarget = false
        attemptToken += 1
        localDisconnect = false
        connecting = false
        authFailed = false
        observationGeneration += 1
        field.resetOfficialKeyState(reason: "accountChanged")
        field.logout()
        if running { toggle() }
        api = RisingKeyAPI(deviceId: Self.deviceID())
        SessionVault.clear()
    }

    func cancelLogin() {
        guard !busy else { return }
        clearLogin()
        codeStatus = "已退出本次登录，可重新获取验证码"
    }

    private func acceptsSession(_ response: RisingKeyAPI.Response) -> Bool {
        if stage.sessionExpired(status: response.status) {
            clearLogin()
            codeStatus = (activeStep?.rawValue ?? "操作") + "失败。登录已失效，请重新获取验证码登录。请勿重复提交原请求。"
            return false
        }
        if response.status == 403 {
            codeStatus = (activeStep?.rawValue ?? "操作") + "被拒绝，请先确认账号与车辆授权，勿重复提交。"
            return false
        }
        return true
    }

    func resetDevice() {
        UserDefaults.standard.removeObject(forKey: "installDeviceID")
        clearLogin()
        codeStatus = ""
        append("已生成新设备号")
    }

    // MARK: - 接口步骤

    func requestCaptcha() {
        guard !busy, !showCaptcha, secondsLeft == 0, stage == .idle || stage == .codeSent else { return }
        phone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard LoginStage.validPhone(phone) else {
            return codeError("请输入正确的 11 位手机号")
        }
        codeStatus = ""
        localSMSMessage = nil
        loginEvents = []
        recordLogin("开始易盾验证")
        captchaIndex = 0
        verification.begin()
    }

    // Use an SMS code requested outside this app (e.g. the official client).
    func beginManualCode() {
        guard !busy, stage == .idle else { return }
        phone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        guard LoginStage.validPhone(phone) else {
            return codeError("请输入正确的 11 位手机号")
        }
        codeStatus = "请输入官方 App 发到该手机号的验证码"
        recordLogin("手动进入短信登录")
        stage = .codeSent
    }

    func cancelCaptcha() {
        guard showCaptcha else { return }
        recordLogin("已取消验证")
        codeError("已取消验证，未申请短信。")
    }

    func codeError(_ message: String) {
        verification.cancel()
        codeStatus = message
    }

    func sendCode(_ validate: String, requestID: UUID) {
        guard !busy, showCaptcha, secondsLeft == 0, verification.consume(requestID) else { return }
        let session = api
        let mobile = phone
        let captchaId = captchaID
        recordLogin("收到易盾回调，准备申请短信")
        codeStatus = "已收到易盾验证结果，正在申请短信…"
        run {
            do {
                let sender = RisingKeyAPI(deviceId: Self.deviceID())
                let response = try await sender.sendVCode(phone: mobile, neCaptchaValidate: validate, captchaId: captchaId)
                guard self.api === session else { return }
                let sent = response.reply?.sent == true
                if sent { self.recordLogin("短信申请 HTTP \(response.status) · 服务端确认发送") }
                if !sent { self.localSMSMessage = LoginReply.localSMSExplanation(response.body) }
                let outcome = LoginReply.smsOutcome(status: response.status, body: response.body)
                if !sent && outcome.contains("22002") && self.advanceCaptcha() {
                    self.verification.begin()
                    self.codeStatus = "当前验证组件被拒，已切换下一个，请重新完成验证。"
                    return
                }
                let smsShape = LoginReply.shape(response.body)
                self.recordLogin("短信响应键 " + smsShape)
                guard sent else { return self.unconfirmedSend(outcome) }
                self.clearLogin()
                self.api = sender
                self.stage = .codeSent
                self.codeStatus = "验证码已发送，请查收短信"
                self.startCountdown()
            } catch RisingKeyAPI.APIError.sms(let reason) {
                guard self.api === session else { return }
                self.recordLogin("短信请求本地准备失败")
                self.codeError("短信请求未发出 · \(reason)。")
            } catch {
                guard self.api === session else { return }
                self.startCountdown()
                let detail = (error as? URLError)?.code == .timedOut ? "请求超时" : "未取得短信接口响应"
                self.recordLogin("短信申请 · " + detail)
                self.codeError("已收到易盾验证结果。\n\(detail)\n" + LoginStep.send.guidance)
            }
        }
    }

    private func advanceCaptcha() -> Bool {
        let next = captchaIndex + 1
        guard next < SMSVerification.candidates.count else { return false }
        captchaIndex = next
        recordLogin("易盾组件编号 #\(next + 1) 被拒，切换重试")
        return true
    }

    private func unconfirmedSend(_ detail: String) {
        recordLogin("短信申请 · " + detail)
        startCountdown()
        codeError("已收到易盾验证结果。\n\(detail)\n" + LoginStep.send.guidance)
    }

    private func startCountdown() {
        let end = ContinuousClock.now.advanced(by: .seconds(60))
        countdown?.cancel()
        secondsLeft = 60
        countdown = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard !Task.isCancelled, let self, self.secondsLeft > 0 else { return }
                let remaining = ContinuousClock.now.duration(to: end)
                self.secondsLeft = LoginStage.remaining(remaining / .seconds(1))
                if self.secondsLeft == 0 { return }
            }
        }
    }

    func login() async throws {
        guard stage.canLogin(code: vcode) else { return append("请先获取并填写短信验证码") }
        defer { vcode = "" }
        activeStep = .login
        let session = api
        let r = try await api.quickLogin(phone: phone, vcode: vcode)
        guard session === api else { return }
        recordLogin("短信登录 HTTP \(r.status)")
        guard let reply = r.reply, let token = reply.credential else {
            recordLogin("未取得登录凭证")
            codeStatus = LoginStep.login.guidance
            return append("登录失败，未取得登录凭证")
        }
        api.session.capiToken = token
        api.session.userId = reply.userId
        if let tenant = reply.tenantCode { api.session.tenantCode = tenant }
        stage = .awaitingExchange
        codeStatus = "正在交换凭证…"
        try await exchange()
        if stage == .ready {
            do { try await fetchVehicles() } catch {
                let code = (error as NSError).code
                append("获取车辆失败 错误码 \(code)")
            }
            if normalizedVIN.count == 17 {
                do { try await queryKey() } catch {
                    let code = (error as NSError).code
                    append("查询钥匙失败 错误码 \(code)")
                }
            }
        }
    }

    func fetchVehicles() async throws {
        let r = try await api.getUserVehicles()
        guard acceptsSession(r) else { return }
        append("获取车辆 HTTP \(r.status)，响应 \(r.body.utf8.count) 字节")
        let found = LoginReply.vehicles(from: r.body)
        vehicleChoices = found
        if found.count == 1 { vin = found[0].vin }
        SessionVault.save(api.session)
        if !found.isEmpty {
            codeStatus = found.count == 1 ? "已读取车辆并填入 VIN，可点查询钥匙" : "已读取 \(found.count) 辆车，点选车辆填入 VIN"
        }
    }

    func exchange() async throws {
        guard stage == .awaitingExchange, !api.session.capiToken.isEmpty else { return append("尚未取得登录凭证，已跳过交换") }
        activeStep = .swap
        let session = api
        let swap = try await api.swapToken()
        guard session === api else { return }
        recordLogin("凭证交换 HTTP \(swap.status)")
        let swapShape = LoginReply.shape(swap.body)
        recordLogin("交换响应键 " + swapShape)
        guard acceptsSession(swap) else { return }
        // reverse/o0/llI0.java stores data.zoneToken as tsp_token; swapToken is only logged.
        if let token = swap.reply?.string("zoneToken") ?? LoginReply.findString("zoneToken", in: swap.body)
            ?? swap.reply?.string("swapToken") ?? LoginReply.findString("swapToken", in: swap.body) {
            api.session.tspToken = token
            stage = .ready
            codeStatus = "短信登录成功"
            recordLogin("凭证交换成功")
            SessionVault.save(api.session)
        } else {
            recordLogin("未取得交换凭证")
            codeStatus = LoginStep.swap.guidance
            append(codeStatus)
        }
    }

    func whiteBoxInit() async throws {
        let r = try await api.whiteBoxInit()
        guard acceptsSession(r) else { return }
        append("whiteBoxInitalize HTTP \(r.status)")
        recordLogin("白盒初始化 HTTP \(r.status)")
        let wbShape = LoginReply.shape(r.body)
        recordLogin("白盒响应键 " + wbShape)
        if let hint = LoginReply.hint(r.body) ?? LoginReply.localSMSExplanation(r.body) {
            recordLogin("白盒提示 " + hint)
        }
        if let obj = try? JSONSerialization.jsonObject(with: Data(r.body.utf8)) as? [String: Any] {
            var whiteData: [String: Any]? = obj["data"] as? [String: Any]
            if whiteData == nil, let s = obj["data"] as? String,
               let d = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] {
                whiteData = d
            }
            if let d = whiteData {
                let sym = d["symList"] as? [[String: String]] ?? []
                let asym = d["asymList"] as? [[String: String]] ?? []
                let symCount = (d["symList"] as? [Any])?.count ?? sym.count
                let asymCount = (d["asymList"] as? [Any])?.count ?? asym.count
                let ok = whitebox.setWhiteBoxInfo(symList: sym, asymList: asym)
                append("WhiteResponse: sym=\(sym.count) asym=\(asym.count) 白盒层就绪=\(ok)")
                recordLogin("白盒材料 sym=\(symCount) asym=\(asymCount)")
            } else {
                append("初始化响应缺少可解析的数据")
            }
        }
    }

    func queryKey() async throws {
        guard stage == .ready else { return append("请先完成登录和凭证交换") }
        // E13 后续：查询入口与自动/手动下载共用在途保护；准备中拒绝查询，不清状态、不并发也不随后重复准备。
        guard keyPrepController.canStartQuery() else {
            codeStatus = "钥匙正在准备或下载中，请稍候再查询钥匙。"
            append("钥匙准备在途，未发起查询，现有状态保持不变")
            return
        }
        vin = normalizedVIN
        guard vin.count == 17 else { return append("请输入 17 位 VIN") }
        let startVin = vin
        clearKey()
        api.session.vin = vin
        codeStatus = "正在查询钥匙…"
        activeStep = .queryKey
        let session = api
        let r = try await api.queryKey(vin: vin)
        guard session === api else { return }
        // E13 文案：查询返回时车辆/身份已变则丢弃旧响应，不写编号、不改当前提示。
        guard normalizedVIN == startVin else {
            append("车辆已变更，已丢弃旧查询结果")
            return
        }
        guard acceptsSession(r) else { return }
        append("queryKey HTTP \(r.status)")
        recordLogin("查询钥匙 HTTP \(r.status)")
        let queryShape = LoginReply.shape(r.body)
        recordLogin("查询钥匙响应键 " + queryShape)
        if let hint = LoginReply.hint(r.body) ?? LoginReply.localSMSExplanation(r.body) {
            recordLogin("查询钥匙提示 " + hint)
        }
        guard let id = r.reply?.string("keyId") ?? LoginReply.findString("keyId", in: r.body) else {
            codeStatus = LoginStep.queryKey.guidance
            return
        }
        api.session.keyId = id
        SessionVault.save(api.session)
        codeStatus = "查询成功，尚未下载钥匙。"
    }

    func downloadKey() async throws {
        guard hasKeyID else { return append("请先查询钥匙拿到 keyId") }
        let id = api.session.keyId
        let startVin = normalizedVIN
        let identity = keyPrepIdentity
        let eligible = stage == .ready && normalizedVIN.count == 17 && hasKeyID
        // E13：手动入口与自动入口共用同一在途锁；自动正在准备时拒绝并发，不重复请求。
        guard case .started(let attempt) = keyPrepController.startManual(identity: identity, eligible: eligible) else {
            syncKeyPrepPublished()
            codeStatus = "钥匙正在准备或下载中，请稍候，不会重复下载。"
            append("已有钥匙下载在途或当前条件不满足，未重复发起")
            return
        }
        syncKeyPrepPublished()
        codeStatus = "正在下载钥匙…"
        activeStep = .downloadKey
        let session = api
        do {
            let r = try await api.downloadKey(keyId: id)
            // E13：迟到/换车/退出后的下载结果丢弃，不恢复旧就绪；失败时保留原有匹配钥匙，不提前清空。
            guard session === api, stage == .ready, normalizedVIN == startVin, api.session.keyId == id else {
                _ = keyPrepController.finish(identity: identity, attempt: attempt, result: .stale)
                syncKeyPrepPublished()
                return
            }
            guard acceptsSession(r) else {
                let result: KeyPrepController.Result = r.status == 403 ? .blocked : .stale
                _ = keyPrepController.finish(identity: identity, attempt: attempt, result: result)
                syncKeyPrepPublished()
                if r.status == 403 { append("下载钥匙被拒绝，已暂停自动准备") }
                return
            }
            append("downloadKey HTTP \(r.status)")
            recordLogin("下载钥匙 HTTP \(r.status)")
            let dlShape = LoginReply.shape(r.body)
            recordLogin("下载钥匙响应键 " + dlShape)
            if let hint = LoginReply.hint(r.body) ?? LoginReply.localSMSExplanation(r.body) {
                recordLogin("下载钥匙提示 " + hint)
            }
            guard let key = r.reply?.keyMaterial(id: id, vin: startVin) else {
                _ = keyPrepController.finish(identity: identity, attempt: attempt, result: .blocked)
                syncKeyPrepPublished()
                append("下载钥匙未返回可用钥匙材料，已暂停自动准备")
                codeStatus = LoginStep.downloadKey.guidance
                return
            }
            _ = keyPrepController.finish(identity: identity, attempt: attempt, result: .loaded)
            syncKeyPrepPublished()
            api.session.keyId = id
            api.session.vin = startVin
            rememberLoadedKey(IccdHandshake(ksHex: key.ks, keyId: id, krHex: key.krHex), keyId: id, vin: startVin)
            let baseAux = AuxiliaryInfo.fromKeyResponse(body: r.body, keyId: id, vin: startVin)
            handleLoadedAuxiliary(baseAux, vin: startVin, keyId: id, session: session)
            append("钥匙已载入")
            field.noteKeyMaterialReady(true)
            codeStatus = "已载入钥匙数据，尚未验证车辆连接或蓝牙认证。"
        } catch {
            // 网络类失败记离线但不立即重发；未知错误暂停自动，避免重复请求循环。
            let offline = isOfflineKeyError(error)
            _ = keyPrepController.finish(identity: identity, attempt: attempt, result: offline ? .offline : .blocked)
            syncKeyPrepPublished()
            throw error
        }
    }

    func timeSync() async throws {
        guard hasKeyID else {
            append("请先查询钥匙拿到 keyId")
            return
        }
        let r = try await api.timeSync(keyId: api.session.keyId, rnd: CryptoUtils.randomNonce(length: 8))
        guard acceptsSession(r) else { return }
        append("timeSync HTTP \(r.status)")
    }

    // MARK: - ICCE 蓝牙握手

    /// 0.81：记住用户确认过的本车后缀，后续一键扫描并连接使用（仅本机 UserDefaults，不写日志/摘要）。
    func rememberConfirmedSuffix(_ picked: String) {
        guard ScanPolicy.suffix(picked) != nil else { return }
        lastConfirmedSuffix = picked
    }

    /// 0.87：只在本机记住车辆 CBPeripheral UUID，供锁屏后台挂起连接使用；不进入日志、摘要或 Keychain。
    private func rememberKnownPeripheral(_ identifier: UUID) {
        let text = identifier.uuidString
        if UserDefaults.standard.string(forKey: Self.knownPeripheralKey) != text {
            UserDefaults.standard.set(text, forKey: Self.knownPeripheralKey)
        }
    }

    private func clearKnownPeripheral() {
        UserDefaults.standard.removeObject(forKey: Self.knownPeripheralKey)
    }

    /// 0.87：已认证/已连接阶段定期读取连接 RSSI（由心跳、0.5 秒任务和 passiveTick 触发；系统挂起时由心跳唤醒）。
    private func requestConnectionRSSIIfNeeded(force: Bool = false) {
        guard running, linkUp, let iccd else { return }
        let now = ProcessInfo.processInfo.systemUptime
        // 0.92：后台静默 15 秒、行车保护中 3 秒（driveRSSIInterval=3.0，原注释误写 5 秒）、其余 1 秒的最小读取间隔，降低心跳唤醒里的额外读操作。
        let minInterval: TimeInterval
        if postLeaveQuiet {
            minInterval = Self.quietRSSIInterval
        } else if carInUseGuard {
            minInterval = Self.driveRSSIInterval
        } else {
            minInterval = 1.0
        }
        if !force, let last = lastConnRSSIRequestAt, now - last < minInterval { return }
        lastConnRSSIRequestAt = now
        shadowStats.recordRSSIReadRequest()
        iccd.requestConnectionRSSI()
    }

    private func handleConnectionRSSI(_ rssi: Int) {
        guard running, linkUp, !fieldSnap.ended else { return }
        let now = Date()
        lastConnRSSIAt = now
        let mono = MonotonicClock.now()
        signalGate.recordConnectionRSSI(rssi, at: mono)
        // E78/E80：只读影子评估；只有开窗/限额状态变化时同步停车周期摘要，普通切换只标脏节流保存。
        let shadowBefore = shadowAdapter.poll.summary
        _ = shadowAdapter.recordConnectionRSSI(rssi, at: mono)
        let shadowAfter = shadowAdapter.poll.summary
        if shadowAfter.windowsOpened != shadowBefore.windowsOpened
            || shadowAfter.cappedWindowsOpened != shadowBefore.cappedWindowsOpened
            || shadowAfter.cappedLimited != shadowBefore.cappedLimited {
            markShadowCycleDigestDirty()
        }
        persistPassiveShadow()
        if now.timeIntervalSince(lastConnRSSILogAt) >= 2.0 {
            lastConnRSSILogAt = now
            recordRawDiag("RSSI conn=\(rssi) bg=\(inBackground ? 1 : 0) link=1")
        }
        maybeEnterPostLeaveQuiet()
        observeAutoRearm(rssi: rssi)
        observeAwayRebuild(rssi: rssi)
        observeTimeoutRelockRecovery(rssi: rssi)
    }

    /// 0.83：按原厂 UAES SDK 的 DigitalKeyService.b.onSensorChanged 逻辑，认证成功后每 5 秒最多上报一次 03/01：
    /// 线性加速度三轴均 < 1 m/s² → APP_STOP_MOVE(04)，否则 APP_MOVE(05)；仅在车端认证成功且连接中发送。
    private func startMotionReporting() {
        stopMotionReporting()
        motionSampleGate.reset()
        motionCaptureGen += 1
        let captureGen = motionCaptureGen
        motionSessionID = shadowAdapter.beginMotionSession()
        if motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 0.1
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
                guard let self, let motion else { return }
                // E81：旧会话回调在进入共享 gate 前过滤，避免干扰当前会话的时基/预热。
                guard self.motionCaptureGen == captureGen else { return }
                let a = motion.userAcceleration
                let moved = AppStatusPolicy.status(userAccelerationX: a.x, y: a.y, z: a.z) == .move
                // 03/01 上报保持原逐样本规则；行为分桶只接受采集时刻/送达延迟校验通过的实时样本（E78/E81）。
                self.motionMoving = moved
                self.shadowStats.recordMotionSample()
                let delivered = MonotonicClock.now()
                let epochBefore = self.motionSampleGate.epoch
                let sampleAt = self.motionSampleGate.accept(sampleTimestamp: motion.timestamp, deliveredAt: delivered)
                if self.motionSampleGate.epoch != epochBefore {
                    // 时基确认或重置：行为会话重新预热，不沿用旧时基分桶。
                    self.motionSessionID = self.shadowAdapter.beginMotionSession()
                    self.markShadowCycleDigestDirty()
                    self.persistPassiveShadow()
                }
                if let sampleAt {
                    self.handleMotionSample(moving: moved, at: sampleAt, session: self.motionSessionID)
                }
            }
        } else {
            append("本机不支持设备运动采样，03/01 将按静止上报")
        }
        appStatusText = "等待车端认证成功后上报"
        appStatusTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: 500_000_000) } catch { return }
                self?.recordAppStatusTaskTick()
                // 0.92：只有锁车走远等待重建或活跃窗口内回程才 1 秒加速；行车/静默期不强制读 RSSI。
                if self?.shouldAccelerateConnectionRSSI() == true { self?.requestConnectionRSSIIfNeeded() }
                self?.maybeEnterPostLeaveQuiet()
                self?.maybeSendAppStatus()
                self?.passiveHealthCheck(reason: "appStatus")
            }
        }
    }

    private func stopMotionReporting() {
        appStatusTask?.cancel()
        appStatusTask = nil
        if motionManager.isDeviceMotionActive { motionManager.stopDeviceMotionUpdates() }
        motionMoving = false
        motionCaptureGen += 1
        motionSessionID = 0
        shadowAdapter.endMotionSession()
        motionSampleGate.reset()
        lastAppStatusAt = nil
        lastAppStatusValue = nil
        appStatusText = "未开始"
    }

    private func maybeSendAppStatus() {
        guard running, linkUp, !connecting, !fieldSnap.ended,
              fieldSnap.carAuthNotify?.hasPrefix("成功") == true, let iccd else { return }
        let now = Date()
        guard AppStatusPolicy.due(now: now.timeIntervalSinceReferenceDate,
                                  last: lastAppStatusAt?.timeIntervalSinceReferenceDate) else { return }
        let status: AppStatusPolicy.Status = motionMoving ? .move : .stopMove
        let value: UInt8 = status == .move ? 0x05 : 0x04
        let cmd = IccdCommands.appStatusNotify(value)
        do {
            try iccd.send(msgId: cmd.msgId, cmdId: cmd.cmdId, tlv: cmd.tlv,
                          encrypted: cmd.encrypted, isRequest: cmd.isRequest, isAsync: cmd.isAsync)
            lastAppStatusAt = now
            let changed = lastAppStatusValue != status
            lastAppStatusValue = status
            appStatusText = status == .move ? "已上报：移动（03/01，每 5 秒）" : "已上报：静止（03/01，每 5 秒）"
            if changed {
                append("已上报移动终端状态（03/01 \(status == .move ? "移动" : "静止")）")
                field.noteProtocol("appStatusSent", detail: "status=\(status == .move ? "move" : "stop")")
            }
        } catch {
            append("移动终端状态上报失败 错误码 \((error as NSError).code)")
        }
    }

    /// 0.83 (94)：本地主动断开前（且车端认证已成功）按原厂 DigitalKeyService.a() 先上报 03/01 APP_BLE_DISCONNECT(03)。
    private func noteBleDisconnectAppStatus() -> Bool {
        guard linkUp, fieldSnap.carAuthNotify?.hasPrefix("成功") == true else { return false }
        append("已上报移动终端状态（03/01 蓝牙断开）")
        field.noteProtocol("appStatusSent", detail: "status=disconnect")
        return true
    }

    /// 0.82：无感循环状态文案（仅固定文案，不含任何信号/设备数据）。
    private func refreshRearmStatus() {
        if !autoRearmEnabled { autoRearmStatus = "已关闭"; return }
        if !running { autoRearmStatus = "未启用"; return }
        if rkeActionUsed { autoRearmStatus = "已使用 RKE 动作，本轮不自动重连"; return }
        if rkeBusy { autoRearmStatus = "RKE 等待中，暂停自动重连"; return }
        if manualTakeoverActive { autoRearmStatus = linkUp ? "人工接手：已连接，自动重连暂停" : "人工接手：正在重连"; return }
        if manualTakeoverRequested { autoRearmStatus = "人工接手：正在立即重连"; return }
        if linkUp && fieldSnap.localResponseSent && !fieldSnap.authFailed && connectionRangingStarted {
            if postLeaveQuiet {
                autoRearmStatus = "后台静默：等待系统蓝牙事件"
            } else if awayRebuildArmed && !rearm.away {
                autoRearmStatus = "已锁车：走远后提前重建连接"
            } else {
                autoRearmStatus = rearm.away ? "已走远，等待返回自动重连" : "已就绪：走远再返回会自动重连"
            }
        } else if connecting {
            autoRearmStatus = "正在连接…"
        } else if linkUp {
            autoRearmStatus = "已连接，等待测距广播就绪"
        } else {
            autoRearmStatus = "等待连接"
        }
    }

    private func observeAutoRearm(rssi: Int) {
        guard autoRearmEligible, !postLeaveQuiet else {
            rearm.reset()
            lastRearmSampleAt = nil
            return
        }
        let now = MonotonicClock.now()
        if let last = lastRearmSampleAt, now - last > 15 {
            // 0.98（E57）：15 秒无样本先进入方向未知并清掉过期样本；不再 forceAway 合成“离开再返回”，新的观察从恢复后重新积累。
            rearm.reset()
            field.noteProtocol("autoRearmUnknown", detail: "gap")
            recordRuntime("rearmUnknown", detail: "gap")
            refreshRearmStatus()
        }
        lastRearmSampleAt = now
        let farHoldOverride: TimeInterval? = carInUseGuard ? Self.carInUseFarHold : nil
        if let event = rearm.observe(rssi: rssi, at: now, farHoldOverride: farHoldOverride) {
            handleRearmEvent(event)
        }
    }

    private func handleRearmEvent(_ event: RearmPolicy.Event) {
        switch event {
        case .away:
            carInUseGuard = false
            lastCarInUseAt = nil
            // 0.91 锁车后（含 0d 保护期间挂挡落锁）直到真正走远才开启“离开后活跃窗口”；之后到期转后台静默。
            if awayRebuildArmed { notePostLeaveActiveWindow() }
            append("无感循环：已走远并持续低信号，等待返回车辆")
            field.noteProtocol("autoRearmAway", detail: "farHold=6s")
            refreshRearmStatus()
        case .approach:
            append("无感循环：检测到走回车辆附近")
            field.noteProtocol("autoRearmNear", detail: "nearHold=1.5s")
            performAutoRearm()
        }
    }

    /// 0.89：收到车端解锁 0c 后清掉走远残留，避免刚解锁又因旧的 away 状态触发一次多余的重连。
    /// 0.91：同步记录本连接已见过解锁，并取消“锁车走远提前重建”等待。
    private func clearRearmAfterUnlock() {
        connectionUnlockedAt = MonotonicClock.now()
        connectionSawCarInUse = false
        connectionUnlockedOnce = true
        clearWeakSignalHold()
        awayRebuildArmed = false
        awayRebuildPolicy.reset()
        timeoutRelockRecovery.cancel()
        clearPostLeaveState()
        awaitingFreshConnectionAfterLock = false
        freshConnectionAfterLock = false
        rearm.reset()
        lastRearmSampleAt = nil
        refreshRearmStatus()
    }

    /// 0.91：车端 0d（上车/上高压）说明本连接已解锁且进入用车阶段，清掉锁车重建等待并启用行车保护。
    private func noteCarInUse() {
        connectionSawCarInUse = true
        connectionUnlockedOnce = true
        clearWeakSignalHold()
        awayRebuildArmed = false
        awayRebuildPolicy.reset()
        timeoutRelockRecovery.cancel()
        clearPostLeaveState()
        awaitingFreshConnectionAfterLock = false
        freshConnectionAfterLock = false
        carInUseGuard = true
        lastCarInUseAt = Date()
        rearm.reset()
        lastRearmSampleAt = nil
    }

    /// 0.91：车端确认上锁（0b 或心跳 b14=23）且本连接此前解锁过时，开始等手机走远；走远后提前重建新连接，
    /// 让返回时由车端按原厂同连接逻辑在靠近时解锁，而不是走到车边再等 4–5 秒重连。
    /// 0.92：不在 0d 行车保护期间清 guard（挂挡落锁不解除保护）；若挂挡落锁，等 .away 清 guard 后再重建。
    private func noteCarLocked(reason: String) {
        guard passiveEnabled, autoRearmEnabled, connectionUnlockedOnce,
              linkUp, connectionRangingStarted, autoRearmEligible,
              knownPeripheralID != nil, !awayRebuildArmed else { return }
        awayRebuildPolicy.reset()
        timeoutRelockRecovery.cancel()
        awayRebuildArmed = true
        awaitingFreshConnectionAfterLock = true
        freshConnectionAfterLock = false
        if !carInUseGuard { notePostLeaveActiveWindow() }
        field.noteProtocol("passiveLockArmed", detail: "reason=\(reason)")
        append("常驻无感：已确认车端上锁，走远后提前重建一次连接")
        refreshRearmStatus()
    }

    private func handleHeartbeatLockState(_ stateByte: UInt8) {
        switch stateByte {
        case 0x00:
            noteParkingLockState(.unlocked, source: "heartbeatB14")
            connectionUnlockedOnce = true
            connectionUnlockedAt = MonotonicClock.now()
            connectionSawCarInUse = false
            awayRebuildArmed = false
            awayRebuildPolicy.reset()
            timeoutRelockRecovery.cancel()
            clearPostLeaveState()
            refreshRearmStatus()
        case 0x23:
            let now = MonotonicClock.now()
            let timeoutRelock = TimeoutRelockPolicy.shouldRearmNear(
                unlockedAt: connectionUnlockedAt, now: now,
                sawCarInUse: connectionSawCarInUse,
                lastLockNotifyAt: lastCarStatusLockNotifyAt,
                carInUseGuard: carInUseGuard)
            noteParkingLockState(.locked, source: "heartbeatB14")
            noteCarLocked(reason: "b14")
            if timeoutRelock {
                timeoutRelockRecovery.arm()
                field.noteProtocol("passiveTimeoutRelock", detail: "armed")
                append("常驻无感：解锁后未开门超时回锁，等待离开后再靠近")
                refreshRearmStatus()
            }
        default:
            break
        }
    }

    /// 0.91：已锁车状态下等待真正走远（连续 ≤ -86 dBm 满 3 秒），满足后只触发一次提前重连。
    /// 0.92：行车保护和后台静默期间不触发。
    private func observeAwayRebuild(rssi: Int) {
        guard awayRebuildArmed, autoRearmEligible, !autoRearmDisconnecting,
              !carInUseGuard, !postLeaveQuiet else { return }
        let now = MonotonicClock.now()
        guard awayRebuildPolicy.observe(rssi: rssi, at: now) else { return }
        awayRebuildArmed = false
        append("常驻无感：锁车后已走远，提前重建一次连接")
        field.noteProtocol("passiveLockRebuild", detail: "farHold=3s")
        beginAutoRearm(requireFreshSample: false, trigger: "lockAway")
    }

    /// 0.98：超时回锁后恢复。必须先离开再接近才重连；静止近场、锁通知晚到不触发。
    private func observeTimeoutRelockRecovery(rssi: Int) {
        guard timeoutRelockRecovery.isArmed, autoRearmEligible, !autoRearmDisconnecting, !postLeaveQuiet else { return }
        let now = MonotonicClock.now()
        if timeoutRelockRecovery.observe(rssi: rssi, at: now) {
            field.noteProtocol("passiveTimeoutRelockRecover", detail: "leaveThenNear")
            append("常驻无感：超时回锁后已离开再靠近，自动重连一次")
            performAutoRearm()
        }
    }

    /// 0.82：靠近后自动断开旧连接并重连一次；只在本轮内执行，失败/超时由原有逻辑终止，不反复重试。
    private func performAutoRearm() {
        beginAutoRearm(requireFreshSample: true, trigger: "approach")
    }

    /// 0.89：用户打开常驻无感时旧连接仍在，主动做一次受控断开重连，让车端重新进入“新连接 + FFFD”可解锁状态。
    private func performPassiveArmReconnect() {
        beginAutoRearm(requireFreshSample: false, trigger: "passiveOn")
    }

    @discardableResult
    private func beginAutoRearm(requireFreshSample: Bool, trigger: String) -> Bool {
        let isPassiveOn = trigger == "passiveOn"
        let isLockRebuild = trigger == "lockAway"
        guard autoRearmEligible, !connecting, let iccd else {
            append("无感循环：当前状态不适合自动重连，已取消")
            field.noteProtocol("autoRearmSkipped", detail: "notEligible")
            rearm.reset()
            refreshRearmStatus()
            return false
        }
        guard autoRearmCount < Self.maxAutoRearmsPerRound else {
            append("无感循环：本轮自动重连已达上限 \(Self.maxAutoRearmsPerRound) 次")
            field.noteProtocol("autoRearmLimit", detail: "max=\(Self.maxAutoRearmsPerRound)")
            rearm.reset()
            refreshRearmStatus()
            return false
        }
        let nowUptime = MonotonicClock.now()
        // 0.98（E54）：锁后提前重建/靠近重连等自动快速路径也走同一滚动预算；用户刚开启常驻那一次不算自动。
        if !isPassiveOn, !manualTakeoverActive, !manualTakeoverRequested, !autoSubmitBudget.allows(at: nowUptime) {
            enterAutoBudgetLimited(reason: "beginAutoRearm")
            field.noteProtocol("autoRearmBudget", detail: "trigger=\(trigger)")
            rearm.reset()
            lastRearmSampleAt = nil
            refreshRearmStatus()
            return false
        }
        guard currentKeyReady, knownPeripheralID != nil || targetPeripheral != nil else {
            append("无感循环：连接 RSSI 不新鲜、无已知车辆标识或钥匙未就绪，取消本次自动重连")
            field.noteProtocol("autoRearmSkipped", detail: "noFreshRSSI")
            rearm.reset()
            refreshRearmStatus()
            return false
        }
        if requireFreshSample {
            guard let lastSample = lastRearmSampleAt, nowUptime - lastSample <= 6.0 else {
                append("无感循环：连接 RSSI 不新鲜、无已知车辆标识或钥匙未就绪，取消本次自动重连")
                field.noteProtocol("autoRearmSkipped", detail: "noFreshRSSI")
                rearm.reset()
                refreshRearmStatus()
                return false
            }
        }
        autoRearmDisconnecting = true
        autoRearmCount += 1
        let n = autoRearmCount
        rearmGeneration += 1
        let token = rearmGeneration
        rearm.reset()
        lastRearmSampleAt = nil
        awayRebuildArmed = false
        awayRebuildPolicy.reset()
        timeoutRelockRecovery.cancel()
        connectionUnlockedOnce = false
        connectionUnlockedAt = nil
        connectionSawCarInUse = false
        lastCarStatusLockNotifyAt = nil
        let notifyVehicle = noteBleDisconnectAppStatus()
        if isPassiveOn {
            append("常驻无感：已有连接，主动断开并重连一次（第 \(n) 次）")
            field.noteProtocol("passiveArmReconnect", detail: "n=\(n)")
        } else if isLockRebuild {
            append("常驻无感：锁车走远，提前断开并重建连接（第 \(n) 次）")
            field.noteProtocol("passiveLockRebuildStart", detail: "n=\(n)")
        } else {
            append("无感循环：自动断开旧连接并重连 ICCE（第 \(n) 次）")
        }
        field.noteProtocol("autoRearmStart", detail: "n=\(n)")
        attemptToken += 1
        localDisconnect = true
        suppressIccdFailure = true
        connecting = false
        authDone = false
        authFailed = false
        linkUp = false
        connectionRangingStarted = false
        passiveLinkBusinessReady = false
        if !conflict && !fieldSnap.ended {
            field.userCancelledConnection()
        }
        iccd.disconnectForReconnect(notifyingVehicle: notifyVehicle) { [weak self] resolved in
            self?.finishAutoRearmDisconnect(token: token, count: n, resolved: resolved)
        }
        localDisconnect = false
        // disconnectForReconnect 会同步回到 onLinkChange(false) 并刷新状态，因此在调用之后再写入本次进度文案。
        if isPassiveOn {
            autoRearmStatus = "已开启常驻，正在重建连接（第 \(n) 次）"
        } else if isLockRebuild {
            autoRearmStatus = "已锁车走远，正在提前重建连接（第 \(n) 次）"
        } else {
            autoRearmStatus = "已靠近，正在自动重连（第 \(n) 次）"
        }
        return true
    }

    private func finishAutoRearmDisconnect(token: Int, count: Int, resolved: Bool) {
        guard token == rearmGeneration else { return }
        rearmGeneration += 1
        autoRearmDisconnecting = false
        // 0.98（E66 复查）：旧连接取消结果未确认不是成功，不得继续提交新连接；记录恢复受限并交回系统事件/人工接手。
        guard resolved else {
            append("无感循环：旧连接取消结果未确认，停止第 \(count) 次自动重连并进入恢复受限")
            field.noteProtocol("autoRearmCancelUnresolved", detail: "n=\(count)")
            recordRuntime("rearmCancelUnresolved", detail: "n=\(count)")
            setPassiveStatus("恢复受限：旧连接取消未确认，等待系统状态恢复或人工接手")
            refreshRearmStatus()
            return
        }
        guard running, autoRearmEnabled, !fieldSnap.ended, !linkUp, !connecting, currentKeyReady else {
            append("无感循环：重连条件已变化，取消第 \(count) 次自动重连")
            field.noteProtocol("autoRearmCancelled", detail: "n=\(count)")
            refreshRearmStatus()
            return
        }
        let hasKnown = knownPeripheralID != nil
        let hasFreshScan = Date().timeIntervalSince(lastSeen) <= 2.0 && targetPeripheral != nil
        guard hasKnown || hasFreshScan else {
            append("无感循环：无已知车辆标识且未命中本车广播，取消第 \(count) 次自动重连")
            field.noteProtocol("autoRearmSkipped", detail: "noFreshTarget")
            refreshRearmStatus()
            return
        }
        field.noteProtocol("autoRearmConnect", detail: "n=\(count)")
        if hasFreshScan {
            _ = startIccdConnect()
        } else {
            _ = connectIccdByKnownPeripheral()
        }
        // 0.98（E69）：实际提交时间只在 CoreBluetooth waitingSystem 阶段统一登记，这里不再按 connecting 提前写时间。
        refreshRearmStatus()
    }

    /// 0.81：一键扫描并连接 ICCE。仅在未扫描/未连接时使用已记住（或当前填写）的本车后缀启动指定目标扫描，
    /// 命中本车广播且目标新鲜后自动发起一次 connectIccd；认证/回包自动进行。首次需先手动扫描并确认本车一次。
    func oneTapScanConnect() {
        guard currentKeyReady else { return append("本机钥匙未就绪，请先等第 1 步准备钥匙") }
        guard !running, !connecting, !linkUp, !conflict else {
            return append("当前已有扫描/连接或标识冲突，未发起一键连接")
        }
        let current = ScanPolicy.suffix(suffix) == suffix && !suffix.isEmpty ? suffix : ""
        let remembered = lastConfirmedSuffix
        let legacy = saved?.suffix ?? ""
        let candidate = [current, remembered, legacy].first { ScanPolicy.suffix($0) != nil && !$0.isEmpty } ?? ""
        guard ScanPolicy.suffix(candidate) != nil else {
            return append("一键连接需先确认一次本车：请先「开始扫描（留空浏览）」→ 点选本车并确认；之后即可一键扫描并连接")
        }
        suffix = candidate
        rememberConfirmedSuffix(candidate)
        append("一键扫描并连接：使用已记住本车后缀开始扫描")
        toggle()
        guard running else { return }
        autoConnectTask?.cancel()
        autoConnectTask = Task { @MainActor [weak self] in
            guard let self else { return }
            for _ in 0..<80 {
                if Task.isCancelled { return }
                if !self.running || self.fieldSnap.ended || self.conflict { return }
                if self.linkUp || self.connecting { return }
                if self.targetFresh, self.targetPeripheral != nil, self.canConnectIccd {
                    self.append("一键连接：已命中本车广播，自动连接 ICCE")
                    self.connectIccd()
                    return
                }
                do { try await Task.sleep(nanoseconds: 250_000_000) } catch { return }
            }
            if self.running, !self.linkUp, !self.connecting {
                self.append("一键连接超时：20 秒内未命中本车广播")
            }
        }
    }

    func disconnect() {
        // 0.88：常驻无感开启时，用户点「取消连接/断开连接」视为停止常驻，避免后台循环立刻再次重连。
        if passiveEnabled { markPassiveDisabled(reason: "userDisconnect") }
        autoConnectTask?.cancel()
        autoConnectTask = nil
        let notifyVehicle = noteBleDisconnectAppStatus()
        rearmGeneration += 1
        rearm.reset()
        carInUseGuard = false
        lastCarInUseAt = nil
        lastHeartbeatByte14 = nil
        autoRearmDisconnecting = false
        lastConnRSSIRequestAt = nil
        connectionRangingStarted = false
        cancelProbe()
        manual = false
        attemptToken += 1
        localDisconnect = true
        suppressIccdFailure = true
        let wasActive = connecting || linkUp
        connecting = false
        authDone = false
        authFailed = false
        linkUp = false
        if wasActive && !conflict && !fieldSnap.ended {
            field.userCancelledConnection()
        }
        iccd?.disconnect(notifyingVehicle: notifyVehicle)
        localDisconnect = false
        refreshRearmStatus()
        append("已断开连接")
    }

    private enum PassiveConnectOutcome {
        case rejected
        case queued(stage: String)
        case started
        case failedToStart

        /// 已被轮次状态机受理（实际尝试发出、本地排队或立即失败），与“请求未受理”区分。
        var consumedAttempt: Bool {
            if case .rejected = self { return false }
            return true
        }
    }

    func connectIccd() {
        _ = startIccdConnect()
    }

    private func startIccdConnect() -> PassiveConnectOutcome {
        guard canConnectIccd, ScanPolicy.fresh(Date().timeIntervalSince(lastSeen)), let p = targetPeripheral else {
            append("先开始扫描并靠近车辆，等发现车广播后再连接")
            return .rejected
        }
        guard let client = iccd, !connecting, !linkUp, !fieldSnap.ended, currentKeyReady else {
            append("本机钥匙未就绪，或已有连接请求/本轮已结束；未消耗本轮连接次数")
            return .rejected
        }
        guard field.requestConnect(keyReady: currentKeyReady) else {
            append("连接请求未受理（未消耗本轮连接次数）")
            return .rejected
        }
        rememberConfirmedSuffix(suffix)
        // 0.72/0.78：把本轮内存中的辅助/标定数据状态、采用的机型 token 与尝试轨迹写入脱敏事件（不含数据内容），便于实车后判断 02/06 是否可用。
        let calibrationTrace = calibrationAttemptLog.isEmpty ? "none" : calibrationAttemptLog.joined(separator: ",")
        field.noteProtocol("auxiliaryState", detail: "state=\(auxiliaryInfo?.mobileTerminalReady == true ? "ready" : "notReady") src=\(auxiliaryInfo?.source ?? "none") model=\(calibrationModelToken ?? "none") trace=\(calibrationTrace)")
        // E16：本轮令牌随连接回调携带，换轮/迟到通知据此隔离。
        client.notifyRoundToken = field.currentRoundId
        passiveLinkBusinessReady = false
        manual = true
        attemptToken += 1
        suppressIccdFailure = false
        authDone = false
        authFailed = false
        connecting = true
        if !client.connect(to: p) {
            connecting = false
            authDone = false
            field.userCancelledConnection()
            append("连接未能发起")
            return .failedToStart
        }
        if client.connectStage.isLocallyQueued { return .queued(stage: client.connectStage.rawValue) }
        return .started
    }

    /// 0.87：锁屏后台不依赖广播扫描，按已记住的车辆外设 UUID 发起挂起连接（无超时）；车辆进入范围由系统完成连接。
    /// 0.88：走 FieldSession.requestPassiveConnect（允许广播不新鲜），区分“请求未受理/实际尝试/发起即失败”。
    private func connectIccdByKnownPeripheral() -> PassiveConnectOutcome {
        guard let identifier = knownPeripheralID else { return .rejected }
        guard running, !connecting, !linkUp, !conflict, !armed, !probing, !fieldSnap.ended, currentKeyReady else {
            append("本机钥匙未就绪、已有连接请求或本轮已结束；未发起已知车辆连接")
            return .rejected
        }
        guard let client = iccd else { return .rejected }
        guard field.requestPassiveConnect(keyReady: currentKeyReady) else {
            append("连接请求未受理（未消耗本轮连接次数）")
            return .rejected
        }
        if !suffix.isEmpty { rememberConfirmedSuffix(suffix) }
        let calibrationTrace = calibrationAttemptLog.isEmpty ? "none" : calibrationAttemptLog.joined(separator: ",")
        field.noteProtocol("auxiliaryState", detail: "state=\(auxiliaryInfo?.mobileTerminalReady == true ? "ready" : "notReady") src=\(auxiliaryInfo?.source ?? "none") model=\(calibrationModelToken ?? "none") trace=\(calibrationTrace)")
        client.notifyRoundToken = field.currentRoundId
        passiveLinkBusinessReady = false
        manual = true
        attemptToken += 1
        suppressIccdFailure = false
        authDone = false
        authFailed = false
        connecting = true
        // 0.98：人工接手是前台即时兜底，已知车挂起连接也给 12 秒上限，失败后交回自动退避/可再次接手；自动后台仍无超时。
        if !client.connect(peripheralID: identifier, timeout: manualTakeoverActive ? 12 : nil) {
            connecting = false
            authDone = false
            field.userCancelledConnection()
            append("连接未能发起")
            return .failedToStart
        }
        if client.connectStage.isLocallyQueued { return .queued(stage: client.connectStage.rawValue) }
        return .started
    }

    func sendAppStatus() {
        let c = IccdCommands.appStatusNotify(0x07)
        run {
            _ = try self.iccd?.send(msgId: c.msgId, cmdId: c.cmdId, tlv: c.tlv,
                                    encrypted: c.encrypted, isRequest: c.isRequest, isAsync: c.isAsync)
        }
    }

    func sendRkeChallenge() {
        guard canRKE, let iccd, let vrnd = handshake?.vrnd else {
            return append("需先收到车端认证成功通知（03/02 value=00）后才能测试 RKE")
        }
        if iccd.startRKE(nil, authenticationRandom: vrnd) {
            append("已发起 RKE 挑战（只取随机数，不发送门锁动作）")
        } else {
            append("RKE 暂不可发：已有在途请求、本轮已动作或需重新连接")
        }
    }

    func sendRKE(_ action: IccdCommands.RKEAction) {
        guard canRKE, let iccd, let vrnd = handshake?.vrnd else {
            return append("需先收到车端认证成功通知（03/02 value=00）后才能测试 RKE")
        }
        if iccd.startRKE(action, authenticationRandom: vrnd) {
            manualActionSeq += 1
            let actionID = "rke\(manualActionSeq)"
            currentRKEActionID = actionID
            noteParkingUserAction("rke_\(IccdCommands.rkeToken(action))", manual: true, actionID: actionID)
            append("已发起受控 RKE（\(IccdCommands.rkeLabel(action))）：先挑战后动作，只发一次")
        } else {
            append("RKE 暂不可发：已有在途请求、本轮已动作或需重新连接")
        }
    }

    /// E74 补充：RKE 结果只与本次动作标识配对，避免散落到 manualTakeover 或旧动作。
    private func recordRKEConfirmation(_ result: String) {
        guard let actionID = currentRKEActionID else { return }
        currentRKEActionID = nil
        if parkingTracker.recordManualConfirmation(result, actionID: actionID, at: parkingNow()) {
            persistParkingCycles()
        }
    }

    /// 0.71：受控 RKE 流程事件 → 本地日志/摘要/界面状态；不包含随机数、密文或结果外的内容。
    private func handleRKEEvent(_ event: RKEFlow.Event) {
        switch event {
        case .started(let action):
            rkeBusy = true
            rkeStatus = action == nil ? "已发 RKE 挑战（不动作），等待车端随机数…" : "已发 RKE 挑战，等待车端随机数…"
            field.noteProtocol("rkeStarted", detail: action.map { "action=\(IccdCommands.rkeToken($0))" } ?? "action=none")
            refreshRearmStatus()
        case .challengeOk(let action):
            if let action {
                rkeStatus = "挑战成功，正在发送\(IccdCommands.rkeLabel(action))…"
                field.noteProtocol("rkeChallengeOk", detail: "action=\(IccdCommands.rkeToken(action))")
            } else {
                rkeBusy = false
                rkeStatus = "挑战成功（仅挑战，未发送任何门锁动作）"
                field.noteProtocol("rkeChallengeOk", detail: "action=none")
            }
            refreshRearmStatus()
        case .actionSent(let action):
            rkeBusy = true
            rkeActionUsed = true
            rearm.reset()
            rkeStatus = "\(IccdCommands.rkeLabel(action))动作已发送一次，等待车端执行结果…"
            field.noteProtocol("rkeActionSent", detail: IccdCommands.rkeToken(action))
            refreshRearmStatus()
        case .result(let ok, let valueHex):
            rkeBusy = false
            rkeStatus = ok ? "车端返回执行成功（00）；请以车灯/门锁实际动作为准" : "车端返回失败（value=\(valueHex)）；请以车灯/门锁实际动作为准"
            recordRKEConfirmation(ok ? "rke_ok" : "rke_fail")
            field.noteProtocol("rkeResult", detail: ok ? "value=ok" : "value=fail")
            append(rkeStatus)
            refreshRearmStatus()
        case .timedOut(let stage):
            rkeBusy = false
            rkeStatus = "RKE 超时（stage=\(stage)），已停止；需断开重连后再试"
            recordRKEConfirmation("rke_timeout")
            field.noteProtocol("rkeTimeout", detail: "stage=\(stage)")
            append(rkeStatus)
            refreshRearmStatus()
        case .failed(let stage):
            rkeBusy = false
            rkeStatus = "RKE 失败（stage=\(stage)），已停止；需断开重连后再试"
            recordRKEConfirmation("rke_failed")
            field.noteProtocol("rkeFailed", detail: "stage=\(stage)")
            append(rkeStatus)
            refreshRearmStatus()
        }
    }

    /// 0.76：车端 03/04 请求的云端时间同步与 03/05 异步响应（官方 getInstance().responseRTCASync/offlineAndRtc 流程）。
    /// 云端不可用时不阻塞同步 ACK，按官方 offlineAndRtc(null) 的语义以签名 "00" 回退。
    private func requestRtcAsync(type: UInt8, rndHex: String, client: IccdBleClient) {
        let keyId = api.session.keyId
        let session = api
        Task { @MainActor [weak self] in
            guard let self else { return }
            var signatureHex: String?
            if !keyId.isEmpty, !rndHex.isEmpty,
               let r = try? await session.timeSync(keyId: keyId, rnd: rndHex),
               (200..<300).contains(r.status) {
                let raw = r.reply?.string("signature") ?? LoginReply.findString("signature", in: r.body)
                if let raw, !raw.isEmpty, let data = Data(hexStr: raw), !data.isEmpty {
                    signatureHex = raw
                }
            }
            guard !Task.isCancelled, self.linkUp, self.iccd === client else { return }
            let fallback = signatureHex == nil
            let sig = signatureHex ?? "00"
            guard let cmd = IccdCommands.rtcResAsync(type: type, signatureHex: sig) else {
                self.append("RTC 异步响应构造失败 type=\(type)")
                self.field.noteProtocol("rtcAsyncFailed", detail: "type=\(type)")
                return
            }
            do {
                try client.send(msgId: cmd.msgId, cmdId: cmd.cmdId, tlv: cmd.tlv,
                                 encrypted: cmd.encrypted, isRequest: cmd.isRequest, isAsync: cmd.isAsync)
                self.append(fallback ? "已回发 RTC 异步响应 type=\(type)（云端不可用，回退 00）" : "已回发 RTC 异步响应 type=\(type)")
                self.field.noteProtocol("rtcAsyncSent", detail: "type=\(type) src=\(fallback ? "fallback" : "cloud")")
            } catch {
                self.append("RTC 异步响应发送失败 type=\(type) 错误码 \((error as NSError).code)")
                self.field.noteProtocol("rtcAsyncFailed", detail: "type=\(type)")
            }
        }
    }

    // MARK: - 0.86 常驻无感 + Keychain 钥匙恢复 + 状态恢复

    /// 冷启动/后台蓝牙唤醒时由 AppDelegate 调用；不依赖 SwiftUI 前台视图。
    func bootPassiveRuntime(launchReason: String = "direct") {
        guard !passiveBooted else { return }
        passiveBooted = true
        runtimeLaunchReason = launchReason
        let appState = UIApplication.shared.applicationState.rawValue
        recordRawDiag("LIFECYCLE boot run=\(runtimeRunID) launch=\(runtimeLaunchReason) state=\(appState) passive=\(passiveEnabled ? 1 : 0) keyReady=\(currentKeyReady ? 1 : 0)")
        recordRawDiag("APP launch passive=\(passiveEnabled ? 1 : 0) keyReady=\(currentKeyReady ? 1 : 0) session=\(stage == .ready ? 1 : 0)")
        recordRuntime("boot", detail: "run=\(runtimeRunID) launch=\(runtimeLaunchReason) state=\(appState) passive=\(passiveEnabled ? 1 : 0) keyReady=\(currentKeyReady ? 1 : 0) lowPower=\(ProcessInfo.processInfo.isLowPowerModeEnabled ? 1 : 0)")
        maybeAutoEnableDailyPassive(reason: "launch")
        guard passiveEnabled else { return }
        resumePassive(reason: "launch")
        passiveHealthCheck(reason: "boot")
    }

    /// 0.95/0.97（E34/E46）：CoreBluetooth 状态恢复的统一验证与恢复生命周期记录（不记录外设 UUID）。
    private func handleIccdRestoreState(peripheralIDs: [UUID]) {
        let knownMatch = knownPeripheralID.map { peripheralIDs.contains($0) } ?? false
        let keyReady = currentKeyReady
        recordRawDiag("LIFECYCLE restore run=\(runtimeRunID) peripherals=\(peripheralIDs.count) matchKnown=\(knownMatch ? 1 : 0) keyReady=\(keyReady ? 1 : 0) passive=\(passiveEnabled ? 1 : 0)")
        recordRuntime("restore", detail: "peripherals=\(peripheralIDs.count) matchKnown=\(knownMatch ? 1 : 0) keyReady=\(keyReady ? 1 : 0)")
        if restoreRecoveryPending {
            recordRuntime("restoreInterrupted", detail: "newRestore")
        }
        append("系统恢复 ICCE 状态：外设 \(peripheralIDs.count) 个，已知车辆匹配 \(knownMatch ? "是" : "否")，钥匙就绪 \(keyReady ? "是" : "否")")
        if didFinishInit {
            field.noteProtocol("icceStateRestored", detail: "peripherals=\(peripheralIDs.count) matchKnown=\(knownMatch ? "yes" : "no") keyReady=\(keyReady ? "yes" : "no")")
        }
        if passiveEnabled, keyReady, passiveTargetSuffix != nil {
            restoreRecoveryPending = true
            recordRuntime("restoreStart", detail: "peripherals=\(peripheralIDs.count) matchKnown=\(knownMatch ? 1 : 0)")
            schedulePassiveResume(reason: "restore")
        } else {
            recordRuntime("restoreInterrupted", detail: "cannotStart passive=\(passiveEnabled ? 1 : 0) keyReady=\(keyReady ? 1 : 0)")
        }
    }

    private func resumePassive(reason: String) {
        guard passiveEnabled else { return }
        guard currentKeyReady else {
            recordRuntime("keyWait", detail: "reason=\(reason) stage=\(stage == .ready ? 1 : 0) keyId=\(hasKeyID ? 1 : 0)")
            if stage == .ready && normalizedVIN.count == 17 && hasKeyID {
                passiveStatus = "等待准备钥匙"
                triggerAutoPrepareKey(forceRetry: false)
            } else {
                passiveStatus = "等待登录与钥匙"
            }
            return
        }
        startPassiveRuntimeIfNeeded(reason: reason)
    }

    func setPassiveEnabled(_ enabled: Bool) {
        setPassiveEnabled(enabled, mode: "user")
    }

    private func setPassiveEnabled(_ enabled: Bool, mode: String) {
        if enabled {
            guard !passiveEnabled else { return }
            if let blocker = passiveStartBlocker {
                append("常驻无感：\(blocker)，未开启")
                passiveStatus = blocker
                return
            }
            if mode == "user" { UserDefaults.standard.set(false, forKey: Self.passiveUserDisabledKey) }
            passiveEnabled = true
            UserDefaults.standard.set(true, forKey: Self.passiveEnabledKey)
            passiveFailures = 0
            passiveBackoffNoticeShown = false
            passiveLastAttemptAt = nil
            passiveConnectedAt = nil
            passiveStartRetryAt = nil
            signalGate.resetAll()
            clearWeakSignalHold()
            manualTakeoverRequested = false
            manualTakeoverActive = false
            manualAttemptInFlight = false
            clearManualTakeoverDeadline()
            passiveLoopRestarts = 0
            lastPassiveTickAt = nil
            lastCarFrameAt = nil
            lastConnRSSIAt = nil
            passiveStaleNoticeShown = false
            passiveNeedsFreshRound = false
            passiveLinkBusinessReady = false
            passiveResumeToken += 1
            awayRebuildArmed = false
            awayRebuildPolicy.reset()
            timeoutRelockRecovery.cancel()
            connectionUnlockedOnce = false
            connectionUnlockedAt = nil
            connectionSawCarInUse = false
            lastCarStatusLockNotifyAt = nil
            clearPostLeaveState()
            passiveStatus = "已开启，准备扫描"
            append(mode == "auto" ? "常驻无感：已自动开启" : "常驻无感：已开启")
            if didFinishInit { field.noteProtocol("passiveOn", detail: "mode=\(mode)") }
            if let target = passiveTargetSuffix { suffix = target }
            let hadReadyLink = running && linkUp && !connecting && !fieldSnap.ended
                && fieldSnap.localResponseSent && !fieldSnap.authFailed
                && fieldSnap.carAuthNotify?.hasPrefix("成功") == true
                && connectionRangingStarted && !carInUseGuard
            startPassiveRuntimeIfNeeded(reason: mode == "auto" ? "auto" : "user")
            if hadReadyLink && autoRearmEnabled {
                performPassiveArmReconnect()
            }
        } else {
            guard passiveEnabled else { return }
            markPassiveDisabled(reason: "user")
            if running { toggle() }
        }
    }

    /// 0.98：人工接手自动退避。取消当前退避/等待并立刻重建一轮；本次人工连接期间暂停自动重连，
    /// 连上并收到车端认证成功通知后，在「受控 RKE 单次测试」里手动点一次解锁或上锁（仍需安全确认）。
    func manualTakeover() {
        guard passiveEnabled else {
            append("人工接手仅用于已开启常驻无感时；当前可直接手动连接")
            return
        }
        guard currentKeyReady, passiveTargetSuffix != nil else {
            append("人工接手：本机钥匙或本车标识尚未就绪")
            return
        }
        guard !conflict, !bluetoothWasUnavailable else {
            append("人工接手：标识冲突或蓝牙不可用，未发起连接")
            return
        }
        guard !linkUp, !autoRearmDisconnecting, !manualTakeoverActive, !manualTakeoverRequested else {
            append("人工接手：当前已连接、正在人工接手或正在自动重连，不重复发起")
            return
        }
        if connecting {
            append("人工接手：取消当前挂起连接，立即重建")
        }
        if passiveFailures > 0 || passiveStartRetryAt != nil || signalGate.holding || fieldSnap.ended {
            append("人工接手：已取消自动退避/弱信号等待")
        }
        noteAutoBudgetCoverageIfNeeded(reason: "manual")
        completeRuntimeRetries(outcome: "cancelled", reason: "manualTakeover")
        passiveFailures = 0
        passiveLastAttemptAt = nil
        passiveStartRetryAt = nil
        passiveBackoffNoticeShown = false
        clearWeakSignalHold()
        clearPostLeaveState()
        // 先重建轮次再置人工接手标志：内部停止轮次会同步断开旧连接，避免 onLinkChange(false) 把刚设置的标志清掉。
        if running {
            restartPassiveRound()
        } else {
            startPassiveRuntimeIfNeeded(reason: "manualTakeover")
        }
        guard running else {
            manualTakeoverRequested = false
            manualTakeoverActive = false
            clearManualTakeoverDeadline()
            append("人工接手：常驻轮次未能启动")
            refreshRearmStatus()
            return
        }
        manualTakeoverActive = true
        manualTakeoverRequested = true
        manualAttemptInFlight = true
        manualActionSeq += 1
        noteParkingUserAction("manualTakeover", manual: true, actionID: "takeover\(manualActionSeq)")
        armManualTakeoverDeadline()
        append("人工接手：跳过自动退避，立即重建连接")
        if didFinishInit { field.noteProtocol("manualTakeover", detail: "bypassBackoff") }
        recordRuntime("manualTakeover", detail: "bypassBackoff")
        passiveStatus = "人工接手：正在立即重连"
        passiveTick()
        refreshRearmStatus()
    }

    /// 0.98（E56）：人工接手取消入口；取消当前人工等待/连接并只恢复一次自动常驻。
    func cancelManualTakeover() {
        guard manualTakeoverActive || manualTakeoverRequested else { return }
        finishManualTakeover(reason: "user")
    }

    /// 0.90：日常自动模式。完成过一次钥匙准备和本车确认后，打开 App/回前台/钥匙就绪即自动开启常驻；
    /// 用户主动停止后不再自动开启，除非再次手动点「启动常驻无感」。
    private func maybeAutoEnableDailyPassive(reason: String) {
        guard didFinishInit, !passiveEnabled else { return }
        guard !UserDefaults.standard.bool(forKey: Self.passiveUserDisabledKey) else { return }
        guard passiveStartBlocker == nil else { return }
        append("常驻无感：满足日常条件，自动开启（\(reason)）")
        setPassiveEnabled(true, mode: "auto")
    }

    private func markPassiveDisabled(reason: String) {
        let wasEnabled = passiveEnabled
        // E76：停止常驻时结算观测时长并清空活动标记；之后冻结再久也不追加。
        let stopMono = MonotonicClock.now()
        accrueShadowObservation(at: stopMono)
        // E80/E83：停止时截断影子观察窗并在内存更新最终摘要，停车周期只保存一次。
        shadowAdapter.stopObservation(at: stopMono)
        _ = applyShadowCycleDigestInMemory()
        parkingTracker.stopObservation(at: stopMono)
        if parkingTracker.current != nil { persistParkingCycles() }
        persistPassiveShadow(force: true)
        noteAutoBudgetCoverageIfNeeded(reason: "stop")
        completeRuntimeRetries(outcome: "cancelled", reason: "stop:\(reason)")
        if restoreRecoveryPending {
            restoreRecoveryPending = false
            recordRuntime("restoreFailed", detail: "stop:\(reason)")
        }
        if reason.hasPrefix("user") { UserDefaults.standard.set(true, forKey: Self.passiveUserDisabledKey) }
        passiveEnabled = false
        UserDefaults.standard.set(false, forKey: Self.passiveEnabledKey)
        passiveGeneration += 1
        passiveLoopTask?.cancel()
        passiveLoopTask = nil
        passiveLoopToken = nil
        passiveInternalRestart = false
        passiveFailures = 0
        passiveLastAttemptAt = nil
        passiveConnectedAt = nil
        passiveStartRetryAt = nil
        lastPassiveTickAt = nil
        lastCarFrameAt = nil
        lastConnRSSIAt = nil
        passiveStaleNoticeShown = false
        passiveNeedsFreshRound = false
        passiveBackoffNoticeShown = false
        passiveLinkBusinessReady = false
        passiveResumeToken += 1
        signalGate.resetAll()
        clearWeakSignalHold()
        manualTakeoverRequested = false
        manualTakeoverActive = false
        manualAttemptInFlight = false
        clearManualTakeoverDeadline()
        awayRebuildArmed = false
        awayRebuildPolicy.reset()
        timeoutRelockRecovery.cancel()
        connectionUnlockedOnce = false
        connectionUnlockedAt = nil
        connectionSawCarInUse = false
        lastCarStatusLockNotifyAt = nil
        clearPostLeaveState()
        autoRearmEnabled = false
        passiveStatus = "已停止"
        if wasEnabled {
            append("常驻无感：已关闭（\(reason)）")
            if didFinishInit { field.noteProtocol("passiveOff", detail: "reason=\(reason)") }
        }
    }

    private func startPassiveRuntimeIfNeeded(reason: String) {
        guard didFinishInit, passiveEnabled else { return }
        guard currentKeyReady else { setPassiveStatus("等待钥匙就绪"); return }
        guard let target = passiveTargetSuffix else { setPassiveStatus("需先确认一次本车"); return }
        if !running {
            suffix = target
            toggle()
            guard running else { setPassiveStatus("启动扫描失败"); return }
            append("常驻无感：已启动扫描（\(reason)）")
        } else if suffix.isEmpty {
            suffix = target
        }
        // 车端实测：同连接走回不自动解锁，走远→返回断开重连后 0c 解锁；常驻模式沿用有界自动重连。
        if !autoRearmEnabled { autoRearmEnabled = true }
        ensurePassiveLoop()
        if !linkUp && !connecting { setPassiveStatus("扫描中") }
    }

    private func ensurePassiveLoop() {
        guard passiveEnabled else { return }
        if let task = passiveLoopTask, !task.isCancelled { return }
        passiveLoopTask?.cancel()
        passiveLoopTask = nil
        let generation = passiveGeneration
        let token = UUID()
        passiveLoopToken = token
        passiveLoopTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                guard let self, self.passiveEnabled, self.passiveGeneration == generation else { break }
                self.shadowStats.recordLoop04Tick()
                self.passiveTick()
                do { try await Task.sleep(nanoseconds: 400_000_000) } catch { break }
            }
            guard let self, self.passiveLoopToken == token else { return }
            self.passiveLoopTask = nil
            self.passiveLoopToken = nil
        }
    }

    /// 0.92：进入/退出“锁车离开后的活跃窗口—后台静默”状态。
    private func clearPostLeaveState() {
        postLeaveActiveUntil = nil
        postLeaveQuiet = false
        awaitingFreshConnectionAfterLock = false
        freshConnectionAfterLock = false
    }

    private func notePostLeaveActiveWindow() {
        postLeaveQuiet = false
        postLeaveActiveUntil = MonotonicClock.now() + Self.postLeaveActiveWindow
    }

    private func maybeEnterPostLeaveQuiet(nowUptime: TimeInterval = MonotonicClock.now()) {
        // 0.100：前台到期只顺延活跃窗口（绝不静默）；后台到期时旧连接先补一次受控重建，再进入静默。
        let canRebuildBeforeQuiet = linkUp && autoRearmEligible && !autoRearmDisconnecting && !connecting
            && currentKeyReady && iccd != nil && autoRearmCount < Self.maxAutoRearmsPerRound
            && (knownPeripheralID != nil || targetPeripheral != nil)
        let decision = PostLeaveQuietPolicy.decision(
            activeUntil: postLeaveActiveUntil, now: nowUptime, isBackground: appIsInBackground,
            carInUseGuard: carInUseGuard, autoRearmDisconnecting: autoRearmDisconnecting, connecting: connecting,
            linkUp: linkUp, freshConnectionAfterLock: freshConnectionAfterLock,
            canRebuildBeforeQuiet: canRebuildBeforeQuiet)
        switch decision {
        case .notDue:
            return
        case .extendActiveWindow:
            postLeaveActiveUntil = nowUptime + Self.postLeaveActiveWindow
            return
        case .rebuildBeforeQuiet:
            // 0.92：静默前保证当前连接是锁车后新建的；若仍是旧连接，先在远处补一次受控重建，再进入静默。
            awayRebuildArmed = false
            awayRebuildPolicy.reset()
            timeoutRelockRecovery.cancel()
            // 0.92 审查：先清已过期窗口，避免 beginAutoRearm 提前返回时每 0.5 秒重复触发；启动成功由新连接重开窗口。
            postLeaveActiveUntil = nil
            // E73：只统计“窗口到期补重建”分支进入次数；不把可选观察到期接到这里。
            shadowStats.recordQuietRebuildBranch()
            persistPassiveShadow()
            append("常驻无感：活跃窗口结束，补一次受控重建后进入后台静默")
            field.noteProtocol("passiveQuietRebuild", detail: "beforeQuiet")
            if beginAutoRearm(requireFreshSample: false, trigger: "lockAway") { return }
            enterPostLeaveQuiet()
        case .enterQuiet:
            enterPostLeaveQuiet()
        }
    }

    /// 0.100：进入后台静默，等待系统蓝牙事件（保留原 0.92 字段与文案）。
    private func enterPostLeaveQuiet() {
        postLeaveActiveUntil = nil
        postLeaveQuiet = true
        clearWeakSignalHold()
        awayRebuildArmed = false
        awayRebuildPolicy.reset()
        timeoutRelockRecovery.cancel()
        rearm.reset()
        lastRearmSampleAt = nil
        lastConnRSSIRequestAt = nil
        field.noteProtocol("passiveQuiet", detail: "afterLock")
        append("常驻无感：离开后的活跃窗口结束，进入后台静默，等待系统蓝牙事件")
        refreshRearmStatus()
    }

    /// 0.100：回前台退出后台静默，重开活跃窗口并恢复靠近检测；保留 E29 车辆语义标志（awaitingFreshConnectionAfterLock/freshConnectionAfterLock）。
    private func exitPostLeaveQuietOnForegroundIfNeeded(now: TimeInterval = MonotonicClock.now()) {
        guard PostLeaveQuietPolicy.shouldExitQuietOnForeground(quiet: postLeaveQuiet) else { return }
        postLeaveQuiet = false
        postLeaveActiveUntil = now + Self.postLeaveActiveWindow
        clearWeakSignalHold()
        rearm.reset()
        lastRearmSampleAt = nil
        lastConnRSSIRequestAt = nil
        field.noteProtocol("passiveQuietExit", detail: "foreground")
        append("常驻无感：回前台退出后台静默，恢复靠近检测")
        refreshRearmStatus()
        if linkUp { requestConnectionRSSIIfNeeded(force: true) }
    }

    private func maybeClearDriveGuardIfIdle(now: Date = Date()) {
        guard carInUseGuard, let last = lastCarInUseAt else { return }
        guard now.timeIntervalSince(last) >= Self.driveGuardIdle else { return }
        carInUseGuard = false
        lastCarInUseAt = nil
        field.noteProtocol("passiveDriveGuardEnd", detail: "idle")
        append("常驻无感：行车状态已结束，恢复常规无感检查")
        refreshRearmStatus()
    }

    /// 0.92：只有锁车走远等待重建，或活跃窗口内已判走远等待回程时，才由 1 秒循环加速读 RSSI；行车与静默期不加速。
    private func shouldAccelerateConnectionRSSI(nowUptime: TimeInterval = MonotonicClock.now()) -> Bool {
        if carInUseGuard || postLeaveQuiet { return false }
        if awayRebuildArmed { return true }
        if let until = postLeaveActiveUntil, nowUptime < until, rearm.away { return true }
        return false
    }

    /// 0.91：清零连续失败预算与退避；回到前台、蓝牙恢复或命中车广播时调用。
    private func resetPassiveFailureBudget(reason: String, clearAttempt: Bool = true) {
        guard passiveEnabled else { return }
        completeRuntimeRetries(outcome: "cancelled", reason: reason)
        let had = passiveFailures > 0 || passiveStartRetryAt != nil || passiveBackoffNoticeShown
        passiveFailures = 0
        // 0.98（E54）：只清失败/退避/待执行重试；滚动自动提交预算不在这里清零。
        passiveBackoffNoticeShown = false
        passiveStartRetryAt = nil
        if clearAttempt {
            passiveLastAttemptAt = nil
            passiveSubmittedAt = nil
        }
        if had {
            append("常驻无感：已清零失败计数（\(reason)）")
            if didFinishInit { field.noteProtocol("passiveFailureReset", detail: "reason=\(reason)") }
            recordRuntime("failureReset", detail: "reason=\(reason)")
        }
    }

    // MARK: - 0.98 弱信号证据闸门 / 人工接手截止时间 / 滚动预算

    private func clearWeakSignalHold() {
        weakSignalHoldTimer?.invalidate()
        weakSignalHoldTimer = nil
        weakSignalHoldUntil = nil
        signalGate.clearHold()
    }

    /// 进入弱信号暂停：有活跃窗口时暂停到窗口结束或 20 秒上限；前台无窗口最多 20 秒；后台无窗口不暂停（保留挂起连接作为系统等待）。
    private func beginWeakSignalHold(phase: String) {
        guard !signalGate.holding else { return }
        let now = MonotonicClock.now()
        let holdCap = now + WeakSignalGate.maxHold
        let until: TimeInterval?
        if let activeUntil = postLeaveActiveUntil, activeUntil > now {
            until = min(activeUntil, holdCap)
        } else if !appIsInBackground {
            until = holdCap
        } else {
            until = nil
        }
        guard let holdUntil = until else { return }
        signalGate.beginHold()
        weakSignalHoldUntil = holdUntil
        weakSignalHoldTimer?.invalidate()
        let delay = max(0.1, holdUntil - now)
        weakSignalHoldTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            self?.expireWeakSignalHoldIfNeeded()
        }
        completeRuntimeRetries(outcome: "cancelled", reason: "weakSignalHold")
        append("常驻无感：信号弱，暂停自动连接，等待靠近车辆")
        if didFinishInit { field.noteProtocol("weakSignalHold", detail: "phase=\(phase)") }
        recordRuntime("weakSignalHold", detail: "phase=\(phase)")
    }

    private func expireWeakSignalHoldIfNeeded(now: TimeInterval = MonotonicClock.now()) {
        guard signalGate.holding, let until = weakSignalHoldUntil, now >= until else { return }
        weakSignalHoldTimer?.invalidate()
        weakSignalHoldTimer = nil
        weakSignalHoldUntil = nil
        signalGate.clearHold()
        append("常驻无感：弱信号等待超时，恢复系统挂起连接等待（受滚动预算限制）")
        if didFinishInit { field.noteProtocol("weakSignalExpire", detail: "deadline") }
        recordRuntime("weakSignalExpire", detail: "deadline")
        if passiveEnabled { schedulePassiveResume(reason: "weakSignalExpire") }
    }

    @discardableResult
    private func releaseWeakSignalHoldIfRecovered(now: TimeInterval = MonotonicClock.now()) -> Bool {
        guard signalGate.holding, !postLeaveQuiet, signalGate.shouldReleaseHold(at: now) else { return false }
        clearWeakSignalHold()
        append("常驻无感：信号恢复，继续自动连接")
        if didFinishInit { field.noteProtocol("weakSignalClear", detail: "scan") }
        recordRuntime("weakSignalClear", detail: "scan")
        if passiveEnabled {
            resetPassiveFailureBudget(reason: "signalRecovered", clearAttempt: true)
            schedulePassiveResume(reason: "signalRecovered")
        }
        return true
    }

    private func clearManualTakeoverDeadline() {
        manualTakeoverTimer?.invalidate()
        manualTakeoverTimer = nil
        manualTakeoverWindow = nil
    }

    private func armManualTakeoverDeadline() {
        clearManualTakeoverDeadline()
        let now = MonotonicClock.now()
        let window = ManualTakeoverWindow(startedAt: now)
        manualTakeoverWindow = window
        manualTakeoverTimer = Timer.scheduledTimer(withTimeInterval: max(0.1, window.remaining(at: now)), repeats: false) { [weak self] _ in
            self?.expireManualTakeoverIfNeeded()
        }
    }

    private func manualTakeoverCompleted() -> Bool {
        linkUp && fieldSnap.carAuthNotify?.hasPrefix("成功") == true
    }

    private func expireManualTakeoverIfNeeded(now: TimeInterval = MonotonicClock.now()) {
        guard manualTakeoverActive || manualTakeoverRequested else {
            clearManualTakeoverDeadline()
            return
        }
        if manualTakeoverCompleted() {
            clearManualTakeoverDeadline()
            return
        }
        guard let window = manualTakeoverWindow, window.isExpired(at: now) else { return }
        finishManualTakeover(reason: "timeout")
    }

    @discardableResult
    private func checkManualTakeoverDeadline(now: TimeInterval = MonotonicClock.now()) -> Bool {
        guard manualTakeoverActive || manualTakeoverRequested else { return false }
        if manualTakeoverCompleted() {
            clearManualTakeoverDeadline()
            return false
        }
        guard let window = manualTakeoverWindow, window.isExpired(at: now) else { return false }
        finishManualTakeover(reason: "timeout")
        return true
    }

    /// 0.98（E56）：人工接手超时/主动取消的唯一收尾入口：清理截止时间与标志，取消当前人工连接，再只恢复一次自动常驻。
    private func finishManualTakeover(reason: String) {
        guard manualTakeoverActive || manualTakeoverRequested else {
            clearManualTakeoverDeadline()
            return
        }
        let wasActive = linkUp || connecting
        clearManualTakeoverDeadline()
        manualTakeoverActive = false
        manualTakeoverRequested = false
        manualAttemptInFlight = false
        if wasActive {
            attemptToken += 1
            localDisconnect = true
            suppressIccdFailure = true
            iccd?.disconnect()
            localDisconnect = false
            suppressIccdFailure = false
            connecting = false
            linkUp = false
            authDone = false
        }
        append(reason == "timeout" ? "人工接手超时，已取消并恢复自动常驻" : "已取消人工接手，恢复自动常驻")
        if didFinishInit { field.noteProtocol("manualTakeoverEnd", detail: "reason=\(reason)") }
        recordRuntime("manualTakeoverEnd", detail: "reason=\(reason)")
        if passiveEnabled {
            passiveStatus = "已恢复自动常驻"
            if running {
                restartPassiveRound()
            } else if currentKeyReady, passiveTargetSuffix != nil {
                startPassiveRuntimeIfNeeded(reason: "manualTakeoverEnd")
            }
            schedulePassiveResume(reason: "manualTakeoverEnd")
        }
        refreshRearmStatus()
    }

    /// 0.98（E68）：预算用满时优先保留可用的系统等待（已有挂起连接不动；否则恢复单路广播扫描）；
    /// 静默期/弱信号暂停不额外拉起扫描，并在事件中记录 wait=none 的无等待覆盖。
    private func ensureSystemWaitWhileBudgetLimited() {
        guard !connecting, !linkUp, !conflict, let target = passiveTargetSuffix else { return }
        guard !postLeaveQuiet, !signalGate.holding else { return }
        if scanner?.isScanningActive != true {
            suffix = target
            if scanner?.isRequested == true {
                scanner?.resumeScan()
                if scanner?.isScanningActive != true { scanner?.checkScan() }
            } else {
                scanner?.start(suffix: target)
            }
        }
    }

    /// 当前真正可让系统唤醒的等待来源：scan 需系统确实在扫描；connect 需已提交到 CoreBluetooth（非本地排队）；其余 none。
    private func currentSystemWaitSource() -> String {
        SystemWaitClassifier.source(scanActive: scanner?.isScanningActive == true,
                                    connecting: connecting,
                                    linkUp: linkUp,
                                    stage: iccd?.connectStage ?? .idle)
    }

    private func currentLocalQueueFlag() -> Int {
        guard connecting, let stage = iccd?.connectStage else { return 0 }
        return stage.isLocallyQueued ? 1 : 0
    }

    private func enterAutoBudgetLimited(reason: String) {
        let now = MonotonicClock.now()
        ensureSystemWaitWhileBudgetLimited()
        let wait = currentSystemWaitSource()
        let queue = currentLocalQueueFlag()
        if !autoBudgetWaitCoverage.isActive {
            autoBudgetWaitCoverage.begin(at: now, source: wait)
            recordRuntime("autoBudgetLimited", detail: "reason=\(reason) wait=\(wait) queue=\(queue) limit=\(autoSubmitBudget.limit)")
            if didFinishInit { field.noteProtocol("autoBudgetLimit", detail: "reason=\(reason) wait=\(wait) queue=\(queue) limit=\(autoSubmitBudget.limit)") }
        } else if autoBudgetWaitCoverage.update(at: now, source: wait) {
            recordRuntime("autoBudgetWaitChange", detail: "to=\(wait) queue=\(currentLocalQueueFlag())")
        }
        if !autoBudgetLimitLogged {
            autoBudgetLimitLogged = true
            append("常驻无感：自动重连已达滚动窗口上限（60 秒内 \(autoSubmitBudget.limit) 次），保留等待=\(wait)，等待蓝牙事件/回前台或人工接手")
        }
        setPassiveStatus(wait == "none"
                         ? "恢复受限：自动重连已达滚动窗口上限，当前无系统等待，等待回前台或人工接手"
                         : "恢复受限：自动重连已达滚动窗口上限，等待系统蓝牙事件或回前台")
    }

    /// 仅结束受限区间并记录按来源拆分的覆盖时长；reason 区分额度回补(quotaRegained)/实际提交(recovered)/人工/停止，不把额度回补当连接恢复。
    private func noteAutoBudgetCoverageIfNeeded(reason: String) {
        guard autoBudgetWaitCoverage.isActive else { return }
        let now = MonotonicClock.now()
        let wait = currentSystemWaitSource()
        if autoBudgetWaitCoverage.update(at: now, source: wait) {
            recordRuntime("autoBudgetWaitChange", detail: "to=\(wait) queue=\(currentLocalQueueFlag())")
        }
        guard let summary = autoBudgetWaitCoverage.finish(at: now) else { return }
        let total = Int(summary.total.rounded())
        let none = Int(summary.none.rounded())
        let scan = Int(summary.scan.rounded())
        let connect = Int(summary.connect.rounded())
        recordRuntime("autoBudgetCoverage", detail: "reason=\(reason) limited=\(total) none=\(none) scan=\(scan) connect=\(connect) last=\(wait)")
        if didFinishInit {
            field.noteProtocol("autoBudgetCoverage", detail: "reason=\(reason) limited=\(total) none=\(none) scan=\(scan) connect=\(connect)")
        }
    }

    private func recordAutoSubmitIfNeeded(stage: ConnectionAttemptStage) {
        guard stage == .waitingSystem, passiveEnabled,
              !manualTakeoverActive, !manualTakeoverRequested else { return }
        let now = MonotonicClock.now()
        noteAutoBudgetCoverageIfNeeded(reason: "recovered")
        let shadowAllowed = autoSubmitShadowBudget.allows(at: now)
        let shadowCountBefore = autoSubmitShadowBudget.recentCount(at: now)
        autoSubmitBudget.record(at: now)
        autoSubmitShadowBudget.record(at: now)
        autoBudgetLimitLogged = false
        parkingTracker.recordAutoSubmit(at: parkingNow())
        persistParkingCycles()
        let activeCount = autoSubmitBudget.recentCount(at: now)
        recordRuntime("autoBudgetDecision",
                      detail: "submit=1 active=allow count=\(activeCount)/\(autoSubmitBudget.limit) shadow=\(shadowAllowed ? "allow" : "block") shadowCount=\(shadowCountBefore + 1)/\(autoSubmitShadowBudget.limit)")
        if !shadowAllowed {
            recordRuntime("autoBudgetShadowBlock",
                          detail: "limit=\(autoSubmitShadowBudget.limit) window=\(Int(autoSubmitShadowBudget.window))")
        }
    }

    /// 0.91：认证成功且 FFFD 广播已启动时立即记为本次连接已就绪并清零失败计数；
    /// 不依赖 0.4 秒被动循环或 60 秒稳定计时，避免刚连上就掉线被误算成失败。
    @discardableResult
    private func markPassiveBusinessReadyIfNeeded() -> Bool {
        let ready = linkUp && fieldSnap.carAuthNotify?.hasPrefix("成功") == true && connectionRangingStarted
        guard ready else { return false }
        if !passiveLinkBusinessReady {
            passiveLinkBusinessReady = true
            if restoreRecoveryPending {
                restoreRecoveryPending = false
                recordRuntime("restoreComplete", detail: "ready")
            }
            recordRuntime("ready")
            resetPassiveFailureBudget(reason: "ready")
        }
        return true
    }

    /// 0.91：只统计真正未就绪的失败，不再把“发起过连接”本身算作失败，也不会因 3 次失败停用常驻。
    @discardableResult
    private func recordPassiveFailure(reason: String) -> Int {
        passiveFailures = min(passiveFailures + 1, 999)
        // 0.98（E69）：失败时间仅作退避基准，不覆盖 passiveSubmittedAt 的实际提交时间。
        passiveLastAttemptAt = Date()
        passiveConnectedAt = nil
        passiveBackoffNoticeShown = false
        if didFinishInit { field.noteProtocol("passiveAttemptFailed", detail: "n=\(passiveFailures)") }
        append("常驻无感：连接未就绪（连续第 \(passiveFailures) 次，\(reason)），不会停止常驻")
        return passiveFailures
    }

    /// 0.91：断开/失败后不必等 0.4 秒循环；下一次主线程轮转立即重建新轮或挂起连接。
    private func schedulePassiveResume(reason: String) {
        guard passiveEnabled, currentKeyReady, passiveTargetSuffix != nil else { return }
        passiveResumeToken += 1
        let token = passiveResumeToken
        Task { @MainActor [weak self] in
            guard let self, self.passiveEnabled, self.passiveResumeToken == token else { return }
            self.passiveTick()
        }
    }

    /// 0.94：后台被 iOS 挂起时 0.4 秒循环与退避计时不会继续跑；连接失败后若不再挂起一个
    /// `connect(peripheralID:)`，用户回到车旁时也没有蓝牙事件唤醒。这里重开一轮并立即重新挂起连接，
    /// 等待车辆出现交给 CoreBluetooth 完成，不占 CPU；60 秒内限 4 次，避免连续快速失败时在后台打转。
    private func rearmBackgroundPendingConnectIfNeeded(reason: String) {
        guard passiveEnabled, appIsInBackground, currentKeyReady, knownPeripheralID != nil,
              !linkUp, !connecting, !autoRearmDisconnecting, !conflict,
              !bluetoothWasUnavailable, !manualTakeoverActive, !manualTakeoverRequested else { return }
        // 0.98：弱信号暂停只在有活跃窗口/前台证据时生效；静默期仍保留挂起连接这一系统等待手段。
        if signalGate.holding, !postLeaveQuiet { return }
        let now = MonotonicClock.now()
        // 0.98（E54）：立即重挂与普通重试共用同一滚动预算；只检查、不预扣，实际提交在 handleConnectStage(.waitingSystem) 计数。
        guard autoSubmitBudget.allows(at: now) else {
            enterAutoBudgetLimited(reason: "backgroundRearm")
            if restoreRecoveryPending {
                restoreRecoveryPending = false
                recordRuntime("restoreFailed", detail: "autoBudget")
            }
            return
        }
        let nextOrdinal = autoSubmitBudget.recentCount(at: now) + 1
        if running {
            restartPassiveRound()
        } else {
            startPassiveRuntimeIfNeeded(reason: reason)
        }
        guard running, !linkUp, !connecting, !fieldSnap.ended else { return }
        // 绕过退避：真正的等待由 CoreBluetooth 的挂起连接完成；失败计数保留给回前台后的健康与退避使用。
        passiveLastAttemptAt = nil
        passiveStartRetryAt = nil
        append("常驻无感：后台重新挂起连接（\(reason)）")
        if didFinishInit {
            field.noteProtocol("passiveBackgroundRearm", detail: "reason=\(reason) n=\(nextOrdinal)")
        }
        recordRuntime("rearm", detail: "reason=\(reason) n=\(nextOrdinal)")
        passiveTick()
    }

    /// 0.88（E20/E22）：常驻健康检查。循环任务丢失/取消就重建；不重复启动定时器。
    /// 0.98（E69）：回前台清零失败退避并恢复循环；正常远端挂起等待或服务初始化不按 8 秒被重建打断。
    func passiveHealthCheck(reason: String) {
        guard passiveEnabled else { return }
        if reason == "foreground" {
            // 0.93/0.98（E69）：回前台只清失败/退避并恢复循环；正常远端挂起等待或已开始的服务初始化不因 8 秒被重建打断。
            resetPassiveFailureBudget(reason: "foreground", clearAttempt: false)
            if !connecting { passiveLastAttemptAt = nil }
        }
        guard currentKeyReady, passiveTargetSuffix != nil else { return }
        if passiveLoopTask == nil || !passiveLoopAlive {
            passiveLoopRestarts += 1
            passiveLoopTask = nil
            passiveLoopToken = nil
            append("常驻健康：循环任务不在运行，已重启（第 \(passiveLoopRestarts) 次）")
            if didFinishInit { field.noteProtocol("passiveLoopRestart", detail: "n=\(passiveLoopRestarts) reason=\(reason)") }
            ensurePassiveLoop()
        }
        if !running {
            startPassiveRuntimeIfNeeded(reason: "health")
        } else {
            ensurePassiveLoop()
        }
        if reason == "foreground" { passiveTick() }
    }

    private func setPassiveStatus(_ text: String) {
        if passiveStatus != text { passiveStatus = text }
    }

    private func passiveTick() {
        guard passiveEnabled else { return }
        guard currentKeyReady else { setPassiveStatus("等待钥匙就绪"); return }
        guard passiveTargetSuffix != nil else { setPassiveStatus("需先确认一次本车"); return }
        if !running {
            startPassiveRuntimeIfNeeded(reason: "loop")
            if running { passiveTick() }
            return
        }
        if checkManualTakeoverDeadline() { return }
        let now = Date()
        lastPassiveTickAt = now
        do {
            let mono = MonotonicClock.now()
            // E76：扫描、系统挂起等待、实际连接分别独立累计；扫描与挂起可重叠，不互相挤占。
            let link = linkUp
            let suspend = !link && SystemWaitClassifier.source(scanActive: false, connecting: connecting,
                                                               linkUp: linkUp,
                                                               stage: iccd?.connectStage ?? .idle) == "connect"
            parkingTracker.setObservation(scanActive: scanner?.isScanningActive == true,
                                          suspendActive: suspend,
                                          connected: link,
                                          at: mono)
            // E73：只记录观测时长与任务计数；不改变任何等待/重连判断。
            accrueShadowObservation(at: mono)
            persistPassiveShadow()
        }
        if autoBudgetWaitCoverage.isActive, autoSubmitBudget.allows(at: MonotonicClock.now()) {
            // 额度回补只结束受限计时并记录覆盖，不表示连接已恢复；实际恢复仍看后续真实提交/回调。
            noteAutoBudgetCoverageIfNeeded(reason: "quotaRegained")
        }
        if autoBudgetLimitLogged, autoSubmitBudget.allows(at: MonotonicClock.now()) {
            autoBudgetLimitLogged = false
        }
        if autoBudgetWaitCoverage.isActive {
            let src = currentSystemWaitSource()
            if autoBudgetWaitCoverage.update(at: MonotonicClock.now(), source: src) {
                recordRuntime("autoBudgetWaitChange", detail: "to=\(src) queue=\(currentLocalQueueFlag())")
            }
        }
        if bluetoothWasUnavailable {
            passiveConnectedAt = nil
            setPassiveStatus("蓝牙不可用，等待恢复")
            return
        }
        if passiveNeedsFreshRound {
            passiveNeedsFreshRound = false
            if running && !linkUp && !connecting {
                guard manualTakeoverActive || manualTakeoverRequested || autoSubmitBudget.allows(at: MonotonicClock.now()) else {
                    enterAutoBudgetLimited(reason: "needsFreshRound")
                    return
                }
                append("常驻无感：蓝牙恢复，重建本轮并挂起连接")
                restartPassiveRound()
                passiveTick()
                return
            }
        }
        maybeEnterPostLeaveQuiet()
        maybeClearDriveGuardIfIdle(now: now)
        // 0.98（E53）：弱信号暂停只在有证据/窗口期间生效，到截止时间自动退出；恢复要求 2 个 ≥ -80 dBm 的新广播样本。
        if signalGate.holding, !postLeaveQuiet, !manualTakeoverRequested, !linkUp, !connecting {
            expireWeakSignalHoldIfNeeded()
            if signalGate.holding {
                if let target = passiveTargetSuffix, !conflict {
                    suffix = target
                    if scanner?.isScanningActive != true {
                        if scanner?.isRequested == true {
                            scanner?.resumeScan()
                            if scanner?.isScanningActive != true { scanner?.checkScan() }
                        } else {
                            scanner?.start(suffix: target)
                        }
                    }
                }
                setPassiveStatus("信号弱，等待靠近车辆（自动连接暂停中）")
                return
            }
        }
        // 0.88：只有车端认证成功且测距广播已启动才算业务就绪；仅链路 connected 不重置失败。
        let businessReady = markPassiveBusinessReadyIfNeeded()
        if businessReady {
            // 0.92：稳定连接只随约 2 秒心跳读 RSSI；只有短暂活跃窗口内才加速到 1 秒，静默/行车时不加速。
            if shouldAccelerateConnectionRSSI() { requestConnectionRSSIIfNeeded() }
            // 0.93：链路存在、事件新鲜、业务稳定分开统计；车端事件超时期间不累计稳定时间、不重置自动重连计数。
            let eventStale: Bool
            if let frame = lastCarFrameAt {
                eventStale = now.timeIntervalSince(frame) > 15
            } else {
                eventStale = true
            }
            if eventStale {
                passiveConnectedAt = nil
                if !passiveStaleNoticeShown {
                    passiveStaleNoticeShown = true
                    append("常驻健康：已连接但超过 15 秒无车端帧，标记为超时")
                    field.noteProtocol("passiveStaleLink", detail: "noFrame>15s")
                }
            } else {
                passiveStaleNoticeShown = false
                if passiveConnectedAt == nil { passiveConnectedAt = now }
                if let connected = passiveConnectedAt,
                   PassivePolicy.shouldResetFailures(linkUp: true, eventFresh: true,
                                                     stableSeconds: now.timeIntervalSince(connected)) {
                    // 0.87：常驻稳定连接满 60 秒视为新周期，重置本轮自动重连计数，避免日常多次走远后触顶 12 次。
                    autoRearmCount = 0
                }
            }
        } else {
            passiveConnectedAt = nil
        }
        if fieldSnap.ended {
            // 0.98（E54）：立即重挂与普通重试共用同一滚动预算；预算不足时明确显示受限，不再从普通重启分支绕过。
            guard manualTakeoverActive || manualTakeoverRequested || autoSubmitBudget.allows(at: MonotonicClock.now()) else {
                enterAutoBudgetLimited(reason: "ended")
                return
            }
            // 0.94：后台挂起时不能靠 0.4 秒循环等退避到期；先直接重挂已知车辆的挂起连接。
            if appIsInBackground {
                rearmBackgroundPendingConnectIfNeeded(reason: "tick")
                if !fieldSnap.ended { return }
                // 后台且不在可重挂条件（例如无已知标识/静默/暂停）时，不再走普通重启绕过预算或系统等待。
                if !postLeaveQuiet, signalGate.holding { return }
            }
            let since = passiveLastAttemptAt.map { now.timeIntervalSince($0) }
            if PassivePolicy.canRestartRound(passiveEnabled: passiveEnabled, running: running, ended: fieldSnap.ended,
                                             keyReady: currentKeyReady, failures: passiveFailures,
                                             secondsSinceLastAttempt: since) {
                restartPassiveRound()
                passiveTick()
            } else {
                let wait = PassivePolicy.backoffDelay(afterFailures: max(1, passiveFailures))
                notePassiveBackoff(wait: wait)
            }
            return
        }
        if linkUp {
            if manualTakeoverActive {
                if fieldSnap.carAuthNotify?.hasPrefix("成功") == true {
                    clearManualTakeoverDeadline()
                    setPassiveStatus("人工接手：已连接，可手动解锁/上锁一次")
                } else {
                    setPassiveStatus("人工接手：已连接，等待车端认证")
                }
                return
            }
            if fieldSnap.carAuthNotify?.hasPrefix("成功") != true {
                setPassiveStatus("已连接（等待车端认证）")
            } else if !connectionRangingStarted {
                setPassiveStatus("已连接（等待测距广播）")
            } else if postLeaveQuiet {
                setPassiveStatus("已静默，等待系统蓝牙事件")
            } else if let frame = lastCarFrameAt, now.timeIntervalSince(frame) > 15 {
                setPassiveStatus("已连接（车端事件超时）")
            } else {
                setPassiveStatus("已连接（无感就绪）")
            }
            return
        }
        if connecting {
            let stage = iccd?.connectStage ?? .idle
            switch stage {
            case .waitingBluetooth: setPassiveStatus("等待系统蓝牙就绪")
            case .waitingCancel: setPassiveStatus("等待旧连接取消…")
            case .waitingSystem: setPassiveStatus("等待系统蓝牙连接")
            case .systemConnected, .serviceInit: setPassiveStatus("正在初始化服务…")
            default: setPassiveStatus("连接中")
            }
            return
        }
        if autoRearmDisconnecting {
            setPassiveStatus("正在重连")
            return
        }
        let hasKnown = knownPeripheralID != nil
        let shouldFallbackScan = !hasKnown || passiveFailures > 0
        if shouldFallbackScan, !conflict, scanner?.isScanningActive != true, let target = passiveTargetSuffix {
            // 0.90 低功耗：有已知外设且未失败时只用挂起连接不扫描；无已知外设或挂起连接失败后才恢复广播扫描。
            append("常驻无感：恢复广播扫描（无已知车辆标识或挂起连接失败）")
            suffix = target
            if scanner?.isRequested == true {
                scanner?.resumeScan()
                if scanner?.isScanningActive != true { scanner?.checkScan() }
            } else {
                scanner?.start(suffix: target)
            }
        }
        let fresh = !conflict && targetFresh && ScanPolicy.fresh(now.timeIntervalSince(lastSeen))
        if let retry = passiveStartRetryAt, now < retry, !manualTakeoverRequested {
            setPassiveStatus(hasKnown ? "等待车辆蓝牙" : "扫描中")
            return
        }
        if !manualTakeoverActive, !manualTakeoverRequested, !autoSubmitBudget.allows(at: MonotonicClock.now()) {
            enterAutoBudgetLimited(reason: "connect")
            return
        }
        let sinceAttempt = passiveLastAttemptAt.map { now.timeIntervalSince($0) }
        let canConnectByScan = fresh && targetPeripheral != nil && canConnectIccd
        let canConnectByKnown = hasKnown && iccd != nil && !armed && !probing && !conflict && !fieldSnap.ended
        let policyFresh = fresh || hasKnown
        let policySeenAge = fresh ? now.timeIntervalSince(lastSeen) : 0
        if PassivePolicy.shouldConnect(passiveEnabled: passiveEnabled, running: running, ended: fieldSnap.ended,
                                       linkUp: linkUp, connecting: connecting, keyReady: currentKeyReady,
                                       targetFresh: policyFresh, lastSeenAge: policySeenAge,
                                       failures: passiveFailures, secondsSinceLastAttempt: sinceAttempt),
           canConnectByScan || canConnectByKnown {
            let scanAttempt = canConnectByScan
            if scanAttempt {
                append("常驻无感：命中本车广播，自动连接 ICCE")
            } else {
                append("常驻无感：按已知车辆蓝牙标识发起挂起连接")
            }
            let failuresBefore = passiveFailures
            let outcome = scanAttempt ? startIccdConnect() : connectIccdByKnownPeripheral()
            switch outcome {
            case .rejected:
                if manualTakeoverRequested {
                    // 0.98：人工接手时没有新鲜广播/已知外设，保持等待，不用自动退避计时。
                    setPassiveStatus("人工接手：等待本车广播")
                } else {
                    // 0.88：请求未受理不消耗失败次数；短暂退避避免每 0.4 秒重复拒绝刷日志。
                    field.noteProtocol("passiveConnectRejected", detail: "source=\(scanAttempt ? "scan" : "knownCar")")
                    passiveStartRetryAt = now.addingTimeInterval(2)
                    setPassiveStatus(scanAttempt ? "已命中本车，连接暂未受理" : (hasKnown ? "等待车辆蓝牙" : "扫描中"))
                }
            case .queued(let stage):
                // 0.97 后续（E50）：本地等待蓝牙初始化/旧连接取消时，不冒充已向系统提交或已执行重试。
                passiveStartRetryAt = nil
                manualTakeoverRequested = false
                field.noteProtocol("passiveConnectQueued", detail: "stage=\(stage)")
                recordRuntime("connectQueued", detail: "stage=\(stage)")
                setPassiveStatus(stage == ConnectionAttemptStage.waitingCancel.rawValue ? "等待旧连接取消…" : "等待系统蓝牙就绪")
                refreshRearmStatus()
            case .started:
                // 0.91：受理只表示发出/挂起；失败在回调里计数，成功就绪后立即清零，不再按“发起次数”累计 3 次停用。
                passiveStartRetryAt = nil
                manualTakeoverRequested = false
                field.noteProtocol("passiveConnectAttempt", detail: "n=\(passiveFailures + 1)")
                setPassiveStatus(manualTakeoverActive ? "人工接手：正在连接" : "连接中")
                refreshRearmStatus()
            case .failedToStart:
                passiveStartRetryAt = nil
                manualTakeoverRequested = false
                manualTakeoverActive = false
                manualAttemptInFlight = false
                clearManualTakeoverDeadline()
                field.noteProtocol("passiveConnectAttempt", detail: "n=\(passiveFailures + 1)")
                // 若 connect 内部已经回调过 onFailure（已计数），这里不重复计；否则补记一次发起失败。
                if passiveFailures == failuresBefore { _ = recordPassiveFailure(reason: "发起失败") }
                setPassiveStatus("连接发起失败，稍后自动重试")
                refreshRearmStatus()
            }
        } else {
            setPassiveStatus(manualTakeoverRequested
                             ? "人工接手：等待本车广播"
                             : (conflict ? "标识冲突，暂停" : (fresh ? "已命中本车，准备连接" : (hasKnown ? "等待车辆蓝牙" : "扫描中"))))
        }
    }

    private func notePassiveBackoff(wait: TimeInterval) {
        setPassiveStatus("等待自动重试（连续失败 \(passiveFailures) 次，约 \(Int(wait)) 秒后）")
        guard !passiveBackoffNoticeShown else { return }
        passiveBackoffNoticeShown = true
        append("常驻无感：连接暂时失败，\(Int(wait)) 秒后自动重试（不会停止常驻）")
        field.noteProtocol("passiveBackoff", detail: "failures=\(passiveFailures) wait=\(Int(wait))")
        planRuntimeRetry(wait: wait)
        recordRuntime("backoff", detail: "failures=\(passiveFailures)", plannedDelay: wait)
    }

    private func restartPassiveRound() {
        guard passiveEnabled else { return }
        // 0.98（E65）：内部重建标志必须贯穿停止与启动两个 toggle，并覆盖提前返回；启动 toggle 才不会清掉排队/停车观察状态。
        passiveInternalRestart = true
        defer { passiveInternalRestart = false }
        if running { toggle() }
        passiveConnectedAt = nil
        guard passiveEnabled, !running, currentKeyReady, let target = passiveTargetSuffix else { return }
        suffix = target
        toggle()
        if running {
            field.noteProtocol("passiveRestart", detail: "failures=\(passiveFailures)")
            append("常驻无感：重建扫描轮（连续失败 \(passiveFailures) 次）")
        }
    }

    private func persistKeyVault() {
        guard stage == .ready, currentKeyReady, let key = handshake else { return }
        let material = key.keyMaterial
        var profileFields: [String: [String: String]]?
        if !calibrationProfiles.isEmpty {
            var d: [String: [String: String]] = [:]
            for (level, info) in calibrationProfiles {
                if let f = info.vaultFields { d[String(level)] = f }
            }
            profileFields = d.isEmpty ? nil : d
        }
        KeyVault.save(KeyVault.Record(userId: api.session.userId ?? "", vin: loadedKeyVin, keyId: loadedKeyId,
                                      ks: material.ks, kr: material.kr,
                                      calibrationModelToken: calibrationModelToken,
                                      auxiliaryInfo: auxiliaryInfo?.vaultFields,
                                      calibrationProfiles: profileFields))
    }

    private func restoreKeyVaultIfPossible() {
        guard stage == .ready, normalizedVIN.count == 17, !api.session.keyId.isEmpty,
              let record = KeyVault.load(),
              record.userId == (api.session.userId ?? ""),
              record.vin.uppercased() == normalizedVIN,
              record.keyId == api.session.keyId,
              !record.ks.isEmpty, !record.kr.isEmpty else { return }
        let key = IccdHandshake(ksHex: record.ks, keyId: record.keyId, krHex: record.kr)
        rememberLoadedKey(key, keyId: record.keyId, vin: normalizedVIN, persist: false)
        if let aux = AuxiliaryInfo.fromVaultFields(record.auxiliaryInfo) {
            auxiliaryInfo = aux
            calibrationModelToken = record.calibrationModelToken
            if aux.mobileTerminalReady { calibratedKeyId = record.keyId }
        }
        if let stored = record.calibrationProfiles {
            var restoredProfiles: [Int: AuxiliaryInfo] = [:]
            for (key, value) in stored {
                guard let level = Int(key), (1...5).contains(level),
                      let info = AuxiliaryInfo.fromVaultFields(value) else { continue }
                restoredProfiles[level] = info
            }
            if !restoredProfiles.isEmpty {
                calibrationProfiles = restoredProfiles
                if let chosen = restoredProfiles[sensitivityLevel], chosen.mobileTerminalReady {
                    auxiliaryInfo = chosen
                    calibratedKeyId = record.keyId
                }
            }
        }
        append("已从本机安全存储恢复钥匙与标定资料（不联网；车辆未确认）")
    }

    /// 0.90：原厂 5 档感应距离标定（1 最近…5 最远）。切换后立即更新 80/10 个性化资料（若已连接），下次连接按新档位回 02/06。
    func setSensitivityLevel(_ level: Int) {
        guard (1...5).contains(level) else { return }
        sensitivityLevel = level
        UserDefaults.standard.set(level, forKey: Self.sensitivityLevelKey)
        if let profile = calibrationProfiles[level], profile.mobileTerminalReady {
            auxiliaryInfo = profile
            persistKeyVault()
            append("感应距离档位已切换：\(Self.sensitivityLabel(level))（\(level)/5）")
            if didFinishInit { field.noteProtocol("sensitivityLevelChanged", detail: "level=\(level)") }
            if linkUp, fieldSnap.carAuthNotify?.hasPrefix("成功") == true, iccd != nil {
                personalizedSentForConnection = false
                sendPersonalizedIfPossible()
            }
        } else {
            append("感应距离档位已选为 \(Self.sensitivityLabel(level))（\(level)/5）；本机暂无该档标定资料，联网刷新标定后生效")
            if currentKeyReady, calibrationTask == nil, !loadedKeyVin.isEmpty, !loadedKeyId.isEmpty {
                startCalibrationFetch(vin: loadedKeyVin, keyId: loadedKeyId, base: auxiliaryInfo, session: api)
            }
        }
    }

    var sensitivityProfileStatusText: String {
        if let p = calibrationProfiles[sensitivityLevel], p.mobileTerminalReady { return "本机已有该档标定资料" }
        if calibrationProfiles.isEmpty { return "本机未缓存 5 档标定，切换时会联网获取" }
        return "缺少该档资料，将使用默认档"
    }

    private func sendPersonalizedIfPossible() {
        guard linkUp, !personalizedSentForConnection, let iccd else { return }
        let bits = auxiliaryInfo?.personalizedDataText ?? AuxiliaryInfo.defaultPersonalizedData
        guard let cmd = IccdCommands.personalizedRequest(bits) else {
            append("个性化设置参数无效，未发送（80/10）")
            field.noteProtocol("personalizedFailed", detail: "cmd=80/10")
            return
        }
        personalizedSentForConnection = true
        do {
            try iccd.send(msgId: cmd.msgId, cmdId: cmd.cmdId, tlv: cmd.tlv,
                          encrypted: cmd.encrypted, isRequest: cmd.isRequest, isAsync: cmd.isAsync)
            append("已上报官方个性化设置（80/10）")
            field.noteProtocol("personalizedSent", detail: "cmd=80/10")
        } catch {
            personalizedSentForConnection = false
            append("个性化设置发送失败 错误码 \((error as NSError).code)")
            field.noteProtocol("personalizedFailed", detail: "cmd=80/10")
        }
    }

    // MARK: - 后台蓝牙扫描 + Live Activity

    func toggle() {
        autoConnectTask?.cancel()
        autoConnectTask = nil
        // E71/E72/E80：每轮换新的影子会话；停止/换轮前截断观察窗并结算本周期摘要，旧轮趋势/观察样本不继承。
        let toggleMono = MonotonicClock.now()
        if running {
            shadowAdapter.stopObservation(at: toggleMono)
            flushShadowCycleDigestNow()
            persistPassiveShadow(force: true)
        }
        currentRKEActionID = nil
        shadowSession += 1
        shadowAdapter.startSession(shadowSession)
        motionSampleGate.reset()
        if running {
            if passiveEnabled && !passiveInternalRestart {
                markPassiveDisabled(reason: "userStop")
            }
            let notifyVehicle = noteBleDisconnectAppStatus()
            rearmGeneration += 1
            rearm.reset()
            carInUseGuard = false
            lastCarInUseAt = nil
            lastHeartbeatByte14 = nil
            autoRearmDisconnecting = false
            lastConnRSSIRequestAt = nil
            lastConnRSSILogAt = .distantPast
            connectionRangingStarted = false
            autoRearmCount = 0
            passiveLinkBusinessReady = false
            passiveResumeToken += 1
            if !passiveInternalRestart {
                signalGate.resetAll()
                clearWeakSignalHold()
                manualTakeoverRequested = false
                manualTakeoverActive = false
                manualAttemptInFlight = false
                clearManualTakeoverDeadline()
                clearPostLeaveState()
            }
            awayRebuildArmed = false
            awayRebuildPolicy.reset()
            timeoutRelockRecovery.cancel()
            connectionUnlockedOnce = false
            connectionUnlockedAt = nil
            connectionSawCarInUse = false
            lastCarStatusLockNotifyAt = nil
            cancelProbe()
            resumeScan = false
            manual = false
            append("本轮目标广播 \(hits) 次，附近名称 \(candidates.count) 个")
            cancelSample()
            expiry?.cancel()
            expiry = nil
            observationGeneration += 1
            attemptToken += 1
            localDisconnect = true
            suppressIccdFailure = true
            connecting = false
            authFailed = false
            authDone = false
            linkUp = false
            targetFresh = false
            computedPairingCode = nil
            targetManufacturerData = nil
            if passiveInternalRestart {
                // 0.88：常驻内部重建轮（失败恢复/蓝牙恢复）不是用户停止，不写“用户已停止”。
                if !fieldSnap.ended { field.userCancelledConnection() }
            } else {
                field.userStop()
            }
            iccd?.disconnect(notifyingVehicle: notifyVehicle)
            localDisconnect = false
            scanner?.stop()
            targetPeripheral = nil
            candidates.removeAll()
            candidateEpoch += 1
            // 0.95（E33）：常驻内部重建轮保留同一个 Live Activity，避免后台结束再新建时反复失败。
            if let a = activity, !passiveInternalRestart {
                Task { await a.end(nil, dismissalPolicy: .immediate) }
                activity = nil
                deferredLiveActivityStart = false
            }
            running = false
            stateText = "已停止"
            stopMotionReporting()
            refreshRearmStatus()
            archive()
        } else {
            guard let value = ScanPolicy.suffix(suffix) else {
                return append("请输入 12 位英文、数字或可见 ASCII 字符，或留空浏览")
            }
            if hasSnapshot || !results.isEmpty {
                results.removeAll()
            }
            authDone = false
            authFailed = false
            connecting = false
            linkUp = false
            targetFresh = false
            everSawTarget = false
            observed = nil
            conflict = false
            attemptToken += 1
            localDisconnect = false
            suppressIccdFailure = false
            observationGeneration += 1
            bluetoothWasUnavailable = false
            band = nil
            link = "自动连接关闭"
            clearRoute()
            events = []
            track = []
            lastTrack = .distantPast
            hasSnapshot = false
            started = Date()
            // 0.94：常驻内部重建轮在后台也会走这里；不能用 false/nil 冲掉真实后台状态，
            // 否则后台失败后重挂挂起连接的判断和“后台空窗”记录都会失真。
            if UIApplication.shared.applicationState == .background {
                if !inBackground { inBackground = true }
                if backgroundStart == nil { backgroundStart = MonotonicClock.now() }
            }
            backgroundTotal = 0
            backgroundSeconds = 0
            suffix = value
            hits = 0
            lastSeen = .distantPast
            lastCandidateLog = .distantPast
            lastRawRssiAt = .distantPast
            targetPeripheral = nil
            targetManufacturerData = nil
            computedPairingCode = nil
            lastUpdate = .distantPast
            candidateEpoch += 1
            if scanner == nil {
                scanner = BlePresenceScanner(
                    onLog: { [weak self] line in self?.append(line) },
                    onTargetSeen: { [weak self] peripheral, _, rssi, manufacturer in
                        self?.receive(peripheral, rssi: rssi, manufacturerData: manufacturer)
                    }
                )
            }
            if iccd == nil {
                let client = IccdBleClient(onLog: { [weak self] line in self?.append(line) })
                client.keyProvider = keySession
                client.onNotifyDiag = { [weak self] event, token in self?.field.noteNotify(event, roundToken: token) }
                client.onRestoreState = { [weak self] ids in self?.handleIccdRestoreState(peripheralIDs: ids) }
                client.onConnectStage = { [weak self] stage in self?.handleConnectStage(stage) }
                client.onPairingCodeHint = { [weak self] in self?.refreshPairingCode() }
                client.onRawDiag = { [weak self] line in self?.recordRawDiag(line) }
                client.onConnectionRSSI = { [weak self] rssi in self?.handleConnectionRSSI(rssi) }
                client.onLinkChange = { [weak self] up in
                    guard let self else { return }
                    self.linkUp = up
                    self.personalizedSentForConnection = false
                    self.carInUseGuard = false
                    self.lastCarInUseAt = nil
                    self.lastHeartbeatByte14 = nil
                    self.rearm.reset()
                    self.lastRearmSampleAt = nil
                    self.lastConnRSSIRequestAt = nil
                    self.lastCarFrameAt = nil
                    self.lastConnRSSIAt = nil
                    self.passiveStaleNoticeShown = false
                    self.connectionRangingStarted = false
                    self.lastAppStatusAt = nil
                    self.lastAppStatusValue = nil
                    if up {
                        self.passiveLinkBusinessReady = false
                        self.connectionUnlockedOnce = false
                        self.connectionUnlockedAt = nil
                        self.connectionSawCarInUse = false
                        self.lastCarStatusLockNotifyAt = nil
                        self.clearWeakSignalHold()
                        self.signalGate.resetConnectionSamples()
                        self.signalGate.resetScanSamples()
                        self.manualTakeoverRequested = false
                        self.awayRebuildArmed = false
                        self.awayRebuildPolicy.reset()
                        self.timeoutRelockRecovery.cancel()
                        // 0.92：新连接退出后台静默；若这是锁车后的新连接，重新起算 2 分钟活跃窗口，到期再静默。
                        self.postLeaveQuiet = false
                        if self.awaitingFreshConnectionAfterLock {
                            self.awaitingFreshConnectionAfterLock = false
                            self.freshConnectionAfterLock = true
                            // 新连接建立后重新起算 2 分钟活跃窗口：锁车走远重建或挂起连接晚到都不会一回来就立刻静默。
                            self.notePostLeaveActiveWindow()
                        }
                        if let identifier = self.iccd?.peripheralIdentifier { self.rememberKnownPeripheral(identifier) }
                        // 0.90 低功耗：链路建立后暂停广播扫描（保留蓝牙状态回调）；靠近/返回用已连接 RSSI 与已知外设挂起连接。
                        self.scanner?.suspendScan()
                        self.connecting = false
                        self.rkeStatus = "未测试"
                        self.rkeBusy = false
                        self.rkeActionUsed = false
                        self.rangingAdvertiseStatus = "未开始"
                        self.appStatusText = "等待车端认证成功后上报"
                        self.field.linkReady()
                        if self.manualTakeoverActive {
                            self.append("人工接手：已连接，等待车端认证后可手动解锁/上锁一次")
                        }
                        self.requestConnectionRSSIIfNeeded(force: true)
                    } else {
                        self.connecting = false
                        self.passiveConnectedAt = nil
                        self.authDone = false
                        if self.manualTakeoverActive || self.manualTakeoverRequested || self.manualAttemptInFlight {
                            self.manualTakeoverActive = false
                            self.manualTakeoverRequested = false
                            // manualAttemptInFlight 留给随后的 handleIccdFailure 记账：人工失败不增加自动退避计数，处置后再清。
                            self.clearManualTakeoverDeadline()
                            self.append("人工接手连接已断开，自动常驻恢复接管")
                        }
                        self.connectionUnlockedOnce = false
                        self.connectionUnlockedAt = nil
                        self.connectionSawCarInUse = false
                        self.lastCarStatusLockNotifyAt = nil
                        self.awayRebuildArmed = false
                        self.awayRebuildPolicy.reset()
                        self.timeoutRelockRecovery.cancel()
                        self.rkeBusy = false
                        self.rkeActionUsed = false
                        self.rkeStatus = "连接已断开，未测试"
                        self.rangingAdvertiseStatus = "已停止（连接断开）"
                        self.appStatusText = "连接断开，暂停上报"
                        // 0.90：手动（非常驻）模式断开后恢复扫描，避免连过一次后无法再发现车辆广播。
                        if !self.passiveEnabled, self.running, !self.fieldSnap.ended, !self.suffix.isEmpty {
                            if self.scanner?.isRequested == true {
                                self.scanner?.resumeScan()
                            } else {
                                self.scanner?.start(suffix: self.suffix)
                            }
                        }
                    }
                    self.refreshRearmStatus()
                    self.recordRuntime("link", detail: up ? "connected" : "disconnected")
                    self.passiveHealthCheck(reason: up ? "linkUp" : "linkDown")
                }
                client.onRKE = { [weak self] event in
                    self?.handleRKEEvent(event)
                }
                client.onRangingAdvertise = { [weak self] event in
                    guard let self else { return }
                    switch event {
                    case "started":
                        self.rangingAdvertiseStatus = "广播中（FFFD）"
                        self.connectionRangingStarted = true
                        self.rearm.reset()
                        self.lastRearmSampleAt = nil
                        self.field.noteProtocol("rangingAdvertiseStarted", detail: "service=FFFD")
                        self.append("车端测距广播状态：已开始")
                        _ = self.markPassiveBusinessReadyIfNeeded()
                    case "failed":
                        self.rangingAdvertiseStatus = "启动失败"
                        self.connectionRangingStarted = false
                        self.field.noteProtocol("rangingAdvertiseFailed", detail: "stage=start")
                        self.append("车端测距广播状态：启动失败")
                    case "stopped":
                        self.connectionRangingStarted = false
                        if !self.linkUp { self.rangingAdvertiseStatus = "已停止（连接断开）" }
                        else { self.rangingAdvertiseStatus = "已停止" }
                        self.field.noteProtocol("rangingAdvertiseStopped", detail: "service=FFFD")
                        self.append("车端测距广播状态：已停止")
                    default:
                        break
                    }
                    self.refreshRearmStatus()
                }
                client.onFailure = { [weak self] phase, domain, code in
                    self?.handleIccdFailure(phase: phase, domain: domain, code: code)
                }
                client.onProgress = { [weak self] milestone, waiting in
                    self?.field.noteProgress(milestone: milestone, waiting: waiting)
                }
                client.onFrame = { [weak self] flags, seq, payload in
                    self?.handleIccdFrame(flags: flags, seq: seq, payload: payload)
                }
                iccd = client
            }
            scanner?.onProbe = { [weak self] message in
                self?.probing = false
                self?.link = message
                self?.event("单次连接：" + message)
            }
            scanner?.onStatus = { [weak self] status, active in
                guard let self, self.running else { return }
                if !active {
                    self.bluetoothWasUnavailable = true
                    self.cancelSample()
                    self.cancelProbe()
                    self.clearRoute()
                    self.expiry?.cancel()
                    self.expiry = nil
                    self.observationGeneration += 1
                    self.targetPeripheral = nil
                    self.candidates.removeAll()
                    self.candidateEpoch += 1
                    self.targetFresh = false
                    self.authDone = false
                    self.passiveConnectedAt = nil
                    if status.contains("授权") {
                        self.field.permissionLost()
                    } else {
                        self.field.bluetooth(available: false)
                    }
                    if self.passiveEnabled { self.setPassiveStatus("蓝牙不可用，等待恢复") }
                } else if self.bluetoothWasUnavailable {
                    self.bluetoothWasUnavailable = false
                    self.field.bluetooth(available: true)
                    if self.passiveEnabled {
                        // 0.88：蓝牙恢复后由 passiveTick 重建新轮，避免沿用旧轮 logicalAttempts 导致永久“请求未受理”。
                        self.resetPassiveFailureBudget(reason: "bluetoothOn")
                        self.passiveNeedsFreshRound = true
                        self.setPassiveStatus("蓝牙已恢复，准备重建连接")
                        self.schedulePassiveResume(reason: "bluetoothOn")
                    }
                }
                self.updateLiveActivity(status, force: true)
            }
            scanner?.onCandidate = { [weak self] name, rssi in
                guard let self, self.running else { return }
                if self.candidates.count < 80 || self.candidates[name] != nil {
                    if self.candidates[name] != rssi { self.candidates[name] = rssi }
                    if Date().timeIntervalSince(self.lastCandidateLog) >= 10 {
                        self.lastCandidateLog = Date()
                        self.append("已发现 \(self.candidates.count) 个不同广播名")
                    }
                }
            }
            field.startRound(keyMaterialReady: currentKeyReady)
            running = true
            rearmGeneration += 1
            rearm.reset()
            carInUseGuard = false
            lastCarInUseAt = nil
            lastHeartbeatByte14 = nil
            autoRearmDisconnecting = false
            lastConnRSSIRequestAt = nil
            lastConnRSSILogAt = .distantPast
            lastCarFrameAt = nil
            lastConnRSSIAt = nil
            passiveStaleNoticeShown = false
            passiveNeedsFreshRound = false
            connectionRangingStarted = false
            autoRearmCount = 0
            passiveLinkBusinessReady = false
            passiveResumeToken += 1
            signalGate.resetAll()
            clearWeakSignalHold()
            awayRebuildArmed = false
            awayRebuildPolicy.reset()
            timeoutRelockRecovery.cancel()
            connectionUnlockedOnce = false
            connectionUnlockedAt = nil
            connectionSawCarInUse = false
            lastCarStatusLockNotifyAt = nil
            // 0.98（E53/E58）：内部换轮保留锁后活跃窗口/静默观察状态，避免每轮重建把窗口清掉。
            if !passiveInternalRestart { clearPostLeaveState() }
            refreshRearmStatus()
            startMotionReporting()
            beginLiveActivityIfNeeded()
            let suspendScan = passiveEnabled && knownPeripheralID != nil
            // 0.90 低功耗：已有已知车辆外设时请求扫描器但暂停实际扫描，保留蓝牙状态回调，直接走挂起连接。
            scanner?.start(suffix: suffix, suspended: suspendScan)
            if suspendScan {
                append("常驻无感：使用已知车辆挂起连接（不启动扫描）")
            }
            if passiveEnabled {
                if !autoRearmEnabled { autoRearmEnabled = true }
                ensurePassiveLoop()
            }
        }
    }

    private func handleIccdFailure(phase: String, domain: String?, code: Int?) {
        guard running, !suppressIccdFailure else { return }
        connecting = false
        authDone = false
        authFailed = phase == "写入" && fieldSnap.localResponseSent && !fieldSnap.ended
        let wasBusinessReady = passiveLinkBusinessReady
        passiveLinkBusinessReady = false
        let wasManualTakeover = manualTakeoverActive || manualTakeoverRequested || manualAttemptInFlight
        manualAttemptInFlight = false
        if wasManualTakeover {
            manualTakeoverActive = false
            manualTakeoverRequested = false
            clearManualTakeoverDeadline()
        }
        if phase == "超时" {
            // E02：20 秒连接/订阅超时是超时首因，不是普通断开，也不附带系统错误。
            append("连接或订阅超时（记为超时首因）")
        } else if phase == "写入" && fieldSnap.localResponseSent {
            append("异步写入失败，已撤回本地完成标记")
        }
        if passiveEnabled && didFinishInit {
            let token: String
            switch phase {
            case "连接": token = "connect"
            case "超时": token = "timeout"
            case "断开": token = "disconnect"
            case "写入": token = "write"
            case "蓝牙状态": token = "bluetooth"
            default: token = "other"
            }
            field.noteProtocol("passiveLinkLost", detail: "phase=\(token)")
            recordRuntime("linkLost", detail: "phase=\(token) ready=\(wasBusinessReady ? 1 : 0)")
            if restoreRecoveryPending {
                recordRuntime("restoreInterrupted", detail: "phase=\(token) ready=\(wasBusinessReady ? 1 : 0)")
            }
            // 0.91：只有未到“认证成功 + 测距广播”的失败才累计；已经就绪后的正常走远断开不算连接失败。
            // 0.98（E56）：人工接手尝试失败单独记账，不增加自动退避失败计数。
            if !wasBusinessReady, !wasManualTakeover {
                _ = recordPassiveFailure(reason: "phase=\(token)")
            }
        }
        passiveConnectedAt = nil
        field.iccdFailure(phase: phase, domain: domain, code: code)
        if parkingTracker.current != nil {
            let failureToken = "\(phase)/\(FieldPrivacy.domain(domain))/\(FieldPrivacy.codeText(code))"
            parkingTracker.recordFailure(failureToken, at: parkingNow())
            persistParkingCycles()
        }
        if fieldSnap.ended { authDone = false }
        // 0.98（E53）：只有同一来源 5 秒窗口形成弱证据才进入暂停；CB6/7/15 单独不算距离证据；
        // 无活跃窗口且后台时不暂停（保留系统挂起连接），人工接手可绕过。
        if passiveEnabled, !postLeaveQuiet, !signalGate.holding {
            let now = MonotonicClock.now()
            let hold: Bool
            switch phase {
            case "连接":
                hold = signalGate.shouldHoldAfterConnectFailure(at: now)
            case "断开", "超时":
                hold = signalGate.shouldHoldAfterDisconnect(wasBusinessReady: wasBusinessReady, at: now)
            default:
                hold = false
            }
            if hold { beginWeakSignalHold(phase: phase) }
        }
        if wasManualTakeover { refreshRearmStatus() }
        // 0.91：最后一次常驻就绪连接断开（如走远超出蓝牙范围）后立即重建新轮并重新挂起连接，不等 0.4 秒定时器。
        if passiveEnabled, fieldSnap.ended, !autoRearmDisconnecting, !localDisconnect {
            schedulePassiveResume(reason: phase)
        }
    }

    private func handleIccdFrame(flags: UInt8, seq: UInt8, payload: Data) {
        // 0.63 临时诊断（仅本机日志、不进安全摘要/不落盘）：记录消息大类与短载荷前缀，定位车端完整帧类型。
        let msgHex = payload.count > 0 ? String(format: "%02x", payload[0]) : "--"
        let cmdHex = payload.count > 1 ? String(format: "%02x", payload[1]) : "--"
        let headHex = payload.count > 2 ? payload.dropFirst(2).prefix(6).map { String(format: "%02x", $0) }.joined() : ""
        append("收到 ICCE 完整帧 msg=\(msgHex) cmd=\(cmdHex) flags=\(String(format: "%02x", flags)) seq=\(String(format: "%02x", seq)) len=\(payload.count) head=\(headHex)")
        guard running, linkUp, !fieldSnap.ended else { return }
        lastCarFrameAt = Date()
        let callbackNow = Date()
        if inBackground || UIApplication.shared.applicationState == .background,
           callbackNow.timeIntervalSince(lastRuntimeCallbackRecordAt) >= 60 {
            lastRuntimeCallbackRecordAt = callbackNow
            recordRuntime("callback", detail: "frame")
        }
        maybeClearDriveGuardIfIdle()
        // 0.88：任何车端通知（含约 2 秒一次的心跳）都顺带请求一次连接 RSSI；锁屏被挂起时由 BLE 通知唤醒，不依赖 Swift 定时任务。
        requestConnectionRSSIIfNeeded()
        // 0.65：车端 ICCE 版本咨询（02/08）——按官方 CommandCenter.createObtainPhoneICCECmd 回发版本 0100。
        if payload.count >= 2, payload[0] == 0x02, payload[1] == 0x08 {
            field.noteProtocol("icceVersionRequest", detail: "msg=2/8")
            do {
                guard let iccd else { throw IccdError.notConnected }
                let r = IccdCommands.icceVersionResponse()
                try iccd.send(msgId: r.msgId, cmdId: r.cmdId, tlv: r.tlv,
                              encrypted: r.encrypted, isRequest: r.isRequest)
                append("已回发 ICCE 版本响应")
                field.noteProtocol("icceVersionResponseSent", detail: "msg=2/8")
            } catch {
                append("ICCE 版本响应发送失败 错误域 本地 错误码 \((error as NSError).code)")
                field.asyncFailure(domain: "本地", code: (error as NSError).code)
            }
            return
        }
        // 0.72：车端获取移动终端信息（02/06）——按官方 createMobileTerminalResponseCmd / createExtraCalibrationResponseCmd 回包。
        if payload.count >= 4, payload[0] == 0x02, payload[1] == 0x06 {
            let fields = IccdFramer.parseTLV(Data(payload.dropFirst(2)))
            guard let first = fields.first else {
                append("收到车端移动终端信息请求但 TLV 无法解析，未回包")
                field.noteProtocol("carInfoRequest", detail: "msg=2/6 parse=fail")
                return
            }
            let tag = first.tag
            let valueHex = first.value.hexString
            let askTerminal = valueHex == "030100"
            let askExtra = AuxiliaryInfo.isExtraCalibrationRequest(valueHex)
            field.noteProtocol("carInfoRequest", detail: "msg=2/6 type=\(tag) ask030100=\(askTerminal ? "yes" : "no")")
            if askTerminal {
                if let info = auxiliaryInfo, let r = IccdCommands.mobileTerminalResponse(info) {
                    do {
                        guard let iccd else { throw IccdError.notConnected }
                        try iccd.send(msgId: r.msgId, cmdId: r.cmdId, tlv: r.tlv,
                                      encrypted: r.encrypted, isRequest: r.isRequest, isAsync: r.isAsync)
                        append("已回发移动终端信息（标定数据）")
                        field.noteProtocol("mobileTerminalInfoSent", detail: "type=030100")
                    } catch {
                        append("移动终端信息回发失败 错误域 本地 错误码 \((error as NSError).code)")
                        field.asyncFailure(domain: "本地", code: (error as NSError).code)
                    }
                } else {
                    let reason = auxiliaryInfo?.mobileTerminalMissingReason ?? "no_auxiliary"
                    append("缺少辅助/标定数据（\(reason)），未回发移动终端信息")
                    field.noteProtocol("mobileTerminalInfoMissing", detail: "reason=\(reason)")
                }
                return
            }
            if askExtra {
                if let info = auxiliaryInfo, let r = IccdCommands.extraCalibrationResponse(info) {
                    do {
                        guard let iccd else { throw IccdError.notConnected }
                        try iccd.send(msgId: r.msgId, cmdId: r.cmdId, tlv: r.tlv,
                                      encrypted: r.encrypted, isRequest: r.isRequest, isAsync: r.isAsync)
                        append("已回发额外标定数据")
                        field.noteProtocol("extraCalibrationSent", detail: "type=extra")
                    } catch {
                        append("额外标定数据回发失败 错误域 本地 错误码 \((error as NSError).code)")
                        field.asyncFailure(domain: "本地", code: (error as NSError).code)
                    }
                } else {
                    let reason = auxiliaryInfo?.extraCalibrationMissingReason ?? "no_auxiliary"
                    append("缺少额外标定数据（\(reason)），未回发")
                    field.noteProtocol("extraCalibrationMissing", detail: "reason=\(reason)")
                }
                return
            }
            append("收到暂不支持的移动终端信息请求 type=\(tag)，未回包")
            field.noteProtocol("carInfoRequestUnknown", detail: "type=\(tag)")
            return
        }
        // 0.69：车端测距请求（02/01）——按官方 createRangingLocation 回 000100010100；非 type=1 回 createNotSupportCmd。
        if payload.count >= 4, payload[0] == 0x02, payload[1] == 0x01 {
            let kind = payload[2]
            let len = Int(payload[3])
            guard payload.count >= 4 + len else { return }
            do {
                guard let iccd else { throw IccdError.notConnected }
                let r = kind == 0x01 ? IccdCommands.rangingLocationResponse() : IccdCommands.rangingNotSupportResponse()
                try iccd.send(msgId: r.msgId, cmdId: r.cmdId, tlv: r.tlv, encrypted: r.encrypted, isRequest: r.isRequest)
                append(kind == 0x01 ? "已回发测距位置响应" : "已回发不支持测距类型响应")
                field.noteProtocol(kind == 0x01 ? "rangingLocationSent" : "rangingNotSupportSent", detail: "msg=2/1 type=\(kind)")
                if kind == 0x01 {
                    rangingAdvertiseStatus = "请求开始…"
                    field.noteProtocol("rangingAdvertiseRequested", detail: "msg=2/1")
                    iccd.startRangingAdvertise(localName: UIDevice.current.name)
                }
            } catch {
                append("测距响应发送失败 错误域 本地 错误码 \((error as NSError).code)")
                field.asyncFailure(domain: "本地", code: (error as NSError).code)
            }
            return
        }
        // 0.71：02/03 RKE 执行结果（正常由 RKEFlow 在等待结果时消费；此处兜底记录迟到/主动结果，只读不改状态）。
        if payload.count >= 4, payload[0] == 0x02, payload[1] == 0x03 {
            let fields = IccdFramer.parseTLV(Data(payload.dropFirst(2)))
            if let first = fields.first {
                let ok = first.value == Data([0])
                append("收到车端 RKE 结果: \(ok ? "成功" : "失败")")
                field.noteProtocol("rkeResultObserved", detail: ok ? "value=ok" : "value=fail")
            }
            return
        }
        // 0.76：车端 RTC/白名单请求（03/04）——按官方 handleMsgId03CommandId04 回 03/04 同步 ACK + 03/05 异步响应。
        if payload.count >= 4, payload[0] == 0x03, payload[1] == 0x04 {
            let outer = IccdFramer.parseTLV(Data(payload.dropFirst(2)))
            if let first = outer.first {
                let inner = IccdFramer.parseTLV(Data(first.value))
                if let request = inner.first, (1...4).contains(request.tag) {
                    let type = request.tag
                    var rndHex = request.value.hexString
                    if type == 4, rndHex.count > 2 { rndHex = String(rndHex.dropFirst(2)) }
                    field.noteProtocol("rtcRequest", detail: "type=\(type)")
                    append("收到车端 RTC/白名单请求 type=\(type)")
                    do {
                        guard let iccd else { throw IccdError.notConnected }
                        let ack = IccdCommands.rtcResSync(type: type)
                        try iccd.send(msgId: ack.msgId, cmdId: ack.cmdId, tlv: ack.tlv,
                                      encrypted: ack.encrypted, isRequest: ack.isRequest, isAsync: ack.isAsync)
                        append("已回发 RTC 同步 ACK type=\(type)")
                        field.noteProtocol("rtcSyncAckSent", detail: "type=\(type)")
                        requestRtcAsync(type: type, rndHex: rndHex, client: iccd)
                    } catch {
                        append("RTC 同步 ACK 发送失败 错误域 本地 错误码 \((error as NSError).code)")
                        field.asyncFailure(domain: "本地", code: (error as NSError).code)
                    }
                    return
                }
            }
            append("收到车端 RTC 请求但解析失败，未回包")
            field.noteProtocol("rtcParseFail", detail: "msg=3/4")
            return
        }
        // 0.68：车端状态/认证结果通知（03/02）——按官方 createCarStatsNotifyRespCmd 回执。
        if payload.count >= 4, payload[0] == 0x03, payload[1] == 0x02 {
            let kind = payload[2]
            let len = Int(payload[3])
            guard payload.count >= 4 + len else { return }
            let valueHex = payload[4..<(4 + len)].hexString
            if kind == 0x04 {
                append("收到车端状态数据 kind=4")
                field.noteProtocol("carStatusData", detail: "kind=4")
                return
            }
            guard kind == 0x01 || kind == 0x02 || kind == 0x03 else { return }
            if kind == 0x02 {
                field.noteCarAuthNotify(ok: valueHex == "00", valueHex: valueHex)
                append("车端认证通知: \(valueHex == "00" ? "成功（车辆确认仍未知）" : "失败")")
                if valueHex == "00" { _ = markPassiveBusinessReadyIfNeeded() }
            } else if kind == 0x01 {
                field.noteProtocol("carStatusNotify", detail: "msg=3/2")
                append("收到车端状态通知")
                if valueHex == "08" {
                    field.noteProtocol("carStatusDisconnect", detail: "msg=3/2 value=08")
                    append("车端通知蓝牙断开（状态 08）")
                } else if valueHex == "0b" {
                    // 0.91：车端回锁通知。本连接解锁过才允许进入“锁车走远提前重建”等待。
                    field.noteProtocol("carStatusLock", detail: "msg=3/2 value=0b")
                    append("车端通知已上锁")
                    lastCarStatusLockNotifyAt = MonotonicClock.now()
                    connectionUnlockedAt = nil
                    timeoutRelockRecovery.cancel()
                    noteParkingLockState(.locked, source: "carStatus0b")
                    noteCarLocked(reason: "0b")
                } else if valueHex == "0c" {
                    // 0.89：车端已解锁，清掉走远残留，避免刚解锁又触发一次多余 autoRearm 重连。
                    noteParkingLockState(.unlocked, source: "carStatus0c")
                    clearRearmAfterUnlock()
                } else if valueHex == "0d" {
                    // 0.89：上车/P 档上高压后启用行车保护，本次连接需连续远离 20 秒才允许判走远。
                    noteCarInUse()
                    if passiveEnabled {
                        field.noteProtocol("passiveDriveGuard", detail: "value=0d")
                        append("常驻无感：车辆使用中，已启用行车保护（走远需持续 20 秒）")
                    }
                    refreshRearmStatus()
                }
            } else {
                guard fieldSnap.localResponseSent else { return }
                // 0.89：原始诊断仅在变化时记录心跳第 15 字节（0-based 14）；不写摘要，不赋予控制含义。
                if payload.count > 14 {
                    let stateByte = payload[14]
                    if lastHeartbeatByte14 != stateByte {
                        lastHeartbeatByte14 = stateByte
                        recordRawDiag(String(format: "HEARTBEAT b14=%02x", Int(stateByte)))
                        handleHeartbeatLockState(stateByte)
                    }
                }
                append("收到车端心跳")
            }
            do {
                guard let iccd else { throw IccdError.notConnected }
                let ack = IccdCommands.carStatsAck(kind: kind)
                try iccd.send(msgId: ack.msgId, cmdId: ack.cmdId, tlv: ack.tlv,
                              encrypted: ack.encrypted, isRequest: ack.isRequest)
                append("已回发车端通知回执 kind=\(kind)")
                field.noteProtocol("carStatsAckSent", detail: "kind=\(kind)")
                if kind == 0x02 && valueHex == "00" { sendPersonalizedIfPossible() }
            } catch {
                append("车端通知回执发送失败 错误域 本地 错误码 \((error as NSError).code)")
                field.asyncFailure(domain: "本地", code: (error as NSError).code)
            }
            return
        }
        guard !authFailed, payload.count >= 2, payload[0] == 0x01, payload[1] == 0x01,
              let handshake else { return }
        do {
            let result = try handshake.handleCarAPDU(payload.hexString)
            if let k2 = handshake.k2, let iv = handshake.cardiv {
                keySession.k2 = k2
                keySession.iv = iv
            }
            guard let iccd else { throw IccdError.notConnected }
            try iccd.send(msgId: 0x01, cmdId: 0x01, tlv: result.payload,
                          encrypted: false, isRequest: false)
            // 仅在发送调用成功返回后记录本地完成；异步写入失败由 onFailure 撤回，车辆确认仍未知。
            if result.done {
                authFailed = false
                authDone = true
                field.localResponseReturned()
                field.noteProgress(milestone: "本地响应已发送（车辆未确认）", waiting: "等待认证完成")
                append("本地流程返回，尚未核实车辆授权与车门状态")
            } else {
                append("已回发 GetProcessDataResponse（认证 step2）")
                field.noteProtocol("authStep1ResponseSent", detail: "msg=1/1")
                field.noteProgress(milestone: "Step1响应已发送", waiting: "等待第二步帧")
            }
        } catch {
            authDone = false
            authFailed = true
            field.asyncFailure(domain: "本地", code: (error as NSError).code)
            append("ICCE 认证失败，错误域 本地 错误码 \((error as NSError).code)")
        }
    }

    private func expireTarget() {
        guard running, targetFresh else { return }
        observationGeneration += 1
        targetPeripheral = nil
        targetManufacturerData = nil
        if computedPairingCode != nil { computedPairingCode = nil }
        clearRoute()
        targetFresh = false
        authDone = false
        field.markTargetStale()
        // 0.87：自动重连改由已连接 RSSI 驱动，广播过期不再强制记为走远，避免锁屏时扫描停止造成误判。
        updateLiveActivity("15 秒未收到目标广播", force: true)
    }

    /// E05：每次醒来按「距最后观察」重新计算剩余时间；未到点继续睡，到点立即撤回新鲜度。
    private func startExpiry(generation: Int) {
        expiry?.cancel()
        expiry = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.running, self.targetFresh,
                      self.observationGeneration == generation else { return }
                let wait = ScanPolicy.freshnessWait(age: Date().timeIntervalSince(self.lastSeen))
                if wait <= 0 {
                    self.expireTarget()
                    return
                }
                do {
                    try await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000) + 20_000_000)
                } catch { return }
            }
        }
    }

    private func receive(_ peripheral: CBPeripheral, rssi: Int, manufacturerData: Data?) {
        guard running else { return }
        guard !conflict else { return }
        if let observed, observed != peripheral.identifier {
            conflict = true
            targetFresh = false
            computedPairingCode = nil
            targetManufacturerData = nil
            authDone = false
            authFailed = false
            connecting = false
            attemptToken += 1
            observationGeneration += 1
            cancelProbe()
            cancelSample()
            clearRoute()
            expiry?.cancel()
            expiry = nil
            targetPeripheral = nil
            resumeScan = false
            localDisconnect = true
            iccd?.disconnect()
            localDisconnect = false
            field.markTargetAmbiguous()
            updateLiveActivity("标识冲突，暂停判断", force: true)
            event("同后缀设备标识变化，停止自动测试")
            return
        }
        let now = Date()
        let wasFresh = targetFresh
        targetFresh = true
        everSawTarget = true
        if !wasFresh {
            observationGeneration += 1
            field.markTargetSeen()
            parkingTracker.recordTargetSeen(at: parkingNow())
            persistParkingCycles()
            startExpiry(generation: observationGeneration)
        }
        lastSeen = now
        let monoNow = MonotonicClock.now()
        signalGate.recordScanRSSI(rssi, at: monoNow)
        // E79：扫描只在新的有效 1 秒桶评估一次影子；同秒突发不重复，不增加扫描或连接动作。
        if shadowAdapter.recordScanRSSI(rssi, at: monoNow) != nil {
            markShadowCycleDigestDirty()
            persistPassiveShadow()
        }
        field.noteTargetRefresh()
        // 0.98（E53）：同源 5 秒窗口内 2 个 ≥ -80 dBm 且无弱样本才恢复；等待到截止时间也会退出暂停，交回系统挂起连接/滚动预算。
        if signalGate.holding, !postLeaveQuiet {
            expireWeakSignalHoldIfNeeded(now: monoNow)
            if signalGate.holding {
                _ = releaseWeakSignalHoldIfRecovered(now: monoNow)
            }
        }
        if passiveEnabled, !signalGate.holding, !wasFresh, (passiveFailures > 0 || passiveStartRetryAt != nil) {
            // 0.91：广播从陈旧重新命中（车刚回到附近）才清零失败退避；持续在范围内但连不上时保留退避，避免快速重连循环。
            // 0.98（E54）：失败计数可以清，滚动自动提交预算不清。
            resetPassiveFailureBudget(reason: "targetSeen", clearAttempt: !connecting)
        }
        if observed == nil { observed = peripheral.identifier; remember() }
        hits += 1
        if now.timeIntervalSince(lastRawRssiAt) >= 0.5 {
            lastRawRssiAt = now
            recordRawDiag("RSSI adv=\(rssi) hits=\(hits) bg=\(inBackground ? 1 : 0) fresh=\(targetFresh ? 1 : 0)")
        }
        processSignal(peripheral, rssi)
        if inBackground {
            backgroundHits += 1
            backgroundTotal += 1
        } else if sample != nil {
            sample?.add(rssi, at: ProcessInfo.processInfo.systemUptime)
        }
        let first = targetPeripheral == nil
        targetPeripheral = peripheral
        rememberKnownPeripheral(peripheral.identifier)
        if let manufacturerData { targetManufacturerData = manufacturerData }
        refreshPairingCode()
        // 0.98（E68）：暂停到期/受限等待只由实际系统事件唤醒核对：每次扫描回调按当前单调时间检查，不补发积压任务。
        if passiveEnabled, !postLeaveQuiet, (signalGate.holding || fieldSnap.ended || autoBudgetWaitCoverage.isActive) {
            let resumeNow = MonotonicClock.now()
            if resumeNow - lastScanEventResumeAt >= 1.0 {
                lastScanEventResumeAt = resumeNow
                schedulePassiveResume(reason: "scanEvent")
            }
        }
        // 0.87：广播 RSSI 只用于扫描/测距显示，自动重连改由 handleConnectionRSSI 喂入已连接 RSSI。
        updateLiveActivity((band == nil ? "命中车辆广播" : zoneText) + " · " + ScanPolicy.signal(rssi), force: first)
    }

    /// E18：用当前车广播 manufacturerData + VIN 后 12 位按官方 AlgorithmUtil 在本机内存计算 6 位配对码；
    /// 仅用于引导页屏幕显示，不写日志、安全摘要或磁盘，不自动输入系统弹窗。
    private func refreshPairingCode() {
        guard running, !conflict, let mfg = targetManufacturerData else {
            if computedPairingCode != nil { computedPairingCode = nil }
            return
        }
        let next: String?
        if let value = PairingCode.pairingCode(vin: normalizedVIN, manufacturerData: mfg) {
            next = PairingCode.displayText(value)
        } else {
            next = nil
        }
        if computedPairingCode != next { computedPairingCode = next }
    }

    /// 0.95（E32/E33）：冷启动或内部重建优先沿用已有 Live Activity，只有确实没有活动时才新建。
    private func beginLiveActivityIfNeeded() {
        if activity == nil {
            activity = Activity<KeyPresenceAttributes>.activities.first
        }
        if activity != nil {
            deferredLiveActivityStart = false
            append("沿用已有 Live Activity")
            recordRuntime("liveActivityAdopted")
            updateLiveActivity("等待蓝牙就绪", force: true)
            return
        }
        // 0.98：iOS 在后台启动 Live Activity 会返回 ActivityAuthorization code=7（visibility：目标不在前台）；
        // 后台没有现存活动时先不新建，等回前台再建，避免每次重建轮都刷失败日志。
        if UIApplication.shared.applicationState == .background {
            if !deferredLiveActivityStart {
                deferredLiveActivityStart = true
                append("后台不新建 Live Activity，回前台再创建")
                recordRuntime("liveActivityDeferred", detail: "background")
            }
            return
        }
        deferredLiveActivityStart = false
        startLiveActivity()
    }

    private func startLiveActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            append("Live Activity 未启用，后台扫描可能受限")
            return
        }
        do {
            activity = try Activity.request(
                attributes: KeyPresenceAttributes(mode: "BLE 后台验证"),
                content: ActivityContent(state: KeyPresenceAttributes.ContentState(status: "等待蓝牙就绪"), staleDate: PresenceDisplay.deadline(from: Date())),
                pushType: nil
            )
            append("Live Activity 已启动")
            recordRuntime("liveActivityStarted")
        } catch {
            // 0.95（E38）：记录完整错误域、错误码与系统描述，便于区分权限/数量/后台限制。
            let ns = error as NSError
            append("Live Activity 启动失败: 域 \(ns.domain) 码 \(ns.code) \(ns.localizedDescription)")
            recordRawDiag("LIVEACTIVITY startFailed domain=\(ns.domain) code=\(ns.code)")
            if didFinishInit {
                field.noteProtocol("liveActivityStartFailed", detail: "domain=\(ns.domain) code=\(ns.code)")
            }
            recordRuntime("liveActivityFailed", detail: "domain=\(ns.domain) code=\(ns.code)")
        }
    }

    private var lastUpdate = Date.distantPast

    private func updateLiveActivity(_ status: String, force: Bool = false) {
        guard force || Date().timeIntervalSince(lastUpdate) >= 3 else { return }
        lastUpdate = Date()
        stateText = status
        let content = ActivityContent(
            state: KeyPresenceAttributes.ContentState(status: status),
            staleDate: targetPeripheral == nil ? PresenceDisplay.deadline(from: lastUpdate) : lastSeen.addingTimeInterval(15)
        )
        Task { [activity] in await activity?.update(content) }
        append(status)
    }
}

private enum GuideStepState {
    case todo, pending, failed, done

    var symbol: String {
        switch self {
        case .todo: return "circle"
        case .pending: return "clock.fill"
        case .failed: return "xmark.circle.fill"
        case .done: return "checkmark.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .todo: return .secondary
        case .pending: return .orange
        case .failed: return .red
        case .done: return .green
        }
    }
}

struct UnlockGuideView: View {
    @ObservedObject var model: PresenceModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var pendingPick: String?
    @State private var pendingEpoch = 0
    /// E18 修订：本机计算的配对码默认遮挡，仅手动点按后在屏幕临时显示 15 秒；不自动朗读，进入后台/离页即隐藏。
    @State private var pairingCodeRevealed = false
    @State private var pairingCodeHideTask: Task<Void, Never>?
    @State private var authSuccessAt: Date?
    @State private var quickSummaryCopied = false
    @State private var quickRawCopied = false
    @State private var quickLogCopied = false
    @State private var rkeConfirm = false
    @State private var rkeExpanded = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: guideIcon).foregroundStyle(guideTint)
                        Text(guideHeadline).font(.headline)
                    }
                    Text(guideInstruction).font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if model.fieldSnap.carAuthNotify != nil, let start = authSuccessAt {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            Text(observationText(now: context.date, start: start))
                                .font(.caption)
                                .foregroundStyle(observationDone(now: context.date, start: start) ? Color.green : Color.gray)
                        }
                    }
                    HStack(spacing: 8) {
                        Button(quickSummaryCopied ? "已复制安全摘要" : "复制安全摘要") {
                            UIPasteboard.general.string = model.fieldSummaryText
                            quickSummaryCopied = true
                        }
                        Button(quickRawCopied ? "已复制原始诊断" : "复制原始诊断") {
                            UIPasteboard.general.string = model.rawNotifyText
                            quickRawCopied = true
                        }
                        .disabled(model.rawNotifyText.isEmpty)
                        Button(quickLogCopied ? "已复制最近日志" : "复制最近日志") {
                            UIPasteboard.general.string = model.logs.prefix(120).joined(separator: "\n")
                            quickLogCopied = true
                        }
                        .disabled(model.logs.isEmpty)
                    }
                    .font(.caption2)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.12)))
                VStack(alignment: .leading, spacing: 4) {
                    Text("现场状态：\(model.fieldSnap.status)").font(.headline)
                    Text(model.running || model.connecting || model.linkUp
                         ? "关闭本页不会停止扫描或断开连接；如需停止请点「停止扫描并保存」或「断开」。"
                         : "当前未在扫描或连接。")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    if let notice = model.fieldSnap.recoveryNotice {
                        Text(notice).font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                    }
                    Text("官方 App 状态可跳过（本次未测），不影响本页步骤。" + PairingNotice.policy + PairingNotice.record)
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 4) {
                        if let code = model.computedPairingCode {
                            Text("本机计算的配对码（默认遮挡，仅屏幕临时显示，不写日志/摘要/磁盘）").font(.caption).foregroundStyle(.secondary)
                            Group {
                                if pairingCodeRevealed && scenePhase != .background {
                                    Text(code).font(.system(size: 46, weight: .bold, design: .monospaced)).foregroundStyle(.orange)
                                        .accessibilityLabel("六位配对码已显示在屏幕，不会自动朗读")
                                } else {
                                    Text("••••••").font(.system(size: 46, weight: .bold, design: .monospaced)).foregroundStyle(.orange)
                                        .accessibilityLabel("配对码已遮挡")
                                }
                            }
                            .privacySensitive()
                            Button(pairingCodeRevealed ? "隐藏配对码" : "显示配对码（15 秒后自动隐藏）") { togglePairingCodeReveal() }
                                .buttonStyle(.bordered)
                                .accessibilityLabel(pairingCodeRevealed ? "隐藏配对码" : "显示配对码，15 秒后自动隐藏")
                            Text(PairingNotice.codePrivacy + "请先与车机显示核对一致，再在 iOS 系统弹窗手动输入一次；不一致、码失效或出现替换/解绑/覆盖提示就取消并停止，不重试。")
                                .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        } else {
                            Text("本次配对码：尚未计算（需先扫描到本车广播且 VIN 为 17 位）；若系统弹窗要求输入，以车机或系统提示为准。")
                                .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                        }
                        Text("出发前能力清单：本 App 只做连接观察，不读取、不代填、不主动调出 iOS 配对框，也不保证点连接会弹窗；iOS 系统配对、BLE 连接、车辆钥匙激活各自独立，未观察到结果时一律记为未知。连接后可能自动交换数据，本应用只记录来源、长度类别、计数、解析类别等脱敏诊断，不记内容、帧头、随机数或配对码；配对码仅在本机内存临时计算并默认遮挡显示，不写入日志、摘要或磁盘，不自动朗读数字；未安排门锁动作。弹窗只能目视补记，未补记不等于未弹出，本轮结束后在「弹窗目视补充」与「弹窗细节补记」记录类型与操作。车机业务激活码的来源与输入方未确认，短信验证码、VIN、钥匙下载结果都不是配对码。")
                            .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    if model.fieldSnap.saveFailed {
                        Text("写盘失败：本机历史可能未更新，请用下方「复制安全摘要」保留。")
                            .font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                    }
                    if model.running {
                        Button(model.passiveEnabled ? "停止常驻无感并保存" : "停止扫描并保存") { model.toggle() }
                            .buttonStyle(.borderedProminent)
                    }
                }
                Divider()
                step(1, "准备钥匙", ok: model.currentKeyReady,
                     text: model.currentKeyReady ? "本机钥匙已载入（车辆未确认）；重启后从本机 Keychain 恢复（无钥匙时联网重新准备）。" : "\(model.keyPrepStatusText)。尚未就绪时连接请求不会受理，也不会消耗本轮连接次数。")
                if !model.currentKeyReady {
                    Button("下载钥匙") { model.run { try await model.downloadKey() } }
                        .disabled(!model.hasKeyID || model.busy || model.keyPrepInFlight)
                }
                Divider()
                step(2, "扫描并选中车辆", ok: model.targetFresh && !model.conflict, text: model.searchText)
                if model.currentKeyReady && !model.running && !model.linkUp && !model.connecting {
                    Button("一键扫描并连接 ICCE（自动）") { model.oneTapScanConnect() }
                        .buttonStyle(.borderedProminent)
                    Text("首次需先手动扫描并确认本车一次；之后自动完成「扫描→命中本车→连接 ICCE」，认证与后续回包全自动。若 iOS 弹出系统配对提示，仍需手动确认/输入一次。")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if model.running {
                    Button("停止扫描") { model.toggle() }
                } else {
                    Button("开始扫描（留空浏览）") { model.suffix = ""; model.toggle() }
                }
                Divider()
                Text("常驻无感（日常模式）").font(.headline)
                Text("常驻无感状态：\(model.passiveDisplayStatus) · \(model.passiveHealthLabel)")
                    .font(.caption)
                    .foregroundStyle(model.passiveHealthColor)
                    .fixedSize(horizontal: false, vertical: true)
                if model.passiveEnabled {
                    Text("已开启（省电优先）：锁车离开后约 2 分钟活跃窗口内允许提前重建/靠近重连；窗口结束进入后台静默，停止 1 秒 RSSI 轮询，只留心跳回执、FFFD、03/01 与系统蓝牙回调/挂起连接；行车保护期间不重连。不发 RKE。")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    Text(model.passiveHealthSummary)
                        .font(.caption2.monospaced()).foregroundStyle(.secondary)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("复制常驻健康摘要") { UIPasteboard.general.string = model.passiveHealthSummary }
                        .font(.caption)
                    if model.canManualTakeover {
                        Button("人工接手：立即重连（跳过自动退避）") { model.manualTakeover() }
                            .buttonStyle(.bordered)
                        Text("自动退避、弱信号等待或本轮已结束时，点它会取消等待并立刻重建一轮连接；连上并收到车端认证成功通知后，到下方「受控 RKE 单次测试」确认安全，再点一次「解锁一次」或「上锁一次」。不关闭常驻无感；本次人工连接期间暂停自动重连。")
                            .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    } else if model.manualTakeoverActive {
                        Text("人工接手进行中（从点击起最长约 35 秒，超时自动取消并恢复自动常驻）：自动重连已暂停；连上并认证成功后，到下方「受控 RKE 单次测试」确认安全，再点一次「解锁一次」或「上锁一次」。")
                            .font(.caption2).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                        Button("取消人工接手（恢复自动常驻）") { model.cancelManualTakeover() }
                            .buttonStyle(.bordered)
                    }
                    Button("停止常驻无感") { model.setPassiveEnabled(false) }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("启动常驻无感") { model.setPassiveEnabled(true) }
                        .buttonStyle(.borderedProminent)
                        .disabled(!model.canStartPassive)
                    if let blocker = model.passiveStartBlocker {
                        Text("暂不可开启：\(blocker)").font(.caption2).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text("开启后无需手动打开 App：首次启动后由本机 Keychain 恢复钥匙；系统回收后由蓝牙事件或重新打开 App 自动恢复。注意：iOS 在屏幕熄灭时会停止普通广播扫描和 App 定时器，本模式靠保持现有连接、连接 RSSI 与系统挂起连接工作；若连接被系统断开、蓝牙关闭或用户上滑强杀，可能仍需解锁手机并打开 App 恢复。免费签名 7 天过期需重签。")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("感应距离（原厂钥匙距离标定）").font(.subheadline)
                    Picker("感应距离", selection: Binding(get: { model.sensitivityLevel }, set: { model.setSensitivityLevel($0) })) {
                        ForEach(1...5, id: \.self) { level in
                            Text(PresenceModel.sensitivityLabel(level)).tag(level)
                        }
                    }.pickerStyle(.segmented)
                    Text("当前：\(PresenceModel.sensitivityLabel(model.sensitivityLevel))（\(model.sensitivityLevel)/5）· \(model.sensitivityProfileStatusText)")
                        .font(.caption).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("对应车端走近/离车感应距离。切换后若已连接会立即重发 80/10，下次连接用该档标定资料回 02/06。建议现场验证：车尾停留是否提前锁车 → 正常离车是否自动锁车 → 走近主驾车门是否解锁。")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if !model.candidates.isEmpty {
                    Text("先点选候选，再核对完整名称并确认是本车；不确定就停止，不要截图设备列表：").font(.caption).foregroundStyle(.secondary)
                    ForEach(model.candidates.keys.sorted(), id: \.self) { name in
                        Button("\(name) · \(ScanPolicy.signal(model.candidates[name] ?? 127))") {
                            pendingPick = name
                            pendingEpoch = model.candidateEpoch
                        }
                    }
                    // E06 后续：必须属于同一扫描轮次/蓝牙中断代号且候选仍存在，才显示和允许确认。
                    if let pickedName = pendingPick, pendingEpoch == model.candidateEpoch,
                       model.candidates[pickedName] != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("待确认：\(pickedName)").font(.footnote).fixedSize(horizontal: false, vertical: true)
                            HStack {
                                Button("确认是本车，开始指定目标扫描") {
                                    guard pendingEpoch == model.candidateEpoch,
                                          model.candidates[pickedName] != nil else {
                                        pendingPick = nil
                                        return
                                    }
                                    let picked = String(pickedName.suffix(12))
                                    guard ScanPolicy.suffix(picked) != nil else { return }
                                    model.rememberConfirmedSuffix(picked)
                                    pendingPick = nil
                                    if model.running { model.toggle() }
                                    model.suffix = picked
                                    model.toggle()
                                }
                                Button("不是，重选") { pendingPick = nil }
                            }
                        }
                    }
                }
                Divider()
                authStep
                Text("车端测距广播（02/01 触发）：\(model.rangingAdvertiseStatus)")
                    .font(.caption)
                    .foregroundStyle(model.rangingAdvertiseStatus.hasPrefix("广播中") ? Color.green : Color.gray)
                    .fixedSize(horizontal: false, vertical: true)
                Text("03/01 运动状态上报（原厂逻辑）：\(model.appStatusText)")
                    .font(.caption)
                    .foregroundStyle(model.appStatusText.hasPrefix("已上报") ? Color.green : Color.gray)
                    .fixedSize(horizontal: false, vertical: true)
                Text("按原厂 UAES SDK：车端认证成功后注册运动传感器，每 5 秒最多上报一次 03/01：去重力三轴加速度均 < 1 m/s² 上报 04（静止），否则上报 05（移动）。不加车控命令。")
                    .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Toggle("无感循环：走远再返回时自动重连 ICCE（常驻模式自动接管）", isOn: $model.autoRearmEnabled)
                    .font(.caption)
                    .disabled(model.passiveEnabled)
                Text("无感循环状态：\(model.autoRearmStatus)")
                    .font(.caption)
                    .foregroundStyle(model.autoRearmStatus.contains("自动重连（") || model.autoRearmStatus.contains("重建连接（") ? Color.orange : Color.gray)
                    .fixedSize(horizontal: false, vertical: true)
                if model.passiveEnabled {
                    Text("当前处于常驻无感（日常模式）：此开关由常驻模式自动接管并禁用，不需要也不能手动打开。运行方式为 0.92 省电策略：原厂同连接靠近解锁优先；锁车离开后约 2 分钟活跃窗口内允许走远提前重建与靠近重连兜底；窗口结束进入后台静默，只留系统蓝牙回调、挂起连接与低频 RSSI。不发任何 RKE/门锁命令。")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("当前未开启常驻无感：本开关默认关闭，用于手动调试。打开后走远再返回时自动断开并重连一次 ICCE 作为实验兜底（用已连接 RSSI：走远约 6 秒低信号，再走近约 1.5 秒时重连；优先用已记住的车辆蓝牙标识挂起连接，不依赖关屏扫描；使用过 RKE 动作后本轮不再自动重连，失败/超时按原规则恢复）。")
                        .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Button("连接 ICCE") { model.connectIccd() }
                        .disabled(!model.canConnectIccd)
                    if model.connecting || model.linkUp {
                        Button(model.connecting ? "取消连接" : "断开连接") { model.disconnect() }
                    }
                }
                Text("「取消连接 / 断开连接」只结束本次连接尝试并重置尝试计数，不代表本轮结束；常驻无感开启时点它还会同时关闭常驻无感，避免后台立刻自动重连。要结束本轮并保存摘要，请点页面顶部「停止扫描并保存」。")
                    .font(.caption2).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                if !model.currentKeyReady {
                    Text("本机钥匙尚未就绪：请先等第 1 步完成，或回前台自动准备；单纯浏览广播仍可用，连接请求不会被受理。")
                        .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                if model.linkUp && model.authDone && !model.authFailed {
                    Text("注意：这里只表示本地认证响应已发送，不代表车辆认可；结果以现场与日志为准。")
                        .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                }
                Divider()
                DisclosureGroup("受控 RKE 单次测试（需车端认证成功；可选）", isExpanded: $rkeExpanded) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("只在车已停稳挂 P、你站在车旁安全位置、实体钥匙随身时测试。先等横幅显示「车端认证成功，已回执」。每点一次只发一次命令、不自动重试；每轮连接只允许发送一次门锁动作，要再测请断开重连。结果以车灯/门锁实际动作为准。")
                            .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        Text("RKE 状态：\(model.rkeStatus)")
                            .font(.caption).foregroundStyle(model.rkeActionUsed ? Color.orange : Color.gray)
                            .fixedSize(horizontal: false, vertical: true)
                        if model.fieldSnap.carAuthNotify?.hasPrefix("成功") != true {
                            Text("尚未收到车端认证成功通知（03/02 value=00）：按钮保持禁用。")
                                .font(.caption).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
                        }
                        Toggle("我确认现场安全，允许发送一次 RKE 命令", isOn: $rkeConfirm)
                            .font(.caption)
                        HStack {
                            Button("仅 RKE 挑战（不动作）") { model.sendRkeChallenge() }
                            Button("解锁一次") { model.sendRKE(.unlock) }
                            Button("上锁一次") { model.sendRKE(.lock) }
                        }
                        .disabled(!rkeConfirm || !model.canRKE || model.rkeBusy || model.rkeActionUsed)
                    }
                    .padding(.top, 4)
                }
                Divider()
                FieldDiagnosticsView(model: model)
                Divider()
                Text("最近日志").font(.headline)
                ForEach(Array(model.logs.prefix(8).enumerated()), id: \.offset) { _, line in
                    Text(line).font(.caption.monospaced()).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding()
        }
        .buttonStyle(TouchActionStyle())
        .navigationTitle("车旁解锁引导")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("关闭") { dismiss() } }
        .interactiveDismissDisabled(model.busy)
        .overlay {
            // E18 修订：进入后台时整页遮挡，避免应用切换器/录屏露出敏感数字或现场信息；不覆盖 .inactive，确保系统配对弹窗出现时仍可临时查看配对码。
            if scenePhase == .background {
                ZStack {
                    Color(.systemBackground).ignoresSafeArea()
                    VStack(spacing: 8) {
                        Image(systemName: "lock.shield").font(.largeTitle)
                        Text("RisingKey 已进入后台，敏感内容已遮挡").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .privacySensitive()
                .accessibilityLabel("应用已进入后台，敏感内容已遮挡")
            }
        }
        .onAppear {
            model.triggerAutoPrepareKey()
            if model.manualTakeoverActive {
                rkeExpanded = true
                rkeConfirm = false
            }
            if model.fieldSnap.carAuthNotify?.hasPrefix("成功") == true, authSuccessAt == nil {
                authSuccessAt = Date()
            }
        }
        .onChange(of: model.fieldSnap.carAuthNotify) { _, newValue in
            if newValue?.hasPrefix("成功") == true {
                if authSuccessAt == nil { authSuccessAt = Date() }
            } else {
                authSuccessAt = nil
            }
        }
        .onChange(of: model.running) { _, _ in pendingPick = nil }
        .onChange(of: model.manualTakeoverActive) { _, active in
            // 人工接手时展开受控 RKE 区，并要求重新确认现场安全（不沿用上次确认）。
            if active {
                rkeExpanded = true
                rkeConfirm = false
            }
        }
        .onChange(of: model.candidateEpoch) { _, _ in pendingPick = nil }
        .onChange(of: model.computedPairingCode) { _, _ in hidePairingCodeNow() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { hidePairingCodeNow() }
        }
        .onDisappear {
            hidePairingCodeNow()
            model.noteGuideClosed()
        }
    }

    private var guideHeadline: String {
        if model.manualTakeoverActive {
            if model.fieldSnap.carAuthNotify?.hasPrefix("成功") == true { return "人工接手：车端认证成功" }
            if model.linkUp { return "人工接手：已连接" }
            return model.connecting ? "人工接手：正在连接…" : "人工接手：等待本车广播"
        }
        if let auth = model.fieldSnap.carAuthNotify {
            return auth.hasPrefix("成功") ? "车端认证成功，已回执" : "车端认证失败"
        }
        if model.fieldSnap.authFailed { return "认证失败" }
        if model.authDone || model.fieldSnap.localResponseSent { return "本地响应已发送，等待车端认证结果" }
        if model.linkUp { return "已连接，等待车端认证帧" }
        if model.connecting { return "正在连接…" }
        if model.running && model.targetFresh && !model.conflict { return "已命中本车广播" }
        if model.running { return "正在扫描本车广播…" }
        if model.currentKeyReady { return "准备就绪，可以开始扫描" }
        return "等待钥匙载入"
    }

    private var guideInstruction: String {
        if model.manualTakeoverActive {
            if model.fieldSnap.carAuthNotify?.hasPrefix("成功") == true {
                return "人工接手：车端认证成功。确认车已停稳挂 P、你在车旁安全位置，到下方「受控 RKE 单次测试」勾选安全确认后，按需点一次「解锁一次」或「上锁一次」；每连接只允许一次门控动作，不自动重试。"
            }
            if model.linkUp {
                return "人工接手：已连接，等待车端认证通知；成功后到下方「受控 RKE 单次测试」手动点一次解锁或上锁。"
            }
            return "人工接手已取消自动退避，正在立即重连；连上并等横幅显示认证成功后，到下方「受控 RKE 单次测试」确认安全，再点一次解锁或上锁。"
        }
        if let auth = model.fieldSnap.carAuthNotify {
            if auth.hasPrefix("成功") {
                return "车端已确认认证并已回执。保持连接观察约 1–2 分钟；不要点 RKE、不要断开或离开本页。时间到后点顶部「停止扫描并保存」，再点上方「复制安全摘要」「复制原始诊断」。"
            }
            return "已记录失败，不重试。点顶部「停止扫描并保存」，把安全摘要和原始诊断发开发者。"
        }
        if model.fieldSnap.authFailed {
            return "不要重复连接。点顶部「停止扫描并保存」，把安全摘要和原始诊断发开发者。"
        }
        if model.authDone || model.fieldSnap.localResponseSent {
            return "本地认证响应已发，等待车端认证通知；不要点 RKE、不要断开。若 1–2 分钟仍无新帧，直接点「停止扫描并保存」并发原始诊断。"
        }
        if model.linkUp { return "保持连接 1–2 秒等待车端发认证帧；不要点 RKE、不要重复点连接。" }
        if model.connecting { return "等待连接与通知订阅完成，不要重复点「连接 ICCE」。" }
        if model.running && model.targetFresh && !model.conflict { return "点下方「连接 ICCE」一次；若弹出 iOS 加密配对提示，按页面说明手动确认/输入一次。" }
        if model.running { return "保持手机亮屏、App 在前台，等待 1–2 秒命中本车广播。" }
        if model.currentKeyReady { return "点第 2 步「开始扫描（留空浏览）」，在候选里点选本车并确认。" }
        return "\(model.keyPrepStatusText)。联网回前台会自动准备，或在第 1 步点「下载钥匙」。"
    }

    private var guideIcon: String {
        if let auth = model.fieldSnap.carAuthNotify {
            return auth.hasPrefix("成功") ? "checkmark.shield.fill" : "xmark.octagon.fill"
        }
        if model.fieldSnap.authFailed { return "xmark.octagon.fill" }
        if model.authDone || model.fieldSnap.localResponseSent || model.linkUp || model.connecting { return "clock.fill" }
        if model.running && model.targetFresh && !model.conflict { return "antenna.radiowaves.left.and.right" }
        if model.currentKeyReady { return "key.fill" }
        return "key.slash"
    }

    private var guideTint: Color {
        if let auth = model.fieldSnap.carAuthNotify {
            return auth.hasPrefix("成功") ? .green : .red
        }
        if model.fieldSnap.authFailed { return .red }
        if model.authDone || model.fieldSnap.localResponseSent || model.linkUp || model.connecting { return .orange }
        if model.running && model.targetFresh && !model.conflict { return .green }
        return .gray
    }

    private func observationText(now: Date, start: Date) -> String {
        let secs = max(0, Int(now.timeIntervalSince(start)))
        if secs >= 120 {
            return "已保持 \(secs) 秒（达到 2 分钟）：可以点顶部「停止扫描并保存」"
        }
        return "观察保持中 \(secs) 秒 / 建议至少 120 秒；不要点 RKE、不要断开"
    }

    private func observationDone(now: Date, start: Date) -> Bool {
        now.timeIntervalSince(start) >= 120
    }

    private func hidePairingCodeNow() {
        pairingCodeHideTask?.cancel()
        pairingCodeHideTask = nil
        if pairingCodeRevealed { pairingCodeRevealed = false }
    }

    private func togglePairingCodeReveal() {
        pairingCodeHideTask?.cancel()
        pairingCodeHideTask = nil
        if pairingCodeRevealed {
            pairingCodeRevealed = false
            return
        }
        pairingCodeRevealed = true
        pairingCodeHideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard !Task.isCancelled else { return }
            pairingCodeRevealed = false
        }
    }

    @ViewBuilder
    private var authStep: some View {
        let state = authState
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: state.symbol).foregroundStyle(state.tint)
                Text("连接并完成蓝牙认证").font(.headline)
            }
            Text(authText).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var authState: GuideStepState {
        if model.authFailed || model.fieldSnap.status == "失败" { return .failed }
        if model.linkUp && model.authDone { return .pending }
        if model.linkUp { return .pending }
        if model.connecting { return .pending }
        return .todo
    }

    private var authText: String {
        if model.authFailed || model.fieldSnap.status == "失败" {
            return "蓝牙认证异步失败：已撤回本地完成标记并禁用动作；请「断开连接」后重新开始本轮。"
        }
        if let carAuth = model.fieldSnap.carAuthNotify {
            return "车端认证通知：\(carAuth)；本地流程已完成，但车辆确认与车控授权仍未知（未发送任何 RKE/门锁动作）。"
        }
        if model.linkUp && model.authDone {
            return "本地认证响应已发送（车辆未确认）——不是认证通过，不代表车辆认可。"
        }
        if model.linkUp {
            return "蓝牙链路已就绪（未认证），等待车端认证帧…"
        }
        if model.connecting {
            return "正在连接并等待服务与通知订阅；可点「取消连接」。"
        }
        return "未连接：先确认第 2 步目标新鲜，再点「连接 ICCE」。"
    }

    @ViewBuilder
    private func step(_ n: Int, _ title: String, ok: Bool, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: ok ? "checkmark.circle.fill" : "\(n).circle")
                    .foregroundStyle(ok ? .green : .secondary)
                Text(title).font(.headline)
            }
            Text(text).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
