import Foundation

struct FieldRunInfo: Codable, Equatable {
    var appVersion: String
    var build: String
    var shortCommit: String
    var platform: String
    var formatVersion: Int

    init(appVersion: String, build: String, shortCommit: String, platform: String,
         formatVersion: Int = FieldPrivacy.formatVersion) {
        self.appVersion = appVersion
        self.build = build
        self.shortCommit = shortCommit
        self.platform = platform
        self.formatVersion = formatVersion
    }

    var label: String { "\(appVersion) (\(build)) · \(shortCommit)" }
}

struct FieldErrorRecord: Codable, Equatable {
    var domain: String
    var code: Int?
    var hasSystemError: Bool
    var phase: String
    var atMs: Int64
    var seq: Int
    var isTimeout: Bool
    var isLate: Bool
    var afterStop: Bool
    var attribution: String
    var source: String?
    var waiting: String?
}

struct FieldKeyEvent: Codable, Equatable {
    var seq: Int
    var atMs: Int64
    var name: String
    var phase: String
    var detail: String
}

struct FieldRoundReport: Codable, Equatable {
    var formatVersion: Int
    var appVersion: String
    var build: String
    var shortCommit: String
    var platform: String
    var roundId: String
    var roundIndex: Int
    var startedAtWall: String
    var startedAtMs: Int64
    var lastEventAtMs: Int64
    var status: String
    var phase: String
    var lastReliablePhase: String
    var firstCause: FieldErrorRecord?
    var laterErrors: [FieldErrorRecord]
    var events: [FieldKeyEvent]
    var droppedEvents: Int
    var totalEvents: Int
    var lastSeq: Int
    var saveSeq: Int
    var saveSeqPersisted: Int
    var ended: Bool
    var interrupted: Bool
    var userStopRequested: Bool
    var stopReason: String?
    var disconnectAfterStop: Bool
    var targetSeen: Bool
    var targetFresh: Bool
    var lastSeenMs: Int64?
    var conflict: Bool
    var linkState: String
    var logicalAttempts: Int
    var connectRequests: Int
    var duplicateTaps: Int
    var localResponseSent: Bool
    var vehicleConfirmed: Bool
    var authFailed: Bool
    var bluetoothStates: [String]
    var appState: String
    var recheckGapMs: Int64?
    var network: String
    var keyMaterialReady: Bool
    var officialStatus: String?
    var officialKeyState: String?
    var officialKeySource: String?
    var pairingPrompt: String?
    var pairingAccepted: Bool
    var permissionsRequested: Int
    var saveFailed: Bool
    var saveNotice: String?
    var recoveryNotice: String?
    var uiFlags: [String]
    var ignoredForeignEvents: Int
    var lastMilestone: String?
    var waitingStep: String?
    var pairingObservation: String?
    var keyReadyAtConnect: Bool?
    var pairingSource: String?
    var pairingCodeLocation: String?
    var pairingInputSide: String?
    var pairingOutcome: String?
    var notifyDiag: [NotifySourceDiag]?
    /// 0.69：车端 03/02 认证结果通知（仅固定文案；不等于车辆确认或车控授权）。
    var carAuthNotify: String?
}

/// E16：通知回调的脱敏聚合诊断（只记固定来源、订阅状态、时间、长度类别、计数、解析结果与错误域码；不含内容/帧头/设备标识/随机数/PIN）。
enum NotifyParseOutcome: String, Codable {
    case complete, buffered, failed
}

enum NotifyDiagEvent {
    case subscribeRequested(source: String)
    case subscribeOK(source: String)
    case subscribeFailed(source: String, domain: String?, code: Int?)
    case received(source: String, length: Int, parse: NotifyParseOutcome)
    case receiveFailed(source: String, domain: String?, code: Int?)
}

struct NotifySourceDiag: Codable, Equatable {
    var source: String
    /// E16C：是否观察到订阅请求（可选，旧报告缺字段按未观察到请求处理）。
    var subscribeRequested: Bool?
    var subscribeAttempted: Bool = false
    var subscribed: Bool = false
    var subscribeError: String?
    var count: Int = 0
    var oneByte: Int = 0
    var otherLen: Int = 0
    var parsedFrames: Int = 0
    var bufferedFragments: Int = 0
    var unparsedCallbacks: Int = 0
    var errorCount: Int = 0
    var lastError: String?
    var firstMs: Int64?
    var lastMs: Int64?

    init(source: String) { self.source = source }
}

struct FieldSnapshot: Equatable {
    var roundIndex: Int
    var roundId: String
    var status: String
    var phase: String
    var lastReliablePhase: String
    var targetFresh: Bool
    var targetSeen: Bool
    var conflict: Bool
    var linkUp: Bool
    var connecting: Bool
    var localResponseSent: Bool
    var authFailed: Bool
    var vehicleConfirmed: Bool
    var canConnect: Bool
    var canCancelConnect: Bool
    var canSendRKE: Bool
    var saveFailed: Bool
    var saveNotice: String?
    var lastPersistedSeq: Int
    var recoveryNotice: String?
    var officialKeyState: String
    var pairingObservation: String?
    var pairingDetailSummary: String
    var carAuthNotify: String?
    var ended: Bool
    var hasReport: Bool

    static let empty = FieldSnapshot(
        roundIndex: 0, roundId: "", status: "未开始", phase: "空闲", lastReliablePhase: "空闲",
        targetFresh: false, targetSeen: false, conflict: false, linkUp: false, connecting: false,
        localResponseSent: false, authFailed: false, vehicleConfirmed: false, canConnect: false,
        canCancelConnect: false, canSendRKE: false, saveFailed: false, saveNotice: nil,
        lastPersistedSeq: 0, recoveryNotice: nil, officialKeyState: "未知（未核对）", pairingObservation: nil,
        pairingDetailSummary: "", carAuthNotify: nil, ended: false, hasReport: false)
}

/// 现场单次实测的状态机与脱敏摘要。纯 Foundation，App 与离线用例共用同一份逻辑。
final class FieldSession {
    let info: FieldRunInfo
    let store: FieldReportStore
    var nowMs: () -> Int64
    var wallNow: () -> Date
    var onChange: ((FieldSnapshot) -> Void)?

    private(set) var report: FieldRoundReport?
    private(set) var snapshot: FieldSnapshot = .empty
    private(set) var observationToken = 0
    /// E07：本次账号+车辆观察中用户目视的官方副卡状态（暂存）；开始新目标轮时带入，切账号/换车清零。
    private var stagedOfficialToken: String?
    private(set) var ignoredForeignEventCount = 0
    private(set) var shareCancelledCount = 0
    /// 本轮从未发送车辆动作；保留计数替身给离线测试断言为 0。
    private(set) var vehicleActionsSent = 0

    private var roundStartMs: Int64 = 0
    private var maxElapsed: Int64 = 0
    private var backgroundAtClock: Int64?
    private var pendingUIFlags: [String] = []

    static let terminalStatuses: Set<String> = [
        "用户已停止", "未看到目标", "失败", "未确认", "超时", "断开", "权限不足",
        "目标不明确", "已退出", "本轮中断", "恢复受限", "已取消"
    ]

    init(info: FieldRunInfo, store: FieldReportStore,
         nowMs: (() -> Int64)? = nil,
         wallNow: (() -> Date)? = nil) {
        self.info = info
        self.store = store
        self.nowMs = nowMs ?? { Int64(ProcessInfo.processInfo.systemUptime * 1000) }
        self.wallNow = wallNow ?? { Date() }
    }

    // MARK: - 启动恢复

    @discardableResult
    func recoverOnLaunch() -> FieldLoadResult {
        let result = store.loadLatest()
        switch result {
        case .empty:
            report = nil
            publish()
        case .loaded(var r):
            r.keyMaterialReady = false
            r.targetFresh = false
            if !r.ended {
                r.interrupted = true
                r.ended = true
                r.status = "本轮中断"
                r.phase = "中断"
                r.linkState = "未连接"
                r.localResponseSent = false
                r.vehicleConfirmed = false
                r.recoveryNotice = "上次运行中断；仅恢复脱敏摘要，不恢复钥匙或连接"
                report = r
                recordEvent("recoveredInterrupted", detail: "fromDisk") { rr, _, _ in
                    rr.interrupted = true
                    rr.linkState = "未连接"
                    rr.localResponseSent = false
                    rr.ended = true
                }
            } else {
                if r.linkState == "已就绪" || r.linkState == "本地已发送" || r.linkState == "连接中" {
                    r.linkState = "未连接"
                }
                // E15A：已结束报告保留本地响应已发等历史事实（重启后导出与查看最近保存一致）；
                // 实时就绪/连接/操作权限由 publish 对终态清零（snapshot.localResponseSent/linkUp/canSendRKE 均不沿用）。
                r.vehicleConfirmed = false
                r.recoveryNotice = r.recoveryNotice ?? "已从本机恢复上次摘要"
                report = r
                publish()
            }
        case .restricted(let previous):
            if var r = previous {
                r.keyMaterialReady = false
                r.targetFresh = false
                r.localResponseSent = false
                r.linkState = "未连接"
                r.recoveryNotice = "最近记录不可读，已读取上一份"
                r.status = "恢复受限"
                r.phase = "恢复受限"
                r.ended = true
                report = r
            } else {
                var r = blankReport(index: 0, id: "none")
                r.keyMaterialReady = false
                r.status = "恢复受限"
                r.phase = "恢复受限"
                r.recoveryNotice = "最近记录不可读，且无更早的有效报告"
                r.ended = true
                report = r
            }
            publish()
        }
        return result
    }

