# Result 1224_215139_country-map_gt8 (part, 6 to come, 21:56 UTC, by GT8)
- branch: claude/prod-ui-country-map@1a506f24; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_compass_goal | 1 | 160 | 0 | 1 |

**test_compass_goal** (rc=1, 160 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has [{ "bearing": -0.38831871817247, "kind": "wild", "sign": "L2 8,15 8,6|P 2,2 14,2 14,7 2,7", "state": "heard" }]
TEST compass_goal FAIL (37 checks, 1 failed)
(tail)
      CG13, CG15: not judged without a window (gdrun.sh -w)
CHECK ok   CG16: 30 to 40 cm over a head at 1.15 m and one at 2.05 m; Ser Aldric stands 1.73 m [0.35, 0.35]
CHECK ok   CG17: E is Ser Aldric's while the step asks for him; the plain rule alone gives his neighbour ["comp:ask:x", "combat:duelist_ser_aldric", "comp:ask:x"]
CHECK ok   CG18: nothing followed: the mark leads to the story's lead, and to nothing without one [0.0, 115.98632561147, true]
CHECK ok   CG14: 21 words for a side of the sky, all true []
TEST compass_goal FAIL (37 checks, 1 failed)
WARNING: 371 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 21:52 UTC: test_map_country, test_map_truth, test_map_wide, test_map_old_save, test_compass_goal.** What is not named here is not mine.
**And taken by GT8, 21:56 UTC: test_controls_remap_page, test_text_fit_largest.**

