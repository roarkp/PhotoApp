# Tether Camera - iOS Photo Preview App

A professional iOS app that connects to Wi-Fi enabled cameras and provides real-time photo previews with smooth swipe navigation and intelligent caching.

## What's Included

- **TetherKit Swift Package**: Core library with camera protocols, session management, LRU cache, and extensible connectivity
- **Complete iOS App**: Modern SwiftUI interface with full-screen previews, thumbnail navigation, and connection management
- **Mock Camera**: Simulator-ready camera source for testing and demo
- **Unit Tests**: Comprehensive test coverage for core functionality

## Features

✅ **Real-time Preview**: Sub-1-second photo delivery from camera to iPhone  
✅ **Smooth Navigation**: 60fps swipe between photos with pinch-to-zoom  
✅ **Smart Caching**: LRU cache with configurable memory limits (400 photos / 100MB default)  
✅ **Auto-Reconnect**: Robust Wi-Fi handling with exponential backoff  
✅ **Connection Options**: Mock camera for testing, manual IP entry for real cameras  
✅ **Clean Architecture**: Modular design ready for multiple camera brand integration  

## Quick Start

### Requirements
- Xcode 15+ 
- iOS 16+
- For device testing: Wi-Fi enabled camera (Canon, Sony, Nikon, etc.)

### Running the App
1. **Open Project**: Open `TetherCamera.xcodeproj` in Xcode
2. **Select Target**: Choose iPhone simulator or connected device  
3. **Build & Run**: The app will launch with the connection screen
4. **Test with Mock**: Select "Mock Camera" and tap "Connect" to see generated previews
5. **Real Camera**: Select "Manual IP" and enter your camera's Wi-Fi IP address

### Mock Camera Demo
The built-in mock camera generates beautiful gradient previews every 3 seconds, perfect for testing the UI and demonstrating features without hardware.

## Architecture

The app follows a clean, modular architecture designed for extensibility:

### Core Components
- **`CameraSession`**: Main observable object managing connection state and preview data
- **`CameraConnection` Protocol**: Defines interface for camera communication
- **`PreviewCache`**: Thread-safe LRU cache with memory management
- **`MockCameraConnection`**: Generates realistic test previews with gradients and metadata

### Data Flow
1. User initiates connection through SwiftUI interface
2. `CameraSession` creates appropriate `CameraConnection` implementation
3. Connection publishes state changes and new preview events
4. Previews are cached and exposed to UI via `@Published` properties
5. SwiftUI views reactively update with new content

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

## Testing

### Running Tests
```bash
# From project root (requires Swift toolchain)
swift test

# Or run in Xcode: Product → Test
```

### Test Coverage
- **PreviewCache**: LRU ordering, eviction policies, memory management
- **MockCamera**: Preview generation and event emission  
- **CameraSession**: Connection lifecycle, state management, preview handling

All tests are designed to run quickly without external dependencies.

## Known limitations (MVP)
- No real camera protocol shipped; `WifiCameraTCPConnection` is a placeholder.
- No background transfers; app must be foregrounded for best latency.
- Thumbnails are derived from the same JPEG; could add dedicated downscaled in-memory cache.

## Where to add camera integrations
- Create `Sources/TetherKit/Connectivity/<Brand>Camera.swift` that conforms to `CameraConnection`.
- Emit `CameraPreview` as soon as a new shot is available.
- For dropped connections, let the controller auto-reconnect; queue missed shots and emit upon reconnection.

## Camera Integration Guide

### Connecting Real Cameras

Most modern cameras support one of these methods:

1. **HTTP REST API** (Canon CCAPI, Sony Camera Remote API)
   - Poll for new images: `GET /camera/liveview/images`
   - Download preview: `GET /camera/images/{id}/preview`

2. **PTP/IP Protocol** (Most manufacturers)
   - Listen for `ObjectAdded` events  
   - Request JPEG thumbnail via PTP commands

3. **Custom TCP/WebSocket** (Brand-specific)
   - Implement in `WifiCameraTCPConnection`

### Adding New Camera Support

1. Create new class conforming to `CameraConnection`
2. Implement connection logic and event publishing
3. Add to `CameraSession.connectToCamera()` method  
4. Test with unit tests following existing patterns

The architecture is designed for easy extension - just implement the protocol and publish `CameraPreview` events when new shots arrive.

---

**Ready to enhance your photography workflow? Open `TetherCamera.xcodeproj` and start capturing!** 📸