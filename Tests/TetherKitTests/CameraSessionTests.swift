import XCTest
import Combine
@testable import TetherKit

final class CameraSessionTests: XCTestCase {
    var session: CameraSession!
    var cancellables: Set<AnyCancellable>!
    
    override func setUp() {
        super.setUp()
        session = CameraSession()
        cancellables = Set<AnyCancellable>()
    }
    
    override func tearDown() {
        cancellables.forEach { $0.cancel() }
        cancellables = nil
        session = nil
        super.tearDown()
    }
    
    func testInitialState() {
        XCTAssertEqual(session.connectionState, .disconnected)
        XCTAssertTrue(session.previews.isEmpty)
    }
    
    func testMockCameraConnection() async {
        let expectation = XCTestExpectation(description: "Mock camera connects")
        
        session.$connectionState
            .dropFirst() // Skip initial state
            .sink { state in
                if state == .connected {
                    expectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        await session.connectToMockCamera()
        
        await fulfillment(of: [expectation], timeout: 2.0)
        XCTAssertEqual(session.connectionState, .connected)
    }
    
    func testPreviewReceived() async {
        let previewExpectation = XCTestExpectation(description: "Preview received")
        
        session.$previews
            .dropFirst() // Skip initial empty state
            .sink { previews in
                if !previews.isEmpty {
                    previewExpectation.fulfill()
                }
            }
            .store(in: &cancellables)
        
        await session.connectToMockCamera()
        
        // Wait a bit for the timer to fire
        await fulfillment(of: [previewExpectation], timeout: 5.0)
        XCTAssertFalse(session.previews.isEmpty)
    }
    
    func testClearSession() async {
        await session.connectToMockCamera()
        
        // Wait for some previews
        try! await Task.sleep(nanoseconds: 4_000_000_000) // 4 seconds
        
        session.clearSession()
        XCTAssertTrue(session.previews.isEmpty)
    }
    
    func testDisconnect() async {
        await session.connectToMockCamera()
        XCTAssertEqual(session.connectionState, .connected)
        
        session.disconnect()
        XCTAssertEqual(session.connectionState, .disconnected)
    }
}