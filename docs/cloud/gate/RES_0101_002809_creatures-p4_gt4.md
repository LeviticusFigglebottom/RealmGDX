# Result 0101_002809_creatures-p4_gt4 (FINAL)
- branch: claude/prod-creatures-tells-p4; run on 446bd15e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 1881

**test_lord_strokes does not load on 446bd15e:** line 135, `var one := (...)` : the type cannot be inferred ("the value does not have a set type"). `var one: bool = (...)` loads. GT4 runs a copy with that one line changed, for the numbers; the copy is not pushed.

**The mended copy ran whole (130 s): 37 rows green, 3 red, all LS2 "told apart by the outline" with "higher false": prism_drake (0.60, 0.59), rot_hulk (0.61, 0.57), draugr (0.52, 0.65).** Every BEFORE, AFTER, COUNT, MET, PASS and FAIL line stands uncut below.

**A TRUE FAULT OF THE GAME, not of the test, found by the 1,880 SCRIPT ERROR lines: two things are kept under one name, `rec["leans"]`.** cbf347b1c5 writes a NUMBER there (dungeon_bestiary.gd:3835, `lerpf(float(rec.get("leans", 0.0)), LordShow.lean(...))`); wild_bestiary.gd:103 to 105 (`_on_slope`, GroundLean) has long kept a TABLE there. WildBestiary goes through the same `_sync_crowds`, so a beast of the open country on four legs gets one or the other: "Nonexistent 'float' constructor" (920 times here) or "could not convert value to 'Dictionary'" (960), each time such a body is drawn. Seen here in the test's own bodies; for the open country it is read from the code, not played. **Another name for one of the two cures it, for example `rec["stroke_lean"]` in dungeon_bestiary.gd.** Not in cloud-z-p4 yet (looked at its tip): please do not join this branch before it is mended.

cbf347b1c5 (0101_002819) has the same line in its test (132 there) and will not load either.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_lord_strokes | - | RED (exit 1) | 3 | 0 | 1 | - | 446bd15e |
| test_lord_strokes, a copy with line 135 mended | - | RED (exit 1) | 130 | 3.4 | 1880 | - | 446bd15e |

test_lord_strokes, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot infer the type of "one" variable because the value doesn't have a set type.
```

test_lord_strokes, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
SCRIPT ERROR: Parse Error: Cannot infer the type of "one" variable because the value doesn't have a set type.
          at: GDScript::reload (res://creatures/tests/test_lord_strokes.gd:135)
ERROR: Failed to load script "res://creatures/tests/test_lord_strokes.gd" with error "Parse error".
   at: load (modules/gdscript/gdscript_resource_format.cpp:50)
```

test_lord_strokes, a copy with line 135 mended, the failing lines:
```
FAIL: LS2 prism_drake: told apart by the outline, at once and at its end  (0.60, 0.59, higher false)
FAIL: LS2 rot_hulk: told apart by the outline, at once and at its end  (0.61, 0.57, higher false)
FAIL: LS2 draugr: told apart by the outline, at once and at its end  (0.52, 0.65, higher false)
```

