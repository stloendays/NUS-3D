# M29 — Campus Chaos Deck

## Player-facing change

M29 adds a rotating set of absurd campus rumours to the three M28 scheduled micro-events. The player encounters a different comic framing when the same event appears again, with extra punchlines for progress and completion.

The writing draws on three proven comedy-game techniques:

- **Untitled Goose Game:** simple, readable objectives framed by mischievous situations.
- **Goat Simulator:** deliberately ridiculous premises and playful sandbox energy.
- **The Stanley Parable:** deadpan institutional announcements and surreal escalation.

Steam references:
- [Untitled Goose Game](https://store.steampowered.com/app/837470/)
- [Goat Simulator](https://store.steampowered.com/app/265930/)
- [The Stanley Parable](https://store.steampowered.com/app/221910/)

## New rotating copy

| Event | Example rumour |
|---|---|
| Lunch Rush | The Fine Food queue has formed a union; a rice ball has applied for an NUS degree |
| Rain Shelter | An umbrella is pursuing a PhD; the forecast reports rain locally and deadlines everywhere |
| Evening Picnic | Town Green pigeons are holding a board meeting; a sandwich has declared itself the campus mascot |

Progress updates and completion taglines also rotate, including pigeon appeals, honorary canteen-manager titles and mysterious shared documents.

## Gameplay and compatibility

- Existing Q-talk action, event windows, anchors, event progress, HUD status, coin rewards and account-scoped persistence remain unchanged.
- The existing two-distinct-ambient-NPC objective remains the player action.
- No new input mapping, save field, currency, NPC routine, physics body, network dependency or external API.
- Copy is bilingual and follows the selected in-game language.
- Random selection is limited to short text variants; no per-frame work or new assets are introduced.

## Validation

`campus_chaos_smoke_test.gd` instantiates the real main scene and verifies that all three events produce multiple distinct announcements and progress lines, and that completion taglines rotate. The existing M28 event regression remains the reward, schedule, NPC-isolation and persistence contract.

Visual review and Windows GPU performance remain separate manual checks.
