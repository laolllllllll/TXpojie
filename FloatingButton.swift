import SwiftUI

struct FloatingButton: View {
    var action: () -> Void
    @State private var position = CGPoint(x: 44, y: 200)
    @State private var dragStart: CGPoint = .zero
    @State private var dragged = false

    private let size: CGFloat = 64

    var body: some View {
        Image("laolv")
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.4), radius: 6, x: 0, y: 2)
            .position(position)
            .gesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { g in
                        if !dragged {
                            dragged = true
                            dragStart = position
                        }
                        let w = UIScreen.main.bounds.width
                        let h = UIScreen.main.bounds.height
                        var nx = dragStart.x + g.translation.width
                        var ny = dragStart.y + g.translation.height
                        nx = min(max(nx, size/2), w - size/2)
                        ny = min(max(ny, size/2), h - size/2)
                        position = CGPoint(x: nx, y: ny)
                    }
                    .onEnded { _ in
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            dragged = false
                        }
                    }
            )
            .onTapGesture {
                if !dragged { action() }
            }
    }
}
