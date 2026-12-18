# Region fauna and weather continuity (cloud L, lane `fauna`)

Branch `claude/cloud-l-fauna`. Visible life per biome near every viewer in the paged region, and weather that goes on
smoothly across biome borders. Region on only (`opts.region` / `REALM_REGION=1`); with the region off nothing here
runs and no node is made.

## 1. What there is

| Class | Kinds (data) | Drawn by |
|---|---|---|
| ground | deer, red_deer, elk, boar, aurochs, highland_cattle, ibex, wild_goat, hare, rabbit, marmot, fox, fennec, antelope, wild_horse, lizard, heron, gamebird | one `CreatureCrowd` (MultiMesh, clips posed in the vertex shader) per creature model |
| flock | songbirds, crows, ravens, gulls, vultures, raptors, doves, parrots, owls, bats; carrion birds over battlefields and monster nests | the same crowds (fly / glide clips) |
| motes | fireflies, midges, butterflies, moths, dragonflies, ash_motes, blowing_sand | one MultiMesh of tiny boxes for all of them (colour, glow in the alpha) |

Biome examples (registry names through `names`, plus `add`): meadow hares, rabbits, deer, skylarks and butterflies;
deepwood red deer, boar, aurochs, ravens, owls and fireflies; alpine ibex, marmots, choughs and eagles; fen herons,
midges, dragonflies and fireflies at night; coastal cliffs gulls and wild goats; dunes antelope, lizards, vultures and
blowing sand; badlands antelope, lizards, vultures; ashlands wild goats, ravens, ash motes; witchwood ravens, crows,
moths. Borders mix because every weight is the biome's blend weight at the cell's centre.

