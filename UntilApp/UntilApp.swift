import SwiftUI
@preconcurrency import UserNotifications

@MainActor
private final class NotificationRouterDelegate: NSObject, UNUserNotificationCenterDelegate {
    var onOpenEvent: ((String) -> Void)?

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let eventId = response.notification.request.content.userInfo["eventId"] as? String
        if let eventId {
            Task { @MainActor in
                self.onOpenEvent?(eventId)
            }
        }
        completionHandler()
    }
}

@main
public struct UntilApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store = UntilStore()
    @State private var deepLinkedEventID: String?
    @State private var deepLinkedCreate = false
    @State private var notificationDelegate = NotificationRouterDelegate()

    public init() {}

    private var preferredColorScheme: ColorScheme? {
        switch store.settings.themeMode {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    public var body: some Scene {
        WindowGroup {
            Group {
                if store.settings.hasOnboarded {
                    HomeView(
                        deepLinkedEventID: $deepLinkedEventID,
                        deepLinkedCreate: $deepLinkedCreate
                    )
                } else {
                    OnboardingView()
                }
            }
            .environment(store)
            .preferredColorScheme(preferredColorScheme)
            .onAppear {
                notificationDelegate.onOpenEvent = { id in
                    deepLinkedEventID = id
                }
                UNUserNotificationCenter.current().delegate = notificationDelegate
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active || phase == .background {
                    store.pushWidgetSnapshotAndReload()
                }
            }
            .onOpenURL { url in
                guard url.scheme == AppConstants.urlScheme else { return }
                if url.host == "create" {
                    deepLinkedCreate = true
                } else if url.host == "event" {
                    let eventId = url.pathComponents.last(where: { $0 != "/" })
                    if let eventId, !eventId.isEmpty {
                        deepLinkedEventID = eventId
                    }
                }
            }
        }
    }
}
