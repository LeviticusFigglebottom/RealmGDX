# Result 1222_232220_weapons-barewall2 (final)
- branch: A = claude/fix-bare-foes @ 47e62627, B = claude/wip-bare-foes-planted @ 33917ec9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 7 pass, 2 red; SCRIPT ERROR 0; leaks at exit: 122 objects in 8 runs (122 a world is SoundBank.warm(), in trial-s4b since f24d5a31: RES_1222_193734_lead.md)

**A is green with the foes held: test_bare_foes_aim 33 of 33, test_every_foe_hurts 6 of 6.**
- **A3 (foes not held) is red in EF4 and EF5, but shows no foe who cannot be hurt.** goblin_tribe_8, bolt: in all five tries `left false`, "met nothing", and the hero is in HITSTUN before and after: the pack staggers him and no bolt ever leaves the staff. goblin_tribe_7, cut: five tries with 1.4 to 2.5 m between them at the end; the trace has no hero line for the cut, so a miss or a stagger, not told apart. goblin_tribe_6 is hurt by both. What it does show: a caster in the middle of the pack does not get a spell off.
- B as it is does not load: line 194, `var past := lv._bare_body_on(...)`, "Cannot infer the type", because the function is not there without the repair. GT4 runs a scratch copy with `var past: Dictionary =`, nothing else changed.
- **B (without the repair) is red as expected, 31 of 33: BF1 tp, spell: at 1 m before a wall he is not hurt, with the assist off and with it on; at 2 and 4 m he is.** First person and the arrow are green there too. So the fault was the spell in third person at arm's length.

A1 (47e62627, with the repair): test_bare_foes_aim, every line
```
  [PASS] the barrow has its foes and a place one step before a wall ({ "at": (8209.062, 2.5, 14.0625), "way": (1.0, 0.0, 0.0), "wall": 1.1875 })
  the foe: Skeleton, 1.20 m high, 0.72 m thick
  [PASS] BF1 tp, spell, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 tp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, spell, assist on: a dead Skeleton in the way does not catch his shot (hp 962)
  [PASS] BF1 tp, spell, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 tp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 962)
  [PASS] BF1 tp, arrow, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 tp, arrow, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, arrow, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, arrow, assist on: a dead Skeleton in the way does not catch his shot (hp 988)
  [PASS] BF1 tp, arrow, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 tp, arrow, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, arrow, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, arrow, assist off: a dead Skeleton in the way does not catch his shot (hp 988)
  [PASS] BF1 fp, spell, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, spell, assist on: a dead Skeleton in the way does not catch his shot (hp 966)
  [PASS] BF1 fp, spell, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 966)
  [PASS] BF1 fp, arrow, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, arrow, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, arrow, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, arrow, assist on: a dead Skeleton in the way does not catch his shot (hp 988)
  [PASS] BF1 fp, arrow, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, arrow, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, arrow, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, arrow, assist off: a dead Skeleton in the way does not catch his shot (hp 988)
SUMMARY: 33/33 PASS, 0 FAIL
```

