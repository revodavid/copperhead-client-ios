import Foundation
import SwiftUI

enum Direction: String, Codable {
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
}

struct GridPoint: Codable, Hashable {
    let x: Int
    let y: Int

    init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        x = try container.decode(Int.self)
        y = try container.decode(Int.self)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(x)
        try container.encode(y)
    }
}

struct Grid: Codable {
    let width: Int
    let height: Int
}

struct FoodItem: Codable, Identifiable {
    var id: String { "\(x)-\(y)-\(type)" }

    let x: Int
    let y: Int
    let type: String
    let lifetime: Int?

    init(x: Int, y: Int, type: String = "apple", lifetime: Int? = nil) {
        self.x = x
        self.y = y
        self.type = type
        self.lifetime = lifetime
    }

    var color: Color {
        switch type {
        case "orange": return .orange
        case "lemon", "banana": return .yellow
        case "grapes": return .purple
        case "strawberry", "cherry": return .red
        case "watermelon": return .mint
        case "kiwi": return .green
        default: return .pink
        }
    }
}

struct Snake: Codable {
    let body: [GridPoint]
    let direction: Direction
    let alive: Bool
}

struct GameState: Decodable {
    let grid: Grid
    let snakes: [String: Snake]
    let foods: [FoodItem]
    let running: Bool

    enum CodingKeys: String, CodingKey {
        case grid
        case snakes
        case foods
        case food
        case running
    }

    init(grid: Grid, snakes: [String: Snake], foods: [FoodItem], running: Bool) {
        self.grid = grid
        self.snakes = snakes
        self.foods = foods
        self.running = running
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        grid = try container.decode(Grid.self, forKey: .grid)
        snakes = (try? container.decode([String: Snake].self, forKey: .snakes)) ?? [:]
        running = (try? container.decode(Bool.self, forKey: .running)) ?? false

        if let decodedFoods = try? container.decode([FoodItem].self, forKey: .foods) {
            foods = decodedFoods
        } else if let legacyFood = try? container.decode(GridPoint.self, forKey: .food) {
            foods = [FoodItem(x: legacyFood.x, y: legacyFood.y)]
        } else {
            foods = []
        }
    }
}

struct PlayerSummary: Codable {
    let name: String?
    let playerId: Int?

    enum CodingKeys: String, CodingKey {
        case name
        case playerId = "player_id"
    }
}

struct ServerMessage: Decodable {
    let type: String
    let playerId: Int?
    let roomId: String?
    let game: GameState?
    let wins: [String: Int]?
    let names: [String: String]?
    let pointsToWin: Int?
    let opponent: String?
    let winnerId: Int?
    let winner: PlayerSummary?
    let champion: PlayerSummary?
    let finalScore: [String: Int]?
    let endReason: String?
    let message: String?
    let state: String?
    let round: Int?
    let totalRounds: Int?

    enum CodingKeys: String, CodingKey {
        case type
        case playerId = "player_id"
        case roomId = "room_id"
        case game
        case wins
        case names
        case pointsToWin = "points_to_win"
        case opponent
        case winner
        case champion
        case finalScore = "final_score"
        case endReason = "end_reason"
        case message
        case state
        case round
        case totalRounds = "total_rounds"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = (try? container.decode(String.self, forKey: .type)) ?? "unknown"
        playerId = try? container.decode(Int.self, forKey: .playerId)
        roomId = try? container.decode(String.self, forKey: .roomId)
        game = try? container.decode(GameState.self, forKey: .game)
        wins = try? container.decode([String: Int].self, forKey: .wins)
        names = try? container.decode([String: String].self, forKey: .names)
        pointsToWin = try? container.decode(Int.self, forKey: .pointsToWin)
        opponent = try? container.decode(String.self, forKey: .opponent)
        winnerId = try? container.decode(Int.self, forKey: .winner)
        winner = try? container.decode(PlayerSummary.self, forKey: .winner)
        champion = try? container.decode(PlayerSummary.self, forKey: .champion)
        finalScore = try? container.decode([String: Int].self, forKey: .finalScore)
        endReason = try? container.decode(String.self, forKey: .endReason)
        message = try? container.decode(String.self, forKey: .message)
        state = try? container.decode(String.self, forKey: .state)
        round = try? container.decode(Int.self, forKey: .round)
        totalRounds = try? container.decode(Int.self, forKey: .totalRounds)
    }
}

struct ServerStatus: Codable {
    let version: String?
    let gridWidth: Int?
    let gridHeight: Int?
    let speed: Double?
    let pointsToWin: Int?
    let competitionState: String?

    enum CodingKeys: String, CodingKey {
        case version
        case gridWidth = "grid_width"
        case gridHeight = "grid_height"
        case speed
        case pointsToWin = "points_to_win"
        case competitionState = "competition_state"
    }
}

extension GameState {
    static let preview = GameState(
        grid: Grid(width: 20, height: 15),
        snakes: [
            "1": Snake(
                body: [GridPoint(x: 4, y: 5), GridPoint(x: 3, y: 5), GridPoint(x: 2, y: 5)],
                direction: .right,
                alive: true
            ),
            "2": Snake(
                body: [GridPoint(x: 12, y: 8), GridPoint(x: 13, y: 8), GridPoint(x: 14, y: 8)],
                direction: .left,
                alive: true
            )
        ],
        foods: [FoodItem(x: 8, y: 6), FoodItem(x: 15, y: 3, type: "grapes")],
        running: true
    )
}
