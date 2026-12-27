import SwiftUI
import WebKit

// This view has no account model, phone field or SMS transport.
struct CaptchaDiagnostic: View {
    @State private var attempt = UUID()
    @State private var events = [String]()
    @State private var stopped = false
    @State private var store = WKWebsiteDataStore.default()

    var body: some View {
        let id = attempt
        VStack(spacing: 10) {
            Text("按网页提示操作。题型由易盾决定，自检不会申请短信。")
                .font(.callout)
            Text(events.isEmpty ? "等待网页加载…" : events.joined(separator: " → "))
                .font(.footnote).textSelection(.enabled)
            HStack {
                Button("重新测试") {
                    attempt = UUID()
                    stopped = false
                    events = []
                }
                if !events.isEmpty {
                    ShareLink(item: "易盾自检（未申请短信） · " + events.joined(separator: " → ")) {
                        Text("分享自检结果")
                    }
                }
            }.buttonStyle(.bordered)
            if stopped {
                Spacer()
            } else {
                CaptchaView(store: store, captchaId: SMSVerification.widgetID, onReady: {
                    record("组件初始化完成", id)
                }, onValidate: { _ in
                    record("已收到验证结果，未申请短信。自检无法确认服务端是否接受。", id, stop: true)
                }, onError: { message in
                    record(message, id)
                }, progress: { step in
                    record(step, id)
                })
                .id(id)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.top)
        .padding(.horizontal, 12)
        .task(id: id) {
            do { try await Task.sleep(for: .seconds(90)) } catch { return }
            if !Task.isCancelled { record("自检超时，未申请短信", id, stop: true) }
        }
    }

    private func record(_ step: String, _ id: UUID, stop: Bool = false) {
        guard id == attempt, !stopped else { return }
        if events.last != step { events = Array(events.suffix(6)) + [step] }
        stopped = stop
    }
}

struct CaptchaSheet: View {
    @ObservedObject var model: PresenceModel
    let requestID: UUID
    @State private var attempt = UUID()
    @State private var notice = ""
    @State private var expired = false
    @State private var ready = false
    @State private var store = WKWebsiteDataStore.default()

