// Renders the app icon (and a preview sheet) from the shared SwiftUI tomato.
// Usage: Tools/IconRenderer/render.sh
import AppKit
import SwiftUI

struct AppIconView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.86, green: 0.95, blue: 0.80), Color(red: 0.50, green: 0.77, blue: 0.43)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(
                colors: [.white.opacity(0.55), .clear],
                center: UnitPoint(x: 0.3, y: 0.25),
                startRadius: 0,
                endRadius: 520
            )
            TomatoView(color: Theme.tomato)
                .frame(width: 800, height: 800)
                .offset(y: 30)
        }
        .frame(width: 1024, height: 1024)
    }
}

struct PreviewSheet: View {
    var body: some View {
        VStack(spacing: 30) {
            TomatoView(color: Theme.tomato).frame(width: 420)
            HStack(spacing: 24) {
                TomatoView(color: Theme.ripeColor(0)).frame(width: 160)
                TomatoView(color: Theme.ripeColor(0.5)).frame(width: 160)
                TomatoView(color: Theme.ripeColor(1)).frame(width: 160)
                TomatoView().frame(width: 40)
                TomatoView().frame(width: 24)
            }
        }
        .padding(40)
        .background(Color(red: 1, green: 0.975, blue: 0.96))
    }
}

@MainActor
func write<V: View>(_ view: V, to path: String, scale: CGFloat = 1) {
    let renderer = ImageRenderer(content: view)
    renderer.scale = scale
    guard
        let image = renderer.cgImage,
        let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    else { fatalError("render failed") }
    try! data.write(to: URL(fileURLWithPath: path))
    print("wrote \(path)")
}

@main
struct Renderer {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        write(AppIconView(), to: args[1])
        if args.count > 2 {
            write(PreviewSheet(), to: args[2])
        }
    }
}
