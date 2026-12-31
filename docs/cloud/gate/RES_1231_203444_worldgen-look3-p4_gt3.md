# Result 1231_203444_worldgen-look3-p4_gt3 (FINAL, 20:39 UTC, by GT3)
- branch: claude/prod-worldgen-five-try21-p4 @ 214ee943b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**zz_dbg9.gd of the commit does not load:** region_plan.gd has no class name, so `RegionPlan` is unknown (line 16). `MY_COPY_zz_dbg9` is the same with `const RegionPlan := preload("res://world/region/region_plan.gd")` under `extends`; its output is the look.


**Every line, whole, of the runs that have ended:**

MY_COPY_zz_dbg9
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

N Elorthas (-800.0, -1480.0) ["Elorthas: the way to the gate at (-760.4, -1559.8) is straight (2.1 m aside at most, 90 m long)"]
  R road_44 junction_19 hamlet_4 (-743.4, -1719.7):262 (-744.6, -1713.2):259 (-746.3, -1704.3):256 (-748.4, -1693.7):252 (-750.4, -1682.1):247 (-752.0, -1670.2):242 (-752.9, -1658.7):238 (-752.7, -1647.4):232 (-751.7, -1635.6):226 (-750.4, -1623.6):220 (-749.1, -1611.5):214 (-748.5, -1599.5):209 (-749.1, -1587.7):206 (-750.7, -1576.1):204 (-751.5, -1573.1):204 (-751.9, -1571.7):204 (-752.4, -1570.2):204 (-753.2, -1568.9):205 (-754.0, -1567.5):205 (-755.8, -1564.8):206 (-760.4, -1559.7):210 (-764.4, -1554.7):213 (-767.6, -1549.8):215 (-770.1, -1544.6):217 (-772.2, -1539.6):218 (-774.1, -1534.6):219 (-776.1, -1530.0):220 (-777.9, -1525.7):222 (-780.0, -1521.7):224 (-781.7, -1517.5):225 (-783.5, -1513.2):226 (-784.9, -1508.3):228 (-786.1, -1503.3):229 (-787.2, -1497.9):230 (-788.7, -1493.4):231 (-791.2, -1489.6):234 (-793.8, -1486.9):236 (-796.4, -1484.1):239 (-800.0, -1480.0):243 
  R road_49 hamlet_4 junction_22 (-800.0, -1480.0):243 (-797.5, -1476.7):240 (-794.9, -1473.4):238 (-791.3, -1468.8):234 (-786.4, -1465.2):230 (-779.4, -1462.1):223 (-772.7, -1458.4):217 (-768.6, -1455.3):213 (-765.1, -1451.9):210 (-761.7, -1448.0):207 (-758.9, -1443.9):205 (-756.3, -1440.1):203 (-753.4, -1435.6):200 (-750.2, -1429.7):198 (-747.2, -1423.6):196 (-745.7, -1417.2):196 (-745.1, -1411.0):197 (-746.0, -1404.6):199 (-747.4, -1398.3):201 (-749.0, -1392.3):204 (-748.6, -1386.7):205 (-747.4, -1376.1):206 (-746.4, -1366.1):207 (-745.4, -1357.0):207 (-744.5, -1348.6):206 (-743.9, -1340.6):206 (-743.7, -1333.3):206 (-743.6, -1326.8):207 (-743.6, -1321.4):207 (-743.5, -1317.3):208 
```

zz_dbg9
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
          at: GDScript::reload (res://world/settlement/tools/zz_dbg9.gd:16)
ERROR: Failed to load script "res://world/settlement/tools/zz_dbg9.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

1 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_zz_dbg9 | PASS | 108 | 3.3 | 1 |
| zz_dbg9 | **red** | 2 | 0 | 2 |

zz_dbg9:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
```
