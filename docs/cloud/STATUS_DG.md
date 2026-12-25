# STATUS DG: digging, building, a homestead that becomes a hamlet

## HANDOFF, 25 December, for whoever comes next (seventh session; paused on the owner's word)

### (a) What there is
| Work | Branch and sha | Base | State |
|---|---|---|---|
| **The common ground of a village and a town**: nineteen things, their rules as data with a checker, paving with a reason, CT's clamp | `claude/cloud-dg-commons` 17ad7f2fc1187d8aaca65f79ece8859e93d1a32c | `cloud-dg-forms` | **last gates running for number 4** |
| The same joined with CT's table (`cloud-ct-buildings-ten` 61969ce260) | `claude/cloud-dg-commons-ct` 753a9e9ef8f28e79bcf95c52fd78eb5d0532da15 | the line above | last gates running. **The one to take:** it saves whoever merges a doubled variable (d) |
| Twenty-four things a quarter works at | `claude/cloud-dg-forms` f49f8c94e0a0a62efe067dbea8bb7fdf1f0c2e5a | `cloud-z-batch10` a8d79cee56 | READY for number 4; it is inside both lines above |
| Digging, building, homestead to hamlet, spade, ways, perils, ore | in the trunk's batches (last `claude/cloud-dg-batch10` 74347bf375) | | taken by Z |
| Older branches `cloud-dg-*` | | | all inside the above; nothing waits in them |

Pages (on the branches): `docs/cloud/dg/COMMON_GROUND.md`, `THINGS.md`, `HOUSES.md`; how the lane fits together: `CONTRACT.md`, `BUILD.md`, `EARTH.md`, `HAMLET.md`, `WAYS.md`.
**Nothing of this for tonight's build:** it changes `settlement_rules.json` (part of the world cache's key) and is for number 4. `chronicle/` is untouched.

### (b) What is proved, what is red, what nobody has seen
- (20:50 UTC, the last gates still run; this section is completed before 21:10.) Green so far on both: things 138/138, their walk 19/19, the quarters' things 171/171 and 24/24, rules 31/31.
- **Never run or seen:** any picture from the game or a GPU (the sheets are drawn from the voxels, **NOT GPU-verified**); any of it laid by the planner: the two grounds in `test_common_rules` are laid by hand; the paving in the real field; a frame time; the hours at the places of work.

### (c) Next, in order; and what holds
1. **Worldgen** asks `CommonRules.wants(place)` for a core or a square, lays, and asks `CommonRules.faults(..)` as a row of its audit; `SquarePaving.lay(..)` in place of `MarketPlace.ground`. The numbers in `lands/common_things.json` are my proposal: change them there, not in code.
2. **CT** puts the new things into `quarters.json` (`common`, `wants`): cross or tree, well house and notice post for the heart; clamp for the burners; conduit, arcade, beam and boards for the market.
3. One village and one town laid so, by day and night, on the PC; the lead judges.
4. **Slopes:** how a kerb 0.5 m wide and a gutter are drawn in the smooth ground.
5. N and FC: hours at `meta.works` (a proposal stands in THINGS.md; COMMON_GROUND.md has none yet). Who lowers the road's bar at dusk: `ctx.shut` has no caller.

**The lead's decisions that hold:** every thing has a rule: what for, beside what, how much room, how many at most; no single stones in grass; new things only for number 4, older journeys keep their places bit for bit; nothing is made twice (look at what CT and W have first); kinds that keep steps for slopes are named in INBOX_LEAD.

### (d) Traps
- **Smoke:** CT and I cured the same fault on one evening: `VoxelCraft` took the tip of a saw or a mast for a chimney. My words are CT's now, but a merge of `cloud-dg-commons` with CT's branch goes through "without a conflict" and leaves `var smoke` twice in `culture_forms.gd`: it does not load. Take `cloud-dg-commons-ct`.
- `bodies` in `settlement_rules.json` is one line; new rows are half the ground, the largest of eight seeds (`_half` in `test_quarter_things`). A change makes shipped world caches stale until the lead bakes.
- `PackedVector2Array` inside an Array is copied by `as`: an append to it is lost, silently.
- A thing's posts start at the ground, not on a footing whose height the seed decides: what hangs is trimmed (`pruned`), and the test tells it as "trimmed".
- `--import` leaves `.uid` files: add files by name. A Godot start costs 30 s; no more than four at once, and time rows only on a quiet box. The audio gate wants `scipy` (`pip install scipy`).
- The voxel measure of a way said yes where the real body stuck, twice: run the `_walk` suites.

