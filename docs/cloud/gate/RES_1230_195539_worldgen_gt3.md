# Result 1230_195539_worldgen_gt3 (final, 20:06 UTC, by GT3)
- branch: claude/prod-worldgen-five-try11 @ 9e2ae93ed; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**9e2ae93ed5 loads as far as the plans need it; test_every_script_loads follows. Mine:** the plans, test_every_script_loads, test_quarter_things.

**zz_plan_dump: 2 plans, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_195539.tar.gz`. The lines with "  D ", "  A ", DUMP and TIME, uncut:

```
  A prop hamlet_4: beehive_garden at (-504.0, 1288.5) stands loose, 8.5 m from settlement_hamlet_4_b113
  A prop hamlet_4: washing_line at (-345.2, 1536.0) stands loose, 8.9 m from settlement_hamlet_4_b108
  A prop hamlet_4: garden at (-323.2, 1498.5) stands loose, 3.7 m from settlement_hamlet_4_b104
  A prop hamlet_4: garden at (-318.4, 1497.0) stands loose, 8.5 m from settlement_hamlet_4_b104
  A prop hamlet_4: beehive_garden at (-322.9, 1509.5) stands loose, 3.7 m from settlement_hamlet_4_b107
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 117 houses, 10 quarters, ruled by realm, river 102 m, water 999 m, walls 95, wealth 3
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 62 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
TIME 81795 ms
```

**1230_200256 (508504155c) takes the place of the second round of plans and of the load check;** they run there, and test_quarter_things with them. Free here: test_towns_on_river, test_seat_in_reach, test_town_inn_bed (test_towns_whole goes on in 1230_200256).

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| zz_plan_dump.part0 | PASS | 124 | 3.2 | 2 |
