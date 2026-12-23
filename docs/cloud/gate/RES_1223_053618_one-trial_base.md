# Result 1223_053618_one-trial_base (final, by GT6)
- branch: claude/one (feeder claude/cloud-z-one) @ ad69750d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_ws8b_valley_barrow

The reds of 1223_053618_one-trial, each run on ad69750d alone (the one tree before the playtest line was joined).

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_ws8b_valley_barrow | pass | 110 | 0 |
| test_wave7_dungeon_reliquary | **FAIL** rc=1 | 38 | 0 |

**test_wave7_dungeon_reliquary** (rc=1, 38 s)
```
  [FAIL] 4B. Slot 0 solo inspection routes exclusively to Slot 0 CaptionStrip & log (0 bleed to Slot 1) (c0=1 c1=0)
  [FAIL] 4C. Slot 1 solo frieze inspection routes exclusively to Slot 1 CaptionStrip & log (0 bleed to Slot 0) (c0=1 c1=1)
  [FAIL] 6D. Canonical SHA-256 WAVE7_DUNGEON_DIGEST computed cleanly
```

