extends SceneTree
## A horse is ridden along every road, over every bridge and through every gate of the country, both ways, and is never
## stopped (lane prod-motion): the real ground (pages, sites and their walls, Belorgard's own), the real HorseBody, the stick
## held along the road. Headless.
##   godot --headless --path game --script res://tests/motion/test_ride_roads.gd -- [seeds=1,2,3] [near=x,z,r] [verbose=1]
##
##   ROADS   seed by seed: metres ridden each way and the places she stood for more than 2 s though asked on: none
##   LIP     made-up ground: a sill of 0.4 m at a walk and of 0.6 m at a trot is stepped over, one of 0.9 m jumped at the
##           canter; a higher one refused
##   WAY     a post in the way is gone round with a small turn; held at a long wall or the river she stands as she is held;
##           in a corner she backs a length
## A stop is named with why she refused and the ground before her, so the road can be mended too.

const DT := 1.0 / 60.0
const STOP_S := 2.0
const MOVE_M := 0.5

var _ok_n := 0
var _bad_n := 0
var _near := Vector3.INF
var _loud := false
var _launcher: Node = null
var _asked := true                 # the rider holds forward
var _steered: Array = []           # places where he had to steer round something himself


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")        # the country round Belorgard
	_run.call_deferred()


func _gate(id: String, ok: bool, detail := "") -> void:
	if ok:
		_ok_n += 1
	else:
		_bad_n += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", id, "" if detail == "" else " -- " + detail])


func _run() -> void:
	var seeds := PackedInt32Array([1, 2, 3])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = PackedInt32Array(Array(a.get_slice("=", 1).split(",")).map(func(s: String) -> int: return int(s)))
		elif a.begins_with("near="):
			var q := a.get_slice("=", 1).split_floats(",")
			_near = Vector3(q[0], q[1], q[2])
		elif a == "verbose=1":
			_loud = true
	print("== test_ride_roads ==")
	await _lips()
	if not "only=lips" in OS.get_cmdline_user_args():
		for s: int in seeds:
			await _seed(s)
	print("== test_ride_roads: %d passed, %d failed ==" % [_ok_n, _bad_n])
	quit(1 if _bad_n > 0 else 0)


class Bank extends HorseTerrain:
	var rise := 0.0
	var stair := false
	var flight := false
	var lane := false
	var river := false
	func water_y(p: Vector3) -> float:
		return 1.6 if river and p.x > 10.0 else -INF
	func ground_y(x: float, _z: float) -> float:
		if lane:                                        # half a metre every two metres
			return 0.5 * floorf(maxf(0.0, x - 10.0) / 2.0)
		if flight:                                      # three steps of half a metre, treads of three quarters
			return 0.5 * clampf(floorf((x - 10.0) / 0.75) + 1.0, 0.0, 3.0)
		if stair:                                       # a 30 degree hill of 25 cm cells
			return floorf(maxf(0.0, (x - 10.0) * tan(deg_to_rad(30.0))) / 0.25) * 0.25
		return rise if x >= 10.0 else 0.0
	func inside(_x: float, _z: float) -> bool:
		return true


## She is asked straight on (+x) for `secs`: [where she got to, highest she was above the ground, longest stand s].
func _on(bank: Bank, from: Vector3, yaw: float, dir: Vector3, secs: float, sprint := false, collect := false, then := Vector3.ZERO, then_s := 0.0) -> Array:
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.setup("bramble", bank, false)
	hb.set_physics_process(false)
	hb.place(from, yaw)
	await physics_frame
	var high := 0.0
	var still := 0.0
	var worst := 0.0
	var mark := from
	var off := 0.0
	var drop := 0.0
	var trot_turn := 0.0
	for i in int((secs + then_s) / DT):
		var was := hb.speed
		hb.mode = &"ridden"
		var on := i < int(secs / DT)
		hb.call(&"_step", dir if on else then, sprint, collect, DT, true, _asked)
		drop = maxf(drop, was - hb.speed)
		if not on and i < int(secs / DT) + 30:
			trot_turn = angle_difference(yaw, hb.heading)
		if on:
			off = maxf(off, absf(angle_difference(yaw, hb.heading)))
		high = maxf(high, hb.global_position.y - bank.ground_y(hb.global_position.x, hb.global_position.z))
		if hb.global_position.distance_to(mark) > MOVE_M:
			mark = hb.global_position
			still = 0.0
		else:
			still += DT
			worst = maxf(worst, still)
	var at := hb.global_position
	hb.free()
	return [at, high, worst, off, drop, trot_turn]


