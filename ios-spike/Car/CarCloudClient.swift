import Foundation

/// `BaseResponse<T>` 的统一解包：`code == 200` 成功，`100003` / `350414` 为令牌失效（见 `reverse/extra/models/BaseResponse.java`）。
struct CarAPIEnvelope: Equatable {
    let code: Int?
    let message: String?
    let data: CarJSON?
    let raw: String

    init?(body: String) {
        guard let json = CarJSON.parse(body), let object = json.objectValue else { return nil }
        code = object["code"]?.intValue
        message = object["message"]?.stringValue ?? object["errMessage"]?.stringValue ?? object["msg"]?.stringValue
        data = object["data"] ?? .null
        raw = body
    }

    var isSuccess: Bool { code == 200 }
    var isTokenExpired: Bool { code == 100003 || code == 350414 }
}

enum CarCloudError: Error, Equatable {
    case invalidURL
    case transport(String)
    case http(Int)
    case tokenExpired
    case business(code: Int, message: String)
    case malformed(String)

    /// 界面直接显示的安全短句，不含服务端原始长文本或标识。
    var userMessage: String {
        switch self {
        case .invalidURL: return "接口地址无效"
        case .transport: return "网络连接失败"
        case .http(let code): return "服务暂时不可用（HTTP \(code)）"
        case .tokenExpired: return "登录已过期，请重新登录"
        case .business(_, let message): return message.isEmpty ? "服务返回失败" : message
        case .malformed: return "服务返回格式异常"
        }
    }

    var isTokenExpired: Bool { self == .tokenExpired }
}

/// 云端车辆接口（只读、车控、场景）。走现有 `RisingKeyAPI.tsp`（TSP 网关与签名头）。
/// 所有方法返回解包后的 `data`；不打印请求体、令牌或响应全文。
final class CarCloudClient {
    private let api: RisingKeyAPI

    init(api: RisingKeyAPI) {
        self.api = api
    }

    // MARK: - 通用请求

    private func request(method: String, path: String, query: [String: String] = [:],
                         json: String? = nil) async throws -> CarJSON {
        let response: RisingKeyAPI.Response
        do {
            response = try await api.tsp(method: method, path: path, query: query, json: json)
        } catch let error as RisingKeyAPI.APIError {
            switch error {
            case .invalidURL: throw CarCloudError.invalidURL
            case .http(let code): throw CarCloudError.http(code)
            case .sms: throw CarCloudError.malformed("login")
            }
        } catch {
            throw CarCloudError.transport(Self.safeTransportDescription(error))
        }
        guard (200...299).contains(response.status) else { throw CarCloudError.http(response.status) }
        guard let envelope = CarAPIEnvelope(body: response.body) else {
            throw CarCloudError.malformed("envelope")
        }
        if envelope.isTokenExpired { throw CarCloudError.tokenExpired }
        guard envelope.isSuccess else {
            throw CarCloudError.business(code: envelope.code ?? -1,
                                         message: Self.scrubbed(message: envelope.message))
        }
        return envelope.data ?? .null
    }

    private static func safeTransportDescription(_ error: Error) -> String {
        if let urlError = error as? URLError {
            return "URLError \(urlError.errorCode)"
        }
        return "transport"
    }

    /// 去掉服务端消息里的长串字母数字，避免把标识写进界面或诊断。
    static func scrubbed(message: String?) -> String {
        CarTextScrub.scrubbed(message)
    }

    // MARK: - 车辆信息（只读）

    func entireCarInfo(vin: String) async throws -> CarJSON {
        try await request(method: "GET", path: "car/vehicle/getEntireCarInfo", query: ["vin": vin])
    }

    func carStatus(vin: String) async throws -> CarJSON {
        try await request(method: "GET", path: "biz/cvl/shadow/getCarStatus", query: ["vin": vin])
    }

    func currentVehicles() async throws -> CarJSON {
        try await request(method: "POST", path: "car/api/app/currentVehicle")
    }

