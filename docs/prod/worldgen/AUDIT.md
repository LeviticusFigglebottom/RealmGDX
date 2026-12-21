# Worldgen audit: what Chronicle makes today (2026-12-18)

The worldgen lane checked Chronicle's world against GAME_PLAN 4.1, 4.2, 4.4, 4.5 and 4.11 and against the owner's
ask: "a truly distinct and dynamic worldgen system with POIs, towns of massively varying sizes, buildings,
cultures and biomes, kingdoms, elaborate dungeons", "fully playable, not a single preset village".

How it was checked:
- `chronicle_cli` (Linux build from integration 2b115976) ran old_empire, shattered_provinces and free_cities,
  seeds 1 and 2, for 100 years with `--summary --site all`.
- `game/world/worldgen/tools/chronicle_map_sheet.gd` (headless, `Chronicle.render_map(0)`) drew the political map
  at year 0 and year 100 for the same six worlds.
- The sources read were worldgen.cpp, map.cpp, sites.cpp, world.h and core_tokens.h.

![Chronicle political maps, year 0 and year 100](pics/audit_chronicle_maps_v1.jpg)

The sheet has three rows: free_cities, old_empire and shattered_provinces. Each row shows seed 1 (year 0, year 100),
then seed 2 (year 0, year 100). White dots are settlements, sized by tier.

## What exists and works

- **One sim, real history.** Over 100 years, realms rise and fall; wars, sieges, sacks, plagues, famines and
  town fires happen, and towns burn and rebuild. Borders on the year-100 maps differ visibly from year 0.
  The event log has causes. This matches GAME_PLAN 4.2 and must stay the source of truth.
- **Settlements on resources**, about 2.5 per km² × `settlement.density`. Their tier comes from population
  (hamlet < 150 people, village < 500, town < 1500, city < 5000, else metropolis) and changes over time
  (`EK_TIER_CHANGE`). `settlement.size_distribution` and `settlement.max_tier` are read.
- **Realms** have a capital, a culture (copied from the capital), a succession law, treasury, legitimacy, cohesion,
  admin capacity, armies, wars, treaties, plots and successions. Provinces are clusters of settlements.
- **Sites and buildings with history.** Every settlement has a Site and Building rows. Each building has an
  append-only history: founded, built, expanded, burned, rebuilt, abandoned, converted, reoccupied, demolished.
  The SiteDescriptor (`realm-site-descriptor/1`) exports them, and the CLI and the DLL print the same bytes.
  The site invariants hold (0 lot overlaps, 0 violations).
- **Hooks already reserved in the contract.** Site roles `SR_DUNGEON`, `SR_LAIR`, `SR_RUIN`, `SR_SHRINE`,
  `SR_BATTLEFIELD`, `SR_BURIAL`, `SR_MASS_GRAVE`, `SR_LANDMARK` and `SR_RESOURCE` exist. Site has `threat`, `dark`,
  `hoard_value`, `sanctity` and `occupant`. Founding reasons `found.ford` and `found.shrine` are named in SIM_CONTRACT.
  None of these are generated yet.
- **Watch mode and jump-in exist.** `spikes/chronicle_view` and `game/scenes/menu/watch_mode.gd` handle watch mode,
  and `player_join(slot, settlement, adopt_person)` handles jump-in.

## What is thin

