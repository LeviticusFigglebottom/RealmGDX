# Dungeon room programmes and blueprints (cloud S)

Contract for lane S. Every dungeon kind (the 13 of `data/themes/fantasy/dungeons/kinds.json`) was built by someone
for something and then changed hands. A **programme** says which rooms such a place had and where they sat; a
**blueprint** says what one room looks like inside: size, entrances, furniture by purpose, light, sight lines, cover,
patrol and ambush spots, loot spots, and what age, flood, fire or a new owner did to it.

Nothing here changes the site plan or its digest. The furnish layer (`SiteFurnish`, below) reads a finished plan and
returns, per level, the programme purpose, the blueprint and the placed props of every room. The builder and the live
mount call it when they build a level.

## 1. Units and frames

- Data is in **metres** (floats). Code converts at 16 voxels a metre (docs/SCALE.md); the player capsule is 1.63 m
  tall, radius 0.28 m.
- A blueprint is drawn in its **canonical frame**: the room is `w` wide (x, west to east) and `d` deep (z, north to
  south); its **main entrance is on the south wall** and the player looks north into the room. Positions are
  normalised `[u, v]`: u 0 = west wall, 1 = east wall; v 0 = north (far) wall, 1 = south (entrance) wall.
- Facings: `n`, `s`, `e`, `w` (the way the front of the prop looks), `in` (towards the room's centre), `out`
  (towards the nearest wall), `door` (towards the main entrance).
- Transforms the generator may apply: `mirror` (u -> 1 - u, e <-> w), `turn` (0, 90, 180, 270 degrees: the main
  entrance moves to the wall the plan's corridor comes in by), and `stretch` (w and d scaled within the blueprint's
  `size` range; props keep their normalised places, props with `"anchor": "wall:<side>"` stay against that wall).

## 2. Files

| file | what |
|---|---|
| `data/dungeons/play_space.json` | core: the play-space bands of item 3 (clear widths and heights of ways, doors, fight rooms, boss rooms) and the furnish rules (grid cell, keep-clear depth at doors). No theme nouns. |
| `data/themes/fantasy/dungeons/blueprints/<kind>.json` | `{format, schema_version, kind, programme, blueprints}`: the kind's programme (section 3: rooms with purposes, counts, zones, adjacency near / far, reuse by later occupants) and at least 8 blueprints of its own. |
| `data/themes/fantasy/dungeons/blueprints/shared.json` | at least 25 shared blueprints (corridor crossings, stores, guard posts, collapsed rooms, wells, latrines, shrines, stairs halls, ...). |
| `data/themes/fantasy/dungeons/props.json` | the prop vocabulary: id -> footprint `[w, d, h]` m, `blocks` (bool), `cover` (`""`, `low`, `high`), `light` (bool), `climb` (bool). |

Mod packs add rows by id (docs/MODDING.md section 3): a pack's `data/themes/fantasy/dungeons/blueprints/shared.json`
with `{"blueprints": [{"id": "my_room", ...}]}` adds a blueprint; the validator runs on the merged data.

## 3. Programme (the `programme` block of blueprints/<kind>.json)

```json
{
  "format": "realm-dungeon-blueprints", "schema_version": 1, "kind": "catacomb",
  "programme": {
      "built_for": "burial of a town's dead",            // short line used by the generated story
      "rooms": [
        {"purpose": "chapel", "count": [1, 1], "zone": "entry", "roles": ["entrance", "room", "set_piece"], "required": true},
        {"purpose": "ossuary", "count": [1, 4], "zone": "any", "roles": ["room", "side"]},
        {"purpose": "priest_cell", "count": [0, 1], "zone": "entry", "roles": ["room", "key", "side"]}
      ],
      "near": [["embalming_room", "chapel"], ["ossuary", "niche_gallery"]],
      "far":  [["priest_cell", "saint_crypt"]],
      "reuse": {"cult": {"chapel": "rite_hall", "ossuary": "bone_store"}, "grave_robbers": {"embalming_room": "loot_sorting"}}
  },
  "blueprints": [ ... ]
}
```

- `zone`: `entry` (graph depth 0-1 from the level entry, first level preferred), `mid`, `deep` (last third of the
  spine), `any`. `roles` are the plan room roles (PLAN_FORMAT.md) a purpose may take; every plan role the kind uses
  must be covered by at least one purpose (the validator checks).
- `near` pairs should be one corridor apart (graph distance <= 2), `far` pairs at least 3 apart; the assigner
  scores placements on them and the sampler reports how often each holds.
- `reuse` maps the purposes to their new use under an occupant faction (kinds.json `factions`); the new use picks
  the blueprint's `change.occupant.<faction>` block.

## 4. Blueprint

```json
{
  "id": "catacomb_ossuary_stacks",
  "kinds": ["catacomb"],                 // or ["*"] for shared
  "purposes": ["ossuary", "bone_store"],
  "roles": ["room", "side"],
  "fight": true,                         // a fight room: needs the play_space fight clear square
  "size": {"w": [9, 14], "d": [9, 16], "h": [3.5, 5]},
  "mirror": true, "turn": true, "stretch": 1.4,
  "entrances": [
    {"side": "s", "at": 0.5, "w": 3.0, "main": true},
    {"side": "n", "at": 0.5, "w": 2.2, "optional": true}
  ],
  "props": [
    {"prop": "bone_shelf", "at": [0.08, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 4]}},
    {"prop": "sarcophagus", "at": [0.5, 0.35], "facing": "s", "cover": "low"}
  ],
  "lights": [{"at": [0.5, 0.15], "kind": "candles", "h": 1.2}],
  "sight": [[[0.5, 1.0], [0.5, 0.0]]],
  "cover": [{"at": [0.5, 0.35], "kind": "low"}],
  "patrol": [[0.3, 0.8], [0.3, 0.2], [0.7, 0.2], [0.7, 0.8]],
  "ambush": [{"at": [0.1, 0.1], "kind": "corner"}],
  "loot": [{"at": [0.5, 0.05], "kind": "niche"}],
  "change": {
    "age": {"remove": ["candles"], "add": [{"prop": "rubble", "at": [0.8, 0.2]}]},
    "flood": {"water": 0.4, "remove": ["bone_pile"]},
    "fire": {"char": true, "remove": ["shroud"]},
    "occupant": {"cult": {"add": [{"prop": "ritual_circle", "at": [0.5, 0.55]}]}}
  },
  "variants": [
    {"id": "plain", "weight": 3},
    {"id": "pillared", "weight": 2, "add": [{"prop": "pillar", "at": [0.33, 0.5]}, {"prop": "pillar", "at": [0.67, 0.5]}]}
  ],
  "clue_spots": [{"at": [0.95, 0.5], "kind": "wall"}],
  "doc": "Shelves of skulls along both long walls, a sarcophagus on the axis."
}
```

A `repeat` ({along: u|v, n: [lo, hi], span}) spreads n copies evenly over `span` centred on `at`; the validator
checks the highest n. A prop id defined twice with different records (props.json and a kind's `props` block, or two
kinds' blocks) is a B01 fault: prop ids are shared by every file. `change.occupant` keys are factions of kinds.json or
`"*"` (B09). Not modelled yet (for the realizer): water and lava floors, drops beside rails and bridges; a pool or a
bridge deck is a flat prop the validator counts as floor.

A placement names its prop with `prop`, never `id` (data packs merge list rows by `id`, and a room places one
prop many times; B01).

A prop's `at` may be `"wall"` instead of `[u, v]`: it then goes to the first wall slot where it fits (inside the walls,
clear of blocking props and of every entrance's keep-clear), facing into the room, in a fixed slot order (walls n, e,
w, s, rotated by the prop's index among the free props; along each wall t = 0.15, 0.85, 0.5, 0.3, 0.7, 0.05, 0.95,
0.4, 0.6, 0.2, 0.8). Use it for clutter that age, flood, fire or a new owner brings. The validator and the realizer use
the same order, so what is checked is what is built.

Prop sizes are `[w, d, h]`: w along the prop's front, d from front to back. A prop facing `e` or `w` has its w along z.

Authoring: each kind's file is written by `tools/dungeon_blueprints/authoring/<kind>.py` (plain Python that prints the
JSON) so shared change blocks are written once; the JSON is the shipped data, the script its source.

