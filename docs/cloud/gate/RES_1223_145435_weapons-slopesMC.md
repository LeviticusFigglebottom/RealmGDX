# Result 1223_145435_weapons-slopesMC (part, 2 to come, by GT6)
- branch: claude/prod-slopes-keep @ e8a77e75; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 6 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 10

**The shipped caches want a bake on this commit: the valley's field, its terrain and the inn** (`tools/ci/shipped_cache_check.sh --write`, then commit). All the reds of test_region_pages and test_shipped_cache are this one thing:
- test_region_pages, its one red row: Belorgard's field is `voxel_field_7aabfbe3...` here and none of that name is shipped ("shipped -"), so the game builds it on first start. It was known on 5f029402 with another name.
- test_shipped_cache SC04, SC05, SC07: the shipped inn (dungeon_152559f9...) is not what its scripts make today. SC06 is green, but that says only that the shipped terrain belongs to the shipped field, which is not the one this branch asks for.
- claude/pc-one-batch5 6db56d50, merged in just before, has SC04, SC05 and SC07 red as well, so the stale inn came from there; it has SC06 red besides.

test_region_far runs on dc2e9abb, the newest commit (one file further, voxel_craft.gd): its first run here was killed for memory. It is green.

**test_fix_companions: four of its rows red, and it was green on 5f029402 (GT7, 1223_132446).** At three of the six, Maren, Torin and Vespera, E has no prompt at all ("E would use nothing near comp_maren"), so the first-timer hires nobody (FC1, FC2); Alden, Bram and Hilda answer as they should, and the hints on the cards are empty (FC3, FC7). **It came with batch 5: the same rows, the same three companions on claude/pc-one-batch5 6db56d50, and again on dc2e9abb (three runs alike). Not the slopes.** The last merge on valley_companion_life.gd there is bcda416d (claude/cloud-x-life d79ffb22: bonds, hours behind the card), the likely place; not looked into further.
Changed between the two commits: companion_party.gd, valley_companion_life.gd, companion_party_model.gd, companions_property_screen.gd.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_pages | e8a77e75 | **FAIL** rc=1 | 488 | 3.6 | 0 |
| test_region_readers | e8a77e75 | pass | 124 | 3.0 | 0 |
| test_region_callers | e8a77e75 | pass | 129 | 3.1 | 0 |
| test_region_far | dc2e9abb | pass | 245 | 5.1 | 0 |
| test_shipped_cache | e8a77e75 | **FAIL** rc=1 | 52 | 2.3 | 0 |
| test_sellsword_muster_journey | e8a77e75 | pass | 452 | 3.6 | 0 |
| test_life_companions | e8a77e75 | pass | 281 | 3.5 | 0 |
| test_fix_companions | e8a77e75 | **FAIL** rc=1 | 265 | 3.3 | 0 |
| test_shipped_cache (base_batch5) | 6db56d50 | **FAIL** rc=1 | 52 | 2.4 | 0 |
| test_fix_companions (base_batch5) | 6db56d50 | **FAIL** rc=1 | 310 | 3.4 | 0 |
| test_fix_companions (again) | dc2e9abb | **FAIL** rc=1 | 302 | 3.4 | 0 |

**test_region_pages** @ e8a77e75 (rc=1, 488 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (268bc68b7cbdfc01; shipped -; read this run: on false, off false, user:voxel_field_7aabfbe3337b9d417ca6141a.bin and user:voxel_field_7aabfbe3337b9d417ca6141a.bin)
REGION PAGES: 1 FAILED
```

**test_shipped_cache** @ e8a77e75 (rc=1, 52 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 27b0b2e2 -> a26a3277
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_152559f9542b98b6d2abfa35.bin, built in 13.3 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```

**test_fix_companions** @ e8a77e75 (rc=1, 265 s)
```
FAIL FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=[] bad=["comp_maren", "comp_torin", "comp_vespera"] purse 130->130]
FAIL FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=false ledger=ask_in_person]
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
FAIL FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=]
```

**test_shipped_cache (base_batch5)** @ 6db56d50 (rc=1, 52 s)
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 27b0b2e2 -> a26a3277
  [FAIL] [SC06] the shipped terrain meshes read back equal the mesher's output for the shipped field -- field=field_4b538a5644053c463eed7c2f.bin terrain=terrain_08f662bfab8e63017b2ae393.bin tiles [0, 9, 27, 63]
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_152559f9542b98b6d2abfa35.bin, built in 8.5 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```

**test_fix_companions (base_batch5)** @ 6db56d50 (rc=1, 310 s)
```
FAIL FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=[] bad=["comp_maren", "comp_torin", "comp_vespera"] purse 130->130]
FAIL FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=false ledger=ask_in_person]
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
FAIL FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=]
```

**test_fix_companions (again)** @ dc2e9abb (rc=1, 302 s)
```
FAIL FC1 the first-timer's E and first button take on only Maren; every other card shuts join, not first, with its reason  [joined=[] bad=["comp_maren", "comp_torin", "comp_vespera"] purse 130->130]
FAIL FC2 planted faults: Torin's terms wiped makes a second free join (caught); the Ledger's door is refused  [torin_free_join=false ledger=ask_in_person]
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
FAIL FC7 a good deed earns Alden and he is named; the party cap of 4 keeps him waiting  [told=Word of what you did reaches Ser Alden of Oakhaven. He would ride with you now, if you ask him. hint=]
```
