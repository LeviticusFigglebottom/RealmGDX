# Result 0101_001720_dungeons-t44-p4_gt3 (FINAL, 00:36 UTC, by GT3)
- branch: claude/prod-dungeons-p4 @ fd6aa9443; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Green. The RF and RP rows in full:**

```
  [PASS] RF1 every barrow of 44 has its chamber, and its floor is walked to -- none []; hosts { "larder/2 ways": 9, "guardroom/2 ways": 12, "vestibule/1 ways": 7, "study/2 ways": 8, "study/3 ways": 4, "barracks/2 ways": 9, "cistern/2 ways": 4, "larder/3 ways": 1 }; sizes { 0: 54 }
  [PASS] RF1 the place walks clean, and the king is never on the way to it -- [] []
  [PASS] RF2 nobody lives otherwise for it but one of the goblins, nor does the king sit elsewhere -- []
  [PASS] RF6 somebody lives between his door and the way out -- nobody in []
  [PASS] RP6 planted: where nobody was moved for it RF6 is red -- 11 of 13
  [PASS] RF2 a journey from before it has none
  [PASS] RF2 the only new lights are two torches on the king's own walls, where his lamps hung -- [(204.5, 61.5, 46.5), (276.5, 61.5, 201.5)]
  [PASS] RF2 and beside the chamber the new barrow is the old one -- 0 voxels differ elsewhere, 24 are the torches' own
  [PASS] RP1 a chamber whose doorway was never cut is not walked into
  [PASS] RF3 shut: the leaf stands in the way, and the dwellers' ways end at it -- 2.6 m from the door to him
  [PASS] RF4 the key is offered before the door -- { &"kind": "r", &"id": "r|door", &"pos": (8196.281, 2.51875, -0.21875) } '[@interact] Open the door'
  [PASS] RF4 a voice takes prompt and key over, and opens nothing by itself -- [&"prompt", &"use"]
  [PASS] RF5 the way back is clear when nobody lives on it, and not before -- 1 lived there
  [PASS] RF3 opened: told once, and the dwellers' ways run through
  [PASS] RF3 a save that knows nothing of it has it shut
  [PASS] RF3 built again it stands open -- ["schema_version", "sites", "plans"]
SUMMARY: 16 PASS, 0 FAIL
```

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_barrow_refuge | PASS | 942 | 3.8 | 2 |
