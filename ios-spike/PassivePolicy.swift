import Foundation

/// 0.86 常驻无感策略（纯逻辑，离线可测）。
/// 0.91：连续失败不再永久停用常驻；改为 5/15/30/60 秒封顶退避，回到前台、蓝牙恢复或命中车辆广播时清零并立即重试。
struct PassivePolicy {
    /// 达到该失败次数后进入 60 秒长退避；只是降速，不停止常驻。
    static let longBackoffThreshold = 3
    static let backoff: [TimeInterval] = [5, 15, 30, 60]
    static let stableResetSeconds: TimeInterval = 60

    static func canStart(keyReady: Bool, suffixConfirmed: Bool, sessionReady: Bool) -> Bool {
        keyReady && suffixConfirmed && sessionReady
    }

    static func backoffDelay(afterFailures failures: Int) -> TimeInterval {
        guard failures > 0 else { return 0 }
        let index = min(failures - 1, backoff.count - 1)
        return backoff[index]
    }

    /// 上一轮仍在扫描/等待目标时：是否允许发起下一次自动连接。
    static func shouldConnect(passiveEnabled: Bool, running: Bool, ended: Bool, linkUp: Bool,
                              connecting: Bool, keyReady: Bool, targetFresh: Bool,
                              lastSeenAge: TimeInterval, failures: Int,
                              secondsSinceLastAttempt: TimeInterval?) -> Bool {
        guard passiveEnabled, running, !ended, !linkUp, !connecting, keyReady, targetFresh else { return false }
        guard lastSeenAge <= 2.0 else { return false }
        if let secondsSinceLastAttempt, secondsSinceLastAttempt < backoffDelay(afterFailures: failures) {
            return false
        }
        return true
    }

    /// 失败/断开导致本轮已结束后：是否允许重建扫描轮再试。达到长退避阈值后按封顶间隔继续重试。
    static func canRestartRound(passiveEnabled: Bool, running: Bool, ended: Bool, keyReady: Bool,
                                failures: Int, secondsSinceLastAttempt: TimeInterval?) -> Bool {
        guard passiveEnabled, running, ended, keyReady else { return false }
        if let secondsSinceLastAttempt {
            return secondsSinceLastAttempt >= backoffDelay(afterFailures: failures)
        }
        return true
    }

    static func shouldResetFailures(linkUp: Bool, eventFresh: Bool = true,
                                    stableSeconds: TimeInterval) -> Bool {
        linkUp && eventFresh && stableSeconds >= stableResetSeconds
    }
}

/// 0.93：首页/引导页共用的常驻健康等级，避免“循环在跑就显示绿勾”的假健康。
enum PassiveHealthLevel: String, Equatable {
    case off
    case normal
    case waiting
    case recovering
    case abnormal
    case unavailable

    var label: String {
        switch self {
        case .off: return "未开启"
        case .normal: return "正常"
        case .waiting: return "等待车辆"
        case .recovering: return "恢复中"
        case .abnormal: return "状态异常"
        case .unavailable: return "不可用"
        }
    }
}

struct PassiveHealthInput: Equatable {
    var passiveEnabled = false
    var keyReady = false
    var suffixSelected = false
    var running = false
    var loopAlive = false
    var bluetoothAvailable = true
    var connecting = false
    var reconnecting = false
    var linkUp = false
    var authOK = false
    var rangingStarted = false
    var eventFresh = false
    var fieldEnded = false
    var failures = 0
    var retryScheduled = false
}

enum PassiveHealthPolicy {
    static func level(_ i: PassiveHealthInput) -> PassiveHealthLevel {
        guard i.passiveEnabled else { return .off }
        guard i.keyReady, i.suffixSelected, i.loopAlive else { return .unavailable }
        if !i.bluetoothAvailable { return .unavailable }
        if i.reconnecting || i.connecting { return .recovering }
        if i.linkUp {
            guard i.authOK, i.rangingStarted else { return .recovering }
            return i.eventFresh ? .normal : .abnormal
        }
        if !i.running || i.fieldEnded || i.failures > 0 || i.retryScheduled { return .recovering }
        return .waiting
    }
}

/// 0.91：车端已上锁后，等手机真正走远（默认连续 ≤ -86 dBm 满 3 秒）再触发一次提前重连。
/// 新连接在远处建立后，车端仍会在人靠近时自行解锁（原厂同连接逻辑），避免等到走到车边才重连的 4–5 秒等待。
/// 0.98（E77）：按 1 秒独立时间桶与覆盖率评估弱信号证据；同一秒内重复回调只算一个桶，
/// 两个稀疏弱点（相隔 3/4/5/6 秒）不满足 3 秒持续覆盖，避免把稀疏采样合成“持续走远”。
struct AwayRebuildPolicy {
    private let farThreshold: Int
    private let farHold: TimeInterval
    private let gapReset: TimeInterval
    private let bucketSeconds: TimeInterval
    private let minCoverage: Double
    private var weakBucketTimes: [Int: TimeInterval] = [:]
    private var previous: TimeInterval?
    private var fired = false

    init(farThreshold: Int = -86, farHold: TimeInterval = 3.0,
         resetDelta: Int = 4, gapReset: TimeInterval = 6.0,
         bucketSeconds: TimeInterval = 1.0, minCoverage: Double = 0.75) {
        self.farThreshold = farThreshold
        self.farHold = farHold
        self.gapReset = gapReset
        self.bucketSeconds = bucketSeconds
        self.minCoverage = minCoverage
    }

    mutating func reset() {
        weakBucketTimes.removeAll()
        previous = nil
        fired = false
    }

    private func bucketIndex(_ t: TimeInterval) -> Int {
        Int(floor(t / bucketSeconds))
    }

    /// 返回 true 表示本次采样满足走远重建条件；每次 reset 后最多触发一次。
    /// 0.98（E77）：中间带或强样本清空证据；弱样本按独立秒桶累计，
    /// 要求跨度至少 farHold 秒、独立桶数至少 ceil(farHold/bucketSeconds)、窗口覆盖率 >= minCoverage。
    mutating func observe(rssi: Int, at now: TimeInterval) -> Bool {
        guard (-127...20).contains(rssi), now.isFinite, !fired else { return false }
        if let prev = previous, now < prev || now - prev > gapReset {
            weakBucketTimes.removeAll()
        }
        previous = now
        guard rssi <= farThreshold else {
            // 中间带/强样本保持 fired 结论，但清空持续走远证据，不把不确定时间算成持续走远。
            weakBucketTimes.removeAll()
            return false
        }
        let bucket = bucketIndex(now)
        if weakBucketTimes[bucket] == nil { weakBucketTimes[bucket] = now }
        // 只保留与当前桶相距 gapReset 内的证据，避免长时间运行后集合无限增长。
        let keepFrom = bucket - Int(ceil(gapReset / bucketSeconds))
        weakBucketTimes = weakBucketTimes.filter { $0.key >= keepFrom }
        guard let firstBucket = weakBucketTimes.keys.min(),
              let firstSample = weakBucketTimes[firstBucket],
              now - firstSample >= farHold else { return false }
        let expectedBuckets = bucket - firstBucket + 1
        let distinctBuckets = weakBucketTimes.count
        let requiredBuckets = max(1, Int(ceil(farHold / bucketSeconds)))
        let coverage = expectedBuckets > 0 ? Double(distinctBuckets) / Double(expectedBuckets) : 0
        guard distinctBuckets >= requiredBuckets, coverage >= minCoverage else { return false }
        fired = true
        weakBucketTimes.removeAll()
        return true
    }
}

/// 0.97（E37/E41）：连接尝试归属判断（纯逻辑，离线可测）。
/// 每次连接尝试有独立代号；回调只有命中当前代号且当前尝试已 didConnect 才被接受，
/// 避免旧连接取消回调、迟到 didConnect、重复回调或旧 reset 修改新连接状态。
struct LinkAttemptTracker: Equatable {
    private(set) var generation: UInt64 = 0
    private(set) var activeGeneration: UInt64?
    private(set) var connectedGeneration: UInt64?
    private var failedGeneration: UInt64?

    var currentGeneration: UInt64? { activeGeneration }

    @discardableResult
    mutating func beginConnect() -> UInt64 {
        generation &+= 1
        activeGeneration = generation
        connectedGeneration = nil
        failedGeneration = nil
        return generation
    }

    mutating func markConnected() {
        guard let active = activeGeneration else { return }
        connectedGeneration = active
    }

    mutating func markConnected(generation: UInt64) {
        guard activeGeneration == generation else { return }
        connectedGeneration = generation
    }

    mutating func reset() {
        activeGeneration = nil
        connectedGeneration = nil
        failedGeneration = nil
    }

    mutating func reset(generation: UInt64) {
        guard activeGeneration == generation else { return }
        activeGeneration = nil
        connectedGeneration = nil
        failedGeneration = nil
    }

    mutating func complete(generation: UInt64, acceptDisconnect: Bool) -> Bool {
        guard acceptsDisconnect(generation: generation) else { return false }
        if acceptDisconnect {
            activeGeneration = nil
            connectedGeneration = nil
            failedGeneration = nil
            return true
        }
        return false
    }

    var acceptsDisconnect: Bool {
        guard let active = activeGeneration else { return false }
        return connectedGeneration == active
    }

    func acceptsDisconnect(generation: UInt64) -> Bool {
        activeGeneration == generation && connectedGeneration == generation
    }

    func isCurrent(_ generation: UInt64) -> Bool {
        activeGeneration == generation
    }

    /// 0.97 后续（E48）：生产回调路由使用同一套代号校验，而不是另有布尔旁路。
    /// 0.98（E55）：同代号重复 didConnect 忽略；已连接后的迟到 didFail 不接受，避免误清当前链路。
    @discardableResult
    mutating func acceptDidConnect(generation: UInt64) -> Bool {
        guard activeGeneration == generation, connectedGeneration != generation else { return false }
        connectedGeneration = generation
        failedGeneration = nil
        return true
    }

    /// 0.98（E55）：同代号只接受一次失败；重复失败或已连接后的迟到失败都拒绝。
    @discardableResult
    mutating func acceptDidFail(generation: UInt64) -> Bool {
        guard activeGeneration == generation, connectedGeneration != generation,
              failedGeneration != generation else { return false }
        failedGeneration = generation
        return true
    }

    @discardableResult
    mutating func acceptDidDisconnect(generation: UInt64) -> Bool {
        guard acceptsDisconnect(generation: generation) else { return false }
        activeGeneration = nil
        connectedGeneration = nil
        failedGeneration = nil
        return true
    }
}

/// 0.97 后续（E50）：连接阶段的诊断 token，区分本地排队与真正提交到 CoreBluetooth。
enum ConnectionAttemptStage: String, Equatable {
    case idle
    case waitingBluetooth
    case waitingCancel
    case waitingSystem
    case systemConnected
    case serviceInit
    case ready

    var isLocallyQueued: Bool {
        self == .waitingBluetooth || self == .waitingCancel
    }
}

/// 0.97 后续（E49）：扫描状态一致性（蓝牙服务重置时必须清掉内部 scanning 标志）。
struct ScannerRunGate: Equatable {
    private(set) var scanning = false

    @discardableResult
    mutating func begin() -> Bool {
        guard !scanning else { return false }
        scanning = true
        return true
    }

    mutating func stopped() {
        scanning = false
    }

    mutating func adopt(_ value: Bool) {
        scanning = value
    }

    mutating func bluetoothAvailabilityChanged(poweredOn: Bool) {
        if !poweredOn { scanning = false }
    }
}

