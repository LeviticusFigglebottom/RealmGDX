# Result 1231_223820_dungeons-t41-p4_gt3 (part, 3 to come, 23:31 UTC, by GT3)
- branch: claude/prod-dungeons-p4 @ 53499d82a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8c_barrow_fire_save.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**Of the three test_db_barrow_e2e, mine is only the first: `-- --style=name`. The plain one and `--style=dodge --journey=1` are free, as is everything else not named here.**

**test_db_barrow_e2e --style=name: one red of 15, every BN row green, the name is spoken at the first try (held 0.58 s).** The red row:

`[FAIL] BE3 the HUD has his name and his words -- "Who comes to my hall unbidden?"`

Cause, read in the sources: the row looks for his NAME in a message (`_toasted(bl.card.name)`), and since 30a1dcff39 the `intro` of data/themes/fantasy/dungeons/home_site.json is only `"Who comes to my hall unbidden?"`, without `{name}` (boss_text.json still has "{name} rises from the high seat ..."). So either the row is out of date, or a player no longer reads who stands up before him; which of the two is yours to say. **The same row must be red in the other two test_db_barrow_e2e runs** (plain and dodge): it does not depend on the style.

**test_db_barrow_refuge green (15/15), test_barrow_by_world green. test_barrow_halls: one red of 11, new with this very commit:**

`[FAIL] [H5] Every goblin starts in a burrow of the warren -- [[4001, "barrow_goblin_tribe_6", (548, 40, 290)], [42, "barrow_goblin_tribe_5", (308, 40, 502)], [7, "barrow_goblin_tribe_6", (286, 40, 548)], [99, "barrow_goblin_tribe_8", (554, 40, 176)], [123456, "barrow_goblin_tribe_7", (266, 40, 160)], [2, "barrow_goblin_tribe_7", (564, 40, 378)], [31, "barrow_goblin_tribe_7", (172, 24, 170)]]`

Cause, read in the sources: 53499d82a "one goblin camps before the shut chamber's door" moves the last of the band out of the warren on purpose (`_post_a_guard` in dungeon_occupants.gd, wherever the barrow has a refuge), and H5 still asks that every goblin starts within 12 voxels of a burrow. It is exactly one goblin in each of the seven seeds named, the band's last. So the row wants the guard as its one exception; the walk, the space and the doors (H1 to H7) are green. The row must be red on 3db212abd (t42) too, nothing there touches it.

**So far: test_db_barrow_king, test_db_barrow_refuge, test_barrow_by_world, test_life_dungeon_defeat green; test_db_barrow_e2e by name red in BE3 here, green on 3db212abd (1231_225052_dungeons-t42-p4); test_barrow_halls red in H5 only, the row asks for what this commit changed on purpose.**

**test_ws8_valley_dungeon_combat, test_ws8b_barrow_save, test_ws8c_barrow_fire_save: taken 23:33 UTC, nobody had them.**

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_life_dungeon_defeat

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_barrow_by_world | PASS | 64 | 3.7 | 2 |
| test_barrow_halls | **red** | 315 | 3.8 | 1 |
| test_db_barrow_e2e__style_name | **red** | 163 | 4.6 | 0 |
| test_db_barrow_king | PASS | 159 | 3.9 | 1 |
| test_db_barrow_refuge | PASS | 933 | 3.8 | 2 |
| test_life_dungeon_defeat | PASS | 389 | 5.7 | 1 |

test_barrow_halls:
```
  [FAIL] [H5] Every goblin starts in a burrow of the warren -- [[4001, "barrow_goblin_tribe_6", (548, 40, 290)], [42, "barrow_goblin_tribe_5", (308, 40, 502)], [7, "barrow_goblin_tribe_6", (286, 40, 548)], [99, "barrow_goblin_tribe_8", (554, 40, 176)], [123456, "barrow_goblin_tribe_7", (266, 40, 160)], [2, "barrow_goblin_tribe_7", (564, 40, 378)], [31, "barrow_goblin_tribe_7", (172, 24, 170)]]
SUMMARY: 10/11 PASS, 1 FAIL
```

test_db_barrow_e2e__style_name:
```
  [FAIL] BE3 the HUD has his name and his words -- "Who comes to my hall unbidden?"
SUMMARY: 14/15 PASS, 1 FAIL
```
