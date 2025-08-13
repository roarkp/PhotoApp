# Tether Preview (iOS + SwiftPM)

This repository contains:

- `TetherKit` Swift package: protocols, session controller, in-memory preview cache, connectivity scaffolding, and a mock camera source.
- `App/` SwiftUI application scaffolding that uses `TetherKit` and runs with the mock camera on Simulator.

Goals: near-real-time tethered preview from Wi‑Fi cameras to iPhone, smooth swipe-back history, resilient to Wi‑Fi hiccups.

## Requirements
- Xcode 15+, iOS 16+

## Running the app
- Open `App/Package.swift` in Xcode and run the `TetherApp` scheme on an iOS Simulator. It auto-connects to the mock camera and emits a new preview every ~2.5s.
- On device, replace the connection in `App/Sources/AppMain.swift` with a real integration (e.g. `WifiCameraTCPConnection` or an HTTP polling source).

If running in a Linux CI/Dev container: Swift toolchain may not be available. Build and run in Xcode locally.

## Architecture
- `CameraConnection` protocol publishes `CameraConnectionState` and `CameraPreview` events.
- `SessionController` bridges a connection to a `PreviewCache`, exposes `@Published` `entries` and `currentEntry` for the UI.
- `PreviewCache` is an LRU with both item-count and byte-size limits for predictable memory.
- `MockCameraConnection` generates JPEGs and simulates new-shot events.
- `WifiCameraTCPConnection` provides reconnect/backoff scaffolding to plug a real protocol: PTP/IP event stream, HTTP polling for latest image, vendor SDK, or WebSocket.

## Extending to real cameras
Add a new type conforming to `CameraConnection` and plug it into the app:
- PTP/IP: listen for ObjectAdded events and fetch a small JPEG rendition.
- HTTP polling (common on Sony/Canon/Nikon Wi‑Fi modes): poll or long-poll the latest capture endpoint, download small JPEG.
- Vendor SDKs (e.g. Canon CCAPI, Sony Camera Remote API): subscribe to capture events, request `small` or `preview` size.
Target preview size: 1200–2000 px long edge, 200–600 KB.

## Resilience & performance
- Connection loop includes exponential backoff and state updates. UI shows a subtle reconnecting badge.
- Preview decoding happens off the main thread; UI swaps images instantly.
- LRU cache defaults: up to 400 previews or ~100 MB; adjustable.
- Swipe history uses `TabView` paging for 60fps feel on recent devices, plus pinch-to-zoom on the preview.

## Tests
Run package tests locally in Xcode or with Swift toolchain:

```bash
swift test
```

Includes unit tests for `PreviewCache` (ordering, eviction, clear) and `MockCameraConnection` simulated shot.

## Known limitations (MVP)
- No real camera protocol shipped; `WifiCameraTCPConnection` is a placeholder.
- No background transfers; app must be foregrounded for best latency.
- Thumbnails are derived from the same JPEG; could add dedicated downscaled in-memory cache.

## Where to add camera integrations
- Create `Sources/TetherKit/Connectivity/<Brand>Camera.swift` that conforms to `CameraConnection`.
- Emit `CameraPreview` as soon as a new shot is available.
- For dropped connections, let the controller auto-reconnect; queue missed shots and emit upon reconnection.

## Manual connect flow
- In the Simulator, use host `mock`.
- For real devices, provide host/IP and port if applicable, or integrate brand discovery. The UI is intentionally minimal.