/// 0.98（E53/E61）：弱信号证据与自动连接闸门（纯逻辑，离线可测）。
/// 规则来自复查：5 秒内、同一来源、每秒最多一票的 3 个有效样本中至少 2 个 ≤ -86 dBm 才判弱；
/// 中间带 (-85...-81) 维持原状态，不投票；样本不足或过期一律记未知，不继承旧读数。
/// 进入暂停后清空扫描样本，恢复要求新的 2 个 ≥ -80 dBm 样本且窗口内没有弱样本。
/// CB6/7/15 单独都不作为距离证据；连接 RSSI 与广播 RSSI 分开保存。
struct WeakSignalGate {
    static let weakThreshold = -86
    static let recoverThreshold = -80
    static let sampleWindow: TimeInterval = 5.0
    static let sampleMinInterval: TimeInterval = 1.0
    static let minWeakSamples = 3
    static let minWeakVotes = 2
    static let minRecoverSamples = 2
    /// 单次弱信号暂停上限（前台/后台活跃窗口都按此截断）；到时未见恢复就交回系统挂起连接与滚动预算。
    static let maxHold: TimeInterval = 20.0
    static let encryptionTimedOutCode = 15

    private struct Sample {
        let rssi: Int
        let at: TimeInterval
    }

    private(set) var holding = false
    private var connectionSamples: [Sample] = []
    private var scanSamples: [Sample] = []

    static func isValid(_ rssi: Int) -> Bool {
        (-127...20).contains(rssi)
    }

    private static func prune(_ samples: inout [Sample], at now: TimeInterval) {
        // 时间倒退视为旧证据失效，不把未来样本算进窗口。
        if let last = samples.last, now < last.at {
            samples.removeAll()
            return
        }
        samples.removeAll { now - $0.at > WeakSignalGate.sampleWindow }
    }

    private static func append(_ rssi: Int, at now: TimeInterval, to samples: inout [Sample]) {
        guard isValid(rssi) else { return }
        prune(&samples, at: now)
        if let last = samples.last {
            let delta = now - last.at
            if delta >= 0, delta < WeakSignalGate.sampleMinInterval { return }
        }
        samples.append(Sample(rssi: rssi, at: now))
    }

    private static func recent(_ samples: [Sample], at now: TimeInterval) -> [Int] {
        samples.filter { now >= $0.at && now - $0.at <= WeakSignalGate.sampleWindow }.map(\.rssi)
    }

    mutating func recordConnectionRSSI(_ rssi: Int, at now: TimeInterval) {
        Self.append(rssi, at: now, to: &connectionSamples)
    }

    mutating func recordScanRSSI(_ rssi: Int, at now: TimeInterval) {
        Self.append(rssi, at: now, to: &scanSamples)
    }

    func connectionIsWeak(at now: TimeInterval) -> Bool {
        let values = Array(Self.recent(connectionSamples, at: now).suffix(Self.minWeakSamples))
        guard values.count == Self.minWeakSamples else { return false }
        return values.filter { $0 <= Self.weakThreshold }.count >= Self.minWeakVotes
    }

    func scanIsWeak(at now: TimeInterval) -> Bool {
        let values = Array(Self.recent(scanSamples, at: now).suffix(Self.minWeakSamples))
        guard values.count == Self.minWeakSamples else { return false }
        return values.filter { $0 <= Self.weakThreshold }.count >= Self.minWeakVotes
    }

    /// 恢复要求最近至少 2 个有效样本都 ≥ -80 dBm，且 5 秒窗口内没有弱样本；中间带不触发恢复。
    func scanShowsRecovery(at now: TimeInterval) -> Bool {
        let values = Self.recent(scanSamples, at: now)
        guard values.count >= Self.minRecoverSamples else { return false }
        guard values.filter({ $0 <= Self.weakThreshold }).isEmpty else { return false }
        return values.suffix(Self.minRecoverSamples).allSatisfy { $0 >= Self.recoverThreshold }
    }

    /// 已就绪连接断开：只有本连接的 5 秒窗口里形成弱证据才暂停；否则按普通断开/超时处理。
    func shouldHoldAfterDisconnect(wasBusinessReady: Bool, at now: TimeInterval) -> Bool {
        if wasBusinessReady { return connectionIsWeak(at: now) }
        return scanIsWeak(at: now)
    }

    /// 连接失败：CB15/超时等本身不算距离证据，只看当前窗口里的广播弱证据（人工操作仍可绕过）。
    func shouldHoldAfterConnectFailure(at now: TimeInterval) -> Bool {
        scanIsWeak(at: now)
    }

    func shouldReleaseHold(at now: TimeInterval) -> Bool {
        guard holding else { return false }
        return scanShowsRecovery(at: now)
    }

    mutating func beginHold() {
        holding = true
        scanSamples.removeAll()
        connectionSamples.removeAll()
    }

    mutating func clearHold() {
        holding = false
    }

    mutating func resetConnectionSamples() {
        connectionSamples.removeAll()
    }

    mutating func resetScanSamples() {
        scanSamples.removeAll()
    }

    mutating func resetAll() {
        holding = false
        connectionSamples.removeAll()
        scanSamples.removeAll()
    }
}

/// 0.98（E52）：跨平台连续单调时钟（Linux Swift 6.0 / macOS / iOS 通用）。
/// 使用固定起点的 ContinuousClock（包含系统休眠），不依赖 Darwin 的 mach API，也不在每次调用时重置基准。
enum MonotonicClock {
    private static let origin = ContinuousClock.now

    static func seconds(_ duration: Duration) -> TimeInterval {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1_000_000_000_000_000_000.0
    }

    static func now() -> TimeInterval {
        seconds(ContinuousClock.now - origin)
    }
}

/// 0.98（E54）：自动实际提交的滚动预算（纯逻辑，离线可测）。
/// 只限制新的自动提交，不取消已经挂起的请求；跨轮保留，单次强信号、目标重见、回前台都不清空，60 秒后自然滚出。
struct AutoSubmitBudget {
    let window: TimeInterval
    let limit: Int
    private var submissions: [TimeInterval] = []

    init(window: TimeInterval = 60, limit: Int = 4) {
        self.window = window
        self.limit = limit
    }

    private func recent(_ now: TimeInterval) -> [TimeInterval] {
        submissions.filter { $0 <= now && now - $0 < window }
    }

    func recentCount(at now: TimeInterval) -> Int {
        recent(now).count
    }

    func allows(at now: TimeInterval) -> Bool {
        recent(now).count < limit
    }

    /// 记录一次实际提交到 CoreBluetooth 的自动尝试；不检查上限（上限由调度器在发起前检查）。
    mutating func record(at now: TimeInterval) {
        // 时钟倒退或窗口外的条目不再保留，避免未来时间永久占额度。
        submissions.removeAll { $0 > now || now - $0 >= window }
        submissions.append(now)
        if submissions.count > limit + 8 { submissions.removeFirst(submissions.count - (limit + 8)) }
    }

    var recorded: [TimeInterval] { submissions }
}

/// 0.98（E68 复查）：区分真正可被系统事件唤醒的等待来源；扫描请求未被系统执行、等待取消/蓝牙队列等本地排队都不算系统等待。
enum SystemWaitClassifier {
    static func source(scanActive: Bool, connecting: Bool, linkUp: Bool, stage: ConnectionAttemptStage) -> String {
        if scanActive { return "scan" }
        guard connecting || linkUp else { return "none" }
        switch stage {
        case .waitingSystem, .systemConnected, .serviceInit, .ready:
            return "connect"
        default:
            // waitingBluetooth / waitingCancel / idle：只是应用内排队或空闲，不是系统等待条件。
            return "none"
        }
    }
}

/// 0.98（E68 复查）：受限期间按系统等待来源分段累计时长（纯逻辑，离线可测）。
/// source 只接受 scan / connect / none；本地排队与扫描请求未被系统接受都不算系统等待。
struct WaitCoverageTracker {
    private(set) var startedAt: TimeInterval?
    private(set) var segmentAt: TimeInterval?
    private(set) var currentSource = "none"
    private var totals: [String: TimeInterval] = [:]

    var isActive: Bool { startedAt != nil }

    mutating func begin(at now: TimeInterval, source: String) {
        guard startedAt == nil else {
            _ = update(at: now, source: source)
            return
        }
        let normalized = Self.normalized(source)
        startedAt = now
        segmentAt = now
        currentSource = normalized
        totals = ["scan": 0, "connect": 0, "none": 0]
    }

    private static func normalized(_ source: String) -> String {
        (source == "scan" || source == "connect") ? source : "none"
    }

    /// 更新分段；返回来源是否发生变化（只在变化时记录事件）。
    @discardableResult
    mutating func update(at now: TimeInterval, source: String) -> Bool {
        guard let segAt = segmentAt, startedAt != nil else { return false }
        let dt = max(0, now - segAt)
        totals[currentSource, default: 0] += dt
        segmentAt = max(segAt, now)
        let next = Self.normalized(source)
        guard next != currentSource else { return false }
        currentSource = next
        return true
    }

    /// 结束当前受限区间，返回总时长与各来源累计（秒）。
    mutating func finish(at now: TimeInterval) -> (total: TimeInterval, none: TimeInterval, scan: TimeInterval, connect: TimeInterval)? {
        guard let started = startedAt else { return nil }
        _ = update(at: now, source: currentSource)
        let total = max(0, now - started)
        let none = totals["none"] ?? 0
        let scan = totals["scan"] ?? 0
        let connect = totals["connect"] ?? 0
        startedAt = nil
        segmentAt = nil
        currentSource = "none"
        totals = [:]
        return (total, none, scan, connect)
    }

    mutating func reset() {
        startedAt = nil
        segmentAt = nil
        currentSource = "none"
        totals = [:]
    }
}

/// 0.98（E59/E60）：独立停车周期记录（只含相对时间/固定枚举/计数，不含账号、位置、VIN 或设备标识）。
enum ParkingLockState: String, Codable, Equatable {
    case unknown, locked, unlocked
}

struct ParkingCycleRecord: Codable, Equatable {
    var id: Int
    var startedAtWall: TimeInterval
    var updatedAtWall: TimeInterval
    var lockState: ParkingLockState = .unknown
    var lockStateSource: String = "unknown"
    /// 初始上锁只算初始状态，不计入变化；之后每次真实锁态切换才 +1。
    var lockStateChanges: Int = 0
    /// 确认的上锁事件数（初始上锁 + 每次重新上锁；同一状态重复通知不重复计）。
    var lockNotifyCount: Int = 0
    /// E74：解锁与人工操作的关联分三类记录；未知不判异常，正常无感解锁不标“意外”。
    var unlockLinkedManualCount: Int = 0
    var unlockNotLinkedCount: Int = 0
    var unlockLinkUnknownCount: Int = 0
    var manualActionFailedCount: Int = 0
    var userActionCount: Int = 0
    var manualActionCount: Int = 0
    var targetSeenCount: Int = 0
    var firstBroadcastOffset: TimeInterval?
    var arrivalOutcome: String = "unknown"
    var doorHandleAction: String = "unknown"
    /// E76：扫描、系统挂起等待、实际连接分开累计；长时间无证据单列未知，不并进连接时长。
    var scanSeconds: TimeInterval = 0
    var suspendSeconds: TimeInterval = 0
    var connectedSeconds: TimeInterval = 0
    var unknownEvidenceSeconds: TimeInterval = 0
    var autoSubmitCount: Int = 0
    var failureCounts: [String: Int] = [:]
    var lastFailure: String?
    var manualConfirmation: String?
    var lastKnownVehicleState: String = "unknown"
    var lastVehicleStateFreshness: String = "unknown"
    /// E80：本周期简短影子摘要（不限额/限额开窗差异、计划/实际观察秒数、触发来源、到门前是否覆盖）；无记录为 nil。
    var shadowSummary: ShadowCycleSummary?

