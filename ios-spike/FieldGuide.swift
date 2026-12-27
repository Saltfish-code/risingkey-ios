import Foundation

struct FieldGuide {
    enum Leg: String, CaseIterable {
        case near = "原位标定"
        case still = "锁屏静止对照"
        case out = "走远"
        case back = "返回车边"

        var mark: String? {
            switch self {
            case .out: return "已走到最远处"
            case .back: return "已回到车边"
            default: return nil
            }
        }

        var instruction: String {
            switch self {
            case .near: return "站在驾驶门外半米，面向车门。每轮用同一站位和朝向，保持亮屏静止 20 秒。"
            case .still: return "离同一车门 1–2 米。锁屏后原地不动 45 秒，再解锁回本页。"
            case .out: return "从驾驶门旁出发。锁屏后沿安全路线走约 10 米，站定至满 45 秒，解锁回本页点「已走到最远处」。"
            case .back: return "从刚才的最远处出发。锁屏后走回同一车门外半米，站定至满 45 秒，解锁回本页点「已回到车边」。"
            }
        }
    }

    enum Stage: Equatable { case ready, recording, review, done }
    private(set) var stage = Stage.ready
    private(set) var leg = Leg.near
    private(set) var pocket = false
    private(set) var started = Date.distantPast
    private(set) var background: Date?
    private(set) var returned: Date?
    private(set) var marked: Date?
    private(set) var issue: String?
    private(set) var reports: [String] = []
    private var secondCarry = false
    private var handMedian: Double?
    private var pocketMedian: Double?
    var nextCarry: String { pocket ? "手持" : "口袋" }

    var calibration: String? {
        if let handMedian, let pocketMedian {
            return String(format: "原位中位数 · 手持 %.1f dBm · 口袋 %.1f dBm · 口袋相对手持 %+.1f dB",
                          handMedian, pocketMedian, pocketMedian - handMedian)
        }
        guard let value = pocket ? pocketMedian : handMedian else { return nil }
        return carry + String(format: "原位中位数 %.1f dBm", value)
    }

    var number: Int { Leg.allCases.firstIndex(of: leg)! + 1 + (secondCarry ? 4 : 0) }
    var carry: String { pocket ? "口袋" : "手持" }
    var export: String {
        (["R7 实测 v1 · 时间 UTC · 仅观察，门锁待验证", "往返分段锁屏，标记为解锁后点按时间"] + reports).joined(separator: "\n")
    }

    mutating func choose(pocket: Bool) {
        guard number == 1, stage == .ready, reports.isEmpty else { return }
        self.pocket = pocket
    }

    mutating func start(_ now: Date) {
        guard stage == .ready else { return }
        started = now
        background = nil
        returned = nil
        marked = nil
        issue = nil
        stage = .recording
    }

    mutating func phase(active: Bool, at now: Date) {
        guard stage == .recording, leg != .near else { return }
        if !active && background == nil { background = now }
        if active && background != nil && returned == nil { returned = now }
    }

    func remaining(_ now: Date) -> Int {
        let duration = leg == .near ? 20 : (background != nil && returned == nil ? 45 : 6)
        return max(0, duration - max(0, Int(now.timeIntervalSince(returned ?? background ?? started))))
    }

    mutating func mark(_ now: Date) {
        guard stage == .recording || stage == .review, leg.mark != nil,
              let returned, marked == nil, now >= returned else { return }
        marked = now
        if stage == .review { appendMark() }
    }

    private mutating func appendMark() {
        if let marked, let title = leg.mark {
            reports[reports.count - 1] += "\n" + title + " " + marked.ISO8601Format()
        }
    }

