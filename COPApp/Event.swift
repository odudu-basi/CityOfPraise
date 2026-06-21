import Foundation

struct Event: Identifiable, Decodable {
    let id: String
    let title: String
    let description: String?
    let startsAt: Date
    let endsAt: Date
    let location: String?
    let createdByName: String?
    let notifyEveryone: Bool
    let imageURL: String?
    let reminders: [EventReminder]

    enum CodingKeys: String, CodingKey {
        case id, title, description, location
        case startsAt = "starts_at"
        case endsAt = "ends_at"
        case createdByName = "created_by_name"
        case notifyEveryone = "notify_everyone"
        case imageURL = "image_url"
        case reminders = "event_reminders"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        description = try? c.decode(String.self, forKey: .description)
        startsAt = try c.decode(Date.self, forKey: .startsAt)
        endsAt = try c.decode(Date.self, forKey: .endsAt)
        location = try? c.decode(String.self, forKey: .location)
        createdByName = try? c.decode(String.self, forKey: .createdByName)
        notifyEveryone = (try? c.decode(Bool.self, forKey: .notifyEveryone)) ?? true
        imageURL = try? c.decode(String.self, forKey: .imageURL)
        reminders = (try? c.decode([EventReminder].self, forKey: .reminders)) ?? []
    }
}

struct EventReminder: Identifiable, Decodable, Hashable {
    let id: String
    let minutesBefore: Int

    enum CodingKeys: String, CodingKey {
        case id
        case minutesBefore = "minutes_before"
    }
}
