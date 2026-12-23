# Result 1223_043128_dungeons (final, by GT3)
- branch: claude/prod-bow-probe @ 430a7699; `boss_bow_bot.gd`, --fixed-fps 60, Linux headless, up to 3 other jobs beside; both runs exit 0 (173 s and 177 s), no SCRIPT ERROR.
- **The plant holds now where a boss was found: pinned, borrowed_supper falls after 12 s (8 of 8 shots told), drowned_choir after 21 s (14 of 14).** Free they fall as well: 26 s each; the choir's comes to 1.6 m and strikes the archer 7 times, the supper's never comes nearer than 5.9 m and never strikes him.
- **last_shift and widows_light were NOT measured ("seen from { }", rows=2 of 4), and it seems the wrong house stood there:** both print "Reynard the Founder in L0R04". By your room probe (RES_1223_025915) L0R04 with the house_founder is house_that_counts; last_shift has the forge_thrall in L0R06, widows_light the smuggler_queen in L0R07. In 1223_041240 last_shift was still Old Bellows in L0R06. What puts the Founder there I have not looked for.

## without a plant
```
BOW borrowed_supper: Briar the Green Lady in L0R04, seen from { "L0R00": [(8178.625, 3.5, 513.1875), 8.42823600769043] }
BOW ROW borrowed_supper from L0R00 (8.4 m): DEAD after 26 s, health 0 %, 17 shots, 8 told (last at 26 s), in sight 17 of 17 looks, engaged true, he went 2.7 m from his place, came within 3 m at -1 s, nearest 5.9 m, struck the archer 0 times, arrows ended { "HIM": 8, "9 m from the archer": 9 }
BOW last_shift: Reynard the Founder in L0R04, seen from {  }
BOW drowned_choir: Mother Grissel the Long-Lived in L0R08, seen from { "L0R05": [(8178.125, 1.5, 506.875), 18.6957550048828] }
BOW ROW drowned_choir from L0R05 (18.7 m): DEAD after 26 s, health 0 %, 14 shots, 14 told (last at 26 s), in sight 14 of 17 looks, engaged true, he went 18.0 m from his place, came within 3 m at 7 s, nearest 1.6 m, struck the archer 7 times, arrows ended { "HIM": 14 }
BOW widows_light: Reynard the Founder in L0R04, seen from {  }
BOW done rows=2
```

## --plant=pinned
```
BOW borrowed_supper: Briar the Green Lady in L0R04, seen from { "L0R00": [(8178.625, 3.5, 513.1875), 8.42823600769043] }
BOW ROW borrowed_supper from L0R00 (8.4 m): DEAD after 12 s, health 0 %, 8 shots, 8 told (last at 12 s), in sight 8 of 8 looks, engaged true, he went 0.0 m from his place, came within 3 m at -1 s, nearest 8.4 m, struck the archer 0 times, arrows ended { "HIM": 8 }
BOW last_shift: Reynard the Founder in L0R04, seen from {  }
BOW drowned_choir: Mother Grissel the Long-Lived in L0R08, seen from { "L0R05": [(8178.125, 1.5, 506.875), 18.6957550048828] }
BOW ROW drowned_choir from L0R05 (18.7 m): DEAD after 21 s, health 0 %, 14 shots, 14 told (last at 21 s), in sight 14 of 14 looks, engaged true, he went 0.0 m from his place, came within 3 m at -1 s, nearest 18.7 m, struck the archer 0 times, arrows ended { "HIM": 14 }
BOW widows_light: Reynard the Founder in L0R04, seen from {  }
BOW done rows=2
```
