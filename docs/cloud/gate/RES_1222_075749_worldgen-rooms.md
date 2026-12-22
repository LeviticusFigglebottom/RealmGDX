# Result 1222_075749_worldgen-rooms
- branch: claude/prod-worldgen-rooms @ 39e0530c22ac754aa6b3dbccf53bb8704c2bc6ad; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3 jobs on 4 cores
- both suites are not rows in run_godot_headless_ci.ps1: run directly with `--script` (exit code is the verdict); register them in CI when they are meant to gate

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_house_room | **FAIL** (4 of 6 kinds, 120 homes) | 479 | direct res://world/settlement/tests/test_house_room.gd; slow: 8 min under load |
| test_culture_forms | PASS | 12 | direct res://world/structures/tests/test_culture_forms.gd |

test_house_room failing lines:
```
FAIL croft: 3 of 20 without the room (least open floor 3.0 m) clanfolk w3: way to the bed_double under 0.8 m
FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
FAIL longhouse: 5 of 20 without the room (least open floor 3.0 m) clanfolk w3: door 1.12 m, way to the hearth under 0.8 m, way to the bed_double under 0.8 m, way to the bed under 0.8 m
FAIL smithy_house: 3 of 20 without the room (least open floor 2.9 m) clanfolk w3: way to the bed_double under 0.8 m
ok   townhouse: 0 of 20 without the room (least open floor 3.0 m)
SUMMARY 4 FAILED (120 homes)
```
Base: the test is new in this WIP commit (absent at the parent e5062b7c and at the merge-base 0977ea4b with claude/cloud-u-all / claude/overhaul-integration), so the base has no verdict. Common thread: width-3 (w3) homes, mostly clanfolk; the way to the double bed is the usual miss; one longhouse door 1.12 m (< 1.25 m).

- SCRIPT ERROR: 0; engine orphans: none reported
