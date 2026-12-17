import Foundation

struct Message: Identifiable, Codable, Equatable {
    var id = UUID()
    var role: String          // "user" | "assistant" | "system"
    var content: String
}

struct Conversation: Identifiable, Codable, Equatable {
    var id = UUID()
    var title = "Cuộc trò chuyện mới"
    var messages: [Message] = []
    var updated = Date()
}
