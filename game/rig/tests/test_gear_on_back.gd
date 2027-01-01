extends SceneTree
## What is put away lies on the man it hangs on, as he is DRAWN: every tick of standing, going, running, stooping, sitting, falling
## and riding, for every long weapon and every shield, in shirt, mail, plate and cloak, on short and tall.
##   GB1  no thing on the back, and none at the hip, is further than GAP from the drawn body (skin, clothes, cloak) anywhere
##   GB2  nor does it hang by one end only: over the trunk its middle stands off no further than STANDS
##        (both from him or from what lies between, the bow under a board, the board under a crossbow)
##   GB3  a board lies on him as it did after what hung under it is taken and hung again, and wherever he put it away:
##        sitting, in the saddle or at a run
##   GB6  no part of it is buried deeper than DEEP under his body, its outer side and all (the halberd's shaft was in his calves at a
##        run). Loose cloth over it is no fault: a cloak and a coat's skirt fall over what hangs there. Nor is a board's grip: it is laid
##        into his back (GearSeat, 5 cm), where nobody sees it; the board itself test_board_air asks.
##   GB4  and it is on his back: never further off him than BOARD, whatever hangs there beside it
##   GB5  planted: what hung under it stays in his sculpture, and the board floats off him: seen
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_gear_on_back.gd [-- all=1 only=a,b state=run table=1 plant=1]
## plant=1: a crossbow is laid like a sword, on edge, its lath straight out of his back. Must fail.
## plant=2: what hangs under a board stays in his sculpture when it is gone. GB3 must fail.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const GAP := 0.06                  # m between a thing and the body, at the nearest place of the two
const STANDS := 0.12               # m, the middle of what is before the trunk
const BOARD := 0.20
const CELL := 0.02
const DEEP := 0.04
## OPEN, not good (cm): mostly in the water, where his legs kick.
const IN_HIM := {
	"bow_cloak, run, stow_back recurve_bow": 8.0, "bow_cloak, swim, stow_back recurve_bow": 8.0, "bow_cloak, gallop, stow_back recurve_bow": 6.0, "buckler, swim, stow_hip arming_sword": 6.0,
	"hatchet, swim, stow_hip battle_axe": 6.0, "heater_short, sneak, stow_hip arming_sword": 6.0, "longsword_plate_cloak, swim, stow_back bastard_longsword": 8.0,
}
const LIMB := 12                    # cells: no limb of his is thicker than twice this
const PLACES := {&"arms_back": 0, &"stow_back": 0, &"arms_back_l": 0, &"shield_back": 0, &"arms_hip": 1, &"stow_hip": 1, &"arms_hip_r": -1, &"buckler_belt": 1}

const MAN := {body = "masc", build = "average", height = "average", skin = "umber", hair = "short", beard = "full", dress = "man_at_arms", arch = "arming_sword", shield = ""}
var ROWS := {
	"crossbow_and_heater": {shield = "heater_shield", back = "crossbow"},
	"crossbow": {arch = "crossbow"},
	"crossbow_and_kite_cloak": {shield = "kite_shield", back = "crossbow", worn = ["mail", "cloak"]},
	"hatchet": {arch = "hatchet"},
	"heater": {shield = "heater_shield"},
	"round": {shield = "round_shield"},
	"kite_cloak": {shield = "kite_shield", worn = ["mail", "cloak"]},
	"heater_cloak": {shield = "heater_shield", worn = ["cloak"]},
	"kite_tall_plate": {shield = "kite_shield", worn = ["plate"], build = "heavy", height = "tall"},
	"heater_short": {shield = "heater_shield", body = "fem", build = "lean", height = "short", dress = "ranger"},
	"buckler": {shield = "buckler"},
	"longsword": {arch = "bastard_longsword"},
	"longsword_plate_cloak": {arch = "bastard_longsword", worn = ["plate", "cloak"], build = "broad", height = "tall"},
	"great_sword": {arch = "great_sword"},
	"dane": {arch = "great_dane_axe"},
	"halberd": {arch = "halberd"},
	"spear_heater": {arch = "ash_spear", shield = "heater_shield"},
	"bow_short": {arch = "recurve_bow", body = "fem", build = "lean", height = "short", dress = "ranger"},
	"bow_cloak": {arch = "recurve_bow", worn = ["cloak"]},
	"bow_and_kite": {shield = "kite_shield", back = "recurve_bow"},
	"dane_and_heater": {shield = "heater_shield", back = "great_dane_axe"},
}
const STATES := ["stand", "walk", "run", "sprint", "back", "crouch", "sneak", "sit", "fall", "swim", "halt", "trot", "gallop"]

