extends "res://scenes/valley/dg/tests/test_dg_ways_ground_e2e.gd"
## Lane DG, what a hole is to everything else that moves (docs/cloud/dg/EARTH.md), in the valley of a New Journey.
##   HO1  a shot loosed inside a pit stops in its wall, below the grass, and one from above in its floor (planted: with the
##        plot's floor taken away it flies on)
##   HO2  the horse: a deep trench stops her at its edge (planted: by the ground as it was she would run on), a shallow one she
##        goes down into with her feet on its floor, and comes out of (planted: without the scramble she stays in it)
##   HO3  water: a deep ditch from the river is swum in, and its floor holds the swimmer; a pit beside the river, not joined
##        to it, is dry and he stands in it
##   HO4  the main thread: eight plots open, two hundred strokes: taking a finished job and starting one stay under 4 ms.
##        DG_HITCH_MS sets another bound for a crowded machine
##   HO5  a passage under whole turf: over it one walks, in it one walks, and it is not "under the ground"
##   HO6  zero script errors
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_hold_e2e.gd

const Clock := preload("res://scenes/valley/dg/tests/dg_clock.gd")

var e: ValleyEarth = null
var _taken: Array[Vector3] = []      # ground that turned out to have something built on it


func _run() -> void:
	print("== lane DG: what a hole is to the rest ==")
	var j: Dictionary = await LJ.begin(self, "dg_hold")
	v = j.get("v")
	launcher = j.get("launcher")
	_ok("BOOT", "New Journey reaches the walked valley", bool(j.get("ok", false)) and ways() != null, String(j.get("error", "")))
	if v == null:
		await _finish()
		quit(_failed)
		return
	v.enable_autosave = false
	slot = v.local_slot
	e = ValleyEarth.of(v)
	await frames(60)
	await close_all()
	await wait_until(9, 16)
	ValleyEarth.own_clock = true
	var at := await _ground(7.0)
	_ok("BOOT", "there is open ground", at.is_finite(), str(at))
	if at.is_finite():
		await _hitch(at)
		await _shots(at)
		await _passage(at)
	at = await _ground(6.0, at, 0.55)                  # level: a ledge that rises with the land is more than she can climb
	if at.is_finite():
		await _horse(at)
	await _wet()
	_ok("HO6", "zero script errors", trap.count == 0, "\n".join(trap.lines))
	await _finish()
	print("DG_HOLD_E2E_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(_failed)


## Level ground nobody minds for `r` metres round, far from `not_near`.
func _ground(r: float, not_near := Vector3.INF, rise := 1.3) -> Vector3:
	for _i in 12:
		var at := _open_ground(r, not_near, rise)
		if not at.is_finite():
			return at
		await put(at + Vector3(0, 0.1, 0))
		await frames(90)
		if _nothing_built(Vector2(at.x, at.z)):       # what is built has a body only when he has been there a while
			return at
		_taken.append(at)
	return Vector3.INF


func _open_ground(r: float, not_near := Vector3.INF, rise := 1.3) -> Vector3:
	for ring in range(75, 230, 5):
		for a in 28:
			var p := Vector2.from_angle(TAU * float(a) / 28.0) * float(ring)
			if _taken.any(func(t: Vector3) -> bool: return p.distance_to(Vector2(t.x, t.z)) < 6.0):
				continue
			if not_near.is_finite() and p.distance_to(Vector2(not_near.x, not_near.z)) < 30.0:
				continue
			var hr := v.world.height_range_at(p.x, p.y, r, r)
			if hr.y - hr.x > rise:
				continue
			var ok := true
			ValleyWorks.of(v)._keep_at = Vector2(INF, INF)
			ValleyWorks.of(v)._gather_keep(p)
			for i in range(-3, 4):
				for k in range(-3, 4):
					if ok:
						var q := p + Vector2(float(i), float(k)) * r / 3.0
						var c := Vector3i(floori(q.x * 4.0), e.ledger.base_top(floori(q.x * 4.0), floori(q.y * 4.0)) - 1, floori(q.y * 4.0))
						ok = bool(e.may_dig(slot, c)["ok"]) and ValleyWorks.of(v).land_why(slot, q) == ""
			if ok and _nothing_built(p):
				return Vector3(p.x, v.world.natural_y_at(p.x, p.y), p.y)
	return Vector3.INF


## Whether nothing built (a fold, a fence, a stall) stands within nine metres: the shots, the passage and the strokes go so far.
func _nothing_built(p: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(18.0, 6.0, 18.0)
	q.shape = box
	q.transform.origin = Vector3(p.x, v.world.natural_y_at(p.x, p.y) + 1.0, p.y)
	q.collision_mask = 1
	for hit: Dictionary in v.world.get_world_3d().direct_space_state.intersect_shape(q, 32):
		if hit["collider"] is StaticBody3D and not ValleyEarth._is_ground(hit["collider"]):
			return false
	return true


func _box(p: Vector3, hx: float, hz: float, deep: float) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in range(floori((p.x - hx) * 4.0), floori((p.x + hx) * 4.0)):
		for z in range(floori((p.z - hz) * 4.0), floori((p.z + hz) * 4.0)):
			for y in range(floori((p.y - deep) * 4.0), e.ledger.base_top(x, z)):
				out.append(Vector3i(x, y, z))
	return out


func _hitch(at: Vector3) -> void:
	await put(at + Vector3(0, 0.1, 0))
	print("    %s: %s" % [str(at), _under(at)])
	var from := e._open.size()
	for i in range(-1, 2):
		for k in range(-1, 2):
			e.warm(EarthLedger.cell_of(at + Vector3(float(i) * 8.0, -0.1, float(k) * 8.0)))
	while e.busy():
		await process_frame
	print("    opened: %s" % str(e.stats))
	var opening := maxi(int(e.stats["swap_us_max"]), int(e.stats["start_us_max"]))
	e.stats["swap_us_max"] = 0
	e.stats["start_us_max"] = 0
	e.stats["by"] = {}
	var worst := 0
	var n := 0
	var held: Array[int] = []
	var most := 0
	var noise := 0
	for i in 200:
		var g := Vector2.from_angle(float(i) * 2.399) * (0.5 + 5.5 * sqrt(float(i) / 200.0))
		var x := floori((at.x + g.x) * 4.0)
		var z := floori((at.z + g.y) * 4.0)
		var cells: Array[Vector3i] = []
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			cells.append(Vector3i(x + d.x, e.ledger.top(x + d.x, z + d.y) - 1, z + d.y))
		var t0 := Clock.usec()
		n += (e.dig(slot, cells, &"spade")["cells"] as Array).size()
		worst = maxi(worst, Clock.usec() - t0)
		await process_frame
		held.append(maxi(int(e.stats["swap_us_max"]), int(e.stats["start_us_max"])))
		e.stats["swap_us_max"] = 0
		e.stats["start_us_max"] = 0
		most = maxi(most, held[-1])
		t0 = Clock.usec()                  # the machine's own noise: the same sum, never the same time
		var k := 0
		for q in 12000:
			k += q & 7
		noise = maxi(noise, Clock.usec() - t0)
	while e.busy():
		await process_frame
	var ms := float(OS.get_environment("DG_HITCH_MS")) if OS.get_environment("DG_HITCH_MS") != "" else 4.0
	# Handing a job to the engine's pool waits for the pool's own lock: with the country's workers on every core of a small box
	# that alone is 0 to 28 ms, whoever asks. It is told, not judged, here; what the digging does itself keeps its 4 ms.
	print("    the pool took a job in %d us at most" % int(e.stats["pool_us_max"]))
	_ok("HO4", "opening eight plots and more holds the main thread shortly", opening < ms * 1000.0 and e._open.size() >= 9, "%d us; %d plots, %d were open before" % [opening, e._open.size() - from, from])
	most = maxi(most, maxi(int(e.stats["swap_us_max"]), int(e.stats["start_us_max"])))
	held.sort()
	_ok("HO4", "two hundred strokes: each job taken and started in time", n > 400 and most < ms * 1000.0, "%d cells; median frame %d us, 95 of 100 under %d us, longest %d us; a stroke itself %d us at most; a sum of about half a millisecond took up to %d us; worker job %.0f ms; %s"
		% [n, held[held.size() / 2], held[held.size() * 95 / 100], most, worst, noise, e.stats["job_ms_max"], str(e.stats["by"])])


func put(at: Vector3) -> void:
	v.world.teleport_player(v.player_actor, at)
	await frames(10)


func _shoot(from: Vector3, dir: Vector3) -> Dictionary:
	var p := RangedArrowProjectile.create_launched(from, dir * 30.0)
	p.exclude_rids = [v.player_actor.get_rid()]
	v.world.add_child(p)
	var hit := {}
	p.impacted.connect(func(h: Dictionary) -> void: hit.merge(h))
	for _i in 60:
		if not hit.is_empty():
			break
		await physics_frame
	p.queue_free()
	return hit


func _under(p: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x + 0.1, p.y + 3.0, p.z + 0.1), Vector3(p.x + 0.1, p.y - 8.0, p.z + 0.1), 1)
	var r := v.world.get_world_3d().direct_space_state.intersect_ray(q)
	return "none" if r.is_empty() else "%.2f on %s" % [(r["position"] as Vector3).y, str((r["collider"] as Node).get_path()).right(120)]


func _shots(at: Vector3) -> void:
	var c := at + Vector3(0.0, 0.0, -2.0)
	var dug := e.dig(slot, _box(c, 1.0, 1.0, 1.75), &"pick")
	await settle_ground()
	print("    the pit at %s: ok %s '%s', %d cells; ground %.2f, nature's %.2f, the ray's floor %s; busy %s" % [str(c), dug.get("ok"), dug.get("reason", ""), (dug.get("cells", []) as Array).size(), e.ground_y(c.x + 0.1, c.z + 0.1), v.world.natural_y_at(c.x + 0.1, c.z + 0.1), _under(c), e.busy()])
	var fl := e.ground_y(c.x + 0.1, c.z + 0.1)
	var from := Vector3(c.x + 0.1, fl + 0.7, c.z + 0.1)
	var h := await _shoot(from, Vector3(1, 0, 0))
	var to: Vector3 = h.get("position", Vector3.INF)
	_ok("HO1", "a shot in the pit stops in its wall", to.is_finite() and absf(to.x - (floorf((c.x + 1.0) * 4.0) * 0.25)) < 0.05 and to.y < at.y - 0.3, "at %s, %.2f m under the grass" % [str(to), at.y - to.y])
	var h2 := await _shoot(Vector3(c.x + 0.1, at.y + 2.0, c.z + 0.1), Vector3(0, -1, 0))
	_ok("HO1", "one from above in its floor", absf((h2.get("position", Vector3.INF) as Vector3).y - fl) < 0.05, str(h2.get("position")))
	for p: Vector2i in e._nodes:
		(e._nodes[p]["body"] as StaticBody3D).collision_layer = 0
	await frames(3)
	var h3 := await _shoot(from, Vector3(1, 0, 0))
	_ok("HO1", "planted: without the plot's walls it flies on", h3.is_empty() or (h3["position"] as Vector3).distance_to(to) > 1.0, str(h3.get("position")))
	for p: Vector2i in e._nodes:
		(e._nodes[p]["body"] as StaticBody3D).collision_layer = 1
	await frames(3)


func _passage(at: Vector3) -> void:
	# From the pit eastward, six cells high under two metres of ground, over a plot's border.
	var c := at + Vector3(0.0, 0.0, -2.0)
	var fl := floori(e.ground_y(c.x + 0.1, c.z + 0.1) * 4.0)
	var cells: Array[Vector3i] = []
	for x in range(floori((c.x + 1.0) * 4.0), floori((c.x + 7.0) * 4.0)):
		for z in range(floori(c.z * 4.0) - 2, floori(c.z * 4.0) + 2):
			for y in range(fl - 4, fl + 3):
				if y < e.ledger.base_top(x, z) - 1:
					cells.append(Vector3i(x, y, z))
	e.dig(-1, cells, &"pick")
	await settle_ground()
	var end := Vector3((c.x + 6.0), float(fl - 4) * 0.25 + 0.05, c.z)
	await put(end)
	await frames(90)
	var p := v.player_actor.global_position
	_ok("HO5", "he stands in a passage under whole turf and is let be", p.distance_to(end) < 0.6 and e.dug_depth(p.x, p.z) == 0.0 and v.world.out_of_world(p) == "", "%s of %s" % [str(p), str(end)])
	var top := Vector3(end.x, at.y + 1.6, end.z)
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 12.0, 1)
	var r := v.world.get_world_3d().direct_space_state.intersect_ray(q)
	_ok("HO5", "and the turf over his head carries", not r.is_empty() and absf((r["position"] as Vector3).y - v.world.ground_y_at(end.x, end.z)) < 0.3, "%s on %s; the ground there %.2f, the step %.2f" % [str(r.get("position")), str(r.get("collider")), v.world.ground_y_at(end.x, end.z), float(e.ledger.base_top(floori(end.x * 4.0), floori(end.z * 4.0))) * 0.25])
	await put(at + Vector3(0, 0.1, 3.0))


