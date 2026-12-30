import Foundation

/// 0.97：独立后台运行记录器（纯逻辑，不依赖 UIKit / CoreBluetooth，离线可测）。
/// 只记录固定 token 与数值（不写账号、VIN、设备 UUID、密钥或原始报文），本地滚动保留最近 48 小时。
/// E39/E40：把“事件间隔”与“已确认的任务延迟”分开；重试计划按任务独立记录计划/实际/状态/原因。
struct BackgroundRuntimeEvent: Codable, Equatable {
    var t: TimeInterval
    var kind: String
    var detail: String
    var planned: TimeInterval?
}

struct BackgroundRuntimeTask: Codable, Equatable {
    var id: Int
    var kind: String
    var createdAt: TimeInterval
    var plannedAt: TimeInterval
    var completedAt: TimeInterval?
    var outcome: String?
    var reason: String?
}

struct BackgroundRuntimeSnapshot: Codable, Equatable {
    var events: [BackgroundRuntimeEvent]
    var tasks: [BackgroundRuntimeTask]
}

struct BackgroundRuntimeReport: Equatable {
    var eventCount: Int
    var bootCount: Int
    var backgroundSeconds: TimeInterval
    var eventGapSeconds: TimeInterval
    var confirmedTaskDelaySeconds: TimeInterval
    var retryTaskCount: Int
    var retryExecutedCount: Int
    var retryOverdueCount: Int
    var retryCancelledCount: Int
    var restoreCount: Int
    var restoreStartedCount: Int
    var restoreCompleteCount: Int
    var restoreInterruptedCount: Int
    var restoreFailedCount: Int
    var liveActivityFailures: Int
    var memoryWarnings: Int
    var lowPowerMode: Bool
    var lastBluetoothCallbackAge: TimeInterval?
    var lastEventAge: TimeInterval?
    var diagnosis: String

    func text(version: String, build: String, shortCommit: String, generatedAt: Date,
              runID: String = "") -> String {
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
        if !runID.isEmpty { lines.append("本次运行: \(runID)") }
        lines.append("记录事件: \(eventCount) 条（滚动保留最近 48 小时）")
        lines.append("进程启动: \(bootCount) 次")
        lines.append("后台时长: \(duration(backgroundSeconds))")
        lines.append("最长事件间隔（仅参考）: \(duration(eventGapSeconds))")
        lines.append("已确认任务延迟: \(confirmedTaskDelaySeconds > 0 ? duration(confirmedTaskDelaySeconds) : "未确认到延迟")")
        lines.append("重试计划: \(retryTaskCount) 次（执行 \(retryExecutedCount) / 逾期 \(retryOverdueCount) / 取消 \(retryCancelledCount)）")
        lines.append("系统恢复: 事件 \(restoreCount) 次（开始 \(restoreStartedCount) / 完成 \(restoreCompleteCount) / 中断 \(restoreInterruptedCount) / 失败 \(restoreFailedCount)）")
        lines.append("实时活动失败: \(liveActivityFailures) 次")
        lines.append("内存警告: \(memoryWarnings) 次")
        lines.append("低电量模式: \(lowPowerMode ? "开启" : "关闭")")
        lines.append("最近蓝牙回调: \(lastBluetoothCallbackAge.map { duration($0) + "前" } ?? "无记录")")
        lines.append("最近应用事件: \(lastEventAge.map { duration($0) + "前" } ?? "无记录")")
        lines.append("诊断: \(diagnosis)")
        return lines.joined(separator: "\n")
    }
}

struct BackgroundRuntimeLog {
    static let retention: TimeInterval = 48 * 3600
    static let maxEvents = 1600
    static let maxTasks = 240
    private static let callbackKinds: Set<String> = ["callback", "link", "linkLost", "restore", "ready"]

    private(set) var events: [BackgroundRuntimeEvent]
    private(set) var tasks: [BackgroundRuntimeTask]
    private var nextTaskID: Int

