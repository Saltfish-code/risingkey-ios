import Foundation

struct SignalSample {
    static let positions = ["0.5 米", "3 米", "10 米"]
    static let duration = 20
    let position: String
    let start: TimeInterval
    private(set) var points: [Int: Int] = [:]

    init(position: String, start: TimeInterval) {
        self.position = position
        self.start = start
    }

    mutating func add(_ rssi: Int, at time: TimeInterval) {
        let elapsed = time - start
        guard elapsed >= 0, elapsed < Double(Self.duration), (-127...20).contains(rssi) else { return }
        // 每秒最多取第一条有效读数，避免高频广播在中位数中占过大权重。
        let second = Int(elapsed)
        if points[second] == nil { points[second] = rssi }
    }

    var median: Double? {
        let sorted = points.values.sorted()
        guard sorted.count >= 5 else { return nil }
        return Double(sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2
    }

    var summary: String {
        let label = "\(position) · \(points.count)/\(Self.duration) 秒有读数"
        guard let median else { return label + " · 样本不足，建议重测" }
        return label + " · 中位数 \(median) dBm"
    }

    var series: String {
        (0..<Self.duration).map { points[$0].map(String.init) ?? "–" }.joined(separator: ",")
    }
}
