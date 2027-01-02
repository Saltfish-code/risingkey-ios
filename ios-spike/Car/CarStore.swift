import Foundation
import Combine

/// 车控界面的状态中心。只通过 `CarServicing` 拿数据；预览用 `MockCarService`，真机用 `CloudCarService`。
@MainActor
final class CarStore: ObservableObject {
    @Published private(set) var snapshot = CarSnapshot()
    @Published private(set) var scenes: [TravelScene] = []
    @Published private(set) var trips = TripsPayload.empty
    @Published var tripPeriod: TripPeriod = .today
    @Published private(set) var operationLog: [CarCommandReceipt] = []
    @Published var activeReceipt: CarCommandReceipt?
    @Published private(set) var reviewReceipt: CarCommandReceipt?
    @Published private(set) var activeSceneJob: TravelScene?
    @Published private(set) var isLoadingSnapshot = false
    /// 0.102：正在唤醒车辆（手动或指令前自动唤醒），界面据此显示唤醒状态。
    @Published private(set) var isWaking = false
    @Published private(set) var wakeStatusText: String?
    @Published private(set) var syncingSceneId: Int64?
    @Published private(set) var sceneActionSceneId: Int64?
    @Published private(set) var isSavingScene = false
    @Published private(set) var sceneReloadNotice: String?
    @Published private(set) var needsReview = false
    @Published private(set) var blockedLabel: String?
    @Published var toast: String?
    @Published var lastError: String?
    @Published private(set) var keyState: VehicleKeyState

    let keyBridge: VehicleKeyBridge
    let service: CarServicing
    private let resolver: CloudCommandResolver?
    private let clientId: String
    let vehicleKey: String
    private var policy: CommandRunPolicy
    private var commandTask: Task<Void, Never>?
    private var sequenceTask: Task<Void, Never>?
    private var sequenceID: UUID?
    private var lastTerminalReceipt: CarCommandReceipt?
    private var refreshGate = CarRefreshGate()
    private var sceneOperationID: UUID?
    private var toastTask: Task<Void, Never>?
    private var lastRecordedSnapshotSignature: String?

    init(service: CarServicing, keyBridge: VehicleKeyBridge, resolver: CloudCommandResolver? = nil,
         clientId: String = "risingkey-ios", vehicleKey: String = "default",
         policy: CommandRunPolicy? = nil) {
        self.service = service
        self.keyBridge = keyBridge
        self.resolver = resolver
        self.clientId = clientId
        self.vehicleKey = vehicleKey
        self.policy = policy ?? CommandRunPolicy()
        self.keyState = keyBridge.state
        if let mock = service as? MockCarService {
            self.snapshot = mock.snapshot
            self.scenes = mock.scenes
            self.trips = mock.trips
        }
        keyBridge.onStateChange = { [weak self] state in
            self?.keyState = state
            self?.applyKeyStateToSnapshot(state)
        }
    }

    private func applyKeyStateToSnapshot(_ state: VehicleKeyState) {
        if snapshot.key == nil { snapshot.key = CarSnapshot.Key() }
        snapshot.key?.bleConnected = state.connected
        snapshot.key?.passiveArmed = state.passiveArmed
        snapshot.key?.sensitivity = state.sensitivity.rawValue
        snapshot.key?.lastAuthAt = state.lastAuthAt
        if state.keyStatus != .unknown { snapshot.key?.status = state.keyStatus }
        if let validUntil = state.validUntil { snapshot.key?.validUntil = validUntil }
        if let masked = state.keyIdMasked { snapshot.key?.keyIdMasked = masked }
    }

    // MARK: - 派生展示

    var isCommandBusy: Bool { commandTask != nil || sequenceTask != nil }
    var isSceneActionBusy: Bool { sceneActionSceneId != nil || isSavingScene || sceneOperationID != nil }

    func beginSceneAction() -> UUID? {
        guard !isSceneActionBusy else { return nil }
        let id = UUID()
        sceneOperationID = id
        return id
    }

    func endSceneAction(_ id: UUID) {
        if sceneOperationID == id { sceneOperationID = nil }
    }

    private func canUseSceneAction(_ operationID: UUID?) -> Bool {
        if let operationID { return sceneOperationID == operationID }
        return !isSceneActionBusy
    }

    var reviewDescription: String? {
        guard needsReview else { return nil }
        if let message = reviewReceipt?.error?.message, !message.isEmpty { return message }
        if let detail = reviewReceipt?.detail, !detail.isEmpty { return detail }
        return "结果未确认，请现场核实后再操作"
    }

