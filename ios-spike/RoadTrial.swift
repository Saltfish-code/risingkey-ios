import Foundation

// Local observation only. No BLE writes, credentials or control callbacks.
struct RoadTrial {
    let id = UUID()
    let target: UUID
    let band: SignalBand
    let calibrated: Bool
    var system: [String] = []
    var steps = "计步未开启"
    var motion = ""
    var baseline = 0
    var after = 0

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
        var detector = Approach()
        var events: [String] = []
        var prior: Int?
        var gap = false
        var moved = false
        var lastEvent = -30
        for t in samples.keys.sorted() {
            if let prior, t - prior >= 15 { gap = true }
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
        if gap { events.append("目标间隔达 15 秒，已重置方向") }
        if let prior, row.seconds - prior >= 15 { events.append("末段失联，当前方向未知") }
        return events.joined(separator: "，")
    }

    func report(_ row: Capture) -> String {
        let values = row.buckets[target]?.samples ?? [:]
        let trace = values.keys.sorted().compactMap { t -> String? in
            guard let value = values[t] else { return nil }
            return "+\(t)s \(value)"
        }
        return ["自动实测 · " + (calibrated ? "本次标定" : "地库手持参考") + " · " + band.summary,
                "目标锁前 \(baseline) 次，回前台 \(after) 次 · 后台有效 \(values.count) 个秒格",
                "目标 dBm（后台起算）" + trace.joined(separator: "，"),
                "系统按服务查询同标识（未见不代表断开）" + (system.isEmpty ? "未查询" : system.joined(separator: "，")),
                steps, motion, verdict(row),
                "仅模拟。官方钥匙认证、车锁及把手状态未知，未发车控请求。"]
            .filter { !$0.isEmpty }.joined(separator: "\n")
    }
}
