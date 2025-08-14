import XCTest
import Combine
@testable import TetherKit

final class MockCameraTests: XCTestCase {
	func testSimulateShotEmitsPreview() async {
		let mock = MockCameraConnection()
		let expectation = XCTestExpectation(description: "received preview")
		var cancellables: Set<AnyCancellable> = []
		mock.newPreviewPublisher
			.sink { preview in
				XCTAssertGreaterThan(preview.captureIndex, 0)
				expectation.fulfill()
			}
			.store(in: &cancellables)
		await mock.connect(to: "mock", port: 0)
		mock.simulateShot()
		wait(for: [expectation], timeout: 1.0)
	}
}