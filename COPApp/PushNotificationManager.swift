import UIKit
import UserNotifications

final class PushNotificationManager {
    static let shared = PushNotificationManager()

    private init() {}

    func requestPermissionAndRegister() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { granted, error in
            if let error {
                print("[Push] permission error: \(error)")
            }
            print("[Push] permission granted: \(granted)")
            guard granted else { return }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }
    }

    func handleDeviceToken(_ tokenData: Data) {
        let token = tokenData.map { String(format: "%02x", $0) }.joined()
        print("[Push] APNs device token: \(token)")
        Task { await uploadToken(token) }
    }

    private func uploadToken(_ token: String) async {
        guard SupabaseConfig.isConfigured else {
            print("[Push] Supabase anon key not set — skipping upload. Edit SupabaseConfig.swift.")
            return
        }

        let endpoint = SupabaseConfig.url.appendingPathComponent("rest/v1/device_tokens")
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("resolution=merge-duplicates", forHTTPHeaderField: "Prefer")

        let deviceName = await MainActor.run { UIDevice.current.name }
        let payload: [String: Any] = [
            "apns_token": token,
            "device_name": deviceName
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        do {
            let (_, response) = try await URLSession.shared.data(for: req)
            if let http = response as? HTTPURLResponse {
                print("[Push] token upload status: \(http.statusCode)")
            }
        } catch {
            print("[Push] token upload error: \(error)")
        }
    }
}
