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

// E07 官方副卡状态合成检查：暂存/带入新轮、历史报告不改写、无历史/恢复旧报告/浏览转目标/切换账号车辆、两种原文文案、旧报告兼容。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e07", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    // A. 无历史报告：只暂存到本次观察，不凭空建报告；开新轮时带入。
    expect(s.report == nil && s.snapshot.officialKeyState == "未知（未核对）", "E07", "默认应为未知（未核对）")
    s.noteOfficialKeyState(token: "connected")
    expect(s.report == nil, "E07", "无历史时记录不应凭空建报告")
    expect(s.snapshot.officialKeyState.hasPrefix("已连接"), "E07", "暂存状态应显示在界面")
    s.noteOfficialKeyState(token: "arbitrary")
    expect(s.snapshot.officialKeyState.hasPrefix("已连接"), "E07", "非白名单 token 应被忽略")
    clock = 10
    s.startRound(keyMaterialReady: true)
    expect(s.report?.officialKeyState?.hasPrefix("已连接") == true && s.report?.officialKeySource == "用户目视官方App页面", "E07", "新轮应带入暂存状态与来源")
    expect(s.snapshot.vehicleConfirmed == false && s.snapshot.canSendRKE == false, "E07", "官方已连接不得确认车辆或启用 RKE")
    expect(s.exportSummary().contains("官方副卡状态: 已连接（官方页面显示已连接） · 来源 用户目视官方App页面"), "E07", "摘要应含带入状态与来源")
    // 两种原文：仅“未连接/已关闭”与明确“已激活未连接”必须区分。
    s.noteOfficialKeyState(token: "notConnectedUnknown")
    expect(s.report?.officialKeyState == "未连接（激活未知）", "E07", "仅未连接应为未连接（激活未知）")
    expect(s.exportSummary().contains("官方副卡状态: 未连接（激活未知）"), "E07", "导出应显示未连接（激活未知）")
    s.noteOfficialKeyState(token: "activatedNotConnected")
    expect(s.report?.officialKeyState == "已激活，当前未连接/已关闭", "E07", "明确已激活才记已激活未连接")
    expect(s.exportSummary().contains("官方副卡状态: 已激活，当前未连接/已关闭"), "E07", "导出应区分两种原文")
    // B. 浏览转目标：停止当前轮并新开目标轮时暂存继续带入；旧轮归档文件不被改写。
    s.noteOfficialKeyState(token: "replacePrompt")
    clock = 20
    s.userStop()
    let oldRoundFile = fs.files.keys.sorted().last.flatMap { fs.files[$0] }
    expect(oldRoundFile != nil, "E07", "旧轮应已落盘")
    clock = 30
    s.startRound(keyMaterialReady: true)
    expect(s.report?.roundIndex == 2 && s.report?.officialKeyState?.hasPrefix("官方提示替换/解绑/覆盖") == true, "E07", "浏览转目标应带入暂存状态")
    let oldDataAfter = fs.files.keys.sorted().first.flatMap { fs.files[$0] }
    expect(oldDataAfter == oldRoundFile, "E07", "新轮不得改写旧轮文件")
    // C. 有历史终态报告时：记录只更新本次暂存与界面，不改写历史报告；导出仍为历史值。
    clock = 40
    s.userStop()
    let round2File = fs.files.keys.sorted().last.flatMap { fs.files[$0] }
    clock = 50
    s.noteOfficialKeyState(token: "notActivated")
    expect(s.snapshot.officialKeyState.hasPrefix("未激活"), "E07", "历史终态后记录应显示为当前暂存")
    expect(fs.files.keys.sorted().last.flatMap { fs.files[$0] } == round2File, "E07", "历史终态报告不得被当前记录改写")
    expect(s.exportSummary().contains("官方提示替换/解绑/覆盖"), "E07", "导出当前历史报告仍保持原值")
    // D. 恢复旧报告后：旧报告保留原状态；本次暂存默认未知；新轮带入新记录。
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    _ = restored.recoverOnLaunch()
    expect(restored.snapshot.officialKeyState == "未知（未核对）", "E07", "重启后本次观察暂存应为未知")
    expect(restored.exportSummary().contains("官方提示替换/解绑/覆盖"), "E07", "重启读取旧报告保留原状态")
    restored.noteOfficialKeyState(token: "notConnectedUnknown")
    clock = 60
    restored.startRound(keyMaterialReady: true)
    expect(restored.report?.roundIndex == 3 && restored.report?.officialKeyState == "未连接（激活未知）", "E07", "恢复旧报告后新轮应带入新暂存")
    // E. 切换账号/车辆：清活动轮次与暂存；历史终态文件不改写。
    restored.noteOfficialKeyState(token: "connected")
    restored.resetOfficialKeyState(reason: "accountChanged")
    expect(restored.report?.officialKeyState == "未知（未核对）" && restored.report?.officialKeySource == nil, "E07", "切账号应清活动轮次状态")
    restored.noteOfficialKeyState(token: "connected")
    clock = 70
    restored.userStop()
    let round3File = fs.files.keys.sorted().last.flatMap { fs.files[$0] }
    restored.noteOfficialKeyState(token: "connected")
    restored.resetOfficialKeyState(reason: "vehicleChanged")
    expect(restored.snapshot.officialKeyState == "未知（未核对）", "E07", "换车后界面应未知")
    expect(fs.files.keys.sorted().last.flatMap { fs.files[$0] } == round3File, "E07", "换车重置不得改写历史终态报告")
    clock = 80
    restored.startRound(keyMaterialReady: true)
    expect(restored.report?.roundIndex == 4 && restored.report?.officialKeyState == "未知（未核对）", "E07", "换车后新轮应带未知")
    // F. 旧版缺 officialKeyState/officialKeySource 字段仍可解码，不触发恢复受限。
    for (path, data) in fs.files {
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            var dict = obj
            dict.removeValue(forKey: "officialKeyState")
            dict.removeValue(forKey: "officialKeySource")
            if let nd = try? JSONSerialization.data(withJSONObject: dict) { fs.files[path] = nd }
        }
    }
    let legacy = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let legacyResult = legacy.recoverOnLaunch()
    if case .loaded = legacyResult {
        expect(legacy.snapshot.officialKeyState == "未知（未核对）", "E07", "旧报告缺新字段应显示未知")
    } else {
        expect(false, "E07", "旧报告缺 officialKeyState 字段时应仍可读取")
    }
}

// E08 清除历史守卫：活动轮（搜索中/连接中/弹窗后开轮）拒绝且不改状态/文件；结束后可清并统一暂存与界面。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e08", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.noteOfficialKeyState(token: "connected")
    s.startRound(keyMaterialReady: true)
    let filesSearch = fs.files
    let roundBefore = s.report?.roundIndex
    expect(s.hasActiveRound == true, "E08", "搜索中应为活动轮")
    expect(s.clearHistory() == false, "E08", "搜索中必须拒绝清除")
    expect(s.report?.roundIndex == roundBefore && s.snapshot.status == "搜索中", "E08", "拒绝清除不得改变轮号或状态")
    expect(fs.files == filesSearch, "E08", "拒绝清除不得修改文件")
    clock = 10
    s.markTargetSeen()
    clock = 20
    expect(s.requestConnect(), "E08", "看到目标后应能请求连接")
    let filesConn = fs.files
    expect(s.hasActiveRound == true, "E08", "连接中应为活动轮")
    expect(s.clearHistory() == false, "E08", "连接中必须拒绝清除")
    expect(s.report?.phase == "连接中" && s.snapshot.linkUp == false, "E08", "拒绝清除不得改变连接状态")
    expect(fs.files == filesConn, "E08", "连接中拒绝清除不得修改文件")
    clock = 30
    s.disconnect(domain: "CB", code: 7)
    expect(s.report?.firstCause?.domain == "CB" && s.report?.firstCause?.code == 7, "E08", "注入断开后首因应保留")
    let exported = s.exportSummary()
    expect(exported.contains("首因") && exported.contains("CB") && exported.contains("官方副卡状态: 已连接"), "E08", "拒绝清除后后续事件与暂存官方状态仍可导出")
    let diskHasFirstCause = decodeReports(fs).contains(where: { $0.firstCause?.domain == "CB" && $0.firstCause?.code == 7 })
    expect(diskHasFirstCause, "E08", "活动轮记录应已落盘并含首因")
    expect(s.hasActiveRound == false, "E08", "断开终态后无活动轮")
    expect(s.clearHistory() == true, "E08", "结束后应允许清除")
    expect(s.report == nil && s.snapshot.hasReport == false && s.snapshot.officialKeyState == "未知（未核对）", "E08", "清除后快照应为空且官方暂存同步为未知")
    expect(fs.files.isEmpty, "E08", "清除后本机文件应为空")
    clock = 40
    s.startRound(keyMaterialReady: true)
    expect(s.report?.officialKeyState == "未知（未核对）", "E08", "清除后新轮不得带回旧官方状态")
    clock = 50
    s.userStop()
    expect(s.clearHistory() == true, "E08", "正常结束后清除应成功")
    let restarted = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    if case .empty = restarted.recoverOnLaunch() {
        expect(restarted.snapshot.hasReport == false && restarted.snapshot.officialKeyState == "未知（未核对）", "E08", "重启应无历史且官方状态未知")
    } else {
        expect(false, "E08", "清除后重启应返回空历史")
    }
    // 弹窗已打开后才开始新一轮：轮号已变，清除必须被拒且不修改文件
    let fs2 = MemoryFieldFileSystem()
    let store2 = FieldReportStore(directory: "/offline/e08-confirm", fs: fs2)
    let s2 = FieldSession(info: info, store: store2, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 60
    s2.startRound(keyMaterialReady: true)
    clock = 70
    s2.userStop()
    clock = 80
    s2.startRound(keyMaterialReady: true) // 模拟确认弹窗打开后新轮开始
    let filesAfterNewRound = fs2.files
    let roundNow = s2.report?.roundIndex
    expect(s2.clearHistory() == false, "E08", "弹窗后开新轮，模型层再次检查必须拒绝清除")
    expect(s2.report?.roundIndex == roundNow && fs2.files == filesAfterNewRound, "E08", "拒绝后轮号与文件不变")
}

// E09 写盘失败与恢复：成功快照先编码再提交内存；磁盘不滞后、不残留旧失败；失败时磁盘旧文件不变。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e09", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.startRound(keyMaterialReady: true)
    expect(s.report?.saveSeqPersisted == 1 && s.report?.saveFailed == false, "E09", "首次成功内存已保存序号应为 1")
    let disk1 = decodeReports(fs)
    expect(disk1.count == 1 && disk1[0].saveSeqPersisted == 1 && disk1[0].saveFailed == false && disk1[0].saveSeq == 1, "E09", "首次成功磁盘序号应为 1 且无失败")
    let filesBeforeFail = fs.files
    fs.failWrites = true
    clock = 10
    s.markTargetSeen()
    expect(s.report?.saveFailed == true, "E09", "写盘失败应标记在内存")
    expect(s.report?.saveSeqPersisted == 1, "E09", "失败时已保存序号应保持 1")
    expect(fs.files == filesBeforeFail, "E09", "失败时磁盘旧文件不得变化")
    expect(s.exportSummary().contains("保存失败") && s.exportSummary().contains("写盘失败"), "E09", "失败摘要应提示写盘失败")
    fs.failWrites = false
    clock = 20
    s.userStop()
    expect(s.report?.saveFailed == false && s.report?.saveNotice == nil, "E09", "恢复后内存应清除失败标记")
    expect(s.report?.saveSeqPersisted == 2, "E09", "恢复后内存已保存序号应为 2")
    let disk2 = decodeReports(fs)
    if let d = disk2.first {
        expect(disk2.count == 1 && d.saveFailed == false && d.saveNotice == nil, "E09", "恢复后磁盘不得残留旧失败标记")
        expect(d.saveSeqPersisted == 2 && d.saveSeqPersisted == d.saveSeq, "E09", "磁盘已保存序号不得滞后")
        expect(d.status == "用户已停止", "E09", "磁盘应保存真实最终结果")
        expect(FieldSession.summary(for: d, info: info) == s.exportSummary(), "E09", "磁盘读回摘要应与内存摘要一致")
    } else {
        expect(false, "E09", "恢复后磁盘应可读回 1 份报告")
    }
    expect(s.exportSummary().contains("结果 用户已停止") && s.exportSummary().contains("写盘失败 否"), "E09", "恢复后摘要应显示真实结果且无失败")
    let reread = FieldReportStore(directory: "/offline/e09", fs: fs)
    if case .loaded(let r) = reread.loadLatest() {
        expect(r.status == "用户已停止" && r.saveFailed == false && r.saveSeqPersisted == r.saveSeq, "E09", "重启读回结果与保存状态一致")
    } else {
        expect(false, "E09", "重启应读回有效报告")
    }
}

