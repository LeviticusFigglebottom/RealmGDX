# Settlement interior blueprints (cloud S)

The interior twin of the dungeon room contract (BLUEPRINTS.md): which rooms a settlement building of a type, wealth and
trade has, where they sit relative to each other, and what each room looks like inside, as data, with a validator in
Python and in GDScript and a theme-neutral reader. Nothing here builds voxels or changes a settlement plan; the PC
settlement / worldgen lane decides when to call it (section 7 is a proposal).

The owner's rule: interiors must not be cramped. The rules below make that a gate: every way between furniture is either
closed (too narrow to enter) or at least `interior.way_w` (0.9 m) wide, the reached standing floor is at least half of
the empty room's, doors keep their D4 / D2 zones, hearths, ovens and counters keep their fronts.

## 1. Files

| file | what |
|---|---|
| `data/themes/fantasy/interiors/blueprints.json` | `realm-interior-blueprints`: wealth tiers and aliases, vocabulary, trades, 33 building programmes, 56 room blueprints |
| `data/themes/fantasy/interiors/props.json` | `realm-interior-props`: 94 interior props over `dungeons/props.json` (same record shape, plus `keep_front`, `through`, `use`); `extend` adds interior keys to dungeon props (`hearth`, `oven`, `forge`, `altar`, `cauldron`, `anvil` fronts; `ladder`, `stair_flight` pass the ceiling) |
| `data/dungeons/play_space.json` | the `interior` block: keys added at its end (section 4) |
| `game/world/interiors/interior_blueprints.gd` | `InteriorBlueprints`: data, validate / lint, programmes_for, rooms_for, pick, pick_variant, realize, wealth_name |
| `game/world/interiors/tests/test_interior_blueprints.gd` | headless test (23 checks), in `tools/ci/run_godot_headless_ci.ps1` |
| `game/world/interiors/tests/fixtures/interior_parity.json` | the clear-floor share of all 1008 realisations, written by the Python lint; the GDScript test must reproduce it (+-0.0015) |
| `tools/interior_blueprints/interior_lint.py` | the Python validator (`--check`, `--doc`, `--parity`, `--coverage`) |
| `tools/interior_blueprints/fixtures/` | `base_ok.json` (clean) and one planted fault per rule (`I01_schema.json` ... `I12_sight.json`, plus `I04_keep_clear.json`) |
| `tools/interior_blueprints/tests/test_interior_lint.py` | pytest (27 tests) |

Gates: `tools/ci/data_tools_ci.sh` (24) runs the pytest suite and `interior_lint.py --check` (which also fails when the
parity fixture is stale); the Godot suite runs `test_interior_blueprints`.

## 2. Frame and units

Metres, 16 voxels a metre (SCALE.md); capsule radius 0.28 m. Canonical frame as BLUEPRINTS.md section 1: the room is `w`
along x (west to east) and `d` along z (north to south), the **main entrance on the south wall**. Points are normalised
`[u, v]` (u 0 = west wall, v 0 = north wall). Facings `n s e w in out door`: the way the prop's front looks; a prop's
`size [w, d, h]` is in its own frame with the front to +z, so `e` / `w` swap w and d. `realize` returns metres in the
canonical frame, then applies `xform {mirror, turn}`: mirror flips x; `turn` 90 / 180 / 270 moves the main entrance to
the west / north / east wall (w and d swap for 90 and 270).

Placement, chosen so that a blueprint holds over its whole size range:

- `"at": [u, v]` scales with the room. `"anchor": "wall:<side>"` keeps the piece flush on that wall (its other axis
  still scales); `"corner:<ns><ew>"` keeps it in the corner.
