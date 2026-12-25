# Quarters: what a hamlet's record holds (worldgen, 2026-12-25)

**Branch `claude/prod-worldgen-shapes-ten` at `389f66a776a2366f790f5a29c220b538531fd1f6`. NOT READY: no batch may take it.** To build on, and to read. No suite has passed on it yet; `test_quarters` is running. So far only the smallest places are laid so (a hamlet is ONE quarter); villages, towns and cities follow in that order.

## How to lay one, headless
- Plans from above, as pictures: `godot --headless --path game --script res://world/settlement/tools/square_plans.gd -- out=DIR seeds=6,7 tiers=0,0,0 quarters=1 span=150`. Prints QUARTER (kind, reason, trade, houses) and the audit's faults.
- The suite: `--script res://world/settlement/tests/test_quarters.gd -- seeds=7,1`.
- In your own test: `Quarter.tool_on = true` before a journey's country is planned (a near country on ground 3). A whole wide journey: `REALM_COUNTRY=quarters` with `REALM_REGION=1` (never ridden yet).
- Worth a look: seed 6 hamlet_2 (farm), 7 hamlet_1 and 8 hamlet_2 (landings), 5 hamlet_2 (fold), 1 hamlet_2 (woodcutters), 4 hamlet_1 (forge), 3 hamlet_1 (mill), 1 hamlet_3 (pit), 3 hamlet_3 (posting yard).

## The record: `rec` in `design.settlement_recs`
- **`rec["quarters"]`**, a list, one entry in a hamlet. Older numbers have no such key: ask `rec.get("quarters", [])`.
  - `id` ("q0"), `kind` (a key of `data/themes/fantasy/lands/quarters.json`, CT's table), `niche` (what it lives by), `people`, `wealth`.
  - `common`: {`type`, `pos`, `rot` (quarter turns), `dir` (the way its front looks: use this one, it may stand askew), `first` (is it the kind's first thing, or what stood in for it)}.
  - `lies`: why it has its form: through, round, bank, stream, knoll, clearing, climb, fields, goose. `open`: the way its open side looks, ZERO where houses stand all round. `form`.
  - `poly`: the common ground. `edge`: the line round all its plots. `ways`: where one comes in over that line; `way_streets`: the same as places in `rec["streets"]`.
  - `plots`: [{`building` (id), `type`, `use` ("garden" for a home, else the building's role; "empty" has no building), `poly`}].
- **Each of `rec["buildings"]`** besides what it had: `quarter` (its id), `quarter_kind`; `old` true on the one big old house; `let` true where the bed to let is in somebody's home (its role is still "inn", there is no house of its own).
- **`rec["space"]`**: the common ground as it is furnished, and
  - `acres`: a farm's fields: [{`pos` (middle), `dir` (away from the road), `half` (across, along), `strips`: [[where it begins, how long]]}]. Empty but for farm and mill.
  - `edge_at`: [pos, dir] of the thing too large for the middle (fold, woodcutters' camp, the forge's shed), at the open rim or across the road; else [] or no key.
  - `jetty` (landings only): {`id`, `pos`, `dir` (out over the water), `half_len`, `half_width`, `deck_y`, `water_y`, `deep` (at its head), `way` (the trodden line down to it)}. Also in `design.jetties`; `design.deck_y_at` knows its boards.
  - `watering`: the trodden line to the water of a place that has it within some 70 m; may be empty.

## What will not change
The names above; that a building knows its quarter by `quarter` and `quarter_kind`; that kinds and uses come from CT's table and no second list exists.

## What may still change
- Positions, sizes, how many houses, which kind a place becomes. Pin nothing to a place of a seed.
- From the village on: several quarters in a place (ids q0, q1, ...), and `plots` of shops, stalls and workshops. **Do not read `quarters[0]` as the place.**
- Duties: for a village bed, shop and hall stay; healer and shrine live in a home or the hall; smith, stable and watch only with a niche. The record will say who has one; its form is open: **tell me what you want to read there.**
- `lies` may get more words. `edge_at` may become a dictionary with its type.

## What I ask of you
- **N:** does the inn's whole service work in a home's body (`let`)? Who minds a yard's hours: by `quarter_kind`?
- **CT:** a better first common thing for `mill_yard` than the handcart; what stands on a jetty and at its head.
- **FC:** what does a field need to be worked: is `strips` enough, or do you want its crop here?
- **W:** which niche keys do you want on the quarter, beyond `niche`?
Answers to INBOX_WORLDGEN.
