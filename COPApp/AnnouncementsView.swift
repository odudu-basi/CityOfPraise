import SwiftUI

struct AnnouncementsView: View {
    @Binding var isAdmin: Bool

    @State private var announcements: [Announcement] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var shownOlderCount = 0

    private static let pageSize = 10
    private static let recentWindowWeeks = 3
    private static let maxAgeWeeks = 12

    private var threeWeeksAgo: Date {
        Calendar.current.date(byAdding: .weekOfYear, value: -Self.recentWindowWeeks, to: Date()) ?? Date()
    }

    private var recent: [Announcement] {
        announcements.filter { $0.createdAt >= threeWeeksAgo }
    }

    private var older: [Announcement] {
        announcements.filter { $0.createdAt < threeWeeksAgo }
    }

    private var visibleOlder: [Announcement] {
        Array(older.prefix(shownOlderCount))
    }

    private var hasMoreOlder: Bool {
        shownOlderCount < older.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    if isLoading && announcements.isEmpty {
                        ProgressView()
                            .padding(.top, 60)
                    } else if announcements.isEmpty {
                        emptyState
                    } else {
                        ForEach(recent) { ann in
                            NavigationLink {
                                AnnouncementDetailView(
                                    announcement: ann,
                                    isAdmin: isAdmin,
                                    onChanged: { Task { await load() } }
                                )
                            } label: {
                                AnnouncementCard(announcement: ann)
                            }
                            .buttonStyle(.plain)
                        }

                        if !older.isEmpty {
                            if shownOlderCount > 0 {
                                HStack {
                                    Text("Older")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.secondary)
                                    Spacer()
                                }
                                .padding(.top, 8)
                            }

                            ForEach(visibleOlder) { ann in
                                NavigationLink {
                                    AnnouncementDetailView(
                                        announcement: ann,
                                        isAdmin: isAdmin,
                                        onChanged: { Task { await load() } }
                                    )
                                } label: {
                                    AnnouncementCard(announcement: ann)
                                }
                                .buttonStyle(.plain)
                            }

                            if hasMoreOlder {
                                Button(action: showMore) {
                                    Text("Show more")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.brand)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .background(Color.brand.opacity(0.1))
                                        .cornerRadius(12)
                                }
                                .padding(.top, 4)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Announcements")
            .refreshable { await load() }
            .task { if announcements.isEmpty { await load() } }
            .onAppear { Task { await load() } }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "megaphone")
                .font(.system(size: 56))
                .foregroundColor(.secondary.opacity(0.4))
            Text("No announcements yet")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.secondary)
            if let errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .padding(.top, 80)
        .frame(maxWidth: .infinity)
    }

    private func showMore() {
        withAnimation {
            shownOlderCount = min(shownOlderCount + Self.pageSize, older.count)
        }
    }

    private func load() async {
        isLoading = true
        do {
            let fetched = try await SupabaseService.fetchAnnouncements(maxAgeWeeks: Self.maxAgeWeeks)
            announcements = fetched
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

struct AnnouncementCard: View {
    let announcement: Announcement

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(announcement.title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .truncationMode(.tail)

            Text(announcement.body)
                .font(.system(size: 15))
                .foregroundColor(.primary.opacity(0.88))
                .multilineTextAlignment(.leading)
                .lineLimit(3)
                .truncationMode(.tail)

            if !announcement.imageURLs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(announcement.imageURLs, id: \.self) { urlStr in
                            AsyncImage(url: URL(string: urlStr)) { phase in
                                switch phase {
                                case .empty:
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(width: 120, height: 120)
                                        .overlay(ProgressView())
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 120, height: 120)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                case .failure:
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(width: 120, height: 120)
                                        .overlay(
                                            Image(systemName: "photo")
                                                .foregroundColor(.secondary)
                                        )
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        }
                    }
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.brand)
                Text(authorLabel)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.brand)

                Text("·")
                    .foregroundColor(.secondary)

                Image(systemName: "clock")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                Text(relativeTime)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)

                Spacer()
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }

    private var authorLabel: String {
        let name = announcement.authorName?.trimmingCharacters(in: .whitespaces) ?? ""
        return name.isEmpty ? "Admin" : name
    }

    private var relativeTime: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: announcement.createdAt, relativeTo: Date())
    }
}

#Preview {
    AnnouncementsView(isAdmin: .constant(true))
}
