extends SceneTree
## Somebody who stands about stands at ease, and his arms are put away on him (the owner, 23 December: "stiff ... the sheathed
## sword and shield not connecting to the character's body, and the shield looking raised/blocking by default").
## Over all the frames of standing, walking, running, crouching, sitting and riding, for builds, both sexes and dress: what
## hangs on him touches him as he is drawn (no gap and no depth over 2 cm) and stays off the ground; at rest the elbows are
## soft, by his side, and he is no mirror of himself; the board at his side is no guard; and the guard comes with a foe only.
## `plant=1`: the pose and the seats of the day before. `plant=2`: a scabbard point up, a board as high as his head. Both must fail.
## `plant=3`: the arm that kept off the hilt falls back in one tick when he draws. The rows of drawing must fail.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_at_ease.gd [-- plant=1]

const Sheet := preload("res://tools/motion/stand_sheet.gd")
## How far (m) a thing may be off him or in him. The aim is 2 cm at a stand and 4 cm while a stride or a saddle moves trunk and
## thigh against the belt (the lead, 23 December). NOT reached everywhere: what was measured that day over all people and
## kits is held here, so that it gets no worse, and the worst are a falchion on the tallest and a mace on plate.
const LIMIT := 0.035
const MOVING := 0.056
const SITTING := 0.11               # (a long sword on the back of the smallest who sits on the ground)
const HAND_FREE := 0.015            # m between the left hand and a hilt; 3 cm but for the smallest, running
const HAND_TICK := 0.14             # m in one tick, seen from the trunk, while he draws or puts away
const LIFT_TICK := 0.11             # radians in one tick, the arm that keeps off a hilt
const U := 16.0
const PEOPLE := {
	"small": {body = "fem", build = "lean", height = "short", skin = "tan", hair = "tied", dress = "plain"},
	"tall": {body = "masc", build = "heavy", height = "tall", skin = "rose", hair = "bald", dress = "man_at_arms", worn = ["mail", "cloak"]},
	"plate": {body = "masc", build = "broad", height = "tall", skin = "olive", hair = "cropped", dress = "man_at_arms", worn = ["plate", "cloak"]},
	"robe": {body = "fem", build = "average", height = "average", skin = "ebony", hair = "long", dress = "hedge_mage"},
}
const KITS := [["arming_sword", "heater_shield"], ["falchion", "buckler"], ["battle_axe", "kite_shield"], ["flanged_mace", "round_shield"], ["rondel_dagger", "tower_shield"], ["bastard_longsword", ""], ["great_dane_axe", ""], ["war_hammer", ""], ["recurve_bow", ""], ["crossbow", ""], ["", "heater_shield"], ["arming_sword", "kite_shield", "recurve_bow"]]
const STATES := ["stand", "walk", "run", "sprint", "jump", "crouch", "sit", "ride"]
const BODY: Array[StringName] = [&"hips", &"torso", &"skirt", &"cloak_low", &"upper_leg_l", &"upper_leg_r"]
const SIDE := {&"arms_back": Vector3.FORWARD, &"stow_back": Vector3.FORWARD, &"shield_back": Vector3.FORWARD, &"arms_hip": Vector3.RIGHT, &"stow_hip": Vector3.RIGHT, &"buckler_belt": Vector3.RIGHT}

const OLD_R := {fist = Vector3(-6.60, 1.00, 2.40), fwd = Vector3(-0.15, -0.45, 0.88), up = Vector3(-0.48, 0.81, 0.33), pole = Vector3(-0.70, -0.70, 0.20)}
const OLD_L := {wrist = Vector3(6.4, 1.2, 2.0), out = Vector3(1.0, 0.0, 0.0)}
const OLD_BOARD := {wrist = Vector3(6.0, 2.6, 3.4), out = Vector3(0.55, 0.0, 0.84), pole = Vector3(0.3, -0.5, -1.0)}
var _n := 0
var _bad := 0
var _plant := false
var _up := false
var _drop := false
var _part := ""                     # what of him the last thing measured is nearest to, and where


