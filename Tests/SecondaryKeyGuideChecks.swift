import Foundation

@main
enum SecondaryKeyGuideChecks {
    static func main() {
        typealias Step = SecondaryKeyGuide.Step
        var count = 0
        func check(_ ok: Bool, line: Int = #line) {
            precondition(ok, "Secondary guide failed at \(line)")
            count += 1
        }
        let date = Date(timeIntervalSince1970: 0)
        var guide = SecondaryKeyGuide()
        let order: [Step] = [.grant, .login, .query, .consent, .ble, .rke]
        let accepted = [2, 3, 4, 1, 3, 3]
        for (i, step) in order.enumerated() {
            check(guide.step == step)
            let before = guide.report
            guide.record(.report, choice: 0)
            guide.record(step, choice: -1)
            guide.record(step, choice: accepted[i] + 1)
            check(guide.report == before && guide.step == step)
            for choice in 0..<accepted[i] {
                var stopped = guide
                stopped.record(step, choice: choice, at: date)
                check(stopped.step == .report && stopped.report.contains(step.advice))
                let report = stopped.report
                stopped.record(.ble, choice: 3)
                check(stopped.report == report)
            }
            if step == .consent {
                guide.record(.ble, choice: 3)
                guide.record(.rke, choice: 3)
                check(guide.step == .consent && guide.report == before)
            }
            guide.record(step, choice: accepted[i], at: date)
        }
        check(guide.step == .report)
        // 精确白名单，任何额外字段、日志或账户数据都应失败。
        check(guide.report == """
        副卡调试 · 手动记录 UTC
        1970-01-01T00:00:00Z · 官方授权 · 已授权且原钥匙可用
        1970-01-01T00:00:00Z · 副卡短信登录 · 副卡换票成功
        1970-01-01T00:00:00Z · 只读查询 queryKey · 目标车已返回编号
        1970-01-01T00:00:00Z · 下载前确认 downloadKey · 已核实共存与恢复，明确确认继续
        1970-01-01T00:00:00Z · BLE 握手观察 · 握手认证成功
        1970-01-01T00:00:00Z · RKE 挑战观察 · 挑战成功
        1970-01-01T00:00:00Z · 报告生成
        """)
        print("SecondaryKeyGuideChecks: \(count) passed")
    }
}