func _lips() -> void:
	var b := Bank.new()
	var x := Vector3(1, 0, 0)
	for row: Array in [["0.4 m at a walk", 0.4, false, true, 16.0, true], ["0.6 m at a trot", 0.6, false, false, 8.0, true], ["0.6 m from a stand before it", 0.6, false, false, 5.0, true],
			["0.9 m at the canter, with a jump", 0.9, true, false, 6.0, true], ["1.4 m", 1.4, true, false, 6.0, false]]:
		b.rise = row[1]
		var start := Vector3(8.7 if String(row[0]).contains("stand") else -4.0, 0, 0)
		var r: Array = await _on(b, start, PI * 0.5, x, row[4], row[2], row[3])
		var over := (r[0] as Vector3).x > 12.0
		_gate("LIP %s" % row[0], over == row[5] and (not String(row[0]).contains("jump") or float(r[1]) > 0.12), "%s, %.2f m over the ground at most" % ["over" if over else "not over", r[1]])
	b.rise = 0.0
	b.stair = true
	var up: Array = await _on(b, Vector3(0, 0, 0), PI * 0.5, x, 14.0)
	_gate("LIP a 30 degree hill of cells", (up[0] as Vector3).x > 25.0 and float(up[2]) < 1.0, "%.1f m on, longest stand %.1f s" % [(up[0] as Vector3).x, up[2]])
	b.stair = false
	b.flight = true
	var fl: Array = await _on(b, Vector3(0, 0, 0), PI * 0.5, x, 12.0)
	b.flight = false
	b.flight = true
	var dn: Array = await _on(b, Vector3(18, 1.5, 0), -PI * 0.5, -x, 8.0)
	b.flight = false
	_gate("LIP down the same flight", (dn[0] as Vector3).x < 6.0 and float(dn[2]) < 1.0, "%.1f, longest stand %.1f s" % [(dn[0] as Vector3).x, dn[2]])
	_gate("LIP a flight of three half metre steps", (fl[0] as Vector3).x > 16.0 and float(fl[2]) < 1.0, "%.1f m on, longest stand %.1f s" % [(fl[0] as Vector3).x, fl[2]])
	b.lane = true
	var ln: Array = await _on(b, Vector3(0, 0, 0), PI * 0.5, x, 12.0)
	b.lane = false
	_gate("LIP a lane rising by half metre steps", (ln[0] as Vector3).x > 25.0 and float(ln[2]) < 1.0 and float(ln[3]) < 0.05, "%.1f m on, longest stand %.1f s, turned by %.2f" % [(ln[0] as Vector3).x, ln[2], ln[3]])
	# What stands in the way. A post: round it, hardly turning. A long wall, and water: she stands as she is held, not
	# turning off by herself. Without the rider asking forward: no way round at all.
	var post: Array = await _against(b, [[Vector3(8, 1, 0), Vector3(0.6, 2, 0.6)]], Vector3.ZERO, x, 8.0)
	_gate("WAY a post", (post[0] as Vector3).x > 12.0 and float(post[2]) <= 0.7 and float(post[3]) <= 0.85, "%.1f m on, turned off by %.2f rad at most, longest stand %.1f s" % [(post[0] as Vector3).x, post[3], post[2]])
	# A single trunk at the gallop: she gathers and bends round it, wherever it stands across her (0.6 s: her setting off).
	for off: float in [0.0, 0.3, -0.3, 0.55]:
		var trunk: Array = await _against(b, [[Vector3(22, 2, off), Vector3(0.6, 4, 0.6)]], Vector3.ZERO, x, 6.0, Vector3.ZERO, 0.0, true, 0.35)
		_gate("WAY a trunk at the gallop, %.2f m aside" % off, (trunk[0] as Vector3).x > 25.0 and float(trunk[2]) <= 0.7 and float(trunk[3]) <= 0.85 and float(trunk[4]) < 0.5, "%.1f m on, turned off by %.2f rad at most, longest stand %.1f s, lost %.2f m/s in a tick at most" % [(trunk[0] as Vector3).x, trunk[3], trunk[2], trunk[4]])
	# A long wall at the gallop: she comes to a stand before it, not into it.
	for bad: bool in [false, true]:
		HorseBody.gathers = not bad
		var halt: Array = await _against(b, [[Vector3(22, 1, 0), Vector3(0.4, 2, 40)]], Vector3.ZERO, x, 6.0, Vector3.ZERO, 0.0, true)
		var soft: bool = float(halt[4]) < 2.0 and (halt[0] as Vector3).x > 18.5
		_gate("WAY a long wall at the gallop%s" % (", planted: she does not gather" if bad else ""), soft != bad and (halt[0] as Vector3).x < 22.0, "stands at %.1f of 22, lost %.2f m/s in a tick at most" % [(halt[0] as Vector3).x, halt[4]])
	HorseBody.gathers = true
	# The reins win: as she bends to one side of a trunk he asks her to the other.
	for s: float in [1.0, -1.0]:
		var rein: Array = await _against(b, [[Vector3(16, 2, 0), Vector3(0.6, 4, 0.6)]], Vector3.ZERO, x, 3.0, x.rotated(Vector3.UP, 0.8 * s), 1.5, true, 0.35)
		_gate("WAY the reins win, %s" % ("left" if s > 0.0 else "right"), signf(float(rein[5])) == s and absf(float(rein[5])) > 0.2, "half a second after he asks she is turned by %.2f of %.2f rad" % [rein[5], 0.8 * s])
	var wall: Array = await _against(b, [[Vector3(8, 1, 0), Vector3(0.4, 2, 30)]], Vector3.ZERO, x, 8.0)
	_gate("WAY held at a long wall", (wall[0] as Vector3).x < 8.0 and float(wall[3]) < 0.1 and absf((wall[0] as Vector3).z) < 0.3, "stands at (%.1f, %.1f), turned by %.2f rad" % [(wall[0] as Vector3).x, (wall[0] as Vector3).z, wall[3]])
	b.river = true
	var river: Array = await _against(b, [], Vector3.ZERO, x, 8.0)
	b.river = false
	_gate("WAY held at the river's edge", (river[0] as Vector3).x < 10.0 and float(river[3]) < 0.1, "stands at %.1f of 10, turned by %.2f rad" % [(river[0] as Vector3).x, river[3]])
	_asked = false
	var led: Array = await _against(b, [[Vector3(8, 1, 0), Vector3(0.6, 2, 0.6)]], Vector3.ZERO, x, 6.0)
	_asked = true
	_gate("WAY not asked forward", float(led[3]) < 0.1, "turned by %.2f rad" % float(led[3]))
	# Boards laid on the ground, 0.45 m high: she walks on them, not through them.
	var boards: Array = await _against(b, [[Vector3(9, 0.225, 0), Vector3(6, 0.45, 6)]], Vector3.ZERO, x, 2.6)
	_gate("LIP on a gate's boards", absf((boards[0] as Vector3).x - 9.0) < 2.9 and absf((boards[0] as Vector3).y - 0.45) < 0.03, "at %.1f her feet are at %.2f m, the boards at 0.45" % [(boards[0] as Vector3).x, (boards[0] as Vector3).y])
	await _hoof_gate(b)
	# A corner: asked into it she backs a length, so that turned aside she is out at once.
	var c: Array = await _against(b, [[Vector3(6, 1, 0), Vector3(0.4, 2, 8)], [Vector3(3, 1, 4), Vector3(6, 2, 0.4)]], Vector3(4.6, 0, 2.6), x, 3.0, Vector3(0, 0, -1), 4.0)
	_gate("WAY out of a corner", (c[0] as Vector3).z < -3.0, "asked in for 3 s, then aside for 4 s: at (%.1f, %.1f)" % [(c[0] as Vector3).x, (c[0] as Vector3).z])


