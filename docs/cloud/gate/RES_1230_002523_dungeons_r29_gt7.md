# RES 1230_002523_dungeons_r29_gt7
- **FINAL**, GT7, 2026-12-30 11:19 UTC. claude/prod-dungeons-r29 1b989dd74. **Taken by GT7, 05:44 UTC: test_site_composer.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- First verdict of this suite. The reds in full, a place each:
    - [FAIL] [CO2:made_bearers_fire_1] plan -- ["STAIR_TOO_STEEP:L1E03", "PACK_WITHOUT_LOOP:mastery", "NO_RELIC", "END_NOT_BY_THE_BEGINNING"]
    - [FAIL] [CO2:made_bearers_fire_1] walk -- ["L0 UNREACHABLE_ROOM:L0R04", "L0 UNREACHABLE_ROOM:L0R05", "L0 UNREACHABLE_POINT:key:lock1@(595, 56, 550)", "L0 UNREACHABLE_POINT:lock:lock1@(502, 40, 590)", "L0 UNREACHABLE_POINT:set_piece:L0R06@(400, 40, 590)", "L0 HEADROOM_LOW:27<32@(52, 104, 60)", "L0 STAIR_VOXEL_WIDTH:L0E03:s2:0", "L0 STAIR_FOOT_UNREACHABLE:L0E03:s2", "L0 STAIR_VOXEL_WIDTH:L0E04:s2:0", "L0 STAIR_FOOT_UNREACHABLE:L0E04:s2", "L0 STAIR_TOP_UNREACHABLE:L0E04:s2", "L0 STAIR_FOOT_UNREACHABLE:L0E05:s1"]
    - [FAIL] [CO2:made_bearers_fire_1] space -- ["L0 FIGHT_ROOM_TIGHT:L0R01:48<64", "L0 FIGHT_ROOM_TIGHT:L0R04:42<64", "L0 WAY_NARROW:L0E03:0<48@(700, 86, 258)", "L0 WAY_LOW:L0E03:0<48@(700, 86, 258)", "L0 WAY_NARROW:L0E04:0<48@(656, 74, 515)", "L0 WAY_LOW:L0E04:0<48@(656, 74, 515)", "L0 WAY_NARROW:L0E06:0<48@(507, 58, 590)", "L0 WAY_LOW:L0E06:0<48@(507, 58, 590)"]
    - [FAIL] [CO2:made_bearers_fire_1] view -- ["NO_SIGHT: the boss\'s room is not seen from the way in"]
    - [FAIL] [CO2:made_bearers_fire_1] play -- ["levels entered 1 of 2", "lock lock1 never opened", "lock lock2 never opened", "the boss was never reached", "puzzle pz1 never met", "puzzle pz2 never met", "rooms not reached without a secret: [\"shaft\", \"fight1\", \"trial\", \"quiet\", \"side\", \"down1\", \"up2\", \"fight2\", \"mastery\", \"lord\", \"hoard\"]", "secrets found 0 of 1", "rooms never reached: [\"shaft\", \"fight1\", \"trial\", \"quiet\", \"side\", \"down1\", \"up2\", \"fight2\", \"mastery\", \"lord\", \"hoard\", \"secret\"]"]
    - [FAIL] [CO3:made_pumps_1] 17 rooms, none by the same name -- ["the landing", "the ladder shaft"]
    - [FAIL] [CO2:made_pumps_1] plan -- ["CORRIDORS_TOO_CLOSE:L0E00:L0E01", "NOT_OWN_BOSS:smuggler_queen/smugglers", "PACK_WITHOUT_LOOP:across", "NO_RELIC"]
    - [FAIL] [CO2:made_pumps_1] walk -- ["L0 STAIR_VOXEL_WIDTH:L0E01:s2:0", "L0 DOOR_BLOCKED_W:L0E01:L0R01:1", "L0 DOOR_BLOCKED_H:L0E01:L0R01:0", "L1 UNREACHABLE_POINT:set_piece:L1R07@(820, 24, 310)"]
    - [FAIL] [CO2:made_pumps_1] space -- ["L0 WAY_NARROW:L0E01:0<36@(267, 111, 156)", "L0 WAY_LOW:L0E01:0<40@(267, 111, 156)", "L1 FIGHT_ROOM_TIGHT:L1R01:58<64", "L1 FIGHT_ROOM_TIGHT:L1R04:46<64"]
    - [FAIL] [CO2:made_pumps_1] view -- ["NO_SIGHT: the boss\'s room is not seen from the way in"]
    - [FAIL] [CO3:made_undermining_1] 15 rooms, none by the same name -- ["the miner\'s corner"]
    - [FAIL] [CO2:made_undermining_1] plan -- ["ROOMS_OVERLAP:L0R07:L0R10", "ROOMS_OVERLAP:L0R08:L0R10", "STAIR_TOO_STEEP:L0E07", "EDGE_CUTS_ROOM:L0E08:L0R10", "NO_CHOICE", "NOT_OWN_BOSS:goblin_warchief/goblin_tribe", "PACK_WITHOUT_LOOP:mastery", "PACK_WITHOUT_LOOP:last", "PACK_WITHOUT_LOOP:last", "BOSS:goblin_warchief is not pillar_troll", "NO_RELIC", "NO_VIEW"]
    - [FAIL] [CO2:made_undermining_1] walk -- ["L0 UNREACHABLE_ROOM:L0R06", "L0 UNREACHABLE_POINT:reward:1@(74, 48, 405)", "L0 STAIR_FOOT_UNREACHABLE:L0E07:s2", "L0 DOOR_BLOCKED_W:L0E07:L0R06:0", "L0 DOOR_BLOCKED_H:L0E07:L0R06:0"]
    - [FAIL] [CO2:made_undermining_1] space -- ["L0 FIGHT_ROOM_TIGHT:L0R02:56<64", "L0 FIGHT_ROOM_TIGHT:L0R07:61<64", "L0 FIGHT_ROOM_TIGHT:L0R08:45<64", "L1 FIGHT_ROOM_TIGHT:L1R01:52<64"]
    - [FAIL] [CO2:made_undermining_1] view -- ["NO_SIGHT: the boss\'s room is not seen from the way in"]
    - [FAIL] [CO2:made_undermining_1] play -- ["levels entered 1 of 2", "the boss was never reached", "rooms not reached without a secret: [\"den\", \"last\", \"down1\", \"up2\", \"fight2\", \"lord\", \"side2\"]", "secrets found 0 of 1", "rooms never reached: [\"den\", \"last\", \"down1\", \"up2\", \"fight2\", \"lord\", \"side2\", \"secret\"]"]

