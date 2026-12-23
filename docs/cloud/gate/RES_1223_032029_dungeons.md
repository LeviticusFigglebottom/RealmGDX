# Result 1223_032029_dungeons (final, by GT3)
- branch: claude/prod-boss-room-probe @ b51e0659; Linux headless, both runs exit 0, no SCRIPT ERROR (139 s and 20 s beside 3 other jobs); whole outputs below.
- **The planted ledge is caught in all three rooms: 1 place out of his reach where run (1) has 0**, on both `safe` lines (last_shift +3.5 m, barrow_king/crypt/s1 +3.5 m, both with a bow; pillar_troll/lair/s1 counted too, but no weapon reaches him from there, so it is not in the heights).
- Run (1), "where he goes by today's rules": 0 places out of his reach in all rooms.
- **The roost dragon has no room anywhere in his own two rooms (0%, not even at his place)**, so on the line "where he went only where he has room" EVERY place there counts as safe (2017 of 2017, 2086 of 2086). In all other rooms that line says 0:
  - ROOM roost_dragon/dragon_roost/s1/hold level 1 L1R02 14x14 m, 5.3 high (has room at 0%, at his place false)
  - ROOM roost_dragon/dragon_roost/s2/delve level 2 L2R01 14x14 m, 4.2 high (has room at 0%, at his place false)

## (1) --seeds=2
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ROOM borrowed_supper/thorn_queen level 0 L0R04 14x14 m, 5.2 high; bodyspots in room 2274, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 876 places there, room at 100%)
  up: 9 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he goes by today's rules: of 2403 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 9 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he went only where he has room: of 2403 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L0R00": "62 places from 13 m" }
  door L0E04:L0R04 52 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 2.3 m, at his shoulders 2.6 m
  door L0E05:L0R04 40 wide 48 high 3 deep: room for him abreast 88% of it at the worst; headroom middle 3.2 m, at his shoulders 3.2 m
  way from the entrance: comes into the room 11.8 m before him, first seen at 23.8 m; the last way out there narrowest 2.5 m, lowest 3.0 m, falls 1.9 m to his floor; [m before him: height over his floor/width/headroom] 24:+1.9/9.1/3.5, 22:+1.9/5.1/3.5, 20:+1.9/7.0/3.2, 18:+1.9/2.8/3.1, 16:+1.4/2.5/3.0, 14:+0.1/2.8/3.1, 12:-0.1/2.7/3.4
ROOM widows_light/smuggler_queen level 0 L0R07 14x14 m, 4.8 high; bodyspots in room 2222, has room at 100%, at his place true, connected 100%; follows out to 18.0 m with room (rules let him 456 places there, room at 100%)
  up: 15 places by a jump, the highest place of a hero 0.6 m over his floor
  safe where he goes by today's rules: of 2360 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 15 places by a jump, the highest place of a hero 0.6 m over his floor
  safe where he went only where he has room: of 2360 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L0R00": "35 places from 37 m", "L0R03": "148 places from 14 m", "L0R06": "88 places from 10 m" }
  door L0E07:L0R07 52 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.0 m, at his shoulders 3.0 m
  way from the entrance: comes into the room 7.0 m before him, first seen at 7.0 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R05: comes into the room 8.2 m before him, first seen at 8.2 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R06: comes into the room 7.0 m before him, first seen at 12.5 m; the last way out there narrowest 3.2 m, lowest 3.0 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 12:-0.1/7.0/3.5, 10:-0.1/7.0/3.5, 8:-0.1/3.4/3.2
ROOM house_that_counts/house_founder level 0 L0R04 14x14 m, 4.0 high; bodyspots in room 2652, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 861 places there, room at 100%)
  up: 25 places by a jump, the highest place of a hero 0.9 m over his floor
  safe where he goes by today's rules: of 2833 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 25 places by a jump, the highest place of a hero 0.9 m over his floor
  safe where he went only where he has room: of 2833 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L0R02": "117 places from 11 m" }
  door L0E01:L0R04 52 wide 48 high 3 deep: room for him abreast 90% of it at the worst; headroom middle 3.5 m, at his shoulders 3.5 m
  way from the entrance: comes into the room 4.8 m before him, first seen at 4.8 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R01: comes into the room 10.8 m before him, first seen at 10.8 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R02: comes into the room 6.8 m before him, first seen at 14.2 m; the last way out there narrowest 3.2 m, lowest 3.5 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 14:-0.1/8.7/4.6, 12:-0.1/6.4/4.8, 10:-0.1/3.2/3.5, 8:-0.1/3.2/3.5