    /// 首页车模下方小字：最近一条操作记录，没有就显示最近预约。
    var lastOperation: CarCommandReceipt? { operationLog.first }

    var appointmentSummary: String {
        let enabled = scenes.filter { $0.isAppointmentOn || $0.isRunning }
        if enabled.isEmpty { return "未预约" }
        let names = enabled.map { $0.name.replacingOccurrences(of: "出行", with: "") }
        let unique = Array(Set(names)).sorted()
        return "已预约 " + unique.joined(separator: "·")
    }

    var enabledAppointmentCount: Int {
        scenes.reduce(0) { $0 + $1.enabledPeriodCount }
    }

    var latestAppointmentLine: String? {
        let candidates = scenes.flatMap { scene in
            scene.enabledPeriods.map { (scene.name, $0) }
        }
        guard let first = candidates.min(by: { ($0.1.hour, $0.1.minutes) < ($1.1.hour, $1.1.minutes) }) else { return nil }
        return "智慧出行 · \(first.0) 已预约 · \(first.1.timeText)"
    }

    var latestTrip: TripsPayload.Trip? { trips.trips.first }

    var lastSyncText: String {
        guard let date = snapshot.vehicle.lastSyncAt else { return "尚未同步" }
        let seconds = max(0, Int(Date().timeIntervalSince(date)))
        if seconds < 5 { return "刚刚同步" }
        if seconds < 60 { return "已同步 · \(seconds) 秒前" }
        return "已同步 · \(seconds / 60) 分钟前"
    }

    // MARK: - 数据刷新

    /// 0.101: 前台车控页轮询车况的间隔（秒）。
    static let activeSnapshotRefreshInterval: TimeInterval = 15

    /// 0.101: 前台期间循环拉取车况，不弹 spinner；任务取消即退出。
    func runActiveSnapshotRefresh(intervalNanoseconds: UInt64? = nil) async {
        let interval = intervalNanoseconds ?? UInt64(Self.activeSnapshotRefreshInterval * 1_000_000_000)
        while !Task.isCancelled {
            await refreshSnapshot()
            do {
                try await Task.sleep(nanoseconds: interval)
            } catch {
                break
            }
        }
    }

    func refreshSnapshot(showSpinner: Bool = false) async {
        let token = refreshGate.begin(vehicleKey: vehicleKey, showSpinner: showSpinner)
        isLoadingSnapshot = refreshGate.isLoading
        defer {
            if refreshGate.finish(token) {
                isLoadingSnapshot = false
            }
        }
        do {
            let fresh = try await service.fetchSnapshot()
            guard refreshGate.isCurrent(token), !Task.isCancelled else { return }
            snapshot = fresh
            lastError = nil
            // 钥匙状态来自桥接层，云端快照不覆盖本地蓝牙连接状态。
            if snapshot.key == nil { snapshot.key = CarSnapshot.Key() }
            if snapshot.key?.passiveArmed == nil { snapshot.key?.passiveArmed = keyBridge.state.passiveArmed }
            if snapshot.key?.sensitivity == nil { snapshot.key?.sensitivity = keyBridge.state.sensitivity.rawValue }
            recordSnapshotIfChanged(snapshot)
        } catch let error as CarCloudError {
            guard refreshGate.isCurrent(token), !Task.isCancelled else { return }
            lastError = error.userMessage
        } catch {
            guard refreshGate.isCurrent(token), !Task.isCancelled else { return }
            lastError = "车辆状态读取失败"
        }
    }