    // MARK: - 轮次与目标观察

    func startRound(keyMaterialReady: Bool = false) {
        if let old = report, old.roundIndex > 0, !isTerminal(old) {
            var archived = old
            archived.ended = true
            archived.status = "已取消"
            archived.phase = "已取消"
            archived.targetFresh = false
            archived.localResponseSent = false
            archived.linkState = "未连接"
            archived.saveSeq += 1
            archived.saveSeqPersisted = archived.saveSeq
            archived.saveFailed = false
            archived.saveNotice = nil
            _ = store.save(archived)
        }
        let index = store.maxRoundIndex() + 1
        let id = FieldSession.makeRoundId()
        roundStartMs = nowMs()
        maxElapsed = 0
        observationToken = 0
        backgroundAtClock = nil
        let label = index > 1 ? "新轮搜索中" : "搜索中"
        let wall = ISO8601DateFormatter().string(from: wallNow())
        var r = blankReport(index: index, id: id)
        r.startedAtWall = wall
        r.status = label
        r.phase = "搜索中"
        r.lastReliablePhase = "搜索中"
        r.keyMaterialReady = keyMaterialReady
        r.uiFlags = pendingUIFlags
        if let token = stagedOfficialToken,
           let entry = FieldSession.officialKeyStates.first(where: { $0.token == token }) {
            r.officialKeyState = entry.label
            r.officialKeySource = token == "notTested" ? nil : "用户目视官方App页面"
        } else {
            r.officialKeyState = "未知（未核对）"
            r.officialKeySource = nil
        }
        report = r
        recordEvent("startRound", detail: "round#\(index)") { _, _, _ in }
        if let token = stagedOfficialToken {
            recordEvent("officialKeyStateCarried", detail: "state=\(token)") { _, _, _ in }
        }
        _ = observationToken
    }

    func markTargetSeen() {
        guard let r = report, !isTerminal(r) else { return }
        observationToken += 1
        let token = observationToken
        recordEvent("targetSeen", detail: "obs=\(token)") { rr, _, t in
            rr.targetSeen = true
            rr.targetFresh = true
            rr.lastSeenMs = t
            rr.conflict = false
            if ["搜索中", "信号已过期", "等待新事件", "后台恢复待复核", "已取消"].contains(rr.phase) {
                rr.status = "本轮已看到"
                rr.phase = "已看到目标"
                if ["搜索中", "已看到目标", "后台恢复待复核"].contains(rr.lastReliablePhase) {
                    rr.lastReliablePhase = "已看到目标"
                }
            }
        }
    }

    /// 高频广播只刷新“最后见目标”时间，不逐条落盘。
    func noteTargetRefresh() {
        guard var r = report, !isTerminal(r) else { return }
        r.lastSeenMs = elapsed()
        report = r
    }

    /// 过期计时器携带创建时的观察代号；旧代号不能撤销较新的观察。
    func markTargetStale(generation: Int? = nil) {
        if let generation, generation != observationToken { return }
        guard let r = report, !isTerminal(r), r.targetFresh else { return }
        recordEvent("targetStale", detail: "obs=\(observationToken)") { rr, _, _ in
            rr.targetFresh = false
            rr.phase = "信号已过期"
            if rr.linkState == "未连接" {
                rr.status = "信号已过期"
                rr.localResponseSent = false
            }
        }
    }

    func markTargetAmbiguous() {
        guard let r = report, !isTerminal(r) else { return }
        recordEvent("targetAmbiguous", detail: "conflict", ended: true) { rr, seq, t in
            rr.conflict = true
            rr.targetFresh = false
            rr.status = "目标不明确"
            rr.phase = "目标不明确"
            rr.linkState = "未连接"
            rr.localResponseSent = false
            rr.authFailed = false
            rr.ended = true
            let err = FieldErrorRecord(domain: "无", code: nil, hasSystemError: false,
                                       phase: "目标不明确", atMs: t, seq: seq, isTimeout: false,
                                       isLate: false, afterStop: rr.userStopRequested, attribution: "未知",
                                       source: "目标歧义", waiting: nil)
            if rr.firstCause == nil { rr.firstCause = err }
        }
    }

    // MARK: - 链路事件

    @discardableResult
    func requestConnect(keyReady: Bool = true) -> Bool {
        beginConnectAttempt(keyReady: keyReady, requireFreshTarget: true)
    }

    /// 0.88：常驻无感按已记住的车辆外设 UUID 发起挂起连接时，允许广播不新鲜（锁屏后广播扫描停止）。
    /// 仍校验轮次、钥匙、冲突与逻辑尝试；只有实际受理才消耗本次逻辑尝试/连接请求计数。
    @discardableResult
    func requestPassiveConnect(keyReady: Bool = true) -> Bool {
        beginConnectAttempt(keyReady: keyReady, requireFreshTarget: false)
    }

    @discardableResult
    private func beginConnectAttempt(keyReady: Bool, requireFreshTarget: Bool) -> Bool {
        guard let r = report, !isTerminal(r) else { return false }
        if r.linkState == "连接中" || r.linkState == "已就绪" || r.linkState == "本地已发送" {
            recordEvent("connectTapIgnored", detail: "inProgress", persist: false) { rr, _, _ in
                rr.duplicateTaps += 1
            }
            return false
        }
        if r.logicalAttempts >= 1 {
            recordEvent("connectTapIgnored", detail: "attemptClosed", persist: false) { rr, _, _ in
                rr.duplicateTaps += 1
            }
            return false
        }
        // E13：本机钥匙未就绪时先拒绝发起，不消耗逻辑尝试/连接请求次数（优先于目标新鲜度判断）。
        guard keyReady else {
            recordEvent("connectRejected", detail: "keyNotReady", persist: true) { rr, _, _ in
                rr.keyReadyAtConnect = false
            }
            return false
        }
        guard !r.conflict, r.targetFresh || !requireFreshTarget else {
            recordEvent("connectRejected", detail: r.conflict ? "conflict" : "noFreshTarget", persist: false) { rr, _, _ in
                rr.logicalAttempts += 1
            }
            return false
        }
        recordEvent("connecting", detail: "request=1") { rr, _, _ in
            rr.logicalAttempts += 1
            rr.connectRequests += 1
            rr.keyReadyAtConnect = keyReady
            rr.keyMaterialReady = keyReady
            rr.linkState = "连接中"
            rr.status = "连接中"
            rr.phase = "连接中"
            rr.lastReliablePhase = "连接中"
            rr.recheckGapMs = nil
        }
        return true
    }

    /// E13：钥匙材料在当前内存就绪状态变化（准备完成/撤销/切换车辆）时同步写入活动轮。
    func noteKeyMaterialReady(_ ready: Bool) {
        guard let r = report, !isTerminal(r), r.roundIndex > 0, r.phase != "恢复受限",
              r.keyMaterialReady != ready else { return }
        recordEvent("keyMaterialChanged", detail: "ready=\(ready)") { rr, _, _ in
            rr.keyMaterialReady = ready
        }
    }

    func userCancelledConnection() {
        guard let r = report, !isTerminal(r) else { return }
        recordEvent("connectCancelled", detail: "localIntent") { rr, _, _ in
            rr.linkState = "未连接"
            rr.localResponseSent = false
            rr.authFailed = false
            rr.logicalAttempts = 0
            rr.duplicateTaps = 0
            rr.phase = rr.targetFresh ? "已看到目标" : "搜索中"
            rr.status = rr.targetFresh ? "本轮已看到" : (rr.roundIndex > 1 ? "新轮搜索中" : "搜索中")
        }
    }

