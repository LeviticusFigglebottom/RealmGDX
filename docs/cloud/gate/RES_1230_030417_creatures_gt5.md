# Result 1230_030417_creatures_gt5 (final, 04:34 UTC, by GT5; 9 of 9)
- taken by GT5, 2026-12-30 03:06 UTC
- branch: claude/prod-creatures-fight @ fbd0a74b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 117 | 3.2 | 0 | 0 |
| test_db_trophy | **red** (exit 1) | 212 | 4.0 | 0 | 0 |
| test_db_lord_event | **red** (exit 1) | 412 | 3.7 | 0 | 0 |
| test_db_lord_roost | PASS | 176 | 3.7 | 0 | 0 |
| test_db_boss_bodies | **red** (exit 1) | 56 | 3.2 | 0 | 0 |
| test_lord_bodies | PASS | 55 | 3.2 | 0 | 0 |
| test_db_boss_bodies_on_db_form_da4db07f | PASS | 56 | 3.1 | 0 | 0 |
| test_dungeon_watch | PASS | 432 | 4.4 | 0 | 0 |
| test_db_lord_event_on_db_form_da4db07f | PASS | 382 | 3.9 | 0 | 0 |



### test_db_trophy: failing lines
```
  [FAIL] TR10 pillar_troll: his thing is seen on him in the fight, and lies by him after
  [FAIL] TR2 barrow_king: a stand-in lies at the point while no figure draws it
  [FAIL] TR2 pillar_troll: a stand-in lies at the point while no figure draws it
```

### test_db_lord_event: failing lines
```
  [FAIL] LE15 his end begins with the last blow; without the clip the figure stands in -- body true, 0 boxes seen, corpse_t 0.5
SUMMARY: 35/36 PASS, 1 FAIL
```

### test_db_boss_bodies: failing lines
```
  [FAIL] [BB3] a body without faces is staggered ()
SUMMARY: 19/20 PASS, 1 FAIL
```

## Notes
- test_db_trophy, 51 of 54: TR2 barrow_king and pillar_troll stood red on 22d835f6 already (GT13, RES_1230_005526_creatures). TR10 pillar_troll is new. By reading, all three ask for the old way: a separate LordThing on him in the fight and a SiteTrophy lying at the point after. 87eb45f9 (no second trophy beside a body that draws its own) takes just that away for a body with its own piece, so the rows want a word for such bodies: the piece on the body in the fight, and what lies there after. Whether his own piece IS seen after he falls, no row asks. The suite is green on 6cde8006 (GT9).
- test_db_lord_event, 35 of 36: LE15, a lord whose body has no clip for turning to stone: his body stays (corpse_t 0.5) where the row wants the boxes of the stand-in, and there are 0 boxes, so what is seen at his end is his own body only. The same suite runs on da4db07f (cloud-db-form, before the join into this branch) to say on which side it began.
- test_db_boss_bodies, 19 of 20: BB3, a body without faces should be staggered at a new phase and shows no kind at all (''). Green on 6cde8006 (GT3, lead-core). It too runs on da4db07f, to tell the join from the branch.
- Whose the two are: test_db_lord_event (LE15) and test_db_boss_bodies (BB3) are both green on da4db07f, the lords' branch by itself. So both came with the join into this branch or with 87eb45f9 after it, not from the lords. Four of seven suites green here, three red in one to three rows each.
