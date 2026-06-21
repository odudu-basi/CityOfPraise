import SwiftUI
import PhotosUI

struct AnnouncementComposerView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("adminName") private var adminName = ""

    var editing: Announcement? = nil
    var onSaved: () -> Void = {}

    @State private var title = ""
    @State private var bodyText = ""
    @State private var selectedItems: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage] = []
    @State private var notifyEveryone = true
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showSuccessAlert = false
    @State private var sentCount = 0

    private var isEditing: Bool { editing != nil }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("Title") {
                    TextField("e.g. Sunday service moved to 11am", text: $title)
                }

                Section("Body") {
                    TextEditor(text: $bodyText)
                        .frame(minHeight: 120)
                }

                if !isEditing {
                    Section("Pictures (optional)") {
                        PhotosPicker(
                            selection: $selectedItems,
                            maxSelectionCount: 5,
                            matching: .images
                        ) {
                            Label("Add Pictures", systemImage: "photo.badge.plus")
                                .foregroundColor(.brand)
                        }

                        if !selectedImages.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 10) {
                                    ForEach(Array(selectedImages.enumerated()), id: \.offset) { _, img in
                                        Image(uiImage: img)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 80, height: 80)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }

                    Section {
                        Toggle("Notify everyone", isOn: $notifyEveryone)
                            .tint(.brand)
                    } footer: {
                        Text(notifyEveryone
                             ? "Everyone with the app will get a push notification."
                             : "Saved to the announcements feed only — no push.")
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.footnote)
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
                            ProgressView()
                                .tint(.white)
                        } else {
                            Text("Save")
                                .font(.system(size: 17, weight: .semibold))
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
        .navigationTitle(isEditing ? "Edit Announcement" : "Announcement")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedItems) { _, items in
            Task { await loadImages(from: items) }
        }
        .onAppear {
            if let editing {
                title = editing.title
                bodyText = editing.body
            }
        }
        .alert(isEditing ? "Saved!" : "Sent!", isPresented: $showSuccessAlert) {
            Button("OK") { dismiss() }
        } message: {
            if isEditing {
                Text("Announcement updated.")
            } else {
                Text(notifyEveryone
                     ? "Announcement saved and \(sentCount > 0 ? "pushed to \(sentCount) device\(sentCount == 1 ? "" : "s")." : "pushes are on the way.")"
                     : "Announcement saved.")
            }
        }
    }

    private var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty
            && !bodyText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func loadImages(from items: [PhotosPickerItem]) async {
        var newImages: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                newImages.append(img)
            }
        }
        await MainActor.run { selectedImages = newImages }
    }

    private func save() {
        Task {
            isSaving = true
            errorMessage = nil
            let trimmedTitle = title.trimmingCharacters(in: .whitespaces)
            let trimmedBody = bodyText.trimmingCharacters(in: .whitespaces)
            let author = adminName.isEmpty ? "Admin" : adminName
            do {
                if let editing {
                    try await SupabaseService.updateAnnouncement(
                        id: editing.id,
                        title: trimmedTitle,
                        body: trimmedBody
                    )
                } else {
                    let imageURLs = try await SupabaseService.uploadImages(selectedImages)
                    let id = try await SupabaseService.insertAnnouncement(
                        title: trimmedTitle,
                        body: trimmedBody,
                        authorName: author,
                        imageURLs: imageURLs
                    )
                    if notifyEveryone {
                        try await SupabaseService.sendPush(
                            title: trimmedTitle,
                            body: trimmedBody,
                            announcementId: id
                        )
                    }
                }
                let gen = UINotificationFeedbackGenerator()
                gen.notificationOccurred(.success)
                onSaved()
                showSuccessAlert = true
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
    NavigationStack { AnnouncementComposerView() }
}
