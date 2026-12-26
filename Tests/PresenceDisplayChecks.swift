
do {
    let start = Date(timeIntervalSince1970: 100)
    let end = start.addingTimeInterval(45)
    let later = start.addingTimeInterval(12)
    precondition(PresenceDisplay.deadline(from: start) == start.addingTimeInterval(240))
    precondition(PresenceDisplay.deadline(from: start, validFor: 15) == later.addingTimeInterval(3))
    precondition(PresenceDisplay.deadline(from: later, guideStart: start) == end)
    precondition(PresenceDisplay.phase(stale: false, start: nil, now: later) == .status)
    precondition(PresenceDisplay.phase(stale: true, start: nil, now: later) == .stale)
    precondition(PresenceDisplay.phase(stale: false, start: start, now: later) == .countdown(start...end))
    precondition(PresenceDisplay.phase(stale: true, start: start, now: later) == .stale)
    precondition(PresenceDisplay.phase(stale: false, start: later, now: start) == .stale)
    precondition(PresenceDisplay.phase(stale: false, start: start, now: end) == .finished)
    precondition(PresenceDisplay.phase(stale: true, start: start, now: end.addingTimeInterval(1)) == .finished)
}
