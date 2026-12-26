import Foundation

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

    for fragment in ["", "{", "[]", "null", #"{"isOnLine":1,"trips":["#, #"{"period":{}}"#,
                     #"{"trips":[],"charges":null}"#, #"{"trips":[{"distanceKm":0}]}"#,
                     #"{"isOnLine":"99999999999999999999999999"}"#] {
        precondition((try? load(fragment)) == nil)
    }
    print("Vehicle data checks passed")
}
