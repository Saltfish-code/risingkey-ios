import SwiftUI
import UniformTypeIdentifiers

struct SnapshotPanel: View {
    @State private var importing = false
    @State private var summary = ""

    var body: some View {
        Section {
            DisclosureGroup("历史车况 · 离线查看") {
                Text("仅检查已授权取得的脱敏 JSON，不登录、不联网、不发指令。结果不写入实测报告。").font(.footnote)
                Button("查看虚构示例") {
                    let example = #"{"isOnLine":0,"lock":{"vehLockingState":2},"period":{"bmsPackSocDsp":65,"imcuVehElecRng":300},"ac":{"acStatus":0}}"#
                    if let snapshot = try? VehicleSnapshot.read(Data(example.utf8)) {
                        summary = "示例数据 · 非真实车辆\n" + snapshot.summary(now: Date())
                    }
                }
                Button("选择车况文件") { importing = true }
                if !summary.isEmpty {
                    Text(summary).font(.callout)
                    Button("清除显示") { summary = "" }
                }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { selection in
            do {
                let url = try selection.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let data = try handle.read(upToCount: 65537) ?? Data()
                summary = try VehicleSnapshot.read(data).summary(now: Date())
            } catch {
                summary = "未导入。请选择不超过 64 KB 的规范化车况 JSON。"
            }
        }
    }
}
