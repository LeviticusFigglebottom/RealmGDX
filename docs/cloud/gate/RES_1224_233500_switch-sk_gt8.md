# Result 1224_233500_switch-sk_gt8 (part, 25 to come, 01:22 UTC, by GT8)
- branch: claude/pc-country-on@4d04747b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_sk_acts_keys | PASS | 0 | 73 | 0 | 0 |
| test_sk_acts_rules | PASS | 0 | 35 | 0 | 1 |
| test_sk_balance | **FAIL** | 1 | 154 | 0 | 0 |
| test_sk_bars | PASS | 0 | 145 | 0 | 1 |

**test_sk_acts_keys** (rc=0, 73 s)
```
SK acts keys: 9/9 checks passed
```

**test_sk_acts_rules** (rc=0, 35 s)
```
SK acts rules: 12/12 checks passed
```

**test_sk_balance** (rc=1, 154 s)
```
FAIL BL4 three at once, and a day of fights, are the fighter's ground  [three: 13 s against 29 s, the casters' Will at the end -0.44 of the pool; a day: blood 38 against 31]
FAIL BL5 neither is better over the same fights  [blood lost a fight: fighters 26, casters 12; won 100% and 100%]
FAIL BL6 no school is always right and none is useless  [first at each: { "one": "stone", "mail": "tide", "bones": "flame", "three": "storm" }; too slow: ["storm one 20 s"]]
```

**test_sk_bars** (rc=0, 145 s)
```
```

**Taken by GT8 on claude/pc-country-on 4d04747b: test_sk_acts, test_sk_acts_keys, test_sk_acts_rules, test_sk_balance, test_sk_bars, test_sk_finesse, test_sk_grit, test_sk_lore, test_sk_lore_keys, test_sk_magic_bodies, test_sk_magic_bodies_keys, test_sk_magic_core, test_sk_magic_foes, test_sk_magic_foes_keys, test_sk_magic_law.** What is not named here is free.

test_sk_acts: not run here, GT3 has it on the same commit (1225_002007_actson).

**GT8 has this whole list, 00:31 UTC: also test_sk_magic_marks, test_sk_magic_places, test_sk_magic_rain, test_sk_magic_seat, test_sk_magic_town, test_sk_might, test_sk_might_keys, test_sk_points, test_sk_presence, test_sk_reach_player, test_sk_river, test_sk_river_keys, test_sk_trees_live, test_sk_wits.**

