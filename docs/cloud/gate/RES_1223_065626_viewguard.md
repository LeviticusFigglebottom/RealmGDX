# Result 1223_065626_viewguard (final)
- branch: claude/prod-weapons-view-guard @ f1417267; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 9 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**The guard of the 25 bosses, all three parts done: 8 of 8 rows each, no script error, 2835 G lines (below).** The means over every blow, counted from the lines (tp / was / fp):

| weapon | blows | health lost % | wind lost % | guards broken |
|---|---|---|---|---|
| arming_sword | 189/189/189 | 1.86 / 1.87 / 1.49 | 19.7 / 19.7 / 12.3 | 51 / 51 / 51 |
| arming_sword+shield | 189/189/189 | 1.87 / 1.88 / 1.49 | 19.7 / 19.7 / 12.3 | 51 / 51 / 51 |
| rondel_dagger | 189/189/189 | 1.87 / 1.87 / 1.49 | 19.6 / 19.6 / 13.2 | 51 / 51 / 51 |
| great_dane_axe | 189/189/189 | 1.88 / 1.87 / 1.51 | 19.8 / 19.6 / 12.6 | 51 / 51 / 51 |
| ash_spear | 189/189/189 | 1.86 / 1.86 / 1.46 | 19.7 / 19.6 / 11.8 | 51 / 51 / 51 |

- First person with its own table loses about a fifth less health and a third less wind than third person. Which blows break a guard is the same in all three ways.
- **The heater shield makes hardly any difference here:** compare the first two rows. If a shield should hold better than a blade, this measure does not show it.

test_view_defence, whole output:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
| weapon | view | dodge s | table | moved then / in all m | wind | next dodge after s | parry s | table | without a judge s |
|---|---|---|---|---|---|---|---|---|---|
| arming_sword | fp | 0.12 | 0.10 | 0.25 / 0.86 | 12 | 0.78 | 0.13 | 0.12 | 0.18 |
| arming_sword | tp | 0.30 | 0.30 | 1.23 / 1.54 | 18 | 0.68 | 0.18 | 0.17 | 0.18 |
| falchion | fp | 0.12 | 0.10 | 0.25 / 0.86 | 12 | 0.78 | 0.12 | 0.10 | 0.18 |
| falchion | tp | 0.30 | 0.30 | 1.27 / 1.30 | 18 | 0.68 | 0.17 | 0.15 | 0.18 |
| battle_axe | fp | 0.12 | 0.10 | 0.09 / 0.77 | 12 | 0.78 | 0.08 | 0.07 | 0.18 |
| battle_axe | tp | 0.30 | 0.30 | 0.65 / 1.30 | 18 | 0.68 | 0.12 | 0.10 | 0.18 |
| flanged_mace | fp | 0.12 | 0.10 | 0.09 / 0.77 | 12 | 0.78 | 0.08 | 0.07 | 0.18 |
| flanged_mace | tp | 0.30 | 0.30 | 0.65 / 1.30 | 18 | 0.68 | 0.12 | 0.10 | 0.18 |
| great_dane_axe | fp | 0.08 | 0.08 | 0.05 / 0.69 | 12 | 0.78 | 0.08 | 0.07 | 0.18 |
| great_dane_axe | tp | 0.27 | 0.25 | 0.45 / 1.06 | 18 | 0.68 | 0.12 | 0.10 | 0.18 |
| lucerne_warhammer | fp | 0.08 | 0.08 | 0.05 / 0.69 | 12 | 0.78 | 0.08 | 0.07 | 0.18 |
| lucerne_warhammer | tp | 0.27 | 0.25 | 0.45 / 1.06 | 18 | 0.68 | 0.13 | 0.12 | 0.18 |
| bastard_longsword | fp | 0.08 | 0.08 | 0.05 / 0.69 | 12 | 0.78 | 0.13 | 0.13 | 0.18 |
| bastard_longsword | tp | 0.27 | 0.25 | 0.45 / 1.06 | 18 | 0.68 | 0.22 | 0.20 | 0.18 |
| ash_spear | fp | 0.12 | 0.10 | 0.09 / 0.77 | 12 | 0.78 | 0.08 | 0.08 | 0.18 |
| ash_spear | tp | 0.28 | 0.27 | 0.53 / 1.14 | 18 | 0.68 | 0.13 | 0.12 | 0.18 |
| halberd | fp | 0.12 | 0.10 | 0.09 / 0.77 | 12 | 0.78 | 0.08 | 0.07 | 0.18 |
| halberd | tp | 0.28 | 0.27 | 0.53 / 1.14 | 18 | 0.68 | 0.12 | 0.10 | 0.18 |
| rondel_dagger | fp | 0.13 | 0.13 | 0.12 / 0.86 | 12 | 0.78 | 0.13 | 0.12 | 0.18 |
| rondel_dagger | tp | 0.38 | 0.37 | 0.97 / 1.47 | 18 | 0.68 | 0.17 | 0.15 | 0.18 |
| unarmed | fp | 0.13 | 0.13 | 0.12 / 0.86 | 12 | 0.78 | 0.08 | 0.07 | 0.18 |
| unarmed | tp | 0.38 | 0.37 | 0.97 / 1.47 | 18 | 0.68 | 0.12 | 0.10 | 0.18 |
| recurve_bow | fp | 0.13 | 0.12 | 0.11 / 0.77 | 12 | 0.78 | 0.00 | 0.00 | 0.18 |
| recurve_bow | tp | 0.33 | 0.32 | 0.74 / 1.30 | 18 | 0.68 | 0.00 | 0.00 | 0.18 |
| spell_staff | fp | 0.12 | 0.10 | 0.09 / 0.77 | 12 | 0.78 | 0.12 | 0.10 | 0.18 |
| spell_staff | tp | 0.30 | 0.30 | 0.65 / 1.30 | 18 | 0.68 | 0.13 | 0.13 | 0.18 |
  [PASS] [VD1] the dodge protects as long as the table says []
  [PASS] [VD2] the parry window is the table's []
| weapon | wind tp / fp | goes through tp / fp | from 65 degrees tp / fp |
|---|---|---|---|
| arming_sword | 24.3 / 15.2 | 5.00 / 4.00 | hit / blocked |
| falchion | 24.3 / 15.2 | 5.00 / 4.00 | hit / blocked |
| battle_axe | 24.3 / 15.2 | 5.00 / 4.00 | hit / blocked |
| flanged_mace | 24.3 / 15.2 | 5.00 / 4.00 | hit / blocked |
| great_dane_axe | 24.3 / 15.5 | 5.00 / 4.00 | hit / blocked |
| lucerne_warhammer | 24.3 / 15.5 | 5.00 / 4.00 | hit / blocked |
| bastard_longsword | 24.3 / 15.5 | 5.00 / 4.00 | hit / blocked |
| ash_spear | 24.3 / 14.6 | 5.00 / 3.93 | hit / blocked |
| halberd | 24.3 / 14.6 | 5.00 / 3.93 | hit / blocked |
| rondel_dagger | 24.3 / 16.2 | 5.00 / 4.00 | hit / blocked |
| unarmed | 24.3 / 16.8 | 5.00 / 4.50 | hit / blocked |
| recurve_bow | 24.3 / 24.3 | 5.00 / 5.00 | hit / blocked |
| spell_staff | 24.3 / 16.2 | 5.00 / 4.17 | hit / blocked |
  [PASS] [VD4] the guard is worth what the table says in both views []
  [PASS] [VDF] planted: a guard that does not read its view's arc is noticed
  [PASS] [VDF] planted: the other view's body is noticed (23 ticks)
VIEW_DEFENCE_SUMMARY: passed=5 failed=0
```

guard_part_1_of_3:
```
G|barrow_king|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|barrow_king|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|barrow_king|1|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|barrow_king|1|plain|arming_sword|tp|blocked|2.0|9.9
G|barrow_king|1|plain|arming_sword|was|blocked|1.9|9.3
G|barrow_king|1|plain|arming_sword|fp|blocked|1.6|5.9
G|barrow_king|1|plain|rondel_dagger|tp|blocked|1.9|9.3
G|barrow_king|1|plain|rondel_dagger|was|blocked|2.0|9.6
G|barrow_king|1|plain|rondel_dagger|fp|blocked|1.6|6.6
G|barrow_king|1|plain|great_dane_axe|tp|blocked|1.9|9.4
G|barrow_king|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|barrow_king|1|plain|great_dane_axe|fp|blocked|1.6|6.1
G|barrow_king|1|plain|ash_spear|tp|blocked|1.9|9.4
G|barrow_king|1|plain|ash_spear|was|blocked|1.9|9.2
G|barrow_king|1|plain|ash_spear|fp|blocked|1.5|5.5
G|barrow_king|1|heavy|arming_sword+shield|tp|blocked|3.4|16.5
G|barrow_king|1|heavy|arming_sword+shield|was|blocked|3.7|18.0
G|barrow_king|1|heavy|arming_sword+shield|fp|blocked|2.9|11.0
G|barrow_king|1|heavy|arming_sword|tp|blocked|3.5|17.2
G|barrow_king|1|heavy|arming_sword|was|blocked|3.6|17.6
G|barrow_king|1|heavy|arming_sword|fp|blocked|2.8|10.5
G|barrow_king|1|heavy|rondel_dagger|tp|blocked|3.7|18.0
G|barrow_king|1|heavy|rondel_dagger|was|blocked|3.4|16.7
G|barrow_king|1|heavy|rondel_dagger|fp|blocked|2.8|11.4
G|barrow_king|1|heavy|great_dane_axe|tp|blocked|3.5|17.2
G|barrow_king|1|heavy|great_dane_axe|was|blocked|3.5|17.1
G|barrow_king|1|heavy|great_dane_axe|fp|blocked|2.8|10.7
G|barrow_king|1|heavy|ash_spear|tp|blocked|3.5|17.1
G|barrow_king|1|heavy|ash_spear|was|blocked|3.5|16.8
G|barrow_king|1|heavy|ash_spear|fp|blocked|2.7|10.0
G|barrow_king|2|plain|arming_sword+shield|tp|blocked|2.2|10.5
G|barrow_king|2|plain|arming_sword+shield|was|blocked|2.2|10.8
G|barrow_king|2|plain|arming_sword+shield|fp|blocked|1.8|6.8
G|barrow_king|2|plain|arming_sword|tp|blocked|2.2|10.8
G|barrow_king|2|plain|arming_sword|was|blocked|2.3|11.3
G|barrow_king|2|plain|arming_sword|fp|blocked|1.9|7.1
G|barrow_king|2|plain|rondel_dagger|tp|blocked|2.2|10.9
G|barrow_king|2|plain|rondel_dagger|was|blocked|2.4|11.5
G|barrow_king|2|plain|rondel_dagger|fp|blocked|1.8|7.4
G|barrow_king|2|plain|great_dane_axe|tp|blocked|2.4|11.6
G|barrow_king|2|plain|great_dane_axe|was|blocked|2.3|11.0
G|barrow_king|2|plain|great_dane_axe|fp|blocked|1.9|7.2
G|barrow_king|2|plain|ash_spear|tp|blocked|2.3|11.2
G|barrow_king|2|plain|ash_spear|was|blocked|2.3|11.0
G|barrow_king|2|plain|ash_spear|fp|blocked|1.8|6.8
G|barrow_king|2|sweep|arming_sword+shield|tp|guard_break|0.0|46.1
G|barrow_king|2|sweep|arming_sword+shield|was|guard_break|0.0|45.7
G|barrow_king|2|sweep|arming_sword+shield|fp|guard_break|0.0|28.3
G|barrow_king|2|sweep|arming_sword|tp|guard_break|0.0|45.0
G|barrow_king|2|sweep|arming_sword|was|guard_break|0.0|43.7
G|barrow_king|2|sweep|arming_sword|fp|guard_break|0.0|29.2
G|barrow_king|2|sweep|rondel_dagger|tp|guard_break|0.0|45.1
G|barrow_king|2|sweep|rondel_dagger|was|guard_break|0.0|45.4
G|barrow_king|2|sweep|rondel_dagger|fp|guard_break|0.0|31.3
G|barrow_king|2|sweep|great_dane_axe|tp|guard_break|0.0|45.6
G|barrow_king|2|sweep|great_dane_axe|was|guard_break|0.0|46.7
G|barrow_king|2|sweep|great_dane_axe|fp|guard_break|0.0|29.6
G|barrow_king|2|sweep|ash_spear|tp|guard_break|0.0|43.3
G|barrow_king|2|sweep|ash_spear|was|guard_break|0.0|45.3
G|barrow_king|2|sweep|ash_spear|fp|guard_break|0.0|27.0
G|barrow_king|2|heavy|arming_sword+shield|tp|blocked|3.8|18.5
G|barrow_king|2|heavy|arming_sword+shield|was|blocked|3.9|19.0
G|barrow_king|2|heavy|arming_sword+shield|fp|blocked|3.3|12.4
G|barrow_king|2|heavy|arming_sword|tp|blocked|4.0|19.7
G|barrow_king|2|heavy|arming_sword|was|blocked|3.9|18.7
G|barrow_king|2|heavy|arming_sword|fp|blocked|3.0|11.4
G|barrow_king|2|heavy|rondel_dagger|tp|blocked|4.1|19.9
G|barrow_king|2|heavy|rondel_dagger|was|blocked|4.1|20.1
G|barrow_king|2|heavy|rondel_dagger|fp|blocked|3.2|13.0
G|barrow_king|2|heavy|great_dane_axe|tp|blocked|4.1|20.1
G|barrow_king|2|heavy|great_dane_axe|was|blocked|3.9|19.1
G|barrow_king|2|heavy|great_dane_axe|fp|blocked|3.3|12.6
G|barrow_king|2|heavy|ash_spear|tp|blocked|4.1|20.0
G|barrow_king|2|heavy|ash_spear|was|blocked|4.0|19.6
G|barrow_king|2|heavy|ash_spear|fp|blocked|3.2|11.8
G|barrow_king|3|plain (dark)|arming_sword+shield|tp|blocked|2.7|13.0
G|barrow_king|3|plain (dark)|arming_sword+shield|was|blocked|2.6|12.7
G|barrow_king|3|plain (dark)|arming_sword+shield|fp|blocked|2.0|7.6
G|barrow_king|3|plain (dark)|arming_sword|tp|blocked|2.6|12.4
G|barrow_king|3|plain (dark)|arming_sword|was|blocked|2.5|12.3
G|barrow_king|3|plain (dark)|arming_sword|fp|blocked|2.0|7.7
G|barrow_king|3|plain (dark)|rondel_dagger|tp|blocked|2.6|12.4
G|barrow_king|3|plain (dark)|rondel_dagger|was|blocked|2.7|13.0
G|barrow_king|3|plain (dark)|rondel_dagger|fp|blocked|2.2|8.7
G|barrow_king|3|plain (dark)|great_dane_axe|tp|blocked|2.7|13.0
G|barrow_king|3|plain (dark)|great_dane_axe|was|blocked|2.6|12.8
G|barrow_king|3|plain (dark)|great_dane_axe|fp|blocked|2.1|8.0
G|barrow_king|3|plain (dark)|ash_spear|tp|blocked|2.5|12.2
G|barrow_king|3|plain (dark)|ash_spear|was|blocked|2.7|13.0
G|barrow_king|3|plain (dark)|ash_spear|fp|blocked|2.1|7.7
G|barrow_king|3|heavy (dark)|arming_sword+shield|tp|blocked|4.1|20.0
G|barrow_king|3|heavy (dark)|arming_sword+shield|was|blocked|4.0|19.4
G|barrow_king|3|heavy (dark)|arming_sword+shield|fp|blocked|3.1|11.6
G|barrow_king|3|heavy (dark)|arming_sword|tp|blocked|3.8|18.6
G|barrow_king|3|heavy (dark)|arming_sword|was|blocked|4.1|19.8
G|barrow_king|3|heavy (dark)|arming_sword|fp|blocked|3.0|11.5
G|barrow_king|3|heavy (dark)|rondel_dagger|tp|blocked|4.1|19.9
G|barrow_king|3|heavy (dark)|rondel_dagger|was|blocked|3.9|19.1
G|barrow_king|3|heavy (dark)|rondel_dagger|fp|blocked|3.1|12.4
G|barrow_king|3|heavy (dark)|great_dane_axe|tp|blocked|4.1|19.9
G|barrow_king|3|heavy (dark)|great_dane_axe|was|blocked|4.1|20.1
G|barrow_king|3|heavy (dark)|great_dane_axe|fp|blocked|3.3|12.8
G|barrow_king|3|heavy (dark)|ash_spear|tp|blocked|3.8|18.4
G|barrow_king|3|heavy (dark)|ash_spear|was|blocked|4.0|19.2
G|barrow_king|3|heavy (dark)|ash_spear|fp|blocked|3.2|11.8
G|barrow_king|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|52.6
G|barrow_king|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|48.7
G|barrow_king|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|33.1
G|barrow_king|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|53.4
G|barrow_king|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|52.2
G|barrow_king|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|32.5
G|barrow_king|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|50.4
G|barrow_king|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|49.0
G|barrow_king|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|34.7
G|barrow_king|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|51.7
G|barrow_king|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|48.6
G|barrow_king|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|31.8
G|barrow_king|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|52.3
G|barrow_king|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|52.0
G|barrow_king|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|29.7
  [PASS] BVF planted: a dodge that protects for no time is noticed
