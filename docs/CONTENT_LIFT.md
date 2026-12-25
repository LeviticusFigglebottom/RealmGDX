# Content lift: "lift without change" (M1 Track V, content part)

Date: 2026-12-10. Owner of this file: the content-lift track.
Project: `game/` (the real game project, created from `ours/game`). `ours/game` is untouched and stays the parity oracle.

**Result: every golden passes.** The cottage, the slice tile, the dungeon, the villager on two palettes, the innkeeper, trader, goblin priest, prisoner, all 12 inn patrons and both skeleton poses are byte-identical to the original builders. The volume data, the palette and the anchors all match. The region also passes. Because the *reference itself* is not deterministic, it is compared against the spread of 4 oracle runs rather than one run (see "Region"). Negative controls fail as they should. Generators exist for cottages (v2: town kit, three cultures, storeys, jetties, wings, lean-tos, porches, dormers) and villagers (500-seed sweep over three palettes). Their contact sheets are in `captures/sheets/`.

---

## 1. What was done

1. **`game/` created** with `robocopy ours\game game /E /XD .godot`, plus `.godot/extension_list.cfg`, followed by one headless `--import`. Engine: stock 4.8-beta5 with our `bin/realm_voxel` DLL (copied with the project).
2. **Every hand-authored decision in the builders became a field of a plan object.** The operations, the "vocabulary" (STYLE_RULES §11), are unchanged:
   - shading;
   - `_timber` grain, `Masonry`, `_pane`, `_door_plank`, `cobble()`;
   - the order of every hash/noise call.
3. **The builders consume the plans.** The slice and region builders place the cottage from a `BuildingPlan`. The dungeon builder executes a `DungeonPlan`'s operation records. The people builders draw from an `NpcLook`. The inn seats its patrons from `NpcLook.patron_recipes()`.
4. **Golden tests** (`game/tools/golden.gd`) run the *original* scripts in `ours/game` as the oracle, and run the new plan path in `game/`. They compare bytes.
5. **Generators** (the first taste of variety):
   - `BuildingPlan.generate(seed, culture)`;
   - `NpcLook.generate(seed, palette, params)`;
   - a contact-sheet scene for each.
6. **One deliberate fix:** the region's fern pass is now deterministic (see "Region").
7. **Review fixes (2026-12-10, second pass):** a real region check with negative controls, `NpcLook.generate` on the overworld palette, honest `DungeonPlan` records, the dead look fields, `pad_h`/camera from the lot, cottage generator v2 and readable sheets. See §7.

Old call sites keep working:
- `InnkeeperBuilder.new(pal)` and the other people builders take an optional look, and default to their reference look.
- `PatronBuilder.new(recipe)` and `SkeletonBuilder.new(pose)` also accept an `NpcLook`.
- `DungeonBuilder.new()` defaults to `DungeonPlan.from_reference()`.
- `SliceBuilder.HOUSE`, `DungeonBuilder.HALL` and the other constants are kept as the reference values, because scenes and set pieces still read them.

## 2. Files (all under `game/`)

