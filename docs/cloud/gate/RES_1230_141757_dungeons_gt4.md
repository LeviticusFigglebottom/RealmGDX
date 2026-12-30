# Result 1230_141757_dungeons_gt4 (part, 14:27 UTC, 1 to come)
- branch: claude/prod-dungeons-r29; run on b7c48b20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 14:20 UTC: the barrow road, seeds 11 and 12, BOT_ROW lines whole.** Free: seeds 13, 14, 15, the three suites, preset_check on both commits.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_road seed 12 | --seeds=12 --skills=steady,careful,novice | RED (exit -15) | 269 | 4.1 | 0 | - | b7c48b20 |

test_barrow_road seed 12, the failing lines:
```
     blow t=372.0 hp 74 site_0/L0R05/restless_ghost#0 blocked lost 3 of 14
     blow t=373.8 hp 61 site_0/L0R05/restless_ghost#0 hit lost 13 of 13
  bot steady a=29 t=385s lv=0 room=L0R05 seen=17 hp=81 deaths=0 ms=242595 { "mount": 95298, "refresh": 43641, "flood": 18874, "tick": 8216, "ticks": 2056 }
   step
  bot steady a=30 t=401s lv=0 room=L0R04 seen=17 hp=100 deaths=0 ms=249009 { "mount": 95298, "refresh": 49753, "flood": 19121, "tick": 8244, "ticks": 2082 }
   step
   task s puzzle:pz3 path=49
  bot steady a=31 t=443s lv=0 room=L0R05 seen=17 hp=100 deaths=0 ms=258245 { "mount": 95298, "refresh": 56812, "flood": 20808, "tick": 8391, "ticks": 2243 }
   step
   task point key:lock1 path=16
  bot steady a=32 t=447s lv=0 room=L0R05 seen=17 hp=100 deaths=0 ms=266686 { "mount": 95298, "refresh": 64724, "flood": 21291, "tick": 8406, "ticks": 2257 }
   step
```

To come: test_barrow_road seed 11