// E10 失败来源/当前等待/最后成功里程碑：同域同码五类来源可区分；服务发现前断开与等待订阅时断开可区分；离线重读一致；迟到不改首因。
do {
    func failSummary(milestone: String, waiting: String, phase: String, source: String) -> String {
        let fs = MemoryFieldFileSystem()
        let store = FieldReportStore(directory: "/offline/e10", fs: fs)
        var clock: Int64 = 0
        let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
        s.startRound(keyMaterialReady: true)
        clock = 10
        s.markTargetSeen()
        clock = 20
        _ = s.requestConnect()
        s.noteProgress(milestone: milestone, waiting: waiting)
        clock = 30
        s.iccdFailure(phase: phase, domain: "A", code: 7)
        let mem = s.exportSummary()
        let first = s.report?.firstCause
        expect(first?.domain == "A" && first?.code == 7 && first?.source == source && first?.waiting == waiting, "E10", "首因来源/等待/域码不符：\(phase) -> \(String(describing: first?.source))/\(String(describing: first?.waiting))")
        expect(mem.contains("失败来源 \(source)") && mem.contains("失败时等待 \(waiting)") && mem.contains("最后成功 \(milestone)"), "E10", "内存摘要缺少来源/等待/里程碑：\(phase)")
        let disk = decodeReports(fs).first.map { FieldSession.summary(for: $0, info: info) } ?? ""
        expect(disk.contains("失败来源 \(source)") && disk.contains("失败时等待 \(waiting)") && disk.contains("最后成功 \(milestone)"), "E10", "离线读回摘要缺少来源/等待/里程碑：\(phase)")
        // 迟到进度与迟到断开不得覆盖首因
        clock = 40
        s.noteProgress(milestone: "GATT完整就绪", waiting: "等待认证帧")
        s.iccdFailure(phase: "断开", domain: "B", code: 9)
        expect(s.report?.firstCause?.domain == "A" && s.report?.firstCause?.code == 7 && s.report?.firstCause?.source == source, "E10", "迟到事件不得覆盖首因：\(phase)")
        expect(!s.exportSummary().contains("最后成功 GATT完整就绪"), "E10", "终态后迟到进度不得改写里程碑")
        return mem
    }
    let sConnect = failSummary(milestone: "连接请求已发出", waiting: "等待连接回调", phase: "连接", source: "连接失败回调")
    let sService = failSummary(milestone: "系统已连接", waiting: "等待服务发现", phase: "发现服务", source: "服务发现失败")
    let sChar = failSummary(milestone: "服务发现完成", waiting: "等待特征发现", phase: "发现特征", source: "特征发现失败")
    let sSub = failSummary(milestone: "特征发现完成", waiting: "等待通知订阅结果", phase: "订阅", source: "订阅失败")
    let sDisc = failSummary(milestone: "通知已订阅", waiting: "等待认证帧", phase: "断开", source: "系统断开")
    let sDiscDuringSub = failSummary(milestone: "特征发现完成", waiting: "等待通知订阅结果", phase: "断开", source: "系统断开")
    let all = [sConnect, sService, sChar, sSub, sDisc, sDiscDuringSub]
    expect(Set(all).count == 6, "E10", "六种组合摘要应互不相同")
    expect(!sService.contains("失败来源 连接失败回调"), "E10", "服务发现失败不得与连接失败混淆")
    expect(!sSub.contains("失败来源 特征发现失败"), "E10", "订阅失败不得与特征发现失败混淆")
    expect(sDiscDuringSub != sDisc && !sDiscDuringSub.contains("等待认证帧"), "E10", "等待订阅时断开与就绪后断开应可区分")
}

// E11 GATT 就绪门控：通知先完成/能力后补齐/始终缺失/等待时断开/旧轮迟到成功/正常一次就绪；摘要不得先报完整就绪。
do {
    var r = LinkReadiness()
    r.beginConnect()
    expect(r.state == .connecting && r.keepTimeoutActive && !r.readyPublished, "E11", "连接中应保留超时且未就绪")
    r.connected()
    r.servicesDiscovered(count: 2)
    r.update(pending: 1, hasWrite: false, notifyTotal: 1, notifyReady: 0)
    expect(r.evaluate() == .none && r.state == .waitingCharacteristics && !r.readyPublished, "E11", "特征未发现完不得就绪")
    r.update(pending: 0, hasWrite: false, notifyTotal: 2, notifyReady: 1)
    expect(r.evaluate() == .none && r.state == .waitingNotify && !r.readyPublished, "E11", "通知未全部订阅不得就绪")
    r.update(pending: 0, hasWrite: false, notifyTotal: 2, notifyReady: 2)
    expect(r.evaluate() == .rediscover && r.state == .missingWrite && !r.readyPublished && r.keepTimeoutActive, "E11", "写特征缺失只能先重新发现，不得先报就绪")
    expect(r.evaluate() == .none && !r.readyPublished, "E11", "缺失状态未补齐不能重复动作")
    r.update(pending: 0, hasWrite: true, notifyTotal: 2, notifyReady: 2)
    expect(r.evaluate() == .publishReady && r.state == .ready && r.readyPublished && !r.keepTimeoutActive, "E11", "能力补齐后发布一次完整就绪")
    expect(r.evaluate() == .none, "E11", "就绪只发布一次")
    var r2 = LinkReadiness()
    r2.beginConnect(); r2.connected(); r2.servicesDiscovered(count: 1)
    r2.update(pending: 0, hasWrite: false, notifyTotal: 1, notifyReady: 1)
    expect(r2.evaluate() == .rediscover && !r2.readyPublished, "E11", "首次缺失重新发现")
    r2.servicesDiscovered(count: 2)
    r2.update(pending: 0, hasWrite: false, notifyTotal: 1, notifyReady: 1)
    expect(r2.evaluate() == .missingBounded && r2.state == .missingWrite && !r2.readyPublished && r2.keepTimeoutActive, "E11", "始终缺失保留超时与缺失状态")
    var r3 = LinkReadiness()
    r3.beginConnect(); r3.connected(); r3.servicesDiscovered(count: 1)
    r3.update(pending: 0, hasWrite: false, notifyTotal: 1, notifyReady: 1)
    _ = r3.evaluate()
    r3.markClosed()
    r3.update(pending: 0, hasWrite: true, notifyTotal: 2, notifyReady: 2)
    expect(r3.evaluate() == .none && r3.state == .closed && !r3.readyPublished && !r3.keepTimeoutActive, "E11", "断开后迟到成功不得发布旧轮就绪")
    var r4 = LinkReadiness()
    r4.beginConnect(); r4.connected(); r4.servicesDiscovered(count: 2)
    r4.update(pending: 1, hasWrite: true, notifyTotal: 1, notifyReady: 0)
    expect(r4.evaluate() == .none, "E11", "服务未发现完不变")
    r4.update(pending: 0, hasWrite: true, notifyTotal: 2, notifyReady: 2)
    expect(r4.evaluate() == .publishReady && r4.readyPublished, "E11", "正常一次就绪")
    expect(r4.evaluate() == .none, "E11", "正常就绪不重复")
    // 单服务二次发现（与生产 didDiscoverServices 调用同一 servicesDiscovered 状态更新）：原通知仍有效、无新订阅回调、写特征仍缺失
    var r5 = LinkReadiness()
    r5.beginConnect(); r5.connected(); r5.servicesDiscovered(count: 1)
    r5.update(pending: 0, hasWrite: false, notifyTotal: 2, notifyReady: 2)
    expect(r5.evaluate() == .rediscover && r5.rediscoveries == 1 && !r5.readyPublished, "E11", "单服务首次缺失重新发现")
    r5.servicesDiscovered(count: 1)
    r5.update(pending: 0, hasWrite: false, notifyTotal: 2, notifyReady: 2)
    expect(r5.evaluate() == .missingBounded && r5.state == .missingWrite && !r5.readyPublished && r5.rediscoveries == 1, "E11", "单服务二次发现无新订阅回调不得误报等待订阅")
    expect(r5.evaluate() == .none && !r5.readyPublished, "E11", "缺失后不重复重发现")
    r5.update(pending: 0, hasWrite: true, notifyTotal: 2, notifyReady: 2)
    expect(r5.evaluate() == .publishReady && r5.readyPublished, "E11", "补齐后一次完整就绪")
    expect(r5.evaluate() == .none, "E11", "补齐后不重复就绪")
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e11", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s.startRound(keyMaterialReady: true)
    clock = 10; s.markTargetSeen()
    clock = 20; _ = s.requestConnect()
    s.noteProgress(milestone: "通知已订阅（写特征缺失）", waiting: "等待写特征/重新发现服务")
    let mid = s.exportSummary()
    expect(mid.contains("最后成功 通知已订阅（写特征缺失）") && mid.contains("当前等待 等待写特征/重新发现服务"), "E11", "缺失状态应写入摘要")
    expect(!mid.contains("GATT完整就绪") && !mid.contains("linkReady"), "E11", "缺失时摘要不得报完整就绪")
    clock = 30
    s.iccdFailure(phase: "超时", domain: nil, code: nil)
    let end = s.exportSummary()
    expect(end.contains("首因") && end.contains("超时") && end.contains("失败时等待 等待写特征/重新发现服务") && end.contains("失败来源 超时"), "E11", "等待超时首因应带等待步骤与来源")
    let diskEnd = decodeReports(fs).first.map { FieldSession.summary(for: $0, info: info) } ?? ""
    expect(diskEnd.contains("最后成功 通知已订阅（写特征缺失）") && diskEnd.contains("失败时等待 等待写特征/重新发现服务"), "E11", "离线读回缺失/超时状态一致")
    s.noteProgress(milestone: "GATT完整就绪", waiting: "等待认证帧")
    expect(!s.exportSummary().contains("最后成功 GATT完整就绪"), "E11", "终态后迟到进度不得改写")
}