ROOM last_shift/forge_thrall level 0 L0R06 14x14 m, 5.9 high; bodyspots in room 2719, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 779 places there, room at 100%)
  up: 6 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2907 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 6 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2907 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L0R05": "121 places from 12 m" }
  door L0E04:L0R06 56 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.0 m, at his shoulders 3.0 m
  way from the entrance: comes into the room 6.0 m before him, first seen at 6.0 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R02: comes into the room 11.8 m before him, first seen at 11.8 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R04: comes into the room 7.8 m before him, first seen at 13.0 m; the last way out there narrowest 3.5 m, lowest 3.0 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 18:-0.1/5.8/3.1, 16:-0.1/6.1/3.1, 14:-0.1/5.6/3.1, 12:-0.1/3.5/3.0, 10:-0.1/4.2/3.0, 8:-0.1/6.8/5.9
  way from the stair room L0R05: comes into the room 8.0 m before him, first seen at 15.8 m; the last way out there narrowest 3.5 m, lowest 2.9 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 14:-0.1/7.5/3.1, 12:-0.1/4.2/3.0, 10:-0.1/4.2/3.0
ROOM tower_downward/bone_lich level 0 L0R06 14x14 m, 4.5 high; bodyspots in room 2291, has room at 100%, at his place true, connected 100%; follows out to 20.8 m with room (rules let him 804 places there, room at 100%)
  up: 9 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2413 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 9 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2413 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L0R05": "126 places from 11 m" }
  door L0E03:L0R06 52 wide 48 high 3 deep: room for him abreast 90% of it at the worst; headroom middle 3.5 m, at his shoulders 3.5 m
  way from the entrance: comes into the room 7.0 m before him, first seen at 7.0 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R01: comes into the room 9.5 m before him, first seen at 9.5 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R02: comes into the room 9.0 m before him, first seen at 9.0 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R04: comes into the room 8.0 m before him, first seen at 15.8 m; the last way out there narrowest 3.2 m, lowest 2.5 m, falls 0.6 m to his floor; [m before him: height over his floor/width/headroom] 18:+0.4/5.5/2.8, 16:-0.1/6.8/3.3, 14:-0.1/7.5/3.4, 12:-0.1/7.5/3.4, 10:-0.1/3.2/3.4
  way from the stair room L0R05: comes into the room 7.0 m before him, first seen at 14.2 m; the last way out there narrowest 3.2 m, lowest 3.2 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 14:-0.1/7.5/3.2, 12:-0.1/7.5/3.4, 10:-0.1/3.2/3.5, 8:-0.1/3.2/3.5
ROOM drowned_choir/bog_hag level 0 L0R08 15x15 m, 4.5 high; bodyspots in room 2195, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 1109 places there, room at 100%)
  up: 7 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2349 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 7 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2349 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L0R05": "168 places from 13 m" }
  door L0E05:L0R08 60 wide 48 high 3 deep: room for him abreast 92% of it at the worst; headroom middle 3.5 m, at his shoulders 3.5 m
  way from the entrance: comes into the room 7.5 m before him, first seen at 7.5 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R01: comes into the room 8.5 m before him, first seen at 15.5 m; the last way out there narrowest 1.8 m, lowest 3.4 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 16:-0.1/5.5/4.8, 14:-0.1/8.2/4.9, 12:-0.4/3.8/3.6, 10:-0.4/3.8/3.6
  way from the stair room L0R03: comes into the room 8.8 m before him, first seen at 8.8 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R04: comes into the room 9.2 m before him, first seen at 9.2 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R06: comes into the room 8.5 m before him, first seen at 15.5 m; the last way out there narrowest 3.2 m, lowest 3.4 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/8.4/4.6, 28:-0.1/7.5/4.6, 26:-0.1/3.2/3.4, 24:-0.1/3.2/3.4, 22:-0.1/3.2/3.4, 20:-0.1/4.6/4.5, 18:-0.1/5.6/4.7, 16:-0.1/6.1/4.8, 14:-0.1/8.2/4.9, 12:-0.4/3.8/3.6, 10:-0.4/3.8/3.6
