# Result 1224_233500_switch-first-a_gt3 (final, 04:41 UTC, by GT3)
- branch: claude/cloud-t-switch @ d7bfed25c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Rows on 4d04747b0 begun after 00:43 UTC use T's mended test files of claude/cloud-t-switch 080afce9 (tests only, among them qa_play_lib.gd); the game itself is 4d04747b0.

**From 00:08 UTC on `claude/pc-country-on` 4d04747b0:** test_valley_site_draw, test_valley_spell_barrow, test_valley_mounts and a second look at the crash (row test_config_menu_offer.on_4d04747b). All others here are d7bfed25c. test_ws8b_valley_barrow, test_barrow_end and test_valley_save_behind_play are GT4's.

REALM_REGION unset: the country as a new journey gets it. A row ending in `.region_0` is the same suite on the same sha with REALM_REGION=0: green there, the red is the switch's; red there too, it is the tree's own.

**test_config_menu_offer on 4d04747b0: the crash is GONE** (ends by itself, exit 1 for one row, no "Error calling deferred method"); **34 of 35 green. The row left is the test's, not the page's:** "O1: no rule nothing reads is offered" lists 24 rules (world.size, biomes.edge_blend_m, content.clutter ...). The page (schema_config.gd is_offered, line 286) offers a country rule, or one with `reach_region: live`, as soon as the country is on; the test's `want` still asks for `reach` "live" or "chronicle", and those 24 say `reach: pending` in schema.json. `want` needs the same two ways in when `country` is true. Nothing for the player to notice.

What follows is d7bfed25c. **test_config_menu_offer: the switch's, twice over (whole and without a crash with REALM_REGION=0).**

1. **A crash as the game ends, in both runs** (exit -6, "corrupted size vs. prev_size in fastbins"), right after "Error calling deferred method: 'RefCounted::_made'". `_made` is in scenes/menu/journey_places.gd: with the country on, New Journey has a worker make the country's plan ("start places"), and that worker calls `_made.call_deferred` when it is done. Nobody waits for it when the page or the game is left before that. By the source, not proved on a player's way: **who quits from New Journey within the seconds the plan takes can meet it.** Cure: keep the task's id, wait for it when the page goes (NOTIFICATION_PREDELETE or the menu's exit) and call nothing after that.
2. **Six rows O1 want the country's rules hidden,** and with the country on they are offered: world.size, world.size_km, world.climate_spread, world.dungeon_density, biomes.target_count and the like. That is what the switch is for; the test has to ask for them by whether the country is open. For T: is each of them meant to be on the page tonight?

**test_camp_mod_e2e: the tree's own, not the switch's:** the same two rows K4 are red with REALM_REGION=0. The barter for the string of shells is shut ("barter:7 (shut)") when he comes to it: after flint for a hide only barter 1 and 2 stand open, so the chain of three trades does not get to its end, and the pack's good never reaches his hands.

**test_save_memory: no leak; the test begins to measure too early with the country on.** M2 red with the country (216 MB by the autosaves, 243 in all), green with REALM_REGION=0 (6.6 and 30.3). My copy on 4d04747b0 first waits, without one save, until the memory stands still: it grows by 253 MB in the first 30 s and then not at all; **after that the same ten saves add 6.5 MB (at most 8) and 25.6 in all (at most 40): green.** So it is the country still arriving round him 3 s after New Journey. The mend is in the test: instead of `create_timer(3.0)` before M2, wait until static memory moves less than 1 MB in 10 s, three times running (63 s here).

**test_we_horse_keys: one row the switch's, two the tree's own.** (1) RIDE "the move keys take her out from the rail" is red with the country only (GT7 has it to the same 8.4 m), green with REALM_REGION=0: Crumb, ridden from Tessa Merrow's rail towards the town, comes to stand at a wall at (19.4, -9.9). **Cause (probe_rail.*, 4d04747b0): her rail has another place, nothing new is solid.** With the country Tessa Merrow's rail stands at (27.7, -10.7), without it at (36.6, -17.6); the test's goal, 22 m from the rail towards the town, moves with it, from (16.9, -8.2) to (7.4, -2.9). The straight way there now meets the wall CraftCollision_64_15, which stands at the same place in both valleys, and the court's bench behind it. The test's rider steers straight and gives up; a player rides round. Worth a look only if the rail was meant to stay where it was. (2, 3) HOLLOW is red with REALM_REGION=0 too: the key in Stag Hollow offers "Read the tracks in Stag Hollow (your licence covers it)" where the test looks for "Hunt", and in six days no deer falls to him.