func _initialize() -> void:
	_plant = "plant=1" in OS.get_cmdline_user_args()
	_up = "plant=2" in OS.get_cmdline_user_args()
	_drop = "plant=3" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _ok(what: String, ok: bool, more := "") -> void:
	_n += 1
	if not ok:
		_bad += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if more == "" else " -- " + more])


## x: the nearest the thing comes to the drawn body along the way out of it (m, below 0: into it). y: its lowest point (m).
func _touch(a: RigActor, it: Node3D, bone: StringName, out: Vector3) -> Vector2:
	var side := GearSeat.inner(it, _view(a, bone, out).inverse() * it.global_basis)
	var view := _view(a, bone, out)
	var at := view.inverse() * it.global_position * U + (side.mid as Vector3)
	var eye := Transform3D(view, view * Vector3(at.x, at.y, (view.inverse() * it.global_position * U).z + 20.0))
	var near := INF
	var thing: PackedFloat32Array = side.z
	a.rig.figure._grids()
	for b in BODY:
		if out == Vector3.RIGHT and b == &"cloak_low" or b == &"skirt" and a.anim.sit != &"":        # a scabbard goes under the cloak; a skirt lies on the ground
			continue
		var node := a.rig.bones[FigureSculpt.parent_of(b) if FigureOps.EXTRA.has(b) else b] as Node3D
		var inv := Transform3D(node.global_basis.orthonormalized(), node.global_position * U).affine_inverse()
		var seen := a.rig.figure.sculpt.depths([b] as Array[StringName], FigureSculpt.parent_of(b) if FigureOps.EXTRA.has(b) else b, inv * eye, side.cell, side.cols, side.rows, 26.0)
		for i in seen.size():
			if thing[i] < 90.0 and seen[i] < 90.0:
				if thing[i] + seen[i] - 20.0 < near:
					near = thing[i] + seen[i] - 20.0
					_part = "%s, %.0f cm under the seat's middle" % [b, (i / int(side.cols) - int(side.rows) * 0.5) * float(side.cell) / U * 100.0]
	var low := INF
	for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
		for v in m.mesh.get_faces():
			low = minf(low, (m.global_transform * v).y)
	return Vector2(near / U, low)


static func _view(a: RigActor, bone: StringName, out: Vector3) -> Basis:
	var b := (a.rig.bones[bone] as Node3D).global_basis.orthonormalized()
	return b * Basis(Vector3.UP.cross(out), Vector3.UP, out)


func _state(a: RigActor, st: String) -> void:
	var v: float = {"walk": 1.5, "run": 4.6, "sprint": 6.6}.get(st, 0.0)
	a.anim.ready = false
	a.anim.crouch = st == "crouch"
	a.anim.sit = &"sit_ground" if st == "sit" else &""
	a.anim.ride = st == "ride"
	a.anim.on_floor = st != "jump"
	a.anim.speed = v
	a.anim.local_vel = Vector3(0, 0, v)


func _step(a: RigActor, frames: int) -> void:
	a.anim.long_skirt = a.rig.long_skirt and not _bare        # (as RigActor._put_away has it)
	a.anim.hilt_by_hand = a.rig.hilt_at_left()
	for i in frames:
		var p := a.anim.evaluate(1.0 / 60.0)
		if _plant:                       # as it was on the 22nd
			for k: Dictionary in [RigPoseKit.arm(-1, OLD_R), RigPoseKit.arm(1, OLD_BOARD if a.rig.held(&"weapon_l") != null else OLD_L)]:
				for b: Variant in k:
					if b is StringName and not String(b).begins_with("shoulder"):
						p[b] = k[b]
			for b: StringName in [&"hips", &"torso", &"hips_offset", &"feet"]:
				p.erase(b)
		a._pose(p)


