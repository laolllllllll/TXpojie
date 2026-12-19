import SwiftUI
import AVKit

struct ContentView: View {
    @StateObject private var model = WebModel()
    @State private var showPlayAlert = false
    @State private var detectedURL: URL?
    @State private var showPlayer = false
    @State private var playerItem: AVPlayerItem?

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
    }
}
