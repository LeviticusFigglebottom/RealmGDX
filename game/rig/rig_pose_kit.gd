class_name RigPoseKit
extends RefCounted
## Authoring arm poses by WHERE THE FIST IS and WHERE THE WEAPON POINTS, instead of by guessing Euler angles.
##
## The old pose keys were hand-typed Euler triples per bone. With Barony-proportioned arms (shoulder to fist
## is 5.5 voxels) a few degrees decide whether a fist is beside the chest or inside it, and nobody can read
## that off three angles: the baseline had 28 item/bone pairs clipping, up to 4 voxels deep (VOXEL_GEAR_SPEC
## 5.6, rules PR1, PR2 and PR4). Here a pose says, in the torso's own frame and in voxels:
##   fist  - the centre of the gripping fist                  (x + = the figure's left, y up, z forward)
##   fwd   - the direction the weapon points (its +z)
##   up    - the weapon's back (its +y; the striking edge faces the opposite way, the forearm lies this way)
##   pole  - roughly where the elbow goes (a direction from the shoulder)
##   out   - where the forearm's outer face looks: a strapped shield's face (optional; default: the hand's)
##   shoulder - a deliberate shoulder roll (voxels) on top of the automatic one, e.g. the shield shoulder
##           brought forward so the forearm can lie across the chest
## and arm() solves the two-bone chain on the reference skeleton and returns the same Euler-degree keys the
## animator has always blended (plus a shoulder protraction offset when the target is past the arm's reach).
## Because targets are torso-relative, a torso twist carries the arms with it.
##
## An arm that holds nothing can be given by its WRIST instead: {wrist, out[, pole]}; the hand then simply
## continues the forearm.
##
## Blends between poses are done on these targets (mix), not on the solved angles: a fist travels a straight
## line between two keys and the weapon turns the short way, so what is authored clear of the body stays
## clear in between. canon() turns either spec form into the full target form mix needs.

## Targets are written on the builders' board (voxels, torso-joint frame: the left shoulder at (5.5, 6, 0.5), an arm of
## 2 + 2 + 1.5 to the fist) and to_body() carries them to the body RigPhysique gives the average man, whose arm is
## nine and a half voxels to the fist; the chain is solved there.
const BOARD_SHOULDER := Vector3(5.5, 6.0, 0.5)
const TO_BODY := Vector3(0.74, 0.80, 1.22)   # narrower, the face nearer the shoulder, and further out in front
const SHOULDER := Vector3(3.85, 4.75, 0.3)   # left; the right is mirrored in x
const UPPER := 4.4
const LOWER := 3.9
const FIST := RigPhysique.FIST               # wrist joint to fist centre (VoxelRig.FIST_DROP)
const UNSLANT := Basis(Vector3(1, 0, 0), Vector3(0, 0.96638998, -0.25708055), Vector3(0, 0.25708055, 0.96638998))   # about x by -VoxelGear.GRIP_SLANT
const MAX_PROTRACT := 1.4                    # how far a shoulder may roll toward a far target (voxels; test_shoulder_attach)
## How far a gripping hand may bend from its forearm (degrees): folding toward the palm or its back, and sideways
## toward the thumb or the little finger (the lead's limits 80 and 35, on every tick; the springs and blends between
## solved poses need a margin). arm() swings the elbow about the shoulder-wrist line, no further from the authored pole
## than it must, to keep the wrist within both.
const WRIST_FOLD := 72.0
const WRIST_SIDE := 31.0
## The torso's box in body space (voxels; test_arm_clear measures against the drawn one) and how deep the arm's line
## may lie in it (the gate's line limit, less a margin for the blends between solved poses).
const TORSO_BOX := AABB(Vector3(-5.1, -1.0, -3.0), Vector3(10.2, 7.7, 6.8))   # the soldier's drawn torso, a voxel larger all round (the arm's own thickness)
const ARM_DEPTH := 0.0
const ELBOW_IN := 0.4     # voxels the wrist's elbow swing may bring the elbow toward the midline
const BODY_KEYS: Array[String] = ["torso", "head", "hips", "hips_offset", "feet"]   # feet: VoxelRig.plant_feet
## An elbow bends 145 degrees at most: past that the forearm would lie inside the upper arm and its sleeve (test_cover,
## rolled sleeves in the blade wind-ups). A fist asked for nearer the shoulder than that stays this far out along the
## same line: shoulder to wrist never shorter than the third side of the triangle with 35 degrees at the elbow.
const ELBOW_MAX := 145.0
static var NEAREST := sqrt(UPPER * UPPER + LOWER * LOWER - 2.0 * UPPER * LOWER * cos(deg_to_rad(180.0 - ELBOW_MAX)))


