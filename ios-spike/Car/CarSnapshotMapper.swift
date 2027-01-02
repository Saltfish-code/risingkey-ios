import Foundation

/// `getEntireCarInfo` 的字段名来自 `reverse/extra/models/VehicleInfo*.java` 与 `docs/06`。
/// 数值语义（锁态、门窗、充电码、胎压单位、车窗开度）尚未真机核对，集中放在这里，
/// 核对后只改本文件；无法确定的字段返回 nil，界面显示「未知」。
private extension Dictionary where Key == String, Value == CarJSON {
    /// 大小写不敏感取值：云端字段名可能是 PascalCase（如 IsOnLine/Period/FLTireTem），也可能是 lowerCamelCase。
    func ci(_ key: String) -> CarJSON? {
        if let value = self[key] { return value }
        let lower = key.lowercased()
        for (k, v) in self where k.lowercased() == lower {
            return v
        }
        return nil
    }
}

enum CarSnapshotMapper {
    static func snapshot(fromEntireCarInfo data: CarJSON, now: Date = Date()) -> CarSnapshot {
        let root = data.objectValue ?? [:]
        var snapshot = CarSnapshot()

        // 车辆在线与报告时间（语义见 VehicleStatus.isVehicleOnline / getLatestVehicleReportTimeMs）
        let online = root.ci("isOnLine")?.intValue
        if let online {
            snapshot.vehicle.online = online == 1 ? true : (online == 0 ? false : root.ci("isConnected")?.intValue == 1)
        } else if let connected = root.ci("isConnected")?.intValue {
            snapshot.vehicle.online = connected == 1
        }
        snapshot.vehicle.requestedAt = now
        snapshot.vehicle.lastSyncAt = latestReportDate(root: root)

        let period = root.ci("period")?.objectValue ?? [:]
        let ac = root.ci("ac")?.objectValue ?? [:]
        let lock = root.ci("lock")?.objectValue ?? [:]
        let door = root.ci("door")?.objectValue ?? [:]
        let seat = root.ci("seat")?.objectValue ?? [:]
        let steering = root.ci("steeringWheel")?.objectValue ?? [:]
        let hv = root.ci("hvBattery")?.objectValue ?? [:]
        let charge = root.ci("imcuCharge")?.objectValue ?? [:]

        // 电量与充电（VehicleStatus.getSocPercent / chargeStatusLabel）
        var battery = CarSnapshot.Battery()
        if let soc = number(period.ci("bmsPackSocDsp")) ?? number(period.ci("bmsPackSoc")) ?? number(period.ci("battSoc")) {
            battery.soc = soc.rounded()
        }
        if let range = number(period.ci("imcuVehElecRng")) { battery.rangeKm = range.rounded() }
        battery.sohPct = number(period.ci("bmsPackSoh"))
        if let remain = number(period.ci("chargingRemainTime")) { battery.remainMin = Int(remain.rounded()) }
        battery.chargeLimitPct = decodeChargeLimitPct(
            primary: charge.ci("imcuChrgTrgtSocDspCmd"),
            fallback: hv.ci("bmsOnboardChargeTargetSoc")
        )
        if let status = hv.ci("bmsChargeStatus")?.intValue {
            // 1 慢充中、10 快充中、12 混合充电中；其余（含 2 充电完成）不算正在充电。
            battery.charging = [1, 10, 12].contains(Int(status))
            battery.chargeStatusCode = Int(status)
        }
        // 充电功率：充放电方向、单位与状态尚未真车确认前不映射，避免把放电/未插枪显示成充电功率。
        battery.chargePowerKw = nil
        mapChargeReserve(charge: charge, into: &battery)
        snapshot.battery = battery

        // 门锁、尾门、车窗（VehicleStatus.isLocked：0/1 未锁，2/3/4 已锁）
        var security = CarSnapshot.Security()
        if let rawLock = lock.ci("vehLockingState")?.intValue {
            switch rawLock {
            case 0, 1: security.locked = false
            case 2, 3, 4: security.locked = true
            default: security.locked = nil
            }
        }
        if let trunk = door.ci("trunkOpenStatus")?.intValue {
            // getAnyDoorOpen 把非 0 一律当作开启。
            security.trunkOpen = trunk != 0
        }
        var windows = CarSnapshot.Windows()
        windows.fl = normalizeWindow(period.ci("frontLeftWindowPosition"))
        windows.fr = normalizeWindow(period.ci("frontRightWindowPosition"))
        windows.rl = normalizeWindow(period.ci("rearLeftWindowPosition"))
        windows.rr = normalizeWindow(period.ci("rearRightWindowPosition"))
        security.windows = windows
        snapshot.security = security

        // 空调与座椅（acStatus != 0 表示运行；温度占位值 -1/254/255 视为未知）
        var climate = CarSnapshot.Climate()
        if let acStatus = ac.ci("acStatus")?.intValue {
            climate.power = acStatus != 0
        }
        climate.targetC = temperature(ac.ci("acLTemDspCmd")) ?? temperature(ac.ci("acRTemDspCmd"))
        climate.cabinC = temperature(period.ci("acInCarTemperature"))
        climate.outsideC = temperature(period.ci("outsideCarTemperature"))
        if let rear = ac.ci("htdRrWndState")?.intValue { climate.rearDefrost = rear == 1 ? true : (rear == 0 ? false : nil) }
        if let front = ac.ci("dfstState")?.intValue { climate.frontDefrost = front == 1 ? true : (front == 0 ? false : nil) }
        climate.driverHeat = level(seat.ci("flSeatHeatLvl"))
        climate.passengerHeat = level(seat.ci("frSeatHeatLvl"))
        climate.driverVent = level(seat.ci("flSeatVentLvl"))
        climate.passengerVent = level(seat.ci("frSeatVentLvl"))
        if let heat = steering.ci("steeringWheelHeatingStatus")?.intValue {
            climate.wheelHeat = heat == 1 ? true : (heat == 0 ? false : nil)
        }
        snapshot.climate = climate

        // 胎压与温度（display 按 value/100 换算成 bar，见 VehicleStatus.formatTirePressureBar）
        var tires = CarSnapshot.Tires()
        tires.fl = tire(bar: period.ci("frontLeftTirePressure"), temp: period.ci("flTireTem"))
        tires.fr = tire(bar: period.ci("frontRightTirePressure"), temp: period.ci("frTireTem"))
        tires.rl = tire(bar: period.ci("rearLeftTirePressure"), temp: period.ci("rlTireTem"))
        tires.rr = tire(bar: period.ci("rearRightTirePressure"), temp: period.ci("rrTireTem"))
        snapshot.tires = tires

        // 里程、能耗、12V（odometer 负值视为未知）
        var telemetry = CarSnapshot.Telemetry()
        if let odo = number(period.ci("vehOdo")), odo >= 0 { telemetry.odometerKm = odo.rounded() }
        telemetry.consumptionKwhPer100Km = number(period.ci("elecConsumePer100Km")) ?? number(period.ci("elecConsumeRunning"))
        telemetry.voltage12v = number(period.ci("battVoltage"))
        snapshot.telemetry = telemetry

        // 位置：只接受有效坐标；时间只绑定 period 同源采集时间，缺失保持 nil。
        let lat = number(period.ci("latitude"))
        let lng = number(period.ci("longitude"))
        if CarCoordinate.isValid(latitude: lat, longitude: lng) {
            var location = CarSnapshot.Location()
            location.lat = lat
            location.lng = lng
            location.updatedAt = normalizedDate(period.ci("eventTime"))
            if let raw = number(period.ci("CoOdntSysFmt")), raw.isFinite {
                location.coordSysFmt = Int(raw.rounded())
            }
            snapshot.location = location
        } else {
            snapshot.location = nil
        }
        return snapshot
    }