## Her hooves on what is under them, posed as she is drawn: half on boards 0.3 m high, across a 0.25 m step of the ground, and
## walking up a ramp of planks. The sole of every foot that is down is measured against what is under it.
func _hoof_gate(b: Bank) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	for w: Array in [[Vector3(4, 0.15, 0), Vector3(4, 0.3, 6), 0.0], [Vector3(20, 0.0, 0), Vector3(8, 0.2, 6), 0.12], [Vector3(-10, 0.1, -3), Vector3(6, 0.2, 6), 0.0]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = w[1]
		cs.shape = bx
		cs.transform = Transform3D(Basis(Vector3.BACK, w[2]), w[0])
		body.add_child(cs)
	root.add_child(body)
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.setup("bramble", b, true)
	hb.set_physics_process(false)
	await physics_frame
	await physics_frame
	for row: Array in [["standing half on boards", Vector3(2.0, 0, 0), 0.0], ["standing across a step", Vector3(10.0, 0, 0), 0.25], ["standing with the feet of one side on boards", Vector3(-10.0, 0, 0), 0.0]]:
		b.rise = row[2]
		hb.mode = &"idle"
		hb.place(row[1], PI * 0.5)
		for _i in 40:
			hb.animate(DT)
		_gate("HOOF %s" % row[0], _off_floor(hb, true) < 0.05, "a sole is %.2f m from what is under it at most" % _off_floor(hb, true))
	# Full tilt onto boards: her fore feet are on them in the tick in which they come over them. Planted: not feeling for them.
	b.rise = 0.0
	for blind: bool in [false, true]:
		hb.place(Vector3(-8.0, 0, 0), PI * 0.5)
		hb.speed = 12.0
		var late := 0.0
		var on := 0
		for _i in 150:
			hb._step(Vector3(1, 0, 0), true, false, DT, true)
			if blind:
				hb._built = false
				hb._built_at = hb.global_position
				hb._built_t = Engine.get_physics_frames()
			var fx := hb.global_position.x + HorseBody.FORE
			if fx > 2.05 and fx < 5.95:
				on += 1
				late = maxf(late, 0.3 - hb._fore_y)
		_gate("HOOF at the gallop onto boards%s" % (", planted: not felt for" if blind else ""), on > 8 and (late < 0.02) != blind, "%d ticks over them, a fore foot %.2f m in the wood at most" % [on, late])
	hb.mode = &"idle"
	hb.place(Vector3(-10.0, 0, 0), PI * 0.5)
	for _i in 40:
		hb.animate(DT)
	# The planted fault, there: her feet left where the clip puts them.
	hb.rig.under.fill(0.0)
	hb.rig.advance(DT, false)
	_gate("HOOF planted", _off_floor(hb, true) > 0.08, "without a height of its own a sole is %.2f m off" % _off_floor(hb, true))
	b.rise = 0.0
	hb.place(Vector3(14.0, 0, 0), PI * 0.5)
	var worst := 0.0
	var steps := 0
	for i in 240:
		hb.mode = &"ridden"
		hb.call(&"_step", Vector3(1, 0, 0), false, true, DT, true, true)
		hb.animate(DT)
		if hb.global_position.x > 15.0 and hb.global_position.x < 23.0:
			worst = maxf(worst, _off_floor(hb))
			steps += 1
	_gate("HOOF walking up a ramp of planks", steps > 60 and worst < 0.12, "%d ticks on it, a foot that is down is %.2f m off at most" % [steps, worst])
	hb.free()
	body.free()


## How far the standing feet are from the floor: all four (`every`: she stands), else of each pair, fore and hind, the
## nearer one (the other is on its way).
func _off_floor(hb: HorseBody, every := false) -> float:
	var m := hb.rig.motion
	var pairs := {}
	for i in m.legs.size():
		var w := hb.rig.global_transform * m.sole_at(i)
		var gap := w.y - float(hb.call(&"_floor_y", w.x, w.z))
		var key := String(m.legs[i].name).left(4) if not every else String(m.legs[i].name)
		pairs[key] = gap if not pairs.has(key) or absf(gap) < absf(float(pairs[key])) else pairs[key]
	var out := 0.0
	for k: String in pairs:
		out = maxf(out, absf(float(pairs[k])))
	return out


## `_on` with walls [[centre, size], ...]; the fourth value: the most she turned from `dir` while asked along it. `then`:
## asked that way for `then_s` afterwards.
func _against(b: Bank, walls: Array, from: Vector3, dir: Vector3, secs: float, then := Vector3.ZERO, then_s := 0.0, sprint := false, round_m := 0.0) -> Array:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	for w: Array in walls:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = w[1]
		cs.shape = bx
		if round_m > 0.0:
			var cy := CylinderShape3D.new()
			cy.radius = round_m
			cy.height = (w[1] as Vector3).y
			cs.shape = cy
		cs.position = w[0]
		body.add_child(cs)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var r: Array = await _on(b, from, atan2(dir.x, dir.z), dir, secs, sprint, false, then, then_s)
	body.free()
	return r


static func _first(p: PackedVector2Array, m: float) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size()):
		out.append(p[i])
		m -= p[i - 1].distance_to(p[i])
		if m <= 0.0:
			break
	return out


