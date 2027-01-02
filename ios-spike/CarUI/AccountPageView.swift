import SwiftUI
import PhotosUI

struct AccountPageView: View {
    @EnvironmentObject private var store: CarStore
    @EnvironmentObject private var appearance: AppearanceStore
    @EnvironmentObject private var account: AccountStore
    @Environment(\.dismiss) private var dismiss

    var presence: PresenceModel? = nil
    var showsCloseButton: Bool = true

    @State private var showLogoutConfirm = false
    @State private var localSheet: CarSheet?
    @State private var showAvatarPicker = false
    @State private var photoItem: PhotosPickerItem?
    @State private var showDebug = false
    @State private var showLegacy = false

    /// 在账号弹层内直接切主题时也立即刷新色板，不依赖外层根视图重新传值。
    private var p: CarPalette { CarPalette.of(appearance.preferredScheme()) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center) {
                    Text(account.isLoggedIn ? "我的" : "登录")
                        .font(.car(20, weight: .bold))
                        .foregroundStyle(p.text)
                    Spacer()
                    if showsCloseButton {
                        Button {
                            dismiss()
                        } label: {
                            CarIcon("icon_close", size: 14)
                                .foregroundStyle(p.text2)
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(p.surface2))
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("关闭")
                    }
                }

                if account.isLoggedIn {
                    profileCard
                    if showAvatarPicker { avatarPicker }
                    vehicleSummaryCard
                    if let presence, presence.stage == .ready, presence.normalizedVIN.count != 17 {
                        vehicleChooserCard(presence)
                    }
                    menuGroup
                    appearanceGroup
                    settingsGroup
                    if store.service.isMock { presetCard }
                    logoutGroup
                } else {
                    if let presence {
                        PresenceLoginPanel(model: presence)
                    } else {
                        loginForm
                    }
                }

