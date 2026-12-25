# Result 1225_090056_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-mouths @ 8d17084f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT10, 09:03 UTC: test_country_kept (seeds 1, 2, 3 and the travelled ones, as the suite runs by itself), on 8d17084f, before everything else on this box.** (GT8: if yours on f4b4cae0 has begun, let it finish; if not, this one stands for it.)
test_region_entrances is not run here: green on f4b4cae0 (GT8, 592 s), and only seven material names differ.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept | 8d17084f | **FAIL** rc=-15 | 584 | 4.9 | 1 |

**test_country_kept** @ 8d17084f (rc=-15, 584 s)
```
SCRIPT ERROR: Trying to assign value of type 'Nil' to a variable of type 'Dictionary'.
```
