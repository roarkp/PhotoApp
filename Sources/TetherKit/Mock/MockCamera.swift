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
		timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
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
		// Create a gradient background
		let colorSpace = CGColorSpaceCreateDeviceRGB()
		let colors = [
			UIColor(hue: CGFloat((index % 360)) / 360.0, saturation: 0.3, brightness: 0.9, alpha: 1).cgColor,
			UIColor(hue: CGFloat((index % 360)) / 360.0, saturation: 0.7, brightness: 0.6, alpha: 1).cgColor
		]
		let gradient = CGGradient(colorsSpace: colorSpace, colors: colors as CFArray, locations: [0.0, 1.0])!
		ctx.cgContext.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size.width, y: size.height), options: [])
		
		// Add some geometric shapes to simulate photo content
		let shapes = min(5, index)
		for i in 0..<shapes {
			let alpha = CGFloat(i + 1) / CGFloat(shapes + 1)
			UIColor.white.withAlphaComponent(alpha * 0.8).setFill()
			let rect = CGRect(
				x: CGFloat(50 + i * 200),
				y: CGFloat(100 + i * 150),
				width: 150,
				height: 100
			)
			ctx.fill(rect.intersection(CGRect(origin: .zero, size: size)))
		}
		
		// Add text overlay
		let attributes: [NSAttributedString.Key: Any] = [
			.font: UIFont.systemFont(ofSize: 48, weight: .bold),
			.foregroundColor: UIColor.white,
			.strokeColor: UIColor.black,
			.strokeWidth: -2
		]
		let string = "Shot #\(index)"
		let text = NSAttributedString(string: string, attributes: attributes)
		let textSize = text.size()
		let textRect = CGRect(
			x: (size.width - textSize.width) / 2,
			y: size.height - textSize.height - 40,
			width: textSize.width,
			height: textSize.height
		)
		text.draw(in: textRect)
		
		// Add timestamp
		let timeAttributes: [NSAttributedString.Key: Any] = [
			.font: UIFont.monospacedSystemFont(ofSize: 24, weight: .medium),
			.foregroundColor: UIColor.white,
			.strokeColor: UIColor.black,
			.strokeWidth: -1
		]
		let formatter = DateFormatter()
		formatter.dateStyle = .none
		formatter.timeStyle = .medium
		let timeString = formatter.string(from: Date())
		let timeText = NSAttributedString(string: timeString, attributes: timeAttributes)
		let timeSize = timeText.size()
		let timeRect = CGRect(
			x: size.width - timeSize.width - 20,
			y: 20,
			width: timeSize.width,
			height: timeSize.height
		)
		timeText.draw(in: timeRect)
	}
	return img.jpegData(compressionQuality: 0.8) ?? Data()
	#else
	return Data(repeating: 0xCD, count: 256_000)
	#endif
}