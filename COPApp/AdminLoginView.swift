import SwiftUI

struct AdminLoginView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("adminName") private var storedAdminName: String = ""
    @Binding var isAdmin: Bool

    @State private var name = ""
    @State private var password = ""
    @State private var showError = false

    private let adminPassword = "1234"

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Form {
                    Section("Sign in as Admin") {
                        TextField("Your name", text: $name)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                        SecureField("Password", text: $password)
                    }

                    Section {
                        Text("Your name will appear on any announcements you post.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .dismissKeyboardOnTap()
                .keyboardDoneButton()

                VStack {
                    Button(action: signIn) {
                        Text("Sign In")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(canSubmit ? Color.brand : Color.gray.opacity(0.4))
                            .cornerRadius(14)
                    }
                    .disabled(!canSubmit)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("Admin Access")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Incorrect Password", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Check your credentials and try again.")
            }
        }
    }

    private var canSubmit: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
            && !password.isEmpty
    }

    private func signIn() {
        if password == adminPassword {
            storedAdminName = name.trimmingCharacters(in: .whitespaces)
            let gen = UINotificationFeedbackGenerator()
            gen.notificationOccurred(.success)
            withAnimation { isAdmin = true }
            dismiss()
        } else {
            let gen = UINotificationFeedbackGenerator()
            gen.notificationOccurred(.error)
            showError = true
        }
    }
}

#Preview {
    AdminLoginView(isAdmin: .constant(false))
}
