# P2 combat-anim

Branch `claude/prod-combat-anim`, from integration `f82d09c`. This lane owns the rig's pose and animation code, the
pose and curve data, and the action timing hooks. P3 (combat-feel) owns hit-stop, shake, VFX, audio and tuning.

## Hooks for P3 (stable API)

Every `RigActor` (the hero, valley bandits and encounter actors, anything that extends it) emits one signal:

```gdscript
signal anim_event(kind: StringName, info: Dictionary)
```

Connect once per actor: `actor.anim_event.connect(func(kind, info): ...)`. The events are emitted on the frame the
beat happens, from the FSM's state changes or the animator's evaluation. The full list of kinds is
`RigCombatMotion.EVENTS`.

Every `info` carries these common fields:

| field | meaning |
|---|---|
| `actor` | the RigActor |
| `actor_id` | its id |
| `slot` | its player slot (-1 for NPCs) |
| `family` | `blade` / `heavy` / ... (bow and staff are `heavy`) |
| `stance` | effective weapon stance (`bow_draw`, `staff_channel`, ...) |
| `dir` | swing direction: `overhead` / `right` / `left` / `thrust` |
| `heavy` | true for a heavy (charged) attack |
| `swing_id` | increments per swing (match a strike to its contact) |
| `clock` | the actor's clock in seconds |
| `tip` | world position of the weapon tip on this frame |

| kind | when | extra fields |
|---|---|---|
| `windup_start` | the attack's wind-up begins | `chained` (a combo follow-up), `windup_s`, `ranged` |
| `windup_full` | the coil reaches full draw (the hand is cocked) | `charging` |
| `heavy_commit` | a held wind-up turns into a heavy attack | |
| `charge_full` | a staff spell's charge is full | `spell` |
| `nock` | the bow's string hand comes back with an arrow | |
| `draw_full` | the bow reaches full draw | |
| `strike` | the strike starts (the WINDUP to ACTIVE edge): whoosh, hit-stop anchor | `ranged` |
| `release` | a bow or staff lets go (same frame as `strike`, before it) | `draw`, `charge`, `spell` |
| `contact` | the blow lands | `result` (`hit`, `parried`, ...), `point`, `zone`, `target_id` |
| `follow_through` | ACTIVE ends, the weapon carries on: **the recovery starts** (P3's "opening" marker) | |
| `recover_end` | back to ready | |
| `feint` | the wind-up is cancelled into a block | |
| `block_raise` / `block_lower` | the guard goes up or down | |
| `block_impact` | a blow meets the guard | `result` (`blocked`, `parried`, `guard_break`), `point`, `heavy` |
| `dodge_start` / `dodge_end` | a dodge | `local_dir`, `kind` (`roll`, `step`, `hop`) |
| `flinch` | any hit reaction kick | `strength`, `local_dir` |
| `hitstun` | the actor enters hit-stun | |
| `stagger` / `knockdown` | a stagger, or a knockdown when it lasts at least `RigCombatMotion.KNOCKDOWN_T` = 1.35 s (the vitals knockdown is 1.4 s; the encounters' 1.2 s parry or guard-break reel stays on its feet) | `length` |
| `death_start` | death or downed | `downed`, `weight` (blow weight; 1.2 or more is a heavy, thrown death) |
| `body_fall` | the body hits the ground | `weight`, `local_dir` |

### Answers to P3's requests (requests/prod-combat-feel.md)

- **Enemy wind-up start and strike**: valley bandits are `EncounterActor`, which extends `RigActor`. They emit the
  same `windup_start` and `strike` from their own FSM. Connect to each fighter's `actor` (the encounter rows carry it).
- **Recovery start**: `follow_through` (the ACTIVE to RECOVER edge).
- **Hit-stop freezes the pose**: the swing's keys and the body envelopes are sampled on `fsm.clip_t`, which does
  not advance while `fsm.hitstop > 0`. The held contact frame shows the blade in the target. The hit-reaction
  spring keeps running, so the victim's flinch still lands during the freeze.
- **Hit-react strength**: `anim.hit_react(local_dir, strength)`, which was already there, and
  `EncounterActor.react_hit(push, strength)`. Its kick and amplitude scale with strength: 0.6 light, 1.1 heavy,
  1.6 riposte all read differently.
- **Reeling pose**: `stagger_for(t)` plays the stagger clip stretched over `t`: rocked back with the arms thrown
  wide, a stumble, then up. A stagger shorter than 1.35 s never becomes a knockdown, so the riposte opening is a
  standing reel.

`contact` comes from the rig's own hit sweep (`hit_dealt`). Hosts that resolve a blow themselves (the valley's
`action_perform_melee_swing` / `apply_player_melee_hit`) should call
`actor.notify_contact(result, point, target_id)` so the event still fires. See `requests/prod-combat-anim.md`.

Inputs the host can set on `actor.anim`:

- `spell_gesture` (`flame`, `tide`, `storm`): picks the staff gesture.
- `cast_charge` (0..1): deepens the staff coil.
- `bow_draw_weight` (0..1): drives the bow's draw (as before).

## What changed (third person, shared by the hero and every NPC rig)

- **Swing timing** (`rig/rig_combat_motion.gd`): the wind-up eases in with smootherstep. The strike is an ease-out
  (`STRIKE_POW` 1.5) across the mid key with no stop. The recovery holds the follow-through (0.16 s light, 0.30 s
  heavy) before settling.
- **Whole-body swing**: a coil, drive and follow-through envelope per direction (hips, torso, head counter-turn,
  hip shift, lunge, knee drop), scaled by heavy (1.5x) and charge, with a strain tremble on a held heavy. The legs
  share is cut while walking, crouching or sitting.
- **Hit reactions**: an underdamped spring (w0 15, zeta 0.38) kicked by the blow's strength and direction (torso,
  head whip, hip shove, knee drop, arm flail). A light hit flicks; a heavy one rocks.
- **Block**: a braced guard (torso forward, hips down, knees bent) and an impact kick spring on blocked, parried
  and guard-break blows.
- **Dodge**: a roll (a full tuck and spin about the hips) fore and aft; low lean sidesteps; a step in first person.
- **Stagger / knockdown**: a new three-beat stagger, and a new `knockdown` clip (1.4 s: fall, down, kneel, up)
  for staggers of 1.2 s or more.
- **Deaths by blow weight**: a light blow makes the actor sag to a knee, then topple. A heavy blow throws the body
  back, limbs flung, then sliding.
- **Bow**: a nock pose (the string hand back to the quiver), a draw (as before) with hold tremble growing to
  2.5 s, and a loose (the string hand flung back past the ear) with the bow arm kicking.
- **Staff gestures**: Flame is a two-handed thrust, Tide a sweep, Storm a raised staff, each with its own key
  set and the body's envelopes.
