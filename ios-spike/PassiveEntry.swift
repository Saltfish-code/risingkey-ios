import Foundation

/// An opaque, local binding to a vehicle enrolled by an authorized provider.
/// A BLE identifier alone is never proof of identity or proximity.
struct EntryRequest: Equatable {
    enum Action { case unlock, lock }
    let id: UUID
    let target: UUID
    let action: Action
    let time: TimeInterval
}

struct EntryPermit {
    let request: EntryRequest
    let issued: TimeInterval
    let expires: TimeInterval
    let authenticated: Bool
    let vehicleAllowsPassiveAction: Bool
    let parked: Bool
    let doorsClosed: Bool
    let occupied: Bool?
    let locked: Bool?
}

struct EntryConfirmation {
    let requestID: UUID
    let target: UUID
    let observed: TimeInterval
    let locked: Bool?
}

/// Implement only with an approved vehicle-specific SDK. Times use one monotonic clock.
/// The provider must verify the enrolled vehicle, fresh proximity and vehicle safeguards,
/// and revalidate the single-use permit at execution. A send acknowledgement is not lock feedback.
@MainActor
protocol PassiveEntryProvider: AnyObject {
    func authorize(_ request: EntryRequest) async throws -> EntryPermit
    func performAndReadBack(_ permit: EntryPermit) async throws -> EntryConfirmation
}

struct EntryPolicy {
    enum Result: String {
        case unavailable = "未接入授权数字钥匙，未发指令"
        case denied = "本轮未获得车辆许可"
        case unsafe = "车辆状态不适合操作"
        case stale = "候选或授权已过期"
        case duplicate = "已处理或仍在等待确认"
        case unchanged = "车辆已处于目标状态"
        case uncertain = "未取得匹配的新车锁反馈，请手动核实"
        case confirmed = "收到匹配的车锁反馈，把手状态另行核实"
    }

    static func check(_ permit: EntryPermit, for request: EntryRequest, at now: Double) -> Result? {
        guard permit.request == request, permit.authenticated, permit.vehicleAllowsPassiveAction else { return .denied }
        guard permit.expires.isFinite, request.time <= permit.issued, permit.issued <= now, now < permit.expires,
              now - request.time <= 5 else { return .stale }
        guard permit.parked, permit.doorsClosed, let locked = permit.locked else { return .unsafe }
        if request.action == .lock && permit.occupied != false { return .unsafe }
        if (request.action == .lock) == locked { return .unchanged }
        return nil
    }

    static func verify(_ feedback: EntryConfirmation, for request: EntryRequest, sent: Double, now: Double) -> Result {
        guard feedback.requestID == request.id, feedback.target == request.target,
              feedback.observed > sent, feedback.observed <= now, now - sent <= 10,
              feedback.locked == (request.action == .lock) else { return .uncertain }
        return .confirmed
    }
}

/// No production provider is registered in the validation build. No replay or automatic retry.
@MainActor
final class EntryCoordinator {
    private let provider: PassiveEntryProvider?
    private var pending: UUID?
    private var lastTime: Double?
    private var needsReview = false
    init(provider: PassiveEntryProvider? = nil) { self.provider = provider }

    var installed: Bool { provider != nil }
    func invalidate() { pending = nil }

    func handle(_ request: EntryRequest) async -> EntryPolicy.Result {
        guard let provider else { return .unavailable }
        guard !needsReview, pending == nil, lastTime.map({ request.time - $0 >= 30 }) ?? true else { return .duplicate }
        let start = ProcessInfo.processInfo.systemUptime
        guard start >= request.time, start - request.time <= 5 else { return .stale }
        pending = request.id
        lastTime = request.time
        defer { if pending == request.id { pending = nil } }
        var sent = false
        do {
            let permit = try await provider.authorize(request)
            guard pending == request.id, !Task.isCancelled else { return .stale }
            let time = ProcessInfo.processInfo.systemUptime
            if let refusal = EntryPolicy.check(permit, for: request, at: time) { return refusal }
            sent = true
            needsReview = true
            let feedback = try await provider.performAndReadBack(permit)
            guard pending == request.id, !Task.isCancelled else { return .uncertain }
            let outcome = EntryPolicy.verify(feedback, for: request, sent: time, now: ProcessInfo.processInfo.systemUptime)
            if outcome == .confirmed { needsReview = false }
            return outcome
        } catch {
            return sent ? .uncertain : .denied
        }
    }
}
