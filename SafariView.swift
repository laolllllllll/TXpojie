import SwiftUI
import SafariServices

/// 真正的 Safari 进程（和 WebClip 同源引擎），用于对照/兜底
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let vc = SFSafariViewController(url: url)
        return vc
    }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}