## Near the shoulder a height keeps its place against the face and chest; the further down a hand hangs on the board's
## short arm, the further it falls on the long one, so a hand at rest is at the thigh and not folded up at the belt.
const FALL := 0.16


static func to_body(p: Vector3) -> Vector3:
	var d := BOARD_SHOULDER.y - p.y
	return Vector3(p.x * TO_BODY.x, SHOULDER.y - d * TO_BODY.y - FALL * maxf(d, 0.0) * maxf(d, 0.0), p.z * TO_BODY.z)


static func to_board(p: Vector3) -> Vector3:
	var d := SHOULDER.y - p.y
	d = d / TO_BODY.y if d <= 0.0 else (sqrt(TO_BODY.y * TO_BODY.y + 4.0 * FALL * d) - TO_BODY.y) / (2.0 * FALL)
	return Vector3(p.x / TO_BODY.x, BOARD_SHOULDER.y - d, p.z / TO_BODY.z)


static var probe := Callable()      # tools/rig/arm_ways_bake.gd and its test only: what each arm with a hand on something was solved from

## side: -1 right arm, +1 left arm. spec: see the header.
## Returns {upper_arm_X, lower_arm_X, hand_X: Vector3 degrees, shoulder_X: Vector3 voxels} for X = _r / _l,
## plus "reach": voxels the target lies past the arm after protraction (0 = reached) and "canon": the full
## target form of the spec ({fist, fwd, up, pole, out}).
static func arm(side: int, spec: Dictionary, max_protract := MAX_PROTRACT) -> Dictionary:
	var sfx := "_r" if side < 0 else "_l"
	var roll: Vector3 = spec.get("shoulder", Vector3.ZERO)
	var s0 := Vector3(SHOULDER.x * float(side), SHOULDER.y, SHOULDER.z) + roll
	var wrist: Vector3
	var hand := Basis.IDENTITY
	var has_hand := spec.has("fist")
	# The thrust grip (the lead, 12-17; weapons 12-18): a key flagged grip = "thrust" lays the handle further across the
	# palm, so the hand turns by VoxelGear.unslant(w) with the weight the animator carries (`thrust` in the arm spec).
	var us := VoxelGear.unslant(float(spec.get("thrust", 0.0)))
	if has_hand:
		var z := (spec.fwd as Vector3).normalized()
		# (a cut knows its hand's and its elbow's way beforehand, ArmWays: looked for anew each tick they changed sides in one)
		var up: Vector3 = spec.get("way_up", spec.get("up", Vector3.UP))
		var y := up - z * up.dot(z)
		if y.length_squared() < 1e-6:
			y = Vector3.UP - z * Vector3.UP.dot(z) if absf(z.y) < 0.95 else Vector3.BACK - z * Vector3.BACK.dot(z)
		y = y.normalized()
		hand = Basis(y.cross(z), y, z) * us          # the weapon lies slanted in the palm: the hand turns, it does not
		wrist = to_body(spec.fist) + hand.y * FIST
	else:
		wrist = to_body(spec.wrist)
	var to := wrist - s0
	var total := UPPER + LOWER
	var shift := Vector3.ZERO
	var excess := to.length() - total * 0.985
	if excess > 0.0:
		shift = to.normalized() * minf(excess, max_protract)
	var sh := s0 + shift
	to = wrist - sh
	var miss := maxf(0.0, to.length() - total)
	var d := clampf(to.length(), NEAREST, total - 0.001)
	var a := acos(clampf((UPPER * UPPER + d * d - LOWER * LOWER) / (2.0 * UPPER * d), -1.0, 1.0))
	var dir := to.normalized()
	var pole: Vector3 = spec.get("pole", Vector3(0.6 * float(side), -0.6, -0.5))
	var side_axis := dir.cross(pole)
	if side_axis.length_squared() < 1e-5:
		side_axis = dir.cross(Vector3(float(side), 0, 0))
	side_axis = side_axis.normalized()
	if has_hand:
		# A weapon that only hangs from loose fingers (`loose` 0..1) does not swing the elbow out for the wrist's sake.
		var free: float = spec.get("loose", 0.0)
		var way: Vector3 = spec.get("way_elbow", Vector3.ZERO)
		var held := dir.cross(way)
		held = held.normalized() if held.length_squared() > 1e-4 else _wrist_pole(dir, side_axis, hand, a, d, sh, wrist)
		if probe.is_valid():
			probe.call(side, spec, dir, side_axis, held, hand, a, d, sh, wrist)
		side_axis = held if free <= 0.0 else held.rotated(dir, held.signed_angle_to(side_axis, dir) * free)
	var upper_dir := dir.rotated(side_axis, a)
	var elbow := sh + upper_dir * UPPER
	var lower_dir := (sh + dir * d - elbow).normalized()
	var ub := _hang(upper_dir, side_axis)
	var fb: Basis
	if has_hand:
		fb = _hang(lower_dir, hand.x if spec.has("way_up") else spec.get("out", hand.x))   # by default the forearm twists with the hand
	else:
		fb = _hang(lower_dir, spec.get("out", side_axis))
		hand = fb
		if spec.has("cock"):
			# Round fifteen (the lead: the ward's palm out, fingers up): a free hand may bend back at the wrist, toward the
			# back of the hand (`out`), by this many degrees; the forearm cannot stand upright before the belly.
			hand = fb.rotated(fb.z, deg_to_rad(float(spec["cock"])))
	var out := {}
	out[StringName("upper_arm" + sfx)] = _deg(ub.get_euler())
	out[StringName("lower_arm" + sfx)] = _deg((ub.inverse() * fb).get_euler())
	out[StringName("hand" + sfx)] = _deg((fb.inverse() * hand).get_euler())
	out[StringName("shoulder" + sfx)] = roll + shift
	out["reach"] = miss
	var gear := hand * us.inverse()
	out["canon"] = {fist = to_board(wrist - hand.y * FIST), fwd = gear.z, up = gear.y, pole = pole, out = fb.x, shoulder = roll, loose = spec.get("loose", 0.0)}
	return out


