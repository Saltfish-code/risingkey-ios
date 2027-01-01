import Foundation

@main
struct CarCommandChecks {
    static func main() throws {
        var count = 0
        func check(_ condition: Bool, _ message: String = "", line: UInt = #line) {
            precondition(condition, "车控指令检查失败 \(message)", line: line)
            count += 1
        }

        // MARK: CarCommandAdmission

        let accepted: CarCommandAdmission = .accepted
        check(accepted.isAccepted, "admission accepted")
        check(accepted.rejectionReason == nil, "admission accepted no reason")
        let rejected: CarCommandAdmission = .rejected("x")
        check(!rejected.isAccepted, "admission rejected")
        check(rejected.rejectionReason == "x", "admission reason")

        // MARK: CarJSON

        let sample: CarJSON = .object(["a": 1, "b": "x", "c": .bool(true), "d": .array([.int(2), .null])])
        let encoded = sample.encodedString()
        check(encoded == #"{"a":1,"b":"x","c":true,"d":[2,null]}"#, "sorted compact json")
        check(CarJSON.parse(encoded ?? "") == sample, "roundtrip")
        check(CarJSON.parse(#"{"n":"12","b":"1","f":2.5}"#)?.objectValue?["n"]?.intValue == 12, "string int")
        check(CarJSON.parse(#"{"n":"12","b":"1","f":2.5}"#)?.objectValue?["b"]?.boolValue == true, "string bool")
        check(CarJSON.parse(#"{"n":"12","b":"1","f":2.5}"#)?.objectValue?["f"]?.doubleValue == 2.5, "double")
        check(CarJSON.parse("not json") == nil, "bad json")
        check(CarJSON.parse("{}")?.scalarSummary == "", "empty summary")
        check(CarJSON.object(["k": .int(3)]).scalarSummary == "k=3", "scalar summary")
        check(CarJSON.object(["nested": .object(["a": 1])]).scalarSummary == "nested=…", "nested hidden")

        // MARK: CarCommand validation

        let valid: [CarCommand] = [
            .lock(locked: true), .climatePower(on: false), .climateTarget(celsius: 22),
            .climateTarget(celsius: 22.5), .rearDefrost(on: true), .frontDefrost(on: false),
            .seatHeat(seat: .driver, level: 0), .seatVent(seat: .passenger, level: 3),
            .windows(action: .vent, targets: Set(CarWindow.allCases)), .trunkOpen,
            .seek(start: true, seconds: 3), .seek(start: false, seconds: 0), .sunShade(open: true)
        ]
        for command in valid { check(command.validated() == command, "valid \(command)") }
        let invalid: [CarCommand] = [
            .climateTarget(celsius: 17.5), .climateTarget(celsius: 32.5), .climateTarget(celsius: 22.3),
            .climateTarget(celsius: .nan), .seatHeat(seat: .driver, level: 4),
            .seatVent(seat: .passenger, level: -1), .windows(action: .open, targets: []),
            .windows(action: .vent, targets: [.frontLeft, .rearRight]), .windows(action: .close, targets: [.rearLeft]),
            .seek(start: true, seconds: 0), .seek(start: true, seconds: 61), .seek(start: false, seconds: -1)
        ]
        for command in invalid { check(command.validated() == nil, "invalid \(command)") }
        check(CarCommand.lock(locked: false).requiresConfirmation, "unlock confirm")
        check(!CarCommand.lock(locked: true).requiresConfirmation, "lock no confirm")
        check(CarCommand.trunkOpen.requiresConfirmation, "trunk confirm")
        check(CarCommand.seek(start: true, seconds: 3).requiresConfirmation, "seek confirm")
        check(!CarCommand.seek(start: false, seconds: 0).requiresConfirmation, "stop seek")
        check(CarCommand.seatHeat(seat: .driver, level: 2).label == "主驾座椅加热 2 档", "label")
        check(CarCommand.lock(locked: true).contractType == "lock", "contract type")

        // MARK: Policy: happy path pending -> confirmed

        var policy = CommandRunPolicy()
        let lock = CommandRunPolicy.Intent(requestKey: "k1", contractType: "lock", label: "上锁")
        check(policy.begin(lock, now: 0) == .submit, "begin")
        check(policy.isBusy, "busy while submitting")
        check(policy.begin(CommandRunPolicy.Intent(requestKey: "k2", contractType: "lock", label: "上锁"), now: 1) == .busy, "busy blocks")
        let pending = policy.submitted(commandId: "cmd_1", now: 1)
        check(pending?.status == .pending && pending?.id == "cmd_1", "pending receipt")
        check(policy.pendingCommandId == "cmd_1", "pending id")
        check(policy.pollTick(now: 1.2) == .wait(interval: 0.4), "tick wait")
        check(policy.pollTick(now: 1.6) == .wait(interval: 0.4), "tick wait 2")
        check(policy.apply(.pending, now: 2) == nil, "pending no receipt")
        check(policy.isBusy, "still busy")
        let confirmed = policy.apply(.confirmed(detail: "ok"), now: 3)
        check(confirmed?.status == .confirmed && confirmed?.error == nil, "confirmed")
        check(!policy.isBusy && !policy.needsReview, "idle after confirmed")
        check(policy.begin(CommandRunPolicy.Intent(requestKey: "k2", contractType: "lock", label: "上锁"), now: 3.5) == .cooldown(retryAfter: 1), "cooldown")
        check(policy.begin(CommandRunPolicy.Intent(requestKey: "k3", contractType: "lock", label: "上锁"), now: 5) == .submit, "after cooldown")
        check(policy.submissionFailed(.commandRejected, certain: true, now: 6)?.status == .failed, "certain failure")
        check(!policy.isBusy && !policy.needsReview, "idle after failed")

        // MARK: Duplicate keys never resubmit, even after cooldown/review
        check(policy.begin(CommandRunPolicy.Intent(requestKey: "k1", contractType: "lock", label: "上锁"), now: 100) == .duplicate, "duplicate key")

        // MARK: Submission outcome uncertain -> needsReview, blocks until ack
        var review = CommandRunPolicy()
        let unlock = CommandRunPolicy.Intent(requestKey: "u1", contractType: "lock", label: "解锁", highRisk: true)
        check(review.begin(unlock, now: 0) == .submit, "begin unlock")
        let uncertain = review.submissionFailed(.commandTimeout, certain: false, now: 1)
        check(uncertain?.status == .needsReview, "uncertain -> needsReview")
        check(review.needsReview, "blocked")
        check(review.begin(CommandRunPolicy.Intent(requestKey: "u2", contractType: "lock", label: "上锁"), now: 100) == .needsReview, "needsReview blocks")
        review.acknowledgeReview(now: 200)
        check(!review.needsReview, "ack clears")
        check(review.begin(CommandRunPolicy.Intent(requestKey: "u2", contractType: "lock", label: "上锁"), now: 201) == .cooldown(retryAfter: 4), "high risk cooldown after ack")
        check(review.begin(CommandRunPolicy.Intent(requestKey: "u2", contractType: "lock", label: "上锁"), now: 205) == .submit, "high risk after cooldown")

        // MARK: Invalid commandId -> needsReview
        var invalidId = CommandRunPolicy()
        check(invalidId.begin(lock, now: 0) == .submit, "begin")
        let bad = invalidId.submitted(commandId: "has space", now: 1)
        check(bad?.status == .needsReview, "invalid id review")
        check(invalidId.needsReview, "invalid id blocked")
        check(invalidId.submitted(commandId: "cmd_x", now: 2) == nil, "not submitting anymore")

        // MARK: Timeout -> needsReview with timeout receipt
        var slow = CommandRunPolicy()
        check(slow.begin(lock, now: 0) == .submit, "begin")
        check(slow.submitted(commandId: "cmd_slow", now: 1)?.status == .pending, "pending")
        check(slow.pollTick(now: 15.99) == .wait(interval: 0.4), "under timeout")
        check(slow.pollTick(now: 16) == .timedOut, "timeout at boundary")
        check(slow.lastReceipt?.status == .timeout && slow.lastReceipt?.id == "cmd_slow", "timeout receipt")
        check(slow.lastReceipt?.error == .commandTimeout, "timeout error code")
        check(slow.needsReview, "timeout blocks")
        check(slow.blockedLabel == "上锁", "timeout keeps blocked label")
        check(slow.apply(.confirmed(detail: "late"), now: 17) == nil, "late result ignored until ack? no, state is needsReview so nil")
        slow.acknowledgeReview(now: 20)
        check(!slow.needsReview, "ack clears needsReview")
        check(slow.blockedLabel == nil, "ack clears blocked label")
        check(slow.begin(CommandRunPolicy.Intent(requestKey: "k-timeout-after", contractType: "lock", label: "上锁"), now: 20.5) == .cooldown(retryAfter: 1), "cooldown after timeout ack")
        check(slow.begin(CommandRunPolicy.Intent(requestKey: "k-timeout-after2", contractType: "lock", label: "上锁"), now: 21.5) == .submit, "submit after cooldown")

        // MARK: Unknown result -> needsReview
        var unknown = CommandRunPolicy()
        check(unknown.begin(lock, now: 0) == .submit, "begin")
        _ = unknown.submitted(commandId: "cmd_unknown", now: 1)
        let unknownReceipt = unknown.apply(.unknown(detail: "code=7"), now: 2)
        check(unknownReceipt?.status == .needsReview && unknownReceipt?.detail == "code=7", "unknown review")
        check(unknown.needsReview, "unknown blocks")

        // MARK: Unknown channel defaults to intent channel
        var channelPolicy = CommandRunPolicy()
        let bleIntent = CommandRunPolicy.Intent(requestKey: "b1", contractType: "lock", label: "上锁", channel: .ble)
        check(channelPolicy.begin(bleIntent, now: 0) == .submit, "ble begin")
        check(channelPolicy.submitted(commandId: "ble_1", now: 1)?.channel == .ble, "ble channel kept")

        // MARK: Out-of-order calls are ignored
        var idle = CommandRunPolicy()
        check(idle.submitted(commandId: "x", now: 1) == nil, "no submit no accept")
        check(idle.apply(.confirmed(detail: nil), now: 1) == nil, "no waiting no apply")
        check(idle.submissionFailed(.unknown, certain: true, now: 1) == nil, "no submit no fail")
        check(idle.pollTick(now: 1) == .notWaiting, "no waiting no tick")
        check(idle.begin(CommandRunPolicy.Intent(requestKey: "", contractType: "lock", label: "上锁"), now: 1) == .needsReview, "empty key rejected")
        check(idle.begin(lock, now: .nan) == .needsReview, "nan time rejected")

        // MARK: Clock going backwards while waiting does not time out
        var backwards = CommandRunPolicy()
        check(backwards.begin(lock, now: 10) == .submit, "begin")
        _ = backwards.submitted(commandId: "cmd_b", now: 11)
        check(backwards.pollTick(now: 10.5) == .wait(interval: 0.4), "backwards waits")
        check(backwards.pollTick(now: 26) == .timedOut, "eventual timeout")

        print("车控指令与策略通过 \(count) 项检查")
    }
}
