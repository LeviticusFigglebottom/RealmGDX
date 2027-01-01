# Result 0101_030131_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-language-p4; run on 17a26c83; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 3 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lord_bodies | - | PASS | 167 | 3.4 | 0 | - | 17a26c83 |
| test_every_script_loads | - | PASS | 170 | 3.4 | 0 | - | 17a26c83 |
| test_lord_strokes | - | PASS | 100 | 3.4 | 0 | - | 17a26c83 |

test_lord_strokes, the lines asked for:
```
PASS: LS0 the seven are there  (["plague_lord", "were_jaguar", "prism_drake", "smugglers", "wreckers", "pirates", "bandit", "revenant_soldier", "tyrant_guard", "deserters", "rot_hulk", "raiders", "draugr"])
PASS: LS1 planted: by turns plague_lord's clip says nothing  (0.00)
PASS: LS1 planted: by turns were_jaguar's clip says nothing  (0.00)
PASS: LS1 planted: by turns prism_drake's clip says nothing  (0.00)
PASS: LS1 planted: by turns smugglers's clip says nothing  (0.00)
PASS: LS1 planted: by turns wreckers's clip says nothing  (0.00)
PASS: LS1 planted: by turns pirates's clip says nothing  (0.00)
PASS: LS1 planted: by turns bandit's clip says nothing  (0.00)
PASS: LS1 planted: by turns revenant_soldier's clip says nothing  (0.00)
PASS: LS1 planted: by turns tyrant_guard's clip says nothing  (0.00)
PASS: LS1 planted: by turns deserters's clip says nothing  (0.00)
PASS: LS1 planted: by turns rot_hulk's clip says nothing  (0.00)
PASS: LS1 planted: by turns raiders's clip says nothing  (0.00)
PASS: LS1 planted: by turns draugr's clip says nothing  (0.00)
AFTER  plague_lord (blight_source): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.39, at its end 0.45; PARRY the higher: true
PASS: LS1 plague_lord: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 plague_lord: told apart by the outline, at once and at its end  (0.39, 0.45, higher true)
AFTER  were_jaguar (day_keeper): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.59, at its end 0.67; PARRY the higher: true
PASS: LS1 were_jaguar: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 were_jaguar: told apart by the outline, at once and at its end  (0.59, 0.67, higher true)
AFTER  prism_drake (singing_drake): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.57, at its end 0.66; PARRY the higher: true
PASS: LS1 prism_drake: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 prism_drake: told apart by the outline, at once and at its end  (0.57, 0.66, higher true)
AFTER  smugglers (smuggler_queen): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.26, at its end 0.41; PARRY the higher: true
PASS: LS1 smugglers: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 smugglers: told apart by the outline, at once and at its end  (0.26, 0.41, higher true)
AFTER  wreckers (smuggler_queen): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.27, at its end 0.44; PARRY the higher: true
PASS: LS1 wreckers: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 wreckers: told apart by the outline, at once and at its end  (0.27, 0.44, higher true)
AFTER  pirates (smuggler_queen): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.34, at its end 0.29; PARRY the higher: true
PASS: LS1 pirates: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 pirates: told apart by the outline, at once and at its end  (0.34, 0.29, higher true)
AFTER  bandit (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.32, at its end 0.38; PARRY the higher: true
PASS: LS1 bandit: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 bandit: told apart by the outline, at once and at its end  (0.32, 0.38, higher true)
AFTER  revenant_soldier (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.54, at its end 0.62; PARRY the higher: true
PASS: LS1 revenant_soldier: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 revenant_soldier: told apart by the outline, at once and at its end  (0.54, 0.62, higher true)
AFTER  tyrant_guard (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.36, at its end 0.38; PARRY the higher: true
PASS: LS1 tyrant_guard: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 tyrant_guard: told apart by the outline, at once and at its end  (0.36, 0.38, higher true)
AFTER  deserters (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.34, at its end 0.49; PARRY the higher: true
PASS: LS1 deserters: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 deserters: told apart by the outline, at once and at its end  (0.34, 0.49, higher true)
AFTER  rot_hulk (gaoler): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.43, at its end 0.46; PARRY the higher: true
PASS: LS1 rot_hulk: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 rot_hulk: told apart by the outline, at once and at its end  (0.43, 0.46, higher true)
AFTER  raiders (sapper_captain): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.34, at its end 0.29; PARRY the higher: true
PASS: LS1 raiders: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 raiders: told apart by the outline, at once and at its end  (0.34, 0.29, higher true)
AFTER  draugr (vault_warden): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.35, at its end 0.39; PARRY the higher: true
PASS: LS1 draugr: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 draugr: told apart by the outline, at once and at its end  (0.35, 0.39, higher true)
COUNT lord barrow_king: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord bone_lich: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord bandit_captain: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord house_founder: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord forge_thrall: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord goblin_warchief: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord pillar_troll: heavy (parry) rear above; sweep (dodge) rear2 low and wide; fists (dodge as sweep) rear2 low and wide; swing (parry as heavy) rear above; charge (dodge as sweep) rear2 low and wide; club (dodge as sweep) rear2 low and wide
COUNT lord rat_king: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord den_mother: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord deep_serpent: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord naga_oracle: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord flood_spirit: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord obsidian_warden: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord ember_wyrm: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord basilisk: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord bog_hag: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord roost_dragon: heavy (parry) rear above; sweep (dodge) rear2 low and wide; bite (parry as heavy) rear above; tail (dodge as sweep) rear2 low and wide; breath (hide) blow neither
COUNT lord hive_queen: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord grey_lady: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord rime_wight: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord thorn_queen: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord cult_hierophant: heavy (parry) rear above; sweep (dodge) rear2 low and wide
PASS: LS5 the lords: each stroke's picture says its rule  (51 strokes; not so: )
PASS: LS5 planted: NO PARRY drawn from above, and as the plain blow, are both seen  ([true, true])
PASS: LS6 ordinary foes: no blow that may be parried comes low and wide  (107 bodies; not so: )
PASS: LS6 planted: a lord's low blow among them is seen
PASS: LS7 the valley's fighters: each blow's picture says its rule  (12 blows; not so: )
PASS: LS7 planted: the rules of Gorm's two blows swapped, both are seen
```
