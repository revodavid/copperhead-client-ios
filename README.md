# CopperHead iOS Client

Version: 0.1.0

Native iOS client for the CopperHead 2-player Snake game, written in Swift and SwiftUI.

This project is a starter port of the web client in `copperhead-client/`. It connects to the same CopperHead server WebSocket API:

- Player endpoint: `ws://localhost:8765/ws/`
- Observer endpoint: `ws://localhost:8765/ws/observe`
- Ready message: `{ "action": "ready", "name": "<player name>" }`
- Move message: `{ "action": "move", "direction": "up|down|left|right" }`

## Current status

The app can:

- Enter a player name and server URL
- Join as a player
- Join as an observer
- Send ready and movement commands
- Decode common server messages
- Render the current game board with snakes and food
- Display basic match status and scores

Administrator controls, sounds, lobby management, and full tournament history are not implemented yet.

## Quick start

1. Open `CopperHeadClient.xcodeproj` in Xcode on macOS.
2. Select the `CopperHeadClient` scheme.
3. Run the app in an iPhone simulator or on a device.
4. Start a CopperHead server, then enter its WebSocket URL in the app.

For local development with the server from this workspace:

```powershell
cd ..\copperhead-server
python main.py
```

Then use this URL in the iOS app:

```text
ws://localhost:8765/ws/
```

When running on a physical iPhone, replace `localhost` with the computer's LAN IP address.

## Project layout

```text
CopperHeadClient/
  CopperHeadClientApp.swift  App entry point
  ContentView.swift          Main SwiftUI screen
  GameClient.swift           WebSocket connection and message handling
  GameModels.swift           Codable server message and game models
  GameBoardView.swift        Native board renderer
  GameControlsView.swift     Direction and ready controls
CopperHeadClientTests/
  CopperHeadClientTests.swift
```

## License

MIT
