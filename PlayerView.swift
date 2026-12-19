import SwiftUI
import AVKit

struct PlayerView: UIViewControllerRepresentable {
    let item: AVPlayerItem?

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let vc = AVPlayerViewController()
        if let item = item {
            let player = AVPlayer(playerItem: item)
            vc.player = player
            vc.showsPlaybackControls = true
            player.play()
        }
        return vc
    }

    func updateUIViewController(_ vc: AVPlayerViewController, context: Context) {}
}
