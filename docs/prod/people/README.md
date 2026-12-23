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

**Round five** against its starting point (0977ea4b), same PC, runs taken in turn while other lanes were working (so read the
means, not one run):

| | before | after |
|---|---|---|
| worker thread, per person | 125 to 184 ms, mean 148 | 148 to 268 ms, mean 184 |
| main thread, per person | 4.4 to 9.8 ms | 4.6 to 8.1 ms |
| vertices per person (everybody) | 31 935 | 34 899 |
| near level, 1/64 m, 8 callings | 102 528 | 101 073 |
| living, per person per frame, far | not measured | skin 49 to 54 us |
| living, near: face, hair, skirt, skin | not measured | 79 to 183 us |

One mesh, one material and one draw per person; 15 body bones plus 16 for the face and hands. Residents more than 25 m
away pose only hips, torso and legs (`VoxelRig.set_pose_at`, 8 of 15 bones); what that saves in physics is not measured.

## Round six (2026-12-22): a crowd that costs little, faces that answer the words

- **The bones are set in the library** (`gdx_figure/src/figure_bones.cpp`, class FigureBones): `set_pose`, the walk's and the
  stance's legs, the skin's bones, the parts of the hands that show, face, skirt and sway. The script's own sums stay (a game
  without the library) and `test_figure_bones.gd` holds the two together: the same to a hundredth of a millimetre.
- **Gliding** (`VoxelRig.glide`): somebody a few steps off is posed 16 to 20 times a second and drawn on his way from pose to pose
  in every frame. Nobody who carries a thing: things hang on the bones themselves.
- **Overlooked** (`CrowdRig._nobody_sees`): behind every camera and without a shadow a person is neither drawn on nor posed but
  2.5 times a second.
- **The sculptor** works out which way a cell faces once, at the end, and does not ask the air: the same people to the last bit.
- **Faces answer the words.** The dialogue service says how each line is meant (`feel`), and in every scene the speaker's face
  plays the lines in turn (`ResidentTalk.play_lines`). Who lies (Odile, asked about Harl) smiles with the mouth only and looks away.
  The talk's lens is a third closer and stays for the last words.
- Fixed: the straight line across a shaven face (a second beard shadow, not the stubble as round five had it), the dark slits in
  aprons at the tunic's hem, flat hands in folded and clasped arms, the shawl over a rolled sleeve.
- `test_talk_face_hamlet` H1: a resident who walks without a body gets it at once when somebody speaks to him, and is not thrown
  aside by another who stands in him (`hamlet_shadow_casters.gd`, `wake`, `let_go`).

**Cost.** Forty people in a made-up square (`bench_crowd.gd`, headless, other lanes working): 10.5 and 12.6 ms a frame before, 2.2 ms
with the library, 2.6 ms (slowest tenth 4.1) since a gliding walker's feet are also set down in every frame. The aim was 3 ms. In the real square (15 people
drawn, the perf lane's tool) `set_pose` went from 48 to 12.5 us a person and the bodies' own step from 43 to 16 us; the residents'
share from 2.0 to between 0.9 and 1.3 ms. The frame as a whole did not get measurably shorter: people are not what makes a square slow.

**Building a person**, old and new library in turn, three pairs: 177 / 202, 198 / 152, 176 / 141 ms, the sculpting alone 78 to 86 against 51 to 75; the
people are the same to the last bit. Fifty at once against trial f9418cd2: 121 and 147 ms on the worker before, 129 and 128 now (no gain to be seen);
on the main thread 3.8 and 4.3 ms a person before, 0.6 and 0.9 now, with one person at 16 ms in one of the two runs, not explained.

**A trap.** The first version of gliding let the feet slide at up to 1.7 times the body's speed. `test_walk_smooth` caught it (29 failed).
The gait now sets the feet from the hips as they are drawn, in every frame, and the motion probe reads the bones as drawn: 286 / 0.

**Tools:** `bench_build.gd` (a sum over all results shows whether the sculptor still makes the same people), `bench_crowd.gd`,
`talk_moods.gd` (real talks in the real scenes), `tools/people/garb.py` (writes `garb.json`), `tools/people/ras.cpp` (draws what
`face_dump.gd` dumps, without a window).

## Round seven (2026-12-22): people do what their lines say