    func linkReady() {
        guard let r = report, !isTerminal(r), r.linkState == "连接中" || r.linkState == "未连接" else { return }
        recordEvent("linkReady", detail: "gatt=ready") { rr, _, _ in
            rr.linkState = "已就绪"
            rr.status = "已连接（未认证）"
            rr.phase = "已连接"
            rr.lastReliablePhase = "已连接"
        }
    }

    func localResponseReturned() {
        guard let r = report, !isTerminal(r), r.linkState == "已就绪" || r.linkState == "连接中" else { return }
        recordEvent("localResponseReturned", detail: "external=unknown") { rr, _, _ in
            rr.linkState = "本地已发送"
            rr.localResponseSent = true
            rr.vehicleConfirmed = false
            rr.authFailed = false
            rr.status = "本地已发送（未确认）"
            rr.phase = "本地已发送"
            rr.lastReliablePhase = "本地已发送"
        }
    }

    /// 系统断开或异步写入/订阅失败；error 为 nil 时错误域记“无”，不伪造 0 或 -1。
    /// E10：source 为失败回调来源，waiting 为失败时正在等待的步骤；phase 仍保留最后可靠阶段。
    /// E15B：普通断开保留已发生的本地响应历史事实（实时权限由 publish 终态清零）；真正异步写入失败仍在 asyncFailure 撤回。
    func disconnect(domain: String?, code: Int?, source: String? = nil, waiting: String? = nil) {
        guard let r = report, r.roundIndex > 0 else { return }
        let dom = FieldPrivacy.domain(domain)
        let hasSystemError = dom != "无"
        let wasTerminal = isTerminal(r)
        recordEvent("disconnect", detail: "domain=\(dom) code=\(FieldPrivacy.codeText(code))", ended: true) { rr, seq, t in
            // E15：终态之后的系统断开为迟到事件（isLate=true）；不改写终态已有的“本地响应已发”事实。
            let err = FieldErrorRecord(domain: dom, code: code, hasSystemError: hasSystemError,
                                       phase: rr.lastReliablePhase, atMs: t, seq: seq, isTimeout: false,
                                       isLate: wasTerminal, afterStop: rr.userStopRequested, attribution: "未知",
                                       source: source ?? "系统断开", waiting: waiting ?? rr.waitingStep)
            if rr.userStopRequested {
                rr.disconnectAfterStop = true
                self.appendLaterError(&rr, err)
                rr.linkState = "未连接"
                // E17：手动停止后断开同样保留已发生的本地响应历史事实（实时权限由终态快照清零）。
                rr.targetFresh = false
                return
            }
            if wasTerminal {
                self.appendLaterError(&rr, err)
                rr.linkState = "未连接"
                return
            }
            if rr.firstCause == nil { rr.firstCause = err } else { self.appendLaterError(&rr, err) }
            rr.linkState = "未连接"
            // E15B：普通断开保留已发生的本地响应历史事实（实时权限由 publish 终态清零）；真正异步写入失败仍在 asyncFailure 撤回。
            rr.authFailed = false
            rr.targetFresh = false
            rr.status = "断开"
            rr.phase = "断开"
            rr.ended = true
        }
    }

    func asyncFailure(domain: String? = "异步", code: Int? = nil, source: String? = nil, waiting: String? = nil) {
        guard let r = report, !isTerminal(r) else { return }
        let dom = FieldPrivacy.domain(domain ?? "异步")
        recordEvent("asyncFailure", detail: "domain=\(dom) code=\(FieldPrivacy.codeText(code))", ended: true) { rr, seq, t in
            let err = FieldErrorRecord(domain: dom, code: code, hasSystemError: true,
                                       phase: rr.lastReliablePhase, atMs: t, seq: seq, isTimeout: false,
                                       isLate: false, afterStop: rr.userStopRequested, attribution: "未知",
                                       source: source ?? "异步失败", waiting: waiting ?? rr.waitingStep)
            if rr.firstCause == nil { rr.firstCause = err } else { self.appendLaterError(&rr, err) }
            rr.authFailed = true
            rr.localResponseSent = false
            rr.linkState = "未连接"
            rr.targetFresh = false
            rr.status = "失败"
            rr.phase = "异步失败"
            rr.ended = true
        }
    }

    func deadline() {
        guard let r = report, !isTerminal(r) else { return }
        switch r.phase {
        case "搜索中":
            recordEvent("deadline", detail: "searchTimeout", ended: true) { rr, seq, t in
                self.recordFirstTimeout(&rr, seq: seq, t: t)
                rr.status = "未看到目标"
                rr.phase = "搜索超时"
                rr.targetFresh = false
                rr.linkState = "未连接"
                rr.ended = true
            }
        case "连接中":
            recordEvent("deadline", detail: "connectTimeout", ended: true) { rr, seq, t in
                self.recordFirstTimeout(&rr, seq: seq, t: t)
                rr.status = "超时"
                rr.phase = "连接超时"
                rr.linkState = "未连接"
                rr.localResponseSent = false
                rr.ended = true
            }
        case "本地已发送", "已连接":
            recordEvent("deadline", detail: "confirmTimeout", ended: true) { rr, seq, t in
                self.recordFirstTimeout(&rr, seq: seq, t: t)
                rr.status = "未确认"
                rr.phase = "等待外部确认超时"
                rr.ended = true
            }
        default:
            recordEvent("deadline", detail: "noop", persist: false) { _, _, _ in }
        }
    }

    func userStop() {
        guard let r = report, r.roundIndex > 0 else { return }
        if isTerminal(r) {
            recordEvent("stop", detail: "afterTerminal", ended: true) { rr, _, _ in
                rr.userStopRequested = true
                if rr.stopReason == nil { rr.stopReason = "用户停止" }
            }
            return
        }
        recordEvent("stop", detail: "user", ended: true) { rr, _, _ in
            rr.userStopRequested = true
            rr.stopReason = "用户停止"
            rr.status = "用户已停止"
            rr.phase = "已停止"
            rr.targetFresh = false
            rr.conflict = false
            rr.linkState = "未连接"
            // E17：区分历史事件与实时状态——停止不改写已发生的本地响应历史事实；实时连接/动作权限由 publish 终态清零。
            rr.authFailed = false
            rr.ended = true
        }
    }

    func cancelRound() {
        guard let r = report, r.roundIndex > 0 else { return }
        if isTerminal(r) {
            recordEvent("cancel", detail: "afterTerminal", persist: false) { _, _, _ in }
            return
        }
        recordEvent("cancel", detail: "userCancelled", ended: true) { rr, _, _ in
            rr.status = "已取消"
            rr.phase = "已取消"
            rr.targetFresh = false
            rr.linkState = "未连接"
            rr.localResponseSent = false
            rr.ended = true
        }
    }

    func permissionLost() {
        guard let r = report, !isTerminal(r) else { return }
        recordEvent("permissionLost", detail: "stoppedNoPrompt", ended: true) { rr, seq, t in
            let err = FieldErrorRecord(domain: "无", code: nil, hasSystemError: false,
                                       phase: rr.lastReliablePhase, atMs: t, seq: seq, isTimeout: false,
                                       isLate: false, afterStop: rr.userStopRequested, attribution: "系统权限撤销",
                                       source: "系统权限撤销", waiting: nil)
            if rr.firstCause == nil { rr.firstCause = err }
            rr.status = "权限不足"
            rr.phase = "权限不足"
            rr.targetFresh = false
            rr.linkState = "未连接"
            rr.localResponseSent = false
            rr.ended = true
        }
    }

    func logout() {
        guard let r = report, r.roundIndex > 0 else { return }
        if isTerminal(r) {
            recordEvent("logout", detail: "afterTerminal", persist: false) { _, _, _ in }
            return
        }
        recordEvent("logout", detail: "sessionCleared", ended: true) { rr, _, _ in
            rr.status = "已退出"
            rr.phase = "已退出"
            rr.keyMaterialReady = false
            rr.targetFresh = false
            rr.linkState = "未连接"
            rr.localResponseSent = false
            rr.authFailed = false
            rr.stopReason = "退出登录"
            rr.ended = true
        }
    }

    // MARK: - 环境与条件

    func bluetooth(available: Bool) {
        guard report != nil else { return }
        if available {
            recordEvent("bluetoothAvailable", detail: "systemState=on") { rr, _, _ in
                if rr.bluetoothStates.last != "可用" { rr.bluetoothStates.append("可用") }
                rr.targetFresh = false
                if !self.isTerminal(rr) {
                    rr.status = "等待新事件"
                    rr.phase = "等待新事件"
                }
            }
        } else {
            recordEvent("bluetoothUnavailable", detail: "systemState=off") { rr, _, _ in
                if rr.bluetoothStates.last != "不可用" { rr.bluetoothStates.append("不可用") }
                rr.targetFresh = false
                rr.localResponseSent = false
                if rr.linkState != "未连接" { rr.linkState = "未连接" }
                if !self.isTerminal(rr) {
                    rr.status = "等待新事件"
                    rr.phase = "等待新事件"
                }
            }
        }
    }

