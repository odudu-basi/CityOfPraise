import SwiftUI

struct EventDetailView: View {
    let event: Event
    let isAdmin: Bool
    var onChanged: () -> Void

    @State private var showEditSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(event.title)
                    .font(.system(size: 28, weight: .bold))
                    .padding(.top, 8)

                detailCard {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.brand)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(dayLabel)
                                .font(.system(size: 15, weight: .semibold))
                            Text(timeLabel)
                                .font(.system(size: 14))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                if let loc = event.location, !loc.isEmpty {
                    detailCard {
                        HStack(spacing: 12) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.brand)
                                .frame(width: 28)
                            Text(loc)
                                .font(.system(size: 15))
                        }
                    }
                }

                if let desc = event.description, !desc.isEmpty {
                    detailCard {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "text.alignleft")
                                .font(.system(size: 18))
                                .foregroundColor(.brand)
                                .frame(width: 28)
                            Text(desc)
                                .font(.system(size: 15))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .multilineTextAlignment(.leading)
                        }
                    }
                }

                if !event.reminders.isEmpty {
                    detailCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(.brand)
                                    .frame(width: 28)
                                Text("Reminders")
                                    .font(.system(size: 15, weight: .semibold))
                            }
                            ForEach(event.reminders.sorted { $0.minutesBefore > $1.minutesBefore }) { reminder in
                                Text("• \(reminderLabel(reminder.minutesBefore))")
                                    .font(.system(size: 14))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 40)
                            }
                        }
                    }
                }

                if let author = event.createdByName, !author.isEmpty {
                    detailCard {
                        HStack(spacing: 12) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.brand)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Created by")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                Text(author)
                                    .font(.system(size: 15, weight: .semibold))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Event")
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
            AddEventView(editing: event, onSaved: onChanged)
        }
    }

    @ViewBuilder
    private func detailCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(14)
    }

    private var dayLabel: String {
        let f = DateFormatter()
        f.dateStyle = .full
        return f.string(from: event.startsAt)
    }

    private var timeLabel: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return "\(f.string(from: event.startsAt)) – \(f.string(from: event.endsAt))"
    }

    private func reminderLabel(_ minutes: Int) -> String {
        switch minutes {
        case ..<60:
            return "\(minutes) minute\(minutes == 1 ? "" : "s") before"
        case 60..<1440:
            let h = minutes / 60
            return "\(h) hour\(h == 1 ? "" : "s") before"
        case 1440..<10080:
            let d = minutes / 1440
            return "\(d) day\(d == 1 ? "" : "s") before"
        default:
            let w = minutes / 10080
            return "\(w) week\(w == 1 ? "" : "s") before"
        }
    }
}