### (e) Who waits for what from this lane
CT: nothing more (the clamp is there). Worldgen: nothing; the rules and the paving are theirs to take. Z: nothing for tonight. Nobody is blocked by DG.

---

## HANDOFF, 25 December, for whoever comes next (seventh session; paused on the owner's word)

### (a) What there is
| Work | Branch and sha | Base | State |
|---|---|---|---|
| **The common ground of a village and a town**: nineteen things, their rules as data with a checker, paving with a reason, CT's clamp | `claude/cloud-dg-commons` 17ad7f2fc1187d8aaca65f79ece8859e93d1a32c | `cloud-dg-forms` | **READY for number 4** |
| The same joined with CT's table (`cloud-ct-buildings-ten` 61969ce260) | `claude/cloud-dg-commons-ct` 753a9e9ef8f28e79bcf95c52fd78eb5d0532da15 | the line above | READY but for one lint row of CT's (b). **The one to take:** it saves whoever merges a doubled variable (d) |
| Twenty-four things a quarter works at | `claude/cloud-dg-forms` f49f8c94e0a0a62efe067dbea8bb7fdf1f0c2e5a | `cloud-z-batch10` a8d79cee56 | READY for number 4; it is inside both lines above |
| Digging, building, homestead to hamlet, spade, ways, perils, ore | in the trunk's batches (last `claude/cloud-dg-batch10` 74347bf375) | | taken by Z |
| Older branches `cloud-dg-*` | | | all inside the above; nothing waits in them |

Pages (on the branches): `docs/cloud/dg/COMMON_GROUND.md`, `THINGS.md`, `HOUSES.md`; how the lane fits together: `CONTRACT.md`, `BUILD.md`, `EARTH.md`, `HAMLET.md`, `WAYS.md`.
**Nothing of this for tonight's build:** it changes `settlement_rules.json` (part of the world cache's key) and is for number 4. `chronicle/` is untouched.

