import SwiftUI

/// Isolated preview. It has no network, login, Bluetooth or vehicle-control dependencies.
struct LocalControls: View {
    @Environment(\.dynamicTypeSize) private var typeSize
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
                    HStack(spacing: Design.gap) {
                        preview("上锁", "lock.fill", selected: locked) { locked = true }
                        preview("解锁", "lock.open.fill", selected: !locked) { locked = false }
                    }
                    Toggle(isOn: $finding) { Label("寻车", systemImage: "speaker.wave.2") }
                    Toggle(isOn: $trunk) { Label("后备箱开启", systemImage: "car.side.rear.open") }
                }
                Section("空调") {
                    Toggle(isOn: $climate) { Label("开启空调", systemImage: "fan") }
                    Stepper("目标温度 \(temperature)℃", value: $temperature, in: 16...30).disabled(!climate)
                    Toggle("后窗除霜", isOn: $defrost)
                }
                Section("座椅") {
                    seat("主驾", $driver)
                    seat("副驾", $passenger)
                }
                Section("车窗") {
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout()) : AnyLayout(HStackLayout())
                    layout {
                        ForEach(positions.indices, id: \.self) { index in
                            Button { windows = Array(repeating: index, count: 4) } label: {
                                Text("全部" + positions[index]).frame(maxWidth: .infinity, minHeight: 44)
                            }
                        }
                    }.buttonStyle(.borderless)
                    ForEach(sides.indices, id: \.self) { side in
                        Picker(sides[side], selection: $windows[side]) {
                            ForEach(positions.indices, id: \.self) { Text(positions[$0]).tag($0) }
                        }
                    }
                }
                Section("充电") {
                    Toggle(isOn: $charging) { Label("开始充电", systemImage: "bolt") }
                    Stepper("目标电量 \(limit)%", value: $limit, in: 50...100, step: 5)
                }
                Button("重置预览") {
                    locked = true; finding = false; trunk = false; climate = false; temperature = 24
                    defrost = false; windows = [0,0,0,0]; driver = 0; passenger = 0; charging = false; limit = 80
                }
            }.scrollContentBackground(.hidden).background(Design.background)
            .navigationTitle("车控预览")
            .safeAreaInset(edge: .top) {
                Label("未接通 · 仅本地预览，不发送指令", systemImage: "eye")
                    .font(.subheadline.bold()).frame(maxWidth: .infinity).padding(10).background(.thinMaterial)
            }
        }
    }
    private func preview(_ title: String, _ icon: String, selected: Bool,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack {
                Image(systemName: icon).font(.title2)
                Text(title)
            }.frame(maxWidth: .infinity, minHeight: 84)
                .foregroundStyle(selected ? Design.background : Design.accent)
                .background(selected ? Design.accent : Design.panel,
                            in: RoundedRectangle(cornerRadius: Design.radius))
        }.buttonStyle(.plain).accessibilityLabel(Text(title + "，本地预览，未接通"))
            .accessibilityAddTraits(selected ? .isSelected : [])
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