// E12 仅自研单次观察：官方状态可跳过/本次未测不阻挡流程；本轮结束后补选弹窗目视选项不改首因/结论；不收码。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e12", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10
    s.startRound(keyMaterialReady: true)
    expect(s.report?.officialKeyState == "未知（未核对）" && s.snapshot.officialKeyState == "未知（未核对）", "E12", "未测官方状态不阻挡自研观察")
    s.noteOfficialKeyState(token: "notTested")
    expect(s.snapshot.officialKeyState.hasPrefix("本次未测") && s.report?.officialKeySource == nil, "E12", "本次未测应可跳过且不标外部来源")
    s.noteOfficialKeyState(token: "unknown")
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E12", "官方未测也应能请求连接")
    clock = 40; s.linkReady()
    clock = 50; s.disconnect(domain: "CB", code: 7)
    let firstBefore = s.report?.firstCause
    let statusBefore = s.snapshot.status
    s.notePairingObservation(token: "codeRequired")
    expect(s.report?.pairingObservation == "要求输入配对码" && s.snapshot.pairingObservation == "要求输入配对码", "E12", "弹窗补选应关联本轮")
    expect(s.report?.firstCause == firstBefore && s.snapshot.status == statusBefore, "E12", "弹窗补选不得改首因或状态")
    expect(s.exportSummary().contains("弹窗目视补充: 要求输入配对码 · 来源 用户本轮补充（不收配对码）"), "E12", "摘要应含弹窗目视补充与来源")
    expect(!s.exportSummary().contains("本次未测") && s.exportSummary().contains("官方副卡状态: 未知（未核对）"), "E12", "官方状态记录保持原值")
    let beforeInvalid = s.report?.pairingObservation
    s.notePairingObservation(token: "raw_code_123456")
    expect(s.report?.pairingObservation == beforeInvalid, "E12", "非法 token 应忽略且不保存任何码")
    expect(!s.exportSummary().contains("123456"), "E12", "摘要不得含配对码")
    let disk = decodeReports(fs).first.map { FieldSession.summary(for: $0, info: info) } ?? ""
    expect(disk.contains("弹窗目视补充: 要求输入配对码"), "E12", "离线读回应含弹窗补选")
    expect(disk.contains("首因") && disk.contains("CB") && disk.contains("码 7"), "E12", "离线读回首因不变")
    s.notePairingObservation(token: "noneSeen")
    expect(s.report?.pairingObservation == "未见弹窗" && s.snapshot.vehicleConfirmed == false && s.snapshot.canSendRKE == false, "E12", "未见弹窗不等于激活或车辆确认")
    for (path, data) in fs.files {
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            var dict = obj
            for k in ["pairingObservation", "lastMilestone", "waitingStep"] { dict.removeValue(forKey: k) }
            if let nd = try? JSONSerialization.data(withJSONObject: dict) { fs.files[path] = nd }
        }
    }
    let legacy = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let legacyResult = legacy.recoverOnLaunch()
    if case .loaded = legacyResult {
        expect(legacy.snapshot.pairingObservation == nil && legacy.snapshot.vehicleConfirmed == false, "E12", "旧报告缺选填字段仍可读")
    } else {
        expect(false, "E12", "旧报告缺新字段时应仍可读取")
    }
}

// E12 后续：弹窗细节六场景（未弹窗断开、车机显示数字且手机要求输入、手机要求输入但无码、核对数字、取消后断开、先断开后补记）经模型入口；另验已手动确认/已输入一次；只存固定类别不收数字。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e12detail", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10
    s.startRound(keyMaterialReady: true)
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E12D", "连接请求应受理")
    clock = 40; s.linkReady()
    // 场景1+6：先断开后补记，未见弹窗不改首因。
    clock = 50; s.disconnect(domain: "CB", code: 7)
    let cause1 = s.report?.firstCause
    s.notePairingObservation(token: "noneSeen")
    expect(s.report?.firstCause?.code == cause1?.code && s.report?.firstCause?.domain == cause1?.domain, "E12D", "补记未见弹窗不得改首因")
    expect(s.exportSummary().contains("弹窗目视补充: 未见弹窗"), "E12D", "未见弹窗应入摘要")
    // 场景2：车机显示数字且手机要求输入（只记类别，不收数字）。
    s.notePairingDetail(kind: "source", token: "car")
    s.notePairingDetail(kind: "codeLocation", token: "carScreen")
    s.notePairingDetail(kind: "inputSide", token: "ios")
    s.notePairingDetail(kind: "outcome", token: "cancelled")
    let sum2 = s.exportSummary()
    expect(sum2.contains("弹窗细节: 来源 提示来自车机 · 码位置 本次码显示在车机 · 要求 要求手机输入 · 处理 已取消，未输入"), "E12D", "弹窗细节行应完整入摘要")
    s.notePairingDetail(kind: "codeLocation", token: "987654")
    s.notePairingDetail(kind: "raw", token: "ios")
    expect(!s.exportSummary().contains("987654") && s.report?.pairingCodeLocation == "本次码显示在车机", "E12D", "非白名单/数字 token 应忽略且不保存")
    expect(s.report?.pairingObservation == "未见弹窗", "E12D", "细节补记不得改弹窗目视补充")
    // 实际手动操作：可记录已手动确认 / 已输入一次（仅固定标签，不含数字）。
    s.notePairingDetail(kind: "outcome", token: "confirmed")
    expect(s.exportSummary().contains("处理 已手动确认"), "E12D", "应可记录已手动确认")
    s.notePairingDetail(kind: "outcome", token: "entered")
    expect(s.exportSummary().contains("处理 已手动输入配对码一次"), "E12D", "应可记录已手动输入一次")
    expect(s.report?.pairingOutcome == "已手动输入配对码一次", "E12D", "操作标签应为固定文案")
    let diskEntered = decodeReports(fs).first.map { FieldSession.summary(for: $0, info: info) } ?? ""
    expect(diskEntered.contains("处理 已手动输入配对码一次"), "E12D", "已输入一次应持久化并可离线读回")
    // 场景3：手机要求输入但无码。
    clock = 60; s.startRound(keyMaterialReady: true)
    s.notePairingObservation(token: "codeRequired")
    s.notePairingDetail(kind: "source", token: "ios")
    s.notePairingDetail(kind: "codeLocation", token: "notSeen")
    s.notePairingDetail(kind: "inputSide", token: "ios")
    s.notePairingDetail(kind: "outcome", token: "unknown")
    let sum3 = s.exportSummary()
    expect(sum3.contains("要求输入配对码") && sum3.contains("未看到本次码") && sum3.contains("要求手机输入") && sum3.contains("结果未知"), "E12D", "手机要求输入但无码应可只记类别")
    // 场景4：核对数字一致（断开后补记仍关联本轮）。
    clock = 70; s.markTargetSeen()
    clock = 80; expect(s.requestConnect(), "E12D", "新轮连接应受理")
    clock = 90; s.disconnect(domain: "CB", code: 7)
    s.notePairingObservation(token: "numberMatched")
    s.notePairingDetail(kind: "source", token: "unknown")
    expect(s.exportSummary().contains("核对数字一致") && s.exportSummary().contains("提示来源不明") && s.snapshot.pairingObservation == "核对数字一致", "E12D", "核对数字场景应入本轮")
    // 场景5：出现要求输入码提示后取消未输入，再断开；仍保留本轮摘要与细节。
    clock = 100; s.startRound(keyMaterialReady: true)
    s.notePairingObservation(token: "codeRequired")
    s.notePairingDetail(kind: "outcome", token: "cancelled")
    s.userStop()
    s.disconnect(domain: "CB", code: 7)
    let sum5 = s.exportSummary()
    expect(s.report?.status == "用户已停止" && sum5.contains("处理 已取消，未输入") && sum5.contains("要求输入配对码"), "E12D", "取消后断开仍保留本轮摘要与细节")
    // 离线读回：细节与本轮关联、不含任何数字码。
    let disk = decodeReports(fs).first.map { FieldSession.summary(for: $0, info: info) } ?? ""
    expect(disk.contains("弹窗细节:"), "E12D", "离线读回应含弹窗细节")
    expect(!disk.contains("987654"), "E12D", "离线摘要不得含数字码")
}

// E13 钥匙准备门控：未就绪拒绝且不消耗连接次数；准备完成无需重开整轮；重启不继承历史就绪；并发/换车/已就绪门控。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e13", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10
    s.startRound(keyMaterialReady: false)
    clock = 20; s.markTargetSeen()
    clock = 30
    expect(s.requestConnect(keyReady: false) == false, "E13", "钥匙未就绪必须拒绝连接请求")
    expect(s.report?.logicalAttempts == 0 && s.report?.connectRequests == 0, "E13", "未就绪拒绝不得消耗逻辑尝试或连接次数")
    expect(s.report?.status == "本轮已看到" && s.report?.linkState == "未连接", "E13", "拒绝后状态应保持本轮已看到/未连接")
    expect(s.report?.keyReadyAtConnect == false, "E13", "应记录连接尝试时钥匙未就绪")
    expect(s.exportSummary().contains("连接请求 0") && s.exportSummary().contains("钥匙准备: 连接时 未就绪 · 当前内存 未载入"), "E13", "摘要应显示未消耗请求且连接时未就绪")
    // 扫描中准备完成：无需重开整轮即可连接，且记录连接时已载入
    s.noteKeyMaterialReady(true)
    expect(s.report?.keyMaterialReady == true && s.report?.roundIndex == 1, "E13", "准备完成应同步活动轮且不换轮")
    clock = 40
    expect(s.requestConnect(keyReady: true) == true, "E13", "准备完成后同一轮应允许连接")
    expect(s.report?.connectRequests == 1 && s.report?.keyReadyAtConnect == true, "E13", "连接时应记录钥匙已载入")
    expect(s.exportSummary().contains("钥匙准备: 连接时 已载入 · 当前内存 已载入"), "E13", "摘要应显示连接时钥匙已载入")
    // 重启后不把历史内存就绪当当前就绪
    clock = 50; s.disconnect(domain: "CB", code: 7)
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    _ = restored.recoverOnLaunch()
    expect(restored.report?.keyMaterialReady == false && restored.report?.keyReadyAtConnect == true, "E13", "重启后当前内存钥匙未载入但保留连接时记录")
    // KeyPrepGate：冷启动无网一次/前台重试、并发、准备中切车、已就绪不重复
    var gate = KeyPrepGate()
    let id1 = "user1|VIN1|key1"
    expect(gate.canStart(identity: id1, isReady: false, isEligible: true), "E13", "冷启动缺失可自动准备")
    expect(gate.canStart(identity: id1, isReady: true, isEligible: true) == false, "E13", "已就绪不得重复领取")
    expect(gate.canStart(identity: id1, isReady: false, isEligible: false) == false, "E13", "未登录/未选车/缺 keyId 不得自动准备")
    gate.begin(identity: id1)
    let a1 = gate.attempt
    expect(gate.inFlight && gate.isCurrent(identity: id1, attempt: a1), "E13", "发起后在途")
    expect(gate.canStart(identity: id1, isReady: false, isEligible: true) == false, "E13", "并发触发只执行一次")
    expect(gate.canStart(identity: "user1|VIN2|key2", isReady: false, isEligible: true) == false, "E13", "在途期间任何新触发不并发")
    expect(gate.finish(identity: id1, attempt: a1), "E13", "完成后结束在途")
    expect(gate.canStart(identity: id1, isReady: false, isEligible: true) == false, "E13", "同一身份一次触发失败后不自动重复")
    gate.allowRetry()
    expect(gate.canStart(identity: id1, isReady: false, isEligible: true), "E13", "回前台允许重试一次")
    gate.begin(identity: id1)
    let a2 = gate.attempt
    gate.invalidate()
    expect(gate.isCurrent(identity: id1, attempt: a2) == false && !gate.inFlight, "E13", "准备中切车/退出使旧任务失效")
    expect(gate.finish(identity: id1, attempt: a2) == false, "E13", "旧任务完成不得清除新状态")
    let id2 = "user1|VIN2|key2"
    expect(gate.canStart(identity: id2, isReady: false, isEligible: true), "E13", "切车后新身份可自动准备")
    gate.begin(identity: id2)
    let a3 = gate.attempt
    expect(gate.isCurrent(identity: id2, attempt: a3) && a3 > a2, "E13", "新身份轮次递增")
    // 连接入口共用门控：canConnectIccd 与实际请求入口使用同一 FieldSession.canConnect，四种场景经入口断言。
    let entry: (Bool) -> Bool = { keyReady in
        FieldSession.canConnect(running: true, linkUp: false, connecting: false, conflict: false,
                                targetFresh: true, armed: false, probing: false, hasTarget: true,
                                ended: false, keyReady: keyReady)
    }
    expect(entry(false) == false, "E13", "冷启动无网无钥匙：连接入口拒绝，不消耗请求次数")
    expect(entry(true), "E13", "扫描中准备完成：连接入口允许")
    expect(FieldSession.canConnect(running: true, linkUp: false, connecting: false, conflict: false,
                                   targetFresh: true, armed: false, probing: false, hasTarget: true,
                                   ended: false, keyReady: true), "E13", "钥匙已就绪：连接入口允许")
    expect(FieldSession.canConnect(running: true, linkUp: false, connecting: true, conflict: false,
                                   targetFresh: true, armed: false, probing: false, hasTarget: true,
                                   ended: false, keyReady: false) == false, "E13", "准备中切车（旧身份未就绪）：连接入口拒绝")
    expect(FieldSession.canConnect(running: true, linkUp: false, connecting: false, conflict: false,
                                   targetFresh: true, armed: false, probing: false, hasTarget: true,
                                   ended: false, keyReady: false) == false, "E13", "未就绪时即便其余条件满足也拒绝")
}

