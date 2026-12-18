# People

Lane `claude/prod-people`. Everybody in the game, from the hero to the villagers, has a body and a face of their own, cut in
flat planes like Bramble and the village. Sheet: `concept.png`. Rules: `docs/STYLE_RULES.md` section 15.

## What changed

1. **Faces.** Bone (jaw, brow, nose, cheek), age, hair and eyes tell people apart; named people have faces written down in
   `game/people/data/named_faces.json`. Two or three clean tones, closed lips at rest, warm skin in blue shade.
2. **Bodies** (`game/rig/rig_physique.gd`). 6 to 6.5 heads, legs about 47 % of the height, fingertips at mid-thigh, left and
   right the same numbers, children by their own table. Bone names, parents and axes are as they were.
3. **Clothes.** Collars lie on the neck; sleeves run out of the shoulder; tunics have a yoke, side panels or a placket.
   Belts, buckles, beads, buttons and badges grow from the cloth under them.
4. **Hair** in flat locks with a parting. Beards, kerchiefs, hats and helmets sit on the skull.
5. **Hands** close on what they hold. First person shows the hero's own hands and sleeves; an empty left hand hangs open.
6. **Inn regulars** have their own looks and sit with their arms down (they were posed as if falling).
7. **The watch** carry the armoury's ash spear instead of a pole thicker than a fist.
8. **Riding**: the legs were solved again for the new thigh and shin.

Old saves, creator choices and descriptions work unchanged. `FigureModel.enabled = false` brings the old parts back.

## The extension (`gdx_figure/`)

A body is about a hundred shapes cut into a grid of 1/64 m, which GDScript cannot do while a village walks in: the C++
sculptor takes about 0.1 s a person on a worker thread. Build, in Linux or WSL: `bash gdx_figure/build.sh windows` (or
`linux`), with `GODOT_CPP` at a godot-cpp checkout. Both Windows builds, debug and release, are committed in `game/bin/`. No
Linux build has been made or tried yet; without one, people fall back to the old coarse parts and the game and its tests
still run.

## Cost

Measured with `rig/figure/tools/bench_figures.gd` (50 villagers through `CrowdRigFactory`, Windows release build, 2026-12-18):

| | sculpted (`REALM_FIGURES=1`) | old parts |
|---|---|---|
| worker thread, per person | 94.8 ms | 9.7 ms |
| main thread, per person | 2.58 ms (worst 4.67) | 3.75 ms (worst 7.02) |
| 50 people ready after | 4.75 s | 0.50 s |
| vertices per person | 31 515 | 7 189 |

One mesh, one material and one draw per person; 15 body bones plus 16 for the face and hands. Residents more than 25 m
away pose only hips, torso and legs (`VoxelRig.set_pose_at`, 8 of 15 bones); what that saves in physics is not measured.

## Gates

Run on `claude/prod-people` after merging `claude/overhaul-integration` at abe8c832. Every test ended with rc 0 and no
script errors.

| gate | result |
|---|---|
| `rig/figure/tests/test_cover.gd -- all` (179 people, 612 poses with the trade loops) | 942 passed, 0 failed |
| `test_cover.gd` default (185 people with the settlement's strangers, 563 poses) | 908 passed, 0 failed |
| planted faults in test_cover (neck, nape, shoulder, armpit, wrist, waist, hip, collar) | all caught |
| test_body_rules | 2327 / 0 |
| test_headgear | 557 / 0 |
| test_hero_look | 301 / 301 |
| test_windup_pose_face | 98 / 0 |
| test_resident_schedules, test_valley_life | 13 / 0, 17 / 0 |
| test_figure_sculpt, test_figures, test_rig, test_weapon_fit, test_shoulder_attach, test_swing_contact, test_arm_clear, test_bow_draw_pose, test_enemy_telegraph, test_npc_kits, test_anim_events, test_viewmodel_coverage | pass |

Worst collar gap 6.3 mm; worst skin showing over a rim 3.1 mm; no skin through cloth in any blow, fall or death.

## Frames

| file | what |
|---|---|
| `creator_faces_noon.png`, `_dusk.png`, `_inn.png` | the eight creator presets, front, three-quarter and side, in three lights |
| `trades.png` | smith, hoe, clerk and the shoulder carry, 2 m and 5 m, three headings |
| `work.png` | baker at work, smith, hoe, ledger and shoulder carry, four headings |
| `ride_death.png` | the baker's bent elbow in a thrust, a rider from behind at halt and gallop, death_a |
| `cloaks_front.png`, `cloaks_back.png` | six cloaks and mantles and a knight's plate, front and back (taken before the belt went under the cloak: the belt drawn on the cloaks' backs is gone since 694e3e8f) |
| `cloaks_belt_under.png` | two of them again after that fix: the belt in front, the cloak's back clear |
| `heads_noon.png`, `heads_dusk.png`, `heads_inn.png` | 33 heads, 8 headings and 3 pitches |
| `01_`, `02_`, `03_`, `leather.png` | turnarounds, the square at talking distance, leather under a low sun |

## Not done

- **Collars test_cover cannot measure (they count as failures until it can).** It gives up where something lies over the
  collar: a mantle (11 people), hood (10), cloak (10), plaid (7), fur cloak (1), plate (1), gear carried behind the neck
  (12), the head's own bone over the rim (21). It also gives up where no cloth is beside the neck above its joint (33)
  or where skin and cloth never meet (3), and for one soldier with no bare neck or cuff.
- **Faces in profile** have a brow ledge, a dip at the root of the nose and a chin, but they are still shallow next to a
  drawn face. The veteran's grey crop is warm now but still a cap of one tone.
- **Props held in the trades** belong to the AI lane: the ledger is a closed block, the scythe blade is thin and the
  smith's hammer is large for the hand.
- **The smith's left hand** steadies the work only in the strike; while the hammer is up it hangs low and forward.
- **Grey hair at dusk** still turns slate on its shaded side (the veteran), because the sky light is blue; at noon and by
  the fire it reads warm.
- **No Linux build** of `gdx_figure`.
