class_name SeatedArms
extends RefCounted
## Where the hands of somebody who sits are: loose on the table's edge when there is one before him within reach, else on his thighs.
## (The pose "sit" by itself holds both arms out in the air past the knees.) Lengths in body voxels, a sitter's frame: from his place on
## the seat, x to his left, y up, z the way he looks.

const TRUNK := Vector3(0.0, 10.2, -2.0)       # the trunk's joint as he sits (rig_style_defaults "sit", BenchSeat.SEAT_VOX)
const LEAN := 21.0                            # degrees: he leans to the table, or his arms are too short for it
const HAND_X := 3.5                           # beside the plate before him, not on it (TableSets: half_m dish)
const OVER := 0.36                            # the middle of a hand over what it lies on: half a palm, and the fingers' bend
const PAST := 0.6                             # ... and past the table's edge
const NEAR := Vector4(6.5, 3.0, 3.0, 10.0)   # who sits nearer than x voxels, y more of it: hands so much (z) further on the board, and he leans so many degrees less (w): his forearms lie in front of him and his wrists are straight
const EDGE := Vector2(3.5, 9.0)               # an edge nearer than this is in his lap, one further off is out of his reach
const TOP := Vector2(9.0, 14.6)               # how high over his place a table is
const HIP := Vector3(1.48, 7.6, -2.0)         # where the thigh begins
const THIGH := Vector3(0.75, 1.85, 4.0)        # a hand on the thigh: outward from its middle line, over it, along it from the hip
const BY_HILT := Vector3(-1.0, 2.0, 4.5)      # ... in his lap, inside a hilt at that hip, which would lift the arm off again (VoxelRig._arm_off_hilt)
const RAISED := Vector3(3.9, 1.3, -2.7)       # on the way to a table: before its edge, over its top; from there over the edge, not through the board
const SHOULDERS := 7.35                       # voxels from the thigh's joint up to the shoulder's, on a middling man
const ELBOWS_BACK := 20.0
const LOOKS_S := 11.0
const POINTS := Vector3(-0.24, 0.0, 0.97)     # where the fingers of a hand that lies on the table point: ahead and a little in, as the forearm comes

static var planted := false                   # a planted fault (test_seated_arms): the arms stay out in the air


