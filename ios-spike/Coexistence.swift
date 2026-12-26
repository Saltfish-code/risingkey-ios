import Foundation

enum KeyMode: String, CaseIterable {
    case connected = "A 已连接"
    case disconnected = "B 已断开"
    case unknown = "状态不明"
}

enum Trial: String, CaseIterable {
    case near = "0.5 米"
    case middle = "3 米"
    case far = "10 米"
    case screen = "锁屏往返"
}

struct Observation {
    var serviceSeen = false
    var callbacks = 0
    var named = 0
    var samples: [Int: Int] = [:]

    mutating func add(_ rssi: Int, second: Int, named hasName: Bool) {
        callbacks += 1
        if hasName { named += 1 }
        if (-127...20).contains(rssi), samples[second] == nil { samples[second] = rssi }
    }

    var median: Double? {
        let values = samples.values.sorted()
        guard values.count >= 5 else { return nil }
        return Double(values[(values.count - 1) / 2] + values[values.count / 2]) / 2
    }
}

struct Capture {
    let mode: KeyMode
    let trial: Trial
    static let lockLimit = 300
    var road: RoadTrial?
    var paired = false
    var positioning = LocationCounts()
    var filtered = false
    var filterCount = 0
    var withService = 0
    var pulse = [Int](repeating: 0, count: lockLimit / 15)
    var lastPulse: Int?
    mutating func markExecution(_ elapsed: TimeInterval) {
        guard elapsed >= 0, elapsed < Double(Self.lockLimit) else { return }
        lastPulse = Int(elapsed)
        pulse[Int(elapsed)/15] += 1
    }
    var strategy: String {
        if paired { return "步行定位 + 蓝牙" }
        if road != nil { return filtered ? "自动实测 · 目标服务（\(filterCount) 个）" : "自动实测 · 全量扫描" }
        return filtered ? "指定服务（\(filterCount) 个）" : "全量扫描"
    }
    // Keep duration rounded down for eligibility, but include the last partial second in reports.
    private var reportSlots: Int {
        let last = lastCallback.map { Int($0) + 1 } ?? 0
        return min(Self.lockLimit, max(seconds, last))
    }
    var seconds = 0
    var wallSeconds = 0
    var firstCallback: TimeInterval?
    var lastCallback: TimeInterval?
    private(set) var largestGap: TimeInterval = 0
    var timing: String {
        guard let firstCallback, let lastCallback else { return "没有后台回调" }
        let gap = max(firstCallback, largestGap, max(0, Double(seconds) - lastCallback))
        return String(format: "首条 %.1fs · 末条 %.1fs · 最长空窗约 %.1fs", firstCallback, lastCallback, gap)
    }
    var before = 0
    var after = 0
    var secondsBefore = 0
    var secondsAfter = 0
    var perSecond = [Int](repeating: 0, count: lockLimit)

    var missingSegments: Bool {
        guard trial == .screen else { return false }
        let complete = min(Self.lockLimit, seconds) / 15
        return (0..<complete).contains { i in
            perSecond[(i*15)..<(i*15+15)].allSatisfy { $0 == 0 }
        }
    }

    var usable: Bool {
        !interrupted && !truncated && seconds >= (trial == .screen ? 30 : 20) &&
            (trial != .screen || (total > 0 && !missingSegments))
    }

    var diagnostic: String {
        guard trial == .screen else { return "" }
        let range = 0..<reportSlots
        let bins = stride(from: 0, to: range.count, by: 15).map { i in
            String(perSecond[i..<min(i+15,range.count)].reduce(0,+))
        }
        let n = perSecond[range].filter { $0 > 0 }.count
        let control = "锁前 \(secondsBefore)s/\(before) 次 · 实际后台 \(wallSeconds)s · 回前台 \(secondsAfter)s/\(after) 次"
        let samples = pulse.prefix((range.count + 14)/15).map(String.init).joined(separator: ",")
        let exec = lastPulse.map { "\($0)s" } ?? "无"
        let main = "主线程定时采样（每 15 秒）[" + samples + "]，最后执行 " + exec
        let received = "每 15 秒回调（末段可能不足）[" + bins.joined(separator: ",") + "]，有回调 \(n)/\(range.count) 个秒格（含有回调的末尾不足一秒）"
        return ([strategy, control, timing, received, main] + (paired ? [positioning.summary(seconds)] : [])).joined(separator: "\n")
    }
    var total = 0
    var unnamed = 0
    var buckets: [UUID: Observation] = [:]
    var truncated = false
    var interrupted = false

    mutating func add(_ id: UUID, name: String?, rssi: Int, elapsed: TimeInterval, hasService: Bool = false) {
        let limit = trial == .screen ? Self.lockLimit : 20
        guard elapsed >= 0, elapsed < Double(limit) else { return }
        total += 1
        if hasService { withService += 1 }
        if firstCallback == nil { firstCallback = elapsed }
        if let lastCallback { largestGap = max(largestGap, elapsed - lastCallback) }
        lastCallback = elapsed
        perSecond[Int(elapsed)] += 1
        let named = !(name ?? "").isEmpty
        if !named { unnamed += 1 }
        guard buckets[id] != nil || buckets.count < 250 else { truncated = true; return }
        if hasService { buckets[id, default: Observation()].serviceSeen = true }
        buckets[id, default: Observation()].add(rssi, second: Int(elapsed), named: named)
    }

