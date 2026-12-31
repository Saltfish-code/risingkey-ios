import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// E51 范围说明：这里只验证报告统计、任务计划/延迟与本地状态模型，不代表真实 CoreBluetooth 挂起、
// 系统回收进程或实车恢复已通过验证；这些必须由 iPhone 实车日志确认。
var bgChecks = 0
func bgCheck(_ ok: Bool, _ message: String) {
    bgChecks += 1
    if !ok {
        print("BACKGROUND RUNTIME CHECK FAILED: \(message)")
        exit(1)
    }
}

// 0.96/0.97：E39/E40 报告只把“已确认任务延迟”作为异常；普通事件间隔只作参考。
var log = BackgroundRuntimeLog()
log.record("boot", detail: "run=abcd1234 launch=bluetooth state=2", at: 100)
log.record("scene", detail: "background", at: 110)
log.record("callback", detail: "frame", at: 120)
log.planRetry(at: 120, wait: 15) // 计划 135，按时执行
log.record("backoff", detail: "failures=2", plannedDelay: 15, at: 120)
let onTimeDone = log.completePendingRetries(at: 135, outcome: "executed", reason: "attempt")
bgCheck(onTimeDone == 1, "executed retry completes pending task")
log.record("scene", detail: "active", at: 120 + 3965) // 按时重试后正常等待近 66 分钟
log.record("restore", detail: "peripherals=1 matchKnown=1 keyReady=1", at: 4086)
log.record("restoreStart", detail: "peripherals=1", at: 4086)
log.record("restoreInterrupted", detail: "phase=connect", at: 4087)
log.record("restoreComplete", detail: "ready", at: 4088)
log.record("liveActivityFailed", detail: "domain=TestDomain code=7", at: 4089)
log.record("memoryWarning", detail: "", at: 4090)
let onTimeReport = log.report(now: 4095, lowPowerMode: true)
bgCheck(onTimeReport.eventCount == 11, "event count")
bgCheck(onTimeReport.bootCount == 1, "boot count")
bgCheck(onTimeReport.eventGapSeconds == 3965, "event gap is informative")
bgCheck(onTimeReport.confirmedTaskDelaySeconds == 0, "on-time retry has zero confirmed delay")
bgCheck(onTimeReport.retryExecutedCount == 1 && onTimeReport.retryOverdueCount == 0, "executed retry counted")
bgCheck(!onTimeReport.diagnosis.contains("后台重试任务延迟"), "long gap after on-time retry is not a false alarm")
bgCheck(onTimeReport.restoreCount == 1 && onTimeReport.restoreStartedCount == 1
        && onTimeReport.restoreInterruptedCount == 1 && onTimeReport.restoreCompleteCount == 1
        && onTimeReport.restoreFailedCount == 0, "restore lifecycle counters")
bgCheck(onTimeReport.liveActivityFailures == 1 && onTimeReport.memoryWarnings == 1, "failure/warning counters")
bgCheck(onTimeReport.lowPowerMode, "low power flag")
bgCheck(onTimeReport.lastBluetoothCallbackAge == 9, "last bluetooth callback age")
bgCheck(onTimeReport.diagnosis.contains("实时活动失败"), "diagnosis mentions live activity")

var delayed = BackgroundRuntimeLog()
delayed.record("scene", detail: "background", at: 0)
delayed.planRetry(at: 10, wait: 15) // 计划 25
delayed.record("backoff", detail: "failures=2", plannedDelay: 15, at: 10)
delayed.record("lowPower", detail: "on", at: 12) // E40：无关事件不能打断计划
let pendingReport = delayed.report(now: 100, lowPowerMode: true)
bgCheck(pendingReport.confirmedTaskDelaySeconds == 75, "pending overdue task is confirmed delay")
bgCheck(pendingReport.retryOverdueCount == 1, "pending overdue counted")
let earlyReport = delayed.report(now: 20, lowPowerMode: true)
bgCheck(earlyReport.confirmedTaskDelaySeconds == 0, "pending task before deadline is not delayed")
let interrupted = delayed.completePendingRetries(at: 25 + 3965, outcome: "cancelled", reason: "foreground")
bgCheck(interrupted == 1, "foreground reset closes overdue task")
let delayedReport = delayed.report(now: 25 + 3965, lowPowerMode: false)
bgCheck(delayedReport.confirmedTaskDelaySeconds == 3965, "interrupted overdue task keeps planned delay")
bgCheck(delayedReport.retryOverdueCount == 1 && delayedReport.retryCancelledCount == 0, "overdue status recorded")
bgCheck(delayedReport.diagnosis.contains("后台重试任务延迟"), "confirmed delay triggers diagnosis")
let delayedText = delayed.eventsText(now: 25 + 3965)
bgCheck(delayedText.contains("重试计划:") && delayedText.contains("状态=overdue") && delayedText.contains("原因=foreground"),
        "tasks text records planned/actual/status/reason")

