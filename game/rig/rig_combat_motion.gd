class_name RigCombatMotion
extends RefCounted
## The weight of an action (docs/prod/combat-anim/README.md): when an arm moves within its clip, and what the
## rest of the body does around it. RigStances says WHERE the fist goes on each key; this file says WHEN, and
## gives the hips, legs, torso and head the anticipation, drive and follow-through that make a pose a blow.
##
## Timing (key_at): a swing clip is [ready] -> windup -> [wind] -> active -> [mid] -> [end] -> recover -> [ready].
##   windup   the coil: slow out of the guard, fast through the middle, settled at the top (smootherstep);
##   active   the strike: explosive out of the coil, slowing into the end of its arc (1 - (1 - u)^STRIKE_POW across
##            both keys, with no stop at the mid key: the old smoothstep per key put a dead stop in the middle of
##            every cut);
##   recover  the arm sticks at the end of the arc for a beat (heavier for heavies: the weapon's weight carries
##            it), then comes home.
## Body (attack_body): additive degrees (hips_offset in voxels), from three envelopes over the clip:
##   coil     weight back and sunk on the rear foot, hips turned away from the target (the wind-up's twist);
##   drive    weight forward onto the front foot, a lunge, hips turned through and dropped into the blow;
##   follow   the trunk carries on past the end of the arc, then settles (early recovery).
## Every value here is a pure function of the clip time and the swing (dir, heavy, charge), so the swing's
## sub-steps (RigActor._pose_at) pose exactly what a real tick would, and _blade_contact stays where the blade
## touches. The legs' share is scaled down by the gait (a cut made walking keeps the walk).

## Beats RigActor.anim_event emits (see the README's hook table).
const EVENTS: Array[StringName] = [&"windup_start", &"windup_full", &"heavy_commit", &"strike", &"release",
	&"contact", &"follow_through", &"recover_end", &"feint", &"block_raise", &"block_lower", &"block_impact",
	&"dodge_start", &"dodge_end", &"flinch", &"hitstun", &"stagger", &"knockdown", &"death_start", &"body_fall",
	&"nock", &"draw_full", &"charge_full", &"whirl",
	&"mount_start", &"mount_seated", &"dismount_start", &"dismount_land", &"whistle"]

const KNOCKDOWN_T := 1.35       # a stagger this long or longer is a knockdown (vitals knockdown 1.4 s); a 1.2 s parry/guard-break reel stays on its feet (the riposte opening, P3)
const STRIKE_POW := 1.5       # the strike is explosive out of the coil and slows into the end of its arc
const HOLD_LIGHT := 0.06       # share of the recovery the arm sticks at the end of its arc (short: the lead, 12-17)
const HOLD_HEAVY := 0.24       # (0.14 until stage four round five: the lead asks for a deep, slow recovery)
const TOP_AT := 0.72           # a heavy is at its top after this share of the wind-up and stands there for the rest: the beat before it falls
const HEAVY_K := 1.5           # a heavy's body moves this much more
const DRIVE_LIVE := 0.4        # share of the drive reached by the end of the active frames
const DIRS: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]

## Per direction (light swing; a heavy x HEAVY_K): yaw / pitch / roll in degrees on the hips (pitch and roll lean
## the trunk), x / y / z in voxels on hips_offset (x + = the figure's left, z + = forward), lunge in degrees on the
## front (left) thigh. The clip's own torso twist rides on top of these.
const BODY := {
	&"right": {
		coil = {yaw = -14.0, pitch = -3.0, roll = -4.0, x = -0.5, y = -0.3, z = -0.7, lunge = -4.0},
		drive = {yaw = 16.0, pitch = 9.0, roll = 5.0, x = 0.6, y = -0.4, z = 1.0, lunge = 12.0},
		follow = {yaw = 12.0, pitch = 4.0, roll = 3.0, x = 0.3, y = -0.2, z = 0.2, lunge = 0.0},
	},
	&"left": {
		coil = {yaw = 13.0, pitch = -2.0, roll = 4.0, x = 0.5, y = -0.3, z = -0.6, lunge = -3.0},
		drive = {yaw = -15.0, pitch = 8.0, roll = -4.0, x = -0.5, y = -0.8, z = 1.1, lunge = 12.0},
		follow = {yaw = -11.0, pitch = 3.0, roll = -3.0, x = -0.3, y = -0.2, z = 0.2, lunge = 0.0},
	},
	&"overhead": {
		coil = {yaw = -6.0, pitch = -9.0, roll = -2.0, x = -0.2, y = 0.3, z = -0.8, lunge = -4.0},
		drive = {yaw = 4.0, pitch = 15.0, roll = 2.0, x = 0.2, y = -1.0, z = 1.3, lunge = 18.0},
		heavy_drive_k = 1.0,
		follow = {yaw = 2.0, pitch = 4.0, roll = 0.0, x = 0.0, y = -0.3, z = 0.2, lunge = 0.0},
	},
	&"thrust": {
		# The thrust drives along the point: little pitch or sink (a trunk bowing over swings a long point down
		# across its own line; test_weapon_fit "thrust").
		coil = {yaw = -4.0, pitch = -1.0, roll = -1.0, x = 0.0, y = -0.2, z = -1.3, lunge = -6.0},
		drive = {yaw = 3.0, pitch = 3.0, roll = 1.0, x = 0.0, y = -0.3, z = 2.0, lunge = 18.0},
		follow = {yaw = 3.0, pitch = 3.0, roll = 0.0, x = 0.0, y = -0.2, z = 0.4, lunge = 0.0},
	},
}

