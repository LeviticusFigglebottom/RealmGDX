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

## Round two (2026-12-18), what changed

- **Hair masses** (`figure_head.gd`, `_masses` and `_band`):
  - tones in bands along the strands;
  - a darker nape and part, a lit crown;
  - hair is MATTE, with a warm wrap light in `rig_voxel.gdshader` and a faint bounce for grey and white hair.
- **Elder** (bald with a beard):
  - the scalp is in the skin's tone;
  - sideburn locks join the horseshoe to the beard;
  - the beard's cheek line is lower (all beards).
- **Moustache**: rooted under the nose, proud of the lip, a darker underside.
- **Smith**: the left hand stays on the anvil through the stroke (`resident_poses.gd`, AI-lane file, noted in `requests/people.md`).
- **Hoe and shoulder carry**: the grip axis is reversed for the weapons lane's `down` fit. The ledger lies along the forearm (`ai_props.gd`).
- **Kneel and crouch_fire** drop the animator's planted stance. That fixes canopy_kin's bare feet through the hems, a regression from the merge.
- **Cloak, mantle, plaid, fur and hood collars** are pulled to the neck. The belt goes under the cloak.
- **test_cover** measures every collar kind, as open air beside the neck. Hair is not counted as neck. A wholly covered neck is proven with a planted nape lump.

## Where I stopped (keep current)

- **Branch:** `claude/prod-people` at f9fb5ca3 or later, pushed. Integration 6453f306 is merged.
- **Round three done:**
  - The seven wide collars are closed: rolled hood ends sit beside the neck; the mantle top is drawn in.
  - test_cover no longer counts the air across a hood's face opening (to chin or hair) as a collar gap.
  - A hood drawn round the throat counts as its own collar.
  - Light hair and beards on dark skin are toned to silver.
  - The beard goes to stubble up the cheek on dark skin.
  - A veil under a metal cap is linen.
- **Queued behind other lanes' window locks when last checked:**
  - the trade sheet, into `.userdata/trade3/trades.png`;
  - faces in three lights, by the scratchpad script `faces.sh`, into `.userdata/h/fa|fb|fc`.
  - Make the sheets with `facesheet.py`, judge them, then copy them into `frames/`.
- **test_cover default: 876 passed, 0 failed.**
  - Every collar is measured; the worst collar gap is 18.8 mm.
  - Planted wide collars are caught on every kind: flat, mantle, plate, hood, carried gear, plaid, cloak and fur cloak.
  - The fur-cloak cause: the plant measured the neck's width as the outermost head cell. Long hair hanging round the neck put the ring 2.95 out, past where a collar is looked for. The fur roll is now also hollow where the neck is.
- **test_cover all (every pose, 179 people): 891 passed, 0 failed.**
- **Trade sheet:** rendered on the merged tree and copied to `frames/trades.png`.
  - The props still wrong are written to `requests/weapons.md`: the hoe blade is as big as a torso; the hammer head is as big as a forearm.
  - The ledger, the shoulder carries and the hoe grips read right.
  - The smith's left hand sits palm-down at anvil height, but with no anvil in the sheet it read as hanging. `trade_sheet.gd` now puts an anvil and hot work under that hand.
