import SwiftUI

public struct PhotoCropperView: View {
    public let image: UIImage
    public let previewTitle: String
    public let previewSubtitle: String
    public let fontKey: EventFontKey
    public let initialScale: Double
    public let initialOffsetX: Double
    public let initialOffsetY: Double
    public let initialDimOpacity: Double
    public let themeMode: ThemeMode
    public let onCancel: () -> Void
    public let onConfirm: (_ scale: Double, _ offsetX: Double, _ offsetY: Double, _ dimOpacity: Double) -> Void

    @State private var scale: Double
    @State private var lastScale: Double
    @State private var offset: CGSize
    @State private var lastOffset: CGSize
    @State private var dimOpacity: Double
    @State private var containerSize: CGSize = .zero

    public init(
        image: UIImage,
        previewTitle: String,
        previewSubtitle: String,
        fontKey: EventFontKey,
        initialScale: Double = 1.0,
        initialOffsetX: Double = 0.0,
        initialOffsetY: Double = 0.0,
        initialDimOpacity: Double = 0.28,
        themeMode: ThemeMode = .system,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping (_ scale: Double, _ offsetX: Double, _ offsetY: Double, _ dimOpacity: Double) -> Void
    ) {
        self.image = image
        self.previewTitle = previewTitle
        self.previewSubtitle = previewSubtitle
        self.fontKey = fontKey
        self.initialScale = initialScale
        self.initialOffsetX = initialOffsetX
        self.initialOffsetY = initialOffsetY
        self.initialDimOpacity = initialDimOpacity
        self.themeMode = themeMode
        self.onCancel = onCancel
        self.onConfirm = onConfirm
        self._scale = State(initialValue: max(1.0, initialScale))
        self._lastScale = State(initialValue: max(1.0, initialScale))
        self._offset = State(initialValue: .zero)
        self._lastOffset = State(initialValue: .zero)
        self._dimOpacity = State(initialValue: initialDimOpacity)
    }

    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 18) {
                HStack {
                    Button(action: onCancel) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .untilGlass(in: Circle(), interactive: true, themeMode: .dark)
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .soft))

                    Spacer()

                    Text("Frame Background")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)

                    Spacer()

                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            scale = 1.0
                            lastScale = 1.0
                            offset = .zero
                            lastOffset = .zero
                        }
                        HapticEngine.shared.playSelection()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .untilGlass(in: Circle(), interactive: true, themeMode: .dark)
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .selection))
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                GeometryReader { proxy in
                    let w = max(1, proxy.size.width)
                    let h = max(1, proxy.size.height)

                    ZStack {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: w, height: h)
                            .scaleEffect(scale)
                            .offset(offset)
                            .clipped()

                        LinearGradient(
                            colors: [
                                Color.black.opacity(dimOpacity * 0.35),
                                Color.black.opacity(dimOpacity * 0.15),
                                Color.black.opacity(min(0.85, dimOpacity + 0.30)),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        VStack(spacing: 6) {
                            Spacer()
                            Text(previewSubtitle)
                                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                                .tracking(1.6)
                                .foregroundStyle(Color.white.opacity(0.88))
                            Text(previewTitle.isEmpty ? "Your Event" : previewTitle)
                                .font(fontKey.font(size: 34, weight: .bold))
                                .tracking(fontKey.tracking(for: 34))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .padding(24)
                    }
                    .frame(width: w, height: h)
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 30, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
                    )
                    .contentShape(Rectangle())
                    .gesture(
                        SimultaneousGesture(
                            DragGesture()
                                .onChanged { value in
                                    let maxX = w * 0.45 * scale
                                    let maxY = h * 0.45 * scale
                                    offset = CGSize(
                                        width: min(maxX, max(-maxX, lastOffset.width + value.translation.width)),
                                        height: min(maxY, max(-maxY, lastOffset.height + value.translation.height))
                                    )
                                }
                                .onEnded { _ in
                                    lastOffset = offset
                                },
                            MagnifyGesture()
                                .onChanged { value in
                                    scale = min(3.2, max(1.0, lastScale * value.magnification))
                                }
                                .onEnded { _ in
                                    lastScale = scale
                                }
                        )
                    )
                    .onTapGesture(count: 2) {
                        withAnimation(.snappy(duration: 0.25)) {
                            scale = 1.0
                            lastScale = 1.0
                            offset = .zero
                            lastOffset = .zero
                        }
                        HapticEngine.shared.playSelection()
                    }
                    .onAppear {
                        containerSize = proxy.size
                        offset = CGSize(
                            width: initialOffsetX * w,
                            height: initialOffsetY * h
                        )
                        lastOffset = offset
                    }
                }
                .padding(.horizontal, 18)

                VStack(spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "sun.min.fill")
                            .foregroundStyle(Color.white.opacity(0.7))
                        Slider(value: $dimOpacity, in: 0.05...0.68)
                            .tint(.white)
                        Image(systemName: "moon.fill")
                            .foregroundStyle(Color.white.opacity(0.7))
                    }
                    .padding(.horizontal, 22)

                    Button {
                        let normX = containerSize.width > 0 ? offset.width / containerSize.width : 0
                        let normY = containerSize.height > 0 ? offset.height / containerSize.height : 0
                        onConfirm(scale, normX, normY, dimOpacity)
                    } label: {
                        Text("Use Framed Photo")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(TactileButtonStyle(haptic: .rigid))
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 16)
            }
        }
    }
}
