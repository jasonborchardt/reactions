import Foundation

struct GestureTrigger {
    private var candidate: (reaction: Reaction, began: TimeInterval)?
    private var held: (reaction: Reaction, lastSeen: TimeInterval)?
    private var lastSample: TimeInterval?
    private var eligibleAt: TimeInterval = 0

    mutating func observe(_ gesture: Reaction?, at now: TimeInterval) -> Reaction? {
        if let lastSample, now - lastSample > 0.3 { candidate = nil }
        lastSample = now

        if let held {
            if gesture == held.reaction {
                self.held?.lastSeen = now
                return nil
            }
            guard now - held.lastSeen >= 0.25 else { return nil }
            self.held = nil
        }

        guard let gesture else {
            candidate = nil
            return nil
        }
        if candidate?.reaction != gesture {
            candidate = (gesture, now)
        }
        guard let candidate, now - candidate.began >= 0.6, now >= eligibleAt else { return nil }
        held = (gesture, now)
        didPlay(at: now)
        return gesture
    }

    mutating func didPlay(at now: TimeInterval) {
        eligibleAt = now + 2.5
        candidate = nil
    }
}
