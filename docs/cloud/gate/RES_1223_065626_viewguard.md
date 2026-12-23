# Result 1223_065626_viewguard (part, 07:18 UTC)
- branch: claude/prod-weapons-view-guard @ f1417267; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 4 pass, 0 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 1 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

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

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| test_bout_and_guard | PASS | 168 | 2.9 |  |
| test_combat_rules | PASS | 4 | 0.2 |  |
| test_rig | PASS | 22 | 0.3 |  |
| test_view_defence | PASS | 24 | 0.3 |  |

To come: guard_part_1_of_3, guard_part_2_of_3, guard_part_3_of_3, test_db_boss_answers, test_vault_fight
