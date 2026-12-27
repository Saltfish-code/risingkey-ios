import SwiftUI
import WebKit

struct CaptchaSheet: View {
    @ObservedObject var model: PresenceModel
    @State private var attempt = UUID()
    @State private var notice = ""
    @State private var expired = false
    @State private var ready = false
    @State private var store = WKWebsiteDataStore.nonPersistent()

    var body: some View {
        let id = attempt
        VStack(spacing: 12) {
            if !ready && notice.isEmpty { ProgressView() }
            Text(notice.isEmpty ? (ready ? "点击下方验证，按易盾提示操作。若直接返回结果，将自动申请短信。" : "正在加载安全验证…") : notice)
                .font(.callout).multilineTextAlignment(.center)
                .padding(.horizontal).accessibilityIdentifier("captchaStatus")
            Button("重新加载验证") {
                ready = false
                attempt = UUID()
                notice = ""
                expired = false
            }
            if expired {
                Spacer()
            } else {
                CaptchaView(store: store, onReady: {
                    guard id == attempt, !expired, model.showCaptcha else { return }
                    ready = true
                    notice = ""
                }, onValidate: { value in
                    guard id == attempt, !expired, model.showCaptcha else { return }
                    model.sendCode(value)
                }, onError: { message in
                    guard id == attempt, !expired, model.showCaptcha else { return }
                    notice = message
                })
                .id(id)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.top)
        .task(id: id) {
            do {
                try await Task.sleep(for: .seconds(12))
                guard !Task.isCancelled, id == attempt, model.showCaptcha else { return }
                if !ready && notice.isEmpty { notice = "验证组件加载较慢。若下方仍为空白，请重新加载验证。" }
                try await Task.sleep(for: .seconds(78))
            } catch { return }
            guard !Task.isCancelled, id == attempt, model.showCaptcha else { return }
            expired = true
            notice = "验证已超时，未申请短信。请重新加载验证。"
        }
    }
}

struct CaptchaView: UIViewRepresentable {
    let store: WKWebsiteDataStore
    let onReady: () -> Void
    let onValidate: (String) -> Void
    let onError: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = store
        config.userContentController.add(context.coordinator, name: "captcha")
        let view = SizedWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.scrollView.contentInsetAdjustmentBehavior = .never
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: WKWebView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height else { return nil }
        return CGSize(width: width, height: height)
    }

    // Wait for the sheet to lay out before the widget measures its container.
    final class SizedWebView: WKWebView {
        private var started = false
        override func layoutSubviews() {
            super.layoutSubviews()
            guard !started, window != nil, bounds.width > 0, bounds.height > 0 else { return }
            started = true
            loadHTMLString(CaptchaView.html, baseURL: URL(string: NativeConfig.capiBase))
        }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { setNeedsLayout() }
        }
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        coordinator.finished = true
        view.configuration.userContentController.removeScriptMessageHandler(forName: "captcha")
        view.stopLoading()
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let parent: CaptchaView
        var finished = false

        init(_ parent: CaptchaView) { self.parent = parent }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard !finished, message.frameInfo.isMainFrame else { return }
            guard let result = message.body as? [String: String] else { return loadFailed() }
            if result["state"] == "ready" { parent.onReady(); return }
            // The widget can close before the verification result arrives.
            if let reason = result["error"] {
                switch reason {
                case "cancel": parent.onError("验证窗口已关闭，尚未收到验证结果。可重新加载验证。")
                case "verify": parent.onError("验证未通过，未申请短信。请重试。")
                case "empty": parent.onError("未收到有效验证结果，未申请短信。请重新加载验证。")
                case "init": parent.onError("验证组件初始化失败，未申请短信。请重新加载验证。")
                default: loadFailed()
                }
                return
            }
            guard let value = result["validate"]?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !value.isEmpty else { return loadFailed() }
            finished = true
            parent.onValidate(value)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            loadFailed()
        }

        private func loadFailed() {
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

    private static let html = """
    <!doctype html>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <div id="captcha" style="width:100%;max-width:320px;margin:16px auto"></div>
    <script>
    function report(result) { window.webkit.messageHandlers.captcha.postMessage(result); }
    function initFailed() { report({error: "init"}); }
    function loadFailed() { report({error: "load"}); }
    const loader = document.createElement("script");
    loader.src = "https://cstaticdun.126.net/load.min.js";
    loader.onerror = loadFailed;
    loader.onload = function() {
        try {
            initNECaptcha({
                captchaId: "bac27f5655674a3ebf31d61ad02a2a3a",
                element: "#captcha", mode: "embed", width: document.getElementById("captcha").clientWidth + "px",
                onClose: function() { report({error: "cancel"}); },
                onVerify: function(err, data) {
                    if (err) {
                        report({error: "verify"});
                    } else if (!data || typeof data.validate !== "string" || !data.validate.trim()) {
                        report({error: "empty"});
                    } else {
                        report({validate: data.validate.trim()});
                    }
                }
            }, function() { report({state: "ready"}); }, initFailed);
        } catch (_) { initFailed(); }
    };
    document.head.appendChild(loader);
    </script>
    """
}