- **Gestures** (`game/ai/said_gestures.gd`, habits in `IdleManners.SAID`). A line such as `*takes a swig from a flask*` is acted
  by whoever says it, for as long as the talk's panel shows it. Whittling, flask, cards, candle and food come into the hands as
  things (`knife_small`, `carving`, `flask`, `cards`, `candle`, `morsel` in `tools/ai_props`); counting, fidgeting, a hand in the
  pocket, glances, a shudder, hair, the oath's cord, sniffing, spitting and leaning in are done with the body alone. What is only
  heard (humming, a hiccup) leaves the body as it is; what is too small to see, or needs something that is not there (a trough, a puddle),
  makes him stand quietly, without a habit of his own in between.
- **Nobody does it over his work.** With a tool in the hand, or sitting, the gesture is left out of the line, or another
  of his own lines is taken (`ResidentTalk._own_tic`).
- **The inn.** The log's sentences ("Mags whittles at a stick of pine.") are written when Mags does it (`SaidGestures.TELLS`,
  `InnBubble._do_tells`); a sentence waits up to 25 s for her hands and is dropped after that.
- Whoever writes a new `*gesture*` or a new `tell` gives it a row in the table: `dialogue/tests/test_said_gestures.gd` fails without one.
- **Worn tools** lie on the back or hang at the belt from a strap, against the cloth as it was sculpted
  (`FigureSculpt._lay_tool`), and come off while such a tool is in the hand (`AiProps.TAKES_OFF`).
- **Work clothes.** `trades` in `tools/people/garb.py` (exported to `people/data/garb.json`) gives the tunic of a working person
  of common means by trade: undyed, bark, slate, moss, ochre, russet. Rose is for the well-off. Sheet: `people_sheet.gd only=twenty`.
- **Nobody drinks or eats round a pipe or a straw** (`SaidGestures.teeth_full`): the line waits, or another is taken.
- **An arm raised to the head goes up in front.** Lifted out to the side and up, the sculpted arm comes off its shoulder;
  SG7 of `test_said_gestures` holds every habit to it.
- **The hoe.** A fist holds a haft square to its forearm, so the haft leans across the body, the elbows stand out, and the blade
  sits a quarter round from the wrist (`AiProps.FIT` `roll`). A pose may say where the forward hand's elbow goes (`grip_pole`).
  `test_worn_tools` WT3 measures wrists, forearms and the bite on six bodies.
- **A strap ends under the belt** (`FigureBody.band`, `to_belt`), or at a ring where there is no belt.
- **A square with five callings in it:** `settlement_photos.gd ranks=1 folk=...`; it looks from the side on which they are least hidden.

## Round eight (2026-12-22): sitting down to a table, and silence in danger

- **Seats and tables** have the heights of SCALE.md: seat 7 voxels, board 12 (`DungeonKit.SEAT_H`, `TABLE_H`). Whoever sits is let down
  by his own legs' length (`RigAnimator`, the sit pose), so the hips lie on the seat and the soles on the floor, long legs or short.
- **What stands on a table** is drawn at its true size: tankards, loaves, cheeses, plates, stew, dice, coins (`tools/ai_props/aip_things.py`,
  `table_things`). `DungeonKit.lay` lists it in the builder's `anchors.laid`; the scene makes one `TableThings` of the list. A host without that
  list gets the old whole voxels. A thing falls when the table under it is gone. It is only looks: nothing of it is saved.
- **A resting hand lies somewhere** (`HandRests`): on the thigh, on the table's edge, or round the tankard. The tankard he lifts is the one from the
  table, gone while he holds it and back where it stood.
- **`Trouble`** is told of a fire (heard 45 m), a fight (22 m) and a corpse (11 m). Near one, ordinary talk, sayings and habits stop, and people
  stand and look that way. Whoever makes a new danger calls `Trouble.tell(kind, key, at, secs)`, and `over` when it ends.
- **A save remembers only the player's own place** in the inn. Whoever saved where a bench or table stands now is put on top of it
  (`InnEvening._out_of_furniture`).
- Tests: `test_seats` (ST0 to ST9), `test_trouble` (TR0 to TR6), `test_m2_fixes` part `wake`.

## Round five (2026-12-21): faces that move, bodies of their own, ten peoples

Sheets: `frames/faces.png`, `moods.png`, `speech.png`, `bodies.png`, `cultures.png`, `crowd.png`, `walk.png`
(`rig/figure/tools/people_sheet.gd`; for finding a shape without a window: `face_dump.gd`).