    /// 给探测记录、操作记录用的单行车况摘要（不含坐标、VIN 或标识）。
    static func summaryLine(_ s: CarSnapshot) -> String {
        let lockText = s.security?.locked == true ? "locked" : (s.security?.locked == false ? "unlocked" : "unknown")
        let soc = s.battery?.soc.map { String(format: "%.0f%%", $0) } ?? "--"
        let ac = s.climate?.power == true ? "on" : (s.climate?.power == false ? "off" : "unknown")
        let trunk = s.security?.trunkOpen == true ? "open" : (s.security?.trunkOpen == false ? "closed" : "unknown")
        let online = s.vehicle.online == true ? "online" : (s.vehicle.online == false ? "offline" : "unknown")
        return "online=\(online) lock=\(lockText) soc=\(soc) ac=\(ac) trunk=\(trunk)"
    }

    // MARK: - 字段辅助

    private static func number(_ value: CarJSON?) -> Double? {
        value?.doubleValue
    }

    /// 0.102 预约充电：`imcuReserCtrlDspCmd` 0→关 1→开，其它视为未知；
    /// 开始时间取 `imcuReserStHourDspCmd` + 分钟字段，结束时间取 `imcuReserSpHourDspCmd` + 分钟字段。
    /// 时间字段名存在大小写/缩写变体，按候选键名依次读取。全 0 视为未设置；仅在明确开启时使用官方默认 22:00 / 06:00。
    private static func mapChargeReserve(charge: [String: CarJSON], into battery: inout CarSnapshot.Battery) {
        if let raw = charge.ci("imcuReserCtrlDspCmd")?.intValue {
            switch Int(raw) {
            case 0: battery.reserveEnabled = false
            case 1: battery.reserveEnabled = true
            default: battery.reserveEnabled = nil
            }
        }
        let startHour = charge.ci("imcuReserStHourDspCmd")?.intValue
        let startMinute = firstInt(in: charge, keys: ["imcuReserStMinuteDspCmd", "imcuReserStMinDspCmd", "imcuReserStMinute"])
        let endHour = charge.ci("imcuReserSpHourDspCmd")?.intValue
        let endMinute = firstInt(in: charge, keys: ["imcuReserSpMinuteDspCmd", "imcuReserSpMinDspCmd", "imcuReserSpMinute"])
        let startIsZero = (startHour ?? 0) == 0 && (startMinute ?? 0) == 0
        let endIsZero = (endHour ?? 0) == 0 && (endMinute ?? 0) == 0
        if !startIsZero, let start = clockTime(hour: startHour, minute: startMinute) {
            battery.reserveStart = start
        }
        if !endIsZero, let end = clockTime(hour: endHour, minute: endMinute) {
            battery.reserveEnd = end
        }
        if battery.reserveEnabled == true {
            if battery.reserveStart == nil { battery.reserveStart = "22:00" }
            if battery.reserveEnd == nil { battery.reserveEnd = "06:00" }
        }
    }

