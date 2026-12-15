# Implementation plan

## Product contract

A Mac user approves a camera extension, grants camera access, selects a physical input in the menu bar app, and chooses Reactions Camera in a call. A deliberate gesture plays once. The room stays visible and the subject occludes the effect. Turning reactions off passes through the physical camera while a client is connected. Ending the last stream and closing preview releases the camera. Provide a distinct stop-camera action that sends a neutral slate until resumed.

Use Swift, SwiftUI, and Apple frameworks. Target macOS Sonoma 14+ and Apple silicon initially. Keep all analysis in memory on the Mac. Do not persist or transmit images, masks, or landmarks. Use aggregate timing and event counts for diagnostics. Only the downstream camera client receives the processed stream. Avoid microphone and screen capture permissions.

## Decisions and unknowns

- AVFoundation exposes device-supported reaction types and triggers. No documented registration API was found for adding items to Apple's menu. Own the custom menu and gesture mappings.
- Use a Core Media I/O creative camera extension. Apple demonstrates direct capture of a physical camera from an extension on Ventura and later. This lets a call start without a visible app window. Check extension permissions, Vision and Metal execution, and native effects early. If direct processing fails, prototype app capture and rendering with a CMIO sink feeding the extension source. Document app lifecycle, latency and camera ownership before adopting that fallback.
- Keep a standalone preview for development. OBS Virtual Camera can relay a prototype scene for early visual evaluation if necessary. It adds a dependency and cannot verify our extension's behavior. Per-service integrations would require separate implementations.
- Start with interpretable landmark rules. Train Create ML hand pose or hand action classifiers only where rules fail measured tests. Include negative examples, separate participants across training and evaluation, and ship inference locally via Core ML. No collection from users by default.

## Target layout and boundaries

| Target | Responsibility |
| --- | --- |
| ReactionsApp | MenuBarExtra, onboarding, preview, input picker, settings, manual triggers and extension activation |
| ReactionsCamera | CMIOExtensionProvider, device and source stream, hardware lifecycle, time stamps and client delivery |
| ReactionCore | Shared Swift package for capture adapters, Vision analysis, gesture logic, event scheduling, rendering, catalog and settings schema |
| ReactionCoreTests | Synthetic landmark sequences, clock-driven event tests and deterministic mask and render fixtures |

Create a shared scheme, a checked-in build configuration template with replaceable team and bundle IDs, and documented xcodebuild commands once the targets exist. Keep signing credentials out of Git. Start with the app owning a preview-only capture session. After M3 the extension owns hardware and the app previews the virtual stream. Never open the virtual camera as its own physical input.

## M1 — Prove capture and coexistence

1. Build an AVFoundation preview with AVCaptureSession, AVCaptureDeviceInput, AVCaptureVideoDataOutput and a Metal-backed display. Enumerate physical inputs by stable device ID. Handle denied permission and disconnect. Use a serial capture queue and discard late frames.
2. Compare the preview layer and actual output pixel buffers for a thumbs-up and two peace signs with system gesture reactions enabled and disabled. Inspect format support, availableReactionTypes, canPerformReactionEffects, reactionEffectGesturesEnabled and reactionEffectsInProgress. Try performEffect(for:) only for an available type when supported. Log state transitions without saving images. A menu indicator alone cannot prove effects reach callers.
3. Overlay debug landmarks from VNDetectHumanHandPoseRequest for up to two hands and VNDetectHumanBodyPoseRequest for wrists, elbows and shoulders. Normalize camera orientation once. Keep geometry in unmirrored coordinates and mirror only the local display. Check handedness and aspect-fill cropping.
4. Generate a soft person mask with VNGeneratePersonSegmentationRequest. Start with balanced quality and test fast mode under load. Place a moving stripe behind the subject. Confirm occlusion around fingers and hair.
5. Repeat the native reaction experiment through the extension and on a remote call in M3. If native effects survive, reserve their gestures by default and suppress overlapping custom events when observable. If they do not, document the limitation and scope original equivalents separately. If effects fire twice, isolate which capture stage applies them and test user-controlled settings. Avoid promising control over system toggles.

## M2 — Build a complete local effect

Analyze the latest frame at 10–15 Hz on a separate queue. Keep at most one outstanding analysis job per detector. Video delivery must never wait for gesture detection. Track joints by confidence, normalize distances to palm size or shoulder width, and smooth brief jitter. Pair hands to wrists for body gestures when possible. Reject ambiguous combinations across people. Start with one active subject.

