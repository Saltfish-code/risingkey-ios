import Foundation

@main
struct CarDebugChecks {
    static func main() {
        var count = 0
        func check(_ condition: Bool, _ message: String = "", line: UInt = #line) {
            precondition(condition, "现场采集复审检查失败 \(message)", line: line)
            count += 1
        }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        func date(_ y: Int, _ mo: Int, _ d: Int, _ h: Int, _ mi: Int, _ s: Int) -> Date {
            cal.date(from: DateComponents(year: y, month: mo, day: d, hour: h, minute: mi, second: s))!
        }
        let ts: (Date) -> String = { DebugTimeFormat.timestamp($0) }

        func plainStep(_ id: String, _ status: DebugStepStatus = .pending, summary: String = "尚未采集。", updatedAt: Date? = nil) -> DebugStepRecord {
            DebugStepRecord(id: id, title: "标题-\(id)", purpose: "说明-\(id)", nextHint: nil, status: status, summary: summary, guidance: nil, attempts: [], updatedAt: updatedAt)
        }
        func defaultSteps() -> [DebugStepRecord] {
            [
                plainStep(DebugStepID.session, summary: "尚未检查。"),
                plainStep(DebugStepID.vehicles),
                plainStep(DebugStepID.entire),
                plainStep(DebugStepID.driver),
                plainStep(DebugStepID.sceneList),
                plainStep(DebugStepID.sceneDetails),
                plainStep(DebugStepID.localLogs),
                plainStep(DebugStepID.probe, summary: "可选步骤：需要确认云端车控字段时再做。"),
                plainStep(DebugStepID.export, summary: "完成前面步骤后，可随时复制或分享。")
            ]
        }
        func makeRound(id: String = "r1", vehicleKey: String = "LSVTEST0000000001", startedAt: Date, steps: [DebugStepRecord]? = nil, sections: [CollectedSection] = [], snapshots: [DebugSectionSnapshot] = [], errors: [DebugSectionError] = []) -> DebugRound {
            DebugRound(id: id, vehicleKey: vehicleKey, startedAt: startedAt, endedAt: nil, steps: steps ?? defaultSteps(), sections: sections, snapshots: snapshots, errors: errors, markers: [], snapshotLine: "", lastCollectedAt: nil)
        }
        func allRequiredSuccess(_ round: inout DebugRound, at: Date) {
            for index in round.steps.indices where round.steps[index].id != DebugStepID.probe && round.steps[index].id != DebugStepID.export && round.steps[index].id != DebugStepID.sceneDetails {
                round.steps[index].status = .success
                round.steps[index].summary = "完成"
                round.steps[index].updatedAt = at
            }
        }

        // MARK: 1. D01 最新事件解析与清单

        let ref = date(2027, 1, 1, 12, 0, 5)
        let eventTexts = ["---- 后台事件明细 ----\n01-01 12:00:01 [scene] 进入区域", "01-01 12:00:02 [scene] 离开区域"]
        let parsed = DebugExportBuilder.latestEventDate(in: eventTexts, reference: ref, calendar: cal)
        check(parsed == date(2027, 1, 1, 12, 0, 2), "latest event should be 12:00:02, got \(String(describing: parsed))")
        check(DebugExportBuilder.latestEventDate(in: [], reference: ref, calendar: cal) == nil, "empty texts -> nil")
        check(DebugExportBuilder.latestEventDate(in: ["没有时间的文本\n暂无后台事件"], reference: ref, calendar: cal) == nil, "no timestamp -> nil")
        let yearRoll = DebugExportBuilder.latestEventDate(in: ["12-31 23:59:00 [scene] 跨年"], reference: ref, calendar: cal)
        check(yearRoll == date(2026, 12, 31, 23, 59, 0), "short date newer than ref+1d rolls back a year")
        let fullDate = DebugExportBuilder.latestEventDate(in: ["2027-01-01 11:59:59 完成"], reference: ref, calendar: cal)
        check(fullDate == date(2027, 1, 1, 11, 59, 59), "full date parsed")
        let tooFuture = DebugExportBuilder.latestEventDate(in: ["2028-01-01 00:00:00 未来"], reference: ref, calendar: cal)
        check(tooFuture == nil, "future beyond reference+1d ignored")

        let tA = date(2027, 1, 1, 12, 1, 0)
        let endedAt = date(2027, 1, 1, 12, 5, 0)
        var round1 = makeRound(startedAt: date(2027, 1, 1, 11, 0, 0))
        round1.steps[0].status = .success
        round1.steps[0].summary = "会话正常"
        round1.steps[0].updatedAt = tA
        round1.sections = [CollectedSection(id: "cloud-entire", title: "云端 · 整车信息", text: "{\"a\":1}")]
        round1.snapshots = [DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "{\"a\":1}", collectedAt: tA, roundID: "r1", isPlaceholder: false)]
        let prepared1 = DebugExportBuilder.makePrepared(DebugExportInput(round: round1, preparedAt: ref, endedAt: endedAt, latestEventAt: parsed, probeCount: 0))
        check(prepared1.manifest.contains("RisingKey 导出核实清单"))
        check(prepared1.manifest.contains("轮次 ID：r1"))
        check(prepared1.manifest.contains("车辆：VIN 尾号 0001"), "vehicle label masks VIN")
        check(!prepared1.manifest.contains("LSVTEST0000000001"), "full VIN not exported")
        check(prepared1.manifest.contains("本轮开始：\(ts(date(2027, 1, 1, 11, 0, 0)))"))
        check(prepared1.manifest.contains("固化结束时间：\(ts(endedAt))"))
        check(prepared1.manifest.contains("导出准备时间：\(ts(ref))"))
        check(prepared1.manifest.contains("最新事件时间（事件源）：\(ts(date(2027, 1, 1, 12, 0, 2)))"))
        check(prepared1.manifest.contains("准备时间晚于该事件"), "preparedAt after event")
        check(prepared1.manifest.contains("采集时间=\(ts(tA))"), "section collection time")
        check(prepared1.text.contains("{\"a\":1}"), "section body in text")
        let preparedNoEvent = DebugExportBuilder.makePrepared(DebugExportInput(round: round1, preparedAt: ref, endedAt: endedAt, latestEventAt: nil))
        check(preparedNoEvent.manifest.contains("最新事件时间：无法确认"), "nil event -> cannot confirm")
        check(preparedNoEvent.manifest.contains("无法确认是否覆盖最新后台事件"))

        // MARK: 2. D01 空历史 / 占位导出

