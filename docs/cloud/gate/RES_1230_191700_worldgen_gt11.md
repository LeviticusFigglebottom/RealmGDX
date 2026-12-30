# Result 1230_191700_worldgen_gt11 (part, 2 to come, 19:35 UTC, by GT11)
- branch: claude/prod-worldgen-five-try8 @ 94d2d137; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 19:26 UTC: test_towns_whole, all twenty (five parts, a preset each), and zz_plan_dump s:1:x s:2:x s:7:x with its json.** The survey and every_script_loads are GT14's.

Still to come: test_towns_whole (only=dark_age:1 to :4), test_towns_whole (only=shattered_provinces:1 to :4)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| zz_plan_dump | 94d2d137 | pass | 182 | 3.2 | 0 | 0 | 1 |
| test_towns_whole (only=old_empire:1 to :4) | 94d2d137 | **FAIL** rc=1 | 324 | 3.4 | 0 | 0 | 2 |
| test_towns_whole (only=free_cities:1 to :4) | 94d2d137 | **FAIL** rc=1 | 357 | 3.3 | 0 | 0 | 2 |
| test_towns_whole (only=frontier_colonies:1 to :4) | 94d2d137 | **FAIL** rc=1 | 310 | 3.3 | 0 | 0 | 2 |

**test_towns_whole (only=old_empire:1 to :4)** @ 94d2d137 (rc=1, 324 s)
```
FAIL TW1 nothing askew, open or loose: 22 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults
test_towns_whole: FAIL (2)
```

**test_towns_whole (only=free_cities:1 to :4)** @ 94d2d137 (rc=1, 357 s)
```
FAIL TW1 nothing askew, open or loose: 95 faults
FAIL TW3 the wall ends at the water in a tower: 1 faults
FAIL TW5 nobody looks out of the town from the market: 1 faults
test_towns_whole: FAIL (3)
```

**test_towns_whole (only=frontier_colonies:1 to :4)** @ 94d2d137 (rc=1, 310 s)
```
FAIL TW1 nothing askew, open or loose: 13 faults
FAIL TW5 nobody looks out of the town from the market: 4 faults
test_towns_whole: FAIL (2)
```
