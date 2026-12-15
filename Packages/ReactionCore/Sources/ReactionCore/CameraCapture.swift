import AVFoundation
import CoreImage
import IOKit.audio
import QuartzCore

public final class CameraCapture: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let queue = DispatchQueue(label: "com.reactions.preview.capture")
    private let session = AVCaptureSession()
    private let frameLock = NSLock()
    private var latest: CVPixelBuffer?
    private var frameTime: CFTimeInterval = 0
    private var latestEffect: CameraEffects.Frame?
    private let analysisQueue = DispatchQueue(label: "com.reactions.preview.analysis")
    private let analysisSlot = DispatchSemaphore(value: 1)
    private var effects = CameraEffects()
    private var lastAnalysis: CFTimeInterval = 0
    private var generation = UUID()

    public static func physicalDevices() -> [AVCaptureDevice] {
        AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external],
            mediaType: .video,
            position: .unspecified
        ).devices.filter {
            $0.transportType != Int32(kIOAudioDeviceTransportTypeVirtual)
                && $0.localizedName != "Reactions Camera"
        }
    }

    public override init() { super.init() }

    public func start(_ device: AVCaptureDevice, completion: @escaping @MainActor (Bool) -> Void) {
        queue.async {
            let started = self.configure(device)
            if started {
                self.session.startRunning()
            }
            let running = started && self.session.isRunning
            if !running { self.reset() }
            DispatchQueue.main.async { completion(running) }
        }
    }

    public func stop() {
        queue.async { self.reset() }
    }

    public func trigger(_ reaction: Reaction) {
        analysisQueue.async {
            self.effects.trigger(reaction, at: CACurrentMediaTime())
        }
    }

    public func image(at now: CFTimeInterval) -> CIImage? {
        frameLock.lock()
        let latest = self.latest
        let effect = latestEffect
        let time = frameTime
        frameLock.unlock()
        guard let latest, now - time < 0.35 else { return nil }
        return CameraEffects.composite(CIImage(cvPixelBuffer: latest), effect: effect, now: now)
    }

    private func reset() {
        if session.isRunning { session.stopRunning() }
        session.beginConfiguration()
        session.outputs.forEach { session.removeOutput($0) }
        session.inputs.forEach { session.removeInput($0) }
        session.commitConfiguration()
        frameLock.lock()
        latest = nil
        latestEffect = nil
        generation = UUID()
        frameLock.unlock()
        lastAnalysis = 0
        analysisQueue.async { self.effects = CameraEffects() }
    }

    private func configure(_ device: AVCaptureDevice) -> Bool {
        guard let input = try? AVCaptureDeviceInput(device: device) else { return false }
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        guard session.canAddInput(input) else { return false }
        session.addInput(input)
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        }
        guard session.canAddOutput(output) else { return false }
        session.addOutput(output)
        if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = false
        }
        return true
    }

    public func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard output === session.outputs.first,
              let image = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let now = CACurrentMediaTime()
        frameLock.lock()
        latest = image
        frameTime = now
        let generation = self.generation
        frameLock.unlock()

        guard now - lastAnalysis >= 0.09, analysisSlot.wait(timeout: .now()) == .success else { return }
        lastAnalysis = now
        analysisQueue.async {
            defer { self.analysisSlot.signal() }
            let result = self.effects.analyze(image, at: now)
            self.frameLock.lock()
            if self.generation == generation { self.latestEffect = result }
            self.frameLock.unlock()
        }
    }
}