## Spell gesture -> the swing whose body it borrows (a Flame thrust, a Tide sweep, a Storm brought down).
const GESTURE_DIR := {&"flame": &"thrust", &"tide": &"right", &"storm": &"overhead"}


static func smootherstep(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


## Is this a five-key swing clip (ready, wind, mid, end, ready) with windup and active?
static func is_swing(c: Dictionary) -> bool:
	return c.has("windup") and c.has("active") and (c.get("keys", []) as Array).size() == 5


## [segment, eased fraction] for a swing clip at clip time ct: the pose is keys[segment] -> keys[segment + 1]
## at that fraction. Empty for a clip that is not a five-key swing (the caller samples it the old way).
static func key_at(c: Dictionary, ct: float, heavy := false) -> Array:
	if not is_swing(c):
		return []
	var w := maxf(float(c.windup), 0.0001)
	var a1 := float((c.active as Array)[1])
	var length := float(c.length)
	if ct <= 0.0:
		return [0, 0.0]
	if ct < w:
		return [0, smootherstep(ct / w / (TOP_AT if heavy else 1.0))]
	if ct < a1:
		# The sweep fills the live frames (the lead, 12-17: the blade crossed in one or two of six): a firm start, the
		# blade before the body at the middle of the window (the mid key), and on to the end of the arc at its close.
		var x := clampf((ct - w) / maxf(a1 - w, 0.0001), 0.0, 1.0)
		var s := lerpf(x, 1.0 - pow(1.0 - x, STRIKE_POW), 0.15)
		return [1, s * 2.0] if s < 0.5 else [2, (s - 0.5) * 2.0]
	if ct < length:
		var u := (ct - a1) / maxf(length - a1, 0.0001)
		var hold := HOLD_HEAVY if heavy else HOLD_LIGHT
		return [3, smootherstep((u - hold) / (1.0 - hold))]
	return [3, 1.0]


## The three envelopes (coil, drive, follow) of a swing clip at ct, each 0..1.
static func envelopes(c: Dictionary, ct: float, heavy := false) -> Vector3:
	if not is_swing(c):
		return Vector3.ZERO
	var w := maxf(float(c.windup), 0.0001)
	var a1 := float((c.active as Array)[1])
	var length := float(c.length)
	if ct < w:
		return Vector3(smootherstep(ct / w / (TOP_AT if heavy else 1.0)), 0.0, 0.0)
	# The blow is aimed by the arm: while the edge is live the body only uncoils and starts its step (DRIVE_LIVE
	# of the drive), so a cut lands where its keys aim it (overhead -> head, thrust -> chest); the weight lands
	# just after, as the blade passes through.
	if ct < a1:
		var u := clampf((ct - w) / maxf(a1 - w, 0.0001), 0.0, 1.0)
		return Vector3(1.0 - smoothstep(0.0, 0.4, u), DRIVE_LIVE * (1.0 - (1.0 - u) * (1.0 - u)), 0.0)
	var r := clampf((ct - a1) / maxf(length - a1, 0.0001), 0.0, 1.0)
	var hold := (HOLD_HEAVY if heavy else HOLD_LIGHT) + 0.1
	var land := lerpf(DRIVE_LIVE, 1.0, 1.0 - pow(1.0 - clampf(r / 0.16, 0.0, 1.0), 2.0))
	var drive := land * (1.0 - smootherstep((r - hold) / (1.0 - hold)))
	var follow := sin(PI * clampf(r / 0.6, 0.0, 1.0)) * (1.0 - r * 0.3)
	return Vector3(0.0, drive, follow)


## The body's share of a swing at clip time ct (additive; degrees, hips_offset in voxels).
## charge: how far a held swing has wound (0..1); t: the animator's clock (for the tremble of a held coil);
## legs_w: how much the legs take (1 standing, 0 walking).
static func attack_body(c: Dictionary, ct: float, dir: StringName, heavy: bool, charge: float, t: float, legs_w: float, scale := 1.0, arch := 1.0) -> Dictionary:
	var e := envelopes(c, ct, heavy)
	if e == Vector3.ZERO or not BODY.has(dir):
		return {}
	var tab: Dictionary = BODY[dir]
	var k := (HEAVY_K if heavy else 1.0) * scale
	# A direction may bow a heavy's blow less than its coil (heavy_drive_k): the overhead's 12 % longer gear
	# otherwise drives its point into the ground (test_weapon_fit "ground").
	var kd := (float(tab.get("heavy_drive_k", HEAVY_K)) if heavy else 1.0) * scale
	var coil_k := 1.0 + 0.45 * charge
	var v := {}
	for key: String in ["yaw", "pitch", "roll", "x", "y", "z", "lunge"]:
		v[key] = float(tab.coil[key]) * e.x * coil_k * k + (float(tab.drive[key]) * e.y + float(tab.follow[key]) * e.z) * kd
	if arch != 1.0:                    # (how much of the coil's bending back: none of it in a throw)
		v["pitch"] = float(v["pitch"]) + float(tab.coil["pitch"]) * e.x * coil_k * k * (arch - 1.0)
	# A held coil trembles with the strain (a heavy drawn back and kept there).
	var tremble := clampf(charge * 2.0 - 1.0, 0.0, 1.0) * e.x * (0.7 if heavy else 0.35)
	var tr := Vector3(sin(t * 31.0) * 0.9, sin(t * 23.0 + 1.3) * 0.7, sin(t * 37.0 + 0.4) * 0.6) * tremble
	return body_pose(v, legs_w, tr)


## What lies low (a rat, a leech) is struck at with bent knees and a bowed back, which lead the blade down to it: per
## direction the bow in degrees and the drop in voxels at the lowest. `low` 0..1: how low it lies.
const STOOP := {&"right": [30.0, -2.6], &"left": [30.0, -2.6], &"overhead": [13.0, -1.6], &"thrust": [24.0, -2.4]}

## How low a body so tall lies for a man on his feet: 0 from `from_m` up, 1 from a hand's breadth over the ground.
static func low_of(height_m: float, from_m := 1.05) -> float:
	return clampf((from_m - height_m) / (from_m - 0.35), 0.0, 1.0)


## He goes down with the wind-up, is down before the edge is live, and comes up again in the second half of the recovery.
static func stoop_body(c: Dictionary, ct: float, dir: StringName, low: float, legs_w: float) -> Dictionary:
	if low <= 0.0 or not STOOP.has(dir):
		return {}
	var w := maxf(float(c.get("windup", 0.2)), 0.001)
	var a1 := float((c.get("active", [w, w + 0.1]) as Array)[1])
	var length := maxf(float(c.get("length", a1 + 0.3)), a1 + 0.05)
	var k := low * smoothstep(0.15, 0.95, ct / w) * (1.0 - smoothstep(0.35, 1.0, (ct - a1) / (length - a1)))
	var row: Array = STOOP[dir]
	return body_pose({pitch = float(row[0]) * k, y = float(row[1]) * k, lunge = 5.0 * k}, legs_w)


## Turns {yaw, pitch, roll, x, y, z, lunge} into bone offsets: the hips turn and lean, the head keeps on the target,
## the thighs turn back so the feet stay pointing where they stood, the knees take the drop and the front leg the lunge.
static func body_pose(v: Dictionary, legs_w: float, tremble := Vector3.ZERO) -> Dictionary:
	var yaw := float(v.get("yaw", 0.0))
	var pitch := float(v.get("pitch", 0.0))
	var roll := float(v.get("roll", 0.0))
	var lunge := float(v.get("lunge", 0.0))
	var dy := float(v.get("y", 0.0))
	var p := {}
	p[&"hips"] = Vector3(pitch * 0.35, yaw, roll * 0.6)
	p[&"torso"] = Vector3(pitch * 0.65, 0.0, roll * 0.4) + tremble
	p[&"head"] = Vector3(-pitch * 0.7, -yaw * 0.75, -roll * 0.8) - tremble * 0.5
	p[&"hips_offset"] = Vector3(float(v.get("x", 0.0)), dy, float(v.get("z", 0.0)))
	if legs_w > 0.001:
		var knee := clampf(-dy * 11.0, -4.0, 30.0)        # the drop is taken in both knees
		var front := lunge                                 # + = the front (left) foot steps out
		var rear := lunge * 0.55
		var hp := pitch * 0.35                             # the hips' lean is undone at the thighs
		p[&"upper_leg_l"] = Vector3((-knee * 0.5 - front - hp) * legs_w, -yaw * legs_w, -roll * 0.6 * legs_w)
		p[&"lower_leg_l"] = Vector3((knee + maxf(front, 0.0) * 1.15) * legs_w, 0.0, 0.0)
		p[&"foot_l"] = Vector3((-knee * 0.5 - maxf(front, 0.0) * 0.15 + minf(front, 0.0)) * legs_w, 0.0, 0.0)
		p[&"upper_leg_r"] = Vector3((-knee * 0.5 + rear - hp) * legs_w, -yaw * legs_w, -roll * 0.6 * legs_w)
		p[&"lower_leg_r"] = Vector3((knee + absf(rear) * 0.45) * legs_w, 0.0, 0.0)
		p[&"foot_r"] = Vector3((-knee * 0.5 - absf(rear) * 1.0) * legs_w, 0.0, 0.0)
	return p


## The dodge's body. kind: &"roll" (third person: a tucked roll toward the dodge, fore or aft; sideways a crouched
## side-hop), &"step" (first person: a short low step, no turn of the view), &"hop" (no table: the old hop).
## local_dir: the dodge in the figure's frame (+z forward, +x its left); u: 0..1 through the dodge.
## Returns {pose: additive degrees / voxels, root_rot, root_pivot (metres)}.
static func dodge_body(kind: StringName, local_dir: Vector3, u: float) -> Dictionary:
	var d := local_dir.normalized() if local_dir.length() > 0.01 else Vector3(0, 0, -1)
	var S := 1.0 / 16.0
	var crouch := sin(PI * clampf(u, 0.0, 1.0))                # down and up again
	var out := {pose = {}}
	if kind == &"roll" and absf(d.z) >= 0.5:
		# A forward or backward roll: a crouch, the tuck, one full turn about the hips, out of it onto the feet.
		var spin := smootherstep((u - 0.1) / 0.72)
		var sgn := 1.0 if d.z > 0.0 else -1.0
		var tuck := smoothstep(0.0, 0.18, u) * (1.0 - smoothstep(0.78, 1.0, u))
		out.root_rot = Vector3(TAU * spin * sgn, 0.0, 0.0)
		out.root_pivot = Vector3(0.0, 8.0 * S, 0.0)
		# Down into it and up out of it he squats over his own soles (thigh and shin 3 voxels each); between, the legs are tucked.
		var air := smoothstep(0.10, 0.26, u) * (1.0 - smoothstep(0.72, 0.86, u))
		var bend := rad_to_deg(acos(clampf(1.0 - 5.5 * tuck / 6.0, 0.0, 1.0)))
		var thigh := lerpf(-bend, -110.0 * tuck, air)
		var shin := lerpf(2.0 * bend, 130.0 * tuck, air)
		var sole := lerpf(-bend, -20.0 * tuck, air)
		out.pose = {hips_offset = Vector3(0.0, -5.5 * tuck, 0.0), torso = Vector3(48.0 * tuck, 0, 0), head = Vector3(30.0 * tuck, 0, 0),
			upper_leg_r = Vector3(thigh, 0, -6.0 * tuck), lower_leg_r = Vector3(shin, 0, 0), foot_r = Vector3(sole, 0, 0),
			upper_leg_l = Vector3(thigh, 0, 6.0 * tuck), lower_leg_l = Vector3(shin, 0, 0), foot_l = Vector3(sole, 0, 0)}
		out.arms_tuck = tuck
		return out
	if kind == &"roll" or kind == &"step":
		# A sidestep (or a first-person step): low, the trunk leaning into the move, the trailing leg pushing off.
		var big := 1.0 if kind == &"roll" else 0.6
		var lean := Vector3(-d.z * 16.0, 0.0, d.x * 20.0) * crouch * big   # pitch toward a forward move, roll toward a side
		var bend := rad_to_deg(acos(1.0 - 2.4 * crouch * big / 6.0))      # (he squats over his soles)
		var push_r := clampf(d.x, 0.0, 1.0)                                # moving left: the right leg pushes
		var push_l := clampf(-d.x, 0.0, 1.0)
		out.pose = {hips_offset = Vector3(d.x * 1.4 * crouch * big, -2.4 * crouch * big, d.z * 1.0 * crouch * big),
			hips = Vector3(lean.x * 0.4, 0.0, lean.z * 0.6), torso = Vector3(lean.x * 0.6 + 8.0 * crouch * big, 0.0, lean.z * 0.4),
			head = Vector3(-lean.x * 0.5, 0.0, -lean.z * 0.7),
			upper_leg_r = Vector3(-bend, 0.0, (-6.0 - 18.0 * push_r) * crouch * big), lower_leg_r = Vector3(2.0 * bend, 0, 0),
			foot_r = Vector3(-bend, 0, 0),
			upper_leg_l = Vector3(-bend, 0.0, (6.0 + 18.0 * push_l) * crouch * big), lower_leg_l = Vector3(2.0 * bend, 0, 0),
			foot_l = Vector3(-bend, 0, 0)}
		return out
	return out
