import Foundation

@main
struct RemoteChecks {
    static func main() throws {
        var count = 0
        func check(_ condition: Bool, line: UInt = #line) {
            precondition(condition, "远程车控检查失败", line: line)
            count += 1
        }

        let samples: [(RemoteCommand, String, [String: Int])] = [
            (.acSwitch(true), "acSwitch", ["ACOnOffDspCmd": 2]),
            (.acSwitch(false), "acSwitch", ["ACOnOffDspCmd": 0]),
            (.acTarget(17), "acTarget", ["rmtACTargetTemp": 18]),
            (.acTarget(25), "acTarget", ["rmtACTargetTemp": 25]),
            (.acTarget(33), "acTarget", ["rmtACTargetTemp": 32]),
            (.lock, "lock", ["vehLockSwitchState": 1]),
            (.unlock, "lock", ["vehLockSwitchState": 0]),
            (.rearWindowHeat(true), "acHtdRrWnd", ["htdRrWndState": 1]),
            (.rearWindowHeat(false), "acHtdRrWnd", ["htdRrWndState": 0]),
            (.seatHeating(.off, [.driver, .rearLeft]), "seatHeating", ["level": 4, "seats": 5]),
            (.seatVent(.second, [.passenger, .rearRight]), "seatVent", ["level": 2, "seats": 10]),
            (.seek(start: true, seconds: 3), "seek", ["start": 1, "durationSeconds": 3]),
            (.seek(start: false, seconds: 0), "seek", ["start": 0, "durationSeconds": 0]),
            (.silentUnlockTrunk(0), "silentUnlck", ["ldspcSilentUnlckReq": 1]),
            (.silentUnlockTrunk(16), "silentUnlck", ["ldspcSilentUnlckReq": 15]),
            (.sunShade(true), "sunShade", ["sunshadeOpen": 100]),
            (.sunShade(false), "sunShade", ["sunshadeOpen": 0]),
            (.window(.close), "window", ["windowAction": 1]),
            (.window(.open), "window", ["windowAction": 2]),
            (.window(.vent), "window", ["windowAction": 3])
        ]
        for (command, route, fields) in samples {
            check(command.commandType == route)
            let body = command.candidateBody(clientId: "test", needSendMsg: 0, timestamp: 1700000000000)
            let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(body)) as? NSDictionary
            check(json == ["application": fields, "clientId": "test", "needSendMsg": 0, "timestamp": 1700000000000] as NSDictionary)
        }
        for command in [RemoteCommand.seatVent(.off, []), .seatHeating(.first, []), .seek(start: true, seconds: -1)] {
            check(command.candidateBody(clientId: "test", needSendMsg: 0, timestamp: 1) == nil)
        }

