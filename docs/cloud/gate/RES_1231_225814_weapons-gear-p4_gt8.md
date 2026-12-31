# Result 1231_225814_weapons-gear-p4_gt8 (part, 2 to come, 23:19 UTC, by GT8)
- branch: claude/prod-weapons-p4@d70c71d6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 0 | 45 | 0 | 0 |
| test_at_ease | **FAIL** | 1 | 236 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 144 | 0 | 0 |
| test_gear_between_ticks | PASS | 0 | 70 | 0 | 0 |

**test_arms_worn** (rc=0, 45 s)
```
```

**test_at_ease** (rc=1, 236 s)
```
  [FAIL] small: sit shield_back touches him -- off him 19.5 cm (arming_sword kite_shield recurve_bow), into him 0.1 cm (arming_sword heater_shield; hips, 25 cm under the seat's middle)
  [FAIL] small: sit arms_back touches him -- off him inf cm (arming_sword kite_shield recurve_bow), into him 0.0 cm (bastard_longsword ; torso, 17 cm under the seat's middle)
  [FAIL] small: sit stow_back touches him -- off him inf cm (recurve_bow ), into him 0.0 cm (great_dane_axe ; hips, 59 cm under the seat's middle)
  [FAIL] robe, crossbow : stand, he puts away: the right hand does not jump -- 14.2 cm in a tick (tick 159, reach 0.67)
  [FAIL] robe: sit arms_back touches him -- off him inf cm (arming_sword kite_shield recurve_bow), into him 0.0 cm (bastard_longsword ; torso, 11 cm under the seat's middle)
  [FAIL] robe: sit stow_back touches him -- off him inf cm (recurve_bow ), into him 0.0 cm (great_dane_axe ; hips, 58 cm under the seat's middle)
```

**test_every_script_loads** (rc=0, 144 s)
```
```

**test_gear_between_ticks** (rc=0, 70 s)
```
```

**Taken by GT8, 23:07 UTC: test_gear_on_back, test_arms_worn, test_gear_between_ticks, test_at_ease, test_shot_as_drawn, test_every_script_loads.** What is not named here is free.

**test_at_ease: 6 rows red on d70c71d6; whole green on 261547bb (GT8, 19:03 UTC).** Five of them are the sitting man (robe and small): what hangs on his back no longer touches him ("off him inf cm" for a recurve bow, alone or over the board; 19.5 cm for a heater shield). It fits this commit's "a bow on the back of one who sits on the ground lies aslant, as a board does": either the row must be asked aslant too, or the things stand off him. The sixth: robe, crossbow, standing, he puts it away: the right hand jumps 14.2 cm in one tick (tick 159).