class Whole extends HorseTerrain:
	func ground_y(x: float, z: float) -> float:
		return float(world.call(&"natural_y_at", x, z))
	func dug(_x: float, _z: float) -> bool:
		return false


## Rides her along +x from `from` for `secs`, by the reins' own call.
func _ride(hb: HorseBody, from: Vector3, secs: float, dir := Vector3(1, 0, 0)) -> void:
	hb.place(from, atan2(-dir.x, -dir.z))
	hb.speed = 0.0
	for _i in int(secs * 60.0):
		hb._step(dir, false, false, 1.0 / 60.0, true)


func _horse(at: Vector3) -> void:
	var m := ValleyMounts.of(v)
	_ok("HO2", "the stable's horse is there", m != null)
	if m == null:
		return
	m.grant_horse(slot)
	var hb := m.body(slot)
	hb.set_physics_process(false)
	var from := at + Vector3(-5.0, 0.0, 0.0)
	e.dig(slot, _box(at + Vector3(1.0, 0, 0), 1.0, 2.5, 2.25), &"pick")
	await settle_ground()
	_ride(hb, from, 9.0)
	var stop := hb.global_position.x
	var ter := hb.terrain
	hb.terrain = Whole.new(v.world)
	_ride(hb, from, 9.0)
	var on := hb.global_position.x
	hb.terrain = ter
	_ok("HO2", "a trench two metres deep stops her at its edge", stop < at.x + 0.3 and stop > from.x + 2.0, "%.1f m on, the edge at %.1f" % [stop - from.x, at.x - from.x])
	_ok("HO2", "planted: by the ground as it was she runs on", on > at.x + 2.0, "%.1f m on" % (on - from.x))
	# Filled to within a metre of the ledge before her: the land may rise a little there, and a metre is what she climbs.
	var lip := e.ground_y(at.x + 2.6, at.z)
	for c: Vector3i in _box(at + Vector3(1.0, 0, 0), 1.0, 2.5, 2.25):
		if float(c.y + 1) * 0.25 <= lip - 0.75:
			e.ledger.set_cell(c, EarthStrata.SET_EARTH)
			e._touch(c)
	await settle_ground()
	var mid := at + Vector3(1.0, 0, 0)
	hb.place(Vector3(mid.x, e.ground_y(mid.x, mid.z), mid.z), -PI * 0.5)
	_ok("HO2", "in a shallow one her feet are on its floor", hb.global_position.y < at.y - 0.5 and absf(hb.global_position.y - e.ground_y(mid.x, mid.z)) < 0.05, "%.2f m down" % (at.y - hb.global_position.y))
	_ride(hb, hb.global_position, 9.0)
	var free := hb.global_position.x
	HorseBody.scramble = false
	_ride(hb, Vector3(mid.x, e.ground_y(mid.x, mid.z), mid.z), 9.0)
	var stuck := hb.global_position.x
	HorseBody.scramble = true
	_ok("HO2", "and she scrambles out of it", free > at.x + 2.5, "%.1f m on; the floor %.2f, the ledge before her %.2f" % [free - mid.x, e.ground_y(mid.x, mid.z), e.ground_y(at.x + 2.6, mid.z)])
	_ok("HO2", "planted: without the scramble it is a trap", stuck < at.x + 2.5, "%.1f m on" % (stuck - mid.x))
	hb.set_physics_process(true)


