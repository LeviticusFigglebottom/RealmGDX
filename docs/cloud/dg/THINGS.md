# DG: what a quarter works at

Twenty-four things, on CT's list (`docs/cloud/ct/BUILDINGS.md` section 7, `wants` in `lands/quarters.json`) and the lead's order of 25 December for number 4. All in
`game/world/structures/quarter_things.gd` (`QuarterThings`), on the contract of [HOUSES.md](HOUSES.md): ids in `CultureForms.THING_SIZES`, made by `CultureForms.grow`, half their ground in `settlement_rules.json` `bodies`
(measured from the middle, the largest of eight seeds). **Nothing lays them yet:** that is `quarters.json` (CT) and the planner (worldgen).

![saw yard, landing, farmyard, forges, posting yard](things_1.jpg)

![mill, forges, cloth, market, orchard](things_2.jpg)

![the great pens](things_3.jpg)

![the smaller nine](things_4.jpg)

*Drawn from the voxels by `tools/form_sheet.py`: no engine, no game light. **NOT GPU-verified.** The grey figures are 1.8 m high and stand at the places of work.*

| Thing | Quarter | Known from the road by | Who works at it (`meta.works`), a proposal for the hours | By night |
|---|---|---|---|---|
| `saw_pit` | saw yard | a trunk a man high on trestles, a long saw through it | `saw_above` (by the ladder), `saw_below`: 7 to 12, 13 to 17, always both or none | lantern |
| `board_shed` | saw yard | boards stacked in bays, one bay open | `stack` 8 to 16; `tally` when a cart loads | lantern |
| `ferry_stage` | landing | a flat boat on its rope, a bell under a little roof | `ferry` 6 to 19; `bell` whoever wants over; `wait` passengers | lantern |
| `smokehouse` | landing | a narrow tall hut with a black louvre | `hang` 6 to 8 and 16 to 18; `rail` in the morning, when the boats are in | fire within, lantern |
| `goose_house` | farmyard | a low house with small doors, a basin, a hurdle round it | `feed` 6 and 17; `eggs` 8. Beasts: goose | lantern at the gate |
| `midden` | farmyard | three low walls and what is in them | `fork` 7 to 8 | none, nobody goes there |
| `shoeing_frame` | forges, posting yard | four posts with a band between | `shoe` with `hold`, when a horse is in it; `anvil` 8 to 17 | coals, lantern |
| `slag_heap` | forges | a black hill with a red vein | `tip` at the end of a melt; `break` 9 to 12 | the last run glows |
| `road_bar` | posting yard | a painted bar over the road, a hut | `bar`, `sit`: somebody always, from dusk one man | lantern; **down** with `ctx.shut` |
| `sack_hoist` | mill, stores | a loft on legs, a sack in the air | `load`, `wait` with the carts, 8 to 16 | lantern |
| `dye_vats` | cloth, the works | vats in three colours, cloth behind, a coloured gutter | `stir` twice 8 to 16; `hang` 11 and 16 | two fires, lantern |
| `shearing_floor` | cloth | an awning over boards, a tall wool sack in its frame | `shear` twice and `tread`, in early summer; else empty. Beasts: sheep | lantern |
| `weigh_house` | market | a hipped roof on four posts, the great scales under it | `clerk` in market hours; `weigh`, `measure` who buys and sells | lantern |
| `great_pens` | pens | four pens of rails about one lane, a ramp | `bid`, `drive`, `load` on market days. Beasts: cattle, one to four pens | lantern at the lane |
| `fruit_press` | orchard | a wooden screw, a stone in a round trough | `press`, `mill` in autumn; else empty | lantern |

**The smaller nine**, CT's list of 17:56 UTC:

