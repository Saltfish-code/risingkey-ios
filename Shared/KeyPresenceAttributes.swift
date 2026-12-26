import Foundation

enum PresenceDisplay {
    static func deadline(from date: Date, validFor seconds: TimeInterval = 240,
                         guideStart: Date? = nil) -> Date {
        if let guideStart { return guideStart.addingTimeInterval(45) }
        return date.addingTimeInterval(seconds)
    }

    static func statusText(_ status: String) -> String {
        let text = status.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        return text.isEmpty ? "状态未知 · 请打开应用核对" : text
    }

    enum Phase: Equatable {
        case stale, finished, interrupted, status, countdown(ClosedRange<Date>)
    }

    static func phase(stale: Bool, start: Date?, now: Date, status: String = "") -> Phase {
        let interrupted = status.contains("已中断") || status.contains("计时中断")
        guard let start else {
            if stale { return .stale }
            return interrupted ? .interrupted : .status
        }
        let end = deadline(from: now, guideStart: start)
        if now >= end { return .finished }
        guard !stale, now >= start else { return .stale }
        if interrupted { return .interrupted }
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