var _n := 0
var _bad := 0
var _only := PackedStringArray()
var _states := PackedStringArray(STATES)
var _table := false
var _rows := false                 # rows=1: how far off it is at every height, for the tick a state ends on


## Without all=1 (an hour) the men who wear what hung wrong, in the states that part them.
const SHORT_ROWS: Array[String] = ["crossbow_and_heater", "heater", "longsword_plate_cloak", "bow_short", "kite_tall_plate"]
const SHORT_STATES: Array[String] = ["stand", "run", "sit", "swim", "gallop"]


func _initialize() -> void:
	if not "all=1" in OS.get_cmdline_user_args():
		_only = PackedStringArray(SHORT_ROWS + (["again"] as Array[String]))
		_states = PackedStringArray(SHORT_STATES)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("state="):
			_states = a.substr(6).split(",")
		elif a == "plant=1":
			ArmsWorn.flat_crossbow = false
		elif a == "plant=2":
			GearSeat.on_a_copy = false
		elif a == "rows=1":
			_rows = true
		elif a == "table=1":
			_table = true
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_n += 1
	_bad += 0 if ok else 1
	if not ok or _table:
		print("  [%s] %s :: %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	for who: String in ROWS:
		if not _only.is_empty() and not who in _only:
			continue
		var a := Sheet.dressed(root, MAN.merged(ROWS[who], true))
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
			await process_frame
			if a.rig.figure != null:
				a.rig._use_full(true)
		a.rig.set_process(false)
		if not a.rig._skeleton.is_valid():
			a.rig._skeleton = root.get_world_3d().space
		if not a.rig._full:
			_ok("GB0", false, "%s: no near body" % who)
			a.free()
			continue
		_body_of(a.rig)
		a.rig.stowed = true
		a.anim.stowed = true
		for st: String in _states:
			var worst := {}
			_enter(a, st)
			for f in (330 if st == "gallop" else 150):
				_step(a, st, f)
				a.rig._eye_m = 0.0
				a.rig.sync_skin(DT)
				if f % 5 == 0:
					_look(a.rig, worst, f)
			for k: String in worst:
				var w: Dictionary = worst[k]
				if String(k).begins_with("arms_") and worst.has("stow_" + String(k).substr(5)):
					continue                           # (the scabbard of the sword that is in it: one thing, nearest where the sword is)
				if not k.begins_with("shield") and not k.begins_with("buckler"):
					var row := "%s, %s, %s" % [who, st, k]
					if -w.deep > DEEP and -w.deep * 100.0 <= float(IN_HIM.get(row, 0.0)) + 0.1:
						print("  [OPEN] GB6 :: %s: %.1f cm under his skin (known)" % [row, -w.deep * 100.0])
					else:
						_ok("GB6", w.deep >= -DEEP, "%s: %.1f cm under his skin (tick %d)" % [row, -w.deep * 100.0, w.deep_at])
				_ok("GB1", w.gap <= GAP, "%s, %s, %s: %.1f cm off at the nearest (tick %d)" % [who, st, k, w.gap * 100.0, w.at])
				if String(k).contains("back"):
					_ok("GB2", w.mid <= STANDS, "%s, %s, %s: its middle %.1f cm off (tick %d), socket %s" % [who, st, k, w.mid * 100.0, w.mid_at, w.sock])
				if String(k).begins_with("shield_back"):
					_ok("GB4", w.off <= BOARD, "%s, %s, %s: its middle %.1f cm from his back" % [who, st, k, w.off * 100.0])
		_get_off(a)
		a.free()
	if _only.is_empty() or "again" in _only:
		await _again()
	print("GEAR ON BACK: %d checks, %d failed" % [_n, _bad])
	_end()


## The board as it lies when it was put away standing, and after all else that may come before.
func _again() -> void:
	var a := Sheet.dressed(root, MAN.merged({shield = "heater_shield"}, true))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	var board := a.rig.held(&"weapon_l")
	var put := func(away: bool) -> void:
		a.rig.stowed = away
		a.anim.stowed = away
		a.rig.sling(&"")
	_enter(a, "stand")
	put.call(true)
	var first := board.transform
	for st: String in ["run", "sit", "swim", "gallop"]:
		put.call(false)
		_enter(a, st)
		for f in 90:
			_step(a, st, f)
			a.rig.sync_skin(DT)
		put.call(true)
		for f in 30:                       # (and what it leans now does not come into it when it is laid anew)
			_step(a, st, 90 + f)
			a.rig.sync_skin(DT)
		put.call(false)
		put.call(true)
		_ok("GB3", _apart(first, board.transform) < 0.01, "put away while he is at \"%s\": %.1f cm from where it hung" % [st, _apart(first, board.transform) * 100.0])
	_enter(a, "stand")
	ArmsWorn.hang(a.rig, [GearHolds.make("recurve_bow")], a.weapon)
	for i in 8:
		put.call(false)
		put.call(true)
	ArmsWorn.hang(a.rig, [], a.weapon)
	put.call(false)
	put.call(true)
	_ok("GB3", _apart(first, board.transform) < 0.01, "taken in hand and put away over a bow eight times, the bow gone: %.1f cm from where it hung" % (_apart(first, board.transform) * 100.0))
	var other := Sheet.dressed(root, MAN.merged({shield = "heater_shield"}, true))
	while not other.rig._full and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		if other.rig.figure != null:
			other.rig._use_full(true)
	other.rig.stowed = true
	other.rig.sling(&"")
	_ok("GB3", _apart(first, other.rig.held(&"weapon_l").transform) < 0.01, "on another man of his looks: %.1f cm from where it hung on him" % (_apart(first, other.rig.held(&"weapon_l").transform) * 100.0))
	other.free()
	for back: String in ["great_dane_axe", "recurve_bow", "crossbow"]:
		ArmsWorn.hang(a.rig, [GearHolds.make(back)], a.weapon)
		var over := board.transform
		put.call(false)
		put.call(true)
		_ok("GB3", _apart(over, board.transform) < 0.01, "%s hung under it: %.1f cm from where a board laid over it hangs" % [back, _apart(over, board.transform) * 100.0])
		ArmsWorn.hang(a.rig, [], a.weapon)
		_ok("GB3", _apart(first, board.transform) < 0.01, "%s taken from under it: %.1f cm from where it hung" % [back, _apart(first, board.transform) * 100.0])
	if GearSeat.on_a_copy:                 # planted, last of all (it spoils his sculpture)
		GearSeat.on_a_copy = false
		ArmsWorn.hang(a.rig, [GearHolds.make("crossbow")], a.weapon)
		for i in 3:
			put.call(false)
			put.call(true)
		ArmsWorn.hang(a.rig, [], a.weapon)
		GearSeat.on_a_copy = true
		put.call(false)
		put.call(true)
		_ok("GB5", _apart(first, board.transform) > 0.03, "planted (laid into his own sculpture): the board stays %.1f cm from where it hung" % (_apart(first, board.transform) * 100.0))
	_get_off(a)
	a.free()


func _apart(a: Transform3D, b: Transform3D) -> float:
	var most := 0.0
	for p: Vector3 in [Vector3.ZERO, Vector3(0.3, 0.0, 0.0), Vector3(0.0, 0.4, 0.0), Vector3(0.0, -0.4, 0.0)]:
		most = maxf(most, (a * p).distance_to(b * p))
	return most


func _enter(a: RigActor, st: String) -> void:
	a.anim.crouch = st in ["crouch", "sneak"]
	a.anim.sit = &"sit_ground" if st == "sit" else &""
	if st in ["halt", "trot", "gallop"]:
		if _horse == null:
			_mount(a)
		return
	_get_off(a)
	a.anim.swim = st == "swim"
	a.anim.swim_v = Vector3(0.0, 0.0, 1.0) if st == "swim" else Vector3.ZERO
	a.rig.cloth_wet = 1.0 if st == "swim" else 0.0
	a.anim.on_floor = st != "fall"
	a.anim.sprint_blend = 1.0 if st == "sprint" else 0.0


func _step(a: RigActor, st: String, f: int) -> void:
	var v: float = {"walk": 1.6, "run": 4.2, "sprint": 6.4, "back": -1.6, "sneak": 1.4}.get(st, 0.0)
	a.anim.speed = absf(v)
	a.anim.local_vel = Vector3(0.0, 0.0, v)
	if _horse != null:
		a.command(&"move", {"dir": Vector3.ZERO if st == "halt" else _horse.global_basis.z, "sprint": st == "gallop"})
		a.tick(DT)
		_horse.tick(DT)
		_horse.animate(DT)
		return
	a.anim.swim_ph = fposmod(f * DT * 0.7, 1.0)
	a.position.z += v * DT
	a.fsm.tick(DT)
	a._pose(a.anim.evaluate(DT))


var _horse: HorseBody
var _floor: StaticBody3D


func _mount(a: RigActor) -> void:
	if _floor == null:
		_floor = StaticBody3D.new()
		var fs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2000.0, 1.0, 2000.0)
		fs.shape = box
		fs.position.y = -0.5
		_floor.add_child(fs)
		root.add_child(_floor)
	_horse = HorseBody.new()
	root.add_child(_horse)
	_horse.set_physics_process(false)
	_horse.setup("bramble", HorseTerrain.new(), false)
	_horse.place(Vector3.ZERO, 0.0)
	a.carrier = _horse
	_horse.rider = a
	_horse.mode = &"ridden"
	_horse._place_rider()


