import SwiftUI

struct GameControlsView: View {
    @EnvironmentObject private var client: GameClient

    var body: some View {
        VStack(spacing: 12) {
            Button("Ready") {
                Task { await client.sendReady() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!client.isConnected || client.isObserver)

            VStack(spacing: 8) {
                directionButton("Up", direction: .up)
                HStack(spacing: 32) {
                    directionButton("Left", direction: .left)
                    directionButton("Right", direction: .right)
                }
                directionButton("Down", direction: .down)
            }
            .disabled(!client.canSendMoves)
        }
    }

    private func directionButton(_ title: String, direction: Direction) -> some View {
        Button(title) {
            Task { await client.move(direction) }
        }
        .frame(width: 96, height: 44)
        .buttonStyle(.bordered)
    }
}

#Preview {
    GameControlsView()
        .environmentObject(GameClient())
}