## Whether the gap where two ways come near each other is ground one can ride over, not a bank or a house between them.
func _is_way(vw: ValleyWorld, rg: RegionPager, at: Array, a: Vector2, b: Vector2) -> bool:
	at[0] = Vector3(a.x, 0.0, a.y)
	if not await _come(vw, rg, a) or not await _come(vw, rg, b):
		return false
	# Six metres into either way as well: where one runs along the head of a bank and the other along its foot, the step
	# from one to the other is no way however near they are.
	for p: Vector2 in [a, b]:
		for h in 8:
			var q := p + Vector2.from_angle(h * TAU / 8.0) * 3.0
			if q.distance_to(a.lerp(b, 0.5)) < a.distance_to(b) * 0.5 + 3.0 and absf(vw.ground_y_at(q.x, q.y) - vw.ground_y_at(p.x, p.y)) > 2.4:
				return false
	var y := vw.ground_y_at(a.x, a.y)
	var n := maxi(1, ceili(a.distance_to(b) / 1.0))
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var y1 := vw.ground_y_at(p.x, p.y)
		if absf(y1 - y) > 0.8 or absf(y1 - vw.ground_y_at(a.x, a.y)) > 0.45 * k + 0.4:
			return false
		y = y1
	var from := Vector3(a.x, vw.ground_y_at(a.x, a.y) + 1.0, a.y)
	var to := Vector3(b.x, y + 1.0, b.y)
	return from.distance_to(to) < 0.1 or root.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