G|house_founder|1|plain|arming_sword+shield|tp|blocked|1.8|8.6
G|house_founder|1|plain|arming_sword+shield|was|blocked|1.8|8.6
G|house_founder|1|plain|arming_sword+shield|fp|blocked|1.3|5.0
G|house_founder|1|plain|arming_sword|tp|blocked|1.6|7.9
G|house_founder|1|plain|arming_sword|was|blocked|1.7|8.4
G|house_founder|1|plain|arming_sword|fp|blocked|1.3|4.9
G|house_founder|1|plain|rondel_dagger|tp|blocked|1.6|8.0
G|house_founder|1|plain|rondel_dagger|was|blocked|1.6|7.8
G|house_founder|1|plain|rondel_dagger|fp|blocked|1.4|5.7
G|house_founder|1|plain|great_dane_axe|tp|blocked|1.7|8.1
G|house_founder|1|plain|great_dane_axe|was|blocked|1.6|7.9
G|house_founder|1|plain|great_dane_axe|fp|blocked|1.3|5.0
G|house_founder|1|plain|ash_spear|tp|blocked|1.7|8.1
G|house_founder|1|plain|ash_spear|was|blocked|1.6|7.9
G|house_founder|1|plain|ash_spear|fp|blocked|1.3|4.8
G|house_founder|1|heavy|arming_sword+shield|tp|blocked|2.9|14.0
G|house_founder|1|heavy|arming_sword+shield|was|blocked|3.0|14.5
G|house_founder|1|heavy|arming_sword+shield|fp|blocked|2.5|9.5
G|house_founder|1|heavy|arming_sword|tp|blocked|3.2|15.3
G|house_founder|1|heavy|arming_sword|was|blocked|3.0|14.7
G|house_founder|1|heavy|arming_sword|fp|blocked|2.5|9.6
G|house_founder|1|heavy|rondel_dagger|tp|blocked|3.1|15.0
G|house_founder|1|heavy|rondel_dagger|was|blocked|3.1|15.1
G|house_founder|1|heavy|rondel_dagger|fp|blocked|2.5|10.3
G|house_founder|1|heavy|great_dane_axe|tp|blocked|2.9|14.0
G|house_founder|1|heavy|great_dane_axe|was|blocked|3.1|15.2
G|house_founder|1|heavy|great_dane_axe|fp|blocked|2.5|9.8
G|house_founder|1|heavy|ash_spear|tp|blocked|3.1|15.1
G|house_founder|1|heavy|ash_spear|was|blocked|3.0|14.7
G|house_founder|1|heavy|ash_spear|fp|blocked|2.5|9.1
G|house_founder|2|plain|arming_sword+shield|tp|blocked|1.8|8.7
G|house_founder|2|plain|arming_sword+shield|was|blocked|1.9|9.3
G|house_founder|2|plain|arming_sword+shield|fp|blocked|1.6|5.9
G|house_founder|2|plain|arming_sword|tp|blocked|1.9|9.4
G|house_founder|2|plain|arming_sword|was|blocked|1.9|9.1
G|house_founder|2|plain|arming_sword|fp|blocked|1.6|5.9
G|house_founder|2|plain|rondel_dagger|tp|blocked|2.0|9.5
G|house_founder|2|plain|rondel_dagger|was|blocked|1.9|9.4
G|house_founder|2|plain|rondel_dagger|fp|blocked|1.5|6.1
G|house_founder|2|plain|great_dane_axe|tp|blocked|1.9|9.0
G|house_founder|2|plain|great_dane_axe|was|blocked|2.0|9.5
G|house_founder|2|plain|great_dane_axe|fp|blocked|1.5|5.7
G|house_founder|2|plain|ash_spear|tp|blocked|1.8|8.7
G|house_founder|2|plain|ash_spear|was|blocked|2.0|9.6
G|house_founder|2|plain|ash_spear|fp|blocked|1.5|5.4
G|house_founder|2|sweep|arming_sword+shield|tp|guard_break|0.0|38.0
G|house_founder|2|sweep|arming_sword+shield|was|guard_break|0.0|37.4
G|house_founder|2|sweep|arming_sword+shield|fp|guard_break|0.0|24.3
G|house_founder|2|sweep|arming_sword|tp|guard_break|0.0|36.2
G|house_founder|2|sweep|arming_sword|was|guard_break|0.0|39.0
G|house_founder|2|sweep|arming_sword|fp|guard_break|0.0|24.4
G|house_founder|2|sweep|rondel_dagger|tp|guard_break|0.0|37.6
G|house_founder|2|sweep|rondel_dagger|was|guard_break|0.0|35.6
G|house_founder|2|sweep|rondel_dagger|fp|guard_break|0.0|24.5
G|house_founder|2|sweep|great_dane_axe|tp|guard_break|0.0|37.2
G|house_founder|2|sweep|great_dane_axe|was|guard_break|0.0|37.2
G|house_founder|2|sweep|great_dane_axe|fp|guard_break|0.0|24.2
G|house_founder|2|sweep|ash_spear|tp|guard_break|0.0|35.7
G|house_founder|2|sweep|ash_spear|was|guard_break|0.0|35.9
G|house_founder|2|sweep|ash_spear|fp|guard_break|0.0|21.8
G|house_founder|2|heavy|arming_sword+shield|tp|blocked|3.5|17.2
G|house_founder|2|heavy|arming_sword+shield|was|blocked|3.5|16.8
G|house_founder|2|heavy|arming_sword+shield|fp|blocked|2.6|10.0
G|house_founder|2|heavy|arming_sword|tp|blocked|3.5|17.2
G|house_founder|2|heavy|arming_sword|was|blocked|3.2|15.7
G|house_founder|2|heavy|arming_sword|fp|blocked|2.6|10.1
G|house_founder|2|heavy|rondel_dagger|tp|blocked|3.3|16.2
G|house_founder|2|heavy|rondel_dagger|was|blocked|3.5|17.0
G|house_founder|2|heavy|rondel_dagger|fp|blocked|2.8|11.1
G|house_founder|2|heavy|great_dane_axe|tp|blocked|3.5|16.8
G|house_founder|2|heavy|great_dane_axe|was|blocked|3.3|16.0
G|house_founder|2|heavy|great_dane_axe|fp|blocked|2.8|10.9
G|house_founder|2|heavy|ash_spear|tp|blocked|3.5|17.3
G|house_founder|2|heavy|ash_spear|was|blocked|3.3|16.2
G|house_founder|2|heavy|ash_spear|fp|blocked|2.6|9.5
G|house_founder|3|plain|arming_sword+shield|tp|blocked|2.0|9.9
G|house_founder|3|plain|arming_sword+shield|was|blocked|2.1|10.0
G|house_founder|3|plain|arming_sword+shield|fp|blocked|1.7|6.4
G|house_founder|3|plain|arming_sword|tp|blocked|2.1|10.0
G|house_founder|3|plain|arming_sword|was|blocked|2.2|10.6
G|house_founder|3|plain|arming_sword|fp|blocked|1.7|6.5
G|house_founder|3|plain|rondel_dagger|tp|blocked|2.0|9.9
G|house_founder|3|plain|rondel_dagger|was|blocked|2.1|10.1
G|house_founder|3|plain|rondel_dagger|fp|blocked|1.7|6.9
G|house_founder|3|plain|great_dane_axe|tp|blocked|2.1|10.2
G|house_founder|3|plain|great_dane_axe|was|blocked|2.0|9.9
G|house_founder|3|plain|great_dane_axe|fp|blocked|1.6|6.3
G|house_founder|3|plain|ash_spear|tp|blocked|2.1|10.1
G|house_founder|3|plain|ash_spear|was|blocked|2.1|10.4
G|house_founder|3|plain|ash_spear|fp|blocked|1.6|5.9
G|house_founder|3|heavy|arming_sword+shield|tp|blocked|3.7|17.8
G|house_founder|3|heavy|arming_sword+shield|was|blocked|3.9|18.8
G|house_founder|3|heavy|arming_sword+shield|fp|blocked|3.0|11.3
G|house_founder|3|heavy|arming_sword|tp|blocked|3.7|17.8
G|house_founder|3|heavy|arming_sword|was|blocked|3.6|17.4
G|house_founder|3|heavy|arming_sword|fp|blocked|3.1|11.7
G|house_founder|3|heavy|rondel_dagger|tp|blocked|3.7|18.1
G|house_founder|3|heavy|rondel_dagger|was|blocked|3.9|19.0
G|house_founder|3|heavy|rondel_dagger|fp|blocked|2.9|11.8
G|house_founder|3|heavy|great_dane_axe|tp|blocked|3.6|17.3
G|house_founder|3|heavy|great_dane_axe|was|blocked|3.8|18.4
G|house_founder|3|heavy|great_dane_axe|fp|blocked|2.9|11.0
G|house_founder|3|heavy|ash_spear|tp|blocked|3.9|18.7
G|house_founder|3|heavy|ash_spear|was|blocked|3.8|18.4
G|house_founder|3|heavy|ash_spear|fp|blocked|2.9|10.9
G|house_founder|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|41.9
G|house_founder|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|40.0
G|house_founder|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|26.1
G|house_founder|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|40.5
G|house_founder|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|43.3
G|house_founder|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|26.6
G|house_founder|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|41.4
G|house_founder|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|39.5
G|house_founder|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|27.5
G|house_founder|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|41.6
G|house_founder|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|43.2
G|house_founder|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|26.5
G|house_founder|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|39.4
G|house_founder|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|40.0
G|house_founder|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|25.8
G|goblin_warchief|1|plain|arming_sword+shield|tp|blocked|1.4|6.7
G|goblin_warchief|1|plain|arming_sword+shield|was|blocked|1.3|6.3
G|goblin_warchief|1|plain|arming_sword+shield|fp|blocked|1.1|4.2
G|goblin_warchief|1|plain|arming_sword|tp|blocked|1.3|6.4
G|goblin_warchief|1|plain|arming_sword|was|blocked|1.3|6.2
G|goblin_warchief|1|plain|arming_sword|fp|blocked|1.0|3.9
G|goblin_warchief|1|plain|rondel_dagger|tp|blocked|1.3|6.2
G|goblin_warchief|1|plain|rondel_dagger|was|blocked|1.3|6.5
G|goblin_warchief|1|plain|rondel_dagger|fp|blocked|1.1|4.4
G|goblin_warchief|1|plain|great_dane_axe|tp|blocked|1.4|6.6
G|goblin_warchief|1|plain|great_dane_axe|was|blocked|1.3|6.2
G|goblin_warchief|1|plain|great_dane_axe|fp|blocked|1.0|3.9
G|goblin_warchief|1|plain|ash_spear|tp|blocked|1.3|6.3
G|goblin_warchief|1|plain|ash_spear|was|blocked|1.3|6.3
G|goblin_warchief|1|plain|ash_spear|fp|blocked|1.0|3.7
G|goblin_warchief|1|heavy|arming_sword+shield|tp|blocked|2.3|11.1
G|goblin_warchief|1|heavy|arming_sword+shield|was|blocked|2.3|11.0
G|goblin_warchief|1|heavy|arming_sword+shield|fp|blocked|1.9|7.2
G|goblin_warchief|1|heavy|arming_sword|tp|blocked|2.5|12.0
G|goblin_warchief|1|heavy|arming_sword|was|blocked|2.3|11.4
G|goblin_warchief|1|heavy|arming_sword|fp|blocked|1.9|7.3
G|goblin_warchief|1|heavy|rondel_dagger|tp|blocked|2.5|11.9
G|goblin_warchief|1|heavy|rondel_dagger|was|blocked|2.4|11.5
G|goblin_warchief|1|heavy|rondel_dagger|fp|blocked|2.0|7.9
G|goblin_warchief|1|heavy|great_dane_axe|tp|blocked|2.4|11.7
G|goblin_warchief|1|heavy|great_dane_axe|was|blocked|2.3|11.3
G|goblin_warchief|1|heavy|great_dane_axe|fp|blocked|1.8|7.1
G|goblin_warchief|1|heavy|ash_spear|tp|blocked|2.4|11.7
G|goblin_warchief|1|heavy|ash_spear|was|blocked|2.5|12.0
G|goblin_warchief|1|heavy|ash_spear|fp|blocked|1.9|7.1
G|goblin_warchief|2|plain|arming_sword+shield|tp|blocked|1.4|6.8
G|goblin_warchief|2|plain|arming_sword+shield|was|blocked|1.5|7.1
G|goblin_warchief|2|plain|arming_sword+shield|fp|blocked|1.2|4.4
G|goblin_warchief|2|plain|arming_sword|tp|blocked|1.5|7.1
G|goblin_warchief|2|plain|arming_sword|was|blocked|1.4|6.8
G|goblin_warchief|2|plain|arming_sword|fp|blocked|1.1|4.2
G|goblin_warchief|2|plain|rondel_dagger|tp|blocked|1.4|6.9
G|goblin_warchief|2|plain|rondel_dagger|was|blocked|1.4|6.7
G|goblin_warchief|2|plain|rondel_dagger|fp|blocked|1.1|4.5
G|goblin_warchief|2|plain|great_dane_axe|tp|blocked|1.5|7.1
G|goblin_warchief|2|plain|great_dane_axe|was|blocked|1.4|6.9
G|goblin_warchief|2|plain|great_dane_axe|fp|blocked|1.2|4.5
G|goblin_warchief|2|plain|ash_spear|tp|blocked|1.5|7.2
G|goblin_warchief|2|plain|ash_spear|was|blocked|1.5|7.2
G|goblin_warchief|2|plain|ash_spear|fp|blocked|1.1|4.2
G|goblin_warchief|2|sweep|arming_sword+shield|tp|guard_break|0.0|30.0
G|goblin_warchief|2|sweep|arming_sword+shield|was|guard_break|0.0|27.8
G|goblin_warchief|2|sweep|arming_sword+shield|fp|guard_break|0.0|18.0
G|goblin_warchief|2|sweep|arming_sword|tp|guard_break|0.0|27.6
G|goblin_warchief|2|sweep|arming_sword|was|guard_break|0.0|28.7
G|goblin_warchief|2|sweep|arming_sword|fp|guard_break|0.0|18.2
G|goblin_warchief|2|sweep|rondel_dagger|tp|guard_break|0.0|29.1
G|goblin_warchief|2|sweep|rondel_dagger|was|guard_break|0.0|29.7
G|goblin_warchief|2|sweep|rondel_dagger|fp|guard_break|0.0|19.3
G|goblin_warchief|2|sweep|great_dane_axe|tp|guard_break|0.0|28.7
G|goblin_warchief|2|sweep|great_dane_axe|was|guard_break|0.0|29.3
G|goblin_warchief|2|sweep|great_dane_axe|fp|guard_break|0.0|18.0
G|goblin_warchief|2|sweep|ash_spear|tp|guard_break|0.0|29.8
G|goblin_warchief|2|sweep|ash_spear|was|guard_break|0.0|28.5
G|goblin_warchief|2|sweep|ash_spear|fp|guard_break|0.0|16.6
G|goblin_warchief|2|heavy|arming_sword+shield|tp|blocked|2.6|12.6
G|goblin_warchief|2|heavy|arming_sword+shield|was|blocked|2.7|13.0
G|goblin_warchief|2|heavy|arming_sword+shield|fp|blocked|2.1|7.9
G|goblin_warchief|2|heavy|arming_sword|tp|blocked|2.7|13.2
G|goblin_warchief|2|heavy|arming_sword|was|blocked|2.5|12.2
G|goblin_warchief|2|heavy|arming_sword|fp|blocked|2.0|7.6
G|goblin_warchief|2|heavy|rondel_dagger|tp|blocked|2.6|12.7
G|goblin_warchief|2|heavy|rondel_dagger|was|blocked|2.6|12.8
G|goblin_warchief|2|heavy|rondel_dagger|fp|blocked|2.1|8.6
G|goblin_warchief|2|heavy|great_dane_axe|tp|blocked|2.6|12.8
G|goblin_warchief|2|heavy|great_dane_axe|was|blocked|2.5|12.3
G|goblin_warchief|2|heavy|great_dane_axe|fp|blocked|2.2|8.3
G|goblin_warchief|2|heavy|ash_spear|tp|blocked|2.7|13.3
G|goblin_warchief|2|heavy|ash_spear|was|blocked|2.6|12.7
G|goblin_warchief|2|heavy|ash_spear|fp|blocked|2.0|7.6
G|goblin_warchief|3|plain|arming_sword+shield|tp|blocked|1.6|7.9
G|goblin_warchief|3|plain|arming_sword+shield|was|blocked|1.6|7.8
G|goblin_warchief|3|plain|arming_sword+shield|fp|blocked|1.2|4.6
G|goblin_warchief|3|plain|arming_sword|tp|blocked|1.6|7.7
G|goblin_warchief|3|plain|arming_sword|was|blocked|1.6|7.7
G|goblin_warchief|3|plain|arming_sword|fp|blocked|1.3|4.9
G|goblin_warchief|3|plain|rondel_dagger|tp|blocked|1.6|7.7
G|goblin_warchief|3|plain|rondel_dagger|was|blocked|1.7|8.0
G|goblin_warchief|3|plain|rondel_dagger|fp|blocked|1.2|4.9
G|goblin_warchief|3|plain|great_dane_axe|tp|blocked|1.6|8.0
G|goblin_warchief|3|plain|great_dane_axe|was|blocked|1.6|7.9
G|goblin_warchief|3|plain|great_dane_axe|fp|blocked|1.3|5.0
G|goblin_warchief|3|plain|ash_spear|tp|blocked|1.5|7.5
G|goblin_warchief|3|plain|ash_spear|was|blocked|1.6|7.5
G|goblin_warchief|3|plain|ash_spear|fp|blocked|1.3|4.8
G|goblin_warchief|3|heavy|arming_sword+shield|tp|blocked|2.5|12.3
G|goblin_warchief|3|heavy|arming_sword+shield|was|blocked|2.8|13.4
G|goblin_warchief|3|heavy|arming_sword+shield|fp|blocked|2.1|7.9
G|goblin_warchief|3|heavy|arming_sword|tp|blocked|2.7|13.3
G|goblin_warchief|3|heavy|arming_sword|was|blocked|2.7|13.1
G|goblin_warchief|3|heavy|arming_sword|fp|blocked|2.2|8.3
G|goblin_warchief|3|heavy|rondel_dagger|tp|blocked|2.5|12.2
G|goblin_warchief|3|heavy|rondel_dagger|was|blocked|2.6|12.8
G|goblin_warchief|3|heavy|rondel_dagger|fp|blocked|2.2|8.9
G|goblin_warchief|3|heavy|great_dane_axe|tp|blocked|2.6|12.8
G|goblin_warchief|3|heavy|great_dane_axe|was|blocked|2.7|13.0
G|goblin_warchief|3|heavy|great_dane_axe|fp|blocked|2.2|8.5
G|goblin_warchief|3|heavy|ash_spear|tp|blocked|2.6|12.6
G|goblin_warchief|3|heavy|ash_spear|was|blocked|2.6|12.5
G|goblin_warchief|3|heavy|ash_spear|fp|blocked|2.1|7.8
G|den_mother|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|den_mother|1|plain|arming_sword+shield|was|blocked|1.9|9.4
G|den_mother|1|plain|arming_sword+shield|fp|blocked|1.6|6.2
G|den_mother|1|plain|arming_sword|tp|blocked|1.9|9.4
G|den_mother|1|plain|arming_sword|was|blocked|1.9|9.3
G|den_mother|1|plain|arming_sword|fp|blocked|1.6|6.0
G|den_mother|1|plain|rondel_dagger|tp|blocked|1.9|9.4
G|den_mother|1|plain|rondel_dagger|was|blocked|1.9|9.2
G|den_mother|1|plain|rondel_dagger|fp|blocked|1.5|6.3
G|den_mother|1|plain|great_dane_axe|tp|blocked|2.1|10.1
G|den_mother|1|plain|great_dane_axe|was|blocked|1.9|9.2
G|den_mother|1|plain|great_dane_axe|fp|blocked|1.6|6.0
G|den_mother|1|plain|ash_spear|tp|blocked|2.0|9.6
G|den_mother|1|plain|ash_spear|was|blocked|1.9|9.4
G|den_mother|1|plain|ash_spear|fp|blocked|1.6|6.0
G|den_mother|1|heavy|arming_sword+shield|tp|blocked|3.4|16.7
G|den_mother|1|heavy|arming_sword+shield|was|blocked|3.5|17.2
G|den_mother|1|heavy|arming_sword+shield|fp|blocked|2.9|10.9
G|den_mother|1|heavy|arming_sword|tp|blocked|3.5|17.1
G|den_mother|1|heavy|arming_sword|was|blocked|3.7|18.0
G|den_mother|1|heavy|arming_sword|fp|blocked|2.7|10.3
G|den_mother|1|heavy|rondel_dagger|tp|blocked|3.6|17.5
G|den_mother|1|heavy|rondel_dagger|was|blocked|3.5|16.9
G|den_mother|1|heavy|rondel_dagger|fp|blocked|2.8|11.4
G|den_mother|1|heavy|great_dane_axe|tp|blocked|3.5|17.1
G|den_mother|1|heavy|great_dane_axe|was|blocked|3.7|18.0
G|den_mother|1|heavy|great_dane_axe|fp|blocked|3.0|11.5
G|den_mother|1|heavy|ash_spear|tp|blocked|3.5|17.1
G|den_mother|1|heavy|ash_spear|was|blocked|3.6|17.5
G|den_mother|1|heavy|ash_spear|fp|blocked|2.7|10.1
G|den_mother|2|plain|arming_sword+shield|tp|blocked|2.6|12.7
G|den_mother|2|plain|arming_sword+shield|was|blocked|2.6|12.4
G|den_mother|2|plain|arming_sword+shield|fp|blocked|2.1|7.9
G|den_mother|2|plain|arming_sword|tp|blocked|2.6|12.4
G|den_mother|2|plain|arming_sword|was|blocked|2.6|12.4
G|den_mother|2|plain|arming_sword|fp|blocked|2.0|7.5
G|den_mother|2|plain|rondel_dagger|tp|blocked|2.4|11.9
G|den_mother|2|plain|rondel_dagger|was|blocked|2.5|12.0
G|den_mother|2|plain|rondel_dagger|fp|blocked|2.1|8.3
G|den_mother|2|plain|great_dane_axe|tp|blocked|2.7|13.1
G|den_mother|2|plain|great_dane_axe|was|blocked|2.6|12.8
G|den_mother|2|plain|great_dane_axe|fp|blocked|2.0|7.7
G|den_mother|2|plain|ash_spear|tp|blocked|2.6|12.6
G|den_mother|2|plain|ash_spear|was|blocked|2.5|12.1
G|den_mother|2|plain|ash_spear|fp|blocked|2.0|7.5
G|den_mother|2|sweep|arming_sword+shield|tp|guard_break|0.0|48.7
G|den_mother|2|sweep|arming_sword+shield|was|guard_break|0.0|53.1
G|den_mother|2|sweep|arming_sword+shield|fp|guard_break|0.0|32.3
G|den_mother|2|sweep|arming_sword|tp|guard_break|0.0|49.2
G|den_mother|2|sweep|arming_sword|was|guard_break|0.0|53.0
G|den_mother|2|sweep|arming_sword|fp|guard_break|0.0|30.4
G|den_mother|2|sweep|rondel_dagger|tp|guard_break|0.0|49.2
G|den_mother|2|sweep|rondel_dagger|was|guard_break|0.0|50.7
G|den_mother|2|sweep|rondel_dagger|fp|guard_break|0.0|35.6
G|den_mother|2|sweep|great_dane_axe|tp|guard_break|0.0|53.0
G|den_mother|2|sweep|great_dane_axe|was|guard_break|0.0|50.9
G|den_mother|2|sweep|great_dane_axe|fp|guard_break|0.0|32.2
G|den_mother|2|sweep|ash_spear|tp|guard_break|0.0|52.0
G|den_mother|2|sweep|ash_spear|was|guard_break|0.0|52.3
G|den_mother|2|sweep|ash_spear|fp|guard_break|0.0|31.4
G|den_mother|2|heavy|arming_sword+shield|tp|blocked|4.1|20.0
G|den_mother|2|heavy|arming_sword+shield|was|blocked|3.9|19.1
G|den_mother|2|heavy|arming_sword+shield|fp|blocked|3.1|11.7
G|den_mother|2|heavy|arming_sword|tp|blocked|4.0|19.3
G|den_mother|2|heavy|arming_sword|was|blocked|4.1|19.9
G|den_mother|2|heavy|arming_sword|fp|blocked|3.3|12.4
G|den_mother|2|heavy|rondel_dagger|tp|blocked|4.1|19.9
G|den_mother|2|heavy|rondel_dagger|was|blocked|3.8|18.7
G|den_mother|2|heavy|rondel_dagger|fp|blocked|3.0|12.3
G|den_mother|2|heavy|great_dane_axe|tp|blocked|4.0|19.3
G|den_mother|2|heavy|great_dane_axe|was|blocked|4.1|19.8
G|den_mother|2|heavy|great_dane_axe|fp|blocked|3.3|12.6
G|den_mother|2|heavy|ash_spear|tp|blocked|4.1|20.0
G|den_mother|2|heavy|ash_spear|was|blocked|3.9|19.0
G|den_mother|2|heavy|ash_spear|fp|blocked|3.2|12.1
G|flood_spirit|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|flood_spirit|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|flood_spirit|1|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|flood_spirit|1|plain|arming_sword|tp|blocked|2.0|9.9
G|flood_spirit|1|plain|arming_sword|was|blocked|1.9|9.3
G|flood_spirit|1|plain|arming_sword|fp|blocked|1.6|5.9
G|flood_spirit|1|plain|rondel_dagger|tp|blocked|1.9|9.3
G|flood_spirit|1|plain|rondel_dagger|was|blocked|2.0|9.6
G|flood_spirit|1|plain|rondel_dagger|fp|blocked|1.6|6.6
G|flood_spirit|1|plain|great_dane_axe|tp|blocked|1.9|9.4
G|flood_spirit|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|flood_spirit|1|plain|great_dane_axe|fp|blocked|1.6|6.1
G|flood_spirit|1|plain|ash_spear|tp|blocked|1.9|9.4
G|flood_spirit|1|plain|ash_spear|was|blocked|1.9|9.2
G|flood_spirit|1|plain|ash_spear|fp|blocked|1.5|5.5
G|flood_spirit|1|sweep|arming_sword+shield|tp|guard_break|0.0|37.6
G|flood_spirit|1|sweep|arming_sword+shield|was|guard_break|0.0|38.8
G|flood_spirit|1|sweep|arming_sword+shield|fp|guard_break|0.0|24.5
G|flood_spirit|1|sweep|arming_sword|tp|guard_break|0.0|38.6
G|flood_spirit|1|sweep|arming_sword|was|guard_break|0.0|41.0
G|flood_spirit|1|sweep|arming_sword|fp|guard_break|0.0|23.7
G|flood_spirit|1|sweep|rondel_dagger|tp|guard_break|0.0|39.0
G|flood_spirit|1|sweep|rondel_dagger|was|guard_break|0.0|39.5
G|flood_spirit|1|sweep|rondel_dagger|fp|guard_break|0.0|25.8
G|flood_spirit|1|sweep|great_dane_axe|tp|guard_break|0.0|40.8
G|flood_spirit|1|sweep|great_dane_axe|was|guard_break|0.0|37.5
G|flood_spirit|1|sweep|great_dane_axe|fp|guard_break|0.0|25.4
G|flood_spirit|1|sweep|ash_spear|tp|guard_break|0.0|38.4
G|flood_spirit|1|sweep|ash_spear|was|guard_break|0.0|38.8
G|flood_spirit|1|sweep|ash_spear|fp|guard_break|0.0|23.3
G|flood_spirit|1|heavy|arming_sword+shield|tp|blocked|3.7|18.0
G|flood_spirit|1|heavy|arming_sword+shield|was|blocked|3.4|16.7
G|flood_spirit|1|heavy|arming_sword+shield|fp|blocked|2.9|10.9
G|flood_spirit|1|heavy|arming_sword|tp|blocked|3.5|17.1
G|flood_spirit|1|heavy|arming_sword|was|blocked|3.4|16.6
G|flood_spirit|1|heavy|arming_sword|fp|blocked|3.0|11.3
G|flood_spirit|1|heavy|rondel_dagger|tp|blocked|3.5|16.8
G|flood_spirit|1|heavy|rondel_dagger|was|blocked|3.6|17.4
G|flood_spirit|1|heavy|rondel_dagger|fp|blocked|2.8|11.5
G|flood_spirit|1|heavy|great_dane_axe|tp|blocked|3.5|17.2
G|flood_spirit|1|heavy|great_dane_axe|was|blocked|3.7|17.8
G|flood_spirit|1|heavy|great_dane_axe|fp|blocked|3.0|11.5
G|flood_spirit|1|heavy|ash_spear|tp|blocked|3.5|17.2
G|flood_spirit|1|heavy|ash_spear|was|blocked|3.5|17.2
G|flood_spirit|1|heavy|ash_spear|fp|blocked|2.8|10.3
G|flood_spirit|2|plain (dark)|arming_sword+shield|tp|blocked|2.2|10.5
G|flood_spirit|2|plain (dark)|arming_sword+shield|was|blocked|2.2|10.8
G|flood_spirit|2|plain (dark)|arming_sword+shield|fp|blocked|1.9|7.1
G|flood_spirit|2|plain (dark)|arming_sword|tp|blocked|2.2|10.6
G|flood_spirit|2|plain (dark)|arming_sword|was|blocked|2.2|10.9
G|flood_spirit|2|plain (dark)|arming_sword|fp|blocked|1.9|7.2
G|flood_spirit|2|plain (dark)|rondel_dagger|tp|blocked|2.4|11.6
G|flood_spirit|2|plain (dark)|rondel_dagger|was|blocked|2.3|11.0
G|flood_spirit|2|plain (dark)|rondel_dagger|fp|blocked|1.8|7.3
G|flood_spirit|2|plain (dark)|great_dane_axe|tp|blocked|2.2|10.7
G|flood_spirit|2|plain (dark)|great_dane_axe|was|blocked|2.3|11.1
G|flood_spirit|2|plain (dark)|great_dane_axe|fp|blocked|1.9|7.2
G|flood_spirit|2|plain (dark)|ash_spear|tp|blocked|2.2|10.7
G|flood_spirit|2|plain (dark)|ash_spear|was|blocked|2.4|11.6
G|flood_spirit|2|plain (dark)|ash_spear|fp|blocked|1.8|6.6
G|flood_spirit|2|heavy (dark)|arming_sword+shield|tp|blocked|3.8|18.3
G|flood_spirit|2|heavy (dark)|arming_sword+shield|was|blocked|4.0|19.5
G|flood_spirit|2|heavy (dark)|arming_sword+shield|fp|blocked|3.2|12.2
G|flood_spirit|2|heavy (dark)|arming_sword|tp|blocked|4.0|19.3
G|flood_spirit|2|heavy (dark)|arming_sword|was|blocked|4.1|20.0
G|flood_spirit|2|heavy (dark)|arming_sword|fp|blocked|3.2|12.1
G|flood_spirit|2|heavy (dark)|rondel_dagger|tp|blocked|4.1|19.7
G|flood_spirit|2|heavy (dark)|rondel_dagger|was|blocked|4.1|20.0
G|flood_spirit|2|heavy (dark)|rondel_dagger|fp|blocked|3.1|12.7
G|flood_spirit|2|heavy (dark)|great_dane_axe|tp|blocked|4.1|20.0
G|flood_spirit|2|heavy (dark)|great_dane_axe|was|blocked|4.1|19.9
G|flood_spirit|2|heavy (dark)|great_dane_axe|fp|blocked|3.3|12.6
G|flood_spirit|2|heavy (dark)|ash_spear|tp|blocked|4.1|20.0
G|flood_spirit|2|heavy (dark)|ash_spear|was|blocked|3.9|18.9
G|flood_spirit|2|heavy (dark)|ash_spear|fp|blocked|3.2|11.9
G|flood_spirit|2|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|43.5
G|flood_spirit|2|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|47.2
G|flood_spirit|2|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|27.9
G|flood_spirit|2|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|47.0
G|flood_spirit|2|heavy, turns to sweep|arming_sword|was|guard_break|0.0|46.3
G|flood_spirit|2|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|29.3
G|flood_spirit|2|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|43.2
G|flood_spirit|2|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|45.0
G|flood_spirit|2|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|31.5
G|flood_spirit|2|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|45.0
G|flood_spirit|2|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|46.0
G|flood_spirit|2|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|29.9
G|flood_spirit|2|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|44.4
G|flood_spirit|2|heavy, turns to sweep|ash_spear|was|guard_break|0.0|44.2
G|flood_spirit|2|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|27.6
G|basilisk|1|plain|arming_sword+shield|tp|blocked|1.8|8.6
G|basilisk|1|plain|arming_sword+shield|was|blocked|1.8|8.6
G|basilisk|1|plain|arming_sword+shield|fp|blocked|1.4|5.3
G|basilisk|1|plain|arming_sword|tp|blocked|1.7|8.4
G|basilisk|1|plain|arming_sword|was|blocked|1.6|7.9
G|basilisk|1|plain|arming_sword|fp|blocked|1.3|5.0
G|basilisk|1|plain|rondel_dagger|tp|blocked|1.6|7.9
G|basilisk|1|plain|rondel_dagger|was|blocked|1.7|8.1
G|basilisk|1|plain|rondel_dagger|fp|blocked|1.4|5.6
G|basilisk|1|plain|great_dane_axe|tp|blocked|1.6|8.0
G|basilisk|1|plain|great_dane_axe|was|blocked|1.6|7.9
G|basilisk|1|plain|great_dane_axe|fp|blocked|1.3|5.1
G|basilisk|1|plain|ash_spear|tp|blocked|1.6|8.0
G|basilisk|1|plain|ash_spear|was|blocked|1.6|7.8
G|basilisk|1|plain|ash_spear|fp|blocked|1.3|4.7
G|basilisk|1|heavy|arming_sword+shield|tp|blocked|2.9|14.0
G|basilisk|1|heavy|arming_sword+shield|was|blocked|3.1|15.3
G|basilisk|1|heavy|arming_sword+shield|fp|blocked|2.5|9.4
G|basilisk|1|heavy|arming_sword|tp|blocked|3.0|14.6
G|basilisk|1|heavy|arming_sword|was|blocked|3.1|15.0
G|basilisk|1|heavy|arming_sword|fp|blocked|2.3|8.9
G|basilisk|1|heavy|rondel_dagger|tp|blocked|3.2|15.3
G|basilisk|1|heavy|rondel_dagger|was|blocked|2.9|14.2
G|basilisk|1|heavy|rondel_dagger|fp|blocked|2.4|9.7
G|basilisk|1|heavy|great_dane_axe|tp|blocked|3.0|14.6
G|basilisk|1|heavy|great_dane_axe|was|blocked|3.0|14.5
G|basilisk|1|heavy|great_dane_axe|fp|blocked|2.3|9.1
G|basilisk|1|heavy|ash_spear|tp|blocked|3.0|14.5
G|basilisk|1|heavy|ash_spear|was|blocked|2.9|14.3
G|basilisk|1|heavy|ash_spear|fp|blocked|2.3|8.5
G|basilisk|2|plain|arming_sword+shield|tp|blocked|1.8|8.7
G|basilisk|2|plain|arming_sword+shield|was|blocked|1.8|8.9
G|basilisk|2|plain|arming_sword+shield|fp|blocked|1.5|5.6
G|basilisk|2|plain|arming_sword|tp|blocked|1.8|8.9
G|basilisk|2|plain|arming_sword|was|blocked|1.9|9.3
G|basilisk|2|plain|arming_sword|fp|blocked|1.6|5.9
G|basilisk|2|plain|rondel_dagger|tp|blocked|1.9|9.0
G|basilisk|2|plain|rondel_dagger|was|blocked|2.0|9.5
G|basilisk|2|plain|rondel_dagger|fp|blocked|1.5|6.1
G|basilisk|2|plain|great_dane_axe|tp|blocked|2.0|9.6
G|basilisk|2|plain|great_dane_axe|was|blocked|1.9|9.1
G|basilisk|2|plain|great_dane_axe|fp|blocked|1.5|6.0
G|basilisk|2|plain|ash_spear|tp|blocked|1.9|9.2
G|basilisk|2|plain|ash_spear|was|blocked|1.9|9.1
G|basilisk|2|plain|ash_spear|fp|blocked|1.5|5.6
G|basilisk|2|sweep|arming_sword+shield|tp|guard_break|0.0|38.1
G|basilisk|2|sweep|arming_sword+shield|was|guard_break|0.0|37.2
G|basilisk|2|sweep|arming_sword+shield|fp|guard_break|0.0|23.5
G|basilisk|2|sweep|arming_sword|tp|guard_break|0.0|37.2
G|basilisk|2|sweep|arming_sword|was|guard_break|0.0|37.2
G|basilisk|2|sweep|arming_sword|fp|guard_break|0.0|22.3
G|basilisk|2|sweep|rondel_dagger|tp|guard_break|0.0|35.6
G|basilisk|2|sweep|rondel_dagger|was|guard_break|0.0|35.7
G|basilisk|2|sweep|rondel_dagger|fp|guard_break|0.0|24.8
G|basilisk|2|sweep|great_dane_axe|tp|guard_break|0.0|39.2
G|basilisk|2|sweep|great_dane_axe|was|guard_break|0.0|38.3
G|basilisk|2|sweep|great_dane_axe|fp|guard_break|0.0|22.9
G|basilisk|2|sweep|ash_spear|tp|guard_break|0.0|37.7
G|basilisk|2|sweep|ash_spear|was|guard_break|0.0|36.3
G|basilisk|2|sweep|ash_spear|fp|guard_break|0.0|22.4
G|basilisk|3|plain|arming_sword+shield|tp|blocked|2.0|9.6
G|basilisk|3|plain|arming_sword+shield|was|blocked|2.1|10.2
G|basilisk|3|plain|arming_sword+shield|fp|blocked|1.7|6.4
G|basilisk|3|plain|arming_sword|tp|blocked|2.1|10.1
G|basilisk|3|plain|arming_sword|was|blocked|2.2|10.5
G|basilisk|3|plain|arming_sword|fp|blocked|1.7|6.4
G|basilisk|3|plain|rondel_dagger|tp|blocked|2.1|10.3
G|basilisk|3|plain|rondel_dagger|was|blocked|2.2|10.5
G|basilisk|3|plain|rondel_dagger|fp|blocked|1.7|6.7
G|basilisk|3|plain|great_dane_axe|tp|blocked|2.2|10.5
G|basilisk|3|plain|great_dane_axe|was|blocked|2.2|10.5
G|basilisk|3|plain|great_dane_axe|fp|blocked|1.7|6.6
G|basilisk|3|plain|ash_spear|tp|blocked|2.2|10.5
G|basilisk|3|plain|ash_spear|was|blocked|2.0|9.9
G|basilisk|3|plain|ash_spear|fp|blocked|1.7|6.3
G|basilisk|3|sweep|arming_sword+shield|tp|guard_break|0.0|39.7
G|basilisk|3|sweep|arming_sword+shield|was|guard_break|0.0|43.1
G|basilisk|3|sweep|arming_sword+shield|fp|guard_break|0.0|25.5
G|basilisk|3|sweep|arming_sword|tp|guard_break|0.0|42.9
G|basilisk|3|sweep|arming_sword|was|guard_break|0.0|42.3
G|basilisk|3|sweep|arming_sword|fp|guard_break|0.0|26.8
G|basilisk|3|sweep|rondel_dagger|tp|guard_break|0.0|39.4
G|basilisk|3|sweep|rondel_dagger|was|guard_break|0.0|41.1
G|basilisk|3|sweep|rondel_dagger|fp|guard_break|0.0|28.8
G|basilisk|3|sweep|great_dane_axe|tp|guard_break|0.0|41.1
G|basilisk|3|sweep|great_dane_axe|was|guard_break|0.0|42.0
G|basilisk|3|sweep|great_dane_axe|fp|guard_break|0.0|27.3
G|basilisk|3|sweep|ash_spear|tp|guard_break|0.0|40.5
G|basilisk|3|sweep|ash_spear|was|guard_break|0.0|40.4
G|basilisk|3|sweep|ash_spear|fp|guard_break|0.0|25.2
G|basilisk|3|sweep, turns to heavy|arming_sword+shield|tp|blocked|3.9|18.9
G|basilisk|3|sweep, turns to heavy|arming_sword+shield|was|blocked|3.8|18.4
G|basilisk|3|sweep, turns to heavy|arming_sword+shield|fp|blocked|2.9|11.0
G|basilisk|3|sweep, turns to heavy|arming_sword|tp|blocked|3.6|17.6
G|basilisk|3|sweep, turns to heavy|arming_sword|was|blocked|3.8|18.7
G|basilisk|3|sweep, turns to heavy|arming_sword|fp|blocked|2.9|10.9
G|basilisk|3|sweep, turns to heavy|rondel_dagger|tp|blocked|3.9|18.8
G|basilisk|3|sweep, turns to heavy|rondel_dagger|was|blocked|3.7|18.1
G|basilisk|3|sweep, turns to heavy|rondel_dagger|fp|blocked|2.9|11.7
G|basilisk|3|sweep, turns to heavy|great_dane_axe|tp|blocked|3.9|18.8
G|basilisk|3|sweep, turns to heavy|great_dane_axe|was|blocked|3.9|19.0
G|basilisk|3|sweep, turns to heavy|great_dane_axe|fp|blocked|3.1|12.1
G|basilisk|3|sweep, turns to heavy|ash_spear|tp|blocked|3.6|17.4
G|basilisk|3|sweep, turns to heavy|ash_spear|was|blocked|3.7|18.2
G|basilisk|3|sweep, turns to heavy|ash_spear|fp|blocked|3.0|11.2
G|hive_queen|1|plain|arming_sword+shield|tp|blocked|1.2|5.9
G|hive_queen|1|plain|arming_sword+shield|was|blocked|1.2|5.9
G|hive_queen|1|plain|arming_sword+shield|fp|blocked|0.9|3.4
G|hive_queen|1|plain|arming_sword|tp|blocked|1.1|5.4
G|hive_queen|1|plain|arming_sword|was|blocked|1.2|5.8
G|hive_queen|1|plain|arming_sword|fp|blocked|0.9|3.4
G|hive_queen|1|plain|rondel_dagger|tp|blocked|1.1|5.5
G|hive_queen|1|plain|rondel_dagger|was|blocked|1.1|5.4
G|hive_queen|1|plain|rondel_dagger|fp|blocked|1.0|3.9
G|hive_queen|1|plain|great_dane_axe|tp|blocked|1.1|5.6
G|hive_queen|1|plain|great_dane_axe|was|blocked|1.1|5.4
G|hive_queen|1|plain|great_dane_axe|fp|blocked|0.9|3.4
G|hive_queen|1|plain|ash_spear|tp|blocked|1.1|5.6
G|hive_queen|1|plain|ash_spear|was|blocked|1.1|5.4
G|hive_queen|1|plain|ash_spear|fp|blocked|0.9|3.3
G|hive_queen|1|sweep|arming_sword+shield|tp|guard_break|0.0|21.9
G|hive_queen|1|sweep|arming_sword+shield|was|guard_break|0.0|22.6
G|hive_queen|1|sweep|arming_sword+shield|fp|guard_break|0.0|14.8
G|hive_queen|1|sweep|arming_sword|tp|guard_break|0.0|23.9
G|hive_queen|1|sweep|arming_sword|was|guard_break|0.0|22.9
G|hive_queen|1|sweep|arming_sword|fp|guard_break|0.0|15.0
G|hive_queen|1|sweep|rondel_dagger|tp|guard_break|0.0|23.4
G|hive_queen|1|sweep|rondel_dagger|was|guard_break|0.0|23.6
G|hive_queen|1|sweep|rondel_dagger|fp|guard_break|0.0|16.0
G|hive_queen|1|sweep|great_dane_axe|tp|guard_break|0.0|21.9
G|hive_queen|1|sweep|great_dane_axe|was|guard_break|0.0|23.7
G|hive_queen|1|sweep|great_dane_axe|fp|guard_break|0.0|15.3
G|hive_queen|1|sweep|ash_spear|tp|guard_break|0.0|23.5
G|hive_queen|1|sweep|ash_spear|was|guard_break|0.0|23.0
G|hive_queen|1|sweep|ash_spear|fp|guard_break|0.0|14.2
G|hive_queen|1|heavy|arming_sword+shield|tp|blocked|2.0|9.6
G|hive_queen|1|heavy|arming_sword+shield|was|blocked|2.0|9.7
G|hive_queen|1|heavy|arming_sword+shield|fp|blocked|1.7|6.3
G|hive_queen|1|heavy|arming_sword|tp|blocked|2.1|10.3
G|hive_queen|1|heavy|arming_sword|was|blocked|2.1|10.3
G|hive_queen|1|heavy|arming_sword|fp|blocked|1.6|6.1
G|hive_queen|1|heavy|rondel_dagger|tp|blocked|2.2|10.5
G|hive_queen|1|heavy|rondel_dagger|was|blocked|2.1|10.3
G|hive_queen|1|heavy|rondel_dagger|fp|blocked|1.7|7.0
G|hive_queen|1|heavy|great_dane_axe|tp|blocked|2.2|10.5
G|hive_queen|1|heavy|great_dane_axe|was|blocked|2.0|9.7
G|hive_queen|1|heavy|great_dane_axe|fp|blocked|1.7|6.7
G|hive_queen|1|heavy|ash_spear|tp|blocked|2.1|10.0
G|hive_queen|1|heavy|ash_spear|was|blocked|2.2|10.5
G|hive_queen|1|heavy|ash_spear|fp|blocked|1.7|6.2
G|hive_queen|2|plain (dark)|arming_sword+shield|tp|blocked|1.4|7.0
G|hive_queen|2|plain (dark)|arming_sword+shield|was|blocked|1.3|6.4
G|hive_queen|2|plain (dark)|arming_sword+shield|fp|blocked|1.1|4.2
G|hive_queen|2|plain (dark)|arming_sword|tp|blocked|1.4|7.0
G|hive_queen|2|plain (dark)|arming_sword|was|blocked|1.4|6.7
G|hive_queen|2|plain (dark)|arming_sword|fp|blocked|1.1|4.3
G|hive_queen|2|plain (dark)|rondel_dagger|tp|blocked|1.4|7.0
G|hive_queen|2|plain (dark)|rondel_dagger|was|blocked|1.4|6.6
G|hive_queen|2|plain (dark)|rondel_dagger|fp|blocked|1.1|4.4
G|hive_queen|2|plain (dark)|great_dane_axe|tp|blocked|1.4|6.9
G|hive_queen|2|plain (dark)|great_dane_axe|was|blocked|1.4|7.0
G|hive_queen|2|plain (dark)|great_dane_axe|fp|blocked|1.1|4.3
G|hive_queen|2|plain (dark)|ash_spear|tp|blocked|1.3|6.5
G|hive_queen|2|plain (dark)|ash_spear|was|blocked|1.4|6.8
G|hive_queen|2|plain (dark)|ash_spear|fp|blocked|1.1|4.2
G|hive_queen|2|heavy (dark)|arming_sword+shield|tp|blocked|2.4|11.6
G|hive_queen|2|heavy (dark)|arming_sword+shield|was|blocked|2.4|11.6
G|hive_queen|2|heavy (dark)|arming_sword+shield|fp|blocked|1.8|6.8
G|hive_queen|2|heavy (dark)|arming_sword|tp|blocked|2.2|10.7
G|hive_queen|2|heavy (dark)|arming_sword|was|blocked|2.3|11.3
G|hive_queen|2|heavy (dark)|arming_sword|fp|blocked|1.9|7.2
G|hive_queen|2|heavy (dark)|rondel_dagger|tp|blocked|2.4|11.6
G|hive_queen|2|heavy (dark)|rondel_dagger|was|blocked|2.4|11.7
G|hive_queen|2|heavy (dark)|rondel_dagger|fp|blocked|1.8|7.4
G|hive_queen|2|heavy (dark)|great_dane_axe|tp|blocked|2.4|11.7
G|hive_queen|2|heavy (dark)|great_dane_axe|was|blocked|2.2|10.9
G|hive_queen|2|heavy (dark)|great_dane_axe|fp|blocked|1.8|7.1
G|hive_queen|2|heavy (dark)|ash_spear|tp|blocked|2.2|10.8
G|hive_queen|2|heavy (dark)|ash_spear|was|blocked|2.3|11.1
G|hive_queen|2|heavy (dark)|ash_spear|fp|blocked|1.8|6.6
G|hive_queen|2|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|28.0
G|hive_queen|2|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|28.0
G|hive_queen|2|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|16.4
G|hive_queen|2|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|26.6
G|hive_queen|2|heavy, turns to sweep|arming_sword|was|guard_break|0.0|26.4
G|hive_queen|2|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|16.8
G|hive_queen|2|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|28.8
G|hive_queen|2|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|28.8
G|hive_queen|2|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|18.6
G|hive_queen|2|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|28.2
G|hive_queen|2|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|26.9
G|hive_queen|2|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|18.2
G|hive_queen|2|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|26.4
G|hive_queen|2|heavy, turns to sweep|ash_spear|was|guard_break|0.0|26.5
G|hive_queen|2|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|16.0
G|rime_wight|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|rime_wight|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|rime_wight|1|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|rime_wight|1|plain|arming_sword|tp|blocked|2.0|9.9
G|rime_wight|1|plain|arming_sword|was|blocked|1.9|9.3
G|rime_wight|1|plain|arming_sword|fp|blocked|1.6|5.9
G|rime_wight|1|plain|rondel_dagger|tp|blocked|1.9|9.3
G|rime_wight|1|plain|rondel_dagger|was|blocked|2.0|9.6
G|rime_wight|1|plain|rondel_dagger|fp|blocked|1.6|6.6
G|rime_wight|1|plain|great_dane_axe|tp|blocked|1.9|9.4
G|rime_wight|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|rime_wight|1|plain|great_dane_axe|fp|blocked|1.6|6.1
G|rime_wight|1|plain|ash_spear|tp|blocked|1.9|9.4
G|rime_wight|1|plain|ash_spear|was|blocked|1.9|9.2
G|rime_wight|1|plain|ash_spear|fp|blocked|1.5|5.5
G|rime_wight|1|heavy|arming_sword+shield|tp|blocked|3.4|16.5
G|rime_wight|1|heavy|arming_sword+shield|was|blocked|3.7|18.0
G|rime_wight|1|heavy|arming_sword+shield|fp|blocked|2.9|11.0
G|rime_wight|1|heavy|arming_sword|tp|blocked|3.5|17.2
G|rime_wight|1|heavy|arming_sword|was|blocked|3.6|17.6
G|rime_wight|1|heavy|arming_sword|fp|blocked|2.8|10.5
G|rime_wight|1|heavy|rondel_dagger|tp|blocked|3.7|18.0
G|rime_wight|1|heavy|rondel_dagger|was|blocked|3.4|16.7
G|rime_wight|1|heavy|rondel_dagger|fp|blocked|2.8|11.4
G|rime_wight|1|heavy|great_dane_axe|tp|blocked|3.5|17.2
G|rime_wight|1|heavy|great_dane_axe|was|blocked|3.5|17.1
G|rime_wight|1|heavy|great_dane_axe|fp|blocked|2.8|10.7
G|rime_wight|1|heavy|ash_spear|tp|blocked|3.5|17.1
G|rime_wight|1|heavy|ash_spear|was|blocked|3.5|16.8
G|rime_wight|1|heavy|ash_spear|fp|blocked|2.7|10.0
G|rime_wight|2|plain|arming_sword+shield|tp|blocked|2.2|10.5
G|rime_wight|2|plain|arming_sword+shield|was|blocked|2.2|10.8
G|rime_wight|2|plain|arming_sword+shield|fp|blocked|1.8|6.8
G|rime_wight|2|plain|arming_sword|tp|blocked|2.2|10.8
G|rime_wight|2|plain|arming_sword|was|blocked|2.3|11.3
G|rime_wight|2|plain|arming_sword|fp|blocked|1.9|7.1
G|rime_wight|2|plain|rondel_dagger|tp|blocked|2.2|10.9
G|rime_wight|2|plain|rondel_dagger|was|blocked|2.4|11.5
G|rime_wight|2|plain|rondel_dagger|fp|blocked|1.8|7.4
G|rime_wight|2|plain|great_dane_axe|tp|blocked|2.4|11.6
G|rime_wight|2|plain|great_dane_axe|was|blocked|2.3|11.0
G|rime_wight|2|plain|great_dane_axe|fp|blocked|1.9|7.2
G|rime_wight|2|plain|ash_spear|tp|blocked|2.3|11.2
G|rime_wight|2|plain|ash_spear|was|blocked|2.3|11.0
G|rime_wight|2|plain|ash_spear|fp|blocked|1.8|6.8
G|rime_wight|2|sweep|arming_sword+shield|tp|guard_break|0.0|46.1
G|rime_wight|2|sweep|arming_sword+shield|was|guard_break|0.0|45.7
G|rime_wight|2|sweep|arming_sword+shield|fp|guard_break|0.0|28.3
G|rime_wight|2|sweep|arming_sword|tp|guard_break|0.0|45.0
G|rime_wight|2|sweep|arming_sword|was|guard_break|0.0|43.7
G|rime_wight|2|sweep|arming_sword|fp|guard_break|0.0|29.2
G|rime_wight|2|sweep|rondel_dagger|tp|guard_break|0.0|45.1
G|rime_wight|2|sweep|rondel_dagger|was|guard_break|0.0|45.4
G|rime_wight|2|sweep|rondel_dagger|fp|guard_break|0.0|31.3
G|rime_wight|2|sweep|great_dane_axe|tp|guard_break|0.0|45.6
G|rime_wight|2|sweep|great_dane_axe|was|guard_break|0.0|46.7
G|rime_wight|2|sweep|great_dane_axe|fp|guard_break|0.0|29.6
G|rime_wight|2|sweep|ash_spear|tp|guard_break|0.0|43.3
G|rime_wight|2|sweep|ash_spear|was|guard_break|0.0|45.3
G|rime_wight|2|sweep|ash_spear|fp|guard_break|0.0|27.0
G|rime_wight|2|heavy|arming_sword+shield|tp|blocked|3.8|18.5
G|rime_wight|2|heavy|arming_sword+shield|was|blocked|3.9|19.0
G|rime_wight|2|heavy|arming_sword+shield|fp|blocked|3.3|12.4
G|rime_wight|2|heavy|arming_sword|tp|blocked|4.0|19.7
G|rime_wight|2|heavy|arming_sword|was|blocked|3.9|18.7
G|rime_wight|2|heavy|arming_sword|fp|blocked|3.0|11.4
G|rime_wight|2|heavy|rondel_dagger|tp|blocked|4.1|19.9
G|rime_wight|2|heavy|rondel_dagger|was|blocked|4.1|20.1
G|rime_wight|2|heavy|rondel_dagger|fp|blocked|3.2|13.0
G|rime_wight|2|heavy|great_dane_axe|tp|blocked|4.1|20.1
G|rime_wight|2|heavy|great_dane_axe|was|blocked|3.9|19.1
G|rime_wight|2|heavy|great_dane_axe|fp|blocked|3.3|12.6
G|rime_wight|2|heavy|ash_spear|tp|blocked|4.1|20.0
G|rime_wight|2|heavy|ash_spear|was|blocked|4.0|19.6
G|rime_wight|2|heavy|ash_spear|fp|blocked|3.2|11.8
G|rime_wight|3|plain (dark)|arming_sword+shield|tp|blocked|2.6|12.5
G|rime_wight|3|plain (dark)|arming_sword+shield|was|blocked|2.5|12.2
G|rime_wight|3|plain (dark)|arming_sword+shield|fp|blocked|1.9|7.3
G|rime_wight|3|plain (dark)|arming_sword|tp|blocked|2.5|12.0
G|rime_wight|3|plain (dark)|arming_sword|was|blocked|2.4|11.8
G|rime_wight|3|plain (dark)|arming_sword|fp|blocked|2.0|7.4
G|rime_wight|3|plain (dark)|rondel_dagger|tp|blocked|2.5|12.0
G|rime_wight|3|plain (dark)|rondel_dagger|was|blocked|2.6|12.5
G|rime_wight|3|plain (dark)|rondel_dagger|fp|blocked|2.1|8.4
G|rime_wight|3|plain (dark)|great_dane_axe|tp|blocked|2.6|12.5
G|rime_wight|3|plain (dark)|great_dane_axe|was|blocked|2.5|12.3
G|rime_wight|3|plain (dark)|great_dane_axe|fp|blocked|2.0|7.7
G|rime_wight|3|plain (dark)|ash_spear|tp|blocked|2.4|11.8
G|rime_wight|3|plain (dark)|ash_spear|was|blocked|2.6|12.5
G|rime_wight|3|plain (dark)|ash_spear|fp|blocked|2.0|7.4
G|rime_wight|3|heavy (dark)|arming_sword+shield|tp|blocked|4.1|20.0
G|rime_wight|3|heavy (dark)|arming_sword+shield|was|blocked|4.0|19.4
G|rime_wight|3|heavy (dark)|arming_sword+shield|fp|blocked|3.1|11.6
G|rime_wight|3|heavy (dark)|arming_sword|tp|blocked|3.8|18.6
G|rime_wight|3|heavy (dark)|arming_sword|was|blocked|4.1|19.8
G|rime_wight|3|heavy (dark)|arming_sword|fp|blocked|3.0|11.5
G|rime_wight|3|heavy (dark)|rondel_dagger|tp|blocked|4.1|19.9
G|rime_wight|3|heavy (dark)|rondel_dagger|was|blocked|3.9|19.1
G|rime_wight|3|heavy (dark)|rondel_dagger|fp|blocked|3.1|12.4
G|rime_wight|3|heavy (dark)|great_dane_axe|tp|blocked|4.1|19.9
G|rime_wight|3|heavy (dark)|great_dane_axe|was|blocked|4.1|20.1
G|rime_wight|3|heavy (dark)|great_dane_axe|fp|blocked|3.3|12.8
G|rime_wight|3|heavy (dark)|ash_spear|tp|blocked|3.8|18.4
G|rime_wight|3|heavy (dark)|ash_spear|was|blocked|4.0|19.2
G|rime_wight|3|heavy (dark)|ash_spear|fp|blocked|3.2|11.8
G|rime_wight|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|50.6
G|rime_wight|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|46.8
G|rime_wight|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|31.8
G|rime_wight|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|51.4
G|rime_wight|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|50.2
G|rime_wight|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|31.3
G|rime_wight|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|48.4
G|rime_wight|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|47.1
G|rime_wight|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|33.4
G|rime_wight|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|49.7
G|rime_wight|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|46.8
G|rime_wight|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|30.6
G|rime_wight|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|50.3
G|rime_wight|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|50.0
G|rime_wight|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|28.6
G|cult_hierophant|1|plain|arming_sword+shield|tp|blocked|1.4|6.7
G|cult_hierophant|1|plain|arming_sword+shield|was|blocked|1.3|6.4
G|cult_hierophant|1|plain|arming_sword+shield|fp|blocked|1.0|3.9
G|cult_hierophant|1|plain|arming_sword|tp|blocked|1.3|6.4
G|cult_hierophant|1|plain|arming_sword|was|blocked|1.3|6.2
G|cult_hierophant|1|plain|arming_sword|fp|blocked|1.0|3.9
G|cult_hierophant|1|plain|rondel_dagger|tp|blocked|1.3|6.1
G|cult_hierophant|1|plain|rondel_dagger|was|blocked|1.4|6.7
G|cult_hierophant|1|plain|rondel_dagger|fp|blocked|1.1|4.3
G|cult_hierophant|1|plain|great_dane_axe|tp|blocked|1.3|6.2
G|cult_hierophant|1|plain|great_dane_axe|was|blocked|1.3|6.2
G|cult_hierophant|1|plain|great_dane_axe|fp|blocked|1.1|4.1
G|cult_hierophant|1|plain|ash_spear|tp|blocked|1.3|6.3
G|cult_hierophant|1|plain|ash_spear|was|blocked|1.3|6.1
G|cult_hierophant|1|plain|ash_spear|fp|blocked|1.0|3.8
G|cult_hierophant|1|heavy|arming_sword+shield|tp|blocked|2.3|11.4
G|cult_hierophant|1|heavy|arming_sword+shield|was|blocked|2.5|12.0
G|cult_hierophant|1|heavy|arming_sword+shield|fp|blocked|1.9|7.3
G|cult_hierophant|1|heavy|arming_sword|tp|blocked|2.4|11.6
G|cult_hierophant|1|heavy|arming_sword|was|blocked|2.4|11.6
G|cult_hierophant|1|heavy|arming_sword|fp|blocked|1.9|7.3
G|cult_hierophant|1|heavy|rondel_dagger|tp|blocked|2.4|11.5
G|cult_hierophant|1|heavy|rondel_dagger|was|blocked|2.4|11.7
G|cult_hierophant|1|heavy|rondel_dagger|fp|blocked|1.9|7.9
G|cult_hierophant|1|heavy|great_dane_axe|tp|blocked|2.4|11.5
G|cult_hierophant|1|heavy|great_dane_axe|was|blocked|2.4|11.5
G|cult_hierophant|1|heavy|great_dane_axe|fp|blocked|1.8|7.0
G|cult_hierophant|1|heavy|ash_spear|tp|blocked|2.3|11.2
G|cult_hierophant|1|heavy|ash_spear|was|blocked|2.4|11.8
G|cult_hierophant|1|heavy|ash_spear|fp|blocked|1.9|7.0
G|cult_hierophant|2|plain|arming_sword+shield|tp|blocked|1.5|7.2
G|cult_hierophant|2|plain|arming_sword+shield|was|blocked|1.5|7.3
G|cult_hierophant|2|plain|arming_sword+shield|fp|blocked|1.1|4.4
G|cult_hierophant|2|plain|arming_sword|tp|blocked|1.5|7.2
G|cult_hierophant|2|plain|arming_sword|was|blocked|1.4|6.7
G|cult_hierophant|2|plain|arming_sword|fp|blocked|1.2|4.6
G|cult_hierophant|2|plain|rondel_dagger|tp|blocked|1.5|7.4
G|cult_hierophant|2|plain|rondel_dagger|was|blocked|1.5|7.2
G|cult_hierophant|2|plain|rondel_dagger|fp|blocked|1.2|4.8
G|cult_hierophant|2|plain|great_dane_axe|tp|blocked|1.5|7.3
G|cult_hierophant|2|plain|great_dane_axe|was|blocked|1.4|6.8
G|cult_hierophant|2|plain|great_dane_axe|fp|blocked|1.1|4.4
G|cult_hierophant|2|plain|ash_spear|tp|blocked|1.4|7.0
G|cult_hierophant|2|plain|ash_spear|was|blocked|1.5|7.4
G|cult_hierophant|2|plain|ash_spear|fp|blocked|1.2|4.3
G|cult_hierophant|3|plain (dark)|arming_sword+shield|tp|blocked|1.5|7.5
G|cult_hierophant|3|plain (dark)|arming_sword+shield|was|blocked|1.6|7.9
G|cult_hierophant|3|plain (dark)|arming_sword+shield|fp|blocked|1.3|4.9
G|cult_hierophant|3|plain (dark)|arming_sword|tp|blocked|1.5|7.5
G|cult_hierophant|3|plain (dark)|arming_sword|was|blocked|1.5|7.4
G|cult_hierophant|3|plain (dark)|arming_sword|fp|blocked|1.3|4.8
G|cult_hierophant|3|plain (dark)|rondel_dagger|tp|blocked|1.6|8.0
G|cult_hierophant|3|plain (dark)|rondel_dagger|was|blocked|1.7|8.0
G|cult_hierophant|3|plain (dark)|rondel_dagger|fp|blocked|1.3|5.1
G|cult_hierophant|3|plain (dark)|great_dane_axe|tp|blocked|1.6|7.9
G|cult_hierophant|3|plain (dark)|great_dane_axe|was|blocked|1.5|7.3
G|cult_hierophant|3|plain (dark)|great_dane_axe|fp|blocked|1.3|5.1
G|cult_hierophant|3|plain (dark)|ash_spear|tp|blocked|1.7|8.0
G|cult_hierophant|3|plain (dark)|ash_spear|was|blocked|1.6|7.8
G|cult_hierophant|3|plain (dark)|ash_spear|fp|blocked|1.3|4.7
G|cult_hierophant|3|sweep (dark)|arming_sword+shield|tp|guard_break|0.0|31.0
G|cult_hierophant|3|sweep (dark)|arming_sword+shield|was|guard_break|0.0|32.0
G|cult_hierophant|3|sweep (dark)|arming_sword+shield|fp|guard_break|0.0|19.9
G|cult_hierophant|3|sweep (dark)|arming_sword|tp|guard_break|0.0|31.1
G|cult_hierophant|3|sweep (dark)|arming_sword|was|guard_break|0.0|32.2
G|cult_hierophant|3|sweep (dark)|arming_sword|fp|guard_break|0.0|18.7
G|cult_hierophant|3|sweep (dark)|rondel_dagger|tp|guard_break|0.0|33.0
G|cult_hierophant|3|sweep (dark)|rondel_dagger|was|guard_break|0.0|30.0
G|cult_hierophant|3|sweep (dark)|rondel_dagger|fp|guard_break|0.0|22.0
G|cult_hierophant|3|sweep (dark)|great_dane_axe|tp|guard_break|0.0|30.1
G|cult_hierophant|3|sweep (dark)|great_dane_axe|was|guard_break|0.0|31.0
G|cult_hierophant|3|sweep (dark)|great_dane_axe|fp|guard_break|0.0|19.2
G|cult_hierophant|3|sweep (dark)|ash_spear|tp|guard_break|0.0|32.2
G|cult_hierophant|3|sweep (dark)|ash_spear|was|guard_break|0.0|31.6
G|cult_hierophant|3|sweep (dark)|ash_spear|fp|guard_break|0.0|19.8
G|cult_hierophant|3|heavy (dark)|arming_sword+shield|tp|blocked|2.5|12.2
G|cult_hierophant|3|heavy (dark)|arming_sword+shield|was|blocked|2.5|12.3
G|cult_hierophant|3|heavy (dark)|arming_sword+shield|fp|blocked|2.1|8.1
G|cult_hierophant|3|heavy (dark)|arming_sword|tp|blocked|2.5|12.3
G|cult_hierophant|3|heavy (dark)|arming_sword|was|blocked|2.6|12.6
G|cult_hierophant|3|heavy (dark)|arming_sword|fp|blocked|2.2|8.2
G|cult_hierophant|3|heavy (dark)|rondel_dagger|tp|blocked|2.5|12.3
G|cult_hierophant|3|heavy (dark)|rondel_dagger|was|blocked|2.5|12.3
G|cult_hierophant|3|heavy (dark)|rondel_dagger|fp|blocked|2.2|8.8
G|cult_hierophant|3|heavy (dark)|great_dane_axe|tp|blocked|2.7|13.2
G|cult_hierophant|3|heavy (dark)|great_dane_axe|was|blocked|2.7|13.3
G|cult_hierophant|3|heavy (dark)|great_dane_axe|fp|blocked|2.0|7.8
G|cult_hierophant|3|heavy (dark)|ash_spear|tp|blocked|2.7|13.1
G|cult_hierophant|3|heavy (dark)|ash_spear|was|blocked|2.6|12.5
G|cult_hierophant|3|heavy (dark)|ash_spear|fp|blocked|2.2|8.1
G|cult_hierophant|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|32.2
G|cult_hierophant|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|30.9
G|cult_hierophant|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|18.7
G|cult_hierophant|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|30.8
G|cult_hierophant|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|31.5
G|cult_hierophant|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|19.6
G|cult_hierophant|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|31.8
G|cult_hierophant|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|30.0
G|cult_hierophant|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|21.3
G|cult_hierophant|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|32.5
G|cult_hierophant|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|31.9
G|cult_hierophant|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|20.3
G|cult_hierophant|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|31.1
G|cult_hierophant|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|33.0
G|cult_hierophant|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|19.0
  [PASS] BV0 the bosses could be stood before (9) -- []
  [PASS] BV1 tp -- []
  [PASS] BV1 eq -- []
  [PASS] BV2 tp -- []
  [PASS] BV2 eq -- []
  [PASS] BV3 tp -- []
  [PASS] BV3 eq -- []