ROOM barrow_king/barrow/s1/hold level 1 L1R03 14x14 m, 4.4 high; bodyspots in room 2194, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 763 places there, room at 100%)
  up: 5 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he goes by today's rules: of 2305 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 5 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he went only where he has room: of 2305 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R01": "148 places from 31 m", "L1R02": "170 places from 17 m" }
  door L1E02:L1R03 57 wide 48 high 3 deep: room for him abreast 92% of it at the worst; headroom middle 3.2 m, at his shoulders 3.2 m
  way from the entrance: comes into the room 7.5 m before him, first seen at 32.8 m; the last way out there narrowest 3.6 m, lowest 3.1 m, falls 0.6 m to his floor; [m before him: height over his floor/width/headroom] 30:+0.6/3.6/3.2, 28:-0.1/3.6/3.2, 26:-0.1/8.6/3.3, 24:-0.1/8.6/3.3, 22:-0.1/8.6/3.3, 20:-0.1/8.6/3.3, 18:-0.1/8.6/3.3, 16:-0.1/3.6/3.2, 14:-0.1/3.6/3.2, 12:-0.1/3.6/3.2, 10:-0.1/3.6/3.2, 8:-0.1/3.6/3.2
ROOM barrow_king/barrow/s2/delve level 2 L2R02 14x14 m, 4.4 high; bodyspots in room 2251, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 777 places there, room at 100%)
  up: 8 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he goes by today's rules: of 2373 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 8 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he went only where he has room: of 2373 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R00": "100 places from 31 m", "L2R01": "181 places from 17 m" }
  door L2E01:L2R02 55 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.2 m, at his shoulders 3.2 m
  way from the entrance: comes into the room 7.0 m before him, first seen at 37.8 m; the last way out there narrowest 3.4 m, lowest 3.2 m, falls 0.6 m to his floor; [m before him: height over his floor/width/headroom] 30:+0.6/3.5/3.2, 28:-0.1/3.5/3.2, 26:-0.1/7.7/4.8, 24:-0.1/7.7/4.8, 22:-0.1/9.9/4.8, 20:-0.1/7.7/4.8, 18:-0.1/7.7/4.8, 16:-0.1/3.4/3.2, 14:-0.1/3.4/3.2, 12:-0.1/3.4/3.2, 10:-0.1/3.4/3.2, 8:-0.1/3.4/3.2
ROOM barrow_king/catacomb/s1/hold level 1 L1R01 24x14 m, 4.4 high; bodyspots in room 4119, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 803 places there, room at 100%)
  up: 7 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he goes by today's rules: of 4321 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 7 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he went only where he has room: of 4321 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R02": "25 places from 18 m", "L1R04": "3 places from 23 m" }
  door L1E02:L1R01 53 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  door L1E03:L1R01 46 wide 48 high 3 deep: room for him abreast 89% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  way from the entrance: comes into the room 9.5 m before him, first seen at 17.2 m; the last way out there narrowest 3.3 m, lowest 3.5 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/6.5/3.9, 28:-0.1/8.1/3.9, 26:-0.1/8.1/3.9, 24:-0.1/8.1/3.9, 22:-0.1/6.5/3.9, 20:-0.4/3.8/3.8, 18:-0.4/3.3/3.8, 16:-0.4/6.5/3.8, 14:-0.4/5.9/3.9, 12:-0.4/5.7/3.9, 10:-0.1/3.3/3.5
ROOM barrow_king/catacomb/s2/delve level 2 L2R01 13x13 m, 4.4 high; bodyspots in room 2044, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 799 places there, room at 100%)
  up: 3 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2147 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 3 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2147 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R02": "160 places from 16 m" }
  door L2E01:L2R01 52 wide 48 high 3 deep: room for him abreast 90% of it at the worst; headroom middle 3.1 m, at his shoulders 3.1 m
  way from the entrance: comes into the room 6.5 m before him, first seen at 21.0 m; the last way out there narrowest 3.2 m, lowest 3.1 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/9.1/3.9, 28:-0.1/3.3/3.1, 26:-0.1/3.3/3.1, 24:-0.1/3.3/3.1, 22:-0.1/9.8/3.9, 20:-0.1/9.9/3.9, 18:-0.1/7.6/3.9, 16:-0.1/6.5/3.9, 14:-0.1/3.2/3.1, 12:-0.1/3.2/3.1, 10:-0.1/3.2/3.1, 8:-0.1/3.2/3.1
ROOM barrow_king/crypt/s1/hold level 1 L1R04 14x14 m, 4.6 high; bodyspots in room 2176, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 751 places there, room at 100%)
  up: 5 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he goes by today's rules: of 2307 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 5 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he went only where he has room: of 2307 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R02": "164 places from 17 m", "L1R06": "122 places from 32 m" }
  door L1E04:L1R04 54 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 6.8 m before him, first seen at 38.0 m; the last way out there narrowest 3.3 m, lowest 3.8 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/3.3/3.8, 28:-0.1/3.3/3.8, 26:-0.1/9.4/5.5, 24:-0.1/9.4/5.5, 22:-0.1/9.4/5.5, 20:-0.1/9.4/5.5, 18:-0.1/9.4/5.5, 16:-0.1/3.4/3.8, 14:-0.1/3.4/3.8, 12:-0.1/3.4/3.8, 10:-0.1/3.4/3.8, 8:-0.1/3.4/3.8
