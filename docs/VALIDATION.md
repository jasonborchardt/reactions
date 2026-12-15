# Validation log

No camera hardware runs yet. Record date, commit, Mac model, chip, macOS build, camera, active format, app or browser version, settings and observed result per run. Use pass, fail, blocked or untested. Record only aggregate measurements and written observations.

## Native coexistence and client matrix

Run on a built-in Mac camera first. Repeat with Studio Display when available. Disable meeting-app background effects for baseline, then enable blur or replacement to check whether it hides our animation. Compare physical capture, virtual output and the remote participant's view. Check native gestures both enabled and disabled. Note which app owns the macOS Video menu and any duplicates.

| Surface | Camera selectable | Native effects | R01–03 visible | Notes |
| --- | --- | --- | --- | --- |
| Physical input pixel buffers | — | Untested | — | M1.3 |
| Virtual camera preview | Untested | Untested | Untested | |
| FaceTime | Untested | Untested | Untested | |
| Zoom | Untested | Untested | Untested | |
| Microsoft Teams | Untested | Untested | Untested | |
| Google Meet in Safari | Untested | Untested | Untested | |
| Google Meet in Chrome | Untested | Untested | Untested | |
| Discord | Untested | Untested | Untested | |

## Proposed acceptance checks

- Per gesture, attempt 20 deliberate holds across different distances, lighting and participants. Aim for at least 18 correct activations, zero repeats on sustained holds and zero accidental activations in a 15-minute ordinary conversation sample. Report actual counts and conditions. Include typing, pointing, adjusting glasses and another person entering frame.
- Exercise interrupted holds, jitter, missing joints, rapid release and return, overlapping native gestures and manual commands during cooldown. Verify by synthetic sequences and live use.
- Move hands through hair and across the face. Check for mask lag, edge halos, cropping and unwanted foreground spill. With missing segmentation, verify clean pass-through.
- Compare 10 minutes each of pass-through and repeated effects at the same format. Record delivered fps, drops, analysis rate, p50 and p95 latency, CPU, GPU, memory trend and thermal state. Compare against the plan's targets. Report capture-to-publication time separately from the added cost over baseline.
- Deny and restore access, stop the camera, unplug, sleep and wake, connect two clients, quit the menu app and close the final client. Confirm no stale personal frames, no loopback, no persistent camera use and no stored frames or landmarks.

## Run history

Append one entry per run with task IDs, environment, procedure, expected result, observations, pass/fail and next action. Link follow-up tasks for failures.

### M1.1 scaffold

- Environment — Apple silicon, macOS 27.2.1 (26B131), Xcode 27.2 (27B52), targeting macOS 14.
- Passed — SwiftPM built ReactionCore and ran its XCTest with zero failures. The managed session required a workspace-local module and manifest cache and `--disable-sandbox` to avoid launching a nested SwiftPM sandbox.
- Passed — `swiftc` compiled ReactionCore and linked the SwiftUI app source into an arm64 executable targeting macOS 14. The generated Xcode project passed `plutil -lint`.
- Blocked — `xcodebuild clean build` stopped during local package manifest loading because the session cannot write Xcode's SwiftPM user cache. Run the README build and launch the app on a Mac session with normal Xcode cache access.

### Prototype build and tests

- Passed — Shared Xcode scheme clean-built the unsigned arm64 app and embedded camera extension. The app links the same ReactionCore sources as the Swift package. Native Xcode linking avoids the package manifest cache restriction in this session.
- Passed — Three package tests covered saved effect IDs, a gap in gesture evidence, and release behavior after a tracking dropout. The pixel-level compositor test skipped because Metal is unavailable in the session.
- Blocked — The managed shell discovered zero AVFoundation camera inputs, and no valid code signing identities were available. Signed system extension activation, actual gesture recognition, segmentation timing, Apple reaction coexistence, and remote delivery remain unverified. Follow the [prototype instructions](../README.md#try-the-prototype) on a camera-equipped Mac.

### Camera delivery probe

- Built a Terminal probe that discovers Reactions Camera through AVFoundation and checks for 30 frames, increasing timestamps and a visible image without saving any pixels. Run it before the call if the meeting app cannot show the feed.
- The managed session exercised the missing-camera result. It discovered zero devices and exited with an explicit error. It still has no valid signing identities, and `systemextensionsctl list` returned an OSSystemExtension error.
- Both capture entry points now exclude virtual cameras. The extension clears reused output buffers to opaque black before rendering and reports physical input failures in the unified log. The signed probe and call still require a camera-equipped Mac.

### Gesture landmark fixtures

- Passed — Synthetic Vision landmark cases exercise the same geometry as the live analyzer. The OK rule rejects a partially folded hand, the raised fist rule rejects a thumbs-up and a hand whose wrist does not match the detected body, and the crossed-forearm rule requires the arms to intersect.
- Package run — Six passed, one skipped for missing Metal, zero failures. The Apple silicon Xcode build passed. Live inference and actual reaction coexistence remain unverified.
