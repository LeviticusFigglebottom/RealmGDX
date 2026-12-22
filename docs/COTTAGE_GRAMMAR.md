# COTTAGE_GRAMMAR — the M3 house grammar (contract + results)

Status: **spike (fix-pass verified)**, 2026-12-12. Code: `spikes/cottages/` (its own Godot project and `bin/`). Track: GRAMMAR (GAME_PLAN §6 M3
"cottage grammar with a 24-cottage contact sheet"). Builds on `BuildingPlan` v2, `CottageBuilder`, `CottageInterior`
(copied from `game/world` at a3468d8, see `spikes/cottages/README.md`), SCALE.md, WALKABILITY.md, STRUCTURES.md §7,
CULTURES.md §7 and the biome `settlement` blocks.

## 1. Interface contract (other tracks code against this)

```gdscript
# spikes/cottages/grammar/cottage_grammar.gd   class_name CottageGrammar
static func plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan
static func build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary
# Lower-level cacheable pipeline used internally by build():
static func prefab(plan: BuildingPlan, opts := {}) -> Dictionary
static func stamp(plan: BuildingPlan, pf: Dictionary, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary
```

### 1.1 `b`: one entry of `SiteDescriptor.buildings` (chronicle `get_site_descriptor`, schema `realm-site-descriptor/1`)

| key | type | used for |
|---|---|---|
| `type` | String | STRUCTURES type id. Dwellings handled: `cottage`, `longhouse`, `croft`, `townhouse`, `smithy_house`, `shop_house`; also `farmstead` (→ `longhouse` or `cottage` by culture), `smithy` (→ `smithy_house`), `trading_post`/`general_store` (→ `shop_house`), `house`/`dwelling` (→ `cottage`). Anything else is refused (`plan_for` returns a `BuildingPlan` with `refused != ""`). |
| `role` | String | sim role (`dwelling`, `craft`, `commerce`…); breaks ties only. |
| `lot` | `[x0, z0, x1, z1]` voxels | the house must fit inside (gate: containment). Non-positive or unbuildably tiny lots are cleanly refused (`refused != ""`) rather than spilling voxels outside. |
| `storeys` | int | 1 or 2 asked for; the grammar may give 1.5 (loft) or downshift to 1.0 on a tight lot, never more than asked. |
| `condition` | int/float 0–255 **or** String | 255 = new (JSON-parsed floats are handled identically to ints). A String (`new`, `worn`, `burned`, `ruined`, `rebuilt`) overrides the derivation below. |
| `burn` | int/float 0–255 | `> 0` and no later `rebuilt` → `burned` (works even when `history` is empty). `ruined` + `burn > 0` (or un-rebuilt `"burned"` history) preserves fire-scarring on the ruin. |
| `flags` | `[String]` | `ruined` → `ruined`; `abandoned` → no household (unfurnished, at least `worn`, lamps/embers/windows extinguished, no flower boxes). |
| `owner` | int | household / person id: seeds the household (trade, size) when `b.household` is absent. |
| `plan_seed` | int (u32) | **the only randomness**. Every draw is `PlanRng(plan_seed).draw(name)`: counter-based, one named stream per decision, so adding a decision never moves another. |
| `history` | `[{tick, year, change, ...}]` | `expanded` (each adds an extension: lean-to, then a wing, then a porch), `burned`/`rebuilt` (rebuilt material band), `abandoned`/`reoccupied` (later `reoccupied` clears abandonment). |
| `style_culture` | int/float or String | the builder's culture (conquest layering); empty string or `null` falls back to `ctx.culture`. |
| `facing` | String (optional) | `north`/`south`/`east`/`west`: the lot side that faces the road. If absent, empty, `null`, or invalid: inferred from `ctx.roads` (nearest road segment) or `ctx.centre`, else `south`. |
| `household` | int (optional, extension) | sleepers (clamped to building capacity); else drawn from `owner`. |

### 1.2 `ctx`

