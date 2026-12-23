# Result 1223_142825_weapons-slopes7 (final)
- branch: claude/prod-slopes-keep @ f81463df; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0

**She does gallop; she is stopped by the smith's stock.** From (-17, 18) she comes up to 10.7 m/s, run-up 19.6 m, the lance down (down=1.00), and at (13.5, 16.1), 5.8 m before the man, she stands from one look to the next: `refusal=wall`, run 0.0. That is why the summary says "run-up 0.0 m".
At that spot the plan puts `["smith_stock", "smith_stock", Vector2(13.75, 15.5), 3, 120]` (game/world/grammar/valley_site_plan.gd:324). On batch 1 (5bd352fb) it is the same thing on the same place with **turn 1 instead of 3**: f9e5a757 turned it round, "its horseshoe board looks to the square". Turned, it reaches into the lane the test rides (z 16.1 to 16.6 there). **Probed (rays along x from 11.5, at 0.4, 0.9 and 1.4 m over the ground, on f81463df): a solid thing stands across the lane at x = 15.09**, 1.6 m before the place where she stops and 1.34 m east of the stock's own point; the body is the craft's (`VoxelDressing/CraftCollision_64_49`):

| z | 0.4 m | 0.9 m | 1.4 m |
|---|---|---|---|
| 15.5 | x 15.09 | x 15.09 | x 15.09 |
| 15.8 | free | free | free |
| 16.1 | x 15.09 | x 15.09 | x 15.09 |
| 16.4, 16.7 | free | free | free |
| 17.0 | free | free | x 15.03 |
| 17.3 | x 12.59 | x 12.59 | x 15.09 |

Upright posts with gaps, like the board: too narrow for a horse. The ground itself is even there (3.25 to 3.00 from x 8 to 19). Batch 1 was not probed. Either the stock goes half a metre north, or the test takes another lane.

The six red rows are the same as on batch 2 and batch 4; the three of the riding cuts are a matter of their own (she goes 1.7 to 1.95 m/s there).

The line of the charge and the first 25 of `T charge`:
```
    (charge: peak 10.9 m/s, run-up 0.0 m)
    T charge at(-15.8,16.6) him(28.38,-20.85) v=3.9 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-16.7,17.9) him(35.97,-3.20) v=3.9 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-16.8,18.5) him(29.28,21.36) v=0.5 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-16.5,18.8) him(11.67,34.02) v=1.6 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-15.5,19.0) him(3.49,34.88) v=2.7 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-14.0,19.1) him(0.80,33.55) v=3.9 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-11.7,18.9) him(-0.14,31.19) v=5.2 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-9.1,18.6) him(-0.39,28.55) v=6.4 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-6.3,18.4) him(-0.46,25.77) v=7.5 st=0 dir=right saddle=true side=right refusal= run=0.0 down=0.00 brace=0.00 fight={  }
    T charge at(-3.1,18.0) him(-0.49,22.57) v=8.5 st=0 dir=right saddle=true side=right refusal= run=2.9 down=0.00 brace=0.00 fight={  }
    T charge at(0.5,17.6) him(-0.50,18.96) v=9.5 st=0 dir=right saddle=true side=right refusal= run=6.5 down=0.00 brace=0.00 fight={  }
    T charge at(4.5,17.2) him(-0.51,14.90) v=10.1 st=0 dir=right saddle=true side=right refusal= run=10.6 down=0.44 brace=0.00 fight={  }
    T charge at(8.9,16.7) him(-0.51,10.48) v=10.7 st=0 dir=right saddle=true side=right refusal= run=15.0 down=1.00 brace=0.00 fight={  }
    T charge at(10.5,16.5) him(-0.51,8.89) v=10.5 st=0 dir=right saddle=true side=right refusal= run=16.6 down=1.00 brace=0.00 fight={  }
    T charge at(11.0,16.4) him(-0.51,8.37) v=10.4 st=0 dir=right saddle=true side=right refusal= run=17.1 down=1.00 brace=0.00 fight={  }
    T charge at(11.5,16.4) him(-0.51,7.86) v=10.3 st=0 dir=right saddle=true side=right refusal= run=17.6 down=1.00 brace=0.00 fight={  }
    T charge at(12.0,16.3) him(-0.51,7.34) v=10.2 st=0 dir=right saddle=true side=right refusal= run=18.1 down=1.00 brace=0.00 fight={  }
    T charge at(12.5,16.3) him(-0.51,6.83) v=10.2 st=0 dir=right saddle=true side=right refusal= run=18.6 down=1.00 brace=0.00 fight={  }
    T charge at(13.0,16.2) him(-0.51,6.33) v=10.1 st=0 dir=right saddle=true side=right refusal= run=19.1 down=1.00 brace=0.00 fight={  }
    T charge at(13.5,16.1) him(-0.51,5.83) v=10.0 st=0 dir=right saddle=true side=right refusal= run=19.6 down=1.00 brace=0.00 fight={  }
    T charge at(13.5,16.1) him(-0.51,5.83) v=0.0 st=0 dir=right saddle=true side=right refusal=wall run=0.0 down=0.94 brace=0.00 fight={  }
    T charge at(13.5,16.1) him(-0.51,5.83) v=0.0 st=0 dir=right saddle=true side=right refusal=wall run=0.0 down=0.86 brace=0.00 fight={  }
    T charge at(13.5,16.1) him(-0.51,5.83) v=0.0 st=0 dir=right saddle=true side=right refusal=wall run=0.0 down=0.78 brace=0.00 fight={  }
    T charge at(13.5,16.1) him(-0.51,5.83) v=0.0 st=0 dir=right saddle=true side=right refusal=wall run=0.0 down=0.69 brace=0.00 fight={  }
    T charge at(13.5,16.1) him(-0.51,5.83) v=0.0 st=0 dir=right saddle=true side=right refusal=wall run=0.0 down=0.61 brace=0.00 fight={  }
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_e2e | - | RED (exit 1) | 359 | 3.3 | 0 | 366 | f81463df |

test_n_water_e2e, the failing lines:
```
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- {  }
  [FAIL] SADDLE :: its point is in him when it strikes -- inf m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 38.7, "horse_stamina": 96.1 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.1, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.251, "speed_mps": 1.95, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 44.7, "horse_stamina": 96.3 } lance=0.0
N_WATER_E2E_SUMMARY: passed=54 failed=6
```
