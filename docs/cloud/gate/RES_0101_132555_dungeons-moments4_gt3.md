# Result 0101_132555_dungeons-moments4_gt3 (part, 1 to come, 15:20 UTC, by GT3)
- branch: claude/prod-dungeons-lords @ 3f15a77ef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: places_table.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Taken by GT3, the whole list, on 3f15a77efc: test_every_script_loads test_site_moments test_site_moments_played__kinds_graves test_site_moments_played__kinds_gallery test_site_moments_played__kinds_water test_db_posts test_db_loot_rules test_db_loot_ten test_site_deal test_db_bosses_unit places_table.**

**No SCRIPT ERROR in the loads, test_db_posts (both green) and test_site_moments.**

**test_site_moments RED in MO4 alone (6 of 7):** "an older country has none; what is dealt goes through a save". The row joins two things and does not print which failed. GT3 reads it so, not proved by a run: `kept` compares `JSON.stringify(JSON.parse_string(JSON.stringify(m)))` with `JSON.stringify(m)`. JSON knows no whole numbers, so each int of `m` comes back a float and is written `1.0` instead of `1`; with one int in the moment the two can never be alike. Then it is the row, unless the game itself compares these numbers by type after a load. Two rows instead of one would tell it from the older country.

**The gallery played (kinds=gallery), no SCRIPT ERROR, 11 of 17, RED in GG3 and GG4, each in all three ways (behind, walk, strike), by one and the same thing: THE RUBBLE DOES NOT STOP HIM.** The rows want his body to stay before it (`stuck` below -RUN/2), and it reads 36, which GP1 gives as the whole way through ("36 of 36"). So he walks through the fallen roof, before the save and after it. The rest of both rows holds as far as it is printed: a way round is found (40 to 42 m) and the way out is open (101 to 236 cells). Green: the sign is read, the roof groans 2.2 to 2.9 s and comes down, he stands beside it alive, and a strike brings it down where it does not fall by itself.
```
[FAIL] GG3 behind: he does not pass (36), the way round is 42 m, and the way out is open -- round 137, out 101
[FAIL] GG4 behind: loaded, it lies there -- 36
[FAIL] GG3 walk: he does not pass (36), the way round is 41 m, and the way out is open -- round 140, out 236
[FAIL] GG4 walk: loaded, it lies there -- 36
[FAIL] GG3 strike: he does not pass (36), the way round is 40 m, and the way out is open -- round 133, out 133
[FAIL] GG4 strike: loaded, it lies there -- 36
```

**The water played (kinds=water), no SCRIPT ERROR, 7 of 13. Three things, as GT3 reads the rows:**
1. **The gift can be taken from the floor, without the water** (WP1 wheel, plate): he stands 2.0 m under the ledge, and the row can only be red because the key already offers to take it there. The prompt reaches through the height.
2. **The water does not carry him up** (WG2 wheel, plate): the water stands at 2.0 m, he is still 1.70 m under the ledge, and takes the gift from there.
3. **The sign is not read** at the wheel and at the low water (WG1: `false`); at the plate it is. What the thing says it does is right in all three.
```
  [FAIL] WG1 wheel: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel. (The dark line on the walls says how high the water will stand.) | 0.0
  [FAIL] WP1 wheel: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 wheel: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Tide-Warden's Blade
  [FAIL] WP1 plate: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 plate: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Long Eel-Spear
  [FAIL] WG1 low: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel and let the water out. (What lies on the bottom will lie dry.) | 2.0
SUMMARY: 7/13 PASS, 6 FAIL
```

**The graves played (kinds=graves): GREEN, 21 of 21.** test_db_loot_rules, test_db_loot_ten GREEN.

