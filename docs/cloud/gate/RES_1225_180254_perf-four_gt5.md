# Result 1225_180254_perf-four_gt5 (partial, 19:00 UTC, by GT5; 1 of 2)
- taken by GT5, 2026-12-25 18:18 UTC, whole; after perf-laps, nothing beside it
- claude/prod-perf-four @ 033e3bf6; claude/prod-perf-orphans @ 9a202aef; Godot 4.8-beta5 Linux headless (no GPU)

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| A_four_worlds | exit 0 | 390 | 0.0 | 0 | 9 |

Still to come: B_valley_closed_early

### A_four_worlds: 17 lines
```
exit code 0
AT TITLE objects 17903, nodes 2108, resources 3973, memory 1671 MB
ORPHANS title: 0 nodes in 0 kinds, 0 of them 3D instances
AT TITLE objects 23098, nodes 2108, resources 3973, memory 1680 MB
ORPHANS title: 0 nodes in 0 kinds, 0 of them 3D instances
AGAIN { "ok": true, "detail": "Continue -> Living Valley, stood 8.0 s; chronicle hash same as saved: yes" }
AT TITLE objects 28270, nodes 2108, resources 3973, memory 1689 MB
ORPHANS title: 0 nodes in 0 kinds, 0 of them 3D instances
AGAIN { "ok": true, "detail": "Continue -> Living Valley, stood 8.0 s; chronicle hash same as saved: yes" }
AT TITLE objects 33441, nodes 2108, resources 3973, memory 1698 MB
ORPHANS title: 0 nodes in 0 kinds, 0 of them 3D instances
ORPHANS probe: 0 nodes in 0 kinds, 0 of them 3D instances
ORPHANS exiting: 2106 nodes in 0 kinds, 0 of them 3D instances
script errors in the log: 0
WARNING: 5656 ObjectDB instances were leaked at exit (run with `--verbose` for details).
--- Leaked instance, sorted: 5656 in all
   5656 Leaked instance: RefCounted - Reference count: 0
```