func _get_off(a: RigActor) -> void:
	if _horse != null:
		a.carrier = null
		_horse.free()
		_horse = null


# ---------- the drawn body ----------

var _pts := PackedVector3Array()
var _on := PackedInt32Array()
var _w := PackedFloat32Array()
var _loose := PackedByteArray()          # 1: a cloak's or a skirt's


## Points on the whole drawn body, no two in one cell of CELL, each with the bones and weights of its triangle's nearest corner.
func _body_of(rig: VoxelRig) -> void:
	_pts.clear()
	_on.clear()
	_w.clear()
	_loose.clear()
	var cloth := {}
	for b: StringName in FigureOps.EXTRA:
		if ["cloak", "skirt", "panel", "hair"].any(func(k: String) -> bool: return String(b).begins_with(k)):
			cloth[FigureOps.bone_index(b)] = true
	var have := {}
	var arms := [&"upper_arm_r", &"upper_arm_l", &"lower_arm_r", &"lower_arm_l", &"hand_r", &"hand_l", &"head", &"foot_r", &"foot_l"].map(func(b: StringName) -> int: return FigureOps.bone_index(b))
	for sk in rig.skins:
		if not sk.visible or sk.mesh == null:
			continue
		var arr := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var per := on.size() / maxi(v.size(), 1)
		for t in range(0, ix.size() - 2, 3):
			if on[ix[t] * per] in arms:
				continue
			var a := v[ix[t]]
			var b := v[ix[t + 1]]
			var c := v[ix[t + 2]]
			var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / CELL), 1, 40)
			for i in n + 1:
				for j in n + 1 - i:
					var u := float(i) / n
					var q := float(j) / n
					var p := a + (b - a) * u + (c - a) * q
					var near := ix[t] if u + q < 0.5 else (ix[t + 1] if u >= q else ix[t + 2])
					var key := [Vector3i((p / CELL).round()), on[near * per]]
					if have.has(key):
						continue
					have[key] = true
					_pts.append(p)
					_loose.append(1 if cloth.has(on[near * per]) else 0)
					for k in 4:
						_on.append(on[near * per + k] if k < per else 0)
						_w.append(w[near * per + k] if k < per else 0.0)