## A whole spec in the form mix() needs: body keys as given, arms as full targets.
static func canon(spec: Dictionary) -> Dictionary:
	var c := {}
	for k in spec:
		if k == "r" or k == "l":
			c[k] = arm(-1 if k == "r" else 1, spec[k]).canon
		else:
			c[k] = spec[k]
	return c


## Blend of two canon() specs. Body keys missing on one side count as zero; an arm missing on one side is
## taken from the other (that arm is not this pose's business).
static func mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	if t <= 0.0:
		return a
	var out := {}
	for k: String in BODY_KEYS:
		if a.has(k) or b.has(k):
			out[k] = (a.get(k, Vector3.ZERO) as Vector3).lerp(b.get(k, Vector3.ZERO), t)
	for k: String in ["r", "l"]:
		if a.has(k) and b.has(k):
			var x: Dictionary = a[k]
			var y: Dictionary = b[k]
			out[k] = {fist = (x.fist as Vector3).lerp(y.fist, t), fwd = _dir_lerp(x.fwd, y.fwd, t), up = _dir_lerp(x.up, y.up, t),
				pole = (x.pole as Vector3).lerp(y.pole, t), out = _dir_lerp(x.out, y.out, t),
				shoulder = (x.shoulder as Vector3).lerp(y.shoulder, t), loose = lerpf(x.get("loose", 0.0), y.get("loose", 0.0), t)}
		elif a.has(k) and t < 1.0:
			# Only the first has this arm (a relaxed carry's free hand): it holds until the second is wholly in,
			# then the arm is left to the layer below, as the second pose leaves it.
			out[k] = a[k]
		elif b.has(k):
			out[k] = b[k]
	if a.has("slide_l") or b.has("slide_l"):
		out["slide_l"] = lerpf(float(a.get("slide_l", 0.0)), float(b.get("slide_l", 0.0)), t)
	if a.has("gear_ik") or b.has("gear_ik"):
		out["gear_ik"] = (a.get("gear_ik", Vector3.ZERO) as Vector3).lerp(b.get("gear_ik", Vector3.ZERO), t)
	return out