## Puts the arms of `pose` (radians) there; `k` (0 .. 1): how far they are on their way. `edge`: (the table's top, its near edge), or INF for
## none. `sides`: the arms that have nothing to hold; `hilts`: the sides on which something hangs at his hip. `risen`: he gets up, and
## his hips are so far from where he sat (body voxels): his hands stay on the board and push him off it, and go down to his sides from there.
## `higher`: his shoulders are so much higher over the seat than a middling man's (shoulders_of).
static func lay(pose: Dictionary, edge: Vector2, k: float, t: float, sides: Array = ["r", "l"], hilts: Array = [], risen := Vector3.INF, higher := 0.0) -> void:
	if k <= 0.0 or planted:
		return
	var by_table := edge.is_finite() and edge.x >= TOP.x and edge.x <= TOP.y and edge.y >= EDGE.x and edge.y <= EDGE.y
	var w := smoothstep(0.0, 1.0, k)
	var torso: Vector3 = pose.get(&"torso", Vector3.ZERO)
	var near := clampf((NEAR.x - edge.y) / NEAR.y, 0.0, 1.0) if by_table else 0.0
	var past := PAST + NEAR.z * near
	if by_table:
		var leant := Vector3(deg_to_rad(LEAN - NEAR.w * near + sin(t * 1.5) * 0.5), torso.y, torso.z)      # (with his breath)
		pose[&"torso"] = torso.lerp(leant, w)
		pose[&"head"] = (pose.get(&"head", Vector3.ZERO) as Vector3) - Vector3(deg_to_rad(maxf(LEAN - NEAR.w * near - 8.0, 0.0)) * w, 0.0, 0.0)
		torso = leant if not risen.is_finite() else pose[&"torso"]
	var glance := sin(t * TAU / LOOKS_S) * maxf(0.0, sin(t * TAU / (LOOKS_S * 2.7)))      # a look aside now and then
	pose[&"head"] = (pose.get(&"head", Vector3.ZERO) as Vector3) + Vector3(0.0, deg_to_rad(16.0) * glance * w, 0.0)
	var up := Basis.from_euler(torso).inverse()                 # from the upright frame into the trunk's
	var rest := {}
	var raised := {}
	for s: String in sides:
		if by_table:
			var gone := Vector3(0.0, higher, 0.0) if not risen.is_finite() else Vector3(0.0, risen.y + higher, risen.z)
			raised[s] = _arm(s, Vector3(RAISED.x, edge.x + RAISED.y, edge.y + RAISED.z) - gone, Vector3(0.12, -0.2, -0.95), Vector3(1.0, -1.0, -0.6), up)
			rest[s] = _arm(s, Vector3(HAND_X, edge.x + OVER, edge.y + past) - gone, Vector3.INF, Vector3(1.0, -0.3, -0.1), up, POINTS - Vector3(0.0, 0.12 * maxf(gone.y - higher, 0.0), 0.0))
			continue
		rest[s] = _on_thigh(s, pose.get(StringName("upper_leg_" + s), Vector3(-PI / 2.0, 0.0, 0.0)), BY_HILT if hilts.has(s) else THIGH, up, hilts.has(s))
	if by_table:
		_towards(pose, RigPoseKit.pose(raised), smoothstep(0.0, 0.6, k))
		for s: String in sides:                                                          # (elbows back, as his trunk bends to the board)
			var arm := StringName("upper_arm_" + s)
			pose[arm] = (pose[arm] as Vector3) + Vector3(deg_to_rad(ELBOWS_BACK) * sin(PI * clampf(k / 0.6, 0.0, 1.0)), 0.0, 0.0)
		_towards(pose, RigPoseKit.pose(rest), smoothstep(0.5, 1.0, k))
	else:
		_towards(pose, RigPoseKit.pose(rest), w)
	if k > 0.5:
		var was: Vector3 = pose.get(&"flat_hands", Vector3.ZERO)
		pose[&"flat_hands"] = Vector3(1.0 if sides.has("r") else was.x, 1.0 if sides.has("l") else was.y, 0.0)


## How much higher over his seat this body carries its shoulders than the one these measures were taken on (body voxels): who is long in the
## leg is short in the trunk, and his hands went half a voxel into the board.
static func shoulders_of(rig: VoxelRig) -> float:
	var up := 0.0
	for b: StringName in [&"torso", &"upper_arm_r"]:
		up += (rig.rest[b] as Vector3).y
	return (up - (rig.rest[&"upper_leg_r"] as Vector3).y) / VoxelRig.S - SHOULDERS


static var _solved := {}


## A style's pose "sit" (degrees, shoulders in voxels) with both hands on the thighs, for everybody who sits; worked out once for each.
static func with_hands(sp: Dictionary) -> Dictionary:
	if planted or not sp.has(&"upper_leg_l"):
		return sp
	var id := [sp.get(&"torso", Vector3.ZERO), sp[&"upper_leg_l"], sp.get(&"upper_leg_r", Vector3.ZERO)]
	if not _solved.has(id):
		var spec := {}
		var up := Basis.from_euler((id[0] as Vector3) * (PI / 180.0)).inverse()
		for s: String in ["r", "l"]:
			spec[s] = _on_thigh(s, (id[1 if s == "l" else 2] as Vector3) * (PI / 180.0), THIGH, up, false)
		var arms := RigPoseKit.pose(spec)
		for b: StringName in arms.keys():
			if String(b).begins_with("shoulder_"):
				arms[b] = (arms[b] as Vector3).limit_length(ResidentPoses.SHOULDER_ROLL * 16.0)
			elif not (String(b).begins_with("upper_arm") or String(b).begins_with("lower_arm") or String(b).begins_with("hand")):
				arms.erase(b)
		_solved[id] = arms
	var out := sp.duplicate()
	out.merge(_solved[id], true)
	return out


