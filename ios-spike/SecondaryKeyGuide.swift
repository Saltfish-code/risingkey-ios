import Foundation

struct SecondaryKeyGuide {
    enum Step: String, CaseIterable {
        case grant = "官方授权"
        case login = "副卡短信登录"
        case query = "只读查询 queryKey"
        case consent = "下载前确认 downloadKey"
        case ble = "BLE 握手观察"
        case rke = "RKE 挑战观察"
        case report = "脱敏报告"

        var index: Int { Self.allCases.firstIndex(of: self)! }

        var prompt: String {
            switch self {
            case .grant: return "保留备用钥匙。请车主在官方 App 给副卡授权手机钥匙，核对车辆和原钥匙。提示替换就停止。"
            case .login: return "到「我的 → 短信登录」，用副卡在本 App 获取验证码并登录，禁止借用官方 App 的码。确认换票成功后回到实测。"
            case .query: return "在「我的 → 接口与蓝牙诊断」核对目标车辆，只点「查询钥匙」。会清除本机旧编号和握手状态。不要初始化或下载。"
            case .consent: return "下载可能改变设备绑定，影响原钥匙。无法确认共存和恢复方式就停在只读。确认只开放观察记录，不执行下载。"
            case .ble: return "仅记录已有合法下载后的 AES 握手结果。没有材料就停止。扫描或连接成功不等于认证成功。"
            case .rke: return "只观察手动挑战响应，不点门锁动作。超时后断开，下次重连。挑战成功不代表开锁。"
            case .report: return "以下为手动点选时间（UTC）。重新开始会清空本轮。"
            }
        }

        // 首项为安全默认值，只有末项可以推进。
        var options: [String] {
            switch self {
            case .grant: return ["未核实", "提示替换或授权失败", "已授权且原钥匙可用"]
            case .login: return ["未登录", "发码失败", "登录或换票失败", "副卡换票成功"]
            case .query: return ["未查询", "车辆不符", "查询被拒", "未取得编号", "目标车已返回编号"]
            case .consent: return ["停在只读", "已核实共存与恢复，明确确认继续"]
            case .ble: return ["未观察", "下载失败或无材料", "握手失败", "握手认证成功"]
            case .rke: return ["未观察", "超时", "响应异常", "挑战成功"]
            case .report: return []
            }
        }

        var advice: String {
            switch self {
            case .grant: return "请车主在官方 App 核实授权和原钥匙状态。"
            case .login: return "核对副卡、网络和登录资格，勿频繁发码。"
            case .query: return "核实车辆、会话与授权，勿尝试下载。"
            case .consent: return "保留当前绑定，先核实官方换机政策。"
            case .ble: return "停止挑战，核实开通状态、下载结果和蓝牙权限。"
            case .rke: return "停止动作，断开后核对响应格式。"
            case .report: return ""
            }
        }
    }

    private(set) var step = Step.grant
    private var lines = ["副卡调试 · 手动记录 UTC"]
    var report: String { lines.joined(separator: "\n") }

    mutating func record(_ expected: Step, choice: Int, at date: Date = Date()) {
        let options = step.options
        guard expected == step, options.indices.contains(choice) else { return }
        let stamp = ISO8601DateFormatter().string(from: date)
        lines.append("\(stamp) · \(step.rawValue) · \(options[choice])")
        if choice != options.count - 1 {
            lines.append(step.advice)
            step = .report
        } else {
            step = Step.allCases[step.index + 1]
        }
        if step == .report { lines.append("\(stamp) · 报告生成") }
    }
}

#if os(iOS)
import SwiftUI

struct SecondaryKeyScreen: View {
    @Binding var guide: SecondaryKeyGuide
    @State private var choice = 0

    var body: some View {
        let step = guide.step
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("第 \(step.index + 1) / 7 步")
                Text(step.rawValue).font(.largeTitle.bold())
                Text(step.prompt).font(.title2)
                if step == .report {
                    Text(guide.report).textSelection(.enabled)
                    ShareLink(item: guide.report) { Text("分享报告") }
                        .buttonStyle(.borderedProminent)
                    Button("重新开始") { guide = SecondaryKeyGuide() }
                } else {
                    Text("只记录结果，不发请求或车控。可切换标签页，退出进程会清空记录。")
                    ForEach(step.options.indices, id: \.self) { index in
                        Button {
                            choice = index
                        } label: {
                            Text(step.options[index] + (index == 0 ? "（默认）" : ""))
                                .underline(choice == index)
                                .accessibilityAddTraits(choice == index ? .isSelected : [])
                                .font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(8)
                        }.buttonStyle(.bordered)
                    }
                    let stop = choice != step.options.count - 1
                    if stop { Text(step.advice).font(.headline) }
                    Button(stop ? "停止并生成报告" : step == .rke ? "生成报告" : "记录并继续") {
                        guide.record(step, choice: choice)
                        choice = 0
                    }.buttonStyle(.borderedProminent).controlSize(.large)
                }
            }.padding()
        }.navigationTitle("副卡隔离调试").navigationBarTitleDisplayMode(.inline)
    }
}
#endif
