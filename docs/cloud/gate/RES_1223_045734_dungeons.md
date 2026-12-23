# Result 1223_045734_dungeons (final, by GT3)
- branch: claude/prod-bow-probe @ c4873b91; `boss_bow_bot.gd -- --only=widows_light`, --fixed-fps 60, Linux headless, up to 3 other jobs beside.
- **Alone, widows_light (Ysolde the Lantern, L0R07) is measured from L0R06, 8.7 m: free she falls after 19 s (13 of 13 told), comes to 1.6 m and strikes the archer 8 times; pinned after 20 s (13 of 13).**
- **The two farther places, L0R03 (18.9 m) and L0R00 (39.7 m), are not measured:** once she is dead, `_place` breaks off with a SCRIPT ERROR each (`'cell'` of an empty Dictionary, boss_bow_bot.gd:105), in both runs. So it is the second visit after a death that finds no boss, as with widows_light behind last_shift in 1223_045028.

## without a plant
```
BOW     asked for widows_light, the slot gives widows_light
BOW widows_light: Ysolde the Lantern in L0R07, seen from { "L0R06": [(8208.625, 1.5, 498.625), 8.69491577148438], "L0R03": [(8193.875, 1.5, 507.625), 18.8582286834717], "L0R00": [(8173.062, 2.5, 508.875), 39.7203598022461] }
BOW     asked for widows_light, the slot gives widows_light
BOW ROW widows_light from L0R06 (8.7 m): DEAD after 19 s, health 0 %, 13 shots, 13 told (last at 19 s), in sight 13 of 13 looks, engaged true, he went 8.3 m from his place, came within 3 m at 2 s, nearest 1.6 m, struck the archer 8 times, arrows ended { "HIM": 13 }
BOW     asked for widows_light, the slot gives widows_light
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
BOW     asked for widows_light, the slot gives widows_light
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
BOW done rows=3
```

## --plant=pinned
```
BOW     asked for widows_light, the slot gives widows_light
BOW widows_light: Ysolde the Lantern in L0R07, seen from { "L0R06": [(8208.625, 1.5, 498.625), 8.69491577148438], "L0R03": [(8193.875, 1.5, 507.625), 18.8582286834717], "L0R00": [(8173.062, 2.5, 508.875), 39.7203598022461] }
BOW     asked for widows_light, the slot gives widows_light
BOW ROW widows_light from L0R06 (8.7 m): DEAD after 20 s, health 0 %, 13 shots, 13 told (last at 20 s), in sight 13 of 13 looks, engaged true, he went 0.0 m from his place, came within 3 m at -1 s, nearest 8.7 m, struck the archer 1 times, arrows ended { "HIM": 13 }
BOW     asked for widows_light, the slot gives widows_light
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
BOW     asked for widows_light, the slot gives widows_light
SCRIPT ERROR: Invalid access to property or key 'cell' on a base object of type 'Dictionary'.
BOW done rows=3
```
