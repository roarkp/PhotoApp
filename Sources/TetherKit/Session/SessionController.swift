import Foundation
import Combine

public final class CameraSession: ObservableObject {
	public enum ConnectionState: Equatable {
		case disconnected
		case connecting
		case connected
		case reconnecting
		case error(String)
	}

	@Published public private(set) var connectionState: ConnectionState = .disconnected
	@Published public private(set) var previews: [CameraPreview] = []

	private var connection: CameraConnection?
	private let cache: PreviewCache
	private var cancellables: Set<AnyCancellable> = []

	public init(cache: PreviewCache = PreviewCache()) {
		self.cache = cache
	}

	private func bind(to connection: CameraConnection) {
		cancellables.removeAll()
		
		connection.statePublisher
			.receive(on: DispatchQueue.main)
			.sink { [weak self] state in
				self?.connectionState = state
			}
			.store(in: &cancellables)

		connection.newPreviewPublisher
			.receive(on: DispatchQueue.global(qos: .userInitiated))
			.sink { [weak self] preview in
				guard let self else { return }
				self.cache.insert(preview: preview)
				let allPreviews = self.cache.allEntriesNewestFirst().map { entry in
					CameraPreview(
						id: entry.id,
						captureIndex: entry.captureIndex,
						timestamp: entry.timestamp,
						jpegData: entry.jpegData,
						pixelSize: entry.pixelSize
					)
				}
				DispatchQueue.main.async {
					self.previews = allPreviews
				}
			}
			.store(in: &cancellables)
	}

	public func connectToMockCamera() async {
		let mockConnection = MockCameraConnection()
		self.connection = mockConnection
		bind(to: mockConnection)
		await mockConnection.connect(to: "mock", port: 0)
	}

	public func connectToCamera(host: String, port: Int) async {
		let tcpConnection = WifiCameraTCPConnection()
		self.connection = tcpConnection
		bind(to: tcpConnection)
		await tcpConnection.connect(to: host, port: port)
	}

	public func disconnect() {
		connection?.disconnect()
		connection = nil
		cancellables.removeAll()
		connectionState = .disconnected
	}

	public func clearSession() {
		cache.clear()
		previews = []
	}
}