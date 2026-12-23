# Result 1223_113208_people-batch3b (part, 2 to come, by GT6)
- branch: claude/pc-one-batch3 @ 31a91c20; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **8 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_readers | 31a91c20 | pass | 82 | 3.0 | 0 |
| test_region_pages | 31a91c20 | pass | 565 | 3.4 | 0 |
| test_region_far | 31a91c20 | pass | 354 | 4.8 | 0 |
| test_region_callers | 31a91c20 | pass | 95 | 2.8 | 0 |
| test_region_plan | 31a91c20 | pass | 72 | 2.0 | 0 |
| test_region_sites | 31a91c20 | pass | 197 | 3.0 | 0 |
| test_region_safety | 31a91c20 | pass | 483 | 4.4 | 0 |
| test_house_room | 31a91c20 | pass | 580 | 2.0 | 0 |
| test_out_of_the_water | 31a91c20 | **FAIL** rc=5 | 1060 | 3.2 | 0 |

**test_out_of_the_water** @ 31a91c20 (rc=5, 1060 s)
```
  [FAIL] OW7 :: QA's place 7, from (-76, 22) toward (-54, 43), 45 kg: held, at (-69.54, -4.27, 28.56); at ten seconds (-69.54, -4.27, 28.56): the edge lies 0.60 over the water, within his reach and yet refused
  [FAIL] OW6 :: in cloth he comes to stand dry on a low ledge and no further at 1 places, 0 at most
  [FAIL] OW5 :: in plate at 5, 4 at most
  [FAIL] OW6 :: in plate at 1, 0 at most
  [FAIL] OW2 :: 54 places in plate, 1 hold him, the longest 60.0 s, 40 leaps
OUT OF THE WATER: 5 FAILED
```
