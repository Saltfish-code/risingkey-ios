// cat ios-spike/{VehicleSnapshot,GarageData,HomeStatus}.swift Tests/HomeStatusChecks.swift | swift -
import Foundation

let emptyHome = HomeStatus(snapshot: nil, details: nil, example: false)
let emptyCards = emptyHome.cards(hasParkingPoint: false)
precondition(emptyCards.count == 6 && emptyCards.allSatisfy { $0.value == "暂无数据" && $0.source == nil })
precondition(emptyHome.historicalLock == nil)

let (demoStatus, demoGarage) = try GarageData.load(GarageData.example(now: Date()))
let demoHome = HomeStatus(snapshot: demoStatus, details: demoGarage, example: true)
let demoCards = demoHome.cards(hasParkingPoint: true)
precondition(demoHome.historicalLock == "示例记录 · 已锁")
precondition(demoCards.filter { $0.source == "示例" }.count == 5)
precondition(demoHome.energy == ["65%", "300 km"])
precondition(demoCards[1].value == "全部已关" && !demoCards[1].attention)
precondition(demoCards[2].value.contains("左前 2.52 bar"))
precondition(demoCards[3].value == "暂无数据" && demoCards[3].detail == "上次记录 +28.7 kWh")
precondition(demoCards[4].source == nil && demoCards[4].value == "本机已存停车点")
precondition(demoCards[5].value == "16820.0 km")

let partialInput = #"{"door":{"frontLeftDoorStatus":0},"period":{"bmsPackSocDsp":110,"bmsPackSoc":0,"vehOdo":-1,"frontRightWindowPosition":10,"rearLeftTirePressure":0}}"#
let (partialStatus, partialGarage) = try GarageData.load(Data(partialInput.utf8))
let partialHome = HomeStatus(snapshot: partialStatus, details: partialGarage, example: false)
let partialCards = partialHome.cards(hasParkingPoint: false)
precondition(partialHome.energy == ["0%"] && partialCards[0].source == "文件")
precondition(partialCards[0].value.contains("其余未知") && !partialCards[0].attention)
precondition(partialCards[1].value.contains("未关") && partialCards[1].attention)
precondition(partialCards[2].value == "暂无数据" && partialCards[5].value == "暂无数据")
precondition(emptyHome.energy.isEmpty && emptyHome.updated(asOf: Date()) == "暂无数据")
precondition(demoHome.updated(asOf: .distantPast) == "时间异常")
precondition(demoHome.updated(asOf: Date()) == Date(timeIntervalSince1970: Double(demoGarage.updateTime!) / 1000).formatted())
precondition(partialCards[1].summary == "未关" && partialCards[2].summary == "暂无数据")
precondition(demoCards[3].summary == "有记录")
