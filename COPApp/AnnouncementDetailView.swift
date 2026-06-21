import SwiftUI

struct AnnouncementDetailView: View {
    let announcement: Announcement
    let isAdmin: Bool
    var onChanged: () -> Void

    @State private var showEditSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(announcement.title)
                    .font(.system(size: 28, weight: .bold))
                    .padding(.top, 8)

                HStack(spacing: 8) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.brand)
                    Text(authorLabel)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.brand)
                    Text("·")
                        .foregroundColor(.secondary)
                    Image(systemName: "clock")
                        .font(.system(size: 13))
                        .foregroundColor(.secondary)
                    Text(relativeTime)
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }

                Text(announcement.body)
                    .font(.system(size: 16))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)

                if !announcement.imageURLs.isEmpty {
                    VStack(spacing: 12) {
                        ForEach(announcement.imageURLs, id: \.self) { urlStr in
                            AsyncImage(url: URL(string: urlStr)) { phase in
                                switch phase {
                                case .empty:
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(height: 220)
                                        .overlay(ProgressView())
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFit()
                                        .frame(maxWidth: .infinity)
                                        .clipShape(RoundedRectangle(cornerRadius: 14))
                                case .failure:
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Color(.tertiarySystemFill))
                                        .frame(height: 200)
                                        .overlay(
                                            VStack(spacing: 6) {
                                                Image(systemName: "photo")
                                                    .font(.system(size: 30))
                                                Text("Image unavailable")
                                                    .font(.system(size: 13))
                                            }
                                            .foregroundColor(.secondary)
                                        )
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 40)
        }
        .background(Color(.systemBackground))
        .navigationTitle("Announcement")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isAdmin {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Edit") {
                        showEditSheet = true
                    }
                    .foregroundColor(.brand)
                    .fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            NavigationStack {
                AnnouncementComposerView(editing: announcement, onSaved: onChanged)
            }
        }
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