## A whole upper-body pose from a spec: {r: arm spec, l: arm spec, torso: deg, head: deg, hips: deg,
## hips_offset: vox, gear_ik: Vector3}. Arms left out are left out of the pose (they keep what the layer
## below gave them).
static func pose(spec: Dictionary) -> Dictionary:
	var p := {}
	for k: String in BODY_KEYS:
		if spec.has(k):
			p[StringName(k)] = spec[k]
	if spec.has("gear_ik"):
		p[&"gear_ik"] = spec.gear_ik
	for pair: Array in [["r", -1], ["l", 1]]:
		if spec.has(pair[0]):
			var a := arm(pair[1], spec[pair[0]])
			a.erase("reach")
			a.erase("canon")
			p.merge(a)
	return p


## Worst reach miss of a spec's arms (voxels): 0 when both targets are reachable.
static func reach_miss(spec: Dictionary) -> float:
	var worst := 0.0
	for pair: Array in [["r", -1], ["l", 1]]:
		if spec.has(pair[0]):
			worst = maxf(worst, float(arm(pair[1], spec[pair[0]]).reach))
	return worst


## Each key's Euler angles moved by whole turns to the values nearest the previous pose's, so a short
## cross-fade between two solved poses never spins a limb the long way round.
static func unwrap(prev: Dictionary, next: Dictionary) -> Dictionary:
	var out := next.duplicate()
	for b in next:
		if b == &"hips_offset" or b == &"gear_ik" or b == &"feet" or String(b).begins_with("shoulder"):
			continue
		var v: Vector3 = next[b]
		var p: Vector3 = prev.get(b, Vector3.ZERO)
		out[b] = Vector3(_near(v.x, p.x), _near(v.y, p.y), _near(v.z, p.z))
	return out


## The elbow lies on a circle about the shoulder-wrist line; where on it decides how the wrist bends. The bend is
## measured in the hand's own frame: folding (toward the palm or the back of the hand, about the handle's axis) and
## sideways (toward the thumb or the little finger, which a wrist does far less). Returns the side axis for the place on
## the circle nearest the authored one at which both are within WRIST_FOLD and WRIST_SIDE, or the place with the least
## excess if none is (then the pose itself asks for a wrist no arm has: redraw it).
static func _wrist_pole(dir: Vector3, side_axis: Vector3, hand: Basis, a: float, d: float, sh: Vector3, wrist: Vector3) -> Vector3:
	var radial := side_axis.cross(dir).normalized()      # where the authored elbow leaves the line
	var reach_out := UPPER * sin(a)
	if reach_out < 1e-4:
		return side_axis
	var along := UPPER * cos(a) - d                       # the elbow's place along the line, from the wrist
	var ortho := dir.cross(radial)
	if wrist_excess(hand, (dir * along + radial * reach_out) / LOWER) <= 0.0:
		return side_axis
	# The elbow may not be swung into the chest to save the wrist (test_arm_clear): a place is allowed only if the arm
	# lies no deeper in the torso than at the authored place, or than the gate's line limit.
	var room := maxf(_arm_depth(sh, wrist, wrist + (dir * along + radial * reach_out)), ARM_DEPTH)
	var lat := absf((wrist + dir * along + radial * reach_out).x) - ELBOW_IN   # the elbow may come no nearer the midline
	var face := _before_face(wrist + dir * along + radial * reach_out, wrist)      # nor the forearm further before the face
	var best_phi := 0.0
	var best_cost := INF
	var best_i := 72
	var allowed := false
	var allowed_phi := 0.0
	# From the authored place outward, to this side and that, so the first place without excess is the nearest one. And where the arm
	# would lie is asked only while the wrist alone does not cost more than the best place so far: a swing asks this up to fifty
	# times a tick, and the arm's depth and the face were the most of what a blow cost (test_brawl_cost: the same place, bit for bit).
	for n in 72:
		var i := 36 - ((n + 1) >> 1) if n & 1 else 36 + (n >> 1)
		if n == 71:
			i = 0
		var phi := (float(i) - 36.0) * PI / 36.0
		var off := (radial * cos(phi) + ortho * sin(phi)) * reach_out
		var f := (dir * along + off) / LOWER
		var c := wrist_excess(hand, f)
		if c > best_cost:
			continue
		var deep := maxf(0.0, _arm_depth(sh, wrist, wrist + dir * along + off) - room) + _medial(wrist + dir * along + off, lat) \
				+ maxf(0.0, _before_face(wrist + dir * along + off, wrist) - face)
		c += deep
		if c <= 0.0:
			allowed = true
			allowed_phi = phi
			break
		if c < best_cost or c == best_cost and i < best_i:
			best_cost = c
			best_phi = phi
			best_i = i
	var phi := best_phi
	if allowed:
		# Back toward the authored place as far as the limits let it go (bisection on the step to the next sample).
		var lo := allowed_phi
		var hi := allowed_phi - signf(allowed_phi) * PI / 36.0
		for k in 6:
			var mid := (lo + hi) * 0.5
			var om := (radial * cos(mid) + ortho * sin(mid)) * reach_out
			var fm := (dir * along + om) / LOWER
			if wrist_excess(hand, fm) <= 0.0 and _arm_depth(sh, wrist, wrist + dir * along + om) <= room and _medial(wrist + dir * along + om, lat) <= 0.0 \
					and _before_face(wrist + dir * along + om, wrist) <= face:
				lo = mid
			else:
				hi = mid
		phi = lo
	var best := radial * cos(phi) + ortho * sin(phi)
	return dir.cross(best).normalized()


