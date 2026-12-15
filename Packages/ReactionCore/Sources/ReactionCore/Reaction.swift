/// Effect identifiers are independent of the gestures that trigger them.
public enum Reaction: String, CaseIterable, Codable, Identifiable, Sendable {
    case perfect
    case powerUp = "power-up"
    case denied

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .perfect: "Perfect"
        case .powerUp: "Power Up"
        case .denied: "Denied"
        }
    }
}
