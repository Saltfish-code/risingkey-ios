import Foundation

enum MockPreset: String, CaseIterable, Identifiable {
    case locked
    case active
    case warn
    case offline
    case charging

    var id: String { rawValue }
    var label: String {
        switch self {
        case .locked: return "已锁车"
        case .active: return "空调开启"
        case .warn: return "车况提醒"
        case .offline: return "车辆离线"
        case .charging: return "充电中"
        }
    }
}

/// 预览与离线演示用的替身服务，不发任何网络或蓝牙请求。数值与原型 v6 的演示数据一致。
@MainActor
final class MockCarService: CarServicing {
    let isMock = true
    private(set) var snapshot: CarSnapshot
    private(set) var scenes: [TravelScene]
    private(set) var trips: TripsPayload
    private var pollCounts: [String: Int] = [:]

    init(preset: MockPreset = .locked, now: Date = Date()) {
        snapshot = Self.makeSnapshot(preset: preset, now: now)
        scenes = Self.makeScenes()
        trips = Self.makeTrips(now: now)
    }

    func reset(to preset: MockPreset) {
        snapshot = Self.makeSnapshot(preset: preset, now: Date())
        scenes = Self.makeScenes()
        pollCounts.removeAll()
    }

    func fetchSnapshot() async throws -> CarSnapshot { snapshot }

    func wakeUp() async throws {
        snapshot.vehicle.online = true
        snapshot.vehicle.lastSyncAt = Date()
    }

    func fetchTrips(period: TripPeriod) async throws -> TripsPayload {
        var payload = trips
        if period == .today {
            payload.trips = trips.trips.filter { $0.dateLabel == "今天" }
            payload.summary.distanceKm = payload.trips.reduce(0) { $0 + $1.distanceKm }
            payload.summary.tripCount = payload.trips.count
            payload.summary.energyKwh = payload.trips.reduce(0) { $0 + ($1.energyKwh ?? 0) }
        }
        return payload
    }

    func fetchScenes() async throws -> [TravelScene] { scenes }

    func fetchSceneDetail(_ scene: TravelScene) async throws -> TravelScene {
        scenes.first { $0.sceneId == scene.sceneId } ?? scene
    }

    func executeScene(_ scene: TravelScene) async throws {
        guard let index = scenes.firstIndex(where: { $0.sceneId == scene.sceneId }) else { return }
        scenes[index].statusCode = 1
    }

    func closeScene(_ scene: TravelScene) async throws {
        guard let index = scenes.firstIndex(where: { $0.sceneId == scene.sceneId }) else { return }
        scenes[index].statusCode = 0
    }

    func updateScene(_ detail: CarJSON) async throws -> SceneUpdateOutcome {
        guard let updated = TravelSceneMapper.detail(from: detail, merging: nil) else { return .saved(scenes) }
        if let index = scenes.firstIndex(where: { $0.sceneId == updated.sceneId }) {
            var merged = updated
            if updated.periods.isEmpty {
                merged.appointmentSwitch = scenes[index].appointmentSwitch ?? (updated.enabledPeriodCount > 0)
            } else {
                merged.appointmentSwitch = updated.enabledPeriodCount > 0
            }
            merged.statusCode = scenes[index].statusCode
            merged.sceneCode = scenes[index].sceneCode
            scenes[index] = merged
        }
        return .saved(scenes)
    }

    func submitCloudCommand(_ resolved: ResolvedCloudCommand, clientId: String) async throws -> CloudSubmitResult {
        let id = "mock-\(UUID().uuidString.prefix(8))"
        pollCounts[id] = 0
        applyMockEffect(resolved.contractType, application: resolved.application)
        return CloudSubmitResult(commandId: id, eventId: id, channel: .cloud)
    }

    func pollCloudCommand(commandId: String, eventId: String, clientId: String) async throws -> CommandRunPolicy.Outcome {
        let count = pollCounts[commandId] ?? 0
        pollCounts[commandId] = count + 1
        // 第一次返回 pending，让界面跑一遍等待回执；第二次确认。
        return count == 0 ? .pending : .confirmed(detail: "预览确认")
    }

    func submitChargeCommand(_ command: CarChargeCommand) async throws -> CloudSubmitResult {
        let id = "mock-charge-\(UUID().uuidString)"
        return CloudSubmitResult(commandId: id, eventId: id, channel: .cloud)
    }

    func pollChargeCommand(commandId: String, eventId: String) async throws -> CommandRunPolicy.Outcome {
        .confirmed(detail: "预览替身，未发送云端")
    }

    // MARK: - 模拟状态效果

