import SwiftUI

public struct OnboardingView: View {
    @Environment(UntilStore.self) private var store
    @Environment(\.colorScheme) private var colorScheme
    @State private var step = 0
    @State private var requestingPermission = false

    public init() {}

    public var body: some View {
        let palette = UntilPalette.resolved(for: colorScheme, mode: store.settings.themeMode)

        ZStack {
            palette.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                if step == 0 {
                    VStack(spacing: 18) {
                        ZStack {
                            Circle()
                                .fill(palette.surface)
                                .frame(width: 96, height: 96)
                                .overlay(Circle().strokeBorder(palette.borderStrong, lineWidth: 1))
                            Image(systemName: "timer")
                                .font(.system(size: 40, weight: .semibold))
                                .foregroundStyle(palette.text)
                        }

                        Text("Until")
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .tracking(-0.8)
                            .foregroundStyle(palette.text)

                        Text("Every meaningful moment, tracked with calm clarity — home widgets, notes, and tactile craft.")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundStyle(palette.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 36)
                    }
                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .trailing)), removal: .opacity))
                } else {
                    VStack(spacing: 18) {
                        ZStack {
                            Circle()
                                .fill(palette.surface)
                                .frame(width: 96, height: 96)
                                .overlay(Circle().strokeBorder(palette.borderStrong, lineWidth: 1))
                            Image(systemName: "bell.badge.fill")
                                .font(.system(size: 38, weight: .semibold))
                                .foregroundStyle(palette.text)
                        }

                        Text("Stay on time")
                            .font(.system(size: 34, weight: .bold))
                            .tracking(-0.5)
                            .foregroundStyle(palette.text)

                        Text("Enable notifications so Until can remind you on the day, the week before, or keep your app badge updated.")
                            .font(.system(size: 15.5))
                            .foregroundStyle(palette.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 34)
                    }
                    .transition(.asymmetric(insertion: .opacity.combined(with: .move(edge: .trailing)), removal: .opacity))
                }

                Spacer()

                VStack(spacing: 12) {
                    if step == 0 {
                        Button {
                            withAnimation(.snappy(duration: 0.3)) {
                                step = 1
                            }
                        } label: {
                            Text("Continue")
                                .font(.system(size: 16.5, weight: .bold))
                                .foregroundStyle(palette.accentText)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(palette.accent, in: Capsule())
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .soft))
                    } else {
                        Button {
                            guard !requestingPermission else { return }
                            requestingPermission = true
                            Task {
                                _ = await NotificationManager.requestPermission()
                                HapticEngine.shared.playSuccess()
                                store.updateSettings { $0.hasOnboarded = true }
                                requestingPermission = false
                            }
                        } label: {
                            Text(requestingPermission ? "Requesting..." : "Allow Notifications")
                                .font(.system(size: 16.5, weight: .bold))
                                .foregroundStyle(palette.accentText)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(palette.accent, in: Capsule())
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .rigid))

                        Button {
                            store.updateSettings { $0.hasOnboarded = true }
                        } label: {
                            Text("Not Now")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(palette.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                        }
                        .buttonStyle(TactileButtonStyle(haptic: .light))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
    }
}