| area | today | why it falls short of the ask |
|---|---|---|
| Map terrain | One 4-octave fbm height and one moisture field. Landmass is a fixed ramp: the coast is always the **west** edge for `coastline`. | Every world has the same shape. There are no ridges, ranges or valleys, and no temperature (the `world.climate`, `climate_spread` and `climate_axis` knobs are not read by Chronicle). |
| Biomes | 6 **classes** (water, meadow, forest, upland, mountain, wetland). The theme maps each class to one registry id. | Only **4-5 registry biomes** ever appear: temperate_meadow, mixed_forest, pine_upland, lakeland and rarely alpine. The registry has 37, and M8 wants 12 or more. `biomes.enabled`, `biomes.weights`, `biomes.target_count` and `biomes.patch_scale_km` are not read. |
| Rivers, lakes | None. Lakes are just low cells. `world.river_density` and `world.lake_density` are not read. | There are no fords, bridges, harbours on estuaries or river towns, though GAME_PLAN 4.1 lists rivers by flow accumulation. |
| Roads | `routes`: the 3 nearest neighbours as straight lines, plus links that join the pieces. | There are no road cells on the Map and no ranks. GAME_PLAN 4.1 says "roads are drawn where caravans actually travel". |
| Cultures | `culture.count` random centres. A settlement takes the culture of the nearest centre. | The biome is ignored (`data/cultures/*.json seeding.homeland_biomes` is unused), and so are `culture.enabled` and `culture.weights`. The culture *index* is not tied to a registry culture id in the sim. |
| Settlement sizes | Tier comes only from population. Building count is about one dwelling per household plus farmsteads and barns, so a hamlet has 25-110 buildings and a "town" has 200-950. | No farmsteads (1-3 buildings). Sizes do not match the owner's ladder: hamlet 6-15, village 20-40, town 60-120, city 150-400. Every tier looks the same: houses round a green. |
| Building types | 5: cottage, farmstead, barn, wayside_shrine, well. Every settlement has exactly 1 shrine and 1 well. | A 1865-building "city" has no market, temple, inn, hall, walls, gate or castle. `data/structures/settlements.json` (required, typical and optional types per kind) is unused. |
| Settlement kinds | `founding_reason` only. | No port, mining camp, fortress town, monastery town, nomad camp or warren. No districts and no layout. |
| Realms | Government is 1 (major) or 2 (minor). There are no relations at year 0, no heraldry seed in the sim, and the founding history is one `EK_FOUNDED` event. | old_empire ends with one realm holding 38 of 40 settlements (seeds 1 and 2). free_cities ends with **one** kingdom of 14 settlements (seeds 1 and 2): the "free cities" are gone by year 100. Distinct kingdoms do not survive the epoch. |
| Map size | 4 km by default (250×250 cells of 16 m). | This is fine and matches the schema. |

## What is missing

1. **POI sites.** There are no ruins, shrines, standing stones, watchtowers, bandit camps, mines, battlefields or
   monster lairs as Sites. `world.poi_density`, `factions.bandits` and `monsters.pressure` (for worldgen) are not
   read. History events that should leave a place behind leave nothing: a battle should leave a battlefield, a
   sacked or abandoned town should leave a ruin, a plague a plague pit.
2. **Dungeon sites.** None. `world.dungeon_density` (about 3.75 per km² with lairs) is not read. The region planner
   invents its own dungeons from its own seed. They have no kind or depth tier from the world and no history
   ("the crypt under the ruin of the town sacked in year 40").
3. **A tier-driven building list in the SiteDescriptor.** The descriptor cannot tell content "this is a walled
   market town with a square, a temple, a moot hall and three craft streets". Wall rings, gates, districts and a
   castle or keep per tier and threat are missing too.
4. **Rivers, fords and bridges, and roads with ranks** on the Map.
5. **Culture per realm and per site from the registry**, with homeland biomes, so that kingdoms feel different.
   Also government types from `government_bias`, and relations and history at genesis.
6. **The bridge to the playable world.** The live region planner takes only the *bearing* of nearby Chronicle
   settlements (`RegionPlanInputs.reduce_settlements`: id, x, z, population, tier, culture). It builds its own
   river, biomes, hamlets (all of kind `hamlet`) and dungeon sites around the hand-built Belorgard basin. Nothing
   in the valley comes from the Map, the SiteDescriptors or history. That is why the owner sees "a single preset
   village".

## What this means for the plan

All of the above goes into Chronicle itself, under its contract: fixed point, named streams, no theme nouns in
`src/`, and goldens re-blessed only on purpose with a written reason. The order follows the owner's ask:

