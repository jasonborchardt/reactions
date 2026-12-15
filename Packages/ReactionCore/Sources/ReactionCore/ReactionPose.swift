import CoreGraphics
import Vision

enum ReactionPose {
    typealias Hand = [VNHumanHandPoseObservation.JointName: CGPoint]
    typealias Body = [VNHumanBodyPoseObservation.JointName: CGPoint]

    static func classify(hands: [Hand], body: Body?) -> Reaction? {
        if let body, isCrossed(body) { return .denied }
        if hands.contains(where: isOK) { return .perfect }
        if let body, hands.contains(where: { isRaisedFist($0, body: body) }) { return .powerUp }
        return nil
    }

    private static func isOK(_ points: Hand) -> Bool {
        guard let wrist = points[.wrist],
              let middle = points[.middleMCP],
              let thumb = points[.thumbTip],
              let index = points[.indexTip] else { return false }
        let palm = distance(wrist, middle)
        guard palm > 0.025, distance(thumb, index) < 0.30 * palm else { return false }
        let extended: [(VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName)] =
            [(.middleTip, .middlePIP), (.ringTip, .ringPIP), (.littleTip, .littlePIP)]
        return extended.allSatisfy { tip, joint in
            guard let a = points[tip], let b = points[joint] else { return false }
            return distance(wrist, a) > distance(wrist, b) + 0.2 * palm
        }
    }

    private static func isRaisedFist(_ points: Hand, body torso: Body) -> Bool {
        guard let wrist = points[.wrist],
              let middle = points[.middleMCP],
              let left = torso[.leftShoulder],
              let right = torso[.rightShoulder],
              wrist.y > (left.y + right.y) / 2 else { return false }
        let palm = distance(wrist, middle)
        let shoulderWidth = distance(left, right)
        let bodyWrists = [torso[.leftWrist], torso[.rightWrist]].compactMap { $0 }
        guard palm > 0.025, shoulderWidth > 0.08,
              bodyWrists.contains(where: { distance(wrist, $0) < 0.3 * shoulderWidth }),
              let thumb = points[.thumbTip], let indexBase = points[.indexMCP],
              distance(thumb, indexBase) < 0.7 * palm else { return false }
        let curled: [(VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName)] =
            [(.indexTip, .indexPIP), (.middleTip, .middlePIP), (.ringTip, .ringPIP), (.littleTip, .littlePIP)]
        return curled.allSatisfy { tip, joint in
            guard let a = points[tip], let b = points[joint] else { return false }
            return distance(wrist, a) < distance(wrist, b) + 0.1 * palm
        }
    }

    private static func isCrossed(_ points: Body) -> Bool {
        guard let leftShoulder = points[.leftShoulder],
              let rightShoulder = points[.rightShoulder],
              let leftElbow = points[.leftElbow],
              let rightElbow = points[.rightElbow],
              let leftWrist = points[.leftWrist],
              let rightWrist = points[.rightWrist] else { return false }
        let center = (leftShoulder.x + rightShoulder.x) / 2
        let shoulderY = (leftShoulder.y + rightShoulder.y) / 2
        let width = distance(leftShoulder, rightShoulder)
        guard width > 0.08,
              (leftWrist.x - center) * (leftShoulder.x - center) < 0,
              (rightWrist.x - center) * (rightShoulder.x - center) < 0,
              abs(leftWrist.y - shoulderY) < width * 0.8,
              abs(rightWrist.y - shoulderY) < width * 0.8 else { return false }
        func side(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGFloat {
            (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
        }
        return side(leftElbow, leftWrist, rightElbow) * side(leftElbow, leftWrist, rightWrist) < 0
            && side(rightElbow, rightWrist, leftElbow) * side(rightElbow, rightWrist, leftWrist) < 0
    }

    private static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