    mutating func finish(_ row: Capture, target: UUID?, environment: String) {
        guard stage == .recording else { return }
        let signal = target.flatMap { row.buckets[$0] }
        if row.interrupted || row.truncated || row.trial != (leg == .near ? Trial.near : Trial.screen) {
            issue = "采集不完整。打开蓝牙并保持本页，重试本步。"
        } else if leg == .near {
            if !row.usable || signal?.median == nil {
                issue = pocket ? "口袋标定不足。确认目标，重试时保持亮屏，在同一口袋静止 20 秒，至少需要 5 个有效秒格。"
                               : "信号不足。确认目标，在同一门旁亮屏重试。"
            }
        } else if background == nil || row.secondsBefore < 6 {
            issue = "锁前检查不足。重试本步，亮屏等 6 秒，看到提示再锁屏。"
        } else if returned == nil || row.wallSeconds < 45 || row.wallSeconds > Capture.lockLimit {
            issue = "时长不符。等锁屏提示，锁屏满 45 秒后在 5 分钟内回到本页重试。"
        } else if row.secondsAfter < 6 {
            issue = "返回后复核不足。重试本步，解锁手机后保持本页亮屏 6 秒。"
        }
        let place = ["地库","室外","另一车库"].contains(environment) ? environment : "未记录"
        var lines = ["#\(number) \(place) · \(carry) · \(leg.rawValue) · \(row.mode.rawValue)",
                     "开始 " + started.ISO8601Format()]
        if let background { lines.append("后台 " + background.ISO8601Format()) }
        if let returned { lines.append("前台 " + returned.ISO8601Format()) }
        lines.append("时长 \(row.wallSeconds)s · 回调 \(row.total) · 目标 \(signal?.callbacks ?? 0)")
        if leg != .near { lines.append(FieldReport.diagnostic(row)) }
        lines.append("逐秒 dBm " + row.series(target))
        lines.append(FieldReport.interpret(row, target: target))
        if leg == .near {
            let value = issue == nil ? signal?.median : nil
            if pocket { pocketMedian = value } else { handMedian = value }
            if let calibration { lines.append(calibration) }
        }
        if let issue { lines.append(issue) }
        reports.append(lines.joined(separator: "\n"))
        appendMark()
        stage = .review
    }

    var canAdvance: Bool { stage == .review && issue == nil && (leg.mark == nil || marked != nil) }

    mutating func retry() {
        guard stage == .review else { return }
        stage = .ready
    }

    mutating func advance() {
        guard canAdvance else { return }
        stage = .ready
        switch leg {
        case .near: leg = .still
        case .still: leg = .out
        case .out: leg = .back
        case .back:
            if secondCarry { stage = .done }
            else { secondCarry = true; pocket.toggle(); leg = .near }
        }
    }
}

enum FieldReport {
    static func interpret(_ row: Capture, target: UUID?) -> String {
        var facts = [String]()
        if row.interrupted || row.truncated { facts.append("采集不完整") }
        if row.total == 0 { facts.append("未记录任何蓝牙回调") }
        if let target {
            if let signal = row.buckets[target], signal.callbacks > 0 {
                facts.append("目标回调 \(signal.callbacks) 次，有效信号 \(signal.samples.count) 个秒格")
                if signal.median == nil { facts.append("不足 5 个秒格，无法计算中位数") }
            } else if row.truncated {
                facts.append("设备记录超限，目标回调情况未知")
            } else if row.total > 0 {
                facts.append("有其他广播回调，未记录目标回调")
            }
        } else {
            facts.append("未选目标，无法判断目标信号")
        }
        if row.total > 0 && row.missingSegments {
            facts.append("至少一个完整的 15 秒段内未记录任何回调")
        }
        return "观察：" + facts.joined(separator: "，") +
            "\n原因未定：单轮无法判断车辆是否停播、系统是否限制回调或官方钥匙是否干扰。请在相同条件下复测。"
    }

    static func diagnostic(_ row: Capture) -> String {
        // Exclude parking proximity and location bins from both report types.
        var bluetooth = row
        bluetooth.paired = false
        return bluetooth.diagnostic
    }

    // Older archives mix measurements with arbitrary, timestamped application logs.
    // Accept only complete measurement lines, including when reading history.
    static func calibration(_ raw: String) -> String {
        let signal = #"(?:-?[0-9]{1,3} dBm|信号未知)"#
        let patterns = [
            #"目标回调 [0-9]{1,9} 次，后台 [0-9]{1,9} 次，已结束的后台时段合计 [0-9]{1,9} 秒"#,
            #"(?:0\.5|3|10) 米 · [0-9]{1,2}/20 秒有读数 · (?:样本不足，建议重测|中位数 -?[0-9]{1,3}\.[05] dBm)"#,
            #"逐秒 dBm（– 表示无读数） (?:-?[0-9]{1,3}|–)(?:,(?:-?[0-9]{1,3}|–)){19}"#,
            #"靠近 ≥ -?[0-9]{1,3}\.[0-9] · 远离 ≤ -?[0-9]{1,3}\.[0-9] dBm"#,
            #"秒/前后台/信号 [0-9]{1,9}/[前后]/"# + signal + #"(?: [0-9]{1,9}/[前后]/"# + signal + ")*"
        ]
        let pattern = #"\A(?:"# + patterns.joined(separator: "|") + #")\z"#
        let measurements = raw.components(separatedBy: .newlines).filter { line in
            line.range(of: pattern, options: .regularExpression) != nil
        }
        return (["无感验证 · 蓝牙信号"] + measurements).joined(separator: "\n")
    }
}
