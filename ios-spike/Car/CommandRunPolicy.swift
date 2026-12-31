import Foundation

/// 单条云端指令的生命周期门禁。纯逻辑，时间由调用方传入（单调秒）。
///
/// 约定：
/// - 同一时刻只允许一条在途指令；
/// - 每次用户动作使用新的 `requestKey`，同一个 key 不会提交两次；
/// - 提交结果不确定（网络中断、回执缺少 commandId）一律进入人工复核，不猜成功、不自动重试；
/// - 复核未确认前拒绝新指令；人工确认后仍保留冷却与已用 key。
struct CommandRunPolicy {
    struct Limits: Equatable {
        var pollInterval: Double = 0.4
        var pollTimeout: Double = 15
        var cooldown: Double = 1.5
        var highRiskCooldown: Double = 5
    }

    struct Intent: Equatable {
        let requestKey: String
        let contractType: String
        let label: String
        let highRisk: Bool
        let channel: CarCommandChannel

        init(requestKey: String, contractType: String, label: String,
             highRisk: Bool = false, channel: CarCommandChannel = .cloud) {
            self.requestKey = requestKey
            self.contractType = contractType
            self.label = label
            self.highRisk = highRisk
            self.channel = channel
        }
    }

    /// 云端结果分类后的统一输入。
    enum Outcome: Equatable {
        case pending
        case confirmed(detail: String?)
        case failed(CarCommandError)
        /// 业务码或 `controlResult` 不在已知范围内，不能当作成功或失败。
        case unknown(detail: String?)
    }

    enum BeginDecision: Equatable {
        case submit
        case busy
        case needsReview
        case cooldown(retryAfter: Double)
        case duplicate
    }

    enum PollDecision: Equatable {
        case wait(interval: Double)
        case timedOut
        case notWaiting
    }

    private enum Phase: Equatable {
        case idle
        case submitting(Intent, startedAt: Double)
        case waiting(Intent, commandId: String, channel: CarCommandChannel, acceptedAt: Double)
        case needsReview(Intent, commandId: String?, error: CarCommandError)
    }

    let limits: Limits
    private var phase: Phase = .idle
    private var usedKeys = Set<String>()
    private var lastFinishedAt: Double?
    private var lastHighRisk = false
    private(set) var lastReceipt: CarCommandReceipt?

    init(limits: Limits = Limits()) {
        self.limits = limits
    }

    var isBusy: Bool {
        switch phase {
        case .submitting, .waiting: return true
        case .idle, .needsReview: return false
        }
    }

    var needsReview: Bool {
        if case .needsReview = phase { return true }
        return false
    }

    var pendingCommandId: String? {
        if case .waiting(_, let id, _, _) = phase { return id }
        return nil
    }

    /// 复核提示对应的指令标签。
    var blockedLabel: String? {
        if case .needsReview(let intent, _, _) = phase { return intent.label }
        return nil
    }

    mutating func begin(_ intent: Intent, now: Double) -> BeginDecision {
        guard now.isFinite, now >= 0, !intent.requestKey.isEmpty else { return .needsReview }
        switch phase {
        case .submitting, .waiting:
            return .busy
        case .needsReview:
            return .needsReview
        case .idle:
            break
        }
        guard !usedKeys.contains(intent.requestKey) else { return .duplicate }
        if let lastFinishedAt {
            let cooldown = lastHighRisk ? limits.highRiskCooldown : limits.cooldown
            let elapsed = now - lastFinishedAt
            if elapsed >= 0, elapsed < cooldown {
                return .cooldown(retryAfter: cooldown - elapsed)
            }
        }
        usedKeys.insert(intent.requestKey)
        phase = .submitting(intent, startedAt: now)
        return .submit
    }

    /// 服务端已受理并返回 commandId。返回等待回执的 pending 记录；commandId 无效时直接进入复核。
    mutating func submitted(commandId: String, channel: CarCommandChannel? = nil, now: Double) -> CarCommandReceipt? {
        guard case .submitting(let intent, _) = phase else { return nil }
        guard validIdentifier(commandId) else {
            let error = CarCommandError.needsReview
            phase = .needsReview(intent, commandId: nil, error: error)
            let receipt = CarCommandReceipt(id: intent.requestKey, commandType: intent.contractType,
                                            label: intent.label, channel: intent.channel, status: .needsReview,
                                            acceptedAt: Date(), completedAt: Date(), error: error,
                                            detail: "服务端受理回执缺少有效编号")
            lastReceipt = receipt
            return receipt
        }
        let resolved = channel ?? intent.channel
        phase = .waiting(intent, commandId: commandId, channel: resolved, acceptedAt: now)
        let receipt = CarCommandReceipt(id: commandId, commandType: intent.contractType, label: intent.label,
                                        channel: resolved, status: .pending, acceptedAt: Date(),
                                        completedAt: nil, error: nil, detail: nil)
        lastReceipt = receipt
        return receipt
    }

