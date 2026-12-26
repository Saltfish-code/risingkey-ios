import Foundation

enum PresenceDisplay {
    static func deadline(from date: Date, validFor seconds: TimeInterval = 240,
                         guideStart: Date? = nil) -> Date {
        if let guideStart { return guideStart.addingTimeInterval(45) }
        return date.addingTimeInterval(seconds)
    }

    enum Phase: Equatable {
        case stale, finished, status, countdown(ClosedRange<Date>)
    }

    static func phase(stale: Bool, start: Date?, now: Date) -> Phase {
        guard let start else { return stale ? .stale : .status }
        let end = deadline(from: now, guideStart: start)
        if now >= end { return .finished }
        guard !stale, now >= start else { return .stale }
        return .countdown(start...end)
    }
}

#if os(iOS)
import ActivityKit

struct KeyPresenceAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var status: String
        var guideStart: Date? = nil
    }
    var mode: String
}
#endif
