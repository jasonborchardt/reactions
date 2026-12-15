import CoreGraphics
import XCTest
@testable import ReactionCore

final class ReactionPoseTests: XCTestCase {
    func testOKSignRequiresExtendedFingers() {
        var hand: ReactionPose.Hand = [
            .wrist: .init(x: 0.5, y: 0.5),
            .middleMCP: .init(x: 0.5, y: 0.6),
            .thumbTip: .init(x: 0.46, y: 0.64), .indexTip: .init(x: 0.47, y: 0.64),
            .middlePIP: .init(x: 0.50, y: 0.65), .middleTip: .init(x: 0.50, y: 0.72),
            .ringPIP: .init(x: 0.53, y: 0.64), .ringTip: .init(x: 0.54, y: 0.70),
            .littlePIP: .init(x: 0.56, y: 0.62), .littleTip: .init(x: 0.58, y: 0.67),
        ]
        XCTAssertEqual(ReactionPose.classify(hands: [hand], body: nil), .perfect)
        hand[.ringTip] = hand[.ringPIP]
        XCTAssertNil(ReactionPose.classify(hands: [hand], body: nil))
    }

    func testRaisedFistRejectsThumbsUpAndUnassociatedHand() {
        var hand: ReactionPose.Hand = [
            .wrist: .init(x: 0.70, y: 0.65),
            .indexMCP: .init(x: 0.67, y: 0.73), .middleMCP: .init(x: 0.70, y: 0.74),
            .thumbTip: .init(x: 0.68, y: 0.72),
            .indexPIP: .init(x: 0.67, y: 0.77), .indexTip: .init(x: 0.68, y: 0.74),
            .middlePIP: .init(x: 0.70, y: 0.78), .middleTip: .init(x: 0.70, y: 0.74),
            .ringPIP: .init(x: 0.73, y: 0.77), .ringTip: .init(x: 0.73, y: 0.73),
            .littlePIP: .init(x: 0.75, y: 0.75), .littleTip: .init(x: 0.75, y: 0.71),
        ]
        var body: ReactionPose.Body = [
            .leftShoulder: .init(x: 0.30, y: 0.56),
            .rightShoulder: .init(x: 0.67, y: 0.55),
            .leftWrist: .init(x: 0.25, y: 0.35),
            .rightWrist: .init(x: 0.70, y: 0.65),
        ]
        XCTAssertEqual(ReactionPose.classify(hands: [hand], body: body), .powerUp)
        let tuckedThumb = hand[.thumbTip]
        hand[.thumbTip] = .init(x: 0.66, y: 0.86)
        XCTAssertNil(ReactionPose.classify(hands: [hand], body: body))
        hand[.thumbTip] = tuckedThumb
        body[.rightWrist] = .init(x: 0.81, y: 0.32)
        XCTAssertNil(ReactionPose.classify(hands: [hand], body: body))
    }

    func testForearmsMustActuallyIntersect() {
        var body: ReactionPose.Body = [
            .leftShoulder: .init(x: 0.3, y: 0.63), .rightShoulder: .init(x: 0.7, y: 0.63),
            .leftElbow: .init(x: 0.3, y: 0.42), .rightElbow: .init(x: 0.7, y: 0.42),
            .leftWrist: .init(x: 0.62, y: 0.59), .rightWrist: .init(x: 0.38, y: 0.59),
        ]
        XCTAssertEqual(ReactionPose.classify(hands: [], body: body), .denied)
        body[.rightWrist] = .init(x: 0.56, y: 0.59)
        XCTAssertNil(ReactionPose.classify(hands: [], body: body))
    }
}
