# Result 1231_222030_quests-jj_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-p4 @ 7d644c98; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT9, 22:21 UTC: test_orientation_live, test_wagon_and_boy, test_wild_scenic_stand, test_free_goal.** What is not named here is free.

**test_wild_scenic_stand is an old red, not this lane's:** 74 of 93 here; it was red on 6cde8006 (twice), 86ae5988 and e7710a3f with the same pattern, each time at other places (RES_1229_222413_lead-core_gt10). He rides up, "Dismount at ..." stands there and he does not get down once; the places after it are then met from the saddle, which makes most of the other rows red.

**test_free_goal GL0, six rows: new, this lane's, and a player meets it.** Green on fd14ed76 (GT5). Whoever chooses the open world is no longer "skipped" but WAITING (`choose("skip")` calls `wait_for_him`, orientation_line.gd:528). `ValleyHamlets.guided` (valley_hamlets.gd:328) knows only finished, active or offered; for a waiting line it falls through to `played_min() < 60` and says "guided". So for his first hour the villages' own words and their point on the compass are silent ("" in the rows), and he reads the general "Find work in town" line instead. Read from the code, not run with a cure. To try: `guided` returns false for a line that waits for him, beside `is_finished`. Whoever else asks `is_finished` to know "he goes his own way" is worth the same look.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_live | 7d644c98 | pass | 233 | 5.2 | 0 |
| test_wagon_and_boy | 7d644c98 | pass | 140 | 5.0 | 0 |
| test_wild_scenic_stand | 7d644c98 | **FAIL** rc=1 | 1264 | 5.9 | 0 |
| test_free_goal | 7d644c98 | **FAIL** rc=6 | 203 | 5.8 | 0 |

**test_wild_scenic_stand** @ 7d644c98 (rc=1, 1264 s)
```
FAIL ST3 answering_hollow in the saddle  [up true, rode to 1.5 m, down false, '[@interact] Dismount at the hollow that answers']
FAIL ST4 answering_hollow by night  [23:00, 2.9 m short, '[@interact] Rein in at the hollow that answers', 0 lights]
FAIL ST2 letter_trees on foot by day  [seen from 45 m false, 3.0 m short, '[@interact] Rein in at the trees with letters on' | It comes back in your voice, only it sounds pleased to see you. (Clear head: your breath comes back faster today, and your horse's.)]
FAIL ST4 letter_trees by night  [23:00, 3.0 m short, '[@interact] Rein in at the trees with letters on', 0 lights]
FAIL ST2 petal_weir on foot by day  [seen from 45 m true, 2.8 m short, '[@interact] Rein in at the weir of petals' | It comes back in your voice, only it sounds pleased to see you. (Clear head: your breath comes back faster today, and your horse's.)]
FAIL ST3 petal_weir in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 petal_weir after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996 }", "used": "[\"sc:answering_hollow|call\", \"sc:bell_field|ring\", \"sc:chamois_stair|sit\", \"wc:sc:bell_field:950_66|reveal\", \"wc:sc:chamois_stair:953_-228|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"light_feet\": 1996 }", "used": "[]", "place": "{  }" }]
FAIL ST3 dew_mirror in the saddle  [up true, rode to 1.1 m, down false, '[@interact] Dismount at the mirror pond']
FAIL ST4 dew_mirror by night  [23:00, 2.9 m short, '[@interact] Rein in at the mirror pond', 0 lights]
FAIL ST2 down_moon on foot by day  [seen from 45 m true, 2.9 m short, '[@interact] Rein in at the moon on the down' | It tastes of grass and nothing at all. You have a wet nose, and so do they.]
FAIL ST3 down_moon in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 down_moon after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"fey_luck\": 1998, \"light_feet\": 1996 }", "used": "[\"sc:dew_mirror|drink\", \"sc:long_table|eat\", \"wc:sc:long_table:-569_455|reveal\", \"wc:sc:petal_weir:-705_513|reveal\"]", "place": "{  }" } | { "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"clear_head\": 1998, \"fey_luck\": 1998, \"light_feet\": 1996 }", "used": "[]", "place": "{  }" }]
FAIL ST3 hour_graves in the saddle  [up true, rode to 1.8 m, down false, '[@interact] Stand where the shadow lies']
FAIL ST3 sky_drum in the saddle  [up true, rode to 1.3 m, down false, '[@interact] Dismount at the drum left out for the thunder']
FAIL ST4 sky_drum by night  [23:00, 2.9 m short, '[@interact] Rein in at the drum left out for the thunder', 0 lights]
FAIL ST2 scarecrow_wedding on foot by day  [seen from 45 m true, 2.9 m short, '[@interact] Rein in at the scarecrows' wedding' | One drop falls on it, out of nothing at all. You go over what it might have meant all the rest of the day. (Storm sense: your breath comes back faster today, and your horse's.)]
FAIL ST3 scarecrow_wedding in the saddle  [up false, rode to 2.8 m, down true, '']
FAIL ST5 scarecrow_wedding after a load it stands as it was left  [{ "pack": "{  }", "purse": 130, "hp": 100, "boons": "{ \"ancestors_nod\": 2002, \"clear_head\": 1998, \"fey_luck\": 1998, \"glass_chime\": 2001, \"light_feet\": 1996, \"patience\": 2002, \"quiet_dead\": 2003, \"safe_passage\": 2003, \"storm_sense\": 2005, \"warm_bones\": 2001 }", "used": "[\"sc:acorn_bank|deposit\", \"sc:echo_saw|stop\", \"sc:horse_poles|tie\", \"sc:hour_graves|wait\", \"sc:kings_picnic|eat\", \"sc:rose_window|stand\", \"sc:sky_drum|question\", \"sc:tuning_field|play\", \"wc:sc:acorn_bank:-941_160|reveal\", \"w
FAIL ST8 a horse gets up to three in four at the least  [["bell_field", "chamois_stair", "letter_trees", "rose_window", "tuning_field", "echo_saw", "hay_cathedral"]]
PASS ST6 no SCRIPT ERROR; never through the floor  [0 [] falls 0]
```

**test_free_goal** @ 7d644c98 (rc=6, 203 s)
```
FAIL GL0 at (8.0, 12.0) the villages' own words stand  [["", "Find work in town: the notice board by the market cross, or ask at the Flagon."]]
FAIL GL0 and the compass is theirs  [[(-16.0, 0.0, -10.8125), (inf, inf, inf)]]
FAIL GL0 at (-48.0, -348.0) the villages' own words stand  [["", "Quenuven lies north of here. Ask there for work."]]
FAIL GL0 and the compass is theirs  [[(-80.0, 21.76198, -580.0), (inf, inf, inf)]]
FAIL GL0 at (-80.0, -580.0) the villages' own words stand  [["", "Quenuven has work for willing hands: ask at The Bent Nail."]]
FAIL GL0 and the compass is theirs  [[(-161.3377, 24.25, -608.5093), (inf, inf, inf)]]
free_goal: 25 checks, 6 failed
```
