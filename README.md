# Reactions for macOS

A menu bar app that recognizes deliberate hand and body gestures and draws animated effects behind the person in a video call. The caller selects **Reactions Camera** in their meeting app. Recipients see ordinary video and need no software.

**Status** — Research and planning only. No Xcode project, camera tests, or compatibility claims yet.

## Start here

1. Read the [implementation plan](docs/IMPLEMENTATION.md) and [reaction catalog](docs/REACTIONS.md).
2. Pick the first unblocked item in the [backlog](TASKS.md). Begin with M1 on a physical Apple silicon Mac. Build the smallest preview before investing in artwork.
3. Record observations in the [validation log](docs/VALIDATION.md). Keep task IDs in commits and update the tracker with evidence when closing work.

The first release targets macOS 14+ on Apple silicon. Built-in Mac cameras come first, followed by Studio Display. Native reaction coexistence is an open experiment. No account, server, microphone access, or recording is needed.

## Git handoff

If this directory arrived with a Git bundle and no usable checkout, run the following from this directory and work in the new clone. For a normal checkout, skip this step.

```sh
git clone Reactions.bundle ../reactions-checkout
cd ../reactions-checkout
git status
```

The bundle is a snapshot. Commit subsequent changes in the clone. The backlog is versioned with the project and requires no external issue service.
