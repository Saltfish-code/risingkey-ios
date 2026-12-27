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

let testID = UUID()
var runA = Capture(mode: .connected, trial: .near)
runA.add(testID, name: nil, rssi: -62, elapsed: 0)
runA.add(testID, name: "private", rssi: -87, elapsed: 0.5)
runA.add(testID, name: nil, rssi: 127, elapsed: 1)
runA.add(testID, name: nil, rssi: -32, elapsed: 20)
runA.seconds = 20
precondition(runA.total == 3 && runA.unnamed == 2)
precondition(runA.buckets[testID]?.samples.count == 1)
precondition(runA.series(testID).hasPrefix("-62,–,"))
precondition(!runA.summary(testID).contains(testID.uuidString))
precondition(!runA.summary(testID).contains("private"))
var site = Visit(rows: [runA])
precondition(site.comparison.contains("待选"))
site.target = testID
var runB = Capture(mode: .disconnected, trial: .near)
runB.seconds = 20
site.rows.append(runB)
precondition(site.comparison.contains("任何广播"))
runB.add(UUID(), name: nil, rssi: -55, elapsed: 1)
site.rows.append(runB)
precondition(site.comparison.contains("A 3 次 / B 0 次"))
var screen = Capture(mode: .connected, trial: .screen)
screen.seconds = 29
site.rows.append(screen)
precondition(site.usable(.connected, .screen) == nil)
screen.seconds = 40
screen.interrupted = true
site.rows.append(screen)
precondition(site.usable(.connected, .screen) == nil)
precondition(site.usable(.unknown, .near) == nil)
print("Coexistence checks passed")

var replayVisit = Visit(target: testID)
for trial in [Trial.near, .middle, .screen] {
    var row = Capture(mode: .connected, trial: trial)
    row.seconds = trial == .screen ? 45 : 20
    for t in 0..<row.seconds {
        let value = trial == .near || (trial == .screen && t >= 20) ? -50 : -80
        row.add(testID, name: nil, rssi: value, elapsed: Double(t))
    }
    replayVisit.rows.append(row)
}
precondition(replayVisit.replay(.connected).contains("由远到近"))
precondition(!replayVisit.replay(.disconnected).contains("由远到近"))
print("Visit replay checks passed")

precondition(replayVisit.thresholds(.disconnected) == nil)
var live = Watch(band: band, now: 0)
func watchBlock(_ start: Int, _ value: Int) {
    for i in start..<(start + 7) { _ = live.observe(value, at: Double(i), background: true) }
}
watchBlock(0, -80)
watchBlock(7, -50)
precondition(live.approaches == 1 && live.departures == 0 && live.backgroundCount == 14)
watchBlock(14, -80)
watchBlock(21, -50)
precondition(live.approaches == 1 && live.departures == 1)
precondition(live.expire(at: 42) && live.lastSignal == nil && live.interruptions == 1)
precondition(!live.expire(at: 43))
watchBlock(50, -50)
precondition(live.approaches == 1)
for reason in [Watch.Hold.cabin, .parked, .manual] {
    live.suspend(reason)
    let count = live.received
    watchBlock(60, -80)
    precondition(live.received == count && live.lastSignal == nil)
    live.suspend(.normal)
}
watchBlock(80, -80)
watchBlock(87, -50)
precondition(live.approaches == 2)
precondition(live.observe(127, at: 94, background: false) == nil && live.lastSignal == -50)
print("Watch checks passed")