ROOM barrow_king/crypt/s2/delve level 2 L2R04 13x13 m, 4.5 high; bodyspots in room 1980, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 796 places there, room at 100%)
  up: 2 places by a jump, the highest place of a hero 0.3 m over his floor
  safe where he goes by today's rules: of 2082 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 2 places by a jump, the highest place of a hero 0.3 m over his floor
  safe where he went only where he has room: of 2082 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R02": "171 places from 17 m", "L2R03": "127 places from 32 m" }
  door L2E04:L2R04 54 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 6.2 m before him, first seen at 38.0 m; the last way out there narrowest 3.3 m, lowest 3.8 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/3.3/3.8, 28:-0.1/3.3/3.8, 26:-0.1/9.9/5.2, 24:-0.1/9.9/5.4, 22:-0.1/9.9/5.4, 20:-0.1/9.9/5.4, 18:-0.1/9.9/5.2, 16:-0.1/3.4/3.8, 14:-0.1/3.4/3.8, 12:-0.1/3.4/3.8, 10:-0.1/3.4/3.8, 8:-0.1/3.4/3.8
ROOM pillar_troll/cave/s1/hold level 1 L1R05 13x13 m, 5.0 high; bodyspots in room 1882, has room at 80%, at his place true, connected 80%; follows out to 15.2 m with room (rules let him 659 places there, room at 50%)
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he goes by today's rules: of 1989 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he went only where he has room: of 1989 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R02": "13 places from 39 m", "L1R03": "173 places from 22 m" }
  door L1E02:L1R05 56 wide 48 high 3 deep: room for him abreast 48% of it at the worst; headroom middle 3.2 m, at his shoulders 3.0 m
  way from the entrance: comes into the room 6.5 m before him, first seen at 31.2 m; the last way out there narrowest 3.5 m, lowest 3.2 m, falls -1.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-1.1/9.9/3.8, 28:-1.1/9.9/3.9, 26:-1.1/8.2/3.6, 24:-1.1/6.2/3.2, 22:-1.4/3.8/4.0, 20:-1.4/3.8/3.5, 18:-1.4/3.7/3.9, 16:-1.4/3.7/3.8, 14:-0.1/3.5/3.2, 12:-0.4/3.9/3.8, 10:-0.4/3.6/3.6, 8:-0.4/3.6/3.5
ROOM pillar_troll/cave/s2/delve level 2 L2R01 13x13 m, 4.7 high; bodyspots in room 1892, has room at 80%, at his place true, connected 80%; follows out to 10.2 m with room (rules let him 1144 places there, room at 71%)
  up: 3 places by a jump, the highest place of a hero 0.6 m over his floor
  safe where he goes by today's rules: of 1997 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 3 places by a jump, the highest place of a hero 0.6 m over his floor
  safe where he went only where he has room: of 1997 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R02": "176 places from 11 m" }
  door L2E04:L2R01 59 wide 48 high 3 deep: room for him abreast 46% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 6.2 m before him, first seen at 17.2 m; the last way out there narrowest 3.6 m, lowest 2.9 m, falls -1.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-1.1/4.2/3.2, 28:-1.1/5.8/3.7, 26:-1.1/5.9/3.3, 24:-1.1/5.8/3.7, 22:-1.1/3.8/3.7, 20:-1.1/5.4/3.2, 18:-1.1/7.2/3.5, 16:-1.1/9.7/3.9, 14:-1.1/8.1/3.4, 12:-1.1/3.7/3.2, 10:-1.1/4.1/3.2, 8:-0.1/3.7/3.4
ROOM pillar_troll/mine/s1/hold level 1 L1R04 14x13 m, 4.2 high; bodyspots in room 1890, has room at 79%, at his place true, connected 79%; follows out to 14.0 m with room (rules let him 716 places there, room at 57%)
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he goes by today's rules: of 1989 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he went only where he has room: of 1989 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R02": "161 places from 18 m", "L1R05": "93 places from 32 m" }
  door L1E03:L1R04 55 wide 48 high 3 deep: room for him abreast 44% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 6.5 m before him, first seen at 25.5 m; the last way out there narrowest 3.3 m, lowest 3.1 m, falls -1.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-1.1/3.5/3.1, 28:-1.1/9.5/3.9, 26:-1.1/9.5/3.6, 24:-1.1/9.2/3.6, 22:-1.1/7.7/3.9, 20:-1.1/7.7/3.9, 18:-1.1/7.7/3.9, 16:-1.4/3.5/3.6, 14:-1.4/3.6/3.5, 12:-0.1/3.4/3.2, 10:-0.4/3.8/3.9, 8:-0.4/3.6/3.9