`{culture: String|int (data/cultures id or _index order), biome: String (data/biomes id), wealth: int 0–3 or
"poor"|"common"|"wealthy"|"noble", era: "founding"|"growth"|"boom"|"decline"|"conquest"|"rebuild", generation: int ≥ 0
(style generation within the era), roads?: [{from:[x,z], end:[x,z]}], centre?: [x,z], variety?: float 0–1,
biome_adaptation?: float (0–1, overrides culture default for testing/conquest pinning), storeys_max?: float (optional cap)}`.

Precedence follows STRUCTURES §7.1: type → culture archetype → biome materials (chance `culture.biome_adaptation`
0.8, drawn on the plan stream) or culture `materials_default`; culture `biome_variants` override both → proportions,
motifs, ornament, colours always from the culture → era → wealth (culture `wealth_ladder.roof` & `wealth_ladder.infill`)
→ condition and history. All tokens across all 11 `data/cultures/*.json` and 37 `data/biomes/*.json` are mapped cleanly
(including subterranean `underdeep` `"none"` → stone `slab`, `flat_mud`/`adobe`/`vigas_flat` → `daub`, `dome` → `sand`,
`bone`/`fstem` frames, and `chained_isle` plinths).

### 1.3 `build(plan, world, origin, opts := {})`

- `plan`: treated as **immutable** (`prefab()` / `build()` never mutate `plan` in place, guaranteeing byte-identical repeated builds).
- `world`: a `VoxelVolume` (anything with `get_voxel/set_voxel/get_size`). It is written strictly inside `lot` (`out_of_lot == 0`).
- `origin`: `(lot_x0, ground_y, lot_z0)`: the lot's north-west corner and the ground line (first air voxel above the
  terrain). `build` levels a solid pad under the house and its approach (`>= 8` solid voxels deep under every stand even over
  thin terrain crusts and hollow cavities, clearing overhead rock shelves to sky), then stamps the house prefab rotated to `plan.facing`.
- The prefab is built in plan-local space (front = `+z`) from the plan alone, so it is byte-identical at any origin and can be
  cached by `(plan_seed, plan_rev, archetype_version, condition bucket)` (GAME_PLAN §4.11 streaming fit).
- Returns (all positions world voxels; if `plan.refused != ""`, returns `{refused = plan.refused}`):

```gdscript
{
  door_world_pos: Vector3i,        # centre of the front door opening, threshold stand level, in the wall plane
  door_facing: Vector3i,           # outward unit vector = the facing (0,0,1) south, (0,0,-1) north, (1,0,0) east, (-1,0,0) west
  facing: StringName,
  floors: [{y: int, walkable_cells_bbox: Rect2i (x, z)}],   # y = stand level (feet) of each floor still standing
  stair_links: [{from: Vector3i, to: Vector3i}],            # foot stand -> arrival stand, one per flight
  street: Vector3i,                # a stand 24 in front of the door, on the pad (where the walk flood starts)
  footprint: Rect2i,               # x/z bbox of every voxel written
  lot: Rect2i,
  hash: int,                       # 64-bit hash (SHA-256 first 8 bytes) of the raw prefab bytes (determinism)
  anchors: {doors, windows, lamps, hearth, chimney, uses, pieces, stairs, interior_log, interior_grid, ...},
  rooms: Dictionary,               # world-space Rect2i per room ("main", optional "wing", "lean", "up")
  local: {lo: Vector3i, hi: Vector3i, y0: int, dy: int, base: Vector2i},
  condition: StringName,
}
```

### 1.4 Example (verified directly in `G1_contract`)

```gdscript
var b := {type = "cottage", role = "dwelling", lot = [0, 0, 224, 224], storeys = 1, condition = 255, burn = 0,
		flags = [], owner = 7, plan_seed = 1096216914, history = [{year = -239, change = "founded"},
		{year = 12, change = "expanded"}], style_culture = "hearthfolk", facing = "east"}
var ctx := {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0}
var plan := CottageGrammar.plan_for(b, ctx)       # BuildingPlan (v2), plan.facing == &"east"
var info := CottageGrammar.build(plan, world, Vector3i(lot_x0, ground_y, lot_z0))
# info.door_facing == Vector3i(1, 0, 0); info.door_world_pos on the lot's east side; info.floors.size() == 1
```

## 2. Implementation summary