## How far an elbow has come in toward the midline past `lat` (voxels): only beside or behind the chest (an elbow out
## before the chest may cross it; one beside the ribs drawn inward puts the upper arm through them, test_arm_clear).
static func _medial(elbow: Vector3, lat: float) -> float:
	if elbow.z > TORSO_BOX.end.z or elbow.y > TORSO_BOX.end.y:
		return 0.0
	return maxf(0.0, lat - absf(elbow.x))


## How far the forearm (elbow -> wrist, body space) lies in the space before the face (voxels; test_windup_pose_face:
## swinging an elbow out of the chest must not lift the forearm across the face instead).
const FACE_BOX := AABB(Vector3(-2.6, 5.6, 0.0), Vector3(5.2, 6.0, 9.0))
static func _before_face(elbow: Vector3, wrist: Vector3) -> float:
	var worst := 0.0
	for k in 6:
		var q := elbow.lerp(wrist, float(k) / 5.0) - FACE_BOX.get_center()
		var h := FACE_BOX.size * 0.5
		var dx := h.x - absf(q.x)
		var dy := h.y - absf(q.y)
		var dz := h.z - absf(q.z)
		if dx > 0.0 and dy > 0.0 and dz > 0.0:
			worst = maxf(worst, minf(dx, minf(dy, dz)))
	return worst


## How deep the arm (shoulder -> elbow -> wrist, body space) lies inside the torso's box, past the joint (voxels).
static func _arm_depth(sh: Vector3, wrist: Vector3, elbow: Vector3) -> float:
	var worst := 0.0
	for k in 7:
		var t := float(k) / 6.0
		var p := sh.lerp(elbow, t) if k < 4 else elbow.lerp(wrist, (t - 0.5) * 2.0)
		if p.distance_to(sh) < 2.5:
			continue
		var q := p - TORSO_BOX.get_center()
		var h := TORSO_BOX.size * 0.5
		var dx := h.x - absf(q.x)
		var dy := h.y - absf(q.y)
		var dz := h.z - absf(q.z)
		if dx > 0.0 and dy > 0.0 and dz > 0.0:
			worst = maxf(worst, minf(dx, minf(dy, dz)))
	return worst


## How far a wrist is past its limits: the forearm `f` (unit, from the wrist toward the elbow) against the hand's
## frame (y: the way the forearm should leave the wrist, z: along the handle, toward the thumb's side, x: the palm's
## normal). <= 0: within both limits.
static func wrist_excess(hand: Basis, f: Vector3) -> float:
	var fy := f.dot(hand.y)
	var fold := rad_to_deg(atan2(absf(f.dot(hand.x)), fy))
	var side := rad_to_deg(atan2(absf(f.dot(hand.z)), fy))
	return maxf(fold / WRIST_FOLD, side / WRIST_SIDE) - 1.0


