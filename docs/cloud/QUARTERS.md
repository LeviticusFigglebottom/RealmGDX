# Quarters: what a hamlet's record holds (worldgen, 2026-12-25)

**Branch `claude/prod-worldgen-shapes-ten` at `389f66a776a2366f790f5a29c220b538531fd1f6`. NOT READY: no batch may take it.** To build on, and to read. No suite has passed on it yet; `test_quarters` is running. So far only the smallest places are laid so (a hamlet is ONE quarter); villages, towns and cities follow in that order.

## How to lay one, headless
- Plans from above, as pictures: `godot --headless --path game --script res://world/settlement/tools/square_plans.gd -- out=DIR seeds=6,7 tiers=0,0,0 quarters=1 span=150`. Prints QUARTER (kind, reason, trade, houses) and the audit's faults.
- The suite: `--script res://world/settlement/tests/test_quarters.gd -- seeds=7,1`.
- In your own test: `Quarter.tool_on = true` before a journey's country is planned (a near country on ground 3). The country a player gets with a seed is `res://world/settlement/tools/journey_country.gd` `lay(seed, preset)` (from the next sha): the menu itself begins the journey. `RegionDesign.make_plan(seed)` alone is a DEMONSTRATION country with other people and trades; the seeds named below are of that one. A whole wide journey: `REALM_COUNTRY=quarters` with `REALM_REGION=1` (never ridden yet).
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

## Added 2026-12-25 18:50 UTC, decided by the lead: the parts of a whole
What a journey meets first are villages and towns: seed 8's three places (old_empire) have 656, 1096 and 474 souls. By the Chronicle under 150 souls is a hamlet, under 500 a village, under 1500 a town.
- **The souls the Chronicle gives a place are those of its whole parish.** A village is a CORE and one to three OUTLYING HAMLETS of 4 to 8 houses in its own land: the farm by its fields, the woodcutters at the wood's edge, the mill or the landing at the water. Each is one of the quarter kinds above, 80 to 250 m off, on a path that leads there, and bears the village's name ("the mill of ..."). A town has the same round it, thinner, and is itself made of quarters.
- **A village's core:** one common with a reason (a green, a market cross, a well street); its niche from land and trade (market, mill, mining, timber, fishing, posting); inn, chapel or shrine, smith, 2 to 3 shops, the elder's house; a row of houses with yards behind, no empty middle; about 14 to 24 houses by its souls.
- **A hamlet** has 4 to 8 houses by its souls, a rich one 9.
- **Trades come from ground and road:** wood gives woodcutters or charcoal burners, a hill a pit or a quarry, a crossroads a posting yard or a forge, moor a fold, water a landing. That no two are alike only decides between near equals.

What that means for the record, as planned, not built (CORRECTED 19:25 UTC, this replaces the "one record" of 18:50): **each outlying hamlet is a record of its own** in `settlement_recs` and a place of its own in the plan's `hamlets`, with its own `pos`, `radius`, `buildings`, `space`, and
- `of`: the `hamlet_id` of the village it belongs to (absent on a core and on a place that stands alone),
- `settlement_id`: the SAME as the village's: one Chronicle place, one law, one store of facts,
- `population`: its share of the parish; the core's is what remains.

Why: the crowd, the law's reach, the map, the sounds and the beasts all ask "is this point within `radius` of `pos`"; a village whose houses lie 200 m outside its own circle would break every one of them. What to mind: whoever looks a record up by `settlement_id` alone now finds more than one. Take the one without `of` for the village itself.

### What a journey meets, counted (menu's own journeys, near country; houses as laid today, before this)
51 places: old_empire seeds 1 to 8, frontier_colonies 1 to 6, dark_age 1 to 3.
| size by the Chronicle | places | souls | houses today (old_empire only) |
|---|---|---|---|
| hamlet | 6 | 47 to 131 | 12 (one place) |
| village | 29 | 162 to 474 | 26 to 30 |
| town | 13 | 558 to 1727 | 59 to 71 |
| city | 3 | 1688 to 2028 | 133 (one place) |

They lie 490 to 1010 m from home's middle, most of them about 600 m.

Order of building: hamlet (stands, two pictures to come), village with its outlying hamlets, small town.
