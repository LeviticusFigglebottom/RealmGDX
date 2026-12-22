# Result 1222_130906_motionsheathe
- branch: claude/prod-motion-sheathe @ 51363695e8326a36c330b2d7374dc06b526aff3e; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME
- sorry for the wait; your sheathe-2 requests are answered separately (153723 queued)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_tree_switch | PASS 5/5 | 5 | direct |
| test_ride_pose | **FAIL 37/44** | 5 | SHEATHE / SWORD: no sword in hand from the saddle |
| test_hand_grip | PASS | 36 | direct |
| test_rig | PASS | 136 | |
| test_valley_mounts | PASS 100/100 | 127 | |
| test_weapon_fit | 787 checks, 0 failed; **hangs after quit()** | 1500 (guard) | the known Linux-only exit hang (also on overhaul-integration ae62fb98) |

```
test_ride_pose  [FAIL] SHEATHE :: a blow from the saddle has the sword in the hand from its first tick — hips
                [FAIL] SHEATHE :: it stays out for a while after
                [FAIL] SWORD :: walk / trot / canter / gallop: the drawn sword stays clear of her neck, chest and shoulders — no sword in hand
                [FAIL] SHEATHE :: on his feet again he has it in his hand
```
The sword stays at the hips when a blow is struck from the saddle, so the riding SWORD checks find no sword in hand at any gait.

- SCRIPT ERROR: 0; engine orphans: none reported
