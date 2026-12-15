import CoreMediaIO
import Foundation

let camera = try CameraProvider(clientQueue: nil)
CMIOExtensionProvider.startService(provider: camera.provider)
CFRunLoopRun()
