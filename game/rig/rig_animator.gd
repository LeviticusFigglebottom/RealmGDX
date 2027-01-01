class_name RigAnimator
extends RefCounted
## Procedural animation for a VoxelRig, in layers, from a RigStyle's data:
##   1. base: idle breathing / walk / run (a phase-driven gait), turning on the spot (feet shuffle),
##      crouch, sit (bench or ground), air (jump -> fall), landing squash;
##   2. stance: the weapon family's ready (or carry) pose on the arms;
##   3. action clip from the ActionFSM (attacks, shove: upper body; dodge, stagger, death: full body),
##      blocking, and a short cross-fade whenever the clip changes;
##   4. aim pitch into torso and head; 1st-person arm lift; additive hit reactions;
##   5. death topple ("ragdoll-lite": the body falls about the feet under gravity, limbs lag on springs);
##   6. seated hand actions in VoxelNpc's vocabulary (drink, wipe, talk, strum, dice, sleep);
##   7. (M2) stance overlays (guard / flow / press, COMBAT §5, blended over the 0.3 s switch), the yield
##      kneel, and `authored` (a kit figure's pose as its builder drew it, e.g. the seated patron at
##      rest), blended in by authored_w.
## Set the inputs, then evaluate(dt) -> pose (radians) for VoxelRig.set_pose().

## Beats only the animator sees (the coil reached, full draw, the body landing); RigActor relays them as anim_event.
signal event(kind: StringName, extra: Dictionary)

const S := 1.0 / 16.0
const UPPER := [&"torso", &"head", &"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l",
	&"shoulder_r", &"shoulder_l"]
## Keys a pose REPLACES (blended toward) rather than adds: the arm bones and the shoulders' roll (voxels).
const ARMS := [&"upper_arm_r", &"lower_arm_r", &"hand_r", &"upper_arm_l", &"lower_arm_l", &"hand_l", &"shoulder_r", &"shoulder_l"]
## Stances held in two hands: the left fist closes on the weapon's GripL (VoxelRig gear_ik).
const TWO_HAND_STANCES: Array[StringName] = [&"blade_2h", &"heavy_2h", &"polearm"]
const LIMP := [&"upper_arm_r", &"lower_arm_r", &"upper_arm_l", &"lower_arm_l", &"head"]

const FOOTSTEP_NONE := 0
const FOOTSTEP_LEFT := 1
const FOOTSTEP_RIGHT := 2

const WEAPON_STANCES: Array[StringName] = [
	&"blade_1h", &"blade_2h", &"heavy_2h", &"polearm",
	&"dagger", &"bow_draw", &"staff_channel", &"shield_guard", &"fists",
]

var style: RigStyle
var fsm: ActionFSM

# ---- inputs (the actor sets these every tick) ----
var speed := 0.0              # horizontal speed, m/s
var local_vel := Vector3.ZERO # velocity in the figure's frame (+z forward): strafing turns the gait sideways
var vy := 0.0
var on_floor := true
var crouch := false
var sit := &""                # &"" | &"sit" | &"sit_ground"
var action := &""             # seated hand action
var yaw_rate := 0.0           # rad/s
var aim_pitch := 0.0          # rad, + = looking up
var aim_off := Vector2.ZERO   # where a shot, a cast or a throw goes: rad to the left of the body's front, rad up (the actor's, each tick)
const BLOW_S := 0.18           # his cloak makes room for hips and legs on guard and in a blow, and falls back (VoxelRig._cloak_hangs)
var _blow_w := 0.0
var aim_w := 0.0              # how far the body is turned and bent along it (RigAim)
var look_yaw := 0.0           # rad, + = to the figure's left: the head (and the trunk a little) turned to someone in a talk
var _look := 0.0
var family := &""             # &"blade" | &"heavy" | &"" (unarmed) | Phase 6 families
var ready := true             # weapon raised (else carried low)
var low_carry := false        # out of a fight under a low lintel: an upright haft is tipped forward (CombatReadiness)
var low_w := 0.0              # low_carry, smoothed
var fp := false               # seen from the 1st-person camera (lift the arms into view)
var stance := &""             # &"guard" | &"flow" | &"press" | &"" (none)
var authored := {}            # bone -> Vector3 radians: the figure as its builder drew it (RigParts authored_pose)
var authored_w := 0.0         # 1 = stand exactly as authored (kit figures at rest)
var plant_w := 0.0            # how far the feet are set flat on the ground this tick (VoxelRig.plant_feet)
var plant_on := true          # Player-Deep, NPC-Cheap: a far villager posed at a low rate skips the leg solve
# ---- Phase 5/6 locomotion feel & upper-body stance inputs ----
var move_bank_rad := 0.0      # lateral lean/banking angle into turns & strafes (rad)
var torso_lead_rad := 0.0     # subtle torso yaw lead toward target heading during turns (rad)
var sprint_blend := 0.0       # 0..1 eased sprint ramp from RigActor
var landing_impact := 0.0     # 0..1 landing impact severity from RigActor
var weapon_stance := &""      # optional explicit weapon-family stance (WEAPON_STANCES)
var bow_draw_weight := 0.0    # 0..1 bow draw depth when weapon_stance == &"bow_draw"
var guard_side := &""         # directional style: the side the raised guard meets (&"" = the stance's own block)
var _side_w := {}             # side -> weight, smoothed: the guard moves from side to side
var shield_raised := false    # true when an offhand shield is raised into shield_guard
var buckler := false          # the off hand's shield is a buckler, held in the fist (RigStances buckler_guard)
# ---- combat-anim inputs (docs/prod/combat-anim) ----
var slide_l := 0.0            # 0..1: how far the forward hand has slid down the haft to the rear one (a swing key's `slide_l`)
var shooter := &""           # &"crossbow" | &"sling" under bow_draw: held and loosed its own way (RigActor._pose sets it)
var wind_w := 0.0             # 0..1: how far a crossbow is into being wound again (the host sets it; 0 = wound)
var spell_gesture := &""      # &"flame" | &"tide" | &"storm" | &"": the staff's cast gesture (RigStances staff_<g>_*)
var cast_charge := 0.0        # 0..1 the staff's charge (the host's, as it fills the glow)
## An AI fighter's wind-up reads from its body alone (combat-anim r2): the coil is reached early in the wind-up and
## held to the blow. A light one snaps to a compact coil at the shoulder and waits; a heavy one heaves up slowly into
## a deep, high coil and keeps straining deeper while it holds. The wind-up's length is the host's (the table's).
var telegraph := false
var telegraph_heavy := false
const TELE_REACH_LIGHT := 0.45    # share of the wind-up spent reaching the held coil
const TELE_REACH_HEAVY := 0.55
## The held coil is this far into the clip's wind-up (the weapon up beside or over the head, in sight from the
## front); the last TELE_TRIGGER of the wind-up draws it the rest of the way back, the hitch before the blow.
const TELE_HELD_LIGHT := 0.75    # (stage four: 0.78; the lone guard stands bladed now, so a light coil is a longer way from it)
const TELE_HELD_HEAVY := 0.72
const TELE_TRIGGER := 0.14
var dodge_dir := Vector3(0, 0, -1)   # the dodge in the figure's frame (set by RigActor.dodge)
var death_weight := 0.6       # the felling blow's weight: < 1 crumples at the knees, >= 1 throws the body back
var last_hit_strength := 0.6  # the last hit_react strength
# ---- riding inputs (combat-anim round two; HorseBody sets them each tick while carrying the rider) ----
var arm_m := REACH_ARM_M     # shoulder to wrist (m)
var leg_k := 1.0              # this body's legs against the board's, and its hips at rest (m): RigActor sets them
var hips_rest := 0.5625
var leg_at := {"_r": Vector3(-0.1, 0.0, 0.0), "_l": Vector3(0.1, 0.0, 0.0)}      # each leg's joint from the hips' (m), at rest
var leg_long := Vector2(0.27, 0.26)      # thigh and shin (m)
var ankle_rest := 0.06                   # the ankle over the sole
var torso_at := Vector3.ZERO  # the trunk's joint in the hips' frame (m)
var saddle: SaddleFight = null   # what the rider fights with there (RigActor.saddle), or null
var sit_to := -1.0            # how far he sits, told by whoever moves him onto a bench (BenchSeat); below 0 it eases by itself
var ride := false             # astride a mount: the ride pose takes the seat (not `sit`: a rider is not sitting)
var ride_gait := &"halt"      # the mount's gait: halt | walk | trot | canter | gallop | back
var ride_phase := 0.0         # her stride, 0..1 per full stride (both diagonals / all four feet)
var ride_turn := 0.0          # her yaw rate, rad/s (+ = turning left): the rider leans into the bend
var ride_lift := 0.0          # m the mount has set him above where her back would carry him (what of her bounce he does not go along with)

# ---- in the water (lane prod-motion; RigActor sets them while he swims) ----
var swim := false
var swim_v := Vector3.ZERO    # m/s in the body's frame (z ahead), the climb and the dive with it
var swim_ph := 0.0            # the stroke's clock, 0..1
var swim_top := 1.07          # the surface over his soles (m, this rig's own)
var swim_fast := 0.0          # 0 breast stroke .. 1 the crawl
var swim_low := 0.0           # 0 cloth .. 1 plate: low in the water, the legs hang
var swim_spent := 0.0         # 0 fresh .. 1 out of wind or nearly out of breath
var swim_drown := 0.0         # 0 .. 1 no breath left
var swim_limp := 0.0          # 1: downed in the water, he hangs in it limp (RigActor._topple; gone with reset_death)
var swim_bed := false         # ... and the bed is under him: he lies on it
var _swim_limp := 0.0
var _swim_lies := 0.0
var swim_room := INF          # m of water before him: against a bank he does not lie flat into it
var swim_w := 0.0             # smoothed: 0 on land .. 1 in the water
var swim_flat := 0.0          # smoothed: 0 upright, treading .. 1 lying in his stroke
var swim_pitch := 0.0         # smoothed: how far the trunk lies forward (degrees; past 90 head down)
var swim_fade := 0.0         # how far he has gone under for good, 0..1 (SwimController's `fight`)
var swim_gone := 0.0         # 1: nothing holds him any more, he sinks
var swim_beat := 0.0         # the clock of the arms that beat the water
var swim_eyes := 0.0          # 1: seen out of his own eyes
var _swim_turn := 0
var _swim_was := 0.0
var _swim_bank := 0.0          # degrees he leans into a turn: he comes into it, it is not there at once
var _swim_left := 0.0          # swim_w as he found his feet, and how far he is up since (0..1, in SWIM_UP_S)
var _swim_up := 0.0
const SWIM_UP_S := 0.6
var _swim_crawl := 0.0
var _swim_back := 0.0
var _swim_deep := 0.0

# ---- the walk (lane prod-motion): how this person goes, WalkStyle's numbers; empty = a grown, easy walker ----
var walk := {}
var load_k := 0.0             # 0..1 how heavy what they carry is: shorter steps, bent under it

# ---- state ----
var phase := 0.0
var leg_w := 0.0              # 0 standing legs .. 1 legs that step (the feet are placed on the ground, VoxelRig.walk_legs)
var t := 0.0
var gait_w := 0.0             # 0 standing .. 1 moving (smoothed)
var run_w := 0.0
var crouch_w := 0.0
var sit_w := 0.0
var air_w := 0.0
var air_lag := 0.0            # -1 rising .. +1 falling, eased: how far what he holds lags behind his body (the first person's too)
var _leap_run := 0.0           # how much of a run he took off at
var _leap_side := 0            # +1 his right knee leads, -1 his left; 0 not chosen yet
var land_t := 0.0
var land_k := 0.0
var block_w := 0.0
var ready_w := 1.0            # 0 weapon carried (rest) .. 1 on guard (ready), smoothed
var attack_w := 0.0           # 1 while a swing clip plays: the stance's body turn makes way for the clip's
var yield_w := 0.0
var fear := &""               # &"" | &"startled" | &"begs" | &"flees" (FearActs): set by whoever knows what befalls him
var hurt := false             # his hand is on his wound, if it has nothing to hold
var _fear_w := {}
var _hurt_w := 0.0
var stance_w := {}            # stance -> weight (smoothed over the switch time)
var hit := Vector3.ZERO       # additive hit reaction: x = side, z = front/back (figure frame), decays
var topple := 0.0             # death: angle fallen (rad)
var topple_v := 0.0
var topple_dir := Vector3(0, 0, -1)   # figure frame direction the body falls toward
var foot_plant_pulse := 0.0   # 0..1 impulse that spikes on each foot plant and decays smoothly
var last_foot_planted := FOOTSTEP_NONE
var footstep_seq := 0         # monotonic counter incremented on every left/right foot plant
var _pending_footstep := FOOTSTEP_NONE
var hips_drawn := Vector3.INF  # how far his hips were from their rest when he was felled (RigActor._topple)
var _fell_from := {}          # the pose he was in when he was felled
var _limp := {}               # bone -> [angle Vector3, velocity Vector3] (death spring lag)
var _was_floor := true
var _last_clip := &""
var _xfade := 0.0
var _xfrom := {}
var _last := {}               # last output pose (degrees), for cross-fades
var _last_weapon_stance := &""
var _ws_xfade := 0.0
var _ws_xfrom := {}
var _stance_arms := {}        # the arm targets of the current weapon stance (what a swing starts from and returns to)
var _stance_body := {}        # the body keys of the current weapon stance (hips, torso, head, hips_offset): a swing's first and last key
var _soft_attack_w := 0.0     # attack_w for a clip that brings no keys of its own (the bow's sequence, an old style pose)
var _stance_key := ""
var _stance_solved := {}
var _hit_v := Vector3.ZERO    # the hit spring's velocity (an underdamped jolt that overshoots and settles)
var _block_kick := 0.0        # a blow on the guard driving the arms and trunk back (spring)
var _block_kick_v := 0.0
var _death_t := 0.0
var _fell := false
var _beat_windup_id := -1     # swing_id whose windup_full beat went out
var _beat_heavy_id := -1
var _dodge_kind := &"hop"
var dodge_as := &""                 # what this one is (RigActor.dodge_how): roll, quick, step, hop; &"" the table's
var dodge_gone := 0.0                # m this dodge has carried him, and what is still to come (RigActor._move)
var dodge_left := 0.0
var dodge_steps := true              # false: the legs as the keys have them, soles in the ground (negative control)
var _bow_wind_t := 0.0        # seconds into a bow wind-up (the nock, then the draw)
var _bow_hold_t := 0.0        # seconds held at full draw (the tremble grows)
var tired := 0.0              # 0 fresh .. 1 out of wind (RigActor): the arms that hold a bow drawn shake sooner and more
static var bow_tires := true  # a planted fault (test_bow_draw_pose)
var _bow_rel_t := -1.0        # seconds since the arrow left (-1: none): the release and follow-through
var _bow_prev_draw := 0.0
var _bow_beats := 0           # bit 1 nock sent, bit 2 full draw sent (this wind-up)
var _charge_beat := false
var ride_w := 0.0             # 0 off .. 1 astride (smoothed)
var _ride_g := {&"walk": 0.0, &"trot": 0.0, &"canter": 0.0, &"gallop": 0.0}   # gait weights (smoothed)
var _mclip := &""             # &"mount" | &"dismount" | &"thrown" | &"": getting on or off, or struck out of the saddle
var _mclip_t := 0.0
var getting_on: GettingOn = null         # while _mclip is &"mount"
var getting_down: GettingOn = null       # while _mclip is &"dismount" and she stands by him
var down_walks := false                  # he walks off before he has quite done
var _down_w := 1.0
var _mclip_turn := 0.0            # ... and how far round he was from the way he faces now (radians)
var _mclip_from := Vector3.ZERO   # where the hips stood (mount) or sat (dismount), rig-local metres from rest
var _mclip_mirror := false    # the clip is authored from her left side; from her right it is mirrored
## A blow's step (round nine, the owner's direction: "a real step onto the front foot"). The front (left) foot leaves
## the ground late in the wind-up, lands as the strike starts and stays planted while the edge is live; it comes back
## in the second half of the recovery, or stays out when the next blow of a chain begins first. `step_w` 0..1 is how
## far out the foot is; it moves at a set pace, so a chain or a cancelled blow never jumps it. VoxelRig.plant_feet
## places the foot (pose key `step`: x metres forward, y metres off the ground, z metres the back foot drags up).
const STEP_LIGHT_M := 0.36
const STEP_HEAVY_M := 0.52
const LAG_VOX := 1.3              # voxels his hands sink or rise with what they hold in a leap
const STEP_OUT_S := 0.15         # seconds the foot is in the air going out (a heavy 1.4 times)
const STEP_BACK_S := 0.24
const STEP_LIFT_M := 0.07
const SHIELD_YAW_K := 0.35       # the share of RigCombatMotion's body turn a fighter behind a board takes (the board stays before him)
var step_w := 0.0
## How far the weapon hand is in the THRUST GRIP this tick, 0..1 (the lead's ruling, 12-17): the weight of the swing
## keys flagged `grip = "thrust"` (RigStances) in the pose just made. For those the handle is to lie diagonally across
## the palm, so that blade and forearm can stand 150 to 170 degrees apart with the wrist inside its limit; the hand
## itself is the weapons lane's (HandMesh, the socket). 0 outside a thrust.
var thrust_grip := 0.0
var _step_m := 0.0
var _gesture := &""           # &"whistle" | &""
var _gesture_t := 0.0


func _init(s: RigStyle, f: ActionFSM = null) -> void:
	style = s
	fsm = f


## Normalized gait cycle phase in [0, TAU) synced to real leg swing and foot plants.
func get_gait_phase() -> float:
	return fposmod(phase, TAU)


## Consumes and returns the latest footstep plant event (0=none, 1=left_plant, 2=right_plant).
func consume_footstep_event() -> int:
	var ev := _pending_footstep
	_pending_footstep = FOOTSTEP_NONE
	return ev


## Peeks the pending footstep event without consuming it.
func peek_footstep_event() -> int:
	return _pending_footstep


## Sets an explicit weapon-family upper-body stance (&"" returns to automatic family mapping).
func set_weapon_stance(st: StringName) -> void:
	weapon_stance = st


## Maps a weapon family or explicit weapon_stance into one of the 8 canonical Phase 5/6 stances.
static func resolve_weapon_stance(fam: StringName, explicit_stance: StringName = &"", raised_shield: bool = false) -> StringName:
	if explicit_stance != &"" and explicit_stance in WEAPON_STANCES:
		return explicit_stance
	if raised_shield:
		return &"shield_guard"
	match fam:
		&"blade", &"blade_1h", &"sword", &"sword_1h", &"mace", &"axe_1h":
			return &"blade_1h"
		&"blade_2h", &"greatsword", &"longsword_2h", &"claymore":
			return &"blade_2h"
		&"heavy", &"heavy_2h", &"greataxe", &"warhammer", &"maul":
			return &"heavy_2h"
		&"polearm", &"spear", &"halberd", &"pike", &"glaive":
			return &"polearm"
		&"dagger", &"knife", &"dirk", &"stiletto":
			return &"dagger"
		&"bow", &"bow_draw", &"longbow", &"shortbow", &"crossbow":
			return &"bow_draw"
		&"staff", &"staff_channel", &"wand", &"scepter":
			return &"staff_channel"
		&"shield", &"shield_guard", &"buckler", &"kite_shield":
			return &"shield_guard"
	return &""


## Returns the currently active canonical weapon-family stance (or &"" if unarmed).
func get_effective_weapon_stance() -> StringName:
	return resolve_weapon_stance(family, weapon_stance, shield_raised)


## Called by the actor on a hit: `from_dir` = direction the blow travels, in the figure's frame.
func hit_react(from_dir: Vector3, strength: float) -> void:
	var d := Vector3(from_dir.x, 0.0, from_dir.z)
	if d.length() < 0.001:
		d = Vector3(0, 0, -1)
	_hit_v += d.normalized() * clampf(strength, 0.2, 1.5) * style.t(&"hit_kick", 10.0)
	last_hit_strength = strength
	event.emit(&"flinch", {strength = strength, local_dir = d.normalized()})


## He would, and has no breath for it: for a tenth of a second his knees give and his head sinks, and he has himself again.
const SAGS := Vector3(0.08, 0.13, 0.36)    # s: down by then, till then, up again by then
const SAG_DEEP := 2.3                      # voxels
var _sag_t := INF


func sag() -> void:
	_sag_t = 0.0


## 0 .. 1: how far he sags now.
func sagging() -> float:
	return smoothstep(0.0, SAGS.x, _sag_t) * (1.0 - smoothstep(SAGS.y, SAGS.z, _sag_t)) if _sag_t < SAGS.z else 0.0


## A blow taken on the guard: the arms and trunk are driven back and come again (RigActor.receive_hit).
func block_impact(strength: float) -> void:
	_block_kick_v += clampf(strength, 0.2, 2.0) * 9.0


## The dodge's body starts (RigActor.dodge sets dodge_dir first).
func begin_dodge(local_dir: Vector3) -> void:
	dodge_dir = local_dir.normalized() if local_dir.length() > 0.01 else Vector3(0, 0, -1)
	_dodge_kind = dodge_kind()
	dodge_gone = 0.0
	dodge_left = 0.0


## &"roll" (third-person table), &"step" (first-person table) or &"hop" (no table).
func dodge_kind() -> StringName:
	return dodge_as if dodge_as != &"" else table_dodge()


func table_dodge() -> StringName:
	if fsm != null and fsm.tuning.has("dodge"):
		return StringName(String((fsm.tuning["dodge"] as Dictionary).get("kind", "hop")))
	return &"hop"


## The body starts to fall: `local_dir` the way the blow pushed it (figure frame), `weight` the blow's weight.
func begin_death(local_dir: Vector3, weight: float) -> void:
	death_weight = weight
	_fell_from = _last.duplicate()
	_death_t = 0.0
	_fell = false
	var d := local_dir.normalized() if local_dir.length() > 0.01 else Vector3(0, 0, -1)
	if weight >= 1.0:
		topple_dir = d                                     # thrown back along the blow
		topple_v = style.t(&"death_throw_v", 2.8)
	else:
		# The knees go, then it pitches forward; a firmer light blow (0.8 and over) sits it back off its knees
		# instead (combat-feel 12-17: a close kill falling forward filled the first-person lens).
		topple_dir = Vector3(d.x * 0.6, 0.0, -0.8 if weight >= 0.8 else 0.8).normalized()
		topple_v = 0.0


func reset_death() -> void:
	topple = 0.0
	topple_v = 0.0
	_death_t = 0.0
	_fell = false
	swim_limp = 0.0
	_swim_limp = 0.0
	_swim_lies = 0.0
	_limp.clear()


const WALK_STRIDE := 1.12          # metres a full stride (two steps) = this x sqrt(speed x leg)
const LEG_OF_HIPS := 0.86          # the leg, hip joint to ankle, against the hips' height at rest
const WALK_DUTY := 0.6             # share of the stride a foot stands, walking ...
const RUN_DUTY := 0.36             # ... and running
var _way := Vector2(0.0, 1.0)      # the way of travel in the body's frame; it swings round, it does not flip
var _phase_rate := 0.0             # rad/s of the phase at the last evaluate()
var _legs_ahead := 0.0             # rad legs_on() has put on the phase since then
const LAND_IN := 0.09        # s in which the knees give at a landing
const STRIDE_IN := 7.0             # m/s at most by which a stride shortens
var _stride_m := 0.0               # metres the body travels in one full stride of the phase, now


## Measures the body this animates (the length of its legs): call it once, when the two are put together.
func fit(rig: VoxelRig) -> RigAnimator:
	leg_k = rig.leg_k
	arm_m = (rig.rest[&"lower_arm_r"] as Vector3).length() + (rig.rest[&"hand_r"] as Vector3).length()
	hips_rest = (rig.rest[&"hips"] as Vector3).y
	torso_at = rig.rest[&"torso"]
	var hips_in := rig._rest_in_body(&"hips").origin
	for sd: String in ["_r", "_l"]:
		leg_at[sd] = rig._rest_in_body(StringName("upper_leg" + sd)).origin - hips_in
	leg_long = Vector2((rig.rest[&"lower_leg_r"] as Vector3).length(), (rig.rest[&"foot_r"] as Vector3).length())
	ankle_rest = rig._rest_in_body(&"foot_r").origin.y
	return self