- **`spikes/cottages/grammar/plan_rng.gd` (`PlanRng`)**: pure counter-based SplitMix64 named-stream RNG (`draw(name, n)`). Adding or changing a decision never shifts any other stream.
- **`spikes/cottages/grammar/cottage_grammar.gd` (`CottageGrammar`)**:
  - Dwellings: `cottage`, `longhouse`, `croft`, `townhouse`, `smithy_house`, `shop_house` plus aliases `farmstead` (resolves to `longhouse` for `long`-dominant cultures such as `fjordfolk`/`clanfolk` and `cottage` for `rect`-dominant cultures such as `hearthfolk`), `smithy` → `smithy_house`, `trading_post`/`general_store` → `shop_house`, `house`/`dwelling` → `cottage`. Non-dwellings (`temple`, `keep`, `windmill`, `gallows`, etc.) and unbuildably small/degenerate lots return `plan.refused != ""`.
  - Reads `data/cultures/<id>.json`, `data/cultures/_shared.json`, and `data/biomes/<id>.json` via resilient `data_dir()` path resolution (searching executable `/data`, `../data`, `../../data`, warning loudly on missing data).
  - Enforces architectural and `SCALE.md` invariants across all 11 cultures × 37 biomes: monolithic masonry/stone framing for `wellfolk`, `imperial`, `clanfolk`, and `forgefolk` (no English Tudor half-timbering on desert/Mediterranean/basalt dwellings), spaced non-glasshouse facades (`<= 50%` window bays, never `>= 3` consecutive windows), `SCALE.md H3` `pitch >= 1.15` enforced post-jitter on `1.5`-storey lofts, `1.5`-storey-only non-hipped dormers clear of ridge chimneys, no stepped gables on thatch, no hipped roofs with gable chimneys, no red-brick chimneys on basalt/drystone/sandstone cultures, L/T-wing doors kept clear of side eaves, 24-voxel smithy lean-tos, and culture-specific interior floor materials.
  - `stamp()` validates facing, levels uneven ground cleanly (filling beneath thin terrain crusts to `>= 8` solid voxels and clearing overhead cliffs to sky), and clips all written voxels strictly to `lot`.
- **`spikes/cottages/grammar/cottage_condition.gd` (`CottageCondition`)**:
  - Applies `new` (+ subtle `decline` patina), `rebuilt` (historic plinth soot alongside fresh timber, upper material band, and ladder-upgraded roof), `worn` (roof moss, damp plinth, soot), `abandoned` (dims/breaks panes, extinguishes all lamps/embers/flower boxes even on forced `new`/`rebuilt`), `burned` (collapsed upper deck/roof, capped chimney stump instead of freestanding spire, blackened plaster & charred timber skeleton, natural multi-scale scorched ash/char floor), and `ruined` (crumbled moss-capped walls, rubble drifts, fire-scarring when `burn > 0` or un-rebuilt fire history).
  - Uses door inward normal `-d.n` in `_clear_door_leaf()` and runs a 6-connected ground-support BFS prune seeded from `y >= c.y0` so `0` floating voxels survive.
- **`spikes/cottages/world/{cottage_builder,cottage_interior,interior_host,bedroom_kit,dungeon_kit}.gd`**:
  - `CottageBuilder`: roof thickness `maxi(_thatch, ceili(maxf(_pitch, hip_pitch)) + 1)` across all tiled/slate/shingle/sand/daub main & wing roofs (eliminating floating roof seams on `1.0 < pitch <= 1.25`), gabled porch peak clamped below upper-floor sill, seated chimney pots, and 6-connected braces.
  - `InteriorHost` & `BedroomKit`: culture-adapted interior wood, quilt, and rug alias palettes across all 11 cultures (staying within the 247/255 `VoxelPalette` budget) plus woven carpets for `imperial`, `wellfolk`, and `steppe_riders` and subtle tack-dot quilts.
  - `CottageInterior`: dynamic room-union grid covering 100% of every L/T wing and lean-to (`anchors.interior_grid`), zero `BuildingPlan` mutation, 6-connected `_plank_stack`, `W = 16` stairs exclusively (`S3 >= 16`) with entry-strip, ridge-chimney, and upper-loft V6 standing-area checks, essential vs optional standing-area margins, lengthwise/eaves bed & double-pallet fallbacks, prioritized smithy/shop workstations (with smithy pieces grouped around the placed forge inside the lean-to), high shelves compatible with `plate = 44`, and full tracking of both wall and free-standing solid pieces for clipping checks.