    func summary(_ target: UUID?) -> String {
        var s = "\(mode.rawValue) · \(trial.rawValue) · \(seconds) 秒 · 共 \(total) 次，匿名 \(unnamed)"
        s += " · 带服务列表 \(withService) 次"
        if interrupted { s += " · 中断" }
        if truncated { s += " · 设备数超限" }
        if trial == .screen && total == 0 { s += " · 后台无回调，需排查" }
        else if missingSegments { s += " · 存在整段无回调" }
        if trial == .screen && seconds < 30 { s += " · 后台不足 30 秒" }
        guard let target else { return s + " · 未选目标" }
        guard let value = buckets[target] else { return s + " · 未观测到同一设备标识" }
        s += " · 同标识 \(value.callbacks) 次，带名称 \(value.named) 次"
        s += value.serviceSeen ? " · 目标含服务列表" : " · 目标未见服务列表"
        if trial == .screen, let first = value.samples.keys.min(), let last = value.samples.keys.max() {
            let ordered = value.samples.keys.sorted()
            var previous = first
            var events = ["首次 +\(first)s"]
            for t in ordered.dropFirst() {
                if t - previous > 15 { events.append("恢复 +\(t)s（缺 \(t - previous - 1) 秒）") }
                previous = t
            }
            events.append("末次 +\(last)s")
            s += "\n目标有效信号（从进入后台起）" + events.joined(separator: "，")
        }
        if let median = value.median { s += " · 中位 \(median) dBm" }
        else { s += " · 有效读数不足 5 秒" }
        return s
    }

    func series(_ target: UUID?) -> String {
        guard let target, let value = buckets[target] else { return "" }
        return (0..<reportSlots).map { value.samples[$0].map(String.init) ?? "–" }.joined(separator: ",")
    }
}

struct Visit {
    var rows: [Capture] = []
    var target: UUID?
    var skipped = false

    func usable(_ mode: KeyMode, _ trial: Trial) -> Capture? {
        let latest = rows.last { $0.mode == mode && $0.trial == trial && !$0.filtered && !$0.paired && $0.road == nil }
        guard latest?.usable == true else { return nil }
        return latest
    }

    func quality(_ mode: KeyMode) -> String {
        let missing = Trial.allCases.filter { usable(mode, $0) == nil }.map { $0 == .screen ? "普通锁屏往返（步行联测单列）" : $0.rawValue }
        if !missing.isEmpty { return "缺有效记录：" + missing.joined(separator: "、") }
        guard let target else { return "时段已录，仍需确认目标" }
        let weak = [Trial.near, .middle, .far].filter {
            usable(mode, $0)?.buckets[target]?.median == nil
        }
        if !weak.isEmpty { return "样本少：" + weak.map { $0.rawValue }.joined(separator: "、") }
        return "三档有效，已录后台时段"
    }

    func thresholds(_ mode: KeyMode) -> SignalBand? {
        guard let target else { return nil }
        var data: [String: SignalSample] = [:]
        for trial in [Trial.near, .middle, .far] {
            guard let obs = usable(mode, trial)?.buckets[target] else { continue }
            var sample = SignalSample(position: trial.rawValue, start: 0)
            for (index, value) in obs.samples { sample.add(value, at: Double(index)) }
            data[trial.rawValue] = sample
        }
        return SignalBand(data)
    }

    func replay(_ mode: KeyMode) -> String {
        guard let target else { return "未选目标，未回放" }
        guard let band = thresholds(mode) else { return "无法区分远近，请检查近、中档样本和信号趋势" }
        guard let row = usable(mode, .screen) else { return band.summary + " · 缺有效普通锁屏记录" }
        guard let obs = row.buckets[target] else { return band.summary + " · 后台无同标识回调" }
        var route = Approach()
        var changes: [String] = []
        for t in obs.samples.keys.sorted() {
            if let value = obs.samples[t], let event = route.observe(value, at: Double(t), band: band) {
                changes.append("\(t)s " + event.rawValue)
            }
        }
        return band.summary + " · " + (changes.isEmpty ? "未捕获稳定变化" : changes.joined(separator: "，"))
    }

    var comparison: String {
        guard let target else { return "待选目标。可先录 A，等 B 组看见车名后补选。" }
        guard let a = usable(.connected, .near), let b = usable(.disconnected, .near) else {
            return skipped ? "B 未测，保留现有记录。" : "同一位置各录一轮 0.5 米才能比较。"
        }
        guard a.total > 0 && b.total > 0 else { return "有一组未收到任何广播，请检查权限并复测。" }
        let x = a.buckets[target]?.callbacks ?? 0
        let y = b.buckets[target]?.callbacks ?? 0
        return "同一标识近处回调 A \(x) 次 / B \(y) 次。零次也可能是设备标识变化。"
    }
}
