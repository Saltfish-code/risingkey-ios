import Foundation

/// `BaseResponse<T>` 的统一解包：`code == 200` 成功，`100003` / `350414` 为令牌失效（见 `reverse/extra/models/BaseResponse.java`）。
struct CarAPIEnvelope: Equatable {
    let code: Int?
    let message: String?
    let data: CarJSON?
    let raw: String

    init?(body: String) {
        guard let json = CarJSON.parse(body), let object = json.objectValue else { return nil }
        self.code = object["code"]?.intValue.map { Int($0) }
        let messageText: String? = object["message"]?.stringValue ?? object["errMessage"]?.stringValue ?? object["msg"]?.stringValue
        self.message = messageText
        let dataValue: CarJSON = object["data"] ?? .null
        self.data = dataValue
        self.raw = body
    }

    var isSuccess: Bool { code == 200 }
    var isTokenExpired: Bool { code == 100003 || code == 350414 }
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

    // MARK: - 充电 / 唤醒联调（调试探测用）

    func submitChargeCommand(path: String, application: [String: CarJSON], vin: String, timestampMs: Int64) async throws -> CarJSON {
        let request = ChargeCommandRequest(path: path, application: application, clientId: vin, timestampMs: timestampMs)
        guard let text = request.body()?.encodedString() else { throw CarCloudError.malformed("charge") }
        return try await self.request(method: "POST", path: path, json: text)
    }

    func chargeCommandResult(vin: String, eventId: String) async throws -> CarJSON {
        let body = CarJSON.object(["clientId": .string(vin), "eventId": .string(eventId)])
        guard let text = body.encodedString() else { throw CarCloudError.malformed("charge") }
        return try await request(method: "POST", path: "car/charge/vcResult", json: text)
    }

    func chargeBindingAndOtaCheck(vin: String) async throws -> CarJSON {
        let body = CarJSON.object(["clientId": .string(vin)])
        guard let text = body.encodedString() else { throw CarCloudError.malformed("charge") }
        return try await request(method: "POST", path: "car/charge/bindingAndOtaCheck", json: text)
    }

    /// 权限查询：官方 4.3.2 调用点未在本仓库找到请求体证据，先按 {"vin": VIN} 试探。
    func fullPrivilege(vin: String) async throws -> CarJSON {
        let body = CarJSON.object(["vin": .string(vin)])
        guard let text = body.encodedString() else { throw CarCloudError.malformed("privilege") }
        return try await request(method: "POST", path: "cca/api/getFullPrivilege", json: text)
    }

    /// 权限查询：官方 4.3.2 调用点未在本仓库找到请求体证据，先按 {"vin": VIN} 试探。
    func privilege(vin: String) async throws -> CarJSON {
        let body = CarJSON.object(["vin": .string(vin)])
        guard let text = body.encodedString() else { throw CarCloudError.malformed("privilege") }
        return try await request(method: "POST", path: "cca/api/getPrivilege", json: text)
    }
}

private extension Dictionary where Key == String, Value == String {
    var carJSONString: String? {
        CarJSON.object(mapValues { .string($0) }).encodedString()
    }
}