test_lord_strokes, a copy with line 135 mended, the lines asked for:
```
PASS: LS0 the seven are there  (["plague_lord", "were_jaguar", "prism_drake", "smugglers", "wreckers", "pirates", "bandit", "revenant_soldier", "tyrant_guard", "deserters", "rot_hulk", "raiders", "draugr"])
BEFORE plague_lord (blight_source): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns plague_lord's clip says nothing  (0.00)
BEFORE were_jaguar (day_keeper): PARRY ["rear/rear", "rear2/rear2", "rear/rear", "rear2/rear2"], NO PARRY ["rear/rear", "rear2/rear2", "rear/rear", "rear2/rear2"], plain ["rear/rear", "rear2/rear2", "rear/rear", "rear2/rear2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns were_jaguar's clip says nothing  (0.00)
BEFORE prism_drake (singing_drake): PARRY ["rear/rear", "rear2/rear2", "rear/rear", "rear2/rear2"], NO PARRY ["rear/rear", "rear2/rear2", "rear/rear", "rear2/rear2"], plain ["rear/rear", "rear2/rear2", "rear/rear", "rear2/rear2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns prism_drake's clip says nothing  (0.00)
BEFORE smugglers (smuggler_queen): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns smugglers's clip says nothing  (0.00)
BEFORE wreckers (smuggler_queen): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns wreckers's clip says nothing  (0.00)
BEFORE pirates (smuggler_queen): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns pirates's clip says nothing  (0.00)
BEFORE bandit (gaoler, sapper_captain): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns bandit's clip says nothing  (0.00)
BEFORE revenant_soldier (gaoler, sapper_captain): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns revenant_soldier's clip says nothing  (0.00)
BEFORE tyrant_guard (gaoler, sapper_captain): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns tyrant_guard's clip says nothing  (0.00)
BEFORE deserters (gaoler, sapper_captain): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns deserters's clip says nothing  (0.00)
BEFORE rot_hulk (gaoler): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns rot_hulk's clip says nothing  (0.00)
BEFORE raiders (sapper_captain): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns raiders's clip says nothing  (0.00)
BEFORE draugr (vault_warden): PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], NO PARRY ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"], plain ["rear/strike", "rear2/strike2", "rear/strike", "rear2/strike2"]; apart at once 0.00, at its end 0.00; PARRY the higher: false
PASS: LS1 planted: by turns draugr's clip says nothing  (0.00)
AFTER  plague_lord (blight_source): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.55, at its end 0.62; PARRY the higher: true
PASS: LS1 plague_lord: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 plague_lord: told apart by the outline, at once and at its end  (0.55, 0.62, higher true)
AFTER  were_jaguar (day_keeper): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.66, at its end 0.71; PARRY the higher: true
PASS: LS1 were_jaguar: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 were_jaguar: told apart by the outline, at once and at its end  (0.66, 0.71, higher true)
AFTER  prism_drake (singing_drake): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.60, at its end 0.59; PARRY the higher: false
PASS: LS1 prism_drake: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
FAIL: LS2 prism_drake: told apart by the outline, at once and at its end  (0.60, 0.59, higher false)
AFTER  smugglers (smuggler_queen): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.52, at its end 0.63; PARRY the higher: true
PASS: LS1 smugglers: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 smugglers: told apart by the outline, at once and at its end  (0.52, 0.63, higher true)
AFTER  wreckers (smuggler_queen): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.57, at its end 0.66; PARRY the higher: true
PASS: LS1 wreckers: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 wreckers: told apart by the outline, at once and at its end  (0.57, 0.66, higher true)
AFTER  pirates (smuggler_queen): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.63, at its end 0.70; PARRY the higher: true
PASS: LS1 pirates: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 pirates: told apart by the outline, at once and at its end  (0.63, 0.70, higher true)
AFTER  bandit (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.56, at its end 0.66; PARRY the higher: true
PASS: LS1 bandit: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 bandit: told apart by the outline, at once and at its end  (0.56, 0.66, higher true)
AFTER  revenant_soldier (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.67, at its end 0.75; PARRY the higher: true
PASS: LS1 revenant_soldier: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 revenant_soldier: told apart by the outline, at once and at its end  (0.67, 0.75, higher true)
AFTER  tyrant_guard (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.54, at its end 0.65; PARRY the higher: true
PASS: LS1 tyrant_guard: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 tyrant_guard: told apart by the outline, at once and at its end  (0.54, 0.65, higher true)
AFTER  deserters (gaoler, sapper_captain): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.58, at its end 0.68; PARRY the higher: true
PASS: LS1 deserters: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
PASS: LS2 deserters: told apart by the outline, at once and at its end  (0.58, 0.68, higher true)
AFTER  rot_hulk (gaoler): PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], NO PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], plain ["rear/strike", "rear/strike", "rear/strike", "rear/strike"]; apart at once 0.61, at its end 0.57; PARRY the higher: false
PASS: LS1 rot_hulk: the clip follows the stroke  ({ "heavy": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "sweep": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "plain": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"] })
FAIL: LS2 rot_hulk: told apart by the outline, at once and at its end  (0.61, 0.57, higher false)
AFTER  raiders (sapper_captain): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.59, at its end 0.67; PARRY the higher: true
PASS: LS1 raiders: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
PASS: LS2 raiders: told apart by the outline, at once and at its end  (0.59, 0.67, higher true)
AFTER  draugr (vault_warden): PARRY ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], NO PARRY ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], plain ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"]; apart at once 0.52, at its end 0.65; PARRY the higher: false
PASS: LS1 draugr: the clip follows the stroke  ({ "heavy": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"], "sweep": ["rear/strike", "rear/strike", "rear/strike", "rear/strike"], "plain": ["rear2/strike2", "rear2/strike2", "rear2/strike2", "rear2/strike2"] })
FAIL: LS2 draugr: told apart by the outline, at once and at its end  (0.52, 0.65, higher false)
COUNT lord barrow_king: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord bone_lich: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord bandit_captain: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord house_founder: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord forge_thrall: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord goblin_warchief: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord pillar_troll: heavy (parry) rear above; sweep (dodge) rear2 low and wide; fists (dodge) blow neither; swing (parry) blow neither; charge (dodge) blow neither; club (dodge as sweep) rear2 low and wide
COUNT lord rat_king: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord den_mother: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord deep_serpent: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord naga_oracle: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord flood_spirit: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord obsidian_warden: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord ember_wyrm: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord basilisk: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord bog_hag: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord roost_dragon: heavy (parry) rear above; sweep (dodge) rear2 low and wide; bite (parry) blow neither; tail (dodge) blow neither; breath (hide) blow neither
COUNT lord hive_queen: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord grey_lady: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord rime_wight: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord thorn_queen: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lord cult_hierophant: heavy (parry) rear above; sweep (dodge) rear2 low and wide
COUNT lords' strokes that say the opposite: 0
COUNT ordinary foes: 107 bodies; a blow that may be parried and looks low and wide: 3: brown_bear rear2, sea_serpent rear2, wreckers rear2
MET twelve worlds of country 3, 144 mouths: { "blight_source": 7, "naga_oracle": 11, "house_founder": 20, "grey_lady": 4, "forge_thrall": 5, "barrow_king": 19, "pillar_troll": 15, "bog_hag": 9, "roost_dragon": 12, "flood_spirit": 3, "bone_lich": 12, "smuggler_queen": 6, "thorn_queen": 5, "basilisk": 1, "rime_wight": 3, "goblin_warchief": 2, "singing_drake": 3, "cult_hierophant": 3, "gaoler": 1, "den_mother": 2, "deep_serpent": 1 }
MET the seven: { "blight_source as plague_lord in blight": 7, "smuggler_queen as smugglers in smugglers_cove": 6, "singing_drake as prism_drake in geode": 3, "gaoler as bandit in oubliette": 1 }
MET twelve worlds of country 4, 144 mouths: { "blight_source": 7, "naga_oracle": 11, "house_founder": 20, "grey_lady": 4, "forge_thrall": 5, "barrow_king": 19, "pillar_troll": 15, "bog_hag": 9, "roost_dragon": 12, "flood_spirit": 3, "bone_lich": 12, "smuggler_queen": 6, "thorn_queen": 5, "basilisk": 1, "rime_wight": 3, "goblin_warchief": 2, "singing_drake": 3, "cult_hierophant": 3, "gaoler": 1, "den_mother": 2, "deep_serpent": 1 }
MET the seven: { "blight_source as plague_lord in blight": 7, "smuggler_queen as smugglers in smugglers_cove": 6, "singing_drake as prism_drake in geode": 3, "gaoler as bandit in oubliette": 1 }
```