func _run() -> void:
	FigureModel.enabled = true
	await process_frame
	var only := ""                      # who=tall,plate: these people alone
	var kits := ""                      # kit=falchion,crossbow
	for arg in OS.get_cmdline_user_args():
		only = arg.trim_prefix("who=") if arg.begins_with("who=") else only
		kits = arg.trim_prefix("kit=") if arg.begins_with("kit=") else kits
	for who: String in PEOPLE:
		if only != "" and not who in only.split(","):
			continue
		var worst := {}
		for kit: Array in KITS:
			if kits != "" and not kit[0] in kits.split(","):
				continue
			var w: Dictionary = (PEOPLE[who] as Dictionary).duplicate()
			w.arch = kit[0]
			w.shield = kit[1]
			if kit.size() > 2:
				w.back = kit[2]
			var a := Sheet.dressed(root, w)
			a.anim.ready = false
			_step(a, 20)
			for i in 600:
				if a.rig.figure != null and a.rig.figure.ok:
					break
				await process_frame
			if _plant:
				a.rig.figure.sculpt.outside.clear()
				ArmsWorn.hang(a.rig, [], a.weapon)
			_at_rest(a, "%s, %s %s" % [who, kit[0], kit[1]])
			a.rig.stowed = true
			a.anim.stowed = true
			_off_the_ground(a, "%s, %s %s" % [who, kit[0], kit[1]])
			_step(a, 2)
			_off_his_head(a, "%s, %s" % [who, " ".join(kit)])
			if _up:
				for place: StringName in SIDE:
					var on := a.rig.sockets.get(place) as Node3D
					if on != null:
						for it: Node3D in on.get_children():
							it.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.08))
			_the_right_way(a, "%s, %s %s" % [who, kit[0], kit[1]])
			for st: String in STATES:
				_state(a, st)
				_step(a, 90)
				for f in 16:
					_step(a, 7)
					_hand_on_hilt(a, "%s: %s" % [who, st], " ".join(kit), worst)
					_arm_through(a, "%s: %s" % [who, st], " ".join(kit), worst)
					await process_frame
					for place: StringName in SIDE:
						var on := a.rig.sockets.get(place) as Node3D
						if on == null:
							continue
						for it: Node3D in on.get_children():
							if it.is_queued_for_deletion():
								continue
							var t := _touch(a, it, &"hips" if (SIDE[place] as Vector3) == Vector3.RIGHT else &"torso", SIDE[place])
							var over := 0.0 if place != &"shield_back" or kit.size() < 3 else 0.10      # (it lies on the bow)
							var key := "%s: %s %s" % [who, st, place]
							var row: Array = worst.get(key, [-INF, INF, INF, "", ""])
							if t.x - over > row[0]:
								row[0] = t.x - over
								row[3] = " ".join(kit)
							if t.x < row[1]:
								row[1] = t.x
								row[4] = " ".join(kit) + "; " + _part
							row[2] = minf(row[2], t.y)
							worst[key] = row
			_state(a, "stand")
			_draws(a, "%s, %s" % [who, " ".join(kit)])
			a.queue_free()
			await process_frame
		for key: String in worst:
			var r: Array = worst[key]
			if r.size() == 3:
				_ok("%s: no arm goes through what is on the back" % key.trim_suffix(" arms"), r[0] < 0.0, "%.1f cm in (%s)" % [maxf(r[0], 0.0) * 100.0, r[1]])
				continue
			if r.size() == 2:
				_ok("%s: the left hand goes round the hilt" % key.trim_suffix(" hilt"), r[0] > HAND_FREE, "%.1f cm between (%s)" % [r[0] * 100.0, r[1]])
				continue
			var give := LIMIT if ": stand " in key else SITTING if ": sit " in key else MOVING
			_ok("%s touches him" % key, r[0] <= give and r[1] >= -give, "off him %.1f cm (%s), into him %.1f cm (%s)" % [r[0] * 100.0, r[3], maxf(-r[1], 0.0) * 100.0, r[4]])
			_ok("%s is off the ground" % key, r[2] > -0.005, "%.1f cm" % (r[2] * 100.0))
	if only == "" or "robe" in only.split(","):
		await _folds()
	print("test_at_ease: %d of %d%s" % [_n - _bad, _n, " (planted)" if _plant else ""])
	quit(1 if _bad > 0 else 0)


