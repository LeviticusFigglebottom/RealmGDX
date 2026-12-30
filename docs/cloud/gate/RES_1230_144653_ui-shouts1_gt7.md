# RES 1230_144653_ui-shouts1_gt7
- **FINAL**, GT7, 2026-12-30 17:38 UTC. claude/prod-ui-shouts 6f542ef54. **Taken by GT7, 14:47 UTC: test_every_script_loads, test_killing_in_the_hall, test_crime_notice, test_toast_whole, test_n_rv_words_e2e, test_we_sight, test_we_sight_journey, test_life_stealth, test_aldric_sweep, test_bout_and_guard, test_l10n_string_table.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **9 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 5 suites.

- `test_killing_in_the_hall`: red **KH9 twice, the row and its planted twin; both by how the test sets out the killing, as far as this run shows.** No line of a dead man came in either: every line read came while Orin lived. In the planted round he plainly was not dead: his five cuts went to a man who had got up again (cut 4 and 5: state `chase`, the last blow met somebody else). In the first round he was up at cuts 2 and 3, too, and lay down again at 4 and 5. KH1 to KH8 and KH10 are green. **A copy that prints it settles this (red the same way): `_fell(a)` gives false in both rounds, after 390 and 376 ticks, and Orin has no fighter's row then.** The five cuts that should kill the man on the floor go into felling him first; at the end he lives (`lives true`, `floored`). So KH9 never has a dead man, and says nothing about the cry. Mend in the test: strike till he lies, then cut till he is dead (as KH1 does, which kills him every time), and only then count the lines.
- In that second run KH3 was red as well ("nobody sits on by the dead, and Marta is by her bar", she 3.3 m off it); in the first it was green. So KH3 turns from run to run.
- **`test_life_stealth` SL7: the TEST's, not the game's, and not this commit's sight rule** (red three times of three, always `0.2 1.0 1.0`). For the row he is set down at (-6.23, 4.01, 53.56) and faces a building: he pushes against `CraftCollision_64_80` (normal 0, 0, -1), goes 0.00 m in 60 frames, and who does not move makes no running noise. Turned a quarter each time, with the same keys, he runs 5.0 m/s in all three other directions and the noise is 2.0. Mend: turn him along the wall, or let him run back the way he came (`LJ.stand` with a point to face on the far side). This should answer 1230_151319_ui-base-sl7 as well: whether the base is red hangs on whether that building stands there, which its run will show.
- Green: every_script_loads, crime_notice, toast_whole, n_rv_words_e2e, we_sight, we_sight_journey, aldric_sweep, bout_and_guard, l10n_string_table.

## Red
- `test_killing_in_the_hall` rc 1, 664 s, 0 SCRIPT ERROR, peak 4812 MB, 1 beside at start
    - FAIL KH9 who is dead calls nobody: orin_forge  [[["Orin: Mother!", true], ["", true], ["Orin: Guards! GUARDS!", true], ["", true], ["Orin: Argh!", true], ["", true]]]
    - FAIL KH9 PLANTED: the dead call: orin_forge  [[["Orin: Guards! GUARDS!", true], ["", true], ["Orin: Somebody fetch the sergeant!", true], ["Orin: You\'ll pay for that!", true], ["", true]]]
- `test_killing_in_the_hall` rc 1, 638 s, 0 SCRIPT ERROR, peak 4899 MB, 1 beside at start
    - FAIL KH3 nobody sits on by the dead, and Marta is by her bar  [[[], 3.3]]
    - FAIL KH9 who is dead calls nobody: orin_forge  [[["Orin: You\'ll pay for that!", true], ["", true], ["Orin: Watch! Watch, over here!", true], ["", true], ["Orin: Just a scratch!", true], ["", true]]]
    - FAIL KH9 PLANTED: the dead call: orin_forge  [[["Orin: Help! Fetch the watch!", true], ["", true], ["Orin: Guards! GUARDS!", true], ["Orin: Ow! Ow!", true], ["", true]]]
- `test_life_stealth` rc 1, 239 s, 0 SCRIPT ERROR, peak 4620 MB, 1 beside at start
    - FAIL SL7 crouched he is heard from less far, at a run from farther  [0.2 1.0 1.0]
- `test_life_stealth` rc 1, 223 s, 0 SCRIPT ERROR, peak 4642 MB, 1 beside at start
    - FAIL SL7 crouched he is heard from less far, at a run from farther  [0.2 1.0 1.0]
- `test_life_stealth` rc 1, 233 s, 0 SCRIPT ERROR, peak 4741 MB, 1 beside at start
    - FAIL SL7 crouched he is heard from less far, at a run from farther  [0.2 1.0 1.0]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 6f542ef54 | pass | 151 | 3.2 | 0 |
| test_crime_notice | 6f542ef54 | pass | 40 | 3.2 | 0 |
| test_toast_whole | 6f542ef54 | pass | 44 | 3.1 | 0 |
| test_n_rv_words_e2e | 6f542ef54 | pass | 228 | 4.7 | 0 |
| test_we_sight | 6f542ef54 | pass | 40 | 3.1 | 0 |
| test_we_sight_journey | 6f542ef54 | pass | 169 | 4.3 | yes |
| test_aldric_sweep | 6f542ef54 | pass | 159 | 4.4 | 0 |
| test_l10n_string_table | 6f542ef54 | pass | 36 | 3.2 | yes |
| test_bout_and_guard | 6f542ef54 | pass | 189 | 4.9 | 0 |