    enum CodingKeys: String, CodingKey {
        case id, startedAtWall, updatedAtWall, lockState, lockStateSource, lockStateChanges, lockNotifyCount
        case unlockLinkedManualCount, unlockNotLinkedCount, unlockLinkUnknownCount, manualActionFailedCount
        case userActionCount, manualActionCount, targetSeenCount, firstBroadcastOffset
        case arrivalOutcome, doorHandleAction
        case scanSeconds, suspendSeconds, connectedSeconds, unknownEvidenceSeconds
        case autoSubmitCount, failureCounts, lastFailure, manualConfirmation
        case lastKnownVehicleState, lastVehicleStateFreshness, shadowSummary
    }

    init(id: Int, startedAtWall: TimeInterval, updatedAtWall: TimeInterval) {
        self.id = id
        self.startedAtWall = startedAtWall
        self.updatedAtWall = updatedAtWall
    }

    /// 兼容旧版持久化：缺失的新字段按 0/unknown 读取，旧 unexpectedUnlockCount/connectSeconds 不参与新统计。
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(Int.self, forKey: .id) ?? 0
        startedAtWall = try c.decodeIfPresent(TimeInterval.self, forKey: .startedAtWall) ?? 0
        updatedAtWall = try c.decodeIfPresent(TimeInterval.self, forKey: .updatedAtWall) ?? startedAtWall
        lockState = try c.decodeIfPresent(ParkingLockState.self, forKey: .lockState) ?? .unknown
        lockStateSource = try c.decodeIfPresent(String.self, forKey: .lockStateSource) ?? "unknown"
        lockStateChanges = try c.decodeIfPresent(Int.self, forKey: .lockStateChanges) ?? 0
        lockNotifyCount = try c.decodeIfPresent(Int.self, forKey: .lockNotifyCount) ?? 0
        unlockLinkedManualCount = try c.decodeIfPresent(Int.self, forKey: .unlockLinkedManualCount) ?? 0
        unlockNotLinkedCount = try c.decodeIfPresent(Int.self, forKey: .unlockNotLinkedCount) ?? 0
        unlockLinkUnknownCount = try c.decodeIfPresent(Int.self, forKey: .unlockLinkUnknownCount) ?? 0
        manualActionFailedCount = try c.decodeIfPresent(Int.self, forKey: .manualActionFailedCount) ?? 0
        userActionCount = try c.decodeIfPresent(Int.self, forKey: .userActionCount) ?? 0
        manualActionCount = try c.decodeIfPresent(Int.self, forKey: .manualActionCount) ?? 0
        targetSeenCount = try c.decodeIfPresent(Int.self, forKey: .targetSeenCount) ?? 0
        firstBroadcastOffset = try c.decodeIfPresent(TimeInterval.self, forKey: .firstBroadcastOffset)
        arrivalOutcome = try c.decodeIfPresent(String.self, forKey: .arrivalOutcome) ?? "unknown"
        doorHandleAction = try c.decodeIfPresent(String.self, forKey: .doorHandleAction) ?? "unknown"
        scanSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .scanSeconds) ?? 0
        suspendSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .suspendSeconds) ?? 0
        connectedSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .connectedSeconds) ?? 0
        unknownEvidenceSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .unknownEvidenceSeconds) ?? 0
        autoSubmitCount = try c.decodeIfPresent(Int.self, forKey: .autoSubmitCount) ?? 0
        failureCounts = try c.decodeIfPresent([String: Int].self, forKey: .failureCounts) ?? [:]
        lastFailure = try c.decodeIfPresent(String.self, forKey: .lastFailure)
        manualConfirmation = try c.decodeIfPresent(String.self, forKey: .manualConfirmation)
        lastKnownVehicleState = try c.decodeIfPresent(String.self, forKey: .lastKnownVehicleState) ?? "unknown"
        lastVehicleStateFreshness = try c.decodeIfPresent(String.self, forKey: .lastVehicleStateFreshness) ?? "unknown"
        shadowSummary = try c.decodeIfPresent(ShadowCycleSummary.self, forKey: .shadowSummary)
    }
}

/// 停车周期状态机：内部换轮/前后台切换/系统恢复不重置；仅由锁态真实变化、用户操作或统计事件更新。
struct ParkingCycleTracker {
    static let maxCycles = 3
    static let manualLinkWindow: TimeInterval = 10.0
    /// E76：相邻观测间隔超过该值且仍有活动标记时，整段记为“无证据”，不冒充扫描/连接时长。
    static let maxEvidenceGap: TimeInterval = 60.0

    private enum UnlockLinkResult {
        case linked(Int)
        case notLinked
        case unknown
    }

    private struct PendingManualAction {
        var kind: String
        var atWall: TimeInterval
        var cycleID: Int
        /// E74 补充：动作标识；结果按它配对，不用 lastIndex 猜未决项。
        var actionID: String?
        var resolved: String?
        var linkedUnlockCycleID: Int?
    }

    private(set) var current: ParkingCycleRecord?
    private(set) var recent: [ParkingCycleRecord] = []
    /// E74：最近一次解锁所属周期；用户事后补记到门/门把手结果时绑定它，重新上锁后仍写回旧周期。
    private(set) var lastUnlockCycleID: Int?
    private var nextID: Int
    private var pendingActions: [PendingManualAction] = []
    private var scanActive = false
    private var suspendActive = false
    private var connectedActive = false
    private var lastMono: TimeInterval?

    init(recent: [ParkingCycleRecord] = []) {
        let sorted = recent.sorted { $0.id < $1.id }
        self.recent = Array(sorted.suffix(Self.maxCycles))
        self.nextID = (sorted.map(\.id).max() ?? 0) + 1
    }

    /// 导出/持久化：最近 3 个周期（含当前周期），按旧到新。
    var allCycles: [ParkingCycleRecord] {
        var all = recent
        if let current { all.append(current) }
        return Array(all.sorted { $0.id < $1.id }.suffix(Self.maxCycles))
    }

    var currentCycleID: Int? { current?.id }

    private mutating func archiveCurrent(at wall: TimeInterval) {
        guard var c = current else { return }
        c.updatedAtWall = max(c.updatedAtWall, wall)
        recent.append(c)
        if recent.count > Self.maxCycles {
            recent.removeFirst(recent.count - Self.maxCycles)
        }
        current = nil
        lastMono = nil
    }

    private mutating func withCurrent(at wall: TimeInterval, _ body: (inout ParkingCycleRecord) -> Void) -> Bool {
        guard let id = current?.id else { return false }
        return updateCycle(id: id, at: wall, body)
    }

    /// E74：补记必须带事件所属周期 ID；该周期已归档也写回它，找不到或 ID 未知就留空，不写到新的 current。
    @discardableResult
    private mutating func updateCycle(id: Int, at wall: TimeInterval, _ body: (inout ParkingCycleRecord) -> Void) -> Bool {
        if var c = current, c.id == id {
            c.updatedAtWall = max(c.updatedAtWall, wall)
            body(&c)
            current = c
            return true
        }
        if let index = recent.firstIndex(where: { $0.id == id }) {
            var r = recent[index]
            r.updatedAtWall = max(r.updatedAtWall, wall)
            body(&r)
            recent[index] = r
            return true
        }
        return false
    }

    private func currentLockState() -> ParkingLockState {
        current?.lockState ?? .unknown
    }

    private func isManualUnlockAction(_ kind: String) -> Bool {
        kind == "rke_unlock"
    }

    /// E74：仅按本 App 最近的 rke_unlock 人工动作判断关联；没有人工动作是正常无感到达，不标异常。
    private func classifyUnlock(at wall: TimeInterval) -> UnlockLinkResult {
        guard let index = pendingActions.lastIndex(where: { isManualUnlockAction($0.kind) && $0.atWall <= wall + 1 }) else {
            return .notLinked
        }
        let action = pendingActions[index]
        let delta = wall - action.atWall
        if delta < -1 { return .unknown }
        if delta > Self.manualLinkWindow { return .notLinked }
        // 一次人工解锁动作最多关联一次解锁事件；重新上锁后再解锁不能复用同一条动作。
        if action.linkedUnlockCycleID != nil { return .notLinked }
        // E74 补充：失败结果先到或后到都归“未知”，同一动作与结果交换回调顺序分类一致。
        if action.resolved == "fail" { return .unknown }
        return .linked(index)
    }

    private func makeCycle(id: Int, at wall: TimeInterval, source: String) -> ParkingCycleRecord {
        var r = ParkingCycleRecord(id: id, startedAtWall: wall, updatedAtWall: wall)
        r.lockState = .locked
        r.lockStateSource = source
        r.lockStateChanges = 0      // 初始上锁是初始状态，不算一次变化
        r.lockNotifyCount = 1       // 一条确认的上锁事件
        return r
    }

    /// 记录真实锁态变化；重复同一锁态只更新新鲜度、不重复计数、不重建周期。
    @discardableResult
    mutating func noteLockState(_ state: ParkingLockState, source: String, at wall: TimeInterval) -> Bool {
        guard state != .unknown else { return false }
        if current != nil {
            if state == currentLockState() { return false }
            if state == .locked {
                // E74：解锁→再上锁的边界事件只归新周期；旧周期不再额外记这次上锁/变化。
                archiveCurrent(at: wall)
                let r = makeCycle(id: nextID, at: wall, source: source)
                nextID += 1
                current = r
                lastMono = nil
                scanActive = false
                suspendActive = false
                connectedActive = false
                return true
            }
            guard let cid = current?.id else { return false }
            let link = classifyUnlock(at: wall)
            _ = updateCycle(id: cid, at: wall) { r in
                r.lockStateChanges += 1
                switch link {
                case .linked:
                    r.unlockLinkedManualCount += 1
                case .notLinked:
                    r.unlockNotLinkedCount += 1
                case .unknown:
                    r.unlockLinkUnknownCount += 1
                }
                r.lockState = .unlocked
                r.lockStateSource = source
            }
            if case .linked(let index) = link, pendingActions.indices.contains(index) {
                pendingActions[index].linkedUnlockCycleID = cid
            }
            lastUnlockCycleID = cid
            return true
        }
        guard state == .locked else { return false }
        let r = makeCycle(id: nextID, at: wall, source: source)
        nextID += 1
        current = r
        lastMono = nil
        scanActive = false
        suspendActive = false
        connectedActive = false
        return true
    }

    // MARK: - E76 观测时长：扫描、系统挂起、实际连接独立累计

    mutating func setScanActive(_ active: Bool, at mono: TimeInterval) {
        accrue(at: mono)
        scanActive = active
    }

    mutating func setConnectActive(_ active: Bool, at mono: TimeInterval) {
        accrue(at: mono)
        connectedActive = active
    }

    mutating func setSuspendActive(_ active: Bool, at mono: TimeInterval) {
        accrue(at: mono)
        suspendActive = active
    }

    mutating func setObservation(scanActive scan: Bool, suspendActive suspend: Bool, connected: Bool, at mono: TimeInterval) {
        accrue(at: mono)
        scanActive = scan
        suspendActive = suspend
        connectedActive = connected
    }

    /// 停止常驻时结算并清空活动标记；之后冻结再久也不会继续追加扫描/连接时长。
    mutating func stopObservation(at mono: TimeInterval) {
        accrue(at: mono)
        scanActive = false
        suspendActive = false
        connectedActive = false
    }

    mutating func accrue(at mono: TimeInterval) {
        guard mono.isFinite else { return }
        guard let last = lastMono else {
            lastMono = mono
            return
        }
        // E76：倒序时间不回拨计时基准，否则后续正向时间会被重复累计。
        guard mono >= last else { return }
        let dt = mono - last
        lastMono = mono
        guard var r = current else { return }
        if dt > Self.maxEvidenceGap {
            if scanActive || suspendActive || connectedActive {
                r.unknownEvidenceSeconds += dt
            }
            current = r
            return
        }
        if scanActive { r.scanSeconds += dt }
        if suspendActive { r.suspendSeconds += dt }
        if connectedActive { r.connectedSeconds += dt }
        current = r
    }

