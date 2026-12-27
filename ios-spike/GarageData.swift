import Foundation

/// Local, single-vehicle input. Never stores an account, VIN, exact location, or route.
struct GarageData: Decodable {
    struct Reading: Decodable {
        let vehOdo, vehSpeed, elecConsumePer100Km, elecConsumeRunning, elecConsumeRunningAlt: Double?
        let frontLeftTirePressure, frontRightTirePressure, rearLeftTirePressure, rearRightTirePressure: Double?
        let frontLeftWindowPosition, frontRightWindowPosition, rearLeftWindowPosition, rearRightWindowPosition: Double?
        let battVoltage, bmsPackCrnt, bmsPackVol: Double?
        var pressures: [String] {
            [frontLeftTirePressure,frontRightTirePressure,rearLeftTirePressure,rearRightTirePressure].map {
                guard let raw = $0, raw > 0 && raw < 1000 else { return "未知" }
                return String(format: "%.2f bar", raw / 100)
            }
        }
        var windows: [String] {
            [frontLeftWindowPosition,frontRightWindowPosition,rearLeftWindowPosition,rearRightWindowPosition].map {
                guard let raw = $0, raw >= 0, raw <= 100 else { return "未知" }
                return raw <= 3 ? "已关" : (raw <= 23 ? "通风" : "已开")
            }
        }
        var energy: Double? {
            [elecConsumePer100Km,elecConsumeRunning,elecConsumeRunningAlt].compactMap { $0 }.first { $0 > 0.1 && $0 < 99 }
        }
        var power: Double? {
            guard let v = bmsPackVol, let a = bmsPackCrnt, (1...1200).contains(v), abs(a) < 2000 else { return nil }
            return abs(v * a / 1000)
        }
    }
    struct Doors: Decodable {
        let frontLeftDoorStatus, frontRightDoorStatus, rearLeftDoorOpenStatus, rearRightDoorOpenStatus: Int?
        let trunkOpenStatus, bonnetOpenStatus: Int?
        var values: [String] {
            [frontLeftDoorStatus,frontRightDoorStatus,rearLeftDoorOpenStatus,rearRightDoorOpenStatus,trunkOpenStatus,bonnetOpenStatus].map {
                $0 == 0 ? "已关" : ($0 == 1 ? "已开" : "未知")
            }
        }
    }
    struct Seats: Decodable {
        let flSeatHeatLvl, flSeatVentLvl, frSeatHeatLvl, frSeatVentLvl: Int?
        var values: [String] {
            [flSeatHeatLvl, flSeatVentLvl, frSeatHeatLvl, frSeatVentLvl].map {
                guard let level = $0, (0...3).contains(level) else { return "未知" }
                return level == 0 ? "关闭" : "\(level) 档"
            }
        }
    }
    struct Trip: Decodable {
        let startTimeMs, endTimeMs: Int64
        let distanceKm: Double
        let startSoc, endSoc, energyKwh: Double?

        var averageSpeedKmh: Double? {
            guard valid else { return nil }
            return distanceKm * 3_600_000 / Double(endTimeMs - startTimeMs)
        }

        var valid: Bool {
            startTimeMs > 0 && endTimeMs > startTimeMs && endTimeMs < 4102444800000 && (0...5000).contains(distanceKm)
        }
    }
    struct Charge: Decodable {
        let startTimeMs, endTimeMs: Int64
        let addedKwh: Double
        var valid: Bool {
            startTimeMs > 0 && endTimeMs > startTimeMs && endTimeMs < 4102444800000 && (0...300).contains(addedKwh)
        }
    }
    let period: Reading?
    let door: Doors?
    let seat: Seats?
    let updateTime: Int64?
    let trips: [Trip]?
    private let tripCount: Int?

    var tripEmptyReason: String? {
        guard journeys.isEmpty else { return nil }
        guard let tripCount else { return "文件未提供可读取的行程列表。请导入含行程的脱敏文件。" }
        return tripCount == 0 ? "文件中的行程列表为空。" : "没有有效行程。请检查出发和到达时间（毫秒）及里程（公里）。"
    }
    let charges: [Charge]?
    var journeys: [Trip] { (trips ?? []).filter(\.valid).sorted { $0.startTimeMs > $1.startTimeMs } }
    var sessions: [Charge] { (charges ?? []).filter(\.valid).sorted { $0.endTimeMs > $1.endTimeMs } }

