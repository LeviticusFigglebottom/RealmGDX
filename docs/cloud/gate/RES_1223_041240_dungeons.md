# Result 1223_041240_dungeons (final, by GT3)
- branch: claude/prod-bow-probe @ 81b38113; `boss_bow_bot.gd`, --fixed-fps 60, Linux headless, 2 other jobs beside; both runs exit 0 (248 s and 167 s); imported first.
- **The plant does not do what the script says: pinned to his place the boss of last_shift must fall, but he lives 240 s with 100 % health; of 150 shots, all "in sight", 0 told.** Free, the same boss from the same place takes 27 of 64 and dies, but he came to 1.9 m of the archer. So the shots may simply not reach him where he stands (18.4 m off), and "in sight" does not show that (a guess).
- For the same reason borrowed_supper (150 shots in sight, 0 told, not engaged, 100 %) says nothing yet about whether she can be shot.
- **drowned_choir and widows_light were not measured:** two SCRIPT ERRORs, `Invalid access to property or key 'cell'` at boss_bow_bot.gd:97 in `_place` (from _phys:38), one for each; "rows=2" of 4.

## without a plant
```
BOW borrowed_supper: Briar the Green Lady in L0R04, seen from { "L0R00": [(8178.625, 3.5, 513.1875), 8.42823600769043] }
BOW ROW borrowed_supper from L0R00 (8.4 m): alive after 240 s, health 100 %, 150 shots, 0 told (last at 0 s), in sight 150 of 150 looks, engaged false, he went 2.7 m from his place, came within 3 m at -1 s, nearest 5.9 m, struck the archer 0 times
BOW last_shift: Old Bellows Who Works the Bellows in L0R06, seen from { "L0R05": [(8201.375, 1.5, 514.75), 18.3725547790527] }
BOW ROW last_shift from L0R05 (18.4 m): DEAD after 102 s, health 0 %, 64 shots, 27 told (last at 102 s), in sight 64 of 64 looks, engaged true, he went 22.1 m from his place, came within 3 m at 6 s, nearest 1.9 m, struck the archer 36 times
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
          at: _place (res://world/dungeons/tools/boss_bow_bot.gd:97)
              [0] _place (res://world/dungeons/tools/boss_bow_bot.gd:97)
              [1] _phys (res://world/dungeons/tools/boss_bow_bot.gd:38)
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
          at: _place (res://world/dungeons/tools/boss_bow_bot.gd:97)
              [0] _place (res://world/dungeons/tools/boss_bow_bot.gd:97)
              [1] _phys (res://world/dungeons/tools/boss_bow_bot.gd:38)
BOW done rows=2
```

## --only=last_shift --plant=pinned
```
BOW last_shift: Old Bellows Who Works the Bellows in L0R06, seen from { "L0R05": [(8201.375, 1.5, 514.75), 18.3725547790527] }
BOW ROW last_shift from L0R05 (18.4 m): alive after 240 s, health 100 %, 150 shots, 0 told (last at 0 s), in sight 150 of 150 looks, engaged false, he went 0.0 m from his place, came within 3 m at -1 s, nearest 18.4 m, struck the archer 0 times
BOW done rows=1
```
