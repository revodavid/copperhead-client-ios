import SwiftUI

@main
struct CopperHeadClientApp: App {
    @StateObject private var client = GameClient()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(client)
        }
    }
}