```

guard_part_2_of_3:
```
G|bone_lich|1|plain|arming_sword+shield|tp|blocked|1.5|7.3
G|bone_lich|1|plain|arming_sword+shield|was|blocked|1.6|7.7
G|bone_lich|1|plain|arming_sword+shield|fp|blocked|1.3|4.9
G|bone_lich|1|plain|arming_sword|tp|blocked|1.6|7.7
G|bone_lich|1|plain|arming_sword|was|blocked|1.6|7.6
G|bone_lich|1|plain|arming_sword|fp|blocked|1.2|4.7
G|bone_lich|1|plain|rondel_dagger|tp|blocked|1.6|7.6
G|bone_lich|1|plain|rondel_dagger|was|blocked|1.7|8.1
G|bone_lich|1|plain|rondel_dagger|fp|blocked|1.3|5.1
G|bone_lich|1|plain|great_dane_axe|tp|blocked|1.5|7.5
G|bone_lich|1|plain|great_dane_axe|was|blocked|1.6|7.7
G|bone_lich|1|plain|great_dane_axe|fp|blocked|1.3|5.0
G|bone_lich|1|plain|ash_spear|tp|blocked|1.5|7.5
G|bone_lich|1|plain|ash_spear|was|blocked|1.6|7.8
G|bone_lich|1|plain|ash_spear|fp|blocked|1.3|4.7
G|bone_lich|1|heavy|arming_sword+shield|tp|blocked|2.9|14.2
G|bone_lich|1|heavy|arming_sword+shield|was|blocked|2.8|13.7
G|bone_lich|1|heavy|arming_sword+shield|fp|blocked|2.2|8.4
G|bone_lich|1|heavy|arming_sword|tp|blocked|2.7|13.3
G|bone_lich|1|heavy|arming_sword|was|blocked|2.9|13.9
G|bone_lich|1|heavy|arming_sword|fp|blocked|2.3|8.9
G|bone_lich|1|heavy|rondel_dagger|tp|blocked|2.9|13.9
G|bone_lich|1|heavy|rondel_dagger|was|blocked|2.9|14.2
G|bone_lich|1|heavy|rondel_dagger|fp|blocked|2.2|9.1
G|bone_lich|1|heavy|great_dane_axe|tp|blocked|2.7|13.3
G|bone_lich|1|heavy|great_dane_axe|was|blocked|2.7|13.2
G|bone_lich|1|heavy|great_dane_axe|fp|blocked|2.2|8.6
G|bone_lich|1|heavy|ash_spear|tp|blocked|2.9|14.0
G|bone_lich|1|heavy|ash_spear|was|blocked|2.7|13.3
G|bone_lich|1|heavy|ash_spear|fp|blocked|2.1|7.9
G|bone_lich|2|plain|arming_sword+shield|tp|blocked|1.8|8.6
G|bone_lich|2|plain|arming_sword+shield|was|blocked|1.7|8.4
G|bone_lich|2|plain|arming_sword+shield|fp|blocked|1.4|5.4
G|bone_lich|2|plain|arming_sword|tp|blocked|1.8|8.6
G|bone_lich|2|plain|arming_sword|was|blocked|1.8|8.8
G|bone_lich|2|plain|arming_sword|fp|blocked|1.4|5.5
G|bone_lich|2|plain|rondel_dagger|tp|blocked|1.7|8.3
G|bone_lich|2|plain|rondel_dagger|was|blocked|1.8|8.9
G|bone_lich|2|plain|rondel_dagger|fp|blocked|1.5|5.9
G|bone_lich|2|plain|great_dane_axe|tp|blocked|1.8|9.0
G|bone_lich|2|plain|great_dane_axe|was|blocked|1.9|9.0
G|bone_lich|2|plain|great_dane_axe|fp|blocked|1.4|5.5
G|bone_lich|2|plain|ash_spear|tp|blocked|1.7|8.2
G|bone_lich|2|plain|ash_spear|was|blocked|1.8|8.9
G|bone_lich|2|plain|ash_spear|fp|blocked|1.3|5.0
G|bone_lich|3|plain|arming_sword+shield|tp|blocked|2.0|9.7
G|bone_lich|3|plain|arming_sword+shield|was|blocked|2.0|9.5
G|bone_lich|3|plain|arming_sword+shield|fp|blocked|1.5|5.9
G|bone_lich|3|plain|arming_sword|tp|blocked|2.0|9.5
G|bone_lich|3|plain|arming_sword|was|blocked|2.0|9.5
G|bone_lich|3|plain|arming_sword|fp|blocked|1.5|5.8
G|bone_lich|3|plain|rondel_dagger|tp|blocked|2.0|9.9
G|bone_lich|3|plain|rondel_dagger|was|blocked|2.0|9.8
G|bone_lich|3|plain|rondel_dagger|fp|blocked|1.6|6.6
G|bone_lich|3|plain|great_dane_axe|tp|blocked|2.0|9.6
G|bone_lich|3|plain|great_dane_axe|was|blocked|1.9|9.3
G|bone_lich|3|plain|great_dane_axe|fp|blocked|1.6|6.3
G|bone_lich|3|plain|ash_spear|tp|blocked|2.0|9.9
G|bone_lich|3|plain|ash_spear|was|blocked|2.1|10.1
G|bone_lich|3|plain|ash_spear|fp|blocked|1.5|5.6
G|bone_lich|3|sweep|arming_sword+shield|tp|guard_break|0.0|38.7
G|bone_lich|3|sweep|arming_sword+shield|was|guard_break|0.0|38.0
G|bone_lich|3|sweep|arming_sword+shield|fp|guard_break|0.0|25.4
G|bone_lich|3|sweep|arming_sword|tp|guard_break|0.0|39.3
G|bone_lich|3|sweep|arming_sword|was|guard_break|0.0|40.6
G|bone_lich|3|sweep|arming_sword|fp|guard_break|0.0|24.6
G|bone_lich|3|sweep|rondel_dagger|tp|guard_break|0.0|38.1
G|bone_lich|3|sweep|rondel_dagger|was|guard_break|0.0|39.1
G|bone_lich|3|sweep|rondel_dagger|fp|guard_break|0.0|27.3
G|bone_lich|3|sweep|great_dane_axe|tp|guard_break|0.0|37.8
G|bone_lich|3|sweep|great_dane_axe|was|guard_break|0.0|38.9
G|bone_lich|3|sweep|great_dane_axe|fp|guard_break|0.0|24.1
G|bone_lich|3|sweep|ash_spear|tp|guard_break|0.0|40.0
G|bone_lich|3|sweep|ash_spear|was|guard_break|0.0|38.9
G|bone_lich|3|sweep|ash_spear|fp|guard_break|0.0|24.5
G|bone_lich|3|heavy|arming_sword+shield|tp|blocked|3.6|17.3
G|bone_lich|3|heavy|arming_sword+shield|was|blocked|3.7|17.9
G|bone_lich|3|heavy|arming_sword+shield|fp|blocked|3.0|11.3
G|bone_lich|3|heavy|arming_sword|tp|blocked|3.6|17.3
G|bone_lich|3|heavy|arming_sword|was|blocked|3.5|17.1
G|bone_lich|3|heavy|arming_sword|fp|blocked|3.0|11.3
G|bone_lich|3|heavy|rondel_dagger|tp|blocked|3.6|17.4
G|bone_lich|3|heavy|rondel_dagger|was|blocked|3.5|17.2
G|bone_lich|3|heavy|rondel_dagger|fp|blocked|2.8|11.3
G|bone_lich|3|heavy|great_dane_axe|tp|blocked|3.4|16.5
G|bone_lich|3|heavy|great_dane_axe|was|blocked|3.6|17.5
G|bone_lich|3|heavy|great_dane_axe|fp|blocked|2.7|10.5
G|bone_lich|3|heavy|ash_spear|tp|blocked|3.5|16.9
G|bone_lich|3|heavy|ash_spear|was|blocked|3.5|17.0
G|bone_lich|3|heavy|ash_spear|fp|blocked|2.9|10.7
G|bone_lich|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|41.1
G|bone_lich|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|40.8
G|bone_lich|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|25.0
G|bone_lich|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|38.1
G|bone_lich|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|38.2
G|bone_lich|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|24.2
G|bone_lich|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|37.6
G|bone_lich|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|38.2
G|bone_lich|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|26.0
G|bone_lich|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|37.6
G|bone_lich|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|39.2
G|bone_lich|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|25.7
G|bone_lich|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|41.1
G|bone_lich|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|39.4
G|bone_lich|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|23.4
  [PASS] BVF planted: a dodge that protects for no time is noticed
