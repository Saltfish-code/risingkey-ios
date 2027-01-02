import Foundation

struct CloudSubmitResult: Equatable {
    let commandId: String
    let eventId: String
    let channel: CarCommandChannel
}

/// 场景预约保存结果：保存成功但列表刷新失败单独表达，避免误报保存失败。
enum SceneUpdateOutcome: Equatable {
    case saved([TravelScene])
    case savedNeedsReload(String)
}

/// 关闭场景后的核实结果：只有列表明确显示已停止（statusCode == 0）才算关闭完成。
/// 关闭接口成功但刷新失败、场景缺失、缺状态码/未知码都属于 `.unknown`，不能显示已确认关闭。
enum CarSceneCloseOutcome: Equatable {
    /// 关闭接口成功，刷新后的列表明确显示已停止。
    case stopped
    /// 关闭接口成功并刷新成功，但列表显示仍在运行（statusCode 1/2）。
    case running
    /// 关闭接口成功，但无法确认已停止（刷新失败、场景缺失、缺状态码/未知码）。
    case unknown(reason: String, needsReload: Bool)
    /// 关闭接口失败或被占用。
    case failed(String)

    var isConfirmedStopped: Bool {
        if case .stopped = self { return true }
        return false
    }
    var needsReloadMessage: String? {
        if case .unknown(let reason, true) = self { return reason }
        return nil
    }

    var failureMessage: String? {
        if case .failed(let message) = self { return message }
        return nil
    }
}

/// CarStore.updateScene 对界面返回的保存结果。
enum CarSceneSaveOutcome: Equatable {
    case saved
    case savedNeedsReload(String)
    case failed(String)

    var isSaved: Bool {
        switch self {
        case .saved, .savedNeedsReload: return true
        case .failed: return false
        }
    }

    var needsReloadMessage: String? {
        if case .savedNeedsReload(let message) = self { return message }
        return nil
    }

    var failureMessage: String? {
        if case .failed(let message) = self { return message }
        return nil
    }
}

/// 界面数据来源。`CloudCarService` 走真实云端，`MockCarService` 只用于预览和演示。
@MainActor
protocol CarServicing: AnyObject {
    var isMock: Bool { get }
    func fetchSnapshot() async throws -> CarSnapshot
    func wakeUp() async throws
    func fetchTrips(period: TripPeriod) async throws -> TripsPayload
    func fetchScenes() async throws -> [TravelScene]
    func fetchSceneDetail(_ scene: TravelScene) async throws -> TravelScene
    func executeScene(_ scene: TravelScene) async throws
    func closeScene(_ scene: TravelScene) async throws
    func updateScene(_ detail: CarJSON) async throws -> SceneUpdateOutcome
    func submitCloudCommand(_ resolved: ResolvedCloudCommand, clientId: String) async throws -> CloudSubmitResult
    /// 返回 `.pending` 表示继续轮询；返回 settled 的结果表示终态。
    func pollCloudCommand(commandId: String, eventId: String, clientId: String) async throws -> CommandRunPolicy.Outcome
    /// 0.102 充电/放电指令（路径与 application 见 `CarChargeCommand`）。
    func submitChargeCommand(_ command: CarChargeCommand) async throws -> CloudSubmitResult
    func pollChargeCommand(commandId: String, eventId: String) async throws -> CommandRunPolicy.Outcome
}

extension CarServicing {
    /// 未接入充电指令的实现（如测试替身）默认拒绝提交。
    @MainActor
    func submitChargeCommand(_ command: CarChargeCommand) async throws -> CloudSubmitResult {
        throw CarCloudError.malformed("chargeUnsupported")
    }

    /// 未接入充电指令的实现默认返回未知，由界面提示不可用。
    @MainActor
    func pollChargeCommand(commandId: String, eventId: String) async throws -> CommandRunPolicy.Outcome {
        .unknown(detail: "充电回执不可用")
    }
}
