import Foundation

@main
enum ReminderChecks {
    static func main() {
        let band = SignalBand(nearMedian: -50, middleMedian: -80)
        var watch = Watch(band: band, now: 0)
        var time = 0.0
        func feed(_ value: Int, _ count: Int) {
            for _ in 0..<count {
                _ = watch.observe(value, at: time, background: false)
                time += 1
            }
        }
        feed(-50, 6)
        precondition(watch.reminder == nil, "首次近处不是靠近")
        feed(-80, 7)
        for _ in 0..<5 { feed(-50, 1); feed(-80, 1) }
        precondition(watch.reminder == nil, "抖动不提醒")
        feed(-80, 3)
        feed(-50, 3)
        precondition(watch.reminder == nil, "连续中位数不足")
        feed(-50, 1)
        precondition(watch.reminder != nil && watch.approaches == 1)
        let first = watch.reminder!
        var stale = watch
        precondition(!stale.respond(to: first, confirm: true, at: time + 14))
        var paused = watch
        paused.suspend(.manual)
        precondition(paused.reminder == nil)
        var leaving = watch
        for i in 0..<6 { _ = leaving.observe(-80, at: time + Double(i), background: false) }
        precondition(leaving.reminder == nil)
        precondition(!watch.respond(to: first, confirm: false, at: time))
        precondition(watch.reminder == nil)
        feed(-50, 3)
        precondition(watch.reminder == nil, "取消后本轮不再提醒")
        feed(-80, 6)
        feed(-50, 6)
        precondition(watch.reminder == nil && watch.approaches == 1, "冷却")
        feed(-50, 20)
        precondition(watch.reminder == nil, "冷却结束不补发")
        feed(-80, 6)
        feed(-50, 6)
        precondition(watch.approaches == 2 && watch.reminder != nil, "远离复位")
        let second = watch.reminder!
        precondition(!watch.respond(to: first, confirm: true, at: time))
        precondition(watch.respond(to: second, confirm: true, at: time))
        precondition(!watch.respond(to: second, confirm: true, at: time))
        watch = Watch(band: band, now: time, nearCount: 2, farCount: 2, cooldown: 5)
        feed(-80, 4)
        feed(-50, 3)
        precondition(watch.reminder != nil)
        feed(-80, 3)
        feed(-50, 3)
        precondition(watch.approaches == 2)
        print("ReminderChecks passed (18)")
    }
}