| File | What |
|---|---|
| `world/plans/building_plan.gd` | `BuildingPlan`: schema, `from_reference_cottage()`, `generate()`, `to_dict/from_dict` |
| `world/plans/npc_look.gd` | `NpcLook`: schema, `from_reference_{villager,innkeeper,trader,priest,prisoner,skeleton}()`, `patron_recipes()` / `from_reference_patron(name)`, `generate()` |
| `world/plans/dungeon_plan.gd` | `DungeonPlan`: rooms plus ordered op records, `from_reference()` |
| `world/cottage_builder.gd` | `CottageBuilder.new(vol, pal, plan: BuildingPlan, origin: Vector3i)`. Plan-driven; adds an optional west chimney, a left-hand lamp, a no-flower-box variant and a floor threshold for low plinths. |
| `world/villager_builder.gd` | `VillagerBuilder.new(pal, look := null)`. Leg/torso heights, ramps, hair style, beard, brows, collar, buckle, apron and hat are look fields. |
| `world/character_kit.gd` | `CharacterKit.new(pal, look := null)`. Every group argument is a **role** resolved through `look.slots` (`_r()`), so any kit figure can be recoloured along curated ramps. |
| `world/{innkeeper,trader,goblin_priest,prisoner,patron,skeleton}_builder.gd` | sizes, pivots, roles and signature props read from the look |
| `world/dungeon_builder.gd` | `DungeonBuilder.new(plan := null)`. `build()` is an op interpreter; `_hall_dressing(record)` is data-driven. |
| `world/dungeon_inn.gd` | patrons seated from `NpcLook.patron_recipe(&"name")` |
| `world/slice_builder.gd` | `house_plan` and `house_lot`. The pad, the pad height and the cottage come from them. |
| `world/region_builder.gd` | deterministic fern pass (rows sequential in ascending z) |
| `tools/region_race.gd` | footprint and classifier for the region comparison |
| `tools/npc_sweep.gd` | 500 seeds × overworld/dungeon/people: script errors, missing groups, detached voxels; `negctl` argument |
| `world/masonry.gd` | adds `brick()` and `flint()` (town-kit plinths and stacks) |
| `tools/golden.gd` | the golden runner |
| `tools/golden/oracle.gd` | the oracle (with a `.gdignore`, so the game project never parses it). Dumps go to `tools/golden/out/*.golden` (zstd) and `results.txt`. |
| `scenes/test/contact_sheet.{gd,tscn}` | 24 cottages (8 × 3, `view=back`) or 36 villagers (front + three-quarter back); `seed=N`, `focus=<cell>` |
| `tools/sheet_check.gd` | headless: builds a sheet and prints every plan's knobs |
| `tools/scene_smoke.gd` | headless: loads scenes for a few frames (slice and dungeon both run) |

## 3. Plan schemas

All plans are `RefCounted` with `to_dict()` / `from_dict()`, so they are pure serialisable data. Each carries its own `seed` and never reads a world seed (GAME_PLAN §3.3).

### BuildingPlan (v1)

```
type=&"cottage", seed, culture
bay=16  bays_x=4  bays_z=3            # footprint = bays*bay+1 (65 x 49), bay-snapped
plate=42  plinth_top=6                # storey height; stone plinth h -6..plinth_top, sill beam on it
eave=7  verge=5  thatch=4  pitch=1.0  # roof (pitch = rise per voxel out from the eave)
facade={south:[window,brace_r,door,window], north:[brace_l,window,window,brace_r],
        west:[brace_l,window,brace_r], east:[brace_l,plain,brace_r]}      # south = street side
gable_window={west:true, east:true, lo:20, width:10}
chimney={side:&"east"|&"west"|&"", breast_half:7, breast_depth:8, stack_half:4, stack_depth:5,
         shoulder:20, above_apex:9}
entrance={steps:true, steps_depth:4, lamp:true, lamp_side:+1}
flower_boxes=true
materials={timber:oak, plaster:plast, plinth:ashlar, thatch:straw, ridge:ridge, ligger:ligger,
           floor:plank, found:found, door:plank, pane:pane, lead:lead, iron:iron, lamp:lamp,
           box:plank, soil:dirt, flower:flower, leaf:leaf}
```

- The builder takes `origin = (x0, floor_y, z0)`.
- The door bay is **derived from the `door` token**. The original hard-coded `2*BAY` separately (STYLE_RULES §11 flagged this). The reference facade puts the door in bay 2, so parity holds.
- These are derived instead of hard-coded, and reduce to the original numbers at the reference proportions:
  - the mullions (`(b-a-1)/3` → bay-local 4 and 9);
  - the central stud pair (→ 6, 7);
  - the gable-window mullions (→ u 24, 25);
  - the interior clearance (`max(30, ridge rise + 2)` → 30).

### NpcLook (v1)

```
archetype  villager|innkeeper|trader|priest|prisoner|patron|skeleton
seed, kit  (palette kit the builder makes itself, e.g. people; "" = caller's palette)
body       proportions: villager {leg_h:9, torso_h:11}; others {body_size, head_size, hands_size, neck, pivot, ...}
slots      role -> palette group (curated ramps only), e.g. innkeeper {skirt:hat, bodice:coat, blouse:linen,
           apron:linen, hair:ginger, freckle:ginger, brow:ginger, kerchief:coat, earring:brass}
accessories signature props / garment layers: villager {buckle, collar:open|closed, apron:<group>|"", hat:cap|hood|brim|""};
           innkeeper {ladle, rag, earrings, kerchief, lacing}; trader {pipe, spectacles, tassel, hat_patch, scroll, keys};
           priest {mitre, stole, fang}; prisoner {shackles, chain}
face       villager {hair_style:short|long|bald|tied, beard:short|none|full|moustache, brow:skin|hair,
           skin_shift:0|1 (moves along the skin ramp, N6), ears}; innkeeper {freckles, smile}
recipe     patron / skeleton recipe keys, passed through (pose, girth, shirt, hair_style, beard, hat, held, action, ...)
```