B (33917ec9, without it): test_bare_foes_aim, every line
```
  [PASS] the barrow has its foes and a place one step before a wall ({ "at": (8209.062, 2.5, 14.0625), "way": (1.0, 0.0, 0.0), "wall": 1.1875 })
  the foe: Skeleton, 1.20 m high, 0.72 m thick
  [FAIL] BF1 tp, spell, assist on: one step before a wall he is hurt: { "1 m": false, "2 m": true, "4 m": true }
  [PASS] BF2 tp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, spell, assist on: a dead Skeleton in the way does not catch his shot (hp 962)
  [FAIL] BF1 tp, spell, assist off: one step before a wall he is hurt: { "1 m": false, "2 m": true, "4 m": true }
  [PASS] BF2 tp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 962)
  [PASS] BF1 tp, arrow, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 tp, arrow, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, arrow, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, arrow, assist on: a dead Skeleton in the way does not catch his shot (hp 988)
  [PASS] BF1 tp, arrow, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 tp, arrow, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 tp, arrow, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 tp, arrow, assist off: a dead Skeleton in the way does not catch his shot (hp 988)
  [PASS] BF1 fp, spell, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, spell, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, spell, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, spell, assist on: a dead Skeleton in the way does not catch his shot (hp 966)
  [PASS] BF1 fp, spell, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, spell, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, spell, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, spell, assist off: a dead Skeleton in the way does not catch his shot (hp 966)
  [PASS] BF1 fp, arrow, assist on: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, arrow, assist on: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, arrow, assist on: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, arrow, assist on: a dead Skeleton in the way does not catch his shot (hp 988)
  [PASS] BF1 fp, arrow, assist off: one step before a wall he is hurt: { "1 m": true, "2 m": true, "4 m": true }
  [PASS] BF2 fp, arrow, assist off: behind the wall he is neither picked up nor hurt (hp 1000)
  [PASS] BF3 fp, arrow, assist off: behind the hero's back he is neither picked up nor hurt (hp 1000)
  [PASS] BF4 fp, arrow, assist off: a dead Skeleton in the way does not catch his shot (hp 988)
SUMMARY: 31/33 PASS, 2 FAIL
```

