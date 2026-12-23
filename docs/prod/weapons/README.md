# Weapons lane (claude/prod-weapons)

## The convention: how every held thing is built and held

Code: the header of `game/rig/gear/voxel_gear.gd`. Nothing else may turn a weapon: no pose, scene or animation adds a rotation to an item.

**Item space** (every weapon, shield, bow, staff and quiver that `VoxelGear` builds):

| Axis | Weapon | Shield | Bow | Staff |
|---|---|---|---|---|
| origin | the middle of the rear hand's grip | strap point on the back (buckler: the grip bar) | the grip | the grip |
| +Y | pommel to tip | top edge | upper limb | head |
| +Z | leading edge | outward face | where it shoots; the string is on -Z | front |
| +X = Y x Z | flat of the blade | across | thickness | |

A loose arrow flies along +Z, like the bow that shoots it. Markers (`Base`, `Tip`, `GripL`, `ShieldCenter`, `StringNock`) are in item space: `GripL` is on +Y.

**Socket frames** (set once on the socket nodes by `VoxelRig` and `ViewModel`, so an item is added with no rotation):

| Socket | Item +Y goes to | Item +Z goes to |
|---|---|---|
| `weapon_r`, `weapon_l` (`GRIP_FRAME`) | hand bone +z, the thumb side | hand bone -y, out over the knuckles |
| `shield_l` (`FOREARM_FRAME`) | forearm bone +z, the thumb side | forearm bone +x, away from the body |

The palm frame follows: a fist at the socket closes round the item's Y axis, knuckles toward +Z, thumb toward +Y.
A buckler in the left fist therefore faces what the fist punches at, not the fighter's side.

**Scale.** The forms are drawn at life size and exported 1.12 times larger (`scale` in `data/combat/voxel_gear_forms.json`).

## Stage four, round six (2026-12-22)

- **Fighting from the saddle** is `SaddleFight` (`game/mounts/saddle_fight.gd`), one per rider who may fight, set on `RigActor.saddle` by whoever holds the
  rules (`ValleySaddle`: the war saddle, the stamina, what a charge is worth). Without it a rider only rides.
  - Cuts are the body's own blows: same press, same clock, same strike host, so the damage falls when the steel is in the man (`MeleeContact`). A plain
    press cuts to the side the foe is on. Let go too soon at a gallop, the arm waits for him (`ActionFSM.stay`).
  - The lance comes down by itself after 12 m at the gallop and is carried level; in the last second it is brought down (20 to 22 degrees), is led onto the man in her way, and strikes when its point reaches him, if it is braced (the
    attack key, 0.9 s). One charge strikes once: the shaft must come up before it can strike again. Slower than 4 m/s the key is a thrust. Never by a rule about distance. It is run out through the fist to the butt (`VoxelRig.haft_out`) and goes over her neck to the near side.
  - Guard with a shield, bow, crossbow, sling and throws turn him in the saddle; a bow does not come round to his off side.
  - While his hands are busy the stick leans her, it does not turn her to the view.
  - The poses are `RigStances.RIDE_FIGHT`, played by `RigAnimator._ride_fight` over the seat. She answers a blow (`HorseBody.struck`) and a lance's shock (`checked`).
  - Gate: `game/mounts/tests/test_saddle_fight.gd`. Previews: `game/tools/combat_anim/saddle_dump.gd`. Films: `saddle_film.gd`.
- **Throwing** (`Throwing`, `LivingValley.action_throw`): with a javelin, an axe, a knife or a stone in hand and nobody within 1.55 m, a press flicks it and a held
  press throws it hard overarm; the numbers are each thing's own (`weapons.json` `dmg` and `throw`: speed, wind, poise). It flies as itself, sticks in turf or wood (or drops), and lies there in the ledger as
  the player's own until he takes it up. The next like it comes to hand on the same key. `game/combat/tests/test_throwing.gd`, `test_thrown_each.gd`.
