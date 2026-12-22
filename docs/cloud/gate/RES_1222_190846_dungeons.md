# Result 1222_190846_dungeons (first blow)
- branch: claude/prod-first-blow @ 05b0c3b53c5a82ec129a169cefd90041b9bfc9b3; Godot 4.8-beta5 Linux headless (no GPU, dummy audio), isolated XDG_DATA_HOME; load ~5 on 4 cores

## Part 1 (19:20 UTC): freed_lambda_hammer.gd, 6 fresh processes — no crash
```
HAMMER 1 form=lambda rc=0 0s hammer_lines=1
HAMMER 2 form=lambda rc=0 0s hammer_lines=1
HAMMER 3 form=lambda rc=0 1s hammer_lines=1
HAMMER 4 form=named rc=0 0s hammer_lines=1
HAMMER 5 form=named rc=0 0s hammer_lines=1
HAMMER 6 form=named rc=0 1s hammer_lines=1
```
HAMMER lines:
```
run1: HAMMER form=lambda rounds=400 errors={ "Condition \"slot >= slot_max\" is true. Returning: nullptr": 1 } still valid=0
run2: HAMMER form=lambda rounds=400 errors={ "Condition \"slot >= slot_max\" is true. Returning: nullptr": 1 } still valid=0
run3: HAMMER form=lambda rounds=400 errors={ "Condition \"slot >= slot_max\" is true. Returning: nullptr": 1 } still valid=0
run4: HAMMER form=named rounds=400 errors={  } still valid=0
run5: HAMMER form=named rounds=400 errors={  } still valid=0
run6: HAMMER form=named rounds=400 errors={  } still valid=0
```

## Part 2: test_vault_fight
```
VF head rc=0 38s test_vault_fight: 19 passed, 0 failed
VF restored rc=1 38s test_vault_fight: 18 passed, 1 failed
```
- on 05b0c3b5: `[PASS] a second fight that leaves takes its foes and its strike off the hero (2 lists of foes with it, 1 after)`
- with game/scenes/dungeon/vault_fight.gd restored from 12539b2e (7 insertions, 38 deletions vs head): RED as expected: `[FAIL] a second fight that leaves takes its foes and its strike off the hero (2 lists of foes with it, 2 after)` (printed twice), 18 passed, 1 failed, exit 1. The file was put back afterwards.

The suites (test_combat_feedback_vfx test_lock_on test_ws8c_lurk_lock test_combat_blow_order test_audio_bank test_ai_director data_tools) are queued at the front.