- **Queued (window locks, behind the perf lane's measurements):**
  - the trade sheet with the anvil, into `.userdata/trade4`;
  - the faces, by the scratchpad script `faces.sh`, into `.userdata/h/fa|fb|fc`.
- **Open:**
  1. When `.userdata/trade4/trades.png` appears, judge the smith's left hand on the anvil. If it is right, copy it over `frames/trades.png`.
  2. When the faces appear, run `facesheet.py` (scratchpad) to make the three sheets, judge the elder (silver beard, stubble at the cheek), copy the sheets to `frames/creator_faces_*.png`, and delete the raw frames.
- **Raw frames:** the old ones in `.userdata/h` and `.userdata/p3` are deleted. The scratch worktree `pre` is removed.

## Gates

Round two, run on `claude/prod-people` after merging integration at 4881c47a. Every test ended with no script errors.

| gate | result |
|---|---|
| `test_cover.gd` default (people, strangers, planted faults) | 867 passed, 10 failed (below) |
| `test_cover.gd -- all pose=stand` (179 people) | 885 passed, 7 failed (the same seven collars) |
| `test_cover.gd -- all who=canopy_kin` (all poses, after the kneel fix) | 33 / 0 |
| planted wide collars: flat collar, mantle, plate, hood, carried gear, plaid, cloak | all caught (22 to 97 mm) |
| planted wide collar under a fur cloak | **not caught: the neck reads as unmeasured** |
| planted skin through a wholly covered neck | caught |
| test_body_rules | 1969 / 0 |
| test_headgear | 557 / 0 |
| test_hero_look | 301 / 301 |
| test_figures | 95 / 0 |
| test_valley_life, test_resident_schedules | 17 / 0, 13 / 0 |
| test_figure_sculpt | 13 / 1: hero drover, wayfarer and veteran "hand does not close round the grip". The hands are HandMesh's since the merge; the same with the people lane's elbow cap removed |

Not rerun this round (nothing of theirs changed here): test_windup_pose_face, test_shoulder_attach, test_soles,
test_relaxed_no_cost. test_arm_clear (12 failed), test_weapon_fit (10 failed) and test_hand_grip (41 failed) fail on
the merged tree with or without the people lane's elbow cap: written to `requests/weapons.md`.

**Collars measured but too wide (real, not fixed):** kit traveller 22 mm, hero masc lean short 38, hero masc heavy
average 28, hero fem average short 38, hero fem broad tall 25, garren_pike 25 (hood), edyth_barrow 34 (hood). All are
open air beside the neck at 0.15 to 0.75 above its joint. On the heroes it is the green shoulder cowl, which stands
off at the front; from behind it lies close (`frames/cloaks_*`).

## Frames

| file | what |
|---|---|
| `creator_faces_noon.png`, `_dusk.png`, `_inn.png` | the eight creator presets, front, three-quarter and side, in three lights |
| `trades.png` | smith, hoe, clerk and the shoulder carry, 2 m and 5 m, three headings |
| `work.png` | baker at work, smith, hoe, ledger and shoulder carry, four headings |
| `ride_death.png` | the baker's bent elbow in a thrust, a rider from behind at halt and gallop, death_a |
| `cloaks_front.png`, `cloaks_back.png` | six cloaks and mantles and a knight's plate, front and back (taken before the belt went under the cloak: the belt drawn on the cloaks' backs is gone since 694e3e8f) |
| `cloaks_r2_upper.png` | round two: four cloaks, front (top) and back (bottom), shoulders and neck, after the belt fix and the collars pulled in |
| `cloaks_belt_under.png` | two of them again after that fix: the belt in front, the cloak's back clear |
| `heads_noon.png`, `heads_dusk.png`, `heads_inn.png` | 33 heads, 8 headings and 3 pitches |
| `01_`, `02_`, `03_`, `leather.png` | turnarounds, the square at talking distance, leather under a low sun |

## Not done

- **The fur-cloak collar check.** It is still unmeasured. Every fur-cloak wearer is a fjordfolk woman with long hair. The
  probe reads her neck as one surface out to 1.3 units on the head bone, wider than the planted ring, so the ring is never
  "beside" it. The cause is not found yet. Unmeasured counts as failed: the check fails.
- **The elder** has an ebony skin tone, chosen by the preset, and a long white beard. The scalp is now in the skin's own
  tone, and sideburns join the horseshoe to the beard. The beard's cheek line is lower. Read small, though, the face is
  still a dark band between white brows and a white beard. The next step would be a lighter, greyer beard tone for dark
  skin, or a beard that thins at the cheek.
- **The veteran's crop** is banded (crown light, nape dark) and warm by the fire, but at dusk its shaded side is grey,
  not slate.
- **The smith's hammer head** is still forearm-sized (`requests/weapons.md`).
- **No Linux build** of `gdx_figure`.