## The way without its ends that lie inside something (a well, a cave's mouth): she can stand at both.
func _clear_ends(vw: ValleyWorld, rg: RegionPager, at: Array, poly: PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array([poly[0]])
	for i in range(1, poly.size()):
		var n := maxi(1, ceili(poly[i - 1].distance_to(poly[i]) / 3.0))
		for k in range(1, n + 1):
			pts.append(poly[i - 1].lerp(poly[i], float(k) / n))
	var land: Rect2 = (vw.get(&"world_bounds") as Rect2).grow(-9.0)      # a road out of the country is ridden to its bounds
	for end in 2:
		while pts.size() > 3:
			var p := pts[0]
			if not land.has_point(p):
				pts.remove_at(0)
				continue
			at[0] = Vector3(p.x, 0.0, p.y)
			if not await _come(vw, rg, p):
				break
			var q := PhysicsShapeQueryParameters3D.new()
			var s := SphereShape3D.new()
			s.radius = 1.5
			q.shape = s
			q.collision_mask = 1
			q.transform.origin = Vector3(p.x, vw.ground_y_at(p.x, p.y) + 2.0, p.y)
			if root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				break
			pts.remove_at(0)
		pts.reverse()
	return pts


## The world a player gets for this seed: through the launcher and New Journey (the same seed alone, without the journey's
## settings, is another country).
func _journey(s: int) -> LivingValley:
	var tmp := OS.get_user_data_dir().path_join("test_ride_roads")
	DirAccess.make_dir_recursive_absolute(tmp)
	_launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	for k: String in ["parse_cli_on_ready", "auto_quit_on_exit", "enable_menu_backdrop"]:
		_launcher.set(k, false)
	_launcher.set("saves_root", tmp)
	_launcher.set("prefs_dir", tmp)
	root.add_child(_launcher)
	for _i in 5:
		await process_frame
	var found := _launcher.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.has_method("launch_new_world") and n.has_method("set_world_seed"))
	if found.is_empty():
		return null
	var menu := found[0] as Node
	menu.call("start_new_game_flow", 1)
	menu.call("set_world_seed", s)
	await process_frame
	var res: Dictionary = menu.call("launch_new_world")
	if not bool(res.get("ok", true)):
		print("    the journey was refused: ", res)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 180000:
		await process_frame
		var w: Variant = _launcher.get("active_world")
		if w is LivingValley and is_instance_valid(w) and (w as LivingValley).world != null and (w as LivingValley).session != null:
			for _i in 6:
				await process_frame
			return w as LivingValley
	return null


