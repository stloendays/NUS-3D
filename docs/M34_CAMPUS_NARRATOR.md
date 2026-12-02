# M34 — The Campus Narrator

## Scope
M32 and M33 are already occupied by the quality pipeline and runtime inspection.
This scoped gameplay feature stacks on M33 (#109).

Inspired by the deadpan narration and player agency of The Stanley Parable, and
the environmental mischief of Untitled Goose Game and Goat Simulator, the feature
uses original writing and existing procedural assets only. No voice assets or
external AI service.

## How to play
- Successful G kick of a non-chair prop: surprise furniture oral exam. Kick the
  plastic chair, then use Q to speak with a nearby ordinary student. Kicking
  the chair first skips the preparation stage.
- Successful E flock scare: Pigeon Council investigation. Kick any prop, then
  find an ordinary student witness.
- Two distinct comic ending titles, once per scene visit. A witness remembers
  the case when spoken to again after the subtitle has expired.
- Each optional case expires after 90 seconds; retry by initiating another action.
  No currency, persistent achievements, account data, or story NPC affinity
  is modified. No new key mapping; existing successful interactions emit signals.
- The temporary caption card has mouse-ignore controls and is suppressed during
  modal movement locks, indoor/bus/bicycle play or hidden HUD.

## Verification
The focused smoke drives actual E/G handlers and Q conversation, validates both
routes, wrong-prop and story-NPC rejection, indoor gating, witness recall, duplicate
ending rejection, timeout and economy isolation. The visual runner uses the actual
scene and action path, hides unrelated extra CanvasLayers for the review, retains the
main HUD, and captures the case and ending. Existing M28–M31 tests are repeated.

## Known limits
Endings and witness memory are scene-local, not per-account permanent trophies.
There is no additional voiceover; the existing UI sound service plays its reward
chime. Existing E/G overlap with the older exploration tour is inherited; this
PR introduces no new key handlers and does not change those systems. Full legacy
release checks and physical-device visual/performance review remain separate.