G|forge_thrall|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|forge_thrall|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|forge_thrall|1|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|forge_thrall|1|plain|arming_sword|tp|blocked|2.0|9.9
G|forge_thrall|1|plain|arming_sword|was|blocked|1.9|9.3
G|forge_thrall|1|plain|arming_sword|fp|blocked|1.6|5.9
G|forge_thrall|1|plain|rondel_dagger|tp|blocked|1.9|9.3
G|forge_thrall|1|plain|rondel_dagger|was|blocked|2.0|9.6
G|forge_thrall|1|plain|rondel_dagger|fp|blocked|1.6|6.6
G|forge_thrall|1|plain|great_dane_axe|tp|blocked|1.9|9.4
G|forge_thrall|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|forge_thrall|1|plain|great_dane_axe|fp|blocked|1.6|6.1
G|forge_thrall|1|plain|ash_spear|tp|blocked|1.9|9.4
G|forge_thrall|1|plain|ash_spear|was|blocked|1.9|9.2
G|forge_thrall|1|plain|ash_spear|fp|blocked|1.5|5.5
G|forge_thrall|1|sweep|arming_sword+shield|tp|guard_break|0.0|37.6
G|forge_thrall|1|sweep|arming_sword+shield|was|guard_break|0.0|40.0
G|forge_thrall|1|sweep|arming_sword+shield|fp|guard_break|0.0|25.0
G|forge_thrall|1|sweep|arming_sword|tp|guard_break|0.0|41.0
G|forge_thrall|1|sweep|arming_sword|was|guard_break|0.0|39.0
G|forge_thrall|1|sweep|arming_sword|fp|guard_break|0.0|24.3
G|forge_thrall|1|sweep|rondel_dagger|tp|guard_break|0.0|38.8
G|forge_thrall|1|sweep|rondel_dagger|was|guard_break|0.0|37.9
G|forge_thrall|1|sweep|rondel_dagger|fp|guard_break|0.0|25.6
G|forge_thrall|1|sweep|great_dane_axe|tp|guard_break|0.0|38.4
G|forge_thrall|1|sweep|great_dane_axe|was|guard_break|0.0|40.6
G|forge_thrall|1|sweep|great_dane_axe|fp|guard_break|0.0|26.0
G|forge_thrall|1|sweep|ash_spear|tp|guard_break|0.0|41.2
G|forge_thrall|1|sweep|ash_spear|was|guard_break|0.0|40.5
G|forge_thrall|1|sweep|ash_spear|fp|guard_break|0.0|23.5
G|forge_thrall|1|heavy|arming_sword+shield|tp|blocked|3.6|17.6
G|forge_thrall|1|heavy|arming_sword+shield|was|blocked|3.6|17.5
G|forge_thrall|1|heavy|arming_sword+shield|fp|blocked|2.9|10.9
G|forge_thrall|1|heavy|arming_sword|tp|blocked|3.6|17.4
G|forge_thrall|1|heavy|arming_sword|was|blocked|3.6|17.3
G|forge_thrall|1|heavy|arming_sword|fp|blocked|3.0|11.3
G|forge_thrall|1|heavy|rondel_dagger|tp|blocked|3.5|17.2
G|forge_thrall|1|heavy|rondel_dagger|was|blocked|3.6|17.6
G|forge_thrall|1|heavy|rondel_dagger|fp|blocked|2.8|11.1
G|forge_thrall|1|heavy|great_dane_axe|tp|blocked|3.4|16.5
G|forge_thrall|1|heavy|great_dane_axe|was|blocked|3.7|17.9
G|forge_thrall|1|heavy|great_dane_axe|fp|blocked|2.9|11.2
G|forge_thrall|1|heavy|ash_spear|tp|blocked|3.6|17.3
G|forge_thrall|1|heavy|ash_spear|was|blocked|3.4|16.6
G|forge_thrall|1|heavy|ash_spear|fp|blocked|2.8|10.4
G|forge_thrall|2|plain|arming_sword+shield|tp|blocked|2.2|10.8
G|forge_thrall|2|plain|arming_sword+shield|was|blocked|2.3|11.0
G|forge_thrall|2|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|forge_thrall|2|plain|arming_sword|tp|blocked|2.2|10.7
G|forge_thrall|2|plain|arming_sword|was|blocked|2.2|10.6
G|forge_thrall|2|plain|arming_sword|fp|blocked|1.8|6.8
G|forge_thrall|2|plain|rondel_dagger|tp|blocked|2.2|10.6
G|forge_thrall|2|plain|rondel_dagger|was|blocked|2.2|10.9
G|forge_thrall|2|plain|rondel_dagger|fp|blocked|1.7|6.9
G|forge_thrall|2|plain|great_dane_axe|tp|blocked|2.1|10.1
G|forge_thrall|2|plain|great_dane_axe|was|blocked|2.3|11.0
G|forge_thrall|2|plain|great_dane_axe|fp|blocked|1.7|6.7
G|forge_thrall|2|plain|ash_spear|tp|blocked|2.2|10.7
G|forge_thrall|2|plain|ash_spear|was|blocked|2.2|10.5
G|forge_thrall|2|plain|ash_spear|fp|blocked|1.8|6.6
G|forge_thrall|2|heavy|arming_sword+shield|tp|blocked|3.8|18.3
G|forge_thrall|2|heavy|arming_sword+shield|was|blocked|3.9|18.9
G|forge_thrall|2|heavy|arming_sword+shield|fp|blocked|3.2|12.3
G|forge_thrall|2|heavy|arming_sword|tp|blocked|4.0|19.5
G|forge_thrall|2|heavy|arming_sword|was|blocked|3.8|18.6
G|forge_thrall|2|heavy|arming_sword|fp|blocked|3.0|11.3
G|forge_thrall|2|heavy|rondel_dagger|tp|blocked|4.1|19.7
G|forge_thrall|2|heavy|rondel_dagger|was|blocked|4.1|19.9
G|forge_thrall|2|heavy|rondel_dagger|fp|blocked|3.2|12.9
G|forge_thrall|2|heavy|great_dane_axe|tp|blocked|4.1|19.9
G|forge_thrall|2|heavy|great_dane_axe|was|blocked|3.9|18.9
G|forge_thrall|2|heavy|great_dane_axe|fp|blocked|3.2|12.4
G|forge_thrall|2|heavy|ash_spear|tp|blocked|4.1|19.8
G|forge_thrall|2|heavy|ash_spear|was|blocked|4.0|19.4
G|forge_thrall|2|heavy|ash_spear|fp|blocked|3.1|11.7
G|forge_thrall|3|plain|arming_sword+shield|tp|blocked|2.5|12.0
G|forge_thrall|3|plain|arming_sword+shield|was|blocked|2.4|11.7
G|forge_thrall|3|plain|arming_sword+shield|fp|blocked|1.8|7.0
G|forge_thrall|3|plain|arming_sword|tp|blocked|2.4|11.5
G|forge_thrall|3|plain|arming_sword|was|blocked|2.3|11.3
G|forge_thrall|3|plain|arming_sword|fp|blocked|1.9|7.1
G|forge_thrall|3|plain|rondel_dagger|tp|blocked|2.4|11.5
G|forge_thrall|3|plain|rondel_dagger|was|blocked|2.5|12.0
G|forge_thrall|3|plain|rondel_dagger|fp|blocked|2.0|8.1
G|forge_thrall|3|plain|great_dane_axe|tp|blocked|2.5|12.0
G|forge_thrall|3|plain|great_dane_axe|was|blocked|2.4|11.8
G|forge_thrall|3|plain|great_dane_axe|fp|blocked|1.9|7.3
G|forge_thrall|3|plain|ash_spear|tp|blocked|2.3|11.3
G|forge_thrall|3|plain|ash_spear|was|blocked|2.5|12.0
G|forge_thrall|3|plain|ash_spear|fp|blocked|1.9|7.1
G|forge_thrall|3|sweep|arming_sword+shield|tp|guard_break|0.0|49.1
G|forge_thrall|3|sweep|arming_sword+shield|was|guard_break|0.0|45.6
G|forge_thrall|3|sweep|arming_sword+shield|fp|guard_break|0.0|30.3
G|forge_thrall|3|sweep|arming_sword|tp|guard_break|0.0|48.7
G|forge_thrall|3|sweep|arming_sword|was|guard_break|0.0|45.7
G|forge_thrall|3|sweep|arming_sword|fp|guard_break|0.0|30.9
G|forge_thrall|3|sweep|rondel_dagger|tp|guard_break|0.0|45.2
G|forge_thrall|3|sweep|rondel_dagger|was|guard_break|0.0|48.3
G|forge_thrall|3|sweep|rondel_dagger|fp|guard_break|0.0|30.9
G|forge_thrall|3|sweep|great_dane_axe|tp|guard_break|0.0|49.1
G|forge_thrall|3|sweep|great_dane_axe|was|guard_break|0.0|45.6
G|forge_thrall|3|sweep|great_dane_axe|fp|guard_break|0.0|29.9
G|forge_thrall|3|sweep|ash_spear|tp|guard_break|0.0|46.9
G|forge_thrall|3|sweep|ash_spear|was|guard_break|0.0|47.6
G|forge_thrall|3|sweep|ash_spear|fp|guard_break|0.0|27.7
G|forge_thrall|3|heavy|arming_sword+shield|tp|blocked|4.0|19.6
G|forge_thrall|3|heavy|arming_sword+shield|was|blocked|4.0|19.6
G|forge_thrall|3|heavy|arming_sword+shield|fp|blocked|3.1|11.9
G|forge_thrall|3|heavy|arming_sword|tp|blocked|4.0|19.4
G|forge_thrall|3|heavy|arming_sword|was|blocked|4.1|20.0
G|forge_thrall|3|heavy|arming_sword|fp|blocked|3.0|11.4
G|forge_thrall|3|heavy|rondel_dagger|tp|blocked|3.9|19.0
G|forge_thrall|3|heavy|rondel_dagger|was|blocked|3.9|18.8
G|forge_thrall|3|heavy|rondel_dagger|fp|blocked|3.0|12.3
G|forge_thrall|3|heavy|great_dane_axe|tp|blocked|4.0|19.7
G|forge_thrall|3|heavy|great_dane_axe|was|blocked|3.8|18.5
G|forge_thrall|3|heavy|great_dane_axe|fp|blocked|3.2|12.4
G|forge_thrall|3|heavy|ash_spear|tp|blocked|3.8|18.3
G|forge_thrall|3|heavy|ash_spear|was|blocked|3.8|18.6
G|forge_thrall|3|heavy|ash_spear|fp|blocked|3.1|11.3
G|forge_thrall|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|49.4
G|forge_thrall|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|48.2
G|forge_thrall|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|28.7
G|forge_thrall|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|49.4
G|forge_thrall|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|45.0
G|forge_thrall|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|28.9
G|forge_thrall|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|46.6
G|forge_thrall|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|48.8
G|forge_thrall|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|32.0
G|forge_thrall|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|48.3
G|forge_thrall|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|45.8
G|forge_thrall|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|31.2
G|forge_thrall|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|49.5
G|forge_thrall|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|46.4
G|forge_thrall|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|27.3
G|pillar_troll|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|pillar_troll|1|plain|arming_sword+shield|was|blocked|1.9|9.4
G|pillar_troll|1|plain|arming_sword+shield|fp|blocked|1.6|6.2
G|pillar_troll|1|plain|arming_sword|tp|blocked|1.9|9.4
G|pillar_troll|1|plain|arming_sword|was|blocked|1.9|9.3
G|pillar_troll|1|plain|arming_sword|fp|blocked|1.6|6.0
G|pillar_troll|1|plain|rondel_dagger|tp|blocked|1.9|9.4
G|pillar_troll|1|plain|rondel_dagger|was|blocked|1.9|9.2
G|pillar_troll|1|plain|rondel_dagger|fp|blocked|1.5|6.3
G|pillar_troll|1|plain|great_dane_axe|tp|blocked|2.1|10.1
G|pillar_troll|1|plain|great_dane_axe|was|blocked|1.9|9.2
G|pillar_troll|1|plain|great_dane_axe|fp|blocked|1.6|6.0
G|pillar_troll|1|plain|ash_spear|tp|blocked|2.0|9.6
G|pillar_troll|1|plain|ash_spear|was|blocked|1.9|9.4
G|pillar_troll|1|plain|ash_spear|fp|blocked|1.6|6.0
G|pillar_troll|1|heavy|arming_sword+shield|tp|blocked|3.4|16.7
G|pillar_troll|1|heavy|arming_sword+shield|was|blocked|3.5|17.2
G|pillar_troll|1|heavy|arming_sword+shield|fp|blocked|2.9|10.9
G|pillar_troll|1|heavy|arming_sword|tp|blocked|3.5|17.1
G|pillar_troll|1|heavy|arming_sword|was|blocked|3.7|18.0
G|pillar_troll|1|heavy|arming_sword|fp|blocked|2.7|10.3
G|pillar_troll|1|heavy|rondel_dagger|tp|blocked|3.6|17.5
G|pillar_troll|1|heavy|rondel_dagger|was|blocked|3.5|16.9
G|pillar_troll|1|heavy|rondel_dagger|fp|blocked|2.8|11.4
G|pillar_troll|1|heavy|great_dane_axe|tp|blocked|3.5|17.1
G|pillar_troll|1|heavy|great_dane_axe|was|blocked|3.7|18.0
G|pillar_troll|1|heavy|great_dane_axe|fp|blocked|3.0|11.5
G|pillar_troll|1|heavy|ash_spear|tp|blocked|3.5|17.1
G|pillar_troll|1|heavy|ash_spear|was|blocked|3.6|17.5
G|pillar_troll|1|heavy|ash_spear|fp|blocked|2.7|10.1
G|pillar_troll|2|plain|arming_sword+shield|tp|blocked|2.2|10.8
G|pillar_troll|2|plain|arming_sword+shield|was|blocked|2.2|10.5
G|pillar_troll|2|plain|arming_sword+shield|fp|blocked|1.8|6.7
G|pillar_troll|2|plain|arming_sword|tp|blocked|2.2|10.5
G|pillar_troll|2|plain|arming_sword|was|blocked|2.2|10.5
G|pillar_troll|2|plain|arming_sword|fp|blocked|1.7|6.3
G|pillar_troll|2|plain|rondel_dagger|tp|blocked|2.1|10.1
G|pillar_troll|2|plain|rondel_dagger|was|blocked|2.1|10.1
G|pillar_troll|2|plain|rondel_dagger|fp|blocked|1.7|7.0
G|pillar_troll|2|plain|great_dane_axe|tp|blocked|2.3|11.1
G|pillar_troll|2|plain|great_dane_axe|was|blocked|2.2|10.8
G|pillar_troll|2|plain|great_dane_axe|fp|blocked|1.7|6.5
G|pillar_troll|2|plain|ash_spear|tp|blocked|2.2|10.7
G|pillar_troll|2|plain|ash_spear|was|blocked|2.1|10.3
G|pillar_troll|2|plain|ash_spear|fp|blocked|1.7|6.4
G|pillar_troll|2|heavy|arming_sword+shield|tp|blocked|3.7|18.1
G|pillar_troll|2|heavy|arming_sword+shield|was|blocked|3.8|18.2
G|pillar_troll|2|heavy|arming_sword+shield|fp|blocked|3.1|12.0
G|pillar_troll|2|heavy|arming_sword|tp|blocked|4.0|19.3
G|pillar_troll|2|heavy|arming_sword|was|blocked|4.0|19.5
G|pillar_troll|2|heavy|arming_sword|fp|blocked|3.0|11.4
G|pillar_troll|2|heavy|rondel_dagger|tp|blocked|4.1|19.8
G|pillar_troll|2|heavy|rondel_dagger|was|blocked|4.0|19.5
G|pillar_troll|2|heavy|rondel_dagger|fp|blocked|3.3|13.2
G|pillar_troll|2|heavy|great_dane_axe|tp|blocked|4.1|19.7
G|pillar_troll|2|heavy|great_dane_axe|was|blocked|3.8|18.3
G|pillar_troll|2|heavy|great_dane_axe|fp|blocked|3.3|12.7
G|pillar_troll|2|heavy|ash_spear|tp|blocked|3.9|18.8
G|pillar_troll|2|heavy|ash_spear|was|blocked|4.1|19.8
G|pillar_troll|2|heavy|ash_spear|fp|blocked|3.2|11.7
G|pillar_troll|3|plain|arming_sword+shield|tp|blocked|2.5|12.0
G|pillar_troll|3|plain|arming_sword+shield|was|blocked|2.3|11.0
G|pillar_troll|3|plain|arming_sword+shield|fp|blocked|1.9|7.2
G|pillar_troll|3|plain|arming_sword|tp|blocked|2.5|12.1
G|pillar_troll|3|plain|arming_sword|was|blocked|2.4|11.5
G|pillar_troll|3|plain|arming_sword|fp|blocked|1.9|7.3
G|pillar_troll|3|plain|rondel_dagger|tp|blocked|2.5|12.0
G|pillar_troll|3|plain|rondel_dagger|was|blocked|2.3|11.3
G|pillar_troll|3|plain|rondel_dagger|fp|blocked|1.9|7.5
G|pillar_troll|3|plain|great_dane_axe|tp|blocked|2.4|11.7
G|pillar_troll|3|plain|great_dane_axe|was|blocked|2.5|12.0
G|pillar_troll|3|plain|great_dane_axe|fp|blocked|1.9|7.3
G|pillar_troll|3|plain|ash_spear|tp|blocked|2.3|11.2
G|pillar_troll|3|plain|ash_spear|was|blocked|2.4|11.6
G|pillar_troll|3|plain|ash_spear|fp|blocked|1.9|7.1
G|pillar_troll|3|sweep|arming_sword+shield|tp|guard_break|0.0|48.8
G|pillar_troll|3|sweep|arming_sword+shield|was|guard_break|0.0|49.4
G|pillar_troll|3|sweep|arming_sword+shield|fp|guard_break|0.0|30.1
G|pillar_troll|3|sweep|arming_sword|tp|guard_break|0.0|48.6
G|pillar_troll|3|sweep|arming_sword|was|guard_break|0.0|46.7
G|pillar_troll|3|sweep|arming_sword|fp|guard_break|0.0|28.5
G|pillar_troll|3|sweep|rondel_dagger|tp|guard_break|0.0|46.0
G|pillar_troll|3|sweep|rondel_dagger|was|guard_break|0.0|48.0
G|pillar_troll|3|sweep|rondel_dagger|fp|guard_break|0.0|31.3
G|pillar_troll|3|sweep|great_dane_axe|tp|guard_break|0.0|48.0
G|pillar_troll|3|sweep|great_dane_axe|was|guard_break|0.0|48.0
G|pillar_troll|3|sweep|great_dane_axe|fp|guard_break|0.0|28.6
G|pillar_troll|3|sweep|ash_spear|tp|guard_break|0.0|45.6
G|pillar_troll|3|sweep|ash_spear|was|guard_break|0.0|45.3
G|pillar_troll|3|sweep|ash_spear|fp|guard_break|0.0|27.6
G|pillar_troll|3|heavy|arming_sword+shield|tp|blocked|4.1|20.1
G|pillar_troll|3|heavy|arming_sword+shield|was|blocked|4.2|20.2
G|pillar_troll|3|heavy|arming_sword+shield|fp|blocked|3.0|11.5
G|pillar_troll|3|heavy|arming_sword|tp|blocked|3.9|19.0
G|pillar_troll|3|heavy|arming_sword|was|blocked|4.1|20.1
G|pillar_troll|3|heavy|arming_sword|fp|blocked|3.2|12.3
G|pillar_troll|3|heavy|rondel_dagger|tp|blocked|3.8|18.4
G|pillar_troll|3|heavy|rondel_dagger|was|blocked|3.9|18.8
G|pillar_troll|3|heavy|rondel_dagger|fp|blocked|3.1|12.6
G|pillar_troll|3|heavy|great_dane_axe|tp|blocked|4.1|19.7
G|pillar_troll|3|heavy|great_dane_axe|was|blocked|3.8|18.4
G|pillar_troll|3|heavy|great_dane_axe|fp|blocked|3.1|12.1
G|pillar_troll|3|heavy|ash_spear|tp|blocked|4.1|19.7
G|pillar_troll|3|heavy|ash_spear|was|blocked|4.1|20.0
G|pillar_troll|3|heavy|ash_spear|fp|blocked|3.1|11.6
G|pillar_troll|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|47.6
G|pillar_troll|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|46.3
G|pillar_troll|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|29.5
G|pillar_troll|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|46.5
G|pillar_troll|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|47.9
G|pillar_troll|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|29.1
G|pillar_troll|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|47.0
G|pillar_troll|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|48.3
G|pillar_troll|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|31.9
G|pillar_troll|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|48.7
G|pillar_troll|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|46.6
G|pillar_troll|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|29.3
G|pillar_troll|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|49.4
G|pillar_troll|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|49.6
G|pillar_troll|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|28.1
G|deep_serpent|1|plain|arming_sword+shield|tp|blocked|1.7|8.1
G|deep_serpent|1|plain|arming_sword+shield|was|blocked|1.7|8.1
G|deep_serpent|1|plain|arming_sword+shield|fp|blocked|1.3|5.0
G|deep_serpent|1|plain|arming_sword|tp|blocked|1.6|7.9
G|deep_serpent|1|plain|arming_sword|was|blocked|1.5|7.5
G|deep_serpent|1|plain|arming_sword|fp|blocked|1.2|4.7
G|deep_serpent|1|plain|rondel_dagger|tp|blocked|1.5|7.5
G|deep_serpent|1|plain|rondel_dagger|was|blocked|1.6|7.7
G|deep_serpent|1|plain|rondel_dagger|fp|blocked|1.3|5.3
G|deep_serpent|1|plain|great_dane_axe|tp|blocked|1.5|7.5
G|deep_serpent|1|plain|great_dane_axe|was|blocked|1.5|7.4
G|deep_serpent|1|plain|great_dane_axe|fp|blocked|1.3|4.8
G|deep_serpent|1|plain|ash_spear|tp|blocked|1.5|7.5
G|deep_serpent|1|plain|ash_spear|was|blocked|1.5|7.3
G|deep_serpent|1|plain|ash_spear|fp|blocked|1.2|4.4
G|deep_serpent|1|sweep|arming_sword+shield|tp|guard_break|0.0|30.0
G|deep_serpent|1|sweep|arming_sword+shield|was|guard_break|0.0|31.1
G|deep_serpent|1|sweep|arming_sword+shield|fp|guard_break|0.0|19.6
G|deep_serpent|1|sweep|arming_sword|tp|guard_break|0.0|30.9
G|deep_serpent|1|sweep|arming_sword|was|guard_break|0.0|32.8
G|deep_serpent|1|sweep|arming_sword|fp|guard_break|0.0|19.0
G|deep_serpent|1|sweep|rondel_dagger|tp|guard_break|0.0|31.2
G|deep_serpent|1|sweep|rondel_dagger|was|guard_break|0.0|31.6
G|deep_serpent|1|sweep|rondel_dagger|fp|guard_break|0.0|20.7
G|deep_serpent|1|sweep|great_dane_axe|tp|guard_break|0.0|32.7
G|deep_serpent|1|sweep|great_dane_axe|was|guard_break|0.0|30.0
G|deep_serpent|1|sweep|great_dane_axe|fp|guard_break|0.0|20.3
G|deep_serpent|1|sweep|ash_spear|tp|guard_break|0.0|30.7
G|deep_serpent|1|sweep|ash_spear|was|guard_break|0.0|31.0
G|deep_serpent|1|sweep|ash_spear|fp|guard_break|0.0|18.7
G|deep_serpent|1|heavy|arming_sword+shield|tp|blocked|3.0|14.4
G|deep_serpent|1|heavy|arming_sword+shield|was|blocked|2.7|13.3
G|deep_serpent|1|heavy|arming_sword+shield|fp|blocked|2.3|8.7
G|deep_serpent|1|heavy|arming_sword|tp|blocked|2.8|13.7
G|deep_serpent|1|heavy|arming_sword|was|blocked|2.7|13.3
G|deep_serpent|1|heavy|arming_sword|fp|blocked|2.4|9.1
G|deep_serpent|1|heavy|rondel_dagger|tp|blocked|2.8|13.4
G|deep_serpent|1|heavy|rondel_dagger|was|blocked|2.9|13.9
G|deep_serpent|1|heavy|rondel_dagger|fp|blocked|2.3|9.2
G|deep_serpent|1|heavy|great_dane_axe|tp|blocked|2.8|13.8
G|deep_serpent|1|heavy|great_dane_axe|was|blocked|2.9|14.2
G|deep_serpent|1|heavy|great_dane_axe|fp|blocked|2.4|9.2
G|deep_serpent|1|heavy|ash_spear|tp|blocked|2.8|13.8
G|deep_serpent|1|heavy|ash_spear|was|blocked|2.8|13.7
G|deep_serpent|1|heavy|ash_spear|fp|blocked|2.2|8.2
G|deep_serpent|2|plain|arming_sword+shield|tp|blocked|1.7|8.3
G|deep_serpent|2|plain|arming_sword+shield|was|blocked|1.7|8.5
G|deep_serpent|2|plain|arming_sword+shield|fp|blocked|1.5|5.5
G|deep_serpent|2|plain|arming_sword|tp|blocked|1.7|8.3
G|deep_serpent|2|plain|arming_sword|was|blocked|1.8|8.5
G|deep_serpent|2|plain|arming_sword|fp|blocked|1.5|5.7
G|deep_serpent|2|plain|rondel_dagger|tp|blocked|1.9|9.1
G|deep_serpent|2|plain|rondel_dagger|was|blocked|1.8|8.6
G|deep_serpent|2|plain|rondel_dagger|fp|blocked|1.4|5.7
G|deep_serpent|2|plain|great_dane_axe|tp|blocked|1.7|8.3
G|deep_serpent|2|plain|great_dane_axe|was|blocked|1.8|8.7
G|deep_serpent|2|plain|great_dane_axe|fp|blocked|1.5|5.6
G|deep_serpent|2|plain|ash_spear|tp|blocked|1.7|8.4
G|deep_serpent|2|plain|ash_spear|was|blocked|1.9|9.1
G|deep_serpent|2|plain|ash_spear|fp|blocked|1.4|5.2
G|deep_serpent|2|heavy|arming_sword+shield|tp|blocked|3.1|14.8
G|deep_serpent|2|heavy|arming_sword+shield|was|blocked|3.3|15.8
G|deep_serpent|2|heavy|arming_sword+shield|fp|blocked|2.6|9.9
G|deep_serpent|2|heavy|arming_sword|tp|blocked|3.2|15.7
G|deep_serpent|2|heavy|arming_sword|was|blocked|3.3|16.2
G|deep_serpent|2|heavy|arming_sword|fp|blocked|2.6|9.8
G|deep_serpent|2|heavy|rondel_dagger|tp|blocked|3.3|16.0
G|deep_serpent|2|heavy|rondel_dagger|was|blocked|3.3|16.2
G|deep_serpent|2|heavy|rondel_dagger|fp|blocked|2.5|10.3
G|deep_serpent|2|heavy|great_dane_axe|tp|blocked|3.3|16.2
G|deep_serpent|2|heavy|great_dane_axe|was|blocked|3.3|16.1
G|deep_serpent|2|heavy|great_dane_axe|fp|blocked|2.6|10.2
G|deep_serpent|2|heavy|ash_spear|tp|blocked|3.3|16.2
G|deep_serpent|2|heavy|ash_spear|was|blocked|3.1|15.3
G|deep_serpent|2|heavy|ash_spear|fp|blocked|2.6|9.6
G|deep_serpent|3|plain|arming_sword+shield|tp|blocked|1.9|9.2
G|deep_serpent|3|plain|arming_sword+shield|was|blocked|2.0|9.7
G|deep_serpent|3|plain|arming_sword+shield|fp|blocked|1.6|5.9
G|deep_serpent|3|plain|arming_sword|tp|blocked|2.0|9.5
G|deep_serpent|3|plain|arming_sword|was|blocked|1.9|9.4
G|deep_serpent|3|plain|arming_sword|fp|blocked|1.7|6.3
G|deep_serpent|3|plain|rondel_dagger|tp|blocked|2.0|9.8
G|deep_serpent|3|plain|rondel_dagger|was|blocked|2.0|9.5
G|deep_serpent|3|plain|rondel_dagger|fp|blocked|1.6|6.6
G|deep_serpent|3|plain|great_dane_axe|tp|blocked|1.9|9.2
G|deep_serpent|3|plain|great_dane_axe|was|blocked|2.0|9.6
G|deep_serpent|3|plain|great_dane_axe|fp|blocked|1.7|6.4
G|deep_serpent|3|plain|ash_spear|tp|blocked|2.1|10.0
G|deep_serpent|3|plain|ash_spear|was|blocked|1.9|9.4
G|deep_serpent|3|plain|ash_spear|fp|blocked|1.6|5.8
G|deep_serpent|3|sweep|arming_sword+shield|tp|guard_break|0.0|40.0
G|deep_serpent|3|sweep|arming_sword+shield|was|guard_break|0.0|40.9
G|deep_serpent|3|sweep|arming_sword+shield|fp|guard_break|0.0|24.1
G|deep_serpent|3|sweep|arming_sword|tp|guard_break|0.0|38.5
G|deep_serpent|3|sweep|arming_sword|was|guard_break|0.0|40.0
G|deep_serpent|3|sweep|arming_sword|fp|guard_break|0.0|25.6
G|deep_serpent|3|sweep|rondel_dagger|tp|guard_break|0.0|39.1
G|deep_serpent|3|sweep|rondel_dagger|was|guard_break|0.0|38.1
G|deep_serpent|3|sweep|rondel_dagger|fp|guard_break|0.0|26.3
G|deep_serpent|3|sweep|great_dane_axe|tp|guard_break|0.0|40.6
G|deep_serpent|3|sweep|great_dane_axe|was|guard_break|0.0|40.6
G|deep_serpent|3|sweep|great_dane_axe|fp|guard_break|0.0|25.9
G|deep_serpent|3|sweep|ash_spear|tp|guard_break|0.0|38.2
G|deep_serpent|3|sweep|ash_spear|was|guard_break|0.0|37.6
G|deep_serpent|3|sweep|ash_spear|fp|guard_break|0.0|23.7
G|deep_serpent|3|heavy|arming_sword+shield|tp|blocked|3.7|17.8
G|deep_serpent|3|heavy|arming_sword+shield|was|blocked|3.5|17.0
G|deep_serpent|3|heavy|arming_sword+shield|fp|blocked|2.7|10.3
G|deep_serpent|3|heavy|arming_sword|tp|blocked|3.7|18.0
G|deep_serpent|3|heavy|arming_sword|was|blocked|3.7|17.9
G|deep_serpent|3|heavy|arming_sword|fp|blocked|2.8|10.4
G|deep_serpent|3|heavy|rondel_dagger|tp|blocked|3.7|18.1
G|deep_serpent|3|heavy|rondel_dagger|was|blocked|3.5|17.2
G|deep_serpent|3|heavy|rondel_dagger|fp|blocked|2.9|11.8
G|deep_serpent|3|heavy|great_dane_axe|tp|blocked|3.5|17.2
G|deep_serpent|3|heavy|great_dane_axe|was|blocked|3.6|17.6
G|deep_serpent|3|heavy|great_dane_axe|fp|blocked|2.9|11.1
G|deep_serpent|3|heavy|ash_spear|tp|blocked|3.5|17.1
G|deep_serpent|3|heavy|ash_spear|was|blocked|3.5|16.9
G|deep_serpent|3|heavy|ash_spear|fp|blocked|2.7|9.9
G|deep_serpent|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|40.0
G|deep_serpent|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|38.3
G|deep_serpent|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|24.9
G|deep_serpent|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|37.6
G|deep_serpent|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|38.9
G|deep_serpent|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|23.7
G|deep_serpent|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|40.2
G|deep_serpent|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|40.5
G|deep_serpent|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|25.0
G|deep_serpent|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|40.3
G|deep_serpent|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|41.2
G|deep_serpent|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|26.3
G|deep_serpent|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|37.5
G|deep_serpent|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|38.9
G|deep_serpent|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|24.7
G|obsidian_warden|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|obsidian_warden|1|plain|arming_sword+shield|was|blocked|1.9|9.4
G|obsidian_warden|1|plain|arming_sword+shield|fp|blocked|1.6|6.2
G|obsidian_warden|1|plain|arming_sword|tp|blocked|1.9|9.4
G|obsidian_warden|1|plain|arming_sword|was|blocked|1.9|9.3
G|obsidian_warden|1|plain|arming_sword|fp|blocked|1.6|6.0
G|obsidian_warden|1|plain|rondel_dagger|tp|blocked|1.9|9.4
G|obsidian_warden|1|plain|rondel_dagger|was|blocked|1.9|9.2
G|obsidian_warden|1|plain|rondel_dagger|fp|blocked|1.5|6.3
G|obsidian_warden|1|plain|great_dane_axe|tp|blocked|2.1|10.1
G|obsidian_warden|1|plain|great_dane_axe|was|blocked|1.9|9.2
G|obsidian_warden|1|plain|great_dane_axe|fp|blocked|1.6|6.0
G|obsidian_warden|1|plain|ash_spear|tp|blocked|2.0|9.6
G|obsidian_warden|1|plain|ash_spear|was|blocked|1.9|9.4
G|obsidian_warden|1|plain|ash_spear|fp|blocked|1.6|6.0
G|obsidian_warden|1|heavy|arming_sword+shield|tp|blocked|3.4|16.7
G|obsidian_warden|1|heavy|arming_sword+shield|was|blocked|3.5|17.2
G|obsidian_warden|1|heavy|arming_sword+shield|fp|blocked|2.9|10.9
G|obsidian_warden|1|heavy|arming_sword|tp|blocked|3.5|17.1
G|obsidian_warden|1|heavy|arming_sword|was|blocked|3.7|18.0
G|obsidian_warden|1|heavy|arming_sword|fp|blocked|2.7|10.3
G|obsidian_warden|1|heavy|rondel_dagger|tp|blocked|3.6|17.5
G|obsidian_warden|1|heavy|rondel_dagger|was|blocked|3.5|16.9
G|obsidian_warden|1|heavy|rondel_dagger|fp|blocked|2.8|11.4
G|obsidian_warden|1|heavy|great_dane_axe|tp|blocked|3.5|17.1
G|obsidian_warden|1|heavy|great_dane_axe|was|blocked|3.7|18.0
G|obsidian_warden|1|heavy|great_dane_axe|fp|blocked|3.0|11.5
G|obsidian_warden|1|heavy|ash_spear|tp|blocked|3.5|17.1
G|obsidian_warden|1|heavy|ash_spear|was|blocked|3.6|17.5
G|obsidian_warden|1|heavy|ash_spear|fp|blocked|2.7|10.1
G|obsidian_warden|2|plain|arming_sword+shield|tp|blocked|2.3|11.3
G|obsidian_warden|2|plain|arming_sword+shield|was|blocked|2.3|11.0
G|obsidian_warden|2|plain|arming_sword+shield|fp|blocked|1.8|7.0
G|obsidian_warden|2|plain|arming_sword|tp|blocked|2.3|11.0
G|obsidian_warden|2|plain|arming_sword|was|blocked|2.3|11.0
G|obsidian_warden|2|plain|arming_sword|fp|blocked|1.7|6.6
G|obsidian_warden|2|plain|rondel_dagger|tp|blocked|2.2|10.5
G|obsidian_warden|2|plain|rondel_dagger|was|blocked|2.2|10.6
G|obsidian_warden|2|plain|rondel_dagger|fp|blocked|1.8|7.3
G|obsidian_warden|2|plain|great_dane_axe|tp|blocked|2.4|11.6
G|obsidian_warden|2|plain|great_dane_axe|was|blocked|2.3|11.3
G|obsidian_warden|2|plain|great_dane_axe|fp|blocked|1.8|6.8
G|obsidian_warden|2|plain|ash_spear|tp|blocked|2.3|11.1
G|obsidian_warden|2|plain|ash_spear|was|blocked|2.2|10.7
G|obsidian_warden|2|plain|ash_spear|fp|blocked|1.8|6.6
G|obsidian_warden|2|sweep|arming_sword+shield|tp|guard_break|0.0|43.1
G|obsidian_warden|2|sweep|arming_sword+shield|was|guard_break|0.0|46.9
G|obsidian_warden|2|sweep|arming_sword+shield|fp|guard_break|0.0|28.5
G|obsidian_warden|2|sweep|arming_sword|tp|guard_break|0.0|43.5
G|obsidian_warden|2|sweep|arming_sword|was|guard_break|0.0|46.9
G|obsidian_warden|2|sweep|arming_sword|fp|guard_break|0.0|26.9
G|obsidian_warden|2|sweep|rondel_dagger|tp|guard_break|0.0|43.5
G|obsidian_warden|2|sweep|rondel_dagger|was|guard_break|0.0|44.8
G|obsidian_warden|2|sweep|rondel_dagger|fp|guard_break|0.0|31.5
G|obsidian_warden|2|sweep|great_dane_axe|tp|guard_break|0.0|46.9
G|obsidian_warden|2|sweep|great_dane_axe|was|guard_break|0.0|45.0
G|obsidian_warden|2|sweep|great_dane_axe|fp|guard_break|0.0|28.5
G|obsidian_warden|2|sweep|ash_spear|tp|guard_break|0.0|46.0
G|obsidian_warden|2|sweep|ash_spear|was|guard_break|0.0|46.3
G|obsidian_warden|2|sweep|ash_spear|fp|guard_break|0.0|27.8
G|obsidian_warden|2|heavy|arming_sword+shield|tp|blocked|4.1|20.0
G|obsidian_warden|2|heavy|arming_sword+shield|was|blocked|3.9|19.1
G|obsidian_warden|2|heavy|arming_sword+shield|fp|blocked|3.1|11.7
G|obsidian_warden|2|heavy|arming_sword|tp|blocked|4.0|19.3
G|obsidian_warden|2|heavy|arming_sword|was|blocked|4.1|19.9
G|obsidian_warden|2|heavy|arming_sword|fp|blocked|3.3|12.4
G|obsidian_warden|2|heavy|rondel_dagger|tp|blocked|4.1|19.9
G|obsidian_warden|2|heavy|rondel_dagger|was|blocked|3.8|18.7
G|obsidian_warden|2|heavy|rondel_dagger|fp|blocked|3.0|12.3
G|obsidian_warden|2|heavy|great_dane_axe|tp|blocked|4.0|19.3
G|obsidian_warden|2|heavy|great_dane_axe|was|blocked|4.1|19.8
G|obsidian_warden|2|heavy|great_dane_axe|fp|blocked|3.3|12.6
G|obsidian_warden|2|heavy|ash_spear|tp|blocked|4.1|20.0
G|obsidian_warden|2|heavy|ash_spear|was|blocked|3.9|19.0
G|obsidian_warden|2|heavy|ash_spear|fp|blocked|3.2|12.1
G|obsidian_warden|3|plain|arming_sword+shield|tp|blocked|2.4|11.7
G|obsidian_warden|3|plain|arming_sword+shield|was|blocked|2.5|12.0
G|obsidian_warden|3|plain|arming_sword+shield|fp|blocked|1.9|7.3
G|obsidian_warden|3|plain|arming_sword|tp|blocked|2.4|11.8
G|obsidian_warden|3|plain|arming_sword|was|blocked|2.4|11.7
G|obsidian_warden|3|plain|arming_sword|fp|blocked|2.0|7.6
G|obsidian_warden|3|plain|rondel_dagger|tp|blocked|2.4|11.7
G|obsidian_warden|3|plain|rondel_dagger|was|blocked|2.5|12.2
G|obsidian_warden|3|plain|rondel_dagger|fp|blocked|1.9|7.7
G|obsidian_warden|3|plain|great_dane_axe|tp|blocked|2.4|11.9
G|obsidian_warden|3|plain|great_dane_axe|was|blocked|2.4|11.6
G|obsidian_warden|3|plain|great_dane_axe|fp|blocked|2.0|7.8
G|obsidian_warden|3|plain|ash_spear|tp|blocked|2.5|12.4
G|obsidian_warden|3|plain|ash_spear|was|blocked|2.4|11.4
G|obsidian_warden|3|plain|ash_spear|fp|blocked|2.0|7.4
G|obsidian_warden|3|heavy|arming_sword+shield|tp|blocked|4.1|20.1
G|obsidian_warden|3|heavy|arming_sword+shield|was|blocked|4.2|20.2
G|obsidian_warden|3|heavy|arming_sword+shield|fp|blocked|3.0|11.5
G|obsidian_warden|3|heavy|arming_sword|tp|blocked|3.9|19.0
G|obsidian_warden|3|heavy|arming_sword|was|blocked|4.1|20.1
G|obsidian_warden|3|heavy|arming_sword|fp|blocked|3.2|12.3
G|obsidian_warden|3|heavy|rondel_dagger|tp|blocked|3.8|18.4
G|obsidian_warden|3|heavy|rondel_dagger|was|blocked|3.9|18.8
G|obsidian_warden|3|heavy|rondel_dagger|fp|blocked|3.1|12.6
G|obsidian_warden|3|heavy|great_dane_axe|tp|blocked|4.1|19.7
G|obsidian_warden|3|heavy|great_dane_axe|was|blocked|3.8|18.4
G|obsidian_warden|3|heavy|great_dane_axe|fp|blocked|3.1|12.1
G|obsidian_warden|3|heavy|ash_spear|tp|blocked|4.1|19.7
G|obsidian_warden|3|heavy|ash_spear|was|blocked|4.1|20.0
G|obsidian_warden|3|heavy|ash_spear|fp|blocked|3.1|11.6
G|obsidian_warden|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|49.6
G|obsidian_warden|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|48.2
G|obsidian_warden|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|30.8
G|obsidian_warden|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|48.4
G|obsidian_warden|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|49.9
G|obsidian_warden|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|30.3
G|obsidian_warden|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|49.0
G|obsidian_warden|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|50.3
G|obsidian_warden|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|33.2
G|obsidian_warden|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|50.7
G|obsidian_warden|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|48.6
G|obsidian_warden|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|30.5
G|obsidian_warden|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|51.5
G|obsidian_warden|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|51.7
G|obsidian_warden|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|29.3
G|bog_hag|1|plain|arming_sword+shield|tp|blocked|1.9|9.3
G|bog_hag|1|plain|arming_sword+shield|was|blocked|1.8|8.8
G|bog_hag|1|plain|arming_sword+shield|fp|blocked|1.4|5.4
G|bog_hag|1|plain|arming_sword|tp|blocked|1.8|8.8
G|bog_hag|1|plain|arming_sword|was|blocked|1.8|8.5
G|bog_hag|1|plain|arming_sword|fp|blocked|1.4|5.4
G|bog_hag|1|plain|rondel_dagger|tp|blocked|1.7|8.4
G|bog_hag|1|plain|rondel_dagger|was|blocked|1.9|9.2
G|bog_hag|1|plain|rondel_dagger|fp|blocked|1.4|5.8
G|bog_hag|1|plain|great_dane_axe|tp|blocked|1.8|8.5
G|bog_hag|1|plain|great_dane_axe|was|blocked|1.8|8.5
G|bog_hag|1|plain|great_dane_axe|fp|blocked|1.4|5.5
G|bog_hag|1|plain|ash_spear|tp|blocked|1.7|8.5
G|bog_hag|1|plain|ash_spear|was|blocked|1.7|8.4
G|bog_hag|1|plain|ash_spear|fp|blocked|1.4|5.2
G|bog_hag|1|sweep|arming_sword+shield|tp|guard_break|0.0|37.2
G|bog_hag|1|sweep|arming_sword+shield|was|guard_break|0.0|34.7
G|bog_hag|1|sweep|arming_sword+shield|fp|guard_break|0.0|22.7
G|bog_hag|1|sweep|arming_sword|tp|guard_break|0.0|35.8
G|bog_hag|1|sweep|arming_sword|was|guard_break|0.0|36.1
G|bog_hag|1|sweep|arming_sword|fp|guard_break|0.0|21.5
G|bog_hag|1|sweep|rondel_dagger|tp|guard_break|0.0|36.5
G|bog_hag|1|sweep|rondel_dagger|was|guard_break|0.0|35.9
G|bog_hag|1|sweep|rondel_dagger|fp|guard_break|0.0|24.2
G|bog_hag|1|sweep|great_dane_axe|tp|guard_break|0.0|35.9
G|bog_hag|1|sweep|great_dane_axe|was|guard_break|0.0|37.4
G|bog_hag|1|sweep|great_dane_axe|fp|guard_break|0.0|23.5
G|bog_hag|1|sweep|ash_spear|tp|guard_break|0.0|37.3
G|bog_hag|1|sweep|ash_spear|was|guard_break|0.0|35.3
G|bog_hag|1|sweep|ash_spear|fp|guard_break|0.0|22.6
G|bog_hag|2|plain (dark)|arming_sword+shield|tp|blocked|2.1|10.1
G|bog_hag|2|plain (dark)|arming_sword+shield|was|blocked|2.0|9.6
G|bog_hag|2|plain (dark)|arming_sword+shield|fp|blocked|1.5|5.8
G|bog_hag|2|plain (dark)|arming_sword|tp|blocked|2.1|10.2
G|bog_hag|2|plain (dark)|arming_sword|was|blocked|2.0|9.5
G|bog_hag|2|plain (dark)|arming_sword|fp|blocked|1.6|6.2
G|bog_hag|2|plain (dark)|rondel_dagger|tp|blocked|2.0|9.6
G|bog_hag|2|plain (dark)|rondel_dagger|was|blocked|2.0|9.5
G|bog_hag|2|plain (dark)|rondel_dagger|fp|blocked|1.6|6.6
G|bog_hag|2|plain (dark)|great_dane_axe|tp|blocked|2.1|10.0
G|bog_hag|2|plain (dark)|great_dane_axe|was|blocked|2.0|9.6
G|bog_hag|2|plain (dark)|great_dane_axe|fp|blocked|1.6|6.2
G|bog_hag|2|plain (dark)|ash_spear|tp|blocked|2.1|10.1
G|bog_hag|2|plain (dark)|ash_spear|was|blocked|1.9|9.3
G|bog_hag|2|plain (dark)|ash_spear|fp|blocked|1.5|5.6
G|bog_hag|2|heavy (dark)|arming_sword+shield|tp|blocked|3.7|17.8
G|bog_hag|2|heavy (dark)|arming_sword+shield|was|blocked|3.6|17.7
G|bog_hag|2|heavy (dark)|arming_sword+shield|fp|blocked|3.0|11.3
G|bog_hag|2|heavy (dark)|arming_sword|tp|blocked|3.6|17.5
G|bog_hag|2|heavy (dark)|arming_sword|was|blocked|3.5|17.1
G|bog_hag|2|heavy (dark)|arming_sword|fp|blocked|2.8|10.6
G|bog_hag|2|heavy (dark)|rondel_dagger|tp|blocked|3.7|18.1
G|bog_hag|2|heavy (dark)|rondel_dagger|was|blocked|3.6|17.5
G|bog_hag|2|heavy (dark)|rondel_dagger|fp|blocked|2.8|11.4
G|bog_hag|2|heavy (dark)|great_dane_axe|tp|blocked|3.8|18.3
G|bog_hag|2|heavy (dark)|great_dane_axe|was|blocked|3.7|17.7
G|bog_hag|2|heavy (dark)|great_dane_axe|fp|blocked|2.7|10.6
G|bog_hag|2|heavy (dark)|ash_spear|tp|blocked|3.6|17.4
G|bog_hag|2|heavy (dark)|ash_spear|was|blocked|3.6|17.7
G|bog_hag|2|heavy (dark)|ash_spear|fp|blocked|2.9|10.8
G|bog_hag|3|plain|arming_sword+shield|tp|blocked|2.1|10.3
G|bog_hag|3|plain|arming_sword+shield|was|blocked|2.3|11.0
G|bog_hag|3|plain|arming_sword+shield|fp|blocked|1.8|6.9
G|bog_hag|3|plain|arming_sword|tp|blocked|2.1|10.1
G|bog_hag|3|plain|arming_sword|was|blocked|2.1|10.4
G|bog_hag|3|plain|arming_sword|fp|blocked|1.8|6.8
G|bog_hag|3|plain|rondel_dagger|tp|blocked|2.2|10.8
G|bog_hag|3|plain|rondel_dagger|was|blocked|2.2|10.5
G|bog_hag|3|plain|rondel_dagger|fp|blocked|1.8|7.2
G|bog_hag|3|plain|great_dane_axe|tp|blocked|2.3|11.0
G|bog_hag|3|plain|great_dane_axe|was|blocked|2.1|10.2
G|bog_hag|3|plain|great_dane_axe|fp|blocked|1.8|7.0
G|bog_hag|3|plain|ash_spear|tp|blocked|2.1|10.2
G|bog_hag|3|plain|ash_spear|was|blocked|2.2|10.8
G|bog_hag|3|plain|ash_spear|fp|blocked|1.7|6.2
G|bog_hag|3|sweep|arming_sword+shield|tp|guard_break|0.0|43.3
G|bog_hag|3|sweep|arming_sword+shield|was|guard_break|0.0|44.0
G|bog_hag|3|sweep|arming_sword+shield|fp|guard_break|0.0|26.4
G|bog_hag|3|sweep|arming_sword|tp|guard_break|0.0|44.2
G|bog_hag|3|sweep|arming_sword|was|guard_break|0.0|42.9
G|bog_hag|3|sweep|arming_sword|fp|guard_break|0.0|27.4
G|bog_hag|3|sweep|rondel_dagger|tp|guard_break|0.0|42.3
G|bog_hag|3|sweep|rondel_dagger|was|guard_break|0.0|43.1
G|bog_hag|3|sweep|rondel_dagger|fp|guard_break|0.0|29.1
G|bog_hag|3|sweep|great_dane_axe|tp|guard_break|0.0|45.2
G|bog_hag|3|sweep|great_dane_axe|was|guard_break|0.0|42.9
G|bog_hag|3|sweep|great_dane_axe|fp|guard_break|0.0|28.5
G|bog_hag|3|sweep|ash_spear|tp|guard_break|0.0|45.3
G|bog_hag|3|sweep|ash_spear|was|guard_break|0.0|43.9
G|bog_hag|3|sweep|ash_spear|fp|guard_break|0.0|27.2
G|bog_hag|3|sweep, turns to heavy|arming_sword+shield|tp|blocked|3.6|17.6
G|bog_hag|3|sweep, turns to heavy|arming_sword+shield|was|blocked|3.8|18.2
G|bog_hag|3|sweep, turns to heavy|arming_sword+shield|fp|blocked|2.8|10.5
G|bog_hag|3|sweep, turns to heavy|arming_sword|tp|blocked|3.8|18.4
G|bog_hag|3|sweep, turns to heavy|arming_sword|was|blocked|3.5|17.0
G|bog_hag|3|sweep, turns to heavy|arming_sword|fp|blocked|2.8|10.5
G|bog_hag|3|sweep, turns to heavy|rondel_dagger|tp|blocked|3.7|17.8
G|bog_hag|3|sweep, turns to heavy|rondel_dagger|was|blocked|3.5|16.9
G|bog_hag|3|sweep, turns to heavy|rondel_dagger|fp|blocked|2.9|11.7
G|bog_hag|3|sweep, turns to heavy|great_dane_axe|tp|blocked|3.5|16.8
G|bog_hag|3|sweep, turns to heavy|great_dane_axe|was|blocked|3.7|17.9
G|bog_hag|3|sweep, turns to heavy|great_dane_axe|fp|blocked|2.9|11.1
G|bog_hag|3|sweep, turns to heavy|ash_spear|tp|blocked|3.8|18.4
G|bog_hag|3|sweep, turns to heavy|ash_spear|was|blocked|3.5|17.1
G|bog_hag|3|sweep, turns to heavy|ash_spear|fp|blocked|2.8|10.4
G|gaoler|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|gaoler|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|gaoler|1|plain|arming_sword+shield|fp|blocked|1.5|5.8
G|gaoler|1|plain|arming_sword|tp|blocked|1.9|9.3
G|gaoler|1|plain|arming_sword|was|blocked|2.0|9.9
G|gaoler|1|plain|arming_sword|fp|blocked|1.5|5.8
G|gaoler|1|plain|rondel_dagger|tp|blocked|1.9|9.4
G|gaoler|1|plain|rondel_dagger|was|blocked|1.9|9.2
G|gaoler|1|plain|rondel_dagger|fp|blocked|1.6|6.7
G|gaoler|1|plain|great_dane_axe|tp|blocked|2.0|9.6
G|gaoler|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|gaoler|1|plain|great_dane_axe|fp|blocked|1.5|5.9
G|gaoler|1|plain|ash_spear|tp|blocked|2.0|9.5
G|gaoler|1|plain|ash_spear|was|blocked|1.9|9.3
G|gaoler|1|plain|ash_spear|fp|blocked|1.5|5.6
G|gaoler|1|heavy|arming_sword+shield|tp|blocked|3.4|16.5
G|gaoler|1|heavy|arming_sword+shield|was|blocked|3.5|17.0
G|gaoler|1|heavy|arming_sword+shield|fp|blocked|2.9|11.0
G|gaoler|1|heavy|arming_sword|tp|blocked|3.5|17.1
G|gaoler|1|heavy|arming_sword|was|blocked|3.6|17.3
G|gaoler|1|heavy|arming_sword|fp|blocked|2.8|10.8
G|gaoler|1|heavy|rondel_dagger|tp|blocked|3.6|17.5
G|gaoler|1|heavy|rondel_dagger|was|blocked|3.6|17.7
G|gaoler|1|heavy|rondel_dagger|fp|blocked|2.9|11.6
G|gaoler|1|heavy|great_dane_axe|tp|blocked|3.6|17.4
G|gaoler|1|heavy|great_dane_axe|was|blocked|3.7|18.1
G|gaoler|1|heavy|great_dane_axe|fp|blocked|2.9|11.2
G|gaoler|1|heavy|ash_spear|tp|blocked|3.4|16.5
G|gaoler|1|heavy|ash_spear|was|blocked|3.6|17.5
G|gaoler|1|heavy|ash_spear|fp|blocked|2.7|10.0
G|gaoler|2|plain|arming_sword+shield|tp|blocked|2.2|10.8
G|gaoler|2|plain|arming_sword+shield|was|blocked|2.2|10.6
G|gaoler|2|plain|arming_sword+shield|fp|blocked|1.8|6.8
G|gaoler|2|plain|arming_sword|tp|blocked|2.1|10.1
G|gaoler|2|plain|arming_sword|was|blocked|2.3|11.0
G|gaoler|2|plain|arming_sword|fp|blocked|1.8|6.7
G|gaoler|2|plain|rondel_dagger|tp|blocked|2.1|10.2
G|gaoler|2|plain|rondel_dagger|was|blocked|2.3|11.0
G|gaoler|2|plain|rondel_dagger|fp|blocked|1.7|6.7
G|gaoler|2|plain|great_dane_axe|tp|blocked|2.1|10.2
G|gaoler|2|plain|great_dane_axe|was|blocked|2.2|10.5
G|gaoler|2|plain|great_dane_axe|fp|blocked|1.8|7.0
G|gaoler|2|plain|ash_spear|tp|blocked|2.3|11.0
G|gaoler|2|plain|ash_spear|was|blocked|2.2|10.5
G|gaoler|2|plain|ash_spear|fp|blocked|1.7|6.3
G|gaoler|2|sweep|arming_sword+shield|tp|guard_break|0.0|44.0
G|gaoler|2|sweep|arming_sword+shield|was|guard_break|0.0|43.3
G|gaoler|2|sweep|arming_sword+shield|fp|guard_break|0.0|28.1
G|gaoler|2|sweep|arming_sword|tp|guard_break|0.0|41.9
G|gaoler|2|sweep|arming_sword|was|guard_break|0.0|45.2
G|gaoler|2|sweep|arming_sword|fp|guard_break|0.0|28.3
G|gaoler|2|sweep|rondel_dagger|tp|guard_break|0.0|43.5
G|gaoler|2|sweep|rondel_dagger|was|guard_break|0.0|41.2
G|gaoler|2|sweep|rondel_dagger|fp|guard_break|0.0|28.3
G|gaoler|2|sweep|great_dane_axe|tp|guard_break|0.0|43.0
G|gaoler|2|sweep|great_dane_axe|was|guard_break|0.0|43.1
G|gaoler|2|sweep|great_dane_axe|fp|guard_break|0.0|28.0
G|gaoler|2|sweep|ash_spear|tp|guard_break|0.0|45.1
G|gaoler|2|sweep|ash_spear|was|guard_break|0.0|42.3
G|gaoler|2|sweep|ash_spear|fp|guard_break|0.0|24.9
G|gaoler|2|heavy|arming_sword+shield|tp|blocked|3.8|18.4
G|gaoler|2|heavy|arming_sword+shield|was|blocked|4.1|19.9
G|gaoler|2|heavy|arming_sword+shield|fp|blocked|3.2|12.2
G|gaoler|2|heavy|arming_sword|tp|blocked|3.8|18.6
G|gaoler|2|heavy|arming_sword|was|blocked|4.1|19.9
G|gaoler|2|heavy|arming_sword|fp|blocked|3.0|11.3
G|gaoler|2|heavy|rondel_dagger|tp|blocked|3.8|18.6
G|gaoler|2|heavy|rondel_dagger|was|blocked|3.9|18.8
G|gaoler|2|heavy|rondel_dagger|fp|blocked|3.2|13.1
G|gaoler|2|heavy|great_dane_axe|tp|blocked|4.0|19.3
G|gaoler|2|heavy|great_dane_axe|was|blocked|4.0|19.5
G|gaoler|2|heavy|great_dane_axe|fp|blocked|3.0|11.8
G|gaoler|2|heavy|ash_spear|tp|blocked|4.1|19.8
G|gaoler|2|heavy|ash_spear|was|blocked|4.1|20.0
G|gaoler|2|heavy|ash_spear|fp|blocked|3.0|11.2
G|gaoler|3|plain (dark)|arming_sword+shield|tp|blocked|2.3|11.1
G|gaoler|3|plain (dark)|arming_sword+shield|was|blocked|2.3|11.4
G|gaoler|3|plain (dark)|arming_sword+shield|fp|blocked|1.9|7.2
G|gaoler|3|plain (dark)|arming_sword|tp|blocked|2.4|11.6
G|gaoler|3|plain (dark)|arming_sword|was|blocked|2.4|11.4
G|gaoler|3|plain (dark)|arming_sword|fp|blocked|2.0|7.6
G|gaoler|3|plain (dark)|rondel_dagger|tp|blocked|2.4|11.8
G|gaoler|3|plain (dark)|rondel_dagger|was|blocked|2.3|11.3
G|gaoler|3|plain (dark)|rondel_dagger|fp|blocked|1.9|7.7
G|gaoler|3|plain (dark)|great_dane_axe|tp|blocked|2.4|11.9
G|gaoler|3|plain (dark)|great_dane_axe|was|blocked|2.4|11.7
G|gaoler|3|plain (dark)|great_dane_axe|fp|blocked|1.9|7.2
G|gaoler|3|plain (dark)|ash_spear|tp|blocked|2.3|11.3
G|gaoler|3|plain (dark)|ash_spear|was|blocked|2.4|11.6
G|gaoler|3|plain (dark)|ash_spear|fp|blocked|1.9|7.1
G|gaoler|3|heavy (dark)|arming_sword+shield|tp|blocked|3.9|18.9
G|gaoler|3|heavy (dark)|arming_sword+shield|was|blocked|3.9|18.9
G|gaoler|3|heavy (dark)|arming_sword+shield|fp|blocked|3.3|12.4
G|gaoler|3|heavy (dark)|arming_sword|tp|blocked|3.9|19.2
G|gaoler|3|heavy (dark)|arming_sword|was|blocked|3.9|18.8
G|gaoler|3|heavy (dark)|arming_sword|fp|blocked|3.0|11.5
G|gaoler|3|heavy (dark)|rondel_dagger|tp|blocked|4.1|19.8
G|gaoler|3|heavy (dark)|rondel_dagger|was|blocked|3.9|19.1
G|gaoler|3|heavy (dark)|rondel_dagger|fp|blocked|3.3|13.4
G|gaoler|3|heavy (dark)|great_dane_axe|tp|blocked|3.9|18.8
G|gaoler|3|heavy (dark)|great_dane_axe|was|blocked|3.8|18.3
G|gaoler|3|heavy (dark)|great_dane_axe|fp|blocked|3.2|12.4
G|gaoler|3|heavy (dark)|ash_spear|tp|blocked|3.8|18.3
G|gaoler|3|heavy (dark)|ash_spear|was|blocked|4.1|19.8
G|gaoler|3|heavy (dark)|ash_spear|fp|blocked|3.2|11.7
G|gaoler|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|47.3
G|gaoler|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|46.8
G|gaoler|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|29.0
G|gaoler|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|45.9
G|gaoler|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|46.1
G|gaoler|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|28.4
G|gaoler|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|48.8
G|gaoler|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|46.7
G|gaoler|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|31.1
G|gaoler|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|46.0
G|gaoler|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|47.1
G|gaoler|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|29.5
G|gaoler|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|49.6
G|gaoler|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|47.0
G|gaoler|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|27.4
G|thorn_queen|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|thorn_queen|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|thorn_queen|1|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|thorn_queen|1|plain|arming_sword|tp|blocked|2.0|9.9
G|thorn_queen|1|plain|arming_sword|was|blocked|1.9|9.3
G|thorn_queen|1|plain|arming_sword|fp|blocked|1.6|5.9
G|thorn_queen|1|plain|rondel_dagger|tp|blocked|1.9|9.3
G|thorn_queen|1|plain|rondel_dagger|was|blocked|2.0|9.6
G|thorn_queen|1|plain|rondel_dagger|fp|blocked|1.6|6.6
G|thorn_queen|1|plain|great_dane_axe|tp|blocked|1.9|9.4
G|thorn_queen|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|thorn_queen|1|plain|great_dane_axe|fp|blocked|1.6|6.1
G|thorn_queen|1|plain|ash_spear|tp|blocked|1.9|9.4
G|thorn_queen|1|plain|ash_spear|was|blocked|1.9|9.2
G|thorn_queen|1|plain|ash_spear|fp|blocked|1.5|5.5
G|thorn_queen|1|heavy|arming_sword+shield|tp|blocked|3.4|16.5
G|thorn_queen|1|heavy|arming_sword+shield|was|blocked|3.7|18.0
G|thorn_queen|1|heavy|arming_sword+shield|fp|blocked|2.9|11.0
G|thorn_queen|1|heavy|arming_sword|tp|blocked|3.5|17.2
G|thorn_queen|1|heavy|arming_sword|was|blocked|3.6|17.6
G|thorn_queen|1|heavy|arming_sword|fp|blocked|2.8|10.5
G|thorn_queen|1|heavy|rondel_dagger|tp|blocked|3.7|18.0
G|thorn_queen|1|heavy|rondel_dagger|was|blocked|3.4|16.7
G|thorn_queen|1|heavy|rondel_dagger|fp|blocked|2.8|11.4
G|thorn_queen|1|heavy|great_dane_axe|tp|blocked|3.5|17.2
G|thorn_queen|1|heavy|great_dane_axe|was|blocked|3.5|17.1
G|thorn_queen|1|heavy|great_dane_axe|fp|blocked|2.8|10.7
G|thorn_queen|1|heavy|ash_spear|tp|blocked|3.5|17.1
G|thorn_queen|1|heavy|ash_spear|was|blocked|3.5|16.8
G|thorn_queen|1|heavy|ash_spear|fp|blocked|2.7|10.0
G|thorn_queen|2|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|thorn_queen|2|plain|arming_sword+shield|was|blocked|2.1|10.3
G|thorn_queen|2|plain|arming_sword+shield|fp|blocked|1.7|6.5
G|thorn_queen|2|plain|arming_sword|tp|blocked|2.1|10.3
G|thorn_queen|2|plain|arming_sword|was|blocked|2.2|10.8
G|thorn_queen|2|plain|arming_sword|fp|blocked|1.8|6.8
G|thorn_queen|2|plain|rondel_dagger|tp|blocked|2.2|10.5
G|thorn_queen|2|plain|rondel_dagger|was|blocked|2.3|11.0
G|thorn_queen|2|plain|rondel_dagger|fp|blocked|1.7|7.0
G|thorn_queen|2|plain|great_dane_axe|tp|blocked|2.3|11.1
G|thorn_queen|2|plain|great_dane_axe|was|blocked|2.2|10.5
G|thorn_queen|2|plain|great_dane_axe|fp|blocked|1.8|6.9
G|thorn_queen|2|plain|ash_spear|tp|blocked|2.2|10.7
G|thorn_queen|2|plain|ash_spear|was|blocked|2.2|10.5
G|thorn_queen|2|plain|ash_spear|fp|blocked|1.7|6.5
G|thorn_queen|2|sweep|arming_sword+shield|tp|guard_break|0.0|44.1
G|thorn_queen|2|sweep|arming_sword+shield|was|guard_break|0.0|43.7
G|thorn_queen|2|sweep|arming_sword+shield|fp|guard_break|0.0|27.1
G|thorn_queen|2|sweep|arming_sword|tp|guard_break|0.0|43.1
G|thorn_queen|2|sweep|arming_sword|was|guard_break|0.0|41.8
G|thorn_queen|2|sweep|arming_sword|fp|guard_break|0.0|27.9
G|thorn_queen|2|sweep|rondel_dagger|tp|guard_break|0.0|43.1
G|thorn_queen|2|sweep|rondel_dagger|was|guard_break|0.0|43.4
G|thorn_queen|2|sweep|rondel_dagger|fp|guard_break|0.0|29.9
G|thorn_queen|2|sweep|great_dane_axe|tp|guard_break|0.0|43.6
G|thorn_queen|2|sweep|great_dane_axe|was|guard_break|0.0|44.7
G|thorn_queen|2|sweep|great_dane_axe|fp|guard_break|0.0|28.3
G|thorn_queen|2|sweep|ash_spear|tp|guard_break|0.0|41.4
G|thorn_queen|2|sweep|ash_spear|was|guard_break|0.0|43.3
G|thorn_queen|2|sweep|ash_spear|fp|guard_break|0.0|25.8
G|thorn_queen|2|heavy|arming_sword+shield|tp|blocked|3.8|18.3
G|thorn_queen|2|heavy|arming_sword+shield|was|blocked|3.9|18.9
G|thorn_queen|2|heavy|arming_sword+shield|fp|blocked|3.2|12.3
G|thorn_queen|2|heavy|arming_sword|tp|blocked|4.0|19.5
G|thorn_queen|2|heavy|arming_sword|was|blocked|3.8|18.6
G|thorn_queen|2|heavy|arming_sword|fp|blocked|3.0|11.3
G|thorn_queen|2|heavy|rondel_dagger|tp|blocked|4.1|19.7
G|thorn_queen|2|heavy|rondel_dagger|was|blocked|4.1|19.9
G|thorn_queen|2|heavy|rondel_dagger|fp|blocked|3.2|12.9
G|thorn_queen|2|heavy|great_dane_axe|tp|blocked|4.1|19.9
G|thorn_queen|2|heavy|great_dane_axe|was|blocked|3.9|18.9
G|thorn_queen|2|heavy|great_dane_axe|fp|blocked|3.2|12.4
G|thorn_queen|2|heavy|ash_spear|tp|blocked|4.1|19.8
G|thorn_queen|2|heavy|ash_spear|was|blocked|4.0|19.4
G|thorn_queen|2|heavy|ash_spear|fp|blocked|3.1|11.7
G|thorn_queen|3|plain (dark)|arming_sword+shield|tp|blocked|2.5|12.0
G|thorn_queen|3|plain (dark)|arming_sword+shield|was|blocked|2.4|11.7
G|thorn_queen|3|plain (dark)|arming_sword+shield|fp|blocked|1.8|7.0
G|thorn_queen|3|plain (dark)|arming_sword|tp|blocked|2.4|11.5
G|thorn_queen|3|plain (dark)|arming_sword|was|blocked|2.3|11.3
G|thorn_queen|3|plain (dark)|arming_sword|fp|blocked|1.9|7.1
G|thorn_queen|3|plain (dark)|rondel_dagger|tp|blocked|2.4|11.5
G|thorn_queen|3|plain (dark)|rondel_dagger|was|blocked|2.5|12.0
G|thorn_queen|3|plain (dark)|rondel_dagger|fp|blocked|2.0|8.1
G|thorn_queen|3|plain (dark)|great_dane_axe|tp|blocked|2.5|12.0
G|thorn_queen|3|plain (dark)|great_dane_axe|was|blocked|2.4|11.8
G|thorn_queen|3|plain (dark)|great_dane_axe|fp|blocked|1.9|7.3
G|thorn_queen|3|plain (dark)|ash_spear|tp|blocked|2.3|11.3
G|thorn_queen|3|plain (dark)|ash_spear|was|blocked|2.5|12.0
G|thorn_queen|3|plain (dark)|ash_spear|fp|blocked|1.9|7.1
G|thorn_queen|3|heavy (dark)|arming_sword+shield|tp|blocked|4.1|20.0
G|thorn_queen|3|heavy (dark)|arming_sword+shield|was|blocked|4.0|19.4
G|thorn_queen|3|heavy (dark)|arming_sword+shield|fp|blocked|3.1|11.6
G|thorn_queen|3|heavy (dark)|arming_sword|tp|blocked|3.8|18.6
G|thorn_queen|3|heavy (dark)|arming_sword|was|blocked|4.1|19.8
G|thorn_queen|3|heavy (dark)|arming_sword|fp|blocked|3.0|11.5
G|thorn_queen|3|heavy (dark)|rondel_dagger|tp|blocked|4.1|19.9
G|thorn_queen|3|heavy (dark)|rondel_dagger|was|blocked|3.9|19.1
G|thorn_queen|3|heavy (dark)|rondel_dagger|fp|blocked|3.1|12.4
G|thorn_queen|3|heavy (dark)|great_dane_axe|tp|blocked|4.1|19.9
G|thorn_queen|3|heavy (dark)|great_dane_axe|was|blocked|4.1|20.1
G|thorn_queen|3|heavy (dark)|great_dane_axe|fp|blocked|3.3|12.8
G|thorn_queen|3|heavy (dark)|ash_spear|tp|blocked|3.8|18.4
G|thorn_queen|3|heavy (dark)|ash_spear|was|blocked|4.0|19.2
G|thorn_queen|3|heavy (dark)|ash_spear|fp|blocked|3.2|11.8
G|thorn_queen|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|48.6
G|thorn_queen|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|44.9
G|thorn_queen|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|30.6
G|thorn_queen|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|49.3
G|thorn_queen|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|48.2
G|thorn_queen|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|30.0
G|thorn_queen|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|46.5
G|thorn_queen|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|45.2
G|thorn_queen|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|32.1
G|thorn_queen|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|47.7
G|thorn_queen|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|44.9
G|thorn_queen|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|29.4
G|thorn_queen|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|48.3
G|thorn_queen|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|48.0
G|thorn_queen|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|27.4
  [PASS] BV0 the bosses could be stood before (8) -- []
  [PASS] BV1 tp -- []
  [PASS] BV1 eq -- []
  [PASS] BV2 tp -- []
  [PASS] BV2 eq -- []
  [PASS] BV3 tp -- []
  [PASS] BV3 eq -- []
