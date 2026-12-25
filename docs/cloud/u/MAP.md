# Cloud U part 5: the map (data and logic)

Branch `claude/cloud-u-rumours`. `MapKnowledge` (`game/world/mapknow/map_knowledge.gd`) is what one player slot
knows of the walked world: a GameSession subsystem (`map_knowledge`, chunk PLYR, per slot), pure data and logic.
`snapshot(slot, filters)` is the view the drawn map reads ("What the map key opens", below).

## What it holds

| Part | Shape | Filled by |
| --- | --- | --- |
| Fog | a bit grid of 16 m cells, 512 x 512 over -4096..4096 m (a country of 6.4 km and its rim); a point beyond it is refused aloud, once a kilometre | walking (36 m round the player every half second), high places (90 m + 6 m per metre above the square, at most 260 m), a bought map (40 m band along every road), a signpost (the band along its roads), the tales (24 m round each place named) |
| Roads | id -> {klass: arterial / lane / trail, how: walked / told / sign / map, tick} | walking on one (within 5 m), a rumour that lies along one (told), a signpost, a bought map. Walked is never downgraded. |
| Marks | id -> {kind: rumour / sign / map / tales, pos, words (the teller's), source, truth (what was meant), state: rumoured / true / exaggerated / false / faded / known, tick, resolved_tick} | `ValleyRumours.tell` (rumoured), arriving (true / exaggerated / false, reworded), fading (faded), a signpost / map / tales (known) |
| Notes, pins | the player's own: `note(slot, pos, text)`, `pin(slot, pos, label)`, `unpin(slot, id)` | the drawn map's "Set a pin" / "Write a note" / "Take it off"; the map page's pin on the chart, and marks of five kinds where he stands (`note(..., kind)`) |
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
| Bounds | `MARKS_MAX` 512 (resolved and faded marks go first, oldest first; open marks last), `NOTES_MAX` 128, `PINS_MAX` 128 (his own: a new one is refused and the page says so), `DANGERS_MAX` 96 (oldest heard goes), `ROADS_MAX` 256 (the oldest not walked goes); the grid is fixed (32 KB a slot in memory, in the save only the window he has seen). A save over these bounds is refused. |
| Knobs | `view` and `danger` blocks in `data/surfacing/rumours.json`; the half-life and cell size are constants in the class. |

## How it reaches the screen

The map pins path Y's places use is `ValleySurfaces add_map_pin` -> `player_state.map_pins` ->
`LivingValley._map_world_pins()` -> `MapScreen.set_world_pins`. Pins on that list cannot be reworded or removed, so
rumour marks live in `MapKnowledge` and join the same last step: `_map_world_pins()` appends
`MapKnowledge.world_pins(slot, now)` (kind `rumour_<state>`, `pin`, `note`, `danger`), drawn by the existing setter.
That function was fed only with the region on; it now runs with the region off too (one condition in
`_refresh_orchestrator_context`), so Y's place pins and these marks show in the default New Journey as well.

### What the map key opens, and the joining

Traced (branch `claude/cloud-u-map`): the walked valley routes `open_map` (M; View + D-pad up) to
`WorldHudOrchestrator.open_atlas`, the `AtlasCompassOverlay`. That sheet draws `CartographySim`: a 64 x 64 board of
64 m squares made by the HUD from the Chronicle world, on which the player's square is counted from the hamlet's
number and not from where they are (`_player_atlas_grid_coords`), whose fog grows only by "Survey from here", and which
starts with two pins nobody set. It is a picture of the wide country, not of the ground walked. `MapScreen` is the
hub's Map page; its chart is the towns, a stylised river, and every pin as a "?" ring.

So the marks could not go on the atlas board (another scale and another origin: a rumour 60 m off is less than one
square), and a new screen would have made a fourth map. The joining chosen: **one sheet, drawn once, shown in the two
places a player already opens a map.**

| Where | What the player sees |
| --- | --- |
| M (or View + D-pad up) | the atlas window opens on **The land you know**: the valley's sheet, in metres, from `MapKnowledge`. A second tab, **The wide country**, is the atlas as it was, unchanged. |
| The hub's Map page, "Near" | the same sheet (it replaces the page's stylised near view); "Whole valley" is the page as it was. |

`KnownLandPage.bind(self)` in `LivingValley._bind_hud_orchestrator` (one line) hangs on `atlas_toggled` and
`PlayerScreensHost.with_screen(&"map", ...)` and adds the sheet to those windows; no file of `game/ui/` is edited but
the string table.

### The sheet (`game/world/mapknow/`)

| File | Does |
| --- | --- |
| `known_land_plan.gd` | pure: snapshot + roads' lines + view -> a list of drawing orders. Fog, road strokes, shapes, hit test, the list's order. |
| `known_land_sheet.gd` | the land's picture, 4 m a texel, painted cell by cell as the fog lifts. |
| `known_land_chart.gd` | paints the orders. Hover (the tooltip) says a mark's words, a click picks it. |
| `known_land_view.gd` | the page: chart, toggles (which are the legend), what is picked, own marks, the list of all marks. |
| `known_land_page.gd` | where it is shown, what it reads, the ground's colours. |

- **Unseen land** is bare vellum with a faint hatch. No house, name or full road is drawn on it.
- **Roads**: the class is the breadth (a high road has edges, a trail is a thin line). How it is known is the stroke:
  walked is one full line, a sign's or a bought one is two thin lines with vellum between, told of is broken. Past the
  land seen a known road goes on as dots.
- **Marks** (shape, then colour): hearsay a ring with a question in it; proved true a full diamond with a tick; less
  than told a half-full triangle on its point; not as told a cross; a named place a square; old hearsay a dotted ring
  (off at first). Own pin a flag, own note a leaf. Danger is a ring of spikes, larger and darker by its level now, with
  "The word is 2 days old." when picked. Whether a hearsay is a lie is not in the snapshot, so nothing drawn gives it away.
- **Own marks**: "Set a pin" / "Write a note" where the player stands, or where they clicked bare ground; a line for
  their own words (60 letters), "Take it off".
- **Eleven toggles**: high roads, lanes, trails, the six states, danger, own. By mouse; by the arrow keys and Enter; by
  the D-pad and A. R3 steps through the marks. A toggle that is off is struck through. The toggles are the same on both
  pages and last while the valley is open; they are not saved.
- **Words**: `screen.known_land.*` in `game/ui/strings/en_ui.json`. **Colours**: `data/themes/fantasy/lands/map_sheet.json`.

**Cost.** Closed: nothing (the look timer is stopped, no `_process`). Open: it looks twice a second, and redraws only
when something it draws has changed. The land is painted for at most 4 ms a frame, each cell once; measured numbers are
in the test's KJ1b and KJ2 lines.

### A copied map can be wrong

The map off a **market stall** is a quick copy (the seller says so): one place on it, drawn from the slot's seed and
day, stands `talk.map_err_m` (55 m) off. The page does not say which. Standing where it is drawn turns the mark to "not
as told"; standing where it is moves it there, "set right by your own hand". The true spot is kept in the mark's `truth`
("x:z"), so F5 / F9 keep it and `snapshot` never shows it. An innkeeper's map has no error; the price is the same.

## Saves

`PLYR` slot section `map_knowledge`: schema 1; fog as base64 (the window he has seen: `fog_window` {cell_m, origin_m, size}; without it the first form, exactly 2048 bytes over -1024..1024 m), roads, marks, notes, pins,
dangers (level in thousandths), seq. `from_dict` refuses a malformed section whole (bad schema, window, fog length, unknown
mark state or road class, bad positions, over its bounds) and the slot keeps what it had. Row in `docs/SAVES.md`.

## Tests

`test_rumours_model` MK1 (fog disc, nothing outside; a road band), MK2 (danger halves in 3 days, pruned), MK3a/MK3
(roads, filters, pins), MK4 (round trip through JSON text: same hash), MK5 (five corrupt saves refused, state kept),
RM6 (MARKS_MAX keeps open marks); planted faults PF4 (no fading), PF5 (no cap), PF6 (fog off). `test_rumours_journey`
RJ2 (walking reveals, road walked), RJ4b (road told), RJ7 (signpost), RJ8 (bought map: every road known, the fog
grows), RJ9 (the map screen's world pins carry the marks), RJ10 (quick save / quick load keep the map as saved).

`test_known_land` (model): KL1 blank unseen land, KL2 road classes and strokes, KL3 a shape a state and no truth given
away, KL4 each toggle, KL5 hit test, KL6 the picture; PF1..PF4 planted faults. `test_known_land_journey` (New Journey,
real key, mouse and pad events): KJ1 the map key, KJ2 the cost, KJ3 toggles by pad, keys and mouse, KJ4 hearsay in doubt
in Marta's words, KJ5 gone there and settled, KJ6 a pin and a note, KJ7 F5 / F9, KJ8 the hub's page; KF1..KF3 planted
faults. `test_map_stall` MS7 / MS7b: the copied map's error, put right by
standing there; an innkeeper's has none.

## Not done

- The two sheets keep their own pins: a pin on "The wide country" is the atlas's, not `MapKnowledge`'s, and that sheet
  still shows its two starting pins and the player's square by the hamlet's number.
- Quest places and the waypoint are still only on the hub's "Whole valley" page (`_map_world_pins`).
- The toggles are not saved. A pad player sets a pin or note where they stand and in the standing words: there is no
  pointer on bare ground and no on-screen letters.
- `MapKnowledge` is in metres round Belorgard. With the region off, another town walked on the same ground shares it.
