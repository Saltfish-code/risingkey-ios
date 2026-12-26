import Foundation

enum ParkingPolicy {
    static let radius = 150.0
    static let duration = 300.0

    static func reliable(age: Double, error: Double) -> Bool {
        (-2...20).contains(age) && (0...65).contains(error)
    }

    enum Area { case inside, outside, uncertain }

    static func area(distance: Double, error: Double) -> Area {
        guard distance >= 0, error >= 0 else { return .uncertain }
        if distance + error <= radius { return .inside }
        if distance - error >= radius + 50 { return .outside }
        return .uncertain
    }

    static func shouldRestart(enabled: Bool, running: Bool, paused: Bool, testing: Bool,
                              inside: Bool, elapsed: Double) -> Bool {
        enabled && running && !paused && !testing && inside && elapsed >= 45
    }
}

struct LocationCounts {
    private(set) var fixes = 0
    private(set) var accurate = 0
    private(set) var near = 0
    private(set) var far = 0
    private(set) var bins = [Int](repeating: 0, count: 20)
    mutating func record(at elapsed: Double, good: Bool, area: ParkingPolicy.Area) {
        guard elapsed >= 0 && elapsed < ParkingPolicy.duration else { return }
        fixes += 1
        bins[Int(elapsed) / 15] += 1
        guard good else { return }
        accurate += 1
        if area == .inside { near += 1 }
        if area == .outside { far += 1 }
    }
    func summary(_ seconds: Int) -> String {
        let values = bins.prefix(min(bins.count, (max(seconds,0)+14)/15)).map(String.init)
        return "定位更新 \(fixes) 次，合格 \(accurate) 次，停车区内 \(near) 次、区外 \(far) 次，其余未知\n每 15 秒定位 [" + values.joined(separator: ",") + "]"
    }
}
