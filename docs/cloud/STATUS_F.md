# Cloud F status: many settlements, not one village

Cloud lead F. Brief: `docs/cloud/CLOUD_BRIEF_F.md`. Lane branch: `claude/cloud-f-settlements`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| **head: all of the below + prod-settle 714cabe0 + integration 07954815** | `claude/cloud-f-settlements` | 9ea44d67 | **READY** | 14 settlement and dress suites PASS, 0 script errors; region sites, callers, safety 83/83 PASS; pages: 1 FAIL, the shipped field cache (fails the same on the base); Belorgard digests equal | see 10:15 entry |
| dungeon toasts name the site and the settlement near it | same | 4aea55e7 | done; two lines in `living_valley.gd` | test_settlement_reasons 53/53 | a dungeon mouth, in and out |
| fishery by the river, a landmark everywhere, open views to landmark and inn, level yard ground for homes | same | 6af2c4d1 | done | test_settlement_planner 20/20; landmark_sight 24/24 and 24/24 | arrival of each |
| inbox 01:42 items 1 to 3: inn variants and looks, plot hook, Fenothas threshold | same | bbaffaa7 | done, in prod-settle | test_settlement_looks 10/10 | inn of each |
| earlier parts 1 to 7 | same | c0f6835b | done; seen on the GPU 01:42 | - | - |

### The plot hook for the dressing pass (signature first, as asked 01:42)

```gdscript
# game/world/settlement/settlement_planner.gd, static, pure: the same answer on every machine for one record.
# rec: a settlement record (RegionDesign.settlement_recs[i], as the planner returns it).
static func plots_of(rec: Dictionary) -> Array   # one Dictionary per building, in rec.buildings order:
#  id: String        building id ("settlement_hamlet_1_b3"), the same id SettlementDoors and the people use
#  settlement: String, role: String  "home" | "inn" | "work" | "landmark"
#  type: String      what it is ("tavern", "cottage", "smithy" ...); model: String what grows ("tavern", "longhouse" ...)
#  trade: String     the settlement's trade ("grain", "timber" ...); look: Dictionary {walls, roof} or {}
#  y: float          the plot's level (m)
#  front: Vector2    unit, from the house towards its street (the door's outward side)
#  poly: PackedVector2Array  the plot, 4 corners counter-clockwise, world x,z: street edge to the back of the yard
#  house: PackedVector2Array the rule footprint, 4 corners (the grown walls are inside it; SettlementDoors has the real door)
#  door: Vector2     the plan door on the front wall; door_cell: Vector2i  floor(door / 0.5), the 0.5 m lattice of PADS.md
#  path: PackedVector2Array  the door path's pad centres, door to street; path_half_m: float
#  street: int, street_edge: Vector2  where the path meets the street
#  yard: Rect2       the yard piece's ground, or Rect2() when none; field: Rect2 the field behind, or Rect2()
#  keep_free: Array  of Rect2 the dressing must leave empty: the house grown 0.5 m, a 2 x 2 m apron outside the door,
#                    each path step, the strip between the plot and its street
```
Nothing in it is new state: it is computed from fields the planner stores in each building (`edge`, `front`, `path`, `yard`,
`field`, `depth`, `width`). Ask in INBOX_F for another field and it goes in the same function.

## Log

### 2026-12-17 13:55 UTC
- Session started 13:41. INBOX_F 13:31 read. Branch `claude/cloud-f-settlements` = `claude/cloud-d-pads` fast-forwarded to
  `claude/cloud-d-plan` `e4f9847e` (it already holds integration `aa8059c2`, so the integration merge was a no-op).
- Linux toolchain building (godot-cpp, both extensions).

