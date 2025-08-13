import Foundation
import Combine

public final class SessionController: ObservableObject {
	public enum SessionState: Equatable {
		case idle
		case connecting
		case connected
		case reconnecting
		case error(String)
	}

	@Published public private(set) var state: SessionState = .idle
	@Published public private(set) var currentEntry: PreviewCache.Entry?
	@Published public private(set) var entries: [PreviewCache.Entry] = []

	private let connection: CameraConnection
	private let cache: PreviewCache
	private var cancellables: Set<AnyCancellable> = []

	public init(connection: CameraConnection, cache: PreviewCache = PreviewCache()) {
		self.connection = connection
		self.cache = cache
		bind()
	}

	private func bind() {
		connection.statePublisher
			.receive(on: DispatchQueue.main)
			.sink { [weak self] st in
				switch st {
				case .disconnected: self?.state = .idle
				case .connecting: self?.state = .connecting
				case .connected: self?.state = .connected
				case .reconnecting: self?.state = .reconnecting
				case .error(let msg): self?.state = .error(msg)
				}
			}
			.store(in: &cancellables)

		connection.newPreviewPublisher
			.receive(on: DispatchQueue.global(qos: .userInitiated))
			.sink { [weak self] preview in
				guard let self else { return }
				let entry = self.cache.insert(preview: preview)
				let snapshot = self.cache.allEntriesNewestFirst()
				DispatchQueue.main.async {
					self.entries = snapshot
					if self.currentEntry == nil || self.currentEntry?.id != entry.id { self.currentEntry = entry }
				}
			}
			.store(in: &cancellables)
	}

	public func connect(host: String, port: Int) async {
		await connection.connect(to: host, port: port)
	}

	public func disconnect() {
		connection.disconnect()
	}

	public func clearSession() {
		cache.clear()
		dispatchPreviewsUpdate()
	}

	private func dispatchPreviewsUpdate() {
		let snapshot = cache.allEntriesNewestFirst()
		DispatchQueue.main.async {
			self.entries = snapshot
			self.currentEntry = snapshot.first
		}
	}
}