var cancelled = BackgroundRuntimeLog()
cancelled.record("scene", detail: "background", at: 0)
cancelled.planRetry(at: 0, wait: 15)
cancelled.completePendingRetries(at: 5, outcome: "cancelled", reason: "foreground")
let cancelledReport = cancelled.report(now: 100, lowPowerMode: false)
bgCheck(cancelledReport.retryCancelledCount == 1 && cancelledReport.confirmedTaskDelaySeconds == 0,
        "cancel before deadline is not delay")
bgCheck(!cancelledReport.diagnosis.contains("后台重试任务延迟"), "early cancel is not false alarm")

// E47：模拟后台挂起 60 分钟，普通定时器完全不走，恢复时计划任务仍按原截止时间计入延迟。
var suspended = BackgroundRuntimeLog()
suspended.record("scene", detail: "background", at: 1000)
suspended.planRetry(at: 1000, wait: 15)
suspended.record("backoff", detail: "failures=2", plannedDelay: 15, at: 1000)
let suspendedPending = suspended.report(now: 1000 + 3600, lowPowerMode: false)
bgCheck(suspendedPending.confirmedTaskDelaySeconds == 3585, "60min suspend reports overdue retry")
bgCheck(suspendedPending.diagnosis.contains("后台重试任务延迟"), "60min suspend diagnosis")
suspended.completePendingRetries(at: 1000 + 3600, outcome: "cancelled", reason: "foreground")
suspended.record("failureReset", detail: "reason=foreground", at: 1000 + 3600)
let suspendedWake = suspended.report(now: 1000 + 3601, lowPowerMode: false)
bgCheck(suspendedWake.confirmedTaskDelaySeconds == 3585, "wake preserves delayed task record")
bgCheck(suspendedWake.retryOverdueCount == 1, "wake keeps overdue count")

let text = onTimeReport.text(version: "0.97", build: "106", shortCommit: "abc1234",
                             generatedAt: Date(timeIntervalSince1970: 4095), runID: "abcd1234")
bgCheck(text.contains("后台运行报告") && text.contains("本次运行: abcd1234"), "report header and run ID")
bgCheck(text.contains("最长事件间隔（仅参考）"), "event gap labelled informational")
bgCheck(text.contains("已确认任务延迟: 未确认到延迟"), "zero confirmed delay text")
bgCheck(text.contains("系统恢复: 事件 1 次（开始 1 / 完成 1 / 中断 1 / 失败 0）"), "restore statuses text")
bgCheck(text.contains("低电量模式: 开启"), "report displays low power")

var tail = BackgroundRuntimeLog()
tail.record("scene", detail: "background", at: 1000)
let tailReport = tail.report(now: 1090, lowPowerMode: false)
bgCheck(tailReport.backgroundSeconds == 90, "ongoing background duration")
bgCheck(tailReport.eventGapSeconds == 90, "ongoing event gap")
bgCheck(tailReport.diagnosis == "未发现已确认的后台任务延迟", "no task = no false alarm")

var pruneLog = BackgroundRuntimeLog()
pruneLog.record("boot", at: 1000)
pruneLog.record("scene", detail: "background", at: 1020)
pruneLog.prune(now: 1000 + 48 * 3600 + 10)
bgCheck(pruneLog.events.count == 1 && pruneLog.events[0].kind == "scene", "48h rolling prune")
for i in 0..<(BackgroundRuntimeLog.maxEvents + 20) {
    pruneLog.record("tick", detail: "n=\(i)", at: 2000 + Double(i))
}
bgCheck(pruneLog.events.count == BackgroundRuntimeLog.maxEvents, "max events cap")
bgCheck(pruneLog.snapshot.tasks.isEmpty, "snapshot carries tasks")
bgCheck(BackgroundRuntimeLog().eventsText(now: 100).contains("暂无"), "empty events text")

print("BackgroundRuntimeChecks OK: \(bgChecks) checks")