    func appBackground() {
        guard let r = report, !isTerminal(r) else { return }
        backgroundAtClock = nowMs()
        recordEvent("appBackground", detail: "scene=background") { rr, _, _ in
            rr.appState = "后台"
        }
    }

    func appForeground() {
        guard let r = report, !isTerminal(r) else { return }
        let bg = backgroundAtClock
        let clock = nowMs()
        let gap = bg.map { max(0, clock - $0) } ?? 0
        backgroundAtClock = nil
        recordEvent("appForeground", detail: "gapMs=\(gap)") { rr, _, _ in
            rr.appState = "前台"
            if gap > 15000 {
                rr.recheckGapMs = gap
                rr.targetFresh = false
                rr.status = "状态待复核"
                rr.phase = "后台恢复待复核"
            }
        }
    }

    func noteWallClockChange() {
        guard report != nil else { return }
        recordEvent("wallClockAdjusted", detail: "monotonicUnchanged", persist: false) { _, _, _ in }
    }

    func setOffline(_ offline: Bool) {
        guard let r = report, r.roundIndex > 0 else { return }
        if r.phase == "恢复受限" {
            report?.network = offline ? "离线" : "在线"
            publish()
            return
        }
        recordEvent(offline ? "networkOffline" : "networkOnline", detail: offline ? "network=offline" : "network=online") { rr, _, _ in
            rr.network = offline ? "离线" : "在线"
        }
    }

    func setLargeText(_ on: Bool) {
        if on {
            if !pendingUIFlags.contains("largeText") { pendingUIFlags.append("largeText") }
        } else {
            pendingUIFlags.removeAll { $0 == "largeText" }
        }
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("uiLargeText", detail: on ? "on" : "off", persist: false) { rr, _, _ in
            if on {
                if !rr.uiFlags.contains("largeText") { rr.uiFlags.append("largeText") }
            } else {
                rr.uiFlags.removeAll { $0 == "largeText" }
            }
        }
    }

    // MARK: - 备注、噪声与隐私哨兵

    /// BLE 失败回调的统一入口：PresenceModel.handleIccdFailure 与离线入口测试共用此转换。
    /// phase == "超时"（20 秒连接/订阅超时）记为超时首因，不伪装成普通断开或系统错误；
    /// 本地已发送后的写入失败走异步失败；其余系统断开走 disconnect（无错误时域=无、码=空）。
    private static func failureSource(for phase: String) -> String {
        switch phase {
        case "超时": return "超时"
        case "连接": return "连接失败回调"
        case "服务发现", "发现服务": return "服务发现失败"
        case "发现特征", "特征发现": return "特征发现失败"
        case "订阅": return "订阅失败"
        case "写入": return "写入失败"
        case "断开": return "系统断开"
        case "服务已失效": return "服务失效回调"
        case "蓝牙状态": return "蓝牙状态不可用"
        case "设备不可用": return "连接发起失败"
        default: return "未知"
        }
    }

    func iccdFailure(phase: String, domain: String?, code: Int?) {
        guard let r = report else { return }
        let source = FieldSession.failureSource(for: phase)
        if isTerminal(r) {
            // 已终态（超时/失败/停止等）后再来的系统断开只追加为后续事件，不改首因与结果。
            if phase == "断开" || phase == "连接" || phase == "订阅" || phase == "蓝牙状态" || phase == "写入" {
                disconnect(domain: domain, code: code, source: source, waiting: r.waitingStep)
            }
            return
        }
        // 用户取消后 linkState 回到未连接：旧连接的迟到回调不能改状态。
        guard r.linkState == "连接中" || r.linkState == "已就绪" || r.linkState == "本地已发送" else { return }
        if phase == "超时" {
            deadline()
        } else if phase == "写入", r.localResponseSent, r.linkState == "本地已发送" {
            asyncFailure(domain: domain ?? "异步", code: code, source: source, waiting: r.waitingStep)
        } else {
            disconnect(domain: domain, code: code, source: source, waiting: r.waitingStep)
        }
    }

    static let milestoneWhitelist: Set<String> = [
        "连接请求已发出", "系统已连接", "服务发现完成", "特征发现完成", "通知已订阅",
        "通知已订阅（写特征缺失）", "GATT完整就绪", "Step1响应已发送",
        "本地响应已发送（车辆未确认）", "车端认证通知成功"
    ]
    static let waitingWhitelist: Set<String> = [
        "等待连接回调", "等待服务发现", "等待特征发现", "等待通知订阅结果",
        "等待写特征/重新发现服务", "等待认证帧", "等待第二步帧", "等待认证完成", "连接等待复核", "未知"
    ]

    /// E10：记录最后成功里程碑与当前等待步骤（仅固定枚举；终态后迟到进度忽略）。
    func noteProgress(milestone: String? = nil, waiting: String? = nil) {
        guard var r = report, r.roundIndex > 0, r.phase != "恢复受限", !isTerminal(r) else { return }
        if let milestone, FieldSession.milestoneWhitelist.contains(milestone) { r.lastMilestone = milestone }
        if let waiting, FieldSession.waitingWhitelist.contains(waiting) { r.waitingStep = waiting }
        guard r != report else { return }
        report = r
        persist()
    }

    /// 认证/协议里程碑（只接受固定名称与白名单细节，不含报文内容）。
    func noteProtocol(_ name: String, detail: String = "") {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent(name, detail: detail) { _, _, _ in }
    }

    /// 0.69：记录车端 03/02 认证结果通知（固定文案），保留事件；不设车辆确认/不授权车控。
    /// 0.89：认证通知成功后推进进度/清掉“等待认证完成”，避免摘要进度滞后；仍不设车辆确认或车控授权。
    func noteCarAuthNotify(ok: Bool, valueHex: String) {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        let text = ok ? "成功（车端通知 value=00）" : "失败（车端通知 value≠00）"
        let detail = "msg=3/2 value=\(ok ? "ok" : "fail")"
        recordEvent("carAuthNotify", detail: detail) { rr, _, _ in
            rr.carAuthNotify = text
            if ok {
                rr.lastMilestone = "车端认证通知成功"
                rr.waitingStep = nil
            }
        }
        _ = valueHex
    }

    /// E16：当前活动轮编号（供通知回调携带令牌，换轮/迟到事件据此隔离）。
    var currentRoundId: String? {
        guard let r = report, r.roundIndex > 0 else { return nil }
        return r.roundId
    }

    /// E16：通知回调脱敏聚合入口（生产 IccdBleClient 回调与离线测试共用）。
    /// 仅对当前未终态轮次且 roundToken 匹配（nil 视为当前轮）生效；不记录内容/帧头/设备标识/随机数/PIN，不判定配对或激活。
    func noteNotify(_ event: NotifyDiagEvent, roundToken: String? = nil) {
        guard var r = report, r.roundIndex > 0, r.phase != "恢复受限", !isTerminal(r) else { return }
        if let roundToken, roundToken != r.roundId { return }
        let source: String
        switch event {
        case .subscribeRequested(let s), .subscribeOK(let s), .subscribeFailed(let s, _, _), .received(let s, _, _), .receiveFailed(let s, _, _):
            source = s
        }
        guard source == "FFE1" || source == "其他来源" else { return }
        var list = r.notifyDiag ?? [NotifySourceDiag(source: "FFE1"), NotifySourceDiag(source: "其他来源")]
        guard let idx = list.firstIndex(where: { $0.source == source }) else { return }
        var d = list[idx]
        let t = elapsed()
        var persistNeeded = true
        switch event {
        case .subscribeRequested:
            let firstRequest = d.subscribeRequested != true
            d.subscribeRequested = true
            persistNeeded = firstRequest
        case .subscribeOK:
            d.subscribeRequested = true
            d.subscribeAttempted = true
            d.subscribed = true
            d.subscribeError = nil
        case .subscribeFailed(_, let domain, let code):
            d.subscribeRequested = true
            d.subscribeAttempted = true
            d.subscribed = false
            d.subscribeError = FieldSession.notifyErrorLabel(domain, code)
        case .received(_, let length, let parse):
            let isFirst = d.count == 0
            let firstOne = length == 1 && d.oneByte == 0
            let firstOther = length != 1 && d.otherLen == 0
            // 每个首次解析类别额外落盘一次（有界），避免连续缓存/完整后异常退出只留首次缓存。
            let firstParsed = parse == .complete && d.parsedFrames == 0
            let firstBuffered = parse == .buffered && d.bufferedFragments == 0
            let firstFailed = parse == .failed && d.unparsedCallbacks == 0
            d.count = min(9999, d.count + 1)
            if length == 1 { d.oneByte = min(9999, d.oneByte + 1) } else { d.otherLen = min(9999, d.otherLen + 1) }
            switch parse {
            case .complete: d.parsedFrames = min(9999, d.parsedFrames + 1)
            case .buffered: d.bufferedFragments = min(9999, d.bufferedFragments + 1)
            case .failed: d.unparsedCallbacks = min(9999, d.unparsedCallbacks + 1)
            }
            if d.firstMs == nil { d.firstMs = t }
            d.lastMs = t
            // 限量聚合：仅首次收到、首个某长度类别、首次某解析类别时落盘；其余回调只在内存聚合，避免每包写盘。
            persistNeeded = isFirst || firstOne || firstOther || firstParsed || firstBuffered || firstFailed
        case .receiveFailed(_, let domain, let code):
            let label = FieldSession.notifyErrorLabel(domain, code)
            let firstError = d.errorCount == 0
            let changed = d.lastError != label
            d.errorCount = min(9999, d.errorCount + 1)
            d.lastError = label
            persistNeeded = firstError || changed
        }
        list[idx] = d
        r.notifyDiag = list
        report = r
        if persistNeeded { persist() } else { publish() }
    }

