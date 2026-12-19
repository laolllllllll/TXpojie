import SwiftUI
import WebKit

struct WebViewContainer: UIViewRepresentable {
    @ObservedObject var model: WebModel

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        // 注入 hls.js 劫持脚本 + 强制 HTML 渲染器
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
        // 伪装桌面 Chrome，让站点按桌面（能跑的）版本渲染
        wv.customUserAgent = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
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
