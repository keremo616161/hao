import SwiftUI

extension Palette {
    var symbol: String {
        switch self {
        case .polar: "snowflake"
        case .lava: "flame.fill"
        case .iris: "moon.stars.fill"
        }
    }
    var colors: [Color] {
        switch self {
        case .polar: [.init(red:0.01, green:0.08, blue:0.22), .blue, .mint, .cyan]
        case .lava: [.init(red:0.22, green:0.01, blue:0.12), .red, .orange, .yellow]
        case .iris: [.init(red:0.09, green:0.02, blue:0.22), .indigo, .purple, .pink]
        }
    }
}

struct Artwork: View {
    let palette: Palette
    let phase: Int
    var body: some View {
        Canvas { context, size in
            let colors = palette.colors
            let w = size.width, h = size.height
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [colors[0],colors[1]]), startPoint: .zero, endPoint: CGPoint(x:w,y:h)))
            for index in 0..<8 {
                let t = CGFloat(index) / 8
                let offset = CGFloat(phase) / 100
                var path = Path()
                path.move(to: CGPoint(x:0,y:h * (0.32 + t * 0.65)))
                path.addCurve(to: CGPoint(x:w,y:h * (0.06 + t * 0.9)),
                    control1: CGPoint(x:w * offset, y:h * (1.1 - t * 0.5)),
                    control2: CGPoint(x:w * (1 - offset),y:h * (t - 0.25)))
                path.addLine(to: CGPoint(x:w,y:h))
                path.addLine(to: CGPoint(x:0,y:h))
                path.closeSubpath()
                context.fill(path, with: .linearGradient(Gradient(colors: [
                    colors[2 + index % 2], colors[1], colors[0]]),
                    startPoint: CGPoint(x:w * t,y:h * t * 0.6), endPoint: CGPoint(x:w * (1-t),y:h)))
                context.stroke(path, with: .color(.white.opacity(0.26)), lineWidth: w / 1300)
            }
        }
    }
}