### (b) What is proved, what is red, what nobody has seen
- **On 17ad7f2fc1 or a commit before it with the same things:** `test_common_things` 138/138, `test_common_things_walk` 19/19 (the player's own body to every place of work), `test_common_rules` 31/31, `test_quarter_things` 171/171, `test_quarter_things_walk` 24/24, `test_culture_halls` 120/120, planner 22/22 (429 ms for a settlement beside four games, 204 on a quieter box; gate 400), `test_every_script_loads` green, `overhaul_checks_ci.sh` OK. Every row has its planted fault.
- **On 753a9e9ef8 (the join):** the same but the planner and `overhaul_checks`, and `test_culture_forms`, all green; theme_lint and save_audit green.
- **Data gates, one run on the first branch while its last small commits were made:** 110 of 112 gone through green, one red, audio_audit: no `scipy` on this box; with it 25/25. The last 1 (mod_lint's examples and what follows) had not come round when I closed. Not run whole on the join.
- **Red on the join, not mine:** `signal_fit`: `village_shape.gd:51` asks for `great_edge`, which nobody has. It comes with CT's branch; CT or worldgen know the function that is to stand there. CT's own suites were not run by me on the join.
- **Never run or seen:** any picture from the game or a GPU (the sheets are drawn from the voxels, **NOT GPU-verified**); any of it laid by the planner: the two grounds in `test_common_rules` are laid by hand; the paving in the real field; a frame time; the hours at the places of work.

### (c) Next, in order; and what holds
1. **Worldgen** asks `CommonRules.wants(place)` for a core or a square, lays, and asks `CommonRules.faults(..)` as a row of its audit; `SquarePaving.lay(..)` in place of `MarketPlace.ground`. The numbers in `lands/common_things.json` are my proposal: change them there, not in code.
2. **CT** puts the new things into `quarters.json` (`common`, `wants`): cross or tree, well house and notice post for the heart; clamp for the burners; conduit, arcade, beam and boards for the market.
3. One village and one town laid so, by day and night, on the PC; the lead judges.
4. **Slopes:** how a kerb 0.5 m wide and a gutter are drawn in the smooth ground.
5. N and FC: hours at `meta.works` (a proposal stands in THINGS.md; COMMON_GROUND.md has none yet). Who lowers the road's bar at dusk: `ctx.shut` has no caller.

**The lead's decisions that hold:** every thing has a rule: what for, beside what, how much room, how many at most; no single stones in grass; new things only for number 4, older journeys keep their places bit for bit; nothing is made twice (look at what CT and W have first); kinds that keep steps for slopes are named in INBOX_LEAD.

### (d) Traps
- **Smoke:** CT and I cured the same fault on one evening: `VoxelCraft` took the tip of a saw or a mast for a chimney. My words are CT's now, but a merge of `cloud-dg-commons` with CT's branch goes through "without a conflict" and leaves `var smoke` twice in `culture_forms.gd`: it does not load. Take `cloud-dg-commons-ct`.
- `bodies` in `settlement_rules.json` is one line; new rows are half the ground, the largest of eight seeds (`_half` in `test_quarter_things`). A change makes shipped world caches stale until the lead bakes.
- `PackedVector2Array` inside an Array is copied by `as`: an append to it is lost, silently.
- A thing's posts start at the ground, not on a footing whose height the seed decides: what hangs is trimmed (`pruned`), and the test tells it as "trimmed".
- `--import` leaves `.uid` files: add files by name. A Godot start costs 30 s; no more than four at once, and time rows only on a quiet box. The audio gate wants `scipy` (`pip install scipy`).
- The voxel measure of a way said yes where the real body stuck, twice: run the `_walk` suites.

### (e) Who waits for what from this lane
CT: nothing more (the clamp is there). Worldgen: nothing; the rules and the paving are theirs to take. Z: nothing for tonight. Nobody is blocked by DG.

---

Linux headless only; any render is `llvmpipe / NOT GPU-verified`. How the parts fit: `docs/cloud/dg/CONTRACT.md` on `claude/cloud-dg-base`.

**2026-12-25 20:20 UTC: new session started** (seventh). Order: the common ground of a village and a town, each thing with its rule, paving with a reason, and CT's clamp for the charcoal burners. On `claude/cloud-dg-commons` (base `claude/cloud-dg-forms` f49f8c94e0).

**2026-12-25 17:07 UTC: new session started** (sixth). Order: the steps list for slopes, then the rest of the quarters' forms on `claude/cloud-dg-forms` (base `cloud-z-batch10` a8d79cee56).

**2026-12-24 17:15 UTC: new session started** (fifth, after the usage limit). Found on origin after the last line: `claude/cloud-dg-join6` 4a3b065f9 = `cloud-dg-next6` + centuries + `cloud-z-next6` 0515da930. I go on from that: toolchain, keep and perils proved and joined, then one sha.

## Now, 25 December 18:16 UTC (sixth session)
| Branch | State |
|---|---|
| **`claude/cloud-dg-forms` f49f8c94e0a0** | **READY for number 4** (batch 11, not 10), on `cloud-z-batch10` a8d79cee56. **Twenty-four things a quarter works at**, `docs/cloud/dg/THINGS.md` with four sheets (**NOT GPU-verified**): saw pit, board shed, goose house, midden, ferry with its bell, smokehouse, shoeing frame, road bar, sack hoist, slag heap, dye vats, shearing floor, weigh house, great pens, fruit press; and nine small ones: long table, candle stand, stockade gate, stall posts, first stone, yard gate, rag shelter, bout ring, string of lamps. Each has named places of work, a light by night (midden and stall posts have none), a foot for falling ground. **Run on this sha:** `test_quarter_things` 147/147, `test_quarter_things_walk` 24/24 (the player's own body to every place but the two up a ladder), culture_halls 120/120, planner 22/22, every script loads |
| `claude/cloud-dg-forms-ct` f22eade41ede | the same joined with CT's `cloud-ct-buildings-ten` 8390ddb8d (its table names the first fifteen already): things 147/147 there; the rest of CT's suites not run by me |

**Data gates:** one whole run, 106 of 112, begun before my last commits; the six red (save_audit twice, audio for want of scipy on this box, theme_lint twice, op_lint) are cured and each was run again green. `overhaul_checks_ci.sh` OK.
**The lead's three are done:** (1) the kinds that keep steps, in INBOX_LEAD (`bog_body_site` was missing); (2) and (3) the branch above. **Not made, because it is there:** a winch over the pit's mouth (mine head, `spoil_heap`); straw men and spears (training yard).
**What is open, and whose:** the picture in a laid hamlet (worldgen lays by CT's table; the lead judges on the PC); the hours at the places of work (N, FC: a proposal stands in THINGS.md); the nine small ones into the table (CT, told); who lowers the road's bar at dusk (`ctx.shut` has no caller). `settlement_rules.json` `bodies` has twenty-four rows more, part of the world cache's key: the shipped caches are stale until the lead bakes. `chronicle/` untouched.
**Traps:** a Godot start costs 30 s here, so run suites grouped, and no more than two beside a lint (three were killed for memory). `--import` leaves `.uid` files: add by name. The voxel measure of a way said yes where the real body stuck, twice: ask the body.
**Next, when somebody asks:** whatever the lead's look at a laid hamlet finds.

## 25 December 14:30 UTC (fifth session; older)
| Branch | State |
|---|---|
| **`claude/cloud-dg-batch10` 74347bf375** | **READY, on Z's d700a97ae:** fourteen things a quarter is known by, and the second half of the walkers' ways (it lay uncommitted; f0f1e83743 has the first half). On it: every script loads, hand_bars 13/13, perils_dead 15/15, perils_beasts 12/12, alive_walls 23/23; culture_halls 120/120 one commit before |
| the same, f0f1e83743 | **taken into batch 10 by Z** (on 6f17d8378; with the newest a5f6e9057 only `docs/FORK_DRIFT.md` clashes, a made list: `fork_drift.py --write-doc`). Holds the three below. **Run on this sha:** every script loads, perils_dead 15/15 (quiet box), country_build 35/35, works 38/38, hamlet 32/32, bot 10/10, earth 38/38, ways_places_e2e 17/17, culture_halls 91/91, bodies_steep, data gates 108 of 112. **The four red are batch 10's own, no file of ours:** `op_lint` and its tests (one lambda more in `living_valley.gd`), `key_text_lint` and `input_lint` (the word "comer" in `beams.json`). **Not run on it:** perils_beasts 12/12, hold 20/20, alive_raid 13/13 were on the spade shas of today; perils_fire 14/14, two_slots, ore, cellar, siege on earlier ones; chronicle (not touched); any GPU |
| `claude/cloud-dg-spade` e0bd96472 and its followers | the spade at the old places; the settlers keep their names when one falls; nobody builds where a place of the country stands. **A raid with the country on:** its dearest ordinary frame is 1.5 ms (was 4 to 10): one dear search a frame, the others walk on; no grid and search in one frame. The suites' own fault cured: they ran hundreds of raid frames without a physics frame, and the first touch of a body paid for all of it (42 ms) |
| `claude/cloud-dg-steep` ef845cedb | cliff_dwellings, hillfort, bandit_camp entered on falling ground; two looks. What is still wrong: INBOX_Y 13:50 |
| `claude/cloud-dg-houses` 98b5b82d66 | **twenty-nine houses and fourteen things for the towns** (HOUSES.md, two sheets, NOT GPU-verified): chief's hall, meeting hall, bank, stable, rich farm in three peoples each, the shop of all ten peoples, basilica, ziggurat court, common oven, wash house. CT lays them |

**Open, for the PC to judge:** `test_dg_alive_walls_e2e` HITCH is green at last (5.6 ms of 8), but was 9 to 14 on this box in the hours before: a runner's word is wanted. A settler's body takes 35 to 45 ms of one frame to make here; told, not judged. Stale: the shipped world caches, since the rules' `bodies` changed; none baked by us.
**CT's list is made** (his five for the quarters too). **Next, when somebody asks or a new session starts:** the rest of BUILDINGS.md section 7 (sack hoist, slag heap, vats, weigh house, pens); a look at the houses in a laid town under the game's light, which needs worldgen's quarters and a GPU.

## 25 December 05:20 UTC (same session; older)
| Branch | State |
|---|---|
| **`claude/cloud-dg-batch3` 41a963b4d** | **READY, taken into batch 7 by Z** (batch 3 4bc8fa9f9 + six files; since be8805102 two suites only; nothing of `chronicle/`). **Dug ground lies on the natural slope:** opening ground moves no floor (0.000 m, was 0.103), beside a hole he stands where he stood (0.001 m off, 136 columns). Ore follows today's market. **On this game code, all run here:** every script loads; earth 37/37, ore 41/41, cellar 27/27, country 25/25, country_build 33/33, works 38/38, bot 10/10, two_slots 23/23, ways cell, siege 15/15, ground 24/24, unit 36/36, alive_raid 13/13, alive_fire 18/18, perils_beasts 12/12, perils_dead 15/15, hamlet_unit, works_unit, earth_ground, hand_bars, road_breaks. `test_dg_hamlet_e2e` 32/32 one base earlier here, green on batch 3 at Z's. **The three that judge milliseconds, on a quiet box:** perils_fire 14/14, alive_walls 23/23, hold 20/20 (two of its rows were the suite's own fault: a sheepfold stood on its ground). **Not run on this sha:** the neighbours, data gates (106/106 one base earlier; `chronicle_ci` is Z's). Not seen on a screen: dug ground against the slope, a raid, a burning house |
| `claude/cloud-dg-ready` f92509054 | the tree before batch 3, on `pc-country-ground` da4f449c8. Green there: every script loads, bot 10/10, works 38/38, hamlet 32/32, country 25/25, cellar 27/27, country_build 33/33, hamlet_unit. On the same game code before that base: two_slots 23/23, perils_beasts 12/12, perils_dead 15/15, alive_fire 18/18, hold 20/20, data gates 106/106, `places.sh`, goldens 6/6. perils_fire and alive_walls: one time row each, to be run on a quiet box |
| `claude/cloud-dg-bodies-a` 83e3ca010 | **nine bodies, to the lead's rules of 15:15 ET**: contract 105/105, walk 63/63, PB13 passes; sheets in BODIES_A.md (NOT GPU-verified). Handed to Y |
| `claude/cloud-dg-spade` 9ac8e5f61 | **the next READY, on the newest `cloud-z-batch8` 1c814e3ba, the open country on:** the spade finds what lies at the old places (WAYS.md (h)), and **a cure: the settlers keep their names when one of them falls** (the list was built before the death was told, and the widow stood there under his name; and who came of age that night, or a birth that day, hid the dead). Green on batch 8: every script loads, spade 26/26 and 17/17, earth 37/37, bot 10/10, ground 24/24, works 38/38, hamlet 32/32, country_build 33/33, perils_dead 14/15 (the red a time beside another game). The rest runs. **Open:** with the country on some frames of a raid cost 5 to 7 ms (limit 4) and a dig's job 6 to 12 ms to begin, measured beside other games; to be measured alone |
| `claude/cloud-dg-steep` | cliff_dwellings, hillfort and bandit_camp entered on falling ground (Y's list): one worker, in work, first cut 0ee578d12 |
| `claude/cloud-dg-bodies-b` e48ee2061 | **all seventeen bodies done**: contract with PB13 193/193, walk 66/66 for the last eight; sheets in BODIES_A.md and BODIES_B.md (NOT GPU-verified). Handed to Y |

## Now, 24 December 03:00 UTC (fourth session; older)
| Branch | Commit | State |
|---|---|---|
| `claude/cloud-dg-next6` | 425575587 | our whole joined tree with `cloud-z-next6` 9431500c1 merged in (5 files settled). Every script loads; data tools: all gates pass, overhaul checks pass; `test_earth_ground`, `test_hand_bars` green. **Lane's Godot suites running here and asked of the runners (`REQ_1224_030000`, `_030001`): not READY yet** |
| `claude/cloud-dg-perils`, `-keep`, `-centuries` | see branch | each brought up to that tree, one worker on each; they join `cloud-dg-next6` when green |

`chronicle/` is changed against next6, so the PC must rebuild its DLLs when we are taken. New in the join: a theme with a town of its own runs our `works` and `hamlet` only when it names them (T's `ThemeTown`); the players' guide tells of digging, building and the hamlet, and names their keys (T's guide check found them missing).

**Ore follows the market:** the board no longer opens at four times base, an honest day is 98 copper (N's mixed week, measured here), so five cells make a measure of iron (were twelve) and thirteen one of silver (were twenty): 80 and 105 copper a day. **Found and mended today, in the game:** inside a long house of a country town the towns' ground has a gap, and one could have built into it; the houses are asked themselves now. **A bout of play to look at:** a body of a raid costs 28 to 53 ms on the main thread when it is made (one a frame at most, as every battle's body): not mended, it is the encounters' own spawn.

## HANDOFF 23 Dec
Third session, 19:25 UTC. How the parts fit: `docs/cloud/dg/CONTRACT.md`; what each does and what is not proved: `BUILD.md`, `EARTH.md`, `HAMLET.md`, `WAYS.md` beside it (on the branches).

| Branch | Commit | State |
|---|---|---|
| `claude/cloud-dg-full` | 36e168485 | **READY** on the old trunk 818bd4e47, all gates below |
| `claude/cloud-dg-trunk` | 9f6e7569e | the same on the new `claude/one` 5db69a54; imports; **suites running, not READY yet** |
| `claude/cloud-dg-next5` | 77b3507a9 | the same with `cloud-z-next5` ad56426c merged in: 26 files settled. Chronicle builds, `places.sh` with all its planted faults and goldens 6/6 green, op_lint 0; imports. **Godot suites and data tools running, not READY yet** |
| `claude/cloud-dg-mine` | cab4821b1 | the mine's cave-in, out of a dungeon cell; green on the old trunk; waits until `prod-moments-one` is in `claude/one` |
| `claude/cloud-dg-centuries` | see branch | in work: a player's place over 100 to 300 years (Chronicle only) |
| `claude/cloud-dg-perils` | see branch | in work: a fire, beasts, the dead and the settlers of a raid seen in the place |
| `claude/cloud-dg-keep` | see branch | in work: building and hamlet in the open country, a second player, a fire kept over a save, carts before a dug road, a man walled in |

**Next three steps:** (1) finish the lane's suites on `cloud-dg-trunk` and say READY; (2) the same on `cloud-dg-next5`, for Z; (3) join centuries, perils and keep onto `cloud-dg-next5`, run the lane's list again.

**What proves what:** every `test_dg_*`, `test_earth_ground`, `test_works_unit`, `test_hand_bars` (rows in `run_godot_headless_ci.ps1`); `test_dg_bot_e2e` is the brief's point 7; `chronicle/tests/places.sh` is the realm's side. `test_dg_hold_e2e`, `test_dg_alive_fire_e2e` and `test_valley_matter_perf` judge milliseconds: run them alone. Known red without us: see the list under "Now".

**Decisions and traps:**
- On the next5 tree the place's events are **107 to 112** (sieges took 105 and 106), `OP_P_PLACE` stands behind `OP_ROAD_WEATHER`, the contract's section is **20.19**, `PLCE` stands behind `RWTH`. On the trunk tree they are 105 to 110 and 20.14. No published save holds a place, so nothing has to be converted.
- Two ways out of the lock-up now: ours under the bars (`ValleyLaw.dig_out`), SK's through them (`break_out`). What he still owes is one record, `ValleyLaw`'s `owed`; `test_dg_ways_cell_e2e` CW8 judges it.
- `chronicle/tests/goldens.sh` needs `make all` first, else it says MISMATCH with nothing on our side. `extension_classes.json` is dumped anew after every merge that touches a binding, never merged by hand.
- At most three Godot suites at once in 15 GB.

**We wait for:** the lead: DLLs (`chronicle/` changed) and a look at the pictures; `prod-moments-one` in the trunk; Z: to take us after next5.

## Now
**2026-12-23 16:48 UTC. READY: `claude/cloud-dg-full` `36e168485`**, on `claude/one` 818bd4e47 (the newest) and `cloud-z-one` 7fc3942bd. Z: take this one; `cloud-dg-all`, `-next`, `-earth`, `-build`, `-ways`, `-hamlet`, `-ore` and `-alive` are all in it.
**`chronicle/` changed: the PC must rebuild the DLLs** (`places.cpp`; `OP_P_PLACE` behind `OP_P_SEAT`; events 105 to 110; chunk `PLCE`, absent while nobody has founded a place; a refused place answers 600 + code).

| Part | Branch | Commit | State | What the PC must look at |
|---|---|---|---|---|
| digging, ore at two places, cellars, the open country | `claude/cloud-dg-full` | 36e168485 | READY | the seam between dug and whole ground; coloured stripes from about 10 m; ore, a passage and a cellar's stair in the dark; spade and pick in both views; the stroke and its dust |
| building by plan, the simple block | same | same | READY | a house at noon and at night, outside and in; the ghost on grass, stone and at dusk; the camera inside a 4 x 4 m house |
| walls and pits for all who walk, his house burns, the raid met | same | same | READY | **first:** the swap from the house's mesh to the burning one; raiders arriving; a door swinging for a walker |
| homestead to hamlet | same | same | READY | the hearth's card at 1080p and with large text; the name box by pad; the place at noon, dusk and night with two households |
| ways it matters: the gaol, the siege, a ditch against fire and river, a grave, things in the ground | same | same | READY | the hole under the bars; the stakes that lie down; the ditch with water |
| the mine's real cave-in, out of a dungeon cell | `claude/cloud-dg-mine` | cab4821b1 | **blocked only by order:** it carries `prod-moments-one` 7ebcd06d8, so it goes in after that is in `claude/one`. Already on top of `cloud-dg-full`; green on this commit: `test_dg_ways_below`, `_below_e2e`, `dg_ways_unit`, the bot, `delve_e2e`, `valley_site_dungeon_mount`, `every_script_loads`, `site_moments --only=mine`, op_lint, signal_fit | a pick's press at the heap |

**Gates, all on 36e168485:** data tools 99/99, overhaul checks OK, goldens 6/6, `places.sh` with 23 planted faults, lint. (Goldens-long 18/18 and `claim.sh` one commit earlier; since then one variable was renamed.) 30 Godot suites, 0 SCRIPT ERROR: the bot, dig, ore, cellar, country, works, hamlet, ways (unit, cell, siege, ground), walls, raid, `hand_bars`, `earth_ground`, `works_unit`, `hamlet_unit`; `n_home`, `n_land_unit`, `n_month`, `ws7_economy`, `region_safety`, `walk_round_live`, `yard_animals`, `m_warband_live`, `valley_fire_crew`, `valley_spell_matter`, `every_script_loads`, `release_readiness`, `save_released_formats`. Three more ran with no other suite beside them, because they judge milliseconds: `dg_hold`, `dg_alive_fire`, `valley_matter_perf`. On a crowded box two of those go over: dug ground 9.2 ms (limit 4), a burning house's step 4.16 ms (limit 4); alone 2.3 and 1.9 ms.

**Red on the untouched `claude/one` 022f03905 with the same rows, not run again on 36e168485:** `test_n_land_e2e` PEN, `test_valley_mounts` PERF, `test_valley_deeds_live`, `test_ws8_dungeon_occupants` W3. `test_walk_smooth` (feet at a gallop) was red with and without our walls too.

**Not proved:**
- **Nothing has been seen on a screen,** and no frame time was taken on a real renderer.
- `life_law`, `m6_integrated`, `controls_remap_page`, `ws3_valley_talk_live` and `launcher` were green on earlier commits today, not on this one. GT's core profile has not run.
- The bot is given its coin, its timber, and where it stands and looks. The days of its season pass by the clock's own call. The raid suite strikes the men by the game's rule, not by a key.
- A second player; building and hamlet on a region page; centuries with a player's place in them (20 years on one seed only).
- Still only told, not seen: a siege of his place, a fire the Chronicle reports, raids by beasts, a raid's dead. A fire burning when he saves is out after Continue. Carts do not avoid a road that has been dug through. There is no flood in the game for a ditch to hold back; it holds the river out.

**What digging pays:** the iron seam 279 copper in a ten-hour day, silver 276, plain ground 113; honest mixed work brings 166 (lane N). One measure of iron takes near three hours.

**With next5:** a trial merge of `cloud-z-next5` conflicts in 14 files, `core_tokens.h` and `world.cpp` among them; most are neighbouring lines, both sides wanted.

**For SP:** G149, G104, A01, A03 and P131 can be played by QA on `cloud-dg-full`; A04 (two places, seams that shrink, kept after a load) as well.

**To the dungeons lane** (found while joining your moments; I may not write in your inbox):
- A gallery that falls in play fell again on each of its first frames, and `shut_door` then forgot which paths it had cut: once dug, the player got through and the level's people never did. Mended in one marked line of `site_stage.gd`, commit c92a34d21.
- On your branch alone too: `test_site_moments` MO2 spire is red (rooms cannot be reached); `raw_rng_lint` finds two `randf_range` in `site_stage.gd`; `key_text_lint` finds `[E]` in `site_stage.gd` and `site_stage_rooms.gd`.
- Your note on the oubliette: no plan we looked at has a cell in a room of role `side`, and none of 86 cells is locked on every side. So we dig from the rooms furnished as `solitary_cell`.
- A pull by hand at the heap holds the main thread 144 ms here (headless, crowded box), a pick's press 37 ms. A save made on the mine's second level loads at the entry level; cause not sought.

**Found by joining and playing, repaired:** the line that says what the tool would bite stayed on the HUD for good, and while it stood the interact key did nothing anywhere in the valley. The builder's card gave blocks of earth for nothing. Ten cells of ore paid half a day's wage. More than two metres down, the fall net threw a digger back up. In the country, opening ground pinned the digger where he stood.

## Log
- **2026-12-23 17:02 UTC:** the mine moved onto the READY tree and the newest moments, green. The brief's list is done but for that merge; the session ends here.
- **2026-12-23 16:48 UTC:** READY, `cloud-dg-full` 36e168485. The mine waits for the moments.
- **2026-12-23 15:53 UTC:** all parts of the session are done; everything but the mine is joined on `cloud-dg-full`.
- **2026-12-23 15:47 UTC:** the mine and the cell done on their own branch, waiting for the moments.
- **2026-12-23 15:38 UTC:** the joined tree is green on today's `claude/one`; the ore part is done and joined behind it.
- **2026-12-23 14:31 UTC:** `claude/one` 818bd4e47 merged in; nine conflicts, both sides kept. A man who breaks out with his pack keeps all of it, stolen goods too; who is let out leaves those with the watch (X's rule).
- **2026-12-23 11:09 UTC:** the bot green; two faults of the join repaired (see Now). Four suites at once run this box out of memory; three do not.
- **2026-12-23 10:15 UTC:** second session: the parts joined, three subagents on the gaps named in our own docs. N and PR said yes to the hamlet (read in their STATUS files); A04 is ours by N's word.
- **2026-12-23 06:30 UTC:** digging and building joined. The dungeons lane's note on the mine's cave-in and the oubliette is read and given to the ways part.
- **2026-12-23 05:50 UTC:** first session started. The walked ground is a height table (0.25 m cells) with height-map collision. It cannot hold a tunnel, and `DigMine` works on a `VoxelVolume` that no walked place uses. So digging gets its own layer of edited cells over that ground, on the same grid.
