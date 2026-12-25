# Result 1225_163311_weapons-slopesG5b_gt5 (final, 16:44 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 16:38 UTC
- branch: claude/prod-living-waters @ a9a18fe6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_post_rail | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_river_fall | **red** (exit 1) | 195 | 3.8 | 0 | 0 |



### test_post_rail: failing lines
```
SCRIPT ERROR: Parse Error: There is already a variable named "ends" declared in this scope.
```

### test_river_fall: failing lines
```
FAIL O in Belorgard's upper channel 2507 places, 35 of them told another height: (-82.75, -244.25) told 16.20 drawn 16.31; (-81.25, -243.75) told 16.20 drawn 16.30; (-82.75, -239.75) told 15.59 drawn 15.69; (-81.25, -238.75) told 15.30 drawn 15.41; (-82.75, -238.25) told 15.30 drawn 15.45; (-83.25, -237.75) told 15.59 drawn 15.46; (-82.75, -237.75) told 15.30 drawn 15.42; (-79.75, -237.75) told 15.57 drawn 15.46; (-81.25, -237.25) told 15.05 drawn 15.16; (-79.25, -237.25) told 15.29 drawn 15.13; (-78.75, -237.25) told 14.61 drawn 14.86; (-82.75, -236.75) told 15.05 drawn 15.17
FAIL F 4 pages, 1 falls on them: 27 low faces across 382416 corners of water; at most 0.759 m down over one quad (30584 ms): 
FAIL O 101201 places in the river: the pager's height is the sheet's at all but 36 (worst 0.2500 m)
```

## Notes
- test_post_rail never ran: the script does not parse on a9a18fe6. test_post_rail.gd declares `ends` twice in one function, line 227 (`var ends: Array[Vector3]`) and line 250 (`var ends := 0`, used again at 298). No verdict on the rails; rename one of the two and ask again on the new sha.
- test_river_fall: the same three rows red as on 3f3a2b40, 8a9371fd and 4b859b79, now with places. (1) Row F's list of low faces is EMPTY because `said` is shared: the 'an edge at ...' lines of the bank check use up all 16 before `_bars(all, true)` at line 217, so `low` never fills. Set said = 0 before that call (or give it a counter of its own) to learn where the 27 are. (2) The O rows: every place logged is 'on a rapid', in x -83.25..-79.25, z -248.25..-237.25, and is 0.10 to 0.15 m off, both up and down, so just over that row's 0.1 m; the worst of all (0.25 m) is not among the places logged. The log's 16 lines: told/drawn 16.200/16.305 (-82.75,-244.25); 16.200/16.302 (-81.25,-243.75); 15.590/15.691 (-82.75,-239.75); 15.300/15.413 (-81.25,-238.75); 15.300/15.445 (-82.75,-238.25); 15.590/15.459 (-83.25,-237.75); 15.300/15.425 (-82.75,-237.75); 15.572/15.460 (-79.75,-237.75); then the fault pass 17.311/17.427 (-81.25,-248.25); 17.238/17.126 (-81.25,-247.75); 16.863/16.972 (-82.75,-247.25); 16.919/17.039 (-81.25,-247.25); 16.613/16.719 (-82.75,-246.25); 16.363/16.469 (-82.75,-245.25); 16.113/16.221 (-82.75,-244.25); 16.050/16.159 (-81.25,-243.75).
