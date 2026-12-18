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