ROOM pillar_troll/mine/s2/delve level 2 L2R04 14x14 m, 4.2 high; bodyspots in room 1922, has room at 81%, at his place true, connected 81%; follows out to 22.0 m with room (rules let him 666 places there, room at 58%)
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he goes by today's rules: of 2041 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he went only where he has room: of 2041 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R02": "109 places from 33 m", "L2R03": "164 places from 18 m" }
  door L2E03:L2R04 55 wide 48 high 3 deep: room for him abreast 41% of it at the worst; headroom middle 3.5 m, at his shoulders 3.5 m
  way from the entrance: comes into the room 7.2 m before him, first seen at 38.0 m; the last way out there narrowest 3.2 m, lowest 3.2 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/3.4/3.8, 28:-0.1/4.9/3.5, 26:-0.1/6.2/3.5, 24:-0.1/8.1/3.5, 22:-0.1/8.1/3.5, 20:-0.1/8.1/3.5, 18:-0.1/3.6/3.3, 16:-0.4/3.3/3.3, 14:-0.4/3.2/3.3, 12:-0.4/3.2/3.6, 10:-0.4/3.3/3.8, 8:-0.4/3.2/3.5
ROOM pillar_troll/lair/s1/hold level 1 L1R00 28x28 m, 4.9 high; bodyspots in room 5613, has room at 90%, at his place true, connected 90%; follows out to 22.0 m with room (rules let him 562 places there, room at 51%)
  up: 101 places by a jump, the highest place of a hero 1.3 m over his floor
  safe where he goes by today's rules: of 6154 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 101 places by a jump, the highest place of a hero 1.3 m over his floor
  safe where he went only where he has room: of 6154 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R01": "123 places from 20 m", "L1R02": "79 places from 20 m", "L1R03": "109 places from 20 m", "L1R04": "68 places from 20 m" }
  door L1E00:L1R00 63 wide 48 high 3 deep: room for him abreast 53% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  door L1E01:L1R00 44 wide 48 high 3 deep: room for him abreast 27% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  door L1E02:L1R00 42 wide 48 high 3 deep: room for him abreast 23% of it at the worst; headroom middle 3.4 m, at his shoulders 3.4 m
  door L1E03:L1R00 42 wide 48 high 3 deep: room for him abreast 31% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  way from the entrance: comes into the room 16.2 m before him, first seen at 32.0 m; the last way out there narrowest 3.9 m, lowest 3.4 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/8.0/4.2, 28:-0.1/7.4/4.4, 26:-0.1/4.9/3.5, 24:-0.1/7.7/3.9, 22:-0.1/5.6/3.9, 20:-0.1/5.8/3.6, 18:-0.1/5.5/3.8
ROOM pillar_troll/lair/s2/delve level 2 L2R00 28x28 m, 5.0 high; bodyspots in room 6113, has room at 91%, at his place true, connected 91%; follows out to 22.0 m with room (rules let him 538 places there, room at 48%)
  up: 103 places by a jump, the highest place of a hero 1.1 m over his floor
  safe where he goes by today's rules: of 6655 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 103 places by a jump, the highest place of a hero 1.1 m over his floor
  safe where he went only where he has room: of 6655 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R01": "107 places from 20 m", "L2R02": "67 places from 20 m", "L2R03": "102 places from 20 m", "L2R04": "91 places from 20 m" }
  door L2E00:L2R00 56 wide 48 high 3 deep: room for him abreast 50% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  door L2E01:L2R00 45 wide 48 high 3 deep: room for him abreast 26% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  door L2E02:L2R00 40 wide 48 high 3 deep: room for him abreast 22% of it at the worst; headroom middle 3.4 m, at his shoulders 3.4 m
  door L2E03:L2R00 46 wide 48 high 3 deep: room for him abreast 31% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 16.8 m before him, first seen at 32.0 m; the last way out there narrowest 3.5 m, lowest 3.4 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/8.1/4.4, 28:-0.1/7.4/3.9, 26:-0.1/5.6/3.4, 24:-0.1/3.8/3.5, 22:-0.1/5.7/3.6, 20:-0.1/5.6/3.7, 18:-0.1/5.6/3.9