    // MARK: - 统计事件

    @discardableResult
    mutating func recordTargetSeen(at wall: TimeInterval) -> Int? {
        guard let id = current?.id else { return nil }
        _ = updateCycle(id: id, at: wall) { r in
            r.targetSeenCount += 1
            if r.firstBroadcastOffset == nil {
                r.firstBroadcastOffset = max(0, wall - r.startedAtWall)
            }
        }
        return id
    }

    mutating func recordAutoSubmit(at wall: TimeInterval) {
        _ = withCurrent(at: wall) { $0.autoSubmitCount += 1 }
    }

    mutating func recordFailure(_ reason: String, at wall: TimeInterval) {
        guard !reason.isEmpty else { return }
        _ = withCurrent(at: wall) { r in
            r.failureCounts[reason, default: 0] += 1
            r.lastFailure = reason
        }
    }

    /// E74：人工动作按发生时所属周期绑定；返回该周期 ID，无法确定时不写。actionID 用于结果配对。
    @discardableResult
    mutating func recordUserAction(_ kind: String, manual: Bool = false, actionID: String? = nil, at wall: TimeInterval) -> Int? {
        guard let cid = current?.id else { return nil }
        _ = updateCycle(id: cid, at: wall) { r in
            r.userActionCount += 1
            if manual { r.manualActionCount += 1 }
        }
        if manual {
            pendingActions.append(PendingManualAction(kind: kind, atWall: wall, cycleID: cid, actionID: actionID,
                                                      resolved: nil, linkedUnlockCycleID: nil))
            if pendingActions.count > 8 { pendingActions.removeFirst(pendingActions.count - 8) }
        }
        return cid
    }

    /// E74：人工结果按 actionID 绑定到对应动作及周期；无 actionID 时只配未决 RKE 动作，不串到 manualTakeover。
    @discardableResult
    mutating func recordManualConfirmation(_ result: String, actionID: String? = nil, at wall: TimeInterval) -> Bool {
        let index: Int?
        if let actionID {
            index = pendingActions.lastIndex(where: { $0.resolved == nil && $0.actionID == actionID })
        } else {
            index = pendingActions.lastIndex(where: { $0.resolved == nil && $0.kind != "manualTakeover" })
        }
        guard let index else { return false }
        let action = pendingActions[index]
        let failed = result.contains("fail") || result.contains("timeout") || result.contains("error")
        pendingActions[index].resolved = failed ? "fail" : "ok"
        var updated = updateCycle(id: action.cycleID, at: wall) { $0.manualConfirmation = result }
        if failed {
            _ = updateCycle(id: action.cycleID, at: wall) { $0.manualActionFailedCount += 1 }
            if let linkedCycleID = action.linkedUnlockCycleID {
                let reclassified = updateCycle(id: linkedCycleID, at: wall) { r in
                    if r.unlockLinkedManualCount > 0 { r.unlockLinkedManualCount -= 1 }
                    r.unlockLinkUnknownCount += 1
                }
                updated = reclassified || updated
            }
        }
        return updated
    }

    /// E74：到门/门把手是事后反馈，必须指明事件所属周期；ID 为空或已淘汰则留空。
    @discardableResult
    mutating func setArrivalOutcome(_ outcome: String, cycleID: Int?, at wall: TimeInterval) -> Bool {
        guard ["opened", "waited", "needsManual", "unknown"].contains(outcome), let cycleID else { return false }
        return updateCycle(id: cycleID, at: wall) { $0.arrivalOutcome = outcome }
    }

    @discardableResult
    mutating func setDoorHandleAction(_ action: String, cycleID: Int?, at wall: TimeInterval) -> Bool {
        guard ["opened", "notOpened", "unknown"].contains(action), let cycleID else { return false }
        return updateCycle(id: cycleID, at: wall) { $0.doorHandleAction = action }
    }

    /// E80：只记录当前停车周期的简短影子摘要；已归档周期不接收新影子记录。
    @discardableResult
    mutating func noteShadowSummary(_ summary: ShadowCycleSummary, at wall: TimeInterval) -> Bool {
        guard let cid = current?.id else { return false }
        return updateCycle(id: cid, at: wall) { $0.shadowSummary = summary }
    }

    /// 只记录最近一次车况文本及新鲜度；过期/重启后仍只是“最后一次记录”，不当作当前状态。
    mutating func noteVehicleState(_ text: String, freshness: String, at wall: TimeInterval) {
        _ = withCurrent(at: wall) { r in
            r.lastKnownVehicleState = text
            r.lastVehicleStateFreshness = freshness
        }
    }

    /// 只导出相对时间、固定枚举与计数；不写绝对时间、位置或标识。
    func reportText(nowWall: TimeInterval = Date().timeIntervalSince1970) -> String {
        var lines = ["停车周期统计（最近3个周期，仅相对时间与固定枚举）"]
        let records = allCycles
        if records.isEmpty { lines.append("暂无已确认上锁的停车周期") }
        for r in records.reversed() {
            let isCurrent = current?.id == r.id
            let age = max(0, nowWall - r.updatedAtWall)
            let label: String
            if isCurrent {
                label = "当前周期"
            } else if age > 300 {
                label = "最后一次记录（非当前状态，距今\(Int(age.rounded()))秒）"
            } else {
                label = "最近周期"
            }
            let offset = max(0, r.updatedAtWall - r.startedAtWall)
            lines.append("\(label) #\(r.id) · 更新于起点后\(Int(offset.rounded()))秒 · 锁态\(r.lockState.rawValue) 来源\(r.lockStateSource) 锁事件\(r.lockNotifyCount)次（含初始） 状态变化\(r.lockStateChanges)次")
            lines.append("  解锁关联：人工\(r.unlockLinkedManualCount) 非人工\(r.unlockNotLinkedCount) 未知\(r.unlockLinkUnknownCount)；人工失败\(r.manualActionFailedCount)次")
            let first = r.firstBroadcastOffset.map { String(format: "+%.0f秒", $0) } ?? "无"
            lines.append("  首次广播\(first) · 到门确认\(r.arrivalOutcome) · 门把手\(r.doorHandleAction) · 人工确认\(r.manualConfirmation ?? "无")")
            lines.append("  扫描\(Int(r.scanSeconds.rounded()))秒 · 系统挂起\(Int(r.suspendSeconds.rounded()))秒 · 已连接\(Int(r.connectedSeconds.rounded()))秒 · 无证据\(Int(r.unknownEvidenceSeconds.rounded()))秒 · 自动提交\(r.autoSubmitCount)次 · 用户操作\(r.userActionCount)次(人工\(r.manualActionCount)) · 失败\(r.lastFailure ?? "无")")
            if r.lastKnownVehicleState != "unknown" {
                lines.append("  车况\(r.lastVehicleStateFreshness)：\(r.lastKnownVehicleState)")
            }
            if let shadow = r.shadowSummary {
                lines.append("  " + shadow.text())
            }
        }
        return lines.joined(separator: "\n")
    }
}

/// 0.98（E63/E64）：只读车况离车证据评估（纯逻辑，仅后台/只记录；未接入实车字段前不驱动车控）。
enum VehicleUseEvidence: String, Equatable {
    case driving
    case parkedUncertain
    case possibleExit
    case unknown
}

struct VehicleMotionSnapshot: Equatable {
    var gear: String?
    var speed: Double?
    var driverDoorOpen: Bool?
    var passengerDoorOpen: Bool?
    var tailgateOpen: Bool?
    var collectedAtWall: TimeInterval?
    var receivedAtWall: TimeInterval?
    var sourceTrusted: Bool = true
}

struct VehicleUseEvaluator {
    /// 新鲜度窗口只是保守评估参数，不代表车辆规格；超过即未知。
    static let maxAge: TimeInterval = 60

    /// E75：采集年龄与接收年龄都要校验；采集旧但接收新的延迟缓存包不算新鲜。
    static func timeWindowValid(collected: TimeInterval, received: TimeInterval, nowWall: TimeInterval) -> Bool {
        guard collected.isFinite, received.isFinite, nowWall.isFinite else { return false }
        guard collected <= received + 1, received <= nowWall + 2 else { return false }
        guard nowWall - collected <= maxAge, nowWall - received <= maxAge else { return false }
        return true
    }

    static func evaluate(_ s: VehicleMotionSnapshot, nowWall: TimeInterval) -> VehicleUseEvidence {
        guard s.sourceTrusted, let collected = s.collectedAtWall, let received = s.receivedAtWall else { return .unknown }
        guard timeWindowValid(collected: collected, received: received, nowWall: nowWall) else { return .unknown }
        if let v = s.speed, !v.isFinite { return .unknown }
        let gear = s.gear?.uppercased()
        // 新鲜 D/R 或明确非零车速：保持行车保护（等红灯、低速倒车也算）。
        if gear == "D" || gear == "R" { return .driving }
        if let v = s.speed, v > 0.5 { return .driving }
        let parkedCandidate = gear == "P" || gear == "N" || (s.speed.map { abs($0) <= 0.5 } ?? false)
        if parkedCandidate {
            // P/N/零速本身不说明人已离开；仅记录为车旁/下车候选，不宣称无人或已锁。
            if s.driverDoorOpen == true || s.passengerDoorOpen == true || s.tailgateOpen == true {
                return .possibleExit
            }
            return .parkedUncertain
        }
        return .unknown
    }
}

/// 带时序校验的只读车况跟踪：只接受可信来源、采集/接收时间合理且按采集时间前进的新鲜快照；
/// E75：过期/倒序/重复/不可信包直接丢弃，不覆盖仍有效的新证据；当前证据在读取时也按采集/接收时间过期。
struct VehicleUseTracker {
    private(set) var evidence: VehicleUseEvidence = .unknown
    private var lastCollectedAt: TimeInterval?
    private var lastReceivedAt: TimeInterval?

    private mutating func expireIfNeeded(at nowWall: TimeInterval) -> VehicleUseEvidence {
        guard evidence != .unknown else { return .unknown }
        guard let collected = lastCollectedAt, let received = lastReceivedAt,
              VehicleUseEvaluator.timeWindowValid(collected: collected, received: received, nowWall: nowWall) else {
            evidence = .unknown
            return .unknown
        }
        return evidence
    }

    mutating func ingest(_ s: VehicleMotionSnapshot, nowWall: TimeInterval) -> VehicleUseEvidence {
        guard s.sourceTrusted, let collected = s.collectedAtWall, let received = s.receivedAtWall else {
            // 不可信或时间缺失的包丢弃，不清掉当前仍新鲜的证据。
            return expireIfNeeded(at: nowWall)
        }
        guard VehicleUseEvaluator.timeWindowValid(collected: collected, received: received, nowWall: nowWall) else {
            // 延迟缓存/过期旧包丢弃；当前证据是否过期单独由 expireIfNeeded 判断。
            return expireIfNeeded(at: nowWall)
        }
        if let last = lastCollectedAt, collected <= last {
            // 重复或更旧的快照（如旧 P 档晚于新 D 档到达）不覆盖较新证据，也不把保护提前解除。
            return expireIfNeeded(at: nowWall)
        }
        lastCollectedAt = collected
        lastReceivedAt = received
        evidence = VehicleUseEvaluator.evaluate(s, nowWall: nowWall)
        return evidence
    }

    /// 无新包时读取也按当前时间校验过期，避免旧“行车中”证据一直有效。
    mutating func currentEvidence(at nowWall: TimeInterval) -> VehicleUseEvidence {
        expireIfNeeded(at: nowWall)
    }

