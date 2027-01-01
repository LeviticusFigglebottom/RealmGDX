extends SceneTree
## The shield on his back lies over his cloak, whatever he does: the cloth never comes out through the shield's face (the lead, 31
## December: rolling with the great axe, and out of breath, the cloak's lower half hung before the shield). Beside test_gear_on_back,
## which measures how the shield lies on him.
##   CB1  no more of the cloth than SHOWS cells stands before the shield's outer face, by more than DEEP, on any tick
##   CB2  below the shield his calves are not further through the cloth than they were (as it was: the planted fault's own number)
##   PLANT  as it was (VoxelRig.cloak_through_board): CB1 is red in the roll and in the sag
##   godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_cloak_under_board.gd [-- set=0.2,0.4 who=kite states=walk,run]

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const CELL := 0.02
const DEEP := 0.005                 # m before the face
const SHOWS := 2                    # cells of CELL
const LEGS := 0.02                  # m
const MAN := {body = "masc", build = "average", height = "average", skin = "umber", hair = "short", beard = "full", dress = "man_at_arms", arch = "great_dane_axe", worn = ["cloak"]}
const MEN := {
	"heater": {shield = "heater_shield"},
	"kite, mail": {shield = "kite_shield", worn = ["mail", "cloak"]},
	"round, short woman": {shield = "round_shield", body = "fem", build = "lean", height = "short", beard = "none"},
}
const STATES := ["guard", "ease", "walk", "run", "back", "crouch", "sag", "roll_ahead", "roll_back", "roll_left"]

var _p := 0
var _f := 0
var _table := false
var _gown := PackedVector3Array()
var _gown_on := PackedInt32Array()
var _gown_w := PackedFloat32Array()
var _under: Array = []
var _pts := PackedVector3Array()
var _on := PackedInt32Array()
var _w := PackedFloat32Array()


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	_p += int(ok)
	_f += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var sets: Array[float] = [VoxelRig.cloak_boarded]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("set="):
			sets.clear()
			for v in a.substr(4).split(","):
				sets.append(float(v))
	var men := MEN.keys()
	var states := STATES.duplicate()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("gown="):
			VoxelRig.gown_gives = float(a.substr(5))
		if a.begins_with("who="):
			men = men.filter(func(m: String) -> bool: return m.begins_with(a.substr(4)))
		elif a.begins_with("states="):
			states = Array(a.substr(7).split(","))
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	root.add_child(ground)
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.position = Vector3(3.0, 1.6, 0.0)
	eye.make_current()
	for who: String in men:
		var a := Sheet.dressed(root, MAN.merged(MEN[who], true))
		a.set_physics_process(false)
		a.fsm.set_tuning(CombatProfiles.resolve("great_dane_axe", "tp"), "great_dane_axe", CombatProfiles.doc().get("shared", {}) as Dictionary)
		a.set_weapon_stance(&"heavy_2h")
		a.rig.sling(&"heavy_2h")
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
			await process_frame
			if a.rig.figure != null:
				a.rig._use_full(true)
		a.rig.set_process(false)
		if not a.rig._skeleton.is_valid():
			a.rig._skeleton = root.get_world_3d().space
		var board := a.rig.held(&"weapon_l")
		var on_back := board != null and String(board.get_parent().name) == "shield_back"
		_ok("CB0", a.rig._full and on_back and a.rig._sway.has(VoxelRig.CLOAK_LOW), "%s: a near body, a cloak, the shield at '%s'" % [who, board.get_parent().name if board != null else &"nothing"])
		if not on_back or not a.rig._full:
			a.free()
			continue
		_cloth_of(a.rig)
		VoxelRig.cloak_through_board = true
		var was := {}
		for st: String in states:
			was[st] = await _state(a, st)
		VoxelRig.cloak_through_board = false
		for v in sets:
			VoxelRig.cloak_boarded = v
			for st: String in states:
				var r: Dictionary = await _state(a, st)
				var o: Dictionary = was[st]
				var says := "%s, %s: at most %d cells of cloth before the shield, %.1f cm (tick %d); a calf %.1f cm through the cloth below it; the board gave %.2f to %.2f rad; as it was %d cells, %.1f cm, calf %.1f cm; of the gown %d cells at most, %.1f on the mean (were %d, %.1f)" % [who, st, r.cells, r.deep * 100.0, r.at, r.leg * 100.0, r.gave.x, r.gave.y, o.cells, o.deep * 100.0, o.leg * 100.0, r.shows, r.shown / 100.0, o.shows, o.shown / 100.0]
				if sets.size() > 1:
					print("  set %.2f %s" % [v, says])
					continue
				_ok("CB1", r.cells <= SHOWS, says)
				_ok("CB2", r.leg <= maxf(o.leg, 0.0) + LEGS, "%s, %s: a calf %.1f cm through the cloth, as it was %.1f" % [who, st, r.leg * 100.0, o.leg * 100.0])
		if who == "heater" and states.has("sag") and states.has("roll_ahead"):
			_ok("PLANT", was["sag"].cells > SHOWS and was["roll_ahead"].cells > SHOWS, "as it was: %d cells before the shield in the sag, %d in the roll" % [was["sag"].cells, was["roll_ahead"].cells])
		a.free()
	print("CLOAK_UNDER_BOARD_SUMMARY: passed=%d failed=%d" % [_p, _f])
	quit(1 if _f > 0 else 0)


