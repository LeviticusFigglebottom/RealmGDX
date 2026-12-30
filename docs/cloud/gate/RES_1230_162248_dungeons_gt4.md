# Result 1230_162248_dungeons_gt4 (part, 16:44 UTC, 2 to come)
- branch: claude/prod-dungeons-r29; run on 9d4e9a2d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4, 16:23 UTC, all four points:** test_site_composer, test_site_puzzles_by_hand with REALM_PZ_PURE=1 only, preset_check on the five ids, test_last_procession.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_last_procession | - | PASS | 98 | 3.6 | 0 | - | 9d4e9a2d |
| test_site_puzzles_by_hand | - | RED (exit 1) | 1075 | 4.0 | 0 | - | 9d4e9a2d |

test_site_puzzles_by_hand, the failing lines:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 26/27 PASS, 1 FAIL
```

To come: test_site_composer, preset_check