Required: `id` (unique over all files), `kinds`, `purposes`, `roles`, `size` (w, d, h ranges, min <= max), at least
one `main` entrance, `props`, `lights`, `patrol` (>= 2 points), `loot` (>= 1, except when the roles are only
`junction`, `stair_up` or `stair_down`),
`change` with `age`, `flood`, `fire` and `occupant`, and `variants` (>= 2). The rest is optional.

## 5. The validator (what every blueprint must pass)

`tools/dungeon_blueprints/blueprint_lint.py` (in data_tools_ci) and `RoomBlueprints.validate()` (GDScript, the same
rules, run by `test_room_blueprints.gd`). Each rule has a planted fault in
`tools/dungeon_blueprints/fixtures/` that it catches.

| id | rule |
|---|---|
| B01 | schema: required keys, types, ranges, ids unique, known prop ids, known kinds, facings and sides valid |
| B02 | every point (props, lights, patrol, ambush, loot, sight ends, clue spots) inside [0, 1] |
| B03 | play space: room height >= `play_space.room_h_min`; main entrance width >= `door_main_w`; others >= `door_side_w` |
| B04 | fight rooms: at all four corners of its size range (w min/max x d min/max) and every variant and change, a clear square of `fight_clear` m free of blocking props |
| B05 | walk: on a `cell` m grid, with blocking props dilated by the capsule radius, every entrance reaches every other, every loot spot and every patrol point |
| B06 | doors keep clear: no blocking prop within `door_keep_clear` m of an entrance |
| B07 | props do not overlap each other (footprints, after facing) and stay inside the walls |
| B08 | programme: every purpose of every kind has at least one blueprint for each role it takes; every kind has >= 8 own blueprints; >= 25 shared |
| B09 | programme: `near` and `far` name purposes of the kind; `reuse` names factions of the kind and blueprint changes exist for it |
| B10 | boss blueprints: clear square >= `boss_clear` m and height >= `boss_h_min` |
| B11 | fight and boss rooms: no blocking prop inside the clear disc at the room's middle (`generator.fight_disc_r` 4 m, `boss_disc_r` 6 m), at every checked size, variant and change: props stand in the ring round it (corners of a 9 m room leave 2.3 m) |
| B12 | the blueprint fits the PC generator's rooms: smallest w and d <= the smallest box (`generator.room_box` 9 m, boss 13 m), lowest height <= `h_fit_max` 4 m (boss 6 m) |