    private static func firstInt(in dict: [String: CarJSON], keys: [String]) -> Int64? {
        for key in keys {
            if let value = dict.ci(key)?.intValue { return value }
        }
        return nil
    }

    private static func clockTime(hour: Int64?, minute: Int64?) -> String? {
        guard let hour, let minute, (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        return String(format: "%02d:%02d", Int(hour), Int(minute))
    }

    /// 充电上限状态码解码（官方 4.3.2/反编译 A）：6->90%，7->100%，其它合法整数默认 80%。
    /// IMCUCharge.IMCUChrgTrgtSOCDspCmd 优先；HVBattery.BMSOnboardChargeTargetSOC 兜底同码域。
    private static func decodeChargeLimitPct(primary: CarJSON?, fallback: CarJSON?) -> Double? {
        let raw = primary?.intValue ?? fallback?.intValue
        guard let raw else { return nil }
        switch Int(raw) {
        case 6: return 90
        case 7: return 100
        default: return 80
        }
    }

    private static func dateFromMillis(_ value: CarJSON?) -> Date? {
        normalizedDate(value)
    }

    /// 统一时间解析：支持秒（< 10^10，乘 1000）与毫秒；只接受合法范围。
    private static func normalizedDate(_ value: CarJSON?) -> Date? {
        guard let value = value?.intValue, value > 0 else { return nil }
        var ms = Double(value)
        if value < 10_000_000_000 { ms *= 1000 }
        guard ms > 1_500_000_000_000, ms < 4_102_444_800_000 else { return nil }
        return Date(timeIntervalSince1970: ms / 1000)
    }

    /// `getLatestVehicleReportTimeMs()`：取 period / basic / lock / updateTime 中最新有效时间；没有可解析时间返回 nil。
    private static func latestReportDate(root: [String: CarJSON]) -> Date? {
        let candidates: [CarJSON?] = [
            root.ci("updateTime"),
            root.ci("period")?.objectValue?.ci("eventTime"),
            root.ci("basic")?.objectValue?.ci("eventTime"),
            root.ci("lock")?.objectValue?.ci("eventTime")
        ]
        var best: Date?
        for candidate in candidates {
            guard let date = normalizedDate(candidate) else { continue }
            if let current = best {
                if date > current { best = date }
            } else {
                best = date
            }
        }
        return best
    }

    /// 温度占位值 -1 / 254 / 255 视为未知。
    private static func temperature(_ value: CarJSON?) -> Double? {
        guard let number = value?.doubleValue, number.isFinite else { return nil }
        if number == -1 || number == 254 || number == 255 { return nil }
        guard number >= -50, number <= 60 else { return nil }
        return number
    }

    private static func level(_ value: CarJSON?) -> Int? {
        guard let n = value?.intValue, (0...3).contains(n) else { return nil }
        return Int(n)
    }

    private static func normalizeWindow(_ value: CarJSON?) -> Int? {
        guard let raw = value?.doubleValue, raw.isFinite, raw >= 0 else { return nil }
        if raw <= 0.001 { return 0 }
        // 车窗开度可能是 0–100 百分比，也可能直接是 0/1/2；两种情况都先归一到 0/1/2。
        if raw >= 90 { return 2 }
        if raw >= 1.5 && raw <= 2.001 { return 2 }
        return 1
    }

    private static func tire(bar: CarJSON?, temp: CarJSON?) -> CarSnapshot.TireReading? {
        guard bar != nil || temp != nil else { return nil }
        var reading = CarSnapshot.TireReading()
        if let raw = bar?.doubleValue, raw.isFinite, raw > 0 {
            // 原厂常见单位 kPa（如 252）；大于 10 视为 kPa 并换算成 bar。
            reading.bar = raw > 10 ? raw / 100 : raw
        }
        reading.tempC = temp?.doubleValue
        return reading
    }
}

/// 车辆列表项（`car/api/app/currentVehicle` 的 `VehicleInfo` 精简版）。
struct CarVehicleSummary: Equatable, Codable, Identifiable {
    var id: String { vin ?? UUID().uuidString }
    var vin: String?
    var modelName: String?
    var plateMasked: String?
    var paintColor: String?
    var roleName: String?
    var current: Bool?
    var authStatus: Int?

