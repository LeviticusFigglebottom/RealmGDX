# RES 1230_110200_creatures_gt7
- **FINAL**, GT7, 2026-12-30 11:15 UTC. claude/prod-creatures-halls 0c1d78735. **Taken by GT7, 11:02 UTC: test_lord_rooms.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**`test_lord_rooms` on 0c1d78735: 870 of 1188 green, 318 red** (5e11934c: 491 green, 694 red, from GT9's page). The new count, by direction and only where he has the width, halves the reds. What is left, all "too little air" but the last line:

| lord | red | worst pose first: pose, halls red, worst of a hundred (hall, tier) |
|---|---|---|
| pillar_troll | 65 | shows 14, 0 (mine 3); with his pillar (LM6) 10, 0 (cave 1); stands 14, 74 (lair 2); reels 13, 78 (lair 2); struck 5, 89 (lair 2); falls 5, 89 (lair 2); walks 4, 90 (lair 2) |
| deep_serpent | 65 | reels 15, 67 (flooded_depth 5); shows 14, 80 (lair 2); stands 12, 83 (lair 2); struck 11, 85 (lair 2); walks 7, 87 (lair 2); falls 6, 90 (lair 2) |
| basilisk | 21 | falls 8, 67 (lair 2); reels 5, 87 (lair 2); shows 5, 88 (lair 2); struck 1, 93 (lair 2); stands 1, 94 (lair 2); walks 1, 94 (lair 2) |
| cult_hierophant | 21 | reels 5, 77 (blight 2); falls 4, 83 (blight 2); stands 3, 89 (blight 2); struck 3, 89 (blight 2); walks 3, 89 (blight 2); shows 3, 89 (blight 2) |
| roost_dragon | 21 | shows 3, 0 (dragon_roost 2); flies 3, 0 (dragon_roost 2); reels 3, 2 (dragon_roost 2); falls 3, 7 (dragon_roost 5); struck 3, 15 (dragon_roost 5); stands 3, 17 (dragon_roost 5); walks 3, 20 (dragon_roost 5) |
| bog_hag | 20 | falls 5, 63 (blight 2); shows 3, 66 (blight 5); reels 3, 71 (blight 2); struck 3, 78 (blight 2); stands 3, 80 (blight 2); walks 3, 81 (blight 2) |
| forge_thrall | 17 | reels 3, 86 (delve_hold 5); struck 3, 90 (delve_hold 2); falls 3, 90 (delve_hold 5); shows 3, 90 (delve_hold 5); stands 3, 91 (delve_hold 5); walks 2, 93 (delve_hold 5) |
| obsidian_warden | 14 | reels 5, 88 (delve_hold 5); walks 2, 92 (geode 3); shows 3, 92 (geode 3); stands 2, 92 (geode 3); falls 1, 93 (geode 3); struck 1, 94 (geode 3) |
| den_mother | 12 | reels 3, 90 (lair 2); shows 2, 90 (lair 2); stands 2, 91 (lair 2); walks 2, 91 (lair 2); falls 2, 91 (lair 2); struck 1, 93 (lair 2) |
| naga_oracle | 12 | shows 3, 73 (flooded_depth 5); struck 3, 79 (flooded_depth 5); reels 3, 80 (flooded_depth 5); stands 1, 89 (flooded_depth 5); falls 1, 90 (flooded_depth 5); walks 1, 91 (flooded_depth 5) |
| flood_spirit | 12 | falls 2, 79 (flooded_depth 5); reels 2, 86 (flooded_depth 5); shows 2, 89 (flooded_depth 5); stands 2, 92 (flooded_depth 5); struck 2, 93 (flooded_depth 5); walks 2, 93 (flooded_depth 5) |
| goblin_warchief | 11 | shows 5, 89 (delve_hold 5); reels 3, 92 (warren 5); stands 1, 94 (warren 5); struck 1, 94 (warren 5); walks 1, 94 (warren 5) |
| rime_wight | 10 | shows 3, 80 (ice_cavern 2); reels 3, 87 (ice_cavern 2); struck 1, 91 (ice_cavern 2); walks 1, 91 (ice_cavern 2); falls 1, 91 (ice_cavern 2); stands 1, 92 (ice_cavern 2) |
| ember_wyrm | 9 | falls 3, 82 (lava_depth 2); reels 3, 87 (lava_depth 5); shows 3, 88 (lava_depth 2) |
| grey_lady | 3 | shows 3, 94 (crypt 5) |
| barrow_king | 1 | reels 1, 94 (barrow 5) |
| bandit_captain | 1 | shows 1, 94 (siege_tunnel 5) |
- **Two real ones stand out.** The roost dragon has no room in her own roost at any tier: standing on 17 to 20 of a hundred places, flying and showing on 0 or 1. The troll with his pillar raised has none (0) in cave, mine, lair and beast_nest; only delve_hold gives him 91 to 93.
- LM9, the dragon's way down from her ledge, is red at tiers 2, 3 and 5: up to 19.3 m of her go through rock.
- The lair at tier 2 is the tightest hall for most of the beasts. Many of the others miss the asked 95 by one to six.

## Red
- `test_lord_rooms` rc 1, 498 s, 0 SCRIPT ERROR, peak 5305 MB, 1 beside at start
    - [FAIL] LM3 :: boss_barrow_king reels in barrow tier 5: air for it on 94 of a hundred of the floor (369 places)
    - [FAIL] LM4 :: boss_grey_lady shows in crypt tier 5: air for it on 94 of a hundred of the floor (362 places)
    - [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 2: air for it on 89 of a hundred of the floor (308 places)
    - [FAIL] LM3 :: boss_cult_hierophant reels in ruin_hideout tier 2: air for it on 92 of a hundred of the floor (441 places)
    - [FAIL] LM3 :: boss_cult_hierophant falls in ruin_hideout tier 2: air for it on 94 of a hundred of the floor (441 places)
    - [FAIL] LM3 :: boss_basilisk falls in ruin_hideout tier 5: air for it on 90 of a hundred of the floor (348 places)
    - [FAIL] LM3 :: boss_cult_hierophant reels in ruin_hideout tier 5: air for it on 93 of a hundred of the floor (468 places)
    - [FAIL] LM4 :: boss_bandit_captain shows in siege_tunnel tier 5: air for it on 94 of a hundred of the floor (319 places)
    - [FAIL] LM1 :: boss_pillar_troll stands in mine tier 3: air for it on 92 of a hundred of the floor (252 places)
    - [FAIL] LM3 :: boss_pillar_troll reels in mine tier 3: air for it on 93 of a hundred of the floor (252 places)
    - [FAIL] LM4 :: boss_pillar_troll shows in mine tier 3: air for it on 0 of a hundred of the floor (252 places)
    - [FAIL] LM1 :: boss_pillar_troll stands in mine tier 5: air for it on 91 of a hundred of the floor (265 places)
    - [FAIL] LM3 :: boss_pillar_troll reels in mine tier 5: air for it on 92 of a hundred of the floor (265 places)
    - [FAIL] LM4 :: boss_pillar_troll shows in mine tier 5: air for it on 0 of a hundred of the floor (265 places)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
