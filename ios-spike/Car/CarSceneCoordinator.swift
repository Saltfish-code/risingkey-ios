import Foundation

struct CarSceneActionResult: Equatable {
    var completed: [String] = []
    var failed: [String] = []
    var reloadMessage: String? = nil

    var succeeded: Bool { failed.isEmpty }
    var summary: String {
        var parts: [String] = []
        if !completed.isEmpty { parts.append("已完成：" + completed.joined(separator: "、")) }
        if !failed.isEmpty { parts.append("未完成：" + failed.joined(separator: "、")) }
        if let reloadMessage, !reloadMessage.isEmpty {
            parts.append("列表刷新失败：\(reloadMessage)，请重新加载")
        }
        return parts.isEmpty ? "没有变化" : parts.joined(separator: "；")
    }
}

/// 场景操作协调：只处理明确互斥组（夏日 ↔ 冬日），先完整校验目标与互斥项再写入；
/// 整个多步操作统一占用 CarStore（beginSceneAction/endSceneAction），跨步失败列明已完成/未完成并重新读取。
@MainActor
struct CarSceneCoordinator {
    let store: CarStore

    init(store: CarStore) { self.store = store }

    /// 夏日/冬日互斥组键：明确 sceneCode 优先，未知类型不按名称猜测；无编码时只认官方已知场景名。
    /// 明确编码为其它值的场景（例如 code "camp" 的“夏季露营”）即使名称含夏/冬也不入组。
    static func mutualGroupKey(for scene: TravelScene) -> String? {
        let code = scene.sceneCode?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        if !code.isEmpty {
            if code == "summer" || code == "ctltravelsummer" || code == "travel_summer" { return "summer" }
            if code == "winter" || code == "ctltravelwinter" || code == "travel_winter" { return "winter" }
            return nil
        }
        let name = scene.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name == "夏日出行" { return "summer" }
        if name == "冬日出行" || name == "冬季出行" { return "winter" }
        return nil
    }

    static func isMutuallyExclusive(_ a: TravelScene, _ b: TravelScene) -> Bool {
        guard a.sceneId != b.sceneId,
              let ka = mutualGroupKey(for: a),
              let kb = mutualGroupKey(for: b) else { return false }
        return Set([ka, kb]) == Set(["summer", "winter"])
    }

    func runNow(_ scene: TravelScene) async -> CarSceneActionResult {
        guard let token = store.beginSceneAction() else {
            return CarSceneActionResult(failed: ["场景操作还在处理中，请稍候"])
        }
        defer { store.endSceneAction(token) }

        var result = CarSceneActionResult()
        // 先严格校验目标自身：必须仍在最新列表、且状态明确已停止，否则零关闭、零执行直接返回。
        guard let target = store.scenes.first(where: { $0.sceneId == scene.sceneId }) else {
            result.failed.append("\(scene.name)不在场景列表中，请刷新后重试")
            return result
        }
        switch target.runState {
        case .unknown:
            result.failed.append("\(target.name)状态未知，请刷新后重试")
            return result
        case .running:
            result.failed.append("\(target.name)正在运行，请先关闭后再试")
            return result
        case .stopped:
            break
        }
        // 所有互斥对端都按三态处理：只有明确已停止（statusCode == 0）才允许执行目标；
        // 缺状态码/未知码/仍在运行/关闭后无法确认都中止，不执行目标。
        let opponents = store.scenes.filter { $0.sceneId != target.sceneId && Self.isMutuallyExclusive(target, $0) }

        for other in opponents {
            switch other.runState {
            case .stopped:
                continue
            case .unknown:
                result.failed.append("\(other.name)状态未知，执行\(target.name)未执行，请先核实")
                return result
            case .running:
                let closeOutcome = await store.closeScene(other, operationID: token, announce: false)
                switch closeOutcome {
                case .stopped:
                    result.completed.append("关闭\(other.name)")
                case .running:
                    result.failed.append("\(other.name)仍在运行，执行\(target.name)未执行，请稍后核实")
                    return result
                case .unknown(let reason, let needsReload):
                    result.failed.append("关闭\(other.name)后状态未知，待核实")
                    result.failed.append("执行\(target.name)未执行")
                    if needsReload { result.reloadMessage = reason }
                    return result
                case .failed:
                    result.failed.append("关闭\(other.name)失败")
                    result.failed.append("执行\(target.name)未执行")
                    if await store.refreshScenes() == false {
                        result.reloadMessage = store.lastError ?? "场景列表重新读取失败"
                    }
                    return result
                }
            }
        }

        let ok = await store.executeScene(target, operationID: token, announce: false)
        if ok {
            result.completed.append("执行\(target.name)")
        } else {
            result.failed.append("执行\(target.name)失败")
        }
        return result
    }

    func setEnabled(_ scene: TravelScene, enabled: Bool) async -> CarSceneActionResult {
        guard let token = store.beginSceneAction() else {
            return CarSceneActionResult(failed: ["场景操作还在处理中，请稍候"])
        }
        defer { store.endSceneAction(token) }

        var result = CarSceneActionResult()
        let actionName = enabled ? "开启" : "关闭"

        guard let target = await resolvedScene(scene) else {
            result.failed.append("读取\(scene.name)详情失败")
            return result
        }
        guard target.detailLoaded, let targetRaw = target.rawDetail else {
            result.failed.append("读取\(target.name)详情失败")
            return result
        }
        guard !target.periods.isEmpty else {
            result.failed.append("\(target.name)还没有预约时间")
            return result
        }

        let targetPeriods: [TravelScenePeriod]
        if enabled {
            if target.periods.contains(where: { $0.enabled }) {
                targetPeriods = target.periods
            } else {
                targetPeriods = target.periods.map { period in
                    var copy = period
                    copy.appointmentSwitch = 1
                    return copy
                }
            }
        } else {
            targetPeriods = target.periods.map { period in
                var copy = period
                copy.appointmentSwitch = 0
                return copy
            }
        }
        guard let targetPayload = TravelSceneEditor.setPeriods(targetRaw, periods: targetPeriods) else {
            result.failed.append("\(target.name)预约内容无法保存")
            return result
        }

        return await applyPeriodPayload(target: target, targetPayload: targetPayload,
                                        actionName: actionName, closeOpponents: enabled, token: token)
    }

