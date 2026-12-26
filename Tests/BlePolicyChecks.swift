import Foundation

// Synthetic regression fixtures only. Policy thresholds remain provisional.
do {
    let band = SignalBand(nearMedian: -50, middleMedian: -70)
    let near = -57
    let far = -66
    let target = UUID()

    precondition(ScanPolicy.fresh(0) && !ScanPolicy.fresh(-0.01))
    var sample = SignalSample(position: Trial.near.rawValue, start: 10)
    precondition(sample.median == nil && sample.points.isEmpty)
    for value in [-128, 21] {
        precondition(ScanPolicy.signal(value) == "信号未知")
        sample.add(value, at: 10)
    }
    sample.add(20, at: 29.99)
    precondition(sample.points == [19: 20] && sample.median == nil)
    sample.add(-127, at: 10.9)
    sample.add(near, at: 10.1)
    precondition(sample.points == [0: -127, 19: 20])
    for value in [-127, 20] {
        precondition(ScanPolicy.signal(value) == "\(value) dBm")
    }

    precondition(band.enter == Double(near) && band.leave == Double(far))
    precondition(ScanPolicy.fresh(14.99) && !ScanPolicy.fresh(15))

    // Every three-reading median stays at the threshold despite one extreme.
    for (value, spike, count, event) in [(near, -127, 5, Approach.Event.near),
                                         (far, 20, 6, Approach.Event.far)] {
        var smoothed = Approach()
        for second in 0..<count {
            let reading = second == 2 ? spike : value
            let result = smoothed.observe(reading, at: Double(second), band: band)
            precondition(result == (second == count - 1 ? event : nil))
        }
    }

    // A median one dBm inside the band breaks a pending streak in either direction.
    // After that, the first crossing sample still leaves the median inside the band.
    var crossing = Approach()
    var tick = 0.0
    func feed(_ readings: [Int], from zone: Approach.Zone, ending event: Approach.Event) {
        for (index, reading) in readings.enumerated() {
            precondition(crossing.zone == zone)
            let result = crossing.observe(reading, at: tick, band: band)
            precondition(result == (index == readings.count - 1 ? event : nil))
            // Conflicting duplicates must neither count nor change the next median.
            precondition(crossing.observe(near, at: tick, band: band) == nil)
            precondition(crossing.observe(far, at: tick, band: band) == nil)
            tick += 1
        }
    }
    feed(Array(repeating: far, count: 6), from: .unknown, ending: .far)
    feed([near, near, near - 1, near - 1, near, near, near, near], from: .far, ending: .arrived)
    feed([far, far, far, far + 1, far + 1, far, far, far, far, far], from: .near, ending: .departed)
    precondition(crossing.zone == .far)

    // A duplicate and a premature callback cannot advance or delay confirmation.
    var route = Approach()
    for time in [0.0, 0, 0.79, 0.8, 2, 3] {
        precondition(route.observe(near, at: time, band: band) == nil)
    }
    precondition(route.observe(near, at: 7, band: band) == .near)
    for second in 8...27 {
        let value = second.isMultiple(of: 2) ? far : near
        precondition(route.observe(value, at: Double(second), band: band) == nil)
    }
    precondition(route.zone == .near)
    for gap in [4.01, 14.99, 15, -1] {
        var detector = route
        let start = 27 + gap
        for offset in 0..<5 {
            precondition(detector.observe(far, at: start + Double(offset), band: band) == nil)
        }
        let retained = gap > 0 && gap < 15
        precondition(detector.zone == (retained ? .near : .unknown))
        precondition(detector.observe(far, at: start + 5, band: band) == (retained ? .departed : .far))
    }

    // Watch cools each direction independently. Live and replay share one
    // cooldown across directions. First arrival at 9, next eligible at 39.
    var watch = Watch(band: band, now: 0)
    var road = RoadTrial(target: target, band: band, calibrated: false)
    var row = Capture(mode: .unknown, trial: .screen)
    row.seconds = 45
    let other = UUID()
    for second in 0..<45 {
        let time = Double(second)
        let close = (6...9).contains(second) || (15...18).contains(second) || (36...39).contains(second)
        let value = close ? near : far
        _ = watch.observe(value, at: time, background: true)
        road.receive(other, rssi: -60, elapsed: time)
        road.receive(target, rssi: 21, elapsed: time)
        road.receive(target, rssi: value, elapsed: time)
        road.receive(target, rssi: -60, elapsed: time + 0.5)
        row.add(target, name: nil, rssi: value, elapsed: time)
        if second == 38 {
            precondition(watch.approaches == 1 && watch.departures == 1)
            precondition(road.live.events.map { $0.time } == [9])
        }
    }
    precondition(watch.approaches == 2 && watch.departures == 2)
    precondition(road.live.events.map { $0.time } == [9, 39])
    precondition(road.live.events.allSatisfy { $0.action == .unlock })
    let verdict = road.verdict(row)
    precondition(verdict.contains("+14s 冷却中") && verdict.contains("+39s 模拟解锁候选"))
    precondition(!watch.expire(at: 58.99))
    precondition(watch.observe(21, at: 59, background: true) != nil)
    precondition(watch.last == nil && watch.received == 45 && watch.interruptions == 1)
    precondition(watch.lastSignal == nil && watch.route.zone == .unknown)
    precondition(!watch.expire(at: 59) && watch.interruptions == 1)
    for second in 60...64 {
        _ = watch.observe(near, at: Double(second), background: false)
    }
    precondition(watch.route.zone == .near && watch.approaches == 2)
    precondition(watch.expire(at: 63) && watch.interruptions == 2 && watch.maxGap == 15)

    // A late slot cannot replace the latest live reading or reset the detector.
    var live = LiveSignal()
    for second in 0...5 { live.receive(far, elapsed: Double(second), band: band) }
    var stale = live
    for second in 20...24 {
        stale.receive(near, elapsed: Double(second), band: band)
    }
    // At exactly 15 seconds the old far zone has expired. Near is a new baseline.
    precondition(stale.events.isEmpty)
    for second in 25...29 { stale.receive(far, elapsed: Double(second), band: band) }
    precondition(stale.events.map { $0.time } == [29] && stale.events.first?.action == .lock)
    live.receive(near, elapsed: 2, band: band)
    for second in 6...9 { live.receive(near, elapsed: Double(second), band: band) }
    precondition(live.events.map { $0.time } == [9])

    var visit = Visit(target: target)
    for (trial, value) in [(Trial.near, -60), (.middle, -66), (.far, -67)] {
        var capture = Capture(mode: .connected, trial: trial)
        capture.seconds = 20
        for second in 0..<5 {
            capture.add(target, name: nil, rssi: 21, elapsed: Double(second))
            capture.add(target, name: nil, rssi: value, elapsed: Double(second))
        }
        precondition(capture.total == 10 && capture.buckets[target]?.median == Double(value))
        visit.rows.append(capture)
    }
    precondition(visit.thresholds(.connected) == SignalBand(nearMedian: -60, middleMedian: -66))
    var tied = Capture(mode: .connected, trial: .far)
    tied.seconds = 20
    for second in 0..<5 { tied.add(target, name: nil, rssi: -66, elapsed: Double(second)) }
    visit.rows.append(tied)
    precondition(visit.thresholds(.connected) == nil)

    precondition(ParkingPolicy.reliable(age: -2, error: 0))
    precondition(ParkingPolicy.reliable(age: 20, error: 65))
    precondition(!ParkingPolicy.reliable(age: -2.01, error: 0))
    precondition(ParkingPolicy.area(distance: -1, error: 0) == .uncertain)
    precondition(ParkingPolicy.area(distance: 200, error: -1) == .uncertain)

    let request = EntryRequest(id: UUID(), target: target, action: .unlock, time: 10)
    func permit(_ issued: Double, _ expires: Double) -> EntryPermit {
        EntryPermit(request: request, issued: issued, expires: expires, authenticated: true,
                    vehicleAllowsPassiveAction: true, parked: true, doorsClosed: true,
                    occupied: nil, locked: true)
    }
    precondition(EntryPolicy.check(permit(10, 16), for: request, at: 15) == nil)
    precondition(EntryPolicy.check(permit(10, 16), for: request, at: 15.01) == .stale)
    for invalid in [permit(9, 16), permit(16, 17), permit(10, 15), permit(10, .infinity)] {
        precondition(EntryPolicy.check(invalid, for: request, at: 15) == .stale)
    }
    func feedback(_ observed: Double, now: Double) -> EntryPolicy.Result {
        let reply = EntryConfirmation(requestID: request.id, target: target, observed: observed, locked: false)
        return EntryPolicy.verify(reply, for: request, sent: 15, now: now)
    }
    precondition(feedback(15, now: 25) == .uncertain)
    precondition(feedback(25, now: 25) == .confirmed)
    precondition(feedback(25.01, now: 25) == .uncertain)
    precondition(feedback(25, now: 25.01) == .uncertain)

    var guide = FieldGuide()
    let zero = Date(timeIntervalSince1970: 0)
    guide.start(zero)
    guide.choose(pocket: true)
    guide.start(zero.addingTimeInterval(1))
    precondition(!guide.pocket && guide.started == zero)
    guide.finish(visit.rows[0], target: target, environment: "室外")
    guide.advance()
    row.secondsBefore = 6
    row.secondsAfter = 6
    for duration in [301, 300] {
        guide.start(zero)
        precondition(guide.background == nil && guide.returned == nil && guide.issue == nil)
        let background = zero.addingTimeInterval(6)
        let returned = background.addingTimeInterval(Double(duration))
        for offset in [0.0, 1] { guide.phase(active: false, at: background.addingTimeInterval(offset)) }
        for offset in [0.0, 1] { guide.phase(active: true, at: returned.addingTimeInterval(offset)) }
        precondition(guide.background == background && guide.returned == returned)
        row.wallSeconds = duration
        guide.finish(row, target: target, environment: "室外")
        guide.finish(row, target: target, environment: "室外")
        precondition(guide.canAdvance == (duration == 300))
        if duration == 301 { guide.retry() }
    }
    precondition(guide.reports.count == 3)
}

