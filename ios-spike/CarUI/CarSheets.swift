import SwiftUI

// MARK: - 车窗

struct WindowsSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p
    @State private var selection: CarWindowAction = .vent

    private var windows: CarSnapshot.Windows? { store.snapshot.security?.windows }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "车窗", subtitle: "选择后一次性下发到四个车窗") { dismiss() }

                HStack(spacing: 8) {
                    ForEach(CarWindow.allCases, id: \.self) { window in
                        windowCell(window)
                    }
                }

                VStack(spacing: 8) {
                    optionRow(.close, icon: "rectangle", detail: "四个车窗全部关闭")
                    optionRow(.vent, icon: "wind", detail: "四窗留出一条缝通风")
                    optionRow(.open, icon: "arrow.up.left.and.arrow.down.right", detail: "四个车窗全部打开")
                }

                Button {
                    store.send(.windows(action: selection, targets: Set(CarWindow.allCases)))
                    dismiss()
                } label: {
                    Text("确定 · \(selection.label)").frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(CarPrimaryButtonStyle())

                Text("车窗动作会移动玻璃，请确认车内和车旁无人、无夹挡物。")
                    .font(.system(size: 11)).foregroundStyle(p.text3)
            }
            .padding(18)
        }
    }

    private func windowCell(_ window: CarWindow) -> some View {
        let value = windows?[window]
        let text: String
        switch value {
        case .some(0): text = "已关"
        case .some(1): text = "通风"
        case .some(2): text = "全开"
        default: text = "未知"
        }
        return VStack(spacing: 4) {
            Text(window.label.replacingOccurrences(of: "窗", with: ""))
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(p.text3)
            Text(text).font(.system(size: 13, weight: .bold)).foregroundStyle(value == 0 ? p.text2 : p.accent)
        }
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
    }

    private func optionRow(_ action: CarWindowAction, icon: String, detail: String) -> some View {
        let selected = selection == action
        return Button {
            selection = action
        } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(selected ? p.accent : p.text2)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(selected ? p.accentSoft : p.surface2))
                VStack(alignment: .leading, spacing: 2) {
                    Text(action.label).font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
                    Text(detail).font(.system(size: 11)).foregroundStyle(p.text3)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? p.accent : p.text3)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 56)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? p.accentSoft.opacity(0.6) : p.surface2)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 胎压与门窗

struct TiresDoorsSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    private var snapshot: CarSnapshot { store.snapshot }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "胎压与门窗", subtitle: "正常胎压参考 2.3–2.6 bar，以车机提示为准") { dismiss() }

                VStack(spacing: 10) {
                    ForEach(CarCorner.allCases, id: \.self) { corner in
                        tireRow(corner)
                    }
                }
                .carCard(padding: 6, radius: 20)

                VStack(spacing: 0) {
                    statusRow(icon: "lock", title: "车门锁", value: lockText, warn: false)
                    Divider().overlay(p.hairline)
                    statusRow(icon: "car.rear", title: "后备箱", value: trunkText, warn: snapshot.security?.trunkOpen == true)
                    Divider().overlay(p.hairline)
                    statusRow(icon: "rectangle.split.3x1", title: "车窗", value: windowText, warn: snapshot.security?.anyWindowOpen == true)
                }
                .carCard(padding: 4, radius: 20)

                Text("胎压低于 2.0 bar 或高于 2.9 bar 会标黄；数值异常时请以车机仪表为准。")
                    .font(.system(size: 11)).foregroundStyle(p.text3)
            }
            .padding(18)
        }
    }

    private func tireRow(_ corner: CarCorner) -> some View {
        let reading = snapshot.tires?[corner]
        let bar = reading?.bar
        let low = bar.map { $0 < 2.0 } ?? false
        let high = bar.map { $0 > 2.9 } ?? false
        return HStack(spacing: 10) {
            Text(corner.label).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text2).frame(width: 40, alignment: .leading)
            Text(bar.map { String(format: "%.2f", $0) } ?? "--")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(low || high ? p.amber : p.text)
            Text("bar").font(.system(size: 11, weight: .medium)).foregroundStyle(p.text3)
            Spacer()
            Text(reading?.tempC.map { String(format: "%.0f°C", $0) } ?? "--")
                .font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2)
            if low || high {
                Text(low ? "偏低" : "偏高")
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(p.amber)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(p.amberSoft))
            } else {
                Text("正常").font(.system(size: 11, weight: .semibold)).foregroundStyle(p.mint)
            }
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 46)
    }

    private var lockText: String {
        switch snapshot.security?.locked {
        case .some(true): return "已上锁"
        case .some(false): return "已解锁"
        case .none: return "未知"
        }
    }

    private var trunkText: String {
        switch snapshot.security?.trunkOpen {
        case .some(true): return "已打开"
        case .some(false): return "已关闭"
        case .none: return "未知"
        }
    }

    private var windowText: String {
        let values = snapshot.security?.windows
        let list = [values?.fl, values?.fr, values?.rl, values?.rr]
        if list.allSatisfy({ $0 == 0 }) { return "全部关闭" }
        if list.allSatisfy({ $0 == nil }) { return "未知" }
        let open = list.compactMap { $0 }.filter { $0 > 0 }.count
        return "\(open) 个未关"
    }

    private func statusRow(icon: String, title: String, value: String, warn: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text2).frame(width: 22)
            Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text)
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(warn ? p.amber : p.text2)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
    }
}

