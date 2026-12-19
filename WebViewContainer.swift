import SwiftUI
import WebKit

struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var model: WebModel

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        // 注入脚本：干掉 serviceWorker（治白屏）+ 强制 HTML 渲染器 + hls 劫持
        let swKill = WKUserScript(source: VideoExtractor.serviceWorkerKillScript,
                                  injectionTime: .atDocumentStart,
                                  forMainFrameOnly: false)
        config.userContentController.addUserScript(swKill)
        let hook = WKUserScript(source: VideoExtractor.hookScript,
                                injectionTime: .atDocumentStart,
                                forMainFrameOnly: false)
        config.userContentController.addUserScript(hook)
        let rendererForce = WKUserScript(source: VideoExtractor.rendererForceScript,
                                         injectionTime: .atDocumentStart,
                                         forMainFrameOnly: false)
        config.userContentController.addUserScript(rendererForce)

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.uiDelegate = context.coordinator
        // 伪装 iPhone Safari UA（和能正常打开的 WebClip 一致），避开站点对内置 WebView 的识别
        wv.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        model.webView = wv
        wv.load(URLRequest(url: WebModel.entryURL))
        return wv
    }

    func updateUIView(_ wv: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let parent: WebViewContainer
        var retryCount = 0
        init(_ p: WebViewContainer) { parent = p }

        func webView(_ webView: WKWebView,
                     decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(.allow)
        }

        func webView(_ webView: WKWebView,
                     createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction,
                     windowFeatures: WKWindowFeatures) -> WKWebView? {
            // 新窗口弹窗改为当前窗口加载
            if let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }

        // 白屏检测：加载完成后 6 秒查一次，Flutter 没渲染出来就重载，最多 3 次
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
                let js = "document.querySelector('flutter-view, flt-glass-pane, video') !== null || document.body.innerText.trim().length > 2"
                webView.evaluateJavaScript(js) { result, _ in
                    let rendered = (result as? Bool) ?? true
                    if !rendered && self.retryCount < 3 {
                        self.retryCount += 1
                        webView.reload()
                    }
                }
            }
        }
    }
}