func _seed(s: int) -> void:
	var lv := await _journey(s)
	if lv == null:
		_gate("ROADS seed %d" % s, false, "no journey")
		return
	var vw: ValleyWorld = lv.world
	var rg := vw.region
	if rg == null:
		_gate("ROADS seed %d" % s, false, "no country (set REALM_REGION=1)")
		_launcher.queue_free()
		return
	lv.set_process(false)
	lv.set_physics_process(false)
	lv.player_actor.set_physics_process(false)
	print("    seed %d: %s" % [s, ", ".join(rg.design.settlement_recs.map(func(r: Dictionary) -> String: return "%s at %s" % [r.get("name", ""), r["pos"]]))])
	if "only=entrances" in OS.get_cmdline_user_args():
		for run: Variant in rg.site_runs:
			var rect: Rect2 = run.rect
			for id: Variant in rg.design.road_splines:
				var pl: PackedVector2Array = rg.design.road_splines[id]
				for k in range(1, pl.size()):
					if rect.grow(1.0).intersects(Rect2(pl[k - 1], Vector2.ZERO).expand(pl[k])) and Geometry2D.get_closest_point_to_segment(rect.get_center(), pl[k - 1], pl[k]).distance_to(rect.get_center()) < rect.size.length() * 0.5:
						print("    CROSSES road %s, point %d of %d, %s: %s" % [id, k, pl.size(), pl[k].snappedf(0.1), str((run.st as Dictionary).get("id", run.st.get("name", ""))) + " " + str(rect)])
						break
		lv.prepare_for_teardown()
		_launcher.queue_free()
		for _i in 4:
			await process_frame
		return
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.setup("bramble", HorseTerrain.new(vw), false)
	hb.set_physics_process(false)
	hb.mode = &"idle"
	var at := [Vector3.ZERO]
	rg.focus_fn = func() -> Array[Vector3]: return [at[0]] as Array[Vector3]
	var routes: Array = []                       # [name, points]
	for id: Variant in rg.design.road_splines:
		routes.append(["road %s" % str(id), rg.design.road_splines[id]])
	for rec: Dictionary in rg.design.settlement_recs:
		var k := 0
		for st: Dictionary in rec["streets"]:
			routes.append(["%s street %d" % [rec.get("name", rec["hamlet_id"]), k], st["points"]])
			k += 1
	# Where one way goes over into another (the ride tool joins what lies within 14 m): twenty-five metres of each.
	var joins: Array = []
	for i in routes.size():
		for j in range(i + 1, routes.size()):
			for a_end in 2:
				var a := (routes[i][1] as PackedVector2Array).duplicate()
				if a_end == 0:
					a.reverse()
				var b := routes[j][1] as PackedVector2Array
				var near := -1
				for k in b.size():
					if a[-1].distance_to(b[k]) < 14.0 and (near < 0 or a[-1].distance_to(b[k]) < a[-1].distance_to(b[near])):
						near = k
				if near < 0:
					continue
				if String(routes[i][0]).contains("street") and String(routes[j][0]).contains("street"):
					continue                      # two streets side by side are not a way from one to the other
				var tail := b.slice(near)
				if tail.size() < 2:
					tail = b.slice(0, near + 1)
					tail.reverse()
				a.reverse()
				var head := _first(a, 25.0)
				head.reverse()
				joins.append(["%s to %s" % [routes[i][0], routes[j][0]], head + _first(tail, 25.0), head[-1], tail[0]])
	routes.append_array(joins)
	var metres := 0.0
	var stops: Array = []
	var short := 0
	_steered.clear()
	for r: Array in routes:
		var poly := r[1] as PackedVector2Array
		if poly.size() < 2 or (_near != Vector3.INF and not Array(poly).any(func(p: Vector2) -> bool: return p.distance_to(Vector2(_near.x, _near.y)) < _near.z)):
			continue
		if _near != Vector3.INF:
			var cut := PackedVector2Array()
			for p: Vector2 in poly:
				if p.distance_to(Vector2(_near.x, _near.y)) < _near.z:
					cut.append(p)
			poly = cut
		if r.size() > 2 and not await _is_way(vw, rg, at, r[2], r[3]):
			continue
		poly = await _clear_ends(vw, rg, at, poly)
		if poly.size() < 4:
			continue
		var back := poly.duplicate()
		back.reverse()
		for way: Array in [["out", poly], ["back", back]]:
			var got: Array = await _ride(vw, rg, hb, at, way[1])
			metres += got[0]
			for st: String in got[1]:
				stops.append("%s %s: %s" % [r[0], way[0], st])
				print("    STOP %s" % stops[-1])
			short += 0 if got[2] else 1
	_gate("ROADS seed %d" % s, stops.is_empty() and short == 0 and (metres > 1000.0 or _near != Vector3.INF),
		"%d ways, %.0f m ridden, %d stops of more than %.0f s, %d ways not ended; the rider steered round something at %d places: %s" % [routes.size() * 2, metres, stops.size(), STOP_S, short, _steered.size(), str(_steered.slice(0, 12))])
	hb.free()
	lv.prepare_for_teardown()
	_launcher.queue_free()
	for _i in 4:
		await process_frame