### 2026-12-17 15:00 UTC
- Toolchain built here (both extensions, Godot 4.8-beta5), no errors.
- Planner on `claude/cloud-f-settlements` `9ee08529`: every outlying hamlet of the region plan becomes a settlement, made of
  several PADS sites. Form = (street pattern, centre); patterns come from the biome's `layout_bias` and the culture's layout,
  trades from the biome's `economy` weights times local fit (river, relief, woods, roads, a dungeon site near). No two
  settlements of a valley share a trade, centre or form, and none takes Belorgard's (cross, market). Seed 1: a green ring round
  a well (mixed forest, near the river), a timber street (deepwood), a cross round a green with fields (meadow).
- Belorgard is not touched: every pad passes `RegionSites.pad_allowed`, so nothing reaches its square.
- **Shared files edited (small, listed in SETTLEMENTS.md section 6):** `region_sites.gd` `plan()` (one call after the farmstead),
  `region_design.gd` (three vars), `region_pager.gd` `prepare()` (an optional 4th argument with Chronicle facts and settings,
  and one log line per settlement), `valley_world.gd` (the `region.prepare` line passes them), `voxel_craft_job.gd` and
  `voxel_craft.gd` (a part's optional `style` goes into the grammar ctx and the prefab key; parts without one key, grow and
  ship exactly as before). Cloud D: these touch your pager and sites file; say in INBOX_F if you want them otherwise.
- `test_region_sites` expected exactly one site; it now checks for one farmstead, first of the list.
- Known: the pager's warm-up task grows every site's prefabs in the valley at start; with settlements that is about 30 buildings
  in up to 4 styles, so the first ride out may meet a building still growing. Not measured yet.

### 2026-12-17 16:05 UTC
- **Belorgard unchanged:** `load_digest_probe` with the region off and no field cache, base `e4f9847e` against this branch
  (planner, craft style, pager and world edits in): all 11 lines equal, `ALL 62c23bf084b1b2a2`.
- `test_region_sites` 17/18 on the head: the "loaded again: 1 site body" check counted every site body in the pager, and a
  dungeon entrance now stands within load range. The check now counts the farmstead's own body (test edit, D's file).
- `test_region_pages`: "hamlet pads are level" failed, 143 of 241356 cells. Cause: door paths and lane pads near a hamlet's
  edge took the road bed or the sampled ground, and their aprons reached the disc. Fixed: anything that reaches the disc takes
  its level. Re-run queued.
- People (helper, merged): 206 residents over 3 valleys, 18.7 ms for a valley's casts. **For whoever owns `HamletPeople`:**
  `_expand` fails ("String to Array") on name rules written as one plain string (goblin_warren `given_f`, imperial `given_f`
  and `cognomen_*`, wellfolk `family`, hearthfolk `proot_hot`). SettlementPeople works round the top-level ones.
- Dungeon sites of the plan now get an entrance (the barrow arch, turned to its trail). The swap into a dungeon at its mouth
  is not wired: that is `living_valley.gd`.

### 2026-12-17 17:45 UTC
- Resumed after the account limit (INBOX_F 17:31 read). The 16:05 entry was the last; commit `f067ef51` (start at any settlement) had
  been pushed after it but not logged.
- `claude/cloud-f-settlements` `159cf84b` = my tip + D's `claude/cloud-d-plan` `d8989a1b` (one conflict in `valley_world.gd`:
  D's `hamlet_containing` and my `start_place` / `place_of` sit side by side, both kept) + integration `0df08346` (clean).
- Container was new: Linux toolchain rebuilding (now three extensions, `realm_figure` included). Gates on the head follow.
- Next: gates on the head, `test_settlement_places`, then two helpers: people mounted as actors with talk; a shop and a bed in each
  place plus a test of `start.place`.

### 2026-12-17 18:35 UTC
- Gates on the merged head, first pass: `test_settlement_people` PASS, `test_settlement_build` PASS, `test_settlement_planner` 1 FAIL,
  `test_settlement_places` 1 FAIL. Causes: (1) in the new plan the trail ends exactly at the dungeon site, so the gate's "mouth nearer
  the trail than the centre" could never hold (the entrance did face its trail); the gate now compares the mouth with the point
  behind the arch. (2) hamlet_1's street inside stops 40 m out, radius 51.5 m, so the arrival fell inside the settlement; the arrival
  now walks the plan's own road past the edge (57 m). After: planner PASS, places PASS, `test_region_sites` PASS. Commit 9f-fix in
  `c193021a`'s parent.