                Text((presence != nil || !store.service.isMock)
                     ? "新版车控界面 · 登录复用现有短信/易盾链路；偏好仅保存在本机"
                     : "新版车控界面预览 · 这里的账号仅本地展示")
                    .font(.car(10.5))
                    .foregroundStyle(p.text3)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 24)
        }
        .preferredColorScheme(appearance.preferredScheme())
        .presentationBackground(p.sheet)
        .overlay {
            if showLogoutConfirm {
                CarConfirmDialog(
                    title: "退出登录？",
                    message: "退出不会改变车辆的车主授权，只清除本机的登录状态。",
                    actions: [
                        CarDialogAction(title: "取消", role: .cancel) {
                            showLogoutConfirm = false
                        },
                        CarDialogAction(title: "退出登录", role: .destructive) {
                            showLogoutConfirm = false
                            Task { await account.logout() }
                        }
                    ],
                    onDismiss: { showLogoutConfirm = false }
                )
            }
        }
        .sheet(item: $localSheet) { item in
            CarSheetContent(item: item)
                .carSheetSurface()
                .environmentObject(store)
                .environmentObject(appearance)
                .environmentObject(account)
                .environment(\.carPalette, p)
                .preferredColorScheme(appearance.preferredScheme())
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(p.sheet)
        }
        .task {
            account.refreshProfile()
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self), data.count < 2_000_000 {
                    account.setAvatarPhoto(data)
                } else {
                    account.error = "图片读取失败或超过 2 MB"
                }
            }
        }
        .fullScreenCover(isPresented: $showDebug) {
            CarDebugHost()
                .carPageSurface()
                .environment(\.carPalette, p)
                .preferredColorScheme(appearance.preferredScheme())
        }
        .fullScreenCover(isPresented: $showLegacy) {
            GarageRoot(onClose: { showLegacy = false })
                .carPageSurface()
                .environment(\.carPalette, .dark)
                .preferredColorScheme(.dark)
        }
    }

    // MARK: - 登录表单

    private var loginForm: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(spacing: 10) {
                ZStack {
                    Circle().fill(p.accentSoft)
                    CarIcon("icon_user", size: 26)
                        .foregroundStyle(p.accent)
                }
                .frame(width: 60, height: 60)
                Text("登录飞凡账号")
                    .font(.car(20, weight: .bold))
                    .foregroundStyle(p.text)
                Text("用短信验证码登录，登录后读取车辆列表、车况与智慧出行场景。")
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 6)

            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    CarIcon("icon_phone", size: 18).foregroundStyle(p.text2).frame(width: 20)
                    TextField("手机号", text: $account.phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .font(.car(14, weight: .semibold))
                        .foregroundStyle(p.text)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 50)
                .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(p.inputBg))

                HStack(spacing: 8) {
                    CarIcon("icon_shield", size: 18).foregroundStyle(p.text2).frame(width: 20)
                    TextField("短信验证码", text: $account.code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .font(.car(14, weight: .semibold))
                        .foregroundStyle(p.text)
                    Button {
                        Task { await account.sendCode() }
                    } label: {
                        Text(account.secondsLeft > 0 ? "\(account.secondsLeft) 秒" : (account.codeSent ? "重新获取" : "获取验证码"))
                            .font(.car(11.5, weight: .bold))
                            .foregroundStyle(account.secondsLeft > 0 ? p.text3 : p.accent)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 34)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(account.secondsLeft > 0 ? p.surface2 : p.accentSoft))
                    }
                    .buttonStyle(.plain)
                    .disabled(account.secondsLeft > 0)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 50)
                .background(RoundedRectangle(cornerRadius: 17, style: .continuous).fill(p.inputBg))
            }

            if let error = account.error {
                Text(error).font(.car(11, weight: .semibold)).foregroundStyle(p.red)
            }
            if let info = account.info {
                Text(info).font(.car(11, weight: .semibold)).foregroundStyle(p.mint)
            }

            Button {
                Task { await account.login() }
            } label: {
                HStack(spacing: 8) {
                    if account.busy { ProgressView().controlSize(.small).tint(p.accentInk) }
                    Text(account.busy ? "登录中…" : "登录")
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(account.busy)

            Text(account.demoHint)
                .font(.car(10.5, weight: .medium)).foregroundStyle(p.text3)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - 资料

    private var profileCard: some View {
        HStack(spacing: 12) {
            Button {
                showAvatarPicker.toggle()
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    AvatarView(preset: account.avatarPreset, photo: account.avatarPhoto, size: 52)
                    Circle()
                        .fill(p.surface)
                        .frame(width: 18, height: 18)
                        .overlay(
                            CarIcon("icon_spark", size: 9)
                                .foregroundStyle(p.text2)
                        )
                        .offset(x: 2, y: 2)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("更换头像")

            VStack(alignment: .leading, spacing: 2) {
                Text(account.profile?.name ?? "R7 车主")
                    .font(.car(17, weight: .bold))
                    .foregroundStyle(p.text)
                Text(account.maskedPhone)
                    .font(.carNumber(11.5, weight: .medium))
                    .foregroundStyle(p.text2)
            }
            Spacer()
            Text("已登录")
                .font(.car(10.5, weight: .bold))
                .foregroundStyle(p.mint)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(p.mintSoft))
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 4)
    }

    private var avatarPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("选择头像").font(.car(13, weight: .bold)).foregroundStyle(p.text)
                Spacer()
                Text("点头像可更换").font(.car(11)).foregroundStyle(p.text3)
            }
            HStack(spacing: 10) {
                ForEach(0..<6, id: \.self) { index in
                    Button {
                        account.selectAvatarPreset(index)
                    } label: {
                        AvatarView(preset: index, photo: nil, size: 40)
                            .overlay(Circle().stroke(p.accent, lineWidth: account.avatarPreset == index && account.avatarPhoto == nil ? 2 : 0))
                    }
                    .buttonStyle(.plain)
                }
            }
            PhotosPicker(selection: $photoItem, matching: .images) {
                HStack(spacing: 6) {
                    CarIcon("icon_plus", size: 12)
                    Text("上传本地照片").font(.car(12, weight: .semibold))
                }
                .foregroundStyle(p.text2)
                .frame(minHeight: 36)
                .padding(.horizontal, 12)
                .background(Capsule().fill(p.surface2))
            }
            Text("照片只在本机内存中预览与显示，不上传。")
                .font(.car(11)).foregroundStyle(p.text3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(p.surface)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(p.hairline, lineWidth: 1)))
    }

    // MARK: - 车辆摘要 / 功能入口

    private var vehicleSummaryCard: some View {
        Button {
            localSheet = .key
        } label: {
            HStack(spacing: 12) {
                Image(p.isDark ? "R7Black" : "R7White")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 78, height: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.snapshot.vehicle.model ?? "飞凡 R7")
                        .font(.car(14, weight: .bold))
                        .foregroundStyle(p.text)
                    Text("VIN 尾号 \(store.snapshot.vehicle.vinTail ?? "未知")")
                        .font(.carNumber(11, weight: .medium))
                        .foregroundStyle(p.text2)
                }
                Spacer(minLength: 8)
                CarIcon("icon_chevron", size: 12)
                    .foregroundStyle(p.text3)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
            .groupCard()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("当前车辆 \(store.snapshot.vehicle.model ?? "飞凡 R7")，VIN 尾号 \(store.snapshot.vehicle.vinTail ?? "未知")")
    }

    private var menuGroup: some View {
        VStack(spacing: 0) {
            menuRow(icon: "icon_key", title: "数字钥匙", value: keySummary) { localSheet = .key }
            rowDivider
            menuRow(icon: "icon_clock", title: "操作记录", value: store.operationLog.isEmpty ? "暂无" : "\(store.operationLog.count) 条") {
                localSheet = .operationLog
            }
            rowDivider
            menuRow(icon: "icon_info", title: "车控联调（手动探测）", value: "高级调试") {
                localSheet = .probe
            }
            rowDivider
            menuRow(icon: "icon_chart", title: "数据采集 · 调试向导", value: "向导式采集") {
                showDebug = true
            }
            rowDivider
            menuRow(icon: "icon_clock", title: "旧版车库（无感与诊断）", value: "诊断/旧能力") {
                showLegacy = true
            }
        }
        .groupCard()
    }

    private var appearanceGroup: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("外观")
                    .font(.car(13, weight: .semibold))
                    .foregroundStyle(p.text)
                Spacer()
                Text(appearance.theme.label)
                    .font(.car(11, weight: .medium))
                    .foregroundStyle(p.text2)
            }
            HStack(spacing: 8) {
                ForEach(AppTheme.allCases) { theme in
                    Button {
                        appearance.theme = theme
                    } label: {
                        VStack(spacing: 4) {
                            CarIcon(theme == .auto ? "icon_auto" : (theme == .light ? "icon_sun" : "icon_moon"), size: 15)
                            Text(theme.label).font(.car(12, weight: .semibold))
                        }
                        .foregroundStyle(appearance.theme == theme ? p.accentInk : p.text2)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(appearance.theme == theme ? p.accent : p.surface2))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("跟随系统时，外观会随 iOS 的浅色 / 深色设置切换；也可以手动固定为日间或夜间。")
                .font(.car(11)).foregroundStyle(p.text3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .groupCardBackground()
    }

    private var settingsGroup: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(spacing: 0) {
                toggleRow(icon: "icon_bell", title: "状态通知", isOn: $appearance.notificationsEnabled)
                rowDivider
                toggleRow(icon: "icon_spark", title: "触感反馈", isOn: $appearance.hapticsEnabled)
                rowDivider
                toggleRow(icon: "icon_shield", title: "解锁 / 后备箱 Face ID 确认", isOn: $appearance.faceIDConfirmEnabled)
            }
            .groupCard()

            Text("开启后，在首页长按解锁或确认打开后备箱前需要 Face ID（不可用时回退设备密码）；验证失败或取消不会发送任何指令。")
                .font(.car(11))
                .foregroundStyle(p.text3)
                .padding(.horizontal, 4)
        }
    }

    private var presetCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("预览预设（仅 Mock 数据）").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            HStack(spacing: 6) {
                ForEach(MockPreset.allCases) { preset in
                    Button {
                        Task { await store.applyMockPreset(preset) }
                    } label: {
                        Text(preset.label)
                            .font(.car(11, weight: .semibold))
                            .foregroundStyle(p.text2)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(p.surface2))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .groupCardBackground()
    }

    private func vehicleChooserCard(_ presence: PresenceModel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("选择车辆")
                .font(.car(13, weight: .bold))
                .foregroundStyle(p.text)
            Text("当前账号已登录，但还没有选定车辆。")
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)

            if presence.vehicleChoices.isEmpty {
                Text("还没有读取到车辆列表。")
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text3)
            } else {
                ForEach(presence.vehicleChoices) { choice in
                    Button {
                        presence.vin = choice.vin
                        account.refreshProfile()
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(choice.label)
                                    .font(.car(13, weight: .semibold))
                                    .foregroundStyle(p.text)
                                    .multilineTextAlignment(.leading)
                                Text(choice.vin)
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .foregroundStyle(p.text3)
                            }
                            Spacer()
                            if presence.normalizedVIN == choice.vin {
                                CarIcon("icon_check", size: 13).foregroundStyle(p.mint)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                presence.run { _ = try await presence.fetchVehicles() }
            } label: {
                Text("读取车辆")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.accent)
            }
            .buttonStyle(.plain)
            .disabled(presence.busy)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .groupCardBackground()
    }

    private var logoutGroup: some View {
        VStack(spacing: 0) {
            Button(role: .destructive) {
                showLogoutConfirm = true
            } label: {
                HStack(spacing: 10) {
                    CarIcon("icon_logout", size: 15)
                        .foregroundStyle(p.red)
                        .frame(width: 24)
                    Text("退出登录")
                        .font(.car(14, weight: .semibold))
                        .foregroundStyle(p.red)
                    Spacer()
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 50)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .groupCard()
    }

    private var keySummary: String {
        let state = store.keyState
        if state.canSendRKE { return "蓝牙已连接" }
        return state.passiveArmed ? "无感已开启 · 未连接" : "未连接"
    }

    private func menuRow(icon: String, title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                CarIcon(icon, size: 15)
                    .foregroundStyle(p.text2)
                    .frame(width: 24)
                Text(title)
                    .font(.car(13, weight: .semibold))
                    .foregroundStyle(p.text)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(value)
                    .font(.car(11, weight: .medium))
                    .foregroundStyle(p.text2)
                    .lineLimit(1)
                CarIcon("icon_chevron", size: 11)
                    .foregroundStyle(p.text3)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleRow(icon: String, title: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            CarIcon(icon, size: 15)
                .foregroundStyle(p.text2)
                .frame(width: 24)
            Text(title)
                .font(.car(13, weight: .semibold))
                .foregroundStyle(p.text)
            Spacer()
            Toggle("", isOn: isOn).labelsHidden().tint(p.mint)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 50)
    }

    private var rowDivider: some View {
        Rectangle().fill(p.hairline).frame(height: 1).padding(.leading, 46)
    }
}

private extension View {
    func groupCard() -> some View {
        self.padding(.horizontal, 0)
            .background(CarGroupCardBackground())
    }

    func groupCardBackground() -> some View {
        self.background(CarGroupCardBackground())
    }
}

private struct CarGroupCardBackground: View {
    @Environment(\.carPalette) private var p
    var body: some View {
        RoundedRectangle(cornerRadius: 22, style: .continuous)
            .fill(p.surface)
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(p.hairline, lineWidth: 1))
    }
}
