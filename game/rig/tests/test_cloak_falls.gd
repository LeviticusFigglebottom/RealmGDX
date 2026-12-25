extends SceneTree
## A cloak near by stands off from gown, legs and what hangs on the belt (VoxelRig._cloak_hangs). Pushed out at once, it falls back
## in its own time. Single pictures never showed what this looks at: with every step it had swung out and in by a foot, like a door.
##   CF1  walking, at a trot's pace, running, and through the start and the stop of each: the hem's way in one frame (HEM_FRAME)
##   CF2  ... and while the pace is steady it does not turn back by more than HEM_TURN
##   CF3  it is never short of what is under it, near by; from further off, in turns, by no more than LATE
##   CF4  planted: following each step at once, it is over HEM_FRAME or turns back, at every pace
##   CF5  each way he steps, sword and shield in hand: no boot comes through it (BOOT_CM), by the cloth's drawn triangles
##   CF6  planted: a cloak that stands off for nobody is run through
##   CF8  the same with the shield on his back, which lies on the cloak: no cloth before the board's face, seen from behind and from
##        45 degrees to either side, and the board tips by TIPS at most; planted, the cloth comes through. (Red as first written: 3.3 to
##        4.1 cm each way he went. That was measured from every corner of the board, its straps on the inner side too, which may sink in.)
##   CF7  ... and while he strikes the hem goes no further in one frame either; planted, without a limit to how fast it is carried out
##   CF9  ... and no cloth goes forward of his hips, as it did while the cloak was one stiff piece that hinged at the neck (planted)
##   CF10 ... at rest its hem hangs within a hand's breadth of his calves; planted, held out
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_cloak_falls.gd

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const DT := 1.0 / 60.0
const PACES := {"walk": 1.5, "trot": 2.8, "run": 5.0}
const GAIN := 12.0                 # m/s2, how a body gets going and stops
const HEM_FRAME := 0.045           # m
const HEM_TURN := 0.10
const LATE := 0.06

