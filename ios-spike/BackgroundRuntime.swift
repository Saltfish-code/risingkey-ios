import Foundation

/// 0.96：独立后台运行记录器（纯逻辑，不依赖 UIKit / CoreBluetooth，离线可测）。
/// 只记录固定 token 与数值（不写账号、VIN、设备 UUID、密钥或原始报文），本地滚动保留最近 48 小时。
struct BackgroundRuntimeEvent: Codable, Equatable {
    var t: TimeInterval
    var kind: String
    var detail: String
    var planned: TimeInterval?
}

struct BackgroundRuntimeReport: Equatable {
    var eventCount: Int
    var bootCount: Int
    var backgroundSeconds: TimeInterval
    var longestBackgroundGap: TimeInterval
    var timerDelaySeconds: TimeInterval
    var restoreCount: Int
    var liveActivityFailures: Int
    var memoryWarnings: Int
    var lowPowerMode: Bool
    var lastEventAge: TimeInterval?
    var diagnosis: String

    func text(version: String, build: String, shortCommit: String, generatedAt: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        func duration(_ seconds: TimeInterval) -> String {
            let total = max(0, Int(seconds.rounded()))
            if total >= 3600 {
                let secondsPart = total % 60
                return secondsPart > 0
                    ? "\(total / 3600)小时\((total % 3600) / 60)分\(secondsPart)秒"
                    : "\(total / 3600)小时\((total % 3600) / 60)分"
            }
            if total >= 60 { return "\(total / 60)分\(total % 60)秒" }
            return "\(total)秒"
        }
        var lines: [String] = []
        lines.append("后台运行报告")
        lines.append("生成时间: \(formatter.string(from: generatedAt))")
        lines.append("版本: \(version) (\(build)) \(shortCommit)")
        lines.append("记录事件: \(eventCount) 条（滚动保留最近 48 小时）")
        lines.append("进程启动: \(bootCount) 次")
        lines.append("后台时长: \(duration(backgroundSeconds))")
        lines.append("最长执行空窗: \(duration(longestBackgroundGap))")
        lines.append("定时/重试延迟: \(timerDelaySeconds > 0 ? duration(timerDelaySeconds) : "未观测到")")
        lines.append("系统恢复事件: \(restoreCount) 次")
        lines.append("实时活动失败: \(liveActivityFailures) 次")
        lines.append("内存警告: \(memoryWarnings) 次")
        lines.append("低电量模式: \(lowPowerMode ? "开启" : "关闭")")
        if let lastEventAge {
            lines.append("最近事件: \(duration(lastEventAge))前")
        } else {
            lines.append("最近事件: 无记录")
        }
        lines.append("诊断: \(diagnosis)")
        return lines.joined(separator: "\n")
    }
}

struct BackgroundRuntimeLog {
    static let retention: TimeInterval = 48 * 3600
    static let maxEvents = 1600

    private(set) var events: [BackgroundRuntimeEvent]

    init(events: [BackgroundRuntimeEvent] = []) {
        self.events = events.sorted { $0.t < $1.t }
    }

    mutating func record(_ kind: String, detail: String = "", plannedDelay: TimeInterval? = nil,
                         at now: TimeInterval) {
        events.append(BackgroundRuntimeEvent(t: now, kind: kind, detail: detail, planned: plannedDelay))
        prune(now: now)
    }

    mutating func prune(now: TimeInterval) {
        let cutoff = now - Self.retention
        events.removeAll { $0.t < cutoff || $0.t > now + 300 }
        if events.count > Self.maxEvents {
            events.removeFirst(events.count - Self.maxEvents)
        }
    }

    func report(now: TimeInterval, lowPowerMode: Bool) -> BackgroundRuntimeReport {
        let sorted = events.sorted { $0.t < $1.t }
        var inBackground = false
        var backgroundStart: TimeInterval?
        var backgroundSeconds: TimeInterval = 0
        var longestGap: TimeInterval = 0
        var timerDelay: TimeInterval = 0
        var previous: BackgroundRuntimeEvent?
        var previousWasBackground = false

        for event in sorted {
            if previousWasBackground, let previous {
                let gap = max(0, event.t - previous.t)
                longestGap = max(longestGap, gap)
                if let planned = previous.planned, gap > planned + 1 {
                    timerDelay = max(timerDelay, gap - planned)
                }
            }
            if event.kind == "scene" {
                if event.detail == "background" {
                    if !inBackground {
                        inBackground = true
                        backgroundStart = event.t
                    }
                } else if event.detail == "active" {
                    if inBackground, let start = backgroundStart {
                        backgroundSeconds += max(0, event.t - start)
                    }
                    inBackground = false
                    backgroundStart = nil
                }
            }
            previous = event
            previousWasBackground = inBackground
        }
        if inBackground, let start = backgroundStart {
            let tail = max(0, now - start)
            backgroundSeconds += tail
            if let last = sorted.last {
                let gap = max(0, now - last.t)
                longestGap = max(longestGap, gap)
                if let planned = last.planned, gap > planned + 1 {
                    timerDelay = max(timerDelay, gap - planned)
                }
            }
        }

        let bootCount = sorted.filter { $0.kind == "boot" }.count
        let restoreCount = sorted.filter { $0.kind == "restore" }.count
        let liveFailures = sorted.filter { $0.kind == "liveActivityFailed" }.count
        let memoryWarnings = sorted.filter { $0.kind == "memoryWarning" }.count
        let lastAge = sorted.last.map { max(0, now - $0.t) }

        var findings: [String] = []
        if timerDelay >= 10 || longestGap >= 120 {
            findings.append("检测到后台任务长时间未执行/执行空窗，具体挂起原因待结合 LIFECYCLE 核实")
        }
        if liveFailures > 0 {
            findings.append("实时活动失败 \(liveFailures) 次，详见事件记录")
        }
        if bootCount > 1 {
            findings.append("观测到进程重新启动 \(bootCount - 1) 次")
        }
        let diagnosis = findings.isEmpty ? "未发现明显后台执行空窗" : findings.joined(separator: "；")
        return BackgroundRuntimeReport(eventCount: sorted.count, bootCount: bootCount,
                                       backgroundSeconds: backgroundSeconds,
                                       longestBackgroundGap: longestGap,
                                       timerDelaySeconds: timerDelay,
                                       restoreCount: restoreCount,
                                       liveActivityFailures: liveFailures,
                                       memoryWarnings: memoryWarnings,
                                       lowPowerMode: lowPowerMode,
                                       lastEventAge: lastAge,
                                       diagnosis: diagnosis)
    }

    func eventsText(now: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM-dd HH:mm:ss"
        let sorted = events.sorted { $0.t < $1.t }
        if sorted.isEmpty { return "暂无后台运行记录" }
        return sorted.map { event in
            let date = Date(timeIntervalSince1970: event.t)
            var line = "\(formatter.string(from: date)) [\(event.kind)]"
            if !event.detail.isEmpty { line += " \(event.detail)" }
            if let planned = event.planned { line += " planned=\(Int(planned))s" }
            return line
        }.joined(separator: "\n")
    }
}
