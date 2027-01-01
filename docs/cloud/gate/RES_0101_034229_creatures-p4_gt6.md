# Result 0101_034229_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 08bfe3f5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 14; leak or orphan lines: 1

taken by GT6: suites test_n_family_e2e, 03:46 UTC. **What is not named here is free.**

Asked for in INBOX_GT6, 03:45 UTC: does the hero fall in the camp now that the fighters climb after him.
Runs on the newer e4720b60 (crag2).
05:13 UTC: on 08bfe3f5 after all, the READY sha (INBOX_GT6, 05:10).

**test_n_family_e2e on 08bfe3f5: red, but no word about the camp. It never gets there.** This sha stands on 3903675388, from before T's mended journeys: the first line's "Go on" card is not answered and the bed at the bar is not offered ("no word of the bed"), so the wedding, the dice and the child fail first and the run ends. Nothing in it speaks against the climbers. The same place is asked directly now: GT6's probe of the camp, the hero on that very thing, as on fab4e31a and eb1142ca (0101_022200).

**05:30 UTC, FOR CREATURES AND Z: the cure does not reach the crag's own thing. On 08bfe3f5 he stands in the middle of the camp as safe as before** (probe_camp, the test's place, camp + (1, 0, -1); he ends at (-41.49, 20.94, 171.31), feet 0.44 m over the ground): 2 blows, 72 health, and nothing more from frame 600 to 7200; both men with blades are in "chase" 2 to 4 m from him and go round him. The same as on eb1142ca. So test_foe_climbs is green on its own 0.44 m thing and the place it was written for is not cured. A probe that names the thing under him and prints `climbs`, `is_up` and `WalkRound.thing_at` runs now. My guess before it: `thing_at` does not know this thing (`up_at` stays INF), so the walker still goes round.

**05:36 UTC, what it is (probe what_is_it, every line below):** under him lies `.../VoxelOverworld/VoxelDressing/CraftCollision_51`, layer 1, top at 20.9375, the ground 20.50: **a piece of the hand-made ground (seven voxels), not a prop.** `WalkRound.thing_at` gives INF there, all the time.
- `climbs` is true for both blades and `up_y` right (20.9387), so `_after_him_up` sees him; but `up_at` is set only when `thing_at` (or `rock_fn`) knows the thing, so **the walker still takes the piece for a wall.**
- `_feet_on` works: in the first ten seconds each of them was once on it (`is_up` true, 1.60 and 1.70 m from him), and was led off again at the next step. After that they go round at 2.4 to 3 m, is_up false, for good.
- So what is missing is that craft ground counts like a thing or like `rock_fn` in `_after_him_up`. Whoever stands on any craft piece between 0.2 and 1.35 m high will be as safe as here.
- Where to put him for a row of test_foe_climbs: `_bandit_home + Vector3(1, 0.5, -1)`, seed of LifeJourney; the blows then push him to about (-41.2, 171.25).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_family_e2e | 08bfe3f5 | **FAIL** rc=12 | 439 | 5.8 | 14 |
| test_gt6_camp2 (probe_camp) | 08bfe3f5 | pass | 249 | 5.7 | 0 |
| test_gt6_camp4 (what_is_it) | 08bfe3f5 | pass | 146 | 5.1 | 0 |

**test_n_family_e2e** @ 08bfe3f5 (rc=12, 439 s)
```
  [FAIL] WED :: the interact key opens the wedding card
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] WED :: they are wed in the sim -- {  }
  [FAIL] WED :: the town's store holds the spouse bond
  [FAIL] WED :: a notice tells of the wedding
  [FAIL] WED :: the spouse moves in where the player lives (the Flagon)
  [FAIL] PET :: the interact key opens the stray's card
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PET :: the hound is taken home (the sim's pet)
  [FAIL] DICE :: the interact key opens the table's card
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PERFORM :: the interact key at the barrel opens its card
  [FAIL] CHILD :: a child is born over the nights -- nights=6
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
  [FAIL] SAVE :: Continue offers the journey -- no valid save available
  [FAIL] SAVE :: the valley comes back
```

test_gt6_camp2 (probe_camp) @ 08bfe3f5, lines asked for:
```
PROBE before: hp 100.0 stamina <null> poise <null> state 0 blocking <null> | swept 0 results {  } peak 0 | ground under him 3.25, he (3.55, 3.259167, 7.87) | ["bandit_skirmisher idle <null> 164 m from him", "bandit_cleaver idle <null> 169 m from him", "bandit_marksman idle <null> 179 m from him"]
PROBE after 300 frames: hp 100.0 stamina <null> poise <null> state 0 blocking <null> | swept 0 results {  } peak 1 | ground under him 20.50, he (-41.0, 20.93871, 171.1032) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 600 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.22998, 20.93871, 171.2379) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 900 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman windup false 12 m from him"]
PROBE after 1200 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 1500 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman active false 12 m from him"]
PROBE after 1800 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 2100 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman recover false 12 m from him"]
PROBE after 2400 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 2700 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 3000 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman recover false 12 m from him"]
PROBE after 3300 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 3600 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 3900 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman windup false 12 m from him"]
PROBE after 4200 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman recover false 12 m from him"]
PROBE after 4500 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 4800 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman windup false 12 m from him"]
PROBE after 5100 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman recover false 12 m from him"]
PROBE after 5400 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 5700 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman windup false 12 m from him"]
PROBE after 6000 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman recover false 12 m from him"]
PROBE after 6300 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 6600 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 4 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman chase false 12 m from him"]
PROBE after 6900 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman windup false 12 m from him"]
PROBE after 7200 frames: hp 72.0 stamina <null> poise <null> state 0 blocking <null> | swept 2 results { "hit": 2 } peak 1 | ground under him 20.50, he (-41.48735, 20.93871, 171.3068) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
```

