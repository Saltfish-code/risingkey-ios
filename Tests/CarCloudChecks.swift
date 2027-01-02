import Foundation

@main
struct CarCloudChecks {
    static func main() {
        var count = 0
        func check(_ condition: Bool, _ message: String = "", line: UInt = #line) {
            precondition(condition, "车控云端检查失败 \(message)", line: line)
            count += 1
        }

        // MARK: 文本脱敏

        check(CarTextScrub.scrubbed(nil) == "")
        check(CarTextScrub.scrubbed("  车辆未在线 ") == "车辆未在线")
        check(CarTextScrub.scrubbed(String(repeating: "长", count: 61)) == "服务返回失败", "too long")
        check(CarTextScrub.scrubbed("token 0123456789abcdefXYZ") == "服务返回失败", "long alnum run")
        check(CarTextScrub.scrubbed("错误码 22002") == "错误码 22002", "short stays")

        // MARK: 云端命令候选表

        check(CloudCommandTable.commandType(for: .lock(locked: true)) == "lock")
        check(CloudCommandTable.commandType(for: .climatePower(on: true)) == "acSwitch")
        check(CloudCommandTable.commandType(for: .climateTarget(celsius: 22)) == "acTarget")
        check(CloudCommandTable.commandType(for: .rearDefrost(on: true)) == "acHtdRrWnd")
        check(CloudCommandTable.commandType(for: .seatHeat(seat: .driver, level: 1)) == "seatHeating")
        check(CloudCommandTable.commandType(for: .seatVent(seat: .driver, level: 1)) == "seatVent")
        check(CloudCommandTable.commandType(for: .windows(action: .vent, targets: [.frontLeft])) == "window")
        check(CloudCommandTable.commandType(for: .trunkOpen) == "silentUnlck")
        check(CloudCommandTable.commandType(for: .seek(start: true, seconds: 3)) == "seek")
        check(CloudCommandTable.commandType(for: .sunShade(open: true)) == "sunShade")
        check(CloudCommandTable.commandType(for: .frontDefrost(on: true)) == nil, "front defrost unverified")
        check(CloudCommandTable.candidates(for: .frontDefrost(on: true)).isEmpty)
        check(CloudCommandTable.candidates(for: .climateTarget(celsius: 22.3)).isEmpty, "invalid has no candidates")

        let acOn = CloudCommandTable.candidates(for: .climatePower(on: true))
        check(acOn.count == 3)
        check(acOn[0].application["rmtACSwitchState"] == .int(2))
        check(acOn[1].application["ACOnOffDspCmd"] == .int(2))
        check(CloudCommandTable.candidates(for: .climatePower(on: false))[0].application["rmtACSwitchState"] == .int(0))

        let target = CloudCommandTable.candidates(for: .climateTarget(celsius: 22.5))
        check(target.count == 3)
        check(target[0].application["rmtACTargetTemp"] == .int(23), "rounded int first (official A)")
        check(target[1].application["rmtACTargetTemp"] == .double(22.5), "double fallback")
        check(target[2].application["rmtACTargetTemp"] == .string("22.5"), "string fallback")

        let heat = CloudCommandTable.candidates(for: .seatHeat(seat: .driver, level: 2))
        check(heat[0].application["seatHeatingLevel"] == .int(2), "official A field")
        check(heat[0].application["seatHeatingTypes"] == .array([.int(1)]), "seat id array (official A)")
        let heatOff = CloudCommandTable.candidates(for: .seatHeat(seat: .driver, level: 0))
        check(heatOff[0].application["seatHeatingLevel"] == .int(4), "level 4 = off (official A)")
        let ventPassenger = CloudCommandTable.candidates(for: .seatVent(seat: .passenger, level: 1))
        check(ventPassenger[0].application["seatVentLevel"] == .int(1), "official A field")
        check(ventPassenger[0].application["seatVentTypes"] == .array([.int(2)]), "seat id array (official A)")
        check(ventPassenger.first(where: { $0.application["SeatVentLevel"] == .int(1) && $0.application["SeatVentTypes"] == .array([.int(2)]) }) != nil, "legacy SeatVentLevel/Types candidate kept")
        check(ventPassenger.first(where: { $0.application["SeatVentLvl"] == .int(1) }) != nil, "legacy state-name candidate kept")
        check(heat.first(where: { $0.application["level"] == .int(2) && $0.application["seats"] == .array([.int(1)]) }) != nil, "legacy level/seats candidate kept")

        let ventAll = CloudCommandTable.candidates(for: .windows(action: .vent, targets: Set(CarWindow.allCases)))
        check(ventAll.count == 2, "all-windows candidates count")
        check(ventAll[0].application["vehWindowSwitchState"] == .int(3), "official A whole-vehicle first")
        check(ventAll[1].application["windowAction"] == .int(3), "legacy fallback kept")
        let closeRearLeft = CloudCommandTable.candidates(for: .windows(action: .close, targets: [.rearLeft]))
        check(closeRearLeft.isEmpty, "partial window rejected by validation")
        let ventPartial = CloudCommandTable.candidates(for: .windows(action: .vent, targets: [.frontLeft, .rearRight]))
        check(ventPartial.isEmpty, "partial window vent rejected by validation")

        check(CloudCommandTable.candidates(for: .trunkOpen)[0].application["ldspcSilentUnlckReq"] == .int(15))
        check(CloudCommandTable.candidates(for: .sunShade(open: true))[0].application["rmtSsdCtrlReq"] == .int(100))
        check(CloudCommandTable.candidates(for: .sunShade(open: false))[0].application["rmtSsdCtrlReq"] == .int(0))
        let seek = CloudCommandTable.candidates(for: .seek(start: true, seconds: 5))
        check(seek[0].application["flashLightAndWhistle"] == .int(1), "official A start")
        check(seek[0].application["duration"] == .int(5), "keep requested seconds for probe")
        let seekStop = CloudCommandTable.candidates(for: .seek(start: false, seconds: 0))
        check(seekStop[0].application["flashLightAndWhistle"] == .int(0), "official A stop")
        check(seekStop[0].application["duration"] == .int(30), "official stop duration=30")
        check(seekStop.last?.application == ["start": .int(0)], "stop-only candidate kept")
        let unlock = CloudCommandTable.candidates(for: .lock(locked: false))
        check(unlock[0].application["vehLockSwitchState"] == .int(2), "unlock first (official state machine inference)")
        check(unlock[1].application["vehLockSwitchState"] == .int(1), "reverse fallback")
        check(unlock.last?.application["vehLockSwitchState"] == .bool(false), "bool fallback kept")
        let lock = CloudCommandTable.candidates(for: .lock(locked: true))
        check(lock[0].application["vehLockSwitchState"] == .int(1), "lock first (official state machine inference)")
        check(lock[1].application["vehLockSwitchState"] == .int(2), "reverse fallback")
        check(lock.last?.application["vehLockSwitchState"] == .bool(true), "bool fallback kept")

        // MARK: 已确认档位与解析器

        final class MemoryProfiles: CommandProfileStoring {
            var map: [String: ConfirmedCommandProfile] = [:]
            func profile(forContractType type: String) -> ConfirmedCommandProfile? { map[type] }
            func save(_ profile: ConfirmedCommandProfile) { map[profile.contractType] = profile }
            func removeAll() { map.removeAll() }
        }
        let profiles = MemoryProfiles()
        let resolver = CloudCommandResolver(store: profiles)
        check(resolver.resolve(.climatePower(on: true)) == nil, "no profile -> nil")
        profiles.save(ConfirmedCommandProfile(contractType: "climate.setPower", commandType: "acSwitch",
                                              candidateIndex: 1, confirmedAt: Date(), note: "test"))
        let resolved = resolver.resolve(.climatePower(on: true))
        check(resolved?.commandType == "acSwitch")
        check(resolved?.application == acOn[1].application)
        check(resolved?.label == "空调开启")
        check(resolver.resolve(.climatePower(on: false)) != nil, "same contract type shares profile")
        profiles.save(ConfirmedCommandProfile(contractType: "lock", commandType: "acSwitch",
                                              candidateIndex: 0, confirmedAt: Date(), note: "wrong type"))
        check(resolver.resolve(.lock(locked: true)) == nil, "commandType mismatch")
        profiles.save(ConfirmedCommandProfile(contractType: "lock", commandType: "lock",
                                              candidateIndex: 99, confirmedAt: Date(), note: "out of range"))
        check(resolver.resolve(.lock(locked: true)) == nil, "index out of range")
        if let probe = CloudCommandResolver.probe(.climatePower(on: true), candidateIndex: 0) {
            check(probe.type == "acSwitch")
            check(probe.candidate.application["rmtACSwitchState"] == .int(2))
        } else {
            check(false, "probe lookup")
        }
        check(CloudCommandResolver.probe(.frontDefrost(on: true), candidateIndex: 0) == nil)

        // MARK: 已确认档位版本化迁移（v1 数组 -> v2 版本化结构）

        let suiteName = "CarCloudChecks.CommandProfile.\(UUID().uuidString)"
        if let suite = UserDefaults(suiteName: suiteName) {
            suite.removePersistentDomain(forName: suiteName)
            defer { suite.removePersistentDomain(forName: suiteName) }

            let v1Key = "car.commandProfiles.v1"
            let v2Key = "car.commandProfiles.v2"
            let legacyProfiles = [
                ConfirmedCommandProfile(contractType: "climate.setPower", commandType: "acSwitch",
                                        candidateIndex: 0, confirmedAt: Date(timeIntervalSince1970: 1), note: "legacy")
            ]
            let legacyData = try! JSONEncoder().encode(legacyProfiles)
            suite.set(legacyData, forKey: v1Key)

            let migratedStore = UserDefaultsCommandProfileStore(defaults: suite)
            check(migratedStore.profile(forContractType: "climate.setPower") == nil, "v1 array ignored after migration")
            check(suite.data(forKey: v1Key) == nil, "v1 key cleared on init/load")

            let migratedResolver = CloudCommandResolver(store: migratedStore)
            check(migratedResolver.resolve(.climatePower(on: true)) == nil, "legacy v1 profile must not resolve")

            let freshProfile = ConfirmedCommandProfile(contractType: "climate.setPower", commandType: "acSwitch",
                                                       candidateIndex: 1, confirmedAt: Date(timeIntervalSince1970: 2), note: "v2")
            migratedStore.save(freshProfile)
            let reloadedStore = UserDefaultsCommandProfileStore(defaults: suite)
            let reloaded = reloadedStore.profile(forContractType: "climate.setPower")
            check(reloaded?.candidateIndex == 1, "v2 profile round trip")
            check(reloaded?.commandType == "acSwitch")
            check(reloaded?.note == "v2")

            let badVersion = #"{"version":999,"profiles":[]}"#.data(using: .utf8)!
            suite.set(badVersion, forKey: v2Key)
            let badStore = UserDefaultsCommandProfileStore(defaults: suite)
            check(badStore.profile(forContractType: "climate.setPower") == nil, "unknown version returns nil")
            check(suite.data(forKey: v1Key) == nil, "v1 key still cleared")

            // v1 data present but v2 is bad version: must not resolve
            suite.set(legacyData, forKey: v1Key)
            suite.set(badVersion, forKey: v2Key)
            let badStore2 = UserDefaultsCommandProfileStore(defaults: suite)
            check(CloudCommandResolver(store: badStore2).resolve(.climatePower(on: true)) == nil, "bad v2 + legacy v1 must not resolve")
            check(suite.data(forKey: v1Key) == nil, "legacy v1 cleared when bad v2 present")
        }

        // MARK: 回执解析与分类

        let resultJSON = CarJSON.parse(#"{"clientId":"c","eventId":"e","application":"acSwitch","status":{"controlResult":{"state":0,"message":"ok","extendMessage":""},"identifyCode":1,"isOnline":{"state":1},"constraint":{"state":2}},"unionStates":[1,2]}"#)
        if let summary = CommandResultParser.summarize(data: resultJSON ?? .null, clientId: "c", eventId: "e") {
            check(summary.clientIdMatches && summary.eventIdMatches)
            check(summary.controlState == 0)
            check(summary.controlMessage == "ok")
            check(summary.identifyCode == 1)
            check(summary.isOnlineState == 1)
            check(summary.constraintState == 2)
            check(summary.unionStates == [1, 2])
            check(summary.hasControlResult)
            check(summary.displaySummary.contains("controlResult.state=0"))
            check(summary.displaySummary.contains("消息=ok"))
            let conservative = CommandResultClassifier()
            check(conservative.classify(summary) == .unknown(detail: summary.displaySummary), "unknown code stays unknown")
            var classifier = CommandResultClassifier()
            classifier.successStates = [0]
            check(classifier.classify(summary) == .confirmed(detail: summary.displaySummary))
            classifier.successStates = []
            classifier.failureStates = [0]
            let failed = classifier.classify(summary)
            if case .failed(let error) = failed {
                check(error.code == "COMMAND_REJECTED" && error.message == "ok" && !error.retryable)
            } else {
                check(false, "failure mapping")
            }
            classifier.failureStates = []
            classifier.pendingIdentifyCodes = [1]
            check(classifier.classify(summary) == .pending, "pending identify code")
        } else {
            check(false, "summary parse")
        }
        if let mismatch = CommandResultParser.summarize(data: resultJSON ?? .null, clientId: "other", eventId: "e") {
            check(!mismatch.clientIdMatches)
            if case .unknown = CommandResultClassifier().classify(mismatch) { check(true) } else { check(false, "mismatch -> unknown") }
        } else {
            check(false, "mismatch summary")
        }
        let pendingJSON = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{}}"#)
        if let pending = CommandResultParser.summarize(data: pendingJSON ?? .null, clientId: "c", eventId: "e") {
            check(!pending.hasControlResult)
            check(CommandResultClassifier().classify(pending) == .pending, "no controlResult yet = pending")
        }
        check(CommandResultParser.summarize(data: .null, clientId: "c", eventId: "e") == nil)
        let longMessage = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":0,"message":"AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"}}}"#)
        if let scrubbed = CommandResultParser.summarize(data: longMessage ?? .null, clientId: "c", eventId: "e") {
            check(scrubbed.controlMessage == "服务返回失败", "long alnum message scrubbed")
        }

        // MARK: 数字 eventId 受理与回执（0.99 实车：eventId 为数字）

        let numericReceipt = CarJSON.parse(#"{"clientId":"c","eventId":1798862944946,"status":{"controlResult":{"state":0,"message":"ok"}}}"#)
        if let summary = CommandResultParser.summarize(data: numericReceipt ?? .null, clientId: "c", eventId: "1798862944946") {
            check(summary.clientIdMatches && summary.eventIdMatches, "numeric eventId receipt matches string request id")
            check(summary.controlState == 0, "numeric eventId receipt controlState")
            check(summary.hasControlResult, "numeric eventId receipt hasControlResult")
        } else {
            check(false, "numeric eventId receipt summary parse")
        }
        let stringReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"1798862944946","status":{"controlResult":{"state":0,"message":"ok"}}}"#)
        if let summary = CommandResultParser.summarize(data: stringReceipt ?? .null, clientId: "c", eventId: "1798862944946") {
            check(summary.clientIdMatches && summary.eventIdMatches, "string eventId receipt matches string request id")
            check(summary.controlState == 0 && summary.hasControlResult)
        } else {
            check(false, "string eventId receipt summary parse")
        }
        let blankReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"   ","status":{"controlResult":{"state":0}}}"#)
        if let summary = CommandResultParser.summarize(data: blankReceipt ?? .null, clientId: "c", eventId: "   ") {
            check(summary.clientIdMatches, "blank eventId clientId")
            check(!summary.eventIdMatches, "blank eventId must not match")
        } else {
            check(false, "blank eventId receipt summary parse")
        }
        let blankRequestReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"   ","status":{"controlResult":{"state":0}}}"#)
        if let summary = CommandResultParser.summarize(data: blankRequestReceipt ?? .null, clientId: "c", eventId: "") {
            check(!summary.eventIdMatches, "blank/empty eventId never matches empty request id")
        } else {
            check(false, "blank request eventId summary parse")
        }

        check(CarJSON.int(1798862944946).receiptEventIdText == "1798862944946", "int receiptEventIdText")
        check(CarJSON.double(1798862944946.0).receiptEventIdText == "1798862944946", "integral double receiptEventIdText")
        check(CarJSON.double(1798862944946.5).receiptEventIdText == nil, "fractional double receiptEventIdText")
        check(CarJSON.double(.nan).receiptEventIdText == nil, "nan double receiptEventIdText")
        check(CarJSON.double(.infinity).receiptEventIdText == nil, "infinity double receiptEventIdText")
        check(CarJSON.double(1e30).receiptEventIdText == nil, "overflow double receiptEventIdText")
        check(CarJSON.string(" 1798862944946 ").receiptEventIdText == "1798862944946", "padded string receiptEventIdText")
        check(CarJSON.string("   ").receiptEventIdText == nil, "blank string receiptEventIdText")
        check(CarJSON.string("").receiptEventIdText == nil, "empty string receiptEventIdText")
        check(CarJSON.null.receiptEventIdText == nil, "null receiptEventIdText")
        check(CarJSON.array([]).receiptEventIdText == nil, "array receiptEventIdText")
        check(CarJSON.object([:]).receiptEventIdText == nil, "object receiptEventIdText")
        check(CarJSON.bool(true).receiptEventIdText == nil, "bool receiptEventIdText")
        check(CarJSON.parse(#"{"eventId":1798862996847}"#)?.objectValue?["eventId"]?.receiptEventIdText == "1798862996847", "parsed numeric eventId")
        check(CarJSON.parse(#"{"eventId":"  "}"#)?.objectValue?["eventId"]?.receiptEventIdText == nil, "parsed blank eventId")
        check(CarJSON.parse(#"{"eventId":null}"#)?.objectValue?["eventId"]?.receiptEventIdText == nil, "parsed null eventId")

        // MARK: 0.102 回执分类：verifiedCloud 与 pending/失败判断

        let verified = CommandResultClassifier.verifiedCloud()
        check(verified.successStates == [0], "verified success state 0")
        check(verified.failureStates == [4], "verified failure state 4")
        check(verified.pendingControlStates == [-1, 1], "verified pending states -1/1")

        let okReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":0,"message":"ok"}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: okReceipt, clientId: "c", eventId: "e") {
            check(CommandResultClassifier().classify(summary) == .unknown(detail: summary.displaySummary), "default classifier state 0 stays unknown")
            check(verified.classify(summary) == .confirmed(detail: summary.displaySummary), "verified state 0 confirmed")
            check(!summary.isPendingControlResult, "state 0 not pending")
            check(!summary.isFailureControlResult, "state 0 not failure")
            check(summary.failureMessage == "ok", "state 0 failureMessage falls back to message")
        } else {
            check(false, "state 0 receipt summary")
        }

        let minusOneReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":-1,"message":"准备执行"}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: minusOneReceipt, clientId: "c", eventId: "e") {
            check(summary.isPendingControlResult, "state -1 pending property")
            check(!summary.isFailureControlResult, "state -1 not failure")
            check(verified.classify(summary) == .pending, "verified state -1 pending")
            check(CommandResultClassifier().classify(summary) == .pending, "default state -1 pending")
        } else {
            check(false, "state -1 receipt summary")
        }

        let executingReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":1,"message":"执行中"}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: executingReceipt, clientId: "c", eventId: "e") {
            check(summary.isPendingControlResult, "state 1 pending property")
            check(!summary.isFailureControlResult, "state 1 not failure")
            check(verified.classify(summary) == .pending, "verified state 1 pending")
            check(CommandResultClassifier().classify(summary) == .pending, "default state 1 pending")
        } else {
            check(false, "state 1 receipt summary")
        }

        let executingTextReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"message":"执行中"}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: executingTextReceipt, clientId: "c", eventId: "e") {
            check(!summary.isPendingControlResult, "state nil not pending by property")
            check(!summary.isFailureControlResult, "state nil not failure")
            check(verified.classify(summary) == .pending, "no state still pending via original logic")
        } else {
            check(false, "state nil receipt summary")
        }

        let failedBothReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":4,"message":"车辆未下电","extendMessage":"车辆未下电，不支持远程操作"}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: failedBothReceipt, clientId: "c", eventId: "e") {
            check(!summary.isPendingControlResult, "state 4 not pending")
            check(summary.isFailureControlResult, "state 4 failure property")
            check(summary.failureMessage == "车辆未下电，不支持远程操作", "failureMessage prefers extendMessage")
            if case .failed(let error) = verified.classify(summary) {
                check(error.code == "COMMAND_REJECTED", "state 4 error code")
                check(error.message.contains("车辆未下电"), "state 4 error message contains reason")
                check(!error.retryable, "state 4 not retryable")
            } else {
                check(false, "verified state 4 failed")
            }
            if case .unknown = CommandResultClassifier().classify(summary) { check(true) } else { check(false, "default state 4 stays unknown") }
        } else {
            check(false, "state 4 receipt summary")
        }

        let failedMessageReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":4,"message":"车辆未下电"}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: failedMessageReceipt, clientId: "c", eventId: "e") {
            check(summary.failureMessage == "车辆未下电", "failureMessage falls back to message")
            if case .failed(let error) = verified.classify(summary) {
                check(error.message.contains("车辆未下电"), "state 4 message-only error text")
            } else {
                check(false, "state 4 message-only failed")
            }
        } else {
            check(false, "state 4 message-only summary")
        }

        let emptyStatusReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: emptyStatusReceipt, clientId: "c", eventId: "e") {
            check(!summary.hasControlResult, "empty status has no controlResult")
            check(!summary.isPendingControlResult, "no controlResult not pending property")
            check(!summary.isFailureControlResult, "no controlResult not failure property")
            check(summary.failureMessage == nil, "no controlResult no failure message")
            check(verified.classify(summary) == .pending, "verified no controlResult pending")
        } else {
            check(false, "empty status summary")
        }

        let unmappedStateReceipt = CarJSON.parse(#"{"clientId":"c","eventId":"e","status":{"controlResult":{"state":9}}}"#) ?? .null
        if let summary = CommandResultParser.summarize(data: unmappedStateReceipt, clientId: "c", eventId: "e") {
            check(!summary.isPendingControlResult, "state 9 not pending")
            check(summary.isFailureControlResult, "state 9 failure property")
            check(summary.failureMessage == nil, "state 9 no failure message")
            if case .unknown = verified.classify(summary) { check(true) } else { check(false, "unmapped state 9 stays unknown") }
        } else {
            check(false, "state 9 summary")
        }

        // MARK: 车况映射

        let snapshotJSON = CarJSON.parse("""
        {"isOnLine":1,"updateTime":1798000000000,"lock":{"vehLockingState":2},"door":{"trunkOpenStatus":0},
        "period":{"bmsPackSocDsp":65.4,"imcuVehElecRng":300.2,"vehOdo":16820.4,"acInCarTemperature":25,"outsideCarTemperature":-1,
        "frontLeftTirePressure":255,"frontRightTirePressure":-100,"rearLeftTirePressure":240,"rearRightTirePressure":250,
        "flTireTem":28,"frontLeftWindowPosition":0,"frontRightWindowPosition":100,"rearLeftWindowPosition":50,"rearRightWindowPosition":1,
        "battVoltage":13.2,"elecConsumePer100Km":15.8,"eventTime":1798000000},
        "ac":{"acStatus":1,"acLTemDspCmd":22.5,"acRTemDspCmd":22.5,"htdRrWndState":1,"dfstState":0},
        "seat":{"flSeatHeatLvl":2,"frSeatVentLvl":1},
        "hvBattery":{"bmsChargeStatus":10,"bmsOnboardChargeTargetSoc":90},"imcuCharge":{"imcuChrgTrgtSocDspCmd":6},
        "steeringWheel":{"steeringWheelHeatingStatus":1}}
        """) ?? .null
        let s = CarSnapshotMapper.snapshot(fromEntireCarInfo: snapshotJSON)
        check(s.vehicle.online == true)
        check(s.vehicle.lastSyncAt == Date(timeIntervalSince1970: 1798000000), "seconds eventTime converted")
        check(s.battery?.soc == 65, "soc rounded")
        check(s.battery?.rangeKm == 300)
        check(s.battery?.charging == true, "charge status 10 = fast charging")
        check(s.battery?.chargeLimitPct == 90, "imcu charge limit 6 -> 90%")
        check(s.security?.locked == true, "vehLockingState 2 = locked")
        check(s.security?.trunkOpen == false)
        check(s.security?.windows == CarSnapshot.Windows(fl: 0, fr: 2, rl: 1, rr: 1))
        check(s.security?.anyWindowOpen == true)
        check(s.climate?.power == true)
        check(s.climate?.targetC == 22.5)
        check(s.climate?.cabinC == 25)
        check(s.climate?.outsideC == nil, "placeholder -1 filtered")
        check(s.climate?.rearDefrost == true)
        check(s.climate?.frontDefrost == false)
        check(s.climate?.driverHeat == 2)
        check(s.climate?.passengerVent == 1)
        check(s.climate?.wheelHeat == true)
        check(s.tires?.fl?.bar == 2.55)
        check(s.tires?.fl?.tempC == 28)
        check(s.tires?.fr?.bar == nil, "negative pressure unknown")
        check(s.tires?.rl?.bar == 2.4)
        check(s.telemetry?.odometerKm == 16820)
        check(s.telemetry?.voltage12v == 13.2)
        check(s.telemetry?.consumptionKwhPer100Km == 15.8)

        for (raw, expected) in [(0, false), (1, false), (2, true), (3, true), (4, true)] {
            let json = CarJSON.object(["lock": .object(["vehLockingState": .int(Int64(raw))])])
            check(CarSnapshotMapper.snapshot(fromEntireCarInfo: json).security?.locked == expected, "lock \(raw)")
        }
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["lock": .object(["vehLockingState": .int(9)])])).security?.locked == nil)
        for (raw, expected) in [(0, false), (2, false), (7, false), (1, true), (10, true), (12, true)] {
            let json = CarJSON.object(["hvBattery": .object(["bmsChargeStatus": .int(Int64(raw))])])
            check(CarSnapshotMapper.snapshot(fromEntireCarInfo: json).battery?.charging == expected, "charge \(raw)")
        }
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["isOnLine": .int(0)])).vehicle.online == false)
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["isOnLine": .int(2), "isConnected": .int(1)])).vehicle.online == true)
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["door": .object(["trunkOpenStatus": .int(1)])])).security?.trunkOpen == true)

        // 充电上限状态码解码（官方 4.3.2 / 反编译 A）：6->90, 7->100, 其它合法整数->80
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["imcuCharge": .object(["imcuChrgTrgtSocDspCmd": .int(7)])])).battery?.chargeLimitPct == 100, "charge limit 7 -> 100%")
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["imcuCharge": .object(["imcuChrgTrgtSocDspCmd": .int(5)])])).battery?.chargeLimitPct == 80, "charge limit 5 -> 80%")
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["imcuCharge": .object(["imcuChrgTrgtSocDspCmd": .int(8)])])).battery?.chargeLimitPct == 80, "charge limit 8 -> 80%")
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["hvBattery": .object(["bmsOnboardChargeTargetSoc": .int(6)])])).battery?.chargeLimitPct == 90, "hv fallback 6 -> 90%")
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["hvBattery": .object(["BMSOnboardChargeTargetSOC": .int(6)])])).battery?.chargeLimitPct == 90, "hv fallback PascalCase 6 -> 90%")
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["imcuCharge": .object(["IMCUChrgTrgtSOCDspCmd": .int(6)])])).battery?.chargeLimitPct == 90, "imcu PascalCase 6 -> 90%")
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: .object([:])).battery?.chargeLimitPct == nil, "charge limit missing -> nil")

        // 真实云端 PascalCase 字段形状（脱敏示例）
        let pascalJSON = CarJSON.parse(#"{"IsOnLine":1,"IsConnected":1,"UpdateTime":1798808826393,"OffLineTime":1798808826393,"OnLineTime":1798808511176,"Period":{"EventTime":1798808823201,"BattSOC":86,"BMSPackSOCDsp":86.7,"IMCUVehElecRng":414,"VehOdo":72141,"BattVoltage":12.559545,"FrontLeftTirePressure":276,"FrontRightTirePressure":276,"RearLeftTirePressure":272,"RearRightTirePressure":280,"FLTireTem":10,"FRTireTem":10,"RLTireTem":10,"RRTireTem":10,"FrontLeftWindowPosition":0,"FrontRightWindowPosition":0,"RearLeftWindowPosition":0,"RearRightWindowPosition":0,"latitude":29.700359,"longitude":106.590438},"Lock":{"VehLockingState":3},"Door":{"TrunkOpenStatus":0},"AC":{"ACStatus":0,"ACOnOffDspCmd":0,"ACLTemDspCmd":26,"ACRTemDspCmd":26,"HtdRrWndState":0},"Seat":{"FLSeatHeatLvl":0,"FRSeatHeatLvl":0,"FLSeatVentLvl":0,"FRSeatVentLvl":0},"SteeringWheel":{"SteeringWheelHeatingStatus":0},"HVBattery":{"BMSChargeStatus":0,"BMSOnboardChargeTargetSOC":6},"IMCUCharge":{"IMCUChrgTrgtSOCDspCmd":6}}"#) ?? .null
        let p = CarSnapshotMapper.snapshot(fromEntireCarInfo: pascalJSON)
        check(p.vehicle.online == true, "pascal online")
        check(p.security?.locked == true, "pascal locked")
        check(p.battery?.soc == 87, "pascal soc prefers BMSPackSOCDsp")
        check(p.battery?.rangeKm == 414, "pascal range")
        check(p.telemetry?.odometerKm == 72141, "pascal odo")
        if let v = p.telemetry?.voltage12v { check(abs(v - 12.559545) < 0.0001, "pascal voltage") } else { check(false, "pascal voltage missing") }
        check(p.tires?.fl?.bar == 2.76, "pascal tire bar kPa/100")
        check(p.tires?.fl?.tempC == 10, "pascal tire temp")
        check(p.security?.windows == CarSnapshot.Windows(fl: 0, fr: 0, rl: 0, rr: 0), "pascal windows")
        check(p.security?.anyWindowOpen == false, "pascal anyWindowOpen")
        check(p.security?.trunkOpen == false, "pascal trunk")
        check(p.climate?.power == false, "pascal ac off")
        check(p.climate?.targetC == 26, "pascal ac target")
        check(p.battery?.charging == false, "pascal not charging")
        check(p.battery?.chargeLimitPct == 90, "pascal charge limit 6 -> 90%")
        check(p.location?.lat == 29.700359, "pascal lat")
        check(p.location?.lng == 106.590438, "pascal lng")
        check(p.location?.updatedAt == Date(timeIntervalSince1970: 1_798_808_823_201.0 / 1000.0), "pascal location updatedAt from Period.EventTime")
        check(p.vehicle.lastSyncAt == Date(timeIntervalSince1970: 1_798_808_826_393.0 / 1000.0), "pascal lastSyncAt from UpdateTime")
        if let sync = p.vehicle.lastSyncAt, let ev = p.location?.updatedAt { check(sync > ev, "UpdateTime newer than EventTime") } else { check(false, "pascal times missing") }

        let pascalOffline = CarJSON.parse(#"{"IsOnLine":0,"IsConnected":0,"Lock":{"VehLockingState":3},"HVBattery":{"BMSChargeStatus":0}}"#) ?? .null
        let po = CarSnapshotMapper.snapshot(fromEntireCarInfo: pascalOffline)
        check(po.vehicle.online == false, "pascal offline")
        check(po.security?.locked == true, "pascal lock state 3")
        check(po.battery?.charging == false, "pascal BMSChargeStatus 0 not charging")

        // MARK: 车辆列表

        let vehicles = CarVehicleListMapper.vehicles(from: CarJSON.parse(#"{"list":[{"vin":"LXXXXXXXXXXXXXX26","licensePlate":"渝A12345","saleModelName":"飞凡 R7","currentVehicleFlag":true,"roleName":"车主"},{"vin":"short"}]}"#) ?? .null)
        check(vehicles.count == 1)
        check(vehicles[0].vin == "LXXXXXXXXXXXXXX26")
        check(vehicles[0].modelName == "飞凡 R7")
        check(vehicles[0].plateMasked == "渝A•••45")
        check(vehicles[0].current == true)

        // MARK: 场景解析与编辑

        let sceneList = TravelSceneMapper.list(from: CarJSON.parse(#"{"list":[{"sceneId":72,"sceneName":"冬日出行","sceneCode":"winter","appointmentSwitch":1,"periodCount":3,"status":1,"executeDuration":10}]}"#) ?? .null)
        check(sceneList.count == 1)
        check(sceneList[0].isRunning, "status 1 = executing")
        check(sceneList[0].isAppointmentOn)
        check(sceneList[0].enabledPeriodCount == 3, "fallback periodCount")
        check(sceneList[0].summaryText == "已预约 3 个行程")
        check(sceneList[0].periods.isEmpty)
        let listArray = TravelSceneMapper.list(from: CarJSON.parse(#"[{"sceneId":1,"sceneName":"A","status":2,"appointmentSwitch":"on"}]"#) ?? .null)
        check(listArray.count == 1 && listArray[0].isRunning && listArray[0].isAppointmentOn)
        let status0 = TravelSceneMapper.list(from: CarJSON.parse(#"[{"sceneId":1,"sceneName":"A","status":0}]"#) ?? .null)
        check(status0[0].isRunning == false)

        let detailJSON = CarJSON.parse("""
        {"sceneId":72,"sceneName":"冬日出行","executeDuration":10,
         "functionArray":[{"userSceneFunctionId":187,"functionId":130,"functionName":"时长","functionCode":"duration","openStatus":1,
            "paramArray":[{"paramId":77,"name":"执行时长","paramCode":"duration","paramType":"number","paramVal":"10","paramValRange":"1～10","unit":"min"}]},
           {"userSceneFunctionId":188,"functionId":131,"functionName":"空调调温","functionCode":"hvac","openStatus":0,"paramArray":[]}],
         "periodList":[{"travelPeriod":[1,2,3,4,5,6,7],"travelHour":22,"travelMinutes":50,"appointmentSwitch":1},
                       {"travelPeriod":null,"travelHour":8,"travelMinutes":5,"appointmentSwitch":0},
                       {"travelPeriod":[1,7],"travelHour":0,"travelMinutes":50,"appointmentSwitch":1}]}
        """) ?? .null
        guard let detail = TravelSceneMapper.detail(from: detailJSON, merging: sceneList[0]) else {
            check(false, "detail parse")
            return
        }
        check(detail.detailLoaded)
        check(detail.name == "冬日出行")
        check(detail.functions.count == 2)
        check(detail.functions[0].enabled && !detail.functions[1].enabled)
        check(detail.functions[0].params.first?.paramValue == "10")
        check(detail.periods.count == 3)
        check(detail.periods[0].timeText == "22:50")
        check(detail.periods[0].repeatText == "每天")
        check(detail.periods[1].repeatText == "仅一次")
        check(detail.periods[1].timeText == "08:05")
        check(!detail.periods[1].enabled)
        check(detail.periods[2].repeatText == "周一、周日")
        check(detail.enabledPeriodCount == 2)
        check(detail.periods[1].days.isEmpty)
        let weekdayPeriod = TravelScenePeriod(appointmentSwitch: 1, hour: 7, minutes: 30, days: [1, 2, 3, 4, 5])
        check(weekdayPeriod.repeatText == "工作日")
        check(TravelScenePeriod(appointmentSwitch: 1, hour: 7, minutes: 0, days: [6, 7]).repeatText == "周末")
        check(TravelScenePeriod(appointmentSwitch: 1, hour: 7, minutes: 0, days: [3]).repeatText == "周三")

        let edited = TravelSceneEditor.setPeriods(detailJSON, periods: detail.periods)
        check(edited?.objectValue?["periodList"]?.arrayValue?.count == 3)
        check(edited?.objectValue?["sceneId"] == .int(72), "other fields preserved")
        let oneShot = TravelSceneEditor.periodJSON(TravelScenePeriod(appointmentSwitch: 1, hour: 8, minutes: 5, days: []))
        check(oneShot.objectValue?["travelPeriod"] == .null, "empty days -> null")
        check(TravelSceneEditor.setPeriods(detailJSON, periods: Array(repeating: weekdayPeriod, count: 4)) == nil, "max 3 periods")
        let toggled = TravelSceneEditor.setFunctionEnabled(detailJSON, functionId: "hvac", enabled: true)
        check(toggled?.objectValue?["functionArray"]?.arrayValue?[1].objectValue?["openStatus"] == .int(1))
        check(toggled?.objectValue?["functionArray"]?.arrayValue?[0].objectValue?["openStatus"] == .int(1), "other function untouched")
        check(toggled?.objectValue?["functionArray"]?.arrayValue?[1].objectValue?["functionName"] == .string("空调调温"), "fields preserved")
        check(TravelSceneEditor.setFunctionEnabled(detailJSON, functionId: "missing", enabled: true) == nil)

        // MARK: 探测门禁与确认

        var gate = ProbeSafetyGate()
        check(gate.check(now: 0, safetyConfirmed: false, inFlight: false) == .needsConfirmation)
        check(gate.check(now: 0, safetyConfirmed: true, inFlight: true) == .busy)
        check(gate.check(now: 0, safetyConfirmed: true, inFlight: false) == .allow)
        gate.recordSend(now: 10)
        check(gate.sentCount == 1 && gate.lastSentAt == 10)
        check(gate.check(now: 12, safetyConfirmed: true, inFlight: false) == .cooldown(retryAfter: 6))
        check(gate.check(now: 18, safetyConfirmed: true, inFlight: false) == .allow)
        check(gate.check(now: .nan, safetyConfirmed: true, inFlight: false) == .needsConfirmation)
        for index in 1..<gate.maxSendsPerSession { gate.recordSend(now: Double(index) * 20) }
        check(gate.check(now: 1000, safetyConfirmed: true, inFlight: false) == .limitReached)
        gate.resetSession()
        check(gate.check(now: 1000, safetyConfirmed: true, inFlight: false) == .allow)

        let probeProfiles = MemoryProfiles()
        var record = ProbeRecord(id: UUID(), at: Date(), title: "寻车 3 秒", contractType: "seek.start", commandType: "seek",
                                 candidateIndex: 1, application: .object(["start": .int(1)]), httpStatus: 200, businessCode: nil,
                                 businessMessage: nil, resultSummary: "controlResult.state=0", stateBefore: "lock=locked",
                                 stateAfter: nil, verdict: .noEffect, note: "")
        check(ProbeEvaluation.confirm(record: record, store: probeProfiles) == nil, "only confirmed verdict persists")
        check(probeProfiles.map.isEmpty)
        record.verdict = .confirmed
        let saved = ProbeEvaluation.confirm(record: record, store: probeProfiles)
        check(saved?.contractType == "seek.start")
        check(saved?.candidateIndex == 1)
        check(probeProfiles.map["seek.start"]?.commandType == "seek")
        check(ProbeEvaluation.summaryLine(record).contains("HTTP 200"))
        check(ProbeEvaluation.summaryLine(record).contains("已确认有效"))

        // MARK: ExtraProbe 日志：最新在前，最多 40 条

        let probeSuiteName = "CarCloudChecks.ExtraProbeLog.\(UUID().uuidString)"
        if let probeSuite = UserDefaults(suiteName: probeSuiteName) {
            probeSuite.removePersistentDomain(forName: probeSuiteName)
            defer { probeSuite.removePersistentDomain(forName: probeSuiteName) }
            let store = UserDefaultsExtraProbeLogStore(defaults: probeSuite)
            var records: [ExtraProbeRecord] = []
            for i in 1...41 {
                // i=1 最旧 ... i=41 最新；构造为“最新在前”
                let record = ExtraProbeRecord(
                    id: UUID(),
                    at: Date(timeIntervalSince1970: Double(i)),
                    title: "r\(i)",
                    kind: "charge",
                    requestSummary: "s\(i)",
                    httpStatus: 200,
                    businessCode: 200,
                    businessMessage: nil,
                    resultSummary: "ok",
                    note: "n\(i)"
                )
                records.insert(record, at: 0)
            }
            check(records.count == 41)
            check(records.first?.title == "r41", "newest first before save")
            check(records.last?.title == "r1", "oldest last before save")
            store.save(records)
            let reloadedStore = UserDefaultsExtraProbeLogStore(defaults: probeSuite)
            let loaded = reloadedStore.load()
            check(loaded.count == 40, "trimmed to 40")
            check(loaded.first?.title == "r41", "newest kept")
            check(loaded.last?.title == "r2", "oldest dropped")
            check(!loaded.contains(where: { $0.title == "r1" }), "oldest r1 dropped")
        }

        // MARK: 请求体

        let request = CloudCommandRequest(commandType: "acSwitch", application: ["rmtACSwitchState": .int(2)],
                                          clientId: "client", needSendMsg: 0, timestampMs: 1700000000000)
        let body = request.body()
        check(body?.objectValue?["application"] == .object(["rmtACSwitchState": .int(2)]))
        check(body?.objectValue?["clientId"] == .string("client"))
        check(body?.objectValue?["needSendMsg"] == .int(0))
        check(body?.objectValue?["timestamp"] == .int(1700000000000))
        check(CloudCommandRequest(commandType: "acSwitch", application: ["a": 1], clientId: "bad client", needSendMsg: 0, timestampMs: 1).body() == nil)
        check(CloudCommandRequest(commandType: "acSwitch", application: [:], clientId: "client", needSendMsg: 0, timestampMs: 1).body() == nil)
        check(CloudCommandRequest(commandType: "acSwitch", application: ["a": 1], clientId: "client", needSendMsg: 0, timestampMs: 0).body() == nil)
        let chargeRequest = ChargeCommandRequest(path: "car/charge/chrgng", application: ["chargeStatus": .int(1)],
                                                 clientId: "LSVCHARGETESTVIN1", timestampMs: 1700000000000)
        let chargeBody = chargeRequest.body()
        check(chargeBody?.objectValue?["clientId"] == .string("LSVCHARGETESTVIN1"))
        check(chargeBody?.objectValue?["timestamp"] == .int(1700000000000))
        check(chargeBody?.objectValue?["application"] == .object(["chargeStatus": .int(1)]))
        check(chargeBody?.objectValue?["needSendMsg"] == nil, "charge body has no needSendMsg")
        check(ChargeCommandRequest(path: "", application: ["a": 1], clientId: "VIN", timestampMs: 1).body() == nil)
        check(ChargeCommandRequest(path: "car/charge/chrgng", application: [:], clientId: "VIN", timestampMs: 1).body() == nil)
        check(ChargeCommandRequest(path: "car/charge/chrgng", application: ["a": 1], clientId: "bad client", timestampMs: 1).body() == nil)
        check(ChargeCommandRequest(path: "car/charge/chrgng", application: ["a": 1], clientId: "VIN", timestampMs: 0).body() == nil)


        // MARK: M06 位置/时间/坐标

        check(CarCoordinate.isValid(latitude: 31.2304, longitude: 121.4737))
        check(!CarCoordinate.isValid(latitude: 0, longitude: 0), "(0,0) 占位")
        check(!CarCoordinate.isValid(latitude: Double.nan, longitude: 121), "NaN")
        check(!CarCoordinate.isValid(latitude: 31, longitude: Double.infinity), "infinity")
        check(!CarCoordinate.isValid(latitude: 90.1, longitude: 121), "lat out of range")
        check(!CarCoordinate.isValid(latitude: 31, longitude: -180.1), "lng out of range")
        check(!CarCoordinate.isValid(latitude: nil, longitude: 121), "nil lat")
        check(CarCoordinate.isValid(latitude: 90, longitude: 180), "boundary 90,180")
        check(CarCoordinate.isValid(latitude: -90, longitude: -180), "boundary -90,-180")

        let locJSON = CarJSON.parse("""
        {"getEntireCarInfo":{"period":{"latitude":31.23,"longitude":121.47,"eventTime":1798000000},
        "lock":{"vehLockingState":2,"eventTime":1798003600}}}
        """)
        // 测试直接按 getEntireCarInfo 根对象构造
        let locRoot = locJSON?.objectValue?["getEntireCarInfo"] ?? .null
        let now = Date(timeIntervalSince1970: 1798004000)
        let locSnapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: locRoot, now: now)
        check(locSnapshot.location?.lat == 31.23, "location lat")
        check(locSnapshot.location?.lng == 121.47, "location lng")
        check(locSnapshot.location?.updatedAt == Date(timeIntervalSince1970: 1798000000), "location updatedAt uses period eventTime")
        check(locSnapshot.vehicle.lastSyncAt == Date(timeIntervalSince1970: 1798003600), "lastSyncAt uses latest report time")
        check(locSnapshot.vehicle.requestedAt == now, "requestedAt uses request time")

        let noTimeJSON = CarJSON.parse("""
        {"period":{"latitude":31.23,"longitude":121.47}}
        """) ?? .null
        let noTimeSnapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: noTimeJSON, now: now)
        check(noTimeSnapshot.location?.lat == 31.23, "no-time location kept")
        check(noTimeSnapshot.location?.updatedAt == nil, "missing period eventTime -> nil")
        check(noTimeSnapshot.vehicle.lastSyncAt == nil, "missing report time -> nil, not now")
        check(noTimeSnapshot.vehicle.requestedAt == now, "requestedAt still set when report time missing")

        let zeroJSON = CarJSON.parse(#"{"period":{"latitude":0,"longitude":0,"eventTime":1798000000}}"#) ?? .null
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: zeroJSON, now: now).location == nil, "(0,0) rejected")
        let latOutJSON = CarJSON.parse(#"{"period":{"latitude":91,"longitude":121,"eventTime":1798000000}}"#) ?? .null
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: latOutJSON, now: now).location == nil, "lat out of range rejected")
        let lngOutJSON = CarJSON.parse(#"{"period":{"latitude":31,"longitude":181,"eventTime":1798000000}}"#) ?? .null
        check(CarSnapshotMapper.snapshot(fromEntireCarInfo: lngOutJSON, now: now).location == nil, "lng out of range rejected")

        // MARK: M08 充电功率/上限显示

        let dischargingJSON = CarJSON.parse(#"{"hvBattery":{"bmsChargeStatus":13},"period":{"bmsPackVol":350,"bmsPackCrnt":-80}}"#) ?? .null
        let discharging = CarSnapshotMapper.snapshot(fromEntireCarInfo: dischargingJSON).battery
        check(discharging?.charging == false, "status 13 = not charging")
        check(discharging?.chargePowerKw == nil, "discharge power must not be shown")

        let unpluggedJSON = CarJSON.parse(#"{"hvBattery":{"bmsChargeStatus":0},"period":{"bmsPackVol":350,"bmsPackCrnt":-2}}"#) ?? .null
        let unplugged = CarSnapshotMapper.snapshot(fromEntireCarInfo: unpluggedJSON).battery
        check(unplugged?.charging == false, "status 0 = not charging")
        check(unplugged?.chargePowerKw == nil, "unplugged power must not be shown")

        let fastChargeJSON = CarJSON.parse(#"{"hvBattery":{"bmsChargeStatus":10},"period":{"bmsPackVol":350,"bmsPackCrnt":-80}}"#) ?? .null
        let fastCharge = CarSnapshotMapper.snapshot(fromEntireCarInfo: fastChargeJSON).battery
        check(fastCharge?.charging == true, "status 10 = charging")
        check(fastCharge?.chargePowerKw == nil, "charging power hidden until direction/unit confirmed")

        let missingLimitJSON = CarJSON.parse(#"{"hvBattery":{"bmsChargeStatus":10}}"#) ?? .null
        let missingLimit = CarSnapshotMapper.snapshot(fromEntireCarInfo: missingLimitJSON).battery
        check(missingLimit?.chargeLimitPct == nil, "missing limit stays nil")
        check(missingLimit?.chargeLimitText == "上限未知", "missing limit text")

        let knownLimitJSON = CarJSON.parse(#"{"imcuCharge":{"imcuChrgTrgtSocDspCmd":6}}"#) ?? .null
        let knownLimit = CarSnapshotMapper.snapshot(fromEntireCarInfo: knownLimitJSON).battery
        check(knownLimit?.chargeLimitPct == 90, "mapped charge limit")
        check(knownLimit?.chargeLimitText == "上限 90%", "known limit text")
        let rawLimitJSON = CarJSON.parse(#"{"imcuCharge":{"imcuChrgTrgtSocDspCmd":90}}"#) ?? .null
        let rawLimit = CarSnapshotMapper.snapshot(fromEntireCarInfo: rawLimitJSON).battery
        check(rawLimit?.chargeLimitPct == 80, "unknown charge limit code -> 80%")

        var dischargingBattery = CarSnapshot.Battery()
        dischargingBattery.charging = false
        dischargingBattery.chargePowerKw = 58.4
        check(dischargingBattery.confirmedChargePowerText == nil, "not charging -> no power text")

        var chargingBattery = CarSnapshot.Battery()
        chargingBattery.charging = true
        chargingBattery.chargePowerKw = 58.4
        check(chargingBattery.confirmedChargePowerText == "58.4 kW", "charging confirmed power text")

        var unknownPowerBattery = CarSnapshot.Battery()
        unknownPowerBattery.charging = true
        unknownPowerBattery.chargePowerKw = nil
        check(unknownPowerBattery.confirmedChargePowerText == nil, "nil power -> nil text")

        var zeroPowerBattery = CarSnapshot.Battery()
        zeroPowerBattery.charging = true
        zeroPowerBattery.chargePowerKw = 0
        check(zeroPowerBattery.confirmedChargePowerText == nil, "zero power -> nil text")
        // MARK: M05 刷新代次门

        var refreshGate = CarRefreshGate()
        let rgA = refreshGate.begin(vehicleKey: "vinA", showSpinner: true)
        check(refreshGate.isCurrent(rgA), "gate first current")
        check(refreshGate.isLoading == true, "gate first loading")

        let rgB = refreshGate.begin(vehicleKey: "vinA", showSpinner: true)
        check(refreshGate.isCurrent(rgB), "gate second current")
        check(!refreshGate.isCurrent(rgA), "gate first stale")
        check(refreshGate.isLoading == true, "gate loading stays true for new spinner")

        check(refreshGate.finish(rgA) == false, "gate stale finish ignored")
        check(refreshGate.isLoading == true, "gate loading untouched by stale finish")
        check(refreshGate.finish(rgB) == true, "gate current finish")
        check(refreshGate.isLoading == false, "gate loading cleared")
        check(refreshGate.finish(rgB) == false, "gate duplicate finish ignored")

        var refreshGate2 = CarRefreshGate()
        let rgA1 = refreshGate2.begin(vehicleKey: "vinA", showSpinner: true)
        let rgB1 = refreshGate2.begin(vehicleKey: "vinA", showSpinner: false)
        check(!refreshGate2.isCurrent(rgA1), "gate showSpinner false supersedes")
        check(refreshGate2.isCurrent(rgB1), "gate latest current")
        check(refreshGate2.isLoading == false, "gate showSpinner false clears loading")
        check(refreshGate2.finish(rgA1) == false, "gate stale finish false after supersede")
        check(refreshGate2.finish(rgB1) == true, "gate latest finish")

        var refreshGate3 = CarRefreshGate()
        let rgA2 = refreshGate3.begin(vehicleKey: "vinA", showSpinner: true)
        let rgB2 = refreshGate3.begin(vehicleKey: "vinB", showSpinner: false)
        check(rgA2.vehicleKey == "vinA" && rgB2.vehicleKey == "vinB", "gate vehicle key")
        check(!refreshGate3.isCurrent(rgA2), "gate old vehicle token stale")
        check(refreshGate3.isCurrent(rgB2), "gate new vehicle token current")
        check(refreshGate3.isLoading == false, "gate new vehicle no-spinner")
        check(refreshGate3.finish(rgA2) == false, "gate old vehicle finish ignored")
        check(refreshGate3.finish(rgB2) == true, "gate new vehicle finish")
        check(refreshGate3.isLoading == false, "gate loading false after new vehicle finish")

        // MARK: M13 充电状态未知

        let emptySnapshot = CarSnapshot()
        check(emptySnapshot.charging == nil, "empty snapshot charging unknown")
        check(emptySnapshot.chargingStateLabel == "充电状态未知", "empty snapshot charging label unknown")

        let noCodeSnapshot = CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["period": .object(["bmsPackSocDsp": .int(50)])]))
        check(noCodeSnapshot.battery?.charging == nil, "no status code battery charging unknown")
        check(noCodeSnapshot.charging == nil, "no status code snapshot charging unknown")
        check(noCodeSnapshot.chargingStateLabel == "充电状态未知", "no status code label unknown")

        let noCodeEmpty = CarSnapshotMapper.snapshot(fromEntireCarInfo: .object([:]))
        check(noCodeEmpty.charging == nil, "empty object charging unknown")
        check(noCodeEmpty.chargingStateLabel == "充电状态未知", "empty object charging label unknown")

        let unpluggedConfirmed = CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["hvBattery": .object(["bmsChargeStatus": .int(0)])]))
        check(unpluggedConfirmed.charging == false, "status 0 not charging")
        check(unpluggedConfirmed.chargingStateLabel == "未插枪", "status 0 label")

        let connectedIdle = CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["hvBattery": .object(["bmsChargeStatus": .int(7)])]))
        check(connectedIdle.charging == false, "status 7 not charging")
        check(connectedIdle.chargingStateLabel == "已连接未充电", "status 7 label")

        let chargeDone = CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["hvBattery": .object(["bmsChargeStatus": .int(2)])]))
        check(chargeDone.charging == false, "status 2 not charging")
        check(chargeDone.chargingStateLabel == "充电完成", "status 2 label")

        let fastCharging = CarSnapshotMapper.snapshot(fromEntireCarInfo: .object(["hvBattery": .object(["bmsChargeStatus": .int(10)])]))
        check(fastCharging.charging == true, "status 10 charging")
        check(fastCharging.chargingStateLabel == "快充中", "status 10 label")

        var manualOff = CarSnapshot()
        var offBattery = CarSnapshot.Battery()
        offBattery.charging = false
        manualOff.battery = offBattery
        check(manualOff.charging == false, "manual bool false")
        check(manualOff.chargingStateLabel == "未在充电", "manual bool false label")

        var manualOn = CarSnapshot()
        var onBattery = CarSnapshot.Battery()
        onBattery.charging = true
        manualOn.battery = onBattery
        check(manualOn.charging == true, "manual bool true")
        check(manualOn.chargingStateLabel == "充电中", "manual bool true label")

        var manualUnknown = CarSnapshot()
        var unknownBattery = CarSnapshot.Battery()
        unknownBattery.charging = nil
        manualUnknown.battery = unknownBattery
        check(manualUnknown.charging == nil, "manual nil charging")
        check(manualUnknown.chargingStateLabel == "充电状态未知", "manual nil charging label")

        var manualLowUnknown = CarSnapshot()
        var lowUnknownBattery = CarSnapshot.Battery()
        lowUnknownBattery.charging = nil
        lowUnknownBattery.soc = 10
        manualLowUnknown.battery = lowUnknownBattery
        check(manualLowUnknown.charging == nil, "low soc unknown charging stays unknown")
        check(manualLowUnknown.chargingStateLabel == "充电状态未知", "low soc unknown label stays unknown")

        // MARK: 0.105 coordSysFmt + 坐标换算
        do {
            let pascalFmt = CarJSON.parse(#"{"Period":{"Latitude":29.700359,"Longitude":106.590438,"CoOdntSysFmt":1,"EventTime":1798808823201}}"#) ?? .null
            let snapFmt = CarSnapshotMapper.snapshot(fromEntireCarInfo: pascalFmt)
            check(snapFmt.location?.coordSysFmt == 1, "pascal coordSysFmt parsed")
            check(snapFmt.location?.lat == 29.700359, "pascal coordSysFmt keeps lat")

            let pascalFmtMissing = CarJSON.parse(#"{"Period":{"Latitude":29.700359,"Longitude":106.590438,"EventTime":1798808823201}}"#) ?? .null
            let snapFmtMissing = CarSnapshotMapper.snapshot(fromEntireCarInfo: pascalFmtMissing)
            check(snapFmtMissing.location?.coordSysFmt == nil, "missing coordSysFmt nil")

            let bj = CarCoordinateTransform.wgs84ToGcj02(latitude: 39.9087, longitude: 116.3975)
            let dLat = abs(bj.lat - 39.9087)
            let dLng = abs(bj.lng - 116.3975)
            check(dLat > 0.001 && dLat < 0.003, "beijing lat offset in range")
            check(dLng > 0.004 && dLng < 0.008, "beijing lng offset in range")

            let paris = CarCoordinateTransform.wgs84ToGcj02(latitude: 48.8566, longitude: 2.3522)
            check(abs(paris.lat - 48.8566) < 0.0000001, "overseas lat unchanged")
            check(abs(paris.lng - 2.3522) < 0.0000001, "overseas lng unchanged")

            let rt = CarCoordinateTransform.gcj02ToWgs84(latitude: bj.lat, longitude: bj.lng)
            check(abs(rt.lat - 39.9087) < 0.000001, "round trip lat < 1e-6")
            check(abs(rt.lng - 116.3975) < 0.000001, "round trip lng < 1e-6")
        }

        print("车控云端与场景检查通过 \(count) 项检查")
    }
}
