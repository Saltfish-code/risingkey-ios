import Foundation

/// 行程与统计。官方没有单一聚合接口，先按 `API-CONTRACT.md` 第 2.4 节定义界面需要的结构；
/// 数据来源后续由云端快照本地采样聚合，或接官方行程接口（若核对到）。
struct TripsPayload: Codable, Equatable {
    struct Summary: Codable, Equatable {
        var distanceKm: Double = 0
        var tripCount: Int = 0
        var energyKwh: Double = 0
        var consumptionKwhPer100Km: Double = 0
    }

    struct WeekBucket: Codable, Equatable, Identifiable {
        var id: String { (date ?? "") + label }
        var label: String
        var date: String?
        var distanceKm: Double
    }

    struct Trip: Codable, Equatable, Identifiable {
        var id: String
        var dateLabel: String
        var startedAt: Date?
        var endedAt: Date?
        var fromLabel: String
        var toLabel: String
        var distanceKm: Double
        var durationMin: Int
        var energyKwh: Double?
        var consumptionKwhPer100Km: Double?
        var startSocPct: Double?
        var endSocPct: Double?
        var rangeDeltaKm: Double?
        var regenKwh: Double?
        var avgSpeedKmh: Double?
        var maxSpeedKmh: Double?
        var speedSamplesKmh: [Double]?

        var timeRangeText: String {
            guard let startedAt else { return dateLabel }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            formatter.dateFormat = "HH:mm"
            let start = formatter.string(from: startedAt)
            if let endedAt {
                return "\(start) – \(formatter.string(from: endedAt))"
            }
            return start
        }
    }

    var summary: Summary = Summary()
    var weekBuckets: [WeekBucket] = []
    var trips: [Trip] = []

    static let empty = TripsPayload()

    var isEmpty: Bool { trips.isEmpty && weekBuckets.isEmpty }
}

enum TripPeriod: String, CaseIterable, Identifiable {
    case today
    case week

    var id: String { rawValue }
    var label: String { self == .today ? "今日" : "近 7 天" }
}
