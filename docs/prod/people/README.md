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

## Round four (2026-12-21), ready-for-main sheets

Sheets to judge: `frames/creator_faces_noon.png`, `_dusk.png`, `_inn.png`, `trades.png`, `cloaks.png`, `pregens.png`.

- **Hair is combed.** `FigureOps.HAIR` (sculptor pattern) paints strands that leave the whorl or the knot and run the way the
  hair is combed, each ending in a point. Hair takes the light of the head it lies on, not of each lock: that was the blotches.
- **Elder:** the horseshoe and the beard are one piece in one stuff, from the temples round the back and into the beard.
- **Smith:** the trades sheet passed the pose time as the person's role, so everybody on it was a commoner. It now asks
  for people as the valley does. The smith's bracers are gone: they kept his sleeves long under the apron.
- **Hands:** they always had the face's own ramp (measured on all eight people of the old sheet). They read as gloves because a
  bowed or hatted face was in shade and the hand's back open to the sun. Bare hands are now a step browner than the face;
  nails follow the skin.
- **Sleeves:** both were the same cloth; the raised one was in blue shade. Pale cloth keeps some warmth in shade
  (`rig_voxel.gdshader`).
- **Outrider's shut eyes** were a blink. `heads.gd`, `trade_sheet.gd` and the ready-made capture wait for open eyes.
- **Tools** are cut at 1/64 m (`voxel_m` in `tools/ai_props`): hoe blade 19 x 13 cm, hammer head 6 x 14 cm with its peen, scythe
  blade 72 cm and curved, ledger a thin open book.
- **Hoe pose:** the arms had come out of the shoulders. Elbows hang, the left hand closes on the haft (`grip_l` behind the
  fist), a trade's shoulder may roll 3.2 cm at most.
- **Hero hands** (`test_figure_sculpt`): the check was wrong, not the hands. It read the sculptor's grip bone, which has been
  empty for everybody since HandMesh; the message only had room for the first three heroes. It reads the drawn hand now,
  with an open hand and a missing hand planted.
- **Profiles:** brow, nose and chin stand further out, with a dip under the lip and a throat under the chin.
- Also found and fixed: the shirt showing over a mail collar from behind, the cloak's lining coming through its back in dark
  scraps, a scrap of fletching hanging in the air beside a hunter's head.
- **Quick looks:** `tools/face_board.gd` (any bone, headless `dump=`), `trade_sheet.gd only=cloaks`,
  `capture_heroes.gd only=pregens`.

## Where I stopped (keep current)

- **Branch:** `claude/prod-people`, with `trial/stage3` merged; it merges without conflict into `trial/stage3` and `claude/prod-weapons` (33381b09).
- **Round four is done**; the sheets above are for the lead to judge.
- `realm_figure` was rebuilt for Windows, debug and release, from the source on this branch.

## Gates

Round four, run on the code of 572bc6c3 unless marked. Every run ended with no script errors.

| gate | result |
|---|---|
| `test_cover.gd -- all` (179 people, every pose) | 891 / 0; worst collar gap 18.8 mm (the rule is 20.5) |
| `test_cover.gd` default | 876 / 0 |
| test_figure_sculpt | 16 / 0 |
| test_body_rules (now with hand and sleeve colours, and shoulders in the trades) | 2528 / 0 |
| test_headgear | 557 / 0 |
| test_figures | 95 / 0 |
| test_hero_look, test_character_creator, test_creator_pregens (before the last collar and chin change) | pass, 31 / 31, 11 / 11 |
| test_valley_life (before the last collar and chin change) | 17 / 0 |
| `tools/ai_props` pytest | 333 / 0 |
| test_hand_grip (before the last collar and chin change) | **777 checks, 32 failed**: every one a wrist angle in a weapon swing. Those poses are the weapons lane's |

## Frames

| file | what |
|---|---|
| `creator_faces_noon.png`, `_dusk.png`, `_inn.png` | round four: the eight creator presets, front, three-quarter, side and back, in three lights |
| `trades.png` | round four: two smiths, hoe raised and biting, two clerks, hoe and scythe carried; 2.2 m and 5 m, three headings |
| `cloaks.png` | round four: hood and mantle, coat, cloak, plaid, fur cloak; front, three-quarter, back |
| `pregens.png` | round four: the six ready-made characters in the creator's own preview, front, back, face and profile |
| `work.png` | baker at work, smith, hoe, ledger and shoulder carry, four headings |
| `ride_death.png` | the baker's bent elbow in a thrust, a rider from behind at halt and gallop, death_a |
| `01_`, `02_`, `03_`, `leather.png` | turnarounds, the square at talking distance, leather under a low sun |

## Not done

- **No Linux build** of `gdx_figure`; without one people fall back to the coarse parts.
- **Shadow edges on a bare forearm** held level under a high sun: a row of small hard notches (Wendel, hoe raised, at 2 m). The
  arm's mesh and paint are clean; it is the shadow map on a grazing plane.