The models are the game's baked creatures (deer, stag, boar, cow, goat, rabbit, fox, horse, hen, crow, songbird,
bat) with coat and tint from data, and eight new species that are data only, each `extends` a game species with its own
colours: `wild_gull`, `wild_vulture`, `wild_kite`, `wild_heron` (crow frame), `wild_owl`, `wild_parrot` (songbird),
`wild_antelope` (deer), `wild_lizard` (rat), in `data/themes/fantasy/lands/fauna_creatures/`. The view adds that
folder with `CreatureSpec.add_dir` while it lives (removed at teardown) and builds them on a worker (about 0.1-0.35 s
each, one high-priority task with every model's crowd mesh, coats and clip texture). Camels have no model: the
registry's `camel` is drawn as an antelope (stated, not hidden). Frogs are sound only.

## 2. Files

| File | What |
|---|---|
| `data/themes/fantasy/lands/fauna.json` | every rule (below) |
| `data/themes/fantasy/lands/fauna_creatures/*.json` | the eight extra species (colours only) |
| `data/themes/fantasy/lands/weather_carry.json` | the border weather rules (section 6) |
| `game/world/fauna/region_fauna.gd` | `RegionFauna`: the plan, a pure function of (seed, cell); `place_ok`; `wildlife_allows` |
| `game/world/fauna/region_fauna_view.gd` | `RegionFaunaView`: the drawn pool near every viewer; cells planned on a worker |
| `game/world/region/region_weather_carry.gd` | `RegionWeatherCarry`: which biome the weather follows across a border |
| `game/world/region/tests/test_biome_fauna.gd`, `test_weather_carry.gd` | the gates |
| `game/world/fauna/tools/fauna_frames.gd` | the pictures (xvfb + opengl3) |

## 3. Data format (`realm-biome-fauna/1`)

```
"cell_m": 48                     the plan's cell
"classes": {"ground"|"flock"|"motes": {cell_chance, draw_m, drop_m, max}}   max = animals/birds/motes drawn at once
"pool": {cells_per_tick (worker batch), ground_y_refresh_s, crowd_builds_per_tick}
"keep": {water_m, road_m, site_m, hamlet_m, belorgard_m, page_inset_m, max_rise_m}
"time": {day_from, day_to, dusk: [[from, to] ...]}       phases day / dusk / night by the AI clock's hour
"gait_flee": {sneak, walk, run, sprint}                  x a kind's flee_m (as WildlifeHerds)
"weather": {<class>: {<WeatherClimateSim state>: share}, wind_motes: {...}}
"carrion": {sites: [site kinds], kind, group, radius_m, alt_m}
"wildlife": {<WildlifeHerds species>: [kinds]}, "wildlife_min_weight"
"kinds": {<kind>: {class, creature, coat, tint, scale [lo,hi], group [lo,hi], when [phases], shadow,
                   ground: spread_m, flee_m, flee_run_m, speed, bird
                   flock:  path circle|cross, radius_m, alt_m, speed, clip
                   motes:  colour/colours, glow, size_m, stretch, spread_m, alt_m, drift_mps, fall_mps, blink, flutter, wind, streak}}
"names": {<registry fauna name>: <kind>}                 a name not listed is not drawn
"biomes": {<region biome id>: {density, add: {<kind>: weight}}}
```

## 4. How it works

- **Plan** (`RegionFauna.cell_plan`, pure, any thread): per 48 m cell and class one seeded draw against
  `cell_chance` x the blended biome density; then one kind per phase (day, dusk, night) from the kinds active in that
  phase, weighted by `fauna_at` (registry names mapped by `names`) + each biome's `add`, times the biome weight at the
  cell centre. A group's members depend only on (seed, cell, class, kind), so a herd at day and dusk is the same herd.
  Each group has its own draw `u`; it shows while `u` < the class's share for the weather. Every draw:
  `RealmRng` `STREAM_MON_SPAWN`, entity `0x5FA0<<32 | cell` (carrion: `0x5FA1<<32 | site index`); bolts:
  `STREAM_MON_HUNT` by group id. No other randomness.
- **Where**: a ground member stands only where `place_ok`: inside the playable valley (4 m in), out of Belorgard's
  square (+8 m), hamlets (+20 m), 4 m from any river or lake edge and not under water, 3.5 m off every road, off every
  site pad, outside every site's and POI's keep-rects (+6 m) and keep-clear circles, and on ground rising under 1.4 m
  per 1.2 m. Flocks and mote anchors are kept out of Belorgard, hamlets and site footprints.
- **Pool** (`RegionFaunaView.tick`, every frame, from `AiDirector.tick` with every player slot's position and gait):
  cells within the farthest `drop_m` + a cell of any viewer are planned on a worker (6 a batch, high priority, never
  waited on) and let go beyond that from every viewer; the groups showing now are sorted by distance to the nearest
  viewer and taken while each class's `max` allows. Nothing per animal is kept but its clip phase and a herd's offset.
- **Behaviour**: ground animals graze / stand by a pure timer, look up at a viewer within 1.6 x flee distance, and
  bolt when one comes inside `flee_m` x `gait_flee[gait]`: a seeded distance and swerve, turned until every member may
  stand at the far end (a group with no such spot stays, watching). Herons and gamebirds fly up. Flocks circle or
  cross on paths that are pure functions of time over the highest ground of their ring/lane (planned with the cell).
  Motes drift, flutter, blink (fireflies), fall (ash) or stream along the wind (sand). Fewer birds in rain and storms,
  none in a blizzard; nocturnal kinds (owls, bats, foxes, moths, fireflies) at night.
- **Existing wildlife**: with the region on, `WildlifeHerds` keeps placing its six species by its own seeded cells, but
  in the country (outside Belorgard) only where `RegionFauna.wildlife_allows` says the biome has them (`wildlife`
  table): no deer in dunes. Belorgard's own herds are untouched.

## 5. Budgets (measured, seed 1, headless, shared machine)

- Plan: 1.2-1.9 ms a cell (worker), 1849 cells of the valley in 2.1-3.5 s if all were planned; in play only the
  ~120 cells near each viewer, 6 a batch.
- Main thread: a tick at most 3.4 ms in the test (pick 0.9, draw 2.3, cells 0.1; 3 viewers, 19 groups, 88 animals
  and birds); building a crowd (first sight of a species) is one per tick.
- Draw calls: one per creature model on screen + one for all motes: 4 in the test's busiest spot, 4-5 in the frames
  (5 with rabbits, hares, deer, boar, songbirds, crows: rabbit, deer, boar, songbird, crow). Shadows only for the
  large ground kinds (`shadow: true`), one extra draw per cascade each.
- Memory: the crowds' MultiMeshes (64 instances each) and the motes' 320.

## 6. Weather continuity across borders

Before: `LivingValley` rechecked `viewer_key` every 2 s and, when the dominant biome changed, called
`sync_weather_to_world(new_biome)` which `set_biome(..., true)` (a re-roll when the front had no odds there, and the new
microclimate at once), and `AtmosphereRig.apply_snapshot` snapped the sky, light and fog tints.

Now (`weather_carry.json`: `switch_weight` 0.6, `settle_s` 4, `hold_s` 90, `fade_s` 6):
- the new biome counts only when its weight where the viewer stands is >= 0.6 and has been for 4 s (no flip-flop on a
  seam);
- if the front now blowing has odds in the new biome, the sim's biome changes with no re-roll (`set_biome(b, false)`):
  the front goes on, and the next 6-hour turn of the Markov chain draws from the new biome's row, so it ends when it
  naturally would;
- if it has none (snow into dunes), it holds 90 s, or until the sim's own turn brings a state the new biome has, then
  the new biome rolls;
- the sky tint, light tint, fog colour and fog density cross over 6 s (smoothstep, relit every 0.25 s while fading);
- the soundscape still follows the dominant biome at once (unchanged).

## 7. Edits outside the lane (small, function-scoped)

- `game/ai/ai_director.gd`: `var region_fauna`; in `setup` the view is made when the world's region has a design and
  a look (`opts.ai_region_fauna`, default on) and `wildlife.allow_fn` is set; new `_fauna_weather()` (the sim's state
  and wind); `tick` calls `region_fauna.tick(dt, threats)` inside the wildlife part; teardown list,
  `set_characters_visible`, `drawn_mesh_count`.
- `game/ai/wildlife_herds.gd`: `var allow_fn` and one check in `_place_cell` (streamed, outside Belorgard, only when
  set).
- `game/scenes/valley/living_valley.gd` (PC lane): vars `_weather_carry`, `_carry_ms`; in
  `apply_live_weather_to_scene` the weather biome comes from new `_carry_weather_biome()` and the snapshot gets
  `tint_fade_s` (region on only); in `_process` the 2 s check also re-applies while a change is pending.
- `game/world/weather/atmosphere_rig.gd` (PC lane): vars for the fade, `_process` steps it, new `_step_tint_fade()`
  and `biome_air_now()`; in `apply_snapshot` the four biome air values go through the fade when the snapshot carries
  `tint_fade_s` > 0 and the rig already had weather, else are set at once exactly as before.

## 8. Gates

RESULTS_PLACEHOLDER

## 9. Pictures (`docs/cloud/l/fauna/`)

FRAMES_PLACEHOLDER

## 10. Open

- Fauna is drawn for every viewer from one node; split screen sees the union (as the roadside travellers).
- The weather (and so the fauna's weather) follows the local player only: one weather sim per world.
- No avoidance between herds and travellers beyond keeping 3.5 m off roads; herds do not amble.
- Gull, heron and vulture frames are the crow's and the camel is an antelope: proper models are a creature task.
- Flock heights come from the design's heights, not the built page's (within a metre or two; birds fly 3 m up or more).