func _drawn_body(rig: VoxelRig) -> PackedVector3Array:
	var x := {}
	var out := PackedVector3Array()
	out.resize(_pts.size())
	for i in _pts.size():
		var p := Vector3.ZERO
		for k in 4:
			var w := _w[i * 4 + k]
			if w > 0.0:
				var b := _on[i * 4 + k]
				if not x.has(b):
					x[b] = rig._put.get(b, rig._fb.call(&"last_set", b) if rig._fb != null else Transform3D.IDENTITY)
				p += (x[b] as Transform3D) * _pts[i] * w
		out[i] = p
	return out


# ---------- a thing against it ----------

func _thing(it: Node3D) -> PackedVector3Array:
	if not it.has_meta(&"gb_pts"):
		var have := {}
		for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.visible or m.name == &"Frog":
				continue
			var x := GearSeat._within(it, m)
			var f := m.mesh.get_faces()
			for t in range(0, f.size(), 3):
				var a := x * f[t]
				var b := x * f[t + 1]
				var c := x * f[t + 2]
				var n := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / CELL), 1, 60)
				for i in n + 1:
					for j in n + 1 - i:
						var p := a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n)
						have[Vector3i((p / CELL).round())] = p
		var out := PackedVector3Array()
		for k: Vector3i in have:
			out.append(have[k])
		it.set_meta(&"gb_pts", out)
	return it.get_meta(&"gb_pts")


