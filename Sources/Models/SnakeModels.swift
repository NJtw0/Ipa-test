import Foundation

struct GridPoint: Hashable, Equatable, Sendable {
    var x: Int
    var y: Int
}

enum Direction: CaseIterable, Sendable {
    case up
    case down
    case left
    case right

    var opposite: Direction {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }

    var delta: GridPoint {
        switch self {
        case .up: return GridPoint(x: 0, y: -1)
        case .down: return GridPoint(x: 0, y: 1)
        case .left: return GridPoint(x: -1, y: 0)
        case .right: return GridPoint(x: 1, y: 0)
        }
    }
}

enum GameSpeed: String, CaseIterable, Identifiable, Sendable {
    case slow = "Gemütlich"
    case normal = "Normal"
    case fast = "Turbo"

    var id: String { rawValue }

    var baseInterval: TimeInterval {
        switch self {
        case .slow: return 0.18
        case .normal: return 0.13
        case .fast: return 0.085
        }
    }

    var minInterval: TimeInterval {
        switch self {
        case .slow: return 0.11
        case .normal: return 0.075
        case .fast: return 0.055
        }
    }
}

enum GameState: Equatable, Sendable {
    case ready
    case playing
    case paused
    case gameOver
    case won
}
