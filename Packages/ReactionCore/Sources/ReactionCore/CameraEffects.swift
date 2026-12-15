import CoreImage
import QuartzCore
import Vision

/// Owned by the analysis queue. Capture and drawing never wait for Vision.
final class CameraEffects {
    struct Frame {
        let reaction: Reaction
        let startedAt: CFTimeInterval
        let mask: CVPixelBuffer
        let maskTime: CFTimeInterval
    }

    private let hands = VNDetectHumanHandPoseRequest()
    private let body = VNDetectHumanBodyPoseRequest()
    private let segmentation = VNGeneratePersonSegmentationRequest()
    private let handler = VNSequenceRequestHandler()
    private var recognizer = GestureTrigger()
    private var active: (reaction: Reaction, since: CFTimeInterval)?

    init() {
        hands.maximumHandCount = 2
        segmentation.qualityLevel = .balanced
        segmentation.outputPixelFormat = kCVPixelFormatType_OneComponent8
    }

    func trigger(_ reaction: Reaction, at now: CFTimeInterval) {
        active = (reaction, now)
        recognizer.didPlay(at: now)
    }

    func analyze(_ image: CVPixelBuffer, at now: CFTimeInterval) -> Frame? {
        if let gesture = recognizer.observe(detectGesture(in: image), at: now) {
            active = (gesture, now)
        }

        guard let active, now - active.since < 2 else {
            active = nil
            return nil
        }
        guard (try? handler.perform([segmentation], on: image)) != nil,
              let mask = segmentation.results?.first?.pixelBuffer else { return nil }
        return Frame(reaction: active.reaction, startedAt: active.since, mask: mask, maskTime: now)
    }

    private func detectGesture(in image: CVPixelBuffer) -> Reaction? {
        guard (try? handler.perform([hands, body], on: image)) != nil else { return nil }
        let upperBody = body.results?.first
        if let upperBody, isCrossed(upperBody) { return .denied }
        for hand in hands.results ?? [] {
            if isOK(hand) { return .perfect }
            if let upperBody, isRaisedFist(hand, body: upperBody) { return .powerUp }
        }
        return nil
    }

    private func isOK(_ hand: VNHumanHandPoseObservation) -> Bool {
        guard let points = try? hand.recognizedPoints(.all),
              let wrist = visible(points[.wrist]),
              let middle = visible(points[.middleMCP]),
              let thumb = visible(points[.thumbTip]),
              let index = visible(points[.indexTip]) else { return false }
        let palm = distance(wrist, middle)
        guard palm > 0.025, distance(thumb, index) < 0.30 * palm else { return false }
        let extended: [(VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName)] =
            [(.middleTip, .middlePIP), (.ringTip, .ringPIP), (.littleTip, .littlePIP)]
        return extended.allSatisfy { tip, joint in
            guard let a = visible(points[tip]), let b = visible(points[joint]) else { return false }
            return distance(wrist, a) > distance(wrist, b) + 0.2 * palm
        }
    }

    private func isRaisedFist(_ hand: VNHumanHandPoseObservation, body: VNHumanBodyPoseObservation) -> Bool {
        guard let points = try? hand.recognizedPoints(.all),
              let torso = try? body.recognizedPoints(.all),
              let wrist = visible(points[.wrist]),
              let middle = visible(points[.middleMCP]),
              let left = visible(torso[.leftShoulder]),
              let right = visible(torso[.rightShoulder]),
              wrist.y > (left.y + right.y) / 2 else { return false }
        let palm = distance(wrist, middle)
        guard palm > 0.025 else { return false }
        let curled: [(VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName)] =
            [(.indexTip, .indexPIP), (.middleTip, .middlePIP), (.ringTip, .ringPIP), (.littleTip, .littlePIP)]
        return curled.allSatisfy { tip, joint in
            guard let a = visible(points[tip]), let b = visible(points[joint]) else { return false }
            return distance(wrist, a) < distance(wrist, b) + 0.1 * palm
        }
    }

    private func isCrossed(_ body: VNHumanBodyPoseObservation) -> Bool {
        guard let points = try? body.recognizedPoints(.all),
              let leftShoulder = visible(points[.leftShoulder]),
              let rightShoulder = visible(points[.rightShoulder]),
              let leftElbow = visible(points[.leftElbow]),
              let rightElbow = visible(points[.rightElbow]),
              let leftWrist = visible(points[.leftWrist]),
              let rightWrist = visible(points[.rightWrist]) else { return false }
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

    private func visible(_ point: VNRecognizedPoint?) -> CGPoint? {
        guard let point, point.confidence >= 0.55 else { return nil }
        return point.location
    }

    private func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }

    static func composite(_ image: CIImage, effect: Frame?, now: CFTimeInterval) -> CIImage {
        guard let effect, now - effect.maskTime < 0.25 else { return image }
        let progress = (now - effect.startedAt) / 2
        guard (0..<1).contains(progress) else { return image }
        let extent = image.extent
        let envelope = min(progress * 9, (1 - progress) * 5, 1)
        let count = effect.reaction == .denied ? 22 : 18
        var background = image
        for index in 0..<count {
            let fraction = Double(index) / Double(count - 1)
            let x: Double
            let y: Double
            let radius: Double
            let color: CIColor

            switch effect.reaction {
            case .perfect:
                let angle = fraction * .pi * 2 + progress
                let spread = 0.16 + progress * 0.3
                x = 0.5 + cos(angle) * spread
                y = 0.5 + sin(angle) * spread
                radius = 0.038
                color = CIColor(red: 1, green: 0.82, blue: 0.32, alpha: envelope)
            case .powerUp:
                x = fraction
                y = 0.5 + sin(fraction * 17 + progress * 28) * 0.22
                radius = 0.08
                color = CIColor(red: 0.2, green: 0.75, blue: 1, alpha: envelope)
            case .denied:
                let step = Double(index % 11) / 10 - 0.5
                let span = 0.25 + min(progress * 2, 0.5)
                x = 0.5 + step * span
                y = 0.5 + step * span * (index < 11 ? 1 : -1)
                radius = 0.09
                color = CIColor(red: 1, green: 0.14, blue: 0.24, alpha: envelope)
            }

            let glow = CIFilter(name: "CIRadialGradient", parameters: [
                "inputCenter": CIVector(x: extent.width * x, y: extent.height * y),
                "inputRadius0": extent.height * radius * 0.2,
                "inputRadius1": extent.height * radius,
                "inputColor0": color,
                "inputColor1": CIColor(red: 0, green: 0, blue: 0, alpha: 0),
            ])?.outputImage
            if let glow {
                background = glow.cropped(to: extent).composited(over: background)
            }
        }
        let mask = CIImage(cvPixelBuffer: effect.mask, options: [.colorSpace: NSNull()])
        let scaled = mask.transformed(by: .init(
            scaleX: extent.width / mask.extent.width,
            y: extent.height / mask.extent.height
        ))
        return image.applyingFilter("CIBlendWithMask", parameters: [
            "inputBackgroundImage": background,
            "inputMaskImage": scaled,
        ]).cropped(to: extent)
    }
}
