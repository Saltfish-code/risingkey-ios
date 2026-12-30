import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

var bgChecks = 0
func bgCheck(_ ok: Bool, _ message: String) {
    bgChecks += 1
    if !ok {
        print("BACKGROUND RUNTIME CHECK FAILED: \(message)")
        exit(1)
    }
}

var log = BackgroundRuntimeLog()
log.record("boot", detail: "state=2", at: 100)
log.record("scene", detail: "background", at: 110)
log.record("backoff", detail: "failures=2", plannedDelay: 15, at: 120)
log.record("scene", detail: "active", at: 120 + 3965)
log.record("liveActivityFailed", detail: "domain=TestDomain code=7", at: 120 + 3965 + 1)
log.record("restore", detail: "peripherals=1 matchKnown=1 keyReady=1", at: 120 + 3965 + 2)
log.record("memoryWarning", detail: "", at: 120 + 3965 + 3)
let report = log.report(now: 120 + 3965 + 10, lowPowerMode: true)
bgCheck(report.eventCount == 7, "event count")
bgCheck(report.bootCount == 1, "boot count")
bgCheck(report.backgroundSeconds == 3975, "background duration")
bgCheck(report.longestBackgroundGap == 3965, "longest background gap")
bgCheck(report.timerDelaySeconds == 3950, "timer delay subtracts planned backoff")
bgCheck(report.restoreCount == 1, "restore count")
bgCheck(report.liveActivityFailures == 1, "live activity failures")
bgCheck(report.memoryWarnings == 1, "memory warnings")
bgCheck(report.lowPowerMode, "low power flag")
bgCheck(report.lastEventAge == 7, "last event age")
bgCheck(report.diagnosis.contains("后台任务长时间未执行"), "diagnosis mentions background gap")
bgCheck(report.diagnosis.contains("实时活动失败"), "diagnosis mentions live activity")
let text = report.text(version: "0.96", build: "105", shortCommit: "abc1234",
                       generatedAt: Date(timeIntervalSince1970: 120 + 3965 + 10))
bgCheck(text.contains("后台运行报告"), "report title")
bgCheck(text.contains("定时/重试延迟: 1小时5分50秒"), "report displays timer delay")
bgCheck(text.contains("低电量模式: 开启"), "report displays low power")

var tail = BackgroundRuntimeLog()
tail.record("scene", detail: "background", at: 1000)
let tailReport = tail.report(now: 1090, lowPowerMode: false)
bgCheck(tailReport.backgroundSeconds == 90, "ongoing background duration")
bgCheck(tailReport.longestBackgroundGap == 90, "ongoing background gap")
bgCheck(tailReport.diagnosis == "未发现明显后台执行空窗", "short gap has no alert")

var pruneLog = BackgroundRuntimeLog()
pruneLog.record("boot", at: 1000)
pruneLog.record("scene", detail: "background", at: 1020)
pruneLog.prune(now: 1000 + 48 * 3600 + 10)
bgCheck(pruneLog.events.count == 1 && pruneLog.events[0].kind == "scene", "48h rolling prune")
for i in 0..<(BackgroundRuntimeLog.maxEvents + 20) {
    pruneLog.record("tick", detail: "n=\(i)", at: 2000 + Double(i))
}
bgCheck(pruneLog.events.count == BackgroundRuntimeLog.maxEvents, "max events cap")
bgCheck(pruneLog.eventsText(now: 2000).contains("[tick]"), "events text includes kind")
bgCheck(BackgroundRuntimeLog().eventsText(now: 100).contains("暂无"), "empty events text")

print("BackgroundRuntimeChecks OK: \(bgChecks) checks")
