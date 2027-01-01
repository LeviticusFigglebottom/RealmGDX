# Result 0101_010501_t-chance-b-p4_gt3 (part, 1 to come, 07:26 UTC, by GT3)
- branch: claude/cloud-t-chance-p4 @ 1da52b0de; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_life_regard.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has this list, on 1da52b0de3.** Green: test_z_first_hour, test_delve_e2e, test_stairs_walked, test_vault_way_up, test_vault_crypt_walk. test_life_curfew green too. test_life_regard runs.

**test_defeat_frame: DF1b alone is red, and it is a row that goes by chance still:** the two worlds it compares are the same but for `PLYR/0/road_life`, where in one run he had heard somebody of the road (`met: c7001994:heard`) and in the other not. So whether a wayfarer comes within hearing in those frames decides the row. Green at GT3 on f20781d58c an hour before (the test as it was). **Green the second time here (test_defeat_frame.again).**
```
FAIL DF1b and the same save, section by section  [PLYR/0/road_life, PLYR/0/road_life, PLYR/0/road_life  PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro | PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro | PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro]
```

7 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_delve_e2e, test_life_curfew, test_z_first_hour

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_defeat_frame | **red** | 234 | 5.1 | 1 |
| test_defeat_frame.again | PASS | 223 | 5.1 | 1 |
| test_delve_e2e | PASS | 213 | 6.2 | 1 |
| test_life_curfew | PASS | 333 | 5.1 | 1 |
| test_stairs_walked | PASS | 325 | 6.7 | 1 |
| test_vault_crypt_walk | PASS | 89 | 5.4 | 1 |
| test_vault_way_up | PASS | 175 | 5.3 | 1 |
| test_z_first_hour | PASS | 168 | 5.0 | 1 |

test_defeat_frame:
```
FAIL DF1b and the same save, section by section  [PLYR/0/road_life, PLYR/0/road_life, PLYR/0/road_life  PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought":{},"did":[],"first":2875142,"fro | PLYR/0/road_life: {"dangers":[],"fled":{},"met":{},"schema_version":1} / {"dangers":[],"fled":{},"met":{"c7001994:heard":{"bought"
```