## 3. Commands

Run from PowerShell at the repository root. On a fresh checkout without `spikes/cottages/.godot/`, run `--headless --import` once so Godot registers the `realm_voxel` GDExtension (`VoxelVolume`):

```powershell
# 0. One-time fresh checkout prerequisite (registers GDExtension classes)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --import --path spikes/cottages

# 1. Automated verification gates + 16 negative controls (headless, exit code 0 = all pass)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --fixed-fps 60 --path spikes/cottages --script res://tools/gates.gd

# 2. Windowed 24-cottage exterior & interior contact sheets
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --path spikes/cottages --fixed-fps 30 --script res://tools/render_sheets.gd
```

Machine-readable gate output: `spikes/cottages/results/gates.json`.

## 4. Gate results (2026-12-12, all 24 showcase cottages + sweep + stress)

Authoritative run: `exit code 0`, **`0` failed gates**, **`16/16` negative controls caught**, `688,517 ms` (`spikes/cottages/results/gates.json`):

| Gate | Status | Measured result | Negative control(s) | Control status |
|---|---|---|---|---|
| **G1 Contract & sweep** | **PASS** | `24/24` showcase entries (`11` cultures, `18` biomes), `0` errors; §1.4 example runs cleanly; `farmstead` dispatches by culture; `112×104` (hearth & imperial) & `96×96` tight lots build & walk cleanly; `5` condition/history transitions + JSON float round-trip + empty `style_culture` fallback pass; **`1,221/1,221`** `11 cultures × 37 biomes × 3 tiers` architectural sweep plans pass with `0` errors | (1) 4 non-dwellings (`temple`, `keep`, `windmill`, `gallows`) <br>(2) 4 tiny/degenerate lots (`64×64`, `80×80`, `160×80`, `0×0`) | **PASS (2/2)** (`4/4` refused; `4/4` refused) |
| **G2 Determinism** | **PASS** | `24/24` plan JSON identical, `24/24` raw prefab bytes & hashes identical, **`24/24` frozen-plan non-mutation** (+ seed `82000` rebuild), **`24/24` true voxel-level origin invariance** (shifted world voxel & anchor equality) | Flip `plan_seed ^ 1` on all 24 | **PASS** (`24/24` hashes differ) |
| **G3 Distinctness** | **PASS** | `276` pairs: `min = 0.306`, `mean = 0.558`, `max = 0.708` (threshold `>= 0.15`), `0` dup hashes, `0` dup feature sigs; closest `09_clan_alpine` vs `19_worn_decline` (`sil=0.237`, `mat=0.311`, `feat=0.391`); **`8` distinct interior floor palettes across `11` cultures** | Inject duplicate of cottage 0 | **PASS** (`min = 0.0000`, `dup_hashes = 1`) |
| **G4 Walkability (`SCALE.md` + `walk_rule.gd`)** | **PASS** | **`24/24` showcase houses + `12/12` unseen stress cases OK (`0` violations)**: V1/V2 doors, D3 steps + `WalkRule.can_step`, V3 ground rooms, V4/V7/H1/S1/`S3 >= 16` (`10/10` stair houses + voxel clear-width check), V6 standing area, V8 use points, **real-voxel V10 window head `>= 22`**, V11/V12 furnishing & beds, V13 `0` overhangs, **`30/30` beds backed by solid wall**, 100% `interior_grid` room enclosure, smithy `forge`/`anvil`/`quench` cohesion in lean-to | (1) Block door (`7` viols) <br>(2) Block stair (`3` viols, S3 voxel width `4<16`) <br>(3) Ceiling `+27` over stair (`3` viols, V7 `27<32`) <br>(4) Remove wall behind bed (`1` viol, `0/24`) <br>(5) Lower window head to `+17` (`1` viol, V10 `18<22`) | **PASS (5/5)** |
| **G5 Orientation** | **PASS** | `24/24` oriented OK; all 4 facings (`south`, `east`, `west`, `north`) exercised; `ctx.roads` (4 cardinals) + `ctx.centre` inference `5/5`; invalid/empty/null `facing` fallback (`""`, `null`, `"northeast"`) `3/3` | Stamp `south` plan with `force_facing = north` | **PASS** (`5` orientation errors caught) |
| **G6 Geometry (containment, floating, clipping, terrain)** | **PASS** | `out_of_lot = 0`, `floating = 0` (6-connected from ground), `piece_clipping = 0` (all wall + free-standing pieces), `pad_hollow = 0` (over uneven +3 bump, -5 pit, 1-vox crust over hollow cavity), `overhead_cliff = 0` across all 24 houses | (1) 1 out-of-lot voxel (`1` caught) <br>(2) 8 floating voxels (`8` caught) <br>(3) Overlapping piece (`768` overlap cells caught) <br>(4) 5-vox cavity under street (`5` caught) | **PASS (4/4)** |
| **G7 Collision coverage (`build_collision`)** | **PASS** | `24/24` houses OK; **`245,053 / 245,053`** reachable stands hit Godot `StaticBody3D` collision within **`±0.005 m` (`max_err = 0.00000 m`)**, `0` missing | Omit `build_collision` on cottage 0 | **PASS** (`11,702 / 11,702` stands missed, 100% caught) |
| **G8 Multiplayer-ready static lint** | **PASS** | `13` scripts scanned (`grammar/`, `world/`, `world/plans/`), `0` player-singleton or unseeded global RNG hits | Synthetic source with `Player.instance` + `randomize()` + `randf()` | **PASS** (`3` violations caught) |