    mutating func reset() {
        evidence = .unknown
        lastCollectedAt = nil
        lastReceivedAt = nil
    }
}

/// 0.98（E56）：人工接手从点击起算的等待上限（纯逻辑，离线可测）。
struct ManualTakeoverWindow: Equatable {
    static let timeout: TimeInterval = 35.0
    let startedAt: TimeInterval

    var deadline: TimeInterval { startedAt + Self.timeout }

    func remaining(at now: TimeInterval) -> TimeInterval {
        max(0, deadline - now)
    }

    func isExpired(at now: TimeInterval) -> Bool {
        now >= deadline
    }
}

/// 0.98（E55）：按外设串行管理取消标记与超时重同步（纯逻辑，离线可测）。
/// 取消标记只有收到系统回调、或超时核对到系统状态已断开时才移除；
/// 超时但系统仍非断开时保持标记并重新发起取消，不抢跑新连接。
struct PeripheralCancelGate: Equatable {
    enum TimeoutOutcome: Equatable {
        case resolved
        case retryCancel
        case unresolved
    }

    /// 每个外设最多发起的主动取消失败重发次数（含首次共 3 次）；之后停止主动取消但保留“未确认”状态。
    static let maxRequestsPerPeripheral = 3

    /// 正在主动取消/等待系统回调的外设。
    private(set) var pending: Set<UUID> = []
    /// 取消请求已用完但系统仍未确认断开的外设；不能当成取消成功，阻塞新连接直到新的系统状态/回调证据。
    private(set) var unresolved: Set<UUID> = []
    private var attempts: [UUID: Int] = [:]

    func isPending(_ id: UUID) -> Bool {
        pending.contains(id)
    }

    func isUnresolved(_ id: UUID) -> Bool {
        unresolved.contains(id)
    }

    /// 尚未确认取消（排队/未确认）的外设都需要阻塞后继连接。
    func isBlocked(_ id: UUID) -> Bool {
        pending.contains(id) || unresolved.contains(id)
    }

    func attemptsUsed(_ id: UUID) -> Int {
        attempts[id] ?? 0
    }

    /// 登记一个待取消外设并计首次主动取消请求；同一待取消/未确认项重复登记不重置次数。
    mutating func request(_ id: UUID) {
        guard !isBlocked(id) else { return }
        pending.insert(id)
        attempts[id] = 1
    }

    /// 只有真实的系统回调/新状态确认才能移除 pending 或 unresolved；迟到回调最多确认一次。
    @discardableResult
    mutating func acknowledge(_ id: UUID) -> Bool {
        let hadPending = pending.remove(id) != nil
        let hadUnresolved = unresolved.remove(id) != nil
        guard hadPending || hadUnresolved else { return false }
        attempts.removeValue(forKey: id)
        return true
    }

    /// 1.5 秒超时后的处理：系统已断开 → 确认成功并移除标记；仍有额度 → 保留 pending 并重发取消；
    /// 额度用完 → 从 active pending 移到 unresolved（未知结果，不算成功也不无限发取消），等待新的系统证据。
    mutating func timeout(_ id: UUID, systemDisconnected: Bool) -> TimeoutOutcome {
        guard pending.contains(id) else {
            return unresolved.contains(id) ? .unresolved : .resolved
        }
        if systemDisconnected {
            _ = acknowledge(id)
            return .resolved
        }
        let used = attempts[id] ?? 1
        if used < Self.maxRequestsPerPeripheral {
            attempts[id] = used + 1
            return .retryCancel
        }
        pending.remove(id)
        unresolved.insert(id)
        return .unresolved
    }

    /// 仅由新的系统状态核对确认断开时调用；清除未确认记录，允许后续连接重新尝试。
    /// unresolved 只表示本次主动取消未确认；调用方可在冷却后释放，以新的连接尝试重试。
    /// 迟到的旧回调仍由 LinkAttemptTracker 与系统状态守卫防误伤。
    mutating func releaseUnresolvedForRetry(_ id: UUID) -> Bool {
        guard unresolved.remove(id) != nil else { return false }
        attempts.removeValue(forKey: id)
        return true
    }

    mutating func confirmUnresolvedDisconnected(_ id: UUID) -> Bool {
        guard unresolved.remove(id) != nil else { return false }
        attempts.removeValue(forKey: id)
        return true
    }

    mutating func clearAll() {
        pending.removeAll()
        unresolved.removeAll()
        attempts.removeAll()
    }
}

// MARK: - 0.98（E71/E72/E73/E62）只读影子：运动行为、信号趋势、可选观察、耗电计数
// 以下类型只做记录与离线评估；不触发门锁、强制断连、扫描频率变更或任何新增通信。

/// E71：运动行为分桶摘要（只读，不替代 03/01 的原厂逐样本上报）。
struct MotionBehaviorSummary: Equatable {
    enum State: String, Equatable { case moving, steady, unknown }
    var state: State = .unknown
    var session: Int = 0
    var validBuckets: Int = 0
    var validSamples: Int = 0
    var movingSamples: Int = 0
    var movingRatio: Double = 0
    var lastSampleAge: TimeInterval?
}

/// E71：3 个连续 1 秒桶，每桶至少 3 个有效样本，且三桶运动占比都 ≥0.5（持续运动）或都 ≤0.2（稳定）才出结论。
/// 旧会话、迟到、倒序、缺失、过期样本都不能证明静止，状态回到 unknown。
struct MotionBehaviorTracker {
    static let bucketSeconds: TimeInterval = 1.0
    static let windowBuckets = 3
    static let minSamplesPerBucket = 3
    static let moveBucketRatio = 0.5
    static let steadyBucketRatio = 0.2
    static let maxFreshAge: TimeInterval = 2.5

    private struct Bucket {
        var samples = 0
        var moving = 0
    }

    private var buckets: [Int: Bucket] = [:]
    private var session = 0
    private var lastSampleAt: TimeInterval?
    private var lastBucketIndex: Int?

    var currentSession: Int { session }

    @discardableResult
    mutating func startSession() -> Int {
        session += 1
        buckets.removeAll()
        lastSampleAt = nil
        lastBucketIndex = nil
        return session
    }

    mutating func stopSession() {
        session += 1
        buckets.removeAll()
        lastSampleAt = nil
        lastBucketIndex = nil
    }

    private func bucketIndex(_ t: TimeInterval) -> Int {
        Int(floor(t / Self.bucketSeconds))
    }

    /// 记录一个运动样本；旧会话、迟到、倒序样本直接丢弃。
    @discardableResult
    mutating func record(moving: Bool, at now: TimeInterval, session sampleSession: Int? = nil) -> MotionBehaviorSummary {
        guard now.isFinite else { return summary(at: now) }
        if let sampleSession, sampleSession != session { return summary(at: now) }
        if let last = lastSampleAt, now < last { return summary(at: now) }
        let bucket = bucketIndex(now)
        if let lastBucket = lastBucketIndex, bucket < lastBucket { return summary(at: now) }
        lastBucketIndex = bucket
        lastSampleAt = now
        var b = buckets[bucket] ?? Bucket()
        b.samples += 1
        if moving { b.moving += 1 }
        buckets[bucket] = b
        // 保留当前正在收集的桶 + 前 3 个完整桶，供完整秒桶判定使用。
        buckets = buckets.filter { $0.key >= bucket - Self.windowBuckets }
        return summary(at: now)
    }

    /// E78：只用已经结束的完整秒桶（now 所在秒之前的连续 3 个桶）判定持续运动/稳定；
    /// 正在收集的新桶不影响上一有效结论；断档（缺完整桶）或样本过期（>maxFreshAge）回未知。
    func summary(at now: TimeInterval) -> MotionBehaviorSummary {
        var out = MotionBehaviorSummary()
        out.session = session
        guard now.isFinite else { return out }
        if let last = lastSampleAt { out.lastSampleAge = now - last }
        let currentBucket = bucketIndex(now)
        var present: [Bucket] = []
        for key in (currentBucket - Self.windowBuckets)...(currentBucket - 1) {
            if let b = buckets[key] { present.append(b) }
        }
        out.validBuckets = present.count
        out.validSamples = present.reduce(0) { $0 + $1.samples }
        out.movingSamples = present.reduce(0) { $0 + $1.moving }
        out.movingRatio = out.validSamples > 0 ? Double(out.movingSamples) / Double(out.validSamples) : 0
        guard let last = lastSampleAt, now >= last, now - last <= Self.maxFreshAge else { return out }
        guard present.count == Self.windowBuckets else { return out }
        var allMoving = true
        var allSteady = true
        for b in present {
            guard b.samples >= Self.minSamplesPerBucket else { return out }
            let ratio = Double(b.moving) / Double(b.samples)
            if ratio < Self.moveBucketRatio { allMoving = false }
            if ratio > Self.steadyBucketRatio { allSteady = false }
        }
        if allMoving { out.state = .moving }
        else if allSteady { out.state = .steady }
        return out
    }
}

/// E62/E71：同源 RSSI 每秒一个独立桶的趋势摘要；短窗三点中位数去单跳，不补空窗、不继承旧轮。
struct SignalTrendSummary: Equatable {
    enum Trend: String, Equatable {
        case nearer, farther, steady, weakSteady, oscillating, insufficient
    }
    var trend: Trend = .insufficient
    var session: Int = 0
    var validBuckets: Int = 0
    var missingBuckets: Int = 0
    var missingRatio: Double = 0
    var lastSampleAge: TimeInterval?
    var burstSamples: Int = 0
    var backwardsSamples: Int = 0
    var medianRSSI: Int?
    /// E79：累计被接受的新秒桶数；只在每个新有效秒桶变化时触发一次影子评估，同秒突发不重复。
    var acceptedBuckets: Int = 0
}

struct SignalTrendTracker {
    static let bucketSeconds: TimeInterval = 1.0
    static let windowBuckets = 5
    static let consecutiveBuckets = 4
    static let maxFreshAge: TimeInterval = 3.0
    static let gapReset: TimeInterval = 12.0
    static let trendDelta = 3
    static let oscillationDelta = 4
    static let weakThreshold = -86

    private var session: Int
    private var bucketRSSI: [Int: Int] = [:]
    private var lastBucketIndex: Int?
    private var lastAcceptedAt: TimeInterval?
    private var burstSamples = 0
    private var backwardsSamples = 0
    private var acceptedBuckets = 0

    init(session: Int = 0) {
        self.session = session
    }

    /// 新一轮开始：清空上一轮样本与计数。
    mutating func beginSession(_ newSession: Int) {
        session = newSession
        bucketRSSI.removeAll()
        lastBucketIndex = nil
        lastAcceptedAt = nil
        burstSamples = 0
        backwardsSamples = 0
        acceptedBuckets = 0
    }

    private func bucketIndex(_ t: TimeInterval) -> Int {
        Int(floor(t / Self.bucketSeconds))
    }

    /// 每秒同源最多一票；回调突发只计数不追加，时间倒退清空旧证据，长时间空窗不补样本。
    @discardableResult
    mutating func record(rssi: Int, at now: TimeInterval, session newSession: Int) -> SignalTrendSummary {
        guard now.isFinite, (-127...20).contains(rssi) else { return summary(at: now) }
        if newSession < session { return summary(at: now) }
        if newSession > session { beginSession(newSession) }
        if let last = lastAcceptedAt, now < last {
            backwardsSamples += 1
            bucketRSSI.removeAll()
            lastBucketIndex = nil
            lastAcceptedAt = nil
            return summary(at: now)
        }
        if let last = lastAcceptedAt, now - last > Self.gapReset {
            bucketRSSI.removeAll()
            lastBucketIndex = nil
            lastAcceptedAt = nil
        }
        let bucket = bucketIndex(now)
        if let lastBucket = lastBucketIndex {
            if bucket == lastBucket {
                burstSamples += 1
                return summary(at: now)
            }
            if bucket < lastBucket {
                backwardsSamples += 1
                return summary(at: now)
            }
        }
        bucketRSSI[bucket] = rssi
        lastBucketIndex = bucket
        lastAcceptedAt = now
        acceptedBuckets += 1
        bucketRSSI = bucketRSSI.filter { $0.key >= bucket - (Self.windowBuckets - 1) }
        return summary(at: now)
    }

