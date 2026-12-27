import Foundation

/// RSSI 只用于观察趋势，不能作为身份、车门状态或操作授权。
struct SignalBand: Codable, Equatable {
    let enter: Double
    let leave: Double

    init(nearMedian: Double, middleMedian: Double) {
        enter = middleMedian + (nearMedian - middleMedian) * 0.65
        leave = middleMedian + (nearMedian - middleMedian) * 0.20
    }

    init?(_ samples: [String: SignalSample]) {
        let readings = SignalSample.positions.map { samples[$0]?.median }
        guard let near = readings[0], let middle = readings[1],
              near - middle >= 6 else { return nil }
        if let far = readings[2], far >= middle { return nil }
        self.init(nearMedian: near, middleMedian: middle)
    }

    init(replaying reference: SignalBand, offset: Double) {
        enter = reference.enter + offset
        leave = reference.leave + offset
    }

    var summary: String {
        String(format: "靠近 ≥ %.1f · 远离 ≤ %.1f dBm", enter, leave)
    }
}

struct Approach {
    enum Zone: String {
        case unknown = "等待稳定信号", near = "持续靠近", far = "持续远离"
    }
    enum Event: String {
        case near = "首次确认近处", far = "确认远处", arrived = "由远到近", departed = "由近到远"
    }

    private let nearCount: Int
    private let farCount: Int

    init(nearCount: Int = 3, farCount: Int = 4) {
        self.nearCount = max(1, nearCount)
        self.farCount = max(1, farCount)
    }

    private(set) var zone = Zone.unknown
    private var window: [Int] = []
    private var previous: TimeInterval?
    private var streak = 0
    private var pending = Zone.unknown

    mutating func observe(_ rssi: Int, at now: TimeInterval, band: SignalBand) -> Event? {
        guard (-127...20).contains(rssi) else { return nil }
        if let previous {
            let gap = now - previous
            if gap < 0 || gap >= 15 { self = Approach(nearCount: nearCount, farCount: farCount) }
            else if gap < 0.8 { return nil }
            else if gap > 4 { window = []; streak = 0 }
        }
        previous = now
        window = Array((window + [rssi]).suffix(3))
        guard window.count == 3 else { return nil }
        let median = Double(window.sorted()[1])
        let next: Zone = median >= band.enter ? .near : (median <= band.leave ? .far : .unknown)
        guard next != .unknown, next != zone else { streak = 0; return nil }
        streak = pending == next ? streak + 1 : 1
        pending = next
        guard streak >= (next == .near ? nearCount : farCount) else { return nil }
        let old = zone
        zone = next
        streak = 0
        if next == .near { return old == .far ? .arrived : .near }
        return old == .near ? .departed : .far
    }
}

struct ProbeGate {
    private(set) var armed = false
    mutating func set(_ enabled: Bool) { armed = enabled }
    mutating func consume(_ event: Approach.Event) -> Bool {
        guard armed, event == .arrived else { return false }
        armed = false
        return true
    }
}
