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

/// 关闭场景执行的结果：关闭接口成功但列表刷新失败单独表达。
enum CarSceneCloseOutcome: Equatable {
    case closed
    case closedNeedsReload(String)
    case failed(String)

    var isClosed: Bool {
        switch self {
        case .closed, .closedNeedsReload: return true
        case .failed: return false
        }
    }

    var needsReloadMessage: String? {
        if case .closedNeedsReload(let message) = self { return message }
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
}
