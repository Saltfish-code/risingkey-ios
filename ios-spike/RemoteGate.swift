import Foundation

/// 单个会话共用一个门禁。时间使用单调时钟秒数，沿用 PassiveEntry 的 30 秒冷却和 10 秒回读窗口。
struct RemoteGate {
    struct Request: Equatable {
        let id: UUID
        let target: UUID
        let action: RemoteCommand
    }

    enum Trigger { case manual, confirmedDeparture, signalLost }
    enum Decision: Equatable {
        case blocked, busy, cooldown, awaitingFeedback, needsReview, matched, idle
    }

    private var pending: Request?
    private var started: Double?
    private var used = Set<UUID>()
    private(set) var needsReview = false

    mutating func begin(_ request: Request, trigger: Trigger, occupied: Bool?, now: Double) -> Decision {
        if pending != nil {
            return checkTimeout(now: now) == .needsReview ? .needsReview : .busy
        }
        guard !needsReview else { return .needsReview }
        guard now.isFinite, now >= 0, !used.contains(request.id),
              trigger != .signalLost, trigger == .manual || request.action == .lock,
              request.action != .lock || occupied == false else { return .blocked }
        if let started, now - started < 30 { return .cooldown }
        used.insert(request.id)
        pending = request
        started = now
        return .awaitingFeedback
    }

    mutating func checkTimeout(now: Double) -> Decision {
        guard pending != nil, let started else { return needsReview ? .needsReview : .idle }
        guard now.isFinite, now >= started, now - started <= 10 else { return uncertain() }
        return .awaitingFeedback
    }

    /// 仅接收独立车况回读的实际动作及关联信息。提交回执、未知状态或超时均不能代替回读。
    mutating func feedback(_ observed: Request?, at time: Double, now: Double) -> Decision {
        let state = checkTimeout(now: now)
        guard state == .awaitingFeedback, let started else { return state }
        guard observed == pending, time > started, time <= now else { return uncertain() }
        pending = nil
        return .matched
    }

    private mutating func uncertain() -> Decision {
        pending = nil
        needsReview = true
        return .needsReview
    }

    // 人工核实后仍保留冷却和已用请求 ID，不重发。
    mutating func acknowledgeReview() { needsReview = false }
}
