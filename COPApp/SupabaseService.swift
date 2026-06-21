import Foundation
import UIKit

enum SupabaseError: LocalizedError {
    case requestFailed(String)

    var errorDescription: String? {
        switch self {
        case .requestFailed(let msg): return msg
        }
    }
}

enum SupabaseService {
    private static let dateDecoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let s = try container.decode(String.self)
            let fmt = DateFormatter()
            fmt.locale = Locale(identifier: "en_US_POSIX")
            fmt.timeZone = TimeZone(secondsFromGMT: 0)
            let formats = [
                "yyyy-MM-dd'T'HH:mm:ss.SSSSSSXXXXX",
                "yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX",
                "yyyy-MM-dd'T'HH:mm:ssXXXXX",
                "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
                "yyyy-MM-dd'T'HH:mm:ss"
            ]
            for f in formats {
                fmt.dateFormat = f
                if let date = fmt.date(from: s) { return date }
            }
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Unparseable date: \(s)"
            )
        }
        return d
    }()

    static func fetchAnnouncements(maxAgeWeeks: Int = 12) async throws -> [Announcement] {
        let cutoff = Calendar.current.date(byAdding: .weekOfYear, value: -maxAgeWeeks, to: Date()) ?? Date()
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        let cutoffString = iso.string(from: cutoff)

        guard var comps = URLComponents(
            url: SupabaseConfig.url.appendingPathComponent("rest/v1/announcements"),
            resolvingAgainstBaseURL: false
        ) else {
            throw SupabaseError.requestFailed("bad URL")
        }
        comps.queryItems = [
            URLQueryItem(name: "select", value: "*"),
            URLQueryItem(name: "created_at", value: "gte.\(cutoffString)"),
            URLQueryItem(name: "order", value: "created_at.desc")
        ]
        guard let url = comps.url else { throw SupabaseError.requestFailed("bad URL") }

        var req = URLRequest(url: url)
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("fetch failed: \(msg)")
        }
        return try dateDecoder.decode([Announcement].self, from: data)
    }

    static func fetchEvents(pastWeeks: Int = 1, futureWeeks: Int = 12) async throws -> [Event] {
        let now = Date()
        let from = Calendar.current.date(byAdding: .weekOfYear, value: -pastWeeks, to: now) ?? now
        let to = Calendar.current.date(byAdding: .weekOfYear, value: futureWeeks, to: now) ?? now

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        guard var comps = URLComponents(
            url: SupabaseConfig.url.appendingPathComponent("rest/v1/events"),
            resolvingAgainstBaseURL: false
        ) else {
            throw SupabaseError.requestFailed("bad URL")
        }
        comps.queryItems = [
            URLQueryItem(name: "select", value: "*,event_reminders(id,minutes_before)"),
            URLQueryItem(name: "starts_at", value: "gte.\(iso.string(from: from))"),
            URLQueryItem(name: "starts_at", value: "lte.\(iso.string(from: to))"),
            URLQueryItem(name: "order", value: "starts_at.asc")
        ]
        guard let url = comps.url else { throw SupabaseError.requestFailed("bad URL") }

        var req = URLRequest(url: url)
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("fetch events failed: \(msg)")
        }
        return try dateDecoder.decode([Event].self, from: data)
    }

    static func uploadEventImage(_ image: UIImage) async throws -> String {
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            throw SupabaseError.requestFailed("could not encode image")
        }
        let fileName = "\(UUID().uuidString).jpg"
        let endpoint = SupabaseConfig.url
            .appendingPathComponent("storage/v1/object/event-images/\(fileName)")
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        let (respData, response) = try await URLSession.shared.upload(for: req, from: data)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: respData, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("event image upload failed: \(msg)")
        }
        return SupabaseConfig.url
            .appendingPathComponent("storage/v1/object/public/event-images/\(fileName)")
            .absoluteString
    }

    @discardableResult
    static func insertEvent(
        title: String,
        description: String?,
        startsAt: Date,
        endsAt: Date,
        location: String?,
        createdByName: String,
        notifyEveryone: Bool,
        imageURL: String?,
        reminders: [Int]
    ) async throws -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        let endpoint = SupabaseConfig.url.appendingPathComponent("rest/v1/events")
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("return=representation", forHTTPHeaderField: "Prefer")

        var payload: [String: Any] = [
            "title": title,
            "starts_at": iso.string(from: startsAt),
            "ends_at": iso.string(from: endsAt),
            "created_by_name": createdByName,
            "notify_everyone": notifyEveryone
        ]
        if let description, !description.isEmpty { payload["description"] = description }
        if let location, !location.isEmpty { payload["location"] = location }
        if let imageURL, !imageURL.isEmpty { payload["image_url"] = imageURL }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("insert event failed: \(msg)")
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        let eventId = json?.first?["id"] as? String ?? ""

        if !reminders.isEmpty && !eventId.isEmpty {
            let remindersEndpoint = SupabaseConfig.url.appendingPathComponent("rest/v1/event_reminders")
            var rReq = URLRequest(url: remindersEndpoint)
            rReq.httpMethod = "POST"
            rReq.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
            rReq.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
            rReq.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let reminderPayload: [[String: Any]] = reminders.map { mins in
                ["event_id": eventId, "minutes_before": mins]
            }
            rReq.httpBody = try JSONSerialization.data(withJSONObject: reminderPayload)
            let (rData, rResp) = try await URLSession.shared.data(for: rReq)
            guard let rHttp = rResp as? HTTPURLResponse, (200..<300).contains(rHttp.statusCode) else {
                let msg = String(data: rData, encoding: .utf8) ?? "unknown"
                throw SupabaseError.requestFailed("insert reminders failed: \(msg)")
            }
        }

        return eventId
    }

    static func updateEvent(
        id: String,
        title: String,
        description: String?,
        startsAt: Date,
        endsAt: Date,
        location: String?,
        notifyEveryone: Bool,
        imageURL: String?,
        reminders: [Int]
    ) async throws {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        guard var comps = URLComponents(
            url: SupabaseConfig.url.appendingPathComponent("rest/v1/events"),
            resolvingAgainstBaseURL: false
        ) else { throw SupabaseError.requestFailed("bad URL") }
        comps.queryItems = [URLQueryItem(name: "id", value: "eq.\(id)")]
        guard let url = comps.url else { throw SupabaseError.requestFailed("bad URL") }

        var req = URLRequest(url: url)
        req.httpMethod = "PATCH"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var payload: [String: Any] = [
            "title": title,
            "starts_at": iso.string(from: startsAt),
            "ends_at": iso.string(from: endsAt),
            "notify_everyone": notifyEveryone
        ]
        payload["description"] = (description?.isEmpty == false) ? description! : NSNull()
        payload["location"] = (location?.isEmpty == false) ? location! : NSNull()
        payload["image_url"] = (imageURL?.isEmpty == false) ? imageURL! : NSNull()
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("update event failed: \(msg)")
        }

        // Replace reminders: delete existing, insert new
        guard var dComps = URLComponents(
            url: SupabaseConfig.url.appendingPathComponent("rest/v1/event_reminders"),
            resolvingAgainstBaseURL: false
        ) else { throw SupabaseError.requestFailed("bad URL") }
        dComps.queryItems = [URLQueryItem(name: "event_id", value: "eq.\(id)")]
        guard let dUrl = dComps.url else { throw SupabaseError.requestFailed("bad URL") }

        var dReq = URLRequest(url: dUrl)
        dReq.httpMethod = "DELETE"
        dReq.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        dReq.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        _ = try await URLSession.shared.data(for: dReq)

        if !reminders.isEmpty {
            let endpoint = SupabaseConfig.url.appendingPathComponent("rest/v1/event_reminders")
            var rReq = URLRequest(url: endpoint)
            rReq.httpMethod = "POST"
            rReq.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
            rReq.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
            rReq.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let payload: [[String: Any]] = reminders.map { mins in
                ["event_id": id, "minutes_before": mins]
            }
            rReq.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (rData, rResp) = try await URLSession.shared.data(for: rReq)
            guard let rHttp = rResp as? HTTPURLResponse, (200..<300).contains(rHttp.statusCode) else {
                let msg = String(data: rData, encoding: .utf8) ?? "unknown"
                throw SupabaseError.requestFailed("insert reminders failed: \(msg)")
            }
        }
    }

    static func uploadImages(_ images: [UIImage]) async throws -> [String] {
        var urls: [String] = []
        for image in images {
            guard let data = image.jpegData(compressionQuality: 0.85) else { continue }
            let fileName = "\(UUID().uuidString).jpg"
            let endpoint = SupabaseConfig.url.appendingPathComponent("storage/v1/object/announcement-images/\(fileName)")
            var req = URLRequest(url: endpoint)
            req.httpMethod = "POST"
            req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
            req.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
            let (respData, response) = try await URLSession.shared.upload(for: req, from: data)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                let msg = String(data: respData, encoding: .utf8) ?? "unknown"
                throw SupabaseError.requestFailed("image upload failed: \(msg)")
            }
            let publicURL = SupabaseConfig.url
                .appendingPathComponent("storage/v1/object/public/announcement-images/\(fileName)")
            urls.append(publicURL.absoluteString)
        }
        return urls
    }

    static func updateAnnouncement(
        id: String,
        title: String,
        body: String
    ) async throws {
        guard var comps = URLComponents(
            url: SupabaseConfig.url.appendingPathComponent("rest/v1/announcements"),
            resolvingAgainstBaseURL: false
        ) else { throw SupabaseError.requestFailed("bad URL") }
        comps.queryItems = [URLQueryItem(name: "id", value: "eq.\(id)")]
        guard let url = comps.url else { throw SupabaseError.requestFailed("bad URL") }

        var req = URLRequest(url: url)
        req.httpMethod = "PATCH"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload: [String: Any] = ["title": title, "body": body]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("update announcement failed: \(msg)")
        }
    }

    @discardableResult
    static func insertAnnouncement(
        title: String,
        body: String,
        authorName: String,
        imageURLs: [String]
    ) async throws -> String {
        let endpoint = SupabaseConfig.url.appendingPathComponent("rest/v1/announcements")
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue(SupabaseConfig.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("return=representation", forHTTPHeaderField: "Prefer")
        let payload: [String: Any] = [
            "title": title,
            "body": body,
            "author_name": authorName,
            "image_urls": imageURLs
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("insert failed: \(msg)")
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [[String: Any]]
        return json?.first?["id"] as? String ?? ""
    }

    static func sendPush(title: String, body: String, announcementId: String? = nil) async throws {
        let endpoint = SupabaseConfig.url.appendingPathComponent("functions/v1/send-push")
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("Bearer \(SupabaseConfig.anonKey)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var payload: [String: Any] = ["title": title, "body": body]
        if let id = announcementId, !id.isEmpty { payload["announcement_id"] = id }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "unknown"
            throw SupabaseError.requestFailed("push failed: \(msg)")
        }
    }
}
