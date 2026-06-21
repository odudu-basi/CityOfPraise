import SwiftUI

struct SettingsView: View {
    @Binding var isAdmin: Bool
    @AppStorage("adminName") private var adminName = ""

    @State private var showLoginSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    section(title: "Notifications") {
                        NotificationsCard()
                    }

                    section(title: "Support") {
                        SettingsCard(
                            title: "Leave a Review",
                            systemImage: "star.fill",
                            iconColor: .yellow
                        ) { }

                        SettingsCard(
                            title: "Give to the Church",
                            systemImage: "hands.sparkles.fill",
                            iconColor: .brand
                        ) { }
                    }

                    section(title: "Legal") {
                        SettingsCard(
                            title: "Privacy Policy",
                            systemImage: "hand.raised.fill",
                            iconColor: .brand
                        ) { }

                        SettingsCard(
                            title: "Terms and Conditions",
                            systemImage: "doc.text.fill",
                            iconColor: .blue
                        ) { }
                    }

                    section(title: "Admin") {
                        if isAdmin {
                            SettingsCard(
                                title: "Signed in as \(adminName.isEmpty ? "Admin" : adminName)",
                                systemImage: "person.crop.circle.fill.badge.checkmark",
                                iconColor: .brand
                            ) { }

                            SettingsCard(
                                title: "Exit Admin Mode",
                                systemImage: "lock.fill",
                                iconColor: .red
                            ) {
                                withAnimation { isAdmin = false }
                            }
                        } else {
                            SettingsCard(
                                title: "Admin",
                                systemImage: "key.fill",
                                iconColor: .brand
                            ) {
                                showLoginSheet = true
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Settings")
            .sheet(isPresented: $showLoginSheet) {
                AdminLoginView(isAdmin: $isAdmin)
            }
        }
    }

    @ViewBuilder
    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 22, weight: .bold))
                .padding(.leading, 4)

            VStack(spacing: 12) {
                content()
            }
        }
    }
}

struct SettingsCard: View {
    let title: String
    let systemImage: String
    let iconColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: systemImage)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
                    .frame(width: 28, alignment: .center)

                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.primary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(.tertiaryLabel))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    SettingsView(isAdmin: .constant(false))
}