var _n := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	_n += 1
	_bad += int(not cond)
	print("  [%s] %s %s" % ["PASS" if cond and not (id == "CF10" or what.begins_with("planted")) else "FAIL", id, ("ok   " if cond else "BAD  ") + what])


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var jerks: Array = []
	for worn: Array in [["cloak"], ["mail", "cloak"]]:
		var a := await _person(worn)
		var who := "+".join(worn)
		_ok("CF0", a.rig._full and a.rig._sway.has(VoxelRig.CLOAK_LOW), "%s: his near body is there, and the cloak on it" % who)
		if not a.rig._full:
			break
		for pace: String in PACES:
			var r := _go(a, PACES[pace], 0.0)
			_ok("CF1", r.most <= HEM_FRAME, "%s, %s: the hem goes %.0f mm in a frame at most (%d frames after he sets off), a foot %.0f" % [who, pace, r.most * 1000.0, r.at, r.foot * 1000.0])
			_ok("CF2", r.turns == 0, "%s, %s: it turns back by more than %.0f mm %d times in %.1f s; it hangs between %.0f and %.0f mm out" % [who, pace, HEM_TURN * 1000.0, r.turns, STEADY * DT, r.lo * 1000.0, r.hi * 1000.0])
			var far := _go(a, PACES[pace], 12.0)
			_ok("CF3", r.short <= 0.0005 and far.short <= LATE, "%s, %s: short of what is under it by %.1f mm near by, by %.0f mm at 12 m" % [who, pace, r.short * 1000.0, far.short * 1000.0])
			VoxelRig.cloak_flaps = true
			var p := _go(a, PACES[pace], 0.0)
			VoxelRig.cloak_flaps = false
			_ok("CF4", p.most > HEM_FRAME or p.turns > 0, "%s, %s planted: %.0f mm in a frame, and %d times back" % [who, pace, p.most * 1000.0, p.turns])
		a.queue_free()
	for below: float in [FigureBody.CLOAK_BELOW]:
		var b := await _person(["cloak"], true)
		for way: String in ["still", "walks", "runs"]:
			var hem := _strikes(b, WAYS.get(way, Vector3.ZERO))
			VoxelRig.cloak_jerks = true
			var was := _strikes(b, WAYS.get(way, Vector3.ZERO))
			VoxelRig.cloak_jerks = false
			jerks.append(was)
			_ok("CF7", hem <= HEM_FRAME, "%s and strikes: the hem goes %.0f mm in a frame at most (planted, it is where it has to be at once: %.0f)" % [way, hem * 1000.0, was * 1000.0])
		_ok("CF7", jerks.max() > HEM_FRAME, "planted, it is where it has to be at once: %s mm in a frame, still, walking, running" % [jerks.map(func(j: float) -> int: return roundi(j * 1000.0))])
		var seen := 0
		for way: String in WAYS:
			var t := _boots(b, WAYS[way])
			seen += int(t.seen)
			_ok("CF5", t.deep <= BOOT_CM, "hem %.1f under the knee, %s: a boot, calf or his tunic %.1f cm through the cloth at %s, frame %d, in %d of %d looks; %d corners met cloth" % [below, way, t.deep, t.at, t.f, t.looks, t.of, t.seen])
		var p := _boots(b, WAYS["runs"], true)
		_ok("CF6", seen > 0 and p.deep > BOOT_CM, "hem %.1f, planted, a cloak that stands off for nobody, he runs: %.1f cm (%d corners met cloth, %d in the rows above)" % [below, p.deep, p.seen, seen])
		# ... and with both put away: the board lies on the cloak, and holds it closer to him
		b.rig.stowed = true
		b.anim.ready = false                  # (he puts them away when no fight is near, and stands at ease)
		VoxelRig.board_stays = true
		var stays := _boots(b, WAYS["trots"])
		VoxelRig.board_stays = false
		VoxelRig.cloak_in_one = true
		var stiff := _boots(b, WAYS["trots"])
		VoxelRig.cloak_in_one = false
		for way: String in WAYS:
			var t := _boots(b, WAYS[way])
			_ok("CF8", t.deep <= BOOT_CM and t.seen > 0 and t.hem <= HEM_FRAME, "shield on his back, %s: a boot, calf or his tunic %.1f cm through the cloth at %s, frame %d, in %d of %d looks; %d corners met cloth; the hem goes %.0f mm in a frame at most" % [way, t.deep, t.at, t.f, t.looks, t.of, t.seen, t.hem * 1000.0])
			_ok("CF8", t.board <= BOARD_CM and t.boards > 0 and t.tips <= TIPS, "... and the cloth is %.1f cm before the board at most (%d places looked at); it tips by %.1f degrees at most" % [t.board, t.boards, t.tips])
			_ok("CF9", t.fore <= FORE_CM, "... no cloth further forward than %.1f cm before the middle of his hips, at %s" % [t.fore, t.fore_at])
			_ok("CF10", t.rest <= CALF_CM, "... and at rest its hem hangs %.1f cm behind his calf, where his tunic ends the cloth is %.1f cm behind that" % [t.rest, t.skirt])
		_ok("CF9", stiff.fore > FORE_CM, "planted, one stiff piece: %.1f cm" % stiff.fore)
		_ok("CF10", _open_hem(b) > CALF_CM, "planted, the hem held out: %.1f cm" % _open_hem(b))
		print("  [FAIL] the board ends %.2f down the cloak, which gives way by %.0f mm there" % [b.rig._strap_at.x, b.rig._strap_at.y * 1000.0])
		_ok("CF8", stays.board > BOARD_CM, "planted, the board does not go with the cloth: that is %.1f cm before it" % stays.board)
		b.queue_free()
	var long := await _person(["cloak"], false, "gown")
	_ok("CF0", long.rig._full and long.rig._sway.has(VoxelRig.CLOAK_LOW) and (long.rig._cloth != null), "a woman in a gown, and a cloak over it")
	for way: String in ["walks", "runs", "back"]:
		var t := _boots(long, WAYS[way])
		_ok("CF5", t.deep <= BOOT_CM and t.seen > 0, "a gown under it, %s: a boot, calf or her gown %.1f cm through the cloth at %s, frame %d, in %d of %d looks; %d corners met cloth" % [way, t.deep, t.at, t.f, t.looks, t.of, t.seen])
	long.queue_free()
	print("CLOAK FALLS: %d of %d" % [_n - _bad, _n])
	quit(1 if _bad > 0 else 0)


