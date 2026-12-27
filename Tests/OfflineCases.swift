import Foundation
#if canImport(Glibc)
import Glibc
#endif
#if canImport(Darwin)
import Darwin
#endif

// 使用 OFFLINE-CASES.json 的合成事件驱动 FieldSession（App 实际状态逻辑）与 FieldReportStore（实际报告存储层）。
// 不连接硬件、不请求网络、不读写真实账号；所有外部动作计数替身断言为 0。

struct OfflineVectors: Decodable {
    let version: Int
    let cases: [OfflineCase]
}

struct OfflineCase: Decodable {
    let id: String
    let name: String
    let events: [OfflineEvent]
    let expected: String
    let check: String
    let vehicleConfirmed: Bool
    let vehicleActionCount: Int
}

struct OfflineEvent: Decodable {
    let seq: Int
    let tMs: Int64
    let event: String
}

var failures: [String] = []
var passCount = 0
var totalEvents = 0

func expect(_ condition: Bool, _ caseId: String, _ message: String) {
    if !condition { failures.append("\(caseId): \(message)") }
}

let defaultPath = "Tests/OfflineCases.json"
let vectorPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : defaultPath
guard let vectorData = FileManager.default.contents(atPath: vectorPath) else {
    fatalError("missing vectors at \(vectorPath)")
}
let vectors = try JSONDecoder().decode(OfflineVectors.self, from: vectorData)

let info = FieldRunInfo(appVersion: "0.50", build: "60", shortCommit: "offline", platform: "offline-test")

let privacySentinels: [String] = [
    "VIN:LSVAM4187N2123456",
    "AA:BB:CC:DD:EE:FF",
    "手机号 13800138000",
    "account:driver@example.com",
    "token=SECRET-TOKEN-123456",
    "APDU 80CA9F0500",
    "keyId尾4 9F2A",
    "k2=0123456789ABCDEF0123456789ABCDEF",
    "lat,lng 39.9042,116.4074",
    "车辆 沪A12345",
    "蓝牙设备 TEST-CAR-9926"
]

func decodeReports(_ fs: MemoryFieldFileSystem) -> [FieldRoundReport] {
    let decoder = JSONDecoder()
    var reports: [FieldRoundReport] = []
    for (_, data) in fs.files {
        if let report = try? decoder.decode(FieldRoundReport.self, from: data) {
            reports.append(report)
        }
    }
    return reports.sorted { $0.roundIndex < $1.roundIndex }
}