    static func notifyErrorLabel(_ domain: String?, _ code: Int?) -> String {
        "\(FieldPrivacy.domain(domain))/\(FieldPrivacy.codeText(code))"
    }

    /// E16：通知临时日志的正式格式化入口（只含固定来源类别、长度类别与解析类别；不输出字节、帧头、flags/seq 或内容）。
    static func notifyLengthLabel(_ length: Int) -> String {
        length == 1 ? "1 字节" : "其他长度"
    }

    static func notifyLogLine(source: String, length: Int, parse: NotifyParseOutcome) -> String {
        let src = (source == "FFE1" || source == "其他来源") ? source : "其他来源"
        let len = notifyLengthLabel(length)
        switch parse {
        case .buffered: return "\(src) 分片已缓存，等待后续分片（\(len)）"
        case .complete: return "\(src) 收到完整帧（\(len)）"
        case .failed: return "\(src) 帧校验失败或格式不符，忽略（\(len)）"
        }
    }

    func noteOfficialUnknown() {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("officialStatusUnknown", detail: "userMarked=unknown") { rr, _, _ in
            rr.officialStatus = "未知"
        }
    }

    static let officialKeyStates: [(token: String, label: String)] = [
        ("unknown", "未知（未核对）"),
        ("notActivated", "未激活（官方显示立即激活）"),
        ("notConnectedUnknown", "未连接（激活未知）"),
        ("activatedNotConnected", "已激活，当前未连接/已关闭"),
        ("connected", "已连接（官方页面显示已连接）"),
        ("replacePrompt", "官方提示替换/解绑/覆盖（已停止，未操作）"),
        ("notTested", "本次未测（可跳过，不影响步骤）")
    ]

    static let pairingObservations: [(token: String, label: String)] = [
        ("noneSeen", "未见弹窗"),
        ("directConfirm", "系统直接确认"),
        ("numberMatched", "核对数字一致"),
        ("codeRequired", "要求输入配对码"),
        ("replacePrompt", "提示替换/解绑"),
        ("unsure", "不确定/其他")
    ]

    private var stagedOfficialLabel: String {
        guard let token = stagedOfficialToken,
              let entry = FieldSession.officialKeyStates.first(where: { $0.token == token }) else {
            return "未知（未核对）"
        }
        return entry.label
    }

    /// E07：只记录用户目视官方 App（副卡）页面原文；不改变车辆确认、认证或 RKE 状态。
    /// 有活动轮次时写入当前轮；无活动轮次或只剩历史终态时只暂存到本次观察，不改写历史报告；
    /// 下一次开始目标轮时由 startRound 带入。
    func noteOfficialKeyState(token: String) {
        guard let entry = FieldSession.officialKeyStates.first(where: { $0.token == token }) else { return }
        stagedOfficialToken = token == "unknown" ? nil : token
        if let r = report, r.roundIndex > 0, !isTerminal(r), r.phase != "恢复受限" {
            recordEvent("officialKeyStateMarked", detail: "state=\(token)") { rr, _, _ in
                rr.officialKeyState = entry.label
                rr.officialKeySource = (token == "unknown" || token == "notTested") ? nil : "用户目视官方App页面"
            }
        } else {
            publish()
        }
    }

    /// E12：本轮结束后补选系统配对弹窗目视选项；只记固定枚举与来源，不接收配对码，不改首因/状态。
    func notePairingObservation(token: String) {
        guard let entry = FieldSession.pairingObservations.first(where: { $0.token == token }) else { return }
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("pairingObservationMarked", detail: "state=\(token)") { rr, _, _ in
            rr.pairingObservation = entry.label
        }
    }

    static let pairingDetails: [(kind: String, token: String, label: String)] = [
        ("source", "ios", "提示来自 iOS 系统"),
        ("source", "car", "提示来自车机"),
        ("source", "unknown", "提示来源不明"),
        ("codeLocation", "carScreen", "本次码显示在车机"),
        ("codeLocation", "iosSystem", "本次码显示在 iOS 系统"),
        ("codeLocation", "appUnverified", "App 显示码（来源未验证）"),
        ("codeLocation", "notSeen", "未看到本次码"),
        ("inputSide", "ios", "要求手机输入"),
        ("inputSide", "car", "要求车机输入"),
        ("inputSide", "unsure", "要求哪端输入不确定"),
        ("outcome", "confirmed", "已手动确认"),
        ("outcome", "entered", "已手动输入配对码一次"),
        ("outcome", "cancelled", "已取消，未输入"),
        ("outcome", "expired", "码已失效"),
        ("outcome", "unknown", "结果未知")
    ]

    /// E12 细节补记：只存固定枚举标签（不收真实数字/配对码）；可补填于本轮结束后，不改首因/状态。
    func notePairingDetail(kind: String, token: String) {
        guard let entry = FieldSession.pairingDetails.first(where: { $0.kind == kind && $0.token == token }) else { return }
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("pairingDetailMarked", detail: "kind=\(kind) state=\(token)") { rr, _, _ in
            switch kind {
            case "source": rr.pairingSource = entry.label
            case "codeLocation": rr.pairingCodeLocation = entry.label
            case "inputSide": rr.pairingInputSide = entry.label
            case "outcome": rr.pairingOutcome = entry.label
            default: break
            }
        }
    }

    /// E07：切换账号/换车后不沿用官方副卡钥匙状态（清空暂存；只改活动轮次，不改写历史终态报告）。
    func resetOfficialKeyState(reason: String) {
        stagedOfficialToken = nil
        let safe = (reason == "accountChanged" || reason == "vehicleChanged") ? reason : "unknown"
        guard let r = report else {
            publish()
            return
        }
        if r.roundIndex > 0, !isTerminal(r), r.phase != "恢复受限" {
            recordEvent("officialKeyStateReset", detail: "reason=\(safe)") { rr, _, _ in
                rr.officialKeyState = "未知（未核对）"
                rr.officialKeySource = nil
            }
        } else {
            publish()
        }
    }

    func noteSystemPrompt() {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("systemPromptUnconfirmed", detail: "pairingPrompt=unknown") { rr, _, _ in
            rr.pairingPrompt = "系统弹窗（未确认）"
            rr.pairingAccepted = false
        }
    }

    func notePairingDismissed() {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("systemPromptDismissed", detail: "accepted=false") { rr, _, _ in
            rr.pairingAccepted = false
        }
    }

    func noteGuideDismissed() {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("guideDismissed", detail: "scanStateUnchanged") { _, _, _ in }
    }