func _person(worn: Array, armed := false, who := "owner") -> RigActor:
	var w: Dictionary = (Sheet.PEOPLE[who] as Dictionary).duplicate()
	w.merge({"shield": "", "worn": worn, "dress": "plain"}, true)
	if armed:
		w.merge({"arch": "arming_sword", "shield": "heater_shield"}, true)
	var a := Sheet.dressed(root, w)
	a.anim.ready = armed
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space       # (nothing is drawn here: any id will do, or the cloak is not worked out)
	return a


## Each way he steps, from standing and to standing again: how deep a boot goes through the cloth, by the drawn triangles of the cloth.
## `flat`: planted, the cloth lies as it hangs and stands off for nobody.
const WAYS := {"walks": Vector3(0, 0, 1.5), "trots": Vector3(0, 0, 2.6), "runs": Vector3(0, 0, 4.7), "back": Vector3(0, 0, -2.6), "left": Vector3(2.6, 0, 0), "right": Vector3(-2.6, 0, 0)}
const BOOT_CM := 1.0
const BOARD_CM := 1.0
const TIPS := 10.5           # degrees
const FORE_CM := 12.0
const CALF_CM := 12.0        # a hand's breadth and the cloth
const LOOKS: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0.7071, 0, 0.7071), Vector3(-0.7071, 0, 0.7071)]
func _boots(a: RigActor, way: Vector3, flat := false) -> Dictionary:
	var r := {deep = 0.0, at = Vector3.ZERO, f = 0, looks = 0, of = 0, seen = 0, board = 0.0, boards = 0, tips = 0.0, hem = 0.0, fore = -INF, fore_at = Vector3.ZERO, rest = INF, skirt = INF}
	var was := NAN
	var skin := cloth_and_boots(a.rig)
	var v := Vector3.ZERO
	for f in range(-90, 330):             # (what he did before has died down)
		if f == 40:
			a.rig._cloak_off.y = -1.0             # it hangs as it does when he has long stood
		v = v.move_toward(way if f >= 60 and f < 270 else Vector3.ZERO, GAIN * DT)
		a.anim.speed = v.length()
		a.anim.local_vel = v
		a.position += v * DT
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		a.rig._eye_m = 0.0
		a.rig.sync_skin(DT)
		if f > 40:
			r.hem = maxf(r.hem, absf(a.rig._cloak_off.x - was) if not is_nan(was) else 0.0)
			was = a.rig._cloak_off.x
		if f < 54 or f % 3 != 0:
			continue
		var t := boots_through(a.rig, skin, flat)
		if t[6] > r.fore:
			r.merge({fore = t[6], fore_at = t[8]}, true)
		if f < 60:
			r.rest = minf(r.rest, t[7])
			r.skirt = minf(r.skirt, t[9])
			if f == 57 and a.rig._cloak_off.x > 0.12:
				var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
				var trunk := a.rig.drawn_bone(1)
				var needs := Array(a.rig._cloak_needs(trunk.affine_inverse(), s.x as Transform3D, s, 1.0))
				needs.sort_custom(func(l: Vector2, q: Vector2) -> bool: return l.y > q.y)
				print("  [FAIL] at rest its hem stands off by %.0f mm (plumb %.0f), for %s" % [a.rig._cloak_off.x * 1000.0, a.rig._cloak_plumb * 1000.0, needs.slice(0, 4)])
			continue
		r.of += 1
		r.seen += int(t[2])
		r.looks += int(t[0] > BOOT_CM)
		r.board = maxf(r.board, t[3])
		r.boards += int(t[4])
		r.tips = maxf(r.tips, t[5])
		if t[0] > r.deep:
			r.merge({deep = t[0], at = t[1], f = f - 60}, true)
	return r


