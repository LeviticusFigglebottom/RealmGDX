extends "res://tools/motion/ride_film.gd"
## The cloak of a rider (CloakRide), in the real valley with the player's own horse, by the drawn corners of the cloth:
##   CR1  halted, its lower half lies on her: WIDE as his shoulders, its edges lower than its middle on both sides, not into her (DEEP)
##   CR2  at the trot it is still so wide; at the gallop its hem lifts by LIFTS and never holds still
##   CR3  up into the saddle and down: his back and the cloth are never further apart than OFF between his shoulders and his belt, it
##        is as wide as ever, and the hem never leaps (LEAP in a tick)
##   CR4  it comes late: his hips have swung over before its hem is where it will lie
##   CR5  planted: no horse under it, it hangs into her; no air, it does not lift
## With out=<dir> it writes the corners down, to be drawn without a window. Exit code = failures.
## Run: godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_cloak_rides.gd

const Falls := preload("res://rig/tests/test_cloak_falls.gd")
const VX := 1.0 / 16.0
const WIDE := 0.85
const HANGS := 0.10               # m
const DEEP := 0.03
const LIFTS := 0.10
const OFF := 0.16
const LEAP := 0.16

var _n := 0
var _bad := 0
var a: RigActor
var hb: HorseBody
var skin: Array
var body: Array = []
var shoulders := 0.0
var _dump: Array = []


func _ok(id: String, cond: bool, what: String) -> void:
	_n += 1
	_bad += int(not cond)
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", id, what])


func _bones() -> Array[Transform3D]:
	var xf: Array[Transform3D] = []
	var world := a.rig.global_transform
	for i in FigureOps.bone_count():
		xf.append(world * a.rig.drawn_bone(i))
	xf[VoxelRig.CLOAK_LOW] = world * a.rig._cloak_now
	xf[VoxelRig.CLOAK_FOOT] = world * a.rig._hem_now
	return xf


## {wide: its hem's breadth, hangs: how much lower its edges are than its middle (the lesser side), deep: into her, off: from his back,
##  high: its hem over her withers' ground, hem: its middle}, in metres.
func _cloth(tag := "") -> Dictionary:
	var xf := _bones()
	var r := {wide = 0.0, hangs = 0.0, deep = 0.0, off = 0.0, high = 0.0, hem = Vector3.ZERO}
	var s: Dictionary = a.rig._sway[VoxelRig.CLOAK_LOW]
	var top: float = (s.at as Vector3).y
	var long: float = top - (s.tip as Vector3).y
	var side: Vector3 = xf[VoxelRig.CLOAK_FOOT].basis.x.normalized()
	var trunk := xf[1].affine_inverse()
	var mid := PackedVector3Array()
	var l := PackedVector3Array()
	var rr := PackedVector3Array()
	var lo := INF
	var hi := -INF
	var all := PackedVector3Array()
	for c: Array in skin[0]:
		var p := Falls._skinned(c, xf)
		all.append(p)
		var was: Vector3 = c[0]
		var down := (top - was.y) / long
		if down > 0.82:
			lo = minf(lo, p.dot(side))
			hi = maxf(hi, p.dot(side))
			if absf(was.x) < 1.5 * VX and was.z < -3.0 * VX:
				mid.append(p)
			elif was.x > 4.5 * VX and was.z > -2.6 * VX:
				l.append(p)
			elif was.x < -4.5 * VX and was.z > -2.6 * VX:
				rr.append(p)
			for h: Dictionary in hb.cloth_bodies().slice(0, 2):
				var q := Geometry3D.get_closest_point_to_segment(p, h.a as Vector3, h.b as Vector3)
				r.deep = maxf(r.deep, float(h.r) - p.distance_to(q))
		elif down > 0.15 and down < 0.55 and absf(was.x) < 2.0 * VX:
			r.off = maxf(r.off, (was - trunk * p).z)
	r.wide = hi - lo
	var m := _mean(mid)
	r.hem = m
	r.high = m.y - (hb.cloth_bodies()[0].a as Vector3).y
	r.hangs = minf(m.y - _mean(l).y, m.y - _mean(rr).y)
	if tag != "" and _out != "":
		var flesh := PackedVector3Array()
		for c: Array in body:
			flesh.append(Falls._skinned(c, xf))
		_dump.append({tag = tag, cloth = _flat(all), tris = Array(skin[1] as PackedInt32Array), body = _flat(flesh), fore = [hb.forward().x, hb.forward().z],
			horse = hb.cloth_bodies().map(func(h: Dictionary) -> Array: return _flat(PackedVector3Array([h.a, h.b])) + [h.r])})
	return r


