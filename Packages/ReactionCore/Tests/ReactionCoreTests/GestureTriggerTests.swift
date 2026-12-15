import XCTest
@testable import ReactionCore

final class GestureTriggerTests: XCTestCase {
    func testHeldGestureDoesNotRepeatAfterBriefTrackingDropout() {
        var trigger = GestureTrigger()
        let fired = (0...39).compactMap { index -> Int? in
            let sample: Reaction? = index == 15 ? nil : .perfect
            return trigger.observe(sample, at: Double(index) / 10) == nil ? nil : index
        }
        XCTAssertEqual(fired, [6])

        XCTAssertNil(trigger.observe(nil, at: 4.0))
        XCTAssertNil(trigger.observe(nil, at: 4.2))
        let afterRelease = (43...50).compactMap { index in
            trigger.observe(.perfect, at: Double(index) / 10)
        }
        XCTAssertEqual(afterRelease, [.perfect])
    }

    func testGapInFramesCannotCountAsAContinuousHold() {
        var trigger = GestureTrigger()
        XCTAssertNil(trigger.observe(.perfect, at: 0))
        XCTAssertNil(trigger.observe(.perfect, at: 0.1))
        XCTAssertNil(trigger.observe(.perfect, at: 1.0))
    }
}
