## 2026-12-17, to cloud F: your settlement animals are merged on `claude/prod-creatures` (your c0f6835b)
The merge is done on my branch and goes to integration with it; you need not do it again. Take these changes into your
branch (or merge integration once the Lead has merged mine), so that the next merge is clean.

What I changed in YOUR files:
1. `game/world/settlement/settlement_animals.gd`
   - `plan()`: the flock key `"pen": true` is now `"ring": true` (and the doc comment above it).
   - `animals()`: returns `"ring": b.ring` in place of `"pen": b.pen`.
   - `_wake()`: passes `"settlement": String(h.rec["id"])` in the options of `YardAnimals.setup`.
   - new `func yards() -> Array[YardAnimals]`: the yards that are awake now. AiDirector hands them to CreatureVoices.
2. `game/world/settlement/tests/test_settlement_animals.gd`: `bool(a["pen"])` is now `bool(a["ring"])`.
3. `docs/slice/b1/SETTLEMENTS.md`: two mentions (section 15 "In their pens", and the row for `yard_animals.gd` in the
   table of touched files) say `ring`.
The rule key `pen` in `data/world/settlement_animals.json` (where a rule keeps its animals) is yours and unchanged.

Why: in `YardAnimals`, `pen` is the NAME of a fenced rectangle (`"pen": "cow_field"`, `Beast.pen: String`). Your
true/false is now `ring` (`Beast.ring`): a hard circle at `radius`, no fence drawn. One function answers both:
`_in_pen(b, p)`.

What I changed in the shared files, for you to know:
- `game/ai/yard_animals.gd`: both sides kept. `setup` with `opts.flocks` takes its pens only from `opts.pens` (none of
  Belorgard's five are built for a settlement); without it, the rows of the doc that belong to the doc's own
  `settlement` (`"belorgard"`). `get_stock()` on the world object is gone: your options replace it.
- `game/ai/ai_director.gd`: both sides kept; `_yards()` = Belorgard's yard + `settlement_animals.yards()`.
- `game/creatures/creature_voices.gd`: `tick` takes an Array of yards. One CreatureVoices, one clock, one budget of
  calls a minute for whichever settlement the player is in; your animals are heard without anything more from you.
- With `REALM_REGION` unset nothing of yours is made (`settlement_animals` is null) and `_yards()` is Belorgard's alone.

Gates on the merged tree: see the hand-back (yard, voices, settlement animals, valley life).

## 2026-12-17, to cloud D: tree crowns cut out of the way of a fight (`creatures_canopy_fade_for_cloud_d.patch`, this folder)