func _wet() -> void:
	var bank := _bank()
	_ok("HO3", "a bank to dig from is found", not bank.is_empty(), str(bank))
	if bank.is_empty():
		return
	var p: Vector2 = bank.p
	var d: Vector2 = bank.d
	var lvl: float = bank.level
	var side := Vector2(-d.y, d.x)
	# A pit first, a step from the river and a bank between.
	var pit := p + d * 3.0 + side * 0.0
	var cells: Array[Vector3i] = []
	for x in range(-4, 4):
		for z in range(-4, 4):
			var col := Vector2i(floori(pit.x * 4.0) + x, floori(pit.y * 4.0) + z)
			for y in range(floori((lvl - 2.0) * 4.0), e.ledger.base_top(col.x, col.y)):
				cells.append(Vector3i(col.x, y, col.y))
	EarthWaysEarth.dig(v, -1, cells, &"pick")
	await settle_ground()
	await frames(60)
	await put(Vector3(pit.x, e.ground_y(pit.x, pit.y) + 0.1, pit.y))
	await frames(60)
	var a := v.player_actor
	_ok("HO3", "a pit beside the river and not joined to it is dry; he stands on its floor under the river's level", _water(pit) == -INF and not a.is_swimming and a.global_position.y < lvl - 1.5
		and absf(a.global_position.y - e.ground_y(a.global_position.x, a.global_position.z)) < 0.15, "%.2f, level %.2f" % [a.global_position.y, lvl])
	# Now the bank is cut through.
	var cut: Array[Vector3i] = []
	for i in range(-2, 14):
		for k in range(-4, 4):
			var q := p + d * float(i) * 0.25 + side * float(k) * 0.25
			var col2 := Vector2i(floori(q.x * 4.0), floori(q.y * 4.0))
			for y in range(floori((lvl - 2.0) * 4.0), e.ledger.base_top(col2.x, col2.y)):
				cut.append(Vector3i(col2.x, y, col2.y))
	EarthWaysEarth.dig(v, -1, cut, &"pick")
	await settle_ground()
	await frames(150)
	_ok("HO3", "cut through to the river it is swum in", is_equal_approx(_water(pit), lvl) and a.is_swimming, "water %.2f, he at %.2f, swimming %s" % [_water(pit), a.global_position.y, a.is_swimming])
	var low := INF
	for _i in 90:
		a.swim_vertical = -1.0
		await physics_frame
		low = minf(low, a.global_position.y)
	var fl := e.ground_y(pit.x, pit.y)
	_ok("HO3", "and its floor holds the diver", low > fl - 0.1 and low < lvl - 0.9, "lowest %.2f, floor %.2f, level %.2f" % [low, fl, lvl])
	a.swim_vertical = 0.0
