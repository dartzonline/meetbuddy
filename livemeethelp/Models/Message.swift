import Foundation

struct Message: Identifiable, Codable, Equatable, Sendable {
    var id        = UUID()
    var role      : MessageRole
    var content   : String
    var timestamp = Date()
}

enum MessageRole: String, Codable, Sendable {
    case system, user, assistant
}

struct TranscriptEntry: Identifiable, Equatable, Sendable {
    var id        = UUID()
    var text      : String
    var timestamp : Date
    var isFinal   : Bool
}
