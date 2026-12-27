import SwiftUI
import WebKit

// This view has no account model, phone field or SMS transport.
struct CaptchaDiagnostic: View {
    @State private var attempt = UUID()
    @State private var events = [String]()
    @State private var stopped = false
    @State private var store = WKWebsiteDataStore.nonPersistent()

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
                CaptchaView(store: store, onReady: {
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
    @State private var store = WKWebsiteDataStore.nonPersistent()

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
                CaptchaView(store: store, onReady: {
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
    let onReady: () -> Void
    let onValidate: (String) -> Void
    let onError: (String) -> Void
    var progress: (String) -> Void = { _ in }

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
            if let state = result["state"] {
                switch state {
                case "page": parent.progress("网页已打开")
                case "script": parent.progress("脚本已加载")
                case "ready": parent.onReady()
                case "layout": parent.progress("手动验证按钮已就绪")
                case "requested": parent.progress("已请求易盾验证")
                case "challenge": parent.progress("检测到验证面板")
                default: break
                }
                return
            }
            // The widget can close before the verification result arrives.
            if let reason = result["error"] {
                let suffix = detailSuffix(result)
                switch reason {
                case "cancel": parent.onError("验证窗口已关闭，尚未收到验证结果。可重新加载验证。" + suffix)
                case "verify": parent.onError("验证未通过，未申请短信。请重试。" + suffix)
                case "empty": parent.onError("未收到有效验证结果，未申请短信。请重新加载验证。" + suffix)
                case "blank": parent.onError("验证区仍为空白，请重新加载。" + suffix)
                case "script": parent.onError("易盾脚本未能加载，请检查网络。" + suffix)
                case "init": parent.onError("验证组件初始化失败，未申请短信。请重新加载验证。" + suffix)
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

        private func detailSuffix(_ result: [String: String]) -> String {
            var parts: [String] = []
            if let code = result["detail"],
               code.range(of: #"^-?[0-9]{1,8}$"#, options: .regularExpression) != nil {
                parts.append("错误码 " + code)
            }
            if let kind = result["kind"], ["网络","超时","配置","加载"].contains(kind) {
                parts.append(kind)
            }
            return parts.isEmpty ? "" : "（" + parts.joined(separator: " · ") + "）"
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
    <html>
    <head>
      <meta charset="utf-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
      <style>
        html, body {
          margin: 0;
          padding: 0;
          width: 100%;
          height: 100%;
          background: #141B29;
          color: #E2E8F0;
          font-family: sans-serif;
          display: flex;
          flex-direction: column;
          align-items: center;
          justify-content: center;
        }
        #captcha { width: 100%; }
        #verifyBtn {
          background: #38BDF8;
          color: #0B1120;
          border: none;
          border-radius: 12px;
          padding: 12px 28px;
          margin-top: 12px;
          font-size: 15px;
          font-weight: 600;
        }
      </style>
      <script src="https://cstaticdun.126.net/load.min.js"></script>
    </head>
    <body>
      <div id="captcha"></div>
      <button id="verifyBtn" style="display:none;">点击开始验证</button>
      <script>
      function report(result) { window.webkit.messageHandlers.captcha.postMessage(result); }
      report({state: "page"});
      var captchaIns = null;
      var challengeNotified = false;
      var triggered = false;
      var btn = document.getElementById("verifyBtn");
      function checkChallengeVisible() {
        if (challengeNotified) return;
        var el = document.querySelector('.yidun_modal, .yidun_popup--show, .yidun_panel');
        if (el) {
          var style = window.getComputedStyle(el);
          if (style.display !== 'none' && style.visibility !== 'hidden' && el.offsetHeight > 40) {
            challengeNotified = true;
            report({state: "challenge"});
          }
        }
      }
      function reportFailure(stage, err) {
        var code = String(err && err.code != null ? err.code : "");
        var msg = typeof err === "string" ? err : String(err && err.message || "");
        var kind = /timeout|超时/i.test(msg) ? "超时" :
                   /network|网络/i.test(msg) ? "网络" :
                   /config|配置/i.test(msg) ? "配置" :
                   /load|加载/i.test(msg) ? "加载" : "";
        report({error: stage, detail: /^-?[0-9]{1,8}$/.test(code) ? code : "", kind: kind});
      }
      var readyReported = false;
      function markReady() {
        if (readyReported) return;
        readyReported = true;
        report({state: "ready"});
      }
      function requestChallenge() {
        try {
          if (!captchaIns || typeof captchaIns.verify !== "function") {
            reportFailure("init", null);
            return;
          }
          report({state: "requested"});
          captchaIns.verify();
        } catch (err) { reportFailure("verify", err); }
      }
      function startCaptcha() {
        if (typeof initNECaptcha !== 'function') {
          report({error: "script"});
          return;
        }
        report({state: "script"});
        setInterval(checkChallengeVisible, 180);
        try {
        initNECaptcha({
          captchaId: "\(SMSVerification.widgetID)",
          element: "#captcha",
          mode: "bind",
          width: "300px",
          protocol: "https",
          onReady: markReady,
          onClose: function() { report({error: "cancel"}); },
          onVerify: function(err, data) {
            if (err) {
              challengeNotified = true;
              reportFailure("verify", err);
              return;
            }
            if (!data || typeof data.validate !== "string" || !data.validate.trim()) {
              report({error: "empty"});
              return;
            }
            report({validate: data.validate.trim()});
          }
        }, function(instance) {
          captchaIns = instance;
          btn.style.display = "inline-block";
          btn.onclick = requestChallenge;
          markReady();
          report({state: "layout"});
          if (!triggered) {
            triggered = true;
            requestChallenge();
          }
        }, function(err) {
          reportFailure("init", err);
        });
        } catch (err) { reportFailure("init", err); }
      }
      if (document.readyState === "complete") {
        startCaptcha();
      } else {
        window.onload = startCaptcha;
      }
      </script>
    </body>
    </html>
    """
}
