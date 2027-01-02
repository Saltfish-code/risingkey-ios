import Foundation

/// 界面侧的整车快照。字段与 `API-CONTRACT.md` 第 2 节对齐；nil 表示未知，界面显示「--」，
/// 不从缺失字段推断车锁或行驶状态。
struct CarSnapshot: Codable, Equatable {
    struct Vehicle: Codable, Equatable {
        var model: String?
        var vinTail: String?
        var online: Bool?
        var lastSyncAt: Date?
        /// 本次向云端请求/解析的时间，和车辆上报时间分开。
        var requestedAt: Date?
        var source: String?
    }

    struct Battery: Codable, Equatable {
        var soc: Double?
        var rangeKm: Double?
        var charging: Bool?
        var chargeLimitPct: Double?
        var remainMin: Int?
        var sohPct: Double?
        /// 原始 `bmsChargeStatus` 码（映射见 `chargeStatusText`；语义来自 `VehicleStatus.chargeStatusLabel`，待实车复核）。
        var chargeStatusCode: Int?
        /// `abs(bmsPackVol * bmsPackCrnt) / 1000`，仅用于展示。
        var chargePowerKw: Double?
        /// 0.102：预约充电开关与起止时间（`HH:mm`），来自 `imcuCharge` 的预约字段。
        var reserveEnabled: Bool? = nil
        var reserveStart: String? = nil
        var reserveEnd: String? = nil

        var chargeStatusText: String {
            guard let code = chargeStatusCode else { return "未知" }
            switch code {
            case 1: return "慢充中"
            case 2: return "充电完成"
            case 3: return "电池均衡中"
            case 4: return "充电异常"
            case 5: return "连接中"
            case 6: return "充放电枪异常"
            case 7: return "已连接未充电"
            case 8: return "充电中止"
            case 9: return "充电已预约"
            case 10: return "快充中"
            case 11: return "放电枪已连接"
            case 12: return "混合充电中"
            case 13: return "放电中"
            case 14: return "放电中止"
            case 15: return "放电结束"
            default: return "未插枪"
            }
        }

        /// 车端上报的充电上限文案；缺失明确显示未知，不使用界面草稿值。
        var chargeLimitText: String {
            guard let pct = chargeLimitPct, pct.isFinite else { return "上限未知" }
            return String(format: "上限 %.0f%%", pct)
        }

        /// 只有确认在充电且功率已确认时才展示；当前 mapper 在方向/单位未确认前不会写入 chargePowerKw。
        var confirmedChargePowerText: String? {
            guard charging == true, let kw = chargePowerKw, kw.isFinite, kw > 0.05 else { return nil }
            return String(format: "%.1f kW", kw)
        }
    }

    struct Windows: Codable, Equatable {
        var fl: Int?
        var fr: Int?
        var rl: Int?
        var rr: Int?

        subscript(side: CarWindow) -> Int? {
            get {
                switch side {
                case .frontLeft: return fl
                case .frontRight: return fr
                case .rearLeft: return rl
                case .rearRight: return rr
                }
            }
            set {
                switch side {
                case .frontLeft: fl = newValue
                case .frontRight: fr = newValue
                case .rearLeft: rl = newValue
                case .rearRight: rr = newValue
                }
            }
        }
    }

    struct Security: Codable, Equatable {
        var locked: Bool?
        var trunkOpen: Bool?
        var windows: Windows?

        /// 任一车窗未关到 0 就返回 true；全为未知或全关返回 false。
        var anyWindowOpen: Bool {
            guard let windows else { return false }
            return [windows.fl, windows.fr, windows.rl, windows.rr].contains { value in
                guard let value else { return false }
                return value > 0
            }
        }
    }

    struct Climate: Codable, Equatable {
        var power: Bool?
        var targetC: Double?
        var cabinC: Double?
        var outsideC: Double?
        var frontDefrost: Bool?
        var rearDefrost: Bool?
        var driverHeat: Int?
        var passengerHeat: Int?
        var driverVent: Int?
        var passengerVent: Int?
        var wheelHeat: Bool?
    }