func _tick(a: RigActor, v: float, whole: bool) -> void:
	if whole:
		a.tick(DT)
		await physics_frame
	else:
		a.anim.speed = absf(v)
		a.anim.local_vel = Vector3(0.0, 0.0, v)
		a.position.z += v * DT
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
	a.rig._use_full(true)
	a.rig._eye_m = 0.0
	a.rig.sync_skin(DT)


func _state(a: RigActor, st: String) -> Dictionary:
	var rolls := st.begins_with("roll")
	var v: float = {"walk": 1.6, "run": 4.2, "back": -1.6}.get(st, 0.0)
	a.anim.crouch = st == "crouch"
	a.anim.ready = st != "ease"
	a.global_position = Vector3(0, 0.02, 0)
	a.vitals.stamina = 100.0
	for i in 60:
		await _tick(a, v, rolls or st == "sag")
	if rolls:
		a.dodge({"roll_ahead": Vector3(0, 0, 1), "roll_back": Vector3(0, 0, -1), "roll_left": Vector3(1, 0, 0)}[st])
	elif st == "sag":
		a.vitals.stamina = 1.0
		a.ask_dodge(Vector3(0, 0, 1))
	var r := {cells = 0, deep = 0.0, at = -1, leg = -INF, shows = 0, shown = 0, gave = Vector2(9.0, 0.0)}
	for f in 100:
		await _tick(a, v, rolls or st == "sag")
		_look(a.rig, r, f)
		r.gave = Vector2(minf(r.gave.x, a.rig._board_out), maxf(r.gave.y, a.rig._board_out))
	return r


## Every corner of the cloak's cloth with its bones, and points between them.
func _cloth_of(rig: VoxelRig) -> void:
	_pts.clear()
	_on.clear()
	_w.clear()
	_gown.clear()
	_gown_on.clear()
	_gown_w.clear()
	_under = [0]
	for leg: Array in VoxelRig.CLOAK_LEGS:
		_under.append_array(leg)
	for sk in rig.skins:
		if not sk.visible or sk.mesh == null:
			continue
		var arr := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var on: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := on.size() / maxi(v.size(), 1)
		for i in v.size():
			var held := 0.0
			for k in per:
				if on[i * per + k] in [VoxelRig.CLOAK_LOW] + VoxelRig.LINK_BONES:
					held += w[i * per + k]
			if held < 0.02:
				var best := 0
				for k in per:
					if w[i * per + k] > w[i * per + best]:
						best = k
				if on[i * per + best] in _under:          # his gown and his legs
					_gown.append(v[i])
					for k in 4:
						_gown_on.append(on[i * per + k] if k < per else 0)
						_gown_w.append(w[i * per + k] if k < per else 0.0)
				continue
			_pts.append(v[i])
			for k in 4:
				_on.append(on[i * per + k] if k < per else 0)
				_w.append(w[i * per + k] if k < per else 0.0)