**test_site_deal RED in SD2, SD6 and SP1 (6 of 9), whole:**
```
  [FAIL] SD2 6 places have a lord of their own dealt, and he stands there -- []
  [FAIL] SD6 22 great rooms are built as they were dealt, and told -- [[1, "site_1", "blight", { &"room": "L0R02", &"purpose": "buried_house", &"of": "blight", &"why": "" }, "blight_buried_house", "ok", "buried_house", "It smells sweet in here, like "], [1, "site_4", "haunted_manor", { &"room": "L0R02", &"purpose": "ballroom", &"of": "haunted_manor", &"why": "" }, "manor_ballroom", "ok", "ballroom", "You smell rose water, and unde"], [1, "site_5", "blight", { &"room": "L0R04", &"purpose": "mass_grave", &"of": "catacomb", &"why": "The first who died of it were buried all together, and it grew out of that grave." }, "catacomb_saint_crypt", "under", "mass_grave", "They buried so many here at on"], [1, "site_9", "sunken_temple", { &"room": "L2R02", &"purpose": "mirror_pool", &"of": "sunken_temple", &"why": "" }, "shared_mess_hall", "ok", "mirror_pool", "It smells like a wet whetstone"], [1, "site_10", "dragon_roost", { &"room": "L0R02", &"purpose": "burnt_army
  [FAIL] SP1 planted: nothing is dealt, and SD1 is red -- []
SUMMARY: 6 PASS, 3 FAIL
```
SP1 is the planted fault: with nothing dealt SD1 stays green all the same, so today SD1 would not notice. Not run on an older commit.

6 pass, 4 not; SCRIPT ERROR lines 0; leaks at exit: test_site_moments_played_kinds_gallery, test_site_moments_played_kinds_graves, test_site_moments_played_kinds_water

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_bosses_unit | PASS | 77 | 3.5 | 1 |
| test_db_loot_rules | PASS | 51 | 3.5 | 1 |
| test_db_loot_ten | PASS | 112 | 3.3 | 1 |
| test_db_posts | PASS | 819 | 4.5 | 2 |
| test_every_script_loads | PASS | 155 | 3.5 | 2 |
| test_site_deal | **red** | 69 | 3.4 | 1 |
| test_site_moments | **red** | 161 | 4.2 | 2 |
| test_site_moments_played_kinds_gallery | **red** | 471 | 5.5 | 2 |
| test_site_moments_played_kinds_graves | PASS | 618 | 5.4 | 1 |
| test_site_moments_played_kinds_water | **red** | 500 | 5.4 | 2 |

test_site_deal:
```
  [FAIL] SD2 6 places have a lord of their own dealt, and he stands there -- []
  [FAIL] SD6 22 great rooms are built as they were dealt, and told -- [[1, "site_1", "blight", { &"room": "L0R02", &"purpose": "buried_house", &"of": "blight", &"why": "" }, "blight_buried_house", "ok", "buried_house", "It smells sweet in here, like "], [1, "site_4", "haunted_manor", { &"room": "L0R02", &"purpose": "ballroom", &"of": "haunted_manor", &"why": "" }, "manor_ballroom", "ok", "ballroom
  [FAIL] SP1 planted: nothing is dealt, and SD1 is red -- []
SUMMARY: 6 PASS, 3 FAIL
```

test_site_moments:
```
  [FAIL] MO4 an older country has none; what is dealt goes through a save
SUMMARY: 6/7 PASS, 1 FAIL
```

test_site_moments_played_kinds_gallery:
```
  [FAIL] GG3 behind: he does not pass (36), the way round is 42 m, and the way out is open -- round 137, out 101
  [FAIL] GG4 behind: loaded, it lies there -- 36
  [FAIL] GG3 walk: he does not pass (36), the way round is 41 m, and the way out is open -- round 140, out 236
  [FAIL] GG4 walk: loaded, it lies there -- 36
  [FAIL] GG3 strike: he does not pass (36), the way round is 40 m, and the way out is open -- round 133, out 133
  [FAIL] GG4 strike: loaded, it lies there -- 36
SUMMARY: 11/17 PASS, 6 FAIL
```

test_site_moments_played_kinds_water:
```
  [FAIL] WG1 wheel: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel. (The dark line on the walls says how high the water will stand.) | 0.0
  [FAIL] WP1 wheel: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 wheel: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Tide-Warden's Blade
  [FAIL] WP1 plate: without the water he does not get up there -- 2.0 under it
  [FAIL] WG2 plate: the water carries him up, and he is on the ledge -- 1.70 under it, water 2.0, [@interact] Take The Long Eel-Spear
  [FAIL] WG1 low: the sign is read, and the thing says what it does -- false | [@interact] Turn the wheel and let the water out. (What lies on the bottom will lie dry.) | 2.0
SUMMARY: 7/13 PASS, 6 FAIL
```