// MARK: - 停放位置

struct ParkingSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    private var location: CarSnapshot.Location? { store.snapshot.location }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "停放位置", subtitle: "静态示意，真实地图待接入") { dismiss() }

                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(LinearGradient(colors: [p.surface2, p.surface], startPoint: .topLeading, endPoint: .bottomTrailing))
                    Path { path in
                        for index in 0..<5 {
                            let y = 30 + CGFloat(index) * 34
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: 400, y: y + 18))
                        }
                    }
                    .stroke(p.line2, lineWidth: 1)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    VStack(spacing: 6) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(p.accent)
                        Text(location?.title ?? "位置未知")
                            .font(.system(size: 16, weight: .bold)).foregroundStyle(p.text)
                        Text([location?.subtitle, location?.parkedLabel].compactMap { $0 }.joined(separator: " · "))
                            .font(.system(size: 12, weight: .medium)).foregroundStyle(p.text2)
                    }
                }
                .frame(height: 180)

                VStack(spacing: 0) {
                    infoRow("位置", location?.title ?? "未知")
                    Divider().overlay(p.hairline)
                    infoRow("停放点", location?.parkedLabel ?? location?.subtitle ?? "未知")
                    Divider().overlay(p.hairline)
                    infoRow("坐标", coordinateText)
                    Divider().overlay(p.hairline)
                    infoRow("停放时长", parkedSinceText)
                }
                .carCard(padding: 4, radius: 20)

                Button {
                    store.send(.seek(start: true, seconds: 3))
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "megaphone.fill").font(.system(size: 13, weight: .bold))
                        Text("寻车 · 闪灯鸣笛 3 秒").frame(maxWidth: .infinity)
                    }
                    .frame(minHeight: 48)
                }
                .buttonStyle(CarPrimaryButtonStyle())

                Text("地图与地名逆解析尚未接入；有坐标时如实显示，没有就显示未知。")
                    .font(.system(size: 11)).foregroundStyle(p.text3)
            }
            .padding(18)
        }
    }

    private var coordinateText: String {
        guard let lat = location?.lat, let lng = location?.lng else { return "未知" }
        return String(format: "%.4f, %.4f", lat, lng)
    }

    private var parkedSinceText: String {
        guard let since = location?.parkedSince else { return "未知" }
        let minutes = max(0, Int(Date().timeIntervalSince(since) / 60))
        if minutes < 60 { return "\(minutes) 分钟" }
        return "\(minutes / 60) 小时 \(minutes % 60) 分钟"
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(p.text2)
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text).lineLimit(1)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 42)
    }
}

// MARK: - 数字钥匙

