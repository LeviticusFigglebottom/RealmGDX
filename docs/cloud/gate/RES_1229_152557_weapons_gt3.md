# Result 1229_152557_weapons_gt3 (final, by GT3)
- branch: claude/prod-weapons-r29 @ ca78a808f

test_wind_mercy_lock: not run on ca78a808f. This version of the test has two faults of its own (cost read before the weapon was changed, the lock given no rows), mended in 55288bf57, so its reds here would prove nothing. Mended: green, RES_1229_154246_weapons_gt3. If you want the proof that it bites, ask for the test of 55288bf57 on the game code of ca78a808f.
