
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

    precondition(PresenceDisplay.statusText("") == "状态未知 · 请打开应用核对")
    precondition(PresenceDisplay.statusText(" \n\t ") == "状态未知 · 请打开应用核对")
    precondition(PresenceDisplay.statusText(" 计时已中断\n\n请核对 ") == "计时已中断 请核对")
    precondition(PresenceDisplay.phase(stale: false, start: start, now: start) == .countdown(start...end))
    precondition(PresenceDisplay.phase(stale: false, start: start, now: end.addingTimeInterval(-0.1)) == .countdown(start...end))
    precondition(PresenceDisplay.phase(stale: false, start: nil, now: later, status: "已中断") == .interrupted)
    precondition(PresenceDisplay.phase(stale: false, start: start, now: later, status: "计时中断") == .interrupted)
    precondition(PresenceDisplay.phase(stale: true, start: start, now: later, status: "已中断") == .stale)
    precondition(PresenceDisplay.phase(stale: false, start: start, now: end, status: "已中断") == .finished)
    precondition(PresenceDisplay.phase(stale: true, start: start, now: end) == .finished)
}

// A delayed update must preserve the original timer on every activity surface.
do {
    let start = Date(timeIntervalSince1970: 500)
    let end = start.addingTimeInterval(45)
    for offset: TimeInterval in [0, 20, 44, 45, 46] {
        let now = start.addingTimeInterval(offset)
        let expiry = PresenceDisplay.deadline(from: now, validFor: 100, guideStart: start)
        precondition(expiry == end)
        for stale in [false, true] {
            for status in ["观察中", "已中断", "计时中断"] {
                let expected: PresenceDisplay.Phase
                if now >= end { expected = .finished }
                else if stale { expected = .stale }
                else if status != "观察中" { expected = .interrupted }
                else { expected = .countdown(start...end) }
                precondition(PresenceDisplay.phase(stale: stale, start: start, now: now,
                                                   status: status) == expected)
            }
        }
    }
    let resumed = end.addingTimeInterval(1)
    precondition(PresenceDisplay.phase(stale: false, start: nil, now: resumed) == .status)
    precondition(PresenceDisplay.deadline(from: resumed, validFor: 100) == resumed.addingTimeInterval(100))
}
