import SwiftUI
import UIKit

struct AccountPanel: View {
    @ObservedObject var access: OwnerAccess
    @State private var copied = false
    private let question = "请问是否有面向车主个人开发者的官方授权登录、只读车况接口与数字钥匙 SDK？如有，请提供申请入口、回调注册和设备兼容性要求。"

    var body: some View {
        Section("车主授权") {
            switch access.stage {
            case .unavailable:
                DisclosureGroup("未接入官方登录 · 查看官方渠道") {
                    Text("车主手册网站的登录只供该网站使用，不能给本 App 发放数字钥匙。短信登录与车主授权是独立流程。").font(Design.caption).foregroundStyle(Design.secondaryText)
                    Link("上汽车主手册与官方客服", destination: URL(string: "https://www.roewe.com.cn/manual/")!)
                    Link("飞凡汽车 · App Store", destination: URL(string: "https://apps.apple.com/cn/app/id1539398044")!)
                    Text(question).font(Design.caption).foregroundStyle(Design.secondaryText).textSelection(.enabled)
                    Button(copied ? "已复制，未发送" : "复制咨询内容") {
                        UIPasteboard.general.string = question
                        copied = true
                    }
                }
            case .signedOut, .expired, .denied:
                if access.stage == .expired { Text("本次授权已过期") }
                if access.stage == .denied { Text("未取得本车授权") }
                Button("通过厂商授权登录") { Task { await access.signIn() } }
            case .signingIn, .binding:
                ProgressView(access.stage == .signingIn ? "等待授权" : "等待本机绑定确认")
            case .choosing, .ready:
                if access.stage == .ready { Text("已取得本机授权，尚需车辆确认") }
                ForEach(access.vehicles, id: \.vehicle) { vehicle in
                    Button(vehicle.label.isEmpty ? "缺少可辨认的车辆名称" : vehicle.label) {
                        Task { await access.choose(vehicle.vehicle) }
                    }.disabled(vehicle.label.isEmpty || access.vehicles.filter { $0.label == vehicle.label }.count != 1)
                }
            }
            if access.stage != .unavailable && access.stage != .signedOut {
                Button("取消并退出本次授权", role: .destructive) { access.clear() }
            }
        }
    }
}