    func summary(at now: TimeInterval) -> SignalTrendSummary {
        var out = SignalTrendSummary()
        out.session = session
        out.burstSamples = burstSamples
        out.backwardsSamples = backwardsSamples
        out.acceptedBuckets = acceptedBuckets
        guard let anchor = lastBucketIndex, let last = lastAcceptedAt else { return out }
        out.lastSampleAge = now.isFinite ? now - last : nil
        var values: [(Int, Int)] = []
        for key in (anchor - (Self.windowBuckets - 1))...anchor {
            if let v = bucketRSSI[key] { values.append((key, v)) }
        }
        out.validBuckets = values.count
        out.missingBuckets = Self.windowBuckets - values.count
        out.missingRatio = Double(out.missingBuckets) / Double(Self.windowBuckets)
        guard now.isFinite, let age = out.lastSampleAge, age >= 0, age <= Self.maxFreshAge else { return out }
        var seq: [Int] = []
        for key in (anchor - (Self.consecutiveBuckets - 1))...anchor {
            guard let v = bucketRSSI[key] else { return out }
            seq.append(v)
        }
        let prevMedian = [seq[0], seq[1], seq[2]].sorted()[1]
        let recentMedian = [seq[1], seq[2], seq[3]].sorted()[1]
        out.medianRSSI = recentMedian
        let delta = recentMedian - prevMedian
        let diffs = [seq[1] - seq[0], seq[2] - seq[1], seq[3] - seq[2]]
        var signs: [Int] = []
        for d in diffs {
            if d >= Self.oscillationDelta { signs.append(1) }
            else if d <= -Self.oscillationDelta { signs.append(-1) }
        }
        var signChanges = 0
        if signs.count >= 2 {
            for i in 1..<signs.count where signs[i] != signs[i - 1] { signChanges += 1 }
        }
        if signChanges >= 2 { out.trend = .oscillating; return out }
        if delta >= Self.trendDelta { out.trend = .nearer; return out }
        if delta <= -Self.trendDelta { out.trend = .farther; return out }
        if seq.allSatisfy({ $0 <= Self.weakThreshold }) { out.trend = .weakSteady; return out }
        out.trend = .steady
        return out
    }
}

/// E72/E80：可选观察影子摘要（计划秒数与有证据的实际观察秒数分开；进程重启清空旧决策）。
struct OptionalPollSummary: Codable, Equatable {
    var decision: String = "ignore"
    var cappedDecision: String = "ignore"
    var windowsOpened: Int = 0
    var cappedWindowsOpened: Int = 0
    var cappedLimited: Int = 0
    var observeDecisions: Int = 0
    var cappedObserveDecisions: Int = 0
    var plannedSeconds: TimeInterval = 0
    var observedSeconds: TimeInterval = 0
    var cappedPlannedSeconds: TimeInterval = 0
    var cappedObservedSeconds: TimeInterval = 0
    var quietEvents: Int = 0
    var driveEvents: Int = 0
    var unknownEvents: Int = 0
    var ignoredEvents: Int = 0
    var lastEventAt: TimeInterval?
}

/// E72：R7_poll_shadow.py 的 Swift 影子移植，并并行对照“不限额”和“每分钟最多 16 秒额外观察”。
/// 只接受已过滤的事件摘要（趋势/运动摘要/新交互/行车证据），不接受原始单点；只记录，不触发采样或通信。
/// E80：开窗只记计划秒数；实际观察秒数按有证据的时间结算，停止/换轮/断档时截断；重启清空旧决策与时间。
struct OptionalPollShadow: Codable, Equatable {
    static let freshMotionAge: TimeInterval = 3.0
    static let observeWindow: TimeInterval = 8.0
    static let gapReset: TimeInterval = 15.0
    static let capPerWindow: TimeInterval = 16.0
    static let capWindow: TimeInterval = 60.0

    private struct Snapshot: Codable, Equatable {
        var until: TimeInterval = -1
        var last: TimeInterval = -1
        var session: Int = -1
        var driving = false
        var previous = ""
        /// 当前观察窗内已结算到的实际观察时刻（nil 表示不在观察窗内）。
        var observedSince: TimeInterval?
    }

    private struct Interval: Codable, Equatable {
        var start: TimeInterval
        var end: TimeInterval
    }

    private var uncapped = Snapshot()
    private var capped = Snapshot()
    private var cappedIntervals: [Interval] = []
    private(set) var summary = OptionalPollSummary()

    /// 当前不限额影子是否处于观察窗口内（只读；供无消费者统计/到门前覆盖，不驱动采样）。
    func isObserving(at t: TimeInterval) -> Bool {
        uncapped.until > t
    }

    /// E82：限额 16 秒/60 秒影子是否处于观察窗口内（单独快照，不混用不限额状态）。
    func isCappedObserving(at t: TimeInterval) -> Bool {
        capped.until > t
    }

    /// 进程重启：单调时钟原点重置，清除旧窗口、旧决策、lastEventAt 与累计观察摘要。
    mutating func resetLiveStateForNewProcess() {
        uncapped = Snapshot()
        capped = Snapshot()
        cappedIntervals.removeAll()
        summary = OptionalPollSummary()
    }

    /// 停止/换轮时截断当前观察窗：只把到 t 为止的时间计入实际观察秒数，并同步截断已预留的限额区间。
    mutating func stopObservation(at t: TimeInterval) {
        guard t.isFinite else { return }
        settleObserved(&uncapped, observed: &summary.observedSeconds, upTo: t, keepOpen: false)
        settleObserved(&capped, observed: &summary.cappedObservedSeconds, upTo: t, keepOpen: false)
        if uncapped.until > t { uncapped.until = t }
        if capped.until > t { capped.until = t }
        truncateCappedIntervals(at: t)
    }

    /// E84：提前结束的限额窗口只保留实际执行到 t 的部分，未执行预留不占额度、保留跨周期已用时长。
    private mutating func truncateCappedIntervals(at t: TimeInterval) {
        guard t.isFinite else { return }
        var trimmed: [Interval] = []
        for iv in cappedIntervals {
            if iv.start >= t { continue }
            var copy = iv
            if copy.end > t { copy.end = t }
            if copy.end > copy.start { trimmed.append(copy) }
        }
        cappedIntervals = trimmed
    }

    private func settleObserved(_ state: inout Snapshot, observed: inout TimeInterval, upTo endAt: TimeInterval, keepOpen: Bool) {
        guard let since = state.observedSince else { return }
        let end = min(max(endAt, since), state.until)
        if end > since { observed += end - since }
        state.observedSince = (keepOpen && endAt < state.until) ? end : nil
    }

    private func rollingUsed(at t: TimeInterval) -> TimeInterval {
        let lower = t - Self.capWindow
        var used: TimeInterval = 0
        for iv in cappedIntervals {
            let s = max(iv.start, lower)
            let e = min(iv.end, t)
            if e > s { used += e - s }
        }
        return used
    }

    private func advance(_ state: inout Snapshot, at t: TimeInterval, session: Int, trend: String?,
                         motionMoving: Bool?, motionAge: TimeInterval?, drive: Bool?, interaction: Bool) -> String {
        if t <= state.last || session < state.session { return "ignore" }
        if session != state.session || t - state.last > Self.gapReset {
            state.until = -1
            state.driving = false
            state.previous = ""
            state.observedSince = nil
        }
        state.session = session
        state.last = t
        if drive == true {
            state.driving = true
            state.previous = ""
            state.until = -1
            state.observedSince = nil
            return "drive"
        }
        if state.driving {
            state.driving = false
            if drive == nil { return "unknown" }
        }
        var motionFresh = false
        if let motionAge, motionAge.isFinite, motionAge >= 0, motionAge <= Self.freshMotionAge { motionFresh = true }
        let moving = motionMoving == true && motionFresh
        let direction = trend == "nearer" || trend == "farther"
        let changed = moving && direction && state.previous != (trend ?? "")
        if moving && direction, let trend {
            state.previous = trend
        } else if (trend == "steady" || trend == "weakSteady") && motionMoving == false && motionFresh {
            state.previous = ""
        }
        if t < state.until { return "observe" }
        if interaction || changed { return "open" }
        if (trend == "steady" || trend == "oscillating" || trend == "weakSteady")
            && motionMoving == false && motionFresh {
            return "quiet"
        }
        return "unknown"
    }

    /// 只有事件到达才评估；未知/过期证据不额外开启观察；不补跑、不续期。
    @discardableResult
    mutating func event(at t: TimeInterval, session: Int, trend: String? = nil, motionMoving: Bool? = nil,
                        motionAge: TimeInterval? = nil, drive: Bool? = nil, interaction: Bool = false) -> OptionalPollSummary {
        guard t.isFinite else { return summary }
        // 先结算已过去的实际观察时间；会话切换/长断档只结算到上一个事件时刻（之后没有证据）。
        if t > uncapped.last && session >= uncapped.session {
            let reset = session != uncapped.session || t - uncapped.last > Self.gapReset
            if reset {
                settleObserved(&uncapped, observed: &summary.observedSeconds, upTo: uncapped.last, keepOpen: false)
            } else {
                settleObserved(&uncapped, observed: &summary.observedSeconds, upTo: t, keepOpen: true)
            }
        }
        if t > capped.last && session >= capped.session {
            let reset = session != capped.session || t - capped.last > Self.gapReset
            if reset {
                settleObserved(&capped, observed: &summary.cappedObservedSeconds, upTo: capped.last, keepOpen: false)
            } else {
                settleObserved(&capped, observed: &summary.cappedObservedSeconds, upTo: t, keepOpen: true)
            }
        }
        let base = advance(&uncapped, at: t, session: session, trend: trend, motionMoving: motionMoving,
                           motionAge: motionAge, drive: drive, interaction: interaction)
        let uncappedDecision: String
        if base == "open" {
            uncapped.until = t + Self.observeWindow
            uncapped.observedSince = t
            summary.windowsOpened += 1
            summary.plannedSeconds += Self.observeWindow
            uncappedDecision = "observe"
        } else {
            uncappedDecision = base
        }
        let cappedWasActive = capped.until > t
        let cappedRaw = advance(&capped, at: t, session: session, trend: trend, motionMoving: motionMoving,
                                motionAge: motionAge, drive: drive, interaction: interaction)
        if drive == true, cappedWasActive {
            // E84：行车证据提前结束可选观察窗时同步截断未执行的限额预留。
            truncateCappedIntervals(at: t)
        }
        let cappedDecision: String
        if cappedRaw == "open" {
            let used = rollingUsed(at: t)
            let remaining = Self.capPerWindow - used
            if remaining >= Self.observeWindow - 0.001 {
                capped.until = t + Self.observeWindow
                capped.observedSince = t
                cappedIntervals.append(Interval(start: t, end: t + Self.observeWindow))
                cappedIntervals = cappedIntervals.filter { $0.end > t - Self.capWindow }
                summary.cappedWindowsOpened += 1
                summary.cappedPlannedSeconds += Self.observeWindow
                cappedDecision = "observe"
            } else {
                summary.cappedLimited += 1
                cappedDecision = "capped"
            }
        } else {
            cappedDecision = cappedRaw
        }
        summary.decision = uncappedDecision
        summary.cappedDecision = cappedDecision
        summary.lastEventAt = t
        switch uncappedDecision {
        case "ignore": summary.ignoredEvents += 1
        case "drive": summary.driveEvents += 1
        case "unknown": summary.unknownEvents += 1
        case "quiet": summary.quietEvents += 1
        case "observe": summary.observeDecisions += 1
        default: break
        }
        if cappedDecision == "observe" { summary.cappedObserveDecisions += 1 }
        return summary
    }
}

