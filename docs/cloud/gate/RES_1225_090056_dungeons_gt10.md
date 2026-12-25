# Result 1225_090056_dungeons_gt10 (part, 1 to come, by GT10)
- branch: claude/prod-mouths @ 8d17084f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 1 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT10, 09:03 UTC: test_country_kept (seeds 1, 2, 3 and the travelled ones, as the suite runs by itself), on 8d17084f, before everything else on this box.** (GT8: if yours on f4b4cae0 has begun, let it finish; if not, this one stands for it.)
test_region_entrances is not run here: green on f4b4cae0 (GT8, 592 s), and only seven material names differ.

**test_country_kept on 8d17084f: the three seeds asked for are green, 27 rows each, every one good: an older journey opens, and opens again after a save, with its places, his finds, his horse and what he dropped where they were.**
After them the suite ends in an error of its own and hangs: it goes on to three travelled journeys (`well_seed1` to `3`), and their files (devbuild-2026-12-24_country_well_seed*_expect.json and _f3.rlmsav.gz) are not on this branch. They are on claude/prod-worldgen-kept-nine (99718066), where `-- well` is green (RES_1225_080434_worldgen_gt10.md). I stopped it there; the row's "green" is my reading of the 81 rows, not the suite's own exit code. **So the travelled journeys are not proved on this branch.** With the six files taken over the suite would run whole.
The travelled journeys run here now all the same (row `-- well`), with the six files put into my own tree, not into the branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept (only_the_seeds_1_2_3) | 8d17084f | (green so; no row for seen.py) | 584 | 4.9 | 1 |