## Where each foot is in its step, for VoxelRig.walk_legs: "step_r" / "step_l" = (metres before the hip, metres off the
## ground, degrees the toe points down), "step_w" = (how far the legs step, the way of travel in the body's frame x, z).
## A foot that stands goes back under the body exactly as fast as the body goes on, so it stays where it was set down.
var _last_steps: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


## Somebody who turns where they stand. Whoever moves the body gives `heading`, the way it faces in the world, before each
## evaluate(). The feet stay where they stand until the body has gone TURN_FROM past them; then the one furthest behind is
## lifted and set down ahead of the turn, and then the other. (Without it the whole figure turned like one on a potter's wheel.)
const TURN_FROM := 0.30           # rad
const TURN_ON := 0.16             # ... once under way, and to be done with it
const TURN_STEP_S := 0.32         # one foot's step in a slow turn; quicker in a quick one
const TURN_MOST := 1.30           # no hip goes further round than this: past it the foot is dragged
const TURN_LIFT_M := 0.045
const TURN_SINK_M := 0.012        # the knees give so much, or the straight legs draw both soles off the ground
static var turns_feet := true     # a planted fault (test_turns_round)
static var feet_lag_walking := false      # a planted fault (test_turns_round TR6): as it was
var heading := NAN
var _heading_was := NAN
var _turn_rate := 0.0
var _foot_yaw: Array[float] = [0.0, 0.0]      # right, left, in the world
var _turn_foot := -1
var _turn_u := 0.0
var _turn_from := 0.0
var _turn_to := 0.0
var _turn_w := 0.0
var _turning := false


## Whether his feet step round as he turns: who stands at his ease, seen near by. A fighter's stance shuffles (_base).
func _steps_round() -> bool:
	return turns_feet and not is_nan(heading) and plant_on and ready_w < 0.3 and block_w < 0.1 and not (fsm != null and (fsm.is_attack() or fsm.is_down()))


func _turn_round(p: Dictionary, dt: float, dead: bool) -> void:
	p.erase(&"foot_turn")
	p.erase(&"foot_lift")
	if is_nan(heading):
		return
	if is_nan(_heading_was) or dt <= 0.0 or absf(angle_difference(_heading_was, heading)) > 1.2:      # set down here
		_foot_yaw = [heading, heading]
		_heading_was = heading
	if dt > 0.0:
		_turn_rate = lerpf(_turn_rate, angle_difference(_heading_was, heading) / dt, 1.0 - exp(-20.0 * dt))
	_heading_was = heading
	var free := (1.0 - leg_w) * (1.0 - sit_w) * (1.0 - air_w) * (1.0 - ride_w) * (1.0 - authored_w) * (1.0 - swim_w) * (1.0 - yield_w)
	if dead or free < 0.9 or crouch_w > 0.5 or _mclip != &"" or not _steps_round():
		_turn_foot = -1
		_turning = false
		_turn_w = maxf(0.0, _turn_w - dt * 8.0)
		for i in 2:
			_foot_yaw[i] = heading + angle_difference(heading, _foot_yaw[i]) * exp(-12.0 * dt)
	else:
		if _turn_foot < 0:
			var worst := 0 if absf(angle_difference(heading, _foot_yaw[0])) >= absf(angle_difference(heading, _foot_yaw[1])) else 1
			if absf(angle_difference(heading, _foot_yaw[worst])) > (TURN_ON if _turning else TURN_FROM):
				_turn_foot = worst
				_turn_u = 0.0
				_turn_from = _foot_yaw[worst]
				_turning = true
			else:
				_turning = false
		if _turn_foot >= 0:
			var step_s := TURN_STEP_S / (1.0 + 0.32 * absf(_turn_rate))
			_turn_u = minf(1.0, _turn_u + dt / step_s)
			if _turn_u < 0.7:                          # (where it comes down is settled before it is down)
				_turn_to = heading + clampf(_turn_rate * step_s * (1.2 - _turn_u), -0.6, 0.6)
			_foot_yaw[_turn_foot] = _turn_from + angle_difference(_turn_from, _turn_to) * smoothstep(0.05, 0.92, _turn_u)
			if _turn_u >= 1.0:
				_turn_foot = -1
		for i in 2:
			var lag := clampf(angle_difference(heading, _foot_yaw[i]), -TURN_MOST, TURN_MOST)
			if not _turning:                           # what is left of it he shifts out of unseen
				lag = move_toward(lag, 0.0, 0.05 * dt)
			_foot_yaw[i] = heading + lag
		_turn_w = move_toward(_turn_w, 1.0 if _turning else 0.0, dt * 5.0)
	# Who walks sets each foot down by his step, along the way he goes (_step_legs). A lag laid on that at every pose was gone again in the
	# frames between two poses (legs_on), and the standing foot of everybody far off jumped to and fro in every bend.
	var stands := 1.0 if feet_lag_walking else 1.0 - leg_w
	var r := angle_difference(heading, _foot_yaw[0]) * stands
	var l := angle_difference(heading, _foot_yaw[1]) * stands
	# Each foot where the stance has it, gone back round him by its own lag, and the one that steps lifted (VoxelRig._feet_stay).
	if absf(r) + absf(l) > 0.001 or _turn_foot >= 0:
		p[&"foot_turn"] = Vector3(r, l, 0.0)
		var up := TURN_LIFT_M * sin(PI * _turn_u)
		p[&"foot_lift"] = Vector3(up if _turn_foot == 0 else 0.0, up if _turn_foot == 1 else 0.0, 0.0)
	if _turn_w > 0.002:
		# The head goes first, the chest with the body, and the hips are drawn after them by the legs.
		_add(p, &"hips_offset", Vector3(0.0, -TURN_SINK_M * _turn_w, 0.0))
		var behind := rad_to_deg((r + l) * 0.5) * 0.4 * _turn_w
		_add(p, &"hips", Vector3(0.0, behind, 0.0))
		_add(p, &"torso", Vector3(0.0, -behind + clampf(rad_to_deg(_turn_rate) * 0.04, -9.0, 9.0) * _turn_w, 0.0))
		_add(p, &"head", Vector3(0.0, clampf(rad_to_deg(_turn_rate) * 0.09, -22.0, 22.0) * _turn_w, 0.0))


func _step_legs(p: Dictionary, dead: bool) -> void:
	for k: StringName in [&"step_r", &"step_l", &"step_w"]:
		p.erase(k)                        # (a cross-fade brings the last pose's along)
	var w := leg_w * (1.0 - sit_w) * (1.0 - air_w) * (1.0 - ride_w) * (1.0 - authored_w) * (1.0 - yield_w) * (1.0 - swim_w)
	if dead or _mclip != &"" or (fsm != null and fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.DOWNED, ActionFSM.State.YIELDED]):
		w = 0.0                           # (one who dies: his hips go on from where they were, _death)
	if w < 0.002:
		return
	var u := fposmod((phase - PI * 0.5) / TAU, 1.0)       # the right foot is set down at phase PI / 2
	if swim and swim_w > 0.0:                    # the bed is gone under him: from the step he was in into the stroke
		p[&"step_r"] = _last_steps[0]
		p[&"step_l"] = _last_steps[1]
	else:
		_last_steps[0] = _foot_at(u)
		_last_steps[1] = _foot_at(fposmod(u + 0.5, 1.0))
		p[&"step_r"] = _last_steps[0]
		p[&"step_l"] = _last_steps[1]
	p[&"step_w"] = Vector3(w, _way.x, _way.y)


## A walker posed only a few times a second (far off): their legs alone, walked on by `dt` in the frames between two
## evaluate()s, so the standing foot stays planted while the body goes on. About a tenth of a whole pose.
func legs_on(rig: VoxelRig, dt: float) -> void:
	if leg_w < 0.995 or _phase_rate <= 0.0 or fsm != null and fsm.is_down():
		return
	var d := _phase_rate * dt
	phase = fmod(phase + d, TAU * 64.0)
	_legs_ahead += d
	var p := {}
	_step_legs(p, false)
	if p.has(&"step_w"):
		rig.walk_legs(p[&"step_w"], p[&"step_r"], p[&"step_l"])


## Whether the legs are just setting off or coming to a stand at `now` m/s: posed at the full rate for that moment,
## however far off (a fifth of a second), or the feet jump.
func setting_off(now: float) -> bool:
	return (leg_w > 0.005 and leg_w < 0.995) or (now > 0.3) != (leg_w > 0.5)


func _foot_at(u: float) -> Vector3:
	var duty := lerpf(WALK_DUTY, RUN_DUTY, run_w)
	var d := _stride_m * duty                               # what the standing foot covers under the body
	var amp := clampf(d / 0.7, 0.0, 1.2)
	var heel := (0.085 + 0.07 * run_w) * amp
	var lift := lerpf(0.05 + 0.02 * amp, 0.17, run_w) * float(walk.get("lift", 1.0)) * (1.0 - 0.3 * load_k)
	var back := -0.045 * amp * (1.0 - run_w)                # the step lies a little behind the hips: the body leads
	var toe_up := 16.0 * amp * (1.0 - run_w)
	var toe_off := lerpf(34.0, 52.0, run_w) * amp
	if u < duty:
		var k := u / duty
		var off := smoothstep(0.62, 1.0, k)
		return Vector3(d * (0.5 - k) + back, heel * off * off + 0.014 * amp * (1.0 - run_w) * (1.0 - smoothstep(0.0, 0.18, k)), -toe_up * (1.0 - smoothstep(0.0, 0.18, k)) + toe_off * off)
	var q := (u - duty) / (1.0 - duty)
	var m := -d * (1.0 - duty) / duty                       # it leaves the ground, and comes to it, at the ground's own speed
	var q2 := q * q
	var q3 := q2 * q
	var z := (2.0 * q3 - 3.0 * q2 + 1.0) * (-d * 0.5) + (q3 - 2.0 * q2 + q) * m + (-2.0 * q3 + 3.0 * q2) * (d * 0.5) + (q3 - q2) * m
	var up := sin(PI * q)
	var y := heel * (1.0 - q) * (1.0 - q) + 0.014 * amp * (1.0 - run_w) * q * q + lift * up * up + 0.2 * run_w * amp * pow(sin(PI * minf(1.0, q * 1.35)), 2.0) * (1.0 - q)
	return Vector3(z + back, y, lerpf(toe_off, -toe_up, smoothstep(0.0, 0.85, q)))


func evaluate(dt: float) -> Dictionary:
	t += dt
	var dead := fsm != null and fsm.is_down()
	var p := _base(dt)
	if authored_w > 0.001 and not authored.is_empty():
		var ap := {}
		for b in authored:
			var r: Vector3 = authored[b]
			ap[b] = Vector3(rad_to_deg(r.x), rad_to_deg(r.y), rad_to_deg(r.z))
		var keep := p.duplicate()
		_blend_into(p, ap, authored_w, true)
		# Breathing and the hips' bob stay on top of the authored pose.
		_add(p, &"torso", (keep.get(&"torso", Vector3.ZERO) as Vector3) * 0.5 * authored_w)
	var yielding := fsm != null and fsm.state == ActionFSM.State.YIELDED
	yield_w = lerpf(yield_w, 1.0 if yielding else 0.0, 1.0 - exp(-8.0 * dt))
	if yield_w > 0.001:
		_blend_into(p, _kneeling(), yield_w, false)
	_stance(p, dt)
	_clip_layer(p, dt)
	if _mclip != &"":
		_mount_layer(p, dt)
	if swim or swim_w > 0.001:
		_swim_layer(p, dt)
	if climb >= 0.0:
		_climb_layer(p)
	elif line_w > 0.0:
		_line_layer(p)
	if reach_t >= 0.0:
		_reach_layer(p, dt)
	if _gesture != &"":
		_gesture_layer(p, dt)
	if not dead:
		var free_w := (1.0 - sit_w) * (1.0 - authored_w)
		var bank_deg := rad_to_deg(move_bank_rad) * free_w
		var lead_deg := rad_to_deg(torso_lead_rad) * free_w
		_add(p, &"torso", Vector3(-rad_to_deg(aim_pitch) * style.t(&"aim_torso", 0.35), lead_deg, bank_deg) * (1.0 - swim_w))
		_look = move_toward(_look, look_yaw, 4.0 * dt)
		if absf(_look) > 0.001:
			var trunk := clampf(rad_to_deg(_look) * 0.3, -26.0, 26.0)
			_add(p, &"torso", Vector3(0.0, trunk, 0.0))
			_add(p, &"head", Vector3(0.0, rad_to_deg(_look) - trunk, 0.0))
		_add(p, &"head", Vector3(-rad_to_deg(aim_pitch) * style.t(&"aim_head", 0.65) * (1.0 - swim_w * swim_flat), clampf(-yaw_rate * 4.0 + lead_deg * 0.45, -24.0, 24.0), -bank_deg * 0.45))
	# Hit reaction: an underdamped spring kicked by the blow (hit_react): the trunk is knocked along it, the head
	# whips further, the hips are shoved, the knees give under a heavy one and the arms fly out; it overshoots
	# once and settles.
	if dt > 0.0:
		var w0 := style.t(&"hit_freq", 15.0)
		var zeta := style.t(&"hit_zeta", 0.38)
		var ns := _spring_steps(dt)
		var h := dt / float(ns)
		for _s in ns:
			_hit_v += (-w0 * w0 * hit - 2.0 * zeta * w0 * _hit_v) * h
			hit += _hit_v * h
		if hit.length() < 0.0005 and _hit_v.length() < 0.005:
			hit = Vector3.ZERO
			_hit_v = Vector3.ZERO
	_sag_t += dt
	var sags := sagging()
	if sags > 0.0:
		var bend := rad_to_deg(acos(1.0 - SAG_DEEP * sags / 6.0))      # (over his soles, as he squats)
		_add(p, &"hips_offset", Vector3(0.0, -SAG_DEEP * sags * S, 0.0))
		_add(p, &"torso", Vector3(20.0 * sags, 0.0, 0.0))
		_add(p, &"head", Vector3(24.0 * sags, 0.0, 0.0))
		for sfx: String in ["_r", "_l"]:
			_add(p, StringName("upper_leg" + sfx), Vector3(-bend, 0.0, 0.0))
			_add(p, StringName("lower_leg" + sfx), Vector3(2.0 * bend, 0.0, 0.0))
			_add(p, StringName("foot" + sfx), Vector3(-bend, 0.0, 0.0))
			_add(p, StringName("upper_arm" + sfx), Vector3(16.0 * sags, 0.0, 0.0))
	var amp := style.t(&"hit_amp", 24.0) * 1.25
	var hm := hit.length()
	if hm > 0.0001:
		_add(p, &"torso", Vector3(hit.z * amp, 0, -hit.x * amp * 0.6))
		_add(p, &"head", Vector3(hit.z * amp * 1.4, hit.x * amp * 0.5, -hit.x * amp * 0.5))
		_add(p, &"hips", Vector3(hit.z * amp * 0.2, 0.0, -hit.x * amp * 0.2))
		_add(p, &"hips_offset", Vector3(hit.x * 1.4, -hm * 0.9, hit.z * 1.4) * S)
		if not dead:
			_add(p, &"upper_arm_r", Vector3(-hm * 10.0, 0.0, -hm * 16.0))
			_add(p, &"upper_arm_l", Vector3(-hm * 10.0, 0.0, hm * 16.0))
	_guard_body(p, dt)
	if sit != &"" and action != &"":
		_act(p)
	if dead and swim_limp <= 0.0:
		_death(p, dt)
	# Soles on the ground (VoxelRig.plant_feet) wherever both feet are meant to stand: not walking, in the air,
	# rolling, astride, sitting, getting on or off, or falling dead (those place their own feet).
	var standing := 0.0 if (dead or _mclip != &"" or (fsm != null and fsm.state in [ActionFSM.State.DODGE, ActionFSM.State.DOWNED, ActionFSM.State.YIELDED])) else 1.0
	if fsm != null and fsm.state == ActionFSM.State.STAGGER and fsm.clip == &"laid_out":
		standing = 0.0                     # flat on his back
	_step_legs(p, dead)
	_turn_round(p, dt, dead)
	if fsm != null and fsm.state == ActionFSM.State.DODGE and dodge_steps and not dead:
		_dodge_legs(p)
	if (climb >= 0.0 or line_w > 0.0) and _climb_soles[0].x > 0.0 and not dead:
		var walks := 0.0 if climb >= 0.0 else float((p.get(&"step_w", Vector3.ZERO) as Vector3).x)
		if walks > 0.01:                       # from the step he was in onto the rungs
			var on := _climb_soles[0].x
			p[&"step_r"] = (p[&"step_r"] as Vector3).lerp(_climb_soles[1], on)
			p[&"step_l"] = (p[&"step_l"] as Vector3).lerp(_climb_soles[2], on)
			var how := (p[&"step_w"] as Vector3).lerp(_climb_soles[0], on)
			p[&"step_w"] = Vector3(maxf(walks, on), how.y, how.z)
		else:
			p[&"step_w"] = _climb_soles[0]
			p[&"step_r"] = _climb_soles[1]
			p[&"step_l"] = _climb_soles[2]
	standing *= (1.0 - leg_w) * (1.0 - sit_w) * (1.0 - air_w) * (1.0 - ride_w) * (1.0 - authored_w) * (1.0 - swim_w) * (1.0 if plant_on else 0.0)
	if not (fsm != null and fsm.state == ActionFSM.State.DODGE and p.has(&"step_w")):
		plant_w = standing if dt <= 0.0 or dead and death_eases else lerpf(plant_w, standing, 1.0 - exp(-16.0 * dt))
	if plant_w > 0.001:
		# How far the body may sink onto its legs: a little, but deep in a heavy two-handed blow or a spear's lunge.
		var deep := fsm != null and fsm.is_attack() and ((fsm.heavy and _last_weapon_stance in TWO_HAND_STANCES) or (_last_weapon_stance == &"polearm" and fsm.dir == &"thrust"))
		p[&"plant"] = Vector3(plant_w * (1.0 - (_climb_soles[0].x if climb >= 0.0 or line_w > 0.0 else 0.0)), 0.16 if deep else 0.07, 0.0)
	_fear_layer(p, dt)
	_last = p
	var out := _to_radians(p)
	_aim_on(dt, dead or yield_w > 0.5)
	_blow_w = move_toward(_blow_w, 1.0 if fsm != null and not dead and (fsm.is_attack() or ready and _last_weapon_stance != &"") else 0.0, dt / BLOW_S) if dt > 0.0 else _blow_w
	if _blow_w > 0.001:
		out[&"blow"] = Vector3(smoothstep(0.0, 1.0, _blow_w), 0.0, 0.0)
	if aim_w > 0.001:
		out[&"aim"] = Vector3(aim_off.x, aim_off.y, aim_w)
		if weapon_stance == &"bow_draw" and shooter == &"":
			# The bow itself wavers about the mark: the aim takes every tremble of the arms out again (RigAim.turn).
			var sway := bow_shake() * maxf(bow_strain() - 0.6, 0.0) * 2.5 * BOW_SWAY      # (a fresh man's bow lies still on the mark)
			out[&"aim"] += Vector3(sway.x, sway.y, 0.0)
		_aim_from_the_hips(out)
	return out


## The style's pose of one who yields, his hips so high that the knee he is on lies on the floor: written for the board's short legs, it put
## a grown man's knee a hand's breadth into the ground.
const KNEE_LIES := 0.095            # m, the knee's joint over the floor
static var kneels_deep := false     # a planted fault (test_fear_acts): as it was written
var _kneels := {}
func _kneeling() -> Dictionary:
	if kneels_deep or hips_rest <= 0.0:
		return style.pose(&"yield")
	if _kneels.is_empty():
		_kneels = style.pose(&"yield").duplicate()
		var hip := hips_rest - 0.9 * S
		var thigh := hip * 0.46                      # (RigPhysique: hip at 0.5 of his height, knee at 0.27)
		var drop := hip - KNEE_LIES - thigh * cos(deg_to_rad((_kneels[&"upper_leg_l"] as Vector3).x))
		_kneels[&"hips_offset"] = Vector3(0.0, -drop / S / maxf(leg_k, 0.01), (_kneels[&"hips_offset"] as Vector3).z)
	return _kneels


## Fear and a wound (FearActs), but not over a blow, a fall, a seat or a horse.
func _fear_layer(p: Dictionary, dt: float) -> void:
	var can := fsm == null or not (fsm.is_down() or fsm.is_attack())
	for k: StringName in FearActs.KINDS:
		var want := 1.0 if fear == k and can else 0.0
		if want > 0.0 or _fear_w.has(k):
			var w := move_toward(float(_fear_w.get(k, 0.0)), want, dt * (float(FearActs.COMES[k]) if want > 0.0 else FearActs.GOES) * 0.5)
			_fear_w[k] = w
			if w <= 0.0:
				_fear_w.erase(k)
	_hurt_w = move_toward(_hurt_w, 1.0 if hurt and can and block_w < 0.1 else 0.0, dt * FearActs.HURT_K * 0.5)
	if _fear_w.is_empty() and _hurt_w <= 0.0:
		return
	FearActs.lay(p, _fear_w, _hurt_w, _kneeling(), gait_w, t)
	if fear == &"begs":
		p.erase(&"gear_ik")


## A shot up or down is bent for from the ground up: the hips take the first share and move under it, so the front knee gives;
## the waist and the arms have the rest (RigAim).
const AIM_HIPS := 0.24
const AIM_PELVIS := Vector2(1.6, 1.9)       # voxels at a right angle: toward the mark, and down
func _aim_from_the_hips(out: Dictionary) -> void:
	var up := aim_off.y * aim_w * (1.0 - ride_w) * (1.0 - sit_w)
	if throwing != &"" and up > 0.0 and not RigAim.leans:
		return                                 # (who throws goes forward into it: RigAim.THROWN_BACK)
	if absf(up) < 0.01:
		return
	var face := Basis(Vector3.UP, aim_off.x)
	out[&"hips"] = (Basis(face * Vector3.RIGHT, -up * AIM_HIPS) * Basis.from_euler(out.get(&"hips", Vector3.ZERO))).get_euler()
	out[&"hips_offset"] = (out.get(&"hips_offset", Vector3.ZERO) as Vector3) \
			+ (face * Vector3.BACK * sin(up) * AIM_PELVIS.x + Vector3.DOWN * absf(sin(up)) * AIM_PELVIS.y) * S


## Whether what is thrown or cast has come to where it leaves him: the middle of the arm's way (the keys' `mid`), not the
## first tick the arm starts forward, when the hand is still behind his head. Past the live frames it has gone in any case.
func let_go() -> bool:
	if fsm == null or fsm.state != ActionFSM.State.ACTIVE:
		return true
	var seg := RigCombatMotion.key_at(style.clip(fsm.clip), fsm.clip_t, fsm.heavy)
	return seg.is_empty() or int(seg[0]) >= 2 or int(seg[0]) == 1 and float(seg[1]) > 0.8


## The body goes along the shot from the moment the bow comes up until the follow-through is over; a crossbow while it is
## shouldered; a staff while it is charged and thrust; a throw from the arm going back to its following through.
const AIM_UP_S := 0.11
const HIPS_ALONG := 0.75          # of a side-on draw's turn is in the hips of an archer who walks
func _aim_on(dt: float, helpless: bool) -> void:
	var want := 0.0
	if not helpless and fsm != null and _mclip == &"" and (saddle == null or not saddle.shoots() or saddle.bears()):
		var attacking := fsm.is_attack()
		if _last_weapon_stance == &"bow_draw" or (saddle != null and saddle.shoots()):
			var rel := 1.0 - smoothstep(0.3, 0.62, _bow_rel_t) if _bow_rel_t >= 0.0 else 0.0
			want = maxf(rel, 1.0 if fsm.state == ActionFSM.State.WINDUP and wind_w <= 0.0 else 0.0)
		elif attacking and (throwing != &"" or casting):
			want = 1.0 if fsm.state in [ActionFSM.State.WINDUP, ActionFSM.State.ACTIVE] else 1.0 - smoothstep(0.1, 0.4, fsm.state_t)
	aim_w = move_toward(aim_w, want, dt / AIM_UP_S) if dt > 0.0 else aim_w


