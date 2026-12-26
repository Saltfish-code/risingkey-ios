precondition(ScanPolicy.suffix("  \n") == "")
precondition(ScanPolicy.suffix("  abcdef123456 ") == "ABCDEF123456")
precondition(ScanPolicy.suffix("short") == nil)
precondition(ScanPolicy.suffix("abc def12345") == nil)
precondition(ScanPolicy.suffix("1234567890123") == nil)
precondition(!ScanPolicy.matches("not-a-car", target: nil))
precondition(!ScanPolicy.matches("not-a-car", target: ""))
precondition(ScanPolicy.matches("car-abcdef123456", target: "ABCDEF123456"))
precondition(!ScanPolicy.matches("abcdef123456x", target: "ABCDEF123456"))
precondition(ScanPolicy.signal(127) == "信号未知")
precondition(ScanPolicy.signal(-70) == "-70 dBm")
precondition(ScanPolicy.fresh(14.9) && !ScanPolicy.fresh(15))
print("ScanPolicy checks passed")

var sample = SignalSample(position: "3 米", start: 100)
sample.add(127, at: 100)
sample.add(-66, at: 99)
sample.add(-66, at: 120)
precondition(sample.points.isEmpty)
sample.add(-60, at: 100)
sample.add(-70, at: 100.1)
precondition(sample.points[0] == -60 && sample.median == nil)
for (offset, value) in [-90, -55, -59, -65].enumerated() {
    sample.add(value, at: Double(101 + offset))
}
precondition(sample.median == -60)
sample.add(-56, at: 119.99)
precondition(sample.median == -59.5)
precondition(sample.series.split(separator: ",").count == 20)
precondition(sample.series.hasSuffix("–,-56"))
print("SignalSample checks passed")

func fixture(_ values: [Int]) -> [String: SignalSample] {
    var samples: [String: SignalSample] = [:]
    for (name, value) in zip(SignalSample.positions, values) {
        var point = SignalSample(position: name, start: 0)
        for second in 0...5 { point.add(value, at: Double(second)) }
        samples[name] = point
    }
    return samples
}
precondition(SignalBand(fixture([-60])) == nil)
precondition(SignalBand(fixture([-60,-63])) == nil)
precondition(SignalBand(fixture([-55,-70,-64])) == nil)
let band = SignalBand(fixture([-55,-70,-85]))!
precondition(band.enter > band.leave)
var route = Approach()
var tick = 0.0
func replay(_ values: [Int]) -> [Approach.Event] {
    values.compactMap { value in
        defer { tick += 1 }
        return route.observe(value, at: tick, band: band)
    }
}
precondition(replay([127,-55,-55,-55,-55,-55]) == [.near])
precondition(replay([-55,-95,-55,-65,-65,-65,-65]).isEmpty)
precondition(replay(Array(repeating: -80, count: 9)) == [.departed])
precondition(replay(Array(repeating: -50, count: 9)) == [.arrived])
precondition(replay(Array(repeating: -50, count: 9)).isEmpty)
tick += 16
precondition(replay(Array(repeating: -80, count: 8)) == [.far])
tick += 16
precondition(replay(Array(repeating: -50, count: 8)) == [.near])
var gate = ProbeGate()
precondition(!gate.consume(.arrived))
gate.set(true)
precondition(!gate.consume(.near) && !gate.consume(.departed))
precondition(gate.consume(.arrived) && !gate.consume(.arrived))
print("Approach checks passed")