1. **Map v2.** Warped and ridged height with the landmass by knob (coast side drawn from the seed), temperature
   from the climate knobs, rainfall, rivers by flow accumulation, lakes, and biome **registry** ids chosen by
   climate envelopes. The host passes these envelopes as data, so no biome noun enters `src/`. Overlays come last.
2. **Cultures from the registry** by homeland biome, per settlement and per realm. Then government from
   `government_bias`, year-0 relations and founding events.
3. **The settlement ladder.** Farmsteads (a new tier below hamlet) up to capital, a kind per site (port, mining,
   fortress, monastery and so on), and a tier-and-kind **structure list** in the SiteDescriptor from
   `data/structures/settlements.json`. Walls, gates, districts, square and castle by tier and threat. The building
   rows keep their history; content replays it in order (GAME_PLAN 4.11).
4. **POI and dungeon Sites** with history: battlefields from battles, ruins from sacks and abandonments, lairs,
   mines, shrines and standing stones. Each dungeon gets a kind and a depth tier.
5. **Roads from caravan use**, ranked, on the Map, with fords and bridges.
6. **The bridge.** The start region is cut from the Map, the Sites and the descriptors at the jump-in tick. Two
   jump-ins 30 years apart must look visibly different.

Blast radius: the Map feeds settlement placement, so Map v2 changes every world and every Chronicle hash. Many
game tests are pinned to old_empire seed 1 (Belorgard is settlement #4 there). The lane's proposal is to build v2
behind a world knob (`world.generator`: `classic` | `v2`, default `classic`) until the pictures prove it. Then the
default flips in one deliberate commit that re-blesses the goldens and updates the pins, with the reason written
down. See RECORDS.md for how partner lanes read the records.

## Map v2, organic and distinct (cloud V, 2026-12-21)

What changed in `chronicle/src/map_v2.cpp` and `worldgen.cpp` (all of it behind `world.generator = v2`; classic
worlds are bit-identical, goldens 6/6 and 18/18 OK):

- **Climate without stripes.** The `north_south` axis is tilted by a seeded angle (up to about 27 degrees,
  `WG_Climate` key 0x6004) and domain-warped along itself by broad noise (field 23), so isotherms bend; an
  independent meso-scale field (24) replaces the mirrored copy of the axis noise; `radial` is warped too. The
  biome envelopes read temperature and rainfall through a fine jitter (`WG_Biomes` fields 90, 91: ecotones that
  interfinger), and the patch lattices are read at a warped position (92, 93), so patch edges no longer follow
  lattice rows.
- **Landmasses that are not ovals.** A continent or island is a main ellipse plus 2-5 seeded satellite lobes
  (own radius, elongation and bearing) and 1-2 bays cut from the rim (`WG_Height` keys 0x5200+, 0x5300+); an
  archipelago island is 2-3 lobes (0x5400+). The coast noise is read at the warped position with broad (field 15)
  and fine (16) terms; continent and island fade to sea at a ragged edge. The relief samples the warped noise at
  sub-cell positions, which removes the terrace ripples of the old whole-cell warp.
- **Roads by caravan use** (`generate_roads_v2`, a view: no draws, the simulation never reads it): each route's
  use is its towns' caravans split over their road neighbours by population over distance, plus foot traffic;
  the busiest fifth are highways (3), the next 35 percent roads (2), the rest tracks (1). Routes are laid busiest
  first as the cheapest 8-neighbour path (climb weighed hard, a ford or bridge costs, sea and lakes closed, a
  cell already on a road at half price, so later routes join the trunks). Layer `road` in `map_layers()`,
  `cell_at()` and `--map-dump`.
- **Cultures from homelands.** Each culture slot's centre is the land cell farthest from the homelands already
  placed (24 seeded candidates, `WG_Cultures` keys 0x1000+); its homeland biome is the most common biome within
  about 400 m; the registry culture (`data/cultures`, `culture.enabled`, `culture.weights`) is drawn by its fit to
  that biome (homeland weight, else family tolerance, avoided families nearly never; each once while any is
  left; key 0x2000+). The CultureId is the culture's index in the sorted registry (as the host's
  `culture_id_from_index` reads it), trait means are the registry's plus a bell of 6, and a settlement joins the
  nearest homeland with the distance shortened by its biome's fit to that culture (stretched x4 where avoided).

