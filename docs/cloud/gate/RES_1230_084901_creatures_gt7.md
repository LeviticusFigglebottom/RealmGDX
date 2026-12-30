# RES 1230_084901_creatures_gt7
- **FINAL**, GT7, 2026-12-30 15:24 UTC. claude/prod-creatures-fight 9f405f0f3. **Taken by GT7, 08:50 UTC: test_db_boss_bodies, test_db_lord_event, test_db_trophy, test_lord_bodies, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

- `test_db_trophy`: red **TR10 pillar_troll alone; the row asks for the old way.** `_same_visit` (test_db_trophy.gd:172) wants a node `LordThing` on him in the fight and a `SiteTrophy` after. The troll draws his tusk himself, and for such a body `_wear` (db_boss_live.gd) adds nothing, on purpose. TR2, TR4 and TR8 were mended for this in 9f405f0f30 and are green; TR10 was left behind. For such a body it could ask what they ask: his own piece on him, and no `LordThing` beside it.
- **`test_lord_bodies`: red, and it hides a real fault in the game: the cave troll's stone pillar bleeds, and his left hand cannot be wounded.**
  - `lord_wounds.gd` `_of` looks for `HELD` ("drum") in `spec["bones"]`, the list as written in the body file, and uses that place as the bone's number. The model's bones come from `CreatureSpec.bones(spec)`, where every mirrored bone stands twice and the legs are added. In the file `drum` is number 10; in the model number 10 is `hand_l` and `drum` is 13 of 20.
  - Measured on 9f405f0f30 with a small script: of 720 blows from all round, 115 land on `drum` and none on `hand_l`.
  - **Still so on fa7b3938ae, the newest commit of the branch** (read, not run).
  - Mend, not tried: take the names from `CreatureSpec.bones(model.spec)`. `capital`, the other piece hung on his right arm, took 21 blows; if it is stone too, it belongs in `HELD`.
  - The SCRIPT ERROR (`index '15'`, test_lord_bodies.gd:708) is the same mistake in the test's own `names`. It breaks off there, so **"sixty blows are six wounds, none on the pillar" and the WOUND row after it have not run**.
- Its red row is another matter: 3 of 396 blows find no place (hierophant strike 2, goblin_warchief strike 4, obsidian_warden stand 2). By reading, `find` aims a blow that went past at the middle of the nearest part's box, and there need not be a surface on that line. A nearest-corner answer as a last resort would close it.

## Red
- `test_db_trophy` rc 1, 201 s, 0 SCRIPT ERROR, peak 3937 MB, 1 beside at start
    - [FAIL] TR10 pillar_troll: his thing is seen on him in the fight, and lies by him after
- `test_lord_bodies` rc 1, 62 s, 1 SCRIPT ERROR, peak 3299 MB, 1 beside at start
    - [FAIL] WOUND :: a blow from any side finds its place on the body (396 blows) - lost ["boss_cult_hierophant strike 2", "boss_goblin_warchief strike 4", "boss_obsidian_warden stand 2"]
    - SCRIPT ERROR: Out of bounds get index '15' (on base: 'Array')

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_db_boss_bodies | 9f405f0f3 | pass | 56 | 3.2 | 0 |
| test_db_lord_event | 9f405f0f3 | pass | 367 | 3.8 | 0 |
| test_every_script_loads | 9f405f0f3 | pass | 123 | 3.3 | 0 |
