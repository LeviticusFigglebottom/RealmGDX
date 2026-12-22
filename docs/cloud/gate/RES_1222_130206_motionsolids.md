# Result 1222_130206_motionsolids
- branch: claude/fix-prop-solids @ 8f4b437906eb70d74affca718043ef6ca0422981; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME
- your REQ_1222_141603_motionsolids2 (6deb8e23) is queued

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_m_battle_live | PASS | 134 | direct; FIGHT fixed |
| test_m_warband_live | PASS 40/40 | 80 | direct |
| test_walk_round_live | **FAIL 13/14** | 110 | CAMP struck |
| test_life_companions | **FAIL** LC4 | 208 | |
| data_tools | PASS 76/76 | 529 | mod_lint fixture fixed |

```
test_walk_round_live  [FAIL] CAMP struck -- 44 boxes left
test_life_companions  FAIL LC4 the party follows the player 46 m across town  [farthest 12.7 m]
```
- LC4 passed on cc0a5df6 (11/11) and fails again here: the companions stop ~13 m in, as on 5fa4af11.
- CAMP struck: the same 44 boxes as on prod-motion-roads d4070c4a; passed on cc0a5df6 (14/14). Both came back between cc0a5df6 and 8f4b4379.

- SCRIPT ERROR: 0; engine orphans: none reported
