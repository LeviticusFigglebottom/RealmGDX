# Result 1230_005526_creatures_gt13 (finished, 04:10 UTC, by GT13)
- branch: claude/prod-creatures-b11 @ 22d835f6ed; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 03:10 UTC: test_every_script_loads, test_lord_bodies, test_db_trophy, test_db_trophy again, test_db_trophy on 7a0e9e44eb.** What is not named here is free.
- **3 pass, 2 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0

**Taken by GT13 on the newer commit 22d835f6ed (CREATURES' letter of 03:07 UTC): these three only.** The other nine stay GT11's on 7a0e9e44eb; GT11 need not run test_lord_bodies and test_every_script_loads there.
- **test_db_trophy: NEW, and 22d835f6ed brought it.** Red twice of twice there in two rows (TR2 barrow_king and TR2 pillar_troll, "a stand-in lies at the point while no figure draws it"), green on 7a0e9e44eb, 0 red. Read off the diff, not proved: `site_trophy.gd` now gives every lord whose file names `parts` a `piece`, so no stand-in is hung for him. In this row, a week or a load later, no figure draws the thing either: the key says there is something to take and nothing lies there. Two ways out: hang the stand-in whenever no body is fielded for him, or, if the body is always drawn there now, change the row. test_lord_bodies and test_every_script_loads are green on 22d835f6ed.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_every_script_loads | 22d835f6ed | PASS | 139 | 3.3 | 1 | 0 |
| test_lord_bodies | 22d835f6ed | PASS | 63 | 3.3 | 1 | 0 |
| test_db_trophy | 22d835f6ed | **red** | 218 | 3.7 | 1 | 0 |
| test_db_trophy again | 22d835f6ed | **red** | 233 | 3.8 | 1 | 0 |
| test_db_trophy on 7a0e9e44eb | 7a0e9e44eb | PASS | 234 | 3.7 | 1 | 0 |

### test_db_trophy
```
  [FAIL] TR2 barrow_king: a stand-in lies at the point while no figure draws it
  [FAIL] TR2 pillar_troll: a stand-in lies at the point while no figure draws it
```

### test_db_trophy again
```
  [FAIL] TR2 barrow_king: a stand-in lies at the point while no figure draws it
  [FAIL] TR2 pillar_troll: a stand-in lies at the point while no figure draws it
```