# ---------- 1. base ----------

## Somebody who only stands (the owner, 23 December: stiff): the weight is on one leg, its hip out and up, the shoulders
## tipped the other way, the head brought level again; every ten seconds or so it goes over to the other leg. One foot is a
## little before the other and turned out, the elbows are soft. How much of it is the person's own (WalkStyle `sway`), and so
## is the moment (`stride`, `arm`): two men side by side never shift together. Nothing of it on guard, in a blow, walking.
const EASE_S := 1.5                 # the weight goes over in this time
const EASE_HOLD_S := 9.0            # ... and stays about so long
const EASE_FEET := Vector3(0.45, 1.3, 20.0)
const FOLD_S := 1.1
const PALM_IN := 34.0            # degrees
const FOLDED := {r = {wrist = Vector3(-2.7, 2.2, 1.9), out = Vector3(-0.2, 0.1, 1.0), pole = Vector3(-1.0, -0.3, -1.2)},
	l = {wrist = Vector3(2.7, 1.9, 2.4), out = Vector3(0.2, 0.1, 1.0), pole = Vector3(1.0, -0.3, -1.2)}}
var long_skirt := false          # VoxelRig.long_skirt
var hilt_by_hand := false        # a sword at the left hip: that arm hangs beside it
var _ease_w := 0.0
var _folded := 0.0
static var _folded_pose := {}


func _at_ease(p: Dictionary, br: float, dt: float) -> void:
	_ease_w = (1.0 - gait_w) * (1.0 - sit_w) * (1.0 - air_w) * (1.0 - crouch_w) * (1.0 - ride_w)
	p[&"lower_arm_r"] = Vector3(-15.0 * _ease_w, 0.0, 0.0)
	p[&"lower_arm_l"] = Vector3(-12.0 * _ease_w, 0.0, 0.0)
	var up := _ease_w * (1.0 - ready_w) * (1.0 - block_w) * (1.0 - attack_w)
	if up < 0.001:
		return
	var own := fposmod(float(walk.get("stride", 1.0)) * 37.0 + float(walk.get("arm", 1.0)) * 91.0, 1.0)
	var hold := EASE_HOLD_S * (0.8 + 0.7 * own)
	var u := fposmod(t / hold + own * 2.0, 2.0)                  # 0..1 on the left leg, 1..2 on the right
	var turn := EASE_S / hold
	var side := (1.0 if u < 1.0 else -1.0) * lerpf(-1.0, 1.0, smoothstep(0.0, turn, fposmod(u, 1.0)))
	var k := side * up * clampf(float(walk.get("sway", 1.0)), 0.6, 1.4)
	_add(p, &"hips_offset", Vector3(0.62 * k, 0.0, 0.0) * S)
	_add(p, &"hips", Vector3(0.0, -3.0 * k, 3.6 * k))
	_add(p, &"torso", Vector3(1.0 * up, 2.0 * k, -5.6 * k))
	_add(p, &"head", Vector3(0.0, 1.5 * k, 2.6 * k))
	# (the arms hang from tipped shoulders: they stay plumb)
	_add(p, &"upper_arm_r", Vector3(5.0 * up, 0.0, 2.0 * k - 1.0 * up))
	_add(p, &"upper_arm_l", Vector3(4.0 * up, 0.0, 2.0 * k + 1.0 * up))
	_add(p, &"shoulder_r", Vector3(0.0, -0.10 + 0.03 * br, 0.0) * up)
	_add(p, &"shoulder_l", Vector3(0.0, -0.10 + 0.03 * br, 0.0) * up)
	_add(p, &"feet", EASE_FEET * up)
	if not long_skirt:
		return
	# The leg that carries is not seen under a long skirt, and all that was left of the pose stood like a doll with its arms
	# held off (the lead, 23 December): there the trunk carries more of it, and the hands mostly lie one over the other
	# before the belt (one alone, where a hilt is in the other's way).
	_add(p, &"hips", Vector3(0.0, -3.0 * k, 1.4 * k))
	_add(p, &"torso", Vector3(1.0 * up, 4.0 * k, -2.6 * k))
	_add(p, &"head", Vector3(3.0 * up, -3.0 * k, 2.2 * k))
	var folds := (stowed or weapon_stance == &"") and fposmod(floorf(t / hold) + floorf(own * 7.0), 3.0) < 2.0
	_folded = move_toward(_folded, 1.0 if folds else 0.0, dt / FOLD_S)
	var lie := smoothstep(0.0, 1.0, _folded) * up
	if lie > 0.001:
		if _folded_pose.is_empty():
			_folded_pose = RigPoseKit.pose(FOLDED)
			for sd: float in [-1.0, 1.0]:                # they hang from the wrist, palms to the belt
				var hand := &"hand_r" if sd < 0.0 else &"hand_l"
				_folded_pose[hand] = (_folded_pose[hand] as Vector3) + Vector3(0.0, 0.0, -PALM_IN)
		for b: StringName in ARMS:
			if _folded_pose.has(b) and not (hilt_by_hand and String(b).ends_with("_l")):
				p[b] = _lerp_near(p.get(b, Vector3.ZERO), _folded_pose[b], lie)

func _base(dt: float) -> Dictionary:
	var g := style
	var k := 1.0 - exp(-10.0 * dt)
	var turning := absf(yaw_rate) * g.g(&"turn_step", 0.22) if not _steps_round() else 0.0
	var eff := speed + (turning if speed < 0.3 else 0.0)
	gait_w = lerpf(gait_w, clampf(eff / g.g(&"walk_speed", 1.7), 0.0, 1.0), k)
	var speed_run := clampf((speed - g.g(&"walk_speed", 1.7)) / maxf(g.g(&"run_speed", 4.6) - g.g(&"walk_speed", 1.7), 0.1), 0.0, 1.0)
	var target_run := maxf(speed_run, sprint_blend * clampf(speed / maxf(g.g(&"walk_speed", 1.7), 0.1), 0.0, 1.0))
	run_w = lerpf(run_w, target_run, k)
	crouch_w = lerpf(crouch_w, 1.0 if crouch and sit == &"" else 0.0, 1.0 - exp(-12.0 * dt))
	sit_w = lerpf(sit_w, 1.0 if (sit != &"" or ride) else 0.0, 1.0 - exp(-6.0 * dt)) if sit_to < 0.0 else sit_to
	ride_w = lerpf(ride_w, 1.0 if ride else 0.0, 1.0 - exp(-8.0 * dt))
	air_w = lerpf(air_w, 0.0 if on_floor else 1.0, 1.0 - exp(-14.0 * dt))
	if _was_floor and not on_floor:
		_leap_run = clampf(speed / g.g(&"run_speed", 4.6), 0.0, 1.0)
		_leap_side = 0
	# (what he holds lags behind him: it sinks as he goes up, comes up as he falls, and sinks again under the landing)
	air_lag = lerpf(air_lag, (-1.0 * sin(land_t / style.t(&"land_time", 0.3) * PI) * land_k if on_floor and land_t > 0.0 else 0.0) if on_floor else clampf(-vy / 3.6, -1.0, 1.4), 1.0 - exp(-13.0 * dt))
	if absf(air_lag) < 0.002:
		air_lag = 0.0
	if on_floor and not _was_floor and -vy > style.t(&"land_min_speed", 2.0):
		land_t = style.t(&"land_time", 0.3)
		land_k = clampf(maxf(-vy / 6.0, landing_impact), 0.3, 1.0)
	_was_floor = on_floor
	land_t = maxf(0.0, land_t - dt)
	# A walk's stride grows with the root of the speed and the leg (people quicken their steps and lengthen them
	# alike); a run's is the style's.
	var leg_m := hips_rest * LEG_OF_HIPS
	var stride := lerpf(WALK_STRIDE * sqrt(maxf(eff, 0.12) * leg_m) * float(walk.get("stride", 1.0)) * (1.0 - 0.12 * load_k),
		g.g(&"run_stride", 1.7) * leg_m / 0.75, run_w)
	if crouch_w > 0.5:
		stride = minf(stride, g.g(&"crouch_stride", 0.6))
	# (Stopped dead, by a wall, the feet draw in over a quarter of a second: they leapt under him in one tick, half a metre.)
	_stride_m = maxf(stride * (clampf(speed / eff, 0.0, 1.0) if eff > 0.01 else 0.0), _stride_m - STRIDE_IN * minf(dt, 0.05))
	leg_w = move_toward(leg_w, smoothstep(0.04, 0.3, eff), minf(dt, 0.034) * 6.0)
	var go := Vector2(local_vel.x, local_vel.z)
	if go.length() > 0.15:
		_way = go.normalized() if leg_w < 0.05 else _way.lerp(go.normalized(), 1.0 - exp(-14.0 * dt))
	var dphase := eff * dt / maxf(stride, 0.1) * TAU
	if dt > 0.0:
		foot_plant_pulse = foot_plant_pulse * exp(-14.0 * dt)
		if foot_plant_pulse < 0.001:
			foot_plant_pulse = 0.0
	if dt > 0.0 and on_floor and sit_w < 0.5 and gait_w > 0.12 and eff > 0.12 and dphase > 0.0:
		var prev_p := fposmod(phase, TAU)
		var next_p := prev_p + dphase
		# Right leg peaks forward at phase = PI * 0.5 (heel-strike -> right foot plant);
		# Left leg peaks forward at phase = PI * 1.5 (heel-strike -> left foot plant).
		if (prev_p < PI * 0.5 and next_p >= PI * 0.5) or next_p >= PI * 2.5:
			_pending_footstep = FOOTSTEP_RIGHT
			last_foot_planted = FOOTSTEP_RIGHT
			foot_plant_pulse = 1.0
			footstep_seq += 1
		elif prev_p < PI * 1.5 and next_p >= PI * 1.5:
			_pending_footstep = FOOTSTEP_LEFT
			last_foot_planted = FOOTSTEP_LEFT
			foot_plant_pulse = 1.0
			footstep_seq += 1
	_phase_rate = eff / maxf(stride, 0.1) * TAU
	phase = fmod(phase + maxf(0.0, dphase - _legs_ahead), TAU * 64.0)      # (what legs_on has walked already)
	_legs_ahead = 0.0

	var p := {}
	# Idle breathing and subtle organic standing weight shift.
	var idle_w := (1.0 - gait_w * 0.85) * (1.0 - sit_w) * (1.0 - air_w)
	var br := sin(t * style.t(&"breath_rate", 1.6)) * style.t(&"breath_amp", 1.6) * (1.0 - gait_w * 0.7)
	var weight_shift := sin(t * 0.72) * idle_w
	p[&"hips"] = Vector3(0.0, weight_shift * 1.2, weight_shift * 1.6)
	p[&"torso"] = Vector3(-br, -weight_shift * 0.9, -weight_shift * 1.3)
	p[&"head"] = Vector3(br * 0.6, sin(t * 0.43) * 1.2 * idle_w, weight_shift * 0.5)
	p[&"upper_arm_r"] = Vector3(0.0, 0.0, -2.0 - br * 0.6 - weight_shift * 0.6)
	p[&"upper_arm_l"] = Vector3(0.0, 0.0, 2.0 + br * 0.6 - weight_shift * 0.6)
	p[&"hips_offset"] = Vector3(weight_shift * 0.16 * S, br * 0.12 * S, 0.0)
	_at_ease(p, br, dt)
	# Gait (additive on top of standing / crouching).
	var w := gait_w
	var s := sin(phase)
	var c := cos(phase)
	var leg := lerpf(g.g(&"leg_swing", 30.0), g.g(&"run_leg_swing", 50.0), run_w) * w
	var knee := lerpf(g.g(&"knee", 45.0), g.g(&"run_knee", 85.0), run_w) * w
	var arm := lerpf(g.g(&"arm_swing", 24.0) * float(walk.get("arm", 1.0)) * (1.0 - 0.5 * load_k), g.g(&"run_arm_swing", 42.0), run_w) * w
	var elbow := lerpf(g.g(&"elbow", -18.0), g.g(&"run_elbow", -75.0), run_w) * w
	# metres the hips sink between two steps: little for a walker (the standing leg is all but straight), the run's own
	# (set_pose lowers longer legs further by leg_k, so a walker's true centimetres are divided by it)
	var bob := lerpf(g.g(&"bob", 0.7) * 0.045 * leg_m / 0.75 * float(walk.get("bounce", 1.0)) / maxf(leg_k, 0.5), g.g(&"run_bob", 1.3) * 0.85 * S / maxf(leg_k, 0.5), run_w) * w
	var cw := 1.0 - crouch_w * 0.45
	# Walking backwards or sideways: the swing turns with the direction of travel.
	var mv := Vector2(local_vel.x, local_vel.z)
	var fwd := 1.0
	var side := 0.0
	if mv.length() > 0.2:
		mv = mv.normalized()
		fwd = mv.y
		side = mv.x
	var ul_r := -leg * s * fwd * cw
	var ul_l := leg * s * fwd * cw
	# Swing knee lift + subtle stance-phase knee cushion right at foot strike.
	var stance_bend_r := 7.0 * w * (1.0 + 0.55 * run_w) * pow(maxf(0.0, s * fwd), 2.0) * cw
	var stance_bend_l := 7.0 * w * (1.0 + 0.55 * run_w) * pow(maxf(0.0, -s * fwd), 2.0) * cw
	var kr := knee * maxf(0.0, c) * cw + stance_bend_r + 4.0 * w
	var kl := knee * maxf(0.0, -c) * cw + stance_bend_l + 4.0 * w
	# Realistic heel-toe foot roll: dorsiflex on heel strike, plantarflex pushing off at toe-off.
	var heel_r := maxf(0.0, s * fwd) * (1.0 - maxf(0.0, c))
	var toe_r := maxf(0.0, -s * fwd) * (0.4 + 0.6 * maxf(0.0, c))
	var heel_l := maxf(0.0, -s * fwd) * (1.0 - maxf(0.0, -c))
	var toe_l := maxf(0.0, s * fwd) * (0.4 + 0.6 * maxf(0.0, -c))
	var foot_r_x := -(ul_r + kr) * 0.44 - heel_r * 14.0 * w + toe_r * 22.0 * w * (1.0 + 0.35 * run_w)
	var foot_l_x := -(ul_l + kl) * 0.44 - heel_l * 14.0 * w + toe_l * 22.0 * w * (1.0 + 0.35 * run_w)
	# Natural arm swing with shoulder follow-through & forearm/elbow phase lag.
	var s_arm := sin(phase - 0.18)
	var s_elbow_r := sin(phase - 0.65)
	var s_elbow_l := sin(phase + PI - 0.65)
	# A runner's arm goes further back than forward, and its elbow closes as it comes forward and opens behind him, the other way round
	# than a walker's: bent least in front, the forearm lay level before him and he ran as if he reached for something.
	var runs := run_w * w if not run_reaches else 0.0
	var arm_r := arm * s_arm * fwd
	var arm_l := -arm_r
	arm_r *= 1.0 - runs * RUN_ARM.x * float(arm_r < 0.0)
	arm_l *= 1.0 - runs * RUN_ARM.x * float(arm_l < 0.0)
	elbow += RUN_ARM.y * runs
	var turns := 1.0 - 2.0 * runs
	_runs = Vector3(runs, arm_r, arm_l)
	var hip_yaw := g.g(&"hip_yaw", 7.0) * s * w
	# The hip drops on the side whose foot is in the air; the trunk leans a little over the one that stands.
	var sway := minf(float(walk.get("sway", 1.0)) * (1.0 + 0.6 * load_k), 1.8)      # (more rolls the hip into what hangs on it)
	var hip_roll := g.g(&"hip_roll", 4.0) * c * w * sway
	var pelvis_y := bob * 0.5 * (cos(2.0 * phase - 0.35) - 1.0) - 0.004 * w
	var pelvis_x := c * 0.34 * S * w * (1.0 - run_w * 0.35) * sway      # over the standing foot (right leg forward at sin 1, in the air at cos 1)
	var gait := {
		&"upper_leg_r": Vector3(ul_r, 0.0, -leg * 0.5 * s * side),
		&"upper_leg_l": Vector3(ul_l, 0.0, leg * 0.5 * s * side),
		&"lower_leg_r": Vector3(kr, 0.0, 0.0),
		&"lower_leg_l": Vector3(kl, 0.0, 0.0),
		&"foot_r": Vector3(foot_r_x, 0.0, 0.0),
		&"foot_l": Vector3(foot_l_x, 0.0, 0.0),
		&"upper_arm_r": Vector3(arm_r, 0.0, -3.5 * w - 2.0 * run_w),
		&"upper_arm_l": Vector3(arm_l, 0.0, 3.5 * w + 2.0 * run_w),
		&"lower_arm_r": Vector3(elbow + minf(0.0, -arm * 0.46 * (0.5 + 0.5 * turns * s_elbow_r)), 0.0, 0.0),
		&"lower_arm_l": Vector3(elbow + minf(0.0, -arm * 0.46 * (0.5 + 0.5 * turns * s_elbow_l)), 0.0, 0.0),
		&"hand_r": Vector3(arm * 0.14 * s_elbow_r * fwd, 0.0, 0.0),
		&"hand_l": Vector3(arm * 0.14 * s_elbow_l * fwd, 0.0, 0.0),
		&"hips": Vector3(3.0 * run_w * fwd * w, hip_yaw, hip_roll + rad_to_deg(move_bank_rad) * 0.25 * (1.0 - sit_w)),
		&"torso": Vector3(g.g(&"run_lean", 14.0) * run_w * fwd + (float(walk.get("lean", 1.5)) + 7.0 * load_k) * w * (1.0 - run_w) * fwd,
			-g.g(&"torso_twist", 6.0) * float(walk.get("arm", 1.0)) * s * w - hip_yaw, -hip_roll * 0.8),
		&"head": Vector3(float(walk.get("head", 0.0)) * w - (float(walk.get("lean", 1.5)) + 5.0 * load_k) * 0.6 * w * (1.0 - run_w),
			g.g(&"torso_twist", 6.0) * float(walk.get("arm", 1.0)) * s * w * 0.8, hip_roll * 0.2),
		&"hips_offset": Vector3(pelvis_x, pelvis_y, 0.0),
	}
	if runs > 0.5:
		p[&"soft_hands"] = Vector3.ONE * 2.0      # his hands are closed, as a runner's are
	var stand := _scaled_pose(&"crouch", crouch_w)
	for b in stand:
		_add(p, b, stand[b])
	for b in gait:
		_add(p, b, (gait[b] as Vector3) * (1.0 - sit_w))
	# Sitting replaces the legs (the seat takes the weight).
	if sit_w > 0.001:
		var sp := style.pose(sit if sit != &"" else &"sit")
		if sit != &"sit_ground" and not ride and ride_w <= 0.001:
			sp = SeatedArms.with_hands(sp)
			if sit_w > 0.5 and not SeatedArms.planted:
				p[&"flat_hands"] = Vector3(1.0, 1.0, 0.0)
		if sit != &"" and leg_k != 1.0:
			# The hips stay where the bench is; on longer legs it is the feet that stand further out (real_hips scales both).
			sp = sp.duplicate()
			var seat_at: Vector3 = sp.get(&"hips_offset", Vector3.ZERO)
			sp[&"hips_offset"] = Vector3(seat_at.x, seat_at.y, seat_at.z / leg_k)
		if ride_w > 0.001 or ride:
			sp = _lerp_pose(sp, _ride_pose(dt), ride_w if not ride else maxf(ride_w, sit_w))
		_blend_into(p, sp, sit_w, false)
		if ride_w > 0.5:
			p[&"astride"] = Vector3.ONE
			p[&"gear_ik"] = Vector3(0.0, _ride_string, 0.0)      # in the saddle the off hand has the reins, not a haft
			if not _ride_loose:
				p[&"reins"] = Vector3.ONE              # and an empty hand closes on them (VoxelRig)
	if air_w > 0.001:
		_blend_into(p, _leap_pose(p), air_w, false)
	if land_t > 0.0:
		# (The knees give over the first LAND_IN seconds: all of it in the tick he touched dropped the whole body 0.3 m.)
		var whole := style.t(&"land_time", 0.3)
		var lw := sin(land_t / whole * PI * 0.5) * land_k * smoothstep(0.0, LAND_IN, whole - land_t)
		_blend_into(p, style.pose(&"land"), lw, false)
	return p


# ---------- 2-3. stance, weapon-family upper-body split, clips, block ----------

## The weapon stance right now as blendable targets (RigPoseKit.canon form): rest and ready by ready_w, the
## bow's draw, block on top by block_w. Authored in RigStances.
func _stance_spec(ws: StringName) -> Dictionary:
	if ws == &"shield_guard" and buckler:
		ws = &"buckler_guard"
	if ws == &"bow_draw" and shooter != &"":
		ws = shooter
	var rest := RigStances.stance_spec(ws, &"rest")
	if low_w > 0.001:
		var low := RigStances.stance_spec(ws, &"rest_low")
		if not low.is_empty():
			rest = RigPoseKit.mix(rest, low, low_w)
	if family == &"" and rest.has("r"):          # nothing in it
		rest = rest.duplicate()
		rest["r"] = RigStances.hanging_r()
	var sp := RigPoseKit.mix(rest, RigStances.stance_spec(ws, &"ready"), ready_w)
	if _to_haft() and rest.has("l") and not sp.has("l"):
		sp = sp.duplicate()                      # on its way to the haft it still hangs: let go now, it would swing off with his stride
		sp["l"] = rest["l"]
	if ws == &"bow_draw":
		sp = _bow_spec(sp)
	elif ws == shooter and shooter != &"":
		sp = _shooter_spec(sp)
	if block_w > 0.0:
		sp = RigPoseKit.mix(sp, _block_spec(ws), block_w)
	if air_lag != 0.0 and attack_w < 0.5:
		sp = sp.duplicate()
		for sd: String in ["r", "l"]:
			if sp.has(sd):
				var arm: Dictionary = (sp[sd] as Dictionary).duplicate()
				for key: String in ["fist", "wrist"]:
					if arm.has(key):
						arm[key] = (arm[key] as Vector3) + Vector3(0.0, air_lag * LAG_VOX, -0.35 * absf(air_lag))
				sp[sd] = arm
	return sp


func _to_haft() -> bool:
	return _on_haft < 1.0 and not stowed and not reach_plain


## The raised guard: the stance's block, or in the directional style the guard turned to the side he meets.
func _block_spec(ws: StringName) -> Dictionary:
	var b := RigStances.stance_spec(ws, &"block")
	for side: StringName in _side_w:
		var w: float = _side_w[side]
		if w > 0.001:
			b = RigPoseKit.mix(b, RigStances.side_guard(ws, side), w)
	return b


## The same, solved to bone angles (degrees; shoulders and hips_offset in voxels).
func _weapon_family_pose(ws: StringName) -> Dictionary:
	return RigPoseKit.pose(_stance_spec(ws))


