import Foundation
import SwiftUI
import UIKit

@MainActor
final class SnakeGameEngine: ObservableObject {
    let columns: Int = 17
    let rows: Int = 19

    @Published private(set) var snake: [GridPoint] = []
    @Published private(set) var food: GridPoint = GridPoint(x: 8, y: 5)
    @Published private(set) var direction: Direction = .right
    @Published private(set) var score: Int = 0
    @Published private(set) var highScore: Int = 0
    @Published private(set) var state: GameState = .ready
    @Published private(set) var isNewHighScore: Bool = false

    @Published var speed: GameSpeed = .normal {
        didSet {
            UserDefaults.standard.set(speed.rawValue, forKey: Keys.speed)
        }
    }

    @Published var wrapWalls: Bool = false {
        didSet {
            UserDefaults.standard.set(wrapWalls, forKey: Keys.wrapWalls)
        }
    }

    @Published var hapticsEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: Keys.haptics)
        }
    }

    @Published var showDPad: Bool = true {
        didSet {
            UserDefaults.standard.set(showDPad, forKey: Keys.showDPad)
        }
    }

    private var directionQueue: [Direction] = []
    private var gameLoopTask: Task<Void, Never>?

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let notificationFeedback = UINotificationFeedbackGenerator()

    private enum Keys {
        static let highScore = "snake_high_score_v1"
        static let speed = "snake_speed_v1"
        static let wrapWalls = "snake_wrap_walls_v1"
        static let haptics = "snake_haptics_v1"
        static let showDPad = "snake_show_dpad_v1"
    }

    init() {
        let defaults = UserDefaults.standard
        highScore = defaults.integer(forKey: Keys.highScore)
        if let savedSpeed = defaults.string(forKey: Keys.speed),
           let parsed = GameSpeed(rawValue: savedSpeed) {
            speed = parsed
        }
        wrapWalls = defaults.bool(forKey: Keys.wrapWalls)
        if defaults.object(forKey: Keys.haptics) != nil {
            hapticsEnabled = defaults.bool(forKey: Keys.haptics)
        }
        if defaults.object(forKey: Keys.showDPad) != nil {
            showDPad = defaults.bool(forKey: Keys.showDPad)
        }
        resetBoard(to: .ready)
    }

    private var currentTickInterval: TimeInterval {
        let speedup = Double(score) * 0.0022
        return max(speed.minInterval, speed.baseInterval - speedup)
    }

    func startNewGame() {
        resetBoard(to: .playing)
        prepareHaptics()
        startLoop()
    }

    func togglePause() {
        switch state {
        case .playing:
            state = .paused
            stopLoop()
        case .paused:
            state = .playing
            startLoop()
        case .ready:
            startNewGame()
        case .gameOver, .won:
            startNewGame()
        }
    }

    func pauseIfPlaying() {
        if state == .playing {
            state = .paused
            stopLoop()
        }
    }

    func queueDirection(_ newDirection: Direction) {
        if state == .ready {
            if newDirection != direction.opposite {
                direction = newDirection
            }
            state = .playing
            prepareHaptics()
            startLoop()
            return
        }

        guard state == .playing else { return }

        let referenceDirection = directionQueue.last ?? direction
        guard newDirection != referenceDirection,
              newDirection != referenceDirection.opposite else {
            return
        }

        if directionQueue.count < 2 {
            directionQueue.append(newDirection)
            if hapticsEnabled {
                lightImpact.impactOccurred(intensity: 0.45)
            }
        }
    }

    func resetHighScore() {
        highScore = 0
        isNewHighScore = false
        UserDefaults.standard.set(0, forKey: Keys.highScore)
    }

    private func resetBoard(to targetState: GameState) {
        stopLoop()
        let startX = columns / 2
        let startY = rows / 2
        snake = [
            GridPoint(x: startX, y: startY),
            GridPoint(x: startX - 1, y: startY),
            GridPoint(x: startX - 2, y: startY)
        ]
        direction = .right
        directionQueue = []
        score = 0
        isNewHighScore = false
        state = targetState
        spawnFood()
    }

    private func startLoop() {
        stopLoop()
        gameLoopTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let delay = UInt64(self.currentTickInterval * 1_000_000_000)
                try? await Task.sleep(nanoseconds: delay)
                if Task.isCancelled { return }
                if self.state == .playing {
                    self.step()
                }
            }
        }
    }

    private func stopLoop() {
        gameLoopTask?.cancel()
        gameLoopTask = nil
    }

    private func step() {
        if !directionQueue.isEmpty {
            direction = directionQueue.removeFirst()
        }

        guard let head = snake.first else { return }
        let delta = direction.delta
        var next = GridPoint(x: head.x + delta.x, y: head.y + delta.y)

        if wrapWalls {
            next.x = (next.x + columns) % columns
            next.y = (next.y + rows) % rows
        } else {
            if next.x < 0 || next.x >= columns || next.y < 0 || next.y >= rows {
                triggerGameOver()
                return
            }
        }

        let willEat = (next == food)
        let bodyToCheck = willEat ? snake : Array(snake.dropLast())
        if bodyToCheck.contains(next) {
            triggerGameOver()
            return
        }

        snake.insert(next, at: 0)

        if willEat {
            score += 1
            if score > highScore {
                highScore = score
                isNewHighScore = true
                UserDefaults.standard.set(highScore, forKey: Keys.highScore)
            }
            if hapticsEnabled {
                mediumImpact.impactOccurred(intensity: 0.85)
            }

            if snake.count >= columns * rows {
                state = .won
                stopLoop()
                if hapticsEnabled {
                    notificationFeedback.notificationOccurred(.success)
                }
            } else {
                spawnFood()
            }
        } else {
            snake.removeLast()
        }
    }

    private func triggerGameOver() {
        state = .gameOver
        stopLoop()
        if hapticsEnabled {
            notificationFeedback.notificationOccurred(.error)
        }
    }

    private func spawnFood() {
        let occupied = Set(snake)
        var freeCells: [GridPoint] = []
        freeCells.reserveCapacity(columns * rows - occupied.count)

        for y in 0..<rows {
            for x in 0..<columns {
                let pt = GridPoint(x: x, y: y)
                if !occupied.contains(pt) {
                    freeCells.append(pt)
                }
            }
        }

        if let choice = freeCells.randomElement() {
            food = choice
        }
    }

    private func prepareHaptics() {
        guard hapticsEnabled else { return }
        lightImpact.prepare()
        mediumImpact.prepare()
        notificationFeedback.prepare()
    }
}