| Gesture | Candidate rule | Effect |
| --- | --- | --- |
| OK | Thumb and index tips close relative to palm width, remaining three fingers extended | Perfect |
| Raised fist | Four fingers curled with knuckles visible and wrist raised above shoulder | Power Up |
| Crossed arms | Wrists on opposite sides of torso with forearm segments intersecting in front of chest | Denied |

Tune thresholds on physical hardware. Use monotonic time. Idle enters candidate on a confident match. Require roughly 600 ms of continuous evidence. Fire once, latch until release, then enforce a configurable cooldown starting at 2 seconds after firing. Reject low confidence, reset stale candidates, and prevent a held gesture from repeating after cooldown. Prefer a specific two-hand rule over its one-hand subset. Route manual, keyboard and recognized events through the same scheduler. Start with one effect at a time and ignore competing automatic events during playback.

Render by compositing the animated background over the original room, then blending the original frame back over it using the person mask. Add optional foreground particles last. Use Core Image with a reusable Metal context, pooled pixel buffers and a monotonic animation clock. Align mask crop, orientation and time with the frame. If a mask is stale or unavailable, pass through clean video. Render only while needed and prewarm segmentation on a candidate. Keep debug overlays local.

## M3 — Deliver to other apps

Use Xcode's Camera Extension template. Embed and sign the extension with the containing app, configure App Sandbox, shared App Group, host system extension installation capability and camera access entitlement and usage text for each capturing target. Activate with OSSystemExtensionRequest from the installed app. Surface approval, refusal, replacement and recovery states. Document signing and installation on a clean Mac.

Publish a stable camera and stream ID. Start at 1280×720 at 30 fps and add 1920×1080 at 30 fps after timing checks. Negotiate formats and preserve frame timing, pixel format and color metadata. Use monotonically increasing presentation timestamps and bounded buffers. Start capture on first consumer and stop on last disconnect. Test two clients, app quit, input removal, sleep and wake. Send a neutral slate if capture fails. Never replay the last personal frame indefinitely.

Store versioned settings in App Group UserDefaults with safe defaults. Prototype a CMIO custom property for live updates and one-shot commands with unique IDs, expiry and acknowledgments. Verify command access and reject malformed values. Do not persist a trigger for replay on startup. Check remote output using the validation matrix before expanding the library.

## M4 — Product and performance

Provide onboarding, preview, camera selection, gesture diagrams, per-gesture assignments, duplicate mapping warnings, global enable, manual controls, shortcuts, sensitivity, hold time, cooldown, intensity and optional launch at login. Show camera activity, current input, native reaction availability when known, and recovery guidance. Provide accessible labels, keyboard navigation and a reduced motion option that avoids flashes.

Measure capture-to-publication delay separately from gesture dwell and network delay. Target steady 1080p30, 10–15 analysis updates per second and under 50 ms added p95 local processing latency. These are proposed goals. Measure against pass-through, including mask startup and sustained load. Reduce particle count, mask resolution or analysis cadence before dropping output resolution. Keep audio on the conferencing app's normal input.

## M5 — Expansion

Use the catalog for follow-up work. For air drawing, require an explicit start pose, track the index tip in normalized coordinates, terminate on release or timeout, resample and scale the stroke, then compare with templates. Preserve orientation where meaningful, reject uncertain matches and test ordinary pointing as a negative. Explore custom models, optional packs and imported local animations only after the core path is verified.

## Primary references

- [System reactions and video effects](https://developer.apple.com/documentation/avfoundation/system-video-effects-and-microphone-modes) and [Apple gestures and hardware support](https://support.apple.com/en-us/105117)
- [WWDC22 creative camera walkthrough](https://developer.apple.com/videos/play/wwdc2022/10022/) and [extension setup](https://developer.apple.com/documentation/coremediaio/creating-a-camera-extension-with-core-media-i-o)
- [Vision hand tracking](https://developer.apple.com/documentation/vision/detecting-hand-poses-with-vision), [body tracking](https://developer.apple.com/documentation/vision/detecting-human-body-poses-in-images), [person masks and blending](https://developer.apple.com/documentation/vision/applying-matte-effects-to-people-in-images-and-video)
- [Create ML](https://developer.apple.com/documentation/createml/) and [OBS Virtual Camera](https://obsproject.com/kb/virtual-camera-guide)