**What this moves in v2 (and only v2):** the Map (biomes per cell, coasts, relief) feeds settlement siting and
yields (`site_resources` reads the biome class and habitability), so v2 settlement positions, yields, households,
provinces and realms all differ from the previous v2 build for the same seed; culture ids and culture trait means
differ too. Roads change nothing in the simulation.

How it was measured: `chronicle_cli --years 0 --set world.generator=v2 --map-dump` for old_empire x 5 landmasses x
seeds 1-10, huge (8 km, `world.climate_spread=2`) coastline and continent x seeds 1-5, and the other five presets
on their own landmass x seeds 1-10, with the build before (integration 032c6256) and after; then
`python3 tools/worldgen_audit/worldgen_audit.py --map-dumps DUMPS...` (columns explained in its source):
`band` = how well one straight axis predicts the biome (1 = pure stripes), `temp_r2` = R² of temperature on its
best straight axis, `top_patch` = largest one-biome patch share of land, `solidity` = area over convex hull of the
largest landmass, `culture_home` / `culture_fit` = share of settlements whose culture lists their biome as a
homeland biome / as homeland or tolerated family. Means per group, before → after:

| group (worlds) | biomes | biomes_1pct | evenness | top_patch | band | temp_r2 | islands | solidity | road_share | realms | realm_cultures | realm_govs | cultures | kinds | culture_home | culture_fit |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| archipelago (10) | 8.9 → 8.8 | 8.3 → 8.2 | 0.80 | 0.22 → 0.17 | 0.45 → 0.39 | 0.97 → 0.87 | 3.7 → 3.8 | 0.66 → 0.64 | 0.00 → 0.06 | 3.1 | 2.8 → 3.0 | 2.0 → 1.9 | 4.6 → 5.0 | 4.6 | 0.21 → 0.50 | 0.68 → 0.89 |
| coastline (10) | 9.9 → 9.7 | 8.8 → 8.6 | 0.76 → 0.75 | 0.35 → 0.34 | 0.41 → 0.35 | 0.97 → 0.87 | 1.4 → 1.1 | 0.87 → 0.86 | 0.00 → 0.04 | 3.1 → 3.2 | 2.9 → 2.7 | 2.0 | 4.8 → 4.9 | 6.4 → 6.1 | 0.07 → 0.55 | 0.57 → 0.89 |
| continent (10) | 9.8 → 10.0 | 8.3 → 9.1 | 0.75 → 0.77 | 0.33 → 0.31 | 0.41 → 0.30 | 0.96 → 0.86 | 1.7 → 1.2 | 0.83 → 0.85 | 0.00 → 0.05 | 3.2 | 2.7 → 2.9 | 1.9 | 4.7 → 4.9 | 5.9 → 5.3 | 0.15 → 0.53 | 0.59 → 0.92 |
| huge_coastline (5) | 23.0 → 25.8 | 13.4 → 12.8 | 0.78 → 0.76 | 0.13 → 0.11 | 0.35 → 0.28 | 0.97 → 0.85 | 1.8 → 2.0 | 0.83 → 0.84 | 0.00 → 0.04 | 3.2 | 2.6 → 2.8 | 1.8 | 5.0 | 7.6 | 0.15 → 0.55 | 0.57 → 0.81 |
| huge_continent (5) | 24.8 → 24.4 | 13.0 | 0.76 → 0.77 | 0.14 → 0.12 | 0.30 → 0.28 | 0.97 → 0.83 | 1.6 → 1.8 | 0.73 → 0.77 | 0.00 → 0.05 | 3.2 | 3.0 → 2.6 | 1.8 | 5.0 | 7.4 → 7.2 | 0.21 → 0.44 | 0.65 → 0.84 |
| inland (10) | 9.8 → 9.0 | 7.9 → 7.8 | 0.78 → 0.81 | 0.30 → 0.29 | 0.44 → 0.36 | 0.98 → 0.89 | 1.0 | 0.94 | 0.00 → 0.04 | 3.2 | 3.0 | 1.9 → 2.0 | 4.8 → 5.0 | 5.0 → 5.2 | 0.07 → 0.49 | 0.53 → 0.86 |
| island (10) | 9.4 → 9.6 | 8.1 → 9.5 | 0.76 → 0.80 | 0.31 → 0.26 | 0.41 → 0.32 | 0.95 → 0.83 | 1.7 → 1.5 | 0.74 | 0.00 → 0.06 | 3.2 → 3.1 | 2.7 → 3.1 | 1.9 | 4.5 → 5.0 | 5.6 → 5.4 | 0.18 → 0.47 | 0.64 → 0.88 |
| preset_daggerfall_classic (10) | 16.6 → 17.2 | 9.9 → 10.1 | 0.71 → 0.70 | 0.25 → 0.24 | 0.36 → 0.32 | 0.96 → 0.87 | 1.6 | 0.84 | 0.00 → 0.04 | 10.9 | 4.1 → 4.5 | 3.8 | 4.9 → 5.0 | 7.7 → 7.9 | 0.10 → 0.48 | 0.55 → 0.88 |
| preset_dark_age (10) | 8.3 → 8.4 | 6.6 | 0.69 → 0.67 | 0.46 | 0.45 → 0.36 | 0.97 → 0.87 | 1.4 → 1.1 | 0.87 → 0.86 | 0.00 → 0.03 | 4.0 | 3.2 → 3.1 | 2.4 | 4.7 | 5.1 → 5.5 | 0.10 → 0.47 | 0.61 → 0.88 |
| preset_free_cities (10) | 6.0 | 6.0 | 0.84 → 0.85 | 0.36 → 0.35 | 0.47 → 0.42 | 0.98 → 0.90 | 1.4 → 1.2 | 0.86 → 0.84 | 0.00 → 0.03 | 4.8 | 3.0 → 3.6 | 2.0 | 4.3 → 4.8 | 5.7 → 5.8 | 0.09 → 0.54 | 0.64 → 0.86 |
| preset_frontier_colonies (10) | 10.0 | 9.2 | 0.77 → 0.75 | 0.40 → 0.38 | 0.41 → 0.39 | 0.97 → 0.87 | 1.4 → 1.1 | 0.87 → 0.86 | 0.00 → 0.03 | 0.0 | 0.0 | 0.0 | 4.6 → 4.9 | 4.0 | 0.12 → 0.53 | 0.53 → 0.87 |
| preset_shattered_provinces (10) | 9.9 → 9.7 | 8.8 → 8.6 | 0.76 → 0.75 | 0.35 → 0.34 | 0.41 → 0.35 | 0.97 → 0.87 | 1.4 → 1.1 | 0.87 → 0.86 | 0.00 → 0.05 | 13.8 | 4.6 → 4.7 | 4.0 | 4.9 | 7.1 → 6.8 | 0.08 → 0.53 | 0.56 → 0.90 |

