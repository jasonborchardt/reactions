import CoreImage
import Metal
import XCTest
@testable import ReactionCore

final class CameraEffectsTests: XCTestCase {
    func testBackgroundChangesWhileSubjectAndStaleFramesPassThrough() throws {
        let bounds = CGRect(x: 0, y: 0, width: 64, height: 64)
        let original = CIImage(color: .black).cropped(to: bounds)
        guard let device = MTLCreateSystemDefaultDevice() else {
            throw XCTSkip("This runner has no Metal device.")
        }
        let context = CIContext(mtlDevice: device)
        let originalPixels = pixels(original, context: context)

        XCTAssertEqual(originalPixels[3], 255, "Core Image must render an opaque baseline.")

        func render(mask value: UInt8, at time: Double) throws -> [UInt8] {
            var buffer: CVPixelBuffer?
            XCTAssertEqual(CVPixelBufferCreate(nil, 64, 64, kCVPixelFormatType_OneComponent8, nil, &buffer),
                           kCVReturnSuccess)
            let mask = try XCTUnwrap(buffer)
            CVPixelBufferLockBaseAddress(mask, [])
            if let base = CVPixelBufferGetBaseAddress(mask) {
                memset(base, Int32(value), CVPixelBufferGetDataSize(mask))
            }
            CVPixelBufferUnlockBaseAddress(mask, [])

            let effect = CameraEffects.Frame(reaction: .denied, startedAt: 0, mask: mask, maskTime: 0.5)
            let image = CameraEffects.composite(original, effect: effect, now: time)
            return pixels(image, context: context)
        }

        XCTAssertTrue(try render(mask: 0, at: 0.6) != originalPixels, "The effect should appear behind an empty mask.")
        XCTAssertTrue(try render(mask: 255, at: 0.6) == originalPixels, "A full subject mask should hide the effect.")
        XCTAssertTrue(try render(mask: 0, at: 1.0) == originalPixels, "A stale mask should pass through the camera image.")
    }

    private func pixels(_ image: CIImage, context: CIContext) -> [UInt8] {
        var bitmap = [UInt8](repeating: 0, count: 64 * 64 * 4)
        bitmap.withUnsafeMutableBytes { bytes in
            context.render(image, toBitmap: bytes.baseAddress!, rowBytes: 64 * 4, bounds: image.extent,
                           format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        }
        return bitmap
    }
}
