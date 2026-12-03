# Shuttle

Shuttle is a private diary for people who file a day as a pass on a string. You shed a caption to open today, then pass an optional photo or voice note so the day seats on one timeline. The year reads as cloth, not a feed. There is no account. Photos, voice, and captions stay on the device.

## Architecture

The diary is a shed fold with three phases: Closed, Open, and Passed. `ShedFoldReducer` replays an ordered list of immutable marks (`ShedMark` as a shed, `PassMark`, `SlackMark`, `SnarlMark`, `DriftMark`). Shed while Closed appends a shed and opens the day. Pass while Open seats media, credits that day's warp count, and returns the fold to Closed. Shed while Open appends a snarl and is refused. Pass while Closed appends a slack and does not advance. Peel drops the latest pass and reopens today only when no other pass remains. An open shed that crosses midnight gets one drift mark. This suits a diary because the legal next tap is always a fact about the thread, not a flag hidden in the view.

The hub keeps a UIKit dynamics rail beside that thread. Cloth, the log, the gallery, on this day, and settings open from the hub. They do not replace it.

## Shed, then pass

On a simulator the seed leaves today open, so Pass is live on the first frame. Passing writes a seated bead, bumps the warp chip, and adds a cell on the year cloth. On this day lists seated passes from earlier years that share today's month and day. Peel takes back the last pass if you filed too soon.

## Art

Risograph print illustration with crisp halftone grain, misaligned soy-ink registration edges, geometric weaving loom diagrams, technical shuttle and warp-thread linework, stark high-contrast studio plates, and die-cut transparent-background subject cutouts.

Each asset used that base, then:

- `shu_Onboarding1`: a person or object that is this product in one glance. A solid shuttle and warp.
- `shu_Onboarding2`: the primary action, mid-gesture. A hand sliding the shuttle through the warp.
- `shu_Onboarding3`: a later moment when the product has accumulated meaning. A folded year cloth.
- `shu_EmptyHome`: a solid closed crate with folded cloth, waiting to be used.
- `shu_TwistHero`: an emblem of the shed-then-pass feature. Shuttle locked into a weft knot.
- `shu_BareLoomCutout`: an open geometric shuttle and slack warp threads, solid silhouette, no frame.
- `shu_WarpSealCutout`: a woven weft knot and calibrated tension weight, no text.

## How this differs

Other thread journals knot, tie, clip, or write a set. Shuttle's verb is pass-the-shed. The home surface is a dynamics rail, not a masonry board or a plain list. The look is a high-contrast studio tray: black field, spectral type, one accent, ghost controls, 32pt primary surfaces and 16pt chips.

## Build

```bash
cd apps/Shuttle
xcodegen generate
xcodebuild -scheme Shuttle -destination 'generic/platform=iOS' build
```