    var body: some View {
        let id = attempt
        VStack(spacing: 12) {
            if !ready && notice.isEmpty { ProgressView() }
            Text(notice.isEmpty ? (ready ? "请按易盾提示操作。未弹出时可点下方按钮，收到验证结果后自动申请短信。" : "正在加载安全验证…") : notice)
                .font(.callout).multilineTextAlignment(.center)
                .padding(.horizontal).accessibilityIdentifier("captchaStatus")
            Button("重新加载验证") {
                model.recordLogin("重新加载易盾")
                ready = false
                attempt = UUID()
                notice = ""
                expired = false
            }
            if expired {
                Spacer()
            } else {
                CaptchaView(store: store, captchaId: model.captchaID, onReady: {
                    guard id == attempt, !expired, model.showCaptcha, model.verification.id == requestID else { return }
                    model.recordLogin("易盾组件已初始化")
                    ready = true
                    notice = ""
                }, onValidate: { value in
                    guard id == attempt, !expired, model.showCaptcha, model.verification.id == requestID else { return }
                    model.sendCode(value, requestID: requestID)
                }, onError: { message in
                    guard id == attempt, !expired, model.showCaptcha, model.verification.id == requestID else { return }
                    model.recordLogin(message)
                    notice = message
                }, progress: { step in
                    guard id == attempt, !expired, model.showCaptcha, model.verification.id == requestID else { return }
                    model.recordLogin(step)
                })
                .id(id)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.top)
        .task(id: id) {
            do {
                try await Task.sleep(for: .seconds(12))
                guard !Task.isCancelled, id == attempt, model.showCaptcha, model.verification.id == requestID else { return }
                if !ready && notice.isEmpty { notice = "验证组件加载较慢。若下方仍为空白，请重新加载验证。" }
                try await Task.sleep(for: .seconds(78))
            } catch { return }
            guard !Task.isCancelled, id == attempt, model.showCaptcha, model.verification.id == requestID else { return }
            model.recordLogin("易盾验证超时")
            expired = true
            notice = "验证已超时，未申请短信。请重新加载验证。"
        }
    }
}

struct CaptchaView: UIViewRepresentable {
    let store: WKWebsiteDataStore
    let captchaId: String
    let onReady: () -> Void
    let onValidate: (String) -> Void
    let onError: (String) -> Void
    var progress: (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    // Official 4.3.2 loads Yidun's mobile H5 bridge with os=ios (runEnv=30).
    // The inline load.min.js page defaults to WEB (10) and its validate is
    // rejected by graphicVerificationV2 with 22002.
    private var widgetURL: URL? {
        var components = URLComponents(string: "https://cstaticdun.126.net/api/v2/mobile.v2.10.1.html")
        components?.queryItems = [
            URLQueryItem(name: "captchaId", value: captchaId),
            URLQueryItem(name: "os", value: "android"),
            URLQueryItem(name: "mode", value: "popup"),
            URLQueryItem(name: "width", value: "330"),
            URLQueryItem(name: "enableClose", value: "true")
        ]
        return components?.url
    }()

    private static let androidUserAgent = "Mozilla/5.0 (Linux; Android 14; ALN-AL00 Build/HUAWEIALN-AL00; wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 Chrome/114.0.5735.196 Mobile Safari/537.36"

    private static let bridgeEvents = ["onReady", "onLoad", "onValidate", "onError", "onFloatHeightChange"]

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = store
        let coordinator = context.coordinator
        for event in Self.bridgeEvents {
            config.userContentController.add(coordinator, name: event)
        }
        let view = WKWebView(frame: .zero, configuration: config)
        // The H5 bridge runs with os=android (runEnv=20); match the official
        // Android WebView UA so the issued validation is not flagged as mismatched.
        view.customUserAgent = Self.androidUserAgent
        view.navigationDelegate = coordinator
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.isOpaque = false
        view.backgroundColor = UIColor(red: 0.08, green: 0.11, blue: 0.16, alpha: 1)
        if let url = widgetURL {
            view.load(URLRequest(url: url))
        } else {
            coordinator.loadFailed()
        }
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: WKWebView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height else { return nil }
        return CGSize(width: width, height: height)
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        coordinator.finished = true
        for event in bridgeEvents {
            view.configuration.userContentController.removeScriptMessageHandler(forName: event)
        }
        view.stopLoading()
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let parent: CaptchaView
        var finished = false
        var opened = false

        init(_ parent: CaptchaView) { self.parent = parent }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard !finished, message.frameInfo.isMainFrame else { return }
            switch message.name {
            case "onReady":
                parent.onReady()
            case "onLoad":
                parent.progress("验证组件已加载")
                openChallenge(in: message.webView)
            case "onValidate":
                handleValidate(message.body, webView: message.webView)
            case "onError":
                handleError(message.body)
            default:
                break
            }
        }

        private func openChallenge(in webView: WKWebView?) {
            guard !opened, let webView else { return }
            opened = true
            webView.evaluateJavaScript(
                "window.popupCaptcha ? window.popupCaptcha() : (window.captchaVerify && window.captchaVerify())",
                completionHandler: nil)
        }

        private func handleValidate(_ body: Any, webView: WKWebView?) {
            guard let items = body as? [String], !items.isEmpty else { return loadFailed() }
            let ok = items[0] == "true"
            let value = (items.count > 1 ? items[1] : "").trimmingCharacters(in: .whitespacesAndNewlines)
            let next = items.count > 3 && items[3] == "true"
            if ok && !value.isEmpty {
                finished = true
                parent.onValidate(value)
                return
            }
            if next {
                // Intellisense was rejected; ask Yidun for a visible challenge.
                parent.progress("无感验证未通过，切换图形验证")
                opened = false
                openChallenge(in: webView)
                return
            }
            parent.onError("验证未通过，未申请短信。请重试。")
        }

        private func handleError(_ body: Any) {
            guard let items = body as? [String], let first = items.first else { return loadFailed() }
            let digits = first.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }
            if let code = digits.first, code.count <= 8 {
                parent.onError("验证组件加载失败（错误码 \(code)），未申请短信。请重试。")
            } else {
                parent.onError("验证组件加载失败，未申请短信。请检查网络后重试。")
            }
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            loadFailed()
        }

        func loadFailed() {
            guard !finished else { return }
            finished = true
            parent.onError("验证网页加载失败，未申请短信。请检查网络后重新加载。")
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            loadFailed()
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            loadFailed()
        }
    }
}
