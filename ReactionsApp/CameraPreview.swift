import AVFoundation
import CoreImage
import MetalKit
import ReactionCore
import SwiftUI

struct CameraPreview: View {
    @StateObject private var camera = PreviewCamera()
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Camera", selection: $camera.selectedID) {
                if !camera.devices.contains(where: { $0.uniqueID == camera.selectedID }) {
                    Text("No camera selected").tag(camera.selectedID)
                }
                ForEach(camera.devices, id: \.uniqueID) { device in
                    Text(device.localizedName).tag(device.uniqueID)
                }
            }
            .disabled(camera.devices.isEmpty)

            ZStack {
                Color.black
                if camera.state == .running {
                    PreviewSurface(frames: camera.capture)
                } else {
                    Text(camera.state.message)
                        .foregroundStyle(.white)
                        .padding()
                }
            }
            .aspectRatio(16 / 9, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 8))

            if camera.state == .running {
                Menu("Try a Reaction") {
                    ForEach(Reaction.allCases) { reaction in
                        Button(reaction.title) { camera.capture.trigger(reaction) }
                    }
                }
            }

            if camera.state == .denied {
                Button("Open Camera Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                        openURL(url)
                    }
                }
                Button("Check Again") { camera.refresh() }
            } else if camera.state == .failed {
                Button("Retry Camera") { camera.refresh() }
            }
        }
        .padding()
        .frame(minWidth: 420)
        .onAppear { camera.open() }
        .onDisappear { camera.close() }
        .onChange(of: camera.selectedID) { _, _ in camera.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureDevice.wasConnectedNotification)) { _ in
            camera.refresh()
        }
        .onReceive(NotificationCenter.default.publisher(for: AVCaptureDevice.wasDisconnectedNotification)) { _ in
            camera.refresh()
        }
    }
}

@MainActor
private final class PreviewCamera: ObservableObject {
    enum State: Equatable {
        case starting, denied, unavailable, failed, running

        var message: String {
            switch self {
            case .starting: "Starting camera…"
            case .denied: "Allow camera access to use the preview."
            case .unavailable: "Connect a camera or choose another input."
            case .failed: "Could not start the selected camera."
            case .running: ""
            }
        }
    }

    @Published private(set) var devices: [AVCaptureDevice] = []
    @Published private(set) var state: State = .starting
    @Published var selectedID = ""
    let capture = CameraCapture()
    private var isOpen = false
    private var request: UUID?
    private var runningID: String?

    func open() {
        isOpen = true
        refresh()
    }

    func close() {
        isOpen = false
        request = nil
        runningID = nil
        state = .starting
        capture.stop()
    }

    func refresh() {
        guard isOpen else { return }
        let devices = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external],
            mediaType: .video,
            position: .unspecified
        ).devices
        self.devices = devices
        if selectedID.isEmpty, let first = devices.first {
            selectedID = first.uniqueID
        }
        let selected = devices.first { $0.uniqueID == selectedID }
        if selected?.uniqueID == runningID, state == .running { return }

        let request = UUID()
        self.request = request
        runningID = nil
        capture.stop()

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            start(selected, request: request)
        case .notDetermined:
            state = .starting
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                guard self.request == request else { return }
                if granted {
                    refresh()
                } else {
                    state = .denied
                }
            }
        default:
            state = .denied
        }
    }

    private func start(_ device: AVCaptureDevice?, request: UUID) {
        guard let device else {
            state = .unavailable
            return
        }
        state = .starting
        capture.start(device) { [weak self] success in
            guard let self, self.request == request else { return }
            self.runningID = success ? device.uniqueID : nil
            self.state = success ? .running : .failed
        }
    }
}

private struct PreviewSurface: NSViewRepresentable {
    let frames: CameraCapture

    func makeCoordinator() -> Renderer { Renderer(frames: frames) }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: context.coordinator.device)
        view.framebufferOnly = false
        view.preferredFramesPerSecond = 30
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ view: MTKView, context: Context) {}

    static func dismantleNSView(_ view: MTKView, coordinator: Renderer) {
        view.isPaused = true
        view.delegate = nil
    }

    final class Renderer: NSObject, MTKViewDelegate {
        let device = MTLCreateSystemDefaultDevice()
        private let frames: CameraCapture
        private lazy var commandQueue = device?.makeCommandQueue()
        private lazy var imageContext = device.map { CIContext(mtlDevice: $0) }

        init(frames: CameraCapture) { self.frames = frames }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let frame = frames.image(at: CACurrentMediaTime()),
                  let drawable = view.currentDrawable,
                  let commandBuffer = commandQueue?.makeCommandBuffer(),
                  let imageContext else { return }
            let image = frame.oriented(.upMirrored)
            let width = CGFloat(drawable.texture.width)
            let height = CGFloat(drawable.texture.height)
            let scale = max(width / image.extent.width, height / image.extent.height)
            let scaled = image.transformed(by: .init(scaleX: scale, y: scale))
            let centered = scaled.transformed(by: .init(
                translationX: (width - scaled.extent.width) / 2 - scaled.extent.minX,
                y: (height - scaled.extent.height) / 2 - scaled.extent.minY
            ))
            imageContext.render(
                centered,
                to: drawable.texture,
                commandBuffer: commandBuffer,
                bounds: CGRect(x: 0, y: 0, width: width, height: height),
                colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!
            )
            commandBuffer.present(drawable)
            commandBuffer.commit()
        }
    }
}