func _stance(p: Dictionary, dt: float) -> void:
	if sit_w > 0.5:
		if saddle != null:            # what he fights with up there, not what he held as he got on: his casts and throws are drawn by it
			_last_weapon_stance = get_effective_weapon_stance()
		return
	var ws := get_effective_weapon_stance()
	if ws == &"shield_guard" and weapon_stance != &"shield_guard" and not shield_raised:
		ws = &"blade_1h"
	var k := 1.0 - exp(-12.0 * dt) if dt > 0.0 else 1.0
	ready_w = _settle(lerpf(ready_w, 1.0 if ready else 0.0, k), 1.0 if ready else 0.0)
	low_w = _settle(lerpf(low_w, 1.0 if low_carry else 0.0, k * 0.7), 1.0 if low_carry else 0.0)
	if fsm != null and fsm.is_attack():
		# A blow from the relaxed carry is the same blow (CombatReadiness): the guard is taken at once, so the
		# hands, the grip and the reach are those of a blow from guard (the swing's cross-fade hides the step).
		ready_w = 1.0
	var attacking := fsm != null and fsm.is_attack()
	attack_w = lerpf(attack_w, 1.0 if attacking else 0.0, 1.0 - exp(-18.0 * dt) if dt > 0.0 else 1.0)
	# A swing sampled on its keys starts and ends on the stance itself, body and all (_key_spec's ready key), so the
	# stance layer hands the body over at once and takes it back at once. Round nine: the ready key used to hold the arms
	# only, so every blow began and ended with the body turned square (a spearman side-on at 60 degrees swung his
	# levelled spear out to the left at the end of each recovery, then snapped side-on again).
	var keyed := attacking and _keyed_swing()
	# A shot has no clip and is all stance (_bow_spec): its side-on body belongs to it. (The game dropped that turn the moment
	# the draw began: arms drawn for a body side-on to the mark, on one that stood square, laid the bow across him.)
	var bodiless := attacking and not keyed and (ws != &"bow_draw" or ride_w > 0.5)
	_soft_attack_w = lerpf(_soft_attack_w, 1.0 if bodiless else 0.0, 1.0 - exp(-18.0 * dt) if dt > 0.0 else 1.0)
	# Block: the FSM's block state, or a shield held raised (PR3: the shield pose only with a shield stance).
	var blocking := (fsm != null and fsm.state == ActionFSM.State.BLOCK) or (shield_raised and ws == &"shield_guard")
	block_w = _settle(lerpf(block_w, 1.0 if blocking else 0.0, 1.0 - exp(-22.0 * dt) if dt > 0.0 else 1.0), 1.0 if blocking else 0.0)
	if guard_side != &"" or not _side_w.is_empty():
		var turn := 1.0 - exp(-20.0 * dt) if dt > 0.0 else 1.0
		if guard_side != &"" and not _side_w.has(guard_side):
			_side_w[guard_side] = 0.0
		for side: StringName in _side_w.keys():
			_side_w[side] = _settle(lerpf(_side_w[side], 1.0 if side == guard_side else 0.0, turn), 1.0 if side == guard_side else 0.0)
			if _side_w[side] <= 0.0 and side != guard_side:
				_side_w.erase(side)
	if ws == &"":
		_last_weapon_stance = ws
		_stance_arms = {}
		_stance_body = {}
		return
	if ws != _last_weapon_stance:
		_ws_xfrom = _last.duplicate() if dt > 0.0 else {}
		_ws_xfade = 1.0 if (dt > 0.0 and not _ws_xfrom.is_empty()) else 0.0
		_last_weapon_stance = ws
	var spec := _stance_spec(ws)
	_stance_arms = {}
	for side: String in ["r", "l"]:
		if spec.has(side):
			_stance_arms[side] = spec[side]
	_stance_body = {}
	for b: String in ["hips", "torso", "head", "hips_offset"]:
		if spec.has(b):
			_stance_body[b] = spec[b]
	# Solving costs two arm solves; a fighter standing in a settled stance reuses the last one.
	if ws == &"bow_draw":
		_bow_update(dt)
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [_to_haft(), ws, ready_w, block_w, _bow_key() if ws == &"bow_draw" else "", buckler, low_w, str(_side_w) if not _side_w.is_empty() else ""]
	if key != _stance_key:
		_stance_key = key
		_stance_solved = RigPoseKit.pose(spec)
	var wsp := _stance_solved
	# Put away, his hands hold nothing: the arms hang and swing as anybody's (RigActor._put_away).
	var full := 0.0 if stowed and not attacking and not blocking else 1.0
	_full_w = move_toward(_full_w, full, dt / FILL_S) if dt > 0.0 and not attacking and not blocking else full
	var free_w := (1.0 - sit_w) * smoothstep(0.0, 1.0, _full_w)
	if ws == &"fists":
		free_w *= maxf(ready_w, maxf(block_w, attack_w))      # out of a fight empty hands hang and swing as anybody's do
	var body_w := free_w * (0.0 if keyed else 1.0 - _soft_attack_w)   # a swing clip brings its own torso and head turn
	var led := free_w > 0.0 and free_w < 1.0 and sit_w <= 0.0 and not reach_plain and ws != &"fists"
	# He runs with his weapon out and no foe near: an empty hand is a runner's, and what he carries goes along with him a little.
	# (Held by the stance his arms hung dead beside him while his legs ran.)
	var hands: Vector2 = RUN_HANDS.get(ws, Vector2.ZERO) if weapon_stance == ws else Vector2.ZERO
	var pumps := _runs.x * (1.0 - maxf(ready_w, maxf(block_w, attack_w)))
	_pumps = minf(pumps, _pumps + dt / PUMPS_IN_S) if dt > 0.0 else pumps      # (the guard takes them at once, the run only by and by)
	pumps = _pumps
	if pumps > 0.001 and hands != Vector2.ZERO:
		wsp = wsp.duplicate()
		for i in 2:
			if hands[i] >= 1.0:
				for b: StringName in ARMS:
					if wsp.has(b) and String(b).ends_with("_r" if i == 0 else "_l"):
						wsp[b] = (wsp[b] as Vector3).lerp(p.get(b, Vector3.ZERO), pumps)
			else:
				var b := &"upper_arm_r" if i == 0 else &"upper_arm_l"
				wsp[b] = (wsp[b] as Vector3) + Vector3(_runs[1 + i] * hands[i] * pumps, 0.0, 0.0)
	if led:                                  # the hands fill or empty: each goes its way, not joint by joint
		for side in [-1, 1]:
			if wsp.has(&"upper_arm_r" if side < 0 else &"upper_arm_l"):
				p.merge(RigPoseKit.travel(side, p, wsp, Vector3.INF, free_w), true)
	for b in wsp:
		var v: Vector3 = wsp[b]
		if b in ARMS:
			if not led:
				p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(v, free_w)
		elif b == &"hips":
			# A side-on stance turns the hips while standing; walking, the legs face the way they go and the
			# torso takes the whole turn instead. Drawing a bow the hips come round with it all the same (the legs step on
			# their own, VoxelRig.walk_legs): the waist alone would be wrung half round.
			var up := gait_w * (1.0 - (HIPS_ALONG * aim_w if _last_weapon_stance == &"bow_draw" else 0.0))
			_add(p, &"hips", v * body_w * (1.0 - up))
			_add(p, &"torso", v * body_w * up)
		elif b == &"hips_offset":
			_add(p, b, v * S * body_w)
		elif b == &"feet":
			_add(p, b, v * free_w)                   # the stance's footing holds through a blow; a blow adds its step
		elif b == &"gear_ik":
			pass
		else:
			_add(p, b, v * body_w)
	# What the hands do with the gear (VoxelRig.set_pose): x = the left hand on a two-handed haft, y = the
	# bow's draw. Always present under a weapon stance, so a free hand stays free.
	# z = how far up the haft the main hand holds it (voxels, from the stance; a swing takes its own grip).
	var slide := (spec.get("gear_ik", Vector3.ZERO) as Vector3).z * free_w * (1.0 - attack_w)
	# The off hand is on a two-handed haft as far as the stance says (a carry out of the fight may leave it free:
	# the greatsword on the shoulder, the spear upright); a stance that does not say holds it.
	var two := clampf((spec.get("gear_ik", Vector3.ZERO) as Vector3).x, 0.0, 1.0)
	# It lets go before the other takes the weapon to its place, and comes to it again as the arms fill (it jumped 86 cm in a tick).
	if not reach_plain:
		_on_haft = 0.0 if stowed else minf(_on_haft + maxf(dt, 0.0) / HAFT_S, 1.0) if dt > 0.0 and not attacking and not blocking else 1.0
		two *= smoothstep(0.0, 1.0, _on_haft)
		if reach_t >= 0.0 and not reach_draws:
			two *= 1.0 - smoothstep(0.0, 0.45, reach_t / reach_s())
	elif stowed:
		two = 0.0
	if fsm != null and fsm.is_attack():
		two = 1.0
	p[&"gear_ik"] = Vector3(two if (ws in TWO_HAND_STANCES and not (fsm != null and fsm.is_down())) else 0.0,
		_bow_string() if ws == &"bow_draw" and shooter == &"" else 0.0, slide)
	if ws == &"bow_draw":
		_bow_tremble(p)
	if _ws_xfade > 0.0 and dt > 0.0:
		_ws_xfade = maxf(0.0, _ws_xfade - dt / 0.14)
		var xk := _ws_xfade * _ws_xfade
		for b: StringName in UPPER:
			if _ws_xfrom.has(b):
				p[b] = _lerp_near(p.get(b, Vector3.ZERO), _ws_xfrom[b], xk)
	# Stance silhouettes: additive, blended toward the current stance over the switch time.
	for sid: StringName in [&"guard", &"flow", &"press"]:
		var target := 1.0 if stance == sid and (ready or attacking) else 0.0
		# A blow from the relaxed carry stands exactly as a blow from guard (CombatReadiness: no cost, the same blade).
		var w := target if attacking else lerpf(float(stance_w.get(sid, 0.0)), target, 1.0 - exp(-10.0 * dt))
		stance_w[sid] = w
		if w > 0.001:
			var sp := style.pose(StringName("stance_%s" % sid))
			for b in sp:
				if b in ARMS:
					continue                 # the arms hold the weapon where the stance put it (no clipping)
				_add(p, b, (sp[b] as Vector3) * w * (S if b == &"hips_offset" else 1.0) * (1.0 - sit_w))


const DEATH_IN_S := 0.14           # s in which the legs and the hips go from where they were into the fall
## The ways the dead lie: for the arm toward the blow and the other one [how far out from his side, which way its elbow bends (-90 in
## toward him, +90 away over his head), how far it bends], and the knees [fallen aside, bent]. Which, and which side it is, by his own
## seed and the blow (`lies_as`, `lies_left`). Never both arms stretched out: that is a man on a cross.
const LIES_ON_BACK := [
	[[16.0, -58.0, 98.0], [44.0, 84.0, 26.0], [0.0, 0.0], [30.0, 58.0]],         # a hand on the belly
	[[112.0, 84.0, 78.0], [9.0, -80.0, 16.0], [26.0, 50.0], [0.0, 0.0]],         # an arm bent by his head
	[[14.0, -56.0, 84.0], [104.0, 84.0, 92.0], [0.0, 0.0], [20.0, 34.0]],        # the one and the other
	[[8.0, -84.0, 30.0], [38.0, 84.0, 48.0], [34.0, 66.0], [6.0, 10.0]]]         # both low, a knee far aside
const LIES_ON_FACE := [
	[[108.0, 84.0, 88.0], [6.0, -80.0, 12.0], [32.0, 62.0], [0.0, 0.0]],
	[[5.0, -80.0, 12.0], [46.0, 84.0, 58.0], [0.0, 0.0], [26.0, 48.0]],
	[[92.0, 86.0, 112.0], [6.0, -80.0, 20.0], [0.0, 0.0], [14.0, 20.0]]]
var lies_as := 0                   # his own seed (RigActor._topple)
var lies_left := false             # the blow came from his left
static var lies_alike := false     # a planted fault: all with both arms out along the ground


## An arm of one who lies, in degrees: out from his side, its elbow turned so that it bends along the ground.
static func _lying_arm(left: bool, how: Array) -> Array:
	var k := 1.0 if left else -1.0
	var up := (Basis(Vector3.BACK, deg_to_rad(float(how[0]) * k)) * Basis(Vector3.UP, deg_to_rad(float(how[1]) * k))).get_euler()
	return [Vector3(rad_to_deg(up.x), rad_to_deg(up.y), rad_to_deg(up.z)), Vector3(-float(how[2]), 0, 0)]


const LEGS_SLOPE := 6.5
static var legs_reach := true      # a planted fault (test_tpose_detector FEET): his heels stay a hand over the ground


func _lying(on_back: bool) -> Dictionary:
	var out := {torso = Vector3(-2, 0, 4), head = Vector3(-4 if on_back else -6, (34 if on_back else 42) * (1 if lies_as & 8 else -1), 0)}
	var ways := LIES_ON_BACK if on_back else LIES_ON_FACE
	var way: Array = ways[lies_as % ways.size()]
	if lies_alike:
		way = [[58.0, 0.0, 8.0], [40.0, 0.0, 8.0], [0.0, 0.0], [0.0, 0.0]]
	for i in 2:
		var left := (i == 0) == lies_left
		var sd := "_l" if left else "_r"
		var k := 1.0 if left else -1.0
		var arm := _lying_arm(left, way[i])
		out[StringName("upper_arm" + sd)] = arm[0]
		out[StringName("lower_arm" + sd)] = arm[1]
		out[StringName("hand" + sd)] = Vector3(0, (70.0 if (lies_as >> (4 + i)) & 1 else -25.0) * k, 0)          # a palm up, or down
		var knee: Array = way[2 + i]
		# (the hip joint lies a hand over the ground: the leg slopes down from it, or the heels hang in the air)
		var down := Basis(Vector3.RIGHT, deg_to_rad((LEGS_SLOPE if on_back else -LEGS_SLOPE) if legs_reach else 0.0))
		if float(knee[0]) > 0.0:
			down = down * Basis(Vector3.BACK, deg_to_rad(float(knee[0]) * k)) * Basis(Vector3.UP, deg_to_rad(80.0 * k))
		var th := down.get_euler()
		out[StringName("upper_leg" + sd)] = Vector3(rad_to_deg(th.x), rad_to_deg(th.y), rad_to_deg(th.z))
		out[StringName("lower_leg" + sd)] = Vector3(float(knee[1]), 0, 0)
	return out


static var death_unfolds := true   # a planted fault (test_tpose_detector LIES): he falls over kneeling and lies so
static var death_eases := true     # a planted fault (test_tpose_detector FELLED): the whole pose changes in one tick, both arms fly out


func _clip_layer(p: Dictionary, dt: float) -> void:
	_high_step(dt)
	var name := fsm.clip if fsm else &""
	var stepping := 0.0
	thrust_grip = 0.0
	slide_l = 0.0
	var ws := _last_weapon_stance
	# The bow is never swung: its wind-up is the nock and draw, its active the loose (the stance layer's bow
	# sequence, _bow_spec). Its clip only keeps the FSM's clock.
	if ws == &"bow_draw" and fsm != null and fsm.is_attack():
		name = &""
	if saddle != null and fsm != null and (fsm.is_attack() or fsm.state == ActionFSM.State.SHOVE):
		name = &""                       # astride the ride layer plays it (_ride_fight)
	if name != _last_clip:
		_xfrom = _last.duplicate()
		_xfade = 1.0 if not _xfrom.is_empty() else 0.0
		_last_clip = name
	if name != &"":
		var c := style.clip(name)
		if not c.is_empty():
			if name == &"dodge" and _dodge_kind != &"hop":
				_dodge_layer(p, c)
			else:
				var cp := _sample(c, _tele_t(c))
				if cp.has(&"free_l"):
					var keep := 1.0 - clampf((cp[&"free_l"] as Vector3).x, 0.0, 1.0)
					cp.erase(&"free_l")
					var g := p.get(&"gear_ik", Vector3.ZERO) as Vector3
					p[&"gear_ik"] = Vector3(g.x * keep, g.y, g.z)
				# A held (charged) swing winds deeper.
				if fsm.is_attack() and fsm.charge() > 0.0 and fsm.clip_t >= float(c.get("windup", 0.0)) - 0.001:
					cp = _scaled(cp, lerpf(1.0, style.t(&"heavy_wind_extra", 1.15), fsm.charge()), _on_line())
				else:
					# The held coil: a heavy draws back deeper through the hold, a light one settles a touch (let go
					# over the first of the drive, so the blow starts from where the hold left it).
					var tc := _tele_carry(c)
					if tc.z > 0.0 and tc.y > 0.0:
						var deeper := 0.1 * smoothstep(0.0, 1.0, tc.y) if telegraph_heavy else 0.04 * sin(tc.y * PI * 0.5)
						cp = _scaled(cp, 1.0 + deeper * tc.z, _on_line())
				var fade := float(c.get("fade", 0.0))
				var w := 1.0
				if name == &"death":                 # from how he stood or sat into the fall, and he stays in it
					w = smoothstep(0.0, DEATH_IN_S, fsm.clip_t) if death_eases else 1.0
				elif fade > 0.0:
					w = clampf(fsm.clip_t / fade, 0.0, 1.0) * clampf((float(c.length) - fsm.clip_t) / fade, 0.0, 1.0)
				if c.get("mask", &"upper") == &"upper":
					_overlay(p, cp, w)
				else:
					_blend_into(p, cp, w, true)
				if fsm.is_attack():
					_attack_body(p, c, dt)
					stepping = _step_target(c)
	if _xfade > 0.0:
		_xfade = maxf(0.0, _xfade - dt / 0.09)
		var k := _xfade * _xfade
		for b in _xfrom:
			if b in UPPER:
				p[b] = _lerp_near(p.get(b, Vector3.ZERO), _xfrom[b], k)
	_step(p, stepping, dt)


## Is the swing now playing one that is sampled on RigStances' keys (_sample_targets)?
func _keyed_swing() -> bool:
	if fsm == null or not fsm.is_attack() or fsm.clip == &"" or weapon_stance == &"bow_draw" or _last_weapon_stance == &"bow_draw":
		return false
	var c := style.clip(fsm.clip)
	var keys: Array = c.get("keys", [])
	return keys.size() > 1 and not RigStances.attack_spec(keys[1][1]).is_empty()


## Should the front foot be out (1) or home (0) at this moment of the swing clip `c`? Sets how far it goes.
func _step_target(c: Dictionary) -> float:
	if not RigCombatMotion.is_swing(c) or _last_weapon_stance == &"staff_channel" or _last_weapon_stance == &"bow_draw":
		return 0.0
	var w := maxf(float(c.windup), 0.0001)
	var a1 := float((c.active as Array)[1])
	var length := float(c.length)
	var heavy := fsm.heavy or (telegraph and telegraph_heavy)
	var out_s := STEP_OUT_S * (1.4 if heavy else 1.0)
	# Out so that it lands as the edge goes live; home from the middle of the recovery.
	var go := maxf(w - out_s, w * 0.2)
	var back := a1 + (length - a1) * 0.5
	if fsm.clip_t < go or fsm.clip_t >= back:
		return 0.0
	var m := STEP_HEAVY_M if heavy else STEP_LIGHT_M
	if _last_weapon_stance == &"dagger":
		m *= 0.8
	if fsm.dir == &"thrust":
		m *= 1.15
	_step_m = m
	return 1.0


## Moves the stepping foot toward `target` (0 home, 1 out) at the step's pace and writes the pose's `step`.
func _step(p: Dictionary, target: float, dt: float) -> void:
	if dt > 0.0 and step_w != target:
		var heavy := fsm != null and fsm.heavy
		var secs := STEP_OUT_S * (1.4 if heavy else 1.0) if target > step_w else STEP_BACK_S
		step_w = move_toward(step_w, target, dt / secs)
	if step_w <= 0.0:
		return
	var s := step_w * step_w * (3.0 - 2.0 * step_w)
	var air := sin(PI * step_w)
	# The back foot is drawn up a little behind a heavy blow's long step.
	p[&"step"] = Vector3(_step_m * s, STEP_LIFT_M * air * (1.0 if _step_m > 0.45 else 0.75), maxf(0.0, _step_m - 0.4) * s)


## The body's share of a swing (RigCombatMotion.attack_body): coil, drive and follow-through on the hips, legs,
## trunk and head. A staff's cast borrows the body of the swing its gesture is like. Also sends the beats only
## the clip knows: the coil reached (windup_full) and a held swing turning heavy (heavy_commit).
func _attack_body(p: Dictionary, c: Dictionary, dt: float) -> void:
	var dir := fsm.dir
	var scale := 1.0
	if _last_weapon_stance == &"staff_channel":
		dir = RigCombatMotion.GESTURE_DIR.get(spell_gesture, &"thrust")
		scale = 0.75
	var charge := fsm.charge() if fsm.state == ActionFSM.State.WINDUP else 0.0
	if _last_weapon_stance == &"staff_channel":
		charge = maxf(charge, cast_charge if fsm.state == ActionFSM.State.WINDUP else 0.0)
	var heavy_body := fsm.heavy or charge > 0.6
	if _tele_on():
		# The strain of a held heavy coil (deeper and trembling); a light coil is held still, poised.
		heavy_body = telegraph_heavy or fsm.heavy
		charge = 0.55 + 0.45 * _tele_hold(c) if telegraph_heavy else 0.0
	elif telegraph and telegraph_heavy and fsm.state == ActionFSM.State.ACTIVE:
		# The held strain is let go over the drive (with the hold's sink), not dropped on the blow's first tick.
		charge = _tele_carry(c).z
	var legs := (1.0 - gait_w) * (1.0 - crouch_w) * (1.0 - sit_w)
	var bp := RigCombatMotion.attack_body(c, _tele_t(c), dir, heavy_body, charge, t, legs, scale, 0.0 if throwing != &"" and not RigAim.leans else 1.0)
	if _on_line():
		for bn: StringName in [&"hips", &"head", &"upper_leg_l", &"upper_leg_r"]:
			if bp.has(bn):
				var w: Vector3 = bp[bn]
				bp[bn] = Vector3(w.x, 0.0, w.z)
	if _last_weapon_stance == &"shield_guard" and not buckler:
		# Behind a board the cut is the arm's and the shoulders': the hips turn a third as far, so the board stays
		# before the body (the keys carry the rest, RigStances shield_*).
		for b: StringName in [&"hips", &"head", &"upper_leg_l", &"upper_leg_r"]:
			if bp.has(b):
				var v: Vector3 = bp[b]
				bp[b] = Vector3(v.x, v.y * SHIELD_YAW_K, v.z)
	var tc := _tele_carry(c)
	if tc.z > 0.0:
		var u := tc.x * tc.z
		var hold := tc.y * tc.z
		# The held moment's shape: a heavy sinks and rears back over its weapon, a light one leans in, ready.
		if telegraph_heavy:
			_add(p, &"hips_offset", Vector3(0.0, -0.9 * u - 0.5 * hold, -0.4 * u) * S)
			_add(p, &"torso", Vector3(-8.0 * u - 4.0 * hold, 0.0, 0.0))
			_add(p, &"head", Vector3(6.0 * u + 3.0 * hold, 0.0, 0.0))
		else:
			_add(p, &"hips_offset", Vector3(0.0, -0.35 * u, 0.15 * u) * S)
			_add(p, &"torso", Vector3(5.0 * u, 0.0, 0.0))
	for b in bp:
		_add(p, b, (bp[b] as Vector3) * (S if b == &"hips_offset" else 1.0))
	if dt <= 0.0:
		return
	var coiled := fsm.clip_t >= float(c.get("windup", 0.0)) - 0.0005
	if _tele_on():
		coiled = fsm.clip_t / maxf(float(c.get("windup", 0.2)), 0.001) >= (TELE_REACH_HEAVY if telegraph_heavy else TELE_REACH_LIGHT)
	if fsm.state == ActionFSM.State.WINDUP and coiled and _beat_windup_id != fsm.swing_id:
		_beat_windup_id = fsm.swing_id
		event.emit(&"windup_full", {charging = fsm.charging})
	if fsm.charging and fsm.hold >= ActionFSM.HOLD_T and _beat_heavy_id != fsm.swing_id:
		_beat_heavy_id = fsm.swing_id
		event.emit(&"heavy_commit", {})
	if _last_weapon_stance == &"staff_channel":
		if cast_charge >= 0.98 and not _charge_beat:
			_charge_beat = true
			event.emit(&"charge_full", {spell = spell_gesture})
		elif cast_charge < 0.5:
			_charge_beat = false


func _tele_on() -> bool:
	return telegraph and fsm != null and fsm.state == ActionFSM.State.WINDUP and fsm.is_attack() and not fsm.charging


## The clip time the wind-up is posed at: for a telegraphing fighter the coil is reached at TELE_REACH of the
## wind-up (a light one fast out of guard, a heavy one heaving up) and held there; otherwise the FSM's clock.
func _tele_t(c: Dictionary) -> float:
	if not _tele_on():
		return fsm.clip_t
	var w := maxf(float(c.get("windup", 0.2)), 0.001)
	var u := fsm.clip_t / w
	var x := clampf(u / (TELE_REACH_HEAVY if telegraph_heavy else TELE_REACH_LIGHT), 0.0, 1.0)
	var held := TELE_HELD_HEAVY if telegraph_heavy else TELE_HELD_LIGHT
	var k := smoothstep(0.0, 1.0, x) if telegraph_heavy else 1.0 - pow(1.0 - x, 3.0)
	var trig := smoothstep(1.0 - TELE_TRIGGER, 1.0, u)
	return w * (held * k + (1.0 - held) * trig)