## Red
- `test_site_composer` rc 1, 104 s, 0 SCRIPT ERROR, peak 3735 MB, 1 beside at start
    - [FAIL] [CO2:made_bearers_fire_1] plan -- ["STAIR_TOO_STEEP:L1E03", "PACK_WITHOUT_LOOP:mastery", "NO_RELIC", "END_NOT_BY_THE_BEGINNING"]
    - [FAIL] [CO2:made_bearers_fire_1] walk -- ["L0 UNREACHABLE_ROOM:L0R04", "L0 UNREACHABLE_ROOM:L0R05", "L0 UNREACHABLE_POINT:key:lock1@(595, 56, 550)", "L0 UNREACHABLE_POINT:lock:lock1@(502, 40, 590)", "L0 UNREACHABLE_POINT:set_piece:L0R06@(400, 40, 590)", "L0 HEADROOM_LOW:27<32@(52, 104, 60)", "L0 STAIR_VOXEL_WIDTH:L0E03:s2:0", "L0 STAIR_FOOT_UNREACHABLE:L0E03:s2", "L0 STAIR_VOXEL_WIDTH:L0E04:s2:0", "L0 STAIR_FOOT_UNRE
    - [FAIL] [CO2:made_bearers_fire_1] space -- ["L0 FIGHT_ROOM_TIGHT:L0R01:48<64", "L0 FIGHT_ROOM_TIGHT:L0R04:42<64", "L0 WAY_NARROW:L0E03:0<48@(700, 86, 258)", "L0 WAY_LOW:L0E03:0<48@(700, 86, 258)", "L0 WAY_NARROW:L0E04:0<48@(656, 74, 515)", "L0 WAY_LOW:L0E04:0<48@(656, 74, 515)", "L0 WAY_NARROW:L0E06:0<48@(507, 58, 590)", "L0 WAY_LOW:L0E06:0<48@(507, 58, 590)"]
    - [FAIL] [CO2:made_bearers_fire_1] view -- ["NO_SIGHT: the boss\'s room is not seen from the way in"]
    - [FAIL] [CO2:made_bearers_fire_1] play -- ["levels entered 1 of 2", "lock lock1 never opened", "lock lock2 never opened", "the boss was never reached", "puzzle pz1 never met", "puzzle pz2 never met", "rooms not reached without a secret: [\"shaft\", \"fight1\", \"trial\", \"quiet\", \"side\", \"down1\", \"up2\", \"fight2\", \"mastery\", \"lord\", \"hoard\"]", "secrets found 0 of 1", "rooms never reached: [\"shaft\", \"
    - [FAIL] [CO3:made_pumps_1] 17 rooms, none by the same name -- ["the landing", "the ladder shaft"]
    - [FAIL] [CO2:made_pumps_1] plan -- ["CORRIDORS_TOO_CLOSE:L0E00:L0E01", "NOT_OWN_BOSS:smuggler_queen/smugglers", "PACK_WITHOUT_LOOP:across", "NO_RELIC"]
    - [FAIL] [CO2:made_pumps_1] walk -- ["L0 STAIR_VOXEL_WIDTH:L0E01:s2:0", "L0 DOOR_BLOCKED_W:L0E01:L0R01:1", "L0 DOOR_BLOCKED_H:L0E01:L0R01:0", "L1 UNREACHABLE_POINT:set_piece:L1R07@(820, 24, 310)"]
    - [FAIL] [CO2:made_pumps_1] space -- ["L0 WAY_NARROW:L0E01:0<36@(267, 111, 156)", "L0 WAY_LOW:L0E01:0<40@(267, 111, 156)", "L1 FIGHT_ROOM_TIGHT:L1R01:58<64", "L1 FIGHT_ROOM_TIGHT:L1R04:46<64"]
    - [FAIL] [CO2:made_pumps_1] view -- ["NO_SIGHT: the boss\'s room is not seen from the way in"]
    - [FAIL] [CO3:made_undermining_1] 15 rooms, none by the same name -- ["the miner\'s corner"]
    - [FAIL] [CO2:made_undermining_1] plan -- ["ROOMS_OVERLAP:L0R07:L0R10", "ROOMS_OVERLAP:L0R08:L0R10", "STAIR_TOO_STEEP:L0E07", "EDGE_CUTS_ROOM:L0E08:L0R10", "NO_CHOICE", "NOT_OWN_BOSS:goblin_warchief/goblin_tribe", "PACK_WITHOUT_LOOP:mastery", "PACK_WITHOUT_LOOP:last", "PACK_WITHOUT_LOOP:last", "BOSS:goblin_warchief is not pillar_troll", "NO_RELIC", "NO_VIEW"]
    - [FAIL] [CO2:made_undermining_1] walk -- ["L0 UNREACHABLE_ROOM:L0R06", "L0 UNREACHABLE_POINT:reward:1@(74, 48, 405)", "L0 STAIR_FOOT_UNREACHABLE:L0E07:s2", "L0 DOOR_BLOCKED_W:L0E07:L0R06:0", "L0 DOOR_BLOCKED_H:L0E07:L0R06:0"]
    - [FAIL] [CO2:made_undermining_1] space -- ["L0 FIGHT_ROOM_TIGHT:L0R02:56<64", "L0 FIGHT_ROOM_TIGHT:L0R07:61<64", "L0 FIGHT_ROOM_TIGHT:L0R08:45<64", "L1 FIGHT_ROOM_TIGHT:L1R01:52<64"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
