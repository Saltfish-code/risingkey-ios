import SwiftUI

/// Isolated preview. It has no network, login, Bluetooth or vehicle-control dependencies.
struct LocalControls: View {
    @State private var locked = true
    @State private var finding = false
    @State private var trunk = false
    @State private var climate = false
    @State private var temperature = 24
    @State private var defrost = false
    @State private var windows = [0,0,0,0]
    @State private var driver = 0
    @State private var passenger = 0
    @State private var charging = false
    @State private var limit = 80
    private let sides = ["左前","右前","左后","右后"]
    private let positions = ["关闭","通风","打开"]

    var body: some View {
        NavigationStack {
            Form {
                Section("门锁与寻车") {
                    Picker("车门", selection: $locked) {
                        Text("上锁").tag(true)
                        Text("解锁").tag(false)
                    }.pickerStyle(.segmented)
                    Toggle("寻车", isOn: $finding)
                    Toggle("后备箱开启", isOn: $trunk)
                }
                Section("空调") {
                    Toggle("开启空调", isOn: $climate)
                    Stepper("目标温度 \(temperature)℃", value: $temperature, in: 16...30).disabled(!climate)
                    Toggle("后窗除霜", isOn: $defrost)
                }
                Section("座椅") {
                    seat("主驾", $driver)
                    seat("副驾", $passenger)
                }
                Section("车窗") {
                    HStack {
                        ForEach(positions.indices, id: \.self) { index in
                            Button("全部" + positions[index]) { windows = Array(repeating: index, count: 4) }
                        }
                    }.buttonStyle(.borderless)
                    ForEach(sides.indices, id: \.self) { side in
                        Picker(sides[side], selection: $windows[side]) {
                            ForEach(positions.indices, id: \.self) { Text(positions[$0]).tag($0) }
                        }
                    }
                }
                Section("充电") {
                    Toggle("开始充电", isOn: $charging)
                    Stepper("目标电量 \(limit)%", value: $limit, in: 50...100, step: 5)
                }
                Button("重置预览") {
                    locked = true; finding = false; trunk = false; climate = false; temperature = 24
                    defrost = false; windows = [0,0,0,0]; driver = 0; passenger = 0; charging = false; limit = 80
                }
            }.navigationTitle("车控预览")
            .safeAreaInset(edge: .top) {
                Label("仅本地预览 · 不发送任何指令", systemImage: "eye")
                    .font(.subheadline.bold()).frame(maxWidth: .infinity).padding(10).background(.thinMaterial)
            }
        }
    }
    private func seat(_ title: String, _ value: Binding<Int>) -> some View {
        Picker(title, selection: value) {
            Text("关闭").tag(0)
            ForEach(1...3, id: \.self) { n in
                Text("通风 \(n) 档").tag(n)
                Text("加热 \(n) 档").tag(-n)
            }
        }
    }
}
