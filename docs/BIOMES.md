# REALM biome registry

*Status: v1, 2026-12-10; 2026-12-18 cloud-L registry lane: olive_terraces, laurel_forest and cactus_scrub added, hot, cold and dry-lowland envelopes widened (docs/cloud/l/REGISTRY.md). Implements owner decision 7 ("dozens of distinct biomes, each with its own look, POIs and quirks") and decision 3 (whimsical visuals with dark places as first-class features). The data lives in `data/biomes/`; config knobs are in `docs/CONFIG_SCHEMA.md` (`biomes.*`, `world.*`). The catalogue table in §10 is generated from the data.*

---

## 1. What a biome is

A biome is **data, not code** (GAME_PLAN §4.1, P6). It does not draw voxels. It chooses among the operations the reference already has (Flora `oak/birch/pine/dead/bush/fern/mushrooms/stump/fallen_log/boulder`, VoxelVolume `fill_blob/fill_taper/fill_cone`, the dungeon kit's carve/dress/stalactites/hang ops, VoxelLiquid, MatterSim materials) and supplies the parameters:

- where it goes;
- how the ground is shaped;
- which hand-picked shades it uses;
- what grows, lives and haunts there;
- what the weather and MatterSim ambient are;
- which POIs it rolls;
- how settlements adapt;
- 2–4 quirks that make it play differently.

**Rollout** (owner decision 7): M3 ≥ 3 biomes, M4 ≥ 6, M8 ≥ 12, then the full catalogue. Each file has a `rollout` tag:
- `v1` (5): temperate_meadow, mixed_forest, pine_upland, lakeland, underdeep. These are the region slice's proven set plus the dungeon kit.
- `M4` (1): deepwood.
- `M8` (14).
- `catalogue` (20).

The registry has **<!-- count: biomes -->40<!-- /count --> biomes**:
- 35 surface biomes;
- 4 overlays: oasis, blighted_land and skyshard_reach are stamped at worldgen, and warscar is born from battles;
- 1 underground layer, underdeep.

## 2. Files

```
data/biomes/_index.json           id, name, family, rollout, overlay?, layer: the registry order
data/biomes/_pois.json            POI catalogue: every POI declared once (builder, placement, spacing, situations, gore variants)
data/biomes/_shared_palette.json  groups every biome may use: settlement materials (shingle, slate, adobe, logwall, felt...) and natural ramps several biomes share (sandstone, granite, dunesand, peat, snow)
data/biomes/<id>.json             one biome
```

The data is canonical. Edit the JSON directly and run `python -I tools/config_lint.py`.

## 3. Placement and selection

**Units.** Placement uses the Chronicle map (16 m cells):
- `temperature_c`: annual mean in °C after `world.climate` and the lapse rate (−6.5 °C per 1000 m).
- `rainfall`: 0..1 (normalised).
- `elevation_m`: metres relative to sea level. Underground layers use negative values.
- `slope_max`: rise/run.
- `coast`: `any|prefer|required|forbidden`.
- `river`: `any|prefer|required`.

**Scoring.** For each cell, `fit = Π envelope_fit(axis)` with a soft falloff of 15% of the range outside each envelope. Then:

```
score(b) = lerp(storybook_noise(b), fit, biomes.climate_fidelity) × default_weight × biomes.weights[b] × adjacency
```

- `adjacency`: ×1.3 if a neighbouring patch is in `prefers`, ×0.3 if it is in `avoids`.
- Patches of about `biomes.patch_scale_km` grow from seeds on stream `worldgen.biome`.
- Edges blend over `biomes.edge_blend_m`: palette dithering by `hash3`, flora density cross-fade and height-parameter lerp.

**Overlays** (`placement.overlay`) do not compete in scoring. They are stamped onto host biomes (`hosts`, `*` = any):
- `oasis`, `skyshard_reach`: `trigger: worldgen`, at `biomes.overlay_rate`.
- `blighted_land`: `worldgen_or_chronicle`. It can spread if `biomes.dynamic_overlays` is on.
- `warscar`: `chronicle_event:battle`. It exists only where a recorded battle happened, and heals back to its host over `heal_years`.

Overlays with `ambient_c: "inherit_host"` take their MatterSim ambient from the host.

**Layers.** `layer: surface | underground`. `underdeep` is the cave layer beneath every surface biome. Dungeons and cave POIs open into it.

**Habitability** (0..1) scales founding-site scores. A world needs at least one enabled biome at ≥ 0.5 (rule R07).

## 4. Biome file schema (`realm-biome/1`)

| Field | Content |
|---|---|
| `id`, `name`, `family`, `tagline` | Identity. `family` ∈ temperate, wetland, highland, cold, arid, hot, volcanic, arcane, dark, coastal, tropical, subterranean. |
| `rollout`, `default_weight`, `habitability` | Milestone tag, base selection weight, settlement suitability. |
| `tone` | `{whimsy, dread}` 0..1. Content uses these to scale `content.whimsy` / `content.dark_places` locally, which keeps the contrast the owner asked for: the meadow is 0.9/0.15, the blightlands 0.1/1.0. |
| `placement` | §3. |
| `terrain` | `base_height_m`, `relief_m`, `roughness` (fbm amplitude), `octaves`, `domain_warp`, `ridge` (0 rounded .. 1 sharp ridged noise), `terrace_m` (0 = none), `erosion`, `features[]` (named TerrainFn feature generators such as `hoodoos`, `crevasses`, `tower_karst`, `floating_isles`), `strata[]` (palette group + depth, top→down). All noise is the bit-exact `fbm`/`value_noise`/`hash3`. |
| `palette` | `inherit[]`: reference `voxel_palette.gd` groups reused unchanged. `groups{}`: biome-local groups `{hex[], sway, glow, surface}`; a name that also exists in the reference overrides it for this biome only. `roles{top, sub, deep, cliff, path, shore, accent}` point at groups. |
| `water` | `tint`, `clarity`, `behaviour` (still, flowing, tidal, surf, frozen, spring, hot_spring, inverted), `freezes_in_winter`. |
| `flora[]` | `{species, op, density_per_ha, slope[], wetness[], altitude[], cluster, scale[], palette{group→group}, recipe}`. `op` is an existing Flora method or `planned:<name>` with a `recipe` written as fill operations. |
| `ground_cover[]` | `{group, density, where}`: single-voxel cover (tufts, flowers, snow, glow motes). |
| `fauna` | `critters[]` (ambient), `game[]` (huntable), `birds[]` (ambience and sky). |
| `monsters[]` | `{species, weight, family, lair, matter_hook, night_only}`. `family` is filtered by `monsters.species_set`. `human` rows are faction parties (bandits, pirates, cultists) governed by `factions.*`. `matter_hook` is the physics trait that makes the monster distinct (GAME_PLAN §4.10). |
| `weather` | `fronts{clear..storm}` weights for the reference `Weather.FRONTS`, `fog`, `wind_mult`, `light_tint`, `sky_tint`, `specials[]` (biome-only weather: ashfall, sandstorm, aurora, spore_bloom, mist_bank…), `season_amplitude`. |
| `matter` | MatterSim and conditions ambient, §8. |
| `pois[]` | `{poi, weight}` → `_pois.json`. |
| `settlement` | `materials{walls[], frame, roof}` (palette groups), `foundation_type`, `roof_styles[]` (weighted), `layout_bias`, `economy{grain, meat_fish, timber, stone, iron, cloth, luxury, extended{}}` as production multipliers, `special_buildings[]`, `max_tier`, `notes`. Applied with strength `culture.biome_adaptation`. |
| `quirks[]` | 2–4 entries of `{id, kind: gameplay\|visual\|both, doc, systems[], knob, rng_stream, params{}}`, §7. |
| `ambience` | `music[]`, `day[]`, `night[]` sound tags, mood `tags[]`. |
| `distinct_from` | One sentence on what no other biome has. Reviewers check this claim on the contact sheet. |
| `rng_streams` | Streams the biome's data parameterises (all registered). |

## 5. Art language (binding for every palette)

These rules come from `reference/game/world/voxel_palette.gd` and `flora.gd`, and the lint enforces the mechanical ones.

1. **A few hand-picked shades per material.** Use 3–6 sRGB hex shades per group (2 is fine for glow and accent groups). Shades are picked by `pick` (hash jitter) or `ppick` (painterly patches), never by random RGB. Characters' ramps go light→dark, as `CharacterKit` expects.
2. **Sway is semantic:**
   - 1.0: grass, tufts, reeds, flowers, wheat. These stack in runs of up to 6 (mesher rule).
   - 0.5: broadleaf crowns.
   - 0.35–0.4: needles and bush.
   - 0.95: hanging strands (`HANG_SWAY`: moss, roots, kelp, lianas, willow, charms).
   - 0: everything solid.
3. **Glow is for light only:** lamps, embers, fungus, crystal, wisps, fissures, arcane veins, aurora. Glowing voxels ignore AO and keep full brightness, so use them sparingly as accents. They are also a biome's night signature.
4. **The surface kind drives the rain response** (`voxel.gdshader`): porous kinds darken, hard kinds gloss. The 13 kinds are MATTE, LEAF, STONE, WOOD, METAL, GLASS, SOIL, CLOTH, SKIN, MUD, GRASS, HANG, SEEP.
5. **Whimsy lives in the palette, dread in places.** Even dark biomes keep warm, saturated accents (witchwood's ember leaves, necropolis ghostlights). Darkness comes from POIs, events, light level and fog, not from a global grey filter (owner decision 3). Only `blighted_land` desaturates, and that is its one job.
6. **Budget.** Storage uses 16-bit global ids with an 8-bit palette per section (GAME_PLAN caveat 2).
7. **Naming (M0 review).** A biome-local group is registered in the global id table as `<biome_id>.<group>` (e.g. `alpine.snow`, `glacier.snow`), so the same short name may carry a different ramp in different biomes without colliding. Two biomes that need the *identical* ramp must not each declare it: promote it to `_shared_palette.json` and inherit it. The former duplicates `sandstone` (desert_dunes, oasis) and `granite` (highland_moor, pine_upland) were promoted to `_shared_palette.json` (PR #4, 2026-12-10); `tools/biome_sheets` flags any new ones. Same-name/different-ramp groups (`snow`, `cliffrock`, `seagrass`, `dunesand`, `tilework`, `peat`, `redsoil`, `flowstone`) are legal under the prefix rule. A biome should stay at or under about 60 own entries, so the mesher's 255-per-section limit holds even where 3 biomes meet a town.

## 6. POI catalogue and dark places

`_pois.json` declares <!-- count: biomes.pois -->88<!-- /count --> POIs once:
- `builder`: an existing op (`cottage_builder:*`, `masonry:*`, `flora:*`, `dungeon:*`, `voxel_liquid:*`, `matter:*`) or `planned:<op>`;
- `placement` rule and `min_spacing_km`;
- `situations` they seed (GAME_PLAN §4.8 kinds);
- `tags`.

Biomes weight them, and `world.poi_density` scales all draws.

**Dark POIs are first-class** (owner decision 3). There are <!-- count: biomes.pois.dark -->23<!-- /count -->, and every biome rolls at least one (lint warning otherwise), even the Blossom Vale (its `too_perfect` quirk guarantees one per patch). Their weights are multiplied by `content.dark_places`. Each has three **gore variants** selected by `content.gore`, so the same place exists for every player and only its dressing changes. The levels follow STYLE_RULES §7.2 (binding): `low` = the reference's own level (dried stains, bone and rag, hooded or shrouded figures, no flesh); `full` = remains keep their `NpcLook` clothing, fresh blood and gibs, still no face detail on the hanged. (M0 review: the gibbet, gallows, hanging-tree, wreckers and pirate-gibbet variants were corrected to this rule.)

| POI | Dark | Builder | Placement | Gore variants (off / low / full) |
|---|---|---|---|---|
| `gallows_hill` Gallows Hill | yes | planned:gallows | hilltop_near_road | empty swinging nooses, crows / hanged figures in sacking hoods / hanged bodies left in their own clothes as a deterrent (hooded, no face detail), gibbets, pecked bones beneath |
| `gibbet_cage` Gibbet Cage | yes | planned:gibbet | crossroads | empty rusted cage / dry remains in the cage: bone and rag, no flesh / remains in their own clothes, flies, carrion birds |
| `hanging_tree` Hanging Tree | yes | flora:dead_large+rope | lone_tree | frayed ropes only / a hooded, sacked figure, cut down within a game day / several hanged bodies in their own clothes, bones in the roots |
| `plague_pit` Plague Pit | yes | planned:pit_lime | outside_settlement | lime-covered mound and a marker / shrouded bodies at the edge / heaped bodies, lime, rats |
| `crypt` Crypt | yes | dungeon:crypt | churchyard_or_hill | sealed coffins / open coffins with bones / bodies in grave clothes, ossuary walls |
| `barrow` Barrow | yes | dungeon:barrow | ridge_or_plain | dust and grave goods / skeletal kings in armour / desiccated bodies, sacrificed retainers |
| `battlefield` Old Battlefield | yes | planned:battle_scar | open_flat | rusted arms and mounds / bones among the weapons / unburied dead, carrion birds |
| `execution_block` Execution Square | yes | planned:scaffold | settlement_square | block and scaffold / stained block, a basket / heads on spikes over the gate |
| `ossuary` Ossuary | yes | dungeon:ossuary | settlement_edge | tidy skull niches / bone chandeliers / fresh bones being cleaned |
| `mausoleum_row` Mausoleum Row | yes | planned:mausoleums | necropolis | sealed tombs / broken tombs, bones / looted tombs, scattered corpses |
| `necromancer_tower` Necromancer's Tower | yes | dungeon:tower_dark | remote_high | bone decor / corpse workbenches / vats, flayed specimens |
| `witch_hut` Witch's Hut | yes | cottage_builder:crooked | deep_wild | jars of herbs, bone charms / animal skulls, a caged child's shoe / a cauldron with remains |
| `sacrificial_altar` Sacrificial Altar | yes | planned:altar_stone | high_or_hidden | blackened stone / dark dried stains on the stone / a fresh victim |
| `bog_body_site` Bog Body | yes | planned:bog_body | bog | a strange shape in the peat / a tanned body with a rope / a tanned body, throat cut, entrails |
| `wreckers_light` Wreckers' False Light | yes | planned:false_beacon | headland | a lantern and rope / shrouded drowned sailors laid out on the rocks / bodies looted on the shore |
| `pirate_gibbets` Pirate Gibbets | yes | planned:gibbet_shore | harbour_mouth | chains at the tide line / bone and rag in chains / tar-coated corpses |
| `bone_pit` Bone Pit | yes | planned:pit_bones | monster_territory | old weathered bones / fresh bones / carcasses and gore |
| `plague_village` Plague Village | yes | planned:village_sealed | remote | barred doors / bodies under sheets / bodies in the street |
| `blight_heart` Blight Heart | yes | planned:blight_core | blight_center | pulsing corrupt stone / fused animal bones / fused bodies in the stone |
| `giant_grave` Giant's Grave | yes | planned:giant_cairn | mountain_pass | cairn / huge bones / huge rotting corpse |
| `wolf_den` Wolf Den | yes | dungeon:den | forest_or_taiga | bones / gnawed carcasses / a half-eaten traveller |
| `hunting_lodge` Hunting Lodge | yes | planned:hunting_lodge | forest_core | an empty gibbet cage by the kennel gate, antlers on the gable / a poacher's remains in the gibbet: bone and rag, no flesh, a snare hung round the neck / a hooded poacher left in their own clothes in the gibbet, flies, hounds gnawing a deer carcass below |
| `sand_swallowed_caravan` Sand-Swallowed Caravan | yes | planned:sand_swallowed_caravan | dune_trough | half-buried wagons, bleached ox and camel skulls / drovers' skeletons in rag and harness beside the wagons, no flesh / sun-dried bodies of the caravan folk in their own clothes, a camel half-eaten, vultures |

Gallows, gibbets and execution squares also hook into law and policy. An execution is a scheduled Chronicle event (`content.dark_events`), so the gallows on the hill is sometimes in use, with a crowd.

## 7. Quirks: how biomes play differently

Each biome has 2–4 quirks. Each quirk is:
- `gameplay` (changes a rule), `visual` (changes what you see) or `both`;
- listed with the `systems` that implement it;
- tied to a **knob**, by default `biomes.quirk_intensity`, which scales every numeric `param` toward neutral (0 = off);
- tied to an **RNG stream**, by default `biome.quirks`.

Quirk ids are globally unique (lint), so no two biomes share a mechanic by accident.

Examples of the range:
- **Movement and terrain:** fen `sinking_ground`, badlands `gumbo`, glacier `crevasses`, coastal_cliffs `gales` (physics shove), skyshard_reach `low_gravity`.
- **Physics and magic combos:** salt_marsh `brine` (Storm ×1.3), tundra `aurora_magic`, crystal_barrens `resonance` (Storm chains between spires), fungal_forest `spore_explosion`, glacier `meltwater`, obsidian_fields `live_fissures`.
- **Fire:** pine_upland `crown_fire`, fen `smouldering_peat` (resurfaces days later), steppe `grass_fire_fronts`, highland_moor `muirburn`, mangrove `always_wet`.
- **Time and history:** desert_dunes `migrating_dunes` (ruins buried and revealed), river_delta `shifting_channels`, jungle `overgrowth`, warscar `chronicle_born`, blighted_land `blight_spread` / `cleansing`.
- **Economy and politics:** oasis `water_rights` / `caravan_hub`, chalk_downs `hill_figures` (legitimacy), ashlands `fertile_edges`, salt_marsh `salt_economy`, archipelago `isle_isolation`.
- **Perception:** deepwood `green_twilight`, highland_moor `mist_banks`, necropolis_plain `ever_dusk`, taiga `tracks_persist`, crystal_barrens `prism_light`.

## 8. MatterSim and conditions ambient

The `matter` block feeds the systems that are already ported:

| Field | Consumer |
|---|---|
| `ambient_c {day, night, season_swing}` | `MatterSim.set_ambient(c)` each game hour. `c = lerp(night, day, sun) + season_swing × season_wave − 6.5 × elevation_km`. Air cells decay toward it (2%/tick, SPEC). `"inherit_host"` on overlays. |
| `humidity` | `VoxelConditions` baseline wetness target and drying target; the scale for weather soak. |
| `ground_soak` | Initial `soak` of surface cells when a section is first simulated (wet ground conducts Storm). |
| `dry_rate_mult` | Speed at which soak decays. |
| `fire_spread_mult` | Multiplies `magic.fire_spread_rate` for natural fuel in this biome (towns use `magic.fire_spread_in_towns`). |
| `sanctity_bias` | −1..1 offset added to the MatterSim `sanctity` field. Negative = corrupt ground where undead are stronger (blight, necropolis, witchwood); positive = sacred (oasis spring, fey vale). |
| `notes` | The intended physics character in one sentence. Soak tests check it. |

## 9. Lint (`tools/config_lint.py`, biome part)

| Rule | Level |
|---|---|
| All required fields present; `id` = filename. | error |
| Palette hex valid, surface kind valid, sway 0..1, 3–6 shades (2 allowed for glow/accent). | error/warn |
| `inherit` groups exist in the reference `voxel_palette.gd` (parsed from source). | error |
| Roles, strata, ground cover, flora palette overrides and settlement materials resolve to a local, inherited, shared or reference group. | error |
| Flora `op` exists in the reference `flora.gd` (parsed), or is `planned:` with a `recipe`. | error/warn |
| Monster `family` ∈ `monsters.species_set` options (+ `human`). | error |
| Weather fronts list exactly the 6 reference fronts with positive total. | error |
| POIs exist in `_pois.json`; dark POIs have off/low/full gore variants; every biome has ≥ 1 dark POI. | error/warn |
| 2–4 quirks; quirk ids globally unique; quirk knob/stream/systems registered. | error |
| Overlay hosts and adjacency ids exist. | error |
| **Distinctness:** no two biomes share the same top-surface palette. | warn |
| Registry has ≥ 24 biomes (owner decision 7). | error |

Current result: 0 errors, 0 biome warnings.

## 10. Catalogue (generated)

| # | Id | Name | Family | Rollout | Placement (T C / rain / elev m) | Signature (what makes it distinct) | Quirks |
|---|---|---|---|---|---|---|---|
| 1 | `temperate_meadow` | Temperate Meadow | temperate | v1 | 7..15 / 0.45..0.75 / 2..120 | The baseline: green-gold, open and safe; every other biome is defined against it. | haymaking, hedgerow_cover, market_day |
| 2 | `mixed_forest` | Mixed Forest | temperate | v1 | 5..13 / 0.5..0.85 / 10..300 | A walkable, varied forest with three tree species; brighter and gentler than deepwood. | woodcutting, dappled_light |
| 3 | `pine_upland` | Pine Upland | highland | v1 | 1..9 / 0.4..0.8 / 200..900 | Single-species dark-green slopes over pale granite; cold clear water; cabin villages. | crown_fire, granite_echo |
| 4 | `lakeland` | Lakeland & River Shore | wetland | v1 | 6..14 / 0.55..0.9 / 0..150 | Water-first landscape: lilies, willow curtains and boathouses; soaked = Storm-dangerous. | ferries, ice_roads |
| 5 | `deepwood` | Old-Growth Deepwood | temperate | M4 | 6..14 / 0.7..1.0 / 20..400 | Scale and darkness: 3x trees, moss-green light; nothing else feels this enclosed. | green_twilight, lost_paths, giant_scale |
| 6 | `birch_hills` | Birch Hills | temperate | M8 | 3..10 / 0.4..0.75 / 80..500 | Pale trunks and seasonal gold; the only painted-wall villages; brightest forest. | autumn_blaze, valley_echo, birch_tinder |
| 7 | `blossom_vale` | Blossom Vale | temperate | M8 | 9..16 / 0.5..0.8 / 20..250 | Pink-white canopy everywhere; pure whimsy with a single hidden dark heart. | eternal_bloom, fey_bargains, too_perfect |
| 8 | `witchwood` | Witchwood | dark | M8 | 4..12 / 0.45..0.85 / 20..400 | Halloween palette and crooked silhouettes: the whimsical-dark bridge biome. | endless_autumn, hex_marks, pumpkin_lanterns |
| 9 | `fen` | Fen & Bog | wetland | M8 | -2..12 / 0.75..1.0 / 0..80 | Brown-black water and ochre moss, fog and green wisps; the ground itself is the hazard. | sinking_ground, smouldering_peat, wisp_lure, bog_preservation |
| 10 | `salt_marsh` | Salt Marsh | coastal | M8 | 5..16 / 0.4..0.8 / -2..6 | Flat, silver-purple and tidal; the map changes twice a day. | tides, brine, salt_economy |
| 11 | `chalk_downs` | Chalk Downs | temperate | M8 | 7..14 / 0.3..0.6 / 60..280 | White-under-green: chalk shows wherever turf breaks; giant figures; barrow-crowned ridges. | hill_figures, white_scars, dew_ponds |
| 12 | `highland_moor` | Heather Moor | highland | M8 | 2..9 / 0.55..0.9 / 200..700 | Purple-and-rust carpet with grey tors; mist is the signature hazard. | mist_banks, muirburn, tor_lookouts |
| 13 | `alpine` | Alpine Peaks | highland | M8 | -4..6 / 0.4..0.9 / 900..3000 | Vertical: the tallest relief, lapse-rate climate, snowline and avalanches. | thin_air, avalanches, lapse_rate |
| 14 | `glacier` | Glacier & Icefield | cold | catalogue | -25..-4 / 0.3..0.9 / 300..3000 | Blue glowing ice instead of ground; crevasse hazard; frozen-in history. | crevasses, frozen_history, meltwater, frost_amp |
| 15 | `taiga` | Taiga | cold | M8 | -6..3 / 0.35..0.75 / 20..700 | Near-black spruce under white snow; seasonal extremes; tracks in snow. | tracks_persist, deep_winter, cold_exposure |
| 16 | `tundra` | Tundra | cold | catalogue | -22..-5 / 0.1..0.85 / 0..400 | Flat pastel lichen floor, zero trees, aurora sky; bones thaw from the ground. | aurora_magic, permafrost, endless_sky |
| 17 | `redrock_canyon` | Red-Rock Canyon | arid | catalogue | 12..24 / 0.1..0.35 / 300..1500 | Banded red stone and vertical canyon play; flash floods. | flash_floods, strata_bands, ledge_fighting |
| 18 | `badlands` | Badlands | arid | catalogue | 8..22 / 0.05..0.3 / 100..900 | Multicolour striped clay maze; fossils and bone dragons; almost nothing burns. | crumbling_hoodoos, fossil_trade, gumbo |
| 19 | `steppe` | Grass Steppe | arid | M8 | 4..16 / 0.2..0.45 / 0..800 | Moving sea of sway-grass to the horizon; mobile towns; fire fronts. | grass_fire_fronts, far_horizon, mobile_towns |
| 20 | `savanna` | Savanna | hot | catalogue | 20..36 / 0.3..0.66 / 50..1200 | Gold grass + flat crowns + red soil; wet/dry season engine. | wet_dry_seasons, waterhole_dusk, termite_cathedrals |
| 21 | `desert_dunes` | Desert Dunes | hot | catalogue | 22..40 / 0.0..0.12 / 0..800 | Pure sand-gold where almost nothing grows; shifting terrain; extreme day/night. | migrating_dunes, diurnal_extremes, no_soak |
| 22 | `oasis` | Oasis | hot | catalogue | 20..34 / 0.0..0.2 / 0..600 (overlay: worldgen) | Turquoise water and green palms against sand; a tiny overlay biome that dominates trade. | water_rights, caravan_hub, sacred_spring |
| 23 | `ashlands` | Volcanic Ashlands | volcanic | catalogue | 5..25 / 0.1..0.6 / 100..2000 | Grey-black ground with yellow sulfur and orange glow; fertile margins. | ashfall, fertile_edges, vent_forges |
| 24 | `obsidian_fields` | Obsidian Fields | volcanic | catalogue | 5..30 / 0.0..0.5 / 200..2500 | Black mirror-glass ground with orange glowing seams; the most alien surface. | razor_ground, mirror_world, live_fissures |
| 25 | `fungal_forest` | Fungal Forest | arcane | catalogue | 8..20 / 0.7..1.0 / 0..500 | Violet/teal caps the size of trees, glowing at night; spore mechanics. | spore_visions, spore_explosion, night_glow |
| 26 | `crystal_barrens` | Crystal Barrens | arcane | catalogue | -5..25 / 0.0..0.6 / 100..2000 | Glowing blue/rose crystal on grey; Storm chains; caustic rainbows. | resonance, prism_light, humming |
| 27 | `blighted_land` | Blightlands | dark | M8 | -5..25 / 0.0..1.0 / 0..1500 (overlay: worldgen_or_chronicle) | Drained, sickly violet-grey with glowing veins; the overlay that spreads. | blight_spread, crop_failure, cleansing, undead_regen |
| 28 | `necropolis_plain` | Barrow Plain & Necropolis | dark | M8 | 0..18 / 0.15..0.6 / 50..600 | Permanent dusk over mounds and tomb streets; the undead's home turf. | moonless_rising, grave_goods, ever_dusk |
| 29 | `warscar` | Warscar | dark | M8 | -10..35 / 0.0..1.0 / 0..1500 (overlay: chronicle_event:battle) | History made visible: an overlay that only exists because a battle happened there. | chronicle_born, salvage, restless_dead |
| 30 | `coastal_cliffs` | Coastal Cliffs | coastal | M8 | 3..16 / 0.4..0.9 / 10..200 | Vertical sea walls, white guano ledges, surf; gale shoves. | gales, wreckers, tide_caves |
| 31 | `archipelago` | Sea Stacks & Archipelago | coastal | catalogue | 5..26 / 0.3..0.9 / -20..80 | Turquoise shallows and dozens of stacks; boats and tides. | boat_travel, clear_shallows, isle_isolation |
| 32 | `mangrove` | Mangrove | tropical | catalogue | 22..36 / 0.6..1.0 / -2..5 | Arched stilt roots over brown water; walkway villages; firefly nights. | root_walkways, always_wet, firefly_nights |
| 33 | `jungle` | Jungle | tropical | catalogue | 22..38 / 0.66..1.0 / 0..1200 | Maximum colour and verticality; daily deluge; ruins swallowed by roots. | overgrowth, afternoon_deluge, canopy_layers |
| 34 | `river_delta` | River Delta | wetland | catalogue | 8..28 / 0.4..0.9 / -2..10 | Flat green-brown channel maze, papyrus and mudbrick; floods feed the biggest cities. | annual_flood, shifting_channels, plague_crossroads |
| 35 | `skyshard_reach` | Skyshard Reach | arcane | catalogue | -5..28 / 0.2..1.0 / 50..2000 (overlay: worldgen) | Floating islands, upward waterfalls, glowing veins: the signature 'wow' anomaly. | floating_isles, wild_surges, low_gravity |
| 36 | `karst` | Karst Spires | highland | catalogue | 10..26 / 0.5..0.95 / 50..900 | Vertical grey-white pinnacles with green caps; holes everywhere. | vanishing_rivers, sinkhole_collapse, pinnacles |
| 37 | `olive_terraces` | Olive Terraces | temperate | catalogue | 15..21 / 0.3..0.62 / 10..800 | Stepped dry-stone terraces of silver-green olives, black cypress spires and whitewashed terracotta villages on warm dry hills; the only biome built from terrace steps and the only Mediterranean summer land. | olive_harvest, terrace_steps, cicada_noon |
| 38 | `laurel_forest` | Laurel Cloudwood | temperate | catalogue | 14..22 / 0.62..1.0 / 0..1400 | A warm evergreen forest wrapped in cloud: glossy laurel canopy, tree ferns and beard moss, dripping all year; the only forest that is both warm and never loses its leaves outside the tropics. | cloud_drip, laurel_crowns, bearded_branches |
| 39 | `cactus_scrub` | Cactus Scrub | arid | catalogue | 20..38 / 0.1..0.3 / 0..1400 | Pale caliche flats studded with columnar cacti, blue agave rosettes and creosote: the only land whose trees are succulents, between the bare dunes and the grass savanna. | spine_ground, succulent_water, flash_bloom |
| 40 | `underdeep` | Underdeep Caverns | subterranean | v1 | -30..40 / 0.0..1.0 / -400..-10 (underground) | The underground layer every surface biome sits on; reuses the reference dungeon kit wholesale. | darkness, cave_ins, constant_climate |

## 11. Adding or promoting a biome

1. Copy the nearest biome JSON and change `id`, `distinct_from` first. If you cannot state what no other biome has, do not add it.
2. Build the palette from inherited reference groups plus at most about 8 new groups. Write hex shades by hand.
3. Use existing Flora ops where possible. A `planned:` op needs a `recipe` made of fill operations, and is implemented as a new Flora method (operations only, never raw voxels, GAME_PLAN §2).
4. Write 2–4 quirks with unique ids that each touch a real system, and add at least one dark POI.
5. Run `python -I tools/config_lint.py`.
6. To promote a biome to a milestone (`rollout`), it needs a **QA view set**: a 3×3 contact sheet of 64 m tiles at noon, dusk and rain, plus a night tile, plus one tile at each neighbouring-biome edge. The owner reviews it, and issues go to the design-rigor ledger as gates (style memory: "natural, no clipping, correct orientation").