## A telegraphing swing's coil share x (0..1), hold y (0..1) and weight z: 1 through the wind-up, let go over the
## first 60 % of the live edge. Zero for anyone else.
func _tele_carry(c: Dictionary) -> Vector3:
	if not telegraph or fsm == null or not fsm.is_attack() or fsm.charging:
		return Vector3.ZERO
	var w := maxf(float(c.get("windup", 0.2)), 0.001)
	if fsm.state == ActionFSM.State.WINDUP:
		return Vector3(_tele_t(c) / w, _tele_hold(c), 1.0)
	var a1 := float((c.get("active", [w, w + 0.1]) as Array)[1])
	return Vector3(1.0, 1.0, 1.0 - smoothstep(w, w + (a1 - w) * 0.6, fsm.clip_t))


## 0..1 through the held moment (0 until the coil is reached).
func _tele_hold(c: Dictionary) -> float:
	if not _tele_on():
		return 0.0
	var w := maxf(float(c.get("windup", 0.2)), 0.001)
	var r := TELE_REACH_HEAVY if telegraph_heavy else TELE_REACH_LIGHT
	return clampf((fsm.clip_t / w - r) / (1.0 - TELE_TRIGGER - r), 0.0, 1.0)


## A third-person roll or a first-person step (RigCombatMotion.dodge_body) instead of the old hop clip.
func _dodge_layer(p: Dictionary, c: Dictionary) -> void:
	var u := clampf(fsm.clip_t / maxf(fsm.dodge_time(), 0.01), 0.0, 1.0)
	var db := RigCombatMotion.dodge_body(_dodge_kind, dodge_dir, u)
	var pose: Dictionary = db.get("pose", {})
	for b in pose:
		_add(p, b, (pose[b] as Vector3) * (S if b == &"hips_offset" else 1.0))
	var tuck := float(db.get("arms_tuck", 0.0))
	if tuck > 0.0:
		# Arms in, the weapon held close across the chest through the roll.
		for side: Array in [["_r", -1.0], ["_l", 1.0]]:
			var k: String = side[0]
			p[StringName("upper_arm" + k)] = (p.get(StringName("upper_arm" + k), Vector3.ZERO) as Vector3).lerp(Vector3(-55, 0, 12.0 * float(side[1])), tuck)
			p[StringName("lower_arm" + k)] = (p.get(StringName("lower_arm" + k), Vector3.ZERO) as Vector3).lerp(Vector3(-100, 0, 0), tuck)
	if db.has("root_rot"):
		p[&"root_rot"] = db.root_rot
		p[&"root_pivot"] = db.root_pivot
		p[&"cloak_rolls"] = Vector3(float(db.get("cloak_rolls", 0.0)), 0.0, 0.0)


## A step to the side (or a hop back) is two steps: the foot on that side goes out first, the other pushes, comes off the
## ground and is drawn after it. A foot that stands stays on its spot while the body goes over it (VoxelRig.walk_legs).
const DODGE_LIFT := 0.10               # m a foot comes off the ground on its way
func _dodge_legs(p: Dictionary) -> void:
	if p.has(&"root_rot"):
		return                                 # (the roll has its legs under it by its own keys)
	var u := clampf(fsm.clip_t / maxf(fsm.dodge_time(), 0.01), 0.0, 1.0)
	var lead := _dodge_foot(0, smoothstep(0.02, 0.50, u), clampf((u - 0.02) / 0.54, 0.0, 1.0), 0.0)
	var after := _dodge_foot(1, smoothstep(0.12, 0.74, u), clampf((u - 0.10) / 0.70, 0.0, 1.0), 30.0 * smoothstep(0.0, 0.2, u))
	var left := dodge_dir.x >= 0.0
	var w := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.86, 1.0, u))
	plant_w = minf(1.0, 2.0 * (1.0 - w))                          # (what is not in the step yet, or no more, stands on the floor)
	p[&"step_w"] = Vector3(w, dodge_dir.x, dodge_dir.z)
	p[&"step_l"] = lead if left else after
	p[&"step_r"] = after if left else lead


## (metres ahead of his place under the hip along the dodge, metres off the ground, degrees the heel is up)
var _dodge_to: Array[float] = [0.0, 0.0]      # where each foot comes down, settled once it is down
func _dodge_foot(i: int, on: float, high: float, push: float) -> Vector3:
	if on < 1.0:
		_dodge_to[i] = dodge_gone + dodge_left
	var most := 0.75 * hips_rest * LEG_OF_HIPS      # (no further than the bent leg reaches with the sole on the floor)
	return Vector3(clampf(_dodge_to[i] * on - dodge_gone, -most, most), DODGE_LIFT * sin(PI * pow(high, 0.8)), push * (1.0 - on))


## Samples a clip's keyframes at time ct. A five-key swing is timed by RigCombatMotion.key_at (anticipation,
## strike, stick, return); anything else eases between keys (smoothstep).
func _sample(c: Dictionary, ct: float) -> Dictionary:
	var keys: Array = c.keys
	if keys.is_empty():
		return {}
	if not _stance_arms.is_empty() and keys.size() > 1 and not RigStances.attack_spec(keys[1][1]).is_empty():
		return _sample_targets(keys, ct, c)
	var seg := RigCombatMotion.key_at(c, ct, fsm != null and fsm.heavy)
	if not seg.is_empty():
		var i := int(seg[0])
		return _lerp_pose(_key_pose(keys[i][1]), _key_pose(keys[i + 1][1]), float(seg[1]))
	if ct <= float(keys[0][0]):
		return _key_pose(keys[0][1])
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if ct <= float(b[0]):
			var f := (ct - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
			f = f * f * (3.0 - 2.0 * f)
			return _lerp_pose(_key_pose(a[1]), _key_pose(b[1]), f)
	return _key_pose(keys[-1][1])


## A swing clip sampled on its fist targets (RigStances.ATTACKS) and solved: the fist moves in straight lines
## between keys, so a swing authored clear of the body stays clear between keys. The first and last key
## ("<family>_ready") are the stance the fighter is actually standing in.
func _sample_targets(keys: Array, ct: float, c: Dictionary = {}) -> Dictionary:
	var sp: Dictionary
	var seg := RigCombatMotion.key_at(c, ct, fsm != null and fsm.heavy) if not c.is_empty() else []
	var free_l := 0.0
	if not seg.is_empty() and (int(seg[0]) == 1 or int(seg[0]) == 2):
		# Through the live frames the weapon's point moves at an even pace (the lead, 12-17: steps within a factor of
		# two): the window is shared between wind -> mid and mid -> end by how far the point travels on each.
		var u := (float(seg[0]) - 1.0 + float(seg[1])) * 0.5
		var a: Dictionary = _key_spec(keys[1][1])
		var m: Dictionary = _key_spec(keys[2][1])
		var e: Dictionary = _key_spec(keys[3][1])
		var d1 := _tip_travel(a, m)
		var d2 := _tip_travel(m, e)
		var r := clampf(d1 / maxf(d1 + d2, 0.001), 0.2, 0.8)
		if u < r:
			seg = [1, u / r]
		else:
			seg = [2, (u - r) / (1.0 - r)]
	if not seg.is_empty():
		var i := int(seg[0])
		var ka := _key_spec(keys[i][1])
		var kb := _key_spec(keys[i + 1][1])
		var f := float(seg[1])
		if i == 3:
			# The way home may have a key of its own ("<...>_back", RigStances): end -> back -> stance.
			var via := _key_back(keys[3][1])
			if not via.is_empty():
				if f < BACK_AT:
					kb = via
					f = f / BACK_AT
				else:
					ka = via
					f = (f - BACK_AT) / (1.0 - BACK_AT)
		sp = RigPoseKit.mix(ka, kb, f)
		free_l = lerpf(_key_free_l(keys[i][1]), _key_free_l(keys[i + 1][1]), float(seg[1]))
		# (down before the haft is up, back up as it falls)
		slide_l = lerpf(float(ka.get("slide_l", 0.0)), float(kb.get("slide_l", 0.0)), minf(f * 2.0, 1.0) if i == 0 else f)
		thrust_grip = lerpf(_key_thrust_grip(keys[i][1]), _key_thrust_grip(keys[i + 1][1]), float(seg[1]))
	elif ct <= float(keys[0][0]):
		sp = _key_spec(keys[0][1])
	elif ct >= float(keys[-1][0]):
		sp = _key_spec(keys[-1][1])
	else:
		for i in range(keys.size() - 1):
			var a: Array = keys[i]
			var b: Array = keys[i + 1]
			if ct <= float(b[0]):
				var f := (ct - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
				f = f * f * (3.0 - 2.0 * f)
				sp = RigPoseKit.mix(_key_spec(a[1]), _key_spec(b[1]), f)
				break
	sp = _aim_low(sp)
	if thrust_grip > 0.0 and sp.has("r"):
		var rr: Dictionary = (sp["r"] as Dictionary).duplicate()
		rr["thrust"] = thrust_grip                     # RigPoseKit.arm turns the hand by VoxelGear.unslant(thrust_grip)
		sp = sp.duplicate()
		sp["r"] = rr
	var out := RigPoseKit.pose(sp)
	out.erase(&"gear_ik")
	if free_l > 0.001:
		out[&"free_l"] = Vector3.ONE * free_l          # read and removed by _clip_layer: the off hand lets go
	elif sp.has("l") and _last_weapon_stance in TWO_HAND_STANCES:
		for b: StringName in [&"upper_arm_l", &"lower_arm_l", &"hand_l", &"shoulder_l"]:
			out.erase(b)                               # still on the haft: the gear IK places that hand
	return out


## How far a weapon's point travels between two keys (voxels, torso frame; a point 8 voxels out along the weapon,
## and the torso's own turn swinging it about the spine).
static func _tip_travel(a: Dictionary, b: Dictionary) -> float:
	if not (a.has("r") and b.has("r")):
		return 1.0
	var ra: Dictionary = a["r"]
	var rb: Dictionary = b["r"]
	if not (ra.has("fist") and rb.has("fist")):
		return 1.0
	var ta := Basis(Vector3.UP, deg_to_rad(float((a.get("torso", Vector3.ZERO) as Vector3).y))) * ((ra.fist as Vector3) + (ra.fwd as Vector3).normalized() * 8.0)
	var tb := Basis(Vector3.UP, deg_to_rad(float((b.get("torso", Vector3.ZERO) as Vector3).y))) * ((rb.fist as Vector3) + (rb.fwd as Vector3).normalized() * 8.0)
	return ta.distance_to(tb)


## The recovery's own key for the swing whose end key is `end_name` ("<prefix>_<dir>_back"), the class's before the
## family's; empty when there is none (the recovery then goes straight from the end of the arc to the stance).
const BACK_AT := 0.5
func _key_back(end_name: StringName) -> Dictionary:
	var n := String(end_name)
	if not n.ends_with("_end"):
		return {}
	var b := n.trim_suffix("_end") + "_back"
	var cls: String = RigStances.CLASS_SWINGS.get(_last_weapon_stance, "")
	if cls != "" and not (_last_weapon_stance == &"shield_guard" and buckler):
		var c := RigStances.attack_spec(StringName(cls + b.substr(b.find("_"))))
		if not c.is_empty():
			return c
	return RigStances.attack_spec(StringName(b))


## 1 when a swing key is held in the thrust grip (RigStances: `grip = "thrust"`), for the key this fighter really plays.
func _key_thrust_grip(name: StringName) -> float:
	return 1.0 if String(_key_spec(name).get("grip", "")) == "thrust" else 0.0


## 1 when a swing key lets go of the haft with the off hand (RigStances.ATTACKS free_l).
func _key_free_l(name: StringName) -> float:
	return float(RigStances.let_go.get(name, (RigStances.ATTACKS.get(name, {}) as Dictionary).get("free_l", 0.0)))


## A one-handed cut follows the eyes down: looking at the feet swings the arc about the shoulder toward
## them (the torso's own aim lean carries the rest), so a low cut lands low. Two-handed swings are left
## alone: their arc lives on the hips.
func _aim_low(sp: Dictionary) -> Dictionary:
	if aim_pitch > -0.12 or not sp.has("r") or _last_weapon_stance in TWO_HAND_STANCES:
		return sp
	var r: Dictionary = sp["r"]
	if not (r.has("fist") and r.has("pole") and r.has("shoulder")):
		r = RigPoseKit.arm(-1, r).canon
	var rot := Basis(Vector3.RIGHT, clampf(-aim_pitch * 0.3, 0.0, 0.5))   # deeper since the lighter sink of the 12-17 blows
	var sh := Vector3(-RigPoseKit.SHOULDER.x, RigPoseKit.SHOULDER.y, RigPoseKit.SHOULDER.z)
	var low := r.duplicate()
	low.fist = sh + rot * ((r.fist as Vector3) - sh)
	for k: String in ["fwd", "up", "pole", "out"]:
		if low.has(k):
			low[k] = rot * (r[k] as Vector3)
	var out := sp.duplicate()
	out["r"] = low
	return out


## A swing key's targets. "<family>_ready" is the stance being stood in; a stance may bring its own swing
## (RigStances.STANCE_SWINGS: the staff is swung one-handed, whatever its family says).
func _key_spec(name: StringName) -> Dictionary:
	var sp := _key_spec_flat(name)
	if not (_last_weapon_stance in TWO_HAND_STANCES):
		return sp
	# A two-handed heavy has a wind-up (and an end) of its own: over the head, or low behind a back turned to the foe
	# (RigStances.HEAVY_KEYS). A blow that is held goes there as it is held.
	var n := String(name)
	var tail := n.substr(n.find("_") + 1)
	var own := String(RigStances.HEAVY_KEYS.get(tail, ""))
	if own == "":
		return sp
	var w := _high_w()
	if w <= 0.0:
		return sp
	var far := RigStances.attack_spec(StringName("%s_%s" % [RigStances.CLASS_SWINGS.get(_last_weapon_stance, "heavy"), own]))
	return RigPoseKit.mix(sp, far if not far.is_empty() else RigStances.attack_spec(StringName("heavy_" + own)), w)


## 0..1: how much of the heavy's own keys is in the blow. All of it from the start of a blow begun as a heavy (a foe's told one
## too); a held one goes over in HIGH_S from the moment the hold makes it heavy, also when it is let go meanwhile.
const HIGH_S := 0.2
var _high := 0.0
var _high_id := -1


func _high_w() -> float:
	return _high


func _high_step(dt: float) -> void:
	if fsm == null or not fsm.is_attack():
		_high = 0.0
		return
	var on := fsm.heavy or (telegraph and telegraph_heavy)
	if fsm.swing_id != _high_id:
		_high_id = fsm.swing_id
		_high = 1.0 if on else 0.0
	elif dt > 0.0:
		_high = move_toward(_high, 1.0 if on or (fsm.charging and fsm.hold >= ActionFSM.HOLD_T) else 0.0, dt / HIGH_S)


func _key_spec_flat(name: StringName) -> Dictionary:
	if throwing != &"" and String(name).contains("_overhead_"):
		var th := RigStances.attack_spec(StringName("throw_%s_%s" % [throwing, String(name).get_slice("_", String(name).get_slice_count("_") - 1)]))
		if not th.is_empty():
			return th
	var sp := RigStances.attack_spec(name)
	if sp.is_empty():
		var rk := _stance_arms.duplicate()
		rk.merge(_stance_body)
		return rk
	var cls: String = RigStances.CLASS_SWINGS.get(_last_weapon_stance, "")
	if cls == "shield" and buckler:
		cls = "buckler"
	if cls != "" and not (_last_weapon_stance == &"shield_guard" and not buckler and not shield_raised and weapon_stance != &"shield_guard"):
		# A blow drawn for this weapon class: "<family>_<dir>_<part>" -> "<class>_<dir>_<part>". (A buckler is held in
		# the fist, not strapped to the forearm: the board's keys are not its own; what it has none for it cuts as the
		# lone sword does.)
		var n := String(name)
		var c := RigStances.attack_spec(StringName(cls + n.substr(n.find("_"))))
		if not c.is_empty():
			return c
	var own: String = RigStances.STANCE_SWINGS.get(_last_weapon_stance, "")
	if own != "":
		var part := String(name).get_slice("_", String(name).get_slice_count("_") - 1)
		# A staff's melee thrust is the Flame push (the head driven along its own line), not the overhand bash.
		var gest := spell_gesture if spell_gesture != &"" else (&"flame" if String(name).contains("_thrust_") else &"")
		if gest != &"":
			var g := RigStances.attack_spec(StringName("%s_%s_%s" % [own, gest, part]))
			if not g.is_empty():
				return g
		var alt := RigStances.attack_spec(StringName("%s_%s" % [own, part]))
		if not alt.is_empty():
			return alt
	return sp


func _key_pose(name: StringName) -> Dictionary:
	return style.pose(name)


static func _settle(w: float, target: float) -> float:
	return target if absf(w - target) < 0.004 else w


## Blend toward `to` taking each Euler angle the short way round.
static func _lerp_near(from: Vector3, to: Vector3, k: float) -> Vector3:
	var n := Vector3(to.x + roundf((from.x - to.x) / 360.0) * 360.0, to.y + roundf((from.y - to.y) / 360.0) * 360.0,
		to.z + roundf((from.z - to.z) / 360.0) * 360.0)
	return from.lerp(n, k)


# ---------- 3b. the bow: nock, draw, hold, loose, follow-through ----------

const BOW_NOCK_T := 0.22      # seconds: the string hand to the quiver and back to the string
const BOW_LOOSE_T := 0.7      # seconds the release and its follow-through last


## Bow timers and beats (real ticks only): the nock at the start of a wind-up, the hold at full draw, the
## release the tick the drawn string goes slack while the FSM looses (ACTIVE / RECOVER).
func _bow_update(dt: float) -> void:
	if dt <= 0.0:
		return
	_whirl_on(dt)
	var winding := fsm != null and fsm.state == ActionFSM.State.WINDUP
	var loosing := fsm != null and fsm.state in [ActionFSM.State.ACTIVE, ActionFSM.State.RECOVER]
	if winding:
		if _bow_wind_t == 0.0 and _bow_rel_t < 0.0 and bow_draw_weight > 0.5:
			_bow_wind_t = BOW_NOCK_T                       # already drawn (a held draw carried over): no nock
		_bow_wind_t += dt
		if _bow_beats & 1 == 0:
			_bow_beats |= 1
			event.emit(&"nock", {})
	else:
		_bow_wind_t = 0.0
		_bow_beats = 0
	if bow_draw_weight >= 0.97 and winding:
		_bow_hold_t += dt
		if _bow_beats & 2 == 0:
			_bow_beats |= 2
			event.emit(&"draw_full", {})
	else:
		_bow_hold_t = 0.0
	if _bow_prev_draw > 0.2 and bow_draw_weight < 0.05 and loosing:
		_bow_rel_t = 0.0
	elif _bow_rel_t >= 0.0:
		_bow_rel_t += dt
		if _bow_rel_t > BOW_LOOSE_T or winding:
			_bow_rel_t = -1.0
	_bow_prev_draw = bow_draw_weight


## 0..1 how much of the nock (string hand at the quiver) is in the pose.
func _bow_nock_w() -> float:
	if _bow_wind_t <= 0.0:
		return 0.0
	return smoothstep(0.0, 0.08, _bow_wind_t) * (1.0 - smoothstep(0.13, BOW_NOCK_T, _bow_wind_t))


## What the string shows: the draw, but only once the arrow is on it.
func _bow_string() -> float:
	var on := 1.0 if _bow_wind_t <= 0.0 else smoothstep(0.13, BOW_NOCK_T, _bow_wind_t)
	return clampf(bow_draw_weight, 0.0, 1.0) * on


func _bow_key() -> String:
	if shooter != &"":
		return "%s|%.3f|%.3f|%.3f|%.3f" % [shooter, bow_draw_weight, _bow_rel_t, wind_w, t if shooter == &"sling" and bow_draw_weight > 0.0 else 0.0]
	return "%.3f|%.3f|%.3f|%.3f" % [_bow_string(), _bow_nock_w(), _bow_rel_t, minf(_bow_wind_t, BOW_NOCK_T)]


## The bow's stance targets: the body comes side-on and the bow arm up before the string comes back (the draw
## is in the shoulders); the nock takes the string hand to the quiver; the loose flings it back past the ear
## while the bow hand punches through and sags, the body held side-on through the follow-through.
func _bow_spec(sp: Dictionary) -> Dictionary:
	var d := _bow_string()
	var rel := 0.0
	var snap := 0.0
	if _bow_rel_t >= 0.0:
		rel = 1.0 - smoothstep(0.22, 0.62, _bow_rel_t)
		snap = smoothstep(0.0, 0.05, _bow_rel_t) * (1.0 - smoothstep(0.3, 0.6, _bow_rel_t))
	# The bow comes up while the string hand is at the quiver: an arrow is never on the string of a bow that hangs across him.
	var up := smoothstep(0.02, 0.15, _bow_wind_t) if _bow_wind_t > 0.0 else 0.0
	var drawn_w := maxf(maxf(smoothstep(0.0, 0.55, d), rel), up)
	if drawn_w > 0.0:
		sp = RigPoseKit.mix(sp, RigStances.stance_spec(&"bow_draw", &"drawn"), drawn_w)
	var nk := _bow_nock_w()
	if nk > 0.0:
		sp = RigPoseKit.mix(sp, RigStances.stance_spec(&"bow_draw", &"nock"), nk)
	if snap > 0.0:
		sp = RigPoseKit.mix(sp, RigStances.stance_spec(&"bow_draw", &"loosed"), snap)
	return sp


## A crossbow (shouldered while the trigger is held, kicked up by the loose, wound with the stirrup under the foot) and a sling
## (whirled over the head, thrown out at the foe): the same clock as the bow's.
func _shooter_spec(sp: Dictionary) -> Dictionary:
	var rel := 1.0 - smoothstep(0.22, 0.62, _bow_rel_t) if _bow_rel_t >= 0.0 else 0.0
	var up := maxf(smoothstep(0.0, 0.45, bow_draw_weight), rel)
	if wind_w > 0.0 and shooter == &"crossbow":
		var down := smoothstep(0.0, 0.18, wind_w) * (1.0 - smoothstep(0.86, 1.0, wind_w))
		sp = RigPoseKit.mix(sp, RigStances.stance_spec(shooter, &"wind"), down)
		# the string is hauled up in one long pull
		var pull := smoothstep(0.3, 0.8, wind_w) * down
		if pull > 0.0:
			sp = RigPoseKit.mix(sp, RigStances.stance_spec(shooter, &"wound"), pull)
		up *= 1.0 - down
	if up > 0.0:
		sp = RigPoseKit.mix(sp, RigStances.stance_spec(shooter, &"drawn"), up)
	if rel > 0.0:
		var snap := smoothstep(0.0, 0.05, _bow_rel_t) * (1.0 - smoothstep(0.12 if shooter == &"crossbow" else 0.3, 0.6, _bow_rel_t))
		sp = RigPoseKit.mix(sp, RigStances.stance_spec(shooter, &"loosed"), snap)
	elif shooter == &"sling" and up > 0.0 and sp.has("r"):
		sp = sp.duplicate()
		var r: Dictionary = (sp["r"] as Dictionary).duplicate()
		r["fist"] = (r["fist"] as Vector3) + Vector3(sin(whirl), 0.0, cos(whirl)) * 1.7 * up
		sp["r"] = r
		# The whole man goes with it: the hips and the trunk lean round against the stone.
		sp["torso"] = (sp.get("torso", Vector3.ZERO) as Vector3) + Vector3(-cos(whirl) * 5.0, 0.0, sin(whirl) * 6.0) * up
	return sp


## The sling's whirl: slow at first and faster as it is drawn, so its pace says how hard it will be loosed (turns a second).
const SLING_TURNS := Vector2(1.3, 3.4)
var whirl := 0.0              # radians
var casting := false          # the blow in hand is a spell (the host says so)
var throwing := &""           # what throw the blow in hand is (Throwing `pose`); &"" = a blow


func _whirl_on(dt: float) -> void:
	if shooter != &"sling" or dt <= 0.0 or sling_out() <= 0.05:
		return
	var was := whirl
	whirl += dt * TAU * lerpf(SLING_TURNS.x, SLING_TURNS.y, clampf(bow_draw_weight, 0.0, 1.0))
	if _bow_rel_t < 0.0 and floorf(was / TAU) != floorf(whirl / TAU):
		event.emit(&"whirl", {draw = bow_draw_weight})
	whirl = fmod(whirl, TAU * 64.0)


## 0 hanging .. 1 streaming level from the hand.
func sling_out() -> float:
	if shooter != &"sling":
		return 0.0
	return smoothstep(0.1, 0.6, bow_draw_weight) if _bow_rel_t < 0.0 else 1.0 - smoothstep(0.1, 0.5, _bow_rel_t)


const BOW_SWAY := deg_to_rad(1.1)       # how far off the mark the arrow wavers in arms that are spent (the shot itself goes where he aims)


## How his arms strain at the string, 0 .. 1: more the longer it is held at full draw; a tired one shakes from half drawn on.
func bow_strain() -> float:
	if _bow_wind_t <= 0.0:
		return 0.0
	var spent := tired if bow_tires else 0.0
	var held := (0.25 + 0.35 * clampf(_bow_hold_t / 2.5, 0.0, 1.0)) if _bow_hold_t > 0.0 else 0.0
	return minf(1.0, held + spent * 0.65 * smoothstep(0.4, 0.95, _bow_string()))


## The shake itself, -1 .. 1 each way: two quick ones that never fall together, on a slow one, as a muscle gives and catches again.
func bow_shake() -> Vector3:
	var slow := 0.7 + 0.3 * sin(t * 4.3)
	return Vector3(sin(t * 41.0) * 0.6 + sin(t * 9.1) * 0.5, sin(t * 53.0 + 0.7) * 0.6 + sin(t * 7.3 + 2.0) * 0.5, sin(t * 33.0 + 1.9)) * slow


## Held at full draw the arms strain: a small tremble that grows the longer the shot is held; the loose kicks
## the trunk back a touch.
func _bow_tremble(p: Dictionary) -> void:
	var strain := bow_strain()
	if strain > 0.0:
		var n := bow_shake() * strain * 1.5
		_add(p, &"torso", Vector3(n.x * 0.6, 0.0, n.z * 0.5))
		_add(p, &"upper_arm_l", n * 1.4)
		_add(p, &"upper_arm_r", n * 0.8)
	if _bow_rel_t >= 0.0:
		var kick := sin(PI * clampf(_bow_rel_t / 0.24, 0.0, 1.0)) * (1.0 - smoothstep(0.0, 0.24, _bow_rel_t) * 0.3)
		_add(p, &"torso", Vector3(-5.0 * kick, 0.0, 0.0))
		_add(p, &"head", Vector3(3.0 * kick, 0.0, 0.0))
		_add(p, &"hips_offset", Vector3(0.0, 0.0, -0.5 * kick) * S)


## SOAK-07 (perf lane): the springs above are stepped explicitly, and a step is only stable while w0 * dt stays
## small. A long frame (a hitch, a load, Engine.time_scale) made the guard's kick (w0 18) grow by about 2.2x a
## frame until the hurtboxes on the bones left the physics world ("Object went too far away"). Each spring is
## now stepped in pieces of at most 1/120 s, whatever the frame.
const SPRING_STEP := 1.0 / 120.0


static func _spring_steps(dt: float) -> int:
	return clampi(ceili(dt / SPRING_STEP), 1, 64)


# ---------- 3c. riding: the seat by gait, mounting and dismounting, the whistle ----------

const RIDE_GAITS: Array[StringName] = [&"walk", &"trot", &"canter", &"gallop"]


## How much of her back's own up and down he does not go along with, by gait: his knees and hips take it. Sitting he cannot help
## most of it; standing in the irons at the gallop he is all but still over her.
const RIDE_QUIET := {&"walk": 0.0, &"trot": 0.35, &"canter": 0.4, &"gallop": 0.85}
const POST_AT := 0.42              # of her stride: the top of his rise at the trot
const POST_UP := 0.8
const POST_NOD := 0.45
const GALLOP_LOW := 1.0             # voxels under the style's own forward seat


static var ride_snaps := false     # tests: true = as it was: up out of the saddle in a fourteenth of a second, down in another, all her bounce his

func ride_quiet() -> float:
	if ride_snaps:
		return 0.0
	var q := 0.0
	for g: StringName in RIDE_GAITS:
		q += float(_ride_g[g]) * float(RIDE_QUIET[g])
	return q * smoothstep(0.0, 1.0, ride_w)


## 0 in the saddle .. 1 risen, at the trot, by her stride.
static func ride_post(phase_: float) -> float:
	return 0.5 + 0.5 * cos(TAU * (phase_ - POST_AT)) if not ride_snaps else smoothstep(0.0, 0.7, maxf(0.0, sin(TAU * phase_)))


## The ride pose for this tick (style degrees, hips_offset voxels), from her gait and stride:
##   walk    seated deep, the hips swaying with her back, the hands giving with her nod;
##   trot    posting: up out of the saddle and forward on one diagonal beat, down on the next;
##   canter  seated, the trunk rocking with her three-beat stride, the hands following her head;
##   gallop  the forward seat: off the saddle, trunk low over the withers, knees soaking up her bound,
##           the hands forward along her neck;
## and in a bend the rider leans in. The rein fists are solved (RigPoseKit) from RigStances.RIDE.
func _ride_pose(dt: float) -> Dictionary:
	var k := 1.0 - exp(-5.0 * dt) if dt > 0.0 else 0.0     # dt 0 (a re-pose, a clip key) reads, never steps
	for g: StringName in RIDE_GAITS:
		_ride_g[g] = lerpf(float(_ride_g[g]), 1.0 if ride_gait == g else 0.0, k)
	var ww := float(_ride_g[&"walk"])
	var wt := float(_ride_g[&"trot"])
	var wc := float(_ride_g[&"canter"])
	var wg := float(_ride_g[&"gallop"])
	if saddle != null:
		# He sits down to fight: nobody strikes or holds a lance from the jockey's crouch.
		if dt > 0.0:
			_ride_sit = lerpf(_ride_sit, 1.0 if saddle.hands_busy() or saddle.lance_down > 0.05 else 0.0, 1.0 - exp(-7.0 * dt))
		wg *= 1.0 - 0.65 * _ride_sit
	var ph := ride_phase * TAU
	var sp := style.pose(&"ride").duplicate()
	if sp.is_empty():
		sp = style.pose(&"sit").duplicate()
	# Posting: rise through the first half of each stride, sit through the second (one rise per two beats).
	# One soft wave: up as her back comes up under him on one beat, down as it comes to meet him before the other.
	var post := ride_post(ride_phase) * wt
	if post > 0.0001:
		var trunk := [sp.get(&"hips", Vector3.ZERO), sp.get(&"torso", Vector3.ZERO), sp.get(&"head", Vector3.ZERO)]
		sp = _lerp_pose(sp, style.pose(&"ride_post"), post if ride_snaps else POST_UP * post)
		for i in 3:                                      # his trunk goes along with that a little: it does not nod at every step
			var b: StringName = [&"hips", &"torso", &"head"][i]
			sp[b] = (trunk[i] as Vector3).lerp(sp[b], 1.0 if ride_snaps else POST_NOD)
	if wt > 0.001:
		_add(sp, &"torso", Vector3(8.0 * wt, 0, 0))     # the trot's seat sits a little forward all through
	if wg > 0.001:
		sp = _lerp_pose(sp, style.pose(&"ride_gallop"), wg)
		if not ride_snaps:                               # with his knees bent, or his legs had nothing left to take her bound with
			_add(sp, &"hips_offset", Vector3(0.0, -GALLOP_LOW * wg, 0.0))
		# (His knees soak up her bound: ride_quiet, and _ride_legs keeps his feet in the irons under it.)
	if wc > 0.001:
		# The canter's rocking horse: the trunk tips back as she lifts her forehand and forward as she lands on it.
		var rock := sin(ph) * wc
		_add(sp, &"torso", Vector3(5.0 * wc + 6.0 * rock, 0, 0))
		_add(sp, &"hips", Vector3(-4.0 * rock, 0, 0))
		_add(sp, &"head", Vector3(-5.0 * rock - 3.0 * wc, 0, 0))
		_add(sp, &"hips_offset", Vector3(0, 0.35 * wc, 0.5 * rock))
	if ww > 0.001:
		# Her walking back swings the seat side to side; the trunk stays over it.
		var sway := sin(ph) * ww
		_add(sp, &"hips", Vector3(0, 2.5 * sway, 3.5 * sway))
		_add(sp, &"torso", Vector3(0, -1.5 * sway, -2.5 * sway))
	# Leaning into a bend, more the faster she goes.
	var lean := clampf(ride_turn * (4.0 + 10.0 * (wc + wg)), -12.0, 12.0)
	# (An upright bone's roll tips its top toward -x: leaning to the figure's left is a negative roll.)
	_add(sp, &"torso", Vector3(0, 0, -lean))
	_add(sp, &"hips", Vector3(0, 0, -lean * 0.4))
	_add(sp, &"head", Vector3(0, 0, lean * 0.6))
	# Breathing stays.
	_add(sp, &"torso", Vector3(-sin(t * style.t(&"breath_rate", 1.6)) * 1.2, 0, 0))
	# The rein fists: her head nods them forward and back (walk twice a stride, canter and gallop once); the
	# trot keeps them still (a steady contact as the rider rises); the forward seat carries them up her neck.
	var nod := cos(ph * 2.0) * 0.5 * ww + cos(ph) * 1.0 * wc + cos(ph) * 1.4 * wg
	var hand := Vector3(0.0, -1.4 * post - 0.6 * wg, nod + 1.0 * wg - 0.9 * post)
	var ws := get_effective_weapon_stance() if not stowed else &""
	var rk := &"staff_r" if ws == &"staff_channel" else &"haft_r" if ws in [&"polearm", &"heavy_2h"] else &"blade_r" if ws == &"blade_2h" else (&"blade_r" if ws in [&"blade_1h", &"shield_guard", &"dagger"] else &"r")
	var rr: Dictionary = (RigStances.RIDE[rk] as Dictionary).duplicate()
	var rl: Dictionary = (RigStances.RIDE[&"bow_l"] if ws == &"bow_draw" else RigStances.RIDE[&"l"]).duplicate()
	rr.fist = (rr.fist as Vector3) + hand
	rl.fist = (rl.fist as Vector3) + hand
	var spec := {r = rr, l = rl}
	_ride_string = 0.0
	_ride_loose = false
	if saddle != null:
		spec = _ride_fight(spec, sp, dt)
		for b: StringName in [&"hips", &"torso", &"head"]:
			if spec.has(String(b)):
				_add(sp, b, spec[String(b)])
	var arms := RigPoseKit.pose(spec)
	for b in arms:
		if b in ARMS:
			sp[b] = arms[b]
	_ride_legs(sp)
	return sp


## Where his ankles are over the irons, from his hips' place in the saddle (m; her left, up, forward), for a leg of IRON_LEG from
## joint to ankle. The straps have one length: at every gait, sitting or risen, his feet are there, and his legs follow his hips.
const IRON := Vector3(0.37, -0.49, 0.02)
const IRON_LEG := 0.725
const RIDE_REACH := 0.985         # of his leg's length: he rises no higher in the irons than that


func iron_ankle(sfx: String) -> Vector3:
	return Vector3(IRON.x if sfx == "_l" else -IRON.x, IRON.y * (leg_long.x + leg_long.y) / IRON_LEG - ride_lift, IRON.z)


func _ride_legs(sp: Dictionary) -> void:
	var ho := VoxelRig.real_hips((sp.get(&"hips_offset", Vector3.ZERO) as Vector3) * S, leg_k, hips_rest)
	var turned := RigPoseKit._of_deg(sp.get(&"hips", Vector3.ZERO))
	var long := (leg_long.x + leg_long.y) * RIDE_REACH
	for sfx: String in ["_r", "_l"]:
		var to := iron_ankle(sfx) - ho - turned * (leg_at[sfx] as Vector3)
		var flat := Vector2(to.x, to.z).length()
		if to.length() > long and to.y < 0.0:
			ho.y -= -to.y - sqrt(maxf(0.0, long * long - flat * flat))
	sp[&"hips_offset"] = Vector3((sp.get(&"hips_offset", Vector3.ZERO) as Vector3).x, ho.y / S, (sp.get(&"hips_offset", Vector3.ZERO) as Vector3).z)
	var q := {&"hips_offset": ho, &"hips": sp.get(&"hips", Vector3.ZERO)}
	for sfx: String in ["_r", "_l"]:
		var out := 1.0 if sfx == "_l" else -1.0
		GettingOn._leg(q, self, sfx, iron_ankle(sfx), 0.0, Vector3(0.75 * out, 0.0, 0.0), deg_to_rad(10.0 * out), -8.0, 1.0)
		for b: String in ["upper_leg", "lower_leg", "foot"]:
			sp[StringName(b + sfx)] = q[StringName(b + sfx)]


const RIDE_FADE_S := 0.13
const RIDE_TRUNK := 62.0          # degrees a rider's trunk turns on his seat; past that his arms go on round
var _ride_string := 0.0           # the bow's string, for the gear (0..1)
var _ride_loose := false          # both hands are off the reins
var _ride_block := 0.0
var _ride_sit := 0.0              # 0 the gait's own seat .. 1 sat down to fight
const RIDE_DIP := 0.7              # rad a cut falls steeper for every metre the man stands lower
var _ride_do := &""               # what he is doing up there ...
var _ride_was := {}               # ... and the pose he left for it
var _ride_now := {}
var _ride_fade := 0.0


## What the rider does with his weapon, on top of the seat `sp` (its trunk is added to): `reins` = where the hands are
## when he only rides. Cuts and jabs run on the body's own clock (FSM), so the steel is where the blow is.
func _ride_fight(reins: Dictionary, sp: Dictionary, dt: float) -> Dictionary:
	var base := RigPoseKit.canon(reins)
	var out := base
	var act := &""
	var f := saddle
	var shooting := f.shoots()
	if shooting:
		_bow_update(dt)
	if fsm != null and fsm.is_attack() and not shooting and (casting or not f.casts()):
		act = &"cast" if casting else &"throw" if throwing != &"" else &"jab" if fsm.dir == &"thrust" else f.side
		var c := style.clip(fsm.clip)
		var seg := RigCombatMotion.key_at(c, fsm.clip_t, fsm.heavy)
		if not seg.is_empty():
			var keys := [base, _ride_key(act, &"wind", sp), _ride_key(act, &"mid", sp), _ride_key(act, &"end", sp), base]
			if act == &"cast":
				for i in [1, 2, 3]:
					keys[i] = _ride_sends(_key_spec((c.keys as Array)[i][1]))
			out = RigPoseKit.mix(keys[int(seg[0])], keys[int(seg[0]) + 1], float(seg[1]))
			if fsm.heavy or fsm.charge() > 0.0:
				# (a held cut rises further out of the saddle and comes down with more of him behind it)
				out["torso"] = (out.get("torso", Vector3.ZERO) as Vector3) * (1.0 + 0.3 * (1.0 if fsm.heavy else fsm.charge()))
	elif shooting and f.bears() and (bow_draw_weight > 0.01 or _bow_rel_t >= 0.0 or wind_w > 0.0 or (fsm != null and fsm.state == ActionFSM.State.WINDUP)):
		act = &"shoot"
		_ride_loose = true
		out = _ride_shot()
	if dt > 0.0:
		_ride_block = lerpf(_ride_block, 1.0 if fsm != null and fsm.state == ActionFSM.State.BLOCK else 0.0, 1.0 - exp(-18.0 * dt))
	if _ride_block > 0.004:
		var g := RigStances.stance_spec(&"buckler_guard" if buckler else &"shield_guard", &"block")
		var gb := {"l": g["l"], "torso": Vector3(4.0, rad_to_deg(f.twist), 0.0), "head": Vector3.ZERO}
		if base.has("r"):
			gb["r"] = base["r"]
		out = RigPoseKit.mix(out, gb, _ride_block)
	elif act in [&"right", &"left"] and out.has("torso"):
		out["torso"] = (out["torso"] as Vector3) + Vector3(0.0, rad_to_deg(f.twist) * 0.4, 0.0)
	if f.lance_down > 0.001:
		var down := smoothstep(0.0, 1.0, f.lance_down)
		var braced := smoothstep(0.0, 0.16, SaddleFight.BRACE_S - f.brace_t) if f.brace_t > 0.0 else 0.0
		var l := RigPoseKit.mix(_ride_key(&"lance", &"", sp), _ride_key(&"lance", &"braced", sp), braced)
		out = RigPoseKit.mix(out, l, down)
	if f.shock > 0.001:
		# The shock goes up the shaft: the arm is driven back, the trunk rocks over the cantle, and he comes forward again.
		var u := 1.0 - f.shock
		var k := smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.35, 1.0, u))
		out = RigPoseKit.mix(out, _ride_key(&"lance", &"struck", sp), k)
	# From one thing to the next through where he was, not in one frame.
	if dt > 0.0:
		if act != _ride_do:
			_ride_do = act
			_ride_was = _ride_now
			_ride_fade = 1.0 if not _ride_was.is_empty() else 0.0
		_ride_fade = maxf(0.0, _ride_fade - dt / RIDE_FADE_S)
	if _ride_fade > 0.0:
		out = RigPoseKit.mix(out, _ride_was, smoothstep(0.0, 1.0, _ride_fade))
	if dt > 0.0:
		_ride_now = out
	return out