- **A net and a flask** (`ThrownWorks`, `NetCords`; numbers in `weapons.json` `net` and `fire`): always thrown. The net opens as it flies, wraps up to two foes and holds them
  (a big one shorter, a chief or a dungeon's master is only slowed); a blow on one in the net tells as on one who reels and cuts cords; one just freed throws the next one off. It lies
  where it came down and can be taken up. The flask breaks and burns for some seconds under foe, friend and thrower alike, lights straw, silk and timber through MatterSim, is out
  sooner in rain (twice to three times, by how hard it rains; low flames and steam; a roof keeps it off) and does not
  burn on water, nor what of the pool lies over its edge. `game/combat/tests/test_net_flask.gd`.
- **The place counts** (`PlaceDanger`, `PlaceFight`; numbers and words in `data/combat/place.json`): the ground is read along the line of a push. An edge, open lava, a burning floor, deep
  water or a set trap that lets something fall takes whoever is shoved, struck hard or answered with a riposte within 0.8 m of it; a rail or a wall holds him. The harm is a part of his own
  health (a fall by its height). A kill and its loot are his who pushed; a survivor in a dungeon climbs out where he went over, in the open country he goes on from below. A master, a chief and
  a giant are only shaken, 6 s apart, and never lose the last breath to it. Foes keep clear of all this by themselves; those with wits (`drive.wits`) come round to the side the hero can be driven from
  and set a shove, wound up at least 0.95 s, marked as a heavy blow and told in words. No guard stops it, a roll or a step aside does. A fall he was driven to hurts the hero by its height; one he chose
  costs what it always did. The hero's shove now also works on a dungeon's dwellers and the lairs' (`DungeonBestiary._hero_shoves`). `game/combat/tests/test_place_fight.gd`, film
  `game/tools/visual_audit/place_film.gd`.
- **The sling looses a stone** and is whirled faster as it is drawn, with a whirr each turn. The crossbow looses a bolt.
- **Arms worn are the arms fought with** (`ArmsWorn`): the hero's quick-key weapons hang on him, one at the hip and one on the back; a drawn sword leaves its
  scabbard, cut to the section of that very blade. Gate: `game/rig/tests/test_arms_worn.gd`. Fighters lose the sculpted shield, bow case and dirk that did not match their hands.

- **The lens outdoors** (`PlayerController._track_open`): on his guard, not locked, with a foe before him within 2.4 m, the lens goes over the roomier shoulder
  and turns 0.3 rad, as it does indoors; the aim does not turn. Not in the saddle, and not for somebody he only talks to. Gate: `game/actors/player/tests/test_open_shoulder.gd`.
- **Reach is measured, not guessed**: `profiles.json` `own_reach` holds [cut, thrust] of every weapon that is not its archetype's own, taken from its model. Before, reach was
  worked out from `weapons.json` and was wrong by up to 0.46 m (great sword).
- **Points**: a rapier and a stiletto lead with the thrust, as a spear does, and a rapier's thrust does its point's damage (`WeaponLoadoutController.point_mult`).
- **Who puts the weapon away on horseback** (agreed with the motion lane): the blow decides, `VoxelRig.stowed` obeys, nobody else moves the node. `SaddleFight.wants_weapon()` says when it
  must be in the hand (always for a shaft: a lance strikes with no blow of the FSM's), `ArmsWorn.rest()` says where it hangs.
- `measure_weapon_reach.gd -- items=<ids>` prints how far a weapon's own model reaches beside what the table says.

## Stage four, round five (2026-12-21)

**How a pose is drawn without the window.** `game/tools/combat_anim/pose_dump.gd` (headless) writes the triangles of a fighter or of
the first-person view at chosen moments, `tools/combat_anim/pose_view.py` draws them flat-shaded in seconds. For drawing
keys only: the look is judged on real frames (`kit_stills.gd`, `heavies=1 full=1`).

- **Both hands on the haft in every two-handed blow.** `test_hand_grip` "held" looks at every tick (3 cm, planted fault). The overheads
  were hoisted in one hand; now the forward hand slides down the haft to the other as it goes up (a key's `slide_l`) and back as the
  blow falls. The fists stop at the right shoulder: above the head, arms this short cross the face.
- **A two-handed heavy has a tell of its own** (`RigStances.HEAVY_KEYS`): the overhead goes over the helmet, the cuts from the sides trail low
  behind a back turned to the foe and carry him round. A held blow goes over from the light key in 0.2 s from the moment it is heavy
  (`RigAnimator._high_step`). A heavy is at its top after 72 % of the wind-up and waits there (`RigCombatMotion.TOP_AT`).
- **Lock-on in rooms.** The locked view was held 1.6 s as long as there was room behind the hero, also when the foe had left it. Now the
  view may not turn further from the foe than 0.74 of the half frame, and once he is past it the hold is let go
  (`PlayerController._drive_locked_camera`, `LOCK_KEEP_K`). `lock_orbit.gd` counts the foe alone where the view is the hero's own.
- **First person.** The backhand is cocked low at the left with the blade rising past the edge (the forearm stood there like a post). The raised kite
  and heater show a foe two metres off down to the belt (`test_viewmodel_coverage` "foe", planted fault). Overhead coils stand at
  the right, off the foe.
  Every board has rows of its own, looked up by its model (`ViewStances.SHIELDS`): the tower shield went by the kite's and hid the foe while the
  gate, which knew three boards, passed. The gate now holds all seven, and the four side guards of the directional style.
- **Third person.** The lone sword's warding hand is 14 cm further out and stays up through the backhand; the spear's held thrust stands
  over its back foot.
- **Every weapon has its hold.** `GearHolds` says per model whether it leads with one edge, two or none, whether its haft rolls in the hands
  and whether it has a second face; the rig, the view model and the gates ask there. All gates run on the new models with `models=1`.
  - Bare hands: stance `fists` (guard, cover, straight right, left hook, uppercut, body blow), in both views. The hook strikes with the left hand.
  - Crossbow (shouldered, kick, wound in the stirrup: `wind_w`) and sling (the cords stream round the hand): `RigAnimator.shooter`.
  - Javelin, flask and net are held in one hand. A flask had the caster's staff as its archetype, a javelin two hands.
  - Throwing itself is not built: there is no throw in the game yet.
- **Every weapon has its pace.** `CombatProfiles.held_key("bastard_longsword", "wpn.blade.great")`: speed, poise, parry, stamina, reach and hit-stop are set
  apart from the archetype's own weapon by the two rows in `weapons.json`. `impact_feel.json` `weapon_weight` does the same for sound, shake and knockback.
  The Sunken Vault's hero fought on the bare clips; he is on the same tables now (`VaultFight._tune`).
- **Directional style.** Against several, only the man he fights (locked, else who struck first, for 2.5 s) asks for the right side; a raised guard
  meets the others from in front for the assisted block's stamina. "Guard Turns By Itself" in the settings (`gameplay.directional_assist`).
  Skeletons and goblins cut from the left, the right and overhead; the body turns and tips to that side, the HUD marks it.

## Stage four (2026-12-21): weapons, combat-anim and combat-feel in one lane

**How keys are redrawn now.** `game/rig/tests/tools/key_search.gd` plays the whole blow for every small change of a swing key and
judges it by the gates' own measures (wrists, edge, meet, thrust line, shield, chest, face, ground, where the tip meets the foe).
A change costs a little, so a key stays where it was drawn unless a measure needs it. It prints keys to paste. It knows nothing
of how a pose reads: look at `kit_stills.gd` after it.

- **`test_weapon_fit`: 787 checks, 0 failed** (was 10 of 786). What was wrong, one by one:
  - Arming sword and buckler, meet angle 31: `RigActor._wrist_kept` took the hand's axis as square to the weapon. The handle lies
    slanted in the palm, so the room for the edge roll was misjudged and the roll was refused.
  - Longsword heavy thrust 29: the held coil turned the trunk about the spine. `RigAnimator._on_line` now holds for `blade_2h` too.
  - Dane axe heavy right and overhead (33, 36): the haft was rolled from the travel of the tick just made, so the axe came out of its
    wind-up back first and spun half round inside one tick. The roll is now planned once ahead (`RigActor._plan_haft`), turned
    in during the wind-up and followed. All five round hafts use it.
  - Bow string hand 6 cm: the check measured to the middle of a closed fist. A drawing hand hooks the string in two fingers. It
    measures to that crook now (0 cm, limit 2), with the old place as a planted fault, and the picture is `frames/s4_string_hand.jpg`.
  - Kite and heater crosses: `shield_right_end/back/mid` redrawn; the cut ends low in front of the board.
- **`test_hand_grip`: 777 checks**, from 32 failed; the longsword's overhead wrist went from 120 to 72 degrees (it is hoisted in one hand beside
  the head like the long hafts).
- **Stances.** The lone sword, buckler and dagger guards stand over staggered feet, the lone sword bladed 14 degrees more with its point
  where it was. A shield at ease hangs upright. A buckler keeps its face to the foe through backhand and overhead (keys `buckler_*`);
  it lay flat like a tray.
- **Sling strap** is laid on the drawn torso (`VoxelRig._make_strap`), over the shoulder and round the waist; it was one straight box.
- **First person.** The way home from a cut sinks out of the view (`ViewStances.HOMEWARD`); it used to end on a butt cap or pommel in front
  of the eye. Sleeves: no diamonds left at 1080p.
- **The cast key makes the gesture** (`living_valley.action_press_cast`); before, the spell left a still body.
- **The touch spell** reaches what it is aimed at: 1.8 m, in third person 2.3 m (the lens stands behind him; at 1.8 he had to look
  55 degrees down). A ring and a sound where it lands, on bare stone too (`frames/s4_spell_touch_and_bolt.jpg`).
- **The valley's crosshair, lock marker and locked target's plate were never bound to the HUD** (it is made after the hero): fixed in
  `living_valley._tick_combat_feedback`.
- **Lock-on indoors:** when a room's view has walked round the hero, the foe before his own sword can be locked as well as one the view shows, the
  nearer first (`LockOnTargeter.acquire`, `face_fwd`). `game/tools/combat_anim/lock_orbit.gd` circles a goblin, a spider, a skeleton and the
  vault's bones and counts: lock held, both in frame, lens clear.
- **`combat.style = directional` is live** behind the setting (default stays `simple`):
  - The setting reaches a fighter in play (it was read only when he was made).
  - The mouse picks the side of a blow and of a guard. A guard that is up turns only on a clear flick. While the style is on, the mouse
    no longer also changes the lock target; the target keys do.
  - A guard stops what comes at its side (`CombatRules.guard_side`: his right cut comes at your left). Arrows and beasts have no side.
  - A foe with its shield up reads the side when the wind-up gives it time, else guesses (`npc_guards`).
  - The side changes damage (`input_modes.json` direction_bias), in the valley and in dungeons (`DungeonFight.begin_swing`).
  - Four guards per kit in both views (`RigStances.SIDE_GUARDS`, `ViewStances.SIDE_GUARDS`) and a mark round the screen centre
    (`ValleyHUD.set_combat_sides`): gilt barb for the next blow, gilt bar for the guard, red barb where the foe's blow comes from.
  - A held blow can be turned to another side until it becomes a heavy one (`attack_retarget`).
  - Not built yet: chambers (perk).
  - Test: `game/combat/tests/test_directional_live.gd`. Fights: `fight_log.gd style=directional`.

**Pictures:** `frames/s4_kits_lockon_1/2.jpg` (the lock-on camera, a man 2 m ahead), `s4_kits_first_person_1/2.jpg`, `s4_side_guards.jpg`,
`s4_kite_sling.jpg`, `s4_string_hand.jpg`. Tools: `kit_stills.gd` + `tools/combat_anim/kit_stills_sheet.py`.

## What changed

- **Every weapon and shield is redrawn as faceted geometry** (concept sheet: `concept.png`): bevelled blades with a fuller or ridge, hafts with grain and wear, wrapped grips, a curved bow with a real string, shields with a rim, boss and painted face. Grips are 2.6 to 3.8 cm thick before scale; the old ones were 6 to 12 cm.
- **Forms, not voxels, are the source.** `data/combat/voxel_gear_forms.json` describes the shapes; `tools/gear_grids/gear_grids.py export` writes `voxel_gear_volumes.json`. Never edit the second by hand.
- **One convention for all held gear** (above). The old per-item turns and the bow's 9.4 cm offset are gone.
- **All gear is 12 % larger**, after the owner's review.
- **Metal mirrors the sky** (`rig_voxel.gdshader`, `metal_mirror` and `metal_polish`). This reaches mail, plate and buckles too.
- **An archer wears a quiver** on the right hip.
- **First-person sleeves run off the screen** (`SLEEVE_LONG` in `view_model.gd`): the sculpted arms had lost the second sleeve the coarse arms had, and whole loose arms hung in view in the two-handed blows.

## Tools

- `game/rig/tests/test_weapon_fit.gd`: every weapon and shield in idle, walk, guard, draw and every swing, third and first person. Run with `--fixed-fps 60`; `only=`, `view=3p|1p`, `out=<json>`. It checks grip to palm (2 cm), edge to motion (25 degrees, at the fastest live frame and again where the cut meets somebody in front), thrust line, shield facing, bow aim, staff head up, ground, crossing a shield, and wrist bend (80 degrees, a limit this lane chose and combat-anim's poses meet).
- `game/tools/visual_audit/weapon_sheet.gd`: the owner's sheets. Columns idle, guard, wind-up, contact, follow-through; rows front, side, first person. `out=`, `only=`, `dir=`, `heavy=1`; `strip=1` shows one blow frame by frame; `overview=1` writes the owner's two pictures with every item, two-handers also from his left side.
- The gear clearance gate no longer rejects slanted faces (the old rule wanted axis-aligned boxes, which the art direction ended): `soft_share` is 0 and a cap of 3,000 triangles replaced it. Its clipping limits did not change.

## 2026-12-18 (takeover session): props, thrust grip, rest roll

- **Props in the hand** (`tools/ai_props/aip_things.py`, `AiProps.FIT`): tankard a staved mug held by its handle (0.42), ledger with boards, brass corners, spine bands and a thick page block, pail staved with two hoops and an iron bail whose bar runs through the fist (0.45, hangs plumb), scythe without nibs. Sheet: `frames/hands_2_6_15_m.jpg`.
- **Thrust grip, the hand's side** (lead's ruling): `VoxelGear.THRUST_SLANT` (0.47 rad more than `GRIP_SLANT`), `VoxelGear.grip_frame(w)` / `unslant(w)`, hand shapes `grip_thrust` and `haft_thrust` (right hand only; two figure bones appended to `FigureOps.EXTRA`), `VoxelRig.set_thrust_grip(w)`. Inert until combat-anim wires `RigAnimator.thrust_grip` (asked in `requests/weapons.md`). Picture: `frames/hands_thrust_grip.jpg` (rows: sword, sword in the thrust grip, haft, haft in the thrust grip).
- **Great Dane axe at rest:** meta `rest_roll` {relaxed -90, ready 90} (`VoxelGear.REST_ROLL`, measured by `rig/tests/tools/probe_rest_roll.gd`) for combat-anim's carry. First person: its head looks 30 degrees off the line of sight at rest, so the face shows (audit 13b, `frames/audit_13b_13f_06d_13a.jpg`).
- Gates run on 9e24b655: `test_hand_grip` 777 checks, 56 failed (the same third-person wrists as below; the 12 new mirror checks pass); `test_viewmodel_coverage` 315/0; `test_fp_ribbon` 197/0; `test_rig` 174/0; `test_figures` 95/0; `test_weapon_fit view=1p only=great_dane_axe` 28/0; `test_body_rules` exit 0. `test_figure_sculpt` 2 failed and `test_cover` 2 failed (three heroes' sculpted grip boxes, a flaky talking mouth; head through torso in `death_a`): the same without my figure changes, not mine. Not run: full `test_weapon_fit`, `test_arm_clear`, `gear_clearance --strict`, data CI.
- `weapon_sheet only=halberd` (and with `overview=1`) runs clean on this tree: no error to fix.
- **Stopped here / still open:** first-person films' left, overhead and heavy cuts (seen from the 12-17 films, `.userdata/r4/films/*.jpg`): in the two-handed blows the long sleeves show as large flat slabs filling a side of the view, and at contact the head of the hammer and axe is small and far at the bottom middle instead of filling the view; the dagger's fist and the pommel float alone at the bottom in the return. Wood sheen: kept at 0.10 (hafts and gloves read as wood and leather in the sheets). Audit shot 06d (bow at rest) now reads as a bow; 13f (dagger) shows its blade but small (2.6 % of the screen).

## 2026-12-18, second round: first person, thrust hand, shield sling (integration 502242af merged)

- **Thrust grip hand:** the knuckles follow the handle's slant and each finger curls in a plane fanned by `THRUST_SLANT` (now 0.36 rad; the total slant is about 35.5 degrees, so blade to forearm is about 156 degrees by the lead's sum). All four fingers close round the diagonal handle with the thumb over the index finger. Picture: `frames/hands_thrust_grip.jpg`.
- **Sleeves (first person): NOT FIXED IN THE PICTURE.**
  - In code, `HandMesh._long_sleeve` is now short bands in every branch: skin, cloth, and mail past plate. Each band is fuller in the middle, with tones in whole ramp steps and dark seams, and the sleeve tapers past the elbow.
  - A headless probe confirms the new tones and vertex counts.
  - Two planted tests: tone -3 in `_sleeve` turns the arm white, and an empty `_long_sleeve` removes the sleeve. So the film's arm is this mesh.
  - Yet the band and tone edits leave the film's frames pixel-identical (axe, `heavy`, frame 264). The cause is not found.
  - Next step: print `wear.kind` and the vertex count of `job.meshes[lower_arm_r]` in `ViewModel._arms_ready` during a windowed film. Also check whether `HandMesh._made` is keyed without the kind, or whether the view model's material ignores the colour ramp.
  - Strips (keys only): `frames/fp_strip_axe.jpg`, `fp_strip_hammer.jpg`, `fp_strip_dagger.jpg`.
- **Heads at contact (first person):** the two-handed overhead ends carry the head near and out through the bottom edge. The right-hand heavy (war hammer) follows through out past the lower left instead of settling small on the road. The butt hand slides up the haft (`ViewModel.OFF_NEAR` 0.40 m) where it would come into the lens; before, a whole fist filled the view in returns and follow-throughs.
- **Dagger:** the end keys and the return (`ViewStances.HOMEWARD.dagger`) keep the blade across and the forearm in view behind the fist.
- **Great Dane axe rest roll:** re-probed on combat-anim's shoulder carry. Relaxed is now -7, which stands the edge up from the shoulder so the face shows from the sides; the old -90 laid the face to the sky. Ready +90 points the face at the chase camera. Picture: `frames/dane_axe_rest_roll.jpg`.
- **Shield sling (lead's ruling 12-18):**
  - While the stance is `bow_draw` or `staff_channel`, `VoxelRig` hangs a kite or heater shield on the back: socket `shield_back`, face out, top edge 0.5 vox below the top of the back, a strap across the chest.
  - A buckler goes to the belt for the bow (`buckler_belt`) and stays on the fist for the staff.
  - It snaps at the stance change; combat-anim was told how to add a swap move.
  - `WeaponLoadoutController.carried_shield_slot()` lets the bow or staff slot carry another slot's shield. This is its look only; the stats do not change.
  - First person hides a slung shield.
  - Strict gear_clearance has gone from FAIL (4 shield pairs) to PASS (0), with the new `sling_sprint` scenario sampled for shields.
  - `weapon_frames` kit `recurve_bow/kite_shield` shows it. Picture: `frames/shield_sling.jpg`. The kite is long and hangs to the knees, and it shows at his side in the drawn view.
- Gates on 4ff9e862 (502242af merged): `test_viewmodel_coverage` 315/0; `test_fp_ribbon` 197/0; `test_hand_grip` 777 checks, 46 failed (was 56, all third-person wrists, 0 waiting); `test_rig` 174/0; `test_figures` 95/0; `test_weapon_fit view=1p` 272/0; strict gear_clearance PASS. Not run: full `test_weapon_fit`, `test_arm_clear`, data CI.

## 2026-12-18, round 7 (integration 4881c47a merged)

- **Sleeves: found and fixed.**
  - A windowed trace in `ViewModel._arms_ready` showed the view model did hold the banded mesh: kind `tucked`, 2,640 vertices, 4 colours. The view mostly sees the forearm just past the wrist, which was one plain segment from 4.5 to 17 cm.
  - The bands now start at the cuff in every branch.
  - The film frame changed (axe, heavy, frame 264): the sleeve shows folded bands in three tones.
  - The thin dark seam rings were dropped; they showed as brown diamonds between the folds.
- **Kite on the back:**
  - Placed by its real corners, not the turned box.
  - Canted 42 degrees, top to his left shoulder blade and point to the right hip. The heater is canted 12 degrees.
  - The top corner sits 0.6 vox above the top of the back; it ends above the knee.
  - The first try canted the wrong way: the socket faces backward, so the sign is flipped.
- **Hammer heavy end:** `HOMEWARD.two` keeps the head near and below the edge on its way home. There is no small head low in the middle.
- **People lane:** the two thrust-grip hand bones are asked about in `requests/people.md` (with a pointer in `prod-people.md`).
- **Where I stopped** (the full report is in `realm_claude/requests/lead_weapons_r7.md`):
  - Kite sling: `frames/shield_sling_r7.jpg`. It hangs high and ends above the knee, but from behind its top is still on his RIGHT. Flipping the sign of `SLING_TILT` did not change the picture; see `requests/lead_weapons_r7.md`, "Update", for how to check.
  - Small brown diamonds still show on the first-person sleeve; I suspect the glove cuff.
  - Gates: full weapon_fit 523 checks, 10 failed; arm_clear 604 checks, 12 failed. All are third-person poses (combat-anim's) and are listed in that report.

## Gates, on this branch (2026-12-17, with combat-anim be250d41 and integration ef298243 merged; run with `tools/gate_batch.sh`)

| Gate | Result |
|---|---|
| `test_fp_ribbon` | 197 checks, 0 failed, worst 0.00 cm (six new: the war hammer's face in third person) |
| `test_viewmodel_coverage` | 315 checks, 0 failed, worst 19.9 % |
| `test_rig` | 174 checks, 0 failed |
| `test_weapon_fit` | 786 checks, 8 failed, all third person; first person passes. Longsword heavy thrust 29 degrees (limit 25); great Dane axe edge, light left 25 and heavy overhead 31; the bow's string hand 6.0 cm; sword against kite and heater shield, light and heavy from the right |
| `test_hand_grip` | 765 checks, 56 failed, all third-person wrists (81 to 107 degrees, limit 80); first person passes |
| `test_arm_clear` (combat-anim's) | 604 checks, 20 failed: left forearm's surface 1.69 to 1.88 voxels into the chest (limit 1.6) in the longsword's, axes', spear's and halberd's overhead and the spear's thrust |

Also on the merged tree: `test_combat_rules` 55/55, `test_l10n_string_table`, `test_release_readiness`, `test_launcher`, `test_valley_life` exit 0. On the 5b375a0e merge before it: `test_projectile_aim` 14/14, `test_overhaul_p6a_weapons`, `test_grand_full_game_e2e`, `test_ai_round_three`, `test_combat_brains` exit 0, `gear_grids.py check` 17 items 0 errors, `tools/ci/data_tools_ci.sh` 55/55. `gear_clearance.py --strict` fails on two pairs: kite shield 1.0 and heater shield 0.5 voxels into the torso in `bow_draw` (a shield on the arm that draws a bow).

**Hit reach.** `reach_m` is the farthest the tip gets in the cuts, within 30 degrees of the aim; `thrust_reach_m` is the same for the thrusts, which lunge 14 to 50 cm further (lead's rulings). Both are measured by `measure_weapon_reach.gd`, side reach is printed apart, and P07 compares cuts with cuts and thrusts with thrusts. The staff's blows are pushes, so its hit cone is 30 degrees (was 70). The game code does not read `thrust_reach_m` yet; that is combat-feel's.

## Frames (`frames/`, all of 2026-12-17 on the tree with combat-anim 19f79c35 merged)

- `sheets/<item>.jpg`: one per weapon and shield. Columns idle, guard, wind-up, contact, follow-through; rows front, right side, first person. The bow's columns are idle, nock, half draw, full draw and after the loose.
- `hands_2_6_15_m.jpg`: townspeople at their trade and fighters, each at 2 m, 6 m and 15 m with the third-person camera, front and three-quarter (`game/tools/visual_audit/hands_sheet.gd`). The tools' fit in the hand is `AiProps.FIT`.
- `fp_one_handed.jpg`, `fp_two_handed.jpg`, `fp_shields.jpg`: first person only, eight moments each (relaxed, at rest, walk, guard, wind-up, contact, follow-through, sprint).
- `fp_hammer_overhead.jpg`: the war hammer's light and heavy overhead, every second frame of a 30 fps film.
- `fp_draw.jpg`, `fp_change_weapon.jpg`: drawing a sword and a haft; one weapon put away and the next drawn.
- `fp_arrow_from_bow.jpg`, `tp_arrow_from_bow.jpg`: the arrow leaves the bow in both views.
- `fp_distance_setting.jpg`, `fp_distance_far.jpg`: the setting's row at 0 % and 100 %, and hold, cut and guard at its far end.

## Known faults in the sheets

- **Two-handers, wind-up of the right cut: the left upper arm runs through the chest** and the forearm comes out at the breastbone, all five weapons. `test_shoulder_attach` does not see it (it measures the shoulder joint only). The upright carry at rest has the same fault. Combat-anim has both; the owner's pictures wait for them. The two-handers' sheets here show the wind-up fault.
- The hero stands with a polearm level, ready, whenever he is armed; the upright carry shows on people who are not alert and on him only while he sprints (combat-anim's README, round four). In first person the level hold shows a small head, edge on.

## First person (owner's direction of 2026-12-17: handled as in Skyrim)

The weapons lane owns first person: where things are held, how they are swung, the hands. Third person is combat-anim's.

- **Holds and swings are written as they are seen**, in `game/rig/rig_view_stances.gd` (`ViewStances`): the fist and the weapon's end as fractions of the view, per kit (one hand, shield, dagger, two hands, polearm, staff, bow). `GUARDS` and `ITEM_SWINGS` hold what one weapon does differently (short hafts on guard; the war hammer's overhead comes down from the right). `ViewModel` (`game/rig/view_model.gd`) samples them on the body's own clock, so the moment of contact and the reach are the body's.
- **Rules the rows follow.** Nothing covers the middle at rest. A weapon with one working side turns it away from the player (`AWAY`) and leads with it in a cut. A cut can be followed at 30 frames a second: the end of the wind-up brings the blade into the corner of the view, the follow-through stays in view, the return runs along the bottom with the hand first. An empty off hand is not shown in a blow. The war hammer lands light blows with the hammer (the item's +Z) and heavy ones with the beak.
- **Hands** are `HandMesh` (`game/rig/figure/hand_mesh.gd`), the same sculpted hands the body has; headless runs switch sculpted figures off, so a test that judges first person must set `FigureModel.enabled = true` (the three below do). The forearm leaves the hand's line by no more than `ViewModel.WRIST_MAX`.
- **The swing ribbon** (`weapon_trail_vfx.gd`) is laid out through `ViewModel.seen_at` while its `lens` is set: the hands are drawn with a field of view of their own, so a world effect on the blade has to be moved to where the blade is seen.
- **The arrow** is drawn leaving the bow (`RangedArrowProjectile.show_from`) and joins its true path within 6 m; the shot itself is still solved from the chest.
- **Changing weapons:** the one in hand goes back to the hip or the back (`SHEATHE_T`), then the next is drawn (`DRAW_T`).
- **The setting** `camera.fp_weapon_distance` (0 to 1) sets the hands back from the eye; its far end is `data/combat/view_framing.json`, which a pack may change.
- **The spear** leads its simple chain with the thrust in both views (`RigActor._chain_family`).

Checks, each of which has been shown a planted fault and caught it:

| Test | What it judges |
|---|---|
| `game/rig/tests/test_viewmodel_coverage.gd` | share of the screen at rest, relaxed and on guard; the clear circle; the aim point; that the sculpted hands are in |
| `game/rig/tests/test_hand_grip.gd` | handle in the fist; wrists every tick, first person (75 degrees at rest, 80 in a blow) and third |
| `game/rig/tests/test_weapon_fit.gd` | grip, edge to motion, guard, bow, in both views |
| `game/rig/tests/test_fp_ribbon.gd` | the ribbon on the drawn blade (2 cm); the war hammer's faces; the spear's first simple blow |

Films and sheets: `game/tools/visual_audit/fp_film.gd` (`only=`, `view=tp`, `extras=1` for the weapon change and the setting, `shots=0` hides what was shot) and `weapon_sheet.gd` with `eyes=1`.