func _flat(p: PackedVector3Array) -> Array:
	var out := []
	for v in p:
		out.append_array([snappedf(v.x - hb.global_position.x, 0.001), snappedf(v.y - hb.global_position.y, 0.001), snappedf(v.z - hb.global_position.z, 0.001)])
	return out


static func _mean(p: PackedVector3Array) -> Vector3:
	var m := Vector3.ZERO
	for v in p:
		m += v / float(p.size())
	return m


static func _say(r: Dictionary) -> String:
	return "hem %.2f m wide, its edges %.2f m lower than its middle, %.1f cm into her, %.1f cm off his back, %+.2f m over her croup" % [r.wide, r.hangs, r.deep * 100.0, r.off * 100.0, r.high]


## At this pace for a while on level ground: {mean height of the hem, how much it goes up and down, the least breadth, the worst off his back}
func _goes(way: Array, gait: StringName) -> Dictionary:
	var at: Vector2 = way[0]
	hb.stamina = 60.0 if gait == &"gallop" else 100.0
	hb.winded = false
	hb.place(_ground(at.x, at.y), float(way[1]))
	hb.speed = MountData.gait_speed(gait)
	_keys([&"move_forward"] if gait == &"trot" else [&"move_forward", &"sprint"])
	hb.sprint_t = 5.0
	var out := {high = 0.0, lo = INF, hi = -INF, wide = INF, off = 0.0, deep = 0.0, speed = 0.0, leap = 0.0}
	var n := 0
	var was := Vector3.INF
	for i in 170:
		lv.player_ctrl.cam_yaw = float(way[1]) + PI
		await physics_frame
		await process_frame
		if i < 70:
			continue
		var r := _cloth("%s_%d" % [gait, (i - 70) / 12] if i % 12 == 10 else "")
		n += 1
		out.high += r.high
		out.lo = minf(out.lo, r.high)
		out.hi = maxf(out.hi, r.high)
		out.wide = minf(out.wide, r.wide)
		out.off = maxf(out.off, r.off)
		out.deep = maxf(out.deep, r.deep)
		out.speed = hb.speed
		var rel: Vector3 = (r.hem as Vector3) - hb.global_position
		out.leap = maxf(out.leap, rel.distance_to(was) if was != Vector3.INF else 0.0)
		was = rel
	out.high /= float(n)
	_keys([])
	return out


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var tmp := OS.get_user_data_dir().path_join("cloak_rides")
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(150)
	a = lv.player_actor
	var g := lv.valley_gear.gear
	g.equip(int(g.ledger.add_item(0, GearMaker.make(g.ledger.data, "clo.cloak", GearMaker.context(lv.session, 0, "middling", 700))).get("item_id", 0)))
	for i in 1800:
		await process_frame
		if a.rig._full and a.rig._job == null and a.rig._sway.has(VoxelRig.CLOAK_LOW):
			break
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	_ok("CR0", a.rig._full and a.rig._sway.has(VoxelRig.CLOAK_LOW), "his near body is there, and the cloak on it")
	skin = Falls.cloth_and_boots(a.rig)
	for sk in a.rig.skins:
		var ar := sk.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = ar[Mesh.ARRAY_BONES]
		var per := bo.size() / v.size()
		for i in range(0, v.size(), 7):
			body.append([v[i], bo.slice(i * per, i * per + per), (ar[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).slice(i * per, i * per + per)])
	var lo := INF
	var hi := -INF
	for c: Array in skin[0]:
		var p: Vector3 = c[0]
		var down := ((a.rig._sway[VoxelRig.CLOAK_LOW].at as Vector3).y - p.y)
		if down < 3.0 * VX:
			lo = minf(lo, p.x)
			hi = maxf(hi, p.x)
	shoulders = hi - lo
	hb = _bramble()
	var way := _run_of(0.0)
	hb.place(_ground((way[0] as Vector2).x, (way[0] as Vector2).y), float(way[1]))
	await _frames(5)
	for take in 2:
		_stand(hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.2, hb.heading - PI * 0.5)
		await _frames(60)
		var worst := {wide = INF, off = 0.0, leap = 0.0}
		var seated := -1
		var laid := -1
		for up: bool in [true, false]:
			if up:
				ValleyMounts.of(lv).mount(lv.local_slot, "bramble")
			else:
				ValleyMounts.of(lv).dismount(lv.local_slot)
			var was := Vector3.INF
			for i in 130:
				await physics_frame
				await process_frame
				var r := _cloth("%s_%02d" % ["on" if up else "off", i / 9] if take == 0 and i % 9 == 0 and i < 110 else "")
				worst.wide = minf(worst.wide, r.wide)
				worst.off = maxf(worst.off, r.off)
				if was != Vector3.INF:
					worst.leap = maxf(worst.leap, was.distance_to(r.hem))
				was = r.hem
				if up and seated < 0 and a.anim.getting_on == null:
					seated = i
				if up and laid < 0 and r.hangs > HANGS and a.rig._ride != null and a.rig._ride.lies > 0.9:
					laid = i
			if up:
				var rest := _cloth("halt" if take == 0 else "")
				if take == 0:
					_ok("CR1", rest.wide >= shoulders * WIDE and rest.hangs >= HANGS and rest.deep <= DEEP and rest.off <= OFF, "halted: %s (his shoulders' cloth %.2f m)" % [_say(rest), shoulders])
					var trot := await _goes(way, &"trot")
					var gallop := await _goes(way, &"gallop")
					_ok("CR2", trot.wide >= shoulders * WIDE and trot.off <= OFF and trot.leap <= LEAP, "at the trot (%.1f m/s): at least %.2f m wide, hem %+.2f m over her croup (%.2f to %.2f), %.1f cm off his back, %.1f cm into her, %.0f mm in a tick" % [trot.speed, trot.wide, trot.high, trot.lo, trot.hi, trot.off * 100.0, trot.deep * 100.0, trot.leap * 1000.0])
					_ok("CR2", gallop.high >= rest.high + LIFTS and gallop.hi - gallop.lo > 0.05 and gallop.wide >= shoulders * WIDE and gallop.leap <= LEAP, "at the gallop (%.1f m/s): at least %.2f m wide, hem %+.2f m (%.2f to %.2f), %.1f cm off his back, %.0f mm in a tick" % [gallop.speed, gallop.wide, gallop.high, gallop.lo, gallop.hi, gallop.off * 100.0, gallop.leap * 1000.0])
					CloakRide.no_air = true
					var still := await _goes(way, &"gallop")
					CloakRide.no_air = false
					_ok("CR5", still.high < rest.high + LIFTS, "planted, no air: at the gallop the hem is at %+.2f m, halted %+.2f" % [still.high, rest.high])
					hb.speed = 0.0
					hb.place(_ground((way[0] as Vector2).x, (way[0] as Vector2).y), float(way[1]))
					await _frames(120)
				else:
					CloakRide.on_nothing = true
					await _frames(90)
					var sunk := _cloth()
					CloakRide.on_nothing = false
					_ok("CR5", sunk.deep > DEEP, "planted, no horse under it: %s" % _say(sunk))
					await _frames(60)
		if take == 0:
			_ok("CR3", worst.wide >= shoulders * WIDE and worst.off <= OFF and worst.leap <= LEAP, "up and down: at least %.2f m wide, %.1f cm off his back at most, %.0f mm in a tick" % [worst.wide, worst.off * 100.0, worst.leap * 1000.0])
			_ok("CR4", seated > 0 and laid >= 0 and laid <= seated + 60, "he sits at tick %d, the cloth lies on her at tick %d" % [seated, laid])
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
		FileAccess.open(_out.path_join("cloth.json"), FileAccess.WRITE).store_string(JSON.stringify(_dump))
	print("CLOAK RIDES: %d of %d" % [_n - _bad, _n])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(_bad)