/// E78/E81：运动样本采集时刻与回调送达时刻校验；积压/迟到/倒序样本不冒充新运动。
/// 保留原时基映射；异常时只把新偏移当候选，原时基恢复立即采用，候选连续对齐才确认；
/// 等待有界（超过上限重置并重新预热）；sampleTimestamp 来自 CoreMotion，deliveredAt 来自连续单调时钟。
struct MotionSampleGate {
    static let maxDeliveryDelay: TimeInterval = 1.0
    static let candidateTolerance: TimeInterval = 0.35
    static let candidateMinInterval: TimeInterval = 0.03
    static let candidateConfirmCount = 3
    static let maxPendingSamples = 20
    private var offset: TimeInterval?
    private var candidateOffset: TimeInterval?
    private var candidateStreak = 0
    private var candidatePending = 0
    private var lastSampleTimestamp: TimeInterval?
    private var lastDeliveredAt: TimeInterval?
    private(set) var acceptedSamples = 0
    private(set) var droppedStaleSamples = 0
    /// 时基确认/重置时递增；调用方据此重建行为会话重新预热。
    private(set) var epoch = 0

    mutating func reset() {
        offset = nil
        candidateOffset = nil
        candidateStreak = 0
        candidatePending = 0
        lastSampleTimestamp = nil
        lastDeliveredAt = nil
        acceptedSamples = 0
        droppedStaleSamples = 0
        epoch += 1
    }

    private func withinDelivery(_ delay: TimeInterval) -> Bool {
        delay >= -Self.maxDeliveryDelay && delay <= Self.maxDeliveryDelay
    }

    /// 返回换算后的单调时间；返回 nil 表示该样本已过时/积压/待重锚，应丢弃。
    mutating func accept(sampleTimestamp: TimeInterval, deliveredAt: TimeInterval) -> TimeInterval? {
        guard sampleTimestamp.isFinite, deliveredAt.isFinite else {
            droppedStaleSamples += 1
            return nil
        }
        if let last = lastSampleTimestamp, sampleTimestamp <= last {
            droppedStaleSamples += 1
            return nil
        }
        guard let currentOffset = offset, let lastTs = lastSampleTimestamp, let lastDelivered = lastDeliveredAt else {
            offset = deliveredAt - sampleTimestamp
            candidateOffset = nil
            candidateStreak = 0
            candidatePending = 0
            lastSampleTimestamp = sampleTimestamp
            lastDeliveredAt = deliveredAt
            acceptedSamples += 1
            return deliveredAt
        }
        let deltaSample = sampleTimestamp - lastTs
        let deltaDelivered = deliveredAt - lastDelivered
        let originalMapped = sampleTimestamp + currentOffset
        let originalDelay = deliveredAt - originalMapped
        if let candidate = candidateOffset {
            // 原时基恢复：优先接受原映射，清掉候选。
            if withinDelivery(originalDelay) {
                candidateOffset = nil
                candidateStreak = 0
                candidatePending = 0
                lastSampleTimestamp = sampleTimestamp
                lastDeliveredAt = deliveredAt
                acceptedSamples += 1
                return min(originalMapped, deliveredAt)
            }
            // 候选偏移继续收集；连续采集间隔与送达间隔一致且不是同刻突发才算对齐。
            candidatePending += 1
            let candidateMapped = sampleTimestamp + candidate
            let candidateDelay = deliveredAt - candidateMapped
            if deltaSample >= Self.candidateMinInterval && deltaDelivered >= Self.candidateMinInterval
                && abs(deltaSample - deltaDelivered) <= Self.candidateTolerance && withinDelivery(candidateDelay) {
                candidateStreak += 1
            } else {
                candidateStreak = 0
            }
            lastSampleTimestamp = sampleTimestamp
            lastDeliveredAt = deliveredAt
            if candidateStreak >= Self.candidateConfirmCount {
                offset = candidate
                candidateOffset = nil
                candidateStreak = 0
                candidatePending = 0
                epoch += 1
                acceptedSamples += 1
                return min(candidateMapped, deliveredAt)
            }
            if candidatePending > Self.maxPendingSamples {
                // 等待有界：放弃候选，回到未建立映射状态，下一样本重新预热。
                offset = nil
                candidateOffset = nil
                candidateStreak = 0
                candidatePending = 0
                lastSampleTimestamp = nil
                lastDeliveredAt = nil
                epoch += 1
            }
            droppedStaleSamples += 1
            return nil
        }
        if withinDelivery(originalDelay) {
            lastSampleTimestamp = sampleTimestamp
            lastDeliveredAt = deliveredAt
            acceptedSamples += 1
            return min(originalMapped, deliveredAt)
        }
        // 原时基不匹配：只把新偏移当候选，保留原映射；样本先丢弃，等待原时基恢复或候选确认。
        candidateOffset = deliveredAt - sampleTimestamp
        candidateStreak = 0
        candidatePending = 1
        lastSampleTimestamp = sampleTimestamp
        lastDeliveredAt = deliveredAt
        droppedStaleSamples += 1
        return nil
    }
}

/// E78/E83：影子写入统一节流门；活动统计与停车周期摘要的 UserDefaults 写入调用分开计数。
struct ShadowPersistGate {
    static let minInterval: TimeInterval = 30.0
    private var lastStatsSaveAt: TimeInterval?
    private var lastCycleSaveAt: TimeInterval?
    private(set) var statsSaveCalls = 0
    private(set) var cycleSaveCalls = 0

    mutating func reset() {
        lastStatsSaveAt = nil
        lastCycleSaveAt = nil
        statsSaveCalls = 0
        cycleSaveCalls = 0
    }

    private static func allowed(last: TimeInterval?, now: TimeInterval, force: Bool) -> Bool {
        guard now.isFinite else { return false }
        if force { return true }
        guard let last else { return true }
        if now < last { return false }
        return now - last >= minInterval
    }

    mutating func shouldSaveStats(at now: TimeInterval, force: Bool = false) -> Bool {
        guard Self.allowed(last: lastStatsSaveAt, now: now, force: force) else { return false }
        lastStatsSaveAt = now
        statsSaveCalls += 1
        return true
    }

    mutating func shouldSaveCycle(at now: TimeInterval, force: Bool = false) -> Bool {
        guard Self.allowed(last: lastCycleSaveAt, now: now, force: force) else { return false }
        lastCycleSaveAt = now
        cycleSaveCalls += 1
        return true
    }
}

/// E80：单个停车周期的简短影子摘要（相对偏移 + 固定枚举，不含绝对时间）。
struct ShadowCycleSummary: Codable, Equatable {
    var windowsOpened: Int = 0
    var cappedWindowsOpened: Int = 0
    var cappedLimited: Int = 0
    var plannedSeconds: TimeInterval = 0
    var observedSeconds: TimeInterval = 0
    var cappedObservedSeconds: TimeInterval = 0
    var lastTrigger: String = "none"
    var lastMotionState: String = "unknown"
    var lastTrend: String = "insufficient"
    var lastWindowOffset: TimeInterval?
    var coverageBeforeUnlock: String = "unknown"
    /// E82：限额 16 秒/60 秒影子在到门前的覆盖快照（与不限额分开）。
    var cappedCoverageBeforeUnlock: String = "unknown"

    enum CodingKeys: String, CodingKey {
        case windowsOpened, cappedWindowsOpened, cappedLimited
        case plannedSeconds, observedSeconds, cappedObservedSeconds
        case lastTrigger, lastMotionState, lastTrend, lastWindowOffset
        case coverageBeforeUnlock, cappedCoverageBeforeUnlock
    }

    init() {}

    /// E84 兼容：旧版本 shadowSummary 缺新增字段时按 unknown/0 解码，不能推定为已覆盖。
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        windowsOpened = try c.decodeIfPresent(Int.self, forKey: .windowsOpened) ?? 0
        cappedWindowsOpened = try c.decodeIfPresent(Int.self, forKey: .cappedWindowsOpened) ?? 0
        cappedLimited = try c.decodeIfPresent(Int.self, forKey: .cappedLimited) ?? 0
        plannedSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .plannedSeconds) ?? 0
        observedSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .observedSeconds) ?? 0
        cappedObservedSeconds = try c.decodeIfPresent(TimeInterval.self, forKey: .cappedObservedSeconds) ?? 0
        lastTrigger = try c.decodeIfPresent(String.self, forKey: .lastTrigger) ?? "none"
        lastMotionState = try c.decodeIfPresent(String.self, forKey: .lastMotionState) ?? "unknown"
        lastTrend = try c.decodeIfPresent(String.self, forKey: .lastTrend) ?? "insufficient"
        lastWindowOffset = try c.decodeIfPresent(TimeInterval.self, forKey: .lastWindowOffset)
        coverageBeforeUnlock = try c.decodeIfPresent(String.self, forKey: .coverageBeforeUnlock) ?? "unknown"
        cappedCoverageBeforeUnlock = try c.decodeIfPresent(String.self, forKey: .cappedCoverageBeforeUnlock) ?? "unknown"
    }

    func text() -> String {
        let offset = lastWindowOffset.map { "+\(Int($0.rounded()))秒" } ?? "无"
        return "影子：不限额开窗\(windowsOpened) 限额开窗\(cappedWindowsOpened) 额度用尽\(cappedLimited) · 计划\(Int(plannedSeconds.rounded()))秒 实际观察\(Int(observedSeconds.rounded()))秒（限额实际\(Int(cappedObservedSeconds.rounded()))秒） · 最近触发\(lastTrigger) 运动\(lastMotionState) 趋势\(lastTrend) 最近开窗\(offset) · 到门前覆盖\(coverageBeforeUnlock)/限额\(cappedCoverageBeforeUnlock)"
    }
}

/// E71/E72/E78/E79/E80 只读适配层：把连接 RSSI、扫描 RSSI、运动分桶、锁态交互接成影子输入；只记录，不驱动采样/重连/车控。
struct PassiveShadowAdapter {
    private(set) var motion = MotionBehaviorTracker()
    private(set) var connectionTrend = SignalTrendTracker()
    private(set) var scanTrend = SignalTrendTracker()
    private(set) var poll = OptionalPollShadow()
    private(set) var session = 0
    private(set) var currentCycle = ShadowCycleSummary()
    private var lastMotionState: MotionBehaviorSummary.State = .unknown
    private var lastScanAccepted = 0
    private var cycleStartAt: TimeInterval?
    private var cycleBaseline = OptionalPollSummary()

    mutating func startSession(_ newSession: Int, at mono: TimeInterval? = nil) {
        if let mono { poll.stopObservation(at: mono) }
        session = newSession
        connectionTrend.beginSession(newSession)
        scanTrend.beginSession(newSession)
        lastScanAccepted = 0
    }

    @discardableResult
    mutating func beginMotionSession() -> Int {
        lastMotionState = .unknown
        return motion.startSession()
    }

    mutating func endMotionSession() {
        motion.stopSession()
        lastMotionState = .unknown
    }

    mutating func beginCycle(at mono: TimeInterval) {
        cycleStartAt = mono
        cycleBaseline = poll.summary
        currentCycle = ShadowCycleSummary()
    }