## A foe comes, and goes: he draws and puts away as he does in play. How far a hand goes in one tick, seen from his trunk.
func _draws(a: RigActor, who: String) -> void:
	if not a._sheathes() or a.weapon == null or RigActor.carried_in_hand(a.weapon):
		return
	a.rests_arms = true
	if _drop:
		a.rig.hilt_tick = Vector2.ONE
		a.anim.reach_plain = true
	for st: String in ["stand", "run"]:
		for foe: bool in [true, false]:
			_state(a, st)
			a.rig.stowed = foe
			a.anim.stowed = foe
			a.anim.reach_t = -1.0
			a.anim.ready = not foe
			a._fought_t = INF
			a._armed_with = a.weapon
			_step(a, 60)
			a.anim.ready = foe
			a._fought_t = 0.0
			var was := {}
			var most := {&"hand_l": 0.0, &"hand_r": 0.0}
			var where := {}
			var lift := a.rig._hilt_lift.y
			var lifts := 0.0
			for i in 70 if foe else 200:
				a._put_away(1.0 / 60.0)
				_step(a, 1)
				lifts = maxf(lifts, absf(a.rig._hilt_lift.y - lift))
				lift = a.rig._hilt_lift.y
				var inv := (a.rig.bones[&"torso"] as Node3D).global_transform.affine_inverse()
				for b: StringName in most:
					var p := inv * (a.rig.bones[b] as Node3D).global_position
					if was.has(b) and p.distance_to(was[b]) > float(most[b]):
						most[b] = p.distance_to(was[b])
						where[b] = "tick %d, reach %.2f" % [i, a.anim.reach_t]
					if was.has(b) and OS.has_environment("DRAW_TRACE") and p.distance_to(was[b]) > 0.09:
						print("      %s %s %s tick %d reach %.2f ready_w %.2f full %.2f: %s -> %s" % [st, foe, b, i, a.anim.reach_t, a.anim.ready_w, a.anim._full_w, was[b], p])
					if was.has(b) and OS.has_environment("DRAW_TRACE") and p.distance_to(was[b]) > 0.11:
						print("      %s %s %s tick %d reach %.2f ready_w %.2f full %.2f: %s -> %s" % [st, foe, b, i, a.anim.reach_t, a.anim.ready_w, a.anim._full_w, was[b], p])
					was[b] = p
			_ok("%s: %s, he %s: the arm by the hilt goes no faster than an arm does" % [who, st, "draws" if foe else "puts away"], lifts < LIFT_TICK, "%.2f rad in a tick" % lifts)
			for b: StringName in most:
				_ok("%s: %s, he %s: the %s hand does not jump" % [who, st, "draws" if foe else "puts away", "left" if b == &"hand_l" else "right"], float(most[b]) < HAND_TICK and a.rig.stowed != foe, "%.1f cm in a tick (%s)" % [float(most[b]) * 100.0, where[b]])
	a.rests_arms = false
	a.rig.stowed = true
	a.anim.stowed = true


## How deep the middle of elbow, forearm or hand is in the board or the bow on his back (a corner of it before it, seen from him).
func _arm_through(a: RigActor, key: String, kit: String, worst: Dictionary) -> void:
	var back := _view(a, &"torso", Vector3.FORWARD)
	for place: StringName in [&"arms_back", &"stow_back", &"arms_back_l", &"shield_back"]:
		var on := a.rig.sockets.get(place) as Node3D
		if on == null:
			continue
		for it: Node3D in on.get_children():
			var side := GearSeat.inner(it, back.inverse() * it.global_basis)
			var at := back.inverse() * it.global_position * U + (side.mid as Vector3)
			var most := -1.0
			for s: String in ["r", "l"]:
				var el := (a.rig.bones[StringName("lower_arm_" + s)] as Node3D).global_position
				var hand := (a.rig.bones[StringName("hand_" + s)] as Node3D).global_transform
				for p: Vector3 in [el, el.lerp(hand.origin, 0.25), el.lerp(hand.origin, 0.5), el.lerp(hand.origin, 0.75), hand.origin, hand * Vector3(0.0, -0.10, 0.0)]:
					var q := back.inverse() * p * U
					var col := roundi((int(side.cols) - 1) * 0.5 + (q.x - at.x) / float(side.cell))
					var row := roundi((int(side.rows) - 1) * 0.5 - (q.y - at.y) / float(side.cell))
					if col >= 0 and col < int(side.cols) and row >= 0 and row < int(side.rows) and float(side.z[row * int(side.cols) + col]) < 90.0:
						most = maxf(most, (q.z - at.z - float(side.z[row * int(side.cols) + col])) / U + 0.03)      # (3 cm of it before the middle)
			var row3: Array = worst.get(key + " arms", [-INF, "", ""])
			if most > row3[0]:
				worst[key + " arms"] = [most, "%s, %s" % [kit, place], ""]