    func noteGuideReopened() {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return }
        recordEvent("guideReopened", detail: "stateKept", persist: false) { _, _, _ in }
    }

    func noteNoise(_ count: Int) {
        guard count > 0, var r = report else { return }
        r.totalEvents += count
        r.droppedEvents += count
        report = r
        publish()
    }

    /// 只统计被拦截的输入，不把任何自由文本写入内存报告或磁盘。
    func notePrivateFields(_ fields: [String]) {
        guard report != nil else { return }
        let blocked = fields.filter { FieldPrivacy.isSensitive($0) }.count
        recordEvent("privateFieldsBlocked", detail: "blocked=\(blocked) total=\(fields.count)", persist: true) { rr, _, _ in
            let flag = "privacySentinelsBlocked"
            if !rr.uiFlags.contains(flag) { rr.uiFlags.append(flag) }
        }
    }

    func cleanupAfterTerminal() {
        guard let r = report, r.roundIndex > 0 else { return }
        recordEvent("cleanup", detail: "noop", persist: r.ended) { _, _, _ in }
    }

    func noteShareCancelled() {
        shareCancelledCount += 1
    }

    func lateSuccess() {
        guard report != nil else { return }
        recordEvent("lateSuccessIgnored", detail: "noStateChange", persist: false) { _, _, _ in }
    }

    func lateLinkCallback() {
        guard report != nil else { return }
        recordEvent("lateLinkCallbackIgnored", detail: "noStateChange", persist: false) { _, _, _ in }
    }

    func foreignEvent(roundId: String, kind: String) {
        guard let r = report, roundId != r.roundId else { return }
        ignoredForeignEventCount += 1
    }

    // MARK: - 摘要导出

    func exportSummary() -> String {
        guard let r = report else {
            return "RisingKey 现场摘要 · 格式 \(FieldPrivacy.formatVersion)\n版本 \(info.label)\n尚无记录"
        }
        return FieldSession.summary(for: r, info: info)
    }

    func latestStoredSummary() -> String {
        switch store.loadLatest() {
        case .empty:
            return "本机还没有保存的现场摘要。"
        case .loaded(let r):
            return "来源：本机上一次记录\n" + FieldSession.summary(for: r, info: info)
        case .restricted(let previous):
            if let previous {
                return "最近记录不可读，已读取上一份。\n" + FieldSession.summary(for: previous, info: info)
            }
            return "最近记录不可读，且没有更早的有效报告。"
        }
    }

    /// E08：是否存在尚未结束的活动轮（搜索/目标/连接/认证等）。
    var hasActiveRound: Bool {
        guard let r = report, r.roundIndex > 0, r.phase != "恢复受限" else { return false }
        return !isTerminal(r)
    }

    /// E08：活动轮期间拒绝清除历史（不改快照、文件或连接状态）。
    /// 允许清除时同时清空本次观察暂存的官方副卡状态并发布空快照，避免界面与下一轮带入不一致。
    @discardableResult
    func clearHistory() -> Bool {
        guard !hasActiveRound else { return false }
        stagedOfficialToken = nil
        store.clearAll()
        report = nil
        recordReset()
        return true
    }

    private func recordReset() {
        roundStartMs = 0
        maxElapsed = 0
        observationToken = 0
        backgroundAtClock = nil
        publish()
    }

    static func summary(for r: FieldRoundReport, info: FieldRunInfo) -> String {
        var lines: [String] = []
        let shown = r.saveFailed ? "保存失败" : r.status
        lines.append("RisingKey 现场摘要 · 格式 \(r.formatVersion)")
        lines.append("版本 \(r.appVersion) (\(r.build)) · 提交 \(r.shortCommit) · 平台 \(r.platform) · 开始 \(r.startedAtWall)")
        lines.append("轮次 #\(r.roundIndex) · 编号 \(r.roundId) · 结果 \(shown) · 阶段 \(r.phase)")
        if let c = r.firstCause {
            lines.append("首因: 阶段 \(c.phase) · 错误域 \(c.domain) · 码 \(FieldPrivacy.codeText(c.code)) · 系统错误 \(c.hasSystemError ? "有" : "无") · 超时 \(c.isTimeout ? "是" : "否") · 停止后 \(c.afterStop ? "是" : "否") · 归因 \(c.attribution) · 失败来源 \(c.source ?? "未知") · 失败时等待 \(c.waiting ?? "未知") · t=\(c.atMs)ms seq=\(c.seq)")
        } else {
            lines.append("首因: 无")
        }
        for (index, e) in r.laterErrors.enumerated() {
            lines.append("后续错误\(index + 1): 阶段 \(e.phase) · 错误域 \(e.domain) · 码 \(FieldPrivacy.codeText(e.code)) · 系统错误 \(e.hasSystemError ? "有" : "无") · 超时 \(e.isTimeout ? "是" : "否") · 停止后 \(e.afterStop ? "是" : "否") · 迟到 \(e.isLate ? "是" : "否") · 归因 \(e.attribution) · 来源 \(e.source ?? "未知") · 等待 \(e.waiting ?? "未知") · t=\(e.atMs)ms seq=\(e.seq)")
        }
        lines.append("最后可靠阶段 \(r.lastReliablePhase) · 链路 \(r.linkState) · 本地响应已发 \(r.localResponseSent ? "是" : "否") · 车辆确认 否（未知）")
        lines.append("进度: 最后成功 \(r.lastMilestone ?? "无") · 当前等待 \(r.waitingStep ?? "无")")
        lines.append("时间(单调ms): 开始 \(r.startedAtMs) · 最后 \(r.lastEventAtMs) · 事件 \(r.totalEvents) · 丢弃 \(r.droppedEvents)")
        let lastSeen = r.lastSeenMs.map { " · 最后见目标 \($0)ms" } ?? ""
        let gap = r.recheckGapMs.map { " · 后台空窗 \($0)ms" } ?? ""
        lines.append("观察: 曾见目标 \(r.targetSeen ? "是" : "否") · 当前新鲜 \(r.targetFresh ? "是" : "否") · 冲突 \(r.conflict ? "是" : "否")\(lastSeen)\(gap)")
        let bt = r.bluetoothStates.isEmpty ? "无" : r.bluetoothStates.joined(separator: "→")
        lines.append("条件: 蓝牙 \(bt) · 前后台 \(r.appState) · 网络 \(r.network) · 低电量 未知 · 权限请求 \(r.permissionsRequested) 次")
        lines.append("意图: 用户停止 \(r.userStopRequested ? "是" : "否") · 原因 \(r.stopReason ?? "无") · 停止后断开 \(r.disconnectAfterStop ? "是" : "否") · 逻辑尝试 \(r.logicalAttempts) · 重复点按 \(r.duplicateTaps) · 连接请求 \(r.connectRequests)")
        lines.append("保存: 序号 \(r.saveSeqPersisted) · 写盘失败 \(r.saveFailed ? "是" : "否")\(r.saveNotice.map { " · \($0)" } ?? "")")
        if let n = r.recoveryNotice { lines.append("恢复: \(n)") }
        if let o = r.officialStatus { lines.append("官方状态: \(o)（用户标记）") }
        let keyState = r.officialKeyState ?? "未知（未核对）"
        let keySource = r.officialKeySource ?? "无（未核对）"
        lines.append("官方副卡状态: \(keyState) · 来源 \(keySource)")
        if let p = r.pairingPrompt { lines.append("系统弹窗: \(p) · 已接受 \(r.pairingAccepted ? "是" : "否")") }
        if let po = r.pairingObservation {
            lines.append("弹窗目视补充: \(po) · 来源 用户本轮补充（不收配对码）")
        }
        if r.pairingSource != nil || r.pairingCodeLocation != nil || r.pairingInputSide != nil || r.pairingOutcome != nil {
            lines.append("弹窗细节: 来源 \(r.pairingSource ?? "未记") · 码位置 \(r.pairingCodeLocation ?? "未记") · 要求 \(r.pairingInputSide ?? "未记") · 处理 \(r.pairingOutcome ?? "未记")")
        }
        lines.append("钥匙准备: 连接时 \(r.keyReadyAtConnect.map { $0 ? "已载入" : "未就绪" } ?? "未尝试") · 当前内存 \(r.keyMaterialReady ? "已载入" : "未载入")")
        if let auth = r.carAuthNotify {
            lines.append("车端认证通知: \(auth) · 车辆确认与车控仍未知")
        }
        if let diag = r.notifyDiag {
            for d in diag {
                let requested = d.subscribeRequested == true
                let status: String
                if let e = d.subscribeError {
                    status = "订阅失败(\(e))"
                } else if d.subscribed {
                    status = d.count == 0 ? "订阅后未收到" : "收到但含义未知"
                } else if d.subscribeAttempted {
                    status = "订阅结果未确认"
                } else if requested {
                    status = d.count == 0 ? "请求订阅后未收到结果" : "收到但含义未知"
                } else if d.count > 0 {
                    status = "收到但含义未知"
                } else {
                    status = "未订阅"
                }
                let sub = d.subscribed ? "成功"
                    : (d.subscribeError != nil ? "失败"
                    : (d.subscribeAttempted ? "未确认"
                    : (requested ? "请求未返回" : (d.count > 0 ? "未知" : "无"))))
                let first = d.firstMs.map { "\($0)ms" } ?? "无"
                let last = d.lastMs.map { "\($0)ms" } ?? "无"
                let err = d.lastError.map { " 最近 \($0)" } ?? ""
                lines.append("通知诊断 \(d.source): \(status) · 订阅\(sub) · 回调 \(d.count) 次(1字节 \(d.oneByte)/其他长度 \(d.otherLen)) · 解析 完整帧 \(d.parsedFrames)/分片缓存 \(d.bufferedFragments)/未解析 \(d.unparsedCallbacks) · 首次 \(first) 末次 \(last) · 接收错误 \(d.errorCount) 次\(err)")
            }
        }
        let events = r.events.map { "\($0.seq)@\($0.atMs)ms \($0.name)\($0.detail.isEmpty ? "" : "(\($0.detail))")" }.joined(separator: " | ")
        lines.append("事件: \(events)")
        return FieldPrivacy.scrub(lines.joined(separator: "\n"))
    }

    // MARK: - 内部

    private func recordEvent(_ name: String, detail: String = "", persist shouldPersist: Bool = true,
                             ended: Bool? = nil,
                             _ body: ((inout FieldRoundReport, Int, Int64) -> Void)? = nil) {
        guard var r = report else { return }
        let t = elapsed()
        let seq = r.lastSeq + 1
        r.lastEventAtMs = t
        if let body { body(&r, seq, t) }
        r.lastSeq = seq
        r.totalEvents += 1
        let safeDetail = FieldPrivacy.isSensitive(detail) ? "已过滤" : detail
        let ev = FieldKeyEvent(seq: seq, atMs: t, name: name, phase: r.phase, detail: safeDetail)
        r.events.append(ev)
        if r.events.count > 80 {
            r.events.removeFirst()
            r.droppedEvents += 1
        }
        if let ended {
            r.ended = ended
        } else if FieldSession.terminalStatuses.contains(r.status) {
            r.ended = true
        }
        report = r
        if shouldPersist { persist() } else { publish() }
    }

    /// E09：先把“本次写盘成功后的快照”（已保存序号、无旧失败标记）编入候选报告再写入；
    /// 仅在写入成功后提交到内存。失败时保留上次已落盘序号与旧标记，避免磁盘内容滞后一轮或残留旧失败。
    private func persist() {
        guard let previous = report, previous.roundIndex > 0 else { publish(); return }
        if previous.phase == "恢复受限" { publish(); return }
        let next = previous.saveSeq + 1
        var candidate = previous
        candidate.saveSeq = next
        candidate.saveSeqPersisted = next
        candidate.saveFailed = false
        candidate.saveNotice = nil
        switch store.save(candidate) {
        case .saved:
            report = candidate
        case .staleRejected:
            report = previous
        case .failed(let code, let domain):
            var failed = candidate
            failed.saveSeq = previous.saveSeq
            failed.saveSeqPersisted = previous.saveSeqPersisted
            failed.saveFailed = true
            failed.saveNotice = "写盘失败 \(domain)/\(FieldPrivacy.codeText(code))"
            report = failed
        }
        publish()
    }

    private func publish() {
        let stagedLabel = stagedOfficialLabel
        guard let r = report else {
            var empty = FieldSnapshot.empty
            empty.officialKeyState = stagedLabel
            snapshot = empty
            onChange?(snapshot)
            return
        }
        let terminal = isTerminal(r)
        // E15A：历史事实留在 report/摘要；已终态后实时链路与动作状态一律清零（恢复后 authDone/linkUp/canSendRKE 均不沿用）。
        let linkUp = !terminal && (r.linkState == "已就绪" || r.linkState == "本地已发送")
        let connecting = !terminal && r.linkState == "连接中"
        let shown = r.saveFailed ? "保存失败" : r.status
        // 界面“当前记录”显示活动轮次的值；历史终态报告不改写，显示本次暂存（无则未知）。
        let shownOfficial = terminal ? stagedLabel : (r.officialKeyState ?? stagedLabel)
        let pairingDetail = [r.pairingSource, r.pairingCodeLocation, r.pairingInputSide, r.pairingOutcome]
            .compactMap { $0 }.joined(separator: " · ")
        var s = FieldSnapshot(
            roundIndex: r.roundIndex,
            roundId: r.roundId,
            status: shown,
            phase: r.phase,
            lastReliablePhase: r.lastReliablePhase,
            targetFresh: r.targetFresh,
            targetSeen: r.targetSeen,
            conflict: r.conflict,
            linkUp: linkUp,
            connecting: connecting,
            localResponseSent: !terminal && r.localResponseSent && !r.authFailed,
            authFailed: r.authFailed,
            vehicleConfirmed: false,
            canConnect: !terminal && !linkUp && !connecting && r.targetFresh && !r.conflict,
            canCancelConnect: connecting && !terminal,
            canSendRKE: !terminal && linkUp && r.localResponseSent && !r.authFailed,
            saveFailed: r.saveFailed,
            saveNotice: r.saveNotice,
            lastPersistedSeq: r.saveSeqPersisted,
            recoveryNotice: r.recoveryNotice,
            officialKeyState: shownOfficial,
            pairingObservation: r.pairingObservation,
            pairingDetailSummary: pairingDetail,
            carAuthNotify: r.carAuthNotify,
            ended: r.ended,
            hasReport: r.roundIndex > 0)
        s.vehicleConfirmed = false
        snapshot = s
        onChange?(s)
    }

    private func elapsed() -> Int64 {
        let raw = nowMs() - roundStartMs
        let clamped = raw < 0 ? 0 : raw
        if clamped > maxElapsed { maxElapsed = clamped }
        return maxElapsed
    }

    private func isTerminal(_ r: FieldRoundReport) -> Bool {
        r.ended || FieldSession.terminalStatuses.contains(r.status)
    }

    private func appendLaterError(_ rr: inout FieldRoundReport, _ err: FieldErrorRecord) {
        rr.laterErrors.append(err)
        if rr.laterErrors.count > 20 { rr.laterErrors.removeFirst() }
    }

    private func recordFirstTimeout(_ rr: inout FieldRoundReport, seq: Int, t: Int64) {
        let err = FieldErrorRecord(domain: "无", code: nil, hasSystemError: false,
                                   phase: rr.lastReliablePhase, atMs: t, seq: seq, isTimeout: true,
                                   isLate: false, afterStop: rr.userStopRequested, attribution: "未知",
                                   source: "超时", waiting: rr.waitingStep)
        if rr.firstCause == nil { rr.firstCause = err } else { self.appendLaterError(&rr, err) }
    }

    private func blankReport(index: Int, id: String) -> FieldRoundReport {
        FieldRoundReport(
            formatVersion: info.formatVersion, appVersion: info.appVersion, build: info.build,
            shortCommit: info.shortCommit, platform: info.platform, roundId: id, roundIndex: index,
            startedAtWall: "", startedAtMs: 0, lastEventAtMs: 0, status: "未开始", phase: "空闲",
            lastReliablePhase: "空闲", firstCause: nil, laterErrors: [], events: [],
            droppedEvents: 0, totalEvents: 0, lastSeq: 0, saveSeq: 0, saveSeqPersisted: 0,
            ended: false, interrupted: false, userStopRequested: false, stopReason: nil,
            disconnectAfterStop: false, targetSeen: false, targetFresh: false, lastSeenMs: nil,
            conflict: false, linkState: "未连接", logicalAttempts: 0, connectRequests: 0,
            duplicateTaps: 0, localResponseSent: false, vehicleConfirmed: false, authFailed: false,
            bluetoothStates: [], appState: "前台", recheckGapMs: nil, network: "未知",
            keyMaterialReady: false, officialStatus: nil, officialKeyState: nil, officialKeySource: nil,
            pairingPrompt: nil, pairingAccepted: false,
            permissionsRequested: 0, saveFailed: false, saveNotice: nil, recoveryNotice: nil,
            uiFlags: [], ignoredForeignEvents: 0, lastMilestone: nil, waitingStep: nil, pairingObservation: nil,
            keyReadyAtConnect: nil, pairingSource: nil, pairingCodeLocation: nil, pairingInputSide: nil, pairingOutcome: nil,
            notifyDiag: nil)
    }

    private static func makeRoundId() -> String {
        let raw = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        return String(raw.prefix(8))
    }
}