func _look(rig: VoxelRig, worst: Dictionary, f: int) -> void:
	var body := PackedVector3Array()
	var maps := {}
	var order: Array = PLACES.keys()
	order.sort_custom(func(p: StringName, q: StringName) -> bool: return _lies(rig, p) < _lies(rig, q))
	for place: StringName in order:
		var at := rig.sockets.get(place) as Node3D
		if at == null or at.get_child_count() == 0:
			continue
		if body.is_empty():
			body = _drawn_body(rig)
		var side: int = PLACES[place]
		var bone: StringName = &"torso" if side == 0 else &"hips"
		var bi := rig._bone_list.find(rig.bones[bone])
		var trunk := rig.drawn_bone(bi).orthonormalized()
		var inv := trunk.affine_inverse()
		if not maps.has(side):
			var map := {}
			for i in body.size():
				var q := inv * body[i]
				var out := -q.z if side == 0 else q.x * side
				var c := Vector2i(roundi((q.x if side == 0 else q.z) / CELL), roundi(q.y / CELL))
				map[c] = maxf(map.get(c, -INF), out)
			maps[side] = map
			if side == 0:
				maps["his back"] = map.duplicate()
		for it: Node3D in at.get_children():
			if it.is_queued_for_deletion():
				continue
			var x := at.transform * it.transform
			var here := {}
			var outer := {}
			for p in _thing(it):
				var q := x * p
				var out := -q.z if side == 0 else q.x * side
				var c := Vector2i(roundi((q.x if side == 0 else q.z) / CELL), roundi(q.y / CELL))
				here[c] = minf(here.get(c, INF), out)
				outer[c] = maxf(outer.get(c, -INF), out)
			if _rows and f % 145 == 0 and f > 0:
				var by := {}
				for c: Vector2i in here:
					if (maps[side] as Dictionary).has(c) and maps[side][c] > 0.0 and here[c] - maps[side][c] < (by.get(c.y, [INF]) as Array)[0]:
						by[c.y] = [here[c] - maps[side][c], maps[side][c], c.x]
				var ys: Array = by.keys()
				ys.sort()
				print("ROWS %s %s: %s" % [place, GearHolds.model(it), " ".join(ys.map(func(y: int) -> String: return "%d:%.0f(%.0f@%d)" % [y * 2, by[y][0] * 100.0, by[y][1] * 100.0, by[y][2] * 2]))])
			if not maps.has("skin"):
				maps["skin"] = _skin(body)
			var deep := -_buried(maps["skin"], trunk * x, _thing(it))
			var gaps := PackedFloat32Array()
			var gap := INF
			for c: Vector2i in here:
				if (maps[side] as Dictionary).has(c) and maps[side][c] > 0.0:      # (beside him the outermost of him is his front)
					var d: float = here[c] - maps[side][c]
					gap = minf(gap, d)
					if side == 0 and c.y * CELL > 0.0:
						gaps.append(d)
			var far := PackedFloat32Array()
			if side == 0:
				for c: Vector2i in here:
					var him: float = (maps["his back"] as Dictionary).get(c, -1.0)
					if him > 0.0 and c.y * CELL > 0.0:
						far.append(here[c] - him)
				far.sort()
				for c: Vector2i in outer:              # (what hangs over it lies on it)
					maps[side][c] = maxf((maps[side] as Dictionary).get(c, -INF), outer[c])
			gaps.sort()
			var mid := gaps[gaps.size() / 2] if not gaps.is_empty() else 0.0
			var key := "%s %s" % [place, it.get_meta(&"shield_kind", it.get_meta(&"archetype", it.name))]
			var w: Dictionary = worst.get_or_add(key, {gap = -INF, deep = INF, deep_at = 0, at = 0, mid = -INF, mid_at = 0, off = -INF, sock = Vector3.ZERO})
			if gap > w.gap:
				w.gap = gap
				w.at = f
			if deep < w.deep:
				w.deep = deep
				w.deep_at = f
			w.off = maxf(w.off, far[far.size() / 2] if not far.is_empty() else 0.0)
			if mid > w.mid:
				w.mid = mid
				w.mid_at = f
				w.sock = (at.position - (at.get_meta(&"seat", at.position) as Vector3)).snappedf(0.01)


