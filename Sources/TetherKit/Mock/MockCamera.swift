import Foundation
import Combine
#if canImport(UIKit)
import UIKit
#endif

public final class MockCameraFactory: CameraSourceFactory {
	public init() {}
	public func makeConnection() -> CameraConnection { MockCameraConnection() }
}

public final class MockCameraConnection: CameraConnection {
	private let stateSubject = CurrentValueSubject<CameraConnectionState, Never>(.disconnected)
	private let previewSubject = PassthroughSubject<CameraPreview, Never>()
	private var timer: Timer?
	private var captureIndex: Int = 0
	private var isConnected: Bool = false

	public var statePublisher: AnyPublisher<CameraConnectionState, Never> { stateSubject.eraseToAnyPublisher() }
	public var newPreviewPublisher: AnyPublisher<CameraPreview, Never> { previewSubject.eraseToAnyPublisher() }

	public init() {}

	public func connect(to host: String, port: Int) async {
		stateSubject.send(.connecting)
		try? await Task.sleep(nanoseconds: 250_000_000)
		isConnected = true
		stateSubject.send(.connected)
		scheduleShots()
	}

	public func disconnect() {
		isConnected = false
		timer?.invalidate()
		timer = nil
		stateSubject.send(.disconnected)
	}

	/// Triggers an immediate synthetic capture event (requires connected state)
	public func simulateShot() {
		emitShot()
	}

	private func scheduleShots() {
		timer?.invalidate()
		timer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { [weak self] _ in
			self?.emitShot()
		}
		RunLoop.main.add(timer!, forMode: .common)
	}

	private func emitShot() {
		guard isConnected else { return }
		captureIndex += 1
		let size = CGSize(width: 1600, height: 1066)
		let jpeg = generateJPEG(size: size, index: captureIndex)
		let preview = CameraPreview(captureIndex: captureIndex, jpegData: jpeg, pixelSize: size)
		previewSubject.send(preview)
	}
}

private func generateJPEG(size: CGSize, index: Int) -> Data {
	#if canImport(UIKit)
	let renderer = UIGraphicsImageRenderer(size: size)
	let img = renderer.image { ctx in
		UIColor.black.setFill()
		ctx.fill(CGRect(origin: .zero, size: size))
		let rect = CGRect(x: 40, y: 40, width: size.width - 80, height: size.height - 80)
		UIColor(hue: CGFloat((index % 360)) / 360.0, saturation: 0.7, brightness: 0.9, alpha: 1).setFill()
		ctx.fill(rect)
		let attributes: [NSAttributedString.Key: Any] = [
			.font: UIFont.monospacedSystemFont(ofSize: 64, weight: .bold),
			.foregroundColor: UIColor.white
		]
		let string = "Shot #\(index)"
		let s = NSAttributedString(string: string, attributes: attributes)
		s.draw(in: CGRect(x: 60, y: size.height/2 - 40, width: size.width - 120, height: 80))
	}
	return img.jpegData(compressionQuality: 0.7) ?? Data()
	#else
	return Data(repeating: 0xCD, count: 256_000)
	#endif
}