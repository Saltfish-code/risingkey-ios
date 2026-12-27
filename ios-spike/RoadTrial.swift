import Foundation

// Local observation only. No BLE writes, credentials or control callbacks.
enum DoorObservation: String, CaseIterable {
    case unknown = "未核实"
    case touch = "靠近未弹出，触碰可解锁"
    case extended = "未触碰已弹出"
    case noResponse = "未弹出，触碰也无反应"
}

struct RoadTrial {
    var decisions: [String] = []
    var context = "环境未标记"
    var doors = DoorObservation.unknown
    let id = UUID()
    let target: UUID
    let band: SignalBand
    let calibrated: Bool
    var system: [String] = []
    var steps = "计步未开启"
    var motion = ""
    var baseline = 0
    var after = 0
    private(set) var live = LiveSignal()
    var foregroundAt: Double?

    mutating func receive(_ id: UUID, rssi: Int, elapsed: Double) {
        guard id == target, foregroundAt == nil else { return }
        live.receive(rssi, elapsed: elapsed, band: band)
    }

    func liveSummary(_ row: Capture) -> String {
        let prefix = "后台实时模拟 · "
        guard !row.interrupted, !row.truncated, row.seconds >= 30 else { return prefix + "样本不完整，不判定" }
        guard !live.events.isEmpty else { return prefix + "未形成远近转换" }
        return prefix + live.events.map { event in
            var result = String(format: "+%.2fs ", event.time) + event.title
            if let foregroundAt, foregroundAt >= event.time {
                let lead = foregroundAt - event.time
                result += String(format: "（回前台前 %.2f 秒", lead)
                result += lead < 2 ? "，临近切换，无法确认亮屏前触发）" : "）"
            }
            return result
        }.joined(separator: "，")
    }

    static func garageBand() -> SignalBand {
        // Hand-held reference medians, not a universal distance model.
        SignalBand(nearMedian: -62, middleMedian: -73)
    }

    func verdict(_ row: Capture) -> String {
        guard !row.interrupted else { return "已中断，不判定" }
        guard !row.truncated else { return "设备记录超限，不判定" }
        guard row.seconds >= 30 else { return "后台不足 30 秒，不判定" }
        guard let samples = row.buckets[target]?.samples, !samples.isEmpty else {
            return row.total == 0 ? "扫描范围内未收到广播" : "未收到目标有效信号"
        }
        return replay(samples, duration: row.seconds, using: band)
    }

    private func replay(_ samples: [Int: Int], duration: Int, using band: SignalBand) -> String {
        var detector = Approach()
        var events: [String] = []
        var prior: Int?
        var gap = false
        var moved = false
        var lastEvent = -30
        for t in samples.keys.sorted() {
            if let prior, t - prior >= 15 { gap = true; events.append("+\(t)s 中断后重置方向") }
            prior = t
            guard let rssi = samples[t], let event = detector.observe(rssi, at: Double(t), band: band) else { continue }
            let transition = event == .arrived || event == .departed
            if transition && t - lastEvent < 30 {
                events.append("+\(t)s 冷却中")
                continue
            }
            if transition { moved = true; lastEvent = t }
            let label = event == .arrived ? "模拟解锁候选" : (event == .departed ? "模拟落锁候选" : event.rawValue)
            events.append("+\(t)s " + label)
        }
        if !moved { events.append("未触发模拟：未连续确认远近转换") }
        if gap && !moved { events.append("目标间隔达 15 秒，已重置方向") }
        if let prior, duration - prior >= 15 { events.append("末段失联，当前方向未知") }
        return events.joined(separator: "，")
    }

    func thresholdComparison(_ row: Capture) -> String {
        guard !row.interrupted, !row.truncated, row.seconds >= 30,
              let samples = row.buckets[target]?.samples, !samples.isEmpty else { return "" }
        return [-3, 3].map { offset in
            let shifted = SignalBand(replaying: band, offset: Double(offset))
            let delta = String(format: "%+d", offset)
            return "仅回放 · 双阈值 \(delta) dB · " + shifted.summary + " · " +
                replay(samples, duration: row.seconds, using: shifted)
        }.joined(separator: "\n")
    }

    func report(_ row: Capture) -> String {
        let values = row.buckets[target]?.samples ?? [:]
        let trace = values.keys.sorted().compactMap { t -> String? in
            guard let value = values[t] else { return nil }
            return "+\(t)s \(value)"
        }
        return ["本轮设置 · " + context, "车门实况（手动标记）· " + doors.rawValue, "自动实测 · " + (calibrated ? "本次标定" : "地库手持参考") + " · " + band.summary,
                "目标锁前 \(baseline) 次，回前台 \(after) 次 · 后台有效 \(values.count) 个秒格",
                "目标 dBm（后台起算）" + trace.joined(separator: "，"),
                "系统按服务查询同标识（未见不代表断开）" + (system.isEmpty ? "未查询" : system.joined(separator: "，")),
                steps, motion, liveSummary(row), decisions.joined(separator: "，"), "事后回放 · " + verdict(row),
                thresholdComparison(row),
                "仅模拟。未读取官方认证或车锁状态，未发车控请求。"]
            .filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

// Called synchronously from didDiscover. No network, key or command access.
struct LiveSignal {
    struct Candidate {
        let time: Double
        let action: EntryRequest.Action
        var title: String { action == .unlock ? "模拟解锁候选" : "模拟落锁候选" }
    }
    private var detector = Approach()
    private var lastSlot = -1
    private var previous: Double?
    private var cooldownUntil = 0.0
    private(set) var events: [Candidate] = []

    mutating func receive(_ value: Int, elapsed: Double, band: SignalBand) {
        guard elapsed >= 0, elapsed < Double(Capture.lockLimit),
              Int(elapsed) > lastSlot, (-127...20).contains(value) else { return }
        let slot = Int(elapsed)
        if let previous, elapsed - previous >= 15 { detector = Approach() }
        previous = elapsed
        lastSlot = slot
        guard let event = detector.observe(value, at: Double(slot), band: band),
              event == .arrived || event == .departed, elapsed >= cooldownUntil else { return }
        cooldownUntil = elapsed + 30
        events.append(Candidate(time: elapsed, action: event == .arrived ? .unlock : .lock))
    }
}