// E13 手动/自动共用协调器（假服务调用计数）：自动在途→手动拒绝总计 1；手动 403 后回前台仍 1；手动超时不立即重发；成功不重复；换车/退出清空。
do {
    let id = "user1|VIN1|key1"
    var calls = 0
    // 场景1：自动在途再点手动 → 只发出 1 次；在途时回前台（forceRetry）不并发；成功后不重复。
    var c1 = KeyPrepController()
    let d1 = c1.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d1 { calls += 1 } else { expect(false, "E13C", "自动入口应启动") }
    let a1 = c1.gate.attempt
    expect(c1.inFlight && !c1.blocked && !c1.offline, "E13C", "自动下载在途状态")
    if case .refusedBusy = c1.startManual(identity: id, eligible: true) {} else { expect(false, "E13C", "自动在途时手动应被拒绝") }
    if case .refusedBusy = c1.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true) {} else { expect(false, "E13C", "在途时回前台不得并发") }
    expect(calls == 1, "E13C", "自动在途再点手动总计仅 1 次请求")
    expect(c1.finish(identity: id, attempt: a1, result: .loaded), "E13C", "自动成功结果应被接受")
    expect(!c1.inFlight && !c1.blocked && !c1.offline, "E13C", "自动成功清在途/暂停/离线")
    if case .alreadyReady = c1.startAuto(identity: id, isReady: true, eligible: true, forceRetry: true) {} else { expect(false, "E13C", "已就绪回前台不得重复") }
    expect(calls == 1, "E13C", "正常成功不重复")

    // 场景2：手动 403 → 暂停自动；回前台/再次触发仍不自动请求；明确手动重试只发一次且仍暂停自动。
    var c2 = KeyPrepController()
    let d2 = c2.startManual(identity: id, eligible: true)
    if case .started(_) = d2 { calls += 1 } else { expect(false, "E13C", "手动入口应启动") }
    let m2 = c2.gate.attempt
    if case .refusedBusy = c2.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false) {} else { expect(false, "E13C", "手动在途时自动不得并发") }
    expect(c2.finish(identity: id, attempt: m2, result: .blocked), "E13C", "手动 403 结果应被接受")
    expect(c2.blocked && !c2.inFlight, "E13C", "手动 403 应暂停自动准备")
    let callsAfter403 = calls
    if case .refusedIneligible = c2.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false) {} else { expect(false, "E13C", "拒绝后自动触发应被拒") }
    if case .refusedIneligible = c2.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true) {} else { expect(false, "E13C", "拒绝后回前台不得解除暂停") }
    expect(calls == callsAfter403, "E13C", "手动 403 后回前台仍总计 1 次请求")
    let d2b = c2.startManual(identity: id, eligible: true)
    if case .started(_) = d2b { calls += 1 } else { expect(false, "E13C", "暂停自动后手动明确重试可发起") }
    let m2b = c2.gate.attempt
    _ = c2.finish(identity: id, attempt: m2b, result: .blocked)
    expect(c2.blocked && calls == callsAfter403 + 1, "E13C", "手动重试仅一次且仍暂停自动")

    // 场景3：手动超时（离线）→ 结束后立即触发自动（run defer, forceRetry=false）不重发；回前台才允许再试一次；再成功后不重复。
    var c3 = KeyPrepController()
    let d3 = c3.startManual(identity: id, eligible: true)
    if case .started(_) = d3 { calls += 1 } else { expect(false, "E13C", "手动入口应启动") }
    let m3 = c3.gate.attempt
    expect(c3.finish(identity: id, attempt: m3, result: .offline), "E13C", "手动超时结果应被接受")
    expect(c3.offline && !c3.blocked && !c3.inFlight, "E13C", "手动超时应记离线不暂停")
    let callsAfterTimeout = calls
    if case .refusedAttempted = c3.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false) {} else { expect(false, "E13C", "手动超时后不得立即自动重发") }
    expect(calls == callsAfterTimeout, "E13C", "手动超时后不立即重发")
    let d3b = c3.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = d3b { calls += 1 } else { expect(false, "E13C", "回前台可重试一次") }
    let a3 = c3.gate.attempt
    expect(c3.inFlight && !c3.offline, "E13C", "回前台重试置在途")
    if case .refusedBusy = c3.startManual(identity: id, eligible: true) {} else { expect(false, "E13C", "重试在途手动拒绝") }
    if case .refusedBusy = c3.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true) {} else { expect(false, "E13C", "重试在途回前台不并发") }
    expect(calls == callsAfterTimeout + 1, "E13C", "重试在途仍只 1 次")
    expect(c3.finish(identity: id, attempt: a3, result: .loaded), "E13C", "重试成功结果应被接受")
    if case .alreadyReady = c3.startAuto(identity: id, isReady: true, eligible: true, forceRetry: true) {} else { expect(false, "E13C", "成功后再回前台不重复") }

    // 场景4：准备中切车/退出 → invalidate 使在途失效、迟到结果丢弃；新身份可自动准备且成功后不重复。
    var c4 = KeyPrepController()
    let d4 = c4.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d4 { calls += 1 } else { expect(false, "E13C", "自动入口应启动") }
    let a4 = c4.gate.attempt
    c4.invalidate()
    expect(!c4.inFlight && !c4.blocked && !c4.offline, "E13C", "切车/退出清空在途与标记")
    expect(c4.finish(identity: id, attempt: a4, result: .loaded) == false, "E13C", "旧身份迟到结果不得生效")
    let id2 = "user1|VIN2|key2"
    let d4b = c4.startAuto(identity: id2, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d4b { calls += 1 } else { expect(false, "E13C", "新身份可自动准备") }
    let a4b = c4.gate.attempt
    expect(a4b > a4, "E13C", "新身份尝试代号递增")
    expect(c4.finish(identity: id2, attempt: a4b, result: .loaded), "E13C", "新身份成功结果应被接受")
    if case .alreadyReady = c4.startAuto(identity: id2, isReady: true, eligible: true, forceRetry: true) {} else { expect(false, "E13C", "新身份成功后不重复") }
    expect(calls == 7, "E13C", "假服务总调用计数与预期一致")
}

// E13Q 查询钥匙在途保护：自动/手动下载在途时查询入口拒绝（不清状态、不并发）；迟到旧结果不覆盖新状态；回前台/查询后不重复准备。
do {
    let id = "user1|VIN1|key1"
    var calls = 0
    var c = KeyPrepController()
    let d = c.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d { calls += 1 } else { expect(false, "E13Q", "自动入口应启动") }
    let a = c.gate.attempt
    expect(c.canStartQuery() == false, "E13Q", "自动准备在途时查询入口应被拒绝")
    expect(c.inFlight && c.gate.attempt == a && calls == 1, "E13Q", "拒绝查询后在途代号不变且不新增请求")
    expect(c.finish(identity: id, attempt: a, result: .loaded), "E13Q", "在途自动结果按当前代号生效一次")
    expect(c.canStartQuery(), "E13Q", "在途结束后允许查询")
    if case .alreadyReady = c.startAuto(identity: id, isReady: true, eligible: true, forceRetry: true) {} else { expect(false, "E13Q", "已就绪后回前台不重复准备") }
    expect(calls == 1, "E13Q", "查询被拒场景无重复准备请求")
    // 准备中切车/换编号/退出：invalidate 使旧请求迟到不覆盖新状态；新身份只准备一次。
    var c2 = KeyPrepController()
    let d2 = c2.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d2 { calls += 1 } else { expect(false, "E13Q", "自动入口应启动") }
    let old = c2.gate.attempt
    c2.invalidate()
    expect(c2.canStartQuery(), "E13Q", "失效后查询入口可用")
    expect(c2.finish(identity: id, attempt: old, result: .loaded) == false, "E13Q", "旧结果迟到不得覆盖新状态")
    let id2 = "user1|VIN1|key2"
    let d3 = c2.startAuto(identity: id2, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d3 { calls += 1 } else { expect(false, "E13Q", "新编号可自动准备") }
    let cur = c2.gate.attempt
    expect(cur > old && c2.finish(identity: id2, attempt: cur, result: .loaded), "E13Q", "新身份结果生效且代号递增")
    // 手动在途时查询同样拒绝；结束后查询可用。
    var c3 = KeyPrepController()
    let d4 = c3.startManual(identity: id, eligible: true)
    if case .started(_) = d4 { calls += 1 } else { expect(false, "E13Q", "手动入口应启动") }
    expect(c3.canStartQuery() == false, "E13Q", "手动下载在途时查询入口也应被拒绝")
    _ = c3.finish(identity: id, attempt: c3.gate.attempt, result: .offline)
    expect(c3.canStartQuery() && c3.offline, "E13Q", "手动超时结束后可查询且保持离线标记")
    // 离线/暂停不影响查询入口（查询是明确用户操作），但查询后不会自动重试被暂停的下载。
    var c4 = KeyPrepController()
    let d5 = c4.startManual(identity: id, eligible: true)
    if case .started(_) = d5 { calls += 1 } else { expect(false, "E13Q", "手动入口应启动") }
    _ = c4.finish(identity: id, attempt: c4.gate.attempt, result: .blocked)
    expect(c4.canStartQuery(), "E13Q", "暂停自动后仍允许手动查询")
    if case .refusedIneligible = c4.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true) {} else { expect(false, "E13Q", "暂停状态不因查询入口解除") }
    expect(calls == 5, "E13Q", "E13Q 假服务总调用计数与预期一致")
}