    /// 统一预约时间入口（单条时段开关、编辑、新增、删除）：结果包含启用时段时，
    /// 与 setEnabled(true) 一样先完整校验互斥对端再写入；全部停用或删除时只写目标。
    func updatePeriods(_ scene: TravelScene, periods: [TravelScenePeriod]) async -> CarSceneActionResult {
        guard let token = store.beginSceneAction() else {
            return CarSceneActionResult(failed: ["场景操作还在处理中，请稍候"])
        }
        defer { store.endSceneAction(token) }
        guard let target = await resolvedScene(scene), target.detailLoaded, let targetRaw = target.rawDetail else {
            return CarSceneActionResult(failed: ["读取\(scene.name)详情失败"])
        }
        guard let targetPayload = TravelSceneEditor.setPeriods(targetRaw, periods: periods) else {
            return CarSceneActionResult(failed: ["\(target.name)预约内容无法保存"])
        }
        let enabling = periods.contains(where: { $0.enabled })
        return await applyPeriodPayload(target: target, targetPayload: targetPayload,
                                        actionName: "保存", closeOpponents: enabling, token: token)
    }

    /// 写入预约内容：先完整校验互斥对端（每次都已加载详情且可保存），全部通过后才开始写入；
    /// 先逐个停用对端，再写目标。任何对端校验失败零写入。
    private func applyPeriodPayload(target: TravelScene, targetPayload: CarJSON, actionName: String,
                                    closeOpponents: Bool, token: UUID) async -> CarSceneActionResult {
        var result = CarSceneActionResult()

        var opponentPayloads: [(scene: TravelScene, payload: CarJSON)] = []
        if closeOpponents {
            let opponents = store.scenes.filter {
                $0.sceneId != target.sceneId && Self.isMutuallyExclusive(target, $0) && $0.isAppointmentOn
            }
            for other in opponents {
                guard let resolvedOther = await resolvedScene(other) else {
                    result.failed.append("读取\(other.name)详情失败")
                    return result
                }
                guard resolvedOther.detailLoaded, let otherRaw = resolvedOther.rawDetail else {
                    result.failed.append("读取\(other.name)详情失败")
                    return result
                }
                guard !resolvedOther.periods.isEmpty else {
                    result.failed.append("\(other.name)没有可停用的预约时间")
                    return result
                }
                let otherPeriods = resolvedOther.periods.map { period in
                    var copy = period
                    copy.appointmentSwitch = 0
                    return copy
                }
                guard let payload = TravelSceneEditor.setPeriods(otherRaw, periods: otherPeriods) else {
                    result.failed.append("\(resolvedOther.name)预约内容无法保存")
                    return result
                }
                opponentPayloads.append((resolvedOther, payload))
            }
        }

        for opponent in opponentPayloads {
            let out = await store.updateScene(opponent.payload, announce: false, operationID: token)
            switch out {
            case .saved:
                result.completed.append("关闭\(opponent.scene.name)预约")
                // 最新一次保存返回了完整列表，先前的刷新失败提示已被新列表覆盖。
                result.reloadMessage = nil
            case .savedNeedsReload(let message):
                result.completed.append("关闭\(opponent.scene.name)预约")
                result.reloadMessage = message
            case .failed:
                result.failed.append("关闭\(opponent.scene.name)预约失败")
                result.failed.append("\(actionName)\(target.name)预约未执行")
                if await store.refreshScenes() {
                    result.reloadMessage = nil
                } else {
                    result.reloadMessage = store.lastError ?? "场景列表重新读取失败"
                }
                return result
            }
        }

        let out = await store.updateScene(targetPayload, announce: false, operationID: token)
        switch out {
        case .saved:
            result.completed.append("\(actionName)\(target.name)预约")
            result.reloadMessage = nil
        case .savedNeedsReload(let message):
            result.completed.append("\(actionName)\(target.name)预约")
            result.reloadMessage = message
        case .failed:
            result.failed.append("\(actionName)\(target.name)预约失败")
            if await store.refreshScenes() {
                result.reloadMessage = nil
            } else {
                result.reloadMessage = store.lastError ?? "场景列表重新读取失败"
            }
        }
        return result
    }

    private func resolvedScene(_ scene: TravelScene) async -> TravelScene? {
        let current = store.scenes.first(where: { $0.sceneId == scene.sceneId }) ?? scene
        if current.detailLoaded, current.rawDetail != nil { return current }
        guard let loaded = await store.loadSceneDetail(current) else { return nil }
        let merged = store.scenes.first(where: { $0.sceneId == loaded.sceneId }) ?? loaded
        if merged.detailLoaded, merged.rawDetail != nil { return merged }
        if loaded.detailLoaded, loaded.rawDetail != nil { return loaded }
        return nil
    }
}