    func distance(since: Date, through: Date) -> Double {
        recordedDistance(since: since, through: through) ?? 0
    }

    func recordedDistance(since: Date, through: Date) -> Double? {
        let matches = journeys.filter {
            let date = Date(timeIntervalSince1970: Double($0.startTimeMs)/1000)
            return date >= since && date <= through
        }
        return matches.isEmpty ? nil : matches.reduce(0) { $0 + $1.distanceKm }
    }
    static func load(_ input: Data) throws -> (VehicleSnapshot, GarageData) {
        guard input.count <= 65536 else { throw VehicleSnapshot.ImportError.unsupported }
        let decoder = JSONDecoder()
        let extra = try decoder.decode(Self.self, from: input)
        let status = try decoder.decode(VehicleSnapshot.self, from: input)
        guard status.hasStatus || extra.period?.hasReading == true ||
                extra.seat?.hasReading == true || extra.door?.hasReading == true ||
                !extra.journeys.isEmpty || !extra.sessions.isEmpty else { throw VehicleSnapshot.ImportError.unsupported }
        return (status,extra)
    }

    static func example(now: Date) -> Data {
        let t = Int64(now.timeIntervalSince1970 * 1000)
        return Data("""
        {"isOnLine":0,"updateTime":\(t-960000),"lock":{"vehLockingState":2,"eventTime":\(t-960000)},
        "door":{"frontLeftDoorStatus":0,"frontRightDoorStatus":0,"rearLeftDoorOpenStatus":0,"rearRightDoorOpenStatus":0,"trunkOpenStatus":0,"bonnetOpenStatus":0},
        "seat":{"flSeatHeatLvl":0,"flSeatVentLvl":1,"frSeatHeatLvl":0,"frSeatVentLvl":0},
        "period":{"bmsPackSocDsp":65,"imcuVehElecRng":300,"vehOdo":16820,"vehSpeed":0,"elecConsumePer100Km":16.8,"acInCarTemperature":25,"outsideCarTemperature":19,
        "frontLeftTirePressure":252,"frontRightTirePressure":250,"rearLeftTirePressure":248,"rearRightTirePressure":251,
        "frontLeftWindowPosition":0,"frontRightWindowPosition":0,"rearLeftWindowPosition":0,"rearRightWindowPosition":0,"battVoltage":12.7},
        "ac":{"acStatus":0},
        "charges":[{"startTimeMs":\(t-180000000),"endTimeMs":\(t-170000000),"addedKwh":28.7}]}
        """.utf8)
    }
}

extension GarageData.Reading {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        vehOdo = fields.number("vehOdo")
        vehSpeed = fields.number("vehSpeed")
        elecConsumePer100Km = fields.number("elecConsumePer100Km")
        elecConsumeRunning = fields.number("elecConsumeRunning")
        elecConsumeRunningAlt = fields.number("elecConsumeRunningAlt")
        frontLeftTirePressure = fields.number("frontLeftTirePressure")
        frontRightTirePressure = fields.number("frontRightTirePressure")
        rearLeftTirePressure = fields.number("rearLeftTirePressure")
        rearRightTirePressure = fields.number("rearRightTirePressure")
        frontLeftWindowPosition = fields.number("frontLeftWindowPosition")
        frontRightWindowPosition = fields.number("frontRightWindowPosition")
        rearLeftWindowPosition = fields.number("rearLeftWindowPosition")
        rearRightWindowPosition = fields.number("rearRightWindowPosition")
        battVoltage = fields.number("battVoltage")
        bmsPackCrnt = fields.number("bmsPackCrnt")
        bmsPackVol = fields.number("bmsPackVol")
    }

    var hasReading: Bool {
        vehOdo != nil || vehSpeed != nil || elecConsumePer100Km != nil ||
            elecConsumeRunning != nil || elecConsumeRunningAlt != nil || frontLeftTirePressure != nil ||
            frontRightTirePressure != nil || rearLeftTirePressure != nil || rearRightTirePressure != nil ||
            frontLeftWindowPosition != nil || frontRightWindowPosition != nil || rearLeftWindowPosition != nil ||
            rearRightWindowPosition != nil || battVoltage != nil || bmsPackCrnt != nil ||
            bmsPackVol != nil
    }
}