    func simpleVehicleInfo(vin: String) async throws -> CarJSON {
        try await request(method: "POST", path: "car/api/app/getSimpleVehicleInfo",
                          json: ["vin": vin].carJSONString)
    }

    func vehicleDetail(vin: String) async throws -> CarJSON {
        try await request(method: "POST", path: "car/api/app/getVehicleDetail",
                          json: ["vin": vin].carJSONString)
    }

    func configCurrentVehicle(vin: String) async throws -> CarJSON {
        try await request(method: "POST", path: "car/account/configCurrentVehicle",
                          json: ["vin": vin].carJSONString)
    }

    func wakeup(vin: String) async throws -> CarJSON {
        try await request(method: "POST", path: "car/mno/wakeup", json: ["vin": vin].carJSONString)
    }

    // MARK: - 云端车控

    func submitVehicleCommand(_ body: CarJSON, commandType: String) async throws -> CarJSON {
        guard let text = body.encodedString() else { throw CarCloudError.malformed("command") }
        return try await request(method: "POST", path: "cvcc/controlDetail/\(commandType)", json: text)
    }

    func vehicleCommandResult(clientId: String, eventId: String) async throws -> CarJSON {
        try await request(method: "GET", path: "cvcc/controlDetail/vcResult",
                          query: ["clientId": clientId, "eventId": eventId])
    }

    // MARK: - 智慧出行 / 场景

    func sceneList(vin: String) async throws -> CarJSON {
        try await request(method: "GET", path: "cti/api/travel/scene/list/v2", query: ["vin": vin])
    }

    func sceneDetail(sceneId: Int64) async throws -> CarJSON {
        try await request(method: "GET", path: "cti/api/travel/scene/detail/v2",
                          query: ["sceneId": String(sceneId)])
    }

    func sceneExecute(sceneId: Int64, vin: String) async throws -> CarJSON {
        let body = CarJSON.object(["sceneId": .int(sceneId), "vin": .string(vin)])
        guard let text = body.encodedString() else { throw CarCloudError.malformed("scene") }
        return try await request(method: "POST", path: "cti/api/travel/scene/execute", json: text)
    }

    func sceneClose(sceneId: Int64, vin: String) async throws -> CarJSON {
        let body = CarJSON.object(["sceneId": .int(sceneId), "vin": .string(vin)])
        guard let text = body.encodedString() else { throw CarCloudError.malformed("scene") }
        return try await request(method: "POST", path: "cti/api/travel/scene/close", json: text)
    }

    func sceneUpdate(_ scene: CarJSON) async throws -> CarJSON {
        guard let text = scene.encodedString() else { throw CarCloudError.malformed("scene") }
        return try await request(method: "POST", path: "cti/api/travel/scene/update/v2", json: text)
    }
}

private extension Dictionary where Key == String, Value == String {
    var carJSONString: String? {
        CarJSON.object(mapValues { .string($0) }).encodedString()
    }
}

// MARK: - 云端指令请求体

/// `CommandRequest{application, clientId, needSendMsg, timestamp}`，字段来自 `reverse/extra/models/CommandRequest.java`。
struct CloudCommandRequest: Equatable {
    let commandType: String
    let application: [String: CarJSON]
    let clientId: String
    let needSendMsg: Int
    let timestampMs: Int64

    func body() -> CarJSON? {
        guard !commandType.isEmpty,
              !application.isEmpty,
              !clientId.isEmpty,
              clientId.rangeOfCharacter(from: .whitespacesAndNewlines.union(.controlCharacters)) == nil,
              timestampMs > 0 else { return nil }
        return .object([
            "application": .object(application),
            "clientId": .string(clientId),
            "needSendMsg": .int(Int64(needSendMsg)),
            "timestamp": .int(timestampMs)
        ])
    }

    /// 只用于日志和探测记录的摘要，不含 clientId。
    var summary: String {
        "\(commandType) \(CarJSON.object(application).scalarSummary)"
    }
}