A placement may carry `min_side` (m): it is placed only when the room's smaller side reaches that, so a room fills
out as the generator stretches it (simple by default, more on a bigger room).

The bands follow the PC dungeons lane (INBOX_S 2026-12-21 night): `play_space.json` `generator`.

## 6. Code (core, theme-neutral)

`game/world/dungeons/blueprint/`:

- `room_blueprints.gd` `RoomBlueprints`: load (theme + packs), `validate(doc) -> Array[String]` (rule ids), `pick(kind,
  purpose, role, size_m, rng) -> Dictionary`, `realize(bp, variant, xform, size_m, change) -> {props, lights, patrol,
  ambush, loot, cover, sight, clue_spots}` in room-local metres.
- `site_programme.gd` `SiteProgramme`: `assign(plan) -> {room_id: purpose}` deterministic from the plan seed (own
  fork key), keeping the plan's role, scoring near/far adjacency on the level graph and zones on the spine.
- `site_furnish.gd` `SiteFurnish`: `furnish(plan) -> {levels: [{rooms: {id: {purpose, blueprint, variant, xform,
  props, ...}}}], story_line}`; pure data, cached by plan digest.

## 7. Play space (item 3) and the PC generator lane

The bands are data in `data/dungeons/play_space.json`. `tools/dungeon_blueprints/play_space_report` measures plans
against them. Today's generator (room_half 22-50 vox, corridors 20 vox, ceilings 36-48 vox) is far below the bands;
the PC dungeons lane is widening it. Lane S does not change `site_layouts.gd`; when the PC widening lands, S takes its
version and the report becomes a gate. Names to agree in STATUS_S.md: `play_space.json` keys below.

| key | m | vox | meaning |
|---|---|---|---|
| `main_way_w` | 3.0-4.5 | 48-72 | clear width of spine corridors |
| `main_way_h` | 3.0 | 48 | clear height of spine corridors |
| `door_main_w` | 2.0 | 32 | doorway on a main way |
| `side_way_w` | 2.2 | 35 | clear width of side corridors |
| `fight_clear` | 8.0 | 128 | clear square in a fight room |
| `boss_clear` | 14.0 | 224 | clear square in a boss room |
| `room_h_min` | 3.0 | 48 | room clear height |
| `boss_h_min` | 6.0 | 96 | boss room clear height |
