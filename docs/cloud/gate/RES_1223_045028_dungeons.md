# Result 1223_045028_dungeons (final, by GT3)
- branch: claude/prod-bow-probe @ c4873b91; `boss_bow_bot.gd -- --only=last_shift,widows_light`, --fixed-fps 60, Linux headless, up to 3 other jobs beside.
- **last_shift: the right house now, and the plant holds: pinned he falls after 42 s (27 of 27 told); free after 44 s (27 of 27), he comes to 2.1 m and strikes the archer 11 times.**
- **widows_light still not measured, in both runs:** `Invalid access to property or key 'cell' on a base object of type 'Dictionary'` at boss_bow_bot.gd:105 in `_place` (from _phys:38). The slot does give widows_light, so its boss_rec() seems to be empty there (read from the line, not proven).

## without a plant
```
BOW     asked for last_shift, the slot gives last_shift
BOW last_shift: Old Bellows Who Works the Bellows in L0R06, seen from { "L0R05": [(8201.375, 1.5, 514.75), 18.3725547790527] }
BOW     asked for last_shift, the slot gives last_shift
BOW ROW last_shift from L0R05 (18.4 m): DEAD after 44 s, health 0 %, 27 shots, 27 told (last at 44 s), in sight 27 of 28 looks, engaged true, he went 18.1 m from his place, came within 3 m at 5 s, nearest 2.1 m, struck the archer 11 times, arrows ended { "HIM": 27 }
BOW     asked for widows_light, the slot gives widows_light
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
BOW done rows=1
```

## --plant=pinned
```
BOW     asked for last_shift, the slot gives last_shift
BOW last_shift: Old Bellows Who Works the Bellows in L0R06, seen from { "L0R05": [(8201.375, 1.5, 514.75), 18.3725547790527] }
BOW     asked for last_shift, the slot gives last_shift
BOW ROW last_shift from L0R05 (18.4 m): DEAD after 42 s, health 0 %, 27 shots, 27 told (last at 42 s), in sight 27 of 27 looks, engaged true, he went 0.0 m from his place, came within 3 m at -1 s, nearest 18.4 m, struck the archer 0 times, arrows ended { "HIM": 27 }
BOW     asked for widows_light, the slot gives widows_light
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
BOW done rows=1
```
