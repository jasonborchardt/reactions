import AVFoundation
import CoreImage
import CoreMediaIO
import IOKit.audio
import Metal
import OSLog
import QuartzCore
import ReactionCore

final class CameraProvider: NSObject, CMIOExtensionProviderSource {
    private let output: CameraDevice
    private let clientQueue: DispatchQueue?
    private(set) lazy var provider = CMIOExtensionProvider(source: self, clientQueue: clientQueue)

    init(clientQueue: DispatchQueue?) throws {
        self.clientQueue = clientQueue
        output = try CameraDevice(source: CameraStream(pixelFormat: kCVPixelFormatType_32BGRA))
        super.init()
        try provider.addDevice(output.device)
    }

    var availableProperties: Set<CMIOExtensionProperty> { [.providerManufacturer] }
    func connect(to client: CMIOExtensionClient) throws {}
    func disconnect(from client: CMIOExtensionClient) {}
    func setProviderProperties(_ providerProperties: CMIOExtensionProviderProperties) throws {}

    func providerProperties(forProperties properties: Set<CMIOExtensionProperty>) throws -> CMIOExtensionProviderProperties {
        let result = CMIOExtensionProviderProperties(dictionary: [:])
        if properties.contains(.providerManufacturer) { result.manufacturer = "Reactions" }
        return result
    }
}

private final class CameraDevice: NSObject, CMIOExtensionDeviceSource {
    private let source: CameraStream
    private(set) lazy var device = CMIOExtensionDevice(
        localizedName: "Reactions Camera",
        deviceID: UUID(uuidString: "CF96F0AD-9FCF-41C2-A605-51CD9E1F618A")!,
        legacyDeviceID: nil,
        source: self
    )

    init(source: CameraStream) throws {
        self.source = source
        super.init()
        try device.addStream(source.stream)
    }

    var availableProperties: Set<CMIOExtensionProperty> { [.deviceTransportType, .deviceModel] }
    func setDeviceProperties(_ deviceProperties: CMIOExtensionDeviceProperties) throws {}

    func deviceProperties(forProperties properties: Set<CMIOExtensionProperty>) throws -> CMIOExtensionDeviceProperties {
        let result = CMIOExtensionDeviceProperties(dictionary: [:])
        if properties.contains(.deviceTransportType) { result.transportType = kIOAudioDeviceTransportTypeVirtual }
        if properties.contains(.deviceModel) { result.model = "Reactions Camera" }
        return result
    }
}

private final class CameraStream: NSObject, CMIOExtensionStreamSource {
    private static let width = 1280
    private static let height = 720
    private static let frameDuration = CMTime(value: 1, timescale: 30)
    private let descriptionOfFrame: CMVideoFormatDescription
    private let pool: CVPixelBufferPool
    private let capture = CameraCapture()
    private let logger = Logger(subsystem: "com.reactions.camera", category: "stream")
    private let queue = DispatchQueue(label: "com.reactions.camera.stream", qos: .userInteractive)
    private let context = MTLCreateSystemDefaultDevice().map { CIContext(mtlDevice: $0) } ?? CIContext()
    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    private var consumers = 0
    private var timer: DispatchSourceTimer?
    private var streamGeneration = UUID()
    private var observers: [NSObjectProtocol] = []

    private(set) lazy var stream = CMIOExtensionStream(
        localizedName: "Reactions Video",
        streamID: UUID(uuidString: "02BC88A0-E297-4EC8-9D89-99A452E8B6C8")!,
        direction: .source,
        clockType: .hostTime,
        source: self
    )

