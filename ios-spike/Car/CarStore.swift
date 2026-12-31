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
    @Published private(set) var activeSceneJob: TravelScene?
    @Published private(set) var isLoadingSnapshot = false
    @Published private(set) var syncingSceneId: Int64?
    @Published private(set) var needsReview = false
    @Published private(set) var blockedLabel: String?
    @Published var toast: String?
    @Published var lastError: String?
    @Published private(set) var keyState: VehicleKeyState

    let keyBridge: VehicleKeyBridge
    let service: CarServicing
    private let resolver: CloudCommandResolver?
    private let clientId: String
    private var policy = CommandRunPolicy()
    private var commandTask: Task<Void, Never>?
    private var sequenceTask: Task<Void, Never>?
    private var toastTask: Task<Void, Never>?

    init(service: CarServicing, keyBridge: VehicleKeyBridge, resolver: CloudCommandResolver? = nil,
         clientId: String = "risingkey-ios") {
        self.service = service
        self.keyBridge = keyBridge
        self.resolver = resolver
        self.clientId = clientId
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

    var isCommandBusy: Bool { commandTask != nil }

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
        return "智能出行 · \(first.0) 已预约 · \(first.1.timeText)"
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

    func refreshSnapshot(showSpinner: Bool = false) async {
        if showSpinner { isLoadingSnapshot = true }
        defer { isLoadingSnapshot = false }
        do {
            let fresh = try await service.fetchSnapshot()
            snapshot = fresh
            lastError = nil
            // 钥匙状态来自桥接层，云端快照不覆盖本地蓝牙连接状态。
            if snapshot.key == nil { snapshot.key = CarSnapshot.Key() }
            if snapshot.key?.passiveArmed == nil { snapshot.key?.passiveArmed = keyBridge.state.passiveArmed }
            if snapshot.key?.sensitivity == nil { snapshot.key?.sensitivity = keyBridge.state.sensitivity.rawValue }
        } catch let error as CarCloudError {
            lastError = error.userMessage
        } catch {
            lastError = "车辆状态读取失败"
        }
    }

    func refreshAll() async {
        async let snapshotTask: Void = refreshSnapshot(showSpinner: true)
        async let scenesTask: Void = refreshScenes()
        async let tripsTask: Void = refreshTrips()
        _ = await (snapshotTask, scenesTask, tripsTask)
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

    func wakeUp() async {
        do {
            try await service.wakeUp()
            showToast("已发送唤醒请求，正在刷新车况")
            for _ in 0..<5 {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                await refreshSnapshot()
                if snapshot.vehicle.online == true { break }
            }
        } catch let error as CarCloudError {
            lastError = error.userMessage
            showToast(error.userMessage)
        } catch {
            showToast("唤醒失败")
        }
    }

    // MARK: - 车控指令

    /// 用户触发的单条指令入口；合成序列执行期间忽略其他点击。
    func send(_ command: CarCommand) {
        guard commandTask == nil, sequenceTask == nil else { return }
        dispatch(command)
    }

    private func dispatch(_ command: CarCommand) {
        guard let valid = command.validated() else {
            showToast("参数不合法")
            return
        }
        guard commandTask == nil else { return }
        guard !policy.needsReview else {
            showToast("上一条指令结果未确认，请先现场核实")
            return
        }
        if shouldUseBLE(valid), let task = makeBLETask(valid) {
            commandTask = task
            return
        }
        if service.isMock {
            // 预览替身：直接取每个动作的第一候选，让所有界面交互都能演示回执流程。
            guard let type = CloudCommandTable.commandType(for: valid),
                  let candidate = CloudCommandTable.candidates(for: valid).first else {
                showToast("该指令在预览里未接入")
                return
            }
            let resolved = ResolvedCloudCommand(contractType: valid.contractType, commandType: type,
                                                label: valid.label, application: candidate.application)
            startCloud(valid, resolved: resolved)
            return
        }
        guard let resolver, let resolved = resolver.resolve(valid) else {
            showToast("该指令尚未完成真机字段验证，暂不发送")
            return
        }
        startCloud(valid, resolved: resolved)
    }

    /// 按顺序执行一组合成动作（例如快速降温 = 开空调 + 设 18°C）。上一条确认后才发下一条；
    /// 任意一条失败或进入人工复核立即停止，不重试。
    func sendSequence(_ commands: [CarCommand]) {
        guard !commands.isEmpty, commandTask == nil, sequenceTask == nil else { return }
        sequenceTask = Task { @MainActor [weak self] in
            defer { self?.sequenceTask = nil }
            for (index, command) in commands.enumerated() {
                guard let self, !Task.isCancelled else { return }
                self.dispatch(command)
                guard self.commandTask != nil else { return }
                while self.commandTask != nil {
                    try? await Task.sleep(nanoseconds: 80_000_000)
                    if Task.isCancelled { return }
                }
                guard self.activeReceipt?.status == .confirmed else { return }
                if index < commands.count - 1 {
                    let wait = self.policy.limits.cooldown + 0.15
                    try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
                }
            }
        }
    }

    func cancelSequence() {
        sequenceTask?.cancel()
        sequenceTask = nil
    }

    private func shouldUseBLE(_ command: CarCommand) -> Bool {
        let state = keyBridge.state
        guard state.canSendRKE, state.keyStatus != .notActivated else { return false }
        switch command {
        case .lock, .trunkOpen, .seek: return true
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
            self.commandTask = nil
            self.complete(receipt)
        }
        return task
    }

    private func startCloud(_ command: CarCommand, resolved: ResolvedCloudCommand) {
        let intent = CommandRunPolicy.Intent(requestKey: UUID().uuidString,
                                             contractType: resolved.contractType,
                                             label: resolved.label,
                                             highRisk: command.requiresConfirmation,
                                             channel: .cloud)
        switch policy.begin(intent, now: Self.monotonicNow()) {
        case .submit:
            break
        case .busy:
            return
        case .needsReview:
            publishPolicyState()
            return
        case .cooldown(let seconds):
            showToast(String(format: "操作太频繁，%.1f 秒后再试", seconds))
            return
        case .duplicate:
            return
        }
        publishPolicyState()
        let service = self.service
        let clientId = self.clientId
        commandTask = Task { @MainActor [weak self] in
            guard let self else { return }
            let submission: CloudSubmitResult
            do {
                submission = try await service.submitCloudCommand(resolved, clientId: clientId)
            } catch {
                self.handleSubmitFailure(error, resolved: resolved)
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
    }

    private func handleSubmitFailure(_ error: Error, resolved: ResolvedCloudCommand) {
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
        }
    }

    /// 人工现场核实后解除复核阻塞。
    func acknowledgeReview() {
        policy.acknowledgeReview(now: Self.monotonicNow())
        publishPolicyState()
        activeReceipt = nil
        showToast("已解除复核阻塞，可继续操作")
    }

    func dismissReceipt() {
        guard activeReceipt?.isTerminal == true else { return }
        activeReceipt = nil
    }

    private func complete(_ receipt: CarCommandReceipt?, refresh: Bool = true) {
        if let receipt {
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
    }

    private static func monotonicNow() -> Double {
        ProcessInfo.processInfo.systemUptime
    }

    // MARK: - 智慧出行 / 场景

    func refreshScenes() async {
        do {
            scenes = try await service.fetchScenes()
        } catch let error as CarCloudError {
            lastError = error.userMessage
        } catch {
            lastError = "场景列表读取失败"
        }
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

    func executeScene(_ scene: TravelScene) async {
        guard activeSceneJob == nil else { return }
        syncingSceneId = scene.sceneId
        defer { syncingSceneId = nil }
        do {
            try await service.executeScene(scene)
            activeSceneJob = scene
            showToast("\(scene.name) · 已下发，等待车辆执行")
            await refreshScenes()
        } catch let error as CarCloudError {
            showToast(error.userMessage)
        } catch {
            showToast("场景执行失败")
        }
    }

    func closeScene(_ scene: TravelScene) async {
        guard activeSceneJob == nil else { return }
        syncingSceneId = scene.sceneId
        defer { syncingSceneId = nil }
        do {
            try await service.closeScene(scene)
            activeSceneJob = nil
            showToast("\(scene.name) · 已关闭")
            await refreshScenes()
        } catch let error as CarCloudError {
            showToast(error.userMessage)
        } catch {
            showToast("场景关闭失败")
        }
    }

    func finishSceneJob() {
        activeSceneJob = nil
    }

    /// 更新场景预约（periodList / functionArray 的原始 JSON 已由 `TravelSceneEditor` 改好）。
    @discardableResult
    func updateScene(_ rawDetail: CarJSON) async -> Bool {
        do {
            scenes = try await service.updateScene(rawDetail)
            showToast("预约已保存")
            return true
        } catch let error as CarCloudError {
            showToast(error.userMessage)
            return false
        } catch {
            showToast("预约保存失败")
            return false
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
