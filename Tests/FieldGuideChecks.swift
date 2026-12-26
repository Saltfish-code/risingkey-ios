
do {
    let target = UUID()
    let zero = Date(timeIntervalSince1970: 0)
    var guide = FieldGuide()
    precondition(guide.stage == .ready && !guide.pocket && guide.number == 1)
    guide.advance()
    precondition(guide.leg == .near)
    guide.start(zero)
    guide.start(zero.addingTimeInterval(1))
    precondition(guide.remaining(zero) == 20 && guide.remaining(zero.addingTimeInterval(21)) == 0)
    var nearRow = Capture(mode: .unknown, trial: .near)
    nearRow.seconds = 20
    nearRow.wallSeconds = 20
    guide.finish(nearRow, target: target, environment: "private")
    precondition(guide.issue != nil && !guide.canAdvance)
    guide.retry()
    precondition(guide.stage == .ready && guide.reports.count == 1)
    for second in 0..<5 {
        nearRow.add(target, name: "private", rssi: -61, elapsed: Double(second))
    }
    var screen = Capture(mode: .unknown, trial: .screen)
    screen.wallSeconds = 45
    screen.secondsBefore = 6
    screen.seconds = 45
    screen.secondsAfter = 6
    for step in 1...8 {
        precondition(guide.number == step && guide.pocket == (step > 4))
        guide.start(zero)
        if guide.leg == .near {
            guide.finish(nearRow, target: target, environment: "地库")
            precondition(guide.reports.last == """
            #\(step) 地库 · \(guide.carry) · 原位标定 · 状态不明
            开始 1970-01-01T00:00:00Z
            时长 20s · 回调 5 · 目标 5
            逐秒 dBm -61,-61,-61,-61,-61,–,–,–,–,–,–,–,–,–,–,–,–,–,–,–
            """)
        } else {
            guide.mark(zero)
            precondition(guide.marked == nil && guide.remaining(zero) == 6)
            guide.phase(active: false, at: zero.addingTimeInterval(6))
            precondition(guide.remaining(zero.addingTimeInterval(7)) == 44)
            guide.phase(active: true, at: zero.addingTimeInterval(51))
            precondition(guide.remaining(zero.addingTimeInterval(52)) == 5)
            if guide.leg == .out { guide.mark(zero.addingTimeInterval(52)) }
            guide.finish(screen, target: target, environment: "室外")
            if guide.leg == .back {
                precondition(!guide.canAdvance)
                guide.mark(zero.addingTimeInterval(58))
            }
            guide.mark(zero.addingTimeInterval(59))
        }
        precondition(guide.canAdvance)
        guide.advance()
    }
    precondition(guide.stage == .done && guide.reports.count == 9)
    precondition(guide.export.components(separatedBy: "已走到最远处 1970-01-01T00:00:52Z").count == 3)
    precondition(guide.export.components(separatedBy: "已回到车边 1970-01-01T00:00:58Z").count == 3)
    precondition(!guide.export.contains("private") && !guide.export.contains(target.uuidString))
    precondition(guide.export.contains("没有后台回调"))
    var retry = FieldGuide()
    retry.choose(pocket: true)
    retry.start(zero)
    retry.finish(nearRow, target: target, environment: "地库")
    retry.advance()
    precondition(retry.pocket && retry.leg == .still)
    for interrupted in [true, false] {
        retry.start(zero)
        screen.interrupted = interrupted
        screen.wallSeconds = 44
        retry.phase(active: false, at: zero)
        retry.phase(active: true, at: zero.addingTimeInterval(44))
        retry.finish(screen, target: target, environment: "地库")
        precondition(retry.issue != nil && !retry.canAdvance)
        retry.retry()
    }
    print("FieldGuide checks passed")
}