The 12 patron recipes now live in `NpcLook.patron_recipes()` as `[name, recipe]`, verbatim and with their key order kept:
- dice_drover, hooded_drinker, old_friend_bald, old_friend_cap, lone_drinker, sleeper;
- storyteller, listener, pipe_elder, bard, carter, balcony_guest.

### DungeonPlan (v1)

```
seed, origin_story=&"reference", size=(640,256,700), floor_y=48, bay=32, gallery_y, gallery_d, shaft, light_dir
rooms  {HALL, TUNNEL_A, TUNNEL_B, TUNNEL_C, TUNNEL_B2, APPROACH, CRAWL, FLOOR_HOLE, HIGH} -> {lo, hi, kind, ...}
ops    ordered records:
  fill{group,shade} · carve{room} · dress{room,floor,ceiling} · pillar{at} · frames{room,axis,clip_hi_x?}
  hall_dressing{room, braziers[], torch_y/start/end/step, torches[], rubble[[c,r,rough,seed]], fungus[], daylight{half}}
  feature{name: shaft|dress_shaft|stalactites|gallery|door|cave_in|gaol_arch|crawl|high_route|floor_hole}
  set_piece{kind: chapel|shop|inn|prison|undercroft, rooms{...}, patrons[]?} · prison_grates · life
```

`from_reference()` lists exactly the original `build()` sequence, which is 38 records. Set-piece records carry their template's room boxes as data (the chapel's NAVE, CRYPT …; the prison's GUARD, CORR …), so a layout pass can see them.

## 4. Golden results

Run: `godot --headless --path game --script res://tools/golden.gd` (add `-- --reuse` to skip the oracle, or name items).

