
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
            var calibrationRow = nearRow
            if guide.pocket {
                for second in 0..<5 { calibrationRow.buckets[target]?.samples[second] = -69 }
            }
            guide.finish(calibrationRow, target: target, environment: "地库")
            precondition(guide.reports.last == """
            #\(step) 地库 · \(guide.carry) · 原位标定 · 状态不明
            开始 1970-01-01T00:00:00Z
            时长 20s · 回调 5 · 目标 5
            逐秒 dBm \(step == 1 ? "-61,-61,-61,-61,-61" : "-69,-69,-69,-69,-69"),–,–,–,–,–,–,–,–,–,–,–,–,–,–,–
            观察：目标回调 5 次，有效信号 5 个秒格
            原因未定：单轮无法判断车辆是否停播、系统是否限制回调或官方钥匙是否干扰。请在相同条件下复测。
            \(step == 1 ? "手持原位中位数 -61.0 dBm" : "原位中位数 · 手持 -61.0 dBm · 口袋 -69.0 dBm · 口袋相对手持 -8.0 dB")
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
    precondition(guide.export.contains("观察：未记录任何蓝牙回调"))
    precondition(FieldReport.interpret(screen, target: nil).contains("未选目标"))
    var sparse = screen
    sparse.add(UUID(), name: "private", rssi: -70, elapsed: 1)
    let other = FieldReport.interpret(sparse, target: target)
    precondition(other.contains("未记录目标回调") && other.contains("15 秒段"))
    precondition(!other.contains("private") && !other.contains(target.uuidString))
    sparse.add(target, name: nil, rssi: 127, elapsed: 2)
    sparse.interrupted = true
    let partial = FieldReport.interpret(sparse, target: target)
    precondition(partial.contains("采集不完整") && partial.contains("有效信号 0 个秒格"))
    var retry = FieldGuide()
    retry.choose(pocket: true)
    retry.start(zero)
    retry.finish(nearRow, target: target, environment: "地库")
    precondition(retry.calibration == "口袋原位中位数 -61.0 dBm" && retry.nextCarry == "手持")
    retry.retry()
    retry.start(zero)
    retry.finish(nearRow, target: nil, environment: "地库")
    precondition(retry.calibration == nil && !retry.canAdvance && retry.issue?.contains("口袋") == true)
    retry.retry()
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

    screen.interrupted = false
    screen.wallSeconds = 45
    for (before, after, hint) in [(5, 6, "锁前检查不足"), (6, 5, "返回后复核不足")] {
        retry.start(zero)
        screen.secondsBefore = before
        screen.secondsAfter = after
        let start = zero.addingTimeInterval(Double(before))
        retry.phase(active: false, at: start)
        retry.phase(active: true, at: start.addingTimeInterval(45))
        retry.finish(screen, target: target, environment: "地库")
        precondition(!retry.canAdvance && retry.issue?.hasPrefix(hint) == true)
        precondition(retry.reports.last?.contains(hint) == true)
        retry.retry()
    }

    let sentinels = ["account-fixture", "password-fixture", "token-fixture", "00000000000",
                     "VINTEST0000000000", "BLE-fixture", target.uuidString, "12.34567", "-98.76543"]
    let injected = sentinels.joined(separator: "\n")
    var privacy = FieldGuide()
    privacy.start(zero)
    privacy.finish(nearRow, target: target, environment: "地库\n" + injected)
    privacy.advance()
    privacy.start(zero)
    privacy.phase(active: false, at: zero.addingTimeInterval(6))
    privacy.phase(active: true, at: zero.addingTimeInterval(51))
    var paired = Capture(mode: .unknown, trial: .screen)
    paired.paired = true
    paired.secondsBefore = 6
    paired.secondsAfter = 6
    paired.wallSeconds = 45
    paired.seconds = 45
    paired.positioning.record(at: 1, good: true, area: .inside)
    paired.add(target, name: injected, rssi: -67, elapsed: 1, hasService: true)
    privacy.finish(paired, target: target, environment: "室外")
    precondition(privacy.export.contains("未记录") && privacy.export.contains("逐秒 dBm –,-67"))
    precondition(paired.diagnostic.contains("停车区内"))
    precondition(!privacy.export.contains("停车区") && !privacy.export.contains("定位"))
    precondition(privacy.export.contains("后台 1970-01-01T00:00:06Z"))
    precondition(privacy.export.contains("前台 1970-01-01T00:00:51Z"))

    let measurements = [
        "目标回调 5 次，后台 1 次，已结束的后台时段合计 45 秒",
        "0.5 米 · 5/20 秒有读数 · 中位数 -61.0 dBm",
        "逐秒 dBm（– 表示无读数） " + nearRow.series(target),
        "靠近 ≥ -62.0 · 远离 ≤ -72.0 dBm",
        "秒/前后台/信号 1/前/-61 dBm 2/后/信号未知"
    ].joined(separator: "\n")
    let mixed = "12:34:56 " + injected + "\n" + measurements + "\n" + measurements.components(separatedBy: "\n")[0] + " token-fixture"
    let shared = FieldReport.calibration(mixed)
    precondition(shared == "无感验证 · 蓝牙信号\n" + measurements)
    for value in sentinels {
        precondition(!privacy.export.contains(value) && !shared.contains(value))
    }
    print("FieldGuide checks passed")
}