func _face_of(it: Node3D) -> PackedVector3Array:
	if not it.has_meta(&"cb_pts"):
		var have := {}
		for m: MeshInstance3D in it.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.visible:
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
		it.set_meta(&"cb_pts", PackedVector3Array(have.values()))
	return it.get_meta(&"cb_pts")


func _look(rig: VoxelRig, r: Dictionary, f: int) -> void:
	var it := rig.held(&"weapon_l")
	var trunk := rig.drawn_bone(FigureOps.bone_index(&"torso")).orthonormalized()
	var inv := trunk.affine_inverse()
	var outer := {}
	var x := (rig.sockets[&"shield_back"] as Node3D).transform * it.transform
	var foot := INF
	for p in _face_of(it):
		var q := x * p
		var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
		outer[c] = maxf(outer.get(c, -INF), -q.z)
		foot = minf(foot, q.y)
	var bone := {}
	var through := {}
	var bare := {}                     # wherever no shield is before it: how far out the cloth is
	var low := {}                      # below the shield: how far out the cloth is, a cell
	for i in _pts.size():
		var p := Vector3.ZERO
		for k in 4:
			var w := _w[i * 4 + k]
			if w > 0.0:
				var b := _on[i * 4 + k]
				if not bone.has(b):
					bone[b] = rig._put.get(b, rig._fb.call(&"last_set", b) if rig._fb != null else Transform3D.IDENTITY)
				p += (bone[b] as Transform3D) * _pts[i] * w
		var q := inv * p
		var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
		if outer.has(c):
			var d: float = -q.z - outer[c]
			if d > DEEP:
				through[c] = maxf(through.get(c, 0.0), d)
		else:
			var b4 := Vector2i(roundi(q.x / 0.04), roundi(q.y / 0.04))
			bare[b4] = maxf(bare.get(b4, -INF), -q.z)
		if not outer.has(c) and q.y < foot:
			var wide := Vector2i(roundi(q.x / 0.04), roundi(q.y / 0.04))
			low[wide] = maxf(low.get(wide, -INF), -q.z)
	var shows := {}                    # the gown and the legs behind the cloth, where one sees it
	for i in _gown.size():
		var p := Vector3.ZERO
		for k in 4:
			var w := _gown_w[i * 4 + k]
			if w > 0.0:
				var b := _gown_on[i * 4 + k]
				if not bone.has(b):
					bone[b] = rig._put.get(b, rig._fb.call(&"last_set", b) if rig._fb != null else Transform3D.IDENTITY)
				p += (bone[b] as Transform3D) * _gown[i] * w
		var q := inv * p
		if outer.has(Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))):
			continue
		var b4 := Vector2i(roundi(q.x / 0.04), roundi(q.y / 0.04))
		var all := true                # (well inside the cloth, not beside its edge)
		for by: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT]:
			all = all and bare.has(b4 + by)
		if all and -q.z > bare[b4] + 0.01:
			shows[b4] = true
	r.shows = maxi(r.shows, shows.size())
	r.shown += shows.size()
	if through.size() > r.cells:
		r.cells = through.size()
		r.at = f
	for d: float in through.values():
		r.deep = maxf(r.deep, d)
	for leg: Array in VoxelRig.CLOAK_LEGS:
		for along: float in [0.3, 0.6, 1.0]:
			var p := inv * rig.drawn_bone(leg[1]).origin.lerp(rig.drawn_bone(leg[2]).origin, along)
			var wide := Vector2i(roundi(p.x / 0.04), roundi(p.y / 0.04))
			if low.has(wide):
				r.leg = maxf(r.leg, -p.z + 0.05 - low[wide])