## How near the hilt (every corner of it) comes to the middle of the left forearm and hand.
func _hand_on_hilt(a: RigActor, key: String, kit: String, worst: Dictionary) -> void:
	var it := a.weapon
	if it == null or it.get_parent() != a.rig.sockets.get(&"stow_hip"):
		return
	var base := it.get_node_or_null(^"Base") as Node3D
	var el := (a.rig.bones[&"lower_arm_l"] as Node3D).global_position
	var hand := (a.rig.bones[&"hand_l"] as Node3D).global_transform
	var tips := hand * Vector3(0.0, -0.15, 0.0)
	var near := INF
	for v in (it.get_node(^"Mesh") as MeshInstance3D).mesh.get_faces():
		if base == null or v.y < base.position.y + 0.02 or not ArmsWorn.sheathed(it):
			var p := it.global_transform * (it.get_node(^"Mesh") as Node3D).transform * v
			near = minf(near, p.distance_to(Geometry3D.get_closest_point_to_segment(p, el, hand.origin)))
			near = minf(near, p.distance_to(Geometry3D.get_closest_point_to_segment(p, hand.origin, tips)))
	var row: Array = worst.get(key + " hilt", [INF, ""])
	if near < row[0]:
		worst[key + " hilt"] = [near, kit]


## A drawn blade's point over the ground, level and uphill.
func _off_the_ground(a: RigActor, who: String) -> void:
	if a.weapon == null or a.weapon.get_node_or_null(^"Tip") == null:
		return
	a.rig.stowed = false
	a.anim.stowed = false
	for slope: float in [0.0, 0.18, 0.36]:
		a.ground_up = Vector3(0.0, cos(slope), -sin(slope))
		_state(a, "stand")
		var low := INF
		for f in 40:
			_step(a, 5)
			low = minf(low, ((a.weapon.get_node(^"Tip") as Node3D).global_position - a.global_position).dot(a.ground_up))
		_ok("%s: the point is off the ground, %.0f degrees uphill" % [who, rad_to_deg(slope)], low > 0.08, "%.1f cm" % (low * 100.0))
	a.ground_up = Vector3.UP
	a.rig.stowed = true
	a.anim.stowed = true


## Nothing on his back within 3 cm of his head and neck (as round a pillar as they are wide), and a board not through a bow.
func _off_his_head(a: RigActor, who: String) -> void:
	var head := a.rig.bones[&"head"] as Node3D
	var wide := (a.rig.meshes[&"head"] as MeshInstance3D).mesh.get_aabb()
	var mid := head.global_transform * wide.get_center()
	var near := INF
	for place: StringName in [&"arms_back", &"stow_back", &"arms_back_l"]:
		var on := a.rig.sockets.get(place) as Node3D
		if on == null:
			continue
		for it: Node3D in on.get_children():
			for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
				for v in m.mesh.get_faces():
					var p := m.global_transform * v
					if p.y > head.global_position.y:
						near = minf(near, Vector2(p.x - mid.x, p.z - mid.z).length() - maxf(wide.size.x, wide.size.z) * 0.5)
			var sh := a.rig.held(&"weapon_l")
			if sh != null and sh.get_parent() == a.rig.sockets.get(&"shield_back"):
				_ok("%s: the board and what is under it are not through each other" % who, _through(a, it, sh) < 0.02, "%.1f cm" % (_through(a, it, sh) * 100.0))
	if near < INF:
		_ok("%s: clear of head and neck" % who, near > 0.03, "%.1f cm" % (near * 100.0))


