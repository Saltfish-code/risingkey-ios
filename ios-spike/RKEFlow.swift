import Foundation

/// 由 BLE 主队列串行调用。动作只保留到本次挑战结束。
final class RKEFlow {
    typealias Command = (msgId: UInt8, cmdId: UInt8, tlv: Data, encrypted: Bool, isRequest: Bool)
    typealias Send = (Command) throws -> Void
    private struct Pending {
        let action: IccdCommands.RKEAction?
        let deadline: TimeInterval
        let send: Send
    }

    private var pending: Pending?
    private var sending = false
    private var needsReconnect = false
    private var seen = Set<Data>()
    private var timer: Timer?
    private let now: () -> TimeInterval
    private let log: (String) -> Void
    private let randomTag: UInt8?
    private let randomLength: Int?
    private let timeout: TimeInterval = 5

    init(randomTag: UInt8? = nil, randomLength: Int? = nil,
         now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         log: @escaping (String) -> Void) {
        self.randomTag = randomTag
        self.randomLength = randomLength
        self.now = now
        self.log = log
    }

    var waiting: Bool { pending != nil }

    func start(_ action: IccdCommands.RKEAction?, authenticationRandom: Data, send: @escaping Send) {
        guard !waiting, !sending else { return log("RKE 已有在途请求") }
        guard !needsReconnect else { return log("RKE 超时后请先重新连接") }
        seen.insert(authenticationRandom)
        pending = Pending(action: action, deadline: now() + timeout, send: send)
        timer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
            self?.expire()
        }
        do { try send(IccdCommands.rkeChallenge()) }
        catch { finish("RKE 挑战发送失败") }
    }

    private func finish(_ message: String) {
        timer?.invalidate()
        timer = nil
        pending = nil
        log(message)
    }

    func handle(flags: UInt8, payload: Data, decrypt: (Data) -> Data?) -> Bool {
        guard waiting, flags & IccdFramer.Flags.isRequest == 0 else { return false }
        if flags & IccdFramer.Flags.encrypted == 0 { return receive(payload) }
        guard !payload.isEmpty, payload.count % 16 == 0, let body = decrypt(payload) else {
            finish("RKE 响应解密失败或格式错误")
            return true
        }
        return receive(body)
    }

    func expire() {
        guard waiting else { return }
        // 未确认有请求关联号，避免迟到响应被下一次动作接受。
        needsReconnect = true
        finish("RKE 挑战超时，响应缺失或已过期，请重新连接")
    }

    func reset() {
        needsReconnect = false
        if waiting { finish("RKE 连接已断开，挑战作废") }
    }

    @discardableResult
    func receive(_ body: Data) -> Bool {
        // reverse/DigitalKeySDK.java:1906-1944 确认 02/04、首项成功值和第二项随机数。
        // 未确认第二项 tag 与长度，可在初始化时指定。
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
            finish("RKE 挑战失败，状态异常或响应格式错误")
            return true
        }
        let rnd = fields[1].value
        log("RKE 随机数 " + rnd.hexString)
        guard seen.insert(rnd).inserted else {
            finish("RKE 拒绝认证或重复随机数")
            return true
        }
        guard let action = request.action else {
            finish("RKE 单独挑战完成，随机数已作废")
            return true
        }
        sending = true
        defer { sending = false }
        finish("RKE 挑战通过")
        do {
            try request.send(IccdCommands.rke(action: action, rnd: rnd))
            log("RKE 动作已发送")
        } catch { log("RKE 动作发送失败，随机数已作废") }
        return true
    }
}
