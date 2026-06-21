import SwiftUI

struct AdminConsoleView: View {
    @State private var showAddEventSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    NavigationLink {
                        AnnouncementComposerView()
                    } label: {
                        AdminCard(
                            title: "Announcement",
                            subtitle: "Send a push to everyone with the app",
                            systemImage: "megaphone.fill",
                            iconColor: .brand
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        showAddEventSheet = true
                    } label: {
                        AdminCard(
                            title: "Add Event",
                            subtitle: "Post an upcoming event",
                            systemImage: "calendar.badge.plus",
                            iconColor: .blue
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Admin")
            .sheet(isPresented: $showAddEventSheet) {
                AddEventView(onSaved: {})
            }
        }
    }
}

struct AdminCard: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let iconColor: Color

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 56, height: 56)
                Image(systemName: systemImage)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundColor(iconColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Color(.tertiaryLabel))
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

#Preview {
    AdminConsoleView()
}
