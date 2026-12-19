import SwiftUI
import AVKit

struct ContentView: View {
    @StateObject private var model = WebModel()
    @State private var showPlayAlert = false
    @State private var detectedURL: URL?
    @State private var showPlayer = false
    @State private var playerItem: AVPlayerItem?
    @State private var showSafari = false

    var body: some View {
        ZStack(alignment: .topLeading) {
            WebViewContainer(model: model)
                .ignoresSafeArea()

            FloatingButton {
                model.extractVideoURL { url in
                    detectedURL = url
                    showPlayAlert = true
                }
            }
            .padding(.top, 60)
            .padding(.leading, 8)

            // 兜底：真正的 Safari 进程打开当前页（和 WebClip 同一引擎）
            Button("Safari 打开") {
                showSafari = true
            }
            .font(.system(size: 12, weight: .bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.orange)
            .foregroundColor(.black)
            .cornerRadius(8)
            .padding(.top, 64)
            .padding(.trailing, 10)
            .frame(maxWidth: .infinity, alignment: .trailing)

            // 调试日志浮层（确认白屏原因后删掉）
            VStack(alignment: .leading, spacing: 2) {
                Text("DEBUG \(model.debugLogs.count) 条")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.yellow)
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(model.debugLogs.suffix(40).enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundColor(.green)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxHeight: 150)
            }
            .padding(6)
            .background(Color.black.opacity(0.6))
            .cornerRadius(6)
            .padding(.bottom, 8)
            .padding(.leading, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
        .alert("是否全屏播放完整版", isPresented: $showPlayAlert) {
            Button("全屏播放") {
                if let u = detectedURL {
                    playerItem = AVPlayerItem(url: u)
                    showPlayer = true
                }
            }
            Button("取消", role: .cancel) {}
        }
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(item: playerItem)
                .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showSafari) {
            SafariView(url: model.webView?.url ?? WebModel.entryURL)
                .ignoresSafeArea()
        }
    }
}