## A key of a throw or a cast as it is sent on foot, for a man astride: his trunk has the turn his hips have there, and toward the
## mark RigAim turns him (he was turned to it twice, and a javelin lay 70 degrees across its flight). A caster keeps the reins.
func _ride_sends(spec: Dictionary) -> Dictionary:
	var sk := spec.duplicate()
	sk["torso"] = (sk.get("torso", Vector3.ZERO) as Vector3) + Vector3(0.0, (sk.get("hips", Vector3.ZERO) as Vector3).y, 0.0)
	for k: String in ["hips", "hips_offset", "feet", "grip"]:
		sk.erase(k)
	if casting:
		sk.erase("l")
	return RigPoseKit.canon(sk)


## A key of RigStances.RIDE_FIGHT in full targets; one with `aim` points the shaft where SaddleFight leads it, whatever the
## trunk is doing under it.
func _ride_key(act: StringName, part: StringName, sp: Dictionary) -> Dictionary:
	var sk := RigStances.ride_fight(StringName("%s_%s" % [act, part]) if part != &"" else act)
	if act == &"throw":
		return _ride_sends(RigStances.attack_spec(StringName("throw_%s_%s" % [throwing, part])))
	if sk.is_empty():
		return {}
	var k := sk.duplicate()
	k.erase("aim")
	if saddle.low > 0.01 and act in [&"right", &"left"] and part != &"wind":
		# He stands lower than her hooves: the rider leans out and down after him, and the blade falls steeper.
		var r: Dictionary = (sk["r"] as Dictionary).duplicate()
		var fwd: Vector3 = r["fwd"]
		var dip := Basis(fwd.cross(Vector3.UP).normalized(), -RIDE_DIP * saddle.low)
		k["torso"] = (sk["torso"] as Vector3) + Vector3(24.0, 0.0, 18.0 if act == &"right" else -18.0) * saddle.low
		r["fwd"] = dip * fwd
		r["up"] = dip * (r["up"] as Vector3)
		r["fist"] = (r["fist"] as Vector3) + Vector3(0.0, -6.0 * saddle.low, 0.0)
		k["r"] = r
	if sk.has("aim"):
		var aim := saddle.lance_aim if act == &"lance" else saddle.jab_aim()
		var way := Basis(Vector3.UP, aim.x) * (Basis(Vector3.RIGHT, aim.y) * Vector3.BACK)
		# A man on her near side: the shaft goes to him over her neck, so he turns to him and the fist comes up and in before his chest.
		var over := smoothstep(0.02, 0.4, aim.x)
		if over > 0.0:
			sk = sk.duplicate()
			sk["torso"] = (sk["torso"] as Vector3) + Vector3(5.0, 26.0, -10.0) * over
			k["torso"] = sk["torso"]
		var trunk := Basis.IDENTITY
		for b: StringName in [&"hips", &"torso"]:
			var e: Vector3 = (sp.get(b, Vector3.ZERO) as Vector3) + (sk.get(String(b), Vector3.ZERO) as Vector3)
			trunk = trunk * Basis.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
		var r: Dictionary = (sk["r"] as Dictionary).duplicate()
		r["fwd"] = trunk.inverse() * way
		r["fist"] = (r["fist"] as Vector3) + (Vector3(2.0, 4.8, 3.2) if act == &"lance" else Vector3(2.4, 3.8, 2.4)) * over
		k["r"] = r
	return RigPoseKit.canon(k)


## Shooting from the saddle: the archer's own arms on a trunk turned toward the mark. On foot he stands side-on from the
## hips; astride only the trunk can turn (RIDE_TRUNK), and what is left of the turn the arms make.
func _ride_shot() -> Dictionary:
	var ready_sp := RigStances.stance_spec(shooter if shooter != &"" else &"bow_draw", &"ready")
	var s := (_bow_spec(ready_sp) if shooter == &"" else _shooter_spec(ready_sp)).duplicate()
	_ride_string = _bow_string() if shooter == &"" else 0.0
	var own: Vector3 = (s.get("torso", Vector3.ZERO) as Vector3) + (s.get("hips", Vector3.ZERO) as Vector3)
	var want := own.y + rad_to_deg(saddle.twist)
	var turn := clampf(want, -RIDE_TRUNK, RIDE_TRUNK)
	var rest := Basis(Vector3.UP, deg_to_rad(want - turn))
	for side: String in ["r", "l"]:
		if s.has(side):
			var a: Dictionary = (s[side] as Dictionary).duplicate()
			var pivot := Vector3(0.0, 0.0, 0.5)
			a.fist = pivot + rest * ((a.fist as Vector3) - pivot)
			for k: String in ["fwd", "up", "pole", "out", "shoulder"]:
				if a.has(k):
					a[k] = rest * (a[k] as Vector3)
			s[side] = a
	s["hips"] = Vector3.ZERO
	s["torso"] = Vector3(own.x, turn, own.z)
	s["head"] = Vector3((s.get("head", Vector3.ZERO) as Vector3).x, clampf(rad_to_deg(saddle.twist) - turn, -75.0, 75.0), 0.0)
	s.erase("feet")
	s.erase("hips_offset")
	return s


## Getting on (`mount`) or off (`dismount`): `from` is where the hips were (mount: standing beside her) or will
## be measured from (dismount: in the saddle), rig-local metres from their rest place. The hips travel from
## there to rest on an arc while the limbs play the style's clip; from her right side the clip is mirrored.
## `armed`: what is in the hand is put away first, standing beside her (REACH_S). `turn`: how far he stood turned from her.
func begin_mount(kind: StringName, from: Vector3, armed := false, turn := 0.0) -> void:
	_mclip_turn = turn
	_mclip = kind
	_mclip_t = -REACH_S * 0.8 if armed else 0.0
	_mclip_waits = armed
	_mclip_from = from
	# Authored from her left: mounting, the saddle is to the rider's right (he stood at +x); dismounting he
	# lands at her left, so the saddle he left is at -x from where he stands.
	_mclip_mirror = (from.x < 0.0) if kind == &"mount" else (from.x > 0.0)
	getting_on = GettingOn.new(from, turn) if kind == &"mount" else null
	getting_down = null
	if kind == &"mount":
		sit_w = 1.0
		ride_w = 1.0
	else:
		sit_w = 0.0
		ride_w = 0.0
	event.emit(&"mount_start" if kind == &"mount" else &"dismount_start", {from = from})