- **Face clearance**: none of these cross the face from any test view, in the blend or in the held charge:
  - `heavy_overhead_wind` hoists the haft over the right shoulder in the rear hand. The off hand lets go
    (`free_l`) and takes the haft again smoothly. `voxel_rig` `gear_ik.x` is now a 0..1 weight, not a switch at
    0.5.
  - `heavy_left_wind` is cocked low over the left shoulder.
  - `heavy_right_wind` is re-cocked over the right shoulder, with the head counter-turning less (44 to 34 degrees).
  - `blade_overhead_wind` drops the empty guard hand out and down (the lead's 12-16 report).
  - `blade_left_wind` is 0.6 voxel lower.
  - The staff's raised casting hand is lower and wider.

## Gates (rig suite, headless)

| test | result |
|---|---|
| test_windup_pose_face | 98/98, merged with polish-r4's version. It now covers every frame from the family's guard through the blend and the 0.85 s held charge. Both arms are checked on every swing, including the one-handed swing's empty guard hand. It also covers the heavy family's four wind-ups, the staff's three gestures, and the bow's nock and loose |
| test_anim_events (new, in core CI) | 11/11. Checks the beat order for a tapped and a held swing, the common fields, the hit-stop freeze (the hand moves 0.0000 m on the body in 4 frozen ticks), reaction by weight (the head swings 0.149 m on a heavy blow vs 0.082 m on a light one), a 1.2 s reel that stays a stagger and lasts 1.20 s, 1.4 s being a knockdown, notify_contact, death_start then body_fall, and a valley bandit (EncounterActor) emitting the same beats |
| test_swing_contact | 30/30 (negative-control bar 0.10 to 0.06 m; see the comment) |
| test_rig | 174/174 |
| test_figures | 95/95 |
| test_bow_draw_pose | 8/8 |
| test_npc_kits | 8/8 |
| test_viewmodel_coverage | 96/96 |

## Decisions

- D1: The hooks are one signal with a kind and an info dictionary, not twenty signals. This makes P3's wiring
  one connect per actor, and adding a beat changes no API.
- D2: The strike event is the WINDUP to ACTIVE edge. The animator's contact sweep is unchanged, so
  `_blade_contact` still lands where the blade touches.
- D3: A two-handed overhead lets go of the haft with the off hand during the coil. With arms this short no
  two-handed grip can be raised clear of the face.
- D4: The bow loose is face-checked on the string hand only. The bow arm is aimed with the eye along it, by
  design (test_bow_draw_pose).

## Round two (12-16): riding, first person, enemy wind-ups

Branch `claude/prod-combat-anim`, merged with integration `0e1e62cb` (combat-feel rounds two and three).

### What a player will notice

- **Riding.** The rider sits astride, not on a bench: thighs over the saddle skirt, feet in the irons, fists
  low on the reins giving with her head. At the trot he posts (rises and sits on her stride); at the canter he
  rocks; at the gallop he folds into a forward seat off the saddle; in a bend he leans into it. Getting on is a
  1 s climb from her left (foot up, hips over, settle), getting off a 0.8 s swing down; calling her is a
  whistle with the left hand at the mouth. A rider is now `riding`, not `sitting`, so riding past a bench no
  longer takes it from a villager.
- **First person.** The view takes part in the blow: it turns into the coil and is thrown through the cut, an
  overhead dips it, contact bites (the blade checks and bounces), a parry snaps the guard out, a blocked blow
  drives it back, a hit taken jolts it the way the blow came. The off hand reaches out on the coil and is
  pulled to the chest on the drive. Follow-throughs end with the fist on the lower edge (they used to leave
  the view for 0.2 s). The held heavy overhead and the staff's charge stay in sight. In the saddle the hands
  are on the reins.
- **Enemy wind-ups read from the body.** A valley fighter reaches its coil early in the table's wind-up and
  holds it there, weapon in sight; the last 14 % draws it back, the hitch before the blow. A light attack snaps
  into a compact coil at the shoulder and waits; a heavy one (overhead_chop, or any two-handed fighter) heaves
  up slowly, sinks, twists and keeps straining deeper. The wind-up lengths are the table's to the frame.

### Code

| file | change |
|---|---|
| `rig/rig_style_defaults.gd` (+ regenerated `styles/*.tres`) | poses `ride`, `ride_post`, `ride_gallop` (legs fitted to Bramble's barrel by `mounts/tests/ride_fit.gd`), `mount_a`, `mount_b`, `dismount_b`, `whistle`; clips `mount` (1.0 s), `dismount` (0.8 s), `whistle` |
| `rig/rig_animator.gd` | inputs `ride`, `ride_gait`, `ride_phase`, `ride_turn`; `_ride_pose` (posting, canter rock, forward seat, lean, rein fists via RigPoseKit); `begin_mount` / `mount_active` / `play_gesture` (mirrored for either side); `telegraph` / `telegraph_heavy` (`_tele_t`, `_tele_hold`, `_tele_carry`) |
| `rig/rig_stances.gd` | `RIDE` rein fists (and staff / bow hands) |
| `rig/rig_combat_motion.gd` | EVENTS += `mount_start`, `mount_seated`, `dismount_start`, `dismount_land`, `whistle` |
| `rig/view_model.gd` | `view_sway`, `kick_view`, anim_event reactions, `_off_counter`, rein hands, raised follow-through ends, `STAFF_WIND` |
| `actors/player/rig_actor.gd` | `is_riding`, `begin_mount_clip`, `play_gesture`; `sit` ignored in the saddle |
| `actors/player/player_controller.gd` | view model shown in the saddle (hidden only while climbing); `view_sway` added to the first-person lens (not under motion reduction) |
| `ai/encounter_actor.gd` | `begin` sets `anim.telegraph` / `telegraph_heavy` |
| `mounts/horse_body.gd` (prod-mount) | `rider_pose()` no-op; `_place_rider` hip height from the rest pose, feeds gait/stride/turn, bounce only up off the seat |
| `scenes/valley/valley_mounts.gd` (shared with mount-b) | mount/dismount play the clips, call_horse whistles, no `sit` for the rider |
| `tools/ai_props/aip_mounts.py` (+ `data/ai/voxel_props.json`) | Bramble's stirrups raised to where a hero's feet reach (they were 6 voxels below) |

### Gates (headless, this branch after the merge)

| test | result |
|---|---|
| test_ride_pose (new, core CI) | 27/27: not sitting, sit ignored, seat, legs never inside her voxels at walk/trot/canter/gallop (0 of 2160 samples each, with a control), feet in the irons (0.089 m), rein fists, posting 0.125..0.307 m, gallop trunk 49 deg and 0.26 m off the saddle, lean 0.110 m in a bend, mount/dismount start where the hips were (0.000 / 0.012 m) and never jump (largest step 0.064 / 0.083 m a tick, largest change 0.013 / 0.006 m), whistle hand 0.110 m from the mouth, beats, 0 orphans |
| test_enemy_telegraph (new, core CI) | 17/17: wind-ups are the table's (0.600 / 0.850 s), held coil reached at 25 % (light) / 47 % (heavy), held tip moves 0.007 / 0.187 m, hitch 0.18 / 0.41 m, hips no jump into the blow, windup_full at 47 / 57 %, heavy coil bigger (2.49 vs 1.91 m) and whole-body (head 0.39 vs 0.03 m), control without the telegraph |
| test_valley_mounts | 60/60 (mounted reads `is_riding()`, `sitting == ""`; BENCH: a rider over a bench does not take it) |
| test_horse_ride | 27/27 |
| test_rig | 174/174 |
| test_figures | 95/95 |
| test_windup_pose_face | 98/98 |
| test_anim_events | 11/11 |
| test_swing_contact | 30/30 |
| test_bow_draw_pose | 8/8 |
| test_npc_kits | 8/8 |
| test_viewmodel_coverage | 96/96 (worst 14.4 %) |
| tools/ai_props pytest | 333 passed; `ai_props check` 0 errors |
| input_lint --strict-raw, lint_player_singleton | clean (0 raw keys; 246 files, 0 hits) |
| data_tools_ci | 55/55 |

### Frames (`frames/`, 256 colours, 30 fps from the live valley)

| file | what it shows |
|---|---|
| `tp_ride_mount.png` | getting on from her left: foot up, hips over, settled |
| `tp_ride_trot.png` | posting at the trot |
| `tp_ride_gallop.png` | the forward seat at the gallop |
| `tp_ride_whistle.png` | calling her: the left hand at the mouth (small at this distance) |
| `tp_enemy_windups.png` | a light (sword) and a heavy (Dane axe) valley fighter winding up side by side at 4.5 m: the light holds a compact coil at the shoulder, the heavy heaves the axe over the head and twists; then the hitch and the blow |
| `tp_heavy_overhead.png` | the hero's heavy overhead from behind |
| `fp_parry.png` | first person: the parry snaps the guard out and back |
| `fp_ride_trot.png` | first person in the saddle: the hands on the reins, her ears ahead |

### Decisions

- D5: The hero's legs are too short to reach round Bramble's barrel to the old irons; the irons were moved up
  to the fitted feet rather than stretching the rider. The fit (`mounts/tests/ride_fit.gd`) keeps every point of
  the legs a voxel clear of her.
- D6: An AI fighter's `windup_full` goes out when the held coil is reached, not at the end of the wind-up.
  `strike` and `contact` are unchanged (requests/prod-combat-anim.md).
- D7: The telegraph holds the clip short of its full wind-up (78 % light, 72 % heavy) so the weapon stays in
  sight from the front; the full coil is reached in the last 14 % as the hitch.
- D8: The first-person shield on guard stays at the lower left (raising it further breaks the 15 % coverage
  limit of test_viewmodel_coverage).

### Not done / unverified

- The whistle reads small at third-person distance (the hand at the mouth is a short gesture).
- The third-person dismount strip was shot with the camera on the far side; the camera now picks her open
  side but it was not re-shot.
- No canter strip was kept (it reads like the trot at 30 fps).

## Round three (12-17): weapons held the right way

The owner's review: the redesigned weapons were held wrongly and every weapon animation had to match. The
weapons lane fixed the item space and grip frames (`requests/weapons.md`: +Y pommel to tip, +Z the leading
edge, one socket frame per hand) and wrote the gate, `rig/tests/test_weapon_fit.gd`. I merged it and fixed the
poses until the gate passed. Which faults were socket faults and which were pose faults is written in
`requests/prod-combat-anim.md` (12-17): all of the lead's six were pose faults; the buckler's face and the
bow's grip offset were the weapons lane's.

### What a player will notice

- At rest a one-handed weapon hangs beside the leg, point down and a little out, edge (or an axe's bit)
  forward. It is no longer held out in front, flat. On guard it is held low before the right hip, point out.
- The bow stands near upright in the fist, string toward the archer. At full draw it is square to the shot,
  with the arrow on the aim line.
- A strapped shield on guard is held across the left of the chest, face to the threat. At rest its face turns
  out and forward. A buckler is held in the fist and punched at the threat on guard.
- The free hand stays close by the hip instead of floating out.
- Cuts lead with the edge, in both views: the right cut is turned over, and in first person the fist rolls the
  edge onto the blade's travel while the swing is live. Thrusts are lunges along the point. The trunk no longer
  swings the point sideways. Overhead blows stop above the ground. A staff's melee thrust is the Flame push.

### Code

| file | change |
|---|---|
| `rig/rig_stances.gd` | `_R_CARRY`, `_R_LOW_GUARD`, `_L_HANG`, `_L_GUARD`; `shield_guard` rest/ready; new `buckler_guard`; `bow_draw` rest/ready, `BOW_DRAWN`/`BOW_LOOSED` square to the shot; ATTACKS: right-cut and heavy-right ups (edge leads), thrust keys (lunge, point on the line), overhead ends, backhand draws the off arm back, heavy ready haft lower, heavy right mid higher, staff Flame keys straight |
| `rig/rig_combat_motion.gd` | thrust body pitches and sinks less; overhead `heavy_drive_k = 1.0` (a heavy overhead's blow bows the trunk like a light one; the coil is still 1.5x) |
| `rig/rig_animator.gd` | `buckler` input picks `buckler_guard`; a staff's melee thrust uses the Flame keys |
| `actors/player/rig_actor.gd` | `_pose` sets `anim.buckler` from the off hand |
| `rig/view_model.gd` | `_edge_lead` + `_place(..., lead)`: the fist rolls the edge onto the tip's travel through a live cut (either edge for two-edged gear, none for mace, staff and bow, never in a thrust); thrust keys and the staff's thrust wind on the fist's travel; buckler row has `aim` |
| `rig/tests/probe_weapon_orient.gd` | dev probe: the roll each swing needs at its fastest frame, the trace through the live frames |

### Gates (headless, after merging integration d1a0c32f and `claude/prod-weapons` 14c71904)

| test | result |
|---|---|
| test_weapon_fit 3P (weapons lane's gate, with its wrist check) | 442/442 (80 failed on the first merge) |
| test_weapon_fit 1P | 162/162 (70 failed on the first merge) |
| test_rig | 173/174: hit_zones "heavy right lands on the head at 1.15 m" (appeared at the d1a0c32f / 14c71904 merges; see below) |
| test_swing_contact | 28/30: heavy left hits the arm at 1.15 m (already so on the first prod-weapons merge, before any pose change); heavy right contact 0.068 m at 1.20 m (limit 0.05) |
| test_windup_pose_face | 98/98 |
| test_figures | 95/95 |
| test_anim_events | 11/11 |
| test_bow_draw_pose | 8/8 |
| test_npc_kits | 8/8 |
| test_enemy_telegraph | 17/17 |
| test_ride_pose | 27/27 |
| test_horse_ride | 39/39 |
| test_valley_mounts | 98/99 under load (the ridden-horse PERF tick read 107 us, limit 100, with other runs on the machine; 99/99 before) |
| test_viewmodel_coverage | 96/96 (worst 13.9 %) |
| input_lint --strict-raw | 0 raw keys |

### Decisions

- D9: Poses are authored against the written grip frame (`fwd` = the blade, `-up` = the edge); no item is
  rotated. Nothing compensates for the other lane.
- D10: In first person the edge is put on the travel by rolling the fist (as the weapons lane suggested), not
  by re-authoring every key: the keys were written in screen space, before an edge had a direction.
- D11b: The wrist check (weapons lane, 80 degrees) beat "edge leading at rest": a one-handed weapon at rest
  hangs with the hand continuing the forearm, so its edge faces down and back. On guard the edge is still
  where the knuckles point.
- D11: The right cut's fastest frame has its edge on the travel; two frames after it the edge is still 40-50
  degrees off (the blade turns over late in the arc). The gate judges the fastest frame; the late frames are
  a known softness.
- D12: The heavy right swing still travels on the body's turn with the haft pointing across to the left (the
  short arms cannot point it to the right). Its edge now leads along that turn. A real right-to-left arc for the two-handers needs a redesign of the heavy swings.
- D13: First-person wind-ups cock the weapon up and away inside the frame (blade on screen), not back past
  the edge. The middle keys are unchanged, so melee_contact's FP_MID still matches.
- D14: A light felling blow of weight 0.8 to 1 crumples backward (sits back off the knees); under 0.8 it
  still pitches forward.

### Not done / unverified (round three)

- The bow at full draw on the people lane's new body: not merged here, not seen. Poses are fist targets
  (RigPoseKit maps them), but BOW_DRAWN / BOW_LOOSED need re-solving once the new arm is in.
- test_rig heavy right (head) and test_swing_contact heavy left/right: the 12 % longer gear meets the dummy
  earlier at the tests' old nominal distances. Retuning `reach_m` and the distances with the weapons lane is
  better than bending the swings (requests/prod-combat-anim.md).
- In the right cut the edge is on the travel at the fastest frame but 40-50 degrees off two frames later.
- Per-weapon sheets were shot with the weapons lane's `tools/visual_audit/weapon_sheet.gd`; a curated set
  is in `frames/` (`sheet_*.png`).

## Round four (12-17, late): on the people lane's body

Merged integration 7006dbe1 and 38811281 (the springs' 1/120 s sub-steps; the first-person camera kick now
steps the same way), `claude/prod-weapons` 95999f8f (the `meet` check) and `claude/prod-people` 3f53c0e5 and
fee91415 (the new body). Everything below is solved on that body.

### What a player will notice

- No two-handed weapon passes through the hero's head. The heavy overhead winds up beside and above the
  head with the point high, not back across the crown.
- Third-person cuts land edge first. Through a cut's live frames the fist rolls the weapon about its own
  line so the edge leads the tip's travel. This is the same roll first person makes, so the tip and contact
  do not move (`RigActor._edge_roll`).
- Upper arms stay on their shoulders. A shoulder rolls at most 1.4 voxels toward a far grip. Past that, the
  forward hand slides up the haft toward the rear hand. The two-handed right cut no longer grows the left
  arm out of the chest.
- The bow at full draw keeps both arms on the shoulders. The string comes to the jaw, and the drawing elbow
  is back at shoulder height.
- Out of a fight (NPCs, and the hero while sprinting), the spear, halberd, Dane axe and lucerne are carried
  upright in the right hand like the staff: butt by the foot, head up.
- A held enemy heavy lets its strain go over the blow instead of dropping the hips on its first tick.

### Gates

| test | result |
|---|---|
| test_weapon_fit 3P / 1P | 514/514 / 234/234 (meet 72/72 both) |
| test_shoulder_attach (new: each upper arm within 1.6 voxels of its shoulder joint, every tick of idle, walk, guard, draw, cast and all 8 swings, every archetype and shield) | 302/302 (was 260/302) |
| gear_clearance (overhaul check, soldier kit) | PASS, deepest 1.0 voxel (was 15 pairs, 2.5 deep into the head) |
| the lane's other gates | test_rig 174/174, test_swing_contact 30/30, test_windup_pose_face 98/98, test_bow_draw_pose 8/8, test_figures 95/95, test_anim_events 11/11, test_npc_kits 8/8, test_enemy_telegraph 17/17, test_ride_pose 27/27, test_horse_ride 39/39, test_viewmodel_coverage 96/96 (worst 12.9 %), test_valley_mounts 99/99 |

### Not done / decided

- The player has no "out of a fight" state. `PlayerController` sets `anim.ready` whenever a weapon is held and
  he is not sprinting, so the upright carry shows on the hero only while he sprints (NPCs use it whenever they
  are not alert). Cost of a real one: a combat timer in the controller (ready = armed and (attacked, blocked,
  locked on or was hit within ~6 s)). The animator already blends rest and ready. Every weapon would then go
  to its carry in town, which is a feel change for the combat-feel lane to agree to. Not built.
- In first person the rest hold is the guard hold (same reason).
- Ceilings: upright, the tops stand at 2.02 m (spear), 2.12 m (halberd), 1.69 m (Dane axe) and 1.86 m
  (lucerne); the staff is 1.68 m. The butts ride 0.15-0.27 m off the ground (the grip slide is clamped at
  0.4 m). Only NPCs carry this way, and nothing yet lowers a haft under a low lintel.

## Round five (12-17, night): Dark Souls weight per weapon class

The owner's direction (third person like Dark Souls, one stance per weapon class) drawn for sword and shield, the longsword and the spear.

### What a player will notice

- Sword and shield stand side-on, shield up at the chest and sword low by the hip; out of a fight the sword hangs at the side. The longsword rests on the right shoulder and is held low behind the right hip when ready. The spear is held point forward and low.
- Blows start at the hips, then the shoulders, then the weapon. Every blow takes a real step with feet set wide. The back foot rises onto its toes when the stride stretches it. The follow-through sinks a third (sword) to a half (longsword, light); only heavy two-handed blows and the spear lunge go deep.
- The blade moves at an even speed through the live frames; it no longer jumps a whole arc in one tick.

### Code

- `RigStances.CLASS_SWINGS` / `CLASS_ATTACKS`: per-class keys "<class>_<dir>_<part>" that fall back to the family's key. A stance's `feet` key sets spread, split and back-foot turn.
- `VoxelRig.plant_feet(w, feet, max_sink)`: two-bone leg IK with the soles flat on the ground. The hips sink no more than `max_sink` (0.07 m, or 0.16 m for heavy two-handed blows and the spear thrust). Beyond that the foot steps in. The back foot's heel rises up to 32 degrees.
- `RigAnimator._sample_targets` gives each part of the live window a share of time that matches how far the weapon tip travels in it (`_tip_travel`).
- `rig_pose_kit.gd`: the wrist limit check (fold 72 degrees / sideways 31) searches the elbow circle. `RigActor._wrist_kept` limits the live edge roll.
- `game/tools/combat_anim/capture_class_strips.gd`: behind, side and game-camera (`cam=game`) strips per kit.

### Cost

- `plant_feet`: 25.9 to 33.7 us per figure per tick (test_soles prints it, two runs). Only figures posed every tick plant their feet (`RigAnimator.plant_on`, set from `pose_every == 1`).

### Gates

- test_soles 136/136 (worst 0.002 m; a heel may rise), swing_contact 30/30, relaxed_no_cost 176/176, shoulder 302/302, windup face 98/98, test_rig 174/174 (a cut at the feet hits a leg), npc 8/8, telegraph 17/17, events 11/11, bow 8/8, figures 95/95, ride 25/27 (the people lane's rider legs).
- Still failing: arm_clear on the longsword (the left upper arm 1.1-1.6 voxels inside the torso in the family wind-ups, which have no class key yet) and on the sword's cut from the left (1.8-1.9). weapon_fit: the longsword's edge (30-37 degrees), its ground rule (-22/-36 cm) and grip axis; the Dane axe's edge.

### Not done

- The longsword's own keys for the left, overhead and thrust blows, and the heavy-blow ground rule (stop at 0 to -3 cm). The family wrist keys (80-132 degrees on the right hand). Bow draw at full stretch. Other weapons and the enemies.
- Seen from behind, the spear is hidden by the body while it is pointed at the foe. Lead's call.

## Round six (12-17, late night): arms out of the chest again, the longsword's own blows, rider, drawn step

### What a player will notice

- Arms no longer run through the chest in sword-and-shield, axe, mace and dagger blows. Round five had caused this.
- The longsword has its own left, overhead and thrust blows, and its right blow is redrawn. Both hands stay in front of the chest. At the ready the point goes back past the right hip, only a little down.
- On horseback the rider's legs hang long: the knee is below the hip and the heel under the hip. A drawn one-handed weapon is carried outward and up, clear of the horse's neck and shoulder.
- A blow's lunge stops short of a wall or a foe directly in front.

### Code

- `RigPoseKit._wrist_pole`: to keep the wrist within its limit, it swings the elbow around the shoulder-wrist line. Round five could swing the elbow inward, beside or behind the chest, which put the upper arm through the ribs. That broke test_arm_clear: 80 failures against 0 before, and I wrongly reported it as 12 because my gate script cut off the output. Now an elbow beside or behind the chest may not come more than `ELBOW_IN` (0.4 voxels) nearer the midline. An elbow in front of the chest may still cross it.
- `RigStances`:
  - `great_left/overhead/thrust_*` are new; `great_right_*` is redrawn.
  - The longsword ready and `_R_CROSS_GUARD` hold the hands in front of the belly.
  - `RIDE.blade_r` is new.
- `rig_style_defaults.gd` `ride`: thighs forward and down; knee bend 84.
- `VoxelRig.step_room` and `RigActor._step_room`: while a blow is live, one ray at the waist clamps the drawn hips 3 cm short of what it hits (layers 1 and actor).
- `test_weapon_fit` ground rule: a light blow may go no lower than -2 cm. A heavy two-handed blow (longsword, Dane axe, Lucerne hammer, halberd, spear) may touch the ground with its tip, 0 to 3 cm in.
- New `test_step_room`: reach per class, and the wall check. `test_ride_pose` gains KNEE and SWORD checks; it is built on the creatures lane's drawn-horse version (merged from claude/prod-creatures 6703be70).

### Gates (headless, soldier unless noted)

- step_room 6/6.
- soles 136/136; cost 23.6 us per figure per tick.
- shoulder 302/302.
- swing_contact 30/30.
- test_rig 174/174.
- relaxed 176/176.
- ride 37/37.
- npc 8/8, telegraph 17/17, events 11/11, bow 8/8, figures 95/95.
- arm_clear 295/302: only the longsword, its left arm's line 1.04-1.31 voxels inside the torso (limit 1.0) at the block and early in the wind-ups.
- weapon_fit 3p, 13 of 514 failed:
  - longsword left-blow edge 29-33 deg;
  - longsword overhead ground -10 / -17 cm;
  - longsword heavy thrust point 29 deg;
  - arming sword heavy right edge 63 deg;
  - Dane axe edge 25-36 deg;
  - dagger heavy right edge 65 deg;
  - kite shield heavy right cross.
- windup face 92/98: the one-handed backhand wind-up (`blade left`) and one frame of the staff's storm gesture. Both came from the elbow rule above. Not yet fixed.

## Round seven (12-17, evening; commit be250d41, written up in round eight)

Longsword hands further forward at guard and in the wind-ups, its left blow's edge and the overhead's ground rule; the
spear couched along the right flank (the lead's ruling); the wrist's elbow swing may not lift the forearm further before
the face (`RigPoseKit._before_face`).

## Round eight (12-17, night): hand frames that follow the forearm, the merge with weapons, the first films

Tip: see `git log`; merged `claude/prod-weapons` 9840c504 (their `_edge_roll`, `HAFT_ROLLS`, `_face_turn`, the slanted
grip `RigPoseKit.UNSLANT`, `test_hand_grip`, `tools/gate_batch.sh`, `game/rig/tests/tools/probe_edge.gd`).
`game/actors/player/rig_actor.gd` is this lane's again.

### What was wrong and what changed

- **Elbows before the chin.** Many keys asked for a weapon roll (`up`) that no wrist allows with the elbow where an arm
  hangs. `RigPoseKit._wrist_pole` then swung the elbow 90 to 175 degrees round the shoulder-wrist line, often up before
  the chest and chin, and the elbow jumped 3 voxels in one tick when a blend crossed from a swung key to a natural one
  (the one-handed guard into the backhand wind-up; the longsword's ready into its right wind-up).
- **The cure in the keys:** in the stances (rest, ready, block), the wind-ups and the follow-throughs, `up` now points
  along the forearm of the elbow the pole asks for, so the solver has nothing to swing. Fist places and weapon lines
  (`fist`, `fwd`) are unchanged, so reach and contact are unchanged; only the weapon's roll about its own length and the
  elbow's place moved. 38 right-hand specs changed. The mid keys (the live frames) were NOT changed: their roll is the
  edge, and four keys were put back because the edge or a hit zone suffered (heavy thrust wind and end, heavy right end,
  blade right end).
- **Backhand wind-up (`blade_left_wind`):** the blade is cocked up and back over the left shoulder with the forearm
  straight behind the fist. Face gate 98/98 without an opt-out in the elbow rule.
- **Opened elbows (people lane's rolled sleeves):** `blade_right_wind` 29 -> 51 degrees between upper arm and forearm,
  `blade_thrust_wind` 14 -> 52 (the fist is chambered at the hip, not at the shoulder), `shield_right_wind` 32 -> 58.
  Not done: `staff_wind` (33) and the live frames.
- **Storm gesture:** the raised fist is 1.2 voxels further back and the elbow out to the side; the one face frame is gone.
- **Longsword:** ready fist 0.8 voxel nearer the midline, the overhead's wind-up 0.6.

### Tools

- `game/tools/combat_anim/tp_film.gd`: third-person films through the game's own camera (walk in, draw, the kit's
  three simple-chain blows, the held heavy, guard, roll; `wall=1` adds a lunge at a wall, not yet run). 1920x1080, one
  jpg per game frame at `--fixed-fps 30`. The spear uses the `polearm` chain (thrust, thrust, right; heavy thrust).
- Offline pose maths (not committed; a Python port of `RigPoseKit.arm` with the slant, in the session's scratch folder
  `ca8/kit.py`, `sug.py`, `gen2.py`): prints per key the elbow's place, the solver's swing, the wrist's fold and side
  angles and the elbow angle, and proposes the `up` that needs no swing. Worth porting into `game/rig/tools` as a
  GDScript probe if the next session keeps redrawing keys: it turns a 15 minute queue wait into a second.
- After a merge that adds `class_name`s, run `"$GODOT" --headless --path game --import` once in a gdrun slot before any
  gate or film: without it every test prints "0 checks" (HandMesh, ViewStances not declared). Delete the stray `*.uid`
  and `*.import` files it leaves (`git clean -f -- '*.uid' '*.import'`).

### Gates (merged tree, after the last change; one batch through `tools/gate_batch.sh`)

| gate | result | before (weapons' reading of the merged tree, or be250d41) |
|---|---|---|
| test_windup_pose_face | 98/98 | 92/98 |
| test_arm_clear | 604 checks, 18 failed | 20. Left: longsword heavy overhead (surface 1.68, limit 1.6; the line is now 0.91), Dane axe and war hammer heavy overhead 1.71, spear and halberd overhead 1.75 / 1.88, spear thrust 1.70; soldier and knight alike. All are the forearm's SURFACE; no line fails any more |
| test_weapon_fit 3p | 523 checks, 10 failed | 8. Mine and new: arming sword light right "meet" 31 degrees (from the new right wind-up). Dane axe heavy right 33, heavy overhead 36, light left 25; longsword heavy thrust point 29; bow string hand 6.0 cm; kite and heater "cross" light and heavy right |
| test_hand_grip | 765 checks, 47 failed | 56. Gone: the Dane axe / hammer / spear / halberd right 107. Left: one-handers 84 at RECOVER 0.34 (right) and 83 to 91 at ACTIVE 0.28 (left); longsword 87, 88, 101 at WINDUP 0.14 to 0.17; two-handers 85 (right) and 95 to 98 (overhead) in the wind-up; left hands 82 to 86 |
| test_swing_contact | 30/30 | 30/30 |
| test_rig | 174/174 | 174/174 |
| shoulder 302/302, soles 136/136 (26.7 us), telegraph 17/17, relaxed 176/176, step_room 6/6, ride 37/37, events 11/11, bow 8/8, npc 8/8, figures 95/95, fp_ribbon 197/197 | green | green |

### What the films show (my own reading of the strips; none of this is good enough for `main` yet)

- **Spear: still wrong from behind.** At the ready only the top third shows, beside the right arm, and it is
  foreshortened because it points along the camera. In the thrust itself it is hidden by the body. In every recovery
  it swings out level to the LEFT at shoulder height, which reads as a sideways swipe. The thrust does not read as
  going out along the right side. Next: move the couch outward (rear fist further right and lower, point 15 to 20
  degrees out to the right of the camera's line), and give the recovery a key of its own so it comes back along the
  thrust's line.
- **Sword and shield:** at the ready the sword cannot be seen from behind at all (it is before the body); the wind-up
  reads; in the cut the shield swings far out with the body's turn; in recovery the sword is a stub level at the hip.
- **Longsword:** the ready reads (blade down and back at the right). In the heavy overhead the blade lies flat across
  the top of the helmet for several frames.
- **Dane axe:** reads best; the heavy overhead is big and clear. The haft lies level to the left in guard and recovery.
- **Dagger:** he stands square with both arms held out from the sides, the dagger upright: not the low, forward,
  deep-kneed stance of the direction.
- **Bow and staff:** drawing or casting switches the game camera to the aim view, and the shoulder and arm fill the
  frame (camera lane). Outside it the arms are held stiffly out.
- The films stand by a market stall with a barrel before the hero; he should stand in the open with a dummy.

### Not done (in the lead's order)

- Item 2: longsword surface 1.68 (heavy overhead), Dane axe follow-through edge, kite / heater "cross".
- Item 3: the spear's look (above); the same carry for the halberd.
- Item 4: elbows in the live frames. Item 5: the mid keys' wrists; the bow at full draw (6.0 cm).
- Item 6: the wall lunge frame (`tp_film.gd wall=1` is written, not run).
- The edge change one tick before the peak (sword, ticks 66 to 67) and the war hammer's snap at commit on a held
  heavy: not looked at.
- **A finding for the lead:** a thrust with the arm straight behind the point needs the blade 150 to 170 degrees from
  the forearm; the fist holds the handle at 90 plus the 15 degree slant, and the wrist may give 31 more: 136 at most.
  So every straight-arm thrust key breaks the wrist limit by construction, and the solver bends the elbow out to make
  up for it. Either thrusts are drawn with the elbow out and the fist before the breastbone (less reach: tell
  combat-feel in metres), or thrusting weapons get a steeper slant in the hand.

## Round nine (2026-12-17 night): stances that read from behind, the shield arm, the step

Films: `films_combat_anim_r9/` beside the worktrees (not in the repo): `tp_<kit>.mp4` and `strip_<kit>.jpg` for twelve kits
(sword and heater, kite, buckler, lone sword, longsword, spear, halberd, Dane axe, war hammer, dagger, bow, staff), each filmed
in the training yard 2 m before the timber post with the game camera, then a lunge at a wall, then turned to the camera on guard
and with the weapon carried. `side_<kit>.png` are side views of one heavy blow (the step shows there).

What changed:

- **Ready stances** (`RigStances`): sword and board bladed 30 degrees with the board before the left side and the sword at the
  right hip, blade up and out past the shoulder (`_R_SWORD_HIP`, `_L_SHIELD_FORE`); dagger low and bladed, the blade out past the
  right hip; spear and halberd couched outward (`_R_SPEAR_COUCH`: rear fist low at the right flank, point 20 degrees right of the
  camera line and 12 up); Dane axe and war hammer at port arms, head out past the left shoulder; bow and staff with bent, hung
  arms. One-handed weapons out of the fight are carried bent-armed, head up and forward (`_R_CARRY_UP`), not hung.
- **The shield arm in cuts**: the board's keys (`shield_right_*`, `shield_left_*`) carry a left arm of their own and the hips'
  turn is scaled by `RigAnimator.SHIELD_YAW_K` (0.35), so the board stays before the body: 5 / 26 / 17 cm from its guard place
  at wind / mid / end of the right cut (34 / 26 / 49 before). The backhand's wind-up is the one place it yields (40 to 50 cm,
  down and left): a backhand cannot be wound across a board. A buckler takes the lone sword's keys.
- **The blow's body no longer snaps square**: a keyed swing's first and last key are now the stance WITH its body turn
  (`_stance_body`), and the stance layer's body share is off while a keyed swing runs. Before, every blow began and ended with
  the hips square, which swung a couched spear level to the left in each recovery.
- **A key for the way home** (`<class or family>_<dir>_back`, `RigAnimator._key_back`, at `BACK_AT` 0.5 of the recovery):
  `shield_right_back` (the blade drawn back low on the right of the board) and `spear_thrust_back` (back along the thrust line).
- **The step** (`RigAnimator._step_target`, `_step`; `VoxelRig.plant_feet(..., step)`): the lead foot goes out 0.36 m on a light
  blow and 0.52 m on a heavy one (dagger 0.8 of that, thrusts 1.15), lifted 7 cm on the way, and comes home in the second half
  of the recovery. It is applied after the sink is settled, so it never lowers the body, and it is clamped by `step_room`.
  `test_soles` allows the lifted foot while `0 < step_w < 1`.
- **The thrust grip flag**: `grip = "thrust"` on 14 keys, read as `RigAnimator.thrust_grip` (0..1). The ask to the weapons lane
  is in `requests/weapons.md`. `test_hand_grip` prints such blows as WAITING and does not count their ticks.
- Tools: `tools/combat_anim/stick.py` (stick figures of any stance or key from behind and from the side, offline, in a second)
  and `strip.py` (close strips from a film's frames).

Gates (only those the change touches; the whole list was not run):

| gate | now | round eight |
|---|---|---|
| test_soles | 136, 0 failed | 0 |
| test_step_room | 6, 0 failed | 0 |
| test_swing_contact | 30, 0 failed | 0 |
| windup_pose_face | 98 passed | 98 |
| test_shoulder_attach | 302, 0 failed | 0 |
| test_rig | 174, 0 failed | 0 |
| test_arm_clear | 604, 22 failed | 18. New: the spear's and halberd's LIGHT overhead (surface 2.19, was under the limit) and their heavy overhead is worse (2.09, was 1.75 to 1.88): the couched ready starts them with the left arm nearer the chest. Neither is in a chain. |
| test_weapon_fit 3p | 523, 11 failed | 10. New: buckler light right "meet" 31 degrees (it now cuts as the lone sword, which fails the same). Kite and heater "cross" on the right cut are still there |
| test_hand_grip | 765, 42 failed, 0 waiting | 47 |

### Round nine, second session (2026-12-18, taken over after the usage limit)

Committed the first session's work as it was filmed (34fc08f0), then:

- **Longsword overhead** (`great_overhead_wind`): the point now rises steeply (55 degrees) back over the right shoulder from the
  same fist place. Through the held heavy the blade used to lie flat across the top of the helmet: the body's coil turned the
  backward-pointing blade into a crosswise one.
- **Dane axe and war hammer guard** (`heavy_2h` block): port arms raised and pushed out, the haft rising 40 degrees across the
  chest, not level to the left.
- **Port arms** (`heavy_2h` ready) lowered from 44 to 35 degrees: at 44 the haft hand crossed the face in the blend into the
  heavy overhead and right wind-ups (windup face 94/98; now 98/98).
- **War hammer face turn** (`RigActor._face_turn`): it turns on real time (`FACE_TURN_S` 0.3 s) from the tick a held swing
  becomes heavy (hold past `ActionFSM.HOLD_T`), not on clip time. The clip is already at its held coil then, so the old
  turn snapped half round in one tick.
- **Tried and taken back:** (a) locking a two-edged blade's leading edge once the cut is live (item 7, the edge change one
  tick before the peak): weapon_fit's edge/meet went from 11 to 54 failures, so the switch is needed as it is. The tick-66
  flip is still there. (b) Wide feet at the two-handed ready: test_rig hit_zones failed (the heavy thrust landed on a leg).
- **Merged** prod-weapons 59999d48 and integration abe8c832. The one conflict was in `living_valley.gd`: integration moved
  the swing into `combat/dungeon_fight.gd`. I took integration's file, moved the weapons lane's trail `lens` line into
  `dungeon_fight.gd`, and kept its arrow `show_from` lines.

Films: `realm_claude/films_combat_anim_r9/` (`tp_<kit>.mp4`, `look_<kit>_a.jpg` ready, light blow, front; `look_<kit>_b.jpg`
heavy, guard).

Gates (final tree; one batch each, only those the change touches):

| gate | now | round nine start |
|---|---|---|
| windup_pose_face | 98/98 | 98 |
| test_weapon_fit 3p | 523, 11 failed (the same 11) | 11 |
| test_arm_clear | 604, 20 failed | 22. Dane axe and hammer LIGHT overhead now pass. Longsword light overhead is new at 1.75 (steep wind); heavy 1.71 |
| test_hand_grip | 765, 46 failed | 42. New: Dane axe and hammer right wind-up 90 (blend from the lower port arms); longsword overhead 101 -> 115 at WINDUP 0.17 |
| test_rig | 174/174 | 174 |
| test_swing_contact 30/30, test_step_room 6/6, test_soles 136/136 (25.5 us), test_shoulder_attach 302/302, fp_ribbon 197/197 | green | green |

What the final films show (opened myself, `look_*`): the longsword's held overhead now stands up and back over the right
shoulder (no longer flat on the helmet); the axe's guard rises across the chest with its head up; port arms shows the head
past the left shoulder from both sides; sword and board read from behind and the front. Still wrong: the bow's string hand
is held stiffly out from the side in ready (behind and front); the longsword's blade is hidden behind the body in guard;
the arming sword's heavy overhead wind-up points the blade at the camera (a stub from behind); the two-handers stand
square-footed at the ready (wide feet broke hit_zones); the player has no out-of-fight state, so `front_rest` films the
ready stance. Item 7's edge flip (ticks 66-67) is not fixed. Kite, buckler, halberd, hammer and lone-sword films are from the
first session's run (`tp_*.mp4` of 23:13); the final run filmed seven kits.

## Round ten (2026-12-18)

Pictures: `realm_claude/films_combat_anim_r10/` — `sheet_one_handed.jpg` and `sheet_two_handed.jpg` (one row per kit: ready
from behind, the held heavy wind-up, guard, front ready, front relaxed carry), `look_axe_*`, `look_spear_*`, `tp_<kit>.mp4`.
`tools/combat_anim/kitsheet.py` makes the sheets.

- Sword overhead wind (`blade_overhead_wind`): point up and back, 58 degrees; from behind the blade stands over the right
  shoulder (it pointed at the camera).
- Longsword guard: a high guard at the right, the blade upright above the right shoulder (it hid behind the body).
- Bow ready: the string hand hangs easy at the right hip (`_L_GUARD` mirrored); it stood out stiffly.
- Dagger ready: the free hand is up and forward at the breast. The blade still reads sideways from the front (the bladed
  trunk turns it): not fixed.
- Two-handers' ready: feet staggered front to back (`_FEET_STAGGER` 0.4 / 4.0 / 30). Wider (0.6 / 6.0) failed hit_zones
  again. The stagger is subtle in the films.
- Out of a fight: `CombatReadiness` (relaxed unless a cue in the last 6 s or a foe within 12 m) was already in place;
  `tp_film.gd` now turns it off for the `front_rest` shot, so the films show the real relaxed carry for the first time.
  Sword and board: the sword low at the side, point down, the shield on the arm at the hip. Dane axe and war hammer: on the
  right shoulder, as the longsword (they stood upright like a staff). Spear and halberd: upright. Bow: in the left hand,
  down. `test_relaxed_no_cost` 176/176. The people lane's walk with a carry was not looked at.
- Merged prod-weapons 4aa299b4. Wired the thrust grip (`RigPoseKit.arm` turns the hand by `VoxelGear.unslant(thrust)`;
  `RigAnimator` puts `thrust` into the right arm's spec; `RigActor._pose` calls `rig.set_thrust_grip`). Applied the Dane
  axe's `rest_roll` in `_face_turn`, let go by `attack_w`: from behind and the front the head's face now shows at the
  ready. `test_hand_grip` counts thrust ticks again (`THRUST_WAITS := false`, the lead's word).
- Item 3 (the edge flip): probe_edge on the arming sword shows the two-edged switch late in the live frames, not before the
  peak: right cut at t18 (27 m/s, after the 40 m/s peak at t14), left cut at t19. It is the wrist limit at the arc's end
  choosing the other edge. Not fixed: moving the choice into the wind-up needs either the keys' roll redrawn so one edge can
  be held to the end, or a look-ahead in `_edge_roll`.
- Item 4: the Dane axe and hammer right wind-up (90 at WINDUP 0.17): a rear fist cocked nearer the chest cleared the wrist
  but put the haft hand across the face (face 96/98) and the left upper arm into the chest on the right blows (arm_clear
  20 -> 36); reverted. Not fixed. Forearm surfaces (longsword light overhead 1.75, spear and halberd 1.70-2.19): not changed.

Gates (final tree 44224067): windup face 98/98; weapon_fit 3p 10 failed (Dane axe light left edge now passes); hand_grip
777 checks, 48 failed, 0 waiting (no right-hand thrust failures; left hand: spear thrust 87, halberd thrust 80); arm_clear
20; test_rig 174/174; relaxed 176/176; soles 136/136; shoulder 302/302; swing_contact 30/30; fp_ribbon 197/197.

## Round eleven (2026-12-18)

Pictures: `realm_claude/films_combat_anim_r11/` (`sheet_one_handed.jpg`, `sheet_two_handed.jpg`, `tp_<kit>.mp4`), made with
`tp_film.gd` and `tools/combat_anim/kitsheet.py` as in round ten.

- **Free arms at ease** (`_L_HANG`): the free arm hangs nearly straight (elbow about 145 degrees), the hand by the thigh a
  little forward; it was a level forearm with the fist on the hip (wrist 6.0, 2.2, 1.2). Every relaxed carry that uses it
  changes (lone sword, dagger, longsword, Dane axe, hammer, spear, halberd, staff).
- **Lone sword** (`blade_1h`): at ready the fist is forward of the right hip with the elbow by the side and the point at the
  foe (`_R_POINT_FWD`), the free hand wards before the left hip (`_L_WARD_LOW`; at the dagger's height, `_L_WARD`, it
  crossed the face in the wind-ups from the front-left, face 86/98). Out of a fight it carries as the sword behind a board
  (`_R_SWORD_SIDE`, low at the side). The first `_R_POINT_FWD` (fist 5.4 forward) crossed the face from the right
  three-quarter in the overhead blend; it is now 4.0 forward, 6.8 out.
- **Spear and halberd couch** (`_R_SPEAR_COUCH`): fwd (0.75, 0.28, 0.60), the point about 8 degrees right of the foe and up
  to his chest (was 20 degrees right, 12 up). The rear fist and the couch from behind are as they were.
- **Dagger**: fwd (0.45, 0.45, 0.77), the point turned in at the foe (was 0.15, 0.55, 0.82).
- **Two-handers' stagger** (lead's ruling): `_FEET_STAGGER` 0.6 / 6.0 / 35. hit_zones then failed: the heavy thrust met the
  FRONT THIGH's box (0.86-0.89 m), not the torso. The heavy thrust (`heavy_thrust_*`) is raised along its own line: fists
  0.4 / 1.4 / 1.4 higher (wind / mid / end) and the blade 8 degrees up (fwd y 0.08 throughout; mid and end were -0.06).
  Tried on the way: the aim alone (fwd up) did not lift the contact (0.85-0.87 m); a wind-up fist 1.2 higher put the haft
  hand across the face (face 94/98); mid/end aimed 10 degrees above the wind-up's line failed the Dane axe's light thrust
  (point 28 off its motion). No hurtbox was changed.
- **Dane axe and hammer right wind-up** (`heavy_right_wind`): rear fist 0.8 higher (y 2.4) and the hand rolled 20 degrees
  about the haft. The 90 at WINDUP 0.17 is gone (the arm ran straight in the blend from port arms and the hand folded;
  found offline with `kit.py` blends). hand_grip 48 -> 41.
- **Spear overhead** (`spear_overhead_wind`, new class key): as `heavy_overhead_wind` but the free hand goes out FORWARD of the
  left hip (z 5.2, was 2.8); from the couch it swept through the chest. arm_clear 20 -> 12 (spear and halberd overheads pass).
- **Edge look-ahead** (`RigActor._plan_edge`): when a two-edged cut's ramp begins, the body is posed at 9 clip times through
  the live frames (no edge roll while planning, `_edge_planning`), and the edge whose roll the wrist can give best (later
  samples weighed more) is chosen; then the tick is re-posed. **The switch is kept as a fallback, and here is why** (probe
  on the arming sword, both versions): the right cut does NOT flip; its "meet 31" at t18 is the wrist running out (edge 31
  off with the same edge in both the old and the new code). The left cut (backhand) needs the other edge from t19: the
  backhand's end key holds the trailing edge forward with a natural wrist (offline: turning that hand over to keep the
  edge puts the elbow up by the head, fold 46 side 35). Holding the planned edge to the end left the FLAT leading at t19-20
  (22 m/s) and failed the longsword's heavy left (34): weapon_fit 11. With the fallback switch: 10, the same list as round
  ten. To lose the flip the backhand's end key must be redrawn (a different cut, not a roll), and the right cut's meet 31
  needs the end key's wrist room, which offline is already past the limit (side 83 at `blade_right_end`).

Gates on the final tree (e1236171): windup face 98/98; weapon_fit 3p 523, 10 failed (the round ten list); hand_grip 777,
41 failed (48); arm_clear 604, 12 failed (20; left: longsword light/heavy overhead 1.75/1.71, Dane axe and hammer heavy
overhead 1.71, spear light/heavy thrust 1.70, each in soldier and knight); test_rig 174/174; relaxed 176/176; soles 136/136;
shoulder 302/302; swing_contact 30/30; fp_ribbon 197/197. Not run: test_step_room, npc_kits, ride (untouched paths).

What the round eleven sheets show (opened myself; `look_front_ready.jpg` is a close crop of four front-ready frames):
- Fixed: no fist on the hip in any relaxed carry; free arms hang (lone sword, dagger, longsword, Dane axe, hammer, spear,
  halberd). The lone sword's ready holds the blade out before the right hip with the free hand up at the left breast.
- **Not fixed: spear and halberd from the front.** The shaft still runs out to his right at roughly 50 degrees off the
  camera line, the head at belt to chest height. The plan's sum (trunk turned 60, so fwd x/z sets 60 - atan(x/z)) does not
  match the picture, where the chest is nearly square to the camera. Next: measure the torso's real yaw at the front
  shot (or the shaft's world direction) in Godot before turning `fwd` again.
- Dagger from the front: the blade is foreshortened toward the camera now; it is small and hard to read at this distance.
- The lone sword's ready blade still points out to his right and down from the front, not at the camera.

## Round twelve (2026-12-18)

Pictures: `realm_claude/films_combat_anim_r12/` — `sheet_one_handed.jpg`, `sheet_two_handed.jpg` (a new column `front_far`: the
same guard with the boom at 4.5 m), `look_front_ready.jpg` (spear, halberd, dagger, lone sword; top front_ready, bottom
front_far), `facing.txt` (the film's FACING lines), `tp_<kit>.mp4`.

1. **Measured first.** `game/rig/tests/tools/probe_facing.gd` (headless) and a `FACING` line in `tp_film.gd` at each front shot:
   actor yaw = face_yaw = 0, camera on his facing line (yaw 0, 4.0 m from the head, 4.5 m in front_far), looking straight at
   him, no lock-on. So the front shot is honest: it looks from where a foe would stand. Yaw from his facing (+ = his right):
   spear and halberd trunk +60, weapon +8, pitch +19; lone sword trunk +8, weapon +15; dagger trunk +34, weapon +31 (was +5).
   The "50 degrees" in the picture is the point 1.2 m nearer the lens and 0.46 m to his right, with the rear fist behind
   his right hip: the shaft is short in depth and reads sideways even at +8. front_far reads the same.
   Tried turning the keys in: spear to 0 and the lone sword to 0, then both halfway (+4, +8). Spear at 0: arm_clear
   12 -> 14 (the haft hand into the belly on the thrusts), the spear and halberd right recovery wrists at 80. Halfway: still
   14. Lone sword at 0 or +8: face 96/98 (the fist crosses the face from the right three-quarter in the overhead blend).
   **Taken back: the keys stay at +8 and +15.** Turning further needs the thrusts' haft hand and the overhead blend
   redrawn with them.
2. **Lone sword ward** (`_L_WARD_LOW`): wrist (5.2, 3.6, 6.2), about 20 cm before the chest, the hand angled open to the
   foe. At wrist height 4.6 it crossed the face from the front (face 86/98).
3. **Dagger:** fwd (0.05, 0.35, 0.94): about 30 degrees right of the foe and 20 up (measured +31); its length now shows.
4. **The backhand's end** (`blade_left_end`): a true backhand. The arm is out at the right at shoulder height (fist -9.0, 5.6,
   3.0), the blade 20 degrees right of the trunk's front and level, the hand turned so the edge that led still faces the
   sweep (up (0.94, 0, 0.34); before, the trailing edge faced forward). Probe on the arming sword: left cut edge 0-7 degrees
   from t13 to t20 with no change of edge (it changed at t19 before); heavy left 0-13. weapon_fit still 10, the same list.
   hand_grip 41 -> 35: the one-handers' backhand wrists pass (84-91 before). The fallback switch in `_edge_roll` stays.
5. **Arm surfaces:** not fixed. The spear thrust's wind-up was moved (rear fist 0.6 in, point up) and made it worse
   (2.26, and the left wrist 107); taken back. Longsword overheads (1.75/1.71), Dane axe and hammer heavy overhead (1.71) and
   spear and halberd thrusts (1.70) are as they were.

Gates on the final tree a0d423a2 (the film's tree): windup face 98/98; weapon_fit 3p 523, 10 failed (the round ten list);
hand_grip 777, 35 failed; arm_clear 604, 12 failed; test_rig 174/174; relaxed 176/176; soles 136/136; shoulder 302/302;
swing_contact 30/30; fp_ribbon 197/197.

## Round thirteen (2026-12-18)

Pictures: `realm_claude/films_combat_anim_r13/` — `look_front_ready.jpg` (spear, halberd, lone sword, dagger; top front_ready,
bottom front_far; `tools/combat_anim/closeup.py`), `sheet_one_handed.jpg`, `sheet_two_handed.jpg` (the bow's heavy cell is now the
held draw, cropped from the aim camera), `facing.txt`, `tp_<kit>.mp4`. Merged integration cd896c90 first.

**Measured how the weapon AIMS, not only which way it lies:** `game/rig/tests/tools/probe_aim.gd` prints, at the ready and
through blows, the tip and both fists (right, height, ahead from his feet) and where the weapon's line crosses the plane 2 m
ahead (the foe), against his chest. `tools/combat_anim/aim.py` draws a hold from where the fists and the target should be in
the world and writes the torso-frame key (offline, kit.py's solver; Godot's probe has the last word).

1. **Spear and halberd, drawn as a set at the foe.** Guard (`_R_SPEAR_COUCH`): rear fist just before the right hip (0.27 m
   right, 1.00 m high, level with the hip), lead hand 0.37 m ahead on the haft, the point on the line to a target 2 m ahead on
   his centre line at 1.35 m: probe at 2 m, 0.09 m left of centre, 1.36 m high (was 0.56 m right and 1.68 m high, i.e. parallel
   to his facing and out at his right). Trunk still bladed 60. The first version aimed at his own chest (1.11 m: the hero is
   short); from the raised third-person camera the point then dipped toward the ground in front of him, so the target was
   raised to a grown man's chest. Thrusts (`spear_thrust_wind/mid/end/back`): drawn back, driven and drawn home on the guard's
   own line, trunk squaring from 70 to 40 degrees as he steps, the rear fist staying right of the centre line. Light thrust
   meets at 1.2 m high on his centre line; the heavy one's held coil swings the point 0.4 m right (the body's extra coil) and
   it strikes at 0.9 m, 0.1 m right. Overhead: the wind-up is as before; its way home has its own key
   (`spear_overhead_back`): hauled onto the guard's line with the point low at the foe's knees, then up to the guard.
   The old arm-in-belly is re-solved, not avoided: the haft hand no longer comes back across the belly because the rear fist
   never crosses the centre line. arm_clear for spear and halberd 0 (was 4 + 2), hand_grip 0 (was 8: overhead r 98, thrust l 82-88).
2. **Lone sword** (`_R_POINT_FWD`): the point turned in at his chest 2 m ahead (probe: 0.04 m left, 1.15 m high; was 0.81 m
   right). Its overhead wind-up has a key of its own (`lone_overhead_wind`, `CLASS_SWINGS` blade_1h -> "lone"): the fist drawn
   further out and back on the way up (from the turned-in ready the family's wind-up carried the fist across the face).
3. **Ward hand** (`_L_WARD_LOW`): forward of the belly, just left of his centre line, back of the hand turned to him so the
   palm faces the foe (wrist (4.0, 2.8, 6.4)). Higher or more central it crossed the face in the overhead blend: (3.0, 3.4, 5.6)
   face 96/98 at -15 degrees, (3.8, 3.0, 6.2) at +15.
4. **Arm surfaces.** Longsword overhead (`great_overhead_wind`): fists a voxel forward, blade steeper (65 degrees, fwd
   (-0.30, 0.90, -0.30)): the left hand on the grip rises before the chest instead of swinging back into it (1.75/1.71 -> pass);
   its wind-up wrist (already failing) went 115 -> 120. Dane axe and war hammer heavy overhead (`heavy_overhead_wind` l): the
   free hand waits further out to the side, (10.4, 0.8, 3.3) (1.71 -> pass). Tried: forward of the hip as the spear's (arm
   passed, but its way off the haft at port arms crossed the face, 94/98), (10.0, 1.0, 3.6) (face 96/98), (10.2, 0.6, 3.0)
   (surface 1.63). The hammer's left wrist at ACTIVE 0.42 now fails light and heavy (82-84; light only before).
5. **Bow** held heavy in the sheet: `kitsheet.py` takes the held full draw (`bowdraw`, the aim camera, cropped to him).

Gates (final keys for every kit but the polearm on 8da8c727, all of them; spear and halberd raised on a8810c40, then rerun
for what they touch): windup face 98/98; weapon_fit 3p 523, 10 failed (the round ten list); hand_grip 777, 28 failed (35);
arm_clear 604, 0 failed (12); test_rig 174/174; relaxed 176/176; soles 136/136; shoulder 302/302; swing_contact 30/30;
fp_ribbon 197/197. On a8810c40 rerun: arm, grip and fit for spear and halberd (0, 0, 0), test_rig, swing, soles, shoulder
(all green). Not rerun there: face (no polearm case), relaxed and fp_ribbon (rest and first-person keys untouched).
Note: in single-kit runs (`only=great_dane_axe`) the Dane axe's light thrust reads 25.0 (limit 25) on this merged tree with or
without this round's free-hand change; in the full list it passes. Borderline, not from these keys.

## Round fourteen (2026-12-18)

Pictures: `realm_claude/films_combat_anim_r14/` — `look_front_ready.jpg` first (spear, halberd, lone sword, dagger; top
front_ready, bottom front_far), `sheet_one_handed.jpg`, `sheet_two_handed.jpg`, `strip_<kit>.jpg`, `tp_<kit>.mp4`,
`facing.txt`. Raw frames deleted. Keys on 0207813d; integration 4881c47a merged first, then 6453f306 (merge 65b299aa).

1. **Lone sword** (`_R_POINT_FWD`): hilt just right of his centre at the belt (probe: fist 0.21 m right, 0.97 m high,
   0.34 m ahead), elbow down by the side (pole (-0.4, -1, -0.3)), point on the line to 1.50 m at 2 m (was 1.15 m, and
   0.81 m right before round thirteen). The hilt cannot sit ON the navel with the elbow under it: the forearm would have to
   run on in the blade's line and the wrist reads 120 (tried fist (-1.6, 2.4, 5.0): idle/walk/every wind-up wrist 120-131).
   `lone_overhead_wind` redrawn for the new start: fist (-10.4, 10.8, -0.6), head turned 27 (was 18). Tried: head 30 (the left
   forearm met the face at +45), head 24 (hand_r at -75 in the blend), fist (-11.0, 9.6, -1.0) (fist only 0.08 m over the
   shoulder; wrist 85). Face 98/98.
   **Still wrong on the picture:** from the front camera, which stands above his eye, a point coming at the lens below eye
   level still reads as hanging down-left, though its line rises to 1.5 m. Only a point above the camera's eye would read "up".
2. **Spear and halberd guard** aimed at 1.52 m at 2 m (probe; was 1.36). Thrusts unchanged: they still strike at the chest.
   **Hands 0.39 m (spear) and 0.45 m (halberd) apart, not 0.55:** the rig slides the lead hand only back from the weapon's
   `GripL` marker (0.375 / 0.4375 m up the haft; weapons lane data). Measured what-if with GripL at 0.60 m
   (`probe_aim.gd grip_l=0.6`): 0.61 m apart, lead hand 0.08 m right of centre, 0.57 m ahead. Asked in `requests/weapons.md`.
3. **Halberd blade plane**: measured, the head's flat already stands vertical along the haft, i.e. along the line to the foe
   (item axes in the probe). From the front camera the haft is seen at a slant, so the head still reads as a cross over his
   belly. Rolling it 90 degrees from the hand bends the rear wrist 110 (aim.py). Not solved; turning the head on the haft
   would be the weapons lane's.
4. **Ward hand** (`_L_WARD_LOW`): wrist (4.2, 2.8, 5.0), back of the hand to him (out (-0.2, 0.3, -0.93)), elbow low.
   **Still wrong:** on the picture the open hand lies flat across the belly, fingers to his right, not up. Fingers up needs the
   forearm upright (wrist-only specs continue the forearm), which needs the wrist higher; higher crossed the face in r13.
5. **Heavy spear thrust held wind-up**: the polearm thrust no longer turns the trunk about the spine, neither in the held
   coil's deeper wind (`_scaled(..., keep_yaw)`) nor in the body share (`RigAnimator._on_line()`); it still sinks, leans and
   steps. Probe: the held point stays 0.10-0.20 m right of centre through t18-t60 (was 0.4-0.66 m).
6. Disk: frames_r13 was already gone; frames_r14 deleted after the films (films 194 MB).

Gates on 0207813d (full lists): windup face 98/98; weapon_fit 3p 523, 10 failed (the round-ten list); hand_grip 777, 28
failed (same list as r13); arm_clear 604, 0 failed; test_rig 174/174; relaxed 176/176; swing_contact 30/30; soles 136/136;
shoulder 302/302; fp_ribbon 197/197. After merging 6453f306 (65b299aa): face 98/98, arm 0, grip 28, fit 10, test_rig 174/174;
relaxed, swing, soles, shoulder, fp_ribbon not rerun. (The first post-merge make_styles wrote an empty default.tres while
C: was full, 1.6 GB free, other lanes' files; restored from git and regenerated identical, then the gates were rerun.)

### Where I stopped (round fourteen)
Hand-back written to `realm_claude/requests/lead_combat-anim_r14.md`. Open: GripL at 0.60 m (weapons), halberd head turned on
the haft (weapons), ward fingers-up (needs a face-safe upright forearm: try an elbow key lower and further forward with the
wrist at (4.2, 3.4, 4.6) and rerun face), the front camera's height for "point up" reads.
