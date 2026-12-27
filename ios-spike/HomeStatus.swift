import Foundation

/// Offline readings only. Neither a closed door nor a historical lock proves current lock state.
struct HomeStatus {
    let snapshot: VehicleSnapshot?
    let details: GarageData?
    let example: Bool

    struct Card {
        let title: String
        let icon: String
        let value: String
        let detail: String?
        let source: String?
        var attention = false

        var summary: String {
            if attention { return "未关" }
            return source == nil ? "暂无数据" : "有记录"
        }
    }

    private var source: String { example ? "示例" : "文件" }

    var historicalLock: String? {
        snapshot?.lock?.locked.map { source + "记录 · " + ($0 ? "已锁" : "未锁") }
    }

    private func openings(_ readings: [String]?) -> String? {
        guard let values = readings?.prefix(4) else { return nil }
        let known = values.filter { $0 != "未知" }
        guard !known.isEmpty else { return nil }
        let open = known.filter { $0 != "已关" }.count
        if open > 0 { return "\(open) 扇未关" + (known.count < 4 ? "（部分记录）" : "") }
        return known.count == 4 ? "全部已关" : "\(known.count) 扇已关（其余未知）"
    }

    func updated(asOf loaded: Date) -> String {
        guard let raw = details?.updateTime, raw > 0, raw < 4_102_444_800_000 else { return "暂无数据" }
        let seconds = Double(raw) / (raw >= 1_000_000_000_000 ? 1000 : 1)
        let date = Date(timeIntervalSince1970: seconds)
        return date <= loaded ? date.formatted() : "时间异常"
    }

    func temperature(_ value: Double?) -> String? {
        guard let value, value != -1, (-60...100).contains(value) else { return nil }
        return String(Int(value.rounded())) + "°"
    }

    var energy: [String] {
        let period = snapshot?.period
        let preferred = period?.bmsPackSocDsp.flatMap { (0...100).contains($0) ? $0 : nil }
        let soc = period?.display(preferred ?? period?.bmsPackSoc, 0...100, "%")
        let range = period?.display(period?.imcuVehElecRng, 0...3000, " km")
        return [soc, range].compactMap { $0 }.filter { $0 != "未知" }
    }

    func cards(hasParkingPoint: Bool) -> [Card] {
        let reading = details?.period
        func openingCard(_ title: String, _ icon: String, _ values: [String]?) -> Card {
            var result = card(title, icon, openings(values))
            result.attention = values?.prefix(4).contains { $0 == "已开" || $0 == "通风" } == true
            return result
        }
        let tires = zip(["左前", "右前", "左后", "右后"], reading?.pressures ?? [])
            .compactMap { position, value in value == "未知" ? nil : position + " " + value }
        let charge = details?.sessions.first.map { String(format: "上次记录 +%.1f kWh", $0.addedKwh) }
        let mileage = reading?.vehOdo.flatMap {
            (0..<10_000_000).contains($0) ? String(format: "%.1f km", $0) : nil
        }

        func card(_ title: String, _ icon: String, _ value: String?, _ detail: String? = nil) -> Card {
            Card(title: title, icon: icon, value: value ?? "暂无数据", detail: detail,
                 source: value == nil && detail == nil ? nil : source)
        }
        return [
            openingCard("车门", "car.side", details?.door?.values),
            openingCard("车窗", "arrow.up.arrow.down", reading?.windows),
            card("胎压", "gauge.medium", tires.isEmpty ? nil : tires.joined(separator: "\n")),
            card("充电状态", "bolt.fill", nil, charge),
            Card(title: "停车位置", icon: "mappin.and.ellipse",
                 value: hasParkingPoint ? "本机已存停车点" : "暂无数据",
                 detail: hasParkingPoint ? "非车辆实时定位" : nil, source: nil),
            card("总里程", "speedometer", mileage)
        ]
    }
}

extension HomeStatus {
    static func load(_ data: Data, example: Bool) throws -> HomeStatus {
        let (snapshot, details) = try GarageData.load(data)
        return HomeStatus(snapshot: snapshot, details: details, example: example)
    }

    enum Guidance { case noVehicle, noKey, offline, review }

    func guidance(vehicleSelected: Bool, hasKeyID: Bool) -> Guidance {
        // An anonymous file cannot identify the selected vehicle or grant access.
        if !example && snapshot?.online == false { return .offline }
        guard vehicleSelected else { return .noVehicle }
        return hasKeyID ? .review : .noKey
    }
}