A2: test_every_foe_hurts, the EF lines before, then all from "down in the barrow" on
```
  [PASS] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 26.3, "bandit_cleaver": 23.9, "bandit_marksman": 28.7, "wolf_alpha": 38.0, "wolf_stalker": 37.9, "wolf_runner": 38.0 }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 16.4, "bandit_marksman": 19.5, "wolf_alpha": 17.8, "wolf_stalker": 18.8, "wolf_runner": 27.7 }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
  [PASS] EF4 down in the barrow, 8 foes
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8176.371, 2.82, -3.058797), aim (8175.314, 2.060607, -2.258098), met (8175.738, 2.389038, -2.501246)
    barrow_skeleton_1 bolt try 1: hp 64.0 -> 26.3, he (8175.119, 1.5, -2.162466) lurk false, me (8176.5, 1.5, -3.4375), wall 0.6 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8180.349, 2.82, -14.08144), aim (8181.45, 2.276651, -14.32987), met (8181.262, 2.382458, -14.32224)
    barrow_skeleton_2 bolt try 1: hp 64.0 -> 26.3, he (8181.845, 1.5, -14.63395) lurk false, me (8180.125, 1.5, -13.75), wall 2.5 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8175.234, 2.82, -10.36118), aim (8175.068, 2.058073, -11.6816), met (8175.067, 2.387892, -11.19009)
    barrow_skeleton_3 bolt try 1: hp 64.0 -> 26.3, he (8175.063, 1.5, -11.9075) lurk false, me (8175.5, 1.5, -10.0625), wall 1.2 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8193.796, 3.82, 13.45463), aim (8193.075, 4.51662, 12.80992), met (8193.126, 4.44286, 12.88389)
    barrow_giant_spider_4 bolt try 1: hp 90.0 -> 37.4, he (8192.438, 2.5, 12.75579) lurk false, me (8194.188, 2.5, 13.375), wall 5.3 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8192.927, 3.82, 13.48368), aim (8192.495, 4.517026, 14.34838), met (8192.552, 4.444221, 14.28128)
    barrow_giant_spider_5 bolt try 1: hp 90.0 -> 37.8, he (8192.607, 2.5, 14.98015) lurk false, me (8192.75, 2.5, 13.125), wall 4.0 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8173.831, 3.82, 10.30549), aim (8172.759, 3.22956, 9.975141), met (8172.921, 3.342345, 10.06029)
    barrow_goblin_tribe_6 bolt try 1: hp 60.0 -> 30.7, he (8172.305, 2.5, 10.02279) lurk false, me (8174.188, 2.5, 10.125), wall 0.8 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8182.048, 3.82, 18.17332), aim (8181.718, 3.231474, 19.23982), met (8181.799, 3.339494, 19.08511)
    barrow_goblin_tribe_7 bolt try 1: hp 60.0 -> 31.0, he (8181.773, 2.5, 19.69443) lurk false, me (8181.875, 2.5, 17.8125), wall 0.8 m behind
      hero ["WINDUP", "ACTIVE", "RECOVER", "IDLE"]
      left true, on_body true, muzzle (8183.17, 3.82, 9.946084), aim (8184.238, 3.228621, 10.27647), met (8184.081, 3.338605, 10.19371)
    barrow_goblin_tribe_8 bolt try 1: hp 60.0 -> 31.0, he (8184.694, 2.5, 10.2273) lurk false, me (8182.812, 2.5, 10.125), wall 0.8 m behind
  no open side: []
  [PASS] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 37.7, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 52.6, "barrow_giant_spider_5": 52.2, "barrow_goblin_tribe_6": 29.3, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 29.0 }, 5 of them before a wall
    barrow_skeleton_1 cut try 1: hp 64.0 -> 44.6, he (8175.095, 1.5, -2.158304) lurk false, me (8175.582, 1.5, -2.946643), wall 0.4 m behind
    barrow_skeleton_2 cut try 1: hp 64.0 -> 53.8, he (8181.876, 1.5, -14.51831) lurk false, me (8181.608, 1.5, -15.51451), wall 1.3 m behind
    barrow_skeleton_3 cut try 1: hp 64.0 -> 48.9, he (8175.028, 1.5, -12.02238) lurk false, me (8175.326, 1.5, -11.03497), wall 1.0 m behind
    barrow_giant_spider_4 cut try 1: hp 90.0 -> 76.1, he (8192.404, 2.5, 12.64069) lurk false, me (8192.75, 2.5, 13.8125), wall 5.1 m behind
    barrow_giant_spider_5 cut try 1: hp 90.0 -> 75.4, he (8192.605, 2.5, 15.10013) lurk false, me (8192.625, 2.5, 13.875), wall 3.8 m behind
    barrow_goblin_tribe_6 cut try 1: hp 60.0 -> 16.9, he (8172.185, 2.5, 10.02536) lurk false, me (8173.177, 2.509382, 10.00427), wall 0.6 m behind
    barrow_goblin_tribe_7 cut try 1: hp 60.0 -> 46.1, he (8181.81, 2.5, 19.77858) lurk false, me (8181.753, 2.509443, 18.82373), wall 0.6 m behind
    barrow_goblin_tribe_8 cut try 1: hp 60.0 -> 45.4, he (8184.781, 2.5, 10.24792) lurk false, me (8183.854, 2.509462, 9.999616), wall 0.6 m behind
  no open side: []
  [PASS] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 19.4, "barrow_skeleton_2": 10.2, "barrow_skeleton_3": 15.1, "barrow_giant_spider_4": 13.9, "barrow_giant_spider_5": 14.6, "barrow_goblin_tribe_6": 43.1, "barrow_goblin_tribe_7": 13.9, "barrow_goblin_tribe_8": 14.6 }, 6 of them before a wall
SUMMARY: 6/6 PASS, 0 FAIL
```

