import Foundation
import Combine

public struct CameraPreview: Identifiable, Equatable {
	public let id: UUID
	public let captureIndex: Int
	public let timestamp: Date
	public let jpegData: Data
	public let pixelSize: CGSize

	public init(id: UUID = UUID(), captureIndex: Int, timestamp: Date = Date(), jpegData: Data, pixelSize: CGSize) {
		self.id = id
		self.captureIndex = captureIndex
		self.timestamp = timestamp
		self.jpegData = jpegData
		self.pixelSize = pixelSize
	}
}

public enum CameraConnectionState: Equatable {
	case disconnected
	case connecting
	case connected
	case reconnecting
	case error(String)
}

public protocol CameraConnection: AnyObject {
	var statePublisher: AnyPublisher<CameraConnectionState, Never> { get }
	var newPreviewPublisher: AnyPublisher<CameraPreview, Never> { get }
	func connect(to host: String, port: Int) async
	func disconnect()
}

public protocol CameraSourceFactory {
	func makeConnection() -> CameraConnection
}