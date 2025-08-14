import SwiftUI
import TetherKit

@main
struct TetherCameraApp: App {
    @StateObject private var cameraSession = CameraSession()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(cameraSession)
        }
    }
}