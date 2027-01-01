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
                        .font(.car(23, weight: .heavy))
                        .foregroundStyle(p.text)
                    Spacer()
                    if showsCloseButton {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(p.text2)
                                .frame(width: 34, height: 34)
                                .background(Circle().fill(p.surface2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("关闭")
                    }
                }

                if account.isLoggedIn {
                    profileCard
                    if showAvatarPicker { avatarPicker }
                    if let presence, presence.stage == .ready, presence.normalizedVIN.count != 17 {
                        vehicleChooserCard(presence)
                    }
                    menuCard
                    appearanceCard
                    preferenceCard
                    if store.service.isMock { presetCard }
                    logoutButton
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
                    .font(.car(11))
                    .foregroundStyle(p.text3)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .preferredColorScheme(appearance.preferredScheme())
        .presentationBackground(p.sheet)
        .alert("退出登录？", isPresented: $showLogoutConfirm) {
            Button("取消", role: .cancel) {}
            Button("退出登录", role: .destructive) {
                Task { await account.logout() }
            }
        } message: {
            Text("退出不会改变车辆的车主授权，只清除本机的登录状态。")
        }
        .sheet(item: $localSheet) { item in
            CarSheetContent(item: item)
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
        }
        .fullScreenCover(isPresented: $showLegacy) {
            GarageRoot(onClose: { showLegacy = false })
        }
    }

    // MARK: - 登录表单

    private var loginForm: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("登录飞凡账号").font(.car(20, weight: .bold)).foregroundStyle(p.text)
                Text("用短信验证码登录，登录后读取车辆列表、车况与智慧出行场景。")
                    .font(.car(12, weight: .medium)).foregroundStyle(p.text2)
            }

            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "iphone").foregroundStyle(p.text3).frame(width: 22)
                    TextField("手机号", text: $account.phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .font(.car(15, weight: .semibold))
                        .foregroundStyle(p.text)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.inputBg))

                HStack(spacing: 8) {
                    Image(systemName: "number").foregroundStyle(p.text3).frame(width: 22)
                    TextField("短信验证码", text: $account.code)
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .font(.car(15, weight: .semibold))
                        .foregroundStyle(p.text)
                    Button {
                        Task { await account.sendCode() }
                    } label: {
                        Text(account.secondsLeft > 0 ? "\(account.secondsLeft) 秒" : (account.codeSent ? "重新获取" : "获取验证码"))
                            .font(.car(12, weight: .semibold))
                            .foregroundStyle(account.secondsLeft > 0 ? p.text3 : p.accent)
                            .frame(minWidth: 72, minHeight: 36)
                            .background(Capsule().fill(p.surface2))
                    }
                    .buttonStyle(.plain)
                    .disabled(account.secondsLeft > 0)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.inputBg))
            }
            .carCard(padding: 14, radius: 20)

            if let error = account.error {
                Text(error).font(.car(12, weight: .semibold)).foregroundStyle(p.red)
            }
            if let info = account.info {
                Text(info).font(.car(12, weight: .semibold)).foregroundStyle(p.mint)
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
                .font(.car(11, weight: .medium)).foregroundStyle(p.text3)
        }
        .carCard(padding: 16, radius: 22)
    }

    // MARK: - 资料

    private var profileCard: some View {
        HStack(spacing: 12) {
            AvatarView(preset: account.avatarPreset, photo: account.avatarPhoto, size: 54)
            VStack(alignment: .leading, spacing: 3) {
                Text(account.profile?.name ?? "R7 车主").font(.car(17, weight: .bold)).foregroundStyle(p.text)
                Text(account.maskedPhone).font(.car(12, weight: .medium)).foregroundStyle(p.text2)
            }
            Spacer()
            Button {
                showAvatarPicker.toggle()
            } label: {
                Text("更换头像")
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(p.accent)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 34)
                    .background(Capsule().fill(p.accentSoft))
            }
            .buttonStyle(.plain)
        }
        .carCard(padding: 14, radius: 22)
    }

    private var avatarPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选择头像").font(.car(13, weight: .bold)).foregroundStyle(p.text)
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
                    Image(systemName: "photo").font(.system(size: 12, weight: .semibold))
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
        .carCard(padding: 14, radius: 20)
    }

    // MARK: - 功能入口

    private var menuCard: some View {
        VStack(spacing: 0) {
            menuRow(icon: "key.fill", title: "数字钥匙", value: keySummary) { localSheet = .key }
            Divider().overlay(p.hairline)
            menuRow(icon: "clock.arrow.circlepath", title: "操作记录", value: store.operationLog.isEmpty ? "暂无" : "\(store.operationLog.count) 条") {
                localSheet = .operationLog
            }
            Divider().overlay(p.hairline)
            menuRow(icon: "wrench.and.screwdriver", title: "车控联调（手动探测）", value: "高级调试") {
                localSheet = .probe
            }
            Divider().overlay(p.hairline)
            menuRow(icon: "ladybug", title: "数据采集 · 调试向导", value: "向导式采集") {
                showDebug = true
            }
            Divider().overlay(p.hairline)
            menuRow(icon: "clock.arrow.circlepath", title: "旧版车库（无感与诊断）", value: "诊断/旧测试") {
                showLegacy = true
            }
        }
        .carCard(padding: 4, radius: 22)
    }

    private var keySummary: String {
        let state = store.keyState
        if state.canSendRKE { return "蓝牙已连接" }
        return state.passiveArmed ? "无感已开启 · 未连接" : "未连接"
    }

    private func menuRow(icon: String, title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundStyle(p.text2).frame(width: 24)
                Text(title).font(.car(14, weight: .semibold)).foregroundStyle(p.text)
                Spacer()
                Text(value).font(.car(12, weight: .medium)).foregroundStyle(p.text2).lineLimit(1)
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(p.text3)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("外观").font(.car(13, weight: .bold)).foregroundStyle(p.text)
            HStack(spacing: 8) {
                ForEach(AppTheme.allCases) { theme in
                    Button {
                        appearance.theme = theme
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: theme == .auto ? "circle.lefthalf.filled" : (theme == .light ? "sun.max.fill" : "moon.fill"))
                                .font(.system(size: 14, weight: .semibold))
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
            Text("跟随系统时，外观随 iOS 的浅色 / 深色设置切换；也可以手动固定为日间或夜间。")
                .font(.car(11)).foregroundStyle(p.text3)
        }
        .carCard(padding: 14, radius: 22)
    }

    private var preferenceCard: some View {
        VStack(spacing: 0) {
            Toggle(isOn: $appearance.notificationsEnabled) {
                Text("状态通知").font(.car(14, weight: .semibold)).foregroundStyle(p.text)
            }
            .tint(p.mint)
            .frame(minHeight: 48)
            Divider().overlay(p.hairline)
            Toggle(isOn: $appearance.hapticsEnabled) {
                Text("触感反馈").font(.car(14, weight: .semibold)).foregroundStyle(p.text)
            }
            .tint(p.mint)
            .frame(minHeight: 48)
        }
        .carCard(padding: 14, radius: 22)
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
        .carCard(padding: 14, radius: 22)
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
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(p.mint)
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
        .carCard(padding: 14, radius: 20)
    }

    private var logoutButton: some View {
        Button(role: .destructive) {
            showLogoutConfirm = true
        } label: {
            Text("退出登录")
                .font(.car(14, weight: .semibold))
                .foregroundStyle(p.red)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.redSoft))
        }
        .buttonStyle(PressableButtonStyle())
    }
}
