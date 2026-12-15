import SwiftUI
import SystemExtensions

final class CameraInstallation: NSObject, ObservableObject, OSSystemExtensionRequestDelegate {
    @Published private(set) var status: String?
    @Published private(set) var busy = false

    func activate() {
        guard !busy else { return }
        guard let bundleID = Bundle.main.bundleIdentifier else {
            status = "Camera extension needs an installed app bundle."
            return
        }
        busy = true
        status = "Activating Reactions Camera…"
        let request = OSSystemExtensionRequest.activationRequest(
            forExtensionWithIdentifier: bundleID + ".camera",
            queue: .main
        )
        request.delegate = self
        OSSystemExtensionManager.shared.submitRequest(request)
    }

    func requestNeedsUserApproval(_ request: OSSystemExtensionRequest) {
        status = "Approve Reactions Camera in System Settings."
    }

    func request(_ request: OSSystemExtensionRequest, didFinishWithResult result: OSSystemExtensionRequest.Result) {
        busy = false
        status = result == .completed ? "Reactions Camera is ready to select." : "Restart macOS to finish activation."
    }

    func request(_ request: OSSystemExtensionRequest, didFailWithError error: Error) {
        busy = false
        status = "Camera activation failed. \(error.localizedDescription)"
    }

    func request(
        _ request: OSSystemExtensionRequest,
        actionForReplacingExtension existing: OSSystemExtensionProperties,
        withExtension replacement: OSSystemExtensionProperties
    ) -> OSSystemExtensionRequest.ReplacementAction {
        .replace
    }
}
