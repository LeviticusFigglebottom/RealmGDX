# Result 1225_104637_worldgen_gt4 (final)
- branch: claude/prod-worldgen-shapes-ten; run on 65e82579; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

**test_hamlets_whole: one door of 310, and it is batch 9's own** (the same row to the letter on e6a20152c, GT6): seed 6, temperate, hamlet_2, the shepherd's fold at (231, 532) stands before the door of settlement_hamlet_2_b5. The new shapes neither make it nor mend it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 145 | 3.0 | 0 | - | 65e82579 |
| test_settlement_placement | - | PASS | 162 | 3.1 | 0 | - | 65e82579 |
| test_hamlets_whole | - | RED (exit 1) | 104 | 3.0 | 0 | - | 65e82579 |
| test_house_entries | --fixed-fps 60 | PASS | 171 | 3.4 | 0 | - | 65e82579 |
| test_settlement_doors | --fixed-fps 60 | PASS | 259 | 5.7 | 0 | - | 65e82579 |

test_hamlets_whole, the failing lines:
```
FAIL the audit finds no fault in any of them ["6 temperate hamlet_2: door hamlet_2: shepherd_fold at (231.0, 532.0) blocks the door of settlement_hamlet_2_b5"]
SUMMARY 1 FAILED
```
