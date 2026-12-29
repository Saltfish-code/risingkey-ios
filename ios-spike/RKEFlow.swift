import Foundation

/// 由 BLE 主队列串行调用。动作只保留到本次挑战结束。
/// 0.71：按官方 createRemoteVehicleControlCmd 为动作帧加异步标志；处理 02/03 执行结果；
/// 任一失败/超时后要求重新连接；每轮连接最多发送一次门锁动作，防止误触/重放。
final class RKEFlow {
    typealias Command = (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool, isAsync: Bool)
    typealias Send = (Command) throws -> Void

    enum Event {
        case started(action: IccdCommands.RKEAction?)
        case challengeOk(action: IccdCommands.RKEAction?)
        case actionSent(action: IccdCommands.RKEAction)
        case result(ok: Bool, valueHex: String)
        case timedOut(stage: String)
        case failed(stage: String)
    }

    private struct Pending {
        let action: IccdCommands.RKEAction?
        let deadline: TimeInterval
        let send: Send
    }

    private var pending: Pending?
    private var awaitingResult = false
    private var actionUsed = false
    private var sending = false
    private var needsReconnect = false
    private var seen = Set<Data>()
    private var timer: Timer?
    private var resultTimer: Timer?
    private let now: () -> TimeInterval
    private let onEvent: ((Event) -> Void)?
    private let log: (String) -> Void
    private let randomTag: UInt8?
    private let randomLength: Int?
    private let timeout: TimeInterval = 5

    init(randomTag: UInt8? = nil, randomLength: Int? = nil,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         onEvent: ((Event) -> Void)? = nil,
         log: @escaping (String) -> Void) {
        self.randomTag = randomTag
        self.randomLength = randomLength
        self.now = now
        self.onEvent = onEvent
        self.log = log
    }

    var waiting: Bool { pending != nil }
    var hasPendingResult: Bool { awaitingResult }
    var didUseAction: Bool { actionUsed }

    @discardableResult
    func start(_ action: IccdCommands.RKEAction?, authenticationRandom: Data, send: @escaping Send) -> Bool {
        guard !waiting, !sending, !awaitingResult else {
            log("RKE 已有在途请求")
            return false
        }
        guard !actionUsed else {
            log("RKE 本次连接已发送过动作，请重新连接后再试")
            return false
        }
        guard !needsReconnect else {
            log("RKE 超时或失败后请先重新连接")
            return false
        }
        seen.insert(authenticationRandom)
        pending = Pending(action: action, deadline: now() + timeout, send: send)
        timer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
            self?.expire()
        }
        onEvent?(.started(action: action))
        do { try send(IccdCommands.rkeChallenge()) }
        catch {
            needsReconnect = true
            finish("RKE 挑战发送失败")
            onEvent?(.failed(stage: "challenge"))
        }
        return true
    }

    private func finish(_ message: String) {
        timer?.invalidate()
        timer = nil
        pending = nil
        log(message)
    }

    private func finishResult(_ message: String) {
        resultTimer?.invalidate()
        resultTimer = nil
        awaitingResult = false
        log(message)
    }

    func handle(flags: UInt8, payload: Data, decrypt: (Data) -> Data?) -> Bool {
        // 0.77：官方 d_b_Parser 解析单帧响应时不按 bit4 拒绝（实车 02/04 响应 flags=0x18 也带 isRequest 位）。
        // 是否消费只看 RKE 是否在等待，以及明文 msg/cmd 是否为 02/04 或 02/03。
        guard waiting || awaitingResult else { return false }
        let body: Data
        if flags & IccdFramer.Flags.encrypted == 0 {
            body = payload
        } else {
            guard !payload.isEmpty, payload.count % 16 == 0, let plain = decrypt(payload) else {
                if waiting {
                    needsReconnect = true
                    finish("RKE 响应解密失败或格式错误")
                    onEvent?(.failed(stage: "challenge"))
                    return true
                }
                return false
            }
            body = plain
        }
        if waiting { return receive(body) }
        return receiveResult(body)
    }

    func expire() {
        guard waiting else { return }
        // 未确认有请求关联号，避免迟到响应被下一次动作接受。
        needsReconnect = true
        finish("RKE 挑战超时，响应缺失或已过期，请重新连接")
        onEvent?(.timedOut(stage: "challenge"))
    }

    func expireResult() {
        guard awaitingResult else { return }
        needsReconnect = true
        finishResult("RKE 结果等待超时，请重新连接")
        onEvent?(.timedOut(stage: "result"))
    }

    func reset() {
        let hadResult = awaitingResult
        needsReconnect = false
        actionUsed = false
        resultTimer?.invalidate()
        resultTimer = nil
        awaitingResult = false
        if waiting {
            timer?.invalidate()
            timer = nil
            pending = nil
            log("RKE 连接已断开，挑战作废")
        } else if hadResult {
            log("RKE 连接已断开，结果作废")
        }
    }

    @discardableResult
    func receive(_ body: Data) -> Bool {
        // reverse/DigitalKeySDK.java:1906-1944 确认 02/04、首项成功值和第二项随机数。
        guard body.starts(with: [0x02, 0x04]) else { return false }
        guard let request = pending else { return true }
        guard now() < request.deadline else { expire(); return true }
        let bytes = Data(body.dropFirst(2))
        let fields = IccdFramer.parseTLV(bytes)
        guard fields.count == 2, fields[0].value == Data([0]),
              fields[1].value.count + 5 == bytes.count,
              (1...254).contains(fields[1].value.count),
              randomTag == nil || randomTag == fields[1].tag,
              randomLength == nil || randomLength == fields[1].value.count else {
            needsReconnect = true
            finish("RKE 挑战失败，状态异常或响应格式错误")
            onEvent?(.failed(stage: "challenge"))
            return true
        }
        let rnd = fields[1].value
        log("已收到 RKE 挑战随机数")
        guard seen.insert(rnd).inserted else {
            needsReconnect = true
            finish("RKE 拒绝认证或重复随机数")
            onEvent?(.failed(stage: "challenge"))
            return true
        }
        guard let action = request.action else {
            finish("RKE 单独挑战完成，随机数已作废")
            onEvent?(.challengeOk(action: nil))
            return true
        }
        sending = true
        defer { sending = false }
        actionUsed = true
        finish("RKE 挑战通过")
        onEvent?(.challengeOk(action: action))
        do {
            try request.send(IccdCommands.rke(action: action, rnd: rnd))
            awaitingResult = true
            resultTimer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
                self?.expireResult()
            }
            log("RKE 动作已发送")
            onEvent?(.actionSent(action: action))
        } catch {
            needsReconnect = true
            log("RKE 动作发送失败，随机数已作废")
            onEvent?(.failed(stage: "action"))
        }
        return true
    }

    /// 02/03 RKE 执行结果：首个 TLV value=00 成功，其他为失败值（官方 handleMsgId02CommandId03）。
    @discardableResult
    private func receiveResult(_ body: Data) -> Bool {
        guard body.starts(with: [0x02, 0x03]) else { return false }
        let fields = IccdFramer.parseTLV(Data(body.dropFirst(2)))
        guard let first = fields.first else {
            needsReconnect = true
            finishResult("RKE 结果格式错误")
            onEvent?(.failed(stage: "result"))
            return true
        }
        let ok = first.value == Data([0])
        let hex = first.value.hexString
        finishResult(ok ? "RKE 执行结果: 成功（车端返回 00）" : "RKE 执行结果: 失败（车端返回 \(hex)）")
        onEvent?(.result(ok: ok, valueHex: hex))
        return true
    }
}
