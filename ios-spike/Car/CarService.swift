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

/// 真实云端实现。只读接口和车控都走 `CarCloudClient`，不打印请求或响应内容。
@MainActor
final class CloudCarService: CarServicing {
    let isMock = false
    private let client: CarCloudClient
    private let vin: String
    private var classifier = CommandResultClassifier()
    private var sceneCache: [Int64: TravelScene] = [:]

    init(client: CarCloudClient, vin: String) {
        self.client = client
        self.vin = vin
    }

    func updateClassifier(_ classifier: CommandResultClassifier) {
        self.classifier = classifier
    }

    func fetchSnapshot() async throws -> CarSnapshot {
        let data = try await client.entireCarInfo(vin: vin)
        return CarSnapshotMapper.snapshot(fromEntireCarInfo: data)
    }

    func wakeUp() async throws {
        _ = try await client.wakeup(vin: vin)
    }

    func fetchTrips(period: TripPeriod) async throws -> TripsPayload {
        // 官方没有单一聚合接口；行程数据来源待定（本地采样或后续核对到的接口）。
        // 这里不编造数据，返回空表示界面显示空态。
        TripsPayload.empty
    }

    func fetchScenes() async throws -> [TravelScene] {
        let scenes = TravelSceneMapper.list(from: try await client.sceneList(vin: vin))
        for scene in scenes { sceneCache[scene.sceneId] = scene }
        return scenes
    }

    func fetchSceneDetail(_ scene: TravelScene) async throws -> TravelScene {
        let data = try await client.sceneDetail(sceneId: scene.sceneId)
        guard let detail = TravelSceneMapper.detail(from: data, merging: sceneCache[scene.sceneId] ?? scene) else {
            throw CarCloudError.malformed("sceneDetail")
        }
        sceneCache[scene.sceneId] = detail
        return detail
    }

    func executeScene(_ scene: TravelScene) async throws {
        _ = try await client.sceneExecute(sceneId: scene.sceneId, vin: vin)
    }

    func closeScene(_ scene: TravelScene) async throws {
        _ = try await client.sceneClose(sceneId: scene.sceneId, vin: vin)
    }

    func updateScene(_ detail: CarJSON) async throws -> [TravelScene] {
        _ = try await client.sceneUpdate(detail)
        return try await fetchScenes()
    }

    func submitCloudCommand(_ resolved: ResolvedCloudCommand, clientId: String) async throws -> CloudSubmitResult {
        let request = CloudCommandRequest(commandType: resolved.commandType,
                                          application: resolved.application,
                                          clientId: clientId,
                                          needSendMsg: 0,
                                          timestampMs: Int64(Date().timeIntervalSince1970 * 1000))
        guard let body = request.body() else { throw CarCloudError.malformed("command") }
        let data = try await client.submitVehicleCommand(body, commandType: resolved.commandType)
        guard let object = data.objectValue, let eventId = object["eventId"]?.stringValue, !eventId.isEmpty else {
            throw CarCloudError.malformed("eventId")
        }
        // commandId 先与 eventId 同值；服务端若在 data 里另给 commandId 则优先用它。
        let commandId = object["commandId"]?.stringValue.flatMap { $0.isEmpty ? nil : $0 } ?? eventId
        return CloudSubmitResult(commandId: commandId, eventId: eventId, channel: .cloud)
    }

    func pollCloudCommand(commandId: String, eventId: String, clientId: String) async throws -> CommandRunPolicy.Outcome {
        let data = try await client.vehicleCommandResult(clientId: clientId, eventId: eventId)
        if case .null = data { return .pending }
        guard let summary = CommandResultParser.summarize(data: data, clientId: clientId, eventId: eventId) else {
            return .unknown(detail: "回执格式异常")
        }
        return classifier.classify(summary)
    }
}