    private func applyMockEffect(_ contractType: String, application: [String: CarJSON]) {
        switch contractType {
        case "lock":
            let raw = application["vehLockSwitchState"]?.intValue ?? 1
            snapshot.security?.locked = raw != 0
        case "acSwitch":
            let raw = application["ACOnOffDspCmd"]?.intValue ?? application["rmtACSwitchState"]?.intValue ?? 0
            snapshot.climate?.power = raw == 2
        case "acTarget":
            if let temp = application["rmtACTargetTemp"]?.doubleValue { snapshot.climate?.targetC = temp }
            snapshot.climate?.power = true
        case "acHtdRrWnd":
            snapshot.climate?.rearDefrost = (application["htdRrWndState"]?.intValue ?? 0) == 1
        case "seatHeating":
            let level = Int(application["level"]?.intValue ?? 4)
            snapshot.climate?.driverHeat = level == 4 ? 0 : level
        case "seatVent":
            let level = Int(application["level"]?.intValue ?? 4)
            snapshot.climate?.driverVent = level == 4 ? 0 : level
        case "window":
            let action = Int(application["windowAction"]?.intValue
                             ?? application["frontLeftWindowAction"]?.intValue
                             ?? application["vehWindowSwitchState"]?.intValue ?? 1)
            let value = action == 1 ? 0 : (action == 2 ? 2 : 1)
            snapshot.security?.windows = CarSnapshot.Windows(fl: value, fr: value, rl: value, rr: value)
        case "silentUnlck":
            snapshot.security?.trunkOpen = true
        default:
            break
        }
    }

    // MARK: - 演示数据

    static func makeSnapshot(preset: MockPreset, now: Date) -> CarSnapshot {
        var s = CarSnapshot()
        s.vehicle = .init(model: "飞凡 R7", vinTail: "9926", online: preset != .offline, lastSyncAt: now, source: "预览")
        s.battery = .init(soc: 78, rangeKm: 412, charging: preset == .charging,
                          chargeLimitPct: 90, remainMin: preset == .charging ? 32 : 0, sohPct: 96,
                          chargeStatusCode: preset == .charging ? 10 : 0,
                          chargePowerKw: preset == .charging ? 58.4 : nil)
        s.security = .init(locked: true, trunkOpen: false,
                           windows: .init(fl: 0, fr: 0, rl: 0, rr: 0))
        s.climate = .init(power: preset == .active, targetC: 22, cabinC: 24, outsideC: 18,
                          frontDefrost: false, rearDefrost: false,
                          driverHeat: 0, passengerHeat: 0, driverVent: 0, passengerVent: 0, wheelHeat: false)
        s.tires = .init(fl: .init(bar: 2.4, tempC: 28), fr: .init(bar: 2.4, tempC: 29),
                        rl: .init(bar: 2.5, tempC: 27), rr: .init(bar: 2.5, tempC: 28))
        s.telemetry = .init(odometerKm: 18420, consumptionKwhPer100Km: 15.8, voltage12v: 13.2)
        s.location = .init(lat: nil, lng: nil, title: "世纪大道", subtitle: "地下车库",
                           parkedLabel: "P2 · B2 层", parkedSince: now.addingTimeInterval(-3 * 3600))
        s.key = .init(status: .active, deviceName: "iPhone 17", bleConnected: true, passiveArmed: true,
                      sensitivity: 3, lastAuthAt: now.addingTimeInterval(-60), validUntil: "长期有效",
                      keyIdMasked: "••••9926")
        switch preset {
        case .warn:
            s.battery?.soc = 14
            s.battery?.rangeKm = 62
            s.tires?.fl = .init(bar: 1.9, tempC: 31)
            s.telemetry?.voltage12v = 11.8
        case .offline:
            s.location?.title = "世纪大道"
        case .active:
            s.climate?.targetC = 22
        case .charging:
            s.battery?.charging = true
        case .locked:
            break
        }
        return s
    }