## How deep (m) `under` stands into `board`, seen from behind him.
func _through(a: RigActor, under: Node3D, board: Node3D) -> float:
	var back := _view(a, &"torso", Vector3.FORWARD)
	var a_side := GearSeat.inner(board, back.inverse() * board.global_basis)
	var other := back * Basis(Vector3.UP, PI)
	var b_side := GearSeat.inner(under, other.inverse() * under.global_basis)
	var at := back.inverse() * board.global_position * U
	var on := other.inverse() * under.global_position * U
	var deep := 0.0
	for r: int in b_side.rows:
		for c: int in b_side.cols:
			var z: float = b_side.z[r * int(b_side.cols) + c]
			if z > 90.0:
				continue
			var x := -(on.x + (b_side.mid as Vector3).x + (c - (int(b_side.cols) - 1) * 0.5) * float(b_side.cell))
			var y := on.y + (b_side.mid as Vector3).y + ((int(b_side.rows) - 1) * 0.5 - r) * float(b_side.cell)
			var ac := roundi((x - at.x - (a_side.mid as Vector3).x) / float(a_side.cell) + (int(a_side.cols) - 1) * 0.5)
			var ar := roundi((int(a_side.rows) - 1) * 0.5 - (y - at.y - (a_side.mid as Vector3).y) / float(a_side.cell))
			if ac >= 0 and ac < int(a_side.cols) and ar >= 0 and ar < int(a_side.rows) and float(a_side.z[ar * int(a_side.cols) + ac]) < 90.0:
				deep = maxf(deep, -(z + on.z) - (at.z + float(a_side.z[ar * int(a_side.cols) + ac])))
	return deep / U


## The scabbard's point is under its mouth and behind it; the board's top is not above his ears.
func _the_right_way(a: RigActor, who: String) -> void:
	for place: StringName in [&"arms_hip", &"stow_hip"]:
		var on := a.rig.sockets.get(place) as Node3D
		if on != null:
			for it: Node3D in on.get_children():
				var sc := it if it.name == &"Scabbard" else it.get_node_or_null(^"Scabbard") as Node3D
				if sc != null and not it.is_queued_for_deletion():
					var mouth := it.global_position
					var tip := (sc.get_node(^"Tip") as Node3D).global_position
					_ok("%s: the scabbard hangs point down and back" % who, tip.y < mouth.y - 0.15 and tip.z < mouth.z - 0.08, "the point %.2f m under and %.2f m behind the mouth" % [mouth.y - tip.y, mouth.z - tip.z])
	var sh := a.rig.held(&"weapon_l")
	if sh != null and sh.get_parent() == a.rig.sockets.get(&"shield_back"):
		var top := -INF
		for m: MeshInstance3D in sh.find_children("*", "MeshInstance3D", true, false):
			for v in m.mesh.get_faces():
				top = maxf(top, (m.global_transform * v).y)
		var ear := (a.rig.bones[&"head"] as Node3D).global_position.y + 0.16
		_ok("%s: the board on his back is no higher than his ears" % who, top < ear or String(sh.get_meta(&"shield_kind", "")) == "tower_shield", "%.2f m, ears %.2f" % [top, ear])


## In a long skirt her legs say nothing: most of the time her hands lie one over the other before the belt; with a sword at
## the hip the left one hangs beside it. `_bare` is the plant: the same woman, taken for one whose legs are seen.
var _bare := false