- `"by": {"of": k, "side": "n|s|e|w", "gap": m, "along": m}` puts the piece against side `side` of prop `k` (an earlier
  index), `gap` metres off, shifted `along` metres; it moves with prop `k` at every size (a bench at its table, a chest at
  the bed's foot). Removing prop `k` removes the pieces placed by it.
- `"repeat": {"n": 3, "step": [dx, dz]}`: copies at a fixed metre step (rows of benches, a ward's cots).
- Spots (`work`, `sleep`, `loot`, `lights`) are `{"at": [u, v]}` or `{"of": k, "side": s, "off": m, "along": m}`: off
  prop `k`'s side (default its front), so the cook's spot follows the fire wherever it stands.

## 3. Schema

Document keys:

| key | meaning |
|---|---|
| `wealth` | `order` (the four tiers: poor, common, well_off, rich) and `aliases` (the game's other words: `0`-`3` from the settlement planner's int wealth, `wealthy` / `modest` / `middling` from BuildingPlan, CottageGrammar and InteriorKitAssembler) |
| `vocab` | `changes`, `door_kinds`, `light_kinds`, `hung_light`, `loot_kinds`: the words the rules accept (data, so the core code names none) |
| `sleep_purposes`, `work_purposes` | purposes whose blueprints must have sleep / work spots (I11) |
| `coverage` | minima I10 checks: `blueprints_min` 40, a home programme for every wealth tier, a programme of every kind |
| `trades` | trade id -> `roles` (the game's resident roles: hamlet_roles.json `resident_roles` / `work_order`, BuildingPlan.ROLES), `types` (its work building types), `economy` (settlement_rules.json trade ids) |
| `buildings` | programme id -> `kind` (home, trade, shop, inn, hall, temple, care, store), `home`, `types` (building type ids of the game: structures/types.json, settlement_rules.json, hamlet_roles.json), `wealth`, `trades` (`*` = any), `rooms` [{`purpose`, `count` [lo, hi], `storey` ground/upper/cellar/any, `wealth` (optional: the room only at these tiers), `required`}], `near` (pairs one door apart), `far` (pairs never adjacent), `doc` |
| `blueprints` | the room blueprints |

Blueprint keys (required in bold):

| key | meaning |
|---|---|
| **`id`**, **`purposes`**, **`buildings`** (programme ids or `*`), **`wealth`** (tiers or `*`), `trades` | what it serves; `trades` is a preference (`pick` takes a trade's own blueprints first) |
| **`size`** | `{w, d, h}` ranges in metres |
| **`entrances`** | `[{side, at, w, kind: front/back/internal/stair/hatch, main, leaves, leaf}]`; exactly one `main` |
| **`props`** | `[{prop, at / by, facing, anchor, purpose, repeat}]`; `prop` is the prop id (the readers also take `id`, the dungeon blueprint key, but `id` in a list of records is a definition to datalint U201, which fails on a room with two benches); `purpose` is a short word (cook, sleep, store, sell, worship, ...) |
| **`lights`** | `[{kind, at / of, h}]` |
| `sight` | `[[[u, v], [u, v]]]`: lines from the door a player sees along |
| **`work`**, `sleep`, **`loot`** | NPC work spots and sleep spots (standing points), loot / stash spots (`kind`: chest, strongbox, stash, hidden, shelf, loose, till, offering) |
| `public`, `customer` | a public room (shop, taproom) and its customer path from the street door past the counter |
| `store` | a store room: the lower clear-floor band applies |
| **`variants`** | `[{id, weight, add, remove, swap}]` (`add` holds piece records as `props`), at least 2 |
| **`change`** | one block per `vocab.changes`: `poverty`, `fire`, `abandoned`, `new_owner`, `siege`, `famine`; each `{add, remove, swap, note}` plus flags the dresser reads (`char`, `dust`, `loot: hidden`, `empty_stores`) |
| `doc` | one line on the room |

`swap {old: new}` replaces a piece by another in the same place (a new owner's ledger desk where the cupboard stood; a
famine's empty shelf where the cheese rack was). Changes and variants add only floor dressing that does not block
(ash, debris, buckets, empty sacks, cobwebs, soot) unless the addition is placed `by` a piece, so a change never makes a
room cramped; the validator checks every change at both sizes anyway.

## 4. Bands (`play_space.json` `interior`, keys added at the end of the block)

| key | value | source |
|---|---|---|
| `door_w` | 1.0 | (existing) every doorway |
| `room_h_min` | 2.4 | (existing) room clear height |
| `way_w` | 0.9 | (existing) clear way between furniture |
| `ceiling_h2` | 2.125 | SCALE H2 (34 voxels) |
| `clear_share_min` | 0.5 | reached standing floor / standing floor of the empty room |
| `clear_share_store` | 0.35 | the same for store rooms (pantry, store, cellars) |
| `use_reach` | 0.6 | how near a reached standing point a loot spot (and, for I06, a spot) must be (SCALE R4 is 0.5 to a use point) |
| `gap_tight` | 0.5 | a gap under the capsule's diameter (0.56) cannot be entered: it counts as touching |
| `lamp_bottom_min` | 2.0 | SCALE H4 |
| `eye_h` | 1.34 | SCALE section 0 (first-person eye) |
| `door_keep_extra` | 0.25 | SCALE D4: the keep-clear zone is (w + 4 voxels) wide |

`furnish.cell` (0.25), `furnish.capsule_r` (0.28) and `furnish.door_keep_clear` (1.0, SCALE D4 14 voxels rounded up) are
shared with the dungeon blueprints.

## 5. The rules

Every blueprint is realised at its smallest and its largest size, as drawn and in every variant and every change (18-20
realisations each, 1008 in all); each realisation must pass I04-I09 and I12.

| id | rule |
|---|---|
| I01 | schema: required keys, ranges, unique ids, known prop ids (also swap targets), facings, sides, anchors, `by` / `of` references to earlier props, known programmes, wealth tiers, door / light / loot kinds |
| I02 | every point (props, lights, spots, customer path, sight ends) inside [0, 1] |
| I03 | heights: room height >= max(SCALE H2, `room_h_min`); a hung lamp's bottom >= `lamp_bottom_min` and under the ceiling; every prop (except those passing the ceiling) at least 0.1 m under it |
| I04 | doors and fronts: every doorway >= `door_w` and inside its wall; no blocking prop in a doorway's keep-clear zone (`door_keep_clear` deep, or the leaf's width if more (D2 swing), x (w + `door_keep_extra`)); no blocking prop in the `keep_front` zone of a hearth, oven, kiln, counter, altar (SCALE R5) |
| I05 | walk: on a 0.25 m grid with walls and blocking props dilated by the capsule radius, the main entrance reaches every other entrance, every work and sleep spot (a standing point within one cell), every loot spot (within `use_reach`) and every customer-path point, and the customer path's segments are walkable |
| I06 | way: the same walk with a body of half `way_w`: every entrance, every work and sleep spot and the customer path are reached by a way at least 0.9 m wide |
| I07 | not cramped, gaps: between two blocking props, or a blocking prop and a wall, the gap is either <= `gap_tight` (no body enters it) or >= `way_w`; a gap other props fill (>= 80 %) is not a gap |
| I08 | blocking footprints do not overlap; every prop inside the walls |
| I09 | not cramped, floor: the reached standing floor is >= `clear_share_min` (store rooms `clear_share_store`) of the empty room's |
| I10 | programmes: every room of every programme has a blueprint at each wealth tier the room takes; near / far pairs name the programme's purposes; building types and trade roles exist in the game's data (Python); every trade has a programme; every blueprint serves a programme; coverage minima |
| I11 | spots: >= 1 loot spot; sleeping purposes have sleep spots, work purposes work spots; public rooms a customer path that starts within 1.5 m of a street door; >= 2 variants; all six changes |
| I12 | sight: no blocking prop taller than `eye_h` stands on a sight line |

Known limit: I07 is checked at the smallest and the largest size. Pieces placed by normalised `at` drift apart as the
room stretches, so a size between could leave a gap inside the band; pieces that must stay together are tied with
`by` or anchors (the drafting rule the shipped blueprints follow). The realiser does not snap.

## 6. Coverage

33 programmes, 56 blueprints, 44 room purposes, 19 trades. Every home tier has a home programme; every trade the brief
names (smith, baker, weaver, farmer, fisher, carpenter, tanner, brewer) and the others the game's data has (tailor,
cooper, potter, healer, herder, hunter, woodcutter, merchant, goldsmith, innkeep, priest) has a programme. Trade houses
take `home_room` when poor, `hall` and `bedroom` when better off.

| programme | kind | building types | wealth | trades | rooms (count, storey) | near / far |
|---|---|---|---|---|---|---|
| home_poor | home | croft, cottage, shepherd_hut, tenement, shanty | poor | * | home_room 1, store 0-1, loft 0-1 upper | home_room~store |
| home_common | home | cottage, croft, longhouse, townhouse, townhouse_row, farmstead | common | * | hall 1, bedroom 1-2 any, pantry 0-1, store 0-1, loft 0-1 upper | hall~pantry; hall~bedroom / bedroom≠store |
| home_well_off | home | townhouse, farmstead, longhouse, merchant_house | well_off | * | hall 1, kitchen 1, pantry 1, bedroom 2-3 upper, parlour 0-1, cellar 0-1 cellar, loft 0-1 upper | kitchen~pantry; kitchen~hall; cellar~kitchen; parlour~hall / bedroom≠kitchen |
| home_rich | home | manor_house, noble_mansion, merchant_house, fortified_manor | rich | * | hall 1, kitchen 1, pantry 1, cellar 1 cellar, solar 1 upper, bedroom 2-4 upper, servants_room 1, counting_room 0-1, parlour 0-1 | kitchen~pantry; kitchen~cellar; kitchen~hall; servants_room~kitchen; solar~bedroom; counting_room~solar; parlour~hall / bedroom≠kitchen; solar≠servants_room |
| lords_hall | hall | manor_house, fortified_manor, stone_keep, tower_house, motte_and_bailey | rich | * | great_hall 1, solar 1 upper, kitchen 1, pantry 1, cellar 1 cellar, bedroom 1-3 upper, servants_room 1, counting_room 0-1 | great_hall~kitchen; kitchen~pantry; kitchen~cellar; great_hall~solar; solar~bedroom / bedroom≠kitchen; solar≠servants_room |
| merchant_house | shop | merchant_house, exchange | well_off, rich | merchant | shop_floor 1, counting_room 1, store 1, cellar 0-1 cellar, hall 1, kitchen 1, bedroom 2-3 upper | shop_floor~store; shop_floor~counting_room; kitchen~hall / bedroom≠shop_floor; counting_room≠kitchen |
| shop_house | trade | shop_house, trading_post, general_store | poor, common, well_off | merchant | shop_floor 1, store 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | shop_floor~store / bedroom≠shop_floor |
| smith_house | trade | smithy, smithy_house | poor, common, well_off | smith | forge 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | forge~store / bedroom≠forge |
| bake_house | trade | bakery | poor, common, well_off | baker | bakehouse 1, bake_shop 0-1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | bakehouse~store / bedroom≠bakehouse |
| weaver_house | trade | weaver, dyeworks | poor, common, well_off | weaver | weaving_room 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | weaving_room~store / bedroom≠weaving_room |
| tailor_house | trade | shop_house, townhouse | poor, common, well_off | tailor | tailor_room 1, cloth_shop 0-1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | tailor_room~store / bedroom≠tailor_room |
| carpenter_house | trade | cottage, sawmill | poor, common, well_off | carpenter | joinery 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | joinery~store / bedroom≠joinery |
| cooper_house | trade | cooperage, cottage | poor, common, well_off | cooper | cooperage 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | cooperage~store / bedroom≠cooperage |
| tanner_house | trade | tannery | poor, common, well_off | tanner | tan_shed 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | tan_shed~store / bedroom≠tan_shed |
| brew_house | trade | brewery | poor, common, well_off | brewer | brewhouse 1, cellar 0-1 cellar, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | brewhouse~store / bedroom≠brewhouse |
| potter_house | trade | pottery, kiln_works | poor, common, well_off | potter | pottery 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | pottery~store / bedroom≠pottery |
| healer_house | trade | apothecary | poor, common, well_off | healer | stillroom 1, apothecary_shop 0-1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | stillroom~store / bedroom≠stillroom |
| fisher_house | trade | fishery, cottage, croft | poor, common, well_off | fisher | fish_shed 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | fish_shed~store / bedroom≠fish_shed |
| farm_house | trade | farmstead, longhouse, croft, barn | poor, common, well_off | farmer | barn_floor 1, byre 0-1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | barn_floor~store / bedroom≠barn_floor |
| herder_house | trade | shepherd_hut, longhouse | poor, common, well_off | herder | byre 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | byre~store / bedroom≠byre |
| hunter_house | trade | hunting_lodge, cottage | poor, common, well_off | hunter | larder 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | larder~store / bedroom≠larder |
| woodcutter_house | trade | charcoal_camp, cottage, sawmill | poor, common, well_off | woodcutter | wood_shed 1, home_room 1 (poor), hall 1 (common/well_off), bedroom 1-2 upper (common/well_off), store 0-1, loft 0-1 upper (poor/common/well_off) | wood_shed~store / bedroom≠wood_shed |
| goldsmith_house | trade | goldsmith | well_off, rich | goldsmith | goldsmith_shop 1, counting_room 0-1, kitchen 0-1, hall 1 (well_off/rich), bedroom 1-2 upper (well_off/rich), store 0-1, loft 0-1 upper (well_off) | goldsmith_shop~store / bedroom≠goldsmith_shop |
| inn_alehouse | inn | alehouse, tavern, longhouse | poor, common | innkeep | taproom 1, cellar 1 cellar, kitchen 0-1, dormitory 0-1 upper, bedroom 1 any | taproom~cellar; taproom~kitchen / bedroom≠taproom |
| inn_common | inn | tavern, inn, inn_house, wayside_inn | common, well_off | innkeep | taproom 1, kitchen 1, cellar 1 cellar, guest_room 2-6 upper, dormitory 0-1 upper, bedroom 1 any | taproom~kitchen; kitchen~cellar; taproom~cellar / guest_room≠kitchen; bedroom≠taproom |
| inn_fine | inn | coaching_inn, inn, caravanserai, posting_house | well_off, rich | innkeep | taproom 1, kitchen 1, cellar 1 cellar, pantry 1, parlour 1, guest_room 4-10 upper, bedroom 1 any | taproom~kitchen; kitchen~pantry; kitchen~cellar; parlour~taproom / guest_room≠kitchen; bedroom≠taproom |
| moot_hall | hall | moot_hall, council_hall, courthouse, market_hall | poor, common, well_off, rich | * | assembly_hall 1, counting_room 0-1, store 0-1 | assembly_hall~counting_room |
| guild_hall | hall | guildhall, exchange | common, well_off, rich | * | guild_hall 1, counting_room 1, kitchen 0-1, store 0-1, cellar 0-1 cellar | guild_hall~counting_room; guild_hall~kitchen / counting_room≠kitchen |
| chapel | temple | chapel, churchyard | poor, common, well_off, rich | priest | nave 1, vestry 0-1, priest_cell 0-1 | nave~vestry / priest_cell≠nave |
| temple | temple | temple, cathedral, twin_temple, monastery, temple_citadel | poor, common, well_off, rich | priest | nave 1, sanctum 1, vestry 1, priest_cell 1-4, kitchen 0-1 | nave~sanctum; sanctum~vestry / priest_cell≠nave; kitchen≠sanctum |
| shrine | temple | wayside_shrine, holy_well, grove_sanctuary, ancestor_hall | poor, common, well_off, rich | * | shrine_room 1 |  |
| care_house | care | almshouse, pilgrim_hospice, leper_house, plague_house | poor, common, well_off, rich | healer, priest | sick_ward 1-2, kitchen 1, priest_cell 0-1, store 0-1 | sick_ward~kitchen / priest_cell≠kitchen |
| storehouse | store | granary, warehouse | poor, common, well_off, rich | * | store 1-3, cellar 0-1 cellar | store~cellar |

| blueprint | purposes | wealth | size w x d x h (m) | entrances | props | variants | flags |
|---|---|---|---|---|---|---|---|
| home_room_gable_hearth | home_room | poor, common | 4.5-6.0 x 4.0-4.5 x 2.4-2.8 | front s | 6 | plain, cradle |  |
| home_room_centre_fire | home_room | poor | 5.0-6.5 x 4.5-5.5 x 2.6-3.2 | front s | 6 | plain, spinning |  |
| hall_common | hall | common, well_off | 5.0-7.0 x 4.5-5.5 x 2.5-3.0 | front s, internal e | 7 | plain, cupboard |  |
| hall_rich | hall | well_off, rich | 7.0-10.0 x 6.0-7.5 x 3.0-4.0 | front s, internal e, internal w | 8 | plain, display |  |
| bedroom_poor | bedroom | poor, common | 3.5-4.5 x 3.5-4.5 x 2.4-2.8 | internal s | 4 | two_pallets, cots |  |
| bedroom_common | bedroom | common, well_off, rich | 3.8-5.0 x 3.6-4.6 x 2.4-2.8 | internal s | 4 | plain, cradle |  |
| bedroom_well_off | bedroom | well_off, rich | 4.5-6.0 x 4.2-5.5 x 2.6-3.2 | internal s | 6 | plain, cradle |  |
| bedroom_rich | bedroom | rich | 5.5-7.5 x 5.0-6.5 x 3.0-3.8 | internal s | 7 | plain, dressing |  |
| loft_sleeping | loft | poor, common, well_off | 4.0-6.0 x 3.5-4.5 x 2.4-2.6 | hatch s | 3 | plain, apples |  |
| kitchen_common | kitchen | poor, common, well_off | 4.5-6.5 x 4.5-5.5 x 2.5-3.2 | internal s, back e | 5 | plain, barrel |  |
| kitchen_great | kitchen | well_off, rich | 7.0-9.5 x 5.5-7.0 x 3.0-4.0 | internal s, back e | 5 | plain, cauldron |  |
| pantry_shelves | pantry | * | 2.5-4.0 x 3.0-4.0 x 2.4-2.8 | internal s | 3 | plain, crocks | store |
| store_room | store | * | 3.0-6.0 x 3.0-5.0 x 2.4-3.5 | internal s | 4 | plain, crates | store |
| cellar_house | cellar | * | 3.5-7.0 x 3.5-6.0 x 2.4-3.0 | stair s | 3 | plain, wine | store |
| cellar_ale | cellar | * | 4.0-8.0 x 3.5-6.0 x 2.4-3.2 | stair s | 5 | plain, crates | store |
| parlour_fire | parlour | well_off, rich | 4.0-6.0 x 4.0-5.5 x 2.6-3.4 | internal s | 6 | plain, music |  |
| solar_study | solar | rich | 5.0-8.0 x 4.5-6.5 x 3.0-4.0 | internal s | 7 | plain, chest |  |
| counting_room_desk | counting_room | * | 3.5-5.5 x 3.5-5.0 x 2.4-3.2 | internal s | 5 | plain, chest |  |
| servants_bunks | servants_room | well_off, rich | 4.0-6.0 x 3.5-5.0 x 2.4-2.8 | internal s | 4 | plain, cots |  |
| byre_stalls | byre | * | 5.0-9.0 x 4.0-6.0 x 2.6-3.5 | front s, internal w | 5 | plain, barrel |  |
| forge_smithy | forge | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 6 | plain, whetstone | trades: smith |
| bakehouse_oven | bakehouse | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 5 | plain, barrels | trades: baker |
| weaving_room_looms | weaving_room | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 5 | plain, dyer | trades: weaver |
| tailor_room_table | tailor_room | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 6 | plain, dresser | trades: tailor |
| joinery_benches | joinery | * | 5.7-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 5 | plain, cooper | trades: carpenter |
| cooperage_staves | cooperage | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 6 | plain, casks | trades: cooper |
| tan_shed_vats | tan_shed | * | 6.0-8.5 x 5.5-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, racks | trades: tanner |
| brewhouse_tuns | brewhouse | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 5 | plain, two_casks | trades: brewer |
| pottery_wheel | pottery | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 5 | plain, two_shelves | trades: potter |
| stillroom_herbs | stillroom | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 6 | plain, sick_bed | trades: healer |
| fish_shed_salting | fish_shed | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 5 | plain, two_barrels | trades: fisher |
| barn_threshing | barn_floor | * | 6.0-9.0 x 5.5-8.0 x 3.0-5.0 | front s, internal e | 5 | plain, cart | trades: farmer |
| larder_game | larder | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 6 | plain, trap_store | trades: hunter |
| wood_shed_saw | wood_shed | * | 5.5-8.0 x 5.0-7.0 x 2.6-4.0 | front s, internal e | 4 | plain, two_stacks | trades: woodcutter |
| shop_floor_general | shop_floor | * | 5.5-8.0 x 5.0-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, crates | public (customer path); trades: merchant |
| shop_floor_market | shop_floor | * | 5.5-8.0 x 5.0-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, barrel | public (customer path); trades: merchant |
| bake_shop_counter | bake_shop | * | 5.5-8.0 x 5.0-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, trays | public (customer path); trades: baker |
| cloth_shop_bolts | cloth_shop | * | 5.5-8.0 x 5.0-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, finished | public (customer path); trades: tailor, weaver |
| apothecary_shop_jars | apothecary_shop | * | 5.9-8.0 x 5.0-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, herbs | public (customer path); trades: healer |
| goldsmith_shop_bench | goldsmith_shop | well_off, rich | 5.5-8.0 x 5.0-7.0 x 2.6-3.6 | front s, internal e | 5 | plain, scales | public (customer path); trades: goldsmith |
| taproom_alehouse | taproom | poor, common, well_off | 6.0-8.0 x 5.5-7.0 x 2.5-3.2 | front s, internal e | 6 | plain, stools | public (customer path); trades: innkeep |
| taproom_inn | taproom | common, well_off, rich | 8.0-11.0 x 6.5-8.5 x 2.8-3.6 | front s, internal e | 9 | plain, stools | public (customer path); trades: innkeep |
| taproom_hall | taproom | common, well_off, rich | 8.0-12.0 x 5.5-7.5 x 3.0-4.5 | front s, internal e | 7 | plain, barrels | public (customer path); trades: innkeep |
| guest_room_single | guest_room | * | 3.0-4.0 x 3.5-4.5 x 2.4-2.8 | internal s | 4 | plain, bunk |  |
| guest_room_good | guest_room | well_off, rich | 4.0-5.5 x 4.0-5.0 x 2.6-3.2 | internal s | 5 | plain, washstand |  |
| dormitory_bunks | dormitory | * | 5.5-8.0 x 4.5-6.0 x 2.4-3.0 | internal s | 5 | plain, beds |  |
| assembly_hall_moot | assembly_hall | * | 8.0-14.0 x 7.0-10.0 x 3.5-6.0 | front s, internal e | 8 | plain, candle |  |
| guild_hall_feast | guild_hall | * | 8.0-12.0 x 6.0-8.5 x 3.2-5.0 | front s, internal w | 8 | plain, strongbox |  |
| great_hall_dais | great_hall | well_off, rich | 10.0-16.0 x 9.5-12.5 x 4.0-8.0 | front s, internal e, internal w | 13 | plain, candles |  |
| nave_chapel | nave | * | 5.5-8.0 x 10.0-14.0 x 4.0-7.0 | front s, internal e | 6 | plain, banners | trades: priest |
| nave_temple | nave | * | 9.0-14.0 x 12.0-20.0 x 5.0-9.0 | front s, internal e | 8 | plain, braziers | trades: priest |
| sanctum_inner | sanctum | * | 5.5-8.0 x 5.0-7.0 x 3.5-6.0 | internal s | 6 | plain, candles | trades: priest |
| shrine_room_rail | shrine_room | * | 4.8-6.0 x 3.5-5.0 x 2.6-4.0 | front s | 6 | plain, spring |  |
| vestry_robes | vestry | * | 3.5-5.0 x 3.5-4.5 x 2.4-3.2 | internal s | 3 | plain, strongbox | trades: priest |
| priest_cell_bare | priest_cell | * | 3.4-4.5 x 3.4-4.5 x 2.4-3.0 | internal s | 5 | plain, bed | trades: priest |
| sick_ward_cots | sick_ward | * | 6.5-10.0 x 6.0-8.0 x 2.8-4.0 | internal s | 4 | plain, beds | trades: healer, priest |

## 7. Code

`InteriorBlueprints` (game/world/interiors/interior_blueprints.gd), static, theme-neutral:

- `data(reload := false) -> {doc, props, play}`: the active theme's documents through `ThemeData` / `DataRoot` (packs
  and theme layers apply), cached per theme.
- `validate(doc := {}, props := {}, play := {}, known_types := []) -> Array[String]` ("I05 <id>: ..."); `lint(...)` also
  returns the shares the parity fixture holds.
- `programmes_for(building_type, wealth, trade := "") -> Array` (programme ids; a trade's own first).
- `rooms_for(building_type, wealth, trade, rng) -> {programme, rooms: [{purpose, storey}], near, far}`.
- `pick(building_type, wealth, purpose, size_m: Vector2, rng, trade := "") -> Dictionary`: the blueprints serving the
  purpose in a programme of that type and wealth, the trade's own first, those whose size range holds `size_m` (else
  the nearest), drawn by `weight`. `pick_variant(bp, rng) -> String`.
- `realize(bp, size_m, variant := "", change := "", xform := {}) -> {w, d, h, props: [{id, x, z, w, d, h, facing, blocks,
  purpose}], lights, work, sleep, loot, customer, sight, entrances}` in room-local metres.
- `wealth_name(w) -> String`: an int tier or any alias to a tier name. `trade_of_role(role) -> String`: a resident role to its trade.

`rng` is an int seed (a `Draw` on `RealmRng.STREAM_CNT_INTERIOR` keyed by the call's context), an
`InteriorBlueprints.Draw`, or any cursor with `f()` (SiteRng). No engine RNG (raw_rng_lint 0); no theme nouns in the code
(theme_lint 0 over baseline); prop ids, purposes and words come from the data.

## 8. Proposed hook for the PC settlement / worldgen lane (a proposal: lane S edits none of these files)

The settlement planner already knows each building's `type`, the settlement's `wealth` (0-3) and `trade`
(settlement_rules.json trade ids) and each household's role; the buildings are grown by
`VoxelCraft.grow_structure(kind, seed, ctx)` (game/world/grammar/voxel_craft.gd), which passes `ctx.wealth` for region
settlements. Two call sites, both pure additions:

1. **Room list at plan time.** In `CottageGrammar.plan_for` (game/world/grammar/cottage_grammar.gd), where it sets
   `p.interior = {wealth, role, household, seed}` (line ~649), add

   ```gdscript
   var trade := InteriorBlueprints.trade_of_role(String(role))
   p.interior["rooms"] = InteriorBlueprints.rooms_for(String(p.type), w, trade,
           InteriorBlueprints.Draw.new(int(p.interior.seed), RealmRng.hash_string("rooms")))
   ```

   For the other builders (M4/M5/M7/M8 via `grow_structure`), the same call with `kn`, `ctx.wealth` and `ctx.trade`
   (the settlement planner adds `trade` to the ctx it already passes; today it passes `wealth`).

2. **Furnishing a room.** In `CottageInterior.build()` (game/world/cottage_interior.gd) after the ground floor's room
   rects are known (`rooms.main`, `rooms.wing`, `rooms.lean`, and `fl.u`), and in
   `StructureRegistry._try_furnish_existing_result` (game/world/structures/structure_registry.gd) where it calls
   `InteriorKitAssembler.furnish_shell`, for each room rect with its purpose from step 1:

   ```gdscript
   var turn: int = {Vector3i(0, 0, 1): 0, Vector3i(-1, 0, 0): 90, Vector3i(0, 0, -1): 180, Vector3i(1, 0, 0): 270}[door_facing]
   var wm := rect.size.x / 16.0
   var dm := rect.size.y / 16.0
   var canon := Vector2(wm, dm) if turn % 180 == 0 else Vector2(dm, wm)      # the room in the blueprint's frame
   var rng := InteriorBlueprints.Draw.new(seed, RealmRng.hash_string(purpose + str(index)))
   var bp := InteriorBlueprints.pick(String(type), wealth, purpose, canon, rng, trade)
   canon = canon.clamp(Vector2(bp.size.w[0], bp.size.d[0]), Vector2(bp.size.w[1], bp.size.d[1]))  # a nearest-size pick
   var room := InteriorBlueprints.realize(bp, canon, InteriorBlueprints.pick_variant(bp, rng), change_from_history,
           {"turn": turn, "mirror": rng.f() < 0.5})
   for p: Dictionary in room.props:   # x, z: metres from the rect's north-west corner; w, d already turned
       place(p.id, rect.position + Vector2i(roundi(p.x * 16.0), roundi(p.z * 16.0)), p.facing)
   ```

   `change_from_history`: the building's condition / history (CottageGrammar.plan_condition, plan_history; settlement
   `history_marks` fire, famine, siege, decline) mapped to a change key: ruined / derelict -> `abandoned`, burnt ->
   `fire`, decline -> `poverty`, siege / famine as named, a changed owner -> `new_owner`; "" otherwise.
   `place` is the builder's own piece placer (CottageInterior's BedroomKit for the pieces it has; FurnitureOps /
   InteriorKitAssembler ops for the rest); ids it cannot place are skipped and logged, as F1 does today. Work, sleep
   and loot spots go to the anchors (`anchors.work`, `anchors.sleep`, `anchors.loot`) for the schedules and loot.

`InteriorBlueprints.trade_of_role(role)` maps the household role CottageGrammar draws (farmer, baker, cooper, ...) to a
trade of this document. The blueprint widths assume the room's clear floor; CottageGrammar's v2 houses (4.0-6.6 x 3.0-4.5 m inside, SCALE R2)
are at the small end of the home blueprints (one-room home from 4.5 x 4.0 m, hall from 5.0 x 4.5 m, bedrooms from
3.5 x 3.5 m), so the PC lane's generator would need its v2 houses at the upper half of R2 for every room to find a
fitting blueprint; `pick` falls back to the nearest size otherwise.
