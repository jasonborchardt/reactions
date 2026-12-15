import AVFoundation
import CoreVideo
import Foundation

// Run from Terminal on the Mac where the extension is installed.
let expectedName = CommandLine.arguments.dropFirst().first ?? "Reactions Camera"
let devices = AVCaptureDevice.DiscoverySession(
    deviceTypes: [.builtInWideAngleCamera, .external],
    mediaType: .video,
    position: .unspecified
).devices

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

guard let device = devices.first(where: { $0.localizedName == expectedName }) else {
    fail("Camera “\(expectedName)” is unavailable. Discovered: \(devices.map(\.localizedName).joined(separator: ", ")).")
}

final class FrameProbe: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let finished = DispatchSemaphore(value: 0)
    private(set) var count = 0
    private(set) var dimensions = ""
    private(set) var advances = true
    private(set) var sawLitPixel = false
    private var previous = CMTime.invalid

    func captureOutput(_ output: AVCaptureOutput, didOutput sample: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard count < 30, let buffer = CMSampleBufferGetImageBuffer(sample) else { return }
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sample)
        advances = advances && timestamp.isNumeric && (!previous.isValid || timestamp > previous)
        previous = timestamp
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        dimensions = "\(width)×\(height)"
        if !sawLitPixel, CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_32BGRA,
           CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess {
            defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
            if let bytes = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self) {
                let stride = CVPixelBufferGetBytesPerRow(buffer)
                sawLitPixel = (1...7).contains { row in
                    (1...7).contains { column in
                        let offset = (height * row / 8) * stride + (width * column / 8) * 4
                        return max(bytes[offset], bytes[offset + 1], bytes[offset + 2]) > 20
                    }
                }
            }
        }
        count += 1
        if count == 30 { finished.signal() }
    }
}

let permission = AVCaptureDevice.authorizationStatus(for: .video)
if permission == .notDetermined {
    let finished = DispatchSemaphore(value: 0)
    AVCaptureDevice.requestAccess(for: .video) { _ in finished.signal() }
    guard finished.wait(timeout: .now() + 30) == .success else { fail("Camera permission prompt timed out.") }
}
guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
    fail("Allow camera access for Terminal in System Settings, then try again.")
}

let input: AVCaptureDeviceInput
do {
    input = try AVCaptureDeviceInput(device: device)
} catch {
    fail("Cannot open camera: \(error.localizedDescription)")
}

let capture = AVCaptureSession()
capture.beginConfiguration()
let output = AVCaptureVideoDataOutput()
output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
output.alwaysDiscardsLateVideoFrames = true
let probe = FrameProbe()
let queue = DispatchQueue(label: "com.reactions.probe")
output.setSampleBufferDelegate(probe, queue: queue)
guard capture.canAddInput(input) else { fail("Cannot attach camera input.") }
capture.addInput(input)
guard capture.canAddOutput(output) else { fail("Cannot attach the frame probe.") }
capture.addOutput(output)
capture.commitConfiguration()
capture.startRunning()
let completed = probe.finished.wait(timeout: .now() + 8) == .success
capture.stopRunning()
let result = queue.sync { (probe.count, probe.dimensions, probe.advances, probe.sawLitPixel) }
guard completed else { fail("Received \(result.0) of 30 frames before timing out.") }
guard result.2 else { fail("Frames arrived with non-increasing timestamps.") }
guard result.3 else { fail("Frames are black at all probe points. Light the room and confirm the physical input has permission.") }
print("\(expectedName): \(result.0) frames, \(result.1), increasing timestamps, visible image.")
