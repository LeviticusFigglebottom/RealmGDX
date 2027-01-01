# Result 0101_035610_weapons-long-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-weapons-gear-long @ b46a7d99; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites probe_long_arms, 03:59 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| probe_long_arms [--fixed-fps 60] | b46a7d99 | **FAIL** rc=1 | 82 | 3.6 | 0 |

**probe_long_arms [--fixed-fps 60]** @ b46a7d99 (rc=1, 82 s)
```
  [FAIL] LONG 0.22 spear stand stow_back ash_spear :: nearest 3.7, its middle 7.3 (tick 60), from his back 7.3, in him -1.2 (tick 0)
  [FAIL] LONG 0.22 spear walk stow_back ash_spear :: nearest 2.7, its middle 10.1 (tick 110), from his back 10.1, in him 6.3 (tick 15)
  [FAIL] LONG 0.22 spear run stow_back ash_spear :: nearest 1.4, its middle 18.8 (tick 0), from his back 18.8, in him 18.2 (tick 135)
  [FAIL] LONG 0.22 spear sprint stow_back ash_spear :: nearest 1.1, its middle 5.8 (tick 135), from his back 5.8, in him 17.9 (tick 35)
  [FAIL] LONG 0.22 spear back stow_back ash_spear :: nearest 4.3, its middle 10.4 (tick 0), from his back 10.4, in him 18.2 (tick 0)
  [FAIL] LONG 0.22 spear swim stow_back ash_spear :: nearest 7.6, its middle 10.1 (tick 125), from his back 10.1, in him -1.2 (tick 0)
  [FAIL] LONG 0.22 spear gallop stow_back ash_spear :: nearest 4.5, its middle 7.8 (tick 0), from his back 7.8, in him 0.6 (tick 50)
  [FAIL] LONG 0.22 spear_heater stand stow_back ash_spear :: nearest 3.7, its middle 7.3 (tick 60), from his back 7.3, in him -1.5 (tick 5)
  [FAIL] LONG 0.22 spear_heater stand shield_back heater_shield :: nearest -6.0, its middle 10.7 (tick 60), from his back 12.1, in him 6.2 (tick 125)
  [FAIL] LONG 0.22 spear_heater walk stow_back ash_spear :: nearest 2.7, its middle 10.1 (tick 110), from his back 10.1, in him 6.3 (tick 15)
  [FAIL] LONG 0.22 spear_heater walk shield_back heater_shield :: nearest -5.1, its middle 14.6 (tick 110), from his back 16.0, in him 6.9 (tick 85)
  [FAIL] LONG 0.22 spear_heater run stow_back ash_spear :: nearest 1.4, its middle 18.8 (tick 0), from his back 18.8, in him 18.2 (tick 135)
  [FAIL] LONG 0.22 spear_heater run shield_back heater_shield :: nearest -3.5, its middle 24.6 (tick 0), from his back 26.5, in him 6.7 (tick 105)
  [FAIL] LONG 0.22 spear_heater sprint stow_back ash_spear :: nearest 1.1, its middle 5.8 (tick 135), from his back 5.8, in him 17.9 (tick 35)
  [FAIL] LONG 0.22 spear_heater sprint shield_back heater_shield :: nearest -6.4, its middle 8.9 (tick 135), from his back 9.8, in him 6.7 (tick 25)
  [FAIL] LONG 0.22 spear_heater back stow_back ash_spear :: nearest 4.3, its middle 10.4 (tick 0), from his back 10.4, in him 18.2 (tick 0)
  [FAIL] LONG 0.22 spear_heater back shield_back heater_shield :: nearest -5.7, its middle 14.6 (tick 0), from his back 16.2, in him 9.2 (tick 0)
  [FAIL] LONG 0.22 spear_heater swim stow_back ash_spear :: nearest 7.6, its middle 10.1 (tick 125), from his back 10.1, in him -1.2 (tick 0)
  [FAIL] LONG 0.22 spear_heater swim shield_back heater_shield :: nearest -5.1, its middle 14.4 (tick 120), from his back 16.0, in him 6.2 (tick 5)
  [FAIL] LONG 0.22 spear_heater gallop stow_back ash_spear :: nearest 4.5, its middle 7.8 (tick 0), from his back 7.8, in him 0.6 (tick 50)
  [FAIL] LONG 0.22 spear_heater gallop shield_back heater_shield :: nearest -5.7, its middle 11.5 (tick 0), from his back 12.7, in him 6.7 (tick 20)
  [FAIL] LONG 0.22 halberd stand stow_back halberd :: nearest 11.3, its middle 0.0 (tick 0), from his back 0.0, in him -6.9 (tick 145)
  [FAIL] LONG 0.22 halberd walk stow_back halberd :: nearest 10.5, its middle 0.0 (tick 0), from his back 0.0, in him 8.2 (tick 135)
  [FAIL] LONG 0.22 halberd run stow_back halberd :: nearest 6.4, its middle 0.0 (tick 0), from his back 0.0, in him 46.7 (tick 0)
  [FAIL] LONG 0.22 halberd sprint stow_back halberd :: nearest 6.2, its middle 0.0 (tick 0), from his back 0.0, in him 30.4 (tick 80)
  [FAIL] LONG 0.22 halberd back stow_back halberd :: nearest 10.0, its middle 0.0 (tick 0), from his back 0.0, in him 7.2 (tick 90)
  [FAIL] LONG 0.22 halberd swim stow_back halberd :: nearest 13.0, its middle 0.0 (tick 0), from his back 0.0, in him -1.4 (tick 35)
  [FAIL] LONG 0.22 halberd gallop stow_back halberd :: nearest 6.0, its middle 0.0 (tick 0), from his back 0.0, in him 0.5 (tick 145)
  [FAIL] LONG 0.22 dane stand stow_back great_dane_axe :: nearest 5.0, its middle 0.0 (tick 0), from his back 0.0, in him -2.9 (tick 130)
  [FAIL] LONG 0.22 dane walk stow_back great_dane_axe :: nearest 5.9, its middle 0.0 (tick 0), from his back 0.0, in him 0.7 (tick 40)
  [FAIL] LONG 0.22 dane run stow_back great_dane_axe :: nearest 4.8, its middle 0.0 (tick 0), from his back 0.0, in him 1.4 (tick 80)
  [FAIL] LONG 0.22 dane sprint stow_back great_dane_axe :: nearest 4.7, its middle 0.0 (tick 0), from his back 0.0, in him 0.6 (tick 135)
  [FAIL] LONG 0.22 dane back stow_back great_dane_axe :: nearest 6.3, its middle 0.0 (tick 0), from his back 0.0, in him -0.6 (tick 140)
  [FAIL] LONG 0.22 dane swim stow_back great_dane_axe :: nearest 8.1, its middle 0.0 (tick 0), from his back 0.0, in him -1.1 (tick 35)
  [FAIL] LONG 0.22 dane gallop stow_back great_dane_axe :: nearest 5.3, its middle 0.0 (tick 0), from his back 0.0, in him 3.1 (tick 200)
  [FAIL] LONG 0.40 spear stand stow_back ash_spear :: nearest 0.7, its middle 4.3 (tick 125), from his back 4.3, in him 0.3 (tick 115)
  [FAIL] LONG 0.40 spear walk stow_back ash_spear :: nearest 1.5, its middle 5.9 (tick 110), from his back 5.9, in him 1.1 (tick 120)
  [FAIL] LONG 0.40 spear run stow_back ash_spear :: nearest 11.5, its middle 15.4 (tick 0), from his back 15.4, in him -0.1 (tick 10)
  [FAIL] LONG 0.40 spear sprint stow_back ash_spear :: nearest 0.9, its middle 4.0 (tick 115), from his back 4.0, in him -0.4 (tick 20)
  [FAIL] LONG 0.40 spear back stow_back ash_spear :: nearest 1.8, its middle 7.0 (tick 0), from his back 7.0, in him 14.0 (tick 0)
```