    private func chosenTrend(at mono: TimeInterval, linkUp: Bool) -> SignalTrendSummary {
        // 连接与扫描不同源；断开后只看扫描趋势，不沿用旧连接趋势。
        linkUp ? connectionTrend.summary(at: mono) : scanTrend.summary(at: mono)
    }

    private mutating func refreshCycle(trigger: String?) {
        guard cycleStartAt != nil else { return }
        currentCycle.windowsOpened = poll.summary.windowsOpened - cycleBaseline.windowsOpened
        currentCycle.cappedWindowsOpened = poll.summary.cappedWindowsOpened - cycleBaseline.cappedWindowsOpened
        currentCycle.cappedLimited = poll.summary.cappedLimited - cycleBaseline.cappedLimited
        currentCycle.plannedSeconds = poll.summary.plannedSeconds - cycleBaseline.plannedSeconds
        currentCycle.observedSeconds = max(0, poll.summary.observedSeconds - cycleBaseline.observedSeconds)
        currentCycle.cappedObservedSeconds = max(0, poll.summary.cappedObservedSeconds - cycleBaseline.cappedObservedSeconds)
        if let trigger { currentCycle.lastTrigger = trigger }
    }

    @discardableResult
    mutating func evaluate(at mono: TimeInterval, linkUp: Bool, interaction: Bool = false, trigger: String? = nil) -> OptionalPollSummary {
        let motionSummary = motion.summary(at: mono)
        let motionMoving: Bool?
        switch motionSummary.state {
        case .moving: motionMoving = true
        case .steady: motionMoving = false
        case .unknown: motionMoving = nil
        }
        let trendSummary = chosenTrend(at: mono, linkUp: linkUp)
        let trend = trendSummary.trend == .insufficient ? nil : trendSummary.trend.rawValue
        let before = poll.summary
        let after = poll.event(at: mono, session: session, trend: trend, motionMoving: motionMoving,
                               motionAge: motionSummary.lastSampleAge, drive: nil, interaction: interaction)
        let opened = after.windowsOpened > before.windowsOpened
        let cappedOpened = after.cappedWindowsOpened > before.cappedWindowsOpened
        let limited = after.cappedLimited > before.cappedLimited
        currentCycle.lastMotionState = motionSummary.state.rawValue
        currentCycle.lastTrend = trendSummary.trend.rawValue
        if opened || cappedOpened || limited || interaction {
            let source = interaction ? "interaction" : (trigger ?? "trendChange")
            if opened, let start = cycleStartAt { currentCycle.lastWindowOffset = mono - start }
            refreshCycle(trigger: source)
        } else if cycleStartAt != nil {
            refreshCycle(trigger: nil)
        }
        return after
    }

    @discardableResult
    mutating func recordConnectionRSSI(_ rssi: Int, at mono: TimeInterval) -> OptionalPollSummary {
        _ = connectionTrend.record(rssi: rssi, at: mono, session: session)
        return evaluate(at: mono, linkUp: true)
    }

    /// E79：扫描 RSSI 只在出现新的有效秒桶时评估一次；同秒突发不重复，且断开时不看旧连接趋势。
    @discardableResult
    mutating func recordScanRSSI(_ rssi: Int, at mono: TimeInterval) -> OptionalPollSummary? {
        let summary = scanTrend.record(rssi: rssi, at: mono, session: session)
        guard summary.acceptedBuckets != lastScanAccepted else { return nil }
        lastScanAccepted = summary.acceptedBuckets
        return evaluate(at: mono, linkUp: false)
    }

    @discardableResult
    mutating func recordMotion(moving: Bool, at mono: TimeInterval, motionSession: Int, linkUp: Bool) -> MotionBehaviorSummary {
        let summary = motion.record(moving: moving, at: mono, session: motionSession)
        if summary.state != lastMotionState {
            lastMotionState = summary.state
            _ = evaluate(at: mono, linkUp: linkUp, trigger: "motionState")
        }
        return summary
    }

    @discardableResult
    mutating func noteInteraction(at mono: TimeInterval, linkUp: Bool) -> OptionalPollSummary {
        evaluate(at: mono, linkUp: linkUp, interaction: true)
    }

    /// 到门前/解锁时刻记录当时是否仍在可选观察窗内；返回本周期简短摘要。
    @discardableResult
    mutating func noteUnlock(at mono: TimeInterval, linkUp: Bool) -> ShadowCycleSummary {
        let motionSummary = motion.summary(at: mono)
        let trendSummary = chosenTrend(at: mono, linkUp: linkUp)
        currentCycle.lastMotionState = motionSummary.state.rawValue
        currentCycle.lastTrend = trendSummary.trend.rawValue
        // E82：不限额与 16 秒/60 秒限额分别快照，避免限额已漏掉观察却看成“覆盖”。
        currentCycle.coverageBeforeUnlock = poll.isObserving(at: mono) ? "covered" : "notCovered"
        currentCycle.cappedCoverageBeforeUnlock = poll.isCappedObserving(at: mono) ? "covered" : "notCovered"
        refreshCycle(trigger: nil)
        return currentCycle
    }

    mutating func stopObservation(at mono: TimeInterval) {
        poll.stopObservation(at: mono)
        if cycleStartAt != nil { refreshCycle(trigger: nil) }
    }
}

/// E82/E83：锁态真实变化的纯边界流程——归档前结算旧周期影子摘要，建新周期后更新摘要；
/// 调用方只在返回 true 时统一落盘一次最终快照。
struct ParkingShadowBoundary {
    @discardableResult
    static func applyLockState(_ state: ParkingLockState, source: String, linkUp: Bool,
                               mono: TimeInterval, wall: TimeInterval,
                               tracker: inout ParkingCycleTracker,
                               adapter: inout PassiveShadowAdapter,
                               lastStored: inout ShadowCycleSummary?) -> Bool {
        guard state != .unknown else { return false }
        let willChange: Bool
        if let current = tracker.current {
            willChange = state != current.lockState
        } else {
            willChange = state == .locked
        }
        guard willChange else { return false }
        if state == .locked {
            // 归档前按同一时间结算跨周期观察窗并把旧摘要固化到内存（不落盘）。
            adapter.stopObservation(at: mono)
            applyDigest(adapter.currentCycle, tracker: &tracker, lastStored: &lastStored, at: wall)
        }
        guard tracker.noteLockState(state, source: source, at: wall) else { return false }
        if state == .unlocked {
            // 先快照到门前不限额/限额覆盖，再作为新交互事件评估。
            _ = adapter.noteUnlock(at: mono, linkUp: linkUp)
            _ = adapter.noteInteraction(at: mono, linkUp: linkUp)
        } else {
            adapter.beginCycle(at: mono)
            lastStored = nil
            _ = adapter.noteInteraction(at: mono, linkUp: linkUp)
        }
        applyDigest(adapter.currentCycle, tracker: &tracker, lastStored: &lastStored, at: wall)
        return true
    }

    private static func applyDigest(_ digest: ShadowCycleSummary, tracker: inout ParkingCycleTracker,
                                    lastStored: inout ShadowCycleSummary?, at wall: TimeInterval) {
        guard digest != lastStored else { return }
        if tracker.noteShadowSummary(digest, at: wall) {
            lastStored = digest
        }
    }
}

/// E73：耗电/活动只读计数（累计值持久化；仅记录，不参与调度）。
struct PassiveShadowStats: Codable, Equatable {
    static let maxObservationGap: TimeInterval = 5.0
    var scanSeconds: TimeInterval = 0
    var rssiReadRequests: Int = 0
    var motionSamples: Int = 0
    var loop04Ticks: Int = 0
    var appStatus05Ticks: Int = 0
    /// 运动采样开启，但当前既没有可上报 03/01 的认证连接，也不在影子观察窗口内。
    var noConsumerSeconds: TimeInterval = 0
    /// 活跃窗口到期时进入“先补一次受控重建再静默”分支的次数（只统计，不触发）。
    var quietRebuildBranchCount: Int = 0
    private var lastAccrualAt: TimeInterval?

    mutating func resetAccrualBaseline() {
        lastAccrualAt = nil
    }

    mutating func accrue(at now: TimeInterval, scanning: Bool, motionActive: Bool,
                         motionConsumerActive: Bool, pollObserveActive: Bool) {
        guard now.isFinite else { return }
        guard let last = lastAccrualAt else { lastAccrualAt = now; return }
        guard now >= last else { return }
        let dt = now - last
        lastAccrualAt = now
        guard dt <= Self.maxObservationGap else { return }
        if scanning { scanSeconds += dt }
        if motionActive && !motionConsumerActive && !pollObserveActive { noConsumerSeconds += dt }
    }

    mutating func recordRSSIReadRequest() { rssiReadRequests += 1 }
    mutating func recordMotionSample() { motionSamples += 1 }
    mutating func recordLoop04Tick() { loop04Ticks += 1 }
    mutating func recordAppStatus05Tick() { appStatus05Ticks += 1 }
    mutating func recordQuietRebuildBranch() { quietRebuildBranchCount += 1 }

    /// 只导出计数与相对时长，不含绝对时间或标识。
    func reportText(poll: OptionalPollSummary) -> String {
        var lines: [String] = ["只读影子统计（E71–E73，仅记录；不驱动门锁、重连或扫描）"]
        lines.append("扫描观测\(Int(scanSeconds.rounded()))秒 · 实际RSSI读请求\(rssiReadRequests)次 · 运动样本\(motionSamples)个 · 0.4秒任务\(loop04Ticks)次 · 0.5秒任务\(appStatus05Ticks)次 · 运动采样无消费者\(Int(noConsumerSeconds.rounded()))秒 · 活跃窗口到期补重建分支\(quietRebuildBranchCount)次")
        lines.append("可选观察影子（不限额）：决策\(poll.observeDecisions) 开窗\(poll.windowsOpened) 计划\(Int(poll.plannedSeconds.rounded()))秒 实际\(Int(poll.observedSeconds.rounded()))秒 · 限额16秒/60秒：决策\(poll.cappedObserveDecisions) 开窗\(poll.cappedWindowsOpened) 计划\(Int(poll.cappedPlannedSeconds.rounded()))秒 实际\(Int(poll.cappedObservedSeconds.rounded()))秒 额度用尽\(poll.cappedLimited)次")
        lines.append("影子判定：quiet\(poll.quietEvents) drive\(poll.driveEvents) unknown\(poll.unknownEvents) ignore\(poll.ignoredEvents)")
        return lines.joined(separator: "\n")
    }
}

/// 0.100：锁车离开后的活跃窗口到期分流（纯逻辑，离线可测）。
/// 前台到期只顺延活跃窗口，绝不进入静默；后台到期时若是锁车前的旧连接，先补一次受控重建再进入静默。
enum PostLeaveQuietPolicy {
    enum Decision: Equatable {
        case notDue
        case extendActiveWindow
        case rebuildBeforeQuiet
        case enterQuiet
    }

    static func decision(activeUntil: TimeInterval?, now: TimeInterval, isBackground: Bool,
                         carInUseGuard: Bool, autoRearmDisconnecting: Bool, connecting: Bool,
                         linkUp: Bool, freshConnectionAfterLock: Bool,
                         canRebuildBeforeQuiet: Bool) -> Decision {
        guard let until = activeUntil, now >= until, !carInUseGuard,
              !autoRearmDisconnecting, !connecting else { return .notDue }
        // App 在前台：到期只顺延活跃窗口，不进入静默，也不打断 rearm/1 秒加速判定。
        guard isBackground else { return .extendActiveWindow }
        if linkUp, !freshConnectionAfterLock, canRebuildBeforeQuiet {
            return .rebuildBeforeQuiet
        }
        return .enterQuiet
    }

    /// 回前台时若处于后台静默，需要退出静默并恢复靠近检测。
    static func shouldExitQuietOnForeground(quiet: Bool) -> Bool { quiet }
}
