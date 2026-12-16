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

## Not done yet / in progress

First-person view-model parity, the frame strips from the running game, and the CI gates are in progress. See the
sections added below as they land.