extension GarageData.Doors {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        frontLeftDoorStatus = fields.integer("frontLeftDoorStatus")
        frontRightDoorStatus = fields.integer("frontRightDoorStatus")
        rearLeftDoorOpenStatus = fields.integer("rearLeftDoorOpenStatus")
        rearRightDoorOpenStatus = fields.integer("rearRightDoorOpenStatus")
        trunkOpenStatus = fields.integer("trunkOpenStatus")
        bonnetOpenStatus = fields.integer("bonnetOpenStatus")
    }

    var hasReading: Bool {
        frontLeftDoorStatus != nil || frontRightDoorStatus != nil || rearLeftDoorOpenStatus != nil ||
            rearRightDoorOpenStatus != nil || trunkOpenStatus != nil || bonnetOpenStatus != nil
    }
}

extension GarageData.Seats {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        flSeatHeatLvl = fields.integer("flSeatHeatLvl")
        flSeatVentLvl = fields.integer("flSeatVentLvl")
        frSeatHeatLvl = fields.integer("frSeatHeatLvl")
        frSeatVentLvl = fields.integer("frSeatVentLvl")
    }

    var hasReading: Bool {
        flSeatHeatLvl != nil || flSeatVentLvl != nil || frSeatHeatLvl != nil ||
            frSeatVentLvl != nil
    }
}

extension GarageData.Trip {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        guard let startTimeMs: Int64 = fields.integer("startTimeMs") else { throw VehicleSnapshot.ImportError.unsupported }
        self.startTimeMs = startTimeMs
        guard let endTimeMs: Int64 = fields.integer("endTimeMs") else { throw VehicleSnapshot.ImportError.unsupported }
        self.endTimeMs = endTimeMs
        guard let distanceKm: Double = fields.number("distanceKm") else { throw VehicleSnapshot.ImportError.unsupported }
        self.distanceKm = distanceKm
        energyKwh = fields.number("energyKwh").flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
        startSoc = fields.number("startSoc").flatMap { (0...100).contains($0) ? $0 : nil }
        endSoc = fields.number("endSoc").flatMap { (0...100).contains($0) ? $0 : nil }
    }
}

extension GarageData.Charge {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        guard let startTimeMs: Int64 = fields.integer("startTimeMs") else { throw VehicleSnapshot.ImportError.unsupported }
        self.startTimeMs = startTimeMs
        guard let endTimeMs: Int64 = fields.integer("endTimeMs") else { throw VehicleSnapshot.ImportError.unsupported }
        self.endTimeMs = endTimeMs
        guard let addedKwh: Double = fields.number("addedKwh") else { throw VehicleSnapshot.ImportError.unsupported }
        self.addedKwh = addedKwh
    }
}

extension GarageData {
    init(from decoder: Decoder) throws {
        let fields = try VehicleFields(decoder)
        period = fields.value("period")
        door = fields.value("door")
        seat = fields.value("seat")
        updateTime = fields.integer("updateTime")
        tripCount = fields.arrayCount("trips")
        trips = fields.rows("trips")
        charges = fields.rows("charges")
    }
}

extension GarageData.Trip {
    var arrival: String { Date(timeIntervalSince1970: Double(endTimeMs) / 1000).formatted() }
    var departure: String { Date(timeIntervalSince1970: Double(startTimeMs) / 1000).formatted() }
    var summary: String {
        let minutes = (endTimeMs - startTimeMs) / 60000
        let duration = minutes == 0 ? "不足 1 分钟" : "\(minutes) 分钟"
        return String(format: "%.1f km", distanceKm) + " · " + duration
    }
    var energyText: String { energyKwh.map { String(format: "%.1f kWh", $0) } ?? "暂无数据" }
}
