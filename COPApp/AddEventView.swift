import SwiftUI
import PhotosUI

struct AddEventView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("adminName") private var adminName = ""

    var initialDate: Date = Date()
    var editing: Event? = nil
    var onSaved: () -> Void

    @State private var title = ""
    @State private var description = ""
    @State private var location = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date().addingTimeInterval(3600)
    @State private var reminderMinutes: [Int] = [10]
    @State private var notifyEveryone = true
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var existingImageURL: String?
    @State private var removedExistingImage = false

    private let reminderPresets: [(label: String, minutes: Int)] = [
        ("5 minutes before", 5),
        ("10 minutes before", 10),
        ("15 minutes before", 15),
        ("30 minutes before", 30),
        ("1 hour before", 60),
        ("2 hours before", 120),
        ("1 day before", 1440),
        ("2 days before", 2880),
        ("1 week before", 10080)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section("Event") {
                        TextField("Title", text: $title)
                        TextField("Location (optional)", text: $location)
                        TextField("Description (optional)", text: $description, axis: .vertical)
                            .lineLimit(3...6)
                    }

                    Section("Picture (optional)") {
                        PhotosPicker(
                            selection: $selectedPhoto,
                            matching: .images
                        ) {
                            Label(
                                (selectedImage != nil || (existingImageURL != nil && !removedExistingImage))
                                ? "Change Picture" : "Add Picture",
                                systemImage: "photo.badge.plus"
                            )
                            .foregroundColor(.brand)
                        }

                        if let img = selectedImage {
                            imagePreview(image: Image(uiImage: img))
                        } else if let urlStr = existingImageURL, !removedExistingImage, let url = URL(string: urlStr) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    imagePreview(image: image)
                                case .empty:
                                    ProgressView().frame(maxWidth: .infinity)
                                case .failure:
                                    Text("Couldn't load existing image")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        }

                        if selectedImage != nil || (existingImageURL != nil && !removedExistingImage) {
                            Button(role: .destructive) {
                                selectedImage = nil
                                selectedPhoto = nil
                                removedExistingImage = true
                            } label: {
                                Label("Remove Picture", systemImage: "trash")
                            }
                        }
                    }

                    Section("When") {
                        DatePicker(
                            "Starts",
                            selection: $startDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        DatePicker(
                            "Ends",
                            selection: $endDate,
                            in: startDate...,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                    }

                    Section {
                        ForEach(reminderMinutes.indices, id: \.self) { idx in
                            HStack {
                                Image(systemName: "bell.fill")
                                    .foregroundColor(.brand)
                                Text(label(for: reminderMinutes[idx]))
                                Spacer()
                                Button {
                                    reminderMinutes.remove(at: idx)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Menu {
                            ForEach(reminderPresets, id: \.minutes) { preset in
                                Button(preset.label) {
                                    if !reminderMinutes.contains(preset.minutes) {
                                        reminderMinutes.append(preset.minutes)
                                        reminderMinutes.sort()
                                    }
                                }
                            }
                        } label: {
                            Label("Add reminder", systemImage: "plus.circle.fill")
                                .foregroundColor(.brand)
                        }
                    } header: {
                        Text("Reminders")
                    }

                    Section {
                        Toggle("Notify everyone", isOn: $notifyEveryone)
                            .tint(.brand)
                    } footer: {
                        Text(notifyEveryone
                             ? "Everyone with the app will be notified."
                             : "Only people who opted in to event notifications will be notified.")
                    }

                    if let errorMessage {
                        Section {
                            Text(errorMessage)
                                .font(.footnote)
                                .foregroundColor(.red)
                        }
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .dismissKeyboardOnTap()
                .keyboardDoneButton()

                VStack {
                    Button(action: save) {
                        Group {
                            if isSaving {
                                ProgressView().tint(.white)
                            } else {
                                Text("Save").font(.system(size: 17, weight: .semibold))
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(canSubmit ? Color.brand : Color.gray.opacity(0.4))
                        .cornerRadius(14)
                    }
                    .disabled(!canSubmit || isSaving)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle(editing == nil ? "New Event" : "Edit Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                if let editing { populate(from: editing) }
                else { seedDates() }
            }
            .onChange(of: selectedPhoto) { _, newItem in
                Task {
                    if let item = newItem,
                       let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run {
                            selectedImage = img
                            removedExistingImage = false
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func imagePreview(image: Image) -> some View {
        image
            .resizable()
            .scaledToFill()
            .frame(height: 160)
            .frame(maxWidth: .infinity)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func populate(from event: Event) {
        title = event.title
        description = event.description ?? ""
        location = event.location ?? ""
        startDate = event.startsAt
        endDate = event.endsAt
        reminderMinutes = event.reminders.map(\.minutesBefore).sorted()
        notifyEveryone = event.notifyEveryone
        existingImageURL = event.imageURL
    }

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && endDate > startDate
    }

    private func seedDates() {
        let cal = Calendar.current
        let nowHour = cal.component(.hour, from: Date())
        var comps = cal.dateComponents([.year, .month, .day], from: initialDate)
        comps.hour = nowHour
        comps.minute = 0
        let start = cal.date(from: comps) ?? initialDate
        startDate = start
        endDate = start.addingTimeInterval(3600)
    }

    private func resolveImageURL() async throws -> String? {
        if let img = selectedImage {
            return try await SupabaseService.uploadEventImage(img)
        }
        if removedExistingImage { return nil }
        return existingImageURL
    }

    private func label(for minutes: Int) -> String {
        switch minutes {
        case ..<60:
            return "\(minutes) minute\(minutes == 1 ? "" : "s") before"
        case 60..<1440:
            let hours = minutes / 60
            return "\(hours) hour\(hours == 1 ? "" : "s") before"
        case 1440..<10080:
            let days = minutes / 1440
            return "\(days) day\(days == 1 ? "" : "s") before"
        default:
            let weeks = minutes / 10080
            return "\(weeks) week\(weeks == 1 ? "" : "s") before"
        }
    }

    private func save() {
        Task {
            isSaving = true
            errorMessage = nil
            let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
            let trimmedDesc = description.trimmingCharacters(in: .whitespaces)
            let trimmedLoc = location.trimmingCharacters(in: .whitespaces)
            let author = adminName.isEmpty ? "Admin" : adminName
            do {
                let finalImageURL = try await resolveImageURL()
                if let editing {
                    try await SupabaseService.updateEvent(
                        id: editing.id,
                        title: trimmedTitle,
                        description: trimmedDesc.isEmpty ? nil : trimmedDesc,
                        startsAt: startDate,
                        endsAt: endDate,
                        location: trimmedLoc.isEmpty ? nil : trimmedLoc,
                        notifyEveryone: notifyEveryone,
                        imageURL: finalImageURL,
                        reminders: reminderMinutes
                    )
                } else {
                    _ = try await SupabaseService.insertEvent(
                        title: trimmedTitle,
                        description: trimmedDesc.isEmpty ? nil : trimmedDesc,
                        startsAt: startDate,
                        endsAt: endDate,
                        location: trimmedLoc.isEmpty ? nil : trimmedLoc,
                        createdByName: author,
                        notifyEveryone: notifyEveryone,
                        imageURL: finalImageURL,
                        reminders: reminderMinutes
                    )
                }
                let gen = UINotificationFeedbackGenerator()
                gen.notificationOccurred(.success)
                onSaved()
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
                let gen = UINotificationFeedbackGenerator()
                gen.notificationOccurred(.error)
            }
            isSaving = false
        }
    }
}

#Preview {
    AddEventView(onSaved: {})
}