// E13T 查询后文案从实时状态派生：等待/成功/离线/拒绝/未启动各态文案正确，三种异步结果完成后均不再显示“正在自动准备”。
do {
    let id = "user1|VIN1|key1"
    var c = KeyPrepController()
    let d1 = c.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = d1 {} else { expect(false, "E13T", "查询后自动准备应启动") }
    let a1 = c.gate.attempt
    expect(c.queryStatusText(isReady: false) == "查询成功，正在自动准备钥匙…", "E13T", "准备在途提示正在自动准备")
    expect(c.queryStatusText(isReady: false).contains("正在自动准备"), "E13T", "在途文案应提示正在准备")
    // 结果1：成功 → 已载入（不再提示正在准备）。
    _ = c.finish(identity: id, attempt: a1, result: .loaded)
    expect(c.queryStatusText(isReady: true) == "查询成功，钥匙已载入（车辆未确认）。", "E13T", "成功文案应为已载入")
    expect(!c.queryStatusText(isReady: true).contains("正在"), "E13T", "成功后不得残留正在准备")
    // 结果2：离线（超时/断网）→ 缺网络提示（不再提示正在准备）。
    var c2 = KeyPrepController()
    let d2 = c2.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = d2 {} else { expect(false, "E13T", "离线场景应启动") }
    _ = c2.finish(identity: id, attempt: c2.gate.attempt, result: .offline)
    expect(c2.queryStatusText(isReady: false) == "查询成功，缺网络：联网回到前台后自动准备。", "E13T", "离线文案应提示缺网络")
    expect(!c2.queryStatusText(isReady: false).contains("正在"), "E13T", "离线后不得残留正在准备")
    // 结果3：明确拒绝（403/缺材料）→ 已暂停（不再提示正在准备）。
    var c3 = KeyPrepController()
    let d3 = c3.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = d3 {} else { expect(false, "E13T", "拒绝场景应启动") }
    _ = c3.finish(identity: id, attempt: c3.gate.attempt, result: .blocked)
    expect(c3.queryStatusText(isReady: false) == "查询成功，已暂停自动准备（请先确认绑定或授权）。", "E13T", "拒绝文案应提示已暂停")
    expect(!c3.queryStatusText(isReady: false).contains("正在"), "E13T", "拒绝后不得残留正在准备")
    // 未启动/回前台前兜底文案也不提示正在准备；已暂停后即使调用失败也不回到正在准备。
    var c4 = KeyPrepController()
    expect(c4.queryStatusText(isReady: false) == "查询成功，尚未自动准备钥匙（可手动下载或回前台重试）。", "E13T", "兜底文案不报正在准备")
    expect(!c4.queryStatusText(isReady: false).contains("正在"), "E13T", "兜底文案不得含正在")
    // 迟到结果被丢弃时不改变当前文案（旧尝试不影响新状态）。
    var c5 = KeyPrepController()
    let d5 = c5.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = d5 {} else { expect(false, "E13T", "迟到场景应启动") }
    let oldAttempt = c5.gate.attempt
    c5.invalidate()
    expect(c5.finish(identity: id, attempt: oldAttempt, result: .loaded) == false, "E13T", "旧结果不得生效")
    expect(c5.queryStatusText(isReady: false) == "查询成功，尚未自动准备钥匙（可手动下载或回前台重试）。", "E13T", "丢弃旧结果后文案不变")
}

// E13U 查询提示归属当前车辆（REVIEW 13:11）：A 车查询成功提示仅在当前身份仍为 A 时显示；切到 B 或清空 VIN 后不显示 A 的结果，旧响应/旧结果不改变当前提示。
do {
    let a = "user1|VINA|keyA"
    let b = "user1|VINB|keyB"
    let cleared = "user1||keyA"
    expect(KeyPrepController.queryStatusVisible(queryIdentity: a, currentIdentity: a), "E13U", "同一车辆应显示查询提示")
    expect(KeyPrepController.queryStatusVisible(queryIdentity: a, currentIdentity: b) == false, "E13U", "切到 B 车不得显示 A 的查询提示")
    expect(KeyPrepController.queryStatusVisible(queryIdentity: a, currentIdentity: cleared) == false, "E13U", "清空 VIN 不得显示 A 的查询提示")
    expect(KeyPrepController.queryStatusVisible(queryIdentity: nil, currentIdentity: a) == false, "E13U", "未查询成功不显示查询提示")
    expect(KeyPrepController.queryStatusVisible(queryIdentity: "", currentIdentity: "") == false, "E13U", "空身份不显示查询提示")
    // 旧响应/旧结果不覆盖新状态：A 自动准备在途 → 切车 invalidate → B 自动准备开始；A 迟到结果被丢弃，当前提示仍是 B 的进行中。
    var c = KeyPrepController()
    let dA = c.startAuto(identity: a, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = dA {} else { expect(false, "E13U", "A 自动准备应启动") }
    let oldA = c.gate.attempt
    c.invalidate()
    let dB = c.startAuto(identity: b, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = dB {} else { expect(false, "E13U", "B 自动准备应启动") }
    let curB = c.gate.attempt
    expect(KeyPrepController.queryStatusVisible(queryIdentity: a, currentIdentity: b) == false, "E13U", "B 车在途不显示 A 的结果")
    expect(c.finish(identity: a, attempt: oldA, result: .loaded) == false, "E13U", "A 旧结果迟到不得生效")
    expect(c.queryStatusText(isReady: false) == "查询成功，正在自动准备钥匙…", "E13U", "B 当前提示仍是 B 的进行中")
    expect(c.finish(identity: b, attempt: curB, result: .loaded), "E13U", "B 结果生效")
    expect(c.queryStatusText(isReady: true) == "查询成功，钥匙已载入（车辆未确认）。", "E13U", "B 完成提示已载入")
    // 清空 VIN 后即使结果仍有效，归属比较也让旧提示不显示。
    expect(KeyPrepController.queryStatusVisible(queryIdentity: b, currentIdentity: cleared) == false, "E13U", "清空 VIN 后 B 提示不显示")
}

// E13N 冷启动断网分类：离线/DNS类 URLError 归 .offline（缺网络、回前台重试一次），不误判 .blocked；明确拒绝的暂停不因离线解除。
do {
    let id = "user1|VIN1|KEY1"
    let offlineCodes: [URLError.Code] = [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost,
                                         .cannotFindHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff]
    for code in offlineCodes {
        expect(FieldSession.isOfflineNetworkCode(code), "E13N", "离线类错误应归为可重试离线：\(code.rawValue)")
    }
    let otherCodes: [URLError.Code] = [.badServerResponse, .userAuthenticationRequired, .secureConnectionFailed, .cancelled, .unsupportedURL]
    for code in otherCodes {
        expect(FieldSession.isOfflineNetworkCode(code) == false, "E13N", "非离线错误不得误归离线：\(code.rawValue)")
    }
    var c = KeyPrepController()
    let d1 = c.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false)
    if case .started(_) = d1 {} else { expect(false, "E13N", "冷启动自动准备应启动") }
    let a1 = c.gate.attempt
    expect(c.finish(identity: id, attempt: a1, result: .offline), "E13N", "断网结果应被接受")
    expect(c.offline && !c.blocked && !c.inFlight, "E13N", "冷启动断网应为离线可重试，不得误判暂停")
    if case .refusedAttempted = c.startAuto(identity: id, isReady: false, eligible: true, forceRetry: false) {} else { expect(false, "E13N", "同一触发不得立即重发") }
    let d2 = c.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true)
    if case .started(_) = d2 {} else { expect(false, "E13N", "联网回前台应重试一次") }
    expect(c.inFlight && !c.offline, "E13N", "回前台重试清除离线标记")
    _ = c.finish(identity: id, attempt: c.gate.attempt, result: .loaded)
    // 明确拒绝后的手动重试遇断网：保留 blocked，不因 .offline 解除暂停。
    var c2 = KeyPrepController()
    let m1 = c2.startManual(identity: id, eligible: true)
    if case .started(_) = m1 {} else { expect(false, "E13N", "手动入口应启动") }
    _ = c2.finish(identity: id, attempt: c2.gate.attempt, result: .blocked)
    let m2 = c2.startManual(identity: id, eligible: true)
    if case .started(_) = m2 {} else { expect(false, "E13N", "暂停后手动重试仍可启动") }
    _ = c2.finish(identity: id, attempt: c2.gate.attempt, result: .offline)
    expect(c2.blocked && c2.offline, "E13N", "明确拒绝后的手动重试遇断网应保留暂停标记")
    if case .refusedIneligible = c2.startAuto(identity: id, isReady: false, eligible: true, forceRetry: true) {} else { expect(false, "E13N", "暂停后回前台不得自动恢复") }
}

// E15 短时断开/迟到断开一致性：等待外部确认超时（未确认）后迟到 CB/7 只记后续错误，不改首因，也不抹掉“本地响应已发”事实。
// 注：此处直接调用 deadline() 是引擎级模拟；生产可见超时来自 IccdBleClient 的连接/订阅计时器（就绪时已撤销），未发现本地已发后的专用确认计时入口，不代表实机会自动进入该状态。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e15", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E15", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 50; s.localResponseReturned()
    expect(s.report?.localResponseSent == true, "E15", "本地响应已发送")
    clock = 60; s.deadline()
    expect(s.report?.status == "未确认" && s.report?.localResponseSent == true, "E15", "等待确认超时应为未确认且保留本地响应已发")
    clock = 70
    s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    let r = s.report
    expect(r?.status == "未确认", "E15", "迟到断开不得改写终态状态")
    expect(r?.firstCause?.isTimeout == true && r?.firstCause?.domain == "无", "E15", "首因仍为超时首因")
    expect(r?.laterErrors.last?.domain == "CB" && r?.laterErrors.last?.code == 7 && r?.laterErrors.last?.isLate == true, "E15", "迟到断开应记为 isLate=true 的后续错误")
    expect(r?.localResponseSent == true, "E15", "迟到断开不得抹掉本地响应已发事实")
    expect(s.snapshot.localResponseSent == false && s.snapshot.linkUp == false, "E15", "终态实时快照清空已发/链路（历史事实保留在报告与摘要）")
    let mem = s.exportSummary()
    expect(mem.contains("本地响应已发 是") && mem.contains("迟到 是") && mem.contains("错误域 CB") && mem.contains("码 7"), "E15", "摘要应保留事实并标出迟到")
    let disk = decodeReports(fs).first.map { FieldSession.summary(for: $0, info: info) } ?? ""
    expect(disk == mem, "E15", "离线读回摘要应与内存摘要一致")
    // E15A：同一内存文件系统新建第二个 FieldSession 模拟关掉 App 后重启恢复。
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let loadResult = restored.recoverOnLaunch()
    if case .loaded = loadResult {} else { expect(false, "E15A", "重启应读取到已结束报告") }
    expect(restored.report?.status == "未确认" && restored.report?.localResponseSent == true, "E15A", "恢复后报告保留未确认与本地响应已发历史事实")
    expect(restored.report?.firstCause?.isTimeout == true && restored.report?.firstCause?.domain == "无", "E15A", "恢复后保留超时首因")
    expect(restored.report?.laterErrors.last?.domain == "CB" && restored.report?.laterErrors.last?.code == 7 && restored.report?.laterErrors.last?.isLate == true, "E15A", "恢复后保留迟到 CB/7")
    expect(restored.snapshot.localResponseSent == false && restored.snapshot.linkUp == false && restored.snapshot.connecting == false, "E15A", "恢复后实时链路/认证状态必须清零")
    expect(restored.snapshot.canConnect == false && restored.snapshot.canCancelConnect == false && restored.snapshot.canSendRKE == false, "E15A", "恢复后操作权限全部关闭")
    expect(restored.snapshot.vehicleConfirmed == false && restored.report?.vehicleConfirmed == false, "E15A", "恢复后车辆确认仍为未知")
    expect(restored.report?.keyMaterialReady == false && restored.report?.targetFresh == false, "E15A", "恢复后不假定钥匙或目标可用")
    expect(restored.report?.ended == true && restored.snapshot.ended == true, "E15A", "恢复后仍为已结束报告")
    let live = restored.exportSummary()
    let stored = restored.latestStoredSummary()
    let pick: (String, String) -> String? = { text, prefix in
        text.components(separatedBy: "\n").first { $0.hasPrefix(prefix) }
    }
    for key in ["版本 ", "轮次 ", "首因:", "最后可靠阶段", "后续错误1:"] {
        expect(pick(live, key) != nil && pick(live, key) == pick(stored, key), "E15A", "重启后 \(key) 行应一致：live=\(pick(live, key) ?? "nil") stored=\(pick(stored, key) ?? "nil")")
    }
    for text in [live, stored] {
        expect(text.contains("本地响应已发 是") && text.contains("超时 是") && text.contains("错误域 CB") && text.contains("码 7") && text.contains("迟到 是"), "E15A", "重启后实时导出与最近保存都保留已发/超时首因/迟到 CB/7")
    }
    expect(live.contains("恢复: 已从本机恢复上次摘要"), "E15A", "实时摘要标明来自恢复（仅恢复提示与磁盘不同）")
    expect(live.contains("当前内存 未载入"), "E15A", "恢复后当前内存钥匙为未载入")
}