| Item | Result | Compared |
|---|---|---|
| cottage (65 × 49 reference plan in a 110 × 130 × 100 volume) | **PASS** | 1.43 M voxel bytes, palette, anchors |
| slice (SliceBuilder 320 × 200 × 320) | **PASS** | 20.5 M bytes, palette, anchors, pad_h |
| dungeon (640 × 256 × 700) | **PASS** | 114.7 M bytes, palette, every anchors list |
| region (768 × 256 × 704, the slice scene's volume) | **PASS** (race-classified) | 138 M bytes, palette, anchors, water array. Identical except voxels the reference's own fern race moves (see below). |
| region_repeatable | **PASS** | the new region built twice is byte-identical |
| villager_overworld, villager_dungeon | **PASS** | 13 × 26 × 8 bytes, palette |
| innkeeper, trader, priest, prisoner | **PASS** | every part volume (body/head/hands), sizes, neck, pivots, hands_at, action, smoke, palette |
| patron_00 … patron_11 (all 12 inn recipes) | **PASS** ×12 | body/head/hands, parts dict, palette |
| skeleton_slumped, skeleton_hung | **PASS** | body/head, parts dict |

- **Palette** is compared as the full `_entries` table (linear colour, sway, glow, surface) plus the group → id table.
- **Negative control:** setting `flower_boxes = false` in the reference plan makes the cottage and slice items FAIL, with 485 / 475 differing voxels listed by group pair. The test does bite.

### Region: a pre-existing nondeterminism, now fixed in `game/`

- **The problem.** `RegionBuilder._forest()` ran fern rows on `WorkerThreadPool`. Ferns write fronds up to 6 rows away while other rows test their own columns, so the reference gives a different forest floor on every build. In the final run 4 oracle runs differ pairwise by 346–641 voxels.
- **The fix in `game/`.** Rows now run one after another in ascending z (about +0.6 s). The 13-phase order tried first was deterministic but ≈1.8 k voxels from every oracle run, outside the oracle's own spread, so it was dropped. `region_repeatable` checks that two new builds are byte-identical.
- **The comparison (`tools/region_race.gd`, replaces `_race_only`).**
  - `golden.gd` builds the oracle region **4 times**.
  - **Footprint:** every fern candidate marks the voxels its fronds can reach (x/z ±6, ground+1 to +7) and every tuft candidate marks its column. The racy emptiness test is ignored, so the footprint is a superset.
  - **Pass rules:**
    - the oracle runs may differ only inside the footprint;
    - the candidate must be **byte-exact outside** it;
    - every differing voxel must have a fern or tuft on one side;
    - at voxels where the oracle varies, the candidate may only hold a value some oracle run produced;
    - the number of "novel" voxels (where no oracle run varied) must be no more than the largest leave-one-out novelty of the real runs;
    - the distance to the nearest oracle run must be no more than the largest distance between two oracle runs;
    - if the oracle runs all agree, any difference fails. It never passes silently.
  - **Final run:** 503 diffs vs run0, 428 to the nearest run (bound 641), 95 novel (bound 373), 0 outside the footprint, 0 non-fern, 0 unseen values.
  - **Negative controls (both must be rejected, and both are):**
    - `region_negctl_ferns` deletes all 102 022 fern voxels: 101 287 novel, 643 unseen values, distance 102 008;
    - `region_negctl_stone` recolours one stone voxel outside the footprint: rejected as 1 voxel outside the footprint.
- **Note for whoever re-blesses goldens.** This is the one place where the game's region is *not* byte-equal to a given oracle run. No single oracle output exists to be equal to.

## 5. Generators and knobs

### `BuildingPlan.generate(rng_seed, culture_params := {})`

The `DEFAULT_CULTURE` ranges come from STYLE_RULES §11 and GAME_PLAN §4.11 Culture:

| Knob | Range |
|---|---|
| `bay` | 14–18 |
| `bays_x` | 3–5 |
| `bays_z` | 2–3 |
| `plate` | 38–48 |
| `plinth` | 3–6 |
| `eave` | 5–9 |
| `verge` | 3–7 |
| `pitch` | 0.8–1.35 (snapped to 0.05) |

**Materials** are picked from overworld groups only, because the palette must stay the reference palette:

| Material | Choices |
|---|---|
| timber | oak, wood, trunk, bark |
| plaster | plast ×2, canvas, sand |
| plinth | ashlar ×2, cobble, found |
| roof | straw ×2, thatch, hay |
| door | plank, wood |

**Chances:** chimney 0.85, flower boxes 0.7, lamp 0.6.

**`variety`** (`content.variety`, 0–1) lerps every numeric knob toward the reference value. At `variety = 0` the proportions are the reference cottage.

**Facade solve** (a simplified §4.11 step 3):
- one door on the street side, never in a corner bay when there are ≥ 3 bays;
- braces lean toward the corners in end bays;
- windows elsewhere, with an occasional plain bay;
- every wall keeps an opening.

**Gable window:**
- centred on the gable, `width = min(10, bay − 4)`;
- only when no stud runs through it, so odd `bays_z` only;
- dropped on the chimney's gable.

**Chimney:** east or west, breast width scaled to the gable, cap 7–11 voxels over the apex.

**Entrance:** steps 3–5 deep; lamp left or right.

### `NpcLook.generate(rng_seed, palette := null, params := {})`

**Ramps:** curated groups only (N6). The `palette` argument filters them to groups that exist.

| Slot | Choices |
|---|---|
| tunic | tunic, wool, mustard, plum, coat, linen, grey, leather |
| trous | trous, leather, grey, wool, black (never the tunic's group) |
| boot | boot, leather, black |
| belt | belt, leather, black |
| hair | hair, black, blond, ginger, grey, beard (white) |
| hat | hat, coat, leather, wool, linen, mustard |
| apron | linen, leather, canvas |

**Body:** `leg_h` 8–10, `torso_h` 10–12. The grid grows to fit; the reference grid is 13 × 26 × 8.

**Face:**
- hair short / long / bald / tied;
- beard short / none / full / moustache;
- brows skin or hair;
- `skin_shift` 0/1 along the skin ramp (35 %).

**Accessories:** open or closed collar, buckle 85 %, apron 25 %, **or** a hat 35 % (cap / hood / brim). Never both, to respect the colour budget.

**Params:** `variety`, `hat_chance`, `apron_chance`, `bald_chance`.

### Contact sheets (superseded by §7)

- **`captures/sheets/cottages.png`**: 24 lots, 6 × 4. Cell 0 (back-left) is the reference plan; cells 1–23 are `BuildingPlan.generate(1001…1023)`, labelled by seed. Building all 24 takes ≈1.6 s, in line with M0_PERF's ≈2 s estimate.
- **`captures/sheets/villagers.png`**: 48 figures, 12 × 4, on the people palette. Cell 0 (back-left) is the reference villager; cells 1–47 are `NpcLook.generate(1001…1047)`.

Capture commands:
```
godot --path game --fixed-fps 30 --resolution 2400x1350 --script res://tools/capture.gd -- \
  res://scenes/test/contact_sheet.tscn <abs>/captures/sheets/cottages.png 2 cottages
godot ... -- res://scenes/test/contact_sheet.tscn <abs>/captures/sheets/villagers.png 2 villagers
```
Add `seed=N` for another batch, or `focus=<cell>` for a close look. `tools/sheet_check.gd` prints every plan's knobs headless.

## 6. Known limits (honest list)

- **Set pieces are wrapped, not generalised.** The chapel, shop, prison and undercroft still read their own `const` boxes and sculpted coordinates. Their `set_piece` records *describe* those boxes but cannot move them. The inn now reads its patron list from the record; its fittings are still code. Relocating a template by a socket offset is M5 work. See §7 for what the `feature` records now carry and what is still code.
- **The people builders beyond the villager are lifted to the role/prop level only.** Their ramps, signature props, sizes and pivots are data. Their sculpted coordinates are still code. Merging them into one `NpcAssembler` is the next step (GAME_PLAN §4.11). Generators exist only for villagers.
- **Cottage generator scope (v2, see §7).** It is still a gabled main range with the door on the south side, plus optional wing, lean-to, porch and dormers. There are no interiors, ageing, room graph, hips or crown-post roofs yet. Door and window heights are fixed (doors 28 tall), so a tall `plate` gives a taller upper panel, not taller openings. Because the plan carries no `orientation` field, a street-facing door on another side needs the placer to rotate.
- **RNG is a placeholder.** The generators seed Godot's `RandomNumberGenerator` with `hash([seed, stream, VERSION])`. SIM_CONTRACT §(plan seeds) wants `PlanRng.new(plan_seed)` over the counter-based `ChronicleRng`. When that lands, switch to it and re-capture the sheets: the *same seeds will give different plans*. The goldens are unaffected, because reference plans use no RNG.
- **Other constants are still code.** `SliceBuilder`'s trees, rocks, fence and camp, and `RegionStructures` (dock, farm, bridge, well, stones), are not yet plan data (a `RegionPlan` is a later step). Only the cottage in them is a plan.
- **Golden location.** The goldens live in `game/tools/golden.gd` as this task specified. STYLE_RULES §12 suggests `harness/goldens/`; move or wrap them there if CI wants one home.
- **The oracle dumps are large.** `game/tools/golden/out/` holds about 21 MB zstd. The folder is git-ignorable; the dumps are regenerated on each run.
- **Pre-existing headless warning.** Running the slice scene headless prints `shader_create_from_spirv on a null value`. The reference does the same; it is a dummy-renderer artefact.

## 7. Second pass (review fixes, 2026-12-10)

Final golden run: `godot --headless --path game --script res://tools/golden.gd` gives **SUMMARY PASS: 0 failed**, from a fresh oracle (40 s). Every item is listed in §4, plus `region_volume`, the two region negative controls, `npc_sweep` and `npc_sweep_negctl`.

**NpcLook / sweep.**
- *The crash:* `NpcLook.generate` crashed on the overworld palette because it has no `hat` group.
- *The fix:* `pick()` now falls back to the reference group, or to none. A hat or apron is only chosen when its group exists, and the hat never shares the hair group. `look.kit` records the palette kit.
- *The sweep:* `tools/npc_sweep.gd` runs in a subprocess and builds one figure per frame, because a script error in `_initialize` hangs. For each of 500 seeds × {overworld, dungeon, people} it checks:
  - no script errors, counted with a `Logger`;
  - every slot group exists;
  - no detached voxels, using a 6-connected flood from the feet;
  - `VillagerBuilder.new(null, look)` builds on the same kit.
- *Result:* 1500 clean. The `negctl` run (a bad hat slot and a floating voxel) FAILs with both problems reported.

**Dead look fields.**
- The trader's `purse` was never drawn, so it was removed.
- The innkeeper's `held = tankard` and `face.smile` now gate the tankard and the smile; without them he gets a straight mouth.
- `NpcLook.kit` is used by `VillagerBuilder` when no palette is passed.
- Goldens are unchanged.

**DungeonPlan honesty.**
- *Now in the records:* every `feature` record carries its constants and seeds: shaft radii, step and noise; gallery steps; door; cave-in heap, burrow and finish blobs as `[centre, radii, group, noise, seed, keep]`; crawl; high-route hops, torches and mouth; floor-hole fungus.
- *Read from the plan:* `floor_y`, `bay`, `gallery_y`, `gallery_d`, `shaft` and `light_dir`.
- *Inn patrons:* `inn_patrons_reference()` is the list `dungeon_inn.gd` seats, with name, seat, face or yaw, and deck.
- *Doc comment:* rewritten with the real key names. `rooms` is marked descriptive only.
- *Still code:* the shapes of the operations themselves (how a gallery or high-route stair is cut, the crawl's scrape marks and coins, stalactite placement rules); the set pieces' coordinates; the life pass.
- The dungeon golden is byte-identical.

**Slice.**
- `pad_h` is sampled at the centre of `house_plan` on `house_lot`. For the reference lot that is (172, 142), as before.
- The four `slice.gd` camera presets (front, west, gable, eaves) target `builder.house_box()`, so a moved or resized house stays framed.

**Cottage generator v2** (`BuildingPlan` VERSION 2; the reference plan is unchanged and golden-exact).
- *Town kit:* `VoxelPalette.new(&"town")` is overworld plus 52 appended entries, which keeps the original ids. The appended groups:
  - timber: doak, goak;
  - limewash: whitewash, ochre, rosewash, bluewash;
  - masonry: brick, flint;
  - roofs: shingle, slate, sridge, tile, reedthatch;
  - fittings: pot, dpaint, rpaint.
  
  Each declares a surface. Jitter only darkens.
- *Cultures (picked by seed):*
  - lowland: thatch or reed, oak or silvered oak, whitewash or ochre, flint or cobble plinths;
  - market: tile, slate or shingle, dark oak, brick, 2 storeys with jetties;
  - upland: slate, steep pitch, cobble, 1–1.5 storeys.
- *Masonry:* `Masonry.brick` / `Masonry.flint` for plinths and stacks.
- *Forms, all built frame-first on the bay grid:*
  - **1.5 storeys:** a knee-wall upper floor with dormers;
  - **2 storeys:** a framed upper floor on girts. On a jetty, joists every half bay oversail it with a boarded soffit; the upper facade has window, close-studding, brace and plain tokens; there is a mid rail, a bressumer and proud corner posts;
  - **cross wing:** its gable to the street, the main eave cut back, roofs meeting in valleys;
  - **lean-to:** one bay deep, on its own 28-high plate, mono-pitch;
  - **porches:** a gabled porch on posts with knee braces and a lantern (it replaces the door lamp), or a pentice hood on brackets;
  - **wall dormers:** clamped below the main ridge;
  - **chimneys:** gable or ridge stacks, with brick or stone and pots.
- *Coverings:* tiled roofs have coursed shingle, slate or tile with staggered pieces and a ridge roll.
- *Variety:* `sheet_check.gd` reports 24 distinct plans out of 24 (seeds 1001–1023 plus the reference).

**Sheets** (windowed, `--fixed-fps 30 --resolution 2560x1400`, each one viewed):
- `captures/sheets/cottages.png`: 8 × 3 lots seen from the street at about 57° elevation in orthographic projection. The lots are deep enough that no house hides another. Each label shows the seed, culture, storeys and features.
- `captures/sheets/cottages_back.png`: the same lots from the north (`view=back`).
- `captures/sheets/villagers.png`: 36 villagers, each shown from the front and from a three-quarter back view, labelled by seed. The rows are stacked as shelves so none hides another.

**Known issues seen on the sheets.**
- From the back, some dormer and wing gables still read above the main ridge line (for example 1005, 1002 and 1022), because a steep secondary roof meets a low main ridge. The roofs are closed: no holes through the back slope after the clamp.
- Ridge stacks on thatch can look busy (1009).
- Interiors of the new forms are hollow shells with floors only.
