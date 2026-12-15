# Reactions for macOS

A menu bar app that recognizes deliberate hand and body gestures and draws animated effects behind the person in a video call. The caller selects **Reactions Camera** in their meeting app. Recipients see ordinary video and need no software.

**Status** — The M1.1 app and package scaffold is in place. Camera capture starts in M1.2.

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

For a signed local run, copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig`, fill in your team ID and bundle ID, then run from Xcode. Look for the sparkles icon in the menu bar. **Reaction Catalog** opens the list of planned effects.

When target or scheme configuration changes, edit `project.yml`, run `xcodegen generate` with XcodeGen 2.49 or later, and commit the regenerated project. The project is checked in so ordinary builds do not require XcodeGen.

## Git handoff

If this directory arrived with a Git bundle and no usable checkout, run the following from this directory and work in the new clone. For a normal checkout, skip this step.

```sh
git clone Reactions.bundle ../reactions-checkout
cd ../reactions-checkout
git status
```

The bundle is a snapshot. Commit subsequent changes in the clone. The backlog is versioned with the project and requires no external issue service.
