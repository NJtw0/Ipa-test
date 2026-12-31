import SwiftUI

struct ContentView: View {
    @StateObject private var engine = SnakeGameEngine()
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false

    private let bgTop = Color(red: 0.05, green: 0.07, blue: 0.11)
    private let bgBottom = Color(red: 0.02, green: 0.03, blue: 0.06)
    private let boardBg = Color(red: 0.07, green: 0.10, blue: 0.15)
    private let neonGreen = Color(red: 0.18, green: 0.90, blue: 0.52)
    private let neonMint = Color(red: 0.45, green: 0.98, blue: 0.72)
    private let neonRed = Color(red: 1.00, green: 0.30, blue: 0.38)

    var body: some View {
        ZStack {
            LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                headerBar

                boardContainer
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                if engine.showDPad {
                    dPadControls
                        .padding(.bottom, 6)
                } else {
                    Text("Wische auf dem Spielfeld zum Steuern")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.bottom, 10)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase != .active {
                engine.pauseIfPlaying()
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet(engine: engine)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("SNAKE")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(neonGreen)
                Text(engine.wrapWalls ? "Endlos-Wände" : "Klassisch")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }

            Spacer()

            HStack(spacing: 10) {
                scorePill(title: "PUNKTE", value: engine.score, accent: neonGreen)
                scorePill(title: "REKORD", value: engine.highScore, accent: .orange)
            }

            HStack(spacing: 8) {
                Button {
                    engine.togglePause()
                } label: {
                    Image(systemName: engine.state == .playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.10), in: Circle())
                }
                .accessibilityLabel(engine.state == .playing ? "Pause" : "Starten")

                Button {
                    engine.pauseIfPlaying()
                    showSettings = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(.white.opacity(0.10), in: Circle())
                }
                .accessibilityLabel("Einstellungen")
            }
        }
    }

    private func scorePill(title: String, value: Int, accent: Color) -> some View {
        VStack(spacing: 1) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
            Text("\(value)")
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(accent)
        }
        .frame(minWidth: 60)
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var boardContainer: some View {
        GeometryReader { geo in
            let cellSize = floor(min(
                geo.size.width / CGFloat(engine.columns),
                geo.size.height / CGFloat(engine.rows)
            ))
            let boardWidth = cellSize * CGFloat(engine.columns)
            let boardHeight = cellSize * CGFloat(engine.rows)

            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(boardBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                engine.wrapWalls ? neonMint.opacity(0.28) : neonGreen.opacity(0.42),
                                style: StrokeStyle(
                                    lineWidth: 2,
                                    dash: engine.wrapWalls ? [6, 6] : []
                                )
                            )
                    )
                    .shadow(color: neonGreen.opacity(0.12), radius: 16, y: 6)

                Canvas { context, _ in
                    drawGrid(in: &context, cellSize: cellSize, width: boardWidth, height: boardHeight)
                    drawFood(in: &context, cellSize: cellSize)
                    drawSnake(in: &context, cellSize: cellSize)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                if engine.state != .playing {
                    stateOverlay
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .frame(width: boardWidth, height: boardHeight)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
            .contentShape(Rectangle())
            .gesture(swipeGesture)
        }
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 16, coordinateSpace: .local)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if abs(dx) > abs(dy) {
                    engine.queueDirection(dx > 0 ? .right : .left)
                } else {
                    engine.queueDirection(dy > 0 ? .down : .up)
                }
            }
    }

    private func drawGrid(in context: inout GraphicsContext, cellSize: CGFloat, width: CGFloat, height: CGFloat) {
        var gridPath = Path()
        for col in 1..<engine.columns {
            let x = CGFloat(col) * cellSize
            gridPath.move(to: CGPoint(x: x, y: 0))
            gridPath.addLine(to: CGPoint(x: x, y: height))
        }
        for row in 1..<engine.rows {
            let y = CGFloat(row) * cellSize
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: width, y: y))
        }
        context.stroke(gridPath, with: .color(.white.opacity(0.045)), lineWidth: 0.75)
    }

    private func drawFood(in context: inout GraphicsContext, cellSize: CGFloat) {
        let center = CGPoint(
            x: (CGFloat(engine.food.x) + 0.5) * cellSize,
            y: (CGFloat(engine.food.y) + 0.5) * cellSize
        )
        let glowRadius = cellSize * 0.48
        let glowRect = CGRect(
            x: center.x - glowRadius,
            y: center.y - glowRadius,
            width: glowRadius * 2,
            height: glowRadius * 2
        )
        context.fill(Path(ellipseIn: glowRect), with: .color(neonRed.opacity(0.28)))

        let appleRadius = cellSize * 0.36
        let appleRect = CGRect(
            x: center.x - appleRadius,
            y: center.y - appleRadius,
            width: appleRadius * 2,
            height: appleRadius * 2
        )
        context.fill(Path(ellipseIn: appleRect), with: .color(neonRed))

        let shineRect = CGRect(
            x: center.x - appleRadius * 0.45,
            y: center.y - appleRadius * 0.48,
            width: appleRadius * 0.45,
            height: appleRadius * 0.35
        )
        context.fill(Path(ellipseIn: shineRect), with: .color(.white.opacity(0.55)))
    }

    private func drawSnake(in context: inout GraphicsContext, cellSize: CGFloat) {
        let count = max(engine.snake.count, 1)

        for (index, segment) in engine.snake.enumerated().reversed() {
            let progress = Double(index) / Double(count)
            let inset: CGFloat = index == 0 ? 1.0 : 1.6 + CGFloat(progress) * 1.4
            let rect = CGRect(
                x: CGFloat(segment.x) * cellSize + inset,
                y: CGFloat(segment.y) * cellSize + inset,
                width: max(4, cellSize - inset * 2),
                height: max(4, cellSize - inset * 2)
            )
            let radius = index == 0 ? cellSize * 0.34 : cellSize * 0.28
            let segmentPath = Path(roundedRect: rect, cornerRadius: radius)

            let color: Color
            if index == 0 {
                color = neonMint
            } else {
                let brightness = max(0.45, 0.90 - progress * 0.42)
                color = Color(red: 0.12, green: brightness, blue: 0.46)
            }
            context.fill(segmentPath, with: .color(color))

            if index == 0 {
                drawEyes(in: &context, headRect: rect, direction: engine.direction)
            }
        }
    }

    private func drawEyes(in context: inout GraphicsContext, headRect: CGRect, direction: Direction) {
        let eyeSize = max(2.8, headRect.width * 0.20)
        let offsetA: CGPoint
        let offsetB: CGPoint

        switch direction {
        case .up:
            offsetA = CGPoint(x: headRect.minX + headRect.width * 0.28, y: headRect.minY + headRect.height * 0.28)
            offsetB = CGPoint(x: headRect.minX + headRect.width * 0.72, y: headRect.minY + headRect.height * 0.28)
        case .down:
            offsetA = CGPoint(x: headRect.minX + headRect.width * 0.28, y: headRect.minY + headRect.height * 0.72)
            offsetB = CGPoint(x: headRect.minX + headRect.width * 0.72, y: headRect.minY + headRect.height * 0.72)
        case .left:
            offsetA = CGPoint(x: headRect.minX + headRect.width * 0.28, y: headRect.minY + headRect.height * 0.28)
            offsetB = CGPoint(x: headRect.minX + headRect.width * 0.28, y: headRect.minY + headRect.height * 0.72)
        case .right:
            offsetA = CGPoint(x: headRect.minX + headRect.width * 0.72, y: headRect.minY + headRect.height * 0.28)
            offsetB = CGPoint(x: headRect.minX + headRect.width * 0.72, y: headRect.minY + headRect.height * 0.72)
        }

        for pt in [offsetA, offsetB] {
            let eyeRect = CGRect(x: pt.x - eyeSize / 2, y: pt.y - eyeSize / 2, width: eyeSize, height: eyeSize)
            context.fill(Path(ellipseIn: eyeRect), with: .color(.black.opacity(0.88)))
        }
    }

    private var stateOverlay: some View {
        ZStack {
            Color.black.opacity(0.62)

            VStack(spacing: 14) {
                switch engine.state {
                case .ready:
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(neonGreen)
                    Text("Bereit für Snake?")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("Wische oder tippe auf Start")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                    primaryActionButton(title: "Spiel starten") {
                        engine.startNewGame()
                    }

                case .paused:
                    Image(systemName: "pause.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.yellow)
                    Text("Pausiert")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    HStack(spacing: 12) {
                        primaryActionButton(title: "Weiter") {
                            engine.togglePause()
                        }
                        secondaryActionButton(title: "Neu") {
                            engine.startNewGame()
                        }
                    }

                case .gameOver:
                    Image(systemName: "xmark.octagon.fill")
                        .font(.system(size: 50))
                        .foregroundStyle(neonRed)
                    Text("Game Over")
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("Punkte: \(engine.score)")
                        .font(.headline)
                        .foregroundStyle(neonGreen)
                    if engine.isNewHighScore {
                        Text("Neuer Rekord!")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.25), in: Capsule())
                            .foregroundStyle(.orange)
                    }
                    primaryActionButton(title: "Nochmal spielen") {
                        engine.startNewGame()
                    }

                case .won:
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.yellow)
                    Text("Perfektes Spiel!")
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("Alle Felder gefüllt – \(engine.score) Punkte!")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                    primaryActionButton(title: "Nochmal spielen") {
                        engine.startNewGame()
                    }

                case .playing:
                    EmptyView()
                }
            }
            .padding(24)
        }
    }

    private func primaryActionButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.black)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(neonGreen, in: Capsule())
        }
    }

    private func secondaryActionButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.white.opacity(0.16), in: Capsule())
        }
    }

    private var dPadControls: some View {
        VStack(spacing: 8) {
            dPadButton(systemName: "chevron.up", direction: .up)
            HStack(spacing: 48) {
                dPadButton(systemName: "chevron.left", direction: .left)
                dPadButton(systemName: "chevron.right", direction: .right)
            }
            dPadButton(systemName: "chevron.down", direction: .down)
        }
    }

    private func dPadButton(systemName: String, direction: Direction) -> some View {
        Button {
            engine.queueDirection(direction)
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 62, height: 48)
                .background(.white.opacity(0.11), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(.white.opacity(0.15), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsSheet: View {
    @ObservedObject var engine: SnakeGameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Spieltempo") {
                    Picker("Geschwindigkeit", selection: $engine.speed) {
                        ForEach(GameSpeed.allCases) { speed in
                            Text(speed.rawValue).tag(speed)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Spielregeln & Steuerung") {
                    Toggle("Durch Wände laufen (Endlos)", isOn: $engine.wrapWalls)
                    Toggle("Steuerkreuz (D-Pad) anzeigen", isOn: $engine.showDPad)
                    Toggle("Haptisches Feedback", isOn: $engine.hapticsEnabled)
                }

                Section("Rekord") {
                    HStack {
                        Text("Aktueller Highscore")
                        Spacer()
                        Text("\(engine.highScore)")
                            .foregroundStyle(.secondary)
                    }
                    Button("Highscore zurücksetzen", role: .destructive) {
                        engine.resetHighScore()
                    }
                    .disabled(engine.highScore == 0)
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fertig") {
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}