for testCase in vectors.cases {
    let cid = testCase.id
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/\(cid)", fs: fs)
    var clock: Int64 = 0
    var wallOffset: TimeInterval = 0
    func makeSession() -> FieldSession {
        FieldSession(info: info, store: store,
                     nowMs: { clock },
                     wallNow: { Date(timeIntervalSince1970: 1_800_000_000 + wallOffset) })
    }
    var session = makeSession()
    var archivedRoundId: String?
    var killed = false
    var pendingOfflineAfterRelaunch = false
    var exportText = ""
    var midStatus = ""
    var midTargetFresh: Bool?
    var midStatusAfterLogout = ""
    var midStatusAfterPermission = ""
    var beforeDismiss: FieldSnapshot?
    var filesBeforeFailure: [String: Data]?
    var shareBytesBefore: [String: Data]?
    var exported = false
    var officialMarked: String?
    var firstCauseBeforePrompt: FieldErrorRecord?
    var t24Detail = ""
    var shareCancelled = 0

    totalEvents += testCase.events.count

    for event in testCase.events {
        clock = event.tMs
        switch event.event {
        case "start":
            session.startRound(keyMaterialReady: true)
        case "seen", "refresh":
            session.markTargetSeen()
        case "stale":
            session.markTargetStale()
            if cid == "T12" { midStatus = session.snapshot.status }
        case "oldTimer":
            let old = session.observationToken - 1
            session.markTargetStale(generation: old)
        case "connecting":
            _ = session.requestConnect()
        case "connectTap":
            _ = session.requestConnect()
        case "connected":
            session.linkReady()
        case "disconnectA7":
            session.disconnect(domain: "A", code: 7)
        case "disconnectB7":
            session.disconnect(domain: "B", code: 7)
        case "disconnectNoError":
            session.disconnect(domain: nil, code: nil)
        case "stop":
            session.userStop()
        case "deadline":
            session.deadline()
        case "localReturn":
            session.localResponseReturned()
        case "asyncError":
            session.asyncFailure(domain: "异步", code: nil)
        case "lateSuccess":
            session.lateSuccess()
        case "kill":
            archivedRoundId = session.report?.roundId
            killed = true
        case "relaunch":
            if let r = session.report { archivedRoundId = r.roundId }
            session = makeSession()
            _ = session.recoverOnLaunch()
            if pendingOfflineAfterRelaunch {
                session.setOffline(true)
                pendingOfflineAfterRelaunch = false
            }
        case "cancel":
            archivedRoundId = session.report?.roundId
            session.cancelRound()
        case "cleanup":
            session.cleanupAfterTerminal()
        case "startNext":
            archivedRoundId = session.report?.roundId
            session.startRound(keyMaterialReady: true)
        case "oldConnected":
            if let old = archivedRoundId, old != session.report?.roundId {
                session.foreignEvent(roundId: old, kind: "oldConnected")
            } else {
                session.lateLinkCallback()
            }
        case "oldError":
            if let old = archivedRoundId, old != session.report?.roundId {
                session.foreignEvent(roundId: old, kind: "oldError")
            } else {
                session.lateLinkCallback()
            }
        case "bluetoothOff":
            session.bluetooth(available: false)
            if cid == "T13" { midTargetFresh = session.snapshot.targetFresh }
        case "bluetoothOn":
            session.bluetooth(available: true)
        case "permissionLost":
            session.permissionLost()
            if cid == "T14" { midStatusAfterPermission = session.snapshot.status }
        case "background":
            session.appBackground()
        case "suspend90s":
            break
        case "foreground":
            session.appForeground()
        case "wallClockMinus1h":
            wallOffset -= 3600
            session.noteWallClockChange()
        case "ambiguous":
            session.markTargetAmbiguous()
        case "logout":
            session.logout()
            if cid == "T23" { midStatusAfterLogout = session.snapshot.status }
        case "dismiss":
            beforeDismiss = session.snapshot
            session.noteGuideDismissed()
        case "reopen":
            session.noteGuideReopened()
        case "noise1500":
            session.noteNoise(1500)
        case "export":
            exportText = session.exportSummary()
            exported = true
        case "diskFull":
            filesBeforeFailure = fs.files
            fs.failWrites = true
        case "writeNew":
            if var r = session.report {
                r.saveSeq += 1
                r.saveSeqPersisted = r.saveSeq
                r.lastEventAtMs = event.tMs
                _ = store.save(r)
            }
        case "writeOld":
            if var r = session.report {
                r.saveSeq = max(1, r.saveSeq - 1)
                r.status = "连接中"
                r.ended = false
                _ = store.save(r)
            }
        case "corruptLast":
            let seeder = FieldSession(info: info, store: store,
                                      nowMs: { clock },
                                      wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
            seeder.startRound(keyMaterialReady: true)
            seeder.markTargetSeen()
            _ = seeder.requestConnect()
            seeder.linkReady()
            seeder.disconnect(domain: "A", code: 7)
            seeder.startRound(keyMaterialReady: true)
            if let newest = store.listReportFiles().first {
                fs.files[store.pathFor(newest.name)] = Data("{corrupt-not-json".utf8)
            }
        case "offline":
            if killed {
                pendingOfflineAfterRelaunch = true
            } else {
                session.setOffline(true)
            }
        case "shareCancel":
            shareBytesBefore = fs.files
            session.noteShareCancelled()
            shareCancelled += 1
        case "syntheticPrivateFields":
            session.notePrivateFields(privacySentinels)
        case "officialUnknown":
            session.noteOfficialUnknown()
            officialMarked = session.report?.officialStatus
        case "systemPrompt":
            firstCauseBeforePrompt = session.report?.firstCause
            session.noteSystemPrompt()
        case "largeText":
            session.setLargeText(true)
        default:
            failures.append("\(cid): unknown event \(event.event)")
        }
    }

    // 公共断言：任何用例都不得声称车辆确认或发出车辆动作。
    let snap = session.snapshot
    let report = session.report
    expect(snap.vehicleConfirmed == false, cid, "snapshot 不得报告车辆确认")
    expect(report?.vehicleConfirmed == false, cid, "report 不得报告车辆确认")
    expect(session.vehicleActionsSent == 0, cid, "车辆动作计数应为 0")
    expect(report?.permissionsRequested == 0, cid, "不得自动请求权限")
    expect(testCase.vehicleConfirmed == false && testCase.vehicleActionCount == 0, cid, "向量要求无车辆确认与动作")
    expect(snap.hasReport || cid == "T19", cid, "应有报告")

    if testCase.expected == "状态一致" {
        // T24：关闭再打开后状态一致，保持连接中，不重复请求连接/订阅。
        if let before = beforeDismiss {
            let same = before.status == snap.status && before.phase == snap.phase
                && before.linkUp == snap.linkUp && before.connecting == snap.connecting
                && before.localResponseSent == snap.localResponseSent
                && before.canConnect == snap.canConnect && before.canCancelConnect == snap.canCancelConnect
                && before.targetFresh == snap.targetFresh
            t24Detail = "关闭前 \(before.status) → 重开后 \(snap.status)"
            expect(same, cid, "重开后状态应与关闭前一致：\(t24Detail)")
            expect(snap.status == "连接中", cid, "重开后应仍在连接中，实际 \(snap.status)")
            expect(report?.connectRequests == 1, cid, "只允许一次连接请求，实际 \(String(describing: report?.connectRequests))")
            expect(report?.duplicateTaps == 0, cid, "关闭/重开不应触发重复点按")
            expect(report?.events.contains(where: { $0.name == "guideDismissed" }) == true, cid, "关闭引导应写入事件并保存")
            expect(report?.events.contains(where: { $0.name == "guideReopened" }) == true, cid, "重开引导应记录事件")
        } else {
            expect(false, cid, "缺少 dismiss 前快照")
        }
    } else {
        expect(snap.status == testCase.expected, cid, "状态应为「\(testCase.expected)」，实际「\(snap.status)」")
    }

    switch cid {
    case "T01":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7, cid, "首因应为 A/7，实际 \(String(describing: r.firstCause))")
        expect(snap.linkUp == false && snap.connecting == false, cid, "恢复后不得显示连接中/已连接")
        expect(snap.localResponseSent == false, cid, "恢复后不得显示认证完成")
        expect(r.ended == true && r.status == "断开", cid, "重启后应恢复为终态断开")
        expect(r.events.contains(where: { $0.name == "recoveredInterrupted" }) == false, cid, "已终态不应标为中断")
        let disk = decodeReports(fs)
        expect(disk.count == 1 && disk[0].firstCause?.domain == "A", cid, "磁盘应保留首因 A/7")

    case "T02":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7, cid, "首因应保持 A/7")
        expect(r.laterErrors.count == 1 && r.laterErrors[0].domain == "B" && r.laterErrors[0].code == 7, cid, "B/7 应作为后续事件保存")
        let disconnects = r.events.filter { $0.name == "disconnect" }
        expect(disconnects.count == 2 && disconnects[0].seq != disconnects[1].seq, cid, "两次断开不得合并")
        expect(r.status == "断开", cid, "清理后仍应为断开")

    case "T03":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.userStopRequested && r.disconnectAfterStop, cid, "应标记先停止后断开")
        expect(r.firstCause == nil, cid, "用户停止后断开不产生系统首因")
        let last = r.laterErrors.last
        expect(last?.domain == "无" && last?.code == nil && last?.hasSystemError == false, cid, "断开无系统错误：域应为无、码为空，不得伪造 0")
        expect(last?.afterStop == true, cid, "后续断开应标注停止后")
        let names = r.events.map { $0.name }
        let stopIndex = names.firstIndex(of: "stop") ?? -1
        let discIndex = names.lastIndex(of: "disconnect") ?? -1
        expect(stopIndex >= 0 && discIndex > stopIndex, cid, "事件顺序应为先停止后断开")
        expect(r.status == "用户已停止", cid, "状态应保持用户已停止")

    case "T04":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.firstCause?.hasSystemError == false && r.firstCause?.domain == "无" && r.firstCause?.code == nil, cid, "无错误应记无，不伪造 0")
        expect(r.firstCause?.attribution == "未知", cid, "断开来源应标未知，不能推断车端拒绝")
        expect(exportText.isEmpty, cid, "本用例不导出")

    case "T05":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7, cid, "噪声后首因仍在")
        expect(r.droppedEvents >= 1500 && r.totalEvents >= 1500, cid, "应记录截断计数与总数")
        expect(r.status == "断开", cid, "末状态仍在")
        expect(exported && exportText.contains("首因") && exportText.contains("A") && exportText.contains("丢弃 1500"), cid, "导出应含首因与丢弃计数")
        expect(!exportText.contains("AA:BB") && !exportText.contains("VIN"), cid, "导出不含设备资料")

    case "T06":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.status == "未看到目标", cid, "用户停止不得覆盖首个超时")
        expect(r.userStopRequested, cid, "仍应记录用户请求停止")
        expect(r.firstCause?.isTimeout == true && r.firstCause?.phase == "搜索中", cid, "首因应为搜索超时")
        expect(r.ended == true, cid, "终态应落盘")
        expect(decodeReports(fs).count == 1, cid, "空目标也应持久化一份报告")

    case "T07":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.status == "失败", cid, "异步失败后应为失败")
        expect(r.firstCause?.phase == "本地已发送" && r.firstCause?.domain == "异步", cid, "失败阶段应为本地已发送")
        expect(snap.localResponseSent == false && snap.authFailed == true, cid, "异步失败应撤回完成标记")
        expect(snap.canSendRKE == false && snap.vehicleConfirmed == false, cid, "失败后禁用动作且不显示认证通过")
        expect(r.connectRequests == 1, cid, "不得重发连接")
        let names = r.events.map { $0.name }
        if let f = names.firstIndex(of: "asyncFailure"), let l = names.firstIndex(of: "lateSuccessIgnored") {
            expect(f < l, cid, "迟到成功应发生在失败之后且仅记录为忽略")
        } else {
            expect(false, cid, "缺少 asyncFailure 或 lateSuccessIgnored 事件")
        }

    case "T08":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.status == "未确认", cid, "本地完成但无外部确认应为未确认")
        expect(r.vehicleConfirmed == false && snap.vehicleConfirmed == false, cid, "不得显示认证通过")
        expect(r.localResponseSent == true, cid, "保留本地响应已发事实")
        expect(snap.canSendRKE == false, cid, "等待确认超时后禁用动作")
        expect(r.connectRequests == 1, cid, "超时不得自动重发")
        expect(r.firstCause?.isTimeout == true && r.firstCause?.phase == "本地已发送", cid, "首因阶段应为本地已发送超时")

    case "T09":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.logicalAttempts == 1, cid, "仅一个逻辑尝试，实际 \(r.logicalAttempts)")
        expect(r.duplicateTaps == 2, cid, "重复点按应被忽略，实际 \(r.duplicateTaps)")
        expect(r.connectRequests == 1, cid, "三次点按只允许发起一次 BLE 连接，实际 \(r.connectRequests)")
        expect(r.linkState == "未连接", cid, "停止后未连接")

    case "T10":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.roundIndex == 2 && r.roundId != archivedRoundId, cid, "应进入新轮")
        expect(r.logicalAttempts == 0 && r.connectRequests == 0, cid, "旧轮回调不得改变新轮计数")
        expect(session.ignoredForeignEventCount == 2, cid, "两次旧轮回调应被忽略")
        expect(!r.events.contains(where: { $0.name.contains("old") || $0.name.contains("late") }), cid, "新轮事件不应混入旧轮")
        let disk = decodeReports(fs)
        expect(disk.count == 2, cid, "两轮应分别保存，实际 \(disk.count)")
        if let firstRound = disk.first {
            expect(firstRound.roundIndex == 1 && firstRound.status == "已取消" && firstRound.ended, cid, "首轮应单独归档为已取消")
            expect(firstRound.events.contains(where: { $0.name == "connecting" }), cid, "首轮归档应保留原始连接事件")
        }

    case "T11":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(snap.targetFresh == true, cid, "旧过期计时器不得撤销较新的观察")
        expect(r.lastSeenMs == 20, cid, "最后观察时间应为 20ms")
        expect(!r.events.contains(where: { $0.name == "targetStale" }), cid, "旧计时器不应产生过期事件")

    case "T12":
        expect(midStatus == "信号已过期", cid, "中间态应为信号已过期，实际 \(midStatus)")
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.status == "本轮已看到" && snap.targetFresh, cid, "恢复只表示重新看到广播")
        expect(r.vehicleConfirmed == false && r.localResponseSent == false, cid, "广播恢复不得推断认证或门锁状态")
        let names = r.events.map { $0.name }
        if let s = names.firstIndex(of: "targetStale"), let t = names.lastIndex(of: "targetSeen") {
            expect(s < t, cid, "应先过期后恢复")
        } else {
            expect(false, cid, "缺少过期/恢复事件")
        }

    case "T13":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(midTargetFresh == false, cid, "蓝牙关闭后应立即撤销目标新鲜度")
        expect(snap.targetFresh == false, cid, "蓝牙恢复后不得沿用旧新鲜度")
        expect(r.bluetoothStates == ["不可用", "可用"], cid, "应记录两个系统状态，实际 \(r.bluetoothStates)")

    case "T14":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(midStatusAfterPermission == "权限不足", cid, "权限撤销应立即显示权限不足")
        expect(r.status == "权限不足", cid, "迟到成功不得恢复状态")
        expect(r.firstCause?.attribution == "系统权限撤销", cid, "归因应指出权限撤销")
        expect(r.permissionsRequested == 0, cid, "不得自动请求权限")
        expect(r.linkState == "未连接" && r.localResponseSent == false, cid, "不得恢复连接或认证")

    case "T15":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.recheckGapMs == 90010, cid, "应按经过时间计算后台空窗，实际 \(String(describing: r.recheckGapMs))")
        expect(snap.targetFresh == false, cid, "长时间挂起后旧新鲜度失效")
        expect(!r.events.contains(where: { $0.name == "disconnect" }), cid, "不得补造断开事件")
        expect(r.vehicleConfirmed == false, cid, "不得误报认证或动作")

    case "T16":
        guard let r = report else { expect(false, cid, "无报告"); break }
        let times = r.events.map { $0.atMs }
        expect(times.allSatisfy { $0 >= 0 }, cid, "相对耗时不得为负")
        expect(zip(times, times.dropFirst()).allSatisfy { $0 <= $1 }, cid, "单调耗时不得倒退")
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7, cid, "首因不因墙上时间变化而改变")
        expect(r.lastEventAtMs >= 40, cid, "最后事件相对时间应正常递增")

    case "T17":
        let disk = decodeReports(fs)
        expect(disk.count == 2, cid, "两轮分别保存，实际 \(disk.count)")
        if disk.count == 2 {
            expect(disk[0].roundIndex == 1 && disk[0].firstCause?.domain == "A" && disk[0].firstCause?.code == 7, cid, "首轮 A/7 不得被第二轮覆盖")
            expect(disk[1].roundIndex == 2 && disk[1].firstCause?.domain == "B" && disk[1].firstCause?.code == 7, cid, "次轮 B/7 应独立保存")
            expect(disk[1].events.allSatisfy { $0.atMs >= 0 }, cid, "次轮耗时相对自身起点")
        }

    case "T18":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.saveFailed == true && snap.saveFailed == true, cid, "写盘失败应被标记")
        expect(r.status == "断开" && snap.status == "保存失败", cid, "应在界面明显提示保存失败")
        expect(exported && (exportText.contains("保存失败") || exportText.contains("写盘失败")), cid, "导出应含写盘失败提示")
        expect(fs.files == filesBeforeFailure, cid, "写盘失败不得破坏上一次有效报告")
        if let before = filesBeforeFailure {
            let decoder = JSONDecoder()
            expect(before.values.allSatisfy { (try? decoder.decode(FieldRoundReport.self, from: $0)) != nil }, cid, "失败前文件应为有效报告")
        }

    case "T19":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.recoveryNotice?.contains("不可读") == true && r.recoveryNotice?.contains("上一份") == true, cid, "应提示最近记录不可读并已读上一份")
        expect(r.roundIndex == 1 && r.status == "恢复受限", cid, "应回退到可读的上一份")
        expect(decodeReports(fs).count == 1, cid, "可读的上一份应完整保留")

    case "T20":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.network == "离线", cid, "应记录离线条件")
        expect(shareBytesBefore != nil && !(shareBytesBefore?.isEmpty ?? true) && fs.files == shareBytesBefore, cid, "取消分享不得删除本机原件")
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7 && r.status == "断开", cid, "重启后可离线读回首因与结果")
        expect(shareCancelled == 1, cid, "分享取消计数")

    case "T21":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.interrupted == true && r.status == "本轮中断", cid, "被回收后应显示本轮中断")
        expect(r.keyMaterialReady == false, cid, "重启后不得假定内存钥匙已恢复")
        expect(r.linkState == "未连接" && snap.localResponseSent == false, cid, "不得自动继续旧任务")
        expect(!r.events.contains(where: { $0.name == "connecting" || $0.name == "linkReady" }), cid, "恢复后不得自动重连")
        expect(r.network == "离线", cid, "离线状态可记录并导出")

    case "T22":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.conflict == true && snap.conflict == true, cid, "应标记冲突")
        expect(snap.targetFresh == false && snap.canConnect == false && snap.canSendRKE == false, cid, "冲突后禁用动作")
        expect(exportText.isEmpty, cid, "本用例不导出")
        let all = session.exportSummary()
        expect(!all.contains("AA:BB") && !all.contains("TEST-CAR"), cid, "摘要不得保存附近设备名单")

    case "T23":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(midStatusAfterLogout == "已退出", cid, "退出登录应立即显示已退出")
        expect(r.status == "已退出" && r.keyMaterialReady == false, cid, "迟到回调不得恢复旧会话")
        expect(r.linkState == "未连接" && r.localResponseSent == false, cid, "迟到连接不得恢复界面状态")

    case "T24":
        expect(t24Detail.contains("连接中"), cid, "重开后应保持连接中：\(t24Detail)")

    case "T25":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(store.staleWritesRejected == 1, cid, "旧快照写入应被拒绝一次，实际 \(store.staleWritesRejected)")
        expect(r.status == "断开" && r.firstCause?.domain == "A", cid, "重启后应读取新终态")
        let disk = decodeReports(fs)
        expect(disk.contains(where: { $0.status == "断开" && $0.ended }), cid, "最新有效报告应为断开终态")
        expect(!disk.contains(where: { $0.status == "连接中" }), cid, "旧连接中快照不得落盘")

    case "T26":
        for sentinel in privacySentinels {
            expect(FieldPrivacy.isSensitive(sentinel), cid, "敏感模式未识别：\(sentinel.prefix(12))…")
            expect(!session.exportSummary().contains(sentinel), cid, "摘要泄露哨兵")
            expect(!snap.status.contains(sentinel), cid, "状态泄露哨兵")
        }
        for (_, data) in fs.files {
            let text = String(decoding: data, as: UTF8.self)
            for sentinel in privacySentinels {
                expect(!text.contains(sentinel), cid, "磁盘记录泄露哨兵")
            }
            expect(!text.contains("LSVAM4187N2123456") && !text.contains("13800138000") && !text.contains("SECRET-TOKEN"), cid, "磁盘记录含敏感片段")
        }
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.status == "用户已停止", cid, "隐私哨兵后仍可正常停止并保存")
        expect(r.events.contains(where: { $0.name == "privateFieldsBlocked" }), cid, "应仅记录拦截计数")

    case "T27":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.status == "超时" && r.lastReliablePhase == "连接中", cid, "超时应保留最后可靠阶段连接中")
        expect(r.firstCause?.isTimeout == true && r.firstCause?.phase == "连接中", cid, "首因应为连接超时")
        expect(snap.linkUp == false && snap.connecting == false && snap.localResponseSent == false, cid, "迟到回调不得自动恢复就绪")
        expect(r.connectRequests == 1, cid, "不得自动重试")

    case "T28":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(officialMarked == "未知", cid, "官方状态应仅记用户标记未知")
        expect(r.officialStatus == "未知", cid, "报告应保留未知标记")
        let summary = session.exportSummary()
        expect(summary.contains("官方状态: 未知"), cid, "摘要应显示官方状态未知")
        expect(!summary.contains("占用") && !summary.contains("官方 App 拒绝"), cid, "不得猜测蓝牙占用原因")
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7, cid, "首因不变")

    case "T29":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.firstCause?.domain == "A" && r.firstCause?.code == 7, cid, "系统弹窗不得覆盖首因")
        expect(r.firstCause == firstCauseBeforePrompt && r.firstCause != nil, cid, "首因对象应保持不变")
        expect(r.pairingPrompt != nil && r.pairingAccepted == false, cid, "未知弹窗只能记为未确认，不得代替用户接受")
        let names = r.events.map { $0.name }
        if let d = names.firstIndex(of: "disconnect"), let p = names.firstIndex(of: "systemPromptUnconfirmed") {
            expect(d < p, cid, "应先记录断开再记录弹窗")
        } else {
            expect(false, cid, "缺少断开或弹窗事件")
        }

    case "T30":
        guard let r = report else { expect(false, cid, "无报告"); break }
        expect(r.uiFlags.contains("largeText"), cid, "应记录大字体环境")
        expect(exported && !exportText.isEmpty && exportText.contains("权限不足"), cid, "离线也能导出权限不足摘要")
        expect(r.network == "离线", cid, "离线条件应保留")
        expect(r.permissionsRequested == 0, cid, "不得自动请求权限")

    default:
        failures.append("\(cid): 未实现的断言分支")
    }

    let caseExpected = testCase.expected == "状态一致" ? "状态一致（连接中）" : testCase.expected
    if failures.contains(where: { $0.hasPrefix("\(cid):") }) {
        print("FAIL \(cid) \(testCase.name) · 期望 \(caseExpected) · 实际 \(snap.status)")
    } else {
        passCount += 1
        print("PASS \(cid) \(testCase.name) · \(snap.status)")
    }
}

