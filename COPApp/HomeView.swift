import SwiftUI

struct HomeView: View {
    @Binding var isAdmin: Bool

    @State private var events: [Event] = []
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var upcoming: [Event] {
        let now = Date()
        let weekOut = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
        return events
            .filter { $0.startsAt >= now && $0.startsAt <= weekOut }
            .sorted { $0.startsAt < $1.startsAt }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    if isLoading && events.isEmpty {
                        ProgressView()
                            .padding(.top, 60)
                    } else if upcoming.isEmpty {
                        emptyState
                    } else {
                        ForEach(upcoming) { event in
                            NavigationLink {
                                EventDetailView(
                                    event: event,
                                    isAdmin: isAdmin,
                                    onChanged: { Task { await load() } }
                                )
                            } label: {
                                HomeEventCard(event: event)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("This Week")
            .refreshable { await load() }
            .task { if events.isEmpty { await load() } }
            .onAppear { Task { await load() } }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar")
                .font(.system(size: 56))
                .foregroundColor(.secondary.opacity(0.4))
            Text("No events this week")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.secondary)
            Text("Check back soon or look at the Events tab.")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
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

    private func load() async {
        isLoading = true
        do {
            events = try await SupabaseService.fetchEvents(pastWeeks: 0, futureWeeks: 2)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}

struct HomeEventCard: View {
    let event: Event

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            imageBanner

            VStack(alignment: .leading, spacing: 8) {
                Text(event.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 6) {
                    Image(systemName: "calendar")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text(dayLabel)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)

                    Text("·")
                        .foregroundColor(.secondary)

                    Image(systemName: "clock")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text(timeLabel)
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                }

                if let loc = event.location, !loc.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "mappin.circle")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                        Text(loc)
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(14)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 3)
    }

    @ViewBuilder
    private var imageBanner: some View {
        if let urlStr = event.imageURL, let url = URL(string: urlStr) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(height: 170)
                        .frame(maxWidth: .infinity)
                        .clipped()
                case .empty:
                    placeholderBanner
                        .overlay(ProgressView())
                case .failure:
                    placeholderBanner
                @unknown default:
                    placeholderBanner
                }
            }
        } else {
            placeholderBanner
        }
    }

    private var placeholderBanner: some View {
        ZStack {
            LinearGradient(
                colors: [Color.brand.opacity(0.85), Color.brandLight],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            VStack(spacing: 6) {
                Image(systemName: "calendar")
                    .font(.system(size: 36, weight: .light))
                    .foregroundColor(.white.opacity(0.9))
                Text(dayLabel.uppercased())
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
                    .tracking(1.2)
            }
        }
        .frame(height: 170)
        .frame(maxWidth: .infinity)
    }

    private var dayLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(event.startsAt) { return "Today" }
        if cal.isDateInTomorrow(event.startsAt) { return "Tomorrow" }
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMM d"
        return f.string(from: event.startsAt)
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return f.string(from: event.startsAt)
    }
}

#Preview {
    HomeView(isAdmin: .constant(true))
}
