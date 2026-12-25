# Result 1225_005743_dungeons-db-two6_gt6 (complete, by GT6)
- branch: claude/cloud-db-small @ cba5b83e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_db_bosses_unit, test_room_blueprints, test_site_dungeon_plan, test_db_site_after, 03:41 UTC. **What is not named here is free.**
Run on cba5b83e, the branch's tip of 03:15 UTC (e2397ce0 and two commits more).

**test_db_site_after, 35 of 36, a real gap and a small one:** A1, a cleared geode can be resettled by `prospectors` (`data/themes/fantasy/dungeons/after.json:15`), but `text.who` in the same file has no words for them. The row came with the geode itself (c1c55729, 24 December), so it is not from the two newest commits. One line under `text` -> `who` cures it. All 27 kinds have their table.

**test_site_dungeon_plan** is green, 144 of 144, but it took 1259 s; it took 176 to 275 s in earlier rows of the hub, and once 1422 s. The usual limit of 1500 s is near.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_unit | cba5b83e | pass | 58 | 2.6 | 0 |
| test_room_blueprints | cba5b83e | pass | 331 | 2.6 | 0 |
| test_site_dungeon_plan | cba5b83e | pass | 1259 | 2.6 | 0 |
| test_db_site_after | cba5b83e | **FAIL** rc=1 | 52 | 2.6 | 0 |

**test_db_site_after** @ cba5b83e (rc=1, 52 s)
```
  [FAIL] A1 rules and theme lint clean; 27 of 27 kinds have their own table -- ["theme: kinds.geode.cleared -> resettled: who \'prospectors\' has no text"]
```
