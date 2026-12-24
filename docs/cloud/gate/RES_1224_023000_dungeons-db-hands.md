# Result 1224_023000_dungeons-db-hands (part, 19 to come, 02:47 UTC, by GT8)
- branch: claude/cloud-db-hands@065849e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| byhand_pure | 1 | 761 | 0 | 0 |
| near_things | 0 | 84 | 0 | 0 |

**byhand_pure** (rc=1, 761 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH1 2617 tangles, every one has a way on -- ["s12_site_2 pz2 star_dials: a way of 0 steps ends unsolved in "]
SUMMARY: 21/22 PASS, 1 FAIL
```

**near_things** (rc=0, 84 s)
```
SUMMARY: 6/6 PASS, 0 FAIL
```

byhand_pure with REALM_PZ_PURE=1, every other part by hand with REALM_PZ_QUICK=1 beside REALM_PZ_ONLY, a process each.

**byhand_pure PH1 is red (21 of 22):** "2617 tangles, every one has a way on -- s12_site_2 pz2 star_dials: a way of 0 steps ends unsolved". On d19d4c80, the PC's own commit, the same part is green on this box (21 of 21, RES_1223_194935), so it comes with DB's half or with next6: most likely the star_dials riddle of s12_site_2 counts as having nothing left to do while it is not solved. That last is a guess from the line, not traced. (byhand_s12_, which plays that place by keys, is still to come.)

