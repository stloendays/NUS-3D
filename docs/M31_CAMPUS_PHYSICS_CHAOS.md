# M31 — Campus Physics Chaos

## Player-facing loop

Four lightweight campus props are placed around the Town Green starting area: a football, a wheelie bin, a plastic chair and a beach ball.

Press **G** while outdoors and on foot to kick the nearest prop in front of you. The object receives a central impulse and a little random spin, then rolls, tumbles and collides using Godot's real rigid-body physics.

When a fast-moving prop passes close to an ambient student, the campus-life message system delivers a deadpan reaction.

Example:
- “You launched the Football! Campus Recreation is reviewing this sport.”
- “Wheelie bin collision! Nearby students have decided they saw nothing.”

## Implementation

- Four procedural Godot `RigidBody3D` props with built-in meshes and simple box/sphere collision shapes.
- Distinct mass, friction, bounce, linear damping and angular damping.
- One nearest-object interaction query, a 4.8 m range and a short action cooldown.
- G action is disabled indoors, on the shuttle, while cycling or when player movement is locked.
- No new input mapping resource, external asset, downloaded model, network API, account field, currency, inventory or save schema.
- Existing NPCs remain visual campus pedestrians; proximity reactions use the existing campus message system.

## Design references

- [Goat Simulator](https://store.steampowered.com/app/265930/): low-stakes object chaos and slapstick.
- [Untitled Goose Game](https://store.steampowered.com/app/837470/): simple environmental mischief.
- Original low-poly props and original campus-specific comedy copy.

## Validation

`campus_physics_chaos_smoke_test.gd` checks prop count, rigid-body/collider setup, HUD control, distance gating, G impulse, cooldown, indoor gating and coexistence with the M30 pigeon and coin services.

A separate Xvfb-backed Godot renderer captures the four props before and after a kick. CI runs M31, M30, M29 and M28 regression tests and uploads both screenshots.
