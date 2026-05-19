import Foundation
import Combine

enum CopperHeadURLBuilder {
    enum URLBuilderError: LocalizedError {
        case emptyURL
        case invalidURL
        case unsupportedScheme

        var errorDescription: String? {
            switch self {
            case .emptyURL:
                return "Enter a server URL."
            case .invalidURL:
                return "The server URL is not valid."
            case .unsupportedScheme:
                return "Use a ws://, wss://, http://, or https:// URL."
            }
        }
    }

    static func playerWebSocketURL(from input: String) throws -> URL {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw URLBuilderError.emptyURL }
        guard var components = URLComponents(string: trimmed) else { throw URLBuilderError.invalidURL }

        switch components.scheme?.lowercased() {
        case "http":
            components.scheme = "ws"
        case "https":
            components.scheme = "wss"
        case "ws", "wss":
            break
        default:
            throw URLBuilderError.unsupportedScheme
        }

        var path = components.path
        if path.isEmpty || path == "/" {
            path = "/ws/"
        } else if path.hasSuffix("/ws") {
            path += "/"
        } else if !path.hasSuffix("/ws/") {
            path = removeTrailingSlash(path) + "/ws/"
        }
        components.path = path
        components.query = nil

        guard let url = components.url else { throw URLBuilderError.invalidURL }
        return url
    }

    static func observerWebSocketURL(from input: String, roomID: String? = nil) throws -> URL {
        let playerURL = try playerWebSocketURL(from: input)
        guard var components = URLComponents(url: playerURL, resolvingAgainstBaseURL: false) else {
            throw URLBuilderError.invalidURL
        }

        let basePath = components.path.hasSuffix("/ws/")
            ? String(components.path.dropLast(4))
            : removeTrailingSlash(components.path)
        components.path = basePath + "/ws/observe"

        if let roomID, !roomID.isEmpty {
            components.queryItems = [URLQueryItem(name: "room", value: roomID)]
        }

        guard let url = components.url else { throw URLBuilderError.invalidURL }
        return url
    }

    static func httpBaseURL(fromWebSocketURL input: String) throws -> URL {
        let playerURL = try playerWebSocketURL(from: input)
        guard var components = URLComponents(url: playerURL, resolvingAgainstBaseURL: false) else {
            throw URLBuilderError.invalidURL
        }

        switch components.scheme {
        case "ws":
            components.scheme = "http"
        case "wss":
            components.scheme = "https"
        default:
            throw URLBuilderError.unsupportedScheme
        }

        if components.path.hasSuffix("/ws/") {
            components.path = String(components.path.dropLast(4))
        } else if components.path.hasSuffix("/ws") {
            components.path = String(components.path.dropLast(3))
        }

        guard let url = components.url else { throw URLBuilderError.invalidURL }
        return url
    }

    private static func removeTrailingSlash(_ path: String) -> String {
        path.hasSuffix("/") ? String(path.dropLast()) : path
    }
}

@MainActor
final class GameClient: ObservableObject {
    @Published var serverURL = "ws://localhost:8765/ws/"
    @Published var playerName = "Human"
    @Published var statusText = "Not connected"
    @Published var isConnected = false
    @Published var isObserver = false
    @Published var playerId: Int?
    @Published var roomId: String?
    @Published var gameState: GameState?
    @Published var wins: [String: Int] = ["1": 0, "2": 0]
    @Published var names: [String: String] = ["1": "Player 1", "2": "Player 2"]
    @Published var serverStatus: ServerStatus?

    private var webSocketTask: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var lastSentDirection: Direction?

    var canSendMoves: Bool {
        isConnected && !isObserver && (gameState?.running == true)
    }

    func connectAsPlayer() async {
        do {
            let url = try CopperHeadURLBuilder.playerWebSocketURL(from: serverURL)
            await connect(to: url, observer: false)
        } catch {
            statusText = error.localizedDescription
        }
    }

    func connectAsObserver() async {
        do {
            let url = try CopperHeadURLBuilder.observerWebSocketURL(from: serverURL)
            await connect(to: url, observer: true)
        } catch {
            statusText = error.localizedDescription
        }
    }

    func disconnect() {
        receiveTask?.cancel()
        receiveTask = nil
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        isConnected = false
        isObserver = false
        playerId = nil
        roomId = nil
        gameState = nil
        lastSentDirection = nil
        statusText = "Disconnected"
    }