## [metres, stops, whether the end was reached]
func _ride(vw: ValleyWorld, rg: RegionPager, hb: HorseBody, at: Array, poly: PackedVector2Array) -> Array:
	var stops: Array = []
	var p := poly[0]
	at[0] = Vector3(p.x, 0.0, p.y)
	if not await _come(vw, rg, p):
		return [0.0, ["the ground at %s never came" % p], false]
	var d0 := (poly[1] - poly[0]).normalized()
	hb.place(Vector3(p.x, vw.ground_y_at(p.x, p.y), p.y), atan2(d0.x, d0.y))
	var goal := 1
	var metres := 0.0
	var mark := p
	var still := 0.0
	var ticks := 0
	var steer_t := 0.0
	var side := 1.0
	var tried := false
	var told := false
	var length := 0.0
	for i in poly.size() - 1:
		length += poly[i].distance_to(poly[i + 1])
	while ticks < int((length / 2.0 + 30.0) / DT):
		var here := Vector2(hb.global_position.x, hb.global_position.z)
		at[0] = hb.global_position
		while goal < poly.size() - 1:
			# round a hairpin he rides it out to its point; elsewhere he looks on a little earlier
			var bend := absf((poly[goal] - poly[goal - 1]).angle_to(poly[goal + 1] - poly[goal]))
			if here.distance_to(poly[goal]) >= (5.0 if bend < 0.9 else 1.8):
				break
			goal += 1
		if goal == poly.size() - 1 and here.distance_to(poly[goal]) < 4.0:
			return [metres, stops, true]
		var dir := (poly[goal] - here).normalized()
		# What a rider does when she stands before something wide: he steers, to the side that is open.
		if still > 0.8 and steer_t <= 0.0:
			steer_t = 1.6
			side = -side if tried else side
			tried = true
			var f := here.snappedf(0.1)
			if _steered.is_empty() or (_steered[-1] as Vector2).distance_to(f) > 8.0:
				_steered.append(f)
		if steer_t > 0.0:
			steer_t -= DT * 6.0
			dir = dir.rotated(side * (1.2 if still < 1.6 else 1.9))
		else:
			tried = tried and still > 0.3
		var on := here + dir * minf(14.0, here.distance_to(poly[goal]))
		if not _live(vw, rg, on) or not _live(vw, rg, here):
			if not await _come(vw, rg, on):
				return [metres, stops + ["the ground at %s never came" % on], false]
		for _k in 6:
			hb.mode = &"ridden"
			hb.refusal = &""
			hb.call(&"_step", Vector3(dir.x, 0.0, dir.y), false, false, DT, true, true)
			ticks += 1
			var now := Vector2(hb.global_position.x, hb.global_position.z)
			metres += now.distance_to(here)
			here = now
			if here.distance_to(mark) > MOVE_M:
				mark = here
				still = 0.0
			else:
				still += DT
		if (_loud or here.distance_to(Vector2(-466, 43)) < 26.0 or here.distance_to(Vector2(110, 19)) < 9.0) and still > 0.35 and not told:
			told = true
			print("    stand ", _what(vw, hb, here, dir))
		elif still < 0.1:
			told = false
		if still > STOP_S:
			stops.append(_what(vw, hb, here, dir))
			still = 0.0
			# set down past it, as the ride tool does
			var q := here
			var left := 7.0
			while left > 0.0 and goal < poly.size():
				var step := minf(left, q.distance_to(poly[goal]))
				q = q.move_toward(poly[goal], step)
				left -= maxf(step, 0.01)
				if q.distance_to(poly[goal]) < 0.05:
					if goal == poly.size() - 1:
						break
					goal += 1
			await _come(vw, rg, q)
			hb.place(Vector3(q.x, vw.ground_y_at(q.x, q.y), q.y), atan2((poly[goal] - q).x, (poly[goal] - q).y))
			mark = q
		if ticks % 60 == 0:
			await process_frame
	return [metres, stops, false]