struct DigitalKeySheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    private var key: VehicleKeyState { store.keyState }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                CarSheetHeader(title: "数字钥匙", subtitle: statusSubtitle) { dismiss() }
                headerCard
                healthCard
                infoCard
                Text("无感解锁、RKE 与感应距离由现有无感引擎负责；此页目前通过 VehicleKeyBridge 适配器读取状态。未接入真实引擎时显示的是预览替身数据。")
                    .font(.system(size: 11))
                    .foregroundStyle(p.text3)
            }
            .padding(18)
        }
    }

    private var headerCard: some View {
        HStack(spacing: 12) {
            CarKeyGlyph(size: 24)
                .foregroundStyle(key.canSendRKE ? p.accent : p.text3)
                .frame(width: 48, height: 48)
                .background(Circle().fill(key.canSendRKE ? p.accentSoft : p.surface2))
            VStack(alignment: .leading, spacing: 3) {
                Text(bleTitle).font(.system(size: 15, weight: .bold)).foregroundStyle(p.text)
                Text(healthText).font(.system(size: 12, weight: .medium)).foregroundStyle(key.healthIsWarning ? p.amber : p.text2)
            }
            Spacer()
            CarPill(text: pillText, color: pillColor, background: pillBackground)
        }
        .carCard(padding: 14, radius: 20)
    }

    private var pillText: String {
        key.keyStatus == .active ? "钥匙有效" : keyStatusText
    }

    private var pillColor: Color {
        key.keyStatus == .active ? p.mint : p.amber
    }

    private var pillBackground: Color {
        key.keyStatus == .active ? p.mintSoft : p.amberSoft
    }

    private var passiveBinding: Binding<Bool> {
        Binding(get: { self.key.passiveArmed }, set: { value in
            Task { @MainActor in try? await self.store.keyBridge.setPassiveArmed(value) }
        })
    }

    private var healthCard: some View {
        VStack(spacing: 0) {
            Toggle(isOn: passiveBinding) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("无感解锁").font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
                    Text("靠近车辆自动解锁，离开后由车端决定落锁")
                        .font(.system(size: 11)).foregroundStyle(p.text3)
                }
            }
            .tint(p.mint)
            .padding(.horizontal, 12)
            .frame(minHeight: 56)

            Divider().overlay(p.hairline)
            sensitivitySection
        }
        .carCard(padding: 4, radius: 20)
    }

    private var sensitivitySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("感应距离").font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
            HStack(spacing: 6) {
                ForEach(KeySensitivity.allCases, id: \.self) { level in
                    sensitivityButton(level)
                }
            }
            Text("5 档对应原厂标定资料；默认第 3 档「默认」。")
                .font(.system(size: 11)).foregroundStyle(p.text3)
        }
        .padding(12)
    }

    private func sensitivityButton(_ level: KeySensitivity) -> some View {
        let selected = key.sensitivity == level
        return Button {
            Task { @MainActor in try? await store.keyBridge.setSensitivity(level) }
        } label: {
            Text(level.label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(selected ? p.accentInk : p.text2)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? p.accent : p.surface2))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("感应距离" + level.label)
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            keyRow("设备", store.snapshot.key?.deviceName ?? "未命名")
            Divider().overlay(p.hairline)
            keyRow("通道", key.connected ? "蓝牙已连接" : "未连接")
            Divider().overlay(p.hairline)
            keyRow("最近认证", timeText(key.lastAuthAt ?? store.snapshot.key?.lastAuthAt))
            Divider().overlay(p.hairline)
            keyRow("有效期", key.validUntil ?? store.snapshot.key?.validUntil ?? "未知")
            Divider().overlay(p.hairline)
            keyRow("钥匙编号", key.keyIdMasked ?? store.snapshot.key?.keyIdMasked ?? "未知")
        }
        .carCard(padding: 4, radius: 20)
    }

    private var statusSubtitle: String {
        key.passiveArmed ? "无感解锁已开启" : "无感解锁未开启"
    }

    private var bleTitle: String {
        switch key.bleState {
        case .authenticated: return "蓝牙钥匙已连接"
        case .connecting: return "正在连接车辆…"
        case .scanning: return "正在寻找车辆…"
        case .unsupported: return "蓝牙不可用"
        case .disconnected: return "蓝牙已断开"
        case .idle: return "蓝牙未连接"
        }
    }

    private var healthText: String {
        if let label = key.healthLabel, !label.isEmpty { return "常驻状态：\(label)" }
        return key.passiveActive ? "常驻无感监听中" : "尚未进入无感监听"
    }

    private var keyStatusText: String {
        switch key.keyStatus {
        case .active: return "有效"
        case .notActivated: return "未激活"
        case .expired: return "已过期"
        case .unknown: return "状态未知"
        }
    }

    private func timeText(_ date: Date?) -> String {
        guard let date else { return "未知" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: date)
    }

    private func keyRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.system(size: 13, weight: .medium)).foregroundStyle(p.text2)
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 42)
    }
}