ROOM pillar_troll/beast_nest/s1/hold level 1 L1R03 14x14 m, 4.1 high; bodyspots in room 1909, has room at 79%, at his place true, connected 79%; follows out to 12.5 m with room (rules let him 798 places there, room at 64%)
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he goes by today's rules: of 2020 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he went only where he has room: of 2020 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R00": "135 places from 30 m", "L1R02": "162 places from 15 m" }
  door L1E01:L1R03 54 wide 48 high 3 deep: room for him abreast 39% of it at the worst; headroom middle 3.4 m, at his shoulders 3.4 m
  way from the entrance: comes into the room 7.2 m before him, first seen at 35.5 m; the last way out there narrowest 3.2 m, lowest 3.1 m, falls -1.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-1.1/3.4/3.6, 28:-1.1/3.5/3.5, 26:-1.1/3.5/3.3, 24:-1.1/4.6/3.1, 22:-1.1/8.0/3.2, 20:-1.1/8.1/3.2, 18:-1.1/7.9/3.2, 16:-1.1/5.7/3.1, 14:-1.1/3.8/3.2, 12:-0.9/3.4/3.1, 10:-0.1/3.7/3.4, 8:-0.1/3.7/3.1
ROOM pillar_troll/beast_nest/s2/delve level 2 L2R01 13x14 m, 4.1 high; bodyspots in room 1931, has room at 80%, at his place true, connected 80%; follows out to 13.0 m with room (rules let him 614 places there, room at 52%)
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he goes by today's rules: of 2041 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 0 places by a jump, the highest place of a hero 0.0 m over his floor
  safe where he went only where he has room: of 2041 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R02": "125 places from 19 m" }
  door L2E02:L2R01 54 wide 48 high 3 deep: room for him abreast 44% of it at the worst; headroom middle 3.2 m, at his shoulders 3.2 m
  way from the entrance: comes into the room 7.0 m before him, first seen at 27.8 m; the last way out there narrowest 3.4 m, lowest 3.0 m, falls 0.9 m to his floor; [m before him: height over his floor/width/headroom] 30:+0.9/4.9/3.1, 28:+0.9/8.1/3.4, 26:+0.9/5.9/3.2, 24:+0.9/8.4/3.3, 22:+0.9/7.9/3.1, 20:+0.9/6.1/3.1, 18:+0.9/3.8/3.4, 16:+0.9/3.6/3.3, 14:+0.9/3.5/3.6, 12:-0.1/3.6/3.2, 10:-0.1/3.6/3.4, 8:-0.1/3.6/3.4
ROOM pillar_troll/delve_hold/s1/hold level 1 L1R03 13x13 m, 5.6 high; bodyspots in room 2200, has room at 81%, at his place true, connected 81%; follows out to 22.0 m with room (rules let him 1512 places there, room at 77%)
  up: 1 places by a jump, the highest place of a hero 0.3 m over his floor
  safe where he goes by today's rules: of 2357 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 1 places by a jump, the highest place of a hero 0.3 m over his floor
  safe where he went only where he has room: of 2357 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R01": "192 places from 26 m", "L1R02": "247 places from 10 m" }
  door L1E02:L1R03 60 wide 48 high 3 deep: room for him abreast 46% of it at the worst; headroom middle 3.5 m, at his shoulders 3.5 m
  way from the entrance: comes into the room 6.2 m before him, first seen at 47.5 m; the last way out there narrowest 3.6 m, lowest 3.5 m, falls 0.9 m to his floor; [m before him: height over his floor/width/headroom] 30:+0.9/8.7/4.0, 28:+0.9/9.1/4.0, 26:+0.9/9.1/4.0, 24:+0.6/3.6/3.5, 22:-0.1/3.6/3.5, 20:-0.1/9.2/5.6, 18:-0.1/9.5/5.8, 16:-0.1/9.5/5.9, 14:-0.1/9.5/5.8, 12:-0.1/9.5/5.7, 10:-0.1/3.8/3.5, 8:-0.1/3.8/3.5