static func _on_thigh(s: String, thigh: Vector3, on: Vector3, up: Basis, hilt: bool) -> Dictionary:
	var side := Vector3(1.0 if s == "l" else -1.0, 1.0, 1.0)
	var at := (HIP * side + Basis.from_euler(thigh) * Vector3(on.x * side.x, -on.z, on.y)) * side
	return _arm(s, at, Vector3.INF, Vector3(1.0, 0.4, 0.4) if hilt else Vector3(1.0, -0.35, -0.75), up, Vector3(-0.28, -0.45 if hilt else -0.14, 0.88))


## One arm for RigPoseKit: `at` the middle of the hand, `back` from it to its wrist, `pole` where the elbow points; for the left, mirrored for the right.
## `points` instead of `back`: the hand lies palm down, its fingers that way. (RigPoseKit's `fwd` and `up` are those of a handle, which
## lies slanted in the palm: asked for by them the hand itself stood askew on the wrist.)
static func _arm(s: String, at: Vector3, back: Vector3, pole: Vector3, up: Basis, points := Vector3.ZERO) -> Dictionary:
	var side := Vector3(1.0 if s == "l" else -1.0, 1.0, 1.0)
	if points != Vector3.ZERO:
		var y := -(points * side).normalized()
		var x := (Vector3.UP - y * y.y).normalized() * side.x      # (the back of the hand: the left's at its +x, the right's at -x)
		var gear := up * Basis(x, y, x.cross(y)) * VoxelGear.unslant(0.0).inverse()
		return {"fist": RigPoseKit.to_board(up * (at * side - TRUNK)), "fwd": gear.z, "up": gear.y, "pole": up * (pole * side)}
	return {"fist": RigPoseKit.to_board(up * (at * side - TRUNK)), "fwd": up * (Vector3(-0.95, 0.0, -0.3) * side),
		"up": up * (back * side).normalized(), "pole": up * (pole * side)}


static func _towards(pose: Dictionary, arms: Dictionary, k: float) -> void:
	for b: StringName in arms:
		var n := String(b)
		var was: Vector3 = pose.get(b, Vector3.ZERO)
		if n.begins_with("shoulder_"):
			pose[b] = was.lerp(((arms[b] as Vector3) / 16.0).limit_length(ResidentPoses.SHOULDER_ROLL), k)
		elif n.begins_with("upper_arm") or n.begins_with("lower_arm") or n.begins_with("hand"):
			var want: Vector3 = (arms[b] as Vector3) * (PI / 180.0)
			pose[b] = Quaternion.from_euler(was).slerp(Quaternion.from_euler(want), k).get_euler()


## (top, near edge) of the table before a place on a seat, both from `at` (the sitter's own origin); INF where there is none.
static func edge_before(space: PhysicsDirectSpaceState3D, at: Vector3, yaw: float, but: Array[RID]) -> Vector2:
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var left := Vector3(fwd.z, 0.0, -fwd.x)
	var out := Vector2(INF, INF)
	for x: float in [-0.19, 0.19]:                     # under both hands
		var got := Vector2(INF, INF)
		for i in range(10, 29):
			var p := at + left * x + fwd * (i * 0.02)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.0, 0.0), p + Vector3(0.0, TOP.x / 16.0, 0.0), 1, but))
			if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.7:
				got = Vector2(((hit["position"] as Vector3).y - at.y) * 16.0, i * 0.32 - 0.16)
				break
		if not got.is_finite():
			return got
		out = got if not out.is_finite() else Vector2(maxf(out.x, got.x), maxf(out.y, got.y))
	return out
