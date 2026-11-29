# M30 — Pigeon Mayhem

## Player-facing loop

A five-bird low-poly pigeon flock appears around the player's Town Green starting area. Birds idle, peck, waddle between nearby points and react as a group when the player approaches.

Press **E** outdoors to startle nearby pigeons. The flock launches in different directions, flaps away, then returns to a nearby roost. A short cooldown and a bilingual campus-life message make the interaction readable.

Example response: “You startled 5 pigeons! The Pigeon Council has filed a complaint.”

## Implementation

- Procedural meshes only: body, breast, head, neck patch, eyes, beak, wings, tail and feet.
- Five lightweight Node3D actors; no physics bodies, collision shapes, navigation agents, textures, audio downloads or external APIs.
- Movement is bounded and updated in one controller. Scare action is gated by an 18 m radius, cooldown, and outdoor/on-foot state.
- No currency, inventory, account data, story NPC state or existing player controls are modified.
- New key: **E — Startle nearby pigeons**.

## Design references

- [Untitled Goose Game](https://store.steampowered.com/app/837470/): playful mischief and readable environmental reactions.
- [Goat Simulator](https://store.steampowered.com/app/265930/): low-stakes physics-comedy tone.
- [The Stanley Parable](https://store.steampowered.com/app/221910/): deadpan institutional punchlines.

The feature borrows broad design principles and uses original NUS-3D assets and writing.

## Validation

`pigeon_mayhem_smoke_test.gd` checks flock creation, distance gating, E interaction, cooldown, indoor gating, visible movement and feedback. CI also runs the M29 comedy-copy and M28 campus-event regressions.

The dedicated visual workflow renders genuine Godot viewport screenshots for both the idle flock and the startled flock, then uploads them as a review artifact. Windows GPU performance remains a separate manual check.