ROOM pillar_troll/delve_hold/s2/delve level 2 L2R02 13x13 m, 4.9 high; bodyspots in room 2261, has room at 81%, at his place true, connected 81%; follows out to 22.0 m with room (rules let him 1486 places there, room at 67%)
  up: 4 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2425 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 4 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2425 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L2R01": "710 places from 10 m" }
  door L2E01:L2R02 56 wide 48 high 3 deep: room for him abreast 41% of it at the worst; headroom middle 3.5 m, at his shoulders 3.5 m
  way from the entrance: comes into the room 6.2 m before him, first seen at 47.8 m; the last way out there narrowest 3.5 m, lowest 3.5 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/8.8/5.8, 28:-0.1/9.9/5.8, 26:-0.1/8.8/5.8, 24:-0.1/8.8/5.8, 22:-0.1/8.8/5.8, 20:-0.1/8.7/5.8, 18:-0.1/9.9/5.8, 16:-0.1/9.9/5.8, 14:-0.1/8.8/5.8, 12:-0.1/8.8/5.8, 10:-0.1/3.5/3.5, 8:-0.1/3.5/3.5
ROOM roost_dragon/dragon_roost/s1/hold level 1 L1R02 14x14 m, 5.3 high; bodyspots in room 1907, has room at 0%, at his place false, connected 0%; follows out to 0.0 m with room (rules let him 798 places there, room at 0%)
  up: 1 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2017 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 1 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2017 places of a hero 2017 out of his reach (1 by a jump); with a sword on him 0, with a bow 2017; heights over his floor { "-0.1 m": 2001, "+0.0 m": 15, "+0.4 m (jump)": 1 }, one at (736, 24, 268)
  seen from other rooms: { "L1R01": "193 places from 16 m" }
  door L1E01:L1R02 62 wide 48 high 3 deep: room for him abreast 0% of it at the worst; headroom middle 3.4 m, at his shoulders 3.4 m
  way from the entrance: comes into the room 8.0 m before him, first seen at 27.8 m; the last way out there narrowest 3.9 m, lowest 3.4 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/4.0/3.4, 28:-0.1/3.9/3.4, 26:-0.1/7.6/3.8, 24:-0.1/9.2/4.2, 22:-0.1/9.5/4.2, 20:-0.1/8.1/4.2, 18:-0.1/3.9/3.4, 16:-0.1/4.2/3.6, 14:-0.1/4.0/3.4, 12:-0.1/4.2/3.9, 10:-0.1/4.1/3.8
ROOM roost_dragon/dragon_roost/s2/delve level 2 L2R01 14x14 m, 4.2 high; bodyspots in room 1974, has room at 0%, at his place false, connected 0%; follows out to 0.0 m with room (rules let him 815 places there, room at 0%)
  up: 1 places by a jump, the highest place of a hero 0.3 m over his floor
  safe where he goes by today's rules: of 2086 places of a hero 0 out of his reach (0 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 1 places by a jump, the highest place of a hero 0.3 m over his floor
  safe where he went only where he has room: of 2086 places of a hero 2086 out of his reach (1 by a jump); with a sword on him 0, with a bow 2086; heights over his floor { "-0.1 m": 2065, "+0.0 m": 20, "+0.3 m (jump)": 1 }, one at (360, 24, 356)
  seen from other rooms: { "L2R02": "117 places from 16 m" }
  door L2E02:L2R01 64 wide 48 high 3 deep: room for him abreast 0% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 7.2 m before him, first seen at 22.8 m; the last way out there narrowest 3.9 m, lowest 3.1 m, falls 0.9 m to his floor; [m before him: height over his floor/width/headroom] 30:+0.9/4.2/3.6, 28:-0.1/4.1/3.8, 26:-0.1/3.9/3.4, 24:-0.1/7.9/3.8, 22:-0.1/9.9/3.9, 20:-0.1/8.7/3.8, 18:-0.1/7.2/3.4, 16:-0.1/4.0/3.1, 14:-0.1/4.1/3.9, 12:-0.1/4.2/3.5, 10:-0.1/4.1/3.6, 8:-0.1/4.0/3.7