    init(events: [BackgroundRuntimeEvent] = [], tasks: [BackgroundRuntimeTask] = []) {
        self.events = events.sorted { $0.t < $1.t }
        self.tasks = tasks.sorted { $0.plannedAt < $1.plannedAt }
        self.nextTaskID = tasks.map(\.id).max() ?? 0
    }

    var snapshot: BackgroundRuntimeSnapshot {
        BackgroundRuntimeSnapshot(events: events, tasks: tasks)
    }

    mutating func record(_ kind: String, detail: String = "", plannedDelay: TimeInterval? = nil,
                         at now: TimeInterval) {
        events.append(BackgroundRuntimeEvent(t: now, kind: kind, detail: detail, planned: plannedDelay))
        prune(now: now)
    }

    /// E40：每次退避重试单独建一条任务记录；低电量/场景等无关事件不会覆盖它。
    @discardableResult
    mutating func planRetry(at now: TimeInterval, wait: TimeInterval, reason: String = "backoff") -> Int {
        nextTaskID += 1
        let task = BackgroundRuntimeTask(id: nextTaskID, kind: "retry", createdAt: now,
                                         plannedAt: now + wait, completedAt: nil, outcome: nil, reason: reason)
        tasks.append(task)
        pruneTasks(now: now)
        return task.id
    }

    /// 完成当前所有未决重试计划；outcome=executed 记为已执行，cancelled 在超过计划时间后记为 overdue。
    @discardableResult
    mutating func completePendingRetries(at now: TimeInterval, outcome: String, reason: String = "") -> Int {
        var completed = 0
        for index in tasks.indices where tasks[index].kind == "retry" && tasks[index].completedAt == nil {
            completed += 1
            let planned = tasks[index].plannedAt
            tasks[index].completedAt = now
            if !reason.isEmpty { tasks[index].reason = reason }
            if outcome == "executed" {
                tasks[index].outcome = "executed"
            } else if now > planned + 1 {
                tasks[index].outcome = "overdue"
            } else {
                tasks[index].outcome = "cancelled"
            }
        }
        return completed
    }

    mutating func prune(now: TimeInterval) {
        let cutoff = now - Self.retention
        events.removeAll { $0.t < cutoff || $0.t > now + 300 }
        if events.count > Self.maxEvents {
            events.removeFirst(events.count - Self.maxEvents)
        }
        pruneTasks(now: now)
    }

    private mutating func pruneTasks(now: TimeInterval) {
        let cutoff = now - Self.retention
        tasks.removeAll { ($0.completedAt ?? $0.createdAt) < cutoff }
        if tasks.count > Self.maxTasks {
            tasks.removeFirst(tasks.count - Self.maxTasks)
        }
    }

