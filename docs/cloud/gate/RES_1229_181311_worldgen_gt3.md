# Result 1229_181311_worldgen_gt3 (part, 1 to come, 18:29 UTC, by GT3)
- branch: claude/cloud-z-final @ 86ae59887; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: zz_gt3_he_noway_types_wagon_tent.HeroWay_off.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On exactly 86ae59887, one run, `-- types=stilt_long,stilt_house`: RED. The hero gets into none of the four houses; a resident goes in and out of all four.** The red row's numbers:
- stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor
- stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor
- stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor
- stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor

**The cause is `HeroWay`, not the houses** (motion's fault of the open stairs, RES_1229_154444_motion-r29c_gt3): the same suite on the same commit with `HeroWay.on = false` is all green, and so it is on claude/prod-motion-r29 e0b35b2e0, which has the cure (d487f9c61). So worldgen need not touch the steps. Not asked for, my own: all 67 forms on 86ae59887, 134 houses, 28 of them up steps: the hero is kept out of 6 houses of THREE forms: stilt_house and stilt_long as above, and wagon_tent (101 and 202: -0.53 m past the door, -1.25 m off its floor). Residents get in everywhere; the four planted rows bite.
Not yet shown for wagon_tent: that HeroWay is its cause too; it runs now with HeroWay off and on the motion branch.

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_house_entries.all_67_forms | **red** | 314 | 3.9 | 0 |
| test_house_entries_types_stilt_long_stilt_house | **red** | 54 | 3.3 | 1 |
| test_house_entries_types_stilt_long_stilt_house.on_motion_e0b35b2e | PASS | 58 | 3.4 | 1 |
| test_house_entries_types_wagon_tent.on_motion_cde09a0d | PASS | 51 | 3.3 | 2 |
| zz_gt3_he_noway_types_stilt_long_stilt_house.HeroWay_off | PASS | 54 | 3.3 | 2 |

test_house_entries.all_67_forms:
```
FAIL the player's body goes in and out of every one of 134 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor", "wagon_tent 101: not in: -0.53 
SUMMARY 1 FAILED
```

test_house_entries_types_stilt_long_stilt_house:
```
FAIL the player's body goes in and out of every one of 4 houses by its door ["stilt_house 101: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_house 202: not in: -1.16 m past the door, -1.31 m off its floor", "stilt_long 101: not in: -1.16 m past the door, -1.18 m off its floor", "stilt_long 202: not in: -1.16 m past the door, -1.18 m off its floor"]
SUMMARY 1 FAILED
```