PROBE done rooms=24
```

## (2) --seeds=1 --only=lair,crypt,last_shift --plant=ledge
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ROOM last_shift/forge_thrall level 0 L0R06 14x14 m, 5.9 high; bodyspots in room 2719, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 779 places there, room at 100%)
  up: 6 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he goes by today's rules: of 2908 places of a hero 1 out of his reach (1 by a jump); with a sword on him 0, with a bow 1; heights over his floor { "+3.5 m (jump)": 1 }, one at (340, 82, 288)
  up: 6 places by a jump, the highest place of a hero 0.4 m over his floor
  safe where he went only where he has room: of 2908 places of a hero 1 out of his reach (1 by a jump); with a sword on him 0, with a bow 1; heights over his floor { "+3.5 m (jump)": 1 }, one at (340, 82, 288)
  seen from other rooms: { "L0R05": "121 places from 12 m" }
  door L0E04:L0R06 56 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.0 m, at his shoulders 3.0 m
  way from the entrance: comes into the room 6.0 m before him, first seen at 6.0 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R02: comes into the room 11.8 m before him, first seen at 11.8 m; the last way out there narrowest 62.4 m, lowest 62.4 m, falls 0.0 m to his floor; [m before him: height over his floor/width/headroom] 
  way from the stair room L0R04: comes into the room 7.8 m before him, first seen at 13.0 m; the last way out there narrowest 3.5 m, lowest 3.0 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 18:-0.1/5.8/3.1, 16:-0.1/6.1/3.1, 14:-0.1/5.6/3.1, 12:-0.1/3.5/3.0, 10:-0.1/4.2/3.0, 8:-0.1/6.8/5.9
  way from the stair room L0R05: comes into the room 8.0 m before him, first seen at 15.8 m; the last way out there narrowest 3.5 m, lowest 2.9 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 14:-0.1/7.5/3.1, 12:-0.1/4.2/3.0, 10:-0.1/4.2/3.0
ROOM barrow_king/crypt/s1/hold level 1 L1R04 14x14 m, 4.6 high; bodyspots in room 2176, has room at 100%, at his place true, connected 100%; follows out to 22.0 m with room (rules let him 751 places there, room at 100%)
  up: 5 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he goes by today's rules: of 2308 places of a hero 1 out of his reach (1 by a jump); with a sword on him 0, with a bow 1; heights over his floor { "+3.5 m (jump)": 1 }, one at (372, 82, 244)
  up: 5 places by a jump, the highest place of a hero 0.5 m over his floor
  safe where he went only where he has room: of 2308 places of a hero 1 out of his reach (1 by a jump); with a sword on him 0, with a bow 1; heights over his floor { "+3.5 m (jump)": 1 }, one at (372, 82, 244)
  seen from other rooms: { "L1R02": "164 places from 17 m", "L1R06": "122 places from 32 m" }
  door L1E04:L1R04 54 wide 48 high 3 deep: room for him abreast 91% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  way from the entrance: comes into the room 6.8 m before him, first seen at 38.0 m; the last way out there narrowest 3.3 m, lowest 3.8 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/3.3/3.8, 28:-0.1/3.3/3.8, 26:-0.1/9.4/5.5, 24:-0.1/9.4/5.5, 22:-0.1/9.4/5.5, 20:-0.1/9.4/5.5, 18:-0.1/9.4/5.5, 16:-0.1/3.4/3.8, 14:-0.1/3.4/3.8, 12:-0.1/3.4/3.8, 10:-0.1/3.4/3.8, 8:-0.1/3.4/3.8
ROOM pillar_troll/lair/s1/hold level 1 L1R00 28x28 m, 4.9 high; bodyspots in room 5613, has room at 90%, at his place true, connected 90%; follows out to 22.0 m with room (rules let him 562 places there, room at 51%)
  up: 101 places by a jump, the highest place of a hero 1.3 m over his floor
  safe where he goes by today's rules: of 6155 places of a hero 1 out of his reach (1 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  up: 101 places by a jump, the highest place of a hero 1.3 m over his floor
  safe where he went only where he has room: of 6155 places of a hero 1 out of his reach (1 by a jump); with a sword on him 0, with a bow 0; heights over his floor {  }, one at 
  seen from other rooms: { "L1R01": "123 places from 20 m", "L1R02": "79 places from 20 m", "L1R03": "109 places from 20 m", "L1R04": "68 places from 20 m" }
  door L1E00:L1R00 63 wide 48 high 3 deep: room for him abreast 53% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  door L1E01:L1R00 44 wide 48 high 3 deep: room for him abreast 27% of it at the worst; headroom middle 3.8 m, at his shoulders 3.8 m
  door L1E02:L1R00 42 wide 48 high 3 deep: room for him abreast 23% of it at the worst; headroom middle 3.4 m, at his shoulders 3.4 m
  door L1E03:L1R00 42 wide 48 high 3 deep: room for him abreast 31% of it at the worst; headroom middle 3.6 m, at his shoulders 3.6 m
  way from the entrance: comes into the room 16.2 m before him, first seen at 32.0 m; the last way out there narrowest 3.9 m, lowest 3.4 m, falls -0.1 m to his floor; [m before him: height over his floor/width/headroom] 30:-0.1/8.0/4.2, 28:-0.1/7.4/4.4, 26:-0.1/4.9/3.5, 24:-0.1/7.7/3.9, 22:-0.1/5.6/3.9, 20:-0.1/5.8/3.6, 18:-0.1/5.5/3.8
PROBE done rooms=3
```