    /// 把车牌中间字符打码，只留首尾。
    static func maskPlate(_ plate: String?) -> String? {
        guard let plate, !plate.isEmpty else { return nil }
        let characters = Array(plate)
        guard characters.count > 3 else { return "•••" }
        return String(characters.prefix(2)) + "•••" + String(characters.suffix(2))
    }
}

enum CarVehicleListMapper {
    static func vehicles(from data: CarJSON) -> [CarVehicleSummary] {
        let items: [CarJSON]
        if let array = data.arrayValue {
            items = array
        } else if let list = data.objectValue?["list"]?.arrayValue {
            items = list
        } else if let list = data.objectValue?["vehicles"]?.arrayValue {
            items = list
        } else {
            items = []
        }
        return items.compactMap { item in
            guard let object = item.objectValue else { return nil }
            let vin = object["vin"]?.stringValue
            guard let vin, vin.count == 17 else { return nil }
            var summary = CarVehicleSummary()
            summary.vin = vin
            summary.modelName = object["saleModelName"]?.stringValue ?? object["modelName"]?.stringValue
            summary.plateMasked = CarVehicleSummary.maskPlate(object["licensePlate"]?.stringValue)
            summary.paintColor = object["paintColor"]?.stringValue
            summary.roleName = object["roleName"]?.stringValue
            summary.current = object["currentVehicleFlag"]?.boolValue
            summary.authStatus = object["authStatus"]?.intValue.map { Int($0) }
            return summary
        }
    }
}
