import Foundation
import ActivityKit

struct KeyPresenceAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
        var guideStart: Date? = nil
    }
    var mode: String
}

