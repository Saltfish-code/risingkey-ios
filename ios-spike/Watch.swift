import Foundation

/// Passive observation only. It has no BLE transport or command API.
struct Watch {
    enum Hold: String, CaseIterable {
        case normal = "正常", cabin = "已在车内", parked = "家中 / 常驻区", manual = "手动暂停"
    }

    let band: SignalBand
    let began: TimeInterval
    private(set) var hold = Hold.normal
    private(set) var approaches = 0
    private(set) var departures = 0
    private(set) var interruptions = 0
    private(set) var received = 0
    private(set) var backgroundCount = 0
    private(set) var maxGap: TimeInterval = 0
    private(set) var last: TimeInterval?
    private(set) var lastSignal: Int?
    private(set) var route: Approach
    private let initialRoute: Approach
    private let cooldown: TimeInterval
    private(set) var reminder: UUID?
    private var lastArrival: TimeInterval?
    private var lastDeparture: TimeInterval?

    init(band: SignalBand, now: TimeInterval, nearCount: Int = 3, farCount: Int = 4, cooldown: TimeInterval = 30) {
        let route = Approach(nearCount: nearCount, farCount: farCount)
        initialRoute = route
        self.route = route
        self.cooldown = max(0, cooldown)
        self.band = band
        began = now
    }

    var zone: String {
        if hold != .normal { return hold.rawValue }
        return route.zone.rawValue
    }

    mutating func suspend(_ reason: Hold) {
        hold = reason
        clear()
    }

    mutating func clear() {
        route = initialRoute
        reminder = nil
        last = nil
        lastSignal = nil
    }

    @discardableResult
    mutating func expire(at now: TimeInterval) -> Bool {
        guard let last, now - last >= 15 || now < last else { return false }
        maxGap = max(maxGap, now - last)
        interruptions += 1
        clear()
        return true
    }

    mutating func observe(_ value: Int, at now: TimeInterval, background: Bool) -> String? {
        guard hold == .normal else { return nil }
        let expired = expire(at: now)
        guard (-127...20).contains(value) else { return expired ? "信号过期" : nil }
        if let last { maxGap = max(maxGap, now - last) }
        last = now
        lastSignal = value
        received += 1
        if background { backgroundCount += 1 }
        guard let event = route.observe(value, at: now, band: band) else {
            return expired ? "断流后重新观察" : nil
        }
        switch event {
        case .arrived:
            if let t = lastArrival, now - t < cooldown { return "冷却内重复靠近，未计入" }
            lastArrival = now
            approaches += 1
            reminder = UUID()
        case .departed:
            reminder = nil
            if let t = lastDeparture, now - t < cooldown { return "冷却内重复远离，未计入" }
            lastDeparture = now
            departures += 1
        default: break
        }
        return event.rawValue
    }

    // A decision can only open the disconnected preview for this specific arrival.
    mutating func respond(to id: UUID, confirm: Bool, at now: TimeInterval) -> Bool {
        guard reminder == id else { return false }
        reminder = nil
        guard confirm, hold == .normal, route.zone == .near, let last else { return false }
        return now >= last && now - last < 15
    }

    func summary(at now: TimeInterval) -> String {
        "观察时段 \(max(0, Int(now - began))) 秒（含暂停） · 有效回调 \(received) 次，后台 \(backgroundCount) 次 · 靠近 \(approaches) 次，远离 \(departures) 次 · 断流 \(interruptions) 次 · 最大已观测间隔 \(Int(maxGap)) 秒"
    }
}
