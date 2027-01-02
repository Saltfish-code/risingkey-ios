import SwiftUI

/// 新版界面内嵌的真实短信登录面板：复用 PresenceModel + CaptchaSheet，不重写登录链。
struct PresenceLoginPanel: View {
    @ObservedObject var model: PresenceModel
    @EnvironmentObject private var account: AccountStore
    @Environment(\.carPalette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("登录车控账号")
                    .font(.car(20, weight: .bold))
                    .foregroundStyle(p.text)
                Text("手机号验证后会自动申请短信验证码；登录成功后可直接进入新版车控。")
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text2)
            }

            VStack(spacing: 10) {
                phoneField
                codeField
            }
            .carCard(padding: 14, radius: 20)

            statusBlock

            if model.busy {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("处理中…")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.text2)
                }
            }

            loginActions
            vehicleChooser

            Text("验证码由官方短信通道下发；易盾验证只用于申请短信，不会替代短信验证码。")
                .font(.car(11, weight: .medium))
                .foregroundStyle(p.text3)
        }
        .carCard(padding: 16, radius: 22)
        .sheet(isPresented: Binding(
            get: { model.showCaptcha },
            set: { if !$0 { model.cancelCaptcha() } }
        )) {
            NavigationStack {
                if let requestID = model.verification.id {
                    CaptchaSheet(model: model, requestID: requestID)
                        .id(requestID)
                        .navigationTitle("安全验证")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            Button("取消") { model.cancelCaptcha() }
                        }
                }
            }
            .carSheetSurface()
            .environment(\.carPalette, p)
            .preferredColorScheme(p.isDark ? .dark : .light)
            .presentationBackground(p.sheet)
        }
        .onChange(of: model.stage) { _, newValue in
            if newValue == .ready || newValue == .idle {
                account.refreshProfile()
                if newValue == .ready {
                    account.error = nil
                    account.info = "登录成功"
                }
            }
        }
    }

    private var phoneField: some View {
        HStack(spacing: 8) {
            CarIcon("icon_phone", size: 18)
                .foregroundStyle(p.text3)
                .frame(width: 22)
            TextField("手机号", text: $model.phone)
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
                .font(.car(15, weight: .semibold))
                .foregroundStyle(p.text)
                .disabled(model.busy || model.stage == .ready || model.stage == .awaitingExchange)
            Button {
                model.requestCaptcha()
            } label: {
                Text(codeButtonTitle)
                    .font(.car(12, weight: .semibold))
                    .foregroundStyle(codeButtonDisabled ? p.text3 : p.accent)
                    .frame(minWidth: 84, minHeight: 36)
                    .background(Capsule().fill(p.surface2))
            }
            .buttonStyle(.plain)
            .disabled(codeButtonDisabled)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.inputBg))
    }

    private var codeField: some View {
        HStack(spacing: 8) {
            CarIcon("icon_shield", size: 18)
                .foregroundStyle(p.text3)
                .frame(width: 22)
            SecureField("短信验证码", text: $model.vcode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .font(.car(15, weight: .semibold))
                .foregroundStyle(p.text)
                .disabled(model.busy || model.stage == .ready)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.inputBg))
    }

    private var codeButtonTitle: String {
        if model.secondsLeft > 0 { return "\(model.secondsLeft) 秒" }
        if model.stage == .codeSent { return "重新获取" }
        return "获取验证码"
    }

    private var codeButtonDisabled: Bool {
        model.busy || model.showCaptcha || model.secondsLeft > 0 || model.stage == .ready || model.stage == .awaitingExchange
    }

    @ViewBuilder
    private var statusBlock: some View {
        let status = model.displayStatusText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !status.isEmpty {
            Text(status)
                .font(.car(12, weight: .medium))
                .foregroundStyle(p.text2)
                .fixedSize(horizontal: false, vertical: true)
        }
        if let local = model.localSMSMessage, !local.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("服务端提示（仅本机显示）")
                    .font(.car(11, weight: .semibold))
                    .foregroundStyle(p.text3)
                Text(local)
                    .font(.car(12, weight: .medium))
                    .foregroundStyle(p.text2)
                    .fixedSize(horizontal: false, vertical: true)
                    .privacySensitive()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
        }
    }

    private var loginActions: some View {
        VStack(spacing: 10) {
            Button {
                model.run { try await model.login() }
            } label: {
                HStack(spacing: 8) {
                    if model.busy { ProgressView().controlSize(.small).tint(p.accentInk) }
                    Text(loginButtonTitle)
                }
                .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(CarPrimaryButtonStyle())
            .disabled(!model.stage.canLogin(code: model.vcode) || model.busy)

            if model.stage == .awaitingExchange {
                Button {
                    model.run { try await model.exchange() }
                } label: {
                    Text("重试凭证交换")
                        .font(.car(13, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .frame(maxWidth: .infinity, minHeight: 42)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.surface2))
                }
                .buttonStyle(.plain)
                .disabled(model.busy)
            }

            if model.stage != .idle && model.stage != .ready {
                Button {
                    model.cancelLogin()
                } label: {
                    Text("取消本次登录")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.text3)
                }
                .buttonStyle(.plain)
                .disabled(model.busy)
            }
        }
    }

    @ViewBuilder
    private var vehicleChooser: some View {
        if model.stage == .ready {
            VStack(alignment: .leading, spacing: 10) {
                Divider().overlay(p.hairline)
                Text(model.normalizedVIN.count == 17 ? "当前车辆" : "选择车辆")
                    .font(.car(13, weight: .bold))
                    .foregroundStyle(p.text)

                if model.normalizedVIN.count != 17 {
                    Text("请选择要使用的车辆，选定后会自动进入新版车控。")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.text2)
                }

                if model.vehicleChoices.isEmpty {
                    Text("还没有读取到车辆列表。")
                        .font(.car(12, weight: .medium))
                        .foregroundStyle(p.text3)
                } else {
                    ForEach(model.vehicleChoices) { choice in
                        Button {
                            model.vin = choice.vin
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
                                if model.normalizedVIN == choice.vin {
                                    CarIcon("icon_check", size: 14)
                                        .foregroundStyle(p.mint)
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
                    model.run { _ = try await model.fetchVehicles() }
                } label: {
                    Text("重新获取车辆")
                        .font(.car(12, weight: .semibold))
                        .foregroundStyle(p.accent)
                        .frame(minHeight: 34)
                }
                .buttonStyle(.plain)
                .disabled(model.busy)
            }
        }
    }

    private var loginButtonTitle: String {
        if model.stage == .awaitingExchange { return "重试登录 / 交换凭证" }
        return "登录"
    }
}