Per seed, old_empire continent:

| continent seed | biomes | top_patch | band | temp_r2 | solidity | roads | homelands (culture: biome) |
|---|---|---|---|---|---|---|---|
| 1 | 10 → 10 | 0.30 → 0.39 | 0.34 → 0.16 | 0.97 → 0.81 | 0.82 → 0.85 | 0.05 | hearthfolk: mixed_forest, hedgefolk: mixed_forest, clanfolk: karst, imperial: temperate_meadow, fenfolk: mixed_forest |
| 2 | 10 → 10 | 0.46 → 0.26 | 0.49 → 0.37 | 0.97 → 0.88 | 0.76 → 0.80 | 0.05 | canopy_kin: jungle, fjordfolk: taiga, hedgefolk: mixed_forest, clanfolk: taiga, hearthfolk: mixed_forest |
| 3 | 10 → 10 | 0.36 → 0.26 | 0.41 → 0.45 | 0.96 → 0.93 | 0.79 → 0.84 | 0.05 | hearthfolk: temperate_meadow, imperial: mixed_forest, fjordfolk: taiga, clanfolk: archipelago, forgefolk: taiga |
| 4 | 10 → 10 | 0.26 → 0.25 | 0.32 → 0.39 | 0.94 → 0.91 | 0.91 → 0.89 | 0.05 | hearthfolk: mixed_forest, imperial: mixed_forest, canopy_kin: jungle, steppe_riders: mixed_forest, wellfolk: mixed_forest |
| 5 | 10 → 10 | 0.23 → 0.14 | 0.43 → 0.26 | 0.91 → 0.84 | 0.88 → 0.79 | 0.06 | fenfolk: fen, canopy_kin: karst, imperial: temperate_meadow, hearthfolk: temperate_meadow, hedgefolk: temperate_meadow |
| 6 | 10 → 10 | 0.25 → 0.31 | 0.48 → 0.21 | 0.97 → 0.83 | 0.82 → 0.89 | 0.05 | fjordfolk: pine_upland, hearthfolk: mixed_forest, steppe_riders: taiga, hedgefolk: mixed_forest, imperial: temperate_meadow |
| 7 | 10 → 10 | 0.61 → 0.60 | 0.38 → 0.26 | 0.97 → 0.87 | 0.84 → 0.85 | 0.05 | fjordfolk: mixed_forest, fenfolk: mixed_forest, hearthfolk: mixed_forest, steppe_riders: mixed_forest, imperial: mixed_forest |
| 8 | 10 → 10 | 0.27 → 0.21 | 0.32 → 0.28 | 0.96 → 0.82 | 0.85 → 0.90 | 0.05 | imperial: mixed_forest, fjordfolk: pine_upland, hearthfolk: temperate_meadow, forgefolk: taiga, hedgefolk: mixed_forest |
| 9 | 8 → 10 | 0.29 → 0.30 | 0.57 → 0.41 | 0.98 → 0.89 | 0.92 → 0.80 | 0.05 | clanfolk: taiga, canopy_kin: karst, forgefolk: mixed_forest, fjordfolk: taiga, steppe_riders: taiga |
| 10 | 10 → 10 | 0.23 → 0.39 | 0.33 → 0.18 | 0.98 → 0.83 | 0.77 → 0.85 | 0.05 | clanfolk: mixed_forest, hearthfolk: pine_upland, fjordfolk: mixed_forest, hedgefolk: mixed_forest, imperial: temperate_meadow |

