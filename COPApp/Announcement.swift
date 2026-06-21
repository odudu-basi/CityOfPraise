import Foundation

struct Announcement: Identifiable, Decodable {
    let id: String
    let title: String
    let body: String
    let createdAt: Date
    let authorName: String?
    let imageURLs: [String]

    enum CodingKeys: String, CodingKey {
        case id, title, body
        case createdAt = "created_at"
        case authorName = "author_name"
        case imageURLs = "image_urls"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        body = try c.decode(String.self, forKey: .body)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        authorName = try? c.decode(String.self, forKey: .authorName)
        imageURLs = (try? c.decode([String].self, forKey: .imageURLs)) ?? []
    }
}
