# Result 1222_130906_motionsheathe
- branch: claude/prod-motion-sheathe @ 51363695e8326a36c330b2d7374dc06b526aff3e; base 278a9b1f (prod-motion-horse, first parent); Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ride_pose | **FAIL 37/44** (twice: in the job and alone) | 6 | row; base 278a9b1f: 37/37, so the 7 red are the new sheathe checks |
| test_valley_mounts | PASS 100/100 | 123 | row |
| test_rig | PASS 174 checks, 0 failed | 126 | row |
| test_hand_grip | PASS 818 checks, 0 failed | 21 | direct |
| test_tree_switch | PASS 5/5 | 5 | direct |
| test_weapon_fit | 787 checks, 0 failed, then no exit: killed by the 900 s guard (exit 124) | 900 | direct; the known Linux hang after quit() (GT: also at ae62fb98); exits on Windows per the weapons lane |

```
  [FAIL] SHEATHE :: a blow from the saddle has the sword in the hand from its first tick — hips
  [FAIL] SHEATHE :: it stays out for a while after
  [FAIL] SWORD :: walk: the drawn sword stays clear of her neck, chest and shoulders — no sword in hand
  [FAIL] SWORD :: trot: the drawn sword stays clear of her neck, chest and shoulders — no sword in hand
  [FAIL] SWORD :: canter: the drawn sword stays clear of her neck, chest and shoulders — no sword in hand
  [FAIL] SWORD :: gallop: the drawn sword stays clear of her neck, chest and shoulders — no sword in hand
  [FAIL] SHEATHE :: on his feet again he has it in his hand
```
- every red line says the rider has no sword in hand: the draw on a blow from the saddle does not happen (or happens after the first tick), so the SWORD clearance checks have nothing to measure.
- SCRIPT ERROR: 0 in every suite; orphans 0 (ride_pose ORPHANS check passes)
