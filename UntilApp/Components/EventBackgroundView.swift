import SwiftUI

public struct EventBackgroundView: View {
    public let backgroundType: BackgroundType
    public let backgroundValue: String
    public let cropScale: Double
    public let cropOffsetX: Double
    public let cropOffsetY: Double
    public let dimOpacity: Double

    public init(
        backgroundType: BackgroundType,
        backgroundValue: String,
        cropScale: Double = 1.0,
        cropOffsetX: Double = 0.0,
        cropOffsetY: Double = 0.0,
        dimOpacity: Double = 0.28
    ) {
        self.backgroundType = backgroundType
        self.backgroundValue = backgroundValue
        self.cropScale = cropScale
        self.cropOffsetX = cropOffsetX
        self.cropOffsetY = cropOffsetY
        self.dimOpacity = dimOpacity
    }

    public var body: some View {
        GeometryReader { proxy in
            ZStack {
                switch backgroundType {
                case .photo:
                    if let uiImage = MediaStorage.loadImage(for: backgroundValue) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .scaleEffect(max(1.0, cropScale))
                            .offset(
                                x: cropOffsetX * proxy.size.width,
                                y: cropOffsetY * proxy.size.height
                            )
                            .clipped()
                    } else {
                        LinearGradient(
                            colors: [Color(hex: "#0F172A"), Color(hex: "#312E81")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }

                case .gradient:
                    let pair = GradientPreset.parseColors(from: backgroundValue)
                    LinearGradient(
                        colors: [Color(hex: pair.startHex), Color(hex: pair.endHex)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                case .solid:
                    Color(hex: backgroundValue)
                }

                LinearGradient(
                    colors: [
                        Color.black.opacity(dimOpacity * 0.35),
                        Color.black.opacity(dimOpacity * 0.15),
                        Color.black.opacity(min(0.82, dimOpacity + 0.30)),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}