## The hand goes for the weapon at the belt, or over the right shoulder, and comes back (RigActor._put_away): `reach_t`
## seconds into it, below 0 when it is not. Half way the weapon changes places.
const REACH_S := 0.42
const REACH_BACK_S := 0.72          # over the shoulder is twice as far; for an arm of REACH_ARM_M, and a longer one takes longer
const REACH_ARM_M := 0.5
const REACH_VIA := {false: Vector3(-3.0, -0.5, 6.0), true: Vector3(-9.0, 5.5, 5.5)}      # voxels: before the belt; out and up at his side
var reach_t := -1.0
var reach_back := false
var reach_draws := false            # it comes out; false: it is put away
var reach_w := 0.0
var reach_left := false             # with the hand that will hold it (a bow)
var reach_plain := false            # test_at_ease plant=3: joint by joint, as it was
const HAFT_S := 0.4                 # the off hand comes to a haft
var _on_haft := 1.0
var stowed := false                # nothing in the hands: they have the reins, or swing empty
const FILL_S := 0.22                # from empty hands to the carry, and back
var _full_w := 1.0
var _mclip_waits := false


func reach_s() -> float:
	return (REACH_BACK_S if reach_back else REACH_S) * arm_m / REACH_ARM_M


func _reach_layer(p: Dictionary, dt: float) -> void:
	reach_t += dt
	var w := smoothstep(0.0, 0.45, reach_t / reach_s()) * (1.0 - smoothstep(0.55, 1.0, reach_t / reach_s()))
	reach_w = w
	var to: Dictionary = RigStances.REACH_BACK if reach_back else RigStances.REACH_BELT
	var via: Vector3 = REACH_VIA[reach_back]
	if reach_left:
		via.x = -via.x
		to = to.duplicate()
		for k: String in to:
			to[k] = (to[k] as Vector3) * Vector3(-1.0, 1.0, 1.0)
	var arm := RigPoseKit.pose({l = to} if reach_left else {r = to})
	var ap := {}
	for b in arm:
		if b in ARMS:
			ap[b] = arm[b]
	if reach_plain:
		_blend_into(p, ap, w, false)
	else:
		p.merge(RigPoseKit.travel(1 if reach_left else -1, p, ap, via, w), true)
	_add(p, &"torso", Vector3(0.0, (-8.0 if reach_back else 10.0) * (-w if reach_left else w), 0.0))
	if reach_t >= reach_s():
		reach_t = -1.0
		reach_w = 0.0


func mount_active() -> bool:
	return _mclip != &""


## How far he is on his way into the saddle, 0 .. 1 (1: in it, or not on the way).
func mount_u() -> float:
	return clampf(_mclip_t / GettingOn.LONG_S, 0.0, 1.0) if getting_on != null else 1.0


## How much of the way down out of the saddle is before him, 1 .. 0.
func down_u() -> float:
	return 1.0 - clampf(_mclip_t / GettingOn.DOWN_S, 0.0, 1.0) if getting_down != null else 0.0


## He gets off beside her (after begin_mount): the way he got on, backwards. Null when he lands where that way does not lead.
func begin_down() -> GettingOn:
	var stands := VoxelRig.real_hips(Vector3.ZERO, leg_k, hips_rest)
	var sits := VoxelRig.real_hips((_ride_pose(0.0).get(&"hips_offset", Vector3.ZERO) as Vector3) * S, leg_k, hips_rest)
	var at := _mclip_from - sits
	if absf(at.x) < 0.6 or absf(at.x) > 1.5 or absf(at.z) > 0.7:
		return null
	getting_down = GettingOn.new(stands - at, 0.0)
	getting_down.seat_at = at
	down_walks = false
	_down_w = 1.0
	return getting_down


## How much less far forward a runner's arm goes, and how much more its elbow is bent (degrees). (No further back: there are the hilt at
## his hip and the shield behind him, test_at_ease.)
const RUN_ARM := Vector2(0.25, -22.0)
## ... and how much of it his right and his left have with a weapon out: 1 an empty hand, less what carries something, none what has to keep still.
const RUN_HANDS := {
	&"blade_1h": Vector2(0.4, 1.0), &"dagger": Vector2(0.4, 1.0), &"shield_guard": Vector2(0.4, 0.25), &"sling": Vector2(0.4, 1.0),
	&"polearm": Vector2(0.0, 1.0), &"staff_channel": Vector2(0.0, 1.0), &"bow_draw": Vector2(1.0, 0.1)}     # (more, and the bow's lower end meets the ground)
const PUMPS_IN_S := 0.4
var _pumps := 0.0
var _runs := Vector3.ZERO                    # how much he runs, and how far his right and his left arm swing now (degrees)
static var run_reaches := false              # a planted fault: as it was


func _down_layer(p: Dictionary, dt: float) -> void:
	_mclip_t += dt
	var u := down_u()
	if down_walks:
		_down_w = maxf(0.0, _down_w - dt / 0.18)
	var w := smoothstep(0.0, 0.16, u) * _down_w
	if w <= 0.0:
		event.emit(&"dismount_land", {})
		_mclip = &""
		getting_down = null
		return
	var q := _ride_pose(0.0)
	q[&"hips_offset"] = (q[&"hips_offset"] as Vector3) * S
	getting_down.lay(q, u, self)
	var hips: Vector3 = (q[&"hips_offset"] as Vector3) + getting_down.seat_at
	q.erase(&"hips_offset")
	var stands := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), leg_k, hips_rest)
	_blend_into(p, q, w, false)
	p[&"hips_offset"] = stands.lerp(hips, w)
	p[&"hips_abs"] = Vector3.ONE
	p.erase(&"plant")
	p[&"mounts"] = Vector3.ONE
	if u >= 0.8:
		p[&"astride"] = Vector3.ONE


## He is on the ground beside her and the way into the saddle is over.
func mount_off() -> void:
	_mclip = &""
	getting_on = null
	getting_down = null
	down_walks = false
	sit_w = 0.0
	ride_w = 0.0


## A one-off gesture over whatever the body is doing (`whistle`: two fingers to the mouth, calling the horse).
func play_gesture(kind: StringName) -> void:
	if style.clip(kind).is_empty():
		return
	_gesture = kind
	_gesture_t = 0.0
	event.emit(kind, {})


## Out of the water onto an edge (RigActor._climb_step moves the body and lays the hands on it): `climb` 0..1 through it, below 0
## when he does not. He hangs from his hands and pulls his chest up to the edge, presses himself over it on straight arms with
## the trunk leaning in and the legs trailing, sets one foot on it, draws the other after it and stands up.
## Hips and soles are written where the edge is, not where the body is (`climb_at`: the body's feet from the edge, x ahead,
## y up, metres), so nothing stands on air whatever the body's own way up is. Keys: [time, metres ahead of the edge, metres over it].
var climb := -1.0
var climb_rise := 0.0
var climb_at := Vector2.ZERO
var climb_from := Vector2.ZERO      # where the body's feet were when he took hold, and where they will stand
var climb_to := Vector2.ZERO
var _climb_soles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
const CLIMB_HIPS: Array[Vector3] = [Vector3(0.42, -0.24, 0.02), Vector3(0.57, -0.12, 0.32), Vector3(0.71, 0.05, 0.47)]
const CLIMB_TRUNK: Array[Vector3] = [Vector3(0.0, 0, 0), Vector3(0.14, 6, -16), Vector3(0.42, 22, -24), Vector3(0.58, 52, -38), Vector3(0.72, 44, -30), Vector3(0.86, 22, -12), Vector3(1.0, 0, 0)]


## The place between keys at `u`, without a stop at any of them.
static func _key_way(keys: Array[Vector3], u: float) -> Vector2:
	var n := keys.size()
	if u <= keys[0].x:
		return Vector2(keys[0].y, keys[0].z)
	for i in n - 1:
		var a := keys[i]
		var b := keys[i + 1]
		if u <= b.x:
			var pre := keys[maxi(i - 1, 0)]
			var post := keys[mini(i + 2, n - 1)]
			var d := maxf(b.x - a.x, 1e-4)
			var va := Vector2(a.y, a.z)
			var vb := Vector2(b.y, b.z)
			var ma := (vb - Vector2(pre.y, pre.z)) / maxf(b.x - pre.x, 1e-4) * d if i > 0 else Vector2.ZERO
			var mb := (Vector2(post.y, post.z) - va) / maxf(post.x - a.x, 1e-4) * d if i < n - 2 else Vector2.ZERO
			var f := (u - a.x) / d
			var f2 := f * f
			var f3 := f2 * f
			return va * (2.0 * f3 - 3.0 * f2 + 1.0) + ma * (f3 - 2.0 * f2 + f) + vb * (3.0 * f2 - 2.0 * f3) + mb * (f3 - f2)
	return Vector2(keys[n - 1].y, keys[n - 1].z)


## In the water: the trunk lies by his speed (upright still, flat under way, along his path under water), the hips hang from
## the surface instead of standing over the soles, and the limbs are SwimPose's. Nothing of it runs for one who is dry.
func _swim_layer(p: Dictionary, dt: float) -> void:
	if swim:
		swim_w = move_toward(lerpf(swim_w, 1.0, 1.0 - exp(-7.0 * dt)), 1.0, dt * 0.4)
		_swim_left = swim_w
		_swim_up = 0.0
	elif swim_w > 0.0:                           # his feet have the ground: he gets up out of the stroke, slowly at first
		_swim_up = minf(_swim_up + dt / SWIM_UP_S, 1.0)
		swim_w = _swim_left * (1.0 - smoothstep(0.0, 1.0, _swim_up))
	var k := 1.0 - exp(-4.5 * dt)
	if not swim:
		swim_v = Vector3.ZERO
	_swim_deep = lerpf(_swim_deep, smoothstep(0.12, 0.6, swim_top - 1.07) if swim else 0.0, k)
	var ahead := maxf(swim_v.z, 0.0) + absf(swim_v.x) * 0.5
	var way := Vector2(ahead, swim_v.y * _swim_deep)
	var flat := smoothstep(0.3, 1.3, way.length()) * smoothstep(0.35, 0.9, swim_room) * (1.0 - swim_drown)
	swim_flat = lerpf(swim_flat, flat, k)
	_swim_crawl = lerpf(_swim_crawl, smoothstep(0.35, 0.8, swim_fast) * (1.0 - swim_low * 0.6) * (1.0 - _swim_deep), k)
	_swim_back = lerpf(_swim_back, smoothstep(0.25, 0.8, -swim_v.z), k)
	var lie := lerpf(lerpf(80.0, 83.0, _swim_crawl), 58.0, swim_low) - 11.0 * swim_spent      # (tired, the legs hang)
	if _swim_deep > 0.01 and way.length() > 0.2:
		lie = lerpf(lie, clampf(rad_to_deg(atan2(way.x, way.y)), 8.0, 150.0), _swim_deep)
	var upright := lerpf(lerpf(9.0, -4.0, swim_spent * 0.5), -13.0, swim_drown) - 32.0 * _swim_back
	swim_pitch = lerpf(swim_pitch, lerpf(upright, lie, flat), k)
	if swim_w <= 0.0:
		if not _arm_turn.is_empty():
			_arms_ashore(p, {}, dt)
		return
	if swim_limp > 0.0:
		_swim_limp = move_toward(_swim_limp, 1.0, dt / 1.1)
		_swim_lies = move_toward(_swim_lies, 1.0 if swim_bed else 0.0, dt / 1.4)
	_swim_bank = lerpf(_swim_bank, clampf(rad_to_deg(yaw_rate) * 0.10 + swim_v.x * 5.0, -16.0, 16.0) if swim else 0.0, k)
	if swim_ph < _swim_was - 0.5:
		_swim_turn = (_swim_turn + 1) % 6
	_swim_was = swim_ph
	var q := SwimPose.pose(swim_ph, t, swim_flat, _swim_crawl, _swim_back, swim_spent, swim_drown, swim_pitch,
		_swim_bank * swim_flat, _swim_deep, _swim_turn, swim_eyes)
	if swim_drown > 0.0:
		var beat := SwimPose.beating(swim_beat, t, swim_fade, smoothstep(0.0, 1.0, swim_gone), clampf((swim_top - 1.17) / 0.4, 0.0, 1.0))
		for b: StringName in q:
			q[b] = _lerp_near(q[b], beat.get(b, q[b]), swim_drown)
	var gone := smoothstep(0.0, 1.0, _swim_limp)
	if gone > 0.0:
		var slack := SwimPose.limp(t, smoothstep(0.0, 1.0, _swim_lies))
		for b: StringName in q:
			q[b] = _lerp_near(q[b], slack.get(b, Vector3.ZERO), gone)
	var had := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), leg_k, hips_rest)
	if p.has(&"gear_ik"):
		var g: Vector3 = p[&"gear_ik"]
		p[&"gear_ik"] = Vector3(g.x * (1.0 - swim_w), g.y * (1.0 - swim_w), g.z)
	_arms_ashore(p, q, dt)
	for b: StringName in q:
		if not SWIM_ARMS.has(b):
			p[b] = _lerp_near(p.get(b, Vector3.ZERO), q[b], swim_w)
	# (Under way in cloth the shoulders and the upper back are out of the water, the seat just under; plate lies a hand deeper.)
	var under_top := lerpf(0.40, 0.11, swim_flat) + lerpf(0.10, 0.21, swim_flat) * swim_low \
		+ 0.04 * swim_spent
	# Tired he sinks a hand's breadth and works himself up again; with no breath left the mouth goes under each time.
	under_top += (0.5 - 0.5 * cos(t * 2.1)) * (0.09 * swim_spent * (1.0 - swim_flat) * (1.0 - swim_drown))
	var bob := 0.018 * sin(swim_ph * TAU * 2.0) * (1.0 - swim_flat) + 0.05 * SwimPose.bump(swim_ph, 0.44, 0.2) * swim_flat * (1.0 - _swim_crawl)
	var hips := lerpf(swim_top - under_top + bob, hips_rest + 0.06, _swim_deep)
	hips = lerpf(hips, minf(hips, LIES_AT), gone * smoothstep(0.0, 1.0, _swim_lies))
	p[&"hips_offset"] = had.lerp(Vector3(0.0, hips - hips_rest, -0.18 * swim_flat * sin(deg_to_rad(swim_pitch))), swim_w)
	p[&"hips_abs"] = Vector3.ONE


const LIES_AT := 0.16                  # m the hips of one who lies on the bed are over it


## Between the walk and the stroke an arm may turn half round, and which way is shorter changes while it does: so here the
## arms are blended as turns, and none turns faster than ARM_TURN until it is where the walk (or the stroke) has it.
const SWIM_ARMS: Array[StringName] = [&"upper_arm_l", &"lower_arm_l", &"hand_l", &"upper_arm_r", &"lower_arm_r", &"hand_r"]
const ARM_TURN := 9.0                  # radians a second
var _arm_turn: Dictionary[StringName, Quaternion] = {}


func _arms_ashore(p: Dictionary, stroke: Dictionary, dt: float) -> void:
	var there := true
	for b in SWIM_ARMS:
		var to := Quaternion.from_euler((p.get(b, Vector3.ZERO) as Vector3) * (PI / 180.0))
		if stroke.has(b):
			to = to.slerp(Quaternion.from_euler((stroke[b] as Vector3) * (PI / 180.0)), swim_w)
		if swim_w < 1.0 and _arm_turn.has(b):
			var far := _arm_turn[b].angle_to(to)
			if far > ARM_TURN * dt:
				to = _arm_turn[b].slerp(to, ARM_TURN * dt / far)
				there = false
		_arm_turn[b] = to
		p[b] = to.get_euler() * (180.0 / PI)
	if stroke.is_empty() and there:
		_arm_turn.clear()


## On a ladder or a rope (LineClimb): he hangs from his hands with a bent back, the hips go to the side of the foot that
## stands, and the soles are on the rungs LineClimb gives.
var line_w := 0.0
var line_goes := 0.0                   # m/s up it
var line_sway := 0.0
var line_soles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]      # right, left: ahead, up, degrees
const LINE_RAISE := 0.10


func _line_layer(p: Dictionary) -> void:
	var had := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), leg_k, hips_rest)
	p[&"hips_offset"] = had.lerp(Vector3(0.025 * line_sway, LINE_RAISE, -0.03), line_w)
	p[&"hips_abs"] = Vector3.ONE
	var looks := clampf(line_goes * 30.0, -26.0, 22.0)
	_blend_into(p, {torso = Vector3(9.0, 5.0 * line_sway, 2.0 * line_sway), head = Vector3(-9.0 - looks, -4.0 * line_sway, 0.0), hips = Vector3.ZERO}, line_w, false)
	_climb_soles[0] = Vector3(line_w, 0.0, 1.0)
	_climb_soles[1] = line_soles[0]
	_climb_soles[2] = line_soles[1]


func _climb_layer(p: Dictionary) -> void:
	var w := smoothstep(0.0, 0.12, climb) * (1.0 - smoothstep(0.9, 1.0, climb))
	_climb_soles[0] = Vector3.ZERO
	if w <= 0.0:
		return
	# Hips: from where they were in the water, over the keys, to standing. A low edge starts higher than some keys lie.
	var start := climb_from + Vector2(0.0, hips_rest)
	var way: Array[Vector3] = [Vector3(0.0, start.x, start.y), Vector3(0.14, start.x, start.y - 0.03)]
	for k: Vector3 in CLIMB_HIPS:
		way.append(Vector3(k.x, clampf(k.y, start.x, climb_to.x), maxf(k.z, start.y)))
	way.append(Vector3(1.0, climb_to.x, climb_to.y + hips_rest))
	var hips := _key_way(way, climb)
	var had := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), leg_k, hips_rest)
	p[&"hips_offset"] = had.lerp(Vector3(0.0, hips.y - climb_at.y - hips_rest, hips.x - climb_at.x), w)
	p[&"hips_abs"] = Vector3.ONE
	var big := smoothstep(0.3, 1.0, climb_rise)
	var lean := _key_way(CLIMB_TRUNK, climb) * lerpf(0.55, 1.0, big)
	_blend_into(p, {torso = Vector3(lean.x, 0.0, 0.0), head = Vector3(lean.y, 0.0, 0.0), hips = Vector3.ZERO}, w, false)
	# Soles: they trail under the hips, the toes down, clear of the wall; then the right goes up onto the edge to the very
	# spot he will stand on, and the left is drawn after it.
	var hang := hips.y - hips_rest * 0.97
	var kick := sin(climb * 26.0) * 0.05 * (1.0 - smoothstep(0.3, 0.5, climb))
	var back := minf(hips.x, -0.12)
	var right := _sole(climb, 0.46, 0.73, Vector2(back - 0.10 + kick, minf(hang + 0.06, climb_to.y)))
	var left := _sole(climb, 0.68, 0.91, Vector2(back - 0.20 - kick, minf(hang, climb_to.y)))
	_climb_soles[0] = Vector3(w, 0.0, 1.0)            # (written by evaluate after the walk's own legs)
	_climb_soles[1] = Vector3(right.x - climb_at.x, right.y - climb_at.y, right.z)
	_climb_soles[2] = Vector3(left.x - climb_at.x, left.y - climb_at.y, left.z)


## A sole on its way from `hang` onto the edge between `a` and `b`: up first, clear of the edge's lip, then over it and down.
## x ahead, y up, z degrees the toes point down.
func _sole(u: float, a: float, b: float, hang: Vector2) -> Vector3:
	var f := clampf((u - a) / (b - a), 0.0, 1.0)
	var up := smoothstep(0.0, 0.5, f)                 # behind him until it is as high as the edge: no shin through a deck
	var on := smoothstep(0.45, 1.0, f)
	var over := 0.07 * smoothstep(0.2, 0.5, f) * (1.0 - smoothstep(0.7, 1.0, f))
	return Vector3(lerpf(lerpf(hang.x, minf(hang.x, -0.34), up), climb_to.x, on), lerpf(hang.y, climb_to.y, up) + over, lerpf(48.0, 0.0, smoothstep(0.35, 1.0, f)))


## Struck out of the saddle: the limbs are the knockdown's (ActionFSM.stagger), only the hips come from up there: across
## at an even pace and down as anything falls.
const THROWN_LIFT_M := 0.12
const THROWN_G := 9.8


func _thrown_layer(p: Dictionary, dt: float) -> void:
	_mclip_t += dt
	var end := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), leg_k, hips_rest)
	var up := maxf(_mclip_from.y - end.y, 0.05)
	var v0 := sqrt(2.0 * THROWN_G * THROWN_LIFT_M)
	var land := (v0 + sqrt(v0 * v0 + 2.0 * THROWN_G * up)) / THROWN_G
	if _mclip_t >= land:
		_mclip = &""
		event.emit(&"body_fall", {weight = 1.0})
		return
	var u := _mclip_t / land
	var y := _mclip_from.y + v0 * _mclip_t - 0.5 * THROWN_G * _mclip_t * _mclip_t
	p[&"hips_offset"] = Vector3(lerpf(_mclip_from.x, end.x, u), y, lerpf(_mclip_from.z, end.z, u))
	p[&"hips_abs"] = Vector3.ONE


func _mount_layer(p: Dictionary, dt: float) -> void:
	if _mclip == &"thrown":
		_thrown_layer(p, dt)
		return
	if _mclip == &"dismount" and getting_down != null:
		_down_layer(p, dt)
		return
	var c := style.clip(_mclip)
	if c.is_empty():
		_mclip = &""
		return
	_mclip_t += dt if getting_on == null or not getting_on.back else -1.7 * dt
	if _mclip == &"mount" and getting_on != null:
		getting_on.lay(p, clampf(_mclip_t / GettingOn.LONG_S, 0.0, 1.0), self)
		p[&"mounts"] = Vector3.ONE         # (VoxelRig's cloak: he swings up or down)
		if _mclip_t >= GettingOn.LONG_S:
			event.emit(&"mount_seated", {})
			_mclip = &""
			getting_on = null
		return
	var length := float(c.get("length", 0.7))
	var u := clampf(_mclip_t / length, 0.0, 1.0)
	var keys: Array = c.keys
	var kp := {}
	for i in range(keys.size() - 1):
		if _mclip_t <= float(keys[i + 1][0]) or i == keys.size() - 2:
			var f := clampf((_mclip_t - float(keys[i][0])) / maxf(float(keys[i + 1][0]) - float(keys[i][0]), 0.0001), 0.0, 1.0)
			f = f * f * (3.0 - 2.0 * f)
			kp = _lerp_pose(_clip_key(keys[i][1]), _clip_key(keys[i + 1][1]), f)
			break
	if _mclip_mirror:
		kp = _mirror(kp)
	# The limbs: the clip over everything (its first key fades in from what the body was doing, its last hands over
	# to the seat or to standing, which the layers beneath already hold).
	# (Getting off, the first key is the seat he is in: faded in from standing he stood through the saddle for two frames.)
	var w := (1.0 if _mclip_waits or _mclip == &"dismount" else smoothstep(0.0, 0.08, _mclip_t)) * (1.0 - smoothstep(length - 0.12, length, _mclip_t))
	var hang := {}
	if _mclip == &"dismount":
		for b: StringName in ARMS:
			hang[b] = p.get(b, Vector3.ZERO)
	var base_hips := VoxelRig.real_hips(p.get(&"hips_offset", Vector3.ZERO), leg_k, hips_rest)
	_blend_into(p, kp, w, false)
	if _mclip_turn != 0.0:
		p[&"hips"] = (p.get(&"hips", Vector3.ZERO) as Vector3) + Vector3(0.0, rad_to_deg(_mclip_turn) * (1.0 - smoothstep(0.05, 0.6, u)), 0.0)
	# The hips' own arc (metres): mounting they wait for the foot in the stirrup, then rise above the seat and
	# settle; dismounting they rise off it, swing over and drop to standing.
	# Up (or down) and across on their own timings: mounting the hips rise off the stirrup first and come over
	# the saddle after, a little above it; dismounting they swing across first and drop after.
	var ay: float
	var ax: float
	var lift: float
	if _mclip == &"mount":
		ay = smoothstep(0.1, 0.8, u)
		ax = smoothstep(0.25, 1.0, u)
		lift = sin(clampf((u - 0.3) / 0.6, 0.0, 1.0) * PI) * 0.12
	else:
		# Down close by her side, where he can hold the saddle; from her, the last step, as his feet touch.
		ax = 0.62 * smoothstep(0.08, 0.6, u) + 0.38 * smoothstep(0.7, 1.0, u)
		ay = smoothstep(0.25, 0.88, u)
		lift = sin(clampf(u / 0.55, 0.0, 1.0) * PI) * 0.1
	var hip := Vector3(lerpf(_mclip_from.x, base_hips.x, ax), lerpf(_mclip_from.y, base_hips.y, ay), lerpf(_mclip_from.z, base_hips.z, ax))
	p[&"hips_offset"] = hip + Vector3(0, lift, 0)
	p[&"hips_abs"] = Vector3.ONE            # metres on this very rig (VoxelRig.set_pose)
	if _mclip == &"dismount":
		# He comes down with his chest to her and turns away as he steps off.
		var toward := (-1.0 if _mclip_from.x < 0.0 else 1.0) * OFF_TURN * smoothstep(0.15, 0.5, u) * (1.0 - smoothstep(0.72, 1.0, u))
		p[&"hips"] = (p.get(&"hips", Vector3.ZERO) as Vector3) + Vector3(0.0, toward, 0.0)
		_off_the_pommel(p, hang, u)
	if _mclip_t >= length:
		event.emit(&"mount_seated" if _mclip == &"mount" else &"dismount_land", {})
		_mclip = &""


