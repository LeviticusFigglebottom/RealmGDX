# Result 1225_030105_creatures (part, 3 to come, by GT6)
- branch: claude/prod-creatures-bodies @ 3f5a0048; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 03:08 UTC.

**test_beast_places, 81 of 83.**
- **BP2 `bone_pit`, new:** 2 corners of its walls stand outside the ground its row in `bodies/cr.json` keeps free; 0 at the six other bodies. The suite was wholly green on e49b5754. `bone_pit.gd` is unchanged since, but its row in `data/surfacing/bodies/cr.json` is not: `relief` 31 to 47 and `height` 7 to 13, with `half` still [8, 9]. By reading, the new relief lets the walls reach past the old plot; a little more `half`, or the wall drawn in, would do.
- **BP10, the known one, and better:** 706 and 562 points in the right colour, 0 wrong on the left and 28 on the right (79 in the run before).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 3f5a0048 | **FAIL** rc=1 | 74 | 2.9 | 0 |
| test_beast_lairs | 3f5a0048 | **FAIL** rc=1 | 44 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 3f5a0048 | pass | 66 | 2.8 | 0 |

**test_beast_places** @ 3f5a0048 (rc=1, 74 s)
```
  [FAIL] BP2 bone_pit its walls stand where the site keeps free (planted: one moved out is seen) -- 2 corners out
  [FAIL] BP10 the ground's own colour where it is known, each side its own (planted: without it the form is another) -- [706, 562, 0, 28]
BEAST PLACES: FAIL (81 passed, 2 failed)
```

**test_beast_lairs** @ 3f5a0048 (rc=1, 44 s)
```
FAIL BL4 wolf_den roused all at once; driven off they run, and are gone
FAIL BL4 monster_lair roused all at once; driven off they run, and are gone
FAIL BL7 monster_lair a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [6 live, young [0, 4]]
FAIL BL4 bone_pit roused all at once; driven off they run, and are gone
BEAST LAIRS: FAIL (17 passed, 4 failed)
```
