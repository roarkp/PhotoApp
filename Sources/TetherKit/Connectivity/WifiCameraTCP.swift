import Foundation
import Combine

public final class WifiCameraTCPConnection: CameraConnection {
	private let stateSubject = CurrentValueSubject<CameraConnectionState, Never>(.disconnected)
	private let previewSubject = PassthroughSubject<CameraPreview, Never>()
	private var task: Task<Void, Never>?
	private var reconnectDelay: TimeInterval = 0.5
	private var host: String = ""
	private var port: Int = 0
	private var captureIndex: Int = 0

	public var statePublisher: AnyPublisher<CameraConnectionState, Never> { stateSubject.eraseToAnyPublisher() }
	public var newPreviewPublisher: AnyPublisher<CameraPreview, Never> { previewSubject.eraseToAnyPublisher() }

	public init() {}

	public func connect(to host: String, port: Int) async {
		self.host = host
		self.port = port
		stateSubject.send(.connecting)
		startLoop()
	}

	public func disconnect() {
		task?.cancel()
		task = nil
		stateSubject.send(.disconnected)
	}

	private func startLoop() {
		task?.cancel()
		task = Task.detached { [weak self] in
			guard let self else { return }
			while !Task.isCancelled {
				await self.openAndRun()
				if Task.isCancelled { break }
				self.stateSubject.send(.reconnecting)
				try? await Task.sleep(nanoseconds: UInt64(self.reconnectDelay * 1_000_000_000))
				self.reconnectDelay = min(self.reconnectDelay * 2, 5.0)
			}
		}
	}

	private func openAndRun() async {
		do {
			let (input, output) = try await openStreams(host: host, port: port)
			defer {
				input.close()
				output.close()
			}
			reconnectDelay = 0.5
			stateSubject.send(.connected)
			try await runProtocolLoop(input: input, output: output)
		} catch {
			// drop and reconnect
		}
	}

	private func runProtocolLoop(input: InputStream, output: OutputStream) async throws {
		// Placeholder: implement specific camera protocol here.
		// For MVP, we leave it no-op. Real implementation could do HTTP polling instead of raw TCP.
		try await Task.sleep(nanoseconds: 2_000_000_000)
	}
}

private func openStreams(host: String, port: Int) async throws -> (InputStream, OutputStream) {
	return try await withCheckedThrowingContinuation { cont in
		var inStream: InputStream?
		var outStream: OutputStream?
		Stream.getStreamsToHost(withName: host, port: port, inputStream: &inStream, outputStream: &outStream)
		guard let input = inStream, let output = outStream else {
			cont.resume(throwing: NSError(domain: "WifiCameraTCP", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unable to open streams"]))
			return
		}
		input.schedule(in: .current, forMode: .default)
		output.schedule(in: .current, forMode: .default)
		input.open()
		output.open()
		cont.resume(returning: (input, output))
	}
}