import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var client: GameClient

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    connectionPanel
                    statusPanel
                    GameBoardView(
                        gameState: client.gameState,
                        playerId: client.playerId,
                        isObserver: client.isObserver
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 360)

                    GameControlsView()
                        .environmentObject(client)
                }
                .padding()
            }
            .navigationTitle("CopperHead")
            .task {
                await client.refreshServerStatus()
            }
        }
    }

    private var connectionPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connect")
                .font(.headline)

            TextField("Player name", text: $client.playerName)
                .textInputAutocapitalization(.words)
                .textFieldStyle(.roundedBorder)

            TextField("ws://localhost:8765/ws/", text: $client.serverURL)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)

            HStack {
                Button("Join as Player") {
                    Task { await client.connectAsPlayer() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(client.isConnected)

                Button("Observe") {
                    Task { await client.connectAsObserver() }
                }
                .buttonStyle(.bordered)
                .disabled(client.isConnected)

                Button("Disconnect") {
                    client.disconnect()
                }
                .buttonStyle(.bordered)
                .disabled(!client.isConnected)
            }

            Button("Refresh Server Status") {
                Task { await client.refreshServerStatus() }
            }
            .font(.subheadline)
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var statusPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(client.statusText)
                .font(.headline)

            if let serverStatus = client.serverStatus {
                Text("Server \(serverStatus.version ?? "unknown") - grid \(serverStatus.gridWidth ?? 0)x\(serverStatus.gridHeight ?? 0)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if let roomId = client.roomId {
                Text("Room: \(roomId)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text(scoreText)
                .font(.subheadline.monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var scoreText: String {
        let playerOneName = client.names["1"] ?? "Player 1"
        let playerTwoName = client.names["2"] ?? "Player 2"
        let playerOneWins = client.wins["1"] ?? 0
        let playerTwoWins = client.wins["2"] ?? 0
        return "\(playerOneName): \(playerOneWins)  \(playerTwoName): \(playerTwoWins)"
    }
}

#Preview {
    ContentView()
        .environmentObject(GameClient())
}