// E15B 对照（REVIEW 00:49 修订）：本地响应已发后先收到系统断开（未到确认超时）→ 首因系统断开 CB/7 非迟到，历史「本地响应已发」保留为是，实时权限清零；重启一致。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e15b", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E15B", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 50; s.localResponseReturned()
    clock = 60; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    let r = s.report
    expect(r?.status == "断开" && r?.firstCause?.domain == "CB" && r?.firstCause?.code == 7 && r?.firstCause?.isLate == false, "E15B", "先断开应记系统断开首因且非迟到")
    expect(r?.firstCause?.source == "系统断开" && r?.firstCause?.phase == "本地已发送" && r?.firstCause?.isTimeout == false, "E15B", "先断开来源系统断开、阶段本地已发送、非超时")
    expect(r?.laterErrors.isEmpty == true, "E15B", "先断开不应写入后续错误")
    expect(r?.localResponseSent == true, "E15B", "先断开保留已发生的本地响应已发历史事实")
    expect(s.snapshot.localResponseSent == false && s.snapshot.linkUp == false && s.snapshot.canSendRKE == false, "E15B", "先断开实时状态与操作权限清零")
    expect(s.exportSummary().contains("本地响应已发 是") && s.exportSummary().contains("链路 未连接"), "E15B", "先断开摘要同时显示已发是且链路未连接，不矛盾")
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let loadResult = restored.recoverOnLaunch()
    if case .loaded = loadResult {} else { expect(false, "E15B", "重启应读取到已结束报告") }
    let live = restored.exportSummary()
    let stored = restored.latestStoredSummary()
    let pick: (String, String) -> String? = { text, prefix in
        text.components(separatedBy: "\n").first { $0.hasPrefix(prefix) }
    }
    let first = pick(live, "首因:") ?? ""
    expect(first.contains("阶段 本地已发送") && first.contains("错误域 CB") && first.contains("码 7") && first.contains("超时 否"), "E15B", "先断开重启后首因仍为 CB/7 且非超时")
    expect(live.contains("本地响应已发 是") && stored.contains("本地响应已发 是"), "E15B", "先断开重启后两份摘要都保留已发是")
    expect(live.contains("迟到 是") == false && stored.contains("迟到 是") == false, "E15B", "先断开无迟到后续错误")
    expect(restored.snapshot.localResponseSent == false && restored.snapshot.linkUp == false && restored.snapshot.canSendRKE == false, "E15B", "先断开重启后实时状态与操作权限清零")
    for key in ["版本 ", "轮次 ", "首因:", "最后可靠阶段"] {
        expect(pick(live, key) != nil && pick(live, key) == pick(stored, key), "E15B", "先断开重启后 \(key) 行实时与磁盘一致")
    }
}

// E15C 对照：本地响应尚未回发（发送前）就先断开 → 首因 CB/7，本地响应已发为否，实时状态清零；重启一致。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e15c", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E15C", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 50; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    let r = s.report
    expect(r?.status == "断开" && r?.firstCause?.domain == "CB" && r?.firstCause?.code == 7 && r?.firstCause?.isLate == false, "E15C", "发送前断开应记 CB/7 首因且非迟到")
    expect(r?.localResponseSent == false, "E15C", "发送前断开本地响应已发应为否")
    expect(s.exportSummary().contains("本地响应已发 否"), "E15C", "发送前断开摘要为未发")
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    _ = restored.recoverOnLaunch()
    expect(restored.exportSummary().contains("本地响应已发 否") && restored.latestStoredSummary().contains("本地响应已发 否"), "E15C", "发送前断开重启后两份摘要都为未发")
    expect(restored.snapshot.localResponseSent == false && restored.snapshot.linkUp == false && restored.snapshot.canSendRKE == false, "E15C", "发送前断开重启后实时状态与操作权限清零")
}

// E16 通知诊断（生产共用入口 FieldSession.noteNotify）：订阅→FFE1 1字节→其他通知→CB/7；重复不逐包写盘；重启一致；换轮迟到隔离；先断开/未订阅对照。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e16", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    let token = s.currentRoundId ?? ""
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E16", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 45
    s.noteNotify(.subscribeOK(source: "FFE1"), roundToken: token)
    s.noteNotify(.subscribeOK(source: "其他来源"), roundToken: token)
    let seq0 = s.report?.saveSeqPersisted ?? -1
    clock = 50; s.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: token)
    let seq1 = s.report?.saveSeqPersisted ?? -1
    expect(seq1 > seq0, "E16", "首次收到通知应落盘一次")
    for _ in 0..<5 { clock += 5; s.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: token) }
    expect(s.report?.saveSeqPersisted == seq1, "E16", "重复同类通知不得每包写盘，实际 seq \(s.report?.saveSeqPersisted ?? -1) vs \(seq1)")
    let ffe1 = s.report?.notifyDiag?.first { $0.source == "FFE1" }
    expect(ffe1?.count == 6 && ffe1?.oneByte == 6 && ffe1?.otherLen == 0 && ffe1?.unparsedCallbacks == 6, "E16", "FFE1 应聚合 6 次 1 字节未解析")
    expect(ffe1?.firstMs == 40 && ffe1?.lastMs == 65, "E16", "FFE1 首次/末次相对时间应为 40ms/65ms，实际 \(String(describing: ffe1?.firstMs))/\(String(describing: ffe1?.lastMs))")
    let seq2 = s.report?.saveSeqPersisted ?? -1
    clock = 80; s.noteNotify(.received(source: "其他来源", length: 15, parse: .buffered), roundToken: token)
    expect((s.report?.saveSeqPersisted ?? -1) > seq2, "E16", "其他长度类别首次出现应落盘一次")
    let seq3 = s.report?.saveSeqPersisted ?? -1
    clock = 85; s.noteNotify(.received(source: "其他来源", length: 15, parse: .buffered), roundToken: token)
    expect(s.report?.saveSeqPersisted == seq3, "E16", "第二次 buffered 同长度回调只在内存聚合")
    clock = 90; s.noteNotify(.received(source: "其他来源", length: 15, parse: .complete), roundToken: token)
    expect(s.report?.saveSeqPersisted == seq3 + 1, "E16", "首次 complete 解析类别应额外落盘一次")
    // 在任何其他写入前，只读从同一存储核对已持久化的完整帧 1、分片缓存 2（E16E）。
    let persistedOther = decodeReports(fs).first?.notifyDiag?.first { $0.source == "其他来源" }
    expect(persistedOther?.parsedFrames == 1 && persistedOther?.bufferedFragments == 2 && persistedOther?.count == 3 && persistedOther?.otherLen == 3, "E16", "首次 complete 落盘后磁盘应含完整帧1/分片缓存2/回调3")
    let other = s.report?.notifyDiag?.first { $0.source == "其他来源" }
    expect(other?.count == 3 && other?.otherLen == 3 && other?.oneByte == 0 && other?.bufferedFragments == 2 && other?.parsedFrames == 1, "E16", "其他来源应聚合 3 次其他长度(分片缓存2/完整帧1)")
    let mid = s.exportSummary()
    expect(mid.contains("通知诊断 FFE1: 收到但含义未知 · 订阅成功 · 回调 6 次(1字节 6/其他长度 0) · 解析 完整帧 0/分片缓存 0/未解析 6 · 首次 40ms 末次 65ms"), "E16", "FFE1 诊断行不符：\(mid)")
    expect(mid.contains("通知诊断 其他来源: 收到但含义未知 · 订阅成功 · 回调 3 次(1字节 0/其他长度 3) · 解析 完整帧 1/分片缓存 2/未解析 0"), "E16", "其他来源诊断行不符")
    expect(!mid.contains("配对失败") && !mid.contains("激活成功") && !mid.contains("已配对"), "E16", "短通知不得被定性为配对失败或激活成功")
    clock = 95; s.noteNotify(.receiveFailed(source: "FFE1", domain: "CB", code: 7), roundToken: token)
    clock = 100; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    clock = 110; s.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: token)
    let end = s.exportSummary()
    expect(s.report?.notifyDiag?.first(where: { $0.source == "FFE1" })?.count == 6 && s.report?.notifyDiag?.first(where: { $0.source == "FFE1" })?.errorCount == 1 && s.report?.notifyDiag?.first(where: { $0.source == "FFE1" })?.lastError == "CB/7", "E16", "接收错误域码记录且终态后迟到回调不得计数")
    expect(end.contains("接收错误 1 次 最近 CB/7"), "E16", "摘要应显示接收错误域码")
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let loadResult = restored.recoverOnLaunch()
    if case .loaded = loadResult {} else { expect(false, "E16", "重启应读取报告") }
    let live = restored.exportSummary()
    let stored = restored.latestStoredSummary()
    for text in [live, stored] {
        expect(text.contains("通知诊断 FFE1: 收到但含义未知 · 订阅成功 · 回调 6 次(1字节 6/其他长度 0) · 解析 完整帧 0/分片缓存 0/未解析 6 · 首次 40ms 末次 65ms · 接收错误 1 次 最近 CB/7"), "E16", "重启后 FFE1 诊断不一致")
        expect(text.contains("通知诊断 其他来源: 收到但含义未知 · 订阅成功 · 回调 3 次(1字节 0/其他长度 3) · 解析 完整帧 1/分片缓存 2/未解析 0"), "E16", "重启后其他来源诊断不一致")
    }
    expect(!live.contains("AA:BB") && !stored.contains("AA:BB"), "E16", "诊断摘要不得含原始内容/帧头")
    // 换轮迟到隔离：上一轮令牌的通知回调不得写入新轮；新轮未订阅/订阅后未收到状态正确。
    clock = 200; s.startRound(keyMaterialReady: true)
    let token2 = s.currentRoundId ?? ""
    expect(token2 != token && !token2.isEmpty, "E16", "新轮编号应不同")
    clock = 210; s.markTargetSeen()
    clock = 220; expect(s.requestConnect(), "E16", "新轮连接应受理")
    clock = 230; s.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: token)
    expect(s.report?.notifyDiag == nil, "E16", "旧轮迟到通知不得写入新轮")
    s.noteNotify(.subscribeOK(source: "FFE1"), roundToken: token2)
    let nextSum = s.exportSummary()
    expect(nextSum.contains("通知诊断 FFE1: 订阅后未收到") && nextSum.contains("通知诊断 其他来源: 未订阅"), "E16", "新轮应区分订阅后未收到与未订阅：\(nextSum)")
    expect(nextSum.contains("订阅无") && !nextSum.contains("回调 1 次"), "E16", "未订阅来源不得出现回调计数")
}

// E16B 先断开对照：订阅成功即断开→订阅后未收到；未订阅来源保持未订阅；断开后迟到回调不写入；全程无订阅事件则不编造诊断。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e16b", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    let token = s.currentRoundId ?? ""
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E16B", "连接请求应受理")
    clock = 40; s.linkReady()
    s.noteNotify(.subscribeOK(source: "FFE1"), roundToken: token)
    clock = 50; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    clock = 60; s.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: token)
    let sum = s.exportSummary()
    expect(sum.contains("通知诊断 FFE1: 订阅后未收到") && sum.contains("通知诊断 其他来源: 未订阅"), "E16B", "先断开对照状态不符")
    expect(s.report?.notifyDiag?.first(where: { $0.source == "FFE1" })?.count == 0, "E16B", "断开后迟到回调不得计数")
    // 无任何订阅/通知事件即断开的另一轮：不生成诊断行。
    clock = 100; s.startRound(keyMaterialReady: true)
    let t2 = s.currentRoundId ?? ""
    clock = 110; s.markTargetSeen()
    clock = 120; expect(s.requestConnect(), "E16B", "连接请求应受理")
    clock = 130; s.linkReady()
    clock = 140; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    s.noteNotify(.subscribeOK(source: "FFE1"), roundToken: t2)
    expect(s.report?.notifyDiag == nil && !s.exportSummary().contains("通知诊断"), "E16B", "无订阅/通知事件或终态后事件不得编造诊断")
}