    struct TireReading: Codable, Equatable {
        var bar: Double?
        var tempC: Double?
    }

    struct Tires: Codable, Equatable {
        var fl: TireReading?
        var fr: TireReading?
        var rl: TireReading?
        var rr: TireReading?

        subscript(corner: CarCorner) -> TireReading? {
            get {
                switch corner {
                case .frontLeft: return fl
                case .frontRight: return fr
                case .rearLeft: return rl
                case .rearRight: return rr
                }
            }
            set {
                switch corner {
                case .frontLeft: fl = newValue
                case .frontRight: fr = newValue
                case .rearLeft: rl = newValue
                case .rearRight: rr = newValue
                }
            }
        }
    }

    struct Telemetry: Codable, Equatable {
        var odometerKm: Double?
        var consumptionKwhPer100Km: Double?
        var voltage12v: Double?
    }

    struct Location: Codable, Equatable {
        var lat: Double?
        var lng: Double?
        var title: String?
        var subtitle: String?
        var parkedLabel: String?
        var parkedSince: Date?
        /// 位置同源采集时间；缺失 nil。
        var updatedAt: Date?
        /// 云端坐标系格式码（CoOdntSysFmt）；缺失/非法 nil。
        var coordSysFmt: Int? = nil
    }

    struct Key: Codable, Equatable {
        var status: CarKeyStatus = .unknown
        var deviceName: String?
        var bleConnected: Bool?
        var passiveArmed: Bool?
        var sensitivity: Int?
        var lastAuthAt: Date?
        var validUntil: String?
        var keyIdMasked: String?
    }

    var vehicle: Vehicle = Vehicle()
    var battery: Battery?
    var security: Security?
    var climate: Climate?
    var tires: Tires?
    var telemetry: Telemetry?
    var location: Location?
    var key: Key?

    /// 只判断车况是否在线，不从历史快照推断当前锁态。
    var online: Bool? { vehicle.online }

    /// 低电阈值 15%，与原型一致。
    var lowBattery: Bool {
        guard let soc = battery?.soc else { return false }
        return soc <= 15
    }

    /// 充电状态：未知时保持 nil，不折叠成 false。
    var charging: Bool? { battery?.charging }

    /// 充电状态显示：未知保持未知，不折叠成「未在充电」。
    var chargingStateLabel: String {
        if let battery {
            if let code = battery.chargeStatusCode {
                return code == 0 ? "未插枪" : battery.chargeStatusText
            }
            if let charging = battery.charging {
                if charging { return "充电中" }
                return lowBattery ? "电量偏低" : "未在充电"
            }
        }
        return "充电状态未知"
    }
}

/// 车辆经纬度校验：拒绝非有限值、越界值、常见未定位占位值 (0,0)。
enum CarCoordinate {
    static func isValid(latitude: Double?, longitude: Double?) -> Bool {
        guard let lat = latitude, let lng = longitude, lat.isFinite, lng.isFinite else { return false }
        guard (-90.0...90.0).contains(lat), (-180.0...180.0).contains(lng) else { return false }
        if abs(lat) < 0.000001 && abs(lng) < 0.000001 { return false }
        return true
    }
}

/// GCJ-02 / WGS-84 坐标换算（纯 Swift Foundation）。
/// 仅中国大陆范围内加偏/反解；范围外原样返回。
enum CarCoordinateTransform {
    private static let a = 6378245.0
    private static let ee = 0.00669342162296594323

    static func wgs84ToGcj02(latitude: Double, longitude: Double) -> (lat: Double, lng: Double) {
        guard inChina(latitude: latitude, longitude: longitude) else { return (latitude, longitude) }
        let d = delta(latitude: latitude, longitude: longitude)
        return (latitude + d.lat, longitude + d.lng)
    }

