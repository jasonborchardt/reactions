# Project tracker

Check a box only when its outcome is demonstrated. Append a commit or validation run reference to completed items. Mark blocked work with the dependency and next experiment. Use the [plan](docs/IMPLEMENTATION.md) for design and the [catalog](docs/REACTIONS.md) for individual effects.

## M1 — Local feasibility

- [x] M1.1 Create app, shared package, test target, scheme and build instructions. Clean build and package tests verified on Apple silicon. [Prototype build evidence](docs/VALIDATION.md#prototype-build-and-tests).
- [ ] M1.2 After M1.1, preview a physical camera. Handle permission denial, unplug and release on close. Implemented. Verify with a physical camera.
- [ ] M1.3 After M1.2, log native reaction behavior on actual output frames with gestures on and off.
- [ ] M1.4 After M1.2, verify two hands and upper body landmarks across mirrored and outgoing views.
- [ ] M1.5 After M1.2, demonstrate a moving stripe behind a person and measure mask cost.

## M2 — Local vertical slice

- [ ] M2.1 After M1.4, implement confidence, hold, release, cooldown and conflict handling. Test with synthetic sequences and an injected clock.
- [ ] M2.2 After M1.5, implement pooled rendering and manual playback. Verify masks, layer order, stale mask fallback and effect completion. Implemented. The render test requires a Metal device.
- [ ] M2.3 After M2.1 and M2.2, connect R01 first, then R02 and R03. Run gesture and negative tests for each. Rules and effects implemented. Live tuning pending.

## M3 — Virtual camera

- [ ] M3.1 After M1.2, build and activate signed CMIO extension. Verify the embedded 720p source in FaceTime. Unsigned packaging verified. Signed activation pending.
- [ ] M3.2 After M3.1, verify physical capture, permission recovery, timestamps, multiple consumers and final release. Capture path implemented. Live verification pending.
- [ ] M3.3 After M3.2 and M1.3, repeat coexistence tests remotely. Record decision on preserving system effects or offering original substitutes.
- [ ] M3.4 After M2.3 and M3.2, integrate shared processing, preview, settings and manual commands. Confirm all three effects on a second device.
- [ ] M3.5 After M3.3 and M3.4, complete the client matrix and document limitations. Verify quit, sleep, unplug, restart and reactivation.

## M4 — Release candidate

- [ ] M4.1 After M3.4, finish menu bar controls, onboarding, accessibility and remapping. Verify persistence, conflicts and keyboard-only operation.
- [ ] M4.2 After M3.4, add 1080p30 and profile on baseline hardware. Record sustained timing, resource use and fallback decisions.
- [ ] M4.3 After M3.5 and M4.1–2, verify signed distribution on a clean Mac, including approval, update, removal and privacy behavior. Publish build instructions and supported configurations in README.

## M5 — Optional follow-up

- [ ] M5.1 Evaluate R04–R15 individually and log confusing gesture pairs.
- [ ] M5.2 Prototype stroke capture and D01–D07. Measure false matches during normal calls.
- [ ] M5.3 Compare difficult rules with Create ML models on held-out participants before selecting a model.
- [ ] M5.4 Evaluate local custom animation imports and downloadable packs with bounded file sizes, format validation and previews.
- [ ] M5.5 If M3.3 reveals missing native reactions, prioritize original equivalents for affected gestures and prevent double triggering.