// E17 手动停止保留已发历史：已发→停止→断开→补记弹窗→重启；实时权限关闭、停止意图明确、车辆确认未知、补记不改首因。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e17", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E17", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 50; s.localResponseReturned()
    expect(s.report?.localResponseSent == true, "E17", "本地响应已发")
    clock = 60; s.userStop()
    expect(s.report?.status == "用户已停止" && s.report?.stopReason == "用户停止" && s.report?.userStopRequested == true, "E17", "停止意图明确")
    expect(s.report?.localResponseSent == true, "E17", "手动停止不得抹掉已发历史")
    expect(s.snapshot.localResponseSent == false && s.snapshot.linkUp == false && s.snapshot.canSendRKE == false && s.snapshot.canConnect == false, "E17", "停止后实时连接/操作权限关闭")
    clock = 70; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    expect(s.report?.disconnectAfterStop == true && s.report?.laterErrors.last?.isLate == true, "E17", "停止后断开只记停止后/迟到")
    expect(s.report?.localResponseSent == true && s.report?.firstCause == nil, "E17", "停止后断开不得清已发历史或生成系统首因")
    clock = 500
    s.notePairingObservation(token: "codeRequired")
    s.notePairingDetail(kind: "outcome", token: "cancelled")
    expect(s.report?.firstCause == nil && s.report?.status == "用户已停止" && s.report?.localResponseSent == true, "E17", "补记不改首因/状态/已发历史")
    expect(s.report?.pairingObservation == "要求输入配对码", "E17", "补记关联本轮")
    let mem = s.exportSummary()
    expect(mem.contains("本地响应已发 是") && mem.contains("用户停止 是") && mem.contains("弹窗目视补充: 要求输入配对码 · 来源 用户本轮补充（不收配对码）"), "E17", "摘要保留已发历史、停止意图与补记来源")
    let restored = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let loadResult = restored.recoverOnLaunch()
    if case .loaded = loadResult {} else { expect(false, "E17", "重启应读取报告") }
    let live = restored.exportSummary()
    let stored = restored.latestStoredSummary()
    expect(live.contains("本地响应已发 是") && stored.contains("本地响应已发 是"), "E17", "重启后两份摘要仍保留已发历史")
    expect(restored.snapshot.localResponseSent == false && restored.snapshot.linkUp == false && restored.snapshot.canSendRKE == false && restored.snapshot.vehicleConfirmed == false, "E17", "重启后实时权限关闭且车辆确认未知")
    expect(live.contains("用户已停止") && restored.report?.stopReason == "用户停止" && restored.report?.firstCause == nil, "E17", "重启后保留停止意图")
}

// E17B 对照：发送前停止为否；异步写入失败（真正撤回）单列为失败且未发。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e17b", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E17B", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 50; s.userStop()
    expect(s.report?.localResponseSent == false && s.exportSummary().contains("本地响应已发 否"), "E17B", "发送前停止本地响应已发应为否")
    let s2 = FieldSession(info: info, store: FieldReportStore(directory: "/offline/e17c", fs: MemoryFieldFileSystem()), nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 110; s2.startRound(keyMaterialReady: true)
    clock = 120; s2.markTargetSeen()
    clock = 130; expect(s2.requestConnect(), "E17B", "连接请求应受理")
    clock = 140; s2.linkReady()
    clock = 150; s2.localResponseReturned()
    clock = 160; s2.iccdFailure(phase: "写入", domain: "CB", code: 7)
    expect(s2.report?.status == "失败" && s2.report?.localResponseSent == false && s2.snapshot.localResponseSent == false, "E17B", "异步写入失败仍撤回完成标记并单独记为失败")
    let sum2 = s2.exportSummary()
    expect(sum2.contains("本地响应已发 否") && sum2.contains("失败来源 写入失败"), "E17B", "异步失败单列且不保留已发")
}

// E16C 订阅结果未返回：请求后未收到结果 / 先收数据再收到订阅结果 / 两者都无结果；重启不误判且保留首因。
do {
    // 场景1：其他来源先订阅成功，FFE1 仅请求未返回结果即 CB/7。
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e16c1", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    let token = s.currentRoundId ?? ""
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E16C", "连接请求应受理")
    // 保持真实「连接中」状态：请求未返回结果就断开，不提前 linkReady。
    s.noteNotify(.subscribeRequested(source: "FFE1"), roundToken: token)
    s.noteNotify(.subscribeRequested(source: "其他来源"), roundToken: token)
    s.noteNotify(.subscribeOK(source: "其他来源"), roundToken: token)
    clock = 50; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    expect(s.report?.status == "断开" && s.report?.firstCause?.domain == "CB" && s.report?.firstCause?.code == 7, "E16C", "连接中未就绪即断开的 CB/7 应为首因")
    expect(s.report?.linkState == "未连接" && s.snapshot.canConnect == false && s.snapshot.canSendRKE == false && s.snapshot.localResponseSent == false, "E16C", "连接中请求后无结果断开：实时链路与操作权限关闭")
    let sum1 = s.exportSummary()
    expect(sum1.contains("通知诊断 FFE1: 请求订阅后未收到结果 · 订阅请求未返回 · 回调 0 次(1字节 0/其他长度 0)"), "E16C", "FFE1 请求后无结果状态不符：\(sum1)")
    expect(sum1.contains("通知诊断 其他来源: 订阅后未收到 · 订阅成功 · 回调 0 次"), "E16C", "其他来源先成功应为订阅后未收到")
    expect(!sum1.contains("通知诊断 FFE1: 未订阅") && sum1.contains("错误域 CB") && sum1.contains("码 7"), "E16C", "请求后无结果不得误判未订阅且保留首因")
    let r1 = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let lr1 = r1.recoverOnLaunch()
    if case .loaded = lr1 {} else { expect(false, "E16C", "重启应读取报告") }
    for text in [r1.exportSummary(), r1.latestStoredSummary()] {
        expect(text.contains("通知诊断 FFE1: 请求订阅后未收到结果 · 订阅请求未返回 · 回调 0 次") && text.contains("通知诊断 其他来源: 订阅后未收到 · 订阅成功") && text.contains("错误域 CB") && text.contains("码 7"), "E16C", "重启后两份摘要不得误判且保留首因")
    }
    // 场景2：先收到数据（1 字节）再收到订阅成功结果，接收计数独立。
    let fs2 = MemoryFieldFileSystem()
    let store2 = FieldReportStore(directory: "/offline/e16c2", fs: fs2)
    clock = 110; let s2 = FieldSession(info: info, store: store2, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s2.startRound(keyMaterialReady: true)
    let t2 = s2.currentRoundId ?? ""
    clock = 120; s2.markTargetSeen()
    clock = 130; expect(s2.requestConnect(), "E16C", "连接请求应受理")
    clock = 140; s2.linkReady()
    clock = 145; s2.noteNotify(.subscribeRequested(source: "FFE1"), roundToken: t2)
    clock = 150; s2.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: t2)
    let beforeResult = s2.exportSummary()
    expect(beforeResult.contains("通知诊断 FFE1: 收到但含义未知 · 订阅请求未返回 · 回调 1 次(1字节 1/其他长度 0)"), "E16C", "先收数据时应显示收到但含义未知/请求未返回：\(beforeResult)")
    expect(!beforeResult.contains("通知诊断 FFE1: 未订阅"), "E16C", "先收数据不得显示未订阅")
    clock = 160; s2.noteNotify(.subscribeOK(source: "FFE1"), roundToken: t2)
    let afterResult = s2.exportSummary()
    expect(afterResult.contains("通知诊断 FFE1: 收到但含义未知 · 订阅成功 · 回调 1 次(1字节 1/其他长度 0)"), "E16C", "收到订阅结果后计数保持独立：\(afterResult)")
    clock = 170; s2.iccdFailure(phase: "断开", domain: "CB", code: 7)
    let r2 = FieldSession(info: info, store: store2, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let lr2 = r2.recoverOnLaunch()
    if case .loaded = lr2 {} else { expect(false, "E16C", "重启应读取报告") }
    expect(r2.exportSummary().contains("通知诊断 FFE1: 收到但含义未知 · 订阅成功 · 回调 1 次(1字节 1/其他长度 0)"), "E16C", "重启后先数据后结果状态保持")
    // 场景3：两个来源都只发请求、都无结果即 CB/7。
    let fs3 = MemoryFieldFileSystem()
    let store3 = FieldReportStore(directory: "/offline/e16c3", fs: fs3)
    clock = 210; let s3 = FieldSession(info: info, store: store3, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    s3.startRound(keyMaterialReady: true)
    let t3 = s3.currentRoundId ?? ""
    clock = 220; s3.markTargetSeen()
    clock = 230; expect(s3.requestConnect(), "E16C", "连接请求应受理")
    // 保持连接中：两来源仅请求、无结果即 CB/7。
    s3.noteNotify(.subscribeRequested(source: "FFE1"), roundToken: t3)
    s3.noteNotify(.subscribeRequested(source: "其他来源"), roundToken: t3)
    clock = 250; s3.iccdFailure(phase: "断开", domain: "CB", code: 7)
    expect(s3.report?.status == "断开" && s3.report?.firstCause?.domain == "CB" && s3.report?.firstCause?.code == 7, "E16C", "两来源请求无结果时连接中 CB/7 应为首因")
    expect(s3.snapshot.canConnect == false && s3.snapshot.linkUp == false && s3.snapshot.localResponseSent == false, "E16C", "两来源无结果断开后实时权限关闭")
    let sum3 = s3.exportSummary()
    expect(sum3.contains("通知诊断 FFE1: 请求订阅后未收到结果 · 订阅请求未返回 · 回调 0 次") && sum3.contains("通知诊断 其他来源: 请求订阅后未收到结果 · 订阅请求未返回 · 回调 0 次"), "E16C", "两来源都无结果应都显示请求后未收到结果：\(sum3)")
    let r3 = FieldSession(info: info, store: store3, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let lr3 = r3.recoverOnLaunch()
    if case .loaded = lr3 {} else { expect(false, "E16C", "重启应读取报告") }
    for text in [r3.exportSummary(), r3.latestStoredSummary()] {
        expect(text.contains("通知诊断 FFE1: 请求订阅后未收到结果") && text.contains("通知诊断 其他来源: 请求订阅后未收到结果") && text.contains("错误域 CB") && text.contains("码 7"), "E16C", "两来源无结果重启后不误判且保留首因")
    }
}

// E16D 临时日志正式格式化入口 + 旧报告缺字段兼容：只含来源/长度类别/解析类别，不输出原始字节或具体长度。
do {
    let l1 = FieldSession.notifyLogLine(source: "FFE1", length: 1, parse: .failed)
    expect(l1 == "FFE1 帧校验失败或格式不符，忽略（1 字节）", "E16D", "1 字节通知日志不符：\(l1)")
    let l2 = FieldSession.notifyLogLine(source: "其他来源", length: 15, parse: .buffered)
    expect(l2 == "其他来源 分片已缓存，等待后续分片（其他长度）", "E16D", "分片缓存日志不符：\(l2)")
    let l3 = FieldSession.notifyLogLine(source: "其他来源", length: 15, parse: .complete)
    expect(l3 == "其他来源 收到完整帧（其他长度）", "E16D", "完整帧日志不符：\(l3)")
    expect(!l1.contains("41") && !l2.contains("15") && !l3.contains("15"), "E16D", "临时日志不得含原始字节或具体长度")
    let l4 = FieldSession.notifyLogLine(source: "SECRET-TOKEN", length: 7, parse: .failed)
    expect(!l4.contains("SECRET") && l4.contains("其他来源"), "E16D", "日志来源必须固定类别")
    // 旧报告缺 notifyDiag/subscribeRequested 字段仍可解码并按未知处理。
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e16d", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    let token = s.currentRoundId ?? ""
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E16D", "连接请求应受理")
    clock = 40; s.linkReady()
    s.noteNotify(.subscribeRequested(source: "FFE1"), roundToken: token)
    s.noteNotify(.subscribeOK(source: "FFE1"), roundToken: token)
    clock = 50; s.noteNotify(.received(source: "FFE1", length: 1, parse: .failed), roundToken: token)
    clock = 60; s.iccdFailure(phase: "断开", domain: "CB", code: 7)
    for (path, data) in fs.files {
        if var obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
           var diag = obj["notifyDiag"] as? [[String: Any]] {
            for i in diag.indices { diag[i].removeValue(forKey: "subscribeRequested") }
            obj["notifyDiag"] = diag
            if let nd = try? JSONSerialization.data(withJSONObject: obj) { fs.files[path] = nd }
        }
    }
    let recovered = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let lr = recovered.recoverOnLaunch()
    if case .loaded = lr {} else { expect(false, "E16D", "缺 subscribeRequested 的报告应可读") }
    let sum = recovered.exportSummary()
    expect(sum.contains("通知诊断 FFE1: 收到但含义未知 · 订阅成功 · 回调 1 次(1字节 1/其他长度 0)") && sum.contains("通知诊断 其他来源: 未订阅"), "E16D", "缺可选字段时已订阅/未订阅状态仍正确")
    for (path, data) in fs.files {
        if var obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            obj.removeValue(forKey: "notifyDiag")
            if let nd = try? JSONSerialization.data(withJSONObject: obj) { fs.files[path] = nd }
        }
    }
    let older = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    let lr2 = older.recoverOnLaunch()
    if case .loaded = lr2 {} else { expect(false, "E16D", "缺 notifyDiag 的旧报告应可读") }
    let oldSum = older.exportSummary()
    expect(!oldSum.contains("恢复受限") && !oldSum.contains("通知诊断") && oldSum.contains("错误域 CB") && oldSum.contains("码 7"), "E16D", "旧报告缺 notifyDiag 应按未知处理且保留首因")
}

// E16R 重复 complete 不增持久化序号（独立用例，不破坏 E16 原计数断言），内存计数仍累加。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e16r", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    let token = s.currentRoundId ?? ""
    clock = 20; s.markTargetSeen()
    clock = 30; expect(s.requestConnect(), "E16R", "连接请求应受理")
    clock = 40; s.linkReady()
    clock = 50; s.noteNotify(.received(source: "FFE1", length: 9, parse: .complete), roundToken: token)
    let seqFirst = s.report?.saveSeqPersisted ?? -1
    clock = 60; s.noteNotify(.received(source: "FFE1", length: 9, parse: .complete), roundToken: token)
    clock = 70; s.noteNotify(.received(source: "FFE1", length: 9, parse: .complete), roundToken: token)
    expect(s.report?.saveSeqPersisted == seqFirst, "E16R", "重复 complete 不应再次落盘")
    let f = s.report?.notifyDiag?.first { $0.source == "FFE1" }
    expect(f?.count == 3 && f?.parsedFrames == 3 && f?.otherLen == 3, "E16R", "重复 complete 计数仍在内存累加")
    let diskF = decodeReports(fs).first?.notifyDiag?.first { $0.source == "FFE1" }
    expect(diskF?.count == 1 && diskF?.parsedFrames == 1, "E16R", "未落盘的重复回调暂不在磁盘中")
}

// 0.88：常驻已知车辆挂起连接允许广播不新鲜；被拒绝不计连接请求，实际受理才消耗一次逻辑尝试。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e18p", fs: fs)
    var clock: Int64 = 0
    let normal = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; normal.startRound(keyMaterialReady: true)
    clock = 20; expect(normal.requestConnect() == false, "E18P", "普通连接仍要求目标新鲜")
    let passive = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 30; passive.startRound(keyMaterialReady: true)
    clock = 40
    expect(passive.report?.targetFresh == false, "E18P", "新轮开始尚未看到目标")
    expect(passive.requestPassiveConnect(keyReady: true) == true, "E18P", "常驻已知车辆连接应受理")
    expect(passive.report?.logicalAttempts == 1 && passive.report?.connectRequests == 1, "E18P", "受理后只消耗一次")
    clock = 50; passive.userCancelledConnection()
    expect(passive.requestPassiveConnect(keyReady: true) == true, "E18P", "本地取消后常驻可再次受理")
    passive.iccdFailure(phase: "连接", domain: "CB", code: 7)
    clock = 60
    expect(passive.requestPassiveConnect(keyReady: true) == false, "E18P", "终态轮次不得再发起连接")
}

