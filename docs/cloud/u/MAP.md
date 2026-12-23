# Cloud U part 5: the map (data and logic)

Branch `claude/cloud-u-rumours`. `MapKnowledge` (`game/world/mapknow/map_knowledge.gd`) is what one player slot
knows of the walked world: a GameSession subsystem (`map_knowledge`, chunk PLYR, per slot), pure data and logic. The
PC's UI lane draws it; `snapshot(slot, filters)` is the view it reads.

## What it holds

| Part | Shape | Filled by |
| --- | --- | --- |
| Fog | a bit grid of 16 m cells, 128 x 128 over -1024..1024 m (the map screen's chart frame, -1000..1000) | walking (36 m round the player every half second), high places (90 m + 6 m per metre above the square, at most 260 m), a bought map (40 m band along every road), a signpost (the band along its roads), the tales (24 m round each place named) |
| Roads | id -> {klass: arterial / lane / trail, how: walked / told / sign / map, tick} | walking on one (within 5 m), a rumour that lies along one (told), a signpost, a bought map. Walked is never downgraded. |
| Marks | id -> {kind: rumour / sign / map / tales, pos, words (the teller's), source, truth (what was meant), state: rumoured / true / exaggerated / false / faded / known, tick, resolved_tick} | `ValleyRumours.tell` (rumoured), arriving (true / exaggerated / false, reworded), fading (faded), a signpost / map / tales (known) |
| Notes, pins | the player's own: `note(slot, pos, text)`, `pin(slot, pos, label)`, `unpin(slot, id)` | the map page: a pin on the chart, and marks of five kinds where he stands (`note(..., kind)`) |
| Danger | one word per 64 m square: {pos, level 0..1, tick heard, words, source}; its worth now is `level x 0.5^(age / 3 days)`, pruned below 0.1 | a rumour of outlaws, villains, beasts or a haunt (claimed level), what the player saw (`hear_event`), and what was found on arrival |

The API is the PLAN's: `MapKnowledge.of(lv)`, `reveal(slot, pos, radius_m)`, `reveal_line`, `know_road`,
`mark(slot, {id, kind, pos, words, source, truth})`, `confirm(slot, id, outcome, words, tick)`, `note`, `pin`,
`danger(slot, pos, level, tick)`, `snapshot(slot, filters)`, `world_pins(slot, now)`.

### Filters (`snapshot(slot, filters)`)

`fog` (bool), `roads` (classes shown), `marks` (states shown; faded hidden by default), `kinds` (mark kinds; empty =
all), `notes`, `pins`, `danger` (bools), `danger_min`, `tick` (now, for fading). The answer: `{slot, fog: {cell_m,
origin_m, grid, bits, revealed}, roads, marks: [{id, kind, x, z, words, source, state}], notes, pins, dangers: [{x, z,
level (now), heard_tick, age_days, words}], filters}`. Never saved.

### Mean, loop, bounds, knobs

| | |
| --- | --- |
| Mean | the open marks follow the rumour regulation (RUMOURS.md: about 4, at most 8). |
| Loop back | marks resolve or fade with their rumours; danger fades by half every 3 days and is pruned under 0.1. |
| Bounds | `MARKS_MAX` 48 (resolved and faded marks go first, oldest first; open marks last), `NOTES_MAX` 32, `PINS_MAX` 32, `DANGERS_MAX` 24 (oldest heard goes), `ROADS_MAX` 64; the grid is fixed (2 KB a slot). A save over these bounds is refused. |
| Knobs | `view` and `danger` blocks in `data/surfacing/rumours.json`; the half-life and cell size are constants in the class. |

## How it reaches the screen

The map pins path Y's places use is `ValleySurfaces add_map_pin` -> `player_state.map_pins` ->
`LivingValley._map_world_pins()` -> `MapScreen.set_world_pins`. Pins on that list cannot be reworded or removed, so
rumour marks live in `MapKnowledge` and join the same last step: `_map_world_pins()` appends
`MapKnowledge.world_pins(slot, now)` (kind `rumour_<state>`, `pin`, `note`, `danger`), drawn by the existing setter.
That function was fed only with the region on; it now runs with the region off too (one condition in
`_refresh_orchestrator_context`), so Y's place pins and these marks show in the default New Journey as well.

**What the PC lane draws** (not done here, `game/ui/` untouched): the fog grid (`snapshot.fog.bits`), the roads by
class, a look per mark state (rumoured / true / exaggerated / false / known), danger by level, and filter toggles.
Note: the valley's `open_map` key routes to the Atlas (`AtlasCompassOverlay` over `CartographySim`, the Chronicle
world at 64 m tiles kept by the HUD orchestrator, not a session subsystem); `MapScreen` is the screens host's map
page. Joining the two is the UI lane's call; `CartographySim.add_rumored_area` could take these marks if the atlas
is preferred.

## Saves

`PLYR` slot section `map_knowledge`: schema 1; fog as base64 (must be exactly 2048 bytes), roads, marks, notes, pins,
dangers (level in thousandths), seq. `from_dict` refuses a malformed section whole (bad schema, fog length, unknown
mark state or road class, bad positions, over its bounds) and the slot keeps what it had. Row in `docs/SAVES.md`.

## Tests

`test_rumours_model` MK1 (fog disc, nothing outside; a road band), MK2 (danger halves in 3 days, pruned), MK3a/MK3
(roads, filters, pins), MK4 (round trip through JSON text: same hash), MK5 (five corrupt saves refused, state kept),
RM6 (MARKS_MAX keeps open marks); planted faults PF4 (no fading), PF5 (no cap), PF6 (fog off). `test_rumours_journey`
RJ2 (walking reveals, road walked), RJ4b (road told), RJ7 (signpost), RJ8 (bought map: every road known, the fog
grows), RJ9 (the map screen's world pins carry the marks), RJ10 (quick save / quick load keep the map as saved).
