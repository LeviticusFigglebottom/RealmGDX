# RES 1225_193803_worldgen-sixty_gt7
- **FINAL**, GT7, 2026-12-25 20:47 UTC. claude/cloud-z-batch10 26718368 against 0e1889845. **Taken by GT7 whole, 19:48 UTC, before everything else on this box.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**60 countries, nothing differs. 0 SCRIPT ERROR in either run.** OLD = a tree of 0e1889845, NEW = a tree of 2671836802, each with its own import and its own kernel, both on this box at once; both runs ended with "BEHIND: done" (182 s old, 139 s new). The whole output of compare_countries.py:

```
60 countries {'bridge': 53, 'dungeon': 360, 'ground': 5040, 'hamlet': 240, 'house': 1761, 'nest': 220, 'place': 2325, 'river': 60, 'road': 1272, 'site': 2770, 'wayside': 1384}
differ: {}
```

md5: old60.json d081a407008de85a67aa3e680ef2db4b, new60.json d081a407008de85a67aa3e680ef2db4b.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| country_by_seed -- old60 | 0e1889845 | pass | 224 | 2.8 | 0 |
| country_by_seed -- new60 | 267183680 | pass | 216 | 3.1 | 0 |
