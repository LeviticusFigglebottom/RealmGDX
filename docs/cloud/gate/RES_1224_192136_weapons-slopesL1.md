# Result 1224_192136_weapons-slopesL1 (complete, by GT10)
- branch: claude/prod-slopes-leap @ 6237cb4b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 19:22 UTC, all three suites.** The box is new: the extensions are still building, the first suite begins in about ten minutes.

**test_out_of_the_water, one row red, OW7, and it is not this commit's own:** QA's place 7 holds a man of 45 kg at (-84.37, -3.73, 16.6), no floor within 1.7 m. That is the known fault of the prod-worldgen-home line, the same spot to the centimetre as on 50d05687 (1224_015438), in 1224_180226_worldgen and in 1224_174545_look; the trunk b7919ac0 is green there. claude/prod-slopes-water 3894df29 is green too and is not in this branch. So 6237cb4b's change does not mend it. By comparison with those files; not run again on the parent 050396cf2. Every other row is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 6237cb4b | pass | 121 | 2.2 | 0 |
| test_out_of_the_water | 6237cb4b | **FAIL** rc=1 | 991 | 3.2 | 0 |
| test_home_land | 6237cb4b | pass | 1022 | 3.8 | 0 |

**test_out_of_the_water** @ 6237cb4b (rc=1, 991 s)
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-97, 2), 45 kg: held, at (-84.37, -3.73, 16.6); at ten seconds (-84.37, -3.68, 16.57): no floor within 1.7 m
OUT OF THE WATER: 1 FAILED
```
