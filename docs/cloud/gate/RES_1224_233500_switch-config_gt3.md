# Result 1224_233500_switch-config_gt3 (part, 1 to come, 02:16 UTC, by GT3)
- branch: claude/pc-country-on @ 4d04747b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_preset_rules_by_rule.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Rows on 4d04747b0 begun after 00:43 UTC use T's mended test files of claude/cloud-t-switch 080afce9 (tests only, among them qa_play_lib.gd); the game itself is 4d04747b0.

Claimed whole by GT3 at 00:29 UTC; GT6 and GT9 have taken shares since (their files name them); on 4d04747b0 (claude/pc-country-on).
- test_config_chronicle_reach and test_config_live_look_knobs not run (T: the switch does not reach them)

**test_config_live_people: one row, and 13 SCRIPT ERRORs, both the test's or older, not the switch's to see** (GT6 has the same). The errors: ValleyDeeds.dialogue_reasons (valley_deeds.gd:140) does `int(s.get("active_settlement_id"))`, and the bare session the test gives to its deeds has no such field, so `int(null)` fails; a real ValleySession has it, so a player does not meet it. A guard there (`if s.get(..) == null: return []`) would keep the test's talk whole: each error cuts one answer of the talk short, and the red row "dialogue.quirk_tics changes the talk" compares just that talk.

9 pass, 1 not; SCRIPT ERROR lines 13; leaks at exit: test_config_live_camera

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_config_live_camera | PASS | 159 | 3.9 | 1 |
| test_config_live_combat | PASS | 7 | 2.5 | 3 |
| test_config_live_magic | PASS | 98 | 2.8 | 2 |
| test_config_live_people | **red** | 42 | 2.6 | 2 |
| test_config_live_phase_b_reach | PASS | 40 | 2.5 | 2 |
| test_config_live_wave6_reach | PASS | 43 | 2.5 | 2 |
| test_config_live_world | PASS | 74 | 2.7 | 3 |
| test_config_region_reach | PASS | 134 | 4.3 | 2 |
| test_config_seed_worlds | PASS | 39 | 2.5 | 2 |
| test_preset_rules_reach | PASS | 87 | 2.5 | 3 |

test_config_live_people:
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
CHECK FAIL dialogue.quirk_tics: 0.0 against 1.0 changes the talk [[{ "who": 72057594037927937, "text": "Blast it, another wan vs [[{ "who": 72057594037927937, "text": "Blast it, another wan
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
TEST config_live_people FAIL (27 checks, 1 failed)
```