var anomaly = Capture(mode: .unknown, trial: .screen)
anomaly.seconds = 90
anomaly.wallSeconds = 121
precondition(!anomaly.usable && anomaly.diagnostic.contains("121s"))
precondition(anomaly.diagnostic.contains("[0,0,0,0,0,0]"))
for t in 0..<19 { anomaly.add(testID, name: nil, rssi: -50, elapsed: Double(t)) }
precondition(!anomaly.usable && anomaly.missingSegments)
for t in 19..<90 { anomaly.add(testID, name: nil, rssi: -50, elapsed: Double(t)) }
precondition(anomaly.usable)
anomaly.seconds = 120
anomaly.add(testID, name: nil, rssi: -50, elapsed: 105)
precondition(!anomaly.usable && anomaly.total == 91)
anomaly.add(testID, name: nil, rssi: -50, elapsed: 90)
precondition(anomaly.usable && anomaly.diagnostic.contains("[15,15,15,15,15,15,1,1]"))
anomaly.add(testID, name: nil, rssi: -50, elapsed: Double(Capture.lockLimit))
precondition(anomaly.total == 92)
var silent = Capture(mode: .unknown, trial: .screen)
silent.seconds = 90
precondition(Visit(rows: [anomaly,silent]).usable(.unknown,.screen) == nil)
print("Screen regression checks passed")

var timingCheck = Capture(mode: .unknown, trial: .screen)
timingCheck.seconds = 150
precondition(timingCheck.lastCallback == nil && !timingCheck.usable)
for t in 0..<198 { timingCheck.add(testID, name: nil, rssi: -78, elapsed: Double(t)/40) }
precondition(timingCheck.total == 198 && timingCheck.lastCallback! < 5)
precondition(timingCheck.missingSegments && !timingCheck.usable)
timingCheck.add(testID, name: nil, rssi: -80, elapsed: 148)
precondition(timingCheck.largestGap > 143 && !timingCheck.usable)
print("Callback timing checks passed")

var filteredRow = Capture(mode: .unknown, trial: .screen)
filteredRow.seconds = 237
filteredRow.filtered = true
filteredRow.filterCount = 2
for t in stride(from: 0, to: 237, by: 5) {
    filteredRow.add(testID, name: nil, rssi: -62, elapsed: Double(t), hasService: true)
    filteredRow.markExecution(Double(t))
}
precondition(filteredRow.lastCallback == 235 && filteredRow.lastPulse == 235)
precondition(filteredRow.withService == 48 && filteredRow.buckets[testID]?.serviceSeen == true)
precondition(filteredRow.pulse[15] == 3 && filteredRow.usable)
precondition(Visit(rows: [filteredRow]).usable(.unknown, .screen) == nil)
precondition(Visit(rows: [anomaly, filteredRow]).usable(.unknown,.screen)?.total == 92)
filteredRow.markExecution(300)
precondition(filteredRow.lastPulse == 235)
precondition(filteredRow.diagnostic.contains("235s"))
print("Service scan diagnostic checks passed")

precondition(ParkingPolicy.reliable(age: 1, error: 10))
precondition(!ParkingPolicy.reliable(age: 21, error: 5))
precondition(!ParkingPolicy.reliable(age: 0, error: -1))
precondition(!ParkingPolicy.reliable(age: 0, error: 66))
precondition(ParkingPolicy.area(distance: 90, error: 60) == .inside)
precondition(ParkingPolicy.area(distance: 155, error: 20) == .uncertain)
precondition(ParkingPolicy.area(distance: 230, error: 30) == .outside)
for i in 0...63 {
    let allowed = ParkingPolicy.shouldRestart(enabled: i&1 != 0, running: i&2 != 0,
        paused: i&4 != 0, testing: i&8 != 0, inside: i&16 != 0, elapsed: i&32 != 0 ? 45 : 44)
    precondition(allowed == (i == 51))
}
var gps = LocationCounts()
gps.record(at: 0, good: false, area: .inside)
gps.record(at: 15, good: true, area: .outside)
gps.record(at: 299, good: true, area: .inside)
gps.record(at: 300, good: true, area: .inside)
precondition(gps.fixes == 3 && gps.accurate == 2 && gps.near == 1 && gps.far == 1)
precondition(gps.bins[1] == 1 && gps.bins[19] == 1)
print("Parking policy checks passed")

var pairedTrial = Capture(mode: .unknown, trial: .screen)
pairedTrial.paired = true
pairedTrial.seconds = 45
for second in 0..<45 { pairedTrial.add(testID, name: nil, rssi: -61, elapsed: Double(second)) }
precondition(pairedTrial.usable && Visit(rows: [pairedTrial]).usable(.unknown, .screen) == nil)
precondition(pairedTrial.diagnostic.contains("定位更新"))
print("Location comparison checks passed")

var garageTail = Capture(mode: .unknown, trial: .screen)
garageTail.seconds = 166
garageTail.add(testID, name: nil, rssi: -69, elapsed: 0.2)
garageTail.add(testID, name: nil, rssi: -85, elapsed: 152.4)
for _ in 0..<55 { garageTail.add(testID, name: nil, rssi: -62, elapsed: 166.4) }
precondition(garageTail.diagnostic.contains("[1,0,0,0,0,0,0,0,0,0,1,55]"))
precondition(garageTail.series(testID).hasSuffix(",-62"))
precondition(garageTail.summary(testID).contains("恢复 +152s（缺 151 秒）"))
precondition(!garageTail.usable)
print("Garage timeline checks passed")

do {
let roadReference = RoadTrial(target: testID, band: RoadTrial.garageBand(), calibrated: false)
var sparse = Capture(mode: .unknown, trial: .screen)
sparse.seconds = 166
for (t, value) in [(0,-69), (152,-85), (155,-68), (164,-59), (165,-62)] {
    sparse.add(testID, name: nil, rssi: value, elapsed: Double(t))
}
precondition(roadReference.verdict(sparse).contains("未触发模拟"))
precondition(roadReference.verdict(sparse).contains("重置方向"))
var route = Capture(mode: .unknown, trial: .screen)
route.seconds = 60
route.road = roadReference
for t in 0..<60 {
    route.add(testID, name: nil, rssi: (10..<48).contains(t) ? -62 : -87, elapsed: Double(t))
}
precondition(roadReference.verdict(route).contains("模拟解锁候选"))
precondition(roadReference.verdict(route).contains("模拟落锁候选"))
precondition(Visit(rows: [route]).usable(.unknown, .screen) == nil)
precondition(!roadReference.report(route).contains(testID.uuidString))
route.interrupted = true
precondition(!roadReference.verdict(route).contains("候选"))
print("R7 automatic road trial checks passed")
}

do {
    var test = RoadTrial(target: testID, band: RoadTrial.garageBand(), calibrated: false)
    test.context = "另一车库 · 口袋"
    var sample = Capture(mode: .unknown, trial: .screen)
    sample.seconds = 145
    // BLE-FIELD-DATA-2026-12-26：直接回放秒格，+10…+130 共 121 秒无样本。
    var detector = Approach()
    var times: [Int] = []
    var events: [Approach.Event] = []
    for (start, readings) in [(0, [-59,-77,-71,-69,-74,-82,-79,-86,-82,-82]),
                              (131, [-83,-94,-81,-78,-82,-84,-75,-68,-68,-72,-83,-63,-57,-58,-64])] {
        for (offset, rssi) in readings.enumerated() {
            let second = start + offset
            if let event = detector.observe(rssi, at: Double(second), band: test.band) {
                times.append(second)
                events.append(event)
            }
            if second == 131 { precondition(detector.zone == .unknown) }
            sample.add(testID, name: nil, rssi: rssi, elapsed: Double(start + offset) + 0.2)
            test.receive(testID, rssi: rssi, elapsed: Double(start + offset) + 0.2)
        }
    }
    precondition(times == [5, 136, 145])
    precondition(events == [.far, .far, .arrived])
    precondition(test.live.events.count == 1 && test.live.events.first?.time == 145.2)
    test.foregroundAt = 145.4
    precondition(test.liveSummary(sample).contains("临近切换"))
    precondition(test.verdict(sample).contains("+145s 模拟解锁候选"))
    precondition(!test.verdict(sample).contains("模拟落锁候选"))
    let variants = test.thresholdComparison(sample).components(separatedBy: "\n")
    precondition(variants.count == 2 && variants.allSatisfy { $0.contains("+131s 中断后重置方向") })
    precondition(variants[0].contains("-3 dB") && variants[0].contains("+145s 模拟解锁候选"))
    precondition(variants[1].contains("+3 dB") && variants[1].contains("未触发模拟"))
    var incomplete = sample
    incomplete.interrupted = true
    precondition(test.thresholdComparison(incomplete).isEmpty)
    precondition(test.live.events.count == 1)
    precondition(test.report(sample).contains("未核实"))
    test.doors = .touch
    precondition(test.report(sample).contains("另一车库 · 口袋"))
    precondition(test.report(sample).contains("靠近未弹出，触碰可解锁"))
    precondition(!test.report(sample).contains(testID.uuidString))
    print("Garage return and independent door outcome checks passed")
}

do {
    let band = RoadTrial.garageBand()
    var live = RoadTrial(target: testID, band: band, calibrated: false)
    for i in 0..<10 { live.receive(testID, rssi: -86, elapsed: Double(i)) }
    for i in 10..<20 { live.receive(UUID(), rssi: -51, elapsed: Double(i)) }
    for i in 30..<40 { live.receive(testID, rssi: -55, elapsed: Double(i)) }
    precondition(live.live.events.isEmpty)
    for i in 40..<55 { live.receive(testID, rssi: -85, elapsed: Double(i)) }
    precondition(live.live.events.count == 1 && live.live.events[0].title == "模拟落锁候选")
    live.foregroundAt = 55
    for i in 80..<100 { live.receive(testID, rssi: -53, elapsed: Double(i)) }
    precondition(live.live.events.count == 1)
    print("Background signal isolation checks passed")
}

do {
    let sample = #"{"isOnLine":0,"isConnected":1,"lock":{"vehLockingState":2,"eventTime":1798000000000},"submission":{"eventId":"hidden"},"result":{"eventId":"other","status":{"controlResult":{"state":1}}}}"#
    let snapshot = try VehicleSnapshot.read(Data(sample.utf8))
    let summary = snapshot.summary(now: Date(timeIntervalSince1970: 1798000960))
    precondition(snapshot.online == false && snapshot.lock?.locked == true)
    precondition(summary.contains("16 分钟前") && summary.contains("不匹配") && !summary.contains("hidden"))
    let matched = try VehicleSnapshot.read(Data(sample.replacingOccurrences(of: "other", with: "hidden").utf8))
    precondition(matched.receipt.contains("含义待验证"))
    precondition(VehicleSnapshot.Lock(vehLockingState: 99, eventTime: nil).locked == nil)
    precondition(VehicleSnapshot.Lock(vehLockingState: 0, eventTime: nil).locked == false)
    precondition((try? VehicleSnapshot.read(Data("{}".utf8))) == nil)
    print("Read-only vehicle and receipt checks passed")
}

do {
    let period = VehicleSnapshot.Period(bmsPackSocDsp: 70, bmsPackSoc: 60, imcuVehElecRng: 349.8,
                                        acInCarTemperature: -1, outsideCarTemperature: 255)
    precondition(period.summary.contains("70%") && period.summary.contains("350 km"))
    precondition(period.summary.contains("车内 未知 · 车外 未知"))
    print("Energy and temperature snapshot checks passed")
}