/// E11：GATT 就绪纯状态跟踪。通知订阅完成不等于完整就绪：
/// 缺写特征时不发布 ready、保留连接超时，只允许一次自动重新发现；补齐后仅发布一次完整就绪；
/// 断开/关闭后迟到回调不得再发布旧轮就绪。
struct LinkReadiness: Equatable {
    enum State: String { case idle, connecting, waitingServices, waitingCharacteristics, waitingNotify, missingWrite, ready, closed }
    enum Action: Equatable { case none, rediscover, missingBounded, publishReady }

    private(set) var state: State = .idle
    private(set) var pendingServices = 0
    private(set) var notifyTotal = 0
    private(set) var notifyReady = 0
    private(set) var hasWrite = false
    private(set) var rediscoveries = 0
    private(set) var readyPublished = false

    var keepTimeoutActive: Bool {
        state == .connecting || state == .waitingServices || state == .waitingCharacteristics
            || state == .waitingNotify || state == .missingWrite
    }

    mutating func reset() {
        self = LinkReadiness()
    }

    mutating func beginConnect() {
        reset()
        state = .connecting
    }

    mutating func connected() {
        guard state == .connecting else { return }
        state = .waitingServices
    }

    mutating func servicesDiscovered(count: Int) {
        guard state != .idle, state != .closed, state != .ready else { return }
        pendingServices = count
        notifyTotal = 0
        notifyReady = 0
        state = count > 0 ? .waitingCharacteristics : .waitingNotify
    }

