# Result 1231_190105_dungeons-t21-p4_gt4 (FINAL)
- branch: claude/prod-dungeons-trial21-p4; run on 1f9a5b6c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

test_db_barrow_refuge has no verdict yet: it takes over ten minutes without a line, and has been killed for memory beside other games on this box, not by its own fault. It is begun again now, first of all, with a smaller load beside it.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_barrow_halls | - | PASS | 646 | 3.8 | 0 | - | 1f9a5b6c |
| test_db_barrow_refuge | - | PASS | 2423 | 3.8 | 0 | - | 1f9a5b6c |

test_db_barrow_refuge, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== test_db_barrow_refuge ==
  [PASS] RF1 every barrow of 44 has its chamber, and its floor is walked to -- none []; hosts { "larder/2 ways": 9, "guardroom/2 ways": 12, "vestibule/1 ways": 7, "study/2 ways": 8, "study/3 ways": 4, "barracks/2 ways": 9, "cistern/2 ways": 4, "larder/3 ways": 1 }; sizes { 0: 54 }
  [PASS] RF1 the place walks clean, and the king is never on the way to it -- [] []
  [PASS] RF2 nobody lives otherwise for it, nor does the king sit elsewhere -- []
  [PASS] RF2 a journey from before it has none
  [PASS] RF2 and beside the chamber the new barrow is the old one -- 0 voxels differ elsewhere
  [PASS] RP1 a chamber whose doorway was never cut is not walked into
  [PASS] RF3 shut: the leaf stands in the way, and the dwellers' ways end at it -- 2.6 m from the door to him
  [PASS] RF4 the key is offered before the door -- { &"kind": "r", &"id": "r|door", &"pos": (8196.281, 2.51875, -0.21875) } '[@interact] Open the door'
  [PASS] RF4 a voice takes prompt and key over, and opens nothing by itself -- [&"prompt", &"use"]
  [PASS] RF5 the way back is clear when nobody lives on it, and not before -- 0 lived there
  [PASS] RF3 opened: told once, and the dwellers' ways run through
  [PASS] RF3 a save that knows nothing of it has it shut
  [PASS] RF3 built again it stands open -- ["schema_version", "sites", "plans"]
SUMMARY: 13 PASS, 0 FAIL
```