// 0.88（E21/E23）：蓝牙开关切换、长时间后台空窗、连续多轮失败的正式状态机回归（FieldSession + PassivePolicy）。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e18p2", fs: fs)
    var clock: Int64 = 0
    func makeSession() -> FieldSession {
        FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    }
    // 1) 已连接后蓝牙关闭：旧轮 logicalAttempts 已用尽，蓝牙恢复后由新轮重新挂起连接。
    let s = makeSession()
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; expect(s.requestPassiveConnect(keyReady: true), "E18P2", "首轮无广播也应受理常驻挂起连接")
    clock = 30; s.linkReady(); clock = 40; s.localResponseReturned()
    clock = 50; s.appBackground(); clock = 70_000; s.appForeground()
    expect(s.report?.recheckGapMs == 69_950, "E18P2", "长时间后台返回记录空窗并待复核")
    expect(s.report?.targetFresh == false, "E18P2", "长空窗后目标不保持新鲜")
    clock = 70_010; s.bluetooth(available: false)
    expect(s.report?.linkState == "未连接" && s.report?.targetFresh == false, "E18P2", "蓝牙关闭清链路与目标新鲜度")
    clock = 70_020; expect(s.requestPassiveConnect(keyReady: true) == false, "E18P2", "旧轮逻辑尝试已用尽，不能复用")
    clock = 70_030; s.bluetooth(available: true)
    clock = 70_040; s.startRound(keyMaterialReady: true)
    clock = 70_050; expect(s.requestPassiveConnect(keyReady: true), "E18P2", "重建新轮后可按已知车辆挂起连接")
    clock = 70_060; s.linkReady()
    expect(s.report?.logicalAttempts == 1 && s.report?.connectRequests == 1, "E18P2", "蓝牙切换重建只计一次连接请求")

    // 2) 0.91：连续四次实际失败也不停止常驻；退避未到不重建，5/15/30/60 秒后继续重建，长退避封顶 60 秒。
    var failures = 0
    var acceptedRounds = 0
    var immediateRestart: [Bool] = []
    var afterBackoffRestart: [Bool] = []
    var nextRoundClock: Int64 = 100_000
    for _ in 1...4 {
        let f = makeSession()
        clock = nextRoundClock
        f.startRound(keyMaterialReady: true)
        clock += 10
        let accepted = f.requestPassiveConnect(keyReady: true)
        if accepted { acceptedRounds += 1; failures += 1 }
        clock += 10
        f.iccdFailure(phase: "连接", domain: "CB", code: 7)
        clock += 10
        let since = Double(clock - nextRoundClock) / 1000.0
        immediateRestart.append(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true,
                                                              keyReady: true, failures: failures,
                                                              secondsSinceLastAttempt: since))
        let delay = PassivePolicy.backoffDelay(afterFailures: failures)
        afterBackoffRestart.append(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true,
                                                                 keyReady: true, failures: failures,
                                                                 secondsSinceLastAttempt: delay))
        nextRoundClock += Int64(delay * 1000) + 1_000
    }
    expect(acceptedRounds == 4 && failures == 4, "E18P2", "四轮均受理并各计一次")
    expect(immediateRestart == [false, false, false, false], "E18P2", "退避时间未到不得重建")
    expect(afterBackoffRestart == [true, true, true, true], "E18P2", "四次失败后均可在对应退避后重建，不再第三次停止")
    expect(PassivePolicy.backoffDelay(afterFailures: 1) == 5 && PassivePolicy.backoffDelay(afterFailures: 2) == 15
           && PassivePolicy.backoffDelay(afterFailures: 3) == 30 && PassivePolicy.backoffDelay(afterFailures: 4) == 60
           && PassivePolicy.backoffDelay(afterFailures: 9) == 60, "E18P2", "退避梯度为 5/15/30/60 秒并封顶 60 秒")
    expect(PassivePolicy.canRestartRound(passiveEnabled: true, running: true, ended: true, keyReady: true,
                                         failures: 9, secondsSinceLastAttempt: 60), "E18P2", "长退避后仍继续重试，不永久停用常驻")

    // 3) 用户取消不终态、可立即重连；系统断开终态并标记来源，二者互不混淆。
    let u = makeSession()
    clock = 200_000; u.startRound(keyMaterialReady: true)
    clock = 200_010; expect(u.requestPassiveConnect(keyReady: true), "E18P2", "用户取消前请求受理")
    clock = 200_020; u.userCancelledConnection()
    expect(u.report?.ended == false && u.report?.logicalAttempts == 0, "E18P2", "用户取消不是失败，不终态并重置尝试")
    clock = 200_030; expect(u.requestPassiveConnect(keyReady: true), "E18P2", "用户取消后可立即重新受理")
    clock = 200_040; u.iccdFailure(phase: "断开", domain: "CB", code: 7)
    expect(u.report?.ended == true && u.report?.firstCause?.source == "系统断开", "E18P2", "系统断开终态且来源明确")
    clock = 200_050; expect(u.requestPassiveConnect(keyReady: true) == false, "E18P2", "终态后不再受理")
}

// 0.89：车端认证通知成功后摘要进度从“等待认证完成”推进到“车端认证通知成功 / 当前等待 无”，仍不设车辆确认。
do {
    let fs = MemoryFieldFileSystem()
    let store = FieldReportStore(directory: "/offline/e18p3", fs: fs)
    var clock: Int64 = 0
    let s = FieldSession(info: info, store: store, nowMs: { clock }, wallNow: { Date(timeIntervalSince1970: 1_800_000_000) })
    clock = 10; s.startRound(keyMaterialReady: true)
    clock = 20; expect(s.requestPassiveConnect(keyReady: true), "E18P3", "常驻新轮应受理连接")
    clock = 30; s.linkReady()
    clock = 40; s.localResponseReturned()
    clock = 50; s.noteProgress(milestone: "本地响应已发送（车辆未确认）", waiting: "等待认证完成")
    expect(s.report?.lastMilestone == "本地响应已发送（车辆未确认）" && s.report?.waitingStep == "等待认证完成", "E18P3", "认证通知前仍显示等待认证完成")
    clock = 60; s.noteCarAuthNotify(ok: true, valueHex: "00")
    expect(s.report?.carAuthNotify?.hasPrefix("成功") == true, "E18P3", "认证通知成功应记录")
    expect(s.report?.lastMilestone == "车端认证通知成功" && s.report?.waitingStep == nil, "E18P3", "认证通知成功后推进进度并清空等待步骤")
    expect(s.report?.vehicleConfirmed == false, "E18P3", "认证通知成功不设车辆确认")
    let sum = s.exportSummary()
    expect(sum.contains("进度: 最后成功 车端认证通知成功 · 当前等待 无"), "E18P3", "摘要进度行应反映认证通知成功")
    clock = 70; s.noteCarAuthNotify(ok: false, valueHex: "01")
    expect(s.report?.carAuthNotify?.hasPrefix("失败") == true && s.report?.waitingStep == nil, "E18P3", "失败通知保留当前进度不发散")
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