- **A face is a rig, not plates** (`face_mesh.gd`, `face_play.gd`). Eyeballs with irises that turn, upper and lower lids, brows,
  two lips with teeth and tongue between them, on the first twelve extra bones. The jaw, chin and beard go down with the lower
  lip. Twenty moods as sets of channels that flow into one another; speech, blinks, glances at whoever speaks, at the player
  who stands before them, and small wandering looks. `FacePlay.mood_of(text, feeling)` picks the mood of a line.
- **31 whole faces** (`figure_faces.gd`: 14 men, 12 women, 5 children) in some 45 numbers, bent by the look's own words, age, sex
  and weight, plus a little of everything by seed; kin mostly share a face. On top: moles, freckles, pocks, a broken nose,
  gaps in the teeth, age spots, weather, beard shadow. Nobody frowns at rest; each has one of eight resting tempers.
- **Round heads.** The sculptor cuts the head bone as true curves with melted joins and light eased across a cell
  (`FigureSculptor.set_round`); metal keeps its planes. Hair is full tapering strands instead of slabs.
- **What hangs moves** (`VoxelRig._sway_step`): long hair, tails, plaits, veils, beards and cloaks hang from a swaying bone, near
  a camera only.
- **A skirt is one cloth** (`gdx_figure/src/figure_cloth.cpp`, `FigureBody.skirt`). Gowns, robes, kilts, coats, aprons and tunic
  hems are carved on a bone of their own (`skirt`, in the hips' space), no longer half on each thigh, and hung on eight panels
  with a bend at the knee. The legs push the panels from inside, the cloth between two legs is stretched from one to the other,
  and what is let go swings back; a lap is gathered in to the knees. It runs for everybody with a skirt at any distance, in C++.
  Gate: `test_skirts.gd` (closed all round in walk, run and seat; no leg outside it; a skirt that does not move is caught).
- **Bodies** (`RigPhysique.own`): height, shoulders, girth, weight and bearing by seed, people, calling and age.
- **Idle manners** (`game/ai/idle_manners.gd`): 21 habits (folded arms, hands on hips, a purse weighed, a sore back, begging,
  prayer, a hand over the eyes), by calling and person.
- **Dress** (`figure_garb.gd`, `people/data/garb.json`): cut, weave, trims, jewellery and about 60 hats for the ten peoples, by
  poor / common / wealthy / noble and by ruler / priest / guard / merchant; beggars in rags with their people's hat.
- **Human foes** are the monsters lane's (`person_foe.gd`); the split and what this round gives them are in the creatures notes.
- **Left from round four, done:** notches on a level forearm (`rig_voxel.gdshader`), canary hair at noon, a Linux build of
  `gdx_figure` (`build.sh linux template_debug` works; the .so is not committed, as before).

Decisions: a guard of another people wears that people's arms, the valley's own watch keeps its livery. A coat's pattern stops at
the sleeves. A named person's clothes follow the people's cut, the face stays as written. `test_cover`: straps of an apron or an
apron dress, and collars broad on purpose (ruff, toga, fur), are not held to the collar rule; the collar under them is.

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

- **Branch:** `claude/prod-people`, with `trial/s4b` (f9418cd2) merged. Round five is in the trial; round six is offered.
- `realm_figure` was rebuilt for Windows, debug and release, from the source on this branch.

## Gates

**A worker never asks the renderer anything (22 December).** `test_person_foe` hung in every run once a foe's body brought its two coarse part
meshes from the worker (round six): a scaled part mesh is read back (`surface_get_arrays`), only the main thread answers that, and the main thread
was waiting for the worker. Now the worker brings the two boxes, the first-person arms work from arrays, and a foe let go in mid-cut is let go:
the wait is at the end of the game only (`FigureModel.settle_at_the_end`). Gates: `test_worker_readback.gd` (a main thread that stands still on
purpose; each kind of body job must end all the same), PF3b to PF3d of `test_person_foe`, and `READS BACK` in `tools/op_lint`.

Round six, on the last code (3 lines of script later: cover, figures, figure_sculpt and body_rules run again): `test_cover` 1113 / 0,
figure_bones 56 / 0, skirts 27 / 0, figures 95 / 0, body_rules 3368 / 0, figure_sculpt 21 / 0, soles 136 / 0, shoulder_attach 302 / 0, arm_clear 604 / 0,
talk_face hamlet 14 / 0 and valley 15 / 0, feelings 6 / 0, creator_pregens 11 / 11. On 1173bab0 or the same code before its commit: `test_cover -- all`
1165 / 0, headgear 557 / 0, walk_smooth 286 / 0, test_rig 174 / 0, hero_look 301, character_creator 31, valley_life 17, schedules 13,
settlement_actors 36, settlement_people 19, hamlet_resident_lod 20, dialogue coverage 3, census hamlet, inn, valley 18, 11, 17: none failed. swing_contact
30, weapon_fit 787 and npc_kits 8 / 0 ran while the last library was being put in place. **Always run `test_cover`
both ways**: without an argument it adds twelve made-up strangers that `all` leaves out, and one of them was red after round five.

Round five, on the merge with trial/s4b d6028e77 (6831dc50). Every run ended with no script errors.

| gate | result |
|---|---|
| `test_cover.gd -- all` (245 people, every pose, half-way poses, work loops) | 1165 / 0 |
| `test_skirts.gd` (new) | 27 / 0 |
| test_headgear, test_body_rules | 557 / 0, 3368 / 0 |
| test_figure_sculpt, test_figures | 21 / 0, 95 / 0 |
| test_shoulder_attach, test_arm_clear, test_soles, test_npc_kits | 302 / 0, 604 / 0, 136 / 0, 8 / 0 |
| test_hero_look, test_character_creator, test_creator_pregens | 301 / 301, 31 / 31, 11 / 11 |
| test_valley_life, test_resident_schedules | 17 / 0, 13 / 0 |
| test_person_foe, test_culture_order | 8 / 0, 10 / 0 |
| talk_face valley | 15 / 0 |
| talk_face hamlet | 14 / 0 in three runs of four; once a resident took 20 frames and 31 cm to stop (H1), cause not found |
| census hamlet, inn, valley | 18 / 0, 11 / 0, 17 / 0 |

## Frames

| file | what |
|---|---|
| `worn.jpg`, `hoe.jpg`, `said.jpg`, `twenty.jpg` | round seven: worn tools, the stroke of the hoe, gestures, twenty hearthfolk (`trade_sheet.gd`, `people_sheet.gd`) |
| `square_fjordfolk.jpg`, `square_wellfolk.jpg`, `square_steppe.jpg` | round seven: beggar, soldier, ruler, priest and merchant at 10 m in the real game |
| `talk_inn.jpg`, `talk_valley.jpg` | round six: real talks in the real scenes, the faces answering the words |
| `shawl.png` | round six: the clanfolk miner in her shawl, arms down and wound up to strike |
| `faces.png` | round five: all 31 faces, front and three-quarter, 2.5 m |
| `moods.png`, `speech.png` | round five: six people through fourteen moods; two people talking and glancing |
| `bodies.png` | round five: forty people of every calling side by side, idling |
| `cultures.png` | round five: ten peoples: poor, common, rich, ruler (man and woman), priest, soldier, merchant, beggar |
| `crowd.png` | round five: a market of the hearthfolk, the wellfolk and the hedgefolk |
| `foes_offline.png` | round five: the 41 human foes of people.json on these figures, offline renderer, without weapons |
| `walk.png` | round five: cloak, gowns, apron and long hair in a walk and a turn |
| `creator_faces_noon.png`, `_dusk.png`, `_inn.png` | round four: the eight creator presets, front, three-quarter, side and back, in three lights |
| `trades.png` | round six: two smiths, hoe raised and biting, two clerks, hoe and scythe carried; 2.2 m and 5 m, three headings |
| `cloaks.png` | round four: hood and mantle, coat, cloak, plaid, fur cloak; front, three-quarter, back |
| `pregens.png` | round four: the six ready-made characters in the creator's own preview, front, back, face and profile |
| `work.png` | baker at work, smith, hoe, ledger and shoulder carry, four headings |
| `ride_death.png` | the baker's bent elbow in a thrust, a rider from behind at halt and gallop, death_a |
| `01_`, `02_`, `03_`, `leather.png` | turnarounds, the square at talking distance, leather under a low sun |

## Not done

- Generated towns cast households and trades only: a ruler, priest, soldier or beggar of their own is not among them yet.
- Peoples meet in one valley as single persons too: a guard of another people keeps that people's arms.
- The Linux library of `gdx_figure` builds (`build.sh linux template_debug`) but is not committed.
- Toes come up to the shin in `sneak` (the pose is the motion lane's); bare legs therefore wear no calf straps.
