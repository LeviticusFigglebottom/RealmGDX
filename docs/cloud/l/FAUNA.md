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

Run one Godot at a time. `test_biome_fauna`, `test_weather_carry`, `raw_rng_lint` and `shipped_cache_check` were
rerun after merging `origin/claude/cloud-l-all` 5cd07653 (POIs round two moved the POI sites): fauna digest seed 1 is
now `00000000e10f5200` (was `a446b458` on 6f3c6e71, stable over 4 runs there), 0 of 2428 ground animals in a bad
place, carrion over 2 of 2 sites, tick at most 3.0 ms; all PASS. The rows below that give numbers from the earlier base
(6f3c6e71) are marked by their numbers; test_region_pages, test_roadside and test_biome_looks were run on 6f3c6e71 only.

| Gate | Result |
|---|---|
| `test_biome_fauna.gd` | **PASS** (17 checks). Digest seed 1 `00000000a446b458` in 4 separate runs (another seed `00000000920d519d`); 6 biomes' species sets all differ; 0 of 2424 ground animals in water / on a road or pad / in a site, POI, hamlet or Belorgard; carrion over 3 of 3 battlefield/nest sites; pool at the busiest spot 26 ground (cap 40), 62 birds (cap 64), 4 draw calls; main-thread tick at most 3.4-5.0 ms (worker batches 54-68 ms off it); nothing drawn and no cell kept away from every viewer; two viewers 1029 m apart get 14 and 10 groups; a boar herd bolts 22.8 m from a sprinting viewer onto good ground; at night only boar, fox, moths, owls; flocks clear 7 / storm 0 / blizzard 0; region on the AI director makes `RegionFauna`, region off no fauna node anywhere |
| `test_weather_carry.gd` | **PASS** (12 checks): 400 s on the seam never flips; rain carried into fen after 6 s with no re-roll; snow into dunes holds 90 s then re-rolls (or sooner when the sim's own turn allows); a real `WeatherClimateSim` keeps rain from meadow into fen and its next 12 turns draw only fen states; rig fog density half way at 3 s (0.0023 between 0.0006 and 0.004), exact at 6 s; without `tint_fade_s` set at once |
| `test_region_pages.gd` | **PASS** (Belorgard field digest f37e314f55ec0a2d, region on and off; shipped field cache used) |
| `test_roadside.gd` | **PASS** |
| `test_biome_looks.gd` | **PASS** (31 passed, 0 failed) |
| `raw_rng_lint.py check` | **0 errors; 0 global or unseeded uses** |
| `shipped_cache_check.sh` | **PASS** (14 files, 30772094 bytes; rebaked bytes equal the shipped ones: field, terrain, Hollowbone Barrow dungeon volume, craft) |

Belorgard / Barrow with the region off: the shipped-cache bytes (Belorgard's field and terrain, the barrow's dungeon
volume) are equal and test_region_pages' Belorgard digest is unchanged. `load_digest_probe.gd` (whole scene tree) was
not run against the base: with the region off no fauna code runs (`AiDirector` makes no view, `WildlifeHerds.allow_fn`
stays unset, the rig never sees `tint_fade_s` and sets the same four values as before).

Failures met and fixed on the way (stated plainly): cell planning first ran as a low-priority worker task and was
starved by the region's page and look tasks (nothing drawn); it is high priority now. Building a crowd's mesh and
coat textures on the main thread cost up to 19 ms; they are built on the worker with the model. Flocks sampling the
ground per bird per frame cost 13 ms; their floor is planned with the cell. The test once hung at exit waiting for a
second look's map workers; it joins them now.

## 9. Pictures (`docs/cloud/l/fauna/`)

Under xvfb + `--rendering-driver opengl3` (llvmpipe, Compatibility: colours, fog and light differ from Forward+; sun
shadows off). Made by `game/world/fauna/tools/fauna_frames.gd`; the real `RegionFaunaView` draws on the real page mesh
with the look's material. Index: `frames_seed1.json`, `frames_seed1_remapped.json`.

Seed 1's plan holds birch_hills, deepwood, highland_moor, mixed_forest, pine_upland and temperate_meadow. The other
biomes are shown by the look's picture `remap` (pine_upland as alpine, birch_hills as desert_dunes, mixed_forest as
fen, highland_moor as ashlands): those frames show the right fauna and ground colours on seed 1's shapes, but **their
camera places are not places in the seed-1 game**.

Camera places for the PC (seed 1, region on, default plan and knobs; frames made on base 6f3c6e71, before POIs round two moved some sites, so a herd may stand a cell away now; y from the design ground, adjust to the live
ground; sneak up, a herd bolts at flee distance):

| Frame | Remapped | Camera (x, y, z) | Look at (x, y, z) | Drawn there | Draw calls |
|---|---|---|---|---|---|
| temperate_meadow_10h0 (10:00) | no | (55.5, 2.0, 340.2) | (64.5, 0.1, 352.2) | rabbit 8, hare 5, deer 9, boar 5, songbirds 36, crows 8 | 5 |
| deepwood_17h0 (17:00) | no | (-316.5, 26.7, -315.4) | (-307.5, 28.6, -303.4) | boar 7, deer 4, ravens 16, songbirds 48, butterflies 17 | 5 |
| highland_moor_11h0 (11:00) | no | (454.1, 29.7, -803.8) | (463.1, 28.1, -791.8) | red deer 11, elk 2, deer 4, gamebird 4, songbirds 57, butterflies 7 | 5 |
| alpine_11h0 | yes | (-497.3, 63.7, -815.6) | (-488.3, 60.1, -803.6) | ibex 5, raptors 7, crows 21, songbirds 22 (+ ash motes from the remapped neighbour) | 6 |
| desert_dunes_13h0 | yes | (557.5, 23.2, 59.7) | (566.5, 23.6, 71.7) | antelope 33, lizard 7, vultures 19, doves 15, ravens 8 | 5 |
| fen_10h0 | yes | (-510.9, 9.7, 531.4) | (-501.9, 6.8, 543.4) | heron 10, midges 87, songbirds 63 | 3 |
| fen_22h5_close (22:30) | yes | (-503.6, 10.9, 168.9) | (-500.0, 9.6, 173.7) | fireflies 72, owls 3 | 3 |
| ashlands_15h0_close | yes | (541.0, 61.6, 640.1) | (544.6, 60.9, 644.9) | ash motes 156, lizard 8, ravens 7, vultures 7 | 6 |

Battlefield ravens: any `poi_battlefield` / `poi_monster_nest` site of the seed (3 on seed 1) has a flock circling
18-34 m up by day. On llvmpipe the motes read as single bright pixels at 6 m and the far birds as specks; the PC should
judge sizes, the firefly glow and blowing sand (not caught in a frame here: it lives within 55 m of a viewer in dunes).

## 10. Open

- Fauna is drawn for every viewer from one node; split screen sees the union (as the roadside travellers).
- The weather (and so the fauna's weather) follows the local player only: one weather sim per world.
- No avoidance between herds and travellers beyond keeping 3.5 m off roads; herds do not amble.
- Gull, heron and vulture frames are the crow's and the camel is an antelope: proper models are a creature task.
- Flock heights come from the design's heights, not the built page's (within a metre or two; birds fly 3 m up or more).