    /// 迭代反解 GCJ-02 -> WGS-84，往返误差 < 1e-6 度。
    static func gcj02ToWgs84(latitude: Double, longitude: Double) -> (lat: Double, lng: Double) {
        guard inChina(latitude: latitude, longitude: longitude) else { return (latitude, longitude) }
        var wgsLat = latitude
        var wgsLng = longitude
        for _ in 0..<10 {
            let g = wgs84ToGcj02(latitude: wgsLat, longitude: wgsLng)
            let dLat = g.lat - latitude
            let dLng = g.lng - longitude
            wgsLat -= dLat
            wgsLng -= dLng
            if abs(dLat) < 1e-9 && abs(dLng) < 1e-9 { break }
        }
        return (wgsLat, wgsLng)
    }

    private static func inChina(latitude: Double, longitude: Double) -> Bool {
        longitude >= 72.004 && longitude <= 137.8347 && latitude >= 0.8293 && latitude <= 55.8271
    }

    private static func delta(latitude: Double, longitude: Double) -> (lat: Double, lng: Double) {
        var dLat = transformLat(longitude - 105.0, latitude - 35.0)
        var dLng = transformLng(longitude - 105.0, latitude - 35.0)
        let radLat = latitude / 180.0 * Double.pi
        var magic = sin(radLat)
        magic = 1 - ee * magic * magic
        let sqrtMagic = sqrt(magic)
        dLat = (dLat * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * Double.pi)
        dLng = (dLng * 180.0) / (a / sqrtMagic * cos(radLat) * Double.pi)
        return (dLat, dLng)
    }

    private static func transformLat(_ x: Double, _ y: Double) -> Double {
        var ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y + 0.2 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * Double.pi) + 20.0 * sin(2.0 * x * Double.pi)) * 2.0 / 3.0
        ret += (20.0 * sin(y * Double.pi) + 40.0 * sin(y / 3.0 * Double.pi)) * 2.0 / 3.0
        ret += (160.0 * sin(y / 12.0 * Double.pi) + 320 * sin(y * Double.pi / 30.0)) * 2.0 / 3.0
        return ret
    }

    private static func transformLng(_ x: Double, _ y: Double) -> Double {
        var ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y + 0.1 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * Double.pi) + 20.0 * sin(2.0 * x * Double.pi)) * 2.0 / 3.0
        ret += (20.0 * sin(x * Double.pi) + 40.0 * sin(x / 3.0 * Double.pi)) * 2.0 / 3.0
        ret += (150.0 * sin(x / 12.0 * Double.pi) + 300.0 * sin(x / 30.0 * Double.pi)) * 2.0 / 3.0
        return ret
    }
}

enum CarKeyStatus: String, Codable {
    case active
    case notActivated = "not_activated"
    case expired
    case unknown
}

/// 车窗位置：0 关闭、1 通风、2 完全打开。未知为 nil。
enum CarWindowValue: Int {
    case closed = 0
    case vented = 1
    case open = 2
}

/// 感应距离 5 档，与 `PresenceModel.sensitivityLevel` 的 1…5 一致。
enum KeySensitivity: Int, Codable, CaseIterable {
    case nearest = 1
    case nearer = 2
    case normal = 3
    case farther = 4
    case farthest = 5

    static let labels = ["最近", "较近", "默认", "较远", "最远"]

    var label: String {
        guard KeySensitivity.labels.indices.contains(rawValue - 1) else { return "默认" }
        return KeySensitivity.labels[rawValue - 1]
    }

    init(clamping level: Int) {
        self = KeySensitivity(rawValue: min(5, max(1, level))) ?? .normal
    }
}

/// 轮胎位置。
enum CarCorner: String, CaseIterable {
    case frontLeft = "fl"
    case frontRight = "fr"
    case rearLeft = "rl"
    case rearRight = "rr"

    var label: String {
        switch self {
        case .frontLeft: return "左前"
        case .frontRight: return "右前"
        case .rearLeft: return "左后"
        case .rearRight: return "右后"
        }
    }
}

/// 四门车窗位置。
enum CarWindow: String, CaseIterable, Codable {
    case frontLeft = "fl"
    case frontRight = "fr"
    case rearLeft = "rl"
    case rearRight = "rr"

    var label: String {
        switch self {
        case .frontLeft: return "左前窗"
        case .frontRight: return "右前窗"
        case .rearLeft: return "左后窗"
        case .rearRight: return "右后窗"
        }
    }
}
