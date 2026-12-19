import Foundation
import WebKit

final class WebModel: ObservableObject {
    weak var webView: WKWebView?
    @Published var debugLogs: [String] = []

    static let entryURL = URL(string: "https://hkj0g8.com/check?_did=1011572e9e9012654bda423f66cd5bbe67523d17c2b7ab4c61ca948e3b4d90ce0277ce9059bac57ed63037343e5c455f48665d2be876f9253374704ef4e0455f")!

    func appendLog(_ msg: String) {
        DispatchQueue.main.async {
            self.debugLogs.append(msg)
            if self.debugLogs.count > 200 { self.debugLogs.removeFirst(self.debugLogs.count - 200) }
        }
    }

    func extractVideoURL(completion: @escaping (URL?) -> Void) {
        guard let wv = webView else { completion(nil); return }
        wv.evaluateJavaScript(VideoExtractor.js) { result, _ in
            if let urlString = result as? String, !urlString.isEmpty,
               let url = URL(string: urlString) {
                completion(url)
            } else {
                completion(nil)
            }
        }
    }
}