## Getting off, his hands hold what he comes down from: the one next to her the cantle, the other the pommel, until his feet are down;
## then they hang as they do when he stands. (The clip alone stretched both arms into the air.)
const POMMEL := Vector3(0.0, 0.10, 0.29)       # from his hips in the saddle (m): the wrist over the horn
const FLAP := Vector2(0.20, -0.42)             # from the top of the saddle to its flap: out to his side, and down
const OFF_TURN := 65.0
const CANTLE := Vector3(0.0, 0.06, -0.20)      # ... and over the seat's hind edge
const PALM := Vector3(0.0, -0.13, -0.05)      # and where his fist is that leans on them: those are his wrist's places


func _off_the_pommel(p: Dictionary, hang: Dictionary, u: float) -> void:
	var near := -1 if _mclip_from.x < 0.0 else 1
	for side: int in [-1, 1]:
		var sfx := "_r" if side < 0 else "_l"
		# (In the seat both come from the reins to the pommel; the near one goes back to the cantle as his seat leaves it.)
		# As he sinks they slide down the saddle's flap: on the ground the pommel is over his head's height and out of his reach.
		var arm := on_saddle(p, _mclip_from, side, near, smoothstep(0.15, 0.45, u) if side == near else 0.0, smoothstep(0.42, 0.75, u))
		var hold := 1.0 - maxf(smoothstep(10.0, 13.0, float(arm["far"])), smoothstep(0.82, 1.0, u))
		var takes := smoothstep(0.0, 0.12, u)       # from the reins
		for b: String in ["upper_arm", "lower_arm", "hand", "shoulder"]:
			var k := StringName(b + sfx)
			var on: Vector3 = _lerp_near(p.get(k, Vector3.ZERO), arm[k], takes)
			p[k] = _lerp_near(hang[k], on, hold)


## An arm to the saddle whose seat (his hips in it) is at `seat`: the wrist on the pommel, `back` of the way to the cantle, `down`
## of the way down the flap on his side (`near`: the side of him that is next to her); `palm`: his fist is there, bent down onto it. "far": voxels from the shoulder.
func on_saddle(p: Dictionary, seat: Vector3, side: int, near: int, back: float, down: float, palm := false, upright := 0.0) -> Dictionary:
	var hips := Basis.from_euler((p.get(&"hips", Vector3.ZERO) as Vector3) * (PI / 180.0))
	var trunk := Basis.from_euler((p.get(&"torso", Vector3.ZERO) as Vector3) * (PI / 180.0))
	var on_it := POMMEL.lerp(CANTLE, back) + (PALM + Vector3(0.05 * side, 0.0, 0.0) if palm else Vector3.ZERO) + Vector3(FLAP.x * -float(near), FLAP.y, 0.0) * down
	var wrist := trunk.inverse() * (hips.inverse() * (seat + on_it - (p[&"hips_offset"] as Vector3)) - torso_at) / (S * arm_m / REACH_ARM_M)
	var arm: Dictionary
	if palm:
		# Bent over it, on the heel of the hand: an upright one lifts the elbow to his face. `upright` as he sits up, with the pommel close to him.
		var up := Vector3(0.45 * side, 0.55, -0.7).normalized().slerp(Vector3(0.0, 0.9, -0.45).normalized(), upright)
		arm = RigPoseKit.arm(side, {fist = RigPoseKit.to_board(wrist), fwd = Vector3(-side, 0.0, 0.0), up = up, pole = Vector3(0.7 * side, -1.0, -0.5), loose = 0.5 * (1.0 - upright)})
	else:
		arm = RigPoseKit.arm(side, {wrist = RigPoseKit.to_board(wrist), out = Vector3(0.3 * side, 1.0, 0.2), pole = Vector3(0.8 * side, -0.5, -0.4)})
	arm["far"] = wrist.distance_to(Vector3(RigPoseKit.SHOULDER.x * side, RigPoseKit.SHOULDER.y, RigPoseKit.SHOULDER.z))
	return arm


## Where the whistling hand's wrist goes (voxels, the torso's frame): the fist 7 cm from the lips. (8.6, 4.4 fell short,
## under the chin, once the elbow was held off the midline.)
const WHISTLE_WRIST := Vector3(2.4, 9.4, 4.0)


func _gesture_layer(p: Dictionary, dt: float) -> void:
	var c := style.clip(_gesture)
	_gesture_t += dt
	var length := float(c.get("length", 1.0))
	if c.is_empty() or _gesture_t >= length:
		_gesture = &""
		return
	var u := _gesture_t
	var w := smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(length - 0.22, length, u))
	var body := style.pose(_gesture)
	for b in body:
		_add(p, b, (body[b] as Vector3) * w * (S if b == &"hips_offset" else 1.0))
	if _gesture == &"whistle":
		# Two fingers of the free (left) hand to the lips; a pulse of the head on each blast.
		var hand := {l = {wrist = WHISTLE_WRIST, out = Vector3(0.2, 0.0, 1.0), pole = Vector3(1.0, -0.6, -0.1)}}
		var arm := RigPoseKit.pose(hand)
		for b in arm:
			if b in ARMS and String(b).ends_with("_l"):
				p[b] = _lerp_near(p.get(b, Vector3.ZERO), arm[b], w)
		var blast := maxf(0.0, sin((u - 0.2) * 14.0)) * smoothstep(0.2, 0.3, u) * (1.0 - smoothstep(0.7, 0.8, u))
		_add(p, &"head", Vector3(-3.0 * blast, 0, 0))
		_add(p, &"torso", Vector3(-1.5 * blast, 0, 0))
		var g := p.get(&"gear_ik", Vector3.ZERO) as Vector3
		if g.x > 0.0:
			p[&"gear_ik"] = Vector3(g.x * (1.0 - w), g.y, g.z)


## A clip key: &"" is standing (the rest pose), &"ride" the live seat.
func _clip_key(name: StringName) -> Dictionary:
	if name == &"":
		return {hips_offset = Vector3.ZERO, hips = Vector3.ZERO, torso = Vector3.ZERO, head = Vector3.ZERO,
			upper_leg_r = Vector3.ZERO, lower_leg_r = Vector3.ZERO, foot_r = Vector3.ZERO,
			upper_leg_l = Vector3.ZERO, lower_leg_l = Vector3.ZERO, foot_l = Vector3.ZERO}
	if name == &"ride":
		return _ride_pose(0.0)
	return style.pose(name)


## The leap by how fast he goes up or down: the push, the knees drawn up at the top, the reach for the ground.
func _leap_pose(p: Dictionary) -> Dictionary:
	if _leap_side == 0:                # the leg that is before him goes on before him
		_leap_side = -1 if (p.get(&"upper_leg_l", Vector3.ZERO) as Vector3).x < (p.get(&"upper_leg_r", Vector3.ZERO) as Vector3).x - 2.0 else 1
	var up := smoothstep(0.2, 2.6, vy)
	var down := smoothstep(0.0, 2.8, -vy)
	var run := smoothstep(0.35, 0.9, _leap_run)
	var out := _lerp_pose(style.pose(&"tuck"), _lerp_pose(style.pose(&"jump"), style.pose(&"jump_run"), run), maxf(up, run * 0.5 * (1.0 - down)))
	out = _lerp_pose(out, _lerp_pose(style.pose(&"fall"), style.pose(&"fall_run"), run), down)
	return out if _leap_side > 0 else _mirror(out)


## The same pose on the other side: left and right swap, and turns about y and z change sign.
static func _mirror(pose: Dictionary) -> Dictionary:
	var out := {}
	for b in pose:
		var v: Vector3 = pose[b]
		var s := String(b)
		var nb: StringName = b
		if s.ends_with("_r"):
			nb = StringName(s.substr(0, s.length() - 2) + "_l")
		elif s.ends_with("_l"):
			nb = StringName(s.substr(0, s.length() - 2) + "_r")
		if b == &"hips_offset" or s.begins_with("shoulder"):
			out[nb] = Vector3(-v.x, v.y, v.z)
		else:
			out[nb] = Vector3(v.x, -v.y, -v.z)
	return out


# ---------- 4b. the guard's body ----------

## A raised guard braces (knees give, weight low, chest over the weapon); a blow on it drives the arms and trunk
## back on a spring (block_impact) and they come again.
func _guard_body(p: Dictionary, dt: float) -> void:
	if dt > 0.0:
		var w0 := 18.0
		var ns := _spring_steps(dt)
		var h := dt / float(ns)
		for _s in ns:
			_block_kick_v += (-w0 * w0 * _block_kick - 2.0 * 0.55 * w0 * _block_kick_v) * h
			_block_kick += _block_kick_v * h
		if absf(_block_kick) < 0.0005 and absf(_block_kick_v) < 0.005:
			_block_kick = 0.0
			_block_kick_v = 0.0
	var bw := block_w * (1.0 - sit_w)
	var kk := _block_kick
	if bw < 0.001 and absf(kk) < 0.0005:
		return
	var legs := bw * (1.0 - gait_w)
	_add(p, &"torso", Vector3(5.0 * bw - 14.0 * kk, 0.0, 0.0))
	_add(p, &"head", Vector3(-4.0 * bw + 8.0 * kk, 0.0, 0.0))
	_add(p, &"hips_offset", Vector3(0.0, -0.7 * bw - 0.4 * absf(kk), -1.2 * kk) * S)
	for side: String in ["_l", "_r"]:
		_add(p, StringName("upper_leg" + side), Vector3(-7.0 * legs, 0, 0))
		_add(p, StringName("lower_leg" + side), Vector3(14.0 * legs, 0, 0))
		_add(p, StringName("foot" + side), Vector3(-7.0 * legs, 0, 0))
		_add(p, StringName("shoulder" + side), Vector3(0.0, 0.0, -0.8 * kk))


# ---------- 5. death ----------

func _death(p: Dictionary, dt: float) -> void:
	# The body topples about the feet like a falling pole: angular accel ~ (g / h) sin(angle).
	# A light blow (death_weight < 1) first takes the knees: the body sinks onto them and only then pitches
	# over; a heavy one throws it back off its feet with the arms flung, and it slides a little where it lands.
	_death_t += dt
	var heavy := death_weight >= 1.0
	var h := 0.9
	var g := 9.8 * style.t(&"death_fall", 1.0)
	var kneel := 0.0
	var tdt := dt
	if not heavy:
		kneel = RigCombatMotion.smootherstep(_death_t / 0.26)
		if death_unfolds:                             # as he pitches over his knees come open: folded up he lay on his head, or rolled up in the air
			kneel *= 1.0 - smoothstep(0.35, 1.45, topple)
		h = lerpf(0.9, 0.55, kneel)
		if _death_t < 0.20:
			tdt = 0.0                                 # the knees go first; the fall waits for them
		elif death_unfolds:
			topple_v = maxf(topple_v, 1.15 if topple < 0.6 else 0.0)      # ... and he does not stay kneeling: he sways and goes
	if topple < PI * 0.5:
		topple_v += (g / h) * sin(maxf(topple, 0.08)) * tdt
		topple += topple_v * tdt
		if topple >= PI * 0.5:
			topple = PI * 0.5
			topple_v = -topple_v * 0.18      # a small bounce on the ground
	else:
		topple_v = 0.0
	if topple_v < 0.0:
		topple += topple_v * tdt
		topple_v += (g / h) * tdt
		if topple >= PI * 0.5:
			topple = PI * 0.5
			topple_v = 0.0
	if topple >= PI * 0.5 - 0.001 and not _fell:
		_fell = true
		event.emit(&"body_fall", {weight = death_weight, local_dir = topple_dir})
	var d := topple_dir.normalized()
	if kneel > 0.0:
		# Onto the knees: the hips sink, the thighs come forward and the shins fold under; the trunk slumps.
		var kp := {hips_offset = Vector3(0, -5.6, 0.6), torso = Vector3(26, 0, 0), head = Vector3(30, 0, 0),
			upper_leg_r = Vector3(-78, 0, -5), lower_leg_r = Vector3(118, 0, 0), foot_r = Vector3(-38, 0, 0),
			upper_leg_l = Vector3(-62, 0, 5), lower_leg_l = Vector3(122, 0, 0), foot_l = Vector3(-52, 0, 0),
			upper_arm_r = Vector3(8, 0, -10), lower_arm_r = Vector3(-14, 0, 0), upper_arm_l = Vector3(8, 0, 10), lower_arm_l = Vector3(-14, 0, 0)}
		_blend_into(p, kp, kneel, false)
	elif heavy and topple < PI * 0.5:
		# Thrown: the arms fly up and out while the body is in the air.
		var fl := 1.0 - smoothstep(0.0, 0.5, _death_t)
		# (one goes out, the other up before him: both out to the sides he hung there like a cross)
		_add(p, &"upper_arm_r", Vector3(-88.0 * fl, 0, (6.0 if death_eases else -60.0) * fl))
		_add(p, &"upper_arm_l", Vector3((-34.0 if death_eases else -70.0) * fl, 0, (40.0 if death_eases else 60.0) * fl))
		_add(p, &"upper_leg_r", Vector3(-30.0 * fl, 0, 0))
	# Falling toward -z (backwards) is a negative turn about x; toward +x a negative turn about z.
	p[&"root_rot"] = Vector3(d.z * topple, 0, -d.x * topple)
	p[&"root_pivot"] = Vector3(d.x, 0, d.z) * 3.0 * S
	var on_back := d.z < 0.3
	if death_unfolds:
		# Nobody lies on his side as he was struck: going over he rolls onto his back, or his face.
		var lies := Vector3(0, 0, -1.0 if on_back else 1.0)
		var roll := Basis(Vector3.UP, lies.signed_angle_to(d, Vector3.UP) * smoothstep(0.2, 1.4, topple))
		p[&"root_rot"] = (Basis(Vector3(d.z, 0, -d.x), topple) * roll).get_euler()
		var lifts: Vector3 = (p[&"root_pivot"] as Vector3) - roll.inverse() * (p[&"root_pivot"] as Vector3)      # (what bears him is under his back all the while)
		p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + Vector3(lifts.x, 0.0, lifts.z / leg_k)
	p[&"hips_offset"] = (p.get(&"hips_offset", Vector3.ZERO) as Vector3) + Vector3(0, -sin(topple) * 1.5 * S, 0)
	if heavy:
		# The slide: along the ground (undoing the fall's own turn), easing to a stop.
		var slide := 0.32 * RigCombatMotion.smootherstep(_death_t / 0.7)
		var bas := Basis.from_euler(p[&"root_rot"] as Vector3)
		p[&"hips_offset"] = (p[&"hips_offset"] as Vector3) + bas.inverse() * (Vector3(d.x, 0, d.z) * slide)
	# What set his hips while he stood or walked (soles on the ground, a step) is gone in this tick: they go on from where they were drawn.
	if hips_drawn.is_finite() and death_eases:
		var k := leg_k if hips_drawn.y < 0.0 else 1.0
		p[&"hips_offset"] = Vector3(hips_drawn.x, hips_drawn.y / k, hips_drawn.z / leg_k).lerp(p[&"hips_offset"], smoothstep(0.0, DEATH_IN_S, _death_t - dt))
	# What was before him as he stood would be up in the air on his back, and in the ground on his face: one arm out along the ground,
	# the other bent or by him, a knee aside, the head turned (_lying).
	var flat := smoothstep(0.7, 1.45, topple)
	if flat > 0.0 and death_unfolds:
		_blend_into(p, _lying(on_back), flat, false)
	# Limbs lag the fall on springs, then flop.
	var lag := style.t(&"limp_lag", 10.0)
	for b: StringName in LIMP:
		var target: Vector3 = p.get(b, Vector3.ZERO)
		if not _limp.has(b):
			_limp[b] = [_fell_from.get(b, target) if death_eases else target, Vector3.ZERO]      # from where they were
		var st: Array = _limp[b]
		var lns := _spring_steps(dt)
		var lh := dt / float(lns)
		for _s in lns:
			var acc := (target - (st[0] as Vector3)) * lag * lag - (st[1] as Vector3) * lag * 0.9
			acc += Vector3(-topple_v * 60.0 * d.z, 0, topple_v * 60.0 * d.x)
			st[1] = (st[1] as Vector3) + acc * lh
			st[0] = (st[0] as Vector3) + (st[1] as Vector3) * lh
		p[b] = st[0]


# ---------- 6. seated hand actions (VoxelNpc's vocabulary on real arms) ----------

func _act(p: Dictionary) -> void:
	match action:
		&"drink":
			var c := fmod(t, 9.0)
			var lift := smoothstep(0.0, 0.9, c) * (1.0 - smoothstep(2.6, 3.4, c))
			p[&"upper_arm_r"] = Vector3(lerpf(-30.0, -75.0, lift), lerpf(0.0, 25.0, lift), -6)
			p[&"lower_arm_r"] = Vector3(lerpf(-55.0, -110.0, lift), 0, 0)
			p[&"hand_r"] = Vector3(lerpf(0.0, -40.0, lift), 0, 0)
			_add(p, &"head", Vector3(-25.0 * lift, 0, 0))
		&"wipe":
			var w := t * 3.2
			var hold := smoothstep(0.85, 1.0, sin(t * 0.35))
			p[&"upper_arm_r"] = Vector3(-40.0 + cos(w) * 6.0 - hold * 25.0, 15.0 + sin(w) * 8.0, -5)
			p[&"lower_arm_r"] = Vector3(-60.0 - hold * 20.0, 0, 0)
			p[&"upper_arm_l"] = Vector3(-40.0 - sin(w) * 5.0 - hold * 25.0, -15.0, 5)
			p[&"lower_arm_l"] = Vector3(-60.0 - hold * 20.0, 0, 0)
		&"talk":
			var g := maxf(0.0, sin(t * 0.7))
			p[&"upper_arm_r"] = Vector3(-30.0 - g * 25.0 + sin(t * 2.3) * 10.0 * g, sin(t * 2.3) * 20.0 * g, -8.0 - g * 10.0)
			p[&"lower_arm_r"] = Vector3(-50.0 - sin(t * 3.1) * 15.0 * g, 0, 0)
			p[&"hand_r"] = Vector3(0, sin(t * 2.3) * 25.0 * g, 0)
			_add(p, &"head", Vector3(maxf(0.0, sin(t * 5.0)) * 4.0 * g, 0, 0))
		&"strum":
			p[&"upper_arm_r"] = Vector3(-35, 20, -6)
			p[&"lower_arm_r"] = Vector3(-70.0 + sin(t * 7.0) * 8.0, 0, 0)
			p[&"upper_arm_l"] = Vector3(-55, -30, 10)
			p[&"lower_arm_l"] = Vector3(-80, 0, 0)
		&"dice":
			var c := fmod(t, 6.0)
			var shake := 1.0 if c < 1.4 else 0.0
			var throw := smoothstep(1.4, 1.6, c) * (1.0 - smoothstep(1.9, 2.6, c))
			p[&"upper_arm_r"] = Vector3(-40.0 - throw * 25.0 + sin(t * 30.0) * 5.0 * shake, 10, -6)
			p[&"lower_arm_r"] = Vector3(-60.0 + throw * 30.0, 0, 0)
			p[&"hand_r"] = Vector3(throw * 35.0, 0, sin(t * 30.0) * 12.0 * shake)
		&"sleep":
			_add(p, &"head", Vector3(32.0 + sin(t * 0.9) * 2.0, 0, 8))
			p[&"upper_arm_r"] = Vector3(-35, 30, -4)
			p[&"lower_arm_r"] = Vector3(-80, 0, 0)
			p[&"upper_arm_l"] = Vector3(-35, -30, 4)
			p[&"lower_arm_l"] = Vector3(-80, 0, 0)


# ---------- pose helpers (degrees; hips_offset in voxels inside styles, metres here) ----------

func _add(p: Dictionary, b: StringName, v: Vector3) -> void:
	p[b] = (p.get(b, Vector3.ZERO) as Vector3) + v


## A style pose with hips_offset turned into metres, scaled by w.
func _scaled_pose(name: StringName, w: float) -> Dictionary:
	var out := {}
	if w <= 0.0001:
		return out
	var sp := style.pose(name)
	for b in sp:
		out[b] = (sp[b] as Vector3) * w * (S if b == &"hips_offset" else 1.0)
	return out


static func _scaled(pose: Dictionary, k: float, keep_yaw := false) -> Dictionary:
	var out := {}
	for b in pose:
		# Only the body winds deeper; an arm's angles are a solved grip, not an amount.
		var v: Vector3 = (pose[b] as Vector3) * (1.0 if (b == &"hips_offset" or b in ARMS) else k)
		if keep_yaw and not (b == &"hips_offset" or b in ARMS):
			v.y = (pose[b] as Vector3).y            # a thrust on its line winds deeper in the knees, not round the spine
		out[b] = v
	return out


## Round fourteen (the lead: the held heavy spear thrust swung its point 0.4 m to his right): a polearm's thrust is
## drawn on the line to the foe (RigStances spear_thrust_*), so the held coil and the drive may not turn the trunk about
## the spine: turned, the point leaves the foe. They still sink, lean and step. (Stage four: the longsword's too;
## held, it drove 0.8 m to his right and 29 degrees off its own point. The long hafts' own keys count on the turn.)
func _on_line() -> bool:
	return _last_weapon_stance in [&"polearm", &"blade_2h"] and fsm != null and fsm.dir == &"thrust"


static func _lerp_pose(a: Dictionary, b: Dictionary, f: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = (a[k] as Vector3).lerp(b.get(k, Vector3.ZERO), f)
	for k in b:
		if not out.has(k):
			out[k] = Vector3.ZERO.lerp(b[k], f)
	return out


## Upper-body overlay: arms take the pose (lerp by w); torso and head add to what is underneath, so the
## gait's twist and bob carry on beneath a swing. hips_offset (voxels) adds too.
func _overlay(p: Dictionary, pose: Dictionary, w: float) -> void:
	if w <= 0.0001:
		return
	for b in pose:
		var v: Vector3 = pose[b]
		if b in ARMS:
			p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(v, w)
		elif b == &"hips_offset":
			_add(p, b, v * S * w)
		else:
			_add(p, b, v * w)


## Full-body blend toward a pose (style data: hips_offset in voxels). `all` = bones missing from the pose
## blend back to rest as well.
func _blend_into(p: Dictionary, pose: Dictionary, w: float, all: bool) -> void:
	var keys := pose.keys()
	if all:
		for b in p:
			if not pose.has(b):
				keys.append(b)
	for b in keys:
		var target: Vector3 = pose.get(b, Vector3.ZERO)
		if b == &"hips_offset":
			target *= S
		p[b] = (p.get(b, Vector3.ZERO) as Vector3).lerp(target, w)


static func _to_radians(p: Dictionary) -> Dictionary:
	var out := {}
	for b in p:
		var v: Vector3 = p[b]
		if b == &"hips_offset" or b == &"root_pivot" or b == &"gear_ik" or b == &"plant" or b == &"feet" or b == &"step" or b == &"step_r" or b == &"step_l" or b == &"step_w" or b == &"foot_turn" or b == &"foot_lift" or b == &"cloak_heavy" or b == &"cloak_rolls":
			out[b] = v
		elif b == &"root_rot":
			out[b] = v
		elif b == &"shoulder_r" or b == &"shoulder_l":
			out[b] = v * S
		else:
			out[b] = Vector3(deg_to_rad(v.x), deg_to_rad(v.y), deg_to_rad(v.z))
	return out
