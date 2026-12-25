# Result 1225_181852_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-key-words-b @ c486b783; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

**Taken by GT10, 18:20 UTC, whole, first on this box.** An import comes first.

**(1) PH7 is green, all its lines below; the one FAIL is the known PH1 plate4 of s3_site_12 (25 of 26).** test_every_script_loads: green.

**(2) test_valley_site_dungeon_mount and test_s_site_dungeon_reach: green. The whole request is done: nothing red but the known plate4.** (test_s_site_dungeon_reach was killed once for memory at 18:48 and ran again.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_site_puzzles_by_hand (PURE) | c486b783 | **FAIL** rc=1 | 620 | 4.2 | 0 |
| test_valley_site_dungeon_mount | c486b783 | pass | 347 | 6.4 | 0 |
| test_s_site_dungeon_reach | c486b783 | pass | 311 | 6.3 | 0 |
| test_every_script_loads | c486b783 | pass | 122 | 3.3 | 0 |

**test_site_puzzles_by_hand (PURE)** @ c486b783 (rc=1, 620 s)
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 25/26 PASS, 1 FAIL
```

test_site_puzzles_by_hand (PURE) @ c486b783, lines asked for:
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [PASS] PH7 118 doors locked with a key say truly where it lies -- { "on this level": 107, "above": 11 } []
  [PASS] PH7 planted: "somewhere below" at every door, as it was, is wrong -- 118 of 118
  [PASS] PH7 6 locks: offered while shut, silent once open; 1 stairs back lead up and say so -- []
SUMMARY: 25/26 PASS, 1 FAIL
```
