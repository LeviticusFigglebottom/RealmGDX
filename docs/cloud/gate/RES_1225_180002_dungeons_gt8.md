# Result 1225_180002_dungeons_gt8 (final, 18:21 UTC, by GT8)
- branch: claude/prod-key-words@5b306523; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_pure | **FAIL** | 1 | 764 | 0 | 0 |
| byhand_s1_site_12 | **FAIL** | 1 | 512 | 0 | 0 |
| test_door_in_a_fight | PASS | 0 | 169 | 0 | 1 |

**byhand_pure** (rc=1, 764 s)
```
PASS lines: 24
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
  [FAIL] PH7 6 locks: offered while shut, silent once open; 2 stairs back lead up and say so -- [["s1_site_6", "K01", "rises 0", "[@interact] Climb to the great shaft"]]
SUMMARY: 24/26 PASS, 2 FAIL
```

**byhand_s1_site_12** (rc=1, 512 s)
```
PASS lines: 24
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
  [FAIL] PH7 6 locks: offered while shut, silent once open; 2 stairs back lead up and say so -- [["s1_site_6", "K01", "rises 0", "[@interact] Climb to the great shaft"]]
SUMMARY: 24/25 PASS, 1 FAIL
```

**test_door_in_a_fight** (rc=0, 169 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**Taken by GT8, 18:02 UTC: byhand_pure (1), s1_site_12 (2), test_valley_site_dungeon_mount, test_s_site_dungeon_reach, test_door_in_a_fight, test_every_script_loads.** What is not named here is not mine.

**(2) FIRST ANSWER, 18:09 UTC: the tower is played to its end:** ``
- [PASS] PH7 7 doors locked with a key say truly where it lies -- { "on this level": 6, "above": 1 } []
- [PASS] PH7 planted: "somewhere below" at every door, as it was, is wrong -- 7 of 7

**(2) ended 24/25: the tower is green, one PH7 row is red:** the stair K01 of s1_site_6 rises 0 and yet says "Climb to the great shaft". The PH7 lines whole:
```
  [PASS] PH7 7 doors locked with a key say truly where it lies -- { "on this level": 6, "above": 1 } []
  [PASS] PH7 planted: "somewhere below" at every door, as it was, is wrong -- 7 of 7
  [FAIL] PH7 6 locks: offered while shut, silent once open; 2 stairs back lead up and say so -- [["s1_site_6", "K01", "rises 0", "[@interact] Climb to the great shaft"]]
```

**(1) so far, byhand_pure: PH1 red only by the known plate4; the PH7 lines whole:**
```
  [PASS] PH7 118 doors locked with a key say truly where it lies -- { "on this level": 107, "above": 11 } []
  [PASS] PH7 planted: "somewhere below" at every door, as it was, is wrong -- 118 of 118
  [FAIL] PH7 6 locks: offered while shut, silent once open; 2 stairs back lead up and say so -- [["s1_site_6", "K01", "rises 0", "[@interact] Climb to the great shaft"]]
```

**test_valley_site_dungeon_mount, test_s_site_dungeon_reach and test_every_script_loads are not run here:** c486b783 (1225_181852, GT10) replaces them before they began. test_door_in_a_fight 5 of 5 is green.

