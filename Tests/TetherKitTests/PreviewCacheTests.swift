import XCTest
@testable import TetherKit

final class PreviewCacheTests: XCTestCase {
	func makePreview(index: Int, bytes: Int = 1000) -> CameraPreview {
		let data = Data(repeating: UInt8(index % 255), count: bytes)
		return CameraPreview(captureIndex: index, jpegData: data, pixelSize: .init(width: 1600, height: 1066))
	}

	func testInsertAndOrder() {
		let cache = PreviewCache(config: .init(maxItems: 5, maxTotalBytes: 1_000_000))
		for i in 1...5 { _ = cache.insert(preview: makePreview(index: i)) }
		let entries = cache.allEntriesNewestFirst()
		XCTAssertEqual(entries.map { $0.captureIndex }, [5,4,3,2,1])
	}

	func testEvictByCount() {
		let cache = PreviewCache(config: .init(maxItems: 3, maxTotalBytes: 1_000_000))
		for i in 1...5 { _ = cache.insert(preview: makePreview(index: i)) }
		let entries = cache.allEntriesNewestFirst()
		XCTAssertEqual(entries.map { $0.captureIndex }, [5,4,3])
	}

	func testEvictByBytes() {
		let cache = PreviewCache(config: .init(maxItems: 100, maxTotalBytes: 3000))
		for i in 1...5 { _ = cache.insert(preview: makePreview(index: i, bytes: 1000)) }
		let entries = cache.allEntriesNewestFirst()
		XCTAssertLessThanOrEqual(entries.reduce(0) { $0 + $1.jpegData.count }, 3000)
	}

	func testClear() {
		let cache = PreviewCache()
		_ = cache.insert(preview: makePreview(index: 1))
		cache.clear()
		XCTAssertTrue(cache.allEntriesNewestFirst().isEmpty)
	}
}