    /// 提交请求失败。`certain` 为 true 表示服务端明确拒绝（HTTP 4xx 或明确业务码）；
    /// 网络中断、超时等结果未知时传 false，进入人工复核。
    mutating func submissionFailed(_ error: CarCommandError, certain: Bool, now: Double) -> CarCommandReceipt? {
        guard case .submitting(let intent, _) = phase else { return nil }
        let receipt: CarCommandReceipt
        if certain {
            phase = .idle
            lastFinishedAt = now
            lastHighRisk = intent.highRisk
            receipt = CarCommandReceipt(id: intent.requestKey, commandType: intent.contractType, label: intent.label,
                                        channel: intent.channel, status: .failed, acceptedAt: Date(),
                                        completedAt: Date(), error: error, detail: nil)
        } else {
            let reviewError = CarCommandError.needsReview
            phase = .needsReview(intent, commandId: nil, error: reviewError)
            receipt = CarCommandReceipt(id: intent.requestKey, commandType: intent.contractType, label: intent.label,
                                        channel: intent.channel, status: .needsReview, acceptedAt: Date(),
                                        completedAt: Date(), error: reviewError, detail: error.code)
        }
        lastReceipt = receipt
        return receipt
    }

    /// 轮询节拍：未超时返回下次间隔，超时则把状态推进到人工复核并返回 timedOut。
    mutating func pollTick(now: Double) -> PollDecision {
        guard case .waiting(let intent, let commandId, let channel, let acceptedAt) = phase else { return .notWaiting }
        guard now.isFinite, now >= acceptedAt else { return .wait(interval: limits.pollInterval) }
        if now - acceptedAt >= limits.pollTimeout {
            let error = CarCommandError.commandTimeout
            phase = .needsReview(intent, commandId: commandId, error: error)
            lastReceipt = CarCommandReceipt(id: commandId, commandType: intent.contractType, label: intent.label,
                                            channel: channel, status: .timeout, acceptedAt: Date(),
                                            completedAt: Date(), error: error, detail: nil)
            return .timedOut
        }
        return .wait(interval: limits.pollInterval)
    }

    /// 应用一次 `vcResult` 分类结果。pending 返回 nil（继续轮询）；
    /// confirmed / failed / unknown 返回终态记录并回到 idle 或 needsReview。
    mutating func apply(_ outcome: Outcome, now: Double) -> CarCommandReceipt? {
        guard case .waiting(let intent, let commandId, let channel, _) = phase else { return nil }
        let receipt: CarCommandReceipt
        switch outcome {
        case .pending:
            return nil
        case .confirmed(let detail):
            phase = .idle
            lastFinishedAt = now
            lastHighRisk = intent.highRisk
            receipt = CarCommandReceipt(id: commandId, commandType: intent.contractType, label: intent.label,
                                        channel: channel, status: .confirmed, acceptedAt: Date(),
                                        completedAt: Date(), error: nil, detail: detail)
        case .failed(let error):
            phase = .idle
            lastFinishedAt = now
            lastHighRisk = intent.highRisk
            receipt = CarCommandReceipt(id: commandId, commandType: intent.contractType, label: intent.label,
                                        channel: channel, status: .failed, acceptedAt: Date(),
                                        completedAt: Date(), error: error, detail: nil)
        case .unknown(let detail):
            let error = CarCommandError.needsReview
            phase = .needsReview(intent, commandId: commandId, error: error)
            receipt = CarCommandReceipt(id: commandId, commandType: intent.contractType, label: intent.label,
                                        channel: channel, status: .needsReview, acceptedAt: Date(),
                                        completedAt: Date(), error: error, detail: detail)
        }
        lastReceipt = receipt
        return receipt
    }

    /// 用户现场核实后解除复核阻塞；冷却从解除时刻重新计，危险动作沿用较长冷却。
    mutating func acknowledgeReview(now: Double) {
        guard case .needsReview(let intent, _, _) = phase else { return }
        phase = .idle
        lastFinishedAt = now
        lastHighRisk = intent.highRisk
    }

    private func validIdentifier(_ value: String) -> Bool {
        !value.isEmpty && value.rangeOfCharacter(from: .whitespacesAndNewlines.union(.controlCharacters)) == nil
    }
}
