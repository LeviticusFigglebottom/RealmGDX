# Cloud U plan: roads that live, rumours, the map

Base: `origin/claude/cloud-z-all` (`80a2a866`). Lead branch `claude/cloud-u-base`; merged result `claude/cloud-u-all`.

## Parts and branches

| Part | Branch | Owns (new files) |
| --- | --- | --- |
| 1 traffic | `claude/cloud-u-traffic` | `game/world/roadlife/road_life_mix.gd`, `road_parties.gd`, `road_life.gd` (ValleyLife provider `"roadlife"`), `data/surfacing/road_life.json`, `game/tests/roadlife/` |
| 2+3 wayside life and animals | `claude/cloud-u-wayside` | `game/world/wayside/*`, `data/surfacing/wayside_life.json`, `game/tests/wayside/` |
| 4+5 rumours and the map | `claude/cloud-u-rumours` | `game/world/rumours/*`, `game/world/mapknow/*`, `data/surfacing/rumours.json`, `game/tests/rumours/` |
| 6 measured ride | `claude/cloud-u-ride` (lead, on the merge) | `tools/ride/` or `game/tests/ride/` |

Each part writes its own `docs/cloud/u/<PART>.md` (what was built, loop/bounds, knobs, tests, photo list) and its
before/after rows in `docs/cloud/u/REACH_<part>.md`; the lead folds them into `docs/cloud/u/REACH.md`.

## Contracts between parts (duck-typed, through `ValleyLife.of(lv).provider(name)`)

All per player slot (`lv.local_slot`), nothing a singleton. Every call is guarded with `has_method`, so each part
runs alone.

- **`"rumours"` provider (part 4)** offers:
  - `tell(lv, teller: Dictionary) -> Dictionary` where teller = `{kind: "innkeeper"|"traveller"|"guard"|"hunter"|"child"|"pedlar"|"pilgrim"|"courier"|..., id: String (stable per person), pos: Vector3, name: String, from_place: String, to_place: String}`.
    Returns `{}` (nothing to tell) or `{rumour_id, text, line}`: `line` is the spoken sentence; telling it also
    records it for the slot (rumour list, journal, map mark in the teller's words).
  - `hear_event(lv, ev: Dictionary)`: another part reports something the player saw (part 1: a party fled bandits at
    pos; part 2: a hanging at pos) so it can become a rumour others tell.
- **`"mapknow"` (part 5)**: `MapKnowledge.of(lv)` (per slot store, a GameSession subsystem) with
  `reveal(slot, pos: Vector3, radius_m)`, `mark(slot, {id, kind, pos, words, source, truth})`, `confirm(slot, id, outcome)`,
  `note/pin`, `danger(slot, pos, level, tick)`, `snapshot(slot, filters)` for the UI lane.
- **`"roadlife"` provider (part 1)** offers `parties_near(lv, pos, radius_m) -> Array` (abstract parties: `{id, kind, pos, from, to, state}`)
  so part 6 and part 2 can count and avoid overlap; and `danger_on_road(lv, pos) -> float` from what travellers fled.
- **`"wayside"` provider (part 2+3)** offers `features_near(lv, pos, radius_m) -> Array` (`{id, kind, pos}`) and
  `animals_near(lv, pos, radius_m) -> Array`.

## Shared rules

VISION 2.1 for every system: a named mean, a loop back, hard bounds, a knob, each with a planted-fault check. Fun
first, simple by default and deep on request. Placeholder bodies are fine; reuse existing rigs (`CrowdRigFactory`,
`CreatureCrowd`) where they already exist. No pop-in in view: abstract parties become bodies outside a ring the
player cannot see at (or behind a hill / fog), and fade out the same way.
