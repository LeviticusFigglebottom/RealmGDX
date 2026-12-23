# Result 1223_053618_one-trial_base (final, by GT6)
- branch: claude/one (feeder claude/cloud-z-one) @ ad69750d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly unless said
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leaks at exit: test_ws8b_valley_barrow, test_road_life_journey

The reds of 1223_053618_one-trial, each run on ad69750d alone (the one tree before the playtest line was joined).

| suite | verdict | s | SCRIPT ERROR |
|---|---|---|---|
| test_ws8b_valley_barrow | pass | 110 | 0 |
| test_wave7_dungeon_reliquary | **FAIL** rc=1 | 38 | 0 |
| test_dungeon_puzzles_integrated | **FAIL** rc=1 | 2 | 0 |
| test_db_boss_duels | **FAIL** rc=1 | 541 | 0 |
| test_road_life_journey | pass | 361 | 0 |

**test_wave7_dungeon_reliquary** (rc=1, 38 s)
```
  [FAIL] 4B. Slot 0 solo inspection routes exclusively to Slot 0 CaptionStrip & log (0 bleed to Slot 1) (c0=1 c1=0)
  [FAIL] 4C. Slot 1 solo frieze inspection routes exclusively to Slot 1 CaptionStrip & log (0 bleed to Slot 0) (c0=1 c1=1)
  [FAIL] 6D. Canonical SHA-256 WAVE7_DUNGEON_DIGEST computed cleanly
```

**test_dungeon_puzzles_integrated** (rc=1, 2 s)
```
  [FAIL] Acoustic bell frieze exposes full 4-glyph G-33 deaf-accessible visual sequence :: ["◎ IV", "△ III", "▽ I", "◇ II"]
  [FAIL] Correct first flagstone advances harmonic progress (1/4) with explicit G-33 visual glyph cue
  [FAIL] Wrong acoustic flagstone resets sequence to 0/4, emits warning rumble & G-33 visual reset cue :: { "ok": true, "slot_id": 0, "stone_id": "MID_CHIME", "matched": false, "reset_triggered": true, "visual_glyph": "◇ II", "visual_cue": "◇ II rings out of turn; the stones fall silent and the order starts again.", "sfx_cue": "spell_earth_cast", "progress_index": 0, "reset_count": 1, "solved": false, "newly_solved": false }
  [FAIL] Vault unlock emits deterministic Chronicle Discovery Record & 4-item relic treasure ledger :: pence=900
=== SUMMARY: 42 passed, 4 failed ===
```

**test_db_boss_duels** (rc=1, 541 s)
```
  [FAIL] DD1 whoever reads it beats every boss (25), by parry, by dodge and by guard -- ["barrow_king/dodge:fell boss 32%", "house_founder/guard:fell boss 4%", "grey_lady/dodge:fell boss 6%", "grey_lady/guard:fell boss 8%"]
```