**test_valley_mounts (T's mended test, on 4d04747b0): 111 of 112, not the switch's.** The row is PERF, a ridden horse's tick, 185 us of 100 with two games beside it; with REALM_REGION=0 it is 219. **Alone on the box: 116.9 us** (standing 6.6 of 10): still over the limit of 100, by a sixth, on this cloud machine; the hub has it between 104 and 172 in older runs. For motion: a little too dear, or the limit is the PC's.

**test_site_kept: 16 of 16,** with a long clock (it needs 45 minutes here).

16 pass, 11 not; SCRIPT ERROR lines 0; leaks at exit: probe_rail.country.run2, probe_rail.region_0.run2, test_camp_e2e, test_camp_mod_e2e, test_camp_mod_e2e.region_0, test_controls_remap_journey, test_pack_dungeon_e2e, test_pad_first_hour, test_save_memory, test_save_memory.region_0, test_save_memory.run2_after_settling, test_text_fit_inn_talk, test_valley_mounts, test_valley_mounts.region_0, test_valley_mounts.run2.alone, test_we_horse_keys, test_we_horse_keys.region_0

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_rail.country.run2 | PASS | 121 | 3.8 | 2 |
| probe_rail.region_0.run2 | PASS | 13 | 3.8 | 2 |
| test_camp_e2e | PASS | 527 | 3.6 | 2 |
| test_camp_mod_e2e | **red** | 283 | 3.3 | 2 |
| test_camp_mod_e2e.region_0 | **red** | 301 | 3.4 | 2 |
| test_config_menu_offer | **red** | 73 | 2.5 | 2 |
| test_config_menu_offer.on_4d04747b | **red** | 78 | 2.5 | 2 |
| test_config_menu_offer.on_4d04747b.region_0 | PASS | 85 | 2.5 | 2 |
| test_config_menu_offer.region_0 | PASS | 81 | 2.5 | 2 |
| test_config_menu_offer.run2 | **red** | 89 | 2.5 | 2 |
| test_controls_remap_journey | PASS | 246 | 3.9 | 2 |
| test_pack_dungeon_e2e | PASS | 202 | 3.8 | 3 |
| test_pad_first_hour | PASS | 373 | 4.4 | 2 |
| test_save_memory | **red** | 353 | 4.2 | 2 |
| test_save_memory.region_0 | PASS | 258 | 4.1 | 2 |
| test_save_memory.run2_after_settling | PASS | 414 | 4.3 | 2 |
| test_site_kept | PASS | 2604 | 3.1 | 2 |
| test_text_fit_inn_talk | PASS | 98 | 4.8 | 1 |
| test_valley_mounts | **red** | 59 | 4.1 | 2 |
| test_valley_mounts.region_0 | **red** | 281 | 4.2 | 2 |
| test_valley_mounts.run2.alone | **red** | 210 | 4.0 | 0 |
| test_valley_site_draw | PASS | 126 | 5.6 | 1 |
| test_valley_spell_barrow | PASS | 86 | 3.2 | 2 |
| test_we_horse_keys | **red** | 579 | 4.1 | 1 |
| test_we_horse_keys.region_0 | **red** | 502 | 4.1 | 2 |
| test_world_days_follow | PASS | 52 | 2.7 | 2 |
| test_ws8b_barrow_save | PASS | 219 | 2.9 | 3 |

test_camp_mod_e2e:
```
CHECK FAIL K4: flint for a hide, hides for a third blade, three blades for a string of shells [{ "ok": false, "at": "choice barter:7", "ids": ["barter:0 (shut)", "barter:1", "barter:2", "barter:3 (shut)", "barter:4 (shut)", "barter:7 (shut)"] }, "[@interact] Barter with Ama Two-Rivers", (-25.72215, 2.509323, 30.91901)]
CHECK FAIL K4: the pack's good is in the player's hands 
TEST camp_mod_e2e FAIL (28 checks, 2 failed)
```

test_camp_mod_e2e.region_0:
```
CHECK FAIL K4: flint for a hide, hides for a third blade, three blades for a string of shells [{ "ok": false, "at": "choice barter:7", "ids": ["barter:0 (shut)", "barter:1", "barter:2", "barter:3 (shut)", "barter:4 (shut)", "barter:7 (shut)"] }, "[@interact] Barter with Ama Two-Rivers", (-25.68932, 2.508975, 30.92224)]
CHECK FAIL K4: the pack's good is in the player's hands 
TEST camp_mod_e2e FAIL (28 checks, 2 failed)
```

test_config_menu_offer:
```
CHECK FAIL O1: no rule nothing reads is offered ["world.size", "world.size_km", "world.climate_spread", "world.climate_axis", "world.dungeon_density", "world.poi_density", "biomes.enabled", "biomes.weights", "biomes.target_count", "biomes.patch_scale_km", "biomes.climate_fidelity", "biomes.edge_blend_m", "biomes.overlay_rate", "people.uniqueness_strictness", "culture.style_spread", "culture.biome_
CHECK FAIL O1: world.size is not offered 
CHECK FAIL O1: world.size_km is not offered 
CHECK FAIL O1: biomes.target_count is not offered 
CHECK FAIL O1: world.dungeon_density is not offered 
CHECK FAIL O1: world.climate_spread is not offered 
TEST config_menu_offer FAIL (35 checks, 6 failed)
```

test_config_menu_offer.on_4d04747b:
```
CHECK FAIL O1: no rule nothing reads is offered ["world.size", "world.size_km", "world.climate_spread", "world.climate_axis", "world.dungeon_density", "world.poi_density", "biomes.enabled", "biomes.weights", "biomes.target_count", "biomes.patch_scale_km", "biomes.climate_fidelity", "biomes.edge_blend_m", "biomes.overlay_rate", "people.uniqueness_strictness", "culture.style_spread", "culture.biome_
TEST config_menu_offer FAIL (35 checks, 1 failed)
```

test_config_menu_offer.run2:
```
CHECK FAIL O1: no rule nothing reads is offered ["world.size", "world.size_km", "world.climate_spread", "world.climate_axis", "world.dungeon_density", "world.poi_density", "biomes.enabled", "biomes.weights", "biomes.target_count", "biomes.patch_scale_km", "biomes.climate_fidelity", "biomes.edge_blend_m", "biomes.overlay_rate", "people.uniqueness_strictness", "culture.style_spread", "culture.biome_
CHECK FAIL O1: world.size is not offered 
CHECK FAIL O1: world.size_km is not offered 
CHECK FAIL O1: biomes.target_count is not offered 
CHECK FAIL O1: world.dungeon_density is not offered 
CHECK FAIL O1: world.climate_spread is not offered 
TEST config_menu_offer FAIL (35 checks, 6 failed)
```

test_save_memory:
```
FAIL M2 ten saves (10 written, 4 of 4 files whole): the autosaves add 216.0 MB (at most 8), all together 242.6 (at most 40): interval +84.9, travel +137.9, rest +186.8, interval +198.7, travel +206.4, interval +211.8, rest +216.0, quick +244.2, quick +234.1, quick +242.6
SAVE MEMORY: FAIL (5/6)
```

test_valley_mounts:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 185.1 us, idle 9.9 us, live average 315.8 us
```

test_valley_mounts.region_0:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 219.3 us, idle 11.7 us, live average 215.8 us
```

test_valley_mounts.run2.alone:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 116.9 us, idle 6.6 us, live average 188.0 us
```

test_we_horse_keys:
```
  [FAIL] RIDE :: the move keys take her out from the rail -- 8.4 m from home
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
```

test_we_horse_keys.region_0:
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
```