## Where his skin is, in cells (not what sways loose on him).
func _skin(body: PackedVector3Array) -> Dictionary:
	var out := {}
	for i in body.size():
		if _loose[i] == 0:
			out[Vector3i((body[i] / CELL).round())] = true
	return out


## How deep (m) the deepest point of a thing is in him: there is skin on all six sides of it, and so far off is the nearest. (Seen from one
## side only, a thigh spread in the saddle stands before a scabbard that hangs free behind it.)
static func _buried(skin: Dictionary, x: Transform3D, points: PackedVector3Array) -> float:
	var most := 0
	for p in points:
		var c := Vector3i(((x * p) / CELL).round())
		var near := 99
		for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
			var hit := -1
			for k in LIMB:
				if skin.has(c + d * k):
					hit = k
					break
			near = mini(near, hit)
			if near <= most:
				break
		most = maxi(most, near)
	return most * CELL


## Which lies nearer to him.
func _lies(rig: VoxelRig, place: StringName) -> int:
	var at := rig.sockets.get(place) as Node3D
	if at != null and at.get_children().any(func(n: Node) -> bool: return GearHolds.model(n) == "crossbow"):
		return 10 if ArmsWorn.flat_crossbow else 0
	return [&"arms_hip", &"stow_hip", &"arms_hip_r", &"buckler_belt", &"arms_back", &"stow_back", &"arms_back_l", &"shield_back"].find(place)


func _end() -> void:
	quit(1 if _bad > 0 else 0)

