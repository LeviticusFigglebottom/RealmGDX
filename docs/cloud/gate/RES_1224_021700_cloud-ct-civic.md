# Result 1224_021700_cloud-ct-civic (final)
- branch: claude/cloud-ct-civic (asked at a64c2505); run on 214b4d29, 98760ac9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 3 not green; SCRIPT ERROR 0

The first rows ran on 214b4d29, all others run on the newest head 98760ac9 (next6 0515da93 merged in). The three crisis rows stand in RES_1224_030000_cloud-ct-civic2.md.
**test_data_packs: only the shipped-cache row (the default inn has no shipped file for this data key). The caches are older than the data and want the bake after the join (`tools/ci/shipped_cache_check.sh --write`, or a DATA_SKIP_FILES entry if the changed table does not feed them); the same row was red on the people lane and next3 before theirs. Not run on next6 itself.**

**test_panel_models: the refusal "cold" (`directive.reason.cold`) has no words in the string table. The list in `chronicle/src/players.cpp` (line 732) and the missing key are the same on cloud-z-next6 0515da93, so by the code it is next6's, not this branch's: 98760ac9 adds the words and CT has the suite green there.**

**Closed: superseded by 1224_203601_cloud-ct-civic3 (7ee2f67e). test_town_towns_journey and test_town_city_walk were stopped here half way and have no verdict; CT runs the rest of its list itself.**

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_data_packs | - | RED (exit 1) | 120 | 2.7 | 0 | - | 214b4d29 |
| test_panel_models | - | RED (exit 1) | 37 | 2.4 | 0 | - | 214b4d29 |
| test_every_script_loads | - | PASS | 127 | 2.4 | 0 | - | 98760ac9 |
| test_z_belorgard_fit | - | PASS | 1573 | 3.6 | 0 | 371 | 98760ac9 |
| overhaul | - | PASS | 15 | 0.1 | 0 | - | 98760ac9 |
| test_z_first_hour | - | PASS | 178 | 3.7 | 0 | 371 | 98760ac9 |
| test_quickload_lets_go | - | PASS | 346 | 4.2 | 0 | 371 | 98760ac9 |
| test_town_towns_journey | - | RED (exit -15) | 686 | 4.2 | 0 | - | 98760ac9 |

test_data_packs, the failing lines:
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='33d908c7'
```

test_panel_models, the failing lines:
```
FAIL every decree kind and refusal has its words (["directive.reason.cold"])
```

test_town_towns_journey, the failing lines:
```
PASS TTaC three pieces of business in Quenarbrook: asked (Quenarbrook is known for its alchemist's smoke, and for its timber and its sawyers.), bought at The Weary Boot, did 'Strike at the cold-forge trial' at The Bellows and Tongs  [["Quenarbrook lacks little, but bread and grain come dear here: no
PASS TTbA arriving in Corathas (town, forgefolk) shows 1 notices  [["From up here you can see far across the valley."]]
PASS TTbB the square of Corathas: at most 2 things answer the key at one spot; 8 prompts across it  [["[@interact] Talk to Barrun Ashbrow", "[@interact] Talk to Dornan Anvilhand", "[@interact] Talk to Kelin Sparkborn", "[@interact] Talk to Ulmdis Sparkhand", "[@interact] Talk to Brakost Oreshoulder"
PASS TTbC three pieces of business in Corathas: asked (Corathas is known for its covered market, and for its fields and its bread.), bought at Thuran's Rest, did 'Help bring in the sheaves' at The Lantern and Rope  [["There is no livery stable in Corathas: folk go to Quenarbrook for that.", "Quenarb
ValleyWorld arrival: Actor1001 held at (-183.70, 25.85, -634.34) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-183.70, 25.85, -634.34) after 0.7 s
ValleyWorld arrival: Actor1001 held at (-194.65, 25.85, -648.11) until the ground there is live
ValleyWorld arrival: Actor1001 set down at (-194.65, 25.85, -648.11) after 0.2 s
PASS TTcA arriving in Morowyn (village, clanfolk) shows 0 notices  [[]]
PASS TTcB the square of Morowyn: at most 2 things answer the key at one spot; 23 prompts across it  [["[@interact] Talk to Brodach Ardbrae", "[@interact] Talk to Diarmas Glenlie", "[@interact] Talk to Artan Ardmore", "[@interact] Talk to Murchal Ardmore", "[@interact] Talk to Artan Glenbane", "[@int
PASS TTcC three pieces of business in Morowyn: asked (Morowyn is known for its ale, and for its catch.), bought at The Morowyn House, did 'Judge the pipers' match' at The Bent Nail  [["There is no smithy in Morowyn: folk go to Quenarbrook for that.", "Quenarbrook is the northern country: other ways,
PASS TT5 a night at The Morowyn House in Morowyn: the player wakes at 7.0 h on day 36197  [slept true, from 21.9 h: ]
```

## Rows of the session before (23 and 24 Dec)
- branch: claude/cloud-ct-civic @ a64c2505; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 1 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_wayside_model | - | PASS | 3 | 0 | 0 | - | a64c2505 |