    init(pixelFormat: OSType) throws {
        var description: CMVideoFormatDescription?
        let status = CMVideoFormatDescriptionCreate(
            allocator: kCFAllocatorDefault,
            codecType: pixelFormat,
            width: Int32(Self.width),
            height: Int32(Self.height),
            extensions: nil,
            formatDescriptionOut: &description
        )
        guard status == noErr, let description else { throw CameraError.format }
        descriptionOfFrame = description
        var pool: CVPixelBufferPool?
        let attributes: [String: Any] = [
            kCVPixelBufferWidthKey as String: Self.width,
            kCVPixelBufferHeightKey as String: Self.height,
            kCVPixelBufferPixelFormatTypeKey as String: pixelFormat,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:],
            kCVPixelBufferMetalCompatibilityKey as String: true,
        ]
        guard CVPixelBufferPoolCreate(nil, nil, attributes as CFDictionary, &pool) == kCVReturnSuccess,
              let pool else { throw CameraError.format }
        self.pool = pool
        super.init()
    }

    private enum CameraError: Error { case format }

    var formats: [CMIOExtensionStreamFormat] {
        [.init(formatDescription: descriptionOfFrame, maxFrameDuration: Self.frameDuration,
               minFrameDuration: Self.frameDuration, validFrameDurations: nil)]
    }

    var activeFormatIndex: Int { 0 }
    var availableProperties: Set<CMIOExtensionProperty> { [.streamActiveFormatIndex, .streamFrameDuration] }
    func authorizedToStartStream(for client: CMIOExtensionClient) -> Bool { true }

    func streamProperties(forProperties properties: Set<CMIOExtensionProperty>) throws -> CMIOExtensionStreamProperties {
        let result = CMIOExtensionStreamProperties(dictionary: [:])
        if properties.contains(.streamActiveFormatIndex) { result.activeFormatIndex = 0 }
        if properties.contains(.streamFrameDuration) { result.frameDuration = Self.frameDuration }
        return result
    }

    func setStreamProperties(_ streamProperties: CMIOExtensionStreamProperties) throws {
        if let index = streamProperties.activeFormatIndex, index != 0 { throw CameraError.format }
    }

    func startStream() throws {
        queue.sync {
            consumers += 1
            guard consumers == 1 else { return }
            let generation = UUID()
            streamGeneration = generation
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.schedule(deadline: .now(), repeating: .nanoseconds(33_333_333), leeway: .milliseconds(2))
            timer.setEventHandler { [weak self] in self?.publishFrame() }
            self.timer = timer
            timer.resume()
            for name in [AVCaptureDevice.wasConnectedNotification, AVCaptureDevice.wasDisconnectedNotification] {
                let observer = NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                    self?.queue.async { [weak self] in self?.startCapture(generation: generation) }
                }
                observers.append(observer)
            }
            startCapture(generation: generation)
        }
    }

    func stopStream() throws {
        queue.sync {
            guard consumers > 0 else { return }
            consumers -= 1
            guard consumers == 0 else { return }
            timer?.cancel()
            timer = nil
            observers.forEach { NotificationCenter.default.removeObserver($0) }
            observers.removeAll()
            streamGeneration = UUID()
            capture.stop()
        }
    }

    private func startCapture(generation: UUID) {
        guard generation == streamGeneration, consumers > 0 else { return }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            capture.stop()
            let devices = CameraCapture.physicalDevices()
            guard let camera = devices.first(where: { $0.deviceType == .builtInWideAngleCamera })
                ?? devices.first else {
                logger.error("No physical camera was discovered.")
                return
            }
            capture.start(camera) { [logger] started in
                if started {
                    logger.info("Started physical camera capture.")
                } else {
                    logger.error("Could not start physical camera capture.")
                }
            }
        case .notDetermined:
            logger.info("Requesting physical camera permission.")
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard let self else { return }
                guard granted else {
                    self.logger.error("Physical camera permission was denied.")
                    return
                }
                self.queue.async { [weak self] in self?.startCapture(generation: generation) }
            }
        default:
            logger.error("The extension is unauthorized to use the physical camera.")
        }
    }

    private func clearFrame(_ buffer: CVPixelBuffer) -> Bool {
        guard CVPixelBufferLockBaseAddress(buffer, []) == kCVReturnSuccess else { return false }
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let address = CVPixelBufferGetBaseAddress(buffer) else { return false }
        // Write opaque BGRA black even when Core Image cannot render. The pool may reuse a camera frame.
        address.assumingMemoryBound(to: UInt32.self).update(
            repeating: UInt32(0xFF000000).littleEndian,
            count: CVPixelBufferGetBytesPerRow(buffer) / 4 * CVPixelBufferGetHeight(buffer)
        )
        return true
    }

    private func publishFrame() {
        var buffer: CVPixelBuffer?
        let options = [kCVPixelBufferPoolAllocationThresholdKey as String: 6]
        guard CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(nil, pool, options as CFDictionary, &buffer) == kCVReturnSuccess,
              let buffer else { return }
        let bounds = CGRect(x: 0, y: 0, width: Self.width, height: Self.height)
        let stamp = CMClockGetTime(CMClockGetHostTimeClock())
        // Clear reused buffers before rendering so a failed render cannot send an older picture.
        guard clearFrame(buffer) else { return }
        if let input = capture.image(at: CACurrentMediaTime()) {
            let scale = max(bounds.width / input.extent.width, bounds.height / input.extent.height)
            let scaled = input.transformed(by: .init(scaleX: scale, y: scale))
            let image = scaled.transformed(by: .init(
                translationX: bounds.midX - scaled.extent.midX,
                y: bounds.midY - scaled.extent.midY
            )).cropped(to: bounds)
            context.render(image, to: buffer, bounds: bounds, colorSpace: colorSpace)
        }
        var timing = CMSampleTimingInfo(
            duration: Self.frameDuration, presentationTimeStamp: stamp, decodeTimeStamp: .invalid
        )
        var sample: CMSampleBuffer?
        guard CMSampleBufferCreateForImageBuffer(
            allocator: kCFAllocatorDefault, imageBuffer: buffer, dataReady: true,
            makeDataReadyCallback: nil, refcon: nil, formatDescription: descriptionOfFrame,
            sampleTiming: &timing, sampleBufferOut: &sample
        ) == noErr, let sample else { return }
        stream.send(sample, discontinuity: [], hostTimeInNanoseconds: UInt64(stamp.seconds * 1_000_000_000))
    }
}