// MARK: - 操作记录 / 执行记录

struct OperationLogSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "操作记录", subtitle: "最近 30 条，仅保存在本机") { dismiss() }
                if store.operationLog.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "clock.arrow.circlepath").font(.system(size: 24)).foregroundStyle(p.text3)
                        Text("还没有操作记录").font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 140)
                } else {
                    VStack(spacing: 0) {
                        ForEach(store.operationLog) { item in
                            logRow(item)
                            if item.id != store.operationLog.last?.id { Divider().overlay(p.hairline) }
                        }
                    }
                    .carCard(padding: 4, radius: 20)
                }
            }
            .padding(18)
        }
    }

    private func logRow(_ item: CarCommandReceipt) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol(item.status))
                .foregroundStyle(color(item.status))
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.label).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text)
                Text("\(item.channel == .ble ? "蓝牙" : "云端") · \(statusText(item.status))")
                    .font(.system(size: 11, weight: .medium)).foregroundStyle(p.text3)
            }
            Spacer()
            Text(timeText(item.completedAt ?? item.acceptedAt))
                .font(.system(size: 11, weight: .medium)).foregroundStyle(p.text3)
        }
        .padding(.horizontal, 10)
        .frame(minHeight: 52)
    }

    private func symbol(_ status: CarCommandStatus) -> String {
        switch status {
        case .confirmed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        case .pending: return "clock.fill"
        case .timeout, .needsReview: return "exclamationmark.triangle.fill"
        }
    }

    private func color(_ status: CarCommandStatus) -> Color {
        switch status {
        case .confirmed: return p.mint
        case .failed: return p.red
        case .pending: return p.accent
        case .timeout, .needsReview: return p.amber
        }
    }

    private func statusText(_ status: CarCommandStatus) -> String {
        switch status {
        case .confirmed: return "已确认"
        case .failed: return "失败"
        case .pending: return "等待回执"
        case .timeout: return "超时"
        case .needsReview: return "未确认，待人工核实"
        }
    }

    private func timeText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd HH:mm"
        return formatter.string(from: date)
    }
}

struct ExecLogSheet: View {
    @EnvironmentObject private var store: CarStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.carPalette) private var p

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CarSheetHeader(title: "执行记录", subtitle: "预约执行与手动执行") { dismiss() }
                VStack(spacing: 8) {
                    Image(systemName: "list.bullet.rectangle").font(.system(size: 26)).foregroundStyle(p.text3)
                    Text("官方执行记录接口待接入").font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text)
                    Text("已定位到 execute/history/v2 等候选路径，参数尚未核对；确认前不显示编造记录。本机手动执行场景后会出现在操作记录里。")
                        .font(.system(size: 12)).foregroundStyle(p.text2).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 160)
                .carCard(padding: 18, radius: 22)

                if !store.operationLog.isEmpty {
                    Text("本机最近操作").font(.system(size: 13, weight: .bold)).foregroundStyle(p.text)
                    VStack(spacing: 0) {
                        ForEach(store.operationLog.prefix(6)) { item in
                            HStack {
                                Text(item.label).font(.system(size: 13, weight: .semibold)).foregroundStyle(p.text)
                                Spacer()
                                Text(item.status == .confirmed ? "已确认" : "未确认")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(item.status == .confirmed ? p.mint : p.amber)
                            }
                            .padding(.horizontal, 12)
                            .frame(minHeight: 40)
                            if item.id != store.operationLog.prefix(6).last?.id { Divider().overlay(p.hairline) }
                        }
                    }
                    .carCard(padding: 4, radius: 18)
                }
            }
            .padding(18)
        }
    }
}