    func report(now: TimeInterval, lowPowerMode: Bool) -> BackgroundRuntimeReport {
        let sorted = events.sorted { $0.t < $1.t }
        var inBackground = false
        var backgroundStart: TimeInterval?
        var backgroundSeconds: TimeInterval = 0
        var eventGap: TimeInterval = 0
        var previous: BackgroundRuntimeEvent?
        var previousWasBackground = false

        for event in sorted {
            if previousWasBackground, let previous {
                eventGap = max(eventGap, max(0, event.t - previous.t))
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
            backgroundSeconds += max(0, now - start)
            if let last = sorted.last {
                eventGap = max(eventGap, max(0, now - last.t))
            }
        }

        // E39/E40：只有带计划时间的任务或明确逾期的未决任务才计入“已确认延迟”，
        // 正常连接时长时间没有事件记录只记为“最长事件间隔（仅参考）”，不触发异常诊断。
        var confirmedDelay: TimeInterval = 0
        var executed = 0
        var overdue = 0
        var cancelled = 0
        for task in tasks.sorted(by: { $0.plannedAt < $1.plannedAt }) {
            if let completed = task.completedAt {
                switch task.outcome {
                case "executed":
                    executed += 1
                    confirmedDelay = max(confirmedDelay, max(0, completed - task.plannedAt))
                case "overdue":
                    overdue += 1
                    confirmedDelay = max(confirmedDelay, max(0, completed - task.plannedAt))
                case "cancelled":
                    cancelled += 1
                default:
                    break
                }
            } else if now > task.plannedAt + 1 {
                overdue += 1
                confirmedDelay = max(confirmedDelay, now - task.plannedAt)
            }
        }

        let bootCount = sorted.filter { $0.kind == "boot" }.count
        let restoreCount = sorted.filter { $0.kind == "restore" }.count
        let restoreStarted = sorted.filter { $0.kind == "restoreStart" }.count
        let restoreComplete = sorted.filter { $0.kind == "restoreComplete" }.count
        let restoreInterrupted = sorted.filter { $0.kind == "restoreInterrupted" }.count
        let restoreFailed = sorted.filter { $0.kind == "restoreFailed" }.count
        let liveFailures = sorted.filter { $0.kind == "liveActivityFailed" }.count
        let memoryWarnings = sorted.filter { $0.kind == "memoryWarning" }.count
        let lastAge = sorted.last.map { max(0, now - $0.t) }
        let lastCallback = sorted.last { Self.callbackKinds.contains($0.kind) }?.t
        let lastCallbackAge = lastCallback.map { max(0, now - $0) }

        var findings: [String] = []
        if confirmedDelay >= 10 {
            findings.append("检测到已确认的后台重试任务延迟（最长 \(Int(confirmedDelay.rounded())) 秒）")
        }
        if overdue > 0 && confirmedDelay < 10 {
            findings.append("存在未按期完成的重试计划")
        }
        if liveFailures > 0 {
            findings.append("实时活动失败 \(liveFailures) 次，详见事件记录")
        }
        if bootCount > 1 {
            findings.append("观测到进程重新启动 \(bootCount - 1) 次")
        }
        if restoreFailed > 0 {
            findings.append("系统恢复失败 \(restoreFailed) 次")
        }
        let diagnosis = findings.isEmpty ? "未发现已确认的后台任务延迟" : findings.joined(separator: "；")
        return BackgroundRuntimeReport(eventCount: sorted.count, bootCount: bootCount,
                                       backgroundSeconds: backgroundSeconds,
                                       eventGapSeconds: eventGap,
                                       confirmedTaskDelaySeconds: confirmedDelay,
                                       retryTaskCount: tasks.count,
                                       retryExecutedCount: executed,
                                       retryOverdueCount: overdue,
                                       retryCancelledCount: cancelled,
                                       restoreCount: restoreCount,
                                       restoreStartedCount: restoreStarted,
                                       restoreCompleteCount: restoreComplete,
                                       restoreInterruptedCount: restoreInterrupted,
                                       restoreFailedCount: restoreFailed,
                                       liveActivityFailures: liveFailures,
                                       memoryWarnings: memoryWarnings,
                                       lowPowerMode: lowPowerMode,
                                       lastBluetoothCallbackAge: lastCallbackAge,
                                       lastEventAge: lastAge,
                                       diagnosis: diagnosis)
    }

    func eventsText(now: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "MM-dd HH:mm:ss"
        func stamp(_ t: TimeInterval) -> String { formatter.string(from: Date(timeIntervalSince1970: t)) }
        let sortedEvents = events.sorted { $0.t < $1.t }
        let sortedTasks = tasks.sorted { $0.id < $1.id }
        var lines: [String] = []
        if sortedEvents.isEmpty {
            lines.append("暂无后台运行记录")
        } else {
            for event in sortedEvents {
                var line = "\(stamp(event.t)) [\(event.kind)]"
                if !event.detail.isEmpty { line += " \(event.detail)" }
                if let planned = event.planned { line += " planned=\(Int(planned))s" }
                lines.append(line)
            }
        }
        if !sortedTasks.isEmpty {
            lines.append("重试计划:")
            for task in sortedTasks {
                var line = "#\(task.id) [\(task.kind)] 计划=\(stamp(task.plannedAt))"
                if let completed = task.completedAt { line += " 实际=\(stamp(completed))" }
                if let outcome = task.outcome { line += " 状态=\(outcome)" }
                if let reason = task.reason, !reason.isEmpty { line += " 原因=\(reason)" }
                lines.append(line)
            }
        }
        return lines.joined(separator: "\n")
    }
}