// 真实磁盘存储层冒烟：原子写入、读取、清理（Linux/macOS 临时目录）。
do {
    let dir = NSTemporaryDirectory() + "/rk-offline-smoke-\(UUID().uuidString)"
    let diskStore = FieldReportStore(directory: dir, fs: DiskFieldFileSystem())
    let ds = FieldSession(info: info, store: diskStore, nowMs: { 0 }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    ds.startRound(keyMaterialReady: true)
    ds.markTargetSeen()
    _ = ds.requestConnect()
    ds.linkReady()
    ds.disconnect(domain: "CB", code: 7)
    switch diskStore.loadLatest() {
    case .loaded(let r):
        expect(r.status == "断开" && r.firstCause?.domain == "CB" && r.firstCause?.code == 7, "DISK", "真实磁盘读写往返失败")
        expect(r.firstCause?.hasSystemError == true, "DISK", "错误域应映射为 CB")
    default:
        expect(false, "DISK", "真实磁盘未读回报告")
    }
    let restored = FieldSession(info: info, store: diskStore)
    _ = restored.recoverOnLaunch()
    expect(restored.snapshot.status == "断开" && restored.snapshot.linkUp == false, "DISK", "真实磁盘重启恢复失败")
    diskStore.clearAll()
    expect(diskStore.listReportFiles().isEmpty, "DISK", "清理历史失败")
}

// E02 入口检查：从 BLE 失败回调实际使用的 FieldSession.iccdFailure 驱动（而不是直接调用 deadline/disconnect）。
// 1) 20 秒连接/订阅超时 → 超时首因；随后迟到断开只记后续事件；重启仍保留超时首因。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/entry-timeout", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.startRound(keyMaterialReady: true)
    clock = 10; s.markTargetSeen()
    clock = 20; _ = s.requestConnect()
    clock = 20020
    s.iccdFailure(phase: "超时", domain: nil, code: nil)
    expect(s.snapshot.status == "超时", "E02", "超时入口应得 超时，实际 \(s.snapshot.status)")
    expect(s.report?.firstCause?.isTimeout == true && s.report?.firstCause?.hasSystemError == false, "E02", "首因应为超时且无系统错误")
    expect(s.report?.firstCause?.phase == "连接中", "E02", "超时阶段应为连接中")
    expect(s.report?.firstCause?.domain == "无" && s.report?.firstCause?.code == nil, "E02", "超时首因域为无、码为空，不得伪造 0")
    clock = 25000
    s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    expect(s.snapshot.status == "超时", "E02", "迟到断开不得覆盖超时首因")
    expect(s.report?.firstCause?.isTimeout == true, "E02", "首因仍应为超时")
    expect(s.report?.laterErrors.last?.domain == "CB" && s.report?.laterErrors.last?.code == 7, "E02", "迟到断开应记为后续事件")
    expect(s.snapshot.vehicleConfirmed == false, "E02", "不得显示认证成功")
    let restored = FieldSession(info: info, store: store)
    _ = restored.recoverOnLaunch()
    expect(restored.snapshot.status == "超时" && restored.report?.firstCause?.isTimeout == true, "E02", "重启后应保留超时首因")
}
// 2) 本地响应已发送后写入失败 → 异步失败（失败阶段=本地已发送），撤回完成标记并禁用动作；迟到成功无效。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/entry-write", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.startRound(keyMaterialReady: true)
    clock = 10; s.markTargetSeen()
    clock = 20; _ = s.requestConnect()
    clock = 30; s.linkReady()
    clock = 40; s.localResponseReturned()
    clock = 50; s.iccdFailure(phase: "写入", domain: "CB", code: 7)
    expect(s.snapshot.status == "失败", "E02", "写入失败入口应为失败，实际 \(s.snapshot.status)")
    expect(s.report?.firstCause?.phase == "本地已发送", "E02", "失败阶段应为本地已发送")
    expect(s.snapshot.localResponseSent == false && s.snapshot.authFailed == true, "E02", "应撤回完成标记")
    expect(s.snapshot.canSendRKE == false && s.snapshot.vehicleConfirmed == false, "E02", "失败后禁用动作且不显示认证通过")
    clock = 60; s.lateSuccess()
    expect(s.snapshot.status == "失败" && s.snapshot.localResponseSent == false, "E02", "迟到成功不得覆盖失败")
}
// 3) 用户取消后，旧连接的迟到失败不得把本轮改成断开。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/entry-cancel", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.startRound(keyMaterialReady: true)
    clock = 10; s.markTargetSeen()
    clock = 20; _ = s.requestConnect()
    clock = 30; s.userCancelledConnection()
    expect(s.snapshot.status == "本轮已看到", "E02", "取消连接后回到本轮已看到")
    clock = 40; s.iccdFailure(phase: "连接", domain: nil, code: nil)
    expect(s.snapshot.status == "本轮已看到" && s.report?.firstCause == nil, "E02", "用户取消后旧连接的迟到失败不得改成断开")
}

