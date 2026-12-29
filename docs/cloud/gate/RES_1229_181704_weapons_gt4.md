# Result 1229_181704_weapons_gt4 (part, 18:42 UTC, 1 to come)
- branch: claude/prod-weapons-r29; run on 86ae5988, e642390a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 3 not green; SCRIPT ERROR 10

**test_overhaul_p6b_live_combat, 8 of 10. P6B-05 is the game's fault and new on this branch: a blow at a training dummy does nothing.** `_apply_damage_to_target` asks `String(target["state"]) == "floored"` (valley_combat_encounters.gd:1425, blame: e642390ab2), and the straw men have no "state": a SCRIPT ERROR at each blow (4 of 4: timber, mail, plate, plate with the hammer), no hit and no damage. Cure by reading, not tried: `String(target.get("state", ""))`, as other lines of the file do. The line where the chosen foe's reach is lengthened (`tgt["state"]`, :1210) errs the same way (twice in test_orientation_live). The lane has mended both lines in 0e6080646555; the two suites run on that sha (RES_1229_184103_weapons_gt4).

**P6B-03: one SubViewport in the tree where the row wants none**; archetypes and stances are right. Whose it is, is not known yet: the suite runs on fed5ee5cde and 86ae59887d now (rows below).

**test_orientation_live: the same line 1425.** The first errand sends a new player to the straw men, and his blows there end in the same SCRIPT ERROR, so this stands in the way of everybody's first morning. (Green on motion's 31ea09ab today, which has no such line.)

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_overhaul_p6a_weapons | --fixed-fps 60 | PASS | 122 | 3.2 | 0 | - | e642390a |
| test_saddle_fight | --fixed-fps 60 | PASS | 162 | 3.2 | 0 | - | e642390a |
| test_overhaul_p6b_live_combat | --fixed-fps 60 | RED (exit 1) | 221 | 6.2 | 4 | - | e642390a |
| test_orientation_live | - | RED (exit 1) | 352 | 5.5 | 6 | - | e642390a |
| test_overhaul_p6b_live_combat on 86ae5988 | --fixed-fps 60 | RED (exit 1) | 203 | 6.2 | 0 | 1414 | 86ae5988 |

test_overhaul_p6b_live_combat, the failing lines:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  [FAIL] [P6B-05] Armor-piercing differential verified live: Lucerne Warhammer outperforms Arming Sword vs Plate Dummy -- ratios timber=0.000 mail=0.000 plate_sword=0.000(0.0) plate_warhammer=0.000(0.0)
PHASE6B_LIVE_COMBAT_SUMMARY: passed=8 failed=2 total=10
```

test_orientation_live, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  [FAIL] [OQ08] a quick cut, a heavy blow, an arrow and a spell bolt into the straw men: Ser Aldric's yard is done -- ["", "", { "bow": true, "spell": true }, { "guard": 2, "parry": 2 }, "yard"]
  [FAIL] [OQ09] the three Watchtower Crag outlaws fall to the player's swings: the road step is done -- [{ "bandit_skirmisher": true, "bandit_marksman": true, "bandit_cleaver": true }, "yard"]
  [FAIL] [OQ10] Harrow's Stable: Maud's card offers the quest's way to earn Bramble (the crag is cleared); she is yours and the step is done -- [true, false, { "owned": false, "horse_id": "bramble", "name": "Bramble", "state": "none", "pos": (14.06547, 3.0, 41.5314), "stamina": 100.0 }, "yard"]
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  [FAIL] [OQ11] saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts -- [false, false, false, 99.0587387084961, "active", 50, ["orient.flagon_token", "orient.yard_whetstone"]]
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  [FAIL] [OQ11b] off the horse, E at the archway goes down, the hero's chest gives his sword, and he comes up at the archway where the horse stands -- [true, true, "[@interact] Go down into Hollowbone Barrow", false, false, 8221.1298828125, 0.0]
  [FAIL] [OQ12] the orientation card read every step in turn and stepped aside at the end -- ["The Road In", "Down the Meadow Road", "A Cup at the Sunken Flagon", "A Night Under the Flagon\'s Roof", "Bread, Nails and Notices", "Ser Aldric\'s Yard"]
  [FAIL] [OQ13] a second journey (staff) sets the line aside from the journal's button: the same end state as a full run; Bramble is theirs only if they had a horse -- [true, true, "Set the guided road aside", "skipped", { "finished": true, "rewarded": ["arrival", "barrow", "errand", "rest", "road", "stable", "welcome", "yard"], "coin_cp": 75, "item_kinds": ["orient.barrow_rubbing", "orient.flagon_token", "orient.yard_rowan_charm"], "journal_closed": ["arrival", "welcome", "rest", "errand", "yard", "road", "stable", "barrow"], "pinned": ["arrival", "barrow", "errand", "rest", "road", "stable",
```

test_overhaul_p6b_live_combat on 86ae5988, the failing lines:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
PHASE6B_LIVE_COMBAT_SUMMARY: passed=9 failed=1 total=10
```

test_overhaul_p6b_live_combat on 86ae5988, the lines asked for:
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
  [PASS] [P6B-05] Armor-piercing differential verified live: Lucerne Warhammer outperforms Arming Sword vs Plate Dummy -- ratios timber=1.000 mail=0.773 plate_sword=0.597(14.2) plate_warhammer=0.753(28.6)
```

To come: test_overhaul_p6b_live_combat on fed5ee5c