        func receipt(_ json: String) -> RemoteResponse.Receipt? {
            RemoteResponse.receipt(Data(json.utf8))
        }
        check(receipt(#"{"data":{"eventId":"e"}}"#)?.resultQuery(clientId: "c") == ["clientId":"c", "eventId":"e"])
        for bad in [#"{"data":null,"eventId":"other"}"#, "", "null", "[]", "{}", #"{"eventId":1}"#, #"{"eventId":" "}"#] {
            check(receipt(bad) == nil)
        }
        func result(_ json: String) -> RemoteResponse.Result? {
            RemoteResponse.result(Data(json.utf8), clientId: "c", eventId: "e")
        }
        let valid = #"{"eventId":"e","clientId":"c","status":{"controlResult":{"code":99,"label":"unknown"}},"extra":1}"#
        check(result(valid)?.status.controlResult?.count == 2)
        check(result(#"{"data":\#(valid)}"#)?.eventId == "e")
        for key in ["eventId", "clientId", "status", "controlResult"] {
            check(result(valid.replacingOccurrences(of: key, with: "missing")) == nil)
        }
        for value in ["null", "{}", "false", "1", "[]"] {
            check(result(#"{"eventId":"e","clientId":"c","status":{"controlResult":\#(value)}}"#) == nil)
        }

        for id in ["", "a b", "c\n", "c\u{0}"] {
            check(RemoteCommand.lock.candidateBody(clientId: id, needSendMsg: 0, timestamp: 1) == nil)
            check(RemoteResponse.Receipt(eventId: "e").resultQuery(clientId: id) == nil)
        }
        for timestamp: Int64 in [0, -1] {
            check(RemoteCommand.lock.candidateBody(clientId: "c", needSendMsg: 0, timestamp: timestamp) == nil)
        }
        for malformed in ["{", #"{"data":[]}"#, #"{"eventId":"a\tb"}"#] {
            check(receipt(malformed) == nil)
            check(result(malformed) == nil)
        }
        for field in [#""data":null"#, #""data":[]"#] {
            check(result("{" + field + "," + String(valid.dropFirst())) == nil)
        }
        for value in ["null", "1.5", "[]", "{}"] {
            check(result(valid.replacingOccurrences(of: "99", with: value)) == nil)
        }
        check(RemoteResponse.result(Data(valid.utf8), clientId: "other", eventId: "e") == nil)
        check(RemoteResponse.result(Data(valid.utf8), clientId: "c", eventId: "other") == nil)

        let target = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let otherTarget = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        let lock = RemoteGate.Request(id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!,
                                      target: target, action: .lock)
        let next = RemoteGate.Request(id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!,
                                      target: target, action: .unlock)
        var gate = RemoteGate()
        for occupied: Bool? in [nil, true] {
            check(gate.begin(lock, trigger: .manual, occupied: occupied, now: 0) == .blocked)
        }
        check(gate.begin(lock, trigger: .signalLost, occupied: false, now: 0) == .blocked)
        check(gate.begin(lock, trigger: .confirmedDeparture, occupied: false, now: 0) == .awaitingFeedback)
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 1) == .busy)
        let waiting = gate
        // Expiry discovered by a new attempt must latch review without starting it.
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 10) == .busy)
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 10.01) == .needsReview)
        check(gate.feedback(lock, at: 10, now: 11) == .needsReview)
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 30) == .needsReview)
        gate.acknowledgeReview()
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 31) == .awaitingFeedback)
        // Same request and target, opposite observed lock state.
        let stillLocked = RemoteGate.Request(id: next.id, target: target, action: .lock)
        check(gate.feedback(stillLocked, at: 32, now: 33) == .needsReview)
        check(gate.feedback(next, at: 33, now: 34) == .needsReview)

        gate = waiting
        check(gate.feedback(lock, at: 9, now: 10) == .matched)
        // Replays are blocked even during cooldown. A fresh retry can wait it out.
        let retry = RemoteGate.Request(id: next.id, target: target, action: .lock)
        var replayGate = gate
        check(replayGate.begin(lock, trigger: .manual, occupied: false, now: 11) == .blocked)
        check(replayGate.begin(retry, trigger: .manual, occupied: false, now: 12) == .cooldown)
        check(replayGate.begin(retry, trigger: .manual, occupied: false, now: 30) == .awaitingFeedback)
        check(replayGate.feedback(lock, at: 31, now: 32) == .needsReview)
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 29.99) == .cooldown)
        check(gate.begin(next, trigger: .manual, occupied: nil, now: 30) == .awaitingFeedback)
        check(gate.checkTimeout(now: 40.01) == .needsReview)
        check(gate.feedback(next, at: 39, now: 41) == .needsReview)
        for wrong: RemoteGate.Request? in [
            nil, .init(id: next.id, target: target, action: .lock),
            .init(id: lock.id, target: otherTarget, action: .lock),
            .init(id: lock.id, target: target, action: .unlock)
        ] {
            gate = waiting
            check(gate.feedback(wrong, at: 1, now: 2) == .needsReview)
            check(gate.begin(next, trigger: .manual, occupied: false, now: 40) == .needsReview)
            gate.acknowledgeReview()
            check(gate.begin(lock, trigger: .manual, occupied: false, now: 41) == .blocked)
        }
        for time in [0.0, 3, .nan] {
            gate = waiting
            check(gate.feedback(lock, at: time, now: 2) == .needsReview)
        }
        // 未知动作不能作为匹配的车辆回读，响应中的 application 仅为原始字符串。
        check(RemoteCommand.Window(rawValue: 99) == nil)
        let unknown = valid.replacingOccurrences(of: #""extra":1"#, with: #""application":"unknownCommand""#)
        check(result(unknown)?.application == "unknownCommand")
        gate = waiting
        check(gate.checkTimeout(now: 1) == .awaitingFeedback)
        check(gate.feedback(nil, at: 1, now: 2) == .needsReview)

        for occupied: Bool? in [nil, true] {
            gate = RemoteGate()
            check(gate.begin(lock, trigger: .confirmedDeparture, occupied: occupied, now: 0) == .blocked)
        }
        for (action, _, _) in samples where action != .lock {
            gate = RemoteGate()
            let request = RemoteGate.Request(id: next.id, target: target, action: action)
            check(gate.begin(request, trigger: .signalLost, occupied: false, now: 0) == .blocked)
            check(gate.begin(request, trigger: .confirmedDeparture, occupied: false, now: 0) == .blocked)
            check(gate.begin(request, trigger: .manual, occupied: false, now: 0) == .awaitingFeedback)
        }

        gate = waiting
        check(gate.checkTimeout(now: 10) == .awaitingFeedback)
        check(gate.feedback(lock, at: 10, now: 10) == .matched)
        check(gate.feedback(lock, at: 10, now: 11) == .idle)
        check(gate.begin(lock, trigger: .manual, occupied: false, now: 30) == .blocked)
        let replay = RemoteGate.Request(id: lock.id, target: otherTarget, action: .unlock)
        check(gate.begin(replay, trigger: .manual, occupied: false, now: 31) == .blocked)

        gate = waiting
        check(gate.feedback(lock, at: 9, now: 10.01) == .needsReview)
        check(gate.begin(next, trigger: .manual, occupied: false, now: 11) == .needsReview)
        gate.acknowledgeReview()
        check(gate.begin(next, trigger: .manual, occupied: false, now: 29) == .cooldown)
        check(gate.begin(lock, trigger: .manual, occupied: false, now: 30) == .blocked)
        check(gate.begin(next, trigger: .manual, occupied: false, now: 30) == .awaitingFeedback)
        check(gate.feedback(lock, at: 31, now: 31) == .needsReview)
        let baseline = count
        // A matching outer object must never rescue a different nested event or client.
        for token in [#""e""#, #""c""#] {
            let nested = valid.replacingOccurrences(of: token, with: #""other""#)
            check(result(#"{"data":\#(nested),"# + String(valid.dropFirst())) == nil)
        }

        // Same route, vehicle and request ID, but a different observed action.
        let mismatches: [(RemoteCommand, RemoteCommand)] = [
            (.acTarget(22), .acTarget(23)),
            (.seatHeating(.first, [.driver]), .seatHeating(.second, [.driver])),
            (.seatVent(.off, [.driver]), .seatVent(.off, [.passenger])),
            (.seek(start: true, seconds: 3), .seek(start: true, seconds: 4)),
            (.window(.vent), .window(.open))
        ]
        for (requested, observed) in mismatches {
            var subject = RemoteGate()
            let request = RemoteGate.Request(id: next.id, target: target, action: requested)
            let wrong = RemoteGate.Request(id: next.id, target: target, action: observed)
            check(subject.begin(request, trigger: .manual, occupied: false, now: 5) == .awaitingFeedback)
            subject.acknowledgeReview()
            check(subject.begin(lock, trigger: .confirmedDeparture, occupied: false, now: 6) == .busy)
            check(subject.feedback(wrong, at: 6, now: 7) == .needsReview)
            check(subject.feedback(request, at: 7, now: 8) == .needsReview)
            check(subject.begin(lock, trigger: .confirmedDeparture, occupied: false, now: 35) == .needsReview)
            subject.acknowledgeReview()
            check(subject.begin(request, trigger: .manual, occupied: false, now: 35) == .blocked)
            check(subject.begin(lock, trigger: .confirmedDeparture, occupied: false, now: 35) == .awaitingFeedback)
            check(subject.feedback(lock, at: 36, now: 37) == .matched)
        }

        for invalid in [Double.nan, .infinity, -.infinity, -1.0] {
            var subject = RemoteGate()
            check(subject.begin(lock, trigger: .manual, occupied: false, now: invalid) == .blocked)
            check(subject.begin(lock, trigger: .manual, occupied: false, now: 5) == .awaitingFeedback)
            var polling = subject
            var concurrent = subject
            check(polling.checkTimeout(now: invalid) == .needsReview)
            check(concurrent.begin(next, trigger: .manual, occupied: false, now: invalid) == .needsReview)
            check(subject.feedback(lock, at: 6, now: invalid) == .needsReview)
            check(subject.feedback(lock, at: 6, now: 7) == .needsReview)
        }

        // Only a successful begin represents a simulated send.
        for scenario in ["mismatch", "timeout", "duplicate", "unknown", "cooldown", "stale"] {
            var subject = RemoteGate()
            var sends = 0
            func attempt(_ request: RemoteGate.Request, occupied: Bool?, now: Double) -> RemoteGate.Decision {
                let decision = subject.begin(request, trigger: .confirmedDeparture, occupied: occupied, now: now)
                if decision == .awaitingFeedback { sends += 1 }
                return decision
            }
            let uncertain = ["mismatch", "timeout", "stale"].contains(scenario)
            if scenario == "unknown" {
                check(attempt(lock, occupied: nil, now: 5) == .blocked)
            } else {
                check(attempt(lock, occupied: false, now: 5) == .awaitingFeedback)
                switch scenario {
                case "mismatch":
                    check(subject.feedback(retry, at: 6, now: 7) == .needsReview)
                case "timeout":
                    check(subject.checkTimeout(now: 16) == .needsReview)
                case "stale":
                    check(subject.feedback(lock, at: 4, now: 7) == .needsReview)
                case "duplicate":
                    check(attempt(lock, occupied: false, now: 6) == .busy)
                    check(subject.feedback(lock, at: 7, now: 8) == .matched)
                case "cooldown":
                    check(subject.feedback(lock, at: 6, now: 7) == .matched)
                    check(attempt(retry, occupied: false, now: 34) == .cooldown)
                default: preconditionFailure()
                }
            }
            let expected: RemoteGate.Decision = uncertain ? .needsReview : .idle
            for now in [35.0, 120, 3600] {
                check(subject.checkTimeout(now: now) == expected)
                check(subject.feedback(lock, at: 6, now: now) == expected)
                if uncertain {
                    check(attempt(retry, occupied: false, now: now) == .needsReview)
                }
            }
            subject.acknowledgeReview()
            check(subject.checkTimeout(now: 3601) == .idle)
            check(attempt(lock, occupied: scenario == "unknown" ? nil : false, now: 3602) == .blocked)
            check(sends == (scenario == "unknown" ? 0 : 1))
        }
        print("Offline counterexamples: \(count - baseline) assertions")
        print("远程车控通过 \(count) 项检查")
    }
}
