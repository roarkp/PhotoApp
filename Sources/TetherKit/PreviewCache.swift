import Foundation
import Combine

public final class PreviewCache {
	public struct Config: Equatable {
		public var maxItems: Int
		public var maxTotalBytes: Int
		public init(maxItems: Int = 400, maxTotalBytes: Int = 100 * 1024 * 1024) {
			self.maxItems = max(1, maxItems)
			self.maxTotalBytes = max(1, maxTotalBytes)
		}
	}

	public struct Entry: Identifiable, Equatable {
		public let id: UUID
		public let captureIndex: Int
		public let timestamp: Date
		public let jpegData: Data
		public let pixelSize: CGSize
	}

	private final class Node {
		let entry: Entry
		var prev: Node?
		var next: Node?
		init(entry: Entry) { self.entry = entry }
	}

	private let lock = NSLock()
	private var byId: [UUID: Node] = [:]
	private var head: Node?
	private var tail: Node?
	private var totalBytes: Int = 0
	private var config: Config

	public init(config: Config = Config()) {
		self.config = config
	}

	public func updateConfig(_ newConfig: Config) {
		lock.lock(); defer { lock.unlock() }
		config = newConfig
		evictIfNeeded()
	}

	@discardableResult
	public func insert(preview: CameraPreview) -> Entry {
		let entry = Entry(id: preview.id, captureIndex: preview.captureIndex, timestamp: preview.timestamp, jpegData: preview.jpegData, pixelSize: preview.pixelSize)
		lock.lock(); defer { lock.unlock() }
		let node = Node(entry: entry)
		byId[entry.id] = node
		moveToHead(node)
		totalBytes += entry.jpegData.count
		evictIfNeeded()
		return entry
	}

	public func get(id: UUID) -> Entry? {
		lock.lock(); defer { lock.unlock() }
		guard let node = byId[id] else { return nil }
		moveToHead(node)
		return node.entry
	}

	public func allEntriesNewestFirst() -> [Entry] {
		lock.lock(); defer { lock.unlock() }
		var result: [Entry] = []
		var node = head
		while let n = node {
			result.append(n.entry)
			node = n.next
		}
		return result
	}

	public func clear() {
		lock.lock(); defer { lock.unlock() }
		byId.removeAll()
		head = nil
		tail = nil
		totalBytes = 0
	}

	private func moveToHead(_ node: Node) {
		if node === head { return }
		if let p = node.prev { p.next = node.next }
		if let n = node.next { n.prev = node.prev }
		if tail === node { tail = node.prev }
		node.prev = nil
		node.next = head
		head?.prev = node
		head = node
		if tail == nil { tail = node }
	}

	private func evictIfNeeded() {
		while (byId.count > config.maxItems) || (totalBytes > config.maxTotalBytes) {
			guard let last = tail else { break }
			let id = last.entry.id
			totalBytes -= last.entry.jpegData.count
			byId[id] = nil
			tail = last.prev
			tail?.next = nil
			if tail == nil { head = nil }
		}
	}
}