func _open_hem(a: RigActor) -> float:
	a.rig._cloak_off = Vector3(0.4, 0.05, 0.05)
	a.rig._cloak_hangs(0.0)
	return boots_through(a.rig, cloth_and_boots(a.rig))[7]


## He goes on and strikes, once a second, from every side in turn, and stops: the hem's longest way in one frame (m).
func _strikes(a: RigActor, way: Vector3) -> float:
	var most := 0.0
	var was := NAN
	var v := Vector3.ZERO
	var sides: Array[StringName] = [&"right", &"left", &"overhead", &"thrust"]
	for f in 420:
		v = v.move_toward(way if f >= 60 and f < 330 else Vector3.ZERO, GAIN * DT)
		a.anim.speed = v.length()
		a.anim.local_vel = v
		a.position += v * DT
		if f >= 60 and f % 60 == 0 and f < 330:
			a.fsm.begin_attack(sides[(f / 60) % 4], false)
		if f % 60 == 24:
			a.fsm.release_attack()
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		a.rig._eye_m = 0.0
		a.rig.sync_skin(DT)
		if f >= 40:
			if not is_nan(was):
				most = maxf(most, absf(a.rig._cloak_off.x - was))
			was = a.rig._cloak_off.x
	return most


## [corners of the cloak, its triangles, corners of both boots]; a corner: [place, bones, weights].
static func cloth_and_boots(rig: VoxelRig) -> Array:
	var cloth: Array = []
	var tris := PackedInt32Array()
	var boots: Array = []
	var calves: Array = []
	var skirt: Array = []                 # his tunic round his legs
	var panels := FigureOps.bone_index(&"panel_0a")
	var shins := [FigureOps.bone_index(&"lower_leg_r"), FigureOps.bone_index(&"lower_leg_l")]
	var feet := [FigureOps.bone_index(&"foot_r"), FigureOps.bone_index(&"foot_l")]
	for sk in rig.skins:
		var ar := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX] if ar[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var per := bo.size() / v.size()
		var which := {}
		for i in v.size():
			var low := 0.0
			var boot := 0.0
			var calf := 0.0
			var gown := 0.0
			for q in per:
				if bo[i * per + q] == VoxelRig.CLOAK_LOW or bo[i * per + q] == VoxelRig.CLOAK_FOOT:
					low += we[i * per + q]
				elif bo[i * per + q] in feet:
					boot += we[i * per + q]
				elif bo[i * per + q] in shins:
					calf += we[i * per + q]
				elif bo[i * per + q] >= panels and bo[i * per + q] < panels + 16:
					gown += we[i * per + q]
			var c := [v[i], bo.slice(i * per, i * per + per), we.slice(i * per, i * per + per)]
			if low > 0.0:
				which[i] = cloth.size()
				cloth.append(c)
			elif boot > 0.6:
				boots.append(c)
			elif gown > 0.6:
				skirt.append(c)
			elif calf > 0.6:
				calves.append(c)
		for t in ix.size() / 3:
			if which.has(ix[t * 3]) and which.has(ix[t * 3 + 1]) and which.has(ix[t * 3 + 2]):
				tris.append_array([which[ix[t * 3]], which[ix[t * 3 + 1]], which[ix[t * 3 + 2]]])
	return [cloth, tris, boots, calves, skirt]


## [how deep a boot (cm), where (voxels from the trunk's joint), corners of the boots with cloth before or behind them, how far the cloth is
## before the face of the board on his back (cm), places of it looked at, how far that board is tipped (degrees)]. Behind a corner that is under the cloak there is cloth; a corner with
## cloth before it only is through it, if what is before it is the cloth's outer face: before a heel that comes out under the hem
## there is the hem's under side.
static func boots_through(rig: VoxelRig, skin: Array, flat := false) -> Array:
	var inv := rig.drawn_bone(1).affine_inverse()
	var xf: Array[Transform3D] = []
	for i in FigureOps.bone_count():
		xf.append(inv * rig.drawn_bone(i))
	xf[VoxelRig.CLOAK_LOW] = (rig._sway[VoxelRig.CLOAK_LOW]["x"] as Transform3D) if flat else inv * rig._cloak_now
	xf[VoxelRig.CLOAK_FOOT] = xf[VoxelRig.CLOAK_LOW] if flat else inv * rig._hem_now
	var at := PackedVector3Array()
	var box := AABB()
	for c: Array in skin[0]:
		at.append(_skinned(c, xf))
		box = AABB(at[0], Vector3.ZERO) if at.size() == 1 else box.expand(at[at.size() - 1])
	var faces := PackedVector3Array()
	for i: int in skin[1]:
		faces.append(at[i])
	var cloth := TriangleMesh.new()
	cloth.create_from_faces(faces)
	var out := [0.0, Vector3.ZERO, 0, 0.0, 0, 0.0, -INF, INF, Vector3.ZERO, INF]
	var hips := inv * rig.drawn_bone(0).origin          # (his hips are turned aside on guard: forward is where his trunk faces)
	var up := (inv.basis * Vector3.UP).normalized()
	var ahead := (Vector3.BACK - up * up.z).normalized()
	var low := INF
	for p in at:                          # how far forward of the middle of his hips the cloth is, from his belt down (cm)
		low = minf(low, p.y)
		if (p - hips).dot(up) < 0.0 and (p - hips).dot(ahead) * 100.0 > out[6]:
			out[6] = (p - hips).dot(ahead) * 100.0
			out[8] = ((p - hips) * 16.0).snapped(Vector3.ONE * 0.1)
	for c: Array in skin[4]:
		var back := cloth.intersect_ray(_skinned(c, xf), Vector3.FORWARD)
		if not back.is_empty():
			out[9] = minf(out[9], (_skinned(c, xf).z - (back["position"] as Vector3).z) * 100.0)
	for c: Array in skin[3]:              # how near his calves it hangs at its hem (cm)
		var p := _skinned(c, xf)
		if p.y > low + 0.02 and p.y < low + 0.14:
			var back := cloth.intersect_ray(p, Vector3.FORWARD)
			if not back.is_empty():
				out[7] = minf(out[7], (p.z - (back["position"] as Vector3).z) * 100.0)
	var on := rig.sockets.get(&"shield_back") as Node3D
	var wood := PackedVector3Array()
	var board: TriangleMesh = null
	if on != null:
		var from := (rig.bones[&"torso"] as Node3D).global_transform.affine_inverse()
		for m: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false):
			wood.append_array(from * m.global_transform * m.mesh.get_faces())
	if not wood.is_empty():
		board = TriangleMesh.new()
		board.create_from_faces(wood)
	for c: Array in skin[2] + skin[3] + skin[4]:
		var p := _skinned(c, xf)
		if p.x < box.position.x or p.x > box.end.x or p.y < box.position.y or p.y > box.end.y or p.z > 0.0:
			continue
		if not cloth.intersect_ray(p, Vector3.FORWARD).is_empty():
			out[2] += 1
			continue
		var before := cloth.intersect_ray(p, Vector3.BACK)
		if before.is_empty() or (before["position"] as Vector3).z > 0.0:         # beside it, under its hem; or the cloth in front of his shoulders
			continue
		out[2] += 1
		if absf((before["normal"] as Vector3).z) < 0.5:
			continue
		var deep := ((before["position"] as Vector3).z - p.z) * 100.0
		if deep > float(out[0]) and (board == null or LOOKS.any(func(look: Vector3) -> bool: return board.intersect_ray(p, -look).is_empty())):      # (what the board hides from every side nobody sees)
			out[0] = deep
			out[1] = (p * 16.0).snapped(Vector3.ONE * 0.1)
	if board != null:
		for i in wood.size() / 3:             # as one sees it from behind: is the cloth before the board's face?
			var p := (wood[i * 3] + wood[i * 3 + 1] + wood[i * 3 + 2]) / 3.0
			for look in LOOKS:
				var face := board.intersect_ray(p - look * 2.0, look)
				var far := cloth.intersect_ray(p - look * 2.0, look)
				if face.is_empty() or far.is_empty():
					continue
				out[4] += 1
				out[3] = maxf(out[3], ((face["position"] as Vector3) - (far["position"] as Vector3)).dot(look) * 100.0)
		out[5] = rad_to_deg(on.basis.get_rotation_quaternion().angle_to((on.get_meta(&"lies", on.transform) as Transform3D).basis.get_rotation_quaternion()))
	return out


static func _skinned(c: Array, xf: Array[Transform3D]) -> Vector3:
	var at := Vector3.ZERO
	for q in (c[1] as PackedInt32Array).size():
		var w: float = (c[2] as PackedFloat32Array)[q]
		if w > 0.0:
			at += xf[c[1][q]] * (c[0] as Vector3) * w
	return at


## Off, at one pace, and still again. The first second is only to stand; `eye`: how far off he is seen from.
const STAND := 60
const STEADY := 240
func _go(a: RigActor, pace: float, eye: float) -> Dictionary:
	var r := {most = 0.0, at = 0, turns = 0, short = 0.0, lo = INF, hi = 0.0, foot = 0.0}
	var speed := 0.0
	var was := NAN
	var feet := [Vector3.INF, Vector3.INF]
	var end := NAN          # the hem where it last turned
	var dir := 0
	for f in STAND + 30 + STEADY + 90:
		speed = move_toward(speed, pace if f >= STAND and f < STAND + 30 + STEADY else 0.0, GAIN * DT)
		a.anim.speed = speed
		a.anim.local_vel = Vector3(0.0, 0.0, speed)
		a.position.z += speed * DT              # (the wind of his own going lifts the cloak: on the spot there is none)
		a.fsm.tick(DT)
		a._pose(a.anim.evaluate(DT))
		a.rig._eye_m = eye
		a.rig.sync_skin(DT)
		var hem := a.rig._cloak_off.x
		if f >= STAND:
			if absf(hem - was) > r.most:
				r.most = absf(hem - was)
				r.at = f - STAND
			for k in 2:
				var foot := a.rig.drawn_bone(FigureOps.bone_index(&"torso")).affine_inverse() * a.rig.drawn_bone(FigureOps.bone_index([&"foot_r", &"foot_l"][k])).origin
				if feet[k] != Vector3.INF:
					r.foot = maxf(r.foot, foot.distance_to(feet[k]))
				feet[k] = foot
			# what is asked now, whoever's turn it is
			a.rig._eye_m = 0.0
			a.rig._cloak_hangs(0.0)
			r.short = maxf(r.short, a.rig._cloak_want.x - hem)
			a.rig._cloak_off = Vector3(hem, a.rig._cloak_off.y, a.rig._cloak_off.z)
		if f >= STAND + 30 and f < STAND + 30 + STEADY:
			r.lo = minf(r.lo, hem)
			r.hi = maxf(r.hi, hem)
			if is_nan(end):
				end = hem
			var by := hem - end
			if dir == 0 or signf(by) == dir:
				if dir != 0 or absf(by) > HEM_TURN:
					dir = int(signf(by))
					end = hem
			elif absf(by) > HEM_TURN:
				r.turns += 1
				dir = -dir
				end = hem
		was = hem
	return r