    func refreshServerStatus() async {
        do {
            let baseURL = try CopperHeadURLBuilder.httpBaseURL(fromWebSocketURL: serverURL)
            let statusURL = baseURL.appending(path: "status")
            let (data, response) = try await URLSession.shared.data(from: statusURL)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                statusText = "Server status is unavailable."
                return
            }
            serverStatus = try JSONDecoder().decode(ServerStatus.self, from: data)
        } catch {
            serverStatus = nil
            statusText = "Cannot reach server status."
        }
    }

    func sendReady() async {
        await sendJSON(["action": "ready", "name": playerName])
        statusText = "Waiting for game to start"
    }

    func move(_ direction: Direction) async {
        guard canSendMoves else { return }

        let serverDirection = currentServerDirection()
        let currentDirection = lastSentDirection ?? serverDirection
        if currentDirection?.opposite == direction {
            statusText = "Cannot reverse direction."
            return
        }

        lastSentDirection = direction
        await sendJSON(["action": "move", "direction": direction.rawValue])
    }

    private func connect(to url: URL, observer: Bool) async {
        disconnect()

        isObserver = observer
        let task = URLSession.shared.webSocketTask(with: url)
        webSocketTask = task
        task.resume()
        isConnected = true
        statusText = observer ? "Connected as observer" : "Connected. Waiting for match assignment..."

        startReceiving()
        await sendReady()
    }

    private func startReceiving() {
        receiveTask?.cancel()
        receiveTask = Task { [weak self] in
            await self?.receiveMessages()
        }
    }

    private func receiveMessages() async {
        while !Task.isCancelled {
            guard let webSocketTask else { return }

            do {
                let message = try await webSocketTask.receive()
                try await handle(message)
            } catch {
                if !Task.isCancelled {
                    statusText = "Disconnected from server."
                    isConnected = false
                }
                return
            }
        }
    }

    private func handle(_ webSocketMessage: URLSessionWebSocketTask.Message) async throws {
        let data: Data

        switch webSocketMessage {
        case .string(let text):
            guard let stringData = text.data(using: .utf8) else { return }
            data = stringData
        case .data(let messageData):
            data = messageData
        @unknown default:
            return
        }

        let message = try JSONDecoder().decode(ServerMessage.self, from: data)
        handle(message)
    }

    private func handle(_ message: ServerMessage) {
        if let game = message.game {
            gameState = game
        }
        if let updatedWins = message.wins ?? message.finalScore {
            wins = updatedWins
        }
        if let updatedNames = message.names {
            names = updatedNames
        }
        if let room = message.roomId {
            roomId = room
        }
        if let id = message.playerId {
            playerId = id
        }

        switch message.type {
        case "joined":
            statusText = "Joined. Tap Ready to start."
        case "observer_lobby":
            gameState = nil
            roomId = nil
            statusText = "No active games. Waiting..."
        case "observer_joined":
            statusText = "Observing room \(message.roomId ?? "")"
            Task { await sendJSON(["action": "get_rooms"]) }
        case "match_assigned":
            let opponentName = message.opponent ?? "Opponent"
            let opponentId = (message.playerId == 1) ? "2" : "1"
            if let playerId = message.playerId {
                names[String(playerId)] = playerName
                names[opponentId] = opponentName
            }
            wins = ["1": 0, "2": 0]
            lastSentDirection = nil
            statusText = "Match assigned. Tap Ready to begin."
        case "state":
            statusText = gameState?.running == true ? "Game in progress" : "Waiting for game to start"
        case "start":
            lastSentDirection = nil
            statusText = "Game in progress"
        case "gameover":
            statusText = gameOverStatus(from: message)
        case "competition_status":
            let round = message.round ?? 0
            let totalRounds = message.totalRounds ?? 1
            statusText = "Tournament round \(round) of \(totalRounds)"
        case "match_complete":
            let winnerName = message.winner?.name ?? "Unknown"
            statusText = "Match complete. \(winnerName) advances."
        case "competition_complete":
            let championName = message.champion?.name ?? "Unknown"
            statusText = "Tournament complete. Champion: \(championName)"
        case "waiting":
            statusText = message.message ?? "Waiting for opponent..."
        case "registered", "lobby_joined":
            statusText = "Joined lobby. Waiting for tournament to start..."
        case "lobby_left":
            statusText = "Left lobby."
        case "lobby_kicked":
            disconnect()
            statusText = "Kicked from lobby."
        default:
            break
        }
    }

    private func gameOverStatus(from message: ServerMessage) -> String {
        guard let winnerId = message.winnerId else {
            return message.endReason == "stalemate"
                ? "Game over: stalemate."
                : "Game over: draw."
        }

        if winnerId == playerId {
            return "Game over. You win."
        }

        let winnerName = names[String(winnerId)] ?? "Opponent"
        return "Game over. \(winnerName) wins."
    }

    private func currentServerDirection() -> Direction? {
        guard let playerId, let snake = gameState?.snakes[String(playerId)] else {
            return nil
        }
        return snake.direction
    }

    private func sendJSON(_ payload: [String: Any]) async {
        guard let webSocketTask else {
            statusText = "Not connected."
            return
        }

        do {
            let data = try JSONSerialization.data(withJSONObject: payload)
            guard let text = String(data: data, encoding: .utf8) else {
                statusText = "Could not encode message."
                return
            }
            try await webSocketTask.send(.string(text))
        } catch {
            statusText = "Could not send message: \(error.localizedDescription)"
        }
    }
}
