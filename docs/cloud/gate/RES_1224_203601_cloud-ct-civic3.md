# Result 1224_203601_cloud-ct-civic3 (part, 23:33 UTC, 4 to come)
- branch: claude/cloud-ct-civic; run on 7ee2f67e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_town_towns_journey | - | RED (exit -15) | 440 | 4.0 | 0 | - | 7ee2f67e |
| test_town_city_walk | - | RED (exit -15) | 232 | 3.9 | 0 | - | 7ee2f67e |

test_town_towns_journey, the failing lines:
```
ValleyWorld arrival: a plant stands at (-364.86, 1.35, 418.16); set down beside it at (-365.23, 1.31, 418.81)
ValleyWorld arrival: a plant stands at (-364.95, 1.35, 418.09); set down beside it at (-365.33, 1.31, 418.74)
ValleyWorld arrival: a plant stands at (-365.05, 1.35, 418.02); set down beside it at (-365.42, 1.31, 418.67)
ValleyWorld arrival: a plant stands at (-365.14, 1.35, 417.95); set down beside it at (-365.52, 1.31, 418.60)
ValleyWorld arrival: a plant stands at (-365.24, 1.35, 417.89); set down beside it at (-365.61, 1.31, 418.53)
ValleyWorld arrival: a plant stands at (-365.33, 1.35, 417.82); set down beside it at (-365.71, 1.31, 418.47)
ValleyWorld arrival: a plant stands at (-365.43, 1.35, 417.75); set down beside it at (-365.80, 1.31, 418.40)
ValleyWorld arrival: a plant stands at (-365.52, 1.35, 417.68); set down beside it at (-365.52, 1.31, 418.43)
ValleyWorld arrival: a plant stands at (-365.62, 1.35, 417.61); set down beside it at (-365.62, 1.31, 418.36)
ValleyWorld arrival: a plant stands at (-365.71, 1.35, 417.55); set down beside it at (-365.71, 1.31, 418.30)
PASS TTbA arriving in Quenarbrook (city, forgefolk) shows 1 notices  [["From up here you can see far across the valley."]]
PASS TTbB the square of Quenarbrook: at most 1 things answer the key at one spot; 9 prompts across it  [["[@interact] Trade with Magdis Tinbeard", "[@interact] Talk to Agnra Orebeard", "[@interact] Talk to Ulma Flintcutter", "[@interact] Trade with Iskgrun Tinbeard", "[@interact] Talk to Brakdar Ash
```

test_town_city_walk, the failing lines:
```
ValleyWorld arrival: a plant stands at (-278.74, 18.07, 174.97); set down beside it at (-278.36, 18.12, 175.62)
ValleyWorld arrival: a plant stands at (-278.84, 18.06, 175.03); set down beside it at (-278.19, 18.12, 175.40)
ValleyWorld arrival: a plant stands at (-341.59, 10.32, 210.28); set down beside it at (-340.84, 10.31, 210.28)
ValleyWorld arrival: a plant stands at (-341.69, 10.32, 210.34); set down beside it at (-340.94, 10.31, 210.34)
ValleyWorld arrival: a plant stands at (-341.79, 10.31, 210.40); set down beside it at (-341.04, 10.30, 210.40)
ValleyWorld arrival: a plant stands at (-341.89, 10.30, 210.45); set down beside it at (-341.14, 10.30, 210.45)
ValleyWorld arrival: a plant stands at (-341.99, 10.30, 210.51); set down beside it at (-341.24, 10.29, 210.51)
ValleyWorld arrival: a plant stands at (-342.10, 10.29, 210.57); set down beside it at (-341.72, 10.26, 211.22)
ValleyWorld arrival: a plant stands at (-342.20, 10.28, 210.62); set down beside it at (-341.82, 10.26, 211.27)
ValleyWorld arrival: a plant stands at (-342.30, 10.27, 210.68); set down beside it at (-341.92, 10.25, 211.33)
PASS CW2 a bed at the city's inn: slept from 15.0 h to 7.0 h  [ / [@interact] Take a room at The Weary Boot]
   7.50 h The Weary Boot (inn)
```

To come: test_town_every_house, test_town_joins_a, test_town_joins_b, test_town_three_days