### 4.1 Fix-pass defects resolved & locked under regression gates

Every CONFIRMED and PLAUSIBLE finding from the independent verification pass was reproduced before editing, fixed, and locked into `gates.gd`:
1. **Floating hipped roofs (`6,080` vox on `1.0 < pitch <= 1.25`) & floating `_plank_stack` (`100` vox)**: fixed tiled-roof thickness across all pitches in `cottage_builder.gd` and added 6-connected step voxels in `_plank_stack`; both repros now run in `G4` stress + `G6` (`floating = 0`).
2. **In-place `BuildingPlan` mutation (`plan.interior.household = placed`)**: removed mutation; locked under `G2` frozen-plan check across all 24 houses + seed `82000`.
3. **`CottageInterior` grid truncation (`28.6%` of L/T wings, `5.3%` of smithy lean-tos)**: dynamic room-union grid + `_in(q)` bounds checks; locked under `G4` `GRID_TRUNC` check on all houses.
4. **Invalid/empty `facing` spilling `59,872` voxels & tiny/tight lots spilling up to `31,304` voxels**: strict facing validation, `_fit()` storey downshift & clean refusal of tiny/zero lots, and lot clipping in `stamp()`; locked under `G1_neg_tiny_lots`, `G5` invalid-facing fallback (`3/3`), and `G6` containment.
5. **Broken condition/history transitions & JSON float corruption**: fixed `burn > 0` without history, `burned + ruined` fire-scarring, `abandoned`/`reoccupied` history, `rebuilt + abandoned` dimming, JSON float `style_culture` & `wear`, and empty `style_culture` fallback; all locked in `G1`.
6. **Uneven terrain pad cavities & overhead cliffs**: `stamp()` solidly fills beneath thin crusts (`>= 8` deep) and clears overhead rock shelves to sky; locked in `G6` + `G6_neg_pad_cavity`.
7. **Design & interior fidelity**: eliminated 1-storey/hipped dormers (including Showcase #19), enforced `H3` `pitch >= 1.15` post-jitter on lofts (`02`, `23`), mapped `underdeep` `"none"` to stone slabs (no underground thatch), removed Tudor timbering from `wellfolk`/`imperial`, removed red-brick chimneys from `forgefolk`/`clanfolk`/`wellfolk`, prevented crow-stepped gables on thatch and lopsided hipped+gable chimneys, spaced facades (no glasshouses), added 11-culture interior palettes + woven carpets, widened smithy lean-tos to `24` so all 4 smithy workstations stay cohesive inside the workshop, kept L-wing doors clear of side eaves, capped burned chimney stumps, replaced calico scorch banding with fine multi-scale grain, and expanded `showcase_24.gd` to cover all **11 cultures and 18 biomes**.
8. **Hardened gates**: replaced tautological checks with real voxel V10 measurement + negative control, true shifted-voxel G2 origin invariance, `S3 >= 16` + voxel clear-width verification, free-standing piece tracking + `G6_neg_piece_clip`, and `0.005 m` G7 height tolerance.

## 5. Contact sheets & visual inspection

Both windowed sheets (`3240 × 1520` px, 6 × 4 grid, rendered in Godot 4.8 Forward+) and full-resolution 2 × 2 quadrant zoom crops were viewed directly via `read_file`:

- **Exterior sheet**: `spikes/cottages/results/contact_sheet_exterior.png`
  - Every exterior tile is stamped in its actual rotated cardinal facing (`S`/`E`/`W`/`N`) with road-aligned approach paths and unoccluded doors (including `07` and `18` T-plans).
  - All 11 cultures read distinctly: half-timbered limewash/ochre/flint `hearthfolk` (`01`–`05`, `18`, `20`, `21`, `23`), dark-log green turf `fjordfolk` (`06`–`07`), drystone & alpine ashlar/slate hipped `clanfolk` (`08`–`09`, `19`, `24`), monolithic whitewash/stone terracotta-tiled `imperial` (`10`–`11`), tall brick crow-stepped `fenfolk` (`12`), flat-hipped pale felt/daub `steppe_riders` (`13`), steep mossy shingle `hedgefolk` (`14`), dark volcanic basalt `forgefolk` smithy with matching basalt chimney (`15`), monolithic warm sandstone & woad-shuttered `wellfolk` oasis home (`16`), reed-thatched `canopy_kin` longhouse (`17`), and dark stone slab-roofed `goblin_warren` underdeep den (`22`).
  - Condition progression reads cleanly: worn mossy slate croft without dormer collision (`19`), symmetric hipped unlit abandoned 2-storey shop (`20`), fresh-oak rebuilt cottage (`21`), soot-blackened burned timber shell with capped chimney stump (`23`), and moss-capped crumbled drystone ruin (`24`).
- **Interior sheet**: `spikes/cottages/results/contact_sheet_interior.png`
  - Matching 6 × 4 isometric dollhouse cutaways with Ground | Upper side-by-side splits for all 10 multi-storey houses (`02`, `03`, `04`, `05`, `07`, `10`, `11`, `12`, `14`, `20`).
  - Cultural interior palettes read clearly at a glance: honey-oak `hearthfolk` quilts, dark timber & fur pelts in `fjordfolk`, cool grey stone & teal rugs in `clanfolk`, pale ashlar & crimson/gold woven carpets in `imperial`, pale daub & crimson carpet in `steppe_riders`, dark basalt & amber rug in `forgefolk`, warm sandstone & woad-blue woven carpet in `wellfolk`, and moody stone/oak in `goblin_warren`.
  - All L/T wings (`01`, `07`, `13`, `14`, `18`) are furnished cleanly right to their front walls; both smithies (`04`, `15`) group forge, anvil, quench trough, and tools inside their lean-tos; both shops (`05`, `11`) place counters by the door; `05`'s upper chimney stands clear of the stairwell; uninhabited shells (`20`, `23`, `24`) remain unfurnished with natural scorched ash (`23`) and mossy rubble (`24`) floors.

### 5.1 The 24 showcase cottages (exact values from `gates.json`)

| # | id | type → role | culture | biome | massing | st | wealth / era | condition | roof | walls | floor | facing | floors/stairs |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 01 | `01_hearth_meadow` | `cottage` → `cottage` | `hearthfolk` | `temperate_meadow` | `L` 6x3@16 | 1.0 | W1 / `growth` | `new` | `thatch/gable/straw` | `rosewash/oak` | `plank` | `south` | 1/0 |
| 02 | `02_hearth_chalk_loft` | `cottage` → `cottage` | `hearthfolk` | `chalk_downs` | `rect` 5x4@16 | 1.5 | W2 / `growth` | `new` | `slate/gable/slate` | `flint/doak` | `plank` | `east` | 2/1 |
| 03 | `03_hearth_townhouse` | `townhouse` → `townhouse` | `hearthfolk` | `temperate_meadow` | `rect` 5x4@16 | 2.0 | W3 / `boom` | `new` | `slate/gable/slate` | `ochre/doak` | `plank` | `west` | 2/1 |
| 04 | `04_hearth_smithy` | `smithy` → `smithy_house` | `hearthfolk` | `pine_upland` | `rect` 6x3@16 | 1.5 | W1 / `growth` | `new` | `shingle/gable/shingle` | `plank/pinebark` | `plank` | `north` | 2/1 |
| 05 | `05_hearth_shop` | `trading_post` → `shop_house` | `hearthfolk` | `blossom_vale` | `rect` 6x4@16 | 2.0 | W2 / `boom` | `new` | `slate/stepped/slate` | `ochre/oak` | `plank` | `south` | 2/1 |
| 06 | `06_fjord_longhouse` | `farmstead` → `longhouse` | `fjordfolk` | `taiga` | `rect` 7x3@18 | 1.0 | W1 / `growth` | `new` | `thatch/gable/turf` | `logwall/pinebark` | `wood` | `south` | 1/0 |
| 07 | `07_fjord_birch` | `cottage` → `cottage` | `fjordfolk` | `birch_hills` | `T` 5x4@17 | 1.5 | W1 / `growth` | `new` | `thatch/gable/turf` | `plank/pinebark` | `wood` | `east` | 2/1 |
| 08 | `08_clan_croft` | `croft` → `croft` | `clanfolk` | `highland_moor` | `rect` 4x3@16 | 1.0 | W0 / `founding` | `new` | `thatch/hipped/turf` | `drystone/drystone` | `drystone` | `west` | 1/0 |
| 09 | `09_clan_alpine` | `longhouse` → `longhouse` | `clanfolk` | `alpine` | `rect` 7x3@16 | 1.0 | W3 / `growth` | `new` | `slate/hipped/slate` | `ashlar/ashlar` | `drystone` | `north` | 1/0 |
| 10 | `10_imperial_town` | `townhouse` → `townhouse` | `imperial` | `karst` | `rect` 5x3@20 | 2.0 | W3 / `boom` | `new` | `tile/gable/tile` | `whitewash/ashlar` | `ashlar` | `south` | 2/1 |
| 11 | `11_imperial_conquest` | `general_store` → `shop_house` | `imperial` | `temperate_meadow` | `rect` 6x4@20 | 1.5 | W2 / `conquest` | `new` | `tile/gable/tile` | `found/found` | `ashlar` | `east` | 2/1 |
| 12 | `12_fen_stepped` | `townhouse` → `townhouse` | `fenfolk` | `fen` | `rect` 5x4@16 | 2.0 | W3 / `growth` | `new` | `slate/stepped/slate` | `brick/oak` | `plank` | `south` | 2/1 |
| 13 | `13_steppe_camp` | `cottage` → `cottage` | `steppe_riders` | `steppe` | `T` 5x3@16 | 1.0 | W1 / `growth` | `new` | `slate/hipped/daub` | `canvas/wood` | `daub` | `west` | 1/0 |
| 14 | `14_hedge_witchwood` | `cottage` → `cottage` | `hedgefolk` | `witchwood` | `L` 6x3@16 | 1.5 | W1 / `growth` | `new` | `shingle/gable/shingle` | `plank/goak` | `plank` | `south` | 2/1 |
| 15 | `15_forge_smithy` | `smithy_house` → `smithy_house` | `forgefolk` | `ashlands` | `rect` 5x3@16 | 1.0 | W2 / `growth` | `new` | `slate/gable/slab` | `basalt/basalt` | `basalt` | `north` | 1/0 |
| 16 | `16_well_oasis` | `cottage` → `cottage` | `wellfolk` | `oasis` | `rect` 6x4@16 | 1.0 | W2 / `growth` | `new` | `slate/gable/sand` | `sand/sand` | `sand` | `west` | 1/0 |
| 17 | `17_canopy_jungle` | `longhouse` → `longhouse` | `canopy_kin` | `jungle` | `rect` 8x3@18 | 1.0 | W1 / `growth` | `new` | `thatch/gable/reedthatch` | `daub/goak` | `plank` | `south` | 1/0 |
| 18 | `18_hearth_tplan` | `farmstead` → `cottage` | `hearthfolk` | `mixed_forest` | `T` 5x4@16 | 1.0 | W2 / `growth` | `new` | `shingle/gable/shingle` | `ochre/doak` | `plank` | `south` | 1/0 |
| 19 | `19_worn_decline` | `croft` → `croft` | `clanfolk` | `coastal_cliffs` | `rect` 4x3@16 | 1.0 | W0 / `decline` | `worn` | `slate/hipped/slate` | `found/found` | `drystone` | `east` | 1/0 |
| 20 | `20_abandoned_2st` | `shop_house` → `shop_house` | `hearthfolk` | `temperate_meadow` | `rect` 6x3@16 | 2.0 | W1 / `decline` | `worn` (abandoned) | `thatch/hipped/thatch` | `rosewash/goak` | `plank` | `south` | 2/1 |
| 21 | `21_rebuilt_cottage` | `cottage` → `cottage` | `hearthfolk` | `temperate_meadow` | `rect` 6x3@16 | 1.0 | W1 / `rebuild` | `rebuilt` | `slate/gable/slate` | `rosewash/freshoak` | `plank` | `south` | 1/0 |
| 22 | `22_goblin_underdeep` | `cottage` → `cottage` | `goblin_warren` | `underdeep` | `rect` 4x4@16 | 1.0 | W1 / `growth` | `new` | `slate/gable/slab` | `drystone/drystone` | `goak` | `north` | 1/0 |
| 23 | `23_burned_house` | `cottage` → `cottage` | `hearthfolk` | `temperate_meadow` | `rect` 6x4@16 | 1.5 | W1 / `decline` | `burned` | `thatch/gable/straw` | `ochre/oak` | `plank` | `south` | 1/0 |
| 24 | `24_ruined_cottage` | `cottage` → `cottage` | `clanfolk` | `highland_moor` | `rect` 5x4@16 | 1.0 | W1 / `decline` | `ruined` | `thatch/hipped/thatch` | `drystone/drystone` | `drystone` | `south` | 1/0 |

## 6. Known limitations / deferred beyond M3 spike

- **Zero gates failing** (`0` failures across G1–G8, all 16 negative controls, all 12 unseen stress cases, and all 1,221 culture×biome sweep plans).
- **Non-rectangular culture shell geometry** (M8+/M12+): round yurts (`steppe_riders`), true open-courtyard/dome shells (`wellfolk`), subterranean carved cavern portals (`goblin_warren`), and raised stilt decks with exterior stair ramps (`canopy_kin`/`fenfolk` mangrove/shore) currently use the rectangular/L/T frame-first builder with culture-authentic proportions, flat/steep roofs, monolithic materials, and cultural interiors; dedicated non-rect shell ops belong to the M8/M12 biome expansion.
- **3-storey townhouses**: `CottageBuilder` currently supports `1.0`, `1.5`, and `2.0` storeys (`storeys > 2.0` clamps to `2.0`).
- **Physics walk-through controller**: G4 verifies 3D capsule walkability + `WalkRule` approach and G7 verifies 100% live Godot `build_collision` coverage across all 245,053 reachable stands within `±0.005 m` (`max_err = 0.00000 m`); driving the full `PlayerController` actor through rotated cottages runs at M3 integration when `spikes/cottages` merges with the release rig.
- **Performance**: `gates.gd` takes ~11.5 min (`688 s`) across all 24 houses, 12 unseen stress builds, 3 tight-lot builds, 1,221 sweep plans, determinism/origin-invariance rebuilds, and 16 negative controls because `CottageInterior._wall()` and `_Walk3D` run in pure GDScript (single-cottage build is ~1.5–2 s). Moving interior BFS or flood checks to C++ is a clean future optimization when scaling to full town streaming.
