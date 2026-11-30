import SwiftUI

/// 1:1 复刻图 3 的彩色菱形纸屑散落庆祝效果
struct ConfettiOverlayView: View {
    private struct Piece: Identifiable {
        let id = UUID()
        let xRatio: CGFloat
        let yRatio: CGFloat
        let color: Color
        let angle: Double
        let size: CGSize
    }

    private let pieces: [Piece] = [
        Piece(xRatio: 0.12, yRatio: 0.14, color: Color(hex: 0x36A2FF), angle: -18, size: CGSize(width: 22, height: 12)),
        Piece(xRatio: 0.54, yRatio: 0.08, color: Color(hex: 0xFFB800), angle: 16, size: CGSize(width: 22, height: 13)),
        Piece(xRatio: 0.85, yRatio: 0.12, color: Color(hex: 0xFF5D34), angle: 28, size: CGSize(width: 20, height: 14)),
        Piece(xRatio: 0.30, yRatio: 0.24, color: Color(hex: 0x3FE03F), angle: 20, size: CGSize(width: 20, height: 12)),
        Piece(xRatio: 0.92, yRatio: 0.28, color: Color(hex: 0x3FE03F), angle: -15, size: CGSize(width: 20, height: 12)),
        Piece(xRatio: 0.08, yRatio: 0.44, color: Color(hex: 0xFFB800), angle: -24, size: CGSize(width: 20, height: 12)),
        Piece(xRatio: 0.26, yRatio: 0.56, color: Color(hex: 0xA62BFF), angle: 14, size: CGSize(width: 22, height: 12)),
        Piece(xRatio: 0.72, yRatio: 0.52, color: Color(hex: 0x36A2FF), angle: 22, size: CGSize(width: 22, height: 12)),
        Piece(xRatio: 0.90, yRatio: 0.58, color: Color(hex: 0xFF5D34), angle: -18, size: CGSize(width: 20, height: 12))
    ]

    @State private var animate = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(pieces) { piece in
                    Rectangle()
                        .fill(piece.color)
                        .frame(width: piece.size.width, height: piece.size.height)
                        .rotationEffect(.degrees(piece.angle + (animate ? 18 : -8)))
                        .position(
                            x: geo.size.width * piece.xRatio,
                            y: geo.size.height * piece.yRatio + (animate ? 16 : -14)
                        )
                        .opacity(animate ? 1.0 : 0.0)
                }
            }
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.spring(response: 0.75, dampingFraction: 0.72)) {
                animate = true
            }
        }
    }
}
