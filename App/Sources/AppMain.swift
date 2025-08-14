import SwiftUI
import TetherKit

@main
struct TetherClientApp: App {
	@StateObject private var viewModel = AppViewModel()
	var body: some Scene {
		WindowGroup {
			RootView()
				.environmentObject(viewModel)
		}
	}
}

final class AppViewModel: ObservableObject {
	@Published var host: String = "mock"
	@Published var port: Int = 0
	@Published var session: SessionController

	init() {
		#if targetEnvironment(simulator)
		let connection = MockCameraFactory().makeConnection()
		#else
		let connection = MockCameraFactory().makeConnection() // replace with real connection for device
		#endif
		self.session = SessionController(connection: connection)
	}
}

struct RootView: View {
	@EnvironmentObject var model: AppViewModel
	var body: some View {
		NavigationStack {
			ContentView()
				.environmentObject(model.session)
		}
	}
}