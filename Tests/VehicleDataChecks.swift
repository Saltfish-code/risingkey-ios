import Foundation

// Fictional offline imports only. No live vehicle connection.
do {
    func load(_ json: String) throws -> (VehicleSnapshot, GarageData) {
        try GarageData.load(Data(json.utf8))
    }

    let (status, garage) = try load("""
    {"isOnLine":1,"updateTime":3000,"lock":{"vehLockingState":2,"eventTime":2000},
     "period":{"bmsPackSocDsp":50,"imcuVehElecRng":200,"vehOdo":123,
       "acInCarTemperature":20,"outsideCarTemperature":0,
       "frontLeftTirePressure":250,"frontLeftWindowPosition":0},
     "door":{"frontLeftDoorStatus":1},"seat":{"flSeatVentLvl":2},"ac":{"acStatus":0},
     "trips":[{"startTimeMs":1000,"endTimeMs":2000,"distanceKm":1.5,"startSoc":40,"endSoc":39}],
     "charges":[{"startTimeMs":2000,"endTimeMs":3000,"addedKwh":2}]}
    """)
    precondition(status.online == true && garage.updateTime == 3000)
    precondition(status.lock?.locked == true && status.lock?.eventTime == 2000)
    precondition(status.period?.summary == "电量 50% · 续航 200 km\n车内 20℃ · 车外 0℃")
    precondition(garage.period?.vehOdo == 123 && garage.period?.frontLeftTirePressure == 250)
    precondition(garage.period?.windows.first == "已关" && garage.door?.values.first == "已开")
    precondition(garage.seat?.values.firstIndex(of: "2 档") == 1 && status.ac?.acStatus == 0)
    precondition(garage.journeys.first?.distanceKm == 1.5 && garage.sessions.first?.addedKwh == 2)
    precondition(garage.journeys.first?.startSoc == 40 && garage.journeys.first?.endSoc == 39)

    let (partial, mixed) = try load("""
    {"isOnLine":"0","updateTime":"3000","lock":{"vehLockingState":"0","eventTime":[]},
     "period":{"bmsPackSocDsp":"101","bmsPackSoc":"0","vehOdo":" 0 ","vehSpeed":false,
       "imcuVehElecRng":null,"outsideCarTemperature":"NaN","acInCarTemperature":"-1"},
     "door":{"frontLeftDoorStatus":"0"},"seat":{"flSeatVentLvl":null},"ac":{"acStatus":9},
     "trips":[null,{},false,{"startTimeMs":1,"endTimeMs":2},
       {"startTimeMs":"1000","endTimeMs":"2000","distanceKm":"0","startSoc":"0","endSoc":101}],
     "charges":[[],{"startTimeMs":1,"endTimeMs":2,"addedKwh":"Infinity"},
       {"startTimeMs":"1","endTimeMs":"2","addedKwh":"0"}]}
    """)
    precondition(partial.online == false && partial.lock?.locked == false)
    precondition(partial.lock?.eventTime == nil && mixed.updateTime == 3000)
    precondition(partial.period?.summary == "电量 0% · 续航 未知\n车内 未知 · 车外 未知")
    precondition(mixed.period?.vehOdo == 0 && mixed.period?.vehSpeed == nil)
    precondition(mixed.door?.values.first == "已关" && mixed.seat?.flSeatVentLvl == nil)
    precondition(partial.ac?.acStatus == nil && mixed.journeys.count == 1)
    precondition(mixed.journeys.first?.startSoc == 0 && mixed.journeys.first?.endSoc == nil)
    precondition(mixed.sessions.count == 1 && mixed.sessions.first?.addedKwh == 0)
    let epoch = Date(timeIntervalSince1970: 0)
    precondition(mixed.recordedDistance(since: epoch, through: epoch) == nil)
    precondition(mixed.recordedDistance(since: epoch, through: epoch.addingTimeInterval(2)) == 0)

    let (missing, empty) = try load(#"{"period":{"vehOdo":"1.25"},"trips":[],"charges":[]}"#)
    precondition(missing.online == nil && empty.period?.vehOdo == 1.25)
    precondition(empty.trips?.isEmpty == true && empty.charges?.isEmpty == true)
    let (invalid, _) = try load(#"{"isConnected":2,"lock":false,"period":{"vehSpeed":0}}"#)
    precondition(invalid.online == nil && invalid.lock == nil)

    // Null and absent fields stay unknown alongside a valid zero.
    let (sparse, readings) = try load("""
    {"isOnLine":null,"lock":null,"period":{"vehOdo":0,"frontLeftWindowPosition":null},
     "door":{"frontLeftDoorStatus":null},"trips":null}
    """)
    precondition(sparse.online == nil && sparse.lock == nil && sparse.ac == nil)
    precondition(readings.updateTime == nil && readings.seat == nil && readings.period?.vehOdo == 0)
    precondition(readings.period?.windows == Array(repeating: "未知", count: 4))
    precondition(readings.door?.values == Array(repeating: "未知", count: 6))
    precondition(readings.trips == nil && readings.charges == nil)
    precondition(readings.recordedDistance(since: epoch, through: epoch) == nil)

    let (_, units) = try load("""
    {"period":{"frontLeftTirePressure":"252","frontRightTirePressure":0,
      "rearLeftTirePressure":1000,"bmsPackVol":400,"bmsPackCrnt":"-12.5"}}
    """)
    precondition(units.period?.pressures == ["2.52 bar", "未知", "未知", "未知"])
    precondition(units.period?.power == 5) // Absolute kW from volts and signed amps.

    let (bad, numbers) = try load("""
    {"isOnLine":"1.5","updateTime":"9223372036854775808","ac":{"acStatus":1},
     "period":{"vehOdo":"12 km","vehSpeed":" ","bmsPackVol":"1e999","bmsPackCrnt":10,
       "imcuVehElecRng":"1,000","outsideCarTemperature":"-Infinity"}}
    """)
    precondition(bad.online == nil && numbers.updateTime == nil && bad.ac?.acStatus == 1)
    precondition(numbers.period?.vehOdo == nil && numbers.period?.vehSpeed == nil)
    precondition(numbers.period?.bmsPackVol == nil && numbers.period?.power == nil)
    precondition(bad.period?.imcuVehElecRng == nil && bad.period?.outsideCarTemperature == nil)

    // A recent file update must not refresh the historical lock event.
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    // A timestamp alone cannot establish lock state. Preserve independent readings.
    for fields in ["", #""vehLockingState":true,"#, #""vehLockingState":2.5,"#,
                   #""vehLockingState":{},"#, #""vehLockingState":99,"#] {
        let lockOnly = #"{"lock":{\#(fields)"eventTime":1800000000}}"#
        precondition((try? load(lockOnly)) == nil)
        let (snapshot, _) = try load("""
        {"isConnected":1,"onLineTime":10,"offLineTime":11,
         "lock":{\(fields)"eventTime":1800000000}}
        """)
        precondition(snapshot.online == false && snapshot.lock?.eventTime == 1_800_000_000)
        precondition(snapshot.lock?.locked == nil)
    }

    // Seconds, exactly at the ten-year cutoff, with a newer file and matching receipt.
    let (stale, _) = try load("""
    {"updateTime":1800000000000,"lock":{"vehLockingState":1,"eventTime":1484424000},
     "submission":{"eventId":"fixture"},"result":{"eventId":"fixture",
     "status":{"controlResult":{"state":true}}}}
    """)
    precondition(stale.receipt == "已匹配，缺执行结果")
    let staleSummary = stale.summary(now: now)
    precondition(staleSummary.contains("历史车锁 · 未锁 · 锁状态时间未知\n"))
    precondition(staleSummary.hasSuffix("实时车锁与把手状态未知"))

    for (eventTime, age) in [
        (1_484_424_001, "5259599 分钟前"),
        (1_799_999_940_001, "不到 1 分钟前"),
        (1_799_999_940_000, "1 分钟前"),
        (1_799_913_600_000, "1440 分钟前"),
        (1_484_424_000_000, "锁状态时间未知"),
        (1_800_000_000_001, "锁状态时间未知")
    ] {
        let (history, _) = try load("""
        {"updateTime":1800000000000,"lock":{"vehLockingState":2,"eventTime":\(eventTime)}}
        """)
        let summary = history.summary(now: now)
        precondition(summary.contains("历史车锁 · 已锁 · \(age)\n"))
        precondition(summary.hasSuffix("实时车锁与把手状态未知"))
    }

    // Check filtered records, including the last allowed millisecond before 2100.
    let (_, edges) = try load("""
    {"trips":[
      {"startTimeMs":1500,"endTimeMs":1501,"distanceKm":0,"startSoc":100,"endSoc":0},
      {"startTimeMs":0,"endTimeMs":1,"distanceKm":1},
      {"startTimeMs":1,"endTimeMs":1,"distanceKm":1},
      {"startTimeMs":2,"endTimeMs":1,"distanceKm":1},
      {"startTimeMs":3,"endTimeMs":4,"distanceKm":-0.01},
      {"startTimeMs":4,"endTimeMs":5,"distanceKm":5000.01},
      {"startTimeMs":5,"endTimeMs":null,"distanceKm":1},
      {"startTimeMs":6,"endTimeMs":7,"distanceKm":"NaN"},
      {"startTimeMs":4102444799999,"endTimeMs":4102444800000,"distanceKm":1},
      {"startTimeMs":2500,"endTimeMs":3000,"distanceKm":"5000","startSoc":-1},
      {"startTimeMs":2000,"endTimeMs":2100,"distanceKm":0.25}],
     "charges":[
      {"startTimeMs":1,"endTimeMs":2,"addedKwh":0},
      {"startTimeMs":-1,"endTimeMs":1,"addedKwh":1},
      {"startTimeMs":2,"endTimeMs":2,"addedKwh":1},
      {"startTimeMs":4,"endTimeMs":3,"addedKwh":1},
      {"startTimeMs":4,"endTimeMs":5,"addedKwh":-0.01},
      {"startTimeMs":5,"endTimeMs":6,"addedKwh":300.01},
      {"startTimeMs":6,"endTimeMs":7,"addedKwh":null},
      {"endTimeMs":8,"addedKwh":1},
      {"startTimeMs":8,"endTimeMs":9},
      {"startTimeMs":4102444799999,"endTimeMs":4102444800000,"addedKwh":1},
      {"startTimeMs":4102444799998,"endTimeMs":4102444799999,"addedKwh":"300"}]}
    """)
    precondition(edges.journeys.map(\.distanceKm) == [5000, 0.25, 0])
    precondition(edges.journeys.first?.startSoc == nil && edges.journeys.first?.endSoc == nil)
    precondition(edges.journeys.last?.startSoc == 100 && edges.journeys.last?.endSoc == 0)
    precondition(edges.sessions.map(\.addedKwh) == [300, 0])
    let firstStart = epoch.addingTimeInterval(1.5)
    let lastStart = epoch.addingTimeInterval(2.5)
    precondition(edges.recordedDistance(since: firstStart, through: firstStart) == 0)
    precondition(edges.recordedDistance(since: firstStart, through: lastStart) == 5000.25)
    precondition(edges.recordedDistance(since: epoch.addingTimeInterval(2.75), through: epoch.addingTimeInterval(3)) == nil)

    for fragment in [#"{"updateTime":3000,"lock":null,"period":{"vehOdo":null}}"#,
                     #"{"charges":[{"startTimeMs":1,"endTimeMs":2,"addedKwh":301}]}"#,
                     "", "{", "[]", "null", #"{"isOnLine":1,"trips":["#, #"{"period":{}}"#,
                     #"{"trips":[],"charges":null}"#, #"{"trips":[{"distanceKm":0}]}"#,
                     #"{"isOnLine":"99999999999999999999999999"}"#] {
        precondition((try? load(fragment)) == nil)
    }
    print("Vehicle data checks passed")
}
