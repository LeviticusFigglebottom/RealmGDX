# Result 1225_060144_creatures-hill (complete, by GT6)
- branch: claude/prod-creatures-hill @ 084911f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

Taken by GT6 whole, 25 December 06:03 UTC.

**test_beast_places 84 of 84, test_place_bodies_walk green. test_place_bodies 82 of 84, both red rows are the new hill's:**
- **PB1 `fossil_bed`, "unknown key in_hill":** the row's new key in `bodies/cr.json` is read by `poi_body.gd:193`, but the test's own list does not have it: `KEYS`, `game/tests/wild/test_place_bodies.gd:29`. One word there.
- **PB13 `fossil_bed`, twenty seeds are not twenty places any more:** 11 of 190 pairs are one plan (2 allowed), most alike 0.94, on average 0.60. On 3f5a0048 it was 0 pairs, 0.74 and 0.38; on 6bb04a5d 0 pairs, 0.80 and 0.45; green on 76adddf5. By reading: the new earth round the rocks (`_lap`) covers much the same ground at every seed (its own spread is only a sine of `sd % 13`, a few decimetres), and the rocks' ranges were drawn in with it (`rr(9.2, 10.4)` to `rr(8.4, 9.4)`, `rr(3.0, 6.0)` to `rr(3.0, 5.0)`, and the like). The outline the test takes sees the earth like the stone. More spread in where the earth runs out (one end long, one short, by the seed) would tell them apart.

**test_place_bodies_stand `fossil_bed`: green, all of it.** The two acts that were out of reach on 3f5a0048 and 6bb04a5d ("Pay your respects", "Dig for grave goods") are done at their own things now.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 084911f3 | pass | 54 | 2.9 | 0 |
| test_place_bodies -- lane=cr | 084911f3 | **FAIL** rc=1 | 104 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 084911f3 | pass | 46 | 2.8 | 0 |
| test_place_bodies_stand | 084911f3 | pass | 181 | 4.6 | 0 |

**test_place_bodies -- lane=cr** @ 084911f3 (rc=1, 104 s)
```
FAIL PB1 fossil_bed: its row  [unknown key in_hill]
FAIL PB13 fossil_bed: twenty seeds are twenty places  [11 of 190 pairs are one plan; most alike 0.94, on average 0.60; house alike 0.54, yard alike 0.37, 8 heights]
```
