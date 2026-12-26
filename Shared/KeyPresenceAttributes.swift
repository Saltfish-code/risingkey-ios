import ActivityKit

struct KeyPresenceAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
    }
    var mode: String
}

