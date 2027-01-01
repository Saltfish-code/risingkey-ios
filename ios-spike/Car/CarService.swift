import Foundation

struct CloudSubmitResult: Equatable {
    let commandId: String
    let eventId: String
    let channel: CarCommandChannel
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
    func updateScene(_ detail: CarJSON) async throws -> [TravelScene]
    func submitCloudCommand(_ resolved: ResolvedCloudCommand, clientId: String) async throws -> CloudSubmitResult
    /// 返回 `.pending` 表示继续轮询；返回 settled 的结果表示终态。
    func pollCloudCommand(commandId: String, eventId: String, clientId: String) async throws -> CommandRunPolicy.Outcome
}
