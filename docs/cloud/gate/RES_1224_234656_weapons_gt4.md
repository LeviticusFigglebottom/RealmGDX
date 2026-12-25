# Result 1224_234656_weapons_gt4 (final)
- branch: claude/prod-weapons-throw; run on cf6ba5e1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_throwing on cf6ba5e1, 33 of 37. Both faults of ae00c249 are cured: no script error, and the feather stands where the throw comes down in every view (knife and javelin, within a few millimetres).** Left:
1. **Third person: a feather shows in still air at a mark within reach** (two rows, one of them the planted one): the lens' line passes the straw man and ends 19 m behind him (aim z -5.8), so the throw counts as "too far", though it strikes something after 0.2 s, 5.4 m before him. If the throw meets a body or wall on the way, there is no need for the feather; by the numbers, not tried.
2. The javelin in first person is sent off at 30.6 degrees; the row (its line says "31 degrees, not 45") allows a little less. A matter of the row's bound.
3. "REST he can take it up" is the tied horse, known (GT10, 1224_213831).

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_throwing | --fixed-fps 60 | RED (exit 1) | 111 | 3.5 | 0 | 371 | cf6ba5e1 |

test_throwing, the failing lines:
```
CHECK FAIL REST he can take it up life
CHECK FAIL FAR wpn.thrown.javelin, fp: sent off 31 degrees above his level look, not 45 30.6438012154892
CHECK FAIL FAR wpn.thrown.knife, tp: a mark within reach has no feather in still air { "drift": (0.0, 0.0, 0.0), "land": (31.52612, 4.56776, 13.46875), "aim": (32.20106, 3.0, -5.784086), "flight_s": 0.2, "short_m": 19.2646636962891, "vel": (0.831057, 3.649431, -23.70635), "from": (31.3756, 4.070391, 17.7625) }
CHECK FAIL FAR wpn.thrown.knife, tp, planted, by where the lens is as it leaves: a mark within reach has no feather in still air { "drift": (0.0, 0.0, 0.0), "land": (31.52586, 4.557434, 13.46875), "aim": (32.17544, 3.0, -5.019774), "flight_s": 0.2, "short_m": 18.4999313354492, "vel": (0.833212, 3.593096, -23.71488), "from": (31.375, 4.070391, 17.7625) }
```
