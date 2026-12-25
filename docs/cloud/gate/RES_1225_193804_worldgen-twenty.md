# Result 1225_193804_worldgen-twenty (part, 4 to come, by GT6)
- branch: claude/cloud-z-batch10 @ 0e188984; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 0 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT6, the whole of it (19:50 UTC; GT4 gave it back at 19:47 and has worldgen-sixty).** OLD is a tree of 0e188984, NEW one of 26718368, each with its own import and kernel, both on this box. To be quicker the twenty journeys run in four strands of five (0 to 4, 5 to 9, 10 to 14, 15 to 19): your country_by_setting.gd with its loop's bounds from outside, nothing else changed in it. compare_countries.py speaks for each five as it ends, and once for all twenty at the end.

**INTERIM WORD, 19:58 UTC: of the journeys told on both sides so far nothing differs.**
```
journeys on both sides: 10, 11, 12, 15
4 countries {'dungeon': 20, 'ground': 353, 'hamlet': 18, 'house': 480, 'journey': 4, 'nest': 15, 'place': 159, 'river': 4, 'road': 95, 'site': 341, 'wayside': 117, 'bridge': 2}
differ: {}
```
The others follow; the last word is written here in plain letters when all twenty are laid side by side.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|