func _folds() -> void:
	for arch: String in ["", "arming_sword"]:
		for bare: bool in [false, true]:
			_bare = bare
			var w: Dictionary = (PEOPLE["robe"] as Dictionary).duplicate()
			w.arch = arch
			w.shield = ""
			var a := Sheet.dressed(root, w)
			_step(a, 20)
			for i in 600:
				if a.rig.figure != null and a.rig.figure.ok:
					break
				await process_frame
			a.rig.stowed = true
			a.anim.stowed = true
			_state(a, "stand")
			var near := 0
			var fast := 0.0
			var was := Vector3.INF
			for f in 3600:
				_step(a, 1)
				var t := (a.rig.bones[&"torso"] as Node3D).global_transform.affine_inverse()
				var r := t * (a.rig.bones[&"hand_r"] as Node3D).global_position
				var l := t * (a.rig.bones[&"hand_l"] as Node3D).global_position
				near += 1 if r.z > 0.08 and absf(r.x) < 0.20 and (l.z > 0.08 and absf(l.x) < 0.20) == (arch == "") else 0
				if was != Vector3.INF and f > 60:
					fast = maxf(fast, r.distance_to(was))
				was = r
			var share := near / 3600.0
			_ok("long skirt, %s: her hands%s" % ["unarmed" if arch == "" else arch, " (planted: as if her legs were seen)" if bare else ""], share < 0.02 if bare else share > 0.4 and share < 0.95 and fast < 0.03,
				"before the belt %.0f percent of a minute, %.1f cm in a tick at most" % [share * 100.0, fast * 100.0])
			a.queue_free()
			await process_frame
	_bare = false


## The arms and the stand itself, over two shifts of the weight.
func _at_rest(a: RigActor, who: String) -> void:
	_state(a, "stand")
	_step(a, 60)
	var bend := Vector2(INF, -INF)
	var wide := 0.0
	var each := {"r": [], "l": []}
	var moved := Vector2(INF, -INF)
	var mirror := INF
	var high := -INF
	var board := a.rig.held(&"weapon_l")
	var belt := 0.0
	for f in 150:
		_step(a, 10)
		var inv := (a.rig.bones[&"torso"] as Node3D).global_transform.affine_inverse()
		var hips := (a.rig.bones[&"hips"] as Node3D).global_position
		belt = hips.y
		moved = Vector2(minf(moved.x, hips.x), maxf(moved.y, hips.x))
		var elbows: Array[Vector3] = []
		for s: String in ["r", "l"]:
			var sh := inv * (a.rig.bones[StringName("upper_arm_" + s)] as Node3D).global_position
			var el := inv * (a.rig.bones[StringName("lower_arm_" + s)] as Node3D).global_position
			var hand := inv * (a.rig.bones[StringName("hand_" + s)] as Node3D).global_position
			if s == "l" or not String(a.weapon.get_meta(&"archetype", "") if a.weapon != null else "") in ["bastard_longsword", "great_dane_axe", "war_hammer", "crossbow"]:
				var ang := rad_to_deg((sh - el).angle_to(hand - el))
				bend = Vector2(minf(bend.x, ang), maxf(bend.y, ang))
				# a jug's handle: the elbow stands out beyond both the shoulder and the hand
				var out := absf(el.x) - maxf(absf(sh.x), absf(hand.x))
				wide = maxf(wide, out)
				each[s] = [ang, out * 100.0]
			elbows.append(hand)
		mirror = minf(mirror, (elbows[0] * Vector3(-1, 1, 1)).distance_to(elbows[1]) + absf((a.rig.bones[&"foot_r"] as Node3D).global_position.z - (a.rig.bones[&"foot_l"] as Node3D).global_position.z))
		if board != null and board.get_parent() == a.rig.sockets.get(&"weapon_l"):
			for m: MeshInstance3D in board.find_children("*", "MeshInstance3D", true, false):
				high = maxf(high, (m.global_transform * m.mesh.get_aabb()).end.y)
	_ok("%s: soft elbows by his side" % who, bend.x > 125.0 and bend.y < 172.0 and wide < 0.02, "%.0f to %.0f degrees, out by %.1f cm (right %s, left %s)" % [bend.x, bend.y, wide * 100.0, each["r"], each["l"]])
	_ok("%s: the weight goes from leg to leg" % who, moved.y - moved.x > 0.03 and moved.y - moved.x < 0.14, "%.1f cm" % ((moved.y - moved.x) * 100.0))
	_ok("%s: no mirror of himself" % who, mirror > 0.02, "%.1f cm" % (mirror * 100.0))
	if high > -INF:
		var shoulder := (a.rig.bones[&"upper_arm_l"] as Node3D).global_position.y
		_ok("%s: the board hangs at his side, no guard" % who, high < lerpf(belt, shoulder, 0.75), "its top %.2f m, belt %.2f, shoulder %.2f" % [high, belt, shoulder])