Reading it: the stripe measures fall everywhere (`band` -0.04 to -0.13, `temp_r2` from 0.95-0.98 to 0.82-0.90)
and the largest biome patch shrinks on most groups; biome count and evenness hold (they are set by
`biomes.target_count` and the climate knobs, not by shape). Islands, continents and archipelagos now have lobes,
bays and sounds (see the pictures); the convex-hull `solidity` barely moves on average because a 4 km map with
35-62 percent sea is mostly filled by its landmass, so the pictures are the better witness there. Settlements now
live in their culture's homeland biome about half the time (was 7-21 percent) and in country the culture
tolerates 81-92 percent of the time (was 53-68 percent). Realm count and government variety are set by the
presets and do not move; realm culture variety rises slightly on most groups. Not done: the forced "each culture
once" rule sometimes seeds a poor fit (canopy_kin on karst in continent seeds 4 and 9) when five cultures must be
placed on a temperate 4 km map.

![v2 map layers before](pics/v2_map_layers_before.png)
![v2 map layers after](pics/v2_map_layers_after.png)
![huge maps before and after](pics/v2_map_huge_before_after.png)
![more worlds after](pics/v2_map_presets_after.png)

Sheets: `python3 -I tools/worldgen/map_layers_sheet.py OUT.png DUMP.json ... [--layers ...] [--shrink 2]`
(biomes, relief, water, roads, realms; rows labelled by dump).