```

guard_part_3_of_3:
```
G|bandit_captain|1|plain|arming_sword+shield|tp|blocked|1.3|6.3
G|bandit_captain|1|plain|arming_sword+shield|was|blocked|1.3|6.3
G|bandit_captain|1|plain|arming_sword+shield|fp|blocked|1.0|3.6
G|bandit_captain|1|plain|arming_sword|tp|blocked|1.2|5.8
G|bandit_captain|1|plain|arming_sword|was|blocked|1.3|6.2
G|bandit_captain|1|plain|arming_sword|fp|blocked|1.0|3.6
G|bandit_captain|1|plain|rondel_dagger|tp|blocked|1.2|5.9
G|bandit_captain|1|plain|rondel_dagger|was|blocked|1.2|5.7
G|bandit_captain|1|plain|rondel_dagger|fp|blocked|1.0|4.2
G|bandit_captain|1|plain|great_dane_axe|tp|blocked|1.2|6.0
G|bandit_captain|1|plain|great_dane_axe|was|blocked|1.2|5.8
G|bandit_captain|1|plain|great_dane_axe|fp|blocked|1.0|3.7
G|bandit_captain|1|plain|ash_spear|tp|blocked|1.2|6.0
G|bandit_captain|1|plain|ash_spear|was|blocked|1.2|5.8
G|bandit_captain|1|plain|ash_spear|fp|blocked|0.9|3.5
G|bandit_captain|1|heavy|arming_sword+shield|tp|blocked|2.1|10.3
G|bandit_captain|1|heavy|arming_sword+shield|was|blocked|2.2|10.7
G|bandit_captain|1|heavy|arming_sword+shield|fp|blocked|1.8|6.9
G|bandit_captain|1|heavy|arming_sword|tp|blocked|2.2|10.7
G|bandit_captain|1|heavy|arming_sword|was|blocked|2.2|10.8
G|bandit_captain|1|heavy|arming_sword|fp|blocked|1.8|6.7
G|bandit_captain|1|heavy|rondel_dagger|tp|blocked|2.2|10.9
G|bandit_captain|1|heavy|rondel_dagger|was|blocked|2.3|11.0
G|bandit_captain|1|heavy|rondel_dagger|fp|blocked|1.8|7.3
G|bandit_captain|1|heavy|great_dane_axe|tp|blocked|2.2|10.9
G|bandit_captain|1|heavy|great_dane_axe|was|blocked|2.3|11.3
G|bandit_captain|1|heavy|great_dane_axe|fp|blocked|1.8|7.0
G|bandit_captain|1|heavy|ash_spear|tp|blocked|2.1|10.3
G|bandit_captain|1|heavy|ash_spear|was|blocked|2.3|11.0
G|bandit_captain|1|heavy|ash_spear|fp|blocked|1.7|6.2
G|bandit_captain|2|plain|arming_sword+shield|tp|blocked|1.4|6.8
G|bandit_captain|2|plain|arming_sword+shield|was|blocked|1.4|6.6
G|bandit_captain|2|plain|arming_sword+shield|fp|blocked|1.1|4.3
G|bandit_captain|2|plain|arming_sword|tp|blocked|1.3|6.3
G|bandit_captain|2|plain|arming_sword|was|blocked|1.4|6.9
G|bandit_captain|2|plain|arming_sword|fp|blocked|1.1|4.2
G|bandit_captain|2|plain|rondel_dagger|tp|blocked|1.3|6.4
G|bandit_captain|2|plain|rondel_dagger|was|blocked|1.4|6.9
G|bandit_captain|2|plain|rondel_dagger|fp|blocked|1.0|4.2
G|bandit_captain|2|plain|great_dane_axe|tp|blocked|1.3|6.4
G|bandit_captain|2|plain|great_dane_axe|was|blocked|1.3|6.5
G|bandit_captain|2|plain|great_dane_axe|fp|blocked|1.1|4.4
G|bandit_captain|2|plain|ash_spear|tp|blocked|1.4|6.9
G|bandit_captain|2|plain|ash_spear|was|blocked|1.4|6.6
G|bandit_captain|2|plain|ash_spear|fp|blocked|1.1|3.9
G|bandit_captain|2|sweep|arming_sword+shield|tp|guard_break|0.0|27.5
G|bandit_captain|2|sweep|arming_sword+shield|was|guard_break|0.0|27.0
G|bandit_captain|2|sweep|arming_sword+shield|fp|guard_break|0.0|17.6
G|bandit_captain|2|sweep|arming_sword|tp|guard_break|0.0|26.2
G|bandit_captain|2|sweep|arming_sword|was|guard_break|0.0|28.3
G|bandit_captain|2|sweep|arming_sword|fp|guard_break|0.0|17.7
G|bandit_captain|2|sweep|rondel_dagger|tp|guard_break|0.0|27.2
G|bandit_captain|2|sweep|rondel_dagger|was|guard_break|0.0|25.7
G|bandit_captain|2|sweep|rondel_dagger|fp|guard_break|0.0|17.7
G|bandit_captain|2|sweep|great_dane_axe|tp|guard_break|0.0|26.9
G|bandit_captain|2|sweep|great_dane_axe|was|guard_break|0.0|26.9
G|bandit_captain|2|sweep|great_dane_axe|fp|guard_break|0.0|17.5
G|bandit_captain|2|sweep|ash_spear|tp|guard_break|0.0|25.9
G|bandit_captain|2|sweep|ash_spear|was|guard_break|0.0|26.0
G|bandit_captain|2|sweep|ash_spear|fp|guard_break|0.0|15.8
G|bandit_captain|2|heavy|arming_sword+shield|tp|blocked|2.6|12.5
G|bandit_captain|2|heavy|arming_sword+shield|was|blocked|2.5|12.2
G|bandit_captain|2|heavy|arming_sword+shield|fp|blocked|1.9|7.2
G|bandit_captain|2|heavy|arming_sword|tp|blocked|2.6|12.4
G|bandit_captain|2|heavy|arming_sword|was|blocked|2.3|11.3
G|bandit_captain|2|heavy|arming_sword|fp|blocked|1.9|7.3
G|bandit_captain|2|heavy|rondel_dagger|tp|blocked|2.4|11.7
G|bandit_captain|2|heavy|rondel_dagger|was|blocked|2.5|12.3
G|bandit_captain|2|heavy|rondel_dagger|fp|blocked|2.0|8.1
G|bandit_captain|2|heavy|great_dane_axe|tp|blocked|2.5|12.2
G|bandit_captain|2|heavy|great_dane_axe|was|blocked|2.4|11.5
G|bandit_captain|2|heavy|great_dane_axe|fp|blocked|2.0|7.9
G|bandit_captain|2|heavy|ash_spear|tp|blocked|2.6|12.5
G|bandit_captain|2|heavy|ash_spear|was|blocked|2.4|11.7
G|bandit_captain|2|heavy|ash_spear|fp|blocked|1.9|6.9
G|bandit_captain|3|plain|arming_sword+shield|tp|blocked|1.5|7.4
G|bandit_captain|3|plain|arming_sword+shield|was|blocked|1.6|7.6
G|bandit_captain|3|plain|arming_sword+shield|fp|blocked|1.2|4.6
G|bandit_captain|3|plain|arming_sword|tp|blocked|1.5|7.5
G|bandit_captain|3|plain|arming_sword|was|blocked|1.6|7.7
G|bandit_captain|3|plain|arming_sword|fp|blocked|1.3|4.8
G|bandit_captain|3|plain|rondel_dagger|tp|blocked|1.6|7.7
G|bandit_captain|3|plain|rondel_dagger|was|blocked|1.5|7.4
G|bandit_captain|3|plain|rondel_dagger|fp|blocked|1.2|4.9
G|bandit_captain|3|plain|great_dane_axe|tp|blocked|1.6|7.9
G|bandit_captain|3|plain|great_dane_axe|was|blocked|1.6|7.9
G|bandit_captain|3|plain|great_dane_axe|fp|blocked|1.2|4.7
G|bandit_captain|3|plain|ash_spear|tp|blocked|1.5|7.4
G|bandit_captain|3|plain|ash_spear|was|blocked|1.5|7.2
G|bandit_captain|3|plain|ash_spear|fp|blocked|1.2|4.5
G|bandit_captain|3|heavy|arming_sword+shield|tp|blocked|2.5|12.3
G|bandit_captain|3|heavy|arming_sword+shield|was|blocked|2.6|12.6
G|bandit_captain|3|heavy|arming_sword+shield|fp|blocked|1.9|7.2
G|bandit_captain|3|heavy|arming_sword|tp|blocked|2.4|11.8
G|bandit_captain|3|heavy|arming_sword|was|blocked|2.6|12.6
G|bandit_captain|3|heavy|arming_sword|fp|blocked|1.9|7.2
G|bandit_captain|3|heavy|rondel_dagger|tp|blocked|2.5|12.2
G|bandit_captain|3|heavy|rondel_dagger|was|blocked|2.4|11.5
G|bandit_captain|3|heavy|rondel_dagger|fp|blocked|1.9|7.6
G|bandit_captain|3|heavy|great_dane_axe|tp|blocked|2.5|11.9
G|bandit_captain|3|heavy|great_dane_axe|was|blocked|2.4|11.4
G|bandit_captain|3|heavy|great_dane_axe|fp|blocked|2.1|8.0
G|bandit_captain|3|heavy|ash_spear|tp|blocked|2.5|11.9
G|bandit_captain|3|heavy|ash_spear|was|blocked|2.4|11.6
G|bandit_captain|3|heavy|ash_spear|fp|blocked|2.0|7.5
  [PASS] BVF planted: a dodge that protects for no time is noticed