test_gt6_camp4 (what_is_it) @ 08bfe3f5, lines asked for:
```
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyCollision/ValleyTerrainCollision layer 1 at (3.549999, 3.25, 7.87) | WalkRound.thing_at (inf, inf) | ground 3.25
PROBE   bandit_skirmisher state idle at (-42.0, 20.5, 164.0) (162.64 m flat) climbs <null> is_up <null> up_y <null>
PROBE   bandit_cleaver state idle at (-34.0, 20.58854, 172.0) (168.37 m flat) climbs <null> is_up <null> up_y <null>
PROBE   bandit_marksman state idle at (-48.0, 20.5, 178.0) (177.77 m flat) climbs <null> is_up <null> up_y <null>
PROBE before: hp 100.0 stamina <null> poise <null> state 0 blocking <null> | swept 0 results {  } peak 0 | ground under him 3.25, he (3.55, 3.259167, 7.87) | ["bandit_skirmisher idle <null> 164 m from him", "bandit_cleaver idle <null> 169 m from him", "bandit_marksman idle <null> 179 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.0, 20.9375, 171.1032) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-41.01959, 20.9375, 169.4993) (1.60 m flat) climbs true is_up true up_y 20.9387130737305
PROBE   bandit_cleaver state chase at (-39.13713, 20.5, 170.1279) (2.10 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_marksman state recover at (-48.12573, 20.5, 178.1239) (10.00 m flat) climbs false is_up <null> up_y <null>
PROBE after 300 frames: hp 100.0 stamina <null> poise <null> state 0 blocking <null> | swept 0 results {  } peak 1 | ground under him 20.50, he (-41.0, 20.93871, 171.1032) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman recover false 10 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.21928, 20.9375, 171.2547) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-42.40383, 20.5, 168.5849) (2.92 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_cleaver state windup at (-39.67932, 20.9375, 170.5462) (1.70 m flat) climbs true is_up true up_y 20.9387130737305
PROBE   bandit_marksman state chase at (-45.30193, 20.63825, 182.5366) (12.00 m flat) climbs false is_up <null> up_y <null>
PROBE after 600 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.21928, 20.93871, 171.2547) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver windup false 2 m from him", "bandit_marksman chase false 12 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.21928, 20.9375, 171.2547) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-42.47107, 20.5, 168.5236) (3.00 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_cleaver state chase at (-38.85838, 20.5, 171.1928) (2.36 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_marksman state windup at (-50.21096, 20.58908, 179.2533) (12.03 m flat) climbs false is_up <null> up_y <null>
PROBE after 900 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.21928, 20.93871, 171.2547) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman windup false 12 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.21928, 20.9375, 171.2547) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-39.03708, 20.5, 169.8442) (2.60 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_cleaver state chase at (-38.68812, 20.5, 171.1765) (2.53 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_marksman state chase at (-49.93138, 20.5813, 179.5582) (12.04 m flat) climbs false is_up <null> up_y <null>
PROBE after 1200 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.21928, 20.93871, 171.2547) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.21928, 20.9375, 171.2547) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-38.8213, 20.5, 171.2619) (2.40 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_cleaver state chase at (-38.9017, 20.5, 172.6877) (2.72 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_marksman state chase at (-45.35207, 20.64088, 182.5672) (12.04 m flat) climbs false is_up <null> up_y <null>
PROBE after 1500 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.21928, 20.93871, 171.2547) | ["bandit_skirmisher chase false 2 m from him", "bandit_cleaver chase false 3 m from him", "bandit_marksman chase false 12 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.21928, 20.9375, 171.2547) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-38.37548, 20.5, 170.5116) (2.94 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_cleaver state chase at (-38.85117, 20.5, 171.7859) (2.43 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_marksman state windup at (-50.23893, 20.59105, 179.2511) (12.05 m flat) climbs false is_up <null> up_y <null>
PROBE after 1800 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.21928, 20.93871, 171.2547) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman windup false 12 m from him"]
PROBE UNDER him: /root/RealmLauncher/WorldHost/LivingValley/@Node3D@502/ValleyTerrain/VoxelOverworld/VoxelDressing/CraftCollision_51 layer 1 at (-41.21928, 20.9375, 171.2547) | WalkRound.thing_at (inf, inf) | ground 20.50
PROBE   bandit_skirmisher state chase at (-40.02838, 20.5, 168.5719) (2.94 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_cleaver state chase at (-38.85818, 20.5, 171.2526) (2.36 m flat) climbs true is_up false up_y 20.9387130737305
PROBE   bandit_marksman state chase at (-49.8828, 20.58192, 179.6368) (12.05 m flat) climbs false is_up <null> up_y <null>
PROBE after 2100 frames: hp 88.0 stamina <null> poise <null> state 0 blocking <null> | swept 1 results { "hit": 1 } peak 1 | ground under him 20.50, he (-41.21928, 20.93871, 171.2547) | ["bandit_skirmisher chase false 3 m from him", "bandit_cleaver chase false 2 m from him", "bandit_marksman chase false 12 m from him"]
```
