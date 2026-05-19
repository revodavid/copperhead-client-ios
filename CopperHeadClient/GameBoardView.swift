import SwiftUI

struct GameBoardView: View {
    let gameState: GameState?
    let playerId: Int?
    let isObserver: Bool

    var body: some View {
        if let gameState {
            GeometryReader { geometry in
                Canvas { context, size in
                    draw(gameState, in: size, context: &context)
                }
                .background(Color(red: 0.06, green: 0.06, blue: 0.14))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .aspectRatio(
                CGFloat(gameState.grid.width) / CGFloat(max(gameState.grid.height, 1)),
                contentMode: .fit
            )
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.06, green: 0.06, blue: 0.14))
                Text("Waiting for game state")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func draw(_ gameState: GameState, in size: CGSize, context: inout GraphicsContext) {
        let grid = gameState.grid
        let cellSize = min(
            size.width / CGFloat(max(grid.width, 1)),
            size.height / CGFloat(max(grid.height, 1))
        )
        let boardSize = CGSize(
            width: CGFloat(grid.width) * cellSize,
            height: CGFloat(grid.height) * cellSize
        )
        let origin = CGPoint(
            x: (size.width - boardSize.width) / 2,
            y: (size.height - boardSize.height) / 2
        )

        drawGrid(grid: grid, cellSize: cellSize, origin: origin, context: &context)
        drawFood(gameState.foods, cellSize: cellSize, origin: origin, context: &context)
        drawSnakes(gameState.snakes, cellSize: cellSize, origin: origin, context: &context)
    }

    private func drawGrid(grid: Grid, cellSize: CGFloat, origin: CGPoint, context: inout GraphicsContext) {
        var path = Path()

        for x in 0...grid.width {
            let drawX = origin.x + CGFloat(x) * cellSize
            path.move(to: CGPoint(x: drawX, y: origin.y))
            path.addLine(to: CGPoint(x: drawX, y: origin.y + CGFloat(grid.height) * cellSize))
        }

        for y in 0...grid.height {
            let drawY = origin.y + CGFloat(y) * cellSize
            path.move(to: CGPoint(x: origin.x, y: drawY))
            path.addLine(to: CGPoint(x: origin.x + CGFloat(grid.width) * cellSize, y: drawY))
        }

        context.stroke(path, with: .color(Color(red: 0.10, green: 0.10, blue: 0.18)), lineWidth: 1)
    }

    private func drawFood(_ foods: [FoodItem], cellSize: CGFloat, origin: CGPoint, context: inout GraphicsContext) {
        for food in foods {
            let rect = cellRect(x: food.x, y: food.y, cellSize: cellSize, origin: origin).insetBy(dx: 3, dy: 3)
            context.fill(Path(ellipseIn: rect), with: .color(food.color))
        }
    }

    private func drawSnakes(
        _ snakes: [String: Snake],
        cellSize: CGFloat,
        origin: CGPoint,
        context: inout GraphicsContext
    ) {
        for (id, snake) in snakes {
            let isLocalSnake = !isObserver && Int(id) == playerId
            let isGreenSnake = isObserver ? id == "1" : isLocalSnake
            let bodyColor = isGreenSnake ? Color.green.opacity(0.75) : Color.red.opacity(0.75)
            let headColor = isGreenSnake ? Color.green : Color.red
            let opacity = snake.alive ? 1.0 : 0.4

            for (index, segment) in snake.body.enumerated() {
                let rect = cellRect(x: segment.x, y: segment.y, cellSize: cellSize, origin: origin)
                    .insetBy(dx: 1, dy: 1)
                let color = (index == 0 ? headColor : bodyColor).opacity(opacity)
                var segmentPath = Path()
                segmentPath.addRoundedRect(in: rect, cornerSize: CGSize(width: 4, height: 4))
                context.fill(segmentPath, with: .color(color))
            }
        }
    }

    private func cellRect(x: Int, y: Int, cellSize: CGFloat, origin: CGPoint) -> CGRect {
        CGRect(
            x: origin.x + CGFloat(x) * cellSize,
            y: origin.y + CGFloat(y) * cellSize,
            width: cellSize,
            height: cellSize
        )
    }
}

#Preview {
    GameBoardView(
        gameState: GameState.preview,
        playerId: 1,
        isObserver: false
    )
    .frame(height: 360)
    .padding()
}