    private static func snapshotText(_ value: Bool?) -> String { value.map { $0 ? "true" : "false" } ?? "-" }
    private static func snapshotText(_ value: Int?) -> String { value.map(String.init) ?? "-" }
    private static func snapshotText(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "-" }
        return String(format: "%.1f", value)
    }

    /// 0.102 诊断记录：快照关键字段签名，相同签名不重复记录；只含状态，不含 VIN/账号/令牌。
    private static func snapshotSignature(_ s: CarSnapshot) -> String {
        var parts: [String] = [
            snapshotText(s.vehicle.online),
            snapshotText(s.security?.locked),
            snapshotText(s.battery?.soc),
            snapshotText(s.climate?.power),
            snapshotText(s.security?.trunkOpen),
            snapshotText(s.battery?.chargeStatusCode),
            snapshotText(s.battery?.chargeLimitPct),
            snapshotText(s.battery?.reserveEnabled),
            s.battery?.reserveStart ?? "-",
            s.battery?.reserveEnd ?? "-",
            snapshotText(s.climate?.driverHeat),
            snapshotText(s.climate?.passengerHeat),
            snapshotText(s.climate?.driverVent),
            snapshotText(s.climate?.passengerVent)
        ]
        if let location = s.location, CarCoordinate.isValid(latitude: location.lat, longitude: location.lng),
           let lat = location.lat, let lng = location.lng {
            parts.append(String(format: "%.6f", lat))
            parts.append(String(format: "%.6f", lng))
            parts.append(location.updatedAt.map { String(Int($0.timeIntervalSince1970)) } ?? "-")
            parts.append(location.coordSysFmt.map(String.init) ?? "-")
        } else {
            parts.append("no-location")
        }
        return parts.joined(separator: "|")
    }

    private func recordSnapshotIfChanged(_ s: CarSnapshot) {
        let signature = Self.snapshotSignature(s)
        guard signature != lastRecordedSnapshotSignature else { return }
        lastRecordedSnapshotSignature = signature
        func text(_ value: Bool?) -> String { value.map { $0 ? "true" : "false" } ?? "--" }
        func text(_ value: Int?) -> String { value.map(String.init) ?? "--" }
        var details: [String: String] = [
            "online": text(s.vehicle.online),
            "lock": text(s.security?.locked),
            "soc": s.battery?.soc.map { String(format: "%.0f", $0) } ?? "--",
            "ac": text(s.climate?.power),
            "trunk": text(s.security?.trunkOpen),
            "chargeStatus": text(s.battery?.chargeStatusCode),
            "chargeLimit": s.battery?.chargeLimitPct.map { String(format: "%.0f", $0) } ?? "--",
            "reserveEnabled": text(s.battery?.reserveEnabled),
            "reserveStart": s.battery?.reserveStart ?? "--",
            "reserveEnd": s.battery?.reserveEnd ?? "--",
            "driverHeat": text(s.climate?.driverHeat),
            "passengerHeat": text(s.climate?.passengerHeat),
            "driverVent": text(s.climate?.driverVent),
            "passengerVent": text(s.climate?.passengerVent)
        ]
        if let location = s.location, CarCoordinate.isValid(latitude: location.lat, longitude: location.lng),
           let lat = location.lat, let lng = location.lng {
            details["lat"] = String(format: "%.6f", lat)
            details["lng"] = String(format: "%.6f", lng)
            if let updatedAt = location.updatedAt {
                details["locationEventAt"] = String(Int(updatedAt.timeIntervalSince1970))
            }
            details["coordSysFmt"] = location.coordSysFmt.map(String.init) ?? "--"
        }
        AutoEventRecorder.shared.record(category: "vehicle", event: "snapshot", details: details)
    }

    func refreshAll() async {
        await refreshSnapshot(showSpinner: true)
        await refreshScenes()
        await refreshTrips()
    }

    func refreshTrips() async {
        do {
            trips = try await service.fetchTrips(period: tripPeriod)
        } catch {
            // 行程接口未接入时保持空态，不编造数据。
        }
    }

    func selectTripPeriod(_ period: TripPeriod) async {
        tripPeriod = period
        await refreshTrips()
    }

    /// 手动唤醒入口；已在唤醒中时忽略重复点击。
    func wakeUp() async {
        guard !isWaking else { return }
        _ = await wakeVehicleAndWait()
    }

    /// 0.102：发送唤醒并轮询车况，最多等 60 秒（每 2.5 秒刷新一次），确认在线返回 true。
    @discardableResult
    private func wakeVehicleAndWait() async -> Bool {
        if isWaking {
            // 已有唤醒在进行（例如用户手动点过），等待它结束再按当前在线状态返回。
            let waitDeadline = Self.monotonicNow() + 62
            while isWaking && !Task.isCancelled && Self.monotonicNow() < waitDeadline {
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            return snapshot.vehicle.online == true
        }
        isWaking = true
        wakeStatusText = "正在唤醒车辆…"
        let startedAt = Self.monotonicNow()
        AutoEventRecorder.shared.record(category: "wake", event: "start")
        defer {
            isWaking = false
            wakeStatusText = nil
        }
        do {
            try await service.wakeUp()
            showToast("已发送唤醒请求，正在唤醒车辆…")
        } catch let error as CarCloudError {
            AutoEventRecorder.shared.record(category: "wake", event: "failed", details: ["error": error.userMessage])
            lastError = error.userMessage
            showToast(error.userMessage)
            return false
        } catch {
            AutoEventRecorder.shared.record(category: "wake", event: "failed", details: ["error": "唤醒失败"])
            lastError = "唤醒失败"
            showToast("唤醒失败")
            return false
        }
        let deadline = startedAt + 60
        while Self.monotonicNow() < deadline {
            if Task.isCancelled { return false }
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            if Task.isCancelled { return false }
            await refreshSnapshot()
            if Task.isCancelled { return false }
            if snapshot.vehicle.online == true {
                let elapsed = String(format: "%.1f", Self.monotonicNow() - startedAt)
                AutoEventRecorder.shared.record(category: "wake", event: "online", details: ["elapsed": elapsed])
                showToast("车辆已在线")
                return true
            }
        }
        AutoEventRecorder.shared.record(category: "wake", event: "timeout", details: ["elapsed": "60"])
        lastError = "唤醒超时，请稍后重试"
        showToast("唤醒超时，请稍后重试")
        return false
    }

    /// 自动唤醒失败/超时后不提交原指令，按“明确未提交”结束本轮指令门禁。
    private func failForWakeTimeout() {
        let err = CarCommandError(code: "WAKE_TIMEOUT", message: "唤醒超时，请稍后重试", retryable: true)
        if let receipt = policy.submissionFailed(err, certain: true, now: Self.monotonicNow()) {
            complete(receipt)
        } else {
            finishCommand(nil)
        }
    }

    // MARK: - 车控指令

    /// 用户触发的单条指令入口；合成序列执行期间忽略其他点击。
    @discardableResult
    func send(_ command: CarCommand) -> CarCommandAdmission {
        guard commandTask == nil, sequenceTask == nil else {
            return reject("上一条指令还在执行，请稍候再试")
        }
        return dispatch(command)
    }

    private func dispatch(_ command: CarCommand, fromSequence: Bool = false) -> CarCommandAdmission {
        guard let valid = command.validated() else {
            return reject("参数不合法")
        }
        guard commandTask == nil else {
            return reject("上一条指令还在执行，请稍候再试")
        }
        guard !policy.needsReview else {
            publishPolicyState()
            return reject("上一条指令结果未确认，请先现场核实")
        }
        lastTerminalReceipt = nil
        if shouldUseBLE(valid) {
            guard let task = makeBLETask(valid) else {
                return reject("蓝牙钥匙不可用")
            }
            commandTask = task
            return .accepted
        }
        if service.isMock {
            // 预览替身：直接取每个动作的第一候选，让所有界面交互都能演示回执流程。
            guard let type = CloudCommandTable.commandType(for: valid),
                  let candidate = CloudCommandTable.candidates(for: valid).first else {
                return reject("该指令在预览里未接入")
            }
            let resolved = ResolvedCloudCommand(contractType: valid.contractType, commandType: type,
                                                label: valid.label, application: candidate.application)
            return startCloud(valid, resolved: resolved)
        }
        guard let resolver, let resolved = resolver.resolve(valid) else {
            return reject("该指令尚未完成真机字段验证，暂不发送")
        }
        return startCloud(valid, resolved: resolved)
    }

    /// 按顺序执行一组合成动作（例如快速降温 = 开空调 + 设 18°C）。上一条确认后才发下一条；
    /// 任意一条失败或进入人工复核立即停止，不重试。
    @discardableResult
    func sendSequence(_ commands: [CarCommand]) -> CarCommandAdmission {
        guard !commands.isEmpty else { return reject("没有可执行的指令") }
        guard commandTask == nil, sequenceTask == nil else {
            return reject("上一条指令还在执行，请稍候再试")
        }
        guard !policy.needsReview else {
            publishPolicyState()
            return reject("上一条指令结果未确认，请先现场核实")
        }
        for command in commands {
            guard let valid = command.validated() else { return reject("参数不合法") }
            if !service.isMock && !shouldUseBLE(valid) {
                guard let resolver, resolver.resolve(valid) != nil else {
                    return reject("该指令尚未完成真机字段验证，暂不发送")
                }
            }
            if service.isMock {
                guard let type = CloudCommandTable.commandType(for: valid),
                      !CloudCommandTable.candidates(for: valid).isEmpty else {
                    return reject("该指令在预览里未接入")
                }
                _ = type
            }
        }
        let id = UUID()
        sequenceID = id
        sequenceTask = Task { @MainActor [weak self] in
            defer {
                if let self, self.sequenceID == id {
                    self.sequenceTask = nil
                    self.sequenceID = nil
                    self.publishPolicyState()
                }
            }
            for (index, command) in commands.enumerated() {
                guard let self, !Task.isCancelled, self.sequenceID == id else { return }
                let admission = self.dispatch(command, fromSequence: true)
                guard admission.isAccepted else { return }
                while self.commandTask != nil {
                    if Task.isCancelled || self.sequenceID != id { return }
                    try? await Task.sleep(nanoseconds: 80_000_000)
                }
                if Task.isCancelled || self.sequenceID != id { return }
                guard let receipt = self.lastTerminalReceipt, receipt.status == .confirmed else { return }
                if index < commands.count - 1 {
                    let waitSeconds = self.policy.limits.cooldown + 0.15
                    let deadline = Self.monotonicNow() + waitSeconds
                    while Self.monotonicNow() < deadline {
                        if Task.isCancelled || self.sequenceID != id { return }
                        try? await Task.sleep(nanoseconds: 50_000_000)
                    }
                }
            }
        }
        return .accepted
    }

    func cancelSequence() {
        guard sequenceTask != nil else { return }
        sequenceTask?.cancel()
        sequenceTask = nil
        sequenceID = nil
        publishPolicyState()
    }

    private func shouldUseBLE(_ command: CarCommand) -> Bool {
        let state = keyBridge.state
        guard state.canSendRKE, state.keyStatus != .notActivated else { return false }
        switch command {
        case .lock, .trunkOpen: return true
        default: return false
        }
    }

    private func makeBLETask(_ command: CarCommand) -> Task<Void, Never>? {
        let bridge = keyBridge
        let task = Task { @MainActor [weak self] in
            let receipt: CarCommandReceipt
            switch command {
            case .lock(let locked):
                receipt = locked ? await bridge.rkeLock() : await bridge.rkeUnlock()
            case .trunkOpen:
                receipt = await bridge.rkeOpenTrunk()
            case .seek(let start, let seconds):
                receipt = start ? await bridge.rkeSeek(durationSec: seconds) : await bridge.rkeStopSeek()
            default:
                return
            }
            guard let self else { return }
            // 0.102 三通道回退：蓝牙上锁失败且云端可解析时改走云端，不展示蓝牙失败回执。
            if case .lock = command,
               receipt.status == .failed,
               receipt.error?.code == CarCommandError.bleUnavailable.code,
               let resolver = self.resolver,
               let resolved = resolver.resolve(command) {
                let admission = self.startCloud(command, resolved: resolved)
                if !admission.isAccepted {
                    // 云端也未受理（例如冷却中）：结束本轮指令，避免 commandTask 卡住。
                    self.finishCommand(nil)
                }
                return
            }
            self.complete(receipt)
        }
        return task
    }

    /// 进入云端指令门禁。返回 nil 表示已进入 submitting，可继续提交；否则是拒绝结果（已 toast）。
    private func beginCloudCommand(contractType: String, label: String, highRisk: Bool) -> CarCommandAdmission? {
        let intent = CommandRunPolicy.Intent(requestKey: UUID().uuidString,
                                             contractType: contractType,
                                             label: label,
                                             highRisk: highRisk,
                                             channel: .cloud)
        switch policy.begin(intent, now: Self.monotonicNow()) {
        case .submit:
            publishPolicyState()
            return nil
        case .busy:
            return reject("上一条指令还在执行，请稍候再试")
        case .needsReview:
            publishPolicyState()
            return reject("上一条指令结果未确认，请先现场核实")
        case .cooldown(let seconds):
            return reject(String(format: "操作太频繁，%.1f 秒后再试", seconds))
        case .duplicate:
            return reject("重复指令已忽略")
        }
    }

    private func startCloud(_ command: CarCommand, resolved: ResolvedCloudCommand) -> CarCommandAdmission {
        if let refusal = beginCloudCommand(contractType: resolved.contractType, label: resolved.label,
                                           highRisk: command.requiresConfirmation) {
            return refusal
        }
        AutoEventRecorder.shared.record(category: "command", event: "intent", details: [
            "contractType": resolved.contractType,
            "label": resolved.label,
            "channel": "cloud",
            "application": CarJSON.object(resolved.application).scalarSummary
        ])
        let service = self.service
        let clientId = self.clientId
        commandTask = Task { @MainActor [weak self] in
            guard let self else { return }
            if self.snapshot.vehicle.online == false {
                let online = await self.wakeVehicleAndWait()
                if !online {
                    self.failForWakeTimeout()
                    return
                }
            }
            let submission: CloudSubmitResult
            do {
                submission = try await service.submitCloudCommand(resolved, clientId: clientId)
            } catch {
                self.handleSubmitFailure(error)
                return
            }
            guard let pending = self.policy.submitted(commandId: submission.commandId,
                                                       channel: submission.channel,
                                                       now: Self.monotonicNow()) else {
                self.finishCommand(nil)
                return
            }
            self.activeReceipt = pending
            self.publishPolicyState()

            while !Task.isCancelled {
                if self.policy.pollTick(now: Self.monotonicNow()) == .timedOut {
                    self.complete(self.policy.lastReceipt)
                    return
                }
                let interval = self.policy.limits.pollInterval
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                if Task.isCancelled { return }
                do {
                    let outcome = try await service.pollCloudCommand(commandId: submission.commandId,
                                                                      eventId: submission.eventId,
                                                                      clientId: clientId)
                    if let receipt = self.policy.apply(outcome, now: Self.monotonicNow()) {
                        self.complete(receipt)
                        return
                    }
                } catch let error as CarCloudError where error.isTokenExpired {
                    if let receipt = self.policy.apply(.unknown(detail: "登录已过期"), now: Self.monotonicNow()) {
                        self.complete(receipt)
                        return
                    }
                } catch {
                    // 查询回执失败不猜结果，继续轮询到超时转人工复核。
                }
            }
        }
        return .accepted
    }

    /// 0.102 充电/预约控制入口：与 `send` 共用单指令门禁、冷却与轮询，但走充电服务接口。
    @discardableResult
    func sendCharge(_ command: CarChargeCommand) -> CarCommandAdmission {
        guard commandTask == nil, sequenceTask == nil else {
            return reject("上一条指令还在执行，请稍候再试")
        }
        guard !policy.needsReview else {
            publishPolicyState()
            return reject("上一条指令结果未确认，请先现场核实")
        }
        lastTerminalReceipt = nil
        if let refusal = beginCloudCommand(contractType: command.contractType, label: command.label, highRisk: false) {
            return refusal
        }
        AutoEventRecorder.shared.record(category: "command", event: "intent", details: [
            "contractType": command.contractType,
            "label": command.label,
            "channel": "cloud",
            "path": command.path,
            "application": CarJSON.object(command.application).scalarSummary
        ])
        let service = self.service
        commandTask = Task { @MainActor [weak self] in
            guard let self else { return }
            if self.snapshot.vehicle.online == false {
                let online = await self.wakeVehicleAndWait()
                if !online {
                    self.failForWakeTimeout()
                    return
                }
            }
            let submission: CloudSubmitResult
            do {
                submission = try await service.submitChargeCommand(command)
            } catch {
                self.handleSubmitFailure(error)
                return
            }
            guard let pending = self.policy.submitted(commandId: submission.commandId,
                                                       channel: submission.channel,
                                                       now: Self.monotonicNow()) else {
                self.finishCommand(nil)
                return
            }
            self.activeReceipt = pending
            self.publishPolicyState()

            while !Task.isCancelled {
                if self.policy.pollTick(now: Self.monotonicNow()) == .timedOut {
                    self.complete(self.policy.lastReceipt)
                    return
                }
                let interval = self.policy.limits.pollInterval
                try? await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
                if Task.isCancelled { return }
                do {
                    let outcome = try await service.pollChargeCommand(commandId: submission.commandId,
                                                                      eventId: submission.eventId)
                    if let receipt = self.policy.apply(outcome, now: Self.monotonicNow()) {
                        self.complete(receipt)
                        return
                    }
                } catch let error as CarCloudError where error.isTokenExpired {
                    if let receipt = self.policy.apply(.unknown(detail: "登录已过期"), now: Self.monotonicNow()) {
                        self.complete(receipt)
                        return
                    }
                } catch {
                    // 查询回执失败不猜结果，继续轮询到超时转人工复核。
                }
            }
        }
        return .accepted
    }

    private func handleSubmitFailure(_ error: Error) {
        let cloud = error as? CarCloudError
        let certain: Bool
        let mapped: CarCommandError
        switch cloud {
        case .tokenExpired:
            certain = true
            mapped = .authExpired
        case .business(_, let message):
            certain = true
            mapped = CarCommandError(code: "COMMAND_REJECTED",
                                     message: message.isEmpty ? "服务未接受该指令" : message,
                                     retryable: false)
        case .http(let code) where (400..<500).contains(code):
            certain = true
            mapped = CarCommandError(code: "COMMAND_REJECTED", message: "服务拒绝（HTTP \(code)）", retryable: false)
        case .transport, .http, .malformed:
            certain = false
            mapped = .unknown
        case .invalidURL:
            certain = true
            mapped = CarCommandError(code: "UNKNOWN", message: "接口地址无效", retryable: false)
        case .none:
            certain = false
            mapped = .unknown
        }
        if let receipt = policy.submissionFailed(mapped, certain: certain, now: Self.monotonicNow()) {
            complete(receipt, refresh: false)
        } else {
            finishCommand(nil)
            lastTerminalReceipt = nil
        }
    }

    /// 人工现场核实后解除复核阻塞。
    func acknowledgeReview() {
        policy.acknowledgeReview(now: Self.monotonicNow())
        publishPolicyState()
        activeReceipt = nil
        reviewReceipt = nil
        lastTerminalReceipt = nil
        showToast("已解除复核阻塞，可继续操作")
    }

    func reopenReview() {
        guard policy.needsReview else { return }
        if reviewReceipt == nil {
            reviewReceipt = CarCommandReceipt(
                id: "review",
                commandType: "review",
                label: policy.blockedLabel ?? "上一条指令",
                channel: .cloud,
                status: .needsReview,
                acceptedAt: Date(),
                completedAt: Date(),
                error: .needsReview,
                detail: "结果未确认"
            )
        }
        activeReceipt = reviewReceipt
    }

    func dismissReceipt() {
        guard activeReceipt?.isTerminal == true else { return }
        activeReceipt = nil
    }

    private func complete(_ receipt: CarCommandReceipt?, refresh: Bool = true) {
        if let receipt {
            var recordDetails: [String: String] = [
                "status": receipt.status.rawValue,
                "channel": receipt.channel.rawValue,
                "commandType": receipt.commandType,
                "receiptIdTail": String(receipt.id.suffix(6))
            ]
            if let error = receipt.error {
                recordDetails["errorCode"] = error.code
                recordDetails["errorMessage"] = error.message
            }
            if let detail = receipt.detail {
                recordDetails["detail"] = detail
            }
            AutoEventRecorder.shared.record(category: "command", event: "result", details: recordDetails)
            lastTerminalReceipt = receipt
            if receipt.status == .timeout || receipt.status == .needsReview {
                reviewReceipt = receipt
            }
            activeReceipt = receipt
            operationLog.insert(receipt, at: 0)
            if operationLog.count > 30 { operationLog.removeLast(operationLog.count - 30) }
            switch receipt.status {
            case .confirmed:
                showToast("\(receipt.label) · 已确认")
            case .failed:
                showToast(receipt.error?.message ?? "指令失败")
            case .timeout, .needsReview:
                showToast(receipt.error?.message ?? "结果未确认，请现场核实")
            case .pending:
                break
            }
        }
        finishCommand(receipt.map { $0.status == .confirmed && refresh })
    }

    private func finishCommand(_ shouldRefresh: Bool?) {
        commandTask = nil
        publishPolicyState()
        if shouldRefresh == true, !service.isMock {
            Task { [weak self] in await self?.refreshSnapshot() }
        } else if shouldRefresh == true, let mock = service as? MockCarService {
            snapshot = mock.snapshot
        }
    }

    private func publishPolicyState() {
        needsReview = policy.needsReview
        blockedLabel = policy.blockedLabel
        if !needsReview {
            reviewReceipt = nil
        }
    }

    private func reject(_ reason: String) -> CarCommandAdmission {
        showToast(reason)
        return .rejected(reason)
    }

    private static func monotonicNow() -> Double {
        ProcessInfo.processInfo.systemUptime
    }

    // MARK: - 智慧出行 / 场景

    @discardableResult
    func refreshScenes() async -> Bool {
        do {
            scenes = try await service.fetchScenes()
            sceneReloadNotice = nil
            return true
        } catch let error as CarCloudError {
            lastError = error.userMessage
            return false
        } catch {
            lastError = "场景列表读取失败"
            return false
        }
    }

    @discardableResult
    func retrySceneReload() async -> Bool {
        let ok = await refreshScenes()
        if ok {
            showToast("场景列表已重新加载")
        } else {
            showToast(lastError ?? "场景列表读取失败")
        }
        return ok
    }

    func loadSceneDetail(_ scene: TravelScene) async -> TravelScene? {
        syncingSceneId = scene.sceneId
        defer { syncingSceneId = nil }
        do {
            let detail = try await service.fetchSceneDetail(scene)
            if let index = scenes.firstIndex(where: { $0.sceneId == detail.sceneId }) {
                var merged = detail
                merged.appointmentSwitch = scenes[index].appointmentSwitch ?? detail.appointmentSwitch
                merged.statusCode = scenes[index].statusCode ?? detail.statusCode
                scenes[index] = merged
            }
            return detail
        } catch let error as CarCloudError {
            showToast(error.userMessage)
            return nil
        } catch {
            showToast("场景详情读取失败")
            return nil
        }
    }

    @discardableResult
    func executeScene(_ scene: TravelScene, operationID: UUID? = nil, announce: Bool = true) async -> Bool {
        guard canUseSceneAction(operationID) else {
            if announce { showToast("场景操作还在处理中，请稍候") }
            return false
        }
        sceneActionSceneId = scene.sceneId
        defer { if sceneActionSceneId == scene.sceneId { sceneActionSceneId = nil } }
        do {
            try await service.executeScene(scene)
            activeSceneJob = scene
            if announce { showToast("\(scene.name) · 已下发，等待车辆执行") }
            _ = await refreshScenes()
            return true
        } catch let error as CarCloudError {
            if announce { showToast(error.userMessage) }
            return false
        } catch {
            if announce { showToast("场景执行失败") }
            return false
        }
    }

    /// 关闭场景执行。只有刷新后的列表明确显示已停止（statusCode == 0）才返回 `.stopped`；
    /// 刷新失败、场景缺失、缺状态码/未知码都返回 `.unknown`，不谎称已关闭。
    /// 调用方（如 runNow）据此判断能否切换场景。
    @discardableResult
    func closeScene(_ scene: TravelScene, operationID: UUID? = nil, announce: Bool = true) async -> CarSceneCloseOutcome {
        guard canUseSceneAction(operationID) else {
            let message = "场景操作还在处理中，请稍候"
            if announce { showToast(message) }
            return .failed(message)
        }
        sceneActionSceneId = scene.sceneId
        defer { if sceneActionSceneId == scene.sceneId { sceneActionSceneId = nil } }
        do {
            try await service.closeScene(scene)
            if activeSceneJob?.sceneId == scene.sceneId {
                activeSceneJob = nil
            }
            guard await refreshScenes() else {
                let message = lastError ?? "场景列表读取失败"
                if announce {
                    showToast("\(scene.name) · 关闭请求已发送，但场景列表刷新失败，状态待核实：\(message)")
                }
                return .unknown(reason: message, needsReload: true)
            }
            guard let latest = scenes.first(where: { $0.sceneId == scene.sceneId }) else {
                if announce { showToast("\(scene.name) · 关闭后状态未知，待核实") }
                return .unknown(reason: "场景列表里没有找到\(scene.name)", needsReload: false)
            }
            switch latest.runState {
            case .stopped:
                if announce { showToast("\(scene.name) · 已关闭") }
                return .stopped
            case .running:
                if announce { showToast("\(scene.name) · 仍在运行，请稍后核实") }
                return .running
            case .unknown:
                let codeText = latest.statusCode.map(String.init) ?? "缺失"
                if announce { showToast("\(scene.name) · 关闭后状态未知，待核实") }
                return .unknown(reason: "运行状态未知（statusCode=\(codeText)）", needsReload: false)
            }
        } catch let error as CarCloudError {
            if announce { showToast(error.userMessage) }
            return .failed(error.userMessage)
        } catch {
            if announce { showToast("场景关闭失败") }
            return .failed("场景关闭失败")
        }
    }

    func finishSceneJob() {
        activeSceneJob = nil
    }

    /// 更新场景预约（periodList / functionArray 的原始 JSON 已由 `TravelSceneEditor` 改好）。
    @discardableResult
    func updateScene(_ rawDetail: CarJSON, announce: Bool = true, operationID: UUID? = nil) async -> CarSceneSaveOutcome {
        guard canUseSceneAction(operationID) else {
            if announce { showToast("场景操作还在处理中，请稍候") }
            return .failed("场景操作还在处理中，请稍候")
        }
        let ownsSaving = operationID == nil
        if ownsSaving { isSavingScene = true }
        defer { if ownsSaving { isSavingScene = false } }
        do {
            switch try await service.updateScene(rawDetail) {
            case .saved(let list):
                scenes = list
                sceneReloadNotice = nil
                if announce { showToast("预约已保存") }
                return .saved
            case .savedNeedsReload(let message):
                sceneReloadNotice = message
                if announce { showToast("已保存，但场景列表刷新失败：\(message)") }
                return .savedNeedsReload(message)
            }
        } catch let error as CarCloudError {
            let message = error.userMessage
            if announce { showToast(message) }
            return .failed(message)
        } catch {
            let message = "预约保存失败"
            if announce { showToast(message) }
            return .failed(message)
        }
    }

    // MARK: - 预览预设

    func applyMockPreset(_ preset: MockPreset) async {
        guard let mock = service as? MockCarService else { return }
        mock.reset(to: preset)
        snapshot = mock.snapshot
        scenes = mock.scenes
        trips = mock.trips
        activeReceipt = nil
    }

    // MARK: - 提示

    func showToast(_ text: String) {
        toast = text
        toastTask?.cancel()
        toastTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if !Task.isCancelled { self?.toast = nil }
        }
    }
}