    static func makeScenes() -> [TravelScene] {
        var winter = TravelScene(sceneId: 101, name: "冬日出行", sceneCode: "winter", appointmentSwitch: true,
                                 periodCount: 3, executeDuration: 10, startTime: nil, statusCode: 0,
                                 functions: [
                                    .init(functionId: 1, functionCode: "ac", name: "空调调温 26°C", enabled: true, params: []),
                                    .init(functionId: 2, functionCode: "driverHeat", name: "主驾座椅加热 中强度", enabled: true, params: []),
                                    .init(functionId: 3, functionCode: "passengerHeat", name: "副驾座椅加热 中强度", enabled: true, params: []),
                                    .init(functionId: 4, functionCode: "rearDefrost", name: "后窗除雾", enabled: false, params: [])
                                 ],
                                 periods: [
                                    .init(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1, 2, 3, 4, 5]),
                                    .init(appointmentSwitch: 1, hour: 17, minutes: 40, days: [1, 3]),
                                    .init(appointmentSwitch: 1, hour: 21, minutes: 0, days: [2, 4, 5])
                                 ],
                                 detailLoaded: true, rawDetail: nil)
        winter.rawDetail = mockSceneDetailJSON(winter)
        var summer = TravelScene(sceneId: 102, name: "夏日出行", sceneCode: "summer", appointmentSwitch: false,
                                 periodCount: 3, executeDuration: 10, startTime: nil, statusCode: 0,
                                 functions: [
                                    .init(functionId: 11, functionCode: "ac", name: "空调调温 22°C", enabled: true, params: []),
                                    .init(functionId: 12, functionCode: "driverVent", name: "主驾座椅通风 中强度", enabled: true, params: []),
                                    .init(functionId: 13, functionCode: "passengerVent", name: "副驾座椅通风 中强度", enabled: true, params: [])
                                 ],
                                 periods: [
                                    .init(appointmentSwitch: 0, hour: 7, minutes: 30, days: [1, 2, 3, 4, 5]),
                                    .init(appointmentSwitch: 0, hour: 17, minutes: 40, days: [1, 3]),
                                    .init(appointmentSwitch: 0, hour: 21, minutes: 0, days: [2, 4, 5])
                                 ],
                                 detailLoaded: true, rawDetail: nil)
        summer.rawDetail = mockSceneDetailJSON(summer)
        return [winter, summer]
    }

    private static func mockSceneDetailJSON(_ scene: TravelScene) -> CarJSON {
        let functions = scene.functions.map { fn -> CarJSON in
            .object([
                "functionId": .int(fn.functionId ?? 0),
                "functionCode": .string(fn.functionCode ?? ""),
                "functionName": .string(fn.name),
                "openStatus": .int(fn.enabled ? 1 : 0),
                "paramArray": .array([])
            ])
        }
        let periods = scene.periods.map(TravelSceneEditor.periodJSON)
        return .object([
            "sceneId": .int(scene.sceneId),
            "sceneName": .string(scene.name),
            "executeDuration": .int(Int64(scene.executeDuration ?? 10)),
            "functionArray": .array(functions),
            "periodList": .array(periods)
        ])
    }

    static func makeTrips(now: Date) -> TripsPayload {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: now)
        var payload = TripsPayload()
        func at(_ hour: Int, _ minute: Int) -> Date {
            calendar.date(byAdding: .minute, value: hour * 60 + minute, to: day) ?? day
        }
        payload.trips = [
            .init(id: "t1", dateLabel: "今天", startedAt: at(8, 42), endedAt: at(9, 14), fromLabel: "家", toLabel: "公司",
                  distanceKm: 18.4, durationMin: 32, energyKwh: 2.7, consumptionKwhPer100Km: 14.7,
                  startSocPct: 84, endSocPct: 78, rangeDeltaKm: 32, regenKwh: 0.6, avgSpeedKmh: 34.5, maxSpeedKmh: 78,
                  speedSamplesKmh: [18, 36, 52, 68, 72, 40, 22, 48, 60, 31, 14]),
            .init(id: "t2", dateLabel: "今天", startedAt: at(12, 18), endedAt: at(12, 41), fromLabel: "公司", toLabel: "客户现场",
                  distanceKm: 11.2, durationMin: 23, energyKwh: 1.8, consumptionKwhPer100Km: 16.1,
                  startSocPct: 78, endSocPct: 75, rangeDeltaKm: 17, regenKwh: 0.4, avgSpeedKmh: 29.2, maxSpeedKmh: 62,
                  speedSamplesKmh: [12, 28, 44, 58, 32, 20, 38, 46, 26, 15]),
            .init(id: "t3", dateLabel: "昨天", startedAt: at(-4 * 60 + 19, 5), endedAt: at(-4 * 60 + 19, 52), fromLabel: "公司", toLabel: "家",
                  distanceKm: 26.8, durationMin: 47, energyKwh: 4.1, consumptionKwhPer100Km: 15.3,
                  startSocPct: 92, endSocPct: 84, rangeDeltaKm: 44, regenKwh: 0.9, avgSpeedKmh: 34.2, maxSpeedKmh: 91,
                  speedSamplesKmh: [24, 58, 86, 91, 74, 48, 30, 52, 66, 38, 16]),
            .init(id: "t4", dateLabel: "前天", startedAt: at(-2 * 1440 + 10 * 60 + 15, 0), endedAt: at(-2 * 1440 + 10 * 60 + 58, 0), fromLabel: "家", toLabel: "机场",
                  distanceKm: 25.3, durationMin: 43, energyKwh: 4.2, consumptionKwhPer100Km: 16.6,
                  startSocPct: 90, endSocPct: 82, rangeDeltaKm: 42, regenKwh: 0.8, avgSpeedKmh: 35.3, maxSpeedKmh: 96,
                  speedSamplesKmh: [20, 46, 78, 96, 82, 56, 34, 48, 62, 40, 18])
        ]
        payload.summary = .init(distanceKm: 29.6, tripCount: 2, energyKwh: 4.5, consumptionKwhPer100Km: 15.2)
        let labels = ["二", "三", "四", "五", "六", "日", "今"]
        let values: [Double] = [18.2, 32.4, 12.8, 41.6, 21.3, 30.5, 29.6]
        payload.weekBuckets = zip(labels, values).enumerated().map { index, pair in
            .init(label: pair.0, date: "D\(index)", distanceKm: pair.1)
        }
        return payload
    }
}
