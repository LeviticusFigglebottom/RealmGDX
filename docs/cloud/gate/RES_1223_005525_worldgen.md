# Result 1223_005525_worldgen (part, 01:11 UTC)
- branch: claude/prod-worldgen2 @ 6ea82415; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 2 pass, 1 red; SCRIPT ERROR 0; leaks at exit: none

The six measurements, one after the other, one user folder for all (4 cores; the shells may use 13.4 GB of 15; at most two other test jobs beside):
```
user folder files before run 1: 0
               total        used        free      shared  buff/cache   available
Mem:           16087         597       15130          16         631       15489
4
```

test_ways_ridden, the lines asked for (9 leading blanks, the gates line, the sums and any FAIL):
```
set=2: 1 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (11 gates gone through)
         gate: a slope of 0.33 in a metre at (522.0, -197.2), hearthfolk village hamlet_3 [near: ]
FAIL gate: 1 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 1 places in all
SUMMARY 1 FAILED
set=4: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
set=5: 0 lines with 9 leading blanks
ok   a gate stood clear for the planted beams (5 gates gone through)
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 5: 0 places in all
SUMMARY PASS
set=6: 0 lines with 9 leading blanks
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_ways_ridden:set=2 | **FAIL** (exit 1) | 308 | 2.9 |  |
| test_ways_ridden:set=4 | PASS | 321 | 2.4 |  |
| test_ways_ridden:set=5 | PASS | 317 | 2.7 |  |

```
test_ways_ridden:set=2
  FAIL gate: 1 places a cart would stop at
```

To come: six_measurements, test_ways_ridden:set=6
