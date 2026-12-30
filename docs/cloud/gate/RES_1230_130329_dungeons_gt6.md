# Result 1230_130329_dungeons_gt6 (part, 6 to come, by GT6)
- branch: claude/prod-dungeons-r29 @ 7cbf20d4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 6 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_site_composer, 13:04 UTC. **What is not named here is free.**

GT6 takes the whole of it, 13:06 UTC: test_site_composer, **test_barrow_road seeds 11, 12, 13 and 14** (three skills each), preset_check for made_bearers_fire_1 and _2 and over the ids of the index. A seed not in the table by 13:50 is free for whoever has room.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_composer | 7cbf20d4 | **FAIL** rc=1 | 253 | 3.9 | 0 |

**test_site_composer** @ 7cbf20d4 (rc=1, 253 s)
```
  [FAIL] [CO2:made_bearers_fire_2] walk -- ["L0 UNREACHABLE_LINK:W00@(145, 104, 644)"]
  [FAIL] [CO2:made_undermining_2] space -- ["L0 FIGHT_ROOM_TIGHT:L0R07:62<64"]
SUMMARY: 52/54 PASS, 2 FAIL
```
