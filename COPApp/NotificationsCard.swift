import SwiftUI
import UserNotifications

struct NotificationsCard: View {
    @State private var status: UNAuthorizationStatus = .notDetermined

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: iconName)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
                    .frame(width: 28, alignment: .center)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(.primary)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                Spacer()

                if status == .authorized || status == .provisional || status == .ephemeral {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundColor(.green)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Color(.tertiaryLabel))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
        .task { await refresh() }
        .onReceive(NotificationCenter.default.publisher(
            for: UIApplication.didBecomeActiveNotification
        )) { _ in
            Task { await refresh() }
        }
    }

    private var iconName: String {
        switch status {
        case .authorized, .provisional, .ephemeral: return "bell.badge.fill"
        case .denied: return "bell.slash.fill"
        default: return "bell.fill"
        }
    }

    private var iconColor: Color {
        switch status {
        case .authorized, .provisional, .ephemeral: return .brand
        case .denied: return .red
        default: return .brand
        }
    }

    private var title: String {
        switch status {
        case .authorized, .provisional, .ephemeral: return "Notifications On"
        case .denied: return "Notifications Off"
        default: return "Enable Notifications"
        }
    }

    private var subtitle: String {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return "You'll hear about announcements and events"
        case .denied:
            return "Tap to open iOS Settings to enable"
        default:
            return "Get pushes for announcements and events"
        }
    }

    private func action() {
        switch status {
        case .notDetermined:
            PushNotificationManager.shared.requestPermissionAndRegister()
            Task {
                try? await Task.sleep(nanoseconds: 500_000_000)
                await refresh()
            }
        case .denied:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        default:
            break
        }
    }

    private func refresh() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run { status = settings.authorizationStatus }
    }
}
