# Result 1230_161035_worldgen_gt14 (complete, 16:43 UTC, by GT14)
- branch: claude/prod-worldgen-five @ a66afba48; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **3 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 1

GT14 has run the first two, as asked, and region_plan: **all three green.** Everything else is not mine (GT8 has a page).

test_seat_in_reach, every line, uncut:
```
PASS SR1 5 countries on paper have their seat where it should be
PASS SR1 (fault) rows that say nothing of rulers have no capital in them  [governor 2]
     old_empire 1: Fenothas, city of the clanfolk, 1724 m off, ruled by a realm; seat (64.0, 64.0); misses { "taken": 4324, "street": 433, "outline": 128, "relief": 4 }
     old_empire 2: Eviric, town of the clanfolk, 1765 m off, ruled by a realm; seat (36.0, 34.0); misses { "compound_temple_close": 1, "taken": 3198, "street": 180, "outline": 87 }
     frontier_colonies 1: Fenothas, town of the clanfolk, 1601 m off, ruled by a realm; seat (36.0, 34.0); misses { "compound_temple_close": 1, "taken": 2079, "street": 130, "outline": 20 }
     frontier_colonies 2: Eviric, village of the clanfolk, 1703 m off, ruled by a realm; seat (34.0, 36.0); misses { "taken": 9337, "street": 128, "acre": 102 }
     dark_age 1: Wilowyn, city of the hearthfolk, 3336 m off, ruled by a realm; seat (52.0, 56.0); misses { "street": 630, "taken": 2954, "row": 7, "outline": 113, "relief": 46 }
     dark_age 2: Elorthas, town of the hearthfolk, 1700 m off, ruled by a realm; seat (32.0, 34.0); misses { "taken": 3008, "street": 326, "outline": 118, "row": 3 }
PASS SR2 6 journeys have a place in reach from which a realm is ruled, and its seat stands
PASS SR3 number 4 says of none of its 14 places who rules it
SUMMARY test_seat_in_reach: PASS
```

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
| test_every_script_loads | a66afba4 | pass | 0 | 160 | 3090 | 0 | 0 | 2 |
| test_region_plan | a66afba4 | pass | 0 | 82 | 3186 | 0 | 1 | 2 |
| test_seat_in_reach | a66afba4 | pass | 0 | 482 | 3372 | 0 | 0 | 2 |