// Replay variants use repeated field levels to isolate each decision.
do {
    let band = RoadTrial.garageBand()
    func replay(_ route: inout Approach, from start: Int, _ readings: [Int],
                endingWith expected: Approach.Event? = nil) {
        for (offset, value) in readings.enumerated() {
            let event = route.observe(value, at: Double(start + offset), band: band)
            precondition(event == (offset == readings.count - 1 ? expected : nil),
                         "Unexpected approach event at +\(start + offset)s")
        }
    }

    var far = Approach()
    replay(&far, from: 131, [-83, -83, -83, -83, -83, -83], endingWith: .far)

    // Expire once during silence, even without a callback to drive observe.
    var watch = Watch(band: band, now: 0)
    for second in 0...9 {
        _ = watch.observe(second == 0 ? -59 : -83, at: Double(second), background: true)
    }
    precondition(!watch.expire(at: 23.99) && watch.route.zone == .far)
    precondition(watch.expire(at: 24) && watch.route.zone == .unknown)
    precondition(!watch.expire(at: 130) && watch.interruptions == 1)
    precondition(watch.approaches == 0 && watch.departures == 0)

    // Direct near recovery at exactly 15 seconds must forget the old far zone.
    var reset = far
    replay(&reset, from: 151, [-63, -57, -57, -57, -57], endingWith: .near)

    // One spike cannot advance confirmation. The next sustained rise needs
    // four raw readings for three consecutive near medians.
    var spike = far
    replay(&spike, from: 137, [-75, -68, -57, -68, -75])
    precondition(spike.zone == .far)
    replay(&spike, from: 142, [-63, -57, -57, -57], endingWith: .arrived)

    // A -68 median breaks a pending rise but preserves either confirmed zone.
    var interrupted = far
    replay(&interrupted, from: 137, [-63, -57, -68, -68, -68])
    precondition(interrupted.zone == .far)
    replay(&interrupted, from: 142, [-63, -57, -57, -57], endingWith: .arrived)
    replay(&interrupted, from: 146, [-68, -68, -68, -68, -68])
    precondition(interrupted.zone == .near)

    // A five-second pause discards both the window and two near medians,
    // while retaining direction until the new window confirms arrival.
    var paused = far
    replay(&paused, from: 137, [-63, -57, -57])
    replay(&paused, from: 144, [-63, -57, -57, -57, -57], endingWith: .arrived)
}

print("BLE policy checks passed")