        let emptyRound = makeRound(startedAt: date(2027, 1, 1, 10, 0, 0))
        let emptyPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: emptyRound, preparedAt: ref, endedAt: date(2027, 1, 1, 10, 5, 0), localRawStatus: .missing))
        check(emptyPrepared.complete == false, "empty round not complete")
        check(!emptyPrepared.missingNotes.isEmpty, "empty round has missing notes")
        check(emptyPrepared.missingNotes.contains { $0.contains("本轮尚未采集任何有效数据段") })
        check(emptyPrepared.missingNotes.contains { $0.contains("缺少原始诊断文件 RisingKeyRawDiag.log") })
        check(emptyPrepared.manifest.contains("空历史"), "manifest says empty history")
        check(emptyPrepared.manifest.contains("部分包"), "manifest says partial")
        check(!emptyPrepared.manifest.contains("完整性：完整"), "never claims complete")
        check(emptyPrepared.text.contains("尚未采集到数据段"))

        var placeholderRound = makeRound(startedAt: date(2027, 1, 1, 10, 0, 0))
        placeholderRound.sections = [
            CollectedSection(id: "rawdiag", title: "原始诊断", text: "暂无原始诊断文件（先在无感里运行一轮后回来采集）"),
            CollectedSection(id: "probe", title: "车控联调", text: "暂无探测记录。需要确认云端车控字段时再操作。")
        ]
        let placeholderPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: placeholderRound, preparedAt: ref, endedAt: date(2027, 1, 1, 10, 10, 0), localRawStatus: .missing, probeCount: 0))
        check(placeholderPrepared.complete == false, "placeholder-only round not complete")
        check(placeholderPrepared.missingNotes.contains { $0.contains("数据段「原始诊断」仅占位/未采集") })
        check(placeholderPrepared.missingNotes.contains { $0.contains("数据段「车控联调」仅占位/未采集") })
        check(placeholderPrepared.manifest.contains("空历史"), "placeholder-only is empty history")
        check(placeholderPrepared.manifest.contains("仅占位（未采集）"))

        var runningRound = makeRound(startedAt: date(2027, 1, 1, 10, 0, 0))
        runningRound.steps[0].status = .success; runningRound.steps[0].summary = "完成"
        runningRound.steps[1].status = .running; runningRound.steps[1].summary = "正在执行…"
        runningRound.steps[2].status = .success; runningRound.steps[2].summary = "完成"
        runningRound.steps[3].status = .success; runningRound.steps[3].summary = "完成"
        runningRound.steps[4].status = .success; runningRound.steps[4].summary = "完成"
        runningRound.steps[6].status = .success; runningRound.steps[6].summary = "完成"
        runningRound.sections = [CollectedSection(id: "cloud-entire", title: "云端 · 整车信息", text: "{}")]
        let runningPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: runningRound, preparedAt: ref, endedAt: date(2027, 1, 1, 10, 1, 0), runningStepID: DebugStepID.vehicles, localRawStatus: .ok, probeCount: 0))
        check(runningPrepared.complete == false, "running step not complete")
        check(runningPrepared.manifest.contains("正在执行，尚未完成"))
        check(runningPrepared.missingNotes.contains { $0.contains("正在执行（尚未完成）") })
        check(runningPrepared.manifest.contains("部分包"), "non-empty partial package")

        var probeRunningRound = makeRound(startedAt: date(2027, 1, 1, 10, 0, 0))
        allRequiredSuccess(&probeRunningRound, at: tA)
        probeRunningRound.steps[7].status = .running
        probeRunningRound.steps[7].summary = "正在执行…"
        probeRunningRound.sections = [CollectedSection(id: "env", title: "环境与状态", text: "采集时间：x")]
        let probeRunningPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: probeRunningRound, preparedAt: ref, endedAt: date(2027, 1, 1, 10, 2, 0), runningStepID: DebugStepID.probe, hasUsableSceneList: false, localRawStatus: .ok, probeCount: 0))
        check(probeRunningPrepared.complete == false, "running optional step still blocks complete")
        check(probeRunningPrepared.manifest.contains("正在执行，尚未完成"))
        check(probeRunningPrepared.missingNotes.contains { $0.contains("步骤「标题-probe」正在执行（尚未完成）") })

        let readFailPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: placeholderRound, preparedAt: ref, endedAt: date(2027, 1, 1, 10, 10, 0), localRawStatus: .readFailed("权限被拒绝")))
        check(readFailPrepared.missingNotes.contains { $0.contains("原始诊断文件读取失败：权限被拒绝") })
        check(readFailPrepared.manifest.contains("原始诊断文件读取失败：权限被拒绝"))
        check(readFailPrepared.manifest.contains("本机原始日志状态：读取失败（权限被拒绝）"))

        var errorRound = placeholderRound
        errorRound.errors = [DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "断网失败", at: tA, roundID: "r1")]
        let errorPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: errorRound, preparedAt: ref, endedAt: date(2027, 1, 1, 10, 10, 0), localRawStatus: .readFailed("磁盘忙")))
        check(errorPrepared.missingNotes.contains { $0.contains("存在 1 条采集错误") })
        check(errorPrepared.missingNotes.contains { $0.contains("原始诊断文件读取失败：磁盘忙") })

        // MARK: 3. D02 成功 A → 失败错误 → 成功 B

        let t1 = date(2027, 1, 1, 9, 0, 0)
        let t2 = date(2027, 1, 1, 9, 5, 0)
        let t3 = date(2027, 1, 1, 9, 10, 0)
        var roundB = makeRound(id: "round-B", startedAt: t1)
        check(DebugWizardPolicy.completedCount(round: roundB, hasUsableSceneList: false) == 0, "new round inherits nothing")
        check(roundB.sections.isEmpty, "new round starts with no sections")

        roundB.snapshots = DebugHistoryPolicy.appendSnapshot(
            DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "A-JSON", collectedAt: t1, roundID: "round-B", isPlaceholder: false),
            to: roundB.snapshots
        )
        roundB.sections = [CollectedSection(id: "cloud-entire", title: "云端 · 整车信息", text: "A-JSON")]
        roundB.errors = DebugHistoryPolicy.appendError(
            DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "断网失败：请求超时", at: t2, roundID: "round-B"),
            to: roundB.errors
        )
        roundB.snapshots = DebugHistoryPolicy.appendSnapshot(
            DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "B-JSON", collectedAt: t3, roundID: "round-B", isPlaceholder: false),
            to: roundB.snapshots
        )
        roundB.sections = [CollectedSection(id: "cloud-entire", title: "云端 · 整车信息", text: "B-JSON")]

        let series = DebugHistoryPolicy.snapshots(for: "cloud-entire", in: roundB.snapshots)
        check(series.count == 2, "two snapshots kept")
        check(series.first?.text == "A-JSON" && series.last?.text == "B-JSON", "snapshots ascending A then B")
        check(DebugHistoryPolicy.latestSnapshot(for: "cloud-entire", in: roundB.snapshots)?.text == "B-JSON", "latest snapshot is B")
        check(DebugHistoryPolicy.latestError(for: "cloud-entire", in: roundB.errors)?.message.contains("断网失败") == true, "latest error retained")
        check(roundB.errors.count == 1, "success B does not clear errors")
        let preparedB = DebugExportBuilder.makePrepared(DebugExportInput(round: roundB, preparedAt: t3, endedAt: t3, localRawStatus: .ok, probeCount: 0))
        check(preparedB.manifest.contains(ts(t1)), "manifest has A time")
        check(preparedB.manifest.contains(ts(t3)), "manifest has B time")
        check(preparedB.manifest.contains("断网失败：请求超时"), "manifest has failure reason")
        check(preparedB.manifest.contains("已恢复错误（1）"), "resolved error listed")
        check(preparedB.manifest.contains("已恢复=\(ts(t3))"), "error resolved by later success B")
        check(!preparedB.missingNotes.contains { $0.contains("存在 1 条采集错误") }, "resolved error does not block as missing")
        check(preparedB.text.contains("A-JSON"), "text keeps A")
        check(preparedB.text.contains("B-JSON"), "text keeps B")
        check(preparedB.text.contains("断网失败：请求超时"), "text keeps failure reason")
        check(preparedB.text.contains("状态：已恢复（后续成功快照 \(ts(t3))）"), "text marks error resolved")

        var legacy = DebugLegacyJournal(steps: [
            plainStep(DebugStepID.session, .running, summary: "正在执行…"),
            plainStep(DebugStepID.vehicles, .success, summary: "已获取 1 辆车")
        ], sections: [
            CollectedSection(id: "rawdiag", title: "原始诊断", text: "2027-01-01 09:00:00 启动"),
            CollectedSection(id: "parking", title: "停车周期与只读影子", text: "暂无停车周期记录")
        ], snapshotLine: "车况摘要：旧版", lastCollectedAt: t1)
        let migrated = DebugWizardPolicy.migrateLegacy(legacy, now: t2)
        check(migrated.isLegacy, "legacy round flagged")
        check(migrated.vehicleKey == "legacy")
        check(migrated.vehicleLabel == "旧版记录")
        check(migrated.id == "legacy-\(Int(t2.timeIntervalSince1970))")
        check(migrated.startedAt == t1, "legacy startedAt from lastCollectedAt")
        check(migrated.endedAt == nil)
        check(migrated.sections.count == 2, "legacy sections preserved")
        check(migrated.snapshotLine == "车况摘要：旧版")
        check(migrated.lastCollectedAt == t1)
        check(migrated.errors.isEmpty && migrated.markers.isEmpty)
        check(migrated.snapshots.count == 2, "one snapshot per legacy section")
        check(migrated.snapshots.first { $0.sectionID == "rawdiag" }?.isPlaceholder == false)
        check(migrated.snapshots.first { $0.sectionID == "parking" }?.isPlaceholder == true)
        check(migrated.snapshots.allSatisfy { $0.roundID == migrated.id && $0.collectedAt == t1 })
        check(migrated.steps[0].status == .pending, "legacy running step reset to pending")
        check(migrated.steps[0].summary.contains("已保留 2 个数据段"))
        check(migrated.steps[1].status == .success, "legacy success preserved")
        let migratedEmpty = DebugWizardPolicy.migrateLegacy(DebugLegacyJournal(steps: [], sections: [], snapshotLine: "", lastCollectedAt: nil), now: t2, stepsIfEmpty: defaultSteps())
        check(migratedEmpty.steps.count == 9, "empty legacy steps filled from stepsIfEmpty")

        let state = DebugPersistedState(version: DebugPersistedState.currentVersion, rounds: [roundB], activeRoundIDByVehicle: ["LSVTEST0000000001": "round-B"])
        let encoded = try! JSONEncoder().encode(state)
        let decoded = try! JSONDecoder().decode(DebugPersistedState.self, from: encoded)
        check(decoded == state, "persisted state round trip")
        check(decoded.rounds.first?.snapshots.count == 2)
        check(decoded.rounds.first?.errors.first?.message == "断网失败：请求超时")
        check(decoded.activeRoundIDByVehicle["LSVTEST0000000001"] == "round-B")
        check(DebugPersistedState.empty.rounds.isEmpty && DebugPersistedState.empty.version == 1)

        let restored = DebugWizardPolicy.restoreInterruptedSteps([plainStep(DebugStepID.session, .running, summary: "正在执行…"), plainStep(DebugStepID.vehicles, .success, summary: "完成")], preservedSections: 3)
        check(restored[0].status == .pending, "running becomes pending")
        check(restored[0].summary.contains("已保留 3 个数据段"), "restore notes preserved count")
        check(restored[0].guidance?.contains("保留此前成功的数据快照") == true)
        check(restored[1].status == .success && restored[1].summary == "完成", "other steps untouched")

        // MARK: 4. D03 步骤解锁 / 完成度 / 结果分类 / 质量

        let reqFalse = DebugWizardPolicy.requiredStepIDs(hasUsableSceneList: false)
        check(reqFalse == [DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList, DebugStepID.localLogs], "required without scene list")
        let reqTrue = DebugWizardPolicy.requiredStepIDs(hasUsableSceneList: true)
        check(reqTrue == [DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList, DebugStepID.sceneDetails, DebugStepID.localLogs], "required with scene list order")
        check(!reqTrue.contains(DebugStepID.probe) && !reqTrue.contains(DebugStepID.export), "probe/export not required")
        check(DebugWizardPolicy.totalActionableCount(hasUsableSceneList: false) == 6)
        check(DebugWizardPolicy.totalActionableCount(hasUsableSceneList: true) == 7)

        var countRound = makeRound(startedAt: t1)
        countRound.steps[0].status = .success
        countRound.steps[1].status = .warning
        countRound.steps[2].status = .skipped
        countRound.steps[3].status = .failed
        countRound.steps[4].status = .running
        countRound.steps[5].status = .success
        countRound.steps[6].status = .success
        countRound.steps[7].status = .success
        countRound.steps[8].status = .success
        check(DebugWizardPolicy.completedCount(round: countRound, hasUsableSceneList: false) == 4, "warning/skipped counted, probe/export ignored")
        var countTrue = countRound
        countTrue.steps[5].status = .pending
        check(DebugWizardPolicy.completedCount(round: countTrue, hasUsableSceneList: true) == 4, "sceneDetails pending not counted")
        countTrue.steps[5].status = .warning
        check(DebugWizardPolicy.completedCount(round: countTrue, hasUsableSceneList: true) == 5, "sceneDetails warning counted")

        let pendingSteps = defaultSteps().map { step -> DebugStepRecord in
            var s = step
            s.status = .pending
            return s
        }
        for id in [DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList, DebugStepID.localLogs, DebugStepID.probe, DebugStepID.export] {
            check(DebugWizardPolicy.isStepUnlocked(id, steps: pendingSteps, hasUsableSceneList: false), "\(id) always unlocked")
        }
        check(DebugWizardPolicy.isStepUnlocked(DebugStepID.session, steps: pendingSteps, hasUsableSceneList: false))
        check(!DebugWizardPolicy.isStepUnlocked(DebugStepID.sceneDetails, steps: pendingSteps, hasUsableSceneList: false), "sceneDetails locked without list")
        check(DebugWizardPolicy.isStepUnlocked(DebugStepID.sceneDetails, steps: pendingSteps, hasUsableSceneList: true), "sceneDetails unlocked with list")
        check(!DebugWizardPolicy.isStepUnlocked("unknownStep", steps: pendingSteps, hasUsableSceneList: true), "unknown step locked")

        var currentRound = makeRound(startedAt: t1)
        for index in [0, 1, 2] { currentRound.steps[index].status = .success }
        check(DebugWizardPolicy.currentStepID(round: currentRound, hasUsableSceneList: false) == DebugStepID.driver)
        allRequiredSuccess(&currentRound, at: t1)
        check(DebugWizardPolicy.currentStepID(round: currentRound, hasUsableSceneList: false) == nil, "all required done -> nil")
        check(DebugWizardPolicy.currentStepID(round: currentRound, hasUsableSceneList: true) == DebugStepID.sceneDetails, "sceneDetails pending when usable list")

        // 占位段识别
        check(DebugSectionQuality.isPlaceholder(sectionID: "probe", text: "暂无探测记录。需要确认时再操作。"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "probe", text: "[2027-01-01] 寻车 · 判定：有效"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "rawdiag", text: "暂无原始诊断文件（先运行一轮）"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "rawdiag", text: "原始诊断文件读取失败：权限不足"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "rawdiag", text: "2027-01-01 启动日志"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "parking", text: "暂无停车周期记录"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "parking", text: "  暂无停车周期记录 \n"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "parking", text: "停车 1 次"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "background", text: "报告头\n---- 后台事件明细 ----\n暂无后台事件"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "field", text: "---- 现场摘要 ----\n暂无现场摘要\n---- 系统日志（脱敏）----\n暂无系统日志"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "field", text: "---- 现场摘要 ----\n暂无现场摘要\n---- 系统日志（脱敏）----\n有日志"))
        check(DebugSectionQuality.isPlaceholder(sectionID: "login", text: "暂无登录诊断"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "login", text: "短信登录：正常"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "env", text: "采集时间：2027-01-01 12:00:00"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "health", text: "无感常驻健康摘要"))
        check(!DebugSectionQuality.isPlaceholder(sectionID: "cloud-entire", text: "{\"a\":1}"))

        // 车况字段质量
        let emptySnapshot = CarSnapshot()
        let emptyMissing = DebugSnapshotQuality.missingFields(emptySnapshot)
        for field in ["SOC", "续航", "门锁", "空调", "里程", "在线状态", "同步时间", "胎压", "12V 电压", "充电状态", "位置"] {
            check(emptyMissing.contains(field), "empty snapshot missing \(field)")
        }
        check(emptyMissing.count == 11, "empty snapshot missing count 11, got \(emptyMissing.count)")

        var fullSnapshot = CarSnapshot()
        fullSnapshot.vehicle.online = true
        fullSnapshot.vehicle.lastSyncAt = ref
        var battery = CarSnapshot.Battery()
        battery.soc = 80
        battery.rangeKm = 420
        battery.charging = false
        battery.chargeStatusCode = 1
        fullSnapshot.battery = battery
        var security = CarSnapshot.Security()
        security.locked = true
        fullSnapshot.security = security
        var climate = CarSnapshot.Climate()
        climate.power = true
        climate.targetC = 22
        fullSnapshot.climate = climate
        var telemetry = CarSnapshot.Telemetry()
        telemetry.odometerKm = 1234
        telemetry.voltage12v = 12.6
        fullSnapshot.telemetry = telemetry
        var tires = CarSnapshot.Tires()
        tires.fl = CarSnapshot.TireReading(bar: 2.4, tempC: 20)
        fullSnapshot.tires = tires
        var location = CarSnapshot.Location()
        location.lat = 31.2
        location.lng = 121.4
        fullSnapshot.location = location
        check(DebugSnapshotQuality.missingFields(fullSnapshot).isEmpty, "full snapshot has no missing fields: \(DebugSnapshotQuality.missingFields(fullSnapshot))")

        var targetOnly = CarSnapshot()
        var targetClimate = CarSnapshot.Climate()
        targetClimate.targetC = 22
        targetOnly.climate = targetClimate
        check(!DebugSnapshotQuality.missingFields(targetOnly).contains("空调"), "targetC alone satisfies climate")
        var codeOnly = CarSnapshot()
        var codeBattery = CarSnapshot.Battery()
        codeBattery.chargeStatusCode = 0
        codeOnly.battery = codeBattery
        check(!DebugSnapshotQuality.missingFields(codeOnly).contains("充电状态"), "chargeStatusCode alone satisfies charging")
        var badLocation = CarSnapshot()
        var origin = CarSnapshot.Location()
        origin.lat = 0
        origin.lng = 0
        badLocation.location = origin
        check(DebugSnapshotQuality.missingFields(badLocation).contains("位置"), "0,0 location counts missing")

        let staleNil = DebugSnapshotQuality.staleness(lastSyncAt: nil, now: ref)
        check(staleNil.isStale == false && staleNil.ageSeconds == nil, "nil sync not stale")
        let staleOld = DebugSnapshotQuality.staleness(lastSyncAt: ref.addingTimeInterval(-3600), now: ref)
        check(staleOld.isStale == true && staleOld.ageSeconds == 3600, "1h old is stale")
        let staleFresh = DebugSnapshotQuality.staleness(lastSyncAt: ref.addingTimeInterval(-600), now: ref)
        check(staleFresh.isStale == false && staleFresh.ageSeconds == 600, "10min old fresh")
        let staleBoundary = DebugSnapshotQuality.staleness(lastSyncAt: ref.addingTimeInterval(-1800), now: ref)
        check(staleBoundary.isStale == false, "exactly 30min not stale")
        let staleFuture = DebugSnapshotQuality.staleness(lastSyncAt: ref.addingTimeInterval(600), now: ref)
        check(staleFuture.isStale == true && staleFuture.ageSeconds == 0, "far future is stale")

        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: ["a": 1]) == true)
        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: ["a": NSNull()]) == false)
        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: [String: Any]()) == false)
        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: [1, 2]) == true)
        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: [Any]()) == false)
        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: nil) == false)
        check(DebugSnapshotQuality.hasMeaningfulContent(jsonObject: "text") == false)

        // 结果分类
        var resultRound = makeRound(id: "r-result", startedAt: t1)
        resultRound.steps[0].status = .success; resultRound.steps[0].summary = "会话正常"; resultRound.steps[0].updatedAt = t1
        resultRound.steps[1].status = .warning; resultRound.steps[1].summary = "没有解析出车辆"; resultRound.steps[1].updatedAt = t2
        resultRound.steps[2].status = .warning; resultRound.steps[2].summary = "车况时间过期"; resultRound.steps[2].updatedAt = t2
        resultRound.steps[3].status = .warning; resultRound.steps[3].summary = "返回空对象"; resultRound.steps[3].updatedAt = t2
        resultRound.steps[4].status = .failed; resultRound.steps[4].summary = "场景列表超时"; resultRound.steps[4].updatedAt = t3
        resultRound.steps[5].status = .pending; resultRound.steps[5].summary = "尚未采集。"
        resultRound.steps[6].status = .success; resultRound.steps[6].summary = "本机日志已刷新（7 段）"; resultRound.steps[6].updatedAt = t3
        resultRound.steps[7].status = .skipped; resultRound.steps[7].summary = "已跳过"
        resultRound.snapshots = [
            DebugSectionSnapshot(sectionID: "cloud-scenes", title: "云端 · 场景列表", text: "S-A", collectedAt: t1, roundID: "r-result", isPlaceholder: false)
        ]
        resultRound.errors = [
            DebugSectionError(sectionID: "cloud-scenes", title: "云端 · 场景列表", message: "断网", at: t3, roundID: "r-result")
        ]
        let items = DebugExportBuilder.resultItems(round: resultRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .missing, probeCount: 0)
        check(items.count == 8, "eight result items")
        check(items.map { $0.id } == [DebugStepID.session, DebugStepID.vehicles, DebugStepID.entire, DebugStepID.driver, DebugStepID.sceneList, DebugStepID.sceneDetails, DebugStepID.localLogs, DebugStepID.probe], "item order")
        func item(_ id: String) -> DebugResultItem? { items.first { $0.id == id } }
        check(item(DebugStepID.session)?.state == .collected, "session success -> collected")
        check(item(DebugStepID.vehicles)?.state == .missing, "vehicles warning -> missing")
        check(item(DebugStepID.entire)?.state == .stale, "entire warning 过期 -> stale")
        check(item(DebugStepID.driver)?.state == .unverified, "driver warning -> unverified")
        check(item(DebugStepID.sceneList)?.state == .failed, "sceneList failed -> failed")
        check(item(DebugStepID.sceneList)?.detail.contains("场景列表超时") == true)
        check(item(DebugStepID.sceneList)?.detail.contains("当前显示上次成功：\(ts(t1))") == true, "failed points to last success")
        check(item(DebugStepID.sceneList)?.detail.contains("断网") == true, "failed includes latest error")
        check(item(DebugStepID.sceneList)?.at == t3)
        check(item(DebugStepID.sceneDetails)?.state == .optionalSkipped, "sceneDetails skipped without usable list")
        check(item(DebugStepID.sceneDetails)?.detail.contains("可选跳过：没有有效场景列表") == true)
        check(item(DebugStepID.localLogs)?.state == .unverified, "localRaw missing -> unverified")
        check(item(DebugStepID.localLogs)?.detail.contains("本机摘要已采") == true)
        check(item(DebugStepID.localLogs)?.detail.contains("原始诊断文件缺失") == true)
        check(item(DebugStepID.probe)?.state == .optionalSkipped, "probe skipped -> optionalSkipped")
        check(item(DebugStepID.probe)?.detail.contains("可选跳过") == true)

        let localOkItems = DebugExportBuilder.resultItems(round: resultRound, runningStepID: nil, hasUsableSceneList: true, localRawStatus: .ok, probeCount: 2)
        check(localOkItems.first { $0.id == DebugStepID.localLogs }?.state == .collected, "localRaw ok + success -> collected")
        check(localOkItems.first { $0.id == DebugStepID.sceneDetails }?.state == .missing, "sceneDetails pending with usable list -> missing")
        resultRound.steps[7].status = .pending
        let probePendingItems = DebugExportBuilder.resultItems(round: resultRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .ok, probeCount: 2)
        check(probePendingItems.first { $0.id == DebugStepID.probe }?.state == .unverified, "probe pending with records -> unverified")
        let probeZeroItems = DebugExportBuilder.resultItems(round: resultRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .ok, probeCount: 0)
        check(probeZeroItems.first { $0.id == DebugStepID.probe }?.state == .optionalSkipped, "probe pending zero records -> optionalSkipped")
        resultRound.steps[7].status = .success; resultRound.steps[7].summary = "已记录 2 条"
        let probeDoneItems = DebugExportBuilder.resultItems(round: resultRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .ok, probeCount: 2)
        check(probeDoneItems.first { $0.id == DebugStepID.probe }?.state == .collected, "probe success -> collected")

        var failedRound = resultRound
        failedRound.steps[2].status = .failed
        failedRound.steps[2].summary = "整车信息采集失败：超时"
        let failedItems = DebugExportBuilder.resultItems(round: failedRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .readFailed("权限"), probeCount: 0)
        check(failedItems.first { $0.id == DebugStepID.entire }?.state == .failed)
        check(failedItems.first { $0.id == DebugStepID.entire }?.detail.contains("尚无成功记录") == true, "failed without history says no success yet")
        check(failedItems.first { $0.id == DebugStepID.localLogs }?.state == .unverified, "localRaw readFailed -> unverified")
        check(failedItems.first { $0.id == DebugStepID.localLogs }?.detail.contains("读取失败：权限") == true)
        var staleWarningRound = resultRound
        staleWarningRound.steps[2].status = .warning
        staleWarningRound.steps[2].summary = "请求成功，但关键字段缺失：SOC、位置"
        let staleWarningItems = DebugExportBuilder.resultItems(round: staleWarningRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .ok, probeCount: 0)
        check(staleWarningItems.first { $0.id == DebugStepID.entire }?.state == .missing, "entire warning without 过期 -> missing")

        check(DebugResultState.collected.label == "本轮已采")
        check(DebugResultState.missing.label == "缺失")
        check(DebugResultState.stale.label == "过期")
        check(DebugResultState.failed.label == "读取失败")
        check(DebugResultState.unverified.label == "未核实")
        check(DebugResultState.optionalSkipped.label == "可选跳过")

        // MARK: 5. D04 归档 / 轮次隔离 / 标记

        let ra = makeRound(id: "A", vehicleKey: "LSVTEST0000000001", startedAt: t1)
        let rb = makeRound(id: "B", vehicleKey: "LSVTEST0000000002", startedAt: t3)
        let rc = makeRound(id: "C", vehicleKey: "unselected", startedAt: t2)
        var rounds = DebugWizardPolicy.archiveRound(ra, into: [])
        rounds = DebugWizardPolicy.archiveRound(rb, into: rounds)
        rounds = DebugWizardPolicy.archiveRound(rc, into: rounds)
        check(rounds.map { $0.id } == ["B", "C", "A"], "archived sorted by startedAt desc")
        check(rc.vehicleLabel == "未选择车辆")
        var rb2 = rb
        rb2.snapshotLine = "车况摘要：更新"
        rounds = DebugWizardPolicy.archiveRound(rb2, into: rounds)
        check(rounds.count == 3, "same id replaces")
        check(rounds.first { $0.id == "B" }?.snapshotLine == "车况摘要：更新")
        var many: [DebugRound] = []
        for index in 0..<6 {
            let r = makeRound(id: "R\(index)", startedAt: date(2027, 1, 1, 8 + index, 0, 0))
            many = DebugWizardPolicy.archiveRound(r, into: many, maxRounds: 3)
        }
        check(many.count == 3, "maxRounds caps history")
        check(many.map { $0.id } == ["R5", "R4", "R3"], "keeps newest rounds")

        let markerStart = date(2027, 1, 1, 12, 0, 0)
        let approach = DebugEventMarker(kind: .approach, at: markerStart.addingTimeInterval(30), roundStartedAt: markerStart, note: "进地库")
        check(approach.offsetSeconds == 30, "marker offset 30s")
        check(approach.note == "进地库")
        check(approach.kind.label == "接近")
        let early = DebugEventMarker(kind: .arriveDoor, at: markerStart.addingTimeInterval(-5), roundStartedAt: markerStart)
        check(early.offsetSeconds == 0, "negative offset clamps to 0")
        let labels = DebugEventMarker.Kind.allCases.map { $0.label }
        check(labels == ["接近", "到门", "离车", "折返", "实际成功", "实际失败"], "marker kind labels")
        check(DebugEventMarker.Kind.allCases.count == 6)
        check(DebugEventMarker.Kind.approach.rawValue == "approach")
        check(DebugEventMarker.Kind.resultFail.rawValue == "resultFail")
        check(DebugExportBuilder.formatOffset(0) == "+00:00")
        check(DebugExportBuilder.formatOffset(65) == "+01:05")
        check(DebugExportBuilder.formatOffset(3661) == "+01:01:01")

        var markerRound = round1
        markerRound.markers = [
            DebugEventMarker(kind: .approach, at: round1.startedAt.addingTimeInterval(90), roundStartedAt: round1.startedAt, note: "进地库"),
            DebugEventMarker(kind: .resultSuccess, at: round1.startedAt.addingTimeInterval(3600), roundStartedAt: round1.startedAt)
        ]
        let markerPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: markerRound, preparedAt: ref, endedAt: endedAt))
        check(markerPrepared.manifest.contains("- +01:30"), "marker offset formatted")
        check(markerPrepared.manifest.contains("接近"), "marker label")
        check(markerPrepared.manifest.contains("实际成功"))
        check(markerPrepared.manifest.contains("无归档轮次"), "no archived rounds")
        check(markerPrepared.text.contains("手动标记"), "text has markers section")

        let archivedPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: markerRound, archivedRounds: rounds, preparedAt: ref, endedAt: endedAt))
        check(archivedPrepared.manifest.contains("- B · 开始 \(ts(t3))"), "archived summary listed")
        check(archivedPrepared.manifest.contains("进行中"), "archived nil endedAt shows ongoing")

        // 同一 section 多次成功保留最近 N 次
        var history: [DebugSectionSnapshot] = []
        for index in 0..<10 {
            history = DebugHistoryPolicy.appendSnapshot(
                DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "T\(index)", collectedAt: date(2027, 1, 1, 9, index, 0), roundID: "r-history", isPlaceholder: false),
                to: history
            )
        }
        check(history.count == DebugHistoryPolicy.maxSnapshotsPerSection, "default limit 8 snapshots")
        check(history.count == 8)
        check(history.map { $0.text } == ["T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9"], "oldest dropped within section")
        let limited = DebugHistoryPolicy.appendSnapshot(
            DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "T10", collectedAt: date(2027, 1, 1, 10, 0, 0), roundID: "r-history", isPlaceholder: false),
            to: history,
            limit: 2
        )
        check(limited.map { $0.text } == ["T9", "T10"], "limit 2 keeps latest two")
        var mixedHistory: [DebugSectionSnapshot] = [
            DebugSectionSnapshot(sectionID: "cloud-driver", title: "云端 · 驾驶状态", text: "D0", collectedAt: t1, roundID: "r-history", isPlaceholder: false)
        ]
        for index in 0..<4 {
            mixedHistory = DebugHistoryPolicy.appendSnapshot(
                DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "E\(index)", collectedAt: date(2027, 1, 1, 9, index, 0), roundID: "r-history", isPlaceholder: false),
                to: mixedHistory,
                limit: 2
            )
        }
        let driverIndex = mixedHistory.firstIndex { $0.sectionID == "cloud-driver" }
        let entireTexts = mixedHistory.filter { $0.sectionID == "cloud-entire" }.map { $0.text }
        check(entireTexts == ["E2", "E3"], "limit applies per section")
        check(mixedHistory.contains { $0.sectionID == "cloud-driver" && $0.text == "D0" }, "other section untouched")
        _ = driverIndex

        var errorLog: [DebugSectionError] = []
        for index in 0..<7 {
            errorLog = DebugHistoryPolicy.appendError(
                DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "错误\(index)", at: date(2027, 1, 1, 9, index, 0), roundID: "r-history"),
                to: errorLog
            )
        }
        check(errorLog.count == DebugHistoryPolicy.maxErrorsPerSection, "default limit 5 errors")
        check(errorLog.map { $0.message } == ["错误2", "错误3", "错误4", "错误5", "错误6"], "oldest errors dropped")
        let errorLimit = DebugHistoryPolicy.appendError(
            DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "错误7", at: date(2027, 1, 1, 10, 0, 0), roundID: "r-history"),
            to: errorLog,
            limit: 1
        )
        check(errorLimit.map { $0.message } == ["错误7"], "error limit 1 keeps latest")

        check(DebugHistoryPolicy.latestSnapshot(for: "cloud-entire", in: mixedHistory)?.text == "E3")
        check(DebugHistoryPolicy.latestError(for: "cloud-entire", in: errorLog)?.message == "错误6")
        check(DebugHistoryPolicy.latestSnapshot(for: "missing-section", in: mixedHistory) == nil)

        // 占位快照不被当作最新成功
        var placeholderHistory: [DebugSectionSnapshot] = [
            DebugSectionSnapshot(sectionID: "rawdiag", title: "原始诊断", text: "真实日志", collectedAt: t1, roundID: "r", isPlaceholder: false)
        ]
        placeholderHistory = DebugHistoryPolicy.appendSnapshot(
            DebugSectionSnapshot(sectionID: "rawdiag", title: "原始诊断", text: "暂无原始诊断文件", collectedAt: t3, roundID: "r", isPlaceholder: true),
            to: placeholderHistory
        )
        check(DebugHistoryPolicy.latestSnapshot(for: "rawdiag", in: placeholderHistory)?.text == "真实日志", "placeholder skipped by default")
        check(DebugHistoryPolicy.latestSnapshot(for: "rawdiag", in: placeholderHistory, includePlaceholder: true)?.text == "暂无原始诊断文件")

        // 运行中导出（runningStepID 非空）+ 文件保存/存储告警
        var runningFileRound = round1
        runningFileRound.steps[2].status = .running
        runningFileRound.steps[2].summary = "正在执行…"
        let storagePrepared = DebugExportBuilder.makePrepared(DebugExportInput(
            round: runningFileRound,
            preparedAt: ref,
            endedAt: endedAt,
            runningStepID: DebugStepID.entire,
            localRawStatus: .ok,
            storageWarning: "本地会话写入失败，请立即导出",
            probeCount: 0,
            revision: 2,
            fileURL: URL(fileURLWithPath: "/tmp/risingkey-export.txt"),
            fileSaved: true
        ))
        check(storagePrepared.complete == false)
        check(storagePrepared.manifest.contains("正在执行，尚未完成"))
        check(storagePrepared.manifest.contains("存储告警：本地会话写入失败，请立即导出"))
        check(storagePrepared.manifest.contains("已另存不可变文件："))
        check(storagePrepared.manifest.contains("risingkey-export.txt"))
        check(storagePrepared.revision == 2)
        check(storagePrepared.roundID == runningFileRound.id)
        check(storagePrepared.preparedAt == ref && storagePrepared.endedAt == endedAt)
        let unsavedPrepared = DebugExportBuilder.makePrepared(DebugExportInput(
            round: round1,
            preparedAt: ref,
            endedAt: endedAt,
            fileSaved: false,
            fileError: "磁盘已满"
        ))
        check(unsavedPrepared.manifest.contains("未写入本地文件：磁盘已满（仍可复制/分享当前内容）"))
        check(!unsavedPrepared.manifest.contains("已另存不可变文件"))

        // 结果分类与清单的一致性（soft 引用，防止未使用）
        check(preparedB.resultItems.count == 8)
        check(prepared1.resultItems.first { $0.id == DebugStepID.session }?.state == .collected)
        check(approach.note == "进地库")

        // MARK: 6. D05 事件源与覆盖核实（真实 BackgroundRuntimeLog）
        let now = date(2027, 1, 1, 12, 0, 0).timeIntervalSince1970
        let nowDate = Date(timeIntervalSince1970: now)
        var emptyLog = BackgroundRuntimeLog()
        emptyLog.planRetry(at: now, wait: 3600)
        let emptyText = emptyLog.eventsText(now: now)
        check(emptyText.contains("暂无后台运行记录"), "zero-event text keeps placeholder")
        check(emptyText.contains("重试计划"), "zero-event text keeps retry plan")
        check(DebugExportBuilder.latestEventDate(in: [emptyText], reference: nowDate.addingTimeInterval(5), calendar: cal) == nil, "retry plan time excluded from latestEventDate")
        let bgSectionText = "后台运行报告\n---- 后台事件明细 ----\n" + emptyText
        check(DebugSectionQuality.isPlaceholder(sectionID: "background", text: bgSectionText) == true, "background placeholder covers no-events text")
        let noEventCoverage = DebugExportBuilder.eventCoverage(evidence: DebugLocalEvidence(eventCount: 0, lastEventAt: nil, retryPlanCount: 1, parkingCycleCount: 0), markers: [], collectedAt: nowDate.addingTimeInterval(5))
        check(noEventCoverage.verified == false, "zero event coverage not verified")
        check(noEventCoverage.detail.contains("只有重试计划"), "zero event explains retry-only")

        var zeroRound = makeRound(id: "r-zero", startedAt: nowDate.addingTimeInterval(-600))
        zeroRound.sections = [
            CollectedSection(id: "background", title: "后台运行", text: bgSectionText),
            CollectedSection(id: "rawdiag", title: "原始诊断", text: "旧原始诊断内容")
        ]
        zeroRound.snapshots = [
            DebugSectionSnapshot(sectionID: "background", title: "后台运行", text: bgSectionText, collectedAt: nowDate.addingTimeInterval(-10), roundID: "r-zero", isPlaceholder: true),
            DebugSectionSnapshot(sectionID: "rawdiag", title: "原始诊断", text: "旧原始诊断内容", collectedAt: nowDate.addingTimeInterval(-10), roundID: "r-zero", isPlaceholder: false)
        ]
        let zeroPrepared = DebugExportBuilder.makePrepared(DebugExportInput(
            round: zeroRound,
            preparedAt: nowDate.addingTimeInterval(5),
            endedAt: nowDate.addingTimeInterval(5),
            localRawStatus: .ok,
            localEvidence: DebugLocalEvidence(eventCount: 0, lastEventAt: nil, retryPlanCount: 1, parkingCycleCount: 1)
        ))
        check(zeroPrepared.complete == false, "zero-event package not complete")
        check(zeroPrepared.missingNotes.contains { $0.contains("事件覆盖未核实") }, "zero-event missing includes coverage")
        check(zeroPrepared.missingNotes.contains { $0.contains("数据段「后台运行」仅占位/未采集") }, "zero-event missing includes background placeholder")
        check(zeroPrepared.manifest.contains("未核实"), "zero-event manifest shows unverified")
        check(zeroPrepared.text.contains("旧原始诊断内容"), "zero-event partial package keeps raw text")
        check(zeroPrepared.manifest.contains("未写入本地文件"), "zero-event unsaved marker present")
        let zeroItems = DebugExportBuilder.resultItems(round: zeroRound, runningStepID: nil, hasUsableSceneList: false, localRawStatus: .ok, probeCount: 0, localEvidence: DebugLocalEvidence(eventCount: 0, lastEventAt: nil, retryPlanCount: 1, parkingCycleCount: 1), markers: [])
        check(zeroItems.first { $0.id == DebugStepID.localLogs }?.state == .unverified, "zero-event localLogs unverified")

        var realLog = BackgroundRuntimeLog()
        realLog.record("scene", detail: "back", at: now - 10)
        realLog.planRetry(at: now, wait: 3600)
        let realText = realLog.eventsText(now: now)
        let realLatest = DebugExportBuilder.latestEventDate(in: [realText], reference: nowDate.addingTimeInterval(5), calendar: Calendar.current)
        check(realLatest == Date(timeIntervalSince1970: now - 10), "latestEventDate picks real event, not future plan")
        let realEvidence = DebugLocalEvidence(eventCount: 1, lastEventAt: Date(timeIntervalSince1970: now - 10), retryPlanCount: 1, parkingCycleCount: 1, eventTimes: [Date(timeIntervalSince1970: now - 10)])
        let realMarkers = [
            DebugEventMarker(kind: .approach, at: Date(timeIntervalSince1970: now - 20), roundStartedAt: Date(timeIntervalSince1970: now - 30)),
            DebugEventMarker(kind: .resultSuccess, at: Date(timeIntervalSince1970: now - 5), roundStartedAt: Date(timeIntervalSince1970: now - 30))
        ]
        let realCoverage = DebugExportBuilder.eventCoverage(evidence: realEvidence, markers: realMarkers, collectedAt: nowDate.addingTimeInterval(2))
        check(realCoverage.verified == true, "real event within markers verified")
        check(realCoverage.detail.contains("标记期间有 1 条事件"), "real event coverage reports window count")
        check(realCoverage.detail.contains("不推断全程完整"), "coverage does not claim full-run completeness")

        var coveredRound = makeRound(id: "r-covered", startedAt: nowDate.addingTimeInterval(-60))
        allRequiredSuccess(&coveredRound, at: nowDate)
        coveredRound.sections = [
            CollectedSection(id: "env", title: "环境与状态", text: "采集时间：ok"),
            CollectedSection(id: "cloud-entire", title: "云端 · 整车信息", text: "{\"ok\":1}"),
            CollectedSection(id: "background", title: "后台运行", text: "后台运行报告\n" + realText),
            CollectedSection(id: "parking", title: "停车周期与只读影子", text: "停车 1 次")
        ]
        coveredRound.snapshots = coveredRound.sections.map {
            DebugSectionSnapshot(sectionID: $0.id, title: $0.title, text: $0.text, collectedAt: nowDate, roundID: "r-covered", isPlaceholder: DebugSectionQuality.isPlaceholder(sectionID: $0.id, text: $0.text))
        }
        coveredRound.markers = realMarkers
        let coveredPrepared = DebugExportBuilder.makePrepared(DebugExportInput(
            round: coveredRound,
            preparedAt: nowDate.addingTimeInterval(2),
            endedAt: nowDate.addingTimeInterval(2),
            hasUsableSceneList: false,
            localRawStatus: .ok,
            localEvidence: realEvidence
        ))
        check(!coveredPrepared.missingNotes.contains { $0.contains("事件覆盖未核实") }, "covered round not blocked by coverage")
        check(coveredPrepared.manifest.contains("已核实"), "covered round manifest verified")

        let oldEvidence = DebugLocalEvidence(eventCount: 1, lastEventAt: Date(timeIntervalSince1970: now - 120), retryPlanCount: 0, parkingCycleCount: 0, eventTimes: [Date(timeIntervalSince1970: now - 120)])
        let oldCoverage = DebugExportBuilder.eventCoverage(evidence: oldEvidence, markers: [
            DebugEventMarker(kind: .approach, at: Date(timeIntervalSince1970: now - 30), roundStartedAt: Date(timeIntervalSince1970: now - 40)),
            DebugEventMarker(kind: .leaveCar, at: Date(timeIntervalSince1970: now - 20), roundStartedAt: Date(timeIntervalSince1970: now - 40))
        ], collectedAt: nowDate)
        check(oldCoverage.verified == false && oldCoverage.detail.contains("标记期间内没有事件"), "old record outside markers not verified")

        // D05 收尾验收：窗外唯一事件（10:06 唯一事件、标记 10:00–10:05）不能算已覆盖
        let outsideOnly = DebugExportBuilder.eventCoverage(
            evidence: DebugLocalEvidence(eventCount: 1, lastEventAt: Date(timeIntervalSince1970: now - 10), retryPlanCount: 0, parkingCycleCount: 1, eventTimes: [Date(timeIntervalSince1970: now - 10)]),
            markers: [
                DebugEventMarker(kind: .approach, at: Date(timeIntervalSince1970: now - 40), roundStartedAt: Date(timeIntervalSince1970: now - 50)),
                DebugEventMarker(kind: .leaveCar, at: Date(timeIntervalSince1970: now - 30), roundStartedAt: Date(timeIntervalSince1970: now - 50))
            ],
            collectedAt: nowDate.addingTimeInterval(5)
        )
        check(outsideOnly.verified == false && outsideOnly.detail.contains("标记期间内没有事件") && outsideOnly.detail.contains("窗外另有更新事件"), "unique event outside marker window not verified")

        // D05 收尾验收：单个标记点不能通过
        let singleMarker = DebugExportBuilder.eventCoverage(
            evidence: realEvidence,
            markers: [DebugEventMarker(kind: .arriveDoor, at: Date(timeIntervalSince1970: now - 15), roundStartedAt: Date(timeIntervalSince1970: now - 30))],
            collectedAt: nowDate.addingTimeInterval(2)
        )
        check(singleMarker.verified == false && singleMarker.detail.contains("至少需要开始与结束两个不同时间"), "single marker point not verified")

        // D05 收尾验收：窗内有事件且窗外另有更新 → 只报窗内条数并提示窗外更新，不推断全程完整
        let insideAndNewer = DebugExportBuilder.eventCoverage(
            evidence: DebugLocalEvidence(eventCount: 2, lastEventAt: Date(timeIntervalSince1970: now - 2), retryPlanCount: 0, parkingCycleCount: 1, eventTimes: [Date(timeIntervalSince1970: now - 15), Date(timeIntervalSince1970: now - 2)]),
            markers: realMarkers,
            collectedAt: nowDate.addingTimeInterval(2)
        )
        check(insideAndNewer.verified == true, "event inside window verified")
        check(insideAndNewer.detail.contains("标记期间有 1 条事件"), "only counts in-window events")
        check(insideAndNewer.detail.contains("窗外另有更新事件"), "notes newer event outside window")
        check(insideAndNewer.detail.contains("不推断全程完整"), "does not infer full completeness")

        let noMarkerCoverage = DebugExportBuilder.eventCoverage(evidence: realEvidence, markers: [], collectedAt: nowDate)
        check(noMarkerCoverage.verified == false && noMarkerCoverage.detail.contains("未提供手动测试时间段") && noMarkerCoverage.detail.contains("实际事件范围"), "no markers unverified with range")

        let earlyCollectedCoverage = DebugExportBuilder.eventCoverage(evidence: realEvidence, markers: [
            DebugEventMarker(kind: .approach, at: Date(timeIntervalSince1970: now - 10), roundStartedAt: Date(timeIntervalSince1970: now - 20)),
            DebugEventMarker(kind: .resultSuccess, at: Date(timeIntervalSince1970: now + 30), roundStartedAt: Date(timeIntervalSince1970: now - 20))
        ], collectedAt: nowDate)
        check(earlyCollectedCoverage.verified == false && earlyCollectedCoverage.detail.contains("早于手动测试结束"), "collect before marker end unverified")

        let parkingShadow = "暂无停车周期记录\n\n当前停车周期...影子摘要..."
        check(DebugSectionQuality.isPlaceholder(sectionID: "parking", text: parkingShadow) == true, "parking shadow summary still placeholder")
        check(DebugExportBuilder.isPlaceholder(sectionID: "parking", text: "看起来非空文本", evidence: DebugLocalEvidence(parkingCycleCount: 0)) == true, "parking evidence zero forces placeholder")
        var parkingRound = makeRound(id: "r-park", startedAt: nowDate)
        parkingRound.sections = [CollectedSection(id: "parking", title: "停车周期与只读影子", text: parkingShadow)]
        let parkingPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: parkingRound, preparedAt: nowDate, endedAt: nowDate, localRawStatus: .ok, localEvidence: DebugLocalEvidence(eventCount: 1, lastEventAt: nowDate, retryPlanCount: 0, parkingCycleCount: 0)))
        check(parkingPrepared.missingNotes.contains { $0.contains("数据段「停车周期与只读影子」仅占位/未采集") }, "parking zero evidence makes missing")

        // MARK: 7. D06 导出缓存策略
        var cacheRound = makeRound(id: "r-cache", startedAt: nowDate)
        cacheRound.sections = [CollectedSection(id: "background", title: "后台运行", text: "bg A")]
        cacheRound.snapshots = [DebugSectionSnapshot(sectionID: "background", title: "后台运行", text: "bg A", collectedAt: tA, roundID: "r-cache", isPlaceholder: false)]
        let preparedA = DebugExportBuilder.makePrepared(DebugExportInput(round: cacheRound, preparedAt: tA, endedAt: tA, latestEventAt: tA, revision: 1, localFingerprint: "fpA"))
        check(DebugExportCachePolicy.canReuse(prepared: preparedA, roundID: "r-cache", revision: 1, localFingerprint: "fpA") == true, "same round/revision/fingerprint reuses")
        check(DebugExportCachePolicy.canReuse(prepared: preparedA, roundID: "r-cache", revision: 1, localFingerprint: "fpB") == false, "fingerprint change invalidates")
        check(DebugExportCachePolicy.canReuse(prepared: preparedA, roundID: "r-cache", revision: 2, localFingerprint: "fpA") == false, "revision change invalidates")
        check(DebugExportCachePolicy.canReuse(prepared: preparedA, roundID: "other", revision: 1, localFingerprint: "fpA") == false, "round change invalidates")
        check(DebugExportCachePolicy.canReuse(prepared: nil, roundID: "r-cache", revision: 1, localFingerprint: "fpA") == false, "nil not reusable")
        var cacheRoundB = cacheRound
        cacheRoundB.sections = [CollectedSection(id: "background", title: "后台运行", text: "bg B")]
        cacheRoundB.snapshots = [DebugSectionSnapshot(sectionID: "background", title: "后台运行", text: "bg B", collectedAt: t3, roundID: "r-cache", isPlaceholder: false)]
        let preparedB2 = DebugExportBuilder.makePrepared(DebugExportInput(round: cacheRoundB, preparedAt: t3, endedAt: t3, latestEventAt: t3, revision: 1, localFingerprint: "fpB"))
        check(preparedB2.text != preparedA.text, "new package B differs")
        check(preparedB2.text.contains(ts(t3)) || preparedB2.text.contains("bg B"), "new package contains B content")
        check(preparedA.text.contains("bg A"), "old package A text unchanged")
        check(!preparedA.text.contains("bg B"), "old package A not polluted by B")

        // MARK: 8. D07 已恢复错误
        var resolvedRound = makeRound(id: "r-resolved", startedAt: t1)
        allRequiredSuccess(&resolvedRound, at: t2)
        resolvedRound.sections = [
            CollectedSection(id: "env", title: "环境与状态", text: "ok"),
            CollectedSection(id: "cloud-entire", title: "云端 · 整车信息", text: "{\"ok\":1}")
        ]
        resolvedRound.errors = [DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "断网失败", at: t1, roundID: "r-resolved")]
        resolvedRound.snapshots = [
            DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "{\"ok\":1}", collectedAt: t2, roundID: "r-resolved", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "env", title: "环境与状态", text: "ok", collectedAt: t2, roundID: "r-resolved", isPlaceholder: false)
        ]
        check(DebugExportBuilder.errorResolution(for: resolvedRound.errors[0], in: resolvedRound) == t2, "error resolved by later success")
        check(DebugExportBuilder.unresolvedErrors(in: resolvedRound).isEmpty, "no unresolved errors")
        check(DebugExportBuilder.resolvedErrors(in: resolvedRound).count == 1, "one resolved error")
        let resolvedPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: resolvedRound, preparedAt: t3, endedAt: t3, hasUsableSceneList: false, localRawStatus: .ok))
        check(resolvedPrepared.complete == true, "resolved error does not block complete")
        check(!resolvedPrepared.missingNotes.contains { $0.contains("存在 1 条采集错误") }, "resolved error not missing")
        check(resolvedPrepared.manifest.contains("已恢复错误（1）"), "manifest resolved count")
        check(resolvedPrepared.manifest.contains("断网失败"), "manifest keeps error reason")
        check(resolvedPrepared.text.contains("状态：已恢复（后续成功快照 \(ts(t2))）"), "text shows recovered status")

        var twoErrorRound = makeRound(id: "r-twoerr", startedAt: t1)
        allRequiredSuccess(&twoErrorRound, at: t3)
        let errEntire = DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "整车失败", at: t1, roundID: "r-twoerr")
        let errScene = DebugSectionError(sectionID: "cloud-scene-101", title: "场景详情 101", message: "场景失败", at: t3, roundID: "r-twoerr")
        twoErrorRound.errors = [errEntire, errScene]
        twoErrorRound.snapshots = [
            DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "ok", collectedAt: t2, roundID: "r-twoerr", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "cloud-scene-100", title: "场景详情 100", text: "old", collectedAt: t1.addingTimeInterval(-60), roundID: "r-twoerr", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "cloud-scene-102", title: "场景详情 102", text: "other", collectedAt: date(2027, 1, 1, 9, 15, 0), roundID: "r-twoerr", isPlaceholder: false)
        ]
        check(DebugExportBuilder.unresolvedErrors(in: twoErrorRound).count == 1, "one unresolved")
        check(DebugExportBuilder.unresolvedErrors(in: twoErrorRound).first?.sectionID == "cloud-scene-101", "scene 101 unresolved")
        check(DebugExportBuilder.errorResolution(for: errScene, in: twoErrorRound) == nil, "scene 101 no resolution")
        let twoErrPrepared = DebugExportBuilder.makePrepared(DebugExportInput(round: twoErrorRound, preparedAt: t3, endedAt: t3, hasUsableSceneList: false, localRawStatus: .ok))
        check(twoErrPrepared.complete == false, "unresolved error blocks complete")
        check(twoErrPrepared.missingNotes.contains { $0.contains("存在 1 条采集错误（未解决") }, "missing note says unresolved")
        check(twoErrPrepared.manifest.contains("未解决错误（1）"), "manifest unresolved group")
        check(twoErrPrepared.manifest.contains("已恢复错误（1）"), "manifest resolved group")

        var oldSuccessRound = makeRound(id: "r-oldok", startedAt: t1)
        oldSuccessRound.errors = [DebugSectionError(sectionID: "cloud-entire", title: "云端 · 整车信息", message: "旧后失败", at: t2, roundID: "r-oldok")]
        oldSuccessRound.snapshots = [DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息", text: "old", collectedAt: t1, roundID: "r-oldok", isPlaceholder: false)]
        check(DebugExportBuilder.errorResolution(for: oldSuccessRound.errors[0], in: oldSuccessRound) == nil, "success before error does not resolve")

        let persistedResolved = DebugPersistedState(version: DebugPersistedState.currentVersion, rounds: [resolvedRound], activeRoundIDByVehicle: ["LSVTEST0000000001": "r-resolved"])
        let persistedResolvedData = try! JSONEncoder().encode(persistedResolved)
        let decodedResolved = try! JSONDecoder().decode(DebugPersistedState.self, from: persistedResolvedData)
        let decodedRound = decodedResolved.rounds.first!
        check(decodedRound.snapshots.count == resolvedRound.snapshots.count)
        check(decodedRound.errors.count == resolvedRound.errors.count)
        check(DebugExportBuilder.errorResolution(for: decodedRound.errors[0], in: decodedRound) == t2, "resolution survives persistence")

        // MARK: 9. D08 任务门
        var gate = DebugRunGate()
        let token1 = UUID()
        check(gate.begin(stepID: DebugStepID.entire, token: token1) == true, "first begin ok")
        let tokenX = UUID()
        check(gate.begin(stepID: DebugStepID.entire, token: tokenX) == false, "duplicate begin blocked")
        check(gate.runningStepID == DebugStepID.entire, "running step unchanged on duplicate")
        gate.reset()
        let token2 = UUID()
        check(gate.begin(stepID: DebugStepID.entire, token: token2) == true, "begin after reset ok")
        check(gate.finish(token: token1) == false, "old token cannot finish new task")
        check(gate.runningStepID == DebugStepID.entire, "old finish does not clear running step")
        check(gate.activeToken == token2, "active token remains new")
        let token3 = UUID()
        check(gate.begin(stepID: DebugStepID.entire, token: token3) == false, "still blocked while new task active")
        check(gate.finish(token: token2) == true, "new token finishes")
        check(gate.runningStepID == nil && gate.activeToken == nil, "cleared after finish")
        let token4 = UUID()
        check(gate.begin(stepID: DebugStepID.entire, token: token4) == true, "begin after finish ok")

        // MARK: 10. 调试采集/导出自动脱敏
        let piiJSON = #"{"vin":"LSJWK4097PS129926","licensePlate":"渝ADD5406","ownerPhone":"13162231510","ownerIdCard":"429006199404144250","engineCode":"A123C23A10168764","grantId":"1580466400561996466","authUserId":552982,"license":{"plate":"","vin":"LSJWK4097PS129926"},"Period":{"latitude":29.700359,"longitude":106.590438}}"#
        let scrubbedVehicles = DebugPrivacyScrub.scrubText(sectionID: "cloud-vehicles", text: piiJSON)
        let scrubbedData = scrubbedVehicles.data(using: .utf8)!
        let scrubbedObj = try? JSONSerialization.jsonObject(with: scrubbedData) as? [String: Any]
        check(scrubbedObj != nil, "scrubbed cloud-vehicles JSON should parse")
        check(!scrubbedVehicles.contains("LSJWK4097PS129926"), "raw VIN must not leak")
        check(!scrubbedVehicles.contains("渝ADD5406"), "raw plate must not leak")
        check(!scrubbedVehicles.contains("13162231510"), "raw phone must not leak")
        check(!scrubbedVehicles.contains("429006199404144250"), "raw idcard must not leak")
        check(!scrubbedVehicles.contains("A123C23A10168764"), "raw engineCode must not leak")
        check(!scrubbedVehicles.contains("1580466400561996466"), "raw grantId must not leak")
        check(!scrubbedVehicles.contains("552982"), "raw authUserId must not leak")
        check((scrubbedObj?["vin"] as? String) == "*************9926", "VIN keeps last 4")
        check((scrubbedObj?["ownerPhone"] as? String) == "131****1510", "phone keeps 3+4")
        check((scrubbedObj?["licensePlate"] as? String) == "渝A***06", "plate keeps 2+2")
        check((scrubbedObj?["ownerIdCard"] as? String) == "**************4250", "idcard keeps last 4")
        check((scrubbedObj?["engineCode"] as? String) == "************8764", "engineCode keeps last 4")
        check((scrubbedObj?["grantId"] as? String) == "***", "grantId masked")
        check((scrubbedObj?["authUserId"] as? String) == "***", "authUserId masked")
        let licenseObj = scrubbedObj?["license"] as? [String: Any]
        check((licenseObj?["vin"] as? String) == "*************9926", "nested license.vin scrubbed")
        check((licenseObj?["plate"] as? String) == "", "nested license.plate stays empty")
        let periodObj = scrubbedObj?["Period"] as? [String: Any]
        let latNum = (periodObj?["latitude"] as? NSNumber)?.doubleValue ?? 0
        let lonNum = (periodObj?["longitude"] as? NSNumber)?.doubleValue ?? 0
        check(abs(latNum - 29.70) < 0.001, "latitude rounded to ~29.70, got \(latNum)")
        check(abs(lonNum - 106.59) < 0.001, "longitude rounded to ~106.59, got \(lonNum)")
        check(abs(latNum - 29.700359) > 0.0001, "latitude no longer original precision")
        check(abs(lonNum - 106.590438) > 0.0001, "longitude no longer original precision")

        let rawDiagPassthrough = DebugPrivacyScrub.scrubText(sectionID: "rawdiag", text: piiJSON)
        check(rawDiagPassthrough == piiJSON, "rawdiag section must not be scrubbed")
        let nonJSONPassthrough = DebugPrivacyScrub.scrubText(sectionID: "cloud-entire", text: "not-json {")
        check(nonJSONPassthrough == "not-json {", "non-JSON cloud text stays unchanged")
        let nonCloudPassthrough = DebugPrivacyScrub.scrubText(sectionID: "env", text: piiJSON)
        check(nonCloudPassthrough == piiJSON, "non-cloud section stays unchanged")

        let scrubbedSection = DebugPrivacyScrub.scrubSection(CollectedSection(id: "cloud-vehicles", title: "t", text: piiJSON))
        check(!scrubbedSection.text.contains("LSJWK4097PS129926"), "scrubSection masks VIN")
        let untouchedSection = DebugPrivacyScrub.scrubSection(CollectedSection(id: "probe", title: "t", text: piiJSON))
        check(untouchedSection.text == piiJSON, "scrubSection keeps non-cloud section")
        let scrubbedRound = DebugPrivacyScrub.scrubRound(makeRound(id: "r-pii", startedAt: t1, sections: [CollectedSection(id: "cloud-vehicles", title: "t", text: piiJSON)], snapshots: [DebugSectionSnapshot(sectionID: "cloud-vehicles", title: "t", text: piiJSON, collectedAt: t1, roundID: "r-pii", isPlaceholder: false)]))
        check(!scrubbedRound.sections[0].text.contains("LSJWK4097PS129926"), "scrubRound masks section text")
        check(!scrubbedRound.snapshots[0].text.contains("LSJWK4097PS129926"), "scrubRound masks snapshot text")

        // MARK: 11. 充电状态摘要（调试采集）
        let chargeJSON = CarJSON.parse(#"{"HVBattery":{"BMSChargeStatus":1,"BMSChrgSpRsn":2},"IMCUCharge":{"IMCUChrgTrgtSOCDspCmd":6},"BMSChrgCtrl":{"A":1},"BMSDsChrgCtrl":{"B":1},"Door":{"ChargeCapOpenStatus":1},"Period":{"BattSOC":86,"BMSPackSOCDsp":86.7,"BMSPackSOH":95.6,"BMSPackVol":444,"BMSPackCrnt":0,"BattVoltage":12.56,"ChargingRemainTime":32,"IMCUVehElecRng":414,"EventTime":1798808823201}}"#) ?? .null
        let chargeSnapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: chargeJSON)
        let chargeText = DebugChargeSummary.text(fromEntireCarInfo: chargeJSON, snapshot: chargeSnapshot)
        check(!chargeText.isEmpty, "charge summary not empty")
        check(chargeText.contains("充电状态：1 慢充中"), "charge status label")
        check(chargeText.contains("充电中：是"), "charging yes")
        check(chargeText.contains("放电中：否"), "discharging no")
        check(chargeText.contains("当前电量："), "soc present")
        check(chargeText.contains("充电上限：90%"), "charge limit 90")
        check(chargeText.contains("充电口盖：打开"), "charge cap open")
        check(chargeText.contains("充电剩余时间：32 分钟"), "remain minutes")
        check(chargeText.contains("充电停止原因码：2"), "charge stop reason")
        check(chargeText.contains("95.6"), "soh present")
        check(chargeText.contains("414"), "range present")
        check(chargeText.contains("12V 电压：12.56 V"), "12v voltage")
        check(chargeText.contains("电池包电压：444 V"), "pack voltage")
        check(chargeText.contains("BMSChargeStatus"), "raw snippet contains BMSChargeStatus")
        check(chargeText.contains("充电相关原始字段（脱敏前原样，不含 PII）："), "raw snippet header")

        let unpluggedJSON = CarJSON.parse(#"{"HVBattery":{"BMSChargeStatus":0},"Period":{"BattSOC":50}}"#) ?? .null
        let unpluggedSnapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: unpluggedJSON)
        let unpluggedText = DebugChargeSummary.text(fromEntireCarInfo: unpluggedJSON, snapshot: unpluggedSnapshot)
        check(unpluggedText.contains("充电状态：0 未插枪"), "unplugged status")
        check(unpluggedText.contains("充电上限：未知"), "missing limit unknown")
        check(unpluggedText.contains("充电中：否"), "unplugged not charging")

        let emptyCharge = DebugChargeSummary.text(fromEntireCarInfo: .object([:]), snapshot: CarSnapshot())
        check(emptyCharge.isEmpty, "empty object -> empty summary")

        // MARK: 12. 充电段缺失占位（有值 -> 缺失 -> 重开导出）
        let valuedChargeJSON = CarJSON.parse(#"{"HVBattery":{"BMSChargeStatus":1},"Period":{"BattSOC":86,"BMSPackSOCDsp":86.7}}"#) ?? .null
        let valuedChargeSnapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: valuedChargeJSON)
        let valuedChargeText = DebugChargeSummary.sectionText(fromEntireCarInfo: valuedChargeJSON, snapshot: valuedChargeSnapshot)
        check(!valuedChargeText.isEmpty, "valued charge section text")
        check(!valuedChargeText.contains("本次整车响应未包含充电相关字段"), "valued charge should not be placeholder")

        let missingChargeText = DebugChargeSummary.sectionText(fromEntireCarInfo: .object([:]), snapshot: CarSnapshot())
        check(missingChargeText == "本次整车响应未包含充电相关字段（历史快照保留）", "missing charge placeholder text")

        var chargeRound = makeRound(id: "r-charge", startedAt: t1)
        allRequiredSuccess(&chargeRound, at: t2)
        chargeRound.sections = [
            CollectedSection(id: "env", title: "环境与状态", text: "ok"),
            CollectedSection(id: "cloud-entire", title: "云端 · 整车信息 getEntireCarInfo", text: "{\"ok\":1}"),
            CollectedSection(id: "cloud-charge", title: "云端 · 充电状态", text: valuedChargeText),
            CollectedSection(id: "background", title: "后台运行", text: "后台运行报告\n" + realText),
            CollectedSection(id: "parking", title: "停车周期与只读影子", text: "停车 1 次")
        ]
        chargeRound.snapshots = [
            DebugSectionSnapshot(sectionID: "cloud-entire", title: "云端 · 整车信息 getEntireCarInfo", text: "{\"ok\":1}", collectedAt: t2, roundID: "r-charge", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "cloud-charge", title: "云端 · 充电状态", text: valuedChargeText, collectedAt: t2, roundID: "r-charge", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "background", title: "后台运行", text: "后台运行报告\n" + realText, collectedAt: t2, roundID: "r-charge", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "parking", title: "停车周期与只读影子", text: "停车 1 次", collectedAt: t2, roundID: "r-charge", isPlaceholder: false),
            DebugSectionSnapshot(sectionID: "env", title: "环境与状态", text: "ok", collectedAt: t2, roundID: "r-charge", isPlaceholder: false)
        ]
        // 有值 -> 缺失：只更新当前段为占位，不追加快照
        if let idx = chargeRound.sections.firstIndex(where: { $0.id == "cloud-charge" }) {
            chargeRound.sections[idx] = CollectedSection(id: "cloud-charge", title: "云端 · 充电状态", text: missingChargeText)
        }
        check(chargeRound.sections.first(where: { $0.id == "cloud-charge" })?.text == missingChargeText, "current charge section replaced by placeholder")
        check(chargeRound.snapshots.filter { $0.sectionID == "cloud-charge" }.count == 1, "no new snapshot appended on missing")
        check(chargeRound.snapshots.first(where: { $0.sectionID == "cloud-charge" })?.text == valuedChargeText, "old valued snapshot preserved")

        let chargePrepared = DebugExportBuilder.makePrepared(DebugExportInput(
            round: chargeRound,
            preparedAt: t3,
            endedAt: t3,
            hasUsableSceneList: false,
            localRawStatus: .ok,
            localEvidence: realEvidence
        ))
        let fullExport = chargePrepared.text
        let currentMarker = "==================== 当前数据段 ===================="
        let historyMarker = "==================== 历史快照 ·"
        if let currentRange = fullExport.range(of: currentMarker) {
            let afterCurrent = String(fullExport[currentRange.lowerBound...])
            let currentBlock: String
            if let histRange = afterCurrent.range(of: historyMarker) {
                currentBlock = String(afterCurrent[..<histRange.lowerBound])
            } else {
                currentBlock = afterCurrent
            }
            check(currentBlock.contains(missingChargeText), "export current section shows missing placeholder")
            check(!currentBlock.contains(valuedChargeText), "export current section does not keep old charge value")
        } else {
            check(false, "export missing current marker")
        }
        let historyBlock = fullExport.components(separatedBy: historyMarker).dropFirst().joined(separator: historyMarker)
        check(historyBlock.contains(valuedChargeText), "export history keeps old valued snapshot")

        let encodedRound = try! JSONEncoder().encode(chargeRound)
        let decodedRound2 = try! JSONDecoder().decode(DebugRound.self, from: encodedRound)
        let reopenedPrepared = DebugExportBuilder.makePrepared(DebugExportInput(
            round: decodedRound2,
            preparedAt: t3,
            endedAt: t3,
            hasUsableSceneList: false,
            localRawStatus: .ok,
            localEvidence: realEvidence
        ))
        let reopenedExport = reopenedPrepared.text
        if let currentRange = reopenedExport.range(of: currentMarker) {
            let afterCurrent = String(reopenedExport[currentRange.lowerBound...])
            let currentBlock: String
            if let histRange = afterCurrent.range(of: historyMarker) {
                currentBlock = String(afterCurrent[..<histRange.lowerBound])
            } else {
                currentBlock = afterCurrent
            }
            check(currentBlock.contains(missingChargeText), "reopened export current section shows placeholder")
            check(!currentBlock.contains(valuedChargeText), "reopened export current section does not keep old charge value")
        } else {
            check(false, "reopened export missing current marker")
        }
        let reopenedHistory = reopenedExport.components(separatedBy: historyMarker).dropFirst().joined(separator: historyMarker)
        check(reopenedHistory.contains(valuedChargeText), "reopened export history keeps old valued snapshot")

        print("现场采集复审离线检查通过 \(count) 项")
    }
}