static func _dir_lerp(a: Vector3, b: Vector3, t: float) -> Vector3:
	var an := a.normalized()
	var bn := b.normalized()
	var d := an.dot(bn)
	if d > 0.9995:
		return bn
	if d < -0.9995:
		# Opposite: turn about any axis square to both.
		var ax := an.cross(Vector3.UP)
		if ax.length_squared() < 1e-4:
			ax = an.cross(Vector3.RIGHT)
		return an.rotated(ax.normalized(), PI * t)
	return an.slerp(bn, t)


static func _near(a: float, ref: float) -> float:
	return a + roundf((ref - a) / 360.0) * 360.0


## An arm on its way from one pose to another (degrees, as `arm` gives them), `w` of it done: the fist goes along a curve by
## `via` (voxels before the trunk; none: straight, but a little before him) and the elbow follows. Three joints blended each for itself take the hand through him.
static func travel(side: int, from: Dictionary, to: Dictionary, via: Vector3, w: float) -> Dictionary:
	if w <= 0.0 or w >= 1.0:
		return from if w <= 0.0 else to
	var sfx := "_r" if side < 0 else "_l"
	var keys: Array[StringName] = [StringName("upper_arm" + sfx), StringName("lower_arm" + sfx), StringName("hand" + sfx)]
	var rolls := StringName("shoulder" + sfx)
	var roll := (from.get(rolls, Vector3.ZERO) as Vector3).lerp(to.get(rolls, Vector3.ZERO), w)
	var sh := Vector3(SHOULDER.x * float(side), SHOULDER.y, SHOULDER.z)
	var at: Array[Dictionary] = []
	for pose: Dictionary in [from, to]:
		var u := _of_deg(pose.get(keys[0], Vector3.ZERO))
		var f := u * _of_deg(pose.get(keys[1], Vector3.ZERO))
		var el := sh + (pose.get(rolls, Vector3.ZERO) as Vector3) - u.y * UPPER
		at.append({elbow = el, wrist = el - f.y * LOWER, hand = (f * _of_deg(pose.get(keys[2], Vector3.ZERO))).get_rotation_quaternion()})
	if not via.is_finite():
		via = (at[0].wrist as Vector3).lerp(at[1].wrist, 0.5) + Vector3(0.0, 0.0, 2.5)
	var wrist := (at[0].wrist as Vector3).lerp(via, w).lerp(via.lerp(at[1].wrist, w), w)
	sh += roll
	var to_wrist := wrist - sh
	var d := clampf(to_wrist.length(), NEAREST, UPPER + LOWER - 0.001)
	var dir := to_wrist.normalized()
	var pole := (at[0].elbow as Vector3).lerp(at[1].elbow, w) - sh
	var axis := dir.cross(pole)
	axis = dir.cross(Vector3(float(side), -0.5, -0.5)).normalized() if axis.length_squared() < 1e-4 else axis.normalized()
	var upper := dir.rotated(axis, acos(clampf((UPPER * UPPER + d * d - LOWER * LOWER) / (2.0 * UPPER * d), -1.0, 1.0)))
	var hand := Basis((at[0].hand as Quaternion).slerp(at[1].hand, w))
	var ub := _hang(upper, axis)
	var fb := _hang((dir * d - upper * UPPER).normalized(), hand.x)
	var out := {rolls: roll}
	var near := smoothstep(0.0, 0.3, w)      # it leaves the one as its joints are turned; the other end is solved as this is
	for i in 3:
		var turned: Basis = [ub, ub.inverse() * fb, fb.inverse() * hand][i]
		out[keys[i]] = _deg(_of_deg(from.get(keys[i], Vector3.ZERO)).slerp(turned.orthonormalized(), near).get_euler())
	return out


static func _of_deg(v: Vector3) -> Basis:
	return Basis.from_euler(v * (PI / 180.0))


## A bone hangs along its local -y: a basis whose -y is `down` and whose +x is as near `side` as it can be.
static func _hang(down: Vector3, side: Vector3) -> Basis:
	var y := -down.normalized()
	var x := side - y * side.dot(y)
	if x.length_squared() < 1e-6:
		x = Vector3.RIGHT - y * Vector3.RIGHT.dot(y)
		if x.length_squared() < 1e-6:
			x = Vector3.BACK - y * Vector3.BACK.dot(y)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


static func _deg(r: Vector3) -> Vector3:
	return Vector3(rad_to_deg(r.x), rad_to_deg(r.y), rad_to_deg(r.z))
