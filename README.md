# Reactions for macOS

A menu bar app that recognizes deliberate hand and body gestures and draws animated effects behind the person in a video call. The caller selects **Reactions Camera** in their meeting app. Recipients see ordinary video and need no software.

**Status** — The prototype builds. Local preview, three gesture rules, and the 720p virtual camera are implemented. Live camera and call validation are pending.

## Start here

1. Read the [implementation plan](docs/IMPLEMENTATION.md) and [reaction catalog](docs/REACTIONS.md).
2. Pick the first unblocked item in the [backlog](TASKS.md). Begin with M1 on a physical Apple silicon Mac. Build the smallest preview before investing in artwork.
3. Record observations in the [validation log](docs/VALIDATION.md). Keep task IDs in commits and update the tracker with evidence when closing work.

The first release targets macOS 14+ on Apple silicon. Built-in Mac cameras come first, followed by Studio Display. Native reaction coexistence is an open experiment. No account, server, microphone access, or recording is needed.

## Build and test

Use Xcode 15 or newer on an Apple silicon Mac. Open the checked-in `Reactions.xcodeproj` and select the shared **Reactions** scheme, or run these commands from the repository root.

```sh
xcodebuild -project Reactions.xcodeproj -scheme Reactions \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath DerivedData \
  CODE_SIGNING_ALLOWED=NO clean build
swift test --package-path Packages/ReactionCore --scratch-path .build/reaction-core
```

The Xcode project links the shared sources as a static library. SwiftPM uses the same sources for standalone testing.

## Try the prototype

1. Open the **Reactions** scheme in Xcode. For a signed build, copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` and set your Apple Developer team ID and a unique base bundle ID. Xcode derives the extension ID by appending `.camera`.
2. Run the app and choose **Camera Preview** from the sparkles menu. Grant camera access, select your webcam, and try **Try a Reaction** to test compositing. Hold an OK sign, raised fist, or crossed forearms for about 0.6 seconds to test recognition.
3. To test in a call, use an app and extension signed by the same team. Copy the built app to `/Applications`, open it from there, and choose **Enable Reactions Camera**. Follow the system approval prompt if one appears.
4. Close **Camera Preview** to release its capture session. Select **Reactions Camera** in the call app and allow camera access if prompted. The extension independently prefers the built-in camera, then an external physical camera. Manual playback currently belongs to the local preview. The extension reacts to gestures.
5. If the call app shows a black picture or cannot find Reactions Camera, close it and run `swift scripts/probe-camera.swift` from Terminal. The probe checks that the extension is discoverable and delivers visible frames with increasing timestamps. Use `log show --last 5m --predicate 'subsystem == "com.reactions.camera"' --info` to inspect camera access and capture errors.
6. Check the remote participant's video for all three effects and record the result in the [validation log](docs/VALIDATION.md). Test with the call app's background replacement off first. Apple reaction coexistence is still unverified.

When target or scheme configuration changes, edit `project.yml`, run `xcodegen generate` with XcodeGen 2.49 or later, and commit the regenerated project. The project is checked in so ordinary builds do not require XcodeGen.

## Git handoff

If this directory arrived with a Git bundle and no usable checkout, run the following from this directory and work in the new clone. For a normal checkout, skip this step.

```sh
git clone Reactions.bundle ../reactions-checkout
cd ../reactions-checkout
git status
```

The bundle is a snapshot. Commit subsequent changes in the clone. The backlog is versioned with the project and requires no external issue service.