    mutating func update(pending: Int, hasWrite: Bool, notifyTotal: Int, notifyReady: Int) {
        guard state != .idle, state != .closed, state != .ready else { return }
        self.pendingServices = pending
        self.hasWrite = hasWrite
        self.notifyTotal = notifyTotal
        self.notifyReady = min(notifyTotal, notifyReady)
        if pending > 0 {
            state = .waitingCharacteristics
        } else if notifyTotal == 0 || self.notifyReady < notifyTotal {
            state = .waitingNotify
        }
    }

    mutating func markClosed() {
        state = .closed
    }

    mutating func evaluate() -> Action {
        guard state != .idle, state != .closed, state != .ready, !readyPublished else { return .none }
        guard pendingServices == 0, notifyTotal > 0, notifyReady >= notifyTotal else { return .none }
        if hasWrite {
            state = .ready
            readyPublished = true
            return .publishReady
        }
        if state != .missingWrite {
            state = .missingWrite
            if rediscoveries < 1 {
                rediscoveries += 1
                return .rediscover
            }
            return .missingBounded
        }
        return .none
    }
}

/// E13：钥匙自动准备的并发/身份门控（纯状态，供模型与离线回归共用）。
/// 同一身份每次触发只尝试一次；并发只保留一个在途请求；切换车辆/退出使旧在途失效。
struct KeyPrepGate: Equatable {
    private(set) var inFlight = false
    private(set) var attempt = 0
    private(set) var inFlightIdentity = ""
    private(set) var triedIdentity: String?

    mutating func allowRetry() {
        triedIdentity = nil
    }

    func canStart(identity: String, isReady: Bool, isEligible: Bool) -> Bool {
        !isReady && isEligible && !inFlight && triedIdentity != identity
    }

    mutating func begin(identity: String) {
        inFlight = true
        attempt += 1
        inFlightIdentity = identity
        triedIdentity = identity
    }

    func isCurrent(identity: String, attempt token: Int) -> Bool {
        inFlight && inFlightIdentity == identity && attempt == token
    }

    @discardableResult
    mutating func finish(identity: String, attempt token: Int) -> Bool {
        guard isCurrent(identity: identity, attempt: token) else { return false }
        inFlight = false
        inFlightIdentity = ""
        return true
    }

    mutating func invalidate() {
        inFlight = false
        inFlightIdentity = ""
        attempt += 1
        triedIdentity = nil
    }
}

/// E13：手动与自动钥匙下载共用的在途/结果协调器（纯状态，供模型与离线回归共用）。
/// 自动入口：已就绪不重复、每次触发只试一次、明确拒绝后前后台切换不解除；
/// 手动入口：明确用户操作可与自动共用同一在途锁，在途期间拒绝并发；结果分类统一。
struct KeyPrepController: Equatable {
    enum Result: Equatable { case loaded, blocked, offline, sessionExpired, stale }
    enum StartDecision: Equatable { case started(attempt: Int), refusedBusy, refusedIneligible, refusedAttempted, alreadyReady }

    private(set) var gate = KeyPrepGate()
    private(set) var blocked = false
    private(set) var offline = false

    var inFlight: Bool { gate.inFlight }

    /// 自动入口。forceRetry 仅在没有在途下载时清除“本次已尝试”标记（回前台重试一次），不解除暂停。
    mutating func startAuto(identity: String, isReady: Bool, eligible: Bool, forceRetry: Bool) -> StartDecision {
        if forceRetry && !gate.inFlight { gate.allowRetry() }
        if isReady { return .alreadyReady }
        if gate.inFlight { return .refusedBusy }
        guard eligible && !blocked else { return .refusedIneligible }
        guard gate.canStart(identity: identity, isReady: false, isEligible: true) else { return .refusedAttempted }
        gate.begin(identity: identity)
        offline = false
        return .started(attempt: gate.attempt)
    }

    /// 手动入口：只受在途和基本授权条件限制；明确用户操作在已就绪或暂停自动后仍可尝试，但不会与自动并发。
    mutating func startManual(identity: String, eligible: Bool) -> StartDecision {
        if gate.inFlight { return .refusedBusy }
        guard eligible else { return .refusedIneligible }
        gate.begin(identity: identity)
        offline = false
        return .started(attempt: gate.attempt)
    }

    /// E13 后续：查询钥匙入口共用的在途保护——任何下载在途时拒绝查询，避免清掉在途标记后又触发第二次准备。
    func canStartQuery() -> Bool { !gate.inFlight }

    /// E13 文案：查询提示仅对所属身份与当前身份（账号|VIN|编号）一致时显示，避免 A 车结果在 B 车/清空 VIN 后残留。
    static func queryStatusVisible(queryIdentity: String?, currentIdentity: String) -> Bool {
        guard let queryIdentity, !queryIdentity.isEmpty else { return false }
        return queryIdentity == currentIdentity
    }

    /// E13 文案（REVIEW 12:59）：查询成功后的准备提示只从实时状态派生，异步完成后不再残留“正在自动准备”，也不覆盖操作提示。
    func queryStatusText(isReady: Bool) -> String {
        if isReady { return "查询成功，钥匙已载入（车辆未确认）。" }
        if gate.inFlight { return "查询成功，正在自动准备钥匙…" }
        if blocked { return "查询成功，已暂停自动准备（请先确认绑定或授权）。" }
        if offline { return "查询成功，缺网络：联网回到前台后自动准备。" }
        return "查询成功，尚未自动准备钥匙（可手动下载或回前台重试）。"
    }

    /// 统一结果处理：成功清暂停/离线；明确拒绝暂停自动；网络类失败仅记离线（回前台可重试一次）；会话失效/过期结果只释放在途。
    @discardableResult
    mutating func finish(identity: String, attempt: Int, result: Result) -> Bool {
        guard gate.isCurrent(identity: identity, attempt: attempt) else { return false }
        gate.finish(identity: identity, attempt: attempt)
        switch result {
        case .loaded: blocked = false; offline = false
        case .blocked: blocked = true; offline = false
        case .offline: offline = true
        case .sessionExpired: blocked = false; offline = false
        case .stale: break
        }
        return true
    }

    /// 换车/换账号/退出：清空在途、一次性标记、暂停与离线标记，迟到结果因 attempt 失效被丢弃。
    mutating func invalidate() {
        gate.invalidate()
        blocked = false
        offline = false
    }
}

extension FieldSession {
    /// E15：钥匙准备网络类错误（断网/DNS 失败/超时/不允许数据等）归为可回前台重试的离线状态，不误判为授权被拒（blocked）。
    static func isOfflineNetworkCode(_ code: URLError.Code) -> Bool {
        [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost,
         .cannotFindHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff].contains(code)
    }

    /// E13：连接按钮（canConnectIccd）与实际请求入口共用的纯门控；本机钥匙未就绪一律不允许发起。
    static func canConnect(running: Bool, linkUp: Bool, connecting: Bool, conflict: Bool,
                           targetFresh: Bool, armed: Bool, probing: Bool, hasTarget: Bool,
                           ended: Bool, keyReady: Bool) -> Bool {
        running && !linkUp && !connecting && !conflict && targetFresh && !armed && !probing
            && hasTarget && !ended && keyReady
    }
}