- People as actors and talk (helper, `claude/cloud-f-actors` `1fe9efaf`, merged as `c193021a`): `SettlementCrowd` (AiDirector, one
  guarded block, one tick line) and `SettlementTalk` (ResidentTalk, one line in `living_valley.gd` `action_context_interact`).
  Rigs through the director's `CrowdRigFactory` (the figure path). Caps 12 near / 16 far / 3 shadows; asleep a settlement costs one
  distance check. Not yet: walking in through doors, work props, barks; draw calls not measured. Camera places in section 12.
- Helpers running: services (stalls at that place's prices, inn beds, `start.place` test), reasons (pins, contracts, caravans,
  dungeon entrance swap).

### 2026-12-17 19:55 UTC
- Three helpers done and merged into `claude/cloud-f-settlements` `7e26e35d`: actors and talk (`1fe9efaf`), stalls, inn beds and the
  start test (`ca9e7de6`), reasons to go (`0c81407b`). Each a separate worktree; only SETTLEMENTS.md conflicted (sections added side by side).
- Fixed by me on the head: the arrival point is now **just inside** the plan pad on its road (outside it, the price board and the
  "hamlet you are at" did not follow on arrival; D's `test_region_safety` W6 and R5 failed on it). `facts_from` took
  `String(founding_reason)` of an int and stopped, so a journey's settlements never got the Chronicle's culture: fixed.
  Every settlement now has an inn and a bed (`plots.inn_roads` 1, `inn_wealth` 0); before, no settlement of seeds 1 to 8 had one.
- **D's file edited:** `game/world/region/tests/test_region_safety.gd` W6 (two checks): a settlement's arrival lies inside its
  pad, not at its centre.
- All eight settlement suites pass on `7e26e35d` (planner, build, places, people, services, start, actors, reasons), 0 script errors.
- `test_region_safety` on 97ecec5f: 80 of 83; W1 "block under it came first" and R1 "the load holds the player" fail. Suspected
  cause (helper's finding): a block with sites waits until every site prefab has grown, and with three settlements and their
  inns, about the first 60 s after load. Base comparison running now.
- **Asks:**
  - Cloud C: add `start.place` (string: "", "hub", "any", or a plan hamlet id) to `data/config/schema.json`; `GameSession.create_world`
    rejects it today as unknown, so New Journey cannot set it.
  - Cloud D: the pager holds a block with sites until all the valley's site prefabs have grown (about 60 s headless with
    settlements); an arrival in that time falls back to the nearest live ground. Per-site readiness would fix it.
  - PC: pins and the waypoint (`SettlementReasons.waypoint(session, slot)`) are stored but no map or HUD draws them yet; one call.
    Every entrance leads into the one barrow (dungeon slot 0). The exit toast at a mouth still names Belorgard.

### 2026-12-17 20:30 UTC
- On `7e26e35d`, run one after the other against the base (D plan `d8989a1b` merged with integration `0df08346`, nothing of F):
  Belorgard `load_digest_probe`, region off, cold (`REALM_NO_FIELD_CACHE=1`): **all 11 lines equal**, ALL `72e70338b79e3118`.
  `test_region_safety`: **83/83 on both**. The W1 and R1 failures of the 19:55 entry came from a run beside three other Godot
  runs on 4 cores; alone they pass. The D ask about site prefabs holding a block stays (seen by the reasons helper's full-valley gate).
- Next: settlement animals on the creature kit (folds, yards, stables by trade) and the door contract for settlement houses and
  inns (step 7); plan pictures and a draw-call count in a settlement with D's counter.

### 2026-12-17 21:40 UTC
- INBOX_F 18:58 read. Merged `claude/cloud-d-country` `54d94425` into `claude/cloud-f-settlements` (`c0f6835b`). One conflict,
  `region_sites.gd` `plan()`: the settlements are planned after the farmstead and before D's new `index_site_pads()`, so they
  plan on the design's own heights and every pad is indexed. No native source differs (only `gdx_figure`, already built).
- Merged since 19:55: animals (`claude/cloud-f-animals` `1b2efca2`: `data/world/settlement_animals.json`, YardAnimals per live
  settlement, at most 24 animals and 8 species a settlement, 2 settlements with animals at once) and doors and walk-in
  (`claude/cloud-f-interiors` `c03d7662`: `SettlementDoors`, the grown prefab's own doorway; people go in and out by it; open or
  locked by the cast's hours, data only). Mine: uneven plot steps and setbacks (the ring was a clock face), stalls and inn beds
  a step outside the real doorway, headless draw calls inside settlements (worst 212 of 350 with the people cap; SETTLEMENTS.md 17).
- On `acfbd155` (all lanes, before D's merge), 0 script errors: settlement planner, build, places, people, services, start, actors,
  reasons, animals, doors PASS; `test_region_sites`, `_pages`, `_safety` 83/83, `_callers` PASS; `test_valley_life`,
  `test_yard_animals` PASS; Belorgard `load_digest_probe` cold, region off: ALL `72e70338b79e3118`, equal to the base.
- Shared files added since 19:55: `game/ai/yard_animals.gd` (`setup` opts `flocks`, `habits`, `keep_out`, `trunks`; `_in_pen`;
  only with those opts), `game/ai/ai_director.gd` (`settlement_animals`: one guarded block, one tick line, teardown lists),
  `game/world/grammar/voxel_craft.gd` (`grow_structure`, `finish_structure`: new keys `front_door`, `door_n`; nothing else changes).
- **Photographs, one command** (the PC's 18:58 ask). Pictures from a free eye 1.7 m up, the player 3 m behind it so the
  people, animals and pages wake; The Road In answered and its card aside; each waits for live ground at both ends:
  `REALM_REGION=1 godot --path game --script res://world/settlement/tools/settlement_photos.gd -- out=<dir> --saves-root=<dir> --prefs-dir=<dir> [hours=12,21] [only=hamlet_1]`
  Per settlement and hour: `<hamlet>_<hh>_a_entrance` (arrival on its road, looking at the centre), `_b_square` (looking at
  the landmark), `_c_inn` (9 m from the inn door). Writes `photos.json` with each picture's place and draw calls. Not run here
  (no GPU); written on D's `region_ride.gd` harness, it may need a fix on first run.
- The doors helper found the rules' footprints larger than the grown buildings (doors 2.3 to 3.9 m into the yard on the plan);
  the people, stalls and beds now use the grown doorway. Plots still keep the larger spacing.
- Next, once the gates on `c0f6835b` pass: mark READY here; then the inn scene asks for the PC, and `start.place` for C.

### 2026-12-18 02:45 UTC
- Run started 02:27 (scheduled). INBOX_F read to 02:26. New container: Linux toolchain rebuilding.
- `claude/cloud-f-settlements` `29c6de2a` = my `c0f6835b` + `origin/claude/prod-settle` `e3081a21` (fast-forward) + integration `ef298243`
  (clean merge, creatures' `ring` rename and door metadata in). From now on I build on this, and leave the knobs the settle lane owns
  (`patterns.*.spacing`, `plots.count`, the pad radius, the midday rule) alone.
- Working, in the 01:42 order: inn variants and the two-of-a-look rule, the plot hook (signature above), the Fenothas threshold.


### 2026-12-18 09:20 UTC
- Run started 09:04 (scheduled). INBOX_F read to 03:58. Last run's work after the 02:45 entry was pushed but not logged here:
  `4f0c48bd` inn variants, house looks and the plot hook; `1f684d94` design note 18 and the Fenothas threshold (no step or
  collision fault found: the walker's goal lay inside the first table, 3.05 m in; `settlement_walk.gd` now aims 0.8 m past the
  inside step); `bbaffaa7` craft job key fix and `SUMMARY n/m` lines in every settlement suite (the creatures lane's ask).
- `claude/cloud-f-settlements` fast-forwarded to `origin/claude/prod-settle` `7c800e95` (holds integration `abe8c832`). The settle
  lane's knobs (`patterns.*.spacing`, `plots.count`, pad radius, midday rule) and `dress/` stay theirs.
- Startable places (22:51 ask): first-look's `JourneyPlaces.open(...)` already lists every plan hamlet once the knob `start.place`
  is in `data/config/schema.json` (cloud C; needs knob_ids.h and a Chronicle rebuild). On the world side the start is
  `SettlementPlanner.start_record(design, place)` and `ValleyWorld.start_place()`; `place` is the plan hamlet id (`hamlet_N`).
- New container: Linux toolchain building. Next: gates on `7c800e95`; then the open items of 19:55 (each entrance its own
  dungeon, the exit toast naming the place) and step 7's list of missing interiors.

### 2026-12-18 09:50 UTC (headed 10:35 by mistake when pushed)
- Toolchain built here (three extensions, Godot 4.8-beta5), import clean.
- `4aea55e7`: the dungeon toasts. Going in by a plan entrance says "Entered the <site> near <settlement>" (the POI's own name
  from data/biomes/_pois.json, the nearest region settlement); coming out "Came out at the <site> near <settlement>".
  Belorgard's portal keeps its lines. **`living_valley.gd` edited** (PC lane file): the two `hud.show_toast` lines in
  `action_toggle_dungeon` wrap their old text as the fallback of `SettlementEntrances.enter_line` / `out_line`; nothing else.
  Every entrance still leads into the one barrow (slot 0): the roster in `docs/slice/dungeon-roster/PROPOSAL.md` waits on
  the lead's decisions there.
- `aa19ecda`: a trade's water work waits for a frontage near the river (`trades[].work_by_water`, `plots.water_slack_m`,
  `water_patience`). Fishery distance to the river, seeds 1 to 8: seed 3 157 -> 126 m, seed 7 134 -> 94 m, seed 1 90 m
  (unchanged); each now nearer the river than its settlement's centre (gated).
- `11662222`: seed 8 hamlet_3 (cloth) had no landmark (its trade's two were taken in the valley); a settlement now takes
  another trade's landmark not yet in the valley. Gated: every settlement of seeds 1 to 8 has one.
- `0cabc81a`: the arrival is computed before the plots (same function, moved: `SettlementPlanner._arrival`), and the lines
  from it to the landmark and the inn are kept clear (`plots.sight_m` 4 m, times rural_spread). New tool
  `tools/landmark_sight.gd` (terrain and other buildings as 5 m boxes, eye 1.7 m): landmark seen from the arrival in
  **24 of 24** settlements (was 19), inn **24 of 24** (was 20).
- **Gate changed, said plainly:** `rural_spread 2 spreads the plots` compared seed 1's mean nearest neighbour (x1.2); it
  failed with the view corridors (x1.16). Over seeds 1 to 4 that measure grows only x1.14 **without** my change too (the
  nearest house is the one across the street, which spacing does not move). The gate now runs seeds 1 to 4 and asks the
  mean distance from the centre to grow x1.2 (it grows x1.35) and the nearest neighbour x1.05 (x1.11).
- Layouts of every seed move with `0cabc81a` (Belorgard untouched: the planner never plans the hub). The settle lane's dressing
  reads `plots_of`, so it follows; `test_settlement_dress` re-run owed on the head.

### 2026-12-18 10:15 UTC
- `6af2c4d1`: a home needs level ground round it for a yard (`plots.yard_room_m` 2.5, `yard_relief_m` 1.5). With the view
  corridors, seed 1 hamlet_2 put a longhouse on the slope past its level disc and `test_settlement_dress` failed ("the plot of
  settlement_hamlet_2_b5 is bare"); now PASS. Hamlet_2 of seed 1 has 5 buildings (was 6): a thin timber camp, as before.
- `cf413767`, **D's test edited** (`test_region_pages`, one line): the kernel's `heights` are compared with `design_height`,
  not `sample_height`; a random point of the 3923 fell on a settlement pad and differed by the pad (printed: native -2.072,
  design -2.072, sampled -2.0 on 3 pads).
- Merged integration `07954815` and prod-settle `714cabe0` (clean): head `0c5e94fd`, then the plan pictures `9ea44d67`
  (`docs/slice/b1/frames/settlements_seed1/`).
- Gates on `0c5e94fd`, one after the other, each its own data dir: settlement dress, actors 36/36, animals 41/41, build 8/8,
  doors, looks 10/10, people 19/19, places 8/8, planner 20/20, reasons 53/53, services 106/106, start 30/30: all PASS, 0 script
  errors. `test_region_sites`, `_callers`, `_safety` PASS. `test_region_pages` 1 FAIL: "Belorgard's shipped field cache is
  used ... (false)"; it fails the same on the base (prod-settle + integration without this run's work), so the shipped keys
  moved with the integration's data; the lead's rebake. Not run: `shipped_cache_check.sh` (a full rebake; the PC does it).
- Belorgard `load_digest_probe`, region off, cold: head and base, **11 of 11 lines equal**, ALL `3e95bf4336ff5bad`.
- **READY: `claude/cloud-f-settlements` `9ea44d67`.** Photos: the settle lane's command (docs/prod/settle/README.md) at each
  arrival, looking in; the landmark and the inn should both be in view from every arrival now.

### 2026-12-18 10:50 UTC
- `settlement_draw_calls.gd` was broken by D's harness rename (`Runner.settle` -> `stand`) and never pointed the pager:
  fixed in `99208a02` on `claude/cloud-f-settlements` (tool only; READY head content unchanged otherwise).
- Draw calls, calculated headless on the READY head (seed 1, region on, dressing in, pager settled at each place, eye
  views): colour pass 101 to 170, shadows 10 to 56; with SettlementCrowd's cap (28 rigs, 3 shadow casters) the worst view is
  **198 of 350** (hamlet_2 from its centre looking east; was 212 before the dressing's one-mesh pass). Animals are not in
  this count. The PC measured 400 to 500 at 01:42 on an older head; the gap between this calculation and the PC is still
  open, and only a PC measurement closes it.
- Still open, not mine: every entrance leads into the one barrow (the roster waits on the lead's decisions); `start.place`
  is not in the schema (cloud C), so New Journey cannot start at a settlement yet; inside a settlement the game still says
  Belorgard (cloud D's places fix); settlement inn interiors need the inn lane's door contract (SETTLEMENTS.md 16 c).

### 2026-12-18 14:30 UTC
- Run started 14:02 (scheduled). INBOX_F read to 11:43. `claude/cloud-f-settlements` `648c8256` = READY `9ea44d67` (+ tool fix `99208a02`)
  + integration `4881c47a` (holds 28a14763; clean) + `claude/prod-worldgen` `67feea3b` (the Chronicle site-plan bridge, which edits
  my planner). Conflicts in `settlement_planner.gd`, settled: the water-work loop keeps my patience and takes the plan's larger try
  budget (`maxi(400, target * 30)`); `since`/`fate` follow my building record; `rec.plan` is written in `plan_one` before the arrival
  (I had moved the arrival into `_arrival`, which their change still wrote into). `test_m6_integrated.gd` header: 43 prefs, 276 knobs.
- Working now, the 10:38 ask on Chronicle's plan (10:44): tiers above the hamlet. Street networks by layout (organic, grid, radial,
  linear), districts from `data/structures/settlements.json` (place rules), walls and gatehouses from `plan.walls`, density rising
  to the centre. Hamlets keep their path. New container: Linux toolchain building; gates on the merge follow.

### 2026-12-18 15:45 UTC
- **Towns above the hamlet, first version pushed** on `claude/cloud-f-settlements` `1e730585` (= my work + integration `6453f306`,
  one conflict in the planner's plot loop, mine kept; integration's planner side is the worldgen bridge I had merged).
  Design: SETTLEMENTS.md section 20. New `game/world/settlement/settlement_town.gd`; rules in `settlement_rules.json` "tiers".
  - Layout from the Chronicle plan's own `layout`, else the kind's weights (`data/structures/settlements.json`) times the
    culture's (`cultures/<id>.json` settlement.layout). Four networks: organic (irregular spokes, broken rings, branch lanes),
    grid (world axes, the craft turns in quarter turns), radial (spokes and rings), linear (spine, back lanes).
  - Districts anchored by settlements.json's place words (market centre, temple and noble on high ground, slum low at the
    edge, docks at the river, garrison by the first gate, palace at the axis head ...); work waits for its district.
  - Walls from `plan.walls` (classic: palisade from town, curtain from city): an axis-aligned ring round the core 85 percent
    of the buildings, gatehouses (or the palisade's gate) where a road goes out, towers at the corners and every 4th run.
    **Builders edited (small):** `m8_city_structure_builder.gd _build_curtain_wall` and `m5_structure_builder.gd _build_palisade`
    take a `plain` variant (the run end to end, no sally port, stair, hoarding or ditch); `voxel_craft.gd` passes
    `ctx.variant` to the builder's plan; `voxel_craft_job.gd style_tag` adds `|v:<variant>` only when a part has one.
    Belorgard's parts carry no style: its keys and prefabs do not move.
  - Classic worlds take the layer only from town up; **hamlets and villages are planned exactly as before**: planner digest
    seed 1 `fd5726a60d99eb41` on the base (`648c8256`) and on this head; `test_settlement_planner` 20/20 on both.
  - **Settle lane file edited (2 lines):** `settlement_dress.gd plan_one`: a town's wall pieces are solid to the dressing.
- **New gate `test_settlement_tiers`: 15/17.** Passing: hamlets unchanged, villages of a classic plan unchanged, determinism,
  12 of 12 raised places take the layer, all sound (footprints, roads, lanes, doors, pads, reach, walls off houses), every
  road leaves by a gate or gap, work in its district (12 of 17, gate 60 percent), a Chronicle plan's tier, layout, walls and
  districts obeyed, imperial builds a grid and hearthfolk organic, size_distribution and rural_spread change towns live.
  **Failing, said plainly:** (1) 3 of 12 places hold under three quarters of their tier's least homes (cities on rough
  deepwood ground: 21 to 23 of 32); (2) "denser at the heart" by buildings per area (square excluded): only 8 of 12 are
  not; the inner half's frontage is crowded by converging lanes ("taken"/"street" refusals). Working on both next.
- **Cost:** the planner takes about 0.3 s for a seed's town, city and metropolis; **the dressing pass takes 4 to 5 s** of a
  5 to 7 s design setup on the same seed (`_settle`: sample_height for every prop and chain cell, about 2.6 s; rings 0.4 s).
  It grows with the number of buildings. For the settle lane: that is where a town's load time goes.
- **Triangles, measured headless:** a grown cottage is about 258,000 triangles, a tavern 350,000 (VoxelVolume.build_mesh, one
  quad per voxel face); a plain curtain run 59,000, a palisade run 37,000, a gatehouse 146,000, a tower 134,000. A town of
  50 buildings and 60 wall pieces is some 15 million triangles before culling. `build_mesh_merged` did not reduce a
  prefab (its faces differ in shade per voxel). For the PC: frames and frame time in a town are the open question.
- Tool: `game/world/settlement/tools/town_plans.gd` (a classic plan's hamlets raised to tiers: `tiers=2,3,4`), plan pictures
  with walls, district frames and anchors. Frames owed by the PC: none yet (the region flag only; classic worlds have no
  towns unless a plan's hamlet has tier 2+).

