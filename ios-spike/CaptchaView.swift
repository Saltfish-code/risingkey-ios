import SwiftUI
import WebKit

struct CaptchaView: UIViewRepresentable {
    let onValidate: (String) -> Void
    let onError: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(context.coordinator, name: "captcha")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.loadHTMLString(Self.html, baseURL: URL(string: NativeConfig.capiBase))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {}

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
            finished = true
            if result["error"] == "cancel" {
                parent.onError("已取消滑块验证，可重新获取验证码")
            } else if let value = result["validate"]?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
                parent.onValidate(value)
            } else {
                parent.onError(result["error"] == "verify" ? "滑块验证失败，请重试" : "滑块加载失败，请重试")
            }
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            loadFailed()
        }

        private func loadFailed() {
            guard !finished else { return }
            finished = true
            parent.onError("滑块加载失败，请重试")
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
    <div id="captcha" style="width:320px;margin:40px auto"></div>
    <script>
    function report(result) { window.webkit.messageHandlers.captcha.postMessage(result); }
    function loadFailed() { report({error: "load"}); }
    const loader = document.createElement("script");
    loader.src = "https://cstaticdun.126.net/load.min.js";
    loader.onerror = loadFailed;
    loader.onload = function() {
        try {
            initNECaptcha({
                captchaId: "bac27f5655674a3ebf31d61ad02a2a3a",
                element: "#captcha", mode: "popup", width: "320px",
                onClose: function() { report({error: "cancel"}); },
                onVerify: function(err, data) {
                    if (err || !data || typeof data.validate !== "string" || !data.validate.trim()) {
                        report({error: "verify"});
                    } else {
                        report({validate: data.validate.trim()});
                    }
                }
            }, function() {}, loadFailed);
        } catch (_) { loadFailed(); }
    };
    document.head.appendChild(loader);
    </script>
    """
}
