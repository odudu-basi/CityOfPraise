import SwiftUI

struct MainTabView: View {
    @State private var isAdmin = false

    var body: some View {
        TabView {
            HomeView(isAdmin: $isAdmin)
                .tabItem {
                    Label("Home", systemImage: "house.fill")
                }

            EventsView(isAdmin: $isAdmin)
                .tabItem {
                    Label("Events", systemImage: "calendar")
                }

            if isAdmin {
                AdminConsoleView()
                    .tabItem {
                        Label("Admin", systemImage: "plus.circle.fill")
                    }
            }

            AnnouncementsView(isAdmin: $isAdmin)
                .tabItem {
                    Label("Announcements", systemImage: "megaphone.fill")
                }

            SettingsView(isAdmin: $isAdmin)
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(Color.brand)
    }
}

struct ComingSoonView: View {
    let title: String
    let systemImage: String

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: systemImage)
                    .font(.system(size: 56))
                    .foregroundColor(Color.brand)
                    .padding(.bottom, 8)

                Text("Coming Soon")
                    .font(.system(size: 28, weight: .bold, design: .rounded))

                Text("The \(title) section is on the way.")
                    .font(.system(size: 16))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(title)
        }
    }
}

#Preview {
    MainTabView()
}