// E07 官方副卡状态合成检查：白名单枚举、来源、不改变车辆确认/RKE、切账号/换车重置、旧版缺字段报告仍可读。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e07", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.startRound(keyMaterialReady: true)
    expect(s.snapshot.officialKeyState == "未知（未核对）", "E07", "默认应为未知（未核对）")
    expect(s.exportSummary().contains("官方副卡状态: 未知（未核对）"), "E07", "摘要应显示默认未知")
    let keyCases: [(String, String)] = [
        ("notActivated", "未激活"), ("activatedNotConnected", "已激活，当前未连接"),
        ("connected", "已连接"), ("replacePrompt", "官方提示替换/解绑/覆盖")
    ]
    for (token, prefix) in keyCases {
        clock += 10
        s.noteOfficialKeyState(token: token)
        expect(s.snapshot.officialKeyState.hasPrefix(prefix), "E07", "token \(token) 文案不符：\(s.snapshot.officialKeyState)")
        expect(s.report?.officialKeySource == "用户目视官方App页面", "E07", "应标来源用户目视")
        expect(s.snapshot.vehicleConfirmed == false && s.snapshot.canSendRKE == false, "E07", "官方状态不得给自研确认或启用 RKE")
        expect(s.exportSummary().contains("来源 用户目视官方App页面"), "E07", "摘要应标来源")
    }
    let keep = s.snapshot.officialKeyState
    s.noteOfficialKeyState(token: "arbitrary")
    expect(s.snapshot.officialKeyState == keep, "E07", "非白名单 token 应被忽略")
    s.noteOfficialKeyState(token: "connected")
    s.resetOfficialKeyState(reason: "accountChanged")
    expect(s.snapshot.officialKeyState == "未知（未核对）" && s.report?.officialKeySource == nil, "E07", "切账号应重置为未知且来源为空")
    s.noteOfficialKeyState(token: "connected")
    s.resetOfficialKeyState(reason: "vehicleChanged")
    expect(s.snapshot.officialKeyState == "未知（未核对）", "E07", "换车应重置为未知")
    s.noteOfficialKeyState(token: "replacePrompt")
    let restored = FieldSession(info: info, store: store)
    _ = restored.recoverOnLaunch()
    expect(restored.snapshot.officialKeyState.hasPrefix("官方提示替换/解绑/覆盖"), "E07", "重启后应恢复已记录状态")
    expect(restored.snapshot.vehicleConfirmed == false, "E07", "恢复后车辆确认仍为否")
    var stripped = false
    for (path, data) in fs.files {
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            var dict = obj
            dict.removeValue(forKey: "officialKeyState")
            dict.removeValue(forKey: "officialKeySource")
            if let nd = try? JSONSerialization.data(withJSONObject: dict) {
                fs.files[path] = nd
                stripped = true
            }
        }
    }
    expect(stripped, "E07", "应找到可改写的旧格式报告")
    let legacy = FieldSession(info: info, store: store)
    let legacyResult = legacy.recoverOnLaunch()
    if case .loaded = legacyResult {
        expect(legacy.snapshot.officialKeyState == "未知（未核对）", "E07", "旧报告缺新字段应显示未知（未核对）")
    } else {
        expect(false, "E07", "旧报告缺 officialKeyState 字段时应仍可读取")
    }
}

let eventTotal = vectors.cases.reduce(0) { $0 + $1.events.count }
print("------------------------------------------------------------")
print("OFFLINE CASES: \(passCount)/\(vectors.cases.count) cases passed, \(eventTotal) events, \(failures.count) failures")
if failures.isEmpty {
    print("ALL OFFLINE CASES PASSED")
    fflush(stdout)
} else {
    for line in failures { print("  ✗ \(line)") }
    fflush(stdout)
    exit(1)
}