## The ground at `p` is there, and so is every site near it: one still being set down has a fence round its whole footprint
## (RegionPager._site_fence), which may lie over the road. This ride goes six times faster than life and would meet them.
func _live(vw: ValleyWorld, rg: RegionPager, p: Vector2) -> bool:
	for run: Variant in rg.site_runs:
		if run.fence != null and is_instance_valid(run.fence) and (run.rect as Rect2).grow(8.0).has_point(p):
			return false
	return vw.ground_live_at(p.x, p.y) if ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p) else rg.collision_live(p.x, p.y)


func _come(vw: ValleyWorld, rg: RegionPager, p: Vector2) -> bool:
	var t0 := Time.get_ticks_msec()
	while not _live(vw, rg, p):
		if Time.get_ticks_msec() - t0 > 120000:
			return false
		await process_frame
	await physics_frame
	return true


func _what(vw: ValleyWorld, hb: HorseBody, here: Vector2, dir: Vector2) -> String:
	var f := Vector2(hb.forward().x, hb.forward().z)
	var row := PackedStringArray()
	var y0 := vw.ground_y_at(here.x, here.y)
	for k in 13:
		var q := here + f * (k * 0.25)
		row.append("%.2f" % (vw.ground_y_at(q.x, q.y) - y0))
	var why := "%s (last refused: %s)" % [hb.refusal if hb.refusal != &"" else &"nothing now", hb.refusal_was]
	var hit := ""
	var space := hb.get_world_3d().direct_space_state
	for side: float in [0.0, -0.42, 0.42]:
		var a := hb.global_position + Vector3(f.y, 0.0, -f.x) * side
		a.y = maxf(a.y, vw.ground_y_at(a.x, a.z)) + HorseBody.WALL_RAY_Y
		var b := Vector3(a.x + f.x * 1.8, 0.0, a.z + f.y * 1.8)
		b.y = vw.ground_y_at(b.x, b.z) + HorseBody.WALL_RAY_Y
		var res := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
		if not res.is_empty():
			hit += ", %.1f to her side: %s %.2f m on, normal %s" % [side, (res["collider"] as Node).get_path(), a.distance_to(res["position"]), (res["normal"] as Vector3).snappedf(0.01)]
	return "at (%.1f, %.1f, y %.2f) heading %s to %s: %s; ground each 0.25 m on %s%s" % [here.x, here.y, y0, f.snappedf(0.01), dir.snappedf(0.01), why, " ".join(row), hit]