A3: test_every_foe_hurts, EF_LOOSE=1: barrow_goblin_tribe_6 with the two lines before each, EF lines
```
  [PASS] EF1 the bolt takes health from every foe: { "bandit_skirmisher": 25.3, "bandit_cleaver": 23.9, "bandit_marksman": 28.7, "wolf_alpha": 37.8, "wolf_stalker": 37.9, "wolf_runner": 37.9 }
  [PASS] EF2 the cut takes health from every foe: { "bandit_skirmisher": 12.0, "bandit_cleaver": 16.4, "bandit_marksman": 19.5, "wolf_alpha": 17.8, "wolf_stalker": 18.8, "wolf_runner": 27.7 }
  [PASS] EF3 planted: bandit_skirmisher, given his health back, is told apart
  [PASS] EF4 down in the barrow, 8 foes
      hero ["WINDUP", "ACTIVE", "RECOVER", "HITSTUN"]
      left true, on_body true, muzzle (8173.821, 3.829428, 10.28672), aim (8172.578, 3.208966, 9.983771), met (8172.616, 3.231818, 9.998722)
    barrow_goblin_tribe_6 bolt try 1: hp 60.0 -> 30.6, he (8172.67, 2.5, 10.03242) lurk false, me (8174.321, 2.509428, 10.13363), wall 0.8 m behind
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 38.0, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 52.2, "barrow_giant_spider_5": 55.6, "barrow_goblin_tribe_6": 29.4, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 0.0 }, 4 of them before a wall UNHURT ["barrow_goblin_tribe_8"]
    barrow_giant_spider_4 cut try 4: hp 90.0 -> 68.4, he (8183.394, 2.5, 14.90432) lurk false, me (8182.174, 2.5, 14.75426), wall 0.5 m behind
    barrow_giant_spider_5 cut try 1: hp 90.0 -> 76.1, he (8183.943, 2.5, 12.28443) lurk false, me (8184.856, 2.5, 13.66091), wall 0.7 m behind
    barrow_goblin_tribe_6 cut try 1: hp 60.0 -> 45.4, he (8183.314, 2.5, 12.65175) lurk false, me (8182.45, 2.5, 11.52509), wall 0.7 m behind
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 10.2, "barrow_skeleton_2": 15.1, "barrow_skeleton_3": 19.4, "barrow_giant_spider_4": 21.6, "barrow_giant_spider_5": 13.9, "barrow_goblin_tribe_6": 14.6, "barrow_goblin_tribe_7": 0.0, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_goblin_tribe_7"]
SUMMARY: 4/6 PASS, 2 FAIL
```

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|
| A1_test_bare_foes_aim | PASS | 198 | 2.4 |  |
| A2_test_every_foe_hurts | PASS | 116 | 2.3 |  |
| A3_test_every_foe_hurts_loose | **FAIL** (exit 1) | 134 | 2.4 |  |
| B_test_bare_foes_aim | **FAIL** (exit 1) | 186 | 2.4 |  |
| test_overhaul_p6b_live_combat | PASS | 82 | 4.7 |  |
| test_projectile_aim | PASS | 4 | 0.3 |  |
| test_throwing | PASS | 74 | 2.4 |  |
| test_valley_s10_spell_wiring | PASS | 68 | 2.3 |  |
| test_yard_lessons_near | PASS | 274 | 2.4 |  |

```
A3_test_every_foe_hurts_loose
  [FAIL] EF4 the bolt takes health from the barrow's foes: { "barrow_skeleton_1": 37.7, "barrow_skeleton_2": 38.0, "barrow_skeleton_3": 37.7, "barrow_giant_spider_4": 52.2, "barrow_giant_spider_5": 55.6, "barrow_goblin_tribe_6": 29.4, "barrow_goblin_tribe_7": 29.0, "barrow_goblin_tribe_8": 0.0 }, 4 of them before a wall UNHURT ["barrow_goblin_tribe_8"]
  [FAIL] EF5 the cut takes health from the barrow's foes: { "barrow_skeleton_1": 10.2, "barrow_skeleton_2": 15.1, "barrow_skeleton_3": 19.4, "barrow_giant_spider_4": 21.6, "barrow_giant_spider_5": 13.9, "barrow_goblin_tribe_6": 14.6, "barrow_goblin_tribe_7": 0.0, "barrow_goblin_tribe_8": 13.9 }, 6 of them before a wall UNHURT ["barrow_goblin_tribe_7"]
B_test_bare_foes_aim
  [FAIL] BF1 tp, spell, assist on: one step before a wall he is hurt: { "1 m": false, "2 m": true, "4 m": true }
  [FAIL] BF1 tp, spell, assist off: one step before a wall he is hurt: { "1 m": false, "2 m": true, "4 m": true }
```