do {
    let now = Date(timeIntervalSince1970: 1789000000)
    let (status, data) = try GarageData.load(GarageData.example(now: now))
    precondition(status.lock?.locked == true && status.online == false)
    precondition(data.journeys.isEmpty && data.sessions.first?.addedKwh == 28.7)
    let (_, history) = try GarageData.load(Data(#"{"trips":[{"startTimeMs":1000,"endTimeMs":1801000,"distanceKm":26.5,"energyKwh":4.2},{"startTimeMs":1,"endTimeMs":900,"distanceKm":0,"energyKwh":-1}]}"#.utf8))
    precondition(history.journeys.count == 2 && history.journeys.first?.averageSpeedKmh == 53)
    precondition(history.journeys.first?.energyKwh == 4.2 && history.journeys.last?.energyKwh == nil)
    precondition(history.distance(since: Date(timeIntervalSince1970: 1), through: now) == 26.5)
    precondition(data.period?.windows == ["已关","已关","已关","已关"])
    let partial = #"{"period":{"frontLeftWindowPosition":4,"frontRightWindowPosition":24,"rearLeftWindowPosition":-1,"frontLeftTirePressure":0},"seat":{"frSeatVentLvl":9},"trips":[{"startTimeMs":99,"endTimeMs":3,"distanceKm":5}]}"#
    let (_, invalid) = try GarageData.load(Data(partial.utf8))
    precondition(invalid.period?.windows == ["通风","已开","未知","未知"])
    precondition(invalid.seat?.values.last == "未知" && invalid.journeys.isEmpty)
    precondition(invalid.period?.pressures.first == "未知")
    precondition((try? GarageData.load(Data(repeating: 0, count: 65537))) == nil)
    print("Garage data and trip checks passed")
}

do {
    precondition(LoginStage.validPhone(String(repeating: "0", count: 11)))
    precondition(!LoginStage.validPhone(String(repeating: "0", count: 12)))
    precondition(!LoginStage.idle.canLogin(code: "1"))
    precondition(LoginStage.codeSent.canLogin(code: "1"))
    precondition(!LoginStage.codeSent.canLogin(code: ""))
    precondition(!LoginStage.codeSent.canLogin(code: "a"))
    precondition(!LoginStage.awaitingExchange.canLogin(code: "1"))
    precondition(!LoginStage.ready.canLogin(code: "1"))
    precondition([60.0, 59.1, 0.1, 0, -5].map(LoginStage.remaining) == [60, 60, 1, 0, 0])

    func reply(_ payload: String, status: Int = 200) -> LoginReply? {
        LoginReply(status: status, body: "{\"data\":\(payload)}")
    }
    precondition(reply(#"{"isSend":true}"#)?.sent == true)
    precondition(reply(#"{"isSend":"TRUE"}"#)?.sent == true)
    precondition(reply(#"{"isSend":1}"#)?.sent == false)
    precondition(reply(#"{"isSend":false}"#)?.sent == false)
    precondition(reply(#"{"isSend":true}"#, status: 403) == nil)
    precondition(reply("invalid") == nil)
    precondition(reply(#"{"token":" ","accessToken":"fallback"}"#)?.credential == "fallback")
    precondition(reply(#"{"token":"first","accessToken":"second"}"#)?.credential == "first")
    precondition(reply(#"{"loginData":{"token":"nested"}}"#)?.credential == "nested")
    precondition(reply(#"{"loginData":{"token":" ","accessToken":"alternate"}}"#)?.credential == "alternate")
    precondition(reply(#"{"loginData":{"token":"nested"},"token":"direct"}"#)?.credential == "direct")
    precondition(reply(#"{"loginData":{"token":" "}}"#)?.credential == nil)
    precondition(reply(#"{"swapToken":""}"#)?.string("swapToken") == nil)
    precondition(reply(#""{\"keyId\":\"a\"}""#)?.string("keyId") == "a")
    let payload = #"{"kr":{"keyId":"a","vin":"V"},"ks":"00000000000000000000000000000000","krHex":"ab"}"#
    precondition(reply(payload)?.keyMaterial(id: "a", vin: "V") != nil)
    precondition(reply(payload)?.keyMaterial(id: "b", vin: "V") == nil)
    precondition(reply(payload)?.keyMaterial(id: "a", vin: "W") == nil)
    precondition(reply(payload, status: 500) == nil)
}
