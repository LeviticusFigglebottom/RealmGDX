# Census of the lands

2026-12-23, NATURE lane. Counted in the running world (`game/world/region/tools/biome_census.gd`, headless), not from data files.
Run 1: commit 38266a00b (request 1223_072326). Run 2: commit a0eb0fb3c (request 1223_105847). Column "run" says which one a row is from.

**What it is worth.** One start per land and three ground blocks of it, so a small number of places is a hint, not a proof. Places are
counted over the land's whole share of that one country. Lands were asked for by name; what the usual game rolls is further down.

## Lands without a story place (9 of 32)

alpine, ashlands, blighted_land, crystal_barrens, glacier, necropolis_plain, obsidian_fields, redrock_canyon, skyshard_reach

No place of the story kinds (camp, shrine, watchtower, battlefield and so on) lies in them. Most still have settlements and set pieces
(cairns, boulders, bones, old walls); skyshard_reach has none of those either.
The number swings with the country: desert_dunes had none in run 1 and three in run 2, redrock_canyon has none in run 2. So a land
with none here needs a rule that gives it places, not one more seed.
Row 3 of the slice wants at least two places worth a detour in each land. Those with one: badlands, cactus_scrub, fungal_forest, karst, savanna, tundra.

## Lands never laid down, even when asked for

warscar, oasis, archipelago, coastal_cliffs, mangrove, river_delta, salt_marsh

- warscar, oasis: cause known, with worldgen (oasis is mended on its branch `claude/prod-worldgen-lands`, not merged at this commit).
- the five shore lands wait for the shore.

## What the usual game shows (ten seeds, run 1)

birch_hills, highland_moor, mixed_forest, pine_upland and temperate_meadow in 10 of 10; witchwood 7; deepwood 3; no other land.
Worldgen changes the planner so that there are more, and other ones from seed to seed.

## The table

"Own" small plants: found in at most 3 of the counted lands; own trees: in at most 2. Lands with no own small plant get three each next
(branch `claude/prod-nature-bark`, not in these runs).

| land | run | small plants | own small plants | own trees | set pieces of nature | story places | which |
|---|---|---|---|---|---|---|---|
| alpine | 2 | 6 | gentian, saxifrage | spruce_snow, spruce_young | 4 | 0 | **none** |
| ashlands | 1 | 3 | fireweed | none | 18 | 0 | **none** |
| badlands | 2 | 4 | sage | none | 11 | 1 | pilgrim_cairn |
| birch_hills | 1 | 26 | nettle | aspen, birch_gold, silver_blossom | 80 | 14 | bandit_camp, border_post, hermit_hut, hunting_lodge, mine_entrance, monster_nest, old_bridge, outlying_farm, roadside_shrine, standing_stones, watchtower, waystation, wizards_ruin, woodcutter_camp |
| blighted_land | 1 | 3 | none | witch_tree | 4 | 0 | **none** |
| blossom_vale | 1 | 14 | none | blossom | 31 | 6 | hermit_hut, hunting_lodge, mass_grave, standing_stones, standing_stones, woodcutter_camp |
| cactus_scrub | 2 | 4 | none | agave_bloom | 16 | 1 | mass_grave |
| chalk_downs | 1 | 24 | flints, harebell | none | 29 | 3 | battlefield, monster_nest, old_bridge |
| crystal_barrens | 1 | 5 | none | crystal_spire | 8 | 0 | **none** |
| deepwood | 1 | 23 | caps_glow | beech | 29 | 9 | border_post, hunting_lodge, mine_entrance, outlying_farm, pilgrim_cairn, roadside_shrine, watchtower, waystation, woodcutter_camp |
| desert_dunes | 2 | 5 | marram | none | 34 | 3 | border_post, hermit_hut, roadside_shrine |
| fen | 1 | 17 | cattail, cotton, fen_lamp, flag_iris | bog_alder | 12 | 3 | bandit_camp, mass_grave, monster_nest |
| fungal_forest | 1 | 9 | caps_glow | giant_cap, giant_cap_teal | 29 | 1 | wizards_ruin |
| glacier | 2 | 2 | frost_flower | none | 12 | 0 | **none** |
| highland_moor | 1 | 11 | bilberry, bog_asphodel, cotton | none | 101 | 11 | hermit_hut, mass_grave, mine_entrance, old_bridge, pilgrim_cairn, roadside_shrine, shipwreck, standing_stones, watchtower, waystation, wizards_ruin |
| jungle | 1 | 8 | none | jungle_giant, palm, silver_blossom | 17 | 4 | border_post, hermit_hut, hunting_lodge, outlying_farm |
| karst | 1 | 26 | hartstongue | none | 14 | 1 | bandit_camp |
| lakeland | 1 | 22 | cattail | aspen, bog_alder | 16 | 2 | monster_nest, waystation |
| laurel_forest | 2 | 14 | none | none | 16 | 2 | bandit_camp, border_post |
| mixed_forest | 1 | 24 | cattail | beech, blossom, copper_beech | 96 | 14 | bandit_camp, hermit_hut, mass_grave, mine_entrance, monster_nest, old_bridge, outlying_farm, roadside_shrine, shipwreck, standing_stones, standing_stones, watchtower, waystation, wizards_ruin |
| necropolis_plain | 1 | 6 | asphodel | none | 10 | 0 | **none** |
| obsidian_fields | 1 | 1 | none | obsidian_shard | 6 | 0 | **none** |
| olive_terraces | 2 | 14 | none | cypress, olive | 25 | 4 | hunting_lodge, monster_nest, watchtower, wizards_ruin |
| pine_upland | 1 | 13 | none | larch, pine_b | 22 | 4 | border_post, hunting_lodge, pilgrim_cairn, woodcutter_camp |
| redrock_canyon | 2 | 6 | paintbrush, prickly_pear | none | 13 | 0 | **none** |
| savanna | 1 | 8 | red_grass | none | 11 | 1 | standing_stones |
| skyshard_reach | 1 | 7 | sky_bell | none | 0 | 0 | **none** |
| steppe | 1 | 9 | feather_grass | none | 28 | 3 | battlefield, hermit_hut, mass_grave |
| taiga | 2 | 9 | none | larch, pine_b, spruce_snow, spruce_young | 29 | 2 | mine_entrance, standing_stones |
| temperate_meadow | 1 | 22 | nettle | none | 146 | 18 | bandit_camp, battlefield, border_post, hermit_hut, hunting_lodge, mass_grave, mine_entrance, monster_nest, old_bridge, outlying_farm, pilgrim_cairn, roadside_shrine, shipwreck, standing_stones, watchtower, waystation, wizards_ruin, woodcutter_camp |
| tundra | 1 | 8 | cotton, dwarf_willow, reindeer_moss | none | 12 | 1 | standing_stones |
| witchwood | 1 | 16 | caps_glow | witch_tree | 116 | 17 | bandit_camp, battlefield, border_post, hermit_hut, hunting_lodge, mass_grave, mine_entrance, monster_nest, old_bridge, outlying_farm, pilgrim_cairn, shipwreck, standing_stones, watchtower, waystation, wizards_ruin, woodcutter_camp |