G|smuggler_queen|1|plain|arming_sword+shield|tp|blocked|1.3|6.3
G|smuggler_queen|1|plain|arming_sword+shield|was|blocked|1.3|6.3
G|smuggler_queen|1|plain|arming_sword+shield|fp|blocked|1.0|3.9
G|smuggler_queen|1|plain|arming_sword|tp|blocked|1.3|6.2
G|smuggler_queen|1|plain|arming_sword|was|blocked|1.2|5.8
G|smuggler_queen|1|plain|arming_sword|fp|blocked|1.0|3.7
G|smuggler_queen|1|plain|rondel_dagger|tp|blocked|1.2|5.8
G|smuggler_queen|1|plain|rondel_dagger|was|blocked|1.2|6.0
G|smuggler_queen|1|plain|rondel_dagger|fp|blocked|1.0|4.1
G|smuggler_queen|1|plain|great_dane_axe|tp|blocked|1.2|5.9
G|smuggler_queen|1|plain|great_dane_axe|was|blocked|1.2|5.8
G|smuggler_queen|1|plain|great_dane_axe|fp|blocked|1.0|3.8
G|smuggler_queen|1|plain|ash_spear|tp|blocked|1.2|5.9
G|smuggler_queen|1|plain|ash_spear|was|blocked|1.2|5.7
G|smuggler_queen|1|plain|ash_spear|fp|blocked|0.9|3.4
G|smuggler_queen|1|sweep|arming_sword+shield|tp|guard_break|0.0|23.5
G|smuggler_queen|1|sweep|arming_sword+shield|was|guard_break|0.0|25.4
G|smuggler_queen|1|sweep|arming_sword+shield|fp|guard_break|0.0|14.9
G|smuggler_queen|1|sweep|arming_sword|tp|guard_break|0.0|23.7
G|smuggler_queen|1|sweep|arming_sword|was|guard_break|0.0|24.3
G|smuggler_queen|1|sweep|arming_sword|fp|guard_break|0.0|14.8
G|smuggler_queen|1|sweep|rondel_dagger|tp|guard_break|0.0|23.4
G|smuggler_queen|1|sweep|rondel_dagger|was|guard_break|0.0|24.2
G|smuggler_queen|1|sweep|rondel_dagger|fp|guard_break|0.0|16.9
G|smuggler_queen|1|sweep|great_dane_axe|tp|guard_break|0.0|25.6
G|smuggler_queen|1|sweep|great_dane_axe|was|guard_break|0.0|24.5
G|smuggler_queen|1|sweep|great_dane_axe|fp|guard_break|0.0|16.4
G|smuggler_queen|1|sweep|ash_spear|tp|guard_break|0.0|25.0
G|smuggler_queen|1|sweep|ash_spear|was|guard_break|0.0|25.3
G|smuggler_queen|1|sweep|ash_spear|fp|guard_break|0.0|15.5
G|smuggler_queen|1|heavy|arming_sword+shield|tp|blocked|2.1|10.3
G|smuggler_queen|1|heavy|arming_sword+shield|was|blocked|2.2|10.6
G|smuggler_queen|1|heavy|arming_sword+shield|fp|blocked|1.8|6.9
G|smuggler_queen|1|heavy|arming_sword|tp|blocked|2.1|10.3
G|smuggler_queen|1|heavy|arming_sword|was|blocked|2.2|10.7
G|smuggler_queen|1|heavy|arming_sword|fp|blocked|1.9|7.1
G|smuggler_queen|1|heavy|rondel_dagger|tp|blocked|2.3|11.3
G|smuggler_queen|1|heavy|rondel_dagger|was|blocked|2.2|10.8
G|smuggler_queen|1|heavy|rondel_dagger|fp|blocked|1.8|7.2
G|smuggler_queen|1|heavy|great_dane_axe|tp|blocked|2.1|10.4
G|smuggler_queen|1|heavy|great_dane_axe|was|blocked|2.2|10.8
G|smuggler_queen|1|heavy|great_dane_axe|fp|blocked|1.8|7.0
G|smuggler_queen|1|heavy|ash_spear|tp|blocked|2.2|10.5
G|smuggler_queen|1|heavy|ash_spear|was|blocked|2.3|11.3
G|smuggler_queen|1|heavy|ash_spear|fp|blocked|1.7|6.5
G|smuggler_queen|2|plain|arming_sword+shield|tp|blocked|1.4|6.6
G|smuggler_queen|2|plain|arming_sword+shield|was|blocked|1.4|6.6
G|smuggler_queen|2|plain|arming_sword+shield|fp|blocked|1.1|4.3
G|smuggler_queen|2|plain|arming_sword|tp|blocked|1.4|7.0
G|smuggler_queen|2|plain|arming_sword|was|blocked|1.5|7.1
G|smuggler_queen|2|plain|arming_sword|fp|blocked|1.1|4.2
G|smuggler_queen|2|plain|rondel_dagger|tp|blocked|1.5|7.2
G|smuggler_queen|2|plain|rondel_dagger|was|blocked|1.5|7.1
G|smuggler_queen|2|plain|rondel_dagger|fp|blocked|1.2|4.8
G|smuggler_queen|2|plain|great_dane_axe|tp|blocked|1.5|7.2
G|smuggler_queen|2|plain|great_dane_axe|was|blocked|1.4|6.6
G|smuggler_queen|2|plain|great_dane_axe|fp|blocked|1.2|4.6
G|smuggler_queen|2|plain|ash_spear|tp|blocked|1.4|6.8
G|smuggler_queen|2|plain|ash_spear|was|blocked|1.5|7.2
G|smuggler_queen|2|plain|ash_spear|fp|blocked|1.1|4.2
G|smuggler_queen|2|heavy|arming_sword+shield|tp|blocked|2.6|12.5
G|smuggler_queen|2|heavy|arming_sword+shield|was|blocked|2.5|12.2
G|smuggler_queen|2|heavy|arming_sword+shield|fp|blocked|1.9|7.3
G|smuggler_queen|2|heavy|arming_sword|tp|blocked|2.5|12.0
G|smuggler_queen|2|heavy|arming_sword|was|blocked|2.4|11.8
G|smuggler_queen|2|heavy|arming_sword|fp|blocked|2.0|7.4
G|smuggler_queen|2|heavy|rondel_dagger|tp|blocked|2.5|11.9
G|smuggler_queen|2|heavy|rondel_dagger|was|blocked|2.6|12.5
G|smuggler_queen|2|heavy|rondel_dagger|fp|blocked|2.1|8.4
G|smuggler_queen|2|heavy|great_dane_axe|tp|blocked|2.6|12.5
G|smuggler_queen|2|heavy|great_dane_axe|was|blocked|2.5|12.3
G|smuggler_queen|2|heavy|great_dane_axe|fp|blocked|2.0|7.6
G|smuggler_queen|2|heavy|ash_spear|tp|blocked|2.4|11.8
G|smuggler_queen|2|heavy|ash_spear|was|blocked|2.6|12.5
G|smuggler_queen|2|heavy|ash_spear|fp|blocked|2.0|7.4
G|smuggler_queen|3|plain|arming_sword+shield|tp|blocked|1.6|7.8
G|smuggler_queen|3|plain|arming_sword+shield|was|blocked|1.5|7.5
G|smuggler_queen|3|plain|arming_sword+shield|fp|blocked|1.2|4.6
G|smuggler_queen|3|plain|arming_sword|tp|blocked|1.6|7.5
G|smuggler_queen|3|plain|arming_sword|was|blocked|1.6|7.8
G|smuggler_queen|3|plain|arming_sword|fp|blocked|1.3|4.8
G|smuggler_queen|3|plain|rondel_dagger|tp|blocked|1.6|7.8
G|smuggler_queen|3|plain|rondel_dagger|was|blocked|1.5|7.3
G|smuggler_queen|3|plain|rondel_dagger|fp|blocked|1.2|4.8
G|smuggler_queen|3|plain|great_dane_axe|tp|blocked|1.6|7.6
G|smuggler_queen|3|plain|great_dane_axe|was|blocked|1.6|7.7
G|smuggler_queen|3|plain|great_dane_axe|fp|blocked|1.3|4.9
G|smuggler_queen|3|plain|ash_spear|tp|blocked|1.6|7.8
G|smuggler_queen|3|plain|ash_spear|was|blocked|1.5|7.4
G|smuggler_queen|3|plain|ash_spear|fp|blocked|1.3|4.7
G|smuggler_queen|3|sweep|arming_sword+shield|tp|guard_break|0.0|29.9
G|smuggler_queen|3|sweep|arming_sword+shield|was|guard_break|0.0|31.3
G|smuggler_queen|3|sweep|arming_sword+shield|fp|guard_break|0.0|19.1
G|smuggler_queen|3|sweep|arming_sword|tp|guard_break|0.0|31.2
G|smuggler_queen|3|sweep|arming_sword|was|guard_break|0.0|31.2
G|smuggler_queen|3|sweep|arming_sword|fp|guard_break|0.0|18.3
G|smuggler_queen|3|sweep|rondel_dagger|tp|guard_break|0.0|29.7
G|smuggler_queen|3|sweep|rondel_dagger|was|guard_break|0.0|29.5
G|smuggler_queen|3|sweep|rondel_dagger|fp|guard_break|0.0|20.0
G|smuggler_queen|3|sweep|great_dane_axe|tp|guard_break|0.0|32.2
G|smuggler_queen|3|sweep|great_dane_axe|was|guard_break|0.0|32.1
G|smuggler_queen|3|sweep|great_dane_axe|fp|guard_break|0.0|19.8
G|smuggler_queen|3|sweep|ash_spear|tp|guard_break|0.0|31.5
G|smuggler_queen|3|sweep|ash_spear|was|guard_break|0.0|30.1
G|smuggler_queen|3|sweep|ash_spear|fp|guard_break|0.0|19.2
G|smuggler_queen|3|heavy|arming_sword+shield|tp|blocked|2.4|11.5
G|smuggler_queen|3|heavy|arming_sword+shield|was|blocked|2.4|11.9
G|smuggler_queen|3|heavy|arming_sword+shield|fp|blocked|2.0|7.7
G|smuggler_queen|3|heavy|arming_sword|tp|blocked|2.6|12.5
G|smuggler_queen|3|heavy|arming_sword|was|blocked|2.5|12.1
G|smuggler_queen|3|heavy|arming_sword|fp|blocked|2.0|7.6
G|smuggler_queen|3|heavy|rondel_dagger|tp|blocked|2.6|12.6
G|smuggler_queen|3|heavy|rondel_dagger|was|blocked|2.4|11.7
G|smuggler_queen|3|heavy|rondel_dagger|fp|blocked|1.9|7.6
G|smuggler_queen|3|heavy|great_dane_axe|tp|blocked|2.5|12.1
G|smuggler_queen|3|heavy|great_dane_axe|was|blocked|2.4|11.8
G|smuggler_queen|3|heavy|great_dane_axe|fp|blocked|2.0|7.8
G|smuggler_queen|3|heavy|ash_spear|tp|blocked|2.4|11.5
G|smuggler_queen|3|heavy|ash_spear|was|blocked|2.5|12.4
G|smuggler_queen|3|heavy|ash_spear|fp|blocked|1.9|7.2
G|smuggler_queen|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|30.6
G|smuggler_queen|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|31.4
G|smuggler_queen|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|19.5
G|smuggler_queen|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|31.7
G|smuggler_queen|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|30.4
G|smuggler_queen|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|18.7
G|smuggler_queen|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|32.2
G|smuggler_queen|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|32.3
G|smuggler_queen|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|20.3
G|smuggler_queen|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|30.2
G|smuggler_queen|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|29.3
G|smuggler_queen|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|19.7
G|smuggler_queen|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|31.3
G|smuggler_queen|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|31.6
G|smuggler_queen|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|18.5
G|rat_king|1|plain|arming_sword+shield|tp|blocked|1.2|5.9
G|rat_king|1|plain|arming_sword+shield|was|blocked|1.1|5.5
G|rat_king|1|plain|arming_sword+shield|fp|blocked|1.0|3.6
G|rat_king|1|plain|arming_sword|tp|blocked|1.1|5.5
G|rat_king|1|plain|arming_sword|was|blocked|1.1|5.4
G|rat_king|1|plain|arming_sword|fp|blocked|0.9|3.5
G|rat_king|1|plain|rondel_dagger|tp|blocked|1.1|5.5
G|rat_king|1|plain|rondel_dagger|was|blocked|1.1|5.4
G|rat_king|1|plain|rondel_dagger|fp|blocked|0.9|3.7
G|rat_king|1|plain|great_dane_axe|tp|blocked|1.2|5.9
G|rat_king|1|plain|great_dane_axe|was|blocked|1.1|5.4
G|rat_king|1|plain|great_dane_axe|fp|blocked|0.9|3.5
G|rat_king|1|plain|ash_spear|tp|blocked|1.1|5.6
G|rat_king|1|plain|ash_spear|was|blocked|1.1|5.5
G|rat_king|1|plain|ash_spear|fp|blocked|0.9|3.5
G|rat_king|1|sweep|arming_sword+shield|tp|guard_break|0.0|22.1
G|rat_king|1|sweep|arming_sword+shield|was|guard_break|0.0|22.9
G|rat_king|1|sweep|arming_sword+shield|fp|guard_break|0.0|14.6
G|rat_king|1|sweep|arming_sword|tp|guard_break|0.0|23.8
G|rat_king|1|sweep|arming_sword|was|guard_break|0.0|23.2
G|rat_king|1|sweep|arming_sword|fp|guard_break|0.0|14.1
G|rat_king|1|sweep|rondel_dagger|tp|guard_break|0.0|22.6
G|rat_king|1|sweep|rondel_dagger|was|guard_break|0.0|23.1
G|rat_king|1|sweep|rondel_dagger|fp|guard_break|0.0|14.7
G|rat_king|1|sweep|great_dane_axe|tp|guard_break|0.0|22.6
G|rat_king|1|sweep|great_dane_axe|was|guard_break|0.0|24.0
G|rat_king|1|sweep|great_dane_axe|fp|guard_break|0.0|14.7
G|rat_king|1|sweep|ash_spear|tp|guard_break|0.0|22.8
G|rat_king|1|sweep|ash_spear|was|guard_break|0.0|24.0
G|rat_king|1|sweep|ash_spear|fp|guard_break|0.0|13.7
G|rat_king|1|heavy|arming_sword+shield|tp|blocked|2.0|9.6
G|rat_king|1|heavy|arming_sword+shield|was|blocked|2.0|9.6
G|rat_king|1|heavy|arming_sword+shield|fp|blocked|1.6|6.0
G|rat_king|1|heavy|arming_sword|tp|blocked|2.1|10.1
G|rat_king|1|heavy|arming_sword|was|blocked|2.2|10.6
G|rat_king|1|heavy|arming_sword|fp|blocked|1.7|6.5
G|rat_king|1|heavy|rondel_dagger|tp|blocked|2.0|9.7
G|rat_king|1|heavy|rondel_dagger|was|blocked|2.1|10.2
G|rat_king|1|heavy|rondel_dagger|fp|blocked|1.6|6.5
G|rat_king|1|heavy|great_dane_axe|tp|blocked|2.1|10.1
G|rat_king|1|heavy|great_dane_axe|was|blocked|2.0|9.6
G|rat_king|1|heavy|great_dane_axe|fp|blocked|1.6|6.2
G|rat_king|1|heavy|ash_spear|tp|blocked|2.1|10.1
G|rat_king|1|heavy|ash_spear|was|blocked|2.1|10.3
G|rat_king|1|heavy|ash_spear|fp|blocked|1.7|6.2
G|rat_king|2|plain (dark)|arming_sword+shield|tp|blocked|1.3|6.2
G|rat_king|2|plain (dark)|arming_sword+shield|was|blocked|1.4|6.7
G|rat_king|2|plain (dark)|arming_sword+shield|fp|blocked|1.1|4.1
G|rat_king|2|plain (dark)|arming_sword|tp|blocked|1.4|6.7
G|rat_king|2|plain (dark)|arming_sword|was|blocked|1.4|6.7
G|rat_king|2|plain (dark)|arming_sword|fp|blocked|1.0|3.9
G|rat_king|2|plain (dark)|rondel_dagger|tp|blocked|1.4|6.7
G|rat_king|2|plain (dark)|rondel_dagger|was|blocked|1.3|6.4
G|rat_king|2|plain (dark)|rondel_dagger|fp|blocked|1.1|4.5
G|rat_king|2|plain (dark)|great_dane_axe|tp|blocked|1.4|6.6
G|rat_king|2|plain (dark)|great_dane_axe|was|blocked|1.4|6.7
G|rat_king|2|plain (dark)|great_dane_axe|fp|blocked|1.0|3.9
G|rat_king|2|plain (dark)|ash_spear|tp|blocked|1.3|6.4
G|rat_king|2|plain (dark)|ash_spear|was|blocked|1.4|6.7
G|rat_king|2|plain (dark)|ash_spear|fp|blocked|1.0|3.8
G|rat_king|2|heavy (dark)|arming_sword+shield|tp|blocked|2.3|11.4
G|rat_king|2|heavy (dark)|arming_sword+shield|was|blocked|2.4|11.7
G|rat_king|2|heavy (dark)|arming_sword+shield|fp|blocked|1.8|6.9
G|rat_king|2|heavy (dark)|arming_sword|tp|blocked|2.3|11.0
G|rat_king|2|heavy (dark)|arming_sword|was|blocked|2.3|11.4
G|rat_king|2|heavy (dark)|arming_sword|fp|blocked|1.9|7.3
G|rat_king|2|heavy (dark)|rondel_dagger|tp|blocked|2.3|11.1
G|rat_king|2|heavy (dark)|rondel_dagger|was|blocked|2.2|10.9
G|rat_king|2|heavy (dark)|rondel_dagger|fp|blocked|1.9|7.5
G|rat_king|2|heavy (dark)|great_dane_axe|tp|blocked|2.4|11.6
G|rat_king|2|heavy (dark)|great_dane_axe|was|blocked|2.4|11.6
G|rat_king|2|heavy (dark)|great_dane_axe|fp|blocked|1.9|7.4
G|rat_king|2|heavy (dark)|ash_spear|tp|blocked|2.2|10.9
G|rat_king|2|heavy (dark)|ash_spear|was|blocked|2.2|10.7
G|rat_king|2|heavy (dark)|ash_spear|fp|blocked|1.8|6.8
G|naga_oracle|1|plain|arming_sword+shield|tp|blocked|1.7|8.4
G|naga_oracle|1|plain|arming_sword+shield|was|blocked|1.7|8.4
G|naga_oracle|1|plain|arming_sword+shield|fp|blocked|1.4|5.2
G|naga_oracle|1|plain|arming_sword|tp|blocked|1.7|8.3
G|naga_oracle|1|plain|arming_sword|was|blocked|1.6|7.8
G|naga_oracle|1|plain|arming_sword|fp|blocked|1.3|4.9
G|naga_oracle|1|plain|rondel_dagger|tp|blocked|1.6|7.8
G|naga_oracle|1|plain|rondel_dagger|was|blocked|1.6|8.0
G|naga_oracle|1|plain|rondel_dagger|fp|blocked|1.4|5.5
G|naga_oracle|1|plain|great_dane_axe|tp|blocked|1.6|7.8
G|naga_oracle|1|plain|great_dane_axe|was|blocked|1.6|7.8
G|naga_oracle|1|plain|great_dane_axe|fp|blocked|1.3|5.0
G|naga_oracle|1|plain|ash_spear|tp|blocked|1.6|7.8
G|naga_oracle|1|plain|ash_spear|was|blocked|1.6|7.6
G|naga_oracle|1|plain|ash_spear|fp|blocked|1.2|4.6
G|naga_oracle|1|heavy|arming_sword+shield|tp|blocked|2.8|13.8
G|naga_oracle|1|heavy|arming_sword+shield|was|blocked|3.1|15.0
G|naga_oracle|1|heavy|arming_sword+shield|fp|blocked|2.4|9.2
G|naga_oracle|1|heavy|arming_sword|tp|blocked|3.0|14.3
G|naga_oracle|1|heavy|arming_sword|was|blocked|3.0|14.7
G|naga_oracle|1|heavy|arming_sword|fp|blocked|2.3|8.7
G|naga_oracle|1|heavy|rondel_dagger|tp|blocked|3.1|15.0
G|naga_oracle|1|heavy|rondel_dagger|was|blocked|2.9|13.9
G|naga_oracle|1|heavy|rondel_dagger|fp|blocked|2.4|9.5
G|naga_oracle|1|heavy|great_dane_axe|tp|blocked|2.9|14.3
G|naga_oracle|1|heavy|great_dane_axe|was|blocked|2.9|14.2
G|naga_oracle|1|heavy|great_dane_axe|fp|blocked|2.3|8.9
G|naga_oracle|1|heavy|ash_spear|tp|blocked|2.9|14.2
G|naga_oracle|1|heavy|ash_spear|was|blocked|2.9|14.0
G|naga_oracle|1|heavy|ash_spear|fp|blocked|2.2|8.3
G|naga_oracle|2|plain|arming_sword+shield|tp|blocked|1.7|8.4
G|naga_oracle|2|plain|arming_sword+shield|was|blocked|1.8|8.6
G|naga_oracle|2|plain|arming_sword+shield|fp|blocked|1.4|5.4
G|naga_oracle|2|plain|arming_sword|tp|blocked|1.8|8.6
G|naga_oracle|2|plain|arming_sword|was|blocked|1.8|9.0
G|naga_oracle|2|plain|arming_sword|fp|blocked|1.5|5.7
G|naga_oracle|2|plain|rondel_dagger|tp|blocked|1.8|8.7
G|naga_oracle|2|plain|rondel_dagger|was|blocked|1.9|9.2
G|naga_oracle|2|plain|rondel_dagger|fp|blocked|1.4|5.9
G|naga_oracle|2|plain|great_dane_axe|tp|blocked|1.9|9.2
G|naga_oracle|2|plain|great_dane_axe|was|blocked|1.8|8.8
G|naga_oracle|2|plain|great_dane_axe|fp|blocked|1.5|5.8
G|naga_oracle|2|plain|ash_spear|tp|blocked|1.8|8.9
G|naga_oracle|2|plain|ash_spear|was|blocked|1.8|8.8
G|naga_oracle|2|plain|ash_spear|fp|blocked|1.5|5.4
G|naga_oracle|2|sweep|arming_sword+shield|tp|guard_break|0.0|36.7
G|naga_oracle|2|sweep|arming_sword+shield|was|guard_break|0.0|35.9
G|naga_oracle|2|sweep|arming_sword+shield|fp|guard_break|0.0|22.7
G|naga_oracle|2|sweep|arming_sword|tp|guard_break|0.0|35.9
G|naga_oracle|2|sweep|arming_sword|was|guard_break|0.0|35.9
G|naga_oracle|2|sweep|arming_sword|fp|guard_break|0.0|21.5
G|naga_oracle|2|sweep|rondel_dagger|tp|guard_break|0.0|34.4
G|naga_oracle|2|sweep|rondel_dagger|was|guard_break|0.0|34.5
G|naga_oracle|2|sweep|rondel_dagger|fp|guard_break|0.0|24.0
G|naga_oracle|2|sweep|great_dane_axe|tp|guard_break|0.0|37.8
G|naga_oracle|2|sweep|great_dane_axe|was|guard_break|0.0|37.0
G|naga_oracle|2|sweep|great_dane_axe|fp|guard_break|0.0|22.1
G|naga_oracle|2|sweep|ash_spear|tp|guard_break|0.0|36.4
G|naga_oracle|2|sweep|ash_spear|was|guard_break|0.0|35.0
G|naga_oracle|2|sweep|ash_spear|fp|guard_break|0.0|21.7
G|naga_oracle|2|heavy|arming_sword+shield|tp|blocked|3.1|15.1
G|naga_oracle|2|heavy|arming_sword+shield|was|blocked|3.3|16.1
G|naga_oracle|2|heavy|arming_sword+shield|fp|blocked|2.6|10.1
G|naga_oracle|2|heavy|arming_sword|tp|blocked|3.3|15.9
G|naga_oracle|2|heavy|arming_sword|was|blocked|3.4|16.5
G|naga_oracle|2|heavy|arming_sword|fp|blocked|2.6|10.0
G|naga_oracle|2|heavy|rondel_dagger|tp|blocked|3.3|16.3
G|naga_oracle|2|heavy|rondel_dagger|was|blocked|3.4|16.5
G|naga_oracle|2|heavy|rondel_dagger|fp|blocked|2.6|10.5
G|naga_oracle|2|heavy|great_dane_axe|tp|blocked|3.4|16.5
G|naga_oracle|2|heavy|great_dane_axe|was|blocked|3.4|16.4
G|naga_oracle|2|heavy|great_dane_axe|fp|blocked|2.7|10.4
G|naga_oracle|2|heavy|ash_spear|tp|blocked|3.4|16.5
G|naga_oracle|2|heavy|ash_spear|was|blocked|3.2|15.6
G|naga_oracle|2|heavy|ash_spear|fp|blocked|2.6|9.8
G|naga_oracle|3|plain|arming_sword+shield|tp|blocked|1.9|9.2
G|naga_oracle|3|plain|arming_sword+shield|was|blocked|2.0|9.7
G|naga_oracle|3|plain|arming_sword+shield|fp|blocked|1.6|5.9
G|naga_oracle|3|plain|arming_sword|tp|blocked|2.0|9.5
G|naga_oracle|3|plain|arming_sword|was|blocked|1.9|9.4
G|naga_oracle|3|plain|arming_sword|fp|blocked|1.7|6.3
G|naga_oracle|3|plain|rondel_dagger|tp|blocked|2.0|9.8
G|naga_oracle|3|plain|rondel_dagger|was|blocked|2.0|9.5
G|naga_oracle|3|plain|rondel_dagger|fp|blocked|1.6|6.6
G|naga_oracle|3|plain|great_dane_axe|tp|blocked|1.9|9.2
G|naga_oracle|3|plain|great_dane_axe|was|blocked|2.0|9.6
G|naga_oracle|3|plain|great_dane_axe|fp|blocked|1.7|6.4
G|naga_oracle|3|plain|ash_spear|tp|blocked|2.1|10.0
G|naga_oracle|3|plain|ash_spear|was|blocked|1.9|9.4
G|naga_oracle|3|plain|ash_spear|fp|blocked|1.6|5.8
G|naga_oracle|3|heavy|arming_sword+shield|tp|blocked|3.4|16.3
G|naga_oracle|3|heavy|arming_sword+shield|was|blocked|3.4|16.7
G|naga_oracle|3|heavy|arming_sword+shield|fp|blocked|2.6|9.9
G|naga_oracle|3|heavy|arming_sword|tp|blocked|3.2|15.7
G|naga_oracle|3|heavy|arming_sword|was|blocked|3.2|15.8
G|naga_oracle|3|heavy|arming_sword|fp|blocked|2.7|10.2
G|naga_oracle|3|heavy|rondel_dagger|tp|blocked|3.4|16.3
G|naga_oracle|3|heavy|rondel_dagger|was|blocked|3.4|16.7
G|naga_oracle|3|heavy|rondel_dagger|fp|blocked|2.7|11.0
G|naga_oracle|3|heavy|great_dane_axe|tp|blocked|3.3|15.9
G|naga_oracle|3|heavy|great_dane_axe|was|blocked|3.3|15.9
G|naga_oracle|3|heavy|great_dane_axe|fp|blocked|2.6|10.1
G|naga_oracle|3|heavy|ash_spear|tp|blocked|3.3|16.1
G|naga_oracle|3|heavy|ash_spear|was|blocked|3.2|15.5
G|naga_oracle|3|heavy|ash_spear|fp|blocked|2.7|10.0
G|naga_oracle|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|40.6
G|naga_oracle|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|40.7
G|naga_oracle|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|23.8
G|naga_oracle|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|37.6
G|naga_oracle|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|39.6
G|naga_oracle|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|25.3
G|naga_oracle|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|40.6
G|naga_oracle|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|40.9
G|naga_oracle|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|25.9
G|naga_oracle|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|41.1
G|naga_oracle|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|38.3
G|naga_oracle|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|24.9
G|naga_oracle|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|38.0
G|naga_oracle|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|38.8
G|naga_oracle|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|23.0
G|ember_wyrm|1|plain|arming_sword+shield|tp|blocked|1.7|8.3
G|ember_wyrm|1|plain|arming_sword+shield|was|blocked|1.7|8.3
G|ember_wyrm|1|plain|arming_sword+shield|fp|blocked|1.4|5.2
G|ember_wyrm|1|plain|arming_sword|tp|blocked|1.7|8.2
G|ember_wyrm|1|plain|arming_sword|was|blocked|1.6|7.7
G|ember_wyrm|1|plain|arming_sword|fp|blocked|1.3|4.8
G|ember_wyrm|1|plain|rondel_dagger|tp|blocked|1.6|7.7
G|ember_wyrm|1|plain|rondel_dagger|was|blocked|1.6|7.9
G|ember_wyrm|1|plain|rondel_dagger|fp|blocked|1.3|5.4
G|ember_wyrm|1|plain|great_dane_axe|tp|blocked|1.6|7.7
G|ember_wyrm|1|plain|great_dane_axe|was|blocked|1.6|7.6
G|ember_wyrm|1|plain|great_dane_axe|fp|blocked|1.3|5.0
G|ember_wyrm|1|plain|ash_spear|tp|blocked|1.6|7.7
G|ember_wyrm|1|plain|ash_spear|was|blocked|1.5|7.5
G|ember_wyrm|1|plain|ash_spear|fp|blocked|1.2|4.5
G|ember_wyrm|1|sweep|arming_sword+shield|tp|guard_break|0.0|30.9
G|ember_wyrm|1|sweep|arming_sword+shield|was|guard_break|0.0|32.9
G|ember_wyrm|1|sweep|arming_sword+shield|fp|guard_break|0.0|20.6
G|ember_wyrm|1|sweep|arming_sword|tp|guard_break|0.0|33.7
G|ember_wyrm|1|sweep|arming_sword|was|guard_break|0.0|32.1
G|ember_wyrm|1|sweep|arming_sword|fp|guard_break|0.0|19.9
G|ember_wyrm|1|sweep|rondel_dagger|tp|guard_break|0.0|31.8
G|ember_wyrm|1|sweep|rondel_dagger|was|guard_break|0.0|31.1
G|ember_wyrm|1|sweep|rondel_dagger|fp|guard_break|0.0|21.0
G|ember_wyrm|1|sweep|great_dane_axe|tp|guard_break|0.0|31.5
G|ember_wyrm|1|sweep|great_dane_axe|was|guard_break|0.0|33.3
G|ember_wyrm|1|sweep|great_dane_axe|fp|guard_break|0.0|21.4
G|ember_wyrm|1|sweep|ash_spear|tp|guard_break|0.0|33.8
G|ember_wyrm|1|sweep|ash_spear|was|guard_break|0.0|33.3
G|ember_wyrm|1|sweep|ash_spear|fp|guard_break|0.0|19.3
G|ember_wyrm|1|heavy|arming_sword+shield|tp|blocked|3.0|14.5
G|ember_wyrm|1|heavy|arming_sword+shield|was|blocked|2.9|14.3
G|ember_wyrm|1|heavy|arming_sword+shield|fp|blocked|2.4|9.0
G|ember_wyrm|1|heavy|arming_sword|tp|blocked|2.9|14.3
G|ember_wyrm|1|heavy|arming_sword|was|blocked|2.9|14.2
G|ember_wyrm|1|heavy|arming_sword|fp|blocked|2.5|9.3
G|ember_wyrm|1|heavy|rondel_dagger|tp|blocked|2.9|14.1
G|ember_wyrm|1|heavy|rondel_dagger|was|blocked|3.0|14.4
G|ember_wyrm|1|heavy|rondel_dagger|fp|blocked|2.3|9.2
G|ember_wyrm|1|heavy|great_dane_axe|tp|blocked|2.8|13.5
G|ember_wyrm|1|heavy|great_dane_axe|was|blocked|3.0|14.7
G|ember_wyrm|1|heavy|great_dane_axe|fp|blocked|2.4|9.2
G|ember_wyrm|1|heavy|ash_spear|tp|blocked|2.9|14.2
G|ember_wyrm|1|heavy|ash_spear|was|blocked|2.8|13.6
G|ember_wyrm|1|heavy|ash_spear|fp|blocked|2.3|8.6
G|ember_wyrm|2|plain|arming_sword+shield|tp|blocked|1.9|9.3
G|ember_wyrm|2|plain|arming_sword+shield|was|blocked|1.9|9.4
G|ember_wyrm|2|plain|arming_sword+shield|fp|blocked|1.4|5.4
G|ember_wyrm|2|plain|arming_sword|tp|blocked|1.9|9.2
G|ember_wyrm|2|plain|arming_sword|was|blocked|1.9|9.1
G|ember_wyrm|2|plain|arming_sword|fp|blocked|1.5|5.9
G|ember_wyrm|2|plain|rondel_dagger|tp|blocked|1.9|9.1
G|ember_wyrm|2|plain|rondel_dagger|was|blocked|1.9|9.3
G|ember_wyrm|2|plain|rondel_dagger|fp|blocked|1.5|5.9
G|ember_wyrm|2|plain|great_dane_axe|tp|blocked|1.8|8.7
G|ember_wyrm|2|plain|great_dane_axe|was|blocked|1.9|9.4
G|ember_wyrm|2|plain|great_dane_axe|fp|blocked|1.5|5.8
G|ember_wyrm|2|plain|ash_spear|tp|blocked|1.9|9.2
G|ember_wyrm|2|plain|ash_spear|was|blocked|1.9|9.0
G|ember_wyrm|2|plain|ash_spear|fp|blocked|1.5|5.7
G|ember_wyrm|2|heavy|arming_sword+shield|tp|blocked|3.1|15.2
G|ember_wyrm|2|heavy|arming_sword+shield|was|blocked|3.2|15.7
G|ember_wyrm|2|heavy|arming_sword+shield|fp|blocked|2.7|10.2
G|ember_wyrm|2|heavy|arming_sword|tp|blocked|3.3|16.2
G|ember_wyrm|2|heavy|arming_sword|was|blocked|3.2|15.4
G|ember_wyrm|2|heavy|arming_sword|fp|blocked|2.5|9.4
G|ember_wyrm|2|heavy|rondel_dagger|tp|blocked|3.4|16.4
G|ember_wyrm|2|heavy|rondel_dagger|was|blocked|3.4|16.5
G|ember_wyrm|2|heavy|rondel_dagger|fp|blocked|2.6|10.7
G|ember_wyrm|2|heavy|great_dane_axe|tp|blocked|3.4|16.5
G|ember_wyrm|2|heavy|great_dane_axe|was|blocked|3.2|15.7
G|ember_wyrm|2|heavy|great_dane_axe|fp|blocked|2.7|10.3
G|ember_wyrm|2|heavy|ash_spear|tp|blocked|3.4|16.4
G|ember_wyrm|2|heavy|ash_spear|was|blocked|3.3|16.1
G|ember_wyrm|2|heavy|ash_spear|fp|blocked|2.6|9.7
G|ember_wyrm|3|plain|arming_sword+shield|tp|blocked|2.1|10.2
G|ember_wyrm|3|plain|arming_sword+shield|was|blocked|2.1|10.0
G|ember_wyrm|3|plain|arming_sword+shield|fp|blocked|1.6|6.0
G|ember_wyrm|3|plain|arming_sword|tp|blocked|2.0|9.8
G|ember_wyrm|3|plain|arming_sword|was|blocked|2.0|9.7
G|ember_wyrm|3|plain|arming_sword|fp|blocked|1.6|6.1
G|ember_wyrm|3|plain|rondel_dagger|tp|blocked|2.0|9.8
G|ember_wyrm|3|plain|rondel_dagger|was|blocked|2.1|10.3
G|ember_wyrm|3|plain|rondel_dagger|fp|blocked|1.7|6.9
G|ember_wyrm|3|plain|great_dane_axe|tp|blocked|2.1|10.3
G|ember_wyrm|3|plain|great_dane_axe|was|blocked|2.1|10.1
G|ember_wyrm|3|plain|great_dane_axe|fp|blocked|1.6|6.3
G|ember_wyrm|3|plain|ash_spear|tp|blocked|2.0|9.7
G|ember_wyrm|3|plain|ash_spear|was|blocked|2.1|10.3
G|ember_wyrm|3|plain|ash_spear|fp|blocked|1.6|6.1
G|ember_wyrm|3|sweep|arming_sword+shield|tp|guard_break|0.0|42.0
G|ember_wyrm|3|sweep|arming_sword+shield|was|guard_break|0.0|39.0
G|ember_wyrm|3|sweep|arming_sword+shield|fp|guard_break|0.0|25.9
G|ember_wyrm|3|sweep|arming_sword|tp|guard_break|0.0|41.7
G|ember_wyrm|3|sweep|arming_sword|was|guard_break|0.0|39.1
G|ember_wyrm|3|sweep|arming_sword|fp|guard_break|0.0|26.4
G|ember_wyrm|3|sweep|rondel_dagger|tp|guard_break|0.0|38.6
G|ember_wyrm|3|sweep|rondel_dagger|was|guard_break|0.0|41.4
G|ember_wyrm|3|sweep|rondel_dagger|fp|guard_break|0.0|26.5
G|ember_wyrm|3|sweep|great_dane_axe|tp|guard_break|0.0|42.1
G|ember_wyrm|3|sweep|great_dane_axe|was|guard_break|0.0|39.0
G|ember_wyrm|3|sweep|great_dane_axe|fp|guard_break|0.0|25.6
G|ember_wyrm|3|sweep|ash_spear|tp|guard_break|0.0|40.2
G|ember_wyrm|3|sweep|ash_spear|was|guard_break|0.0|40.7
G|ember_wyrm|3|sweep|ash_spear|fp|guard_break|0.0|23.7
G|ember_wyrm|3|heavy|arming_sword+shield|tp|blocked|3.3|16.1
G|ember_wyrm|3|heavy|arming_sword+shield|was|blocked|3.3|16.1
G|ember_wyrm|3|heavy|arming_sword+shield|fp|blocked|2.6|9.8
G|ember_wyrm|3|heavy|arming_sword|tp|blocked|3.3|16.0
G|ember_wyrm|3|heavy|arming_sword|was|blocked|3.4|16.5
G|ember_wyrm|3|heavy|arming_sword|fp|blocked|2.5|9.4
G|ember_wyrm|3|heavy|rondel_dagger|tp|blocked|3.2|15.6
G|ember_wyrm|3|heavy|rondel_dagger|was|blocked|3.2|15.4
G|ember_wyrm|3|heavy|rondel_dagger|fp|blocked|2.5|10.1
G|ember_wyrm|3|heavy|great_dane_axe|tp|blocked|3.3|16.2
G|ember_wyrm|3|heavy|great_dane_axe|was|blocked|3.1|15.2
G|ember_wyrm|3|heavy|great_dane_axe|fp|blocked|2.6|10.2
G|ember_wyrm|3|heavy|ash_spear|tp|blocked|3.1|15.0
G|ember_wyrm|3|heavy|ash_spear|was|blocked|3.1|15.3
G|ember_wyrm|3|heavy|ash_spear|fp|blocked|2.5|9.3
G|ember_wyrm|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|42.3
G|ember_wyrm|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|41.3
G|ember_wyrm|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|24.6
G|ember_wyrm|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|42.3
G|ember_wyrm|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|38.5
G|ember_wyrm|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|24.7
G|ember_wyrm|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|39.8
G|ember_wyrm|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|41.7
G|ember_wyrm|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|27.4
G|ember_wyrm|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|41.4
G|ember_wyrm|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|39.2
G|ember_wyrm|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|26.7
G|ember_wyrm|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|42.4
G|ember_wyrm|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|39.7
G|ember_wyrm|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|23.3
G|roost_dragon|1|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|roost_dragon|1|plain|arming_sword+shield|was|blocked|2.1|10.1
G|roost_dragon|1|plain|arming_sword+shield|fp|blocked|1.7|6.3
G|roost_dragon|1|plain|arming_sword|tp|blocked|2.0|9.9
G|roost_dragon|1|plain|arming_sword|was|blocked|1.9|9.3
G|roost_dragon|1|plain|arming_sword|fp|blocked|1.6|5.9
G|roost_dragon|1|plain|rondel_dagger|tp|blocked|1.9|9.3
G|roost_dragon|1|plain|rondel_dagger|was|blocked|2.0|9.6
G|roost_dragon|1|plain|rondel_dagger|fp|blocked|1.6|6.6
G|roost_dragon|1|plain|great_dane_axe|tp|blocked|1.9|9.4
G|roost_dragon|1|plain|great_dane_axe|was|blocked|1.9|9.3
G|roost_dragon|1|plain|great_dane_axe|fp|blocked|1.6|6.1
G|roost_dragon|1|plain|ash_spear|tp|blocked|1.9|9.4
G|roost_dragon|1|plain|ash_spear|was|blocked|1.9|9.2
G|roost_dragon|1|plain|ash_spear|fp|blocked|1.5|5.5
G|roost_dragon|1|sweep|arming_sword+shield|tp|guard_break|0.0|37.6
G|roost_dragon|1|sweep|arming_sword+shield|was|guard_break|0.0|40.0
G|roost_dragon|1|sweep|arming_sword+shield|fp|guard_break|0.0|25.0
G|roost_dragon|1|sweep|arming_sword|tp|guard_break|0.0|41.0
G|roost_dragon|1|sweep|arming_sword|was|guard_break|0.0|39.0
G|roost_dragon|1|sweep|arming_sword|fp|guard_break|0.0|24.3
G|roost_dragon|1|sweep|rondel_dagger|tp|guard_break|0.0|38.8
G|roost_dragon|1|sweep|rondel_dagger|was|guard_break|0.0|37.9
G|roost_dragon|1|sweep|rondel_dagger|fp|guard_break|0.0|25.6
G|roost_dragon|1|sweep|great_dane_axe|tp|guard_break|0.0|38.4
G|roost_dragon|1|sweep|great_dane_axe|was|guard_break|0.0|40.6
G|roost_dragon|1|sweep|great_dane_axe|fp|guard_break|0.0|26.0
G|roost_dragon|1|sweep|ash_spear|tp|guard_break|0.0|41.2
G|roost_dragon|1|sweep|ash_spear|was|guard_break|0.0|40.5
G|roost_dragon|1|sweep|ash_spear|fp|guard_break|0.0|23.5
G|roost_dragon|1|heavy|arming_sword+shield|tp|blocked|3.6|17.6
G|roost_dragon|1|heavy|arming_sword+shield|was|blocked|3.5|17.2
G|roost_dragon|1|heavy|arming_sword+shield|fp|blocked|2.9|10.9
G|roost_dragon|1|heavy|arming_sword|tp|blocked|3.5|17.2
G|roost_dragon|1|heavy|arming_sword|was|blocked|3.5|17.2
G|roost_dragon|1|heavy|arming_sword|fp|blocked|2.7|10.3
G|roost_dragon|1|heavy|rondel_dagger|tp|blocked|3.4|16.5
G|roost_dragon|1|heavy|rondel_dagger|was|blocked|3.4|16.6
G|roost_dragon|1|heavy|rondel_dagger|fp|blocked|2.8|11.5
G|roost_dragon|1|heavy|great_dane_axe|tp|blocked|3.7|18.2
G|roost_dragon|1|heavy|great_dane_axe|was|blocked|3.7|17.7
G|roost_dragon|1|heavy|great_dane_axe|fp|blocked|2.7|10.6
G|roost_dragon|1|heavy|ash_spear|tp|blocked|3.6|17.5
G|roost_dragon|1|heavy|ash_spear|was|blocked|3.5|16.8
G|roost_dragon|1|heavy|ash_spear|fp|blocked|2.8|10.4
G|roost_dragon|2|plain|arming_sword+shield|tp|blocked|2.2|10.5
G|roost_dragon|2|plain|arming_sword+shield|was|blocked|2.3|11.2
G|roost_dragon|2|plain|arming_sword+shield|fp|blocked|1.8|7.0
G|roost_dragon|2|plain|arming_sword|tp|blocked|2.3|11.1
G|roost_dragon|2|plain|arming_sword|was|blocked|2.4|11.5
G|roost_dragon|2|plain|arming_sword|fp|blocked|1.8|7.0
G|roost_dragon|2|plain|rondel_dagger|tp|blocked|2.3|11.3
G|roost_dragon|2|plain|rondel_dagger|was|blocked|2.4|11.5
G|roost_dragon|2|plain|rondel_dagger|fp|blocked|1.8|7.3
G|roost_dragon|2|plain|great_dane_axe|tp|blocked|2.4|11.5
G|roost_dragon|2|plain|great_dane_axe|was|blocked|2.4|11.5
G|roost_dragon|2|plain|great_dane_axe|fp|blocked|1.9|7.3
G|roost_dragon|2|plain|ash_spear|tp|blocked|2.4|11.5
G|roost_dragon|2|plain|ash_spear|was|blocked|2.2|10.8
G|roost_dragon|2|plain|ash_spear|fp|blocked|1.8|6.8
G|roost_dragon|2|heavy|arming_sword+shield|tp|blocked|3.8|18.5
G|roost_dragon|2|heavy|arming_sword+shield|was|blocked|4.1|20.1
G|roost_dragon|2|heavy|arming_sword+shield|fp|blocked|3.1|11.9
G|roost_dragon|2|heavy|arming_sword|tp|blocked|4.1|20.0
G|roost_dragon|2|heavy|arming_sword|was|blocked|4.1|19.7
G|roost_dragon|2|heavy|arming_sword|fp|blocked|3.3|12.5
G|roost_dragon|2|heavy|rondel_dagger|tp|blocked|3.8|18.3
G|roost_dragon|2|heavy|rondel_dagger|was|blocked|3.9|19.1
G|roost_dragon|2|heavy|rondel_dagger|fp|blocked|3.3|13.4
G|roost_dragon|2|heavy|great_dane_axe|tp|blocked|3.9|19.1
G|roost_dragon|2|heavy|great_dane_axe|was|blocked|4.0|19.5
G|roost_dragon|2|heavy|great_dane_axe|fp|blocked|3.3|12.7
G|roost_dragon|2|heavy|ash_spear|tp|blocked|3.9|18.9
G|roost_dragon|2|heavy|ash_spear|was|blocked|3.9|18.8
G|roost_dragon|2|heavy|ash_spear|fp|blocked|3.2|11.7
G|roost_dragon|3|plain (dark)|arming_sword+shield|tp|blocked|2.7|13.0
G|roost_dragon|3|plain (dark)|arming_sword+shield|was|blocked|2.6|12.6
G|roost_dragon|3|plain (dark)|arming_sword+shield|fp|blocked|2.0|7.5
G|roost_dragon|3|plain (dark)|arming_sword|tp|blocked|2.5|12.1
G|roost_dragon|3|plain (dark)|arming_sword|was|blocked|2.6|12.8
G|roost_dragon|3|plain (dark)|arming_sword|fp|blocked|2.0|7.5
G|roost_dragon|3|plain (dark)|rondel_dagger|tp|blocked|2.7|12.9
G|roost_dragon|3|plain (dark)|rondel_dagger|was|blocked|2.6|12.4
G|roost_dragon|3|plain (dark)|rondel_dagger|fp|blocked|2.0|8.1
G|roost_dragon|3|plain (dark)|great_dane_axe|tp|blocked|2.7|12.9
G|roost_dragon|3|plain (dark)|great_dane_axe|was|blocked|2.7|13.1
G|roost_dragon|3|plain (dark)|great_dane_axe|fp|blocked|2.2|8.3
G|roost_dragon|3|plain (dark)|ash_spear|tp|blocked|2.5|12.0
G|roost_dragon|3|plain (dark)|ash_spear|was|blocked|2.6|12.5
G|roost_dragon|3|plain (dark)|ash_spear|fp|blocked|2.1|7.7
G|roost_dragon|3|sweep (dark)|arming_sword+shield|tp|guard_break|0.0|52.6
G|roost_dragon|3|sweep (dark)|arming_sword+shield|was|guard_break|0.0|48.7
G|roost_dragon|3|sweep (dark)|arming_sword+shield|fp|guard_break|0.0|33.1
G|roost_dragon|3|sweep (dark)|arming_sword|tp|guard_break|0.0|53.4
G|roost_dragon|3|sweep (dark)|arming_sword|was|guard_break|0.0|52.2
G|roost_dragon|3|sweep (dark)|arming_sword|fp|guard_break|0.0|32.5
G|roost_dragon|3|sweep (dark)|rondel_dagger|tp|guard_break|0.0|50.4
G|roost_dragon|3|sweep (dark)|rondel_dagger|was|guard_break|0.0|49.0
G|roost_dragon|3|sweep (dark)|rondel_dagger|fp|guard_break|0.0|34.7
G|roost_dragon|3|sweep (dark)|great_dane_axe|tp|guard_break|0.0|51.7
G|roost_dragon|3|sweep (dark)|great_dane_axe|was|guard_break|0.0|48.6
G|roost_dragon|3|sweep (dark)|great_dane_axe|fp|guard_break|0.0|31.8
G|roost_dragon|3|sweep (dark)|ash_spear|tp|guard_break|0.0|52.3
G|roost_dragon|3|sweep (dark)|ash_spear|was|guard_break|0.0|52.0
G|roost_dragon|3|sweep (dark)|ash_spear|fp|guard_break|0.0|29.7
G|roost_dragon|3|heavy (dark)|arming_sword+shield|tp|blocked|4.1|20.1
G|roost_dragon|3|heavy (dark)|arming_sword+shield|was|blocked|4.2|20.2
G|roost_dragon|3|heavy (dark)|arming_sword+shield|fp|blocked|3.0|11.5
G|roost_dragon|3|heavy (dark)|arming_sword|tp|blocked|3.9|19.0
G|roost_dragon|3|heavy (dark)|arming_sword|was|blocked|4.1|20.1
G|roost_dragon|3|heavy (dark)|arming_sword|fp|blocked|3.2|12.3
G|roost_dragon|3|heavy (dark)|rondel_dagger|tp|blocked|3.8|18.4
G|roost_dragon|3|heavy (dark)|rondel_dagger|was|blocked|3.9|18.8
G|roost_dragon|3|heavy (dark)|rondel_dagger|fp|blocked|3.1|12.6
G|roost_dragon|3|heavy (dark)|great_dane_axe|tp|blocked|4.1|19.7
G|roost_dragon|3|heavy (dark)|great_dane_axe|was|blocked|3.8|18.4
G|roost_dragon|3|heavy (dark)|great_dane_axe|fp|blocked|3.1|12.1
G|roost_dragon|3|heavy (dark)|ash_spear|tp|blocked|4.1|19.7
G|roost_dragon|3|heavy (dark)|ash_spear|was|blocked|4.1|20.0
G|roost_dragon|3|heavy (dark)|ash_spear|fp|blocked|3.1|11.6
G|roost_dragon|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|51.5
G|roost_dragon|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|49.9
G|roost_dragon|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|30.7
G|roost_dragon|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|51.4
G|roost_dragon|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|52.0
G|roost_dragon|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|32.4
G|roost_dragon|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|52.7
G|roost_dragon|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|52.3
G|roost_dragon|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|35.1
G|roost_dragon|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|50.5
G|roost_dragon|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|51.9
G|roost_dragon|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|32.5
G|roost_dragon|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|53.4
G|roost_dragon|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|51.0
G|roost_dragon|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|31.0
G|grey_lady|1|plain|arming_sword+shield|tp|blocked|1.9|9.1
G|grey_lady|1|plain|arming_sword+shield|was|blocked|1.9|9.1
G|grey_lady|1|plain|arming_sword+shield|fp|blocked|1.4|5.2
G|grey_lady|1|plain|arming_sword|tp|blocked|1.7|8.4
G|grey_lady|1|plain|arming_sword|was|blocked|1.8|8.9
G|grey_lady|1|plain|arming_sword|fp|blocked|1.4|5.2
G|grey_lady|1|plain|rondel_dagger|tp|blocked|1.7|8.5
G|grey_lady|1|plain|rondel_dagger|was|blocked|1.7|8.3
G|grey_lady|1|plain|rondel_dagger|fp|blocked|1.5|6.0
G|grey_lady|1|plain|great_dane_axe|tp|blocked|1.8|8.6
G|grey_lady|1|plain|great_dane_axe|was|blocked|1.7|8.4
G|grey_lady|1|plain|great_dane_axe|fp|blocked|1.4|5.3
G|grey_lady|1|plain|ash_spear|tp|blocked|1.8|8.6
G|grey_lady|1|plain|ash_spear|was|blocked|1.7|8.4
G|grey_lady|1|plain|ash_spear|fp|blocked|1.4|5.0
G|grey_lady|1|heavy|arming_sword+shield|tp|blocked|3.1|14.9
G|grey_lady|1|heavy|arming_sword+shield|was|blocked|3.2|15.3
G|grey_lady|1|heavy|arming_sword+shield|fp|blocked|2.6|9.9
G|grey_lady|1|heavy|arming_sword|tp|blocked|3.2|15.4
G|grey_lady|1|heavy|arming_sword|was|blocked|3.2|15.5
G|grey_lady|1|heavy|arming_sword|fp|blocked|2.6|9.7
G|grey_lady|1|heavy|rondel_dagger|tp|blocked|3.2|15.7
G|grey_lady|1|heavy|rondel_dagger|was|blocked|3.3|15.9
G|grey_lady|1|heavy|rondel_dagger|fp|blocked|2.6|10.5
G|grey_lady|1|heavy|great_dane_axe|tp|blocked|3.2|15.7
G|grey_lady|1|heavy|great_dane_axe|was|blocked|3.4|16.3
G|grey_lady|1|heavy|great_dane_axe|fp|blocked|2.6|10.1
G|grey_lady|1|heavy|ash_spear|tp|blocked|3.1|14.8
G|grey_lady|1|heavy|ash_spear|was|blocked|3.2|15.8
G|grey_lady|1|heavy|ash_spear|fp|blocked|2.4|9.0
G|grey_lady|2|plain (dark)|arming_sword+shield|tp|blocked|2.0|9.9
G|grey_lady|2|plain (dark)|arming_sword+shield|was|blocked|2.0|9.6
G|grey_lady|2|plain (dark)|arming_sword+shield|fp|blocked|1.6|6.2
G|grey_lady|2|plain (dark)|arming_sword|tp|blocked|1.9|9.2
G|grey_lady|2|plain (dark)|arming_sword|was|blocked|2.1|10.0
G|grey_lady|2|plain (dark)|arming_sword|fp|blocked|1.6|6.1
G|grey_lady|2|plain (dark)|rondel_dagger|tp|blocked|1.9|9.2
G|grey_lady|2|plain (dark)|rondel_dagger|was|blocked|2.1|10.0
G|grey_lady|2|plain (dark)|rondel_dagger|fp|blocked|1.5|6.1
G|grey_lady|2|plain (dark)|great_dane_axe|tp|blocked|1.9|9.2
G|grey_lady|2|plain (dark)|great_dane_axe|was|blocked|2.0|9.5
G|grey_lady|2|plain (dark)|great_dane_axe|fp|blocked|1.7|6.4
G|grey_lady|2|plain (dark)|ash_spear|tp|blocked|2.1|10.0
G|grey_lady|2|plain (dark)|ash_spear|was|blocked|2.0|9.6
G|grey_lady|2|plain (dark)|ash_spear|fp|blocked|1.5|5.7
G|grey_lady|2|sweep (dark)|arming_sword+shield|tp|guard_break|0.0|40.0
G|grey_lady|2|sweep (dark)|arming_sword+shield|was|guard_break|0.0|39.3
G|grey_lady|2|sweep (dark)|arming_sword+shield|fp|guard_break|0.0|25.6
G|grey_lady|2|sweep (dark)|arming_sword|tp|guard_break|0.0|38.1
G|grey_lady|2|sweep (dark)|arming_sword|was|guard_break|0.0|41.1
G|grey_lady|2|sweep (dark)|arming_sword|fp|guard_break|0.0|25.7
G|grey_lady|2|sweep (dark)|rondel_dagger|tp|guard_break|0.0|39.6
G|grey_lady|2|sweep (dark)|rondel_dagger|was|guard_break|0.0|37.4
G|grey_lady|2|sweep (dark)|rondel_dagger|fp|guard_break|0.0|25.7
G|grey_lady|2|sweep (dark)|great_dane_axe|tp|guard_break|0.0|39.1
G|grey_lady|2|sweep (dark)|great_dane_axe|was|guard_break|0.0|39.1
G|grey_lady|2|sweep (dark)|great_dane_axe|fp|guard_break|0.0|25.5
G|grey_lady|2|sweep (dark)|ash_spear|tp|guard_break|0.0|37.6
G|grey_lady|2|sweep (dark)|ash_spear|was|guard_break|0.0|38.0
G|grey_lady|2|sweep (dark)|ash_spear|fp|guard_break|0.0|24.3
G|grey_lady|2|heavy (dark)|arming_sword+shield|tp|blocked|3.6|17.7
G|grey_lady|2|heavy (dark)|arming_sword+shield|was|blocked|3.5|17.2
G|grey_lady|2|heavy (dark)|arming_sword+shield|fp|blocked|3.0|11.3
G|grey_lady|2|heavy (dark)|arming_sword|tp|blocked|3.5|17.1
G|grey_lady|2|heavy (dark)|arming_sword|was|blocked|3.4|16.7
G|grey_lady|2|heavy (dark)|arming_sword|fp|blocked|2.7|10.4
G|grey_lady|2|heavy (dark)|rondel_dagger|tp|blocked|3.5|16.9
G|grey_lady|2|heavy (dark)|rondel_dagger|was|blocked|3.7|18.0
G|grey_lady|2|heavy (dark)|rondel_dagger|fp|blocked|2.8|11.3
G|grey_lady|2|heavy (dark)|great_dane_axe|tp|blocked|3.5|17.1
G|grey_lady|2|heavy (dark)|great_dane_axe|was|blocked|3.7|17.8
G|grey_lady|2|heavy (dark)|great_dane_axe|fp|blocked|2.9|11.0
G|grey_lady|2|heavy (dark)|ash_spear|tp|blocked|3.6|17.4
G|grey_lady|2|heavy (dark)|ash_spear|was|blocked|3.5|16.9
G|grey_lady|2|heavy (dark)|ash_spear|fp|blocked|2.7|10.0
G|grey_lady|3|plain|arming_sword+shield|tp|blocked|2.1|10.1
G|grey_lady|3|plain|arming_sword+shield|was|blocked|2.1|10.3
G|grey_lady|3|plain|arming_sword+shield|fp|blocked|1.7|6.4
G|grey_lady|3|plain|arming_sword|tp|blocked|2.1|10.4
G|grey_lady|3|plain|arming_sword|was|blocked|2.1|10.3
G|grey_lady|3|plain|arming_sword|fp|blocked|1.7|6.5
G|grey_lady|3|plain|rondel_dagger|tp|blocked|2.1|10.0
G|grey_lady|3|plain|rondel_dagger|was|blocked|2.1|10.2
G|grey_lady|3|plain|rondel_dagger|fp|blocked|1.7|6.7
G|grey_lady|3|plain|great_dane_axe|tp|blocked|2.2|10.6
G|grey_lady|3|plain|great_dane_axe|was|blocked|2.1|10.1
G|grey_lady|3|plain|great_dane_axe|fp|blocked|1.7|6.5
G|grey_lady|3|plain|ash_spear|tp|blocked|2.2|10.6
G|grey_lady|3|plain|ash_spear|was|blocked|2.2|10.5
G|grey_lady|3|plain|ash_spear|fp|blocked|1.7|6.2
G|grey_lady|3|heavy|arming_sword+shield|tp|blocked|3.8|18.6
G|grey_lady|3|heavy|arming_sword+shield|was|blocked|3.9|18.8
G|grey_lady|3|heavy|arming_sword+shield|fp|blocked|2.9|10.8
G|grey_lady|3|heavy|arming_sword|tp|blocked|3.7|18.0
G|grey_lady|3|heavy|arming_sword|was|blocked|3.8|18.4
G|grey_lady|3|heavy|arming_sword|fp|blocked|3.1|11.7
G|grey_lady|3|heavy|rondel_dagger|tp|blocked|3.7|17.9
G|grey_lady|3|heavy|rondel_dagger|was|blocked|3.7|18.2
G|grey_lady|3|heavy|rondel_dagger|fp|blocked|3.1|12.5
G|grey_lady|3|heavy|great_dane_axe|tp|blocked|3.6|17.3
G|grey_lady|3|heavy|great_dane_axe|was|blocked|3.9|19.0
G|grey_lady|3|heavy|great_dane_axe|fp|blocked|2.9|11.1
G|grey_lady|3|heavy|ash_spear|tp|blocked|3.6|17.3
G|grey_lady|3|heavy|ash_spear|was|blocked|3.8|18.3
G|grey_lady|3|heavy|ash_spear|fp|blocked|2.8|10.4
G|grey_lady|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|41.1
G|grey_lady|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|42.8
G|grey_lady|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|26.8
G|grey_lady|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|41.5
G|grey_lady|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|39.7
G|grey_lady|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|26.1
G|grey_lady|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|40.2
G|grey_lady|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|40.3
G|grey_lady|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|27.6
G|grey_lady|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|42.7
G|grey_lady|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|40.2
G|grey_lady|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|25.1
G|grey_lady|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|39.7
G|grey_lady|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|39.9
G|grey_lady|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|24.7
G|sapper_captain|1|plain|arming_sword+shield|tp|blocked|1.3|6.3
G|sapper_captain|1|plain|arming_sword+shield|was|blocked|1.3|6.3
G|sapper_captain|1|plain|arming_sword+shield|fp|blocked|1.0|3.6
G|sapper_captain|1|plain|arming_sword|tp|blocked|1.2|5.8
G|sapper_captain|1|plain|arming_sword|was|blocked|1.3|6.2
G|sapper_captain|1|plain|arming_sword|fp|blocked|1.0|3.6
G|sapper_captain|1|plain|rondel_dagger|tp|blocked|1.2|5.9
G|sapper_captain|1|plain|rondel_dagger|was|blocked|1.2|5.7
G|sapper_captain|1|plain|rondel_dagger|fp|blocked|1.0|4.2
G|sapper_captain|1|plain|great_dane_axe|tp|blocked|1.2|6.0
G|sapper_captain|1|plain|great_dane_axe|was|blocked|1.2|5.8
G|sapper_captain|1|plain|great_dane_axe|fp|blocked|1.0|3.7
G|sapper_captain|1|plain|ash_spear|tp|blocked|1.2|6.0
G|sapper_captain|1|plain|ash_spear|was|blocked|1.2|5.8
G|sapper_captain|1|plain|ash_spear|fp|blocked|0.9|3.5
G|sapper_captain|1|heavy|arming_sword+shield|tp|blocked|2.1|10.3
G|sapper_captain|1|heavy|arming_sword+shield|was|blocked|2.2|10.7
G|sapper_captain|1|heavy|arming_sword+shield|fp|blocked|1.8|6.9
G|sapper_captain|1|heavy|arming_sword|tp|blocked|2.2|10.7
G|sapper_captain|1|heavy|arming_sword|was|blocked|2.2|10.8
G|sapper_captain|1|heavy|arming_sword|fp|blocked|1.8|6.7
G|sapper_captain|1|heavy|rondel_dagger|tp|blocked|2.2|10.9
G|sapper_captain|1|heavy|rondel_dagger|was|blocked|2.3|11.0
G|sapper_captain|1|heavy|rondel_dagger|fp|blocked|1.8|7.3
G|sapper_captain|1|heavy|great_dane_axe|tp|blocked|2.2|10.9
G|sapper_captain|1|heavy|great_dane_axe|was|blocked|2.3|11.3
G|sapper_captain|1|heavy|great_dane_axe|fp|blocked|1.8|7.0
G|sapper_captain|1|heavy|ash_spear|tp|blocked|2.1|10.3
G|sapper_captain|1|heavy|ash_spear|was|blocked|2.3|11.0
G|sapper_captain|1|heavy|ash_spear|fp|blocked|1.7|6.2
G|sapper_captain|2|plain|arming_sword+shield|tp|blocked|1.4|6.8
G|sapper_captain|2|plain|arming_sword+shield|was|blocked|1.4|6.6
G|sapper_captain|2|plain|arming_sword+shield|fp|blocked|1.1|4.3
G|sapper_captain|2|plain|arming_sword|tp|blocked|1.3|6.3
G|sapper_captain|2|plain|arming_sword|was|blocked|1.4|6.9
G|sapper_captain|2|plain|arming_sword|fp|blocked|1.1|4.2
G|sapper_captain|2|plain|rondel_dagger|tp|blocked|1.3|6.4
G|sapper_captain|2|plain|rondel_dagger|was|blocked|1.4|6.9
G|sapper_captain|2|plain|rondel_dagger|fp|blocked|1.0|4.2
G|sapper_captain|2|plain|great_dane_axe|tp|blocked|1.3|6.4
G|sapper_captain|2|plain|great_dane_axe|was|blocked|1.3|6.5
G|sapper_captain|2|plain|great_dane_axe|fp|blocked|1.1|4.4
G|sapper_captain|2|plain|ash_spear|tp|blocked|1.4|6.9
G|sapper_captain|2|plain|ash_spear|was|blocked|1.4|6.6
G|sapper_captain|2|plain|ash_spear|fp|blocked|1.1|3.9
G|sapper_captain|2|sweep|arming_sword+shield|tp|guard_break|0.0|27.5
G|sapper_captain|2|sweep|arming_sword+shield|was|guard_break|0.0|27.0
G|sapper_captain|2|sweep|arming_sword+shield|fp|guard_break|0.0|17.6
G|sapper_captain|2|sweep|arming_sword|tp|guard_break|0.0|26.2
G|sapper_captain|2|sweep|arming_sword|was|guard_break|0.0|28.3
G|sapper_captain|2|sweep|arming_sword|fp|guard_break|0.0|17.7
G|sapper_captain|2|sweep|rondel_dagger|tp|guard_break|0.0|27.2
G|sapper_captain|2|sweep|rondel_dagger|was|guard_break|0.0|25.7
G|sapper_captain|2|sweep|rondel_dagger|fp|guard_break|0.0|17.7
G|sapper_captain|2|sweep|great_dane_axe|tp|guard_break|0.0|26.9
G|sapper_captain|2|sweep|great_dane_axe|was|guard_break|0.0|26.9
G|sapper_captain|2|sweep|great_dane_axe|fp|guard_break|0.0|17.5
G|sapper_captain|2|sweep|ash_spear|tp|guard_break|0.0|25.9
G|sapper_captain|2|sweep|ash_spear|was|guard_break|0.0|26.0
G|sapper_captain|2|sweep|ash_spear|fp|guard_break|0.0|15.8
G|sapper_captain|2|heavy|arming_sword+shield|tp|blocked|2.6|12.5
G|sapper_captain|2|heavy|arming_sword+shield|was|blocked|2.5|12.2
G|sapper_captain|2|heavy|arming_sword+shield|fp|blocked|1.9|7.2
G|sapper_captain|2|heavy|arming_sword|tp|blocked|2.6|12.4
G|sapper_captain|2|heavy|arming_sword|was|blocked|2.3|11.3
G|sapper_captain|2|heavy|arming_sword|fp|blocked|1.9|7.3
G|sapper_captain|2|heavy|rondel_dagger|tp|blocked|2.4|11.7
G|sapper_captain|2|heavy|rondel_dagger|was|blocked|2.5|12.3
G|sapper_captain|2|heavy|rondel_dagger|fp|blocked|2.0|8.1
G|sapper_captain|2|heavy|great_dane_axe|tp|blocked|2.5|12.2
G|sapper_captain|2|heavy|great_dane_axe|was|blocked|2.4|11.5
G|sapper_captain|2|heavy|great_dane_axe|fp|blocked|2.0|7.9
G|sapper_captain|2|heavy|ash_spear|tp|blocked|2.6|12.5
G|sapper_captain|2|heavy|ash_spear|was|blocked|2.4|11.7
G|sapper_captain|2|heavy|ash_spear|fp|blocked|1.9|6.9
G|sapper_captain|3|plain|arming_sword+shield|tp|blocked|1.5|7.1
G|sapper_captain|3|plain|arming_sword+shield|was|blocked|1.5|7.3
G|sapper_captain|3|plain|arming_sword+shield|fp|blocked|1.2|4.4
G|sapper_captain|3|plain|arming_sword|tp|blocked|1.5|7.2
G|sapper_captain|3|plain|arming_sword|was|blocked|1.5|7.4
G|sapper_captain|3|plain|arming_sword|fp|blocked|1.2|4.6
G|sapper_captain|3|plain|rondel_dagger|tp|blocked|1.5|7.4
G|sapper_captain|3|plain|rondel_dagger|was|blocked|1.5|7.1
G|sapper_captain|3|plain|rondel_dagger|fp|blocked|1.2|4.7
G|sapper_captain|3|plain|great_dane_axe|tp|blocked|1.6|7.6
G|sapper_captain|3|plain|great_dane_axe|was|blocked|1.6|7.6
G|sapper_captain|3|plain|great_dane_axe|fp|blocked|1.2|4.5
G|sapper_captain|3|plain|ash_spear|tp|blocked|1.5|7.1
G|sapper_captain|3|plain|ash_spear|was|blocked|1.4|6.9
G|sapper_captain|3|plain|ash_spear|fp|blocked|1.2|4.4
G|sapper_captain|3|heavy|arming_sword+shield|tp|blocked|2.5|12.3
G|sapper_captain|3|heavy|arming_sword+shield|was|blocked|2.5|12.4
G|sapper_captain|3|heavy|arming_sword+shield|fp|blocked|2.0|7.5
G|sapper_captain|3|heavy|arming_sword|tp|blocked|2.5|12.1
G|sapper_captain|3|heavy|arming_sword|was|blocked|2.4|11.5
G|sapper_captain|3|heavy|arming_sword|fp|blocked|2.0|7.6
G|sapper_captain|3|heavy|rondel_dagger|tp|blocked|2.4|11.4
G|sapper_captain|3|heavy|rondel_dagger|was|blocked|2.6|12.5
G|sapper_captain|3|heavy|rondel_dagger|fp|blocked|1.9|7.6
G|sapper_captain|3|heavy|great_dane_axe|tp|blocked|2.5|12.2
G|sapper_captain|3|heavy|great_dane_axe|was|blocked|2.5|12.2
G|sapper_captain|3|heavy|great_dane_axe|fp|blocked|1.9|7.5
G|sapper_captain|3|heavy|ash_spear|tp|blocked|2.4|11.6
G|sapper_captain|3|heavy|ash_spear|was|blocked|2.5|12.4
G|sapper_captain|3|heavy|ash_spear|fp|blocked|1.9|6.9
G|sapper_captain|3|heavy, turns to sweep|arming_sword+shield|tp|guard_break|0.0|28.5
G|sapper_captain|3|heavy, turns to sweep|arming_sword+shield|was|guard_break|0.0|30.5
G|sapper_captain|3|heavy, turns to sweep|arming_sword+shield|fp|guard_break|0.0|18.6
G|sapper_captain|3|heavy, turns to sweep|arming_sword|tp|guard_break|0.0|29.9
G|sapper_captain|3|heavy, turns to sweep|arming_sword|was|guard_break|0.0|30.9
G|sapper_captain|3|heavy, turns to sweep|arming_sword|fp|guard_break|0.0|18.8
G|sapper_captain|3|heavy, turns to sweep|rondel_dagger|tp|guard_break|0.0|28.3
G|sapper_captain|3|heavy, turns to sweep|rondel_dagger|was|guard_break|0.0|28.7
G|sapper_captain|3|heavy, turns to sweep|rondel_dagger|fp|guard_break|0.0|20.2
G|sapper_captain|3|heavy, turns to sweep|great_dane_axe|tp|guard_break|0.0|30.2
G|sapper_captain|3|heavy, turns to sweep|great_dane_axe|was|guard_break|0.0|30.4
G|sapper_captain|3|heavy, turns to sweep|great_dane_axe|fp|guard_break|0.0|19.7
G|sapper_captain|3|heavy, turns to sweep|ash_spear|tp|guard_break|0.0|29.1
G|sapper_captain|3|heavy, turns to sweep|ash_spear|was|guard_break|0.0|30.2
G|sapper_captain|3|heavy, turns to sweep|ash_spear|fp|guard_break|0.0|18.3
  [PASS] BV0 the bosses could be stood before (8) -- []
  [PASS] BV1 tp -- []
  [PASS] BV1 eq -- []
  [PASS] BV2 tp -- []
  [PASS] BV2 eq -- []
  [PASS] BV3 tp -- []
  [PASS] BV3 eq -- []
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| guard_part_1_of_3 | PASS | 263 | 2.3 |  |
| guard_part_2_of_3 | PASS | 208 | 2.3 |  |
| guard_part_3_of_3 | PASS | 232 | 2.3 |  |
| test_bout_and_guard | PASS | 168 | 2.9 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_db_boss_answers | PASS | 634 | 2.3 |  |
| test_rig | PASS | 22 | 0.3 |  |
| test_vault_fight | PASS | 55 | 4.3 |  |
| test_view_defence | PASS | 24 | 0.3 |  |
