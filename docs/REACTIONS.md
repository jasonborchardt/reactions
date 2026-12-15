# Reaction catalog

All custom entries are proposed. Check off each after recognition, manual playback, occlusion and false-trigger tests pass. Keep gesture IDs independent of effect IDs so users can remap them. Give each effect a duration, intensity range, reduced-motion variant and foreground/background layer specification.

## Native gestures to reserve during coexistence testing

| Gesture | System effect |
| --- | --- |
| Both hands forming a heart | Hearts |
| One thumb up | Like |
| One thumb down | Dislike |
| Two thumbs up | Fireworks |
| Two thumbs down | Rain |
| One peace sign | Balloons |
| Two peace signs | Confetti |
| Two horns signs | Lasers |

## M2 initial set

- [ ] R01 OK sign — Perfect. Golden sparkles and rays behind the shoulders.
- [ ] R02 Raised fist — Power Up. Dim the room, arc electricity behind the silhouette, add rim light and sparse foreground sparks, then fade back.
- [ ] R03 Crossed forearms — Denied. A large red X expands behind the torso.

## M5 additional gestures

- [ ] R04 Hang loose — Paradise. Sunset and rolling waves.
- [ ] R05 Two raised open palms — Celebration. Stadium lights and streamers.
- [ ] R06 Crossed fingers — Good Luck. Floating four-leaf clovers.
- [ ] R07 Finger to lips — Silence. A zipper closes across the background.
- [ ] R08 Salute — Mission Accomplished. Dramatic flyover.
- [ ] R09 Palms together — Heavenly. Clouds part to reveal light shafts.
- [ ] R10 Shrug — Confusion. Floating question marks.
- [ ] R11 One-hand finger heart — Love. Neon hearts and butterflies.
- [ ] R12 Wave — Hello. Animated greeting.
- [ ] R13 Hands bursting outward from head — Mind Blown. Expanding shockwave.
- [ ] R14 Point sideways — Look Here. Directional arrows aligned with outgoing video.
- [ ] R15 Spread hands apart — Reveal. Curtains open behind the subject.

For R07 and R08, evaluate face landmarks to anchor hand position. R06 and R11 may need a trained classifier or may be unreliable at webcam distance. R12, R13 and R15 require motion history. Test R05 against R10 and R14 against drawing mode.

## M5 air drawing

- [ ] D01 Circle — glowing portal
- [ ] D02 Star — shooting stars
- [ ] D03 Lightning bolt — thunderstorm
- [ ] D04 Heart — heart-shaped particle burst
- [ ] D05 Checkmark — green approval check
- [ ] D06 X — rejection mark, with explicit two-stroke support
- [ ] D07 Spiral — swirling galaxy