| Thing | Quarter | What it is | Places (`meta.works`) | By night |
|---|---|---|---|---|
| `long_table` | the heart, the inns | one or two long tables outdoors, benches and stools, mugs and a loaf | `sit`: from the day's end to the last guest | lantern |
| `candle_stand` | pilgrims' close | candles in tiers under a small roof, a box for the coin | `light`, `give`: when pilgrims come | the candles |
| `stockade_gate` | the post | a gate in a stockade, a walk over it, spears in a rack; a loaded cart goes through | `gate` by day, `watch` (by a ladder) day and night | lantern |
| `stall_posts` | market green | the bare posts of the stalls, some with a rail and its rolled cloth; **for the days without a market**, the stalls stand there on the seventh | `wait` | none |
| `first_stone` | the old town | a worn stone in rings of old setts, limed marks up its face | `touch` | a light in a box |
| `yard_gate` | farmyard, noble houses, temple close | 7.4 m of wall with its gate, by wealth: hurdle, dry stone, plaster under tiles, laid stone and iron | `gate` | lantern |
| `rag_shelter` | the low quarter | poles, patched cloth, straw to lie on, a pot | `cook` at evening, `sit` | the coals |
| `bout_ring` | the games | a roped ring, two or three rows of benches in steps | `bout`, `call`; `keeps` says how much room the bout has | four lanterns |
| `lamp_string` | the foreigners' quarter | paper lamps over the way between two painted masts; a loaded cart goes under | `light` at dusk | ten lamps and more |

## For whoever lays them
- **Front to +Z.** They bring no ground of their own, only floors that are for something: the land's cover goes on under them.
- **Falling ground:** each stands 0.6 m into the ground. Where it falls more, `ctx.foot` (0 to 40 voxels of 1/16 m) takes everything that stands further down; nothing above moves, `meta.y0` says where the ground line is.
  The thing itself stays level: it is for ground that falls by up to 2.5 m under it, not for a hillside it should follow.
- **`ferry_stage`** is laid like the jetty: its front is the land's end, its ground line the water's. The far post is the other bank's; the rope is as long as the boat needs, not as the river is wide.
- **`road_bar`:** the way through its middle is 2.6 m wide and free to 2.7 m; the bar and the hut stand beside it. Laid across a road, along x.
- **Places:** `CultureForms.places(meta)` gives `{what, at, look}` in metres of the prefab's own space, `at` on what he stands on. `meta.keeps` is `[species, x, z, radius]` in voxels, free ground.
- **By the seed:** which hand it lies to, how much lies about, what is roofed, how far the work has got. By wealth: thatch, shingle, tile; clay, logs, stone, brick.

## Looked at first, and not made again
- **A winch over the pit's mouth:** the mine head has its headframe, `spoil_heap` its hoist with the windlass.
- **A saw frame** stands inside the sawmill's own body in most lands. The saw pit is the open one, for a yard whose sawmill runs by water or that has none; beside the other it says the same thing twice.
- Log pile, plank stack, woodpile, net poles, drying rack, mill stones, forge yard, trough and rail are the dressing's and CT's. A small pair of scales for a square is CT's (`town_scales`); the weigh house is the building.
- `game/world/maritime` draws a rope ferry too, but only the poster tools use it: no settlement can ask for it.

- **For CT:** a rack of spears and straw men stand in the dressing's `training_yard`; the loading ramp is part of `great_pens`, the loading beam is `sack_hoist` (stores too), the coloured drain is before `dye_vats`.
  Left to others: trees in rows (nature), white dust, chips and shavings on the ground (the ground's cover), a gate court (the castle's own body).

## Proofs
`test_quarter_things` 147 of 147, every row with a planted fault: the same twice and nothing afloat; the rules know its ground; on eight seeds and four purses a man fits at every place of work, walks to it from the front and has
his work in reach, it is lit, beasts have room; eight seeds give four and more different ones, the other hand not counted; on ground that falls 2.5 m nothing hangs; a loaded cart passes the bar by day and not by night, and goes through the stockade's gate and under the lamps; no two alike from the front.

`test_quarter_things_walk` 24 of 24 on two seeds: the player's own body walks from the front to every place of work and out again, against the real collision (the sawyer's stand on the trunk and the watch over the gate are left out: ladders); a hurdle across the front is caught.
It found two places too narrow, by the anvil and at the clerk's desk; both are wider now.

## Not proved, or not there
- No picture from the game, day or night; none has been laid in a hamlet; no frame time.
- Nobody works at them yet: N and FC have the places and the proposal above. The saw, the sack and the bar do not move.
- `ctx.shut` has no caller yet: whoever lays the bar changes the piece at dusk.
