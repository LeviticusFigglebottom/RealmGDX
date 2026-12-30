extends SceneTree
## A horse's step asks the ground by a short way (HorseTerrain.prepare_step, 27 December: fields read directly, whole discs taken for dry).
## Every answer of the short way is the full one (_bears, _wet: each thing asked in turn), to the millimetre, over the whole basin, its bridge, decks, river and borders:
##   HG1  the ground, the water, the road, where her hooves are
##        and a disc taken for clear holds no water, no bridge and no deck, and its ground is the field's
##   HG3  after ground was dug (a pit where the disc was clear) both are still so. The pit is seen by the ledger's own count (EarthLedger._top_ver)
##   HG5  the same over the open country's bridges and a ford, where its ground stands built
##   HG4  she trots over the stone bridge on its deck (26 to 28 December's numbers for it lay 32 m beside it: she took the river's bed for ground)
##   godot --headless --path game --script res://mounts/tests/test_horse_ground.gd

const VALLEY := "res://scenes/valley/living_valley.tscn"
const DRAFT := 1.15

var _bad := 0


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_bad += 0 if c else 1


func _same(a: float, b: float) -> bool:
	return a == b or absf(a - b) < 0.001


## What bears a body at (x, z), asked of each thing in turn and by no short way (the valley's own answers were shortened in the same days).
func _bears(w: ValleyWorld, x: float, z: float) -> float:
	var ey := w.earth.changed_y(x, z) if w.earth != null else NAN
	if not is_nan(ey):
		return ey
	if not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(x, z)) and w.region != null:
		var f := w.region.page_field(x, z)
		return maxf(f.surface_at(x, z) if f != null else w.region.design.sample_height(x, z), w.region.design.deck_y_at(x, z))
	var y := maxf(w.landscape.sample_grid_height(x, z), w.landscape.sample_bridge_deck_y(x, z))
	if w.landscape.sample_bridge_deck_y(x, z) == -INF:
		for d: Dictionary in w.landscape.site_plan.decks:
			if (d["rect"] as Rect2).has_point(Vector2(x, z)):
				return maxf(y, float(d["y"]))
	return y


## The water over (x, z), likewise.
func _wet(w: ValleyWorld, x: float, z: float) -> float:
	var dw := EarthWaysDitch.water_y(w, x, z)
	if dw > -INF:
		return dw
	if not w.world_bounds.has_point(Vector2(x, z)):
		return -INF
	if w.region != null:
		if not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(x, z)):
			return w.region.water_y(x, z)
		var reach := w.region.reach_water_y(x, z)
		if reach > -INF:
			return reach
	if w.landscape._query_river_info(x, z).x > 1.5:
		return -INF
	var bed := w.landscape.sample_grid_height(x, z)
	if z < -176.0:
		return 10.95 if bed < 10.9 else -INF
	return w.water_level if bed < w.water_level - 0.08 else -INF


## The full answers against the short way's at `at`, asked from a step taken there.
func _differs(w: ValleyWorld, t: HorseTerrain, at: Vector2) -> String:
	var g := _bears(w, at.x, at.y)
	var wy := _wet(w, at.x, at.y)
	var own := w.stand_y_at(at.x, at.y)
	var foot := maxf(g, wy - DRAFT) if is_finite(wy) else g
	t.prepare_step(at.x, at.y)
	var out := "" if _same(own, g) and _same(w.query_water_y(Vector3(at.x, g, at.y)), wy) else " THE VALLEY ITSELF %.3f for %.3f" % [own, g]
	if not _same(t.ground_y(at.x, at.y), g):
		out += " ground %.3f for %.3f" % [t.ground_y(at.x, at.y), g]
	if not _same(t.water_y_xyz(at.x, g, at.y), wy) or not _same(t.water_y(Vector3(at.x, g, at.y)), wy):
		out += " water %.3f for %.3f" % [t.water_y_xyz(at.x, g, at.y), wy]
	if not _same(t.foot_y(at.x, at.y, DRAFT), foot):
		out += " foot %.3f for %.3f" % [t.foot_y(at.x, at.y, DRAFT), foot]
	if t.on_road(at.x, at.y) != (w.road_edge_at(at.x, at.y) <= 0.0):
		out += " road"
	var clear := t._step_clear_vf
	t.finish_step()
	if not _same(t.ground_y(at.x, at.y), g) or not _same(t.foot_y(at.x, at.y, DRAFT), foot):
		out += " (between steps)"
	if clear != null:
		_discs += 1
		for i in 24:
			var q := at + Vector2.from_angle(float(i) * 2.399) * 17.9 * sqrt(float(i + 1) / 24.0)
			var qg := _bears(w, q.x, q.y)
			if not _same(clear.surface_at(q.x, q.y), qg) or is_finite(_wet(w, q.x, q.y)):
				out += " disc: %s is %.3f, water %.2f" % [q, qg, _wet(w, q.x, q.y)]
				break
	return "" if out == "" else "%s%s" % [at.snappedf(0.1), out]


var _discs := 0


func _sweep(w: ValleyWorld, t: HorseTerrain, pts: PackedVector2Array) -> Array[String]:
	var bad: Array[String] = []
	_discs = 0
	for p in pts:
		var d := _differs(w, t, p)
		if d != "":
			bad.append(d)
	return bad


## He is set down at `p`, and the ground round it is built.
func _come(lv: LivingValley, p: Vector2) -> bool:
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, lv.world.stand_y_at(p.x, p.y), p.y))
	lv.player_actor.velocity = Vector3.ZERO
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000:
		await physics_frame
		var up := not lv.world.is_held(lv.player_actor)
		for c: Vector2 in [Vector2(-24, -24), Vector2(24, -24), Vector2(-24, 24), Vector2(24, 24), Vector2.ZERO]:
			up = up and lv.world.region.page_field(p.x + c.x, p.y + c.y) != null
		if up:
			return true
	return false


## HG5: the open country, where its ground stands built: over its bridges and their ends, a ford, a village.
func _country(lv: LivingValley, w: ValleyWorld, t: HorseTerrain, rng: RandomNumberGenerator) -> void:
	if w.region == null:
		_ok("HG5", false, "no open country")
		return
	var dz: RegionDesign = w.region.design
	var at: Array = []
	for bg: Dictionary in dz.bridges:
		var p: Vector2 = bg["pos"]
		if maxf(absf(p.x), absf(p.y)) > 300.0 and at.size() < 3:
			at.append(["a bridge", p, bg])
	var ford := Vector2.INF
	for i in 60000:
		var q := Vector2(rng.randf_range(w.world_bounds.position.x + 60.0, w.world_bounds.end.x - 60.0), rng.randf_range(w.world_bounds.position.y + 60.0, w.world_bounds.end.y - 60.0))
		if maxf(absf(q.x), absf(q.y)) > 300.0:
			var deep := dz.water_at(q.x, q.y) - dz.sample_height(q.x, q.y)
			if deep > 0.25 and deep < 0.7:
				ford = q
				break
	if ford.is_finite():
		at.append(["a ford", ford, {}])
	for h: Dictionary in dz.hamlets:
		at.append(["a village", h["pos"], {}])
	var decks := 0
	var wet := 0
	for row: Array in at:
		var p: Vector2 = row[1]
		if not await _come(lv, p):
			_ok("HG5", false, "%s at %s: its ground was not built in time" % [row[0], p])
			continue
		var pts := PackedVector2Array()
		for i in 1500:
			pts.append(p + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-24.0, 24.0)))
		decks = 0
		wet = 0
		for q in pts:
			decks += int(dz.deck_y_at(q.x, q.y) > -INF)
			wet += int(_wet(w, q.x, q.y) > -INF)
		var bad := _sweep(w, t, pts)
		_ok("HG5", bad.is_empty() and (decks > 20 if row[0] == "a bridge" else wet > 20 if row[0] == "a ford" else true), "%s at %s: %d places, %d on its deck, %d in water, %d differ: %s" % [row[0], p.snappedf(1.0), pts.size(), decks, wet, bad.size(), bad.slice(0, 3)])
	_ok("HG5", at.size() >= 3, "%d places in the open country" % at.size())


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var lv := (load(VALLEY) as PackedScene).instantiate() as LivingValley
	lv.enable_autosave = false
	lv.autosave_root = "user://hg_saves"
	lv.prefs_dir = "user://hg_prefs"
	root.add_child(lv)
	for _i in 8:
		await physics_frame
	var w := lv.world
	var t := HorseTerrain.new(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pts := PackedVector2Array()
	for i in 9000:
		pts.append(Vector2(rng.randf_range(-262.0, 262.0), rng.randf_range(-262.0, 262.0)))
	for i in 1500:
		pts.append(ValleyLandscapeBuilder.BRIDGE_CENTER + Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(-8.0, 8.0)))
	if w.landscape.site_plan != null:
		for d: Dictionary in w.landscape.site_plan.decks:
			var r := (d["rect"] as Rect2).grow(3.0)
			for i in 300:
				pts.append(r.position + r.size * Vector2(rng.randf(), rng.randf()))
	var bad := _sweep(w, t, pts)
	_ok("HG1", bad.is_empty() and _discs > 500, "%d places, %d clear discs, %d differ: %s" % [pts.size(), _discs, bad.size(), bad.slice(0, 5)])
	var hb := HorseBody.new()
	root.add_child(hb)
	hb.set_physics_process(false)
	hb.setup("bramble", t, false)
	hb.mode = &"ridden"
	var bc := ValleyLandscapeBuilder.BRIDGE_CENTER
	hb.place(Vector3(bc.x - 20.0, w.stand_y_at(bc.x - 20.0, bc.y), bc.y), PI * 0.5)
	var low := INF
	var wet := 0.0
	for i in 900:
		hb._step(Vector3(1, 0, 0), false, false, 1.0 / 60.0, true)
		if absf(hb.global_position.x - bc.x) < 12.0:
			low = minf(low, hb.global_position.y - w.landscape.sample_bridge_deck_y(hb.global_position.x, bc.y))
			wet = maxf(wet, hb.water_depth)
		if hb.global_position.x > bc.x + 18.0:
			break
	_ok("HG4", hb.global_position.x > bc.x + 18.0 and low > -0.1 and wet == 0.0, "over the stone bridge at the trot: she comes to x %.1f (from %.1f), her hooves %.2f m off the deck at the lowest, %.2f m of water" % [hb.global_position.x, bc.x - 20.0, low, wet])
	hb.free()
	await _country(lv, w, t, rng)
	# A pit where she was just told the disc is clear.
	var pit := Vector2.INF
	for p in pts:
		t.prepare_step(p.x, p.y)
		var c := t._step_clear_vf != null
		t.finish_step()
		if c:
			pit = p
			break
	var led: EarthLedger = w.earth.ledger if w.earth != null else null
	if led == null:
		_ok("HG3", false, "no earth to dig")
	else:
		t.prepare_step(pit.x, pit.y)
		t.finish_step()
		var before := w.stand_y_at(pit.x, pit.y)
		var dug := 0
		var top := led.top(floori(pit.x / EarthLedger.CELL), floori(pit.y / EarthLedger.CELL))
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				for dy in range(-5, 3):
					dug += int(led.set_cell(Vector3i(floori(pit.x / EarthLedger.CELL) + dx, top + dy, floori(pit.y / EarthLedger.CELL) + dz), EarthStrata.AIR))
		var near := PackedVector2Array()
		for i in 800:
			near.append(pit + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-24.0, 24.0)))
		near.append(pit)
		bad = _sweep(w, t, near)
		var heaped := pit + Vector2(6.0, 0.0)
		var ht := led.top(floori(heaped.x / EarthLedger.CELL), floori(heaped.y / EarthLedger.CELL))
		for dx in range(-3, 4):
			for dz in range(-3, 4):
				for dy in 3:
					led.set_cell(Vector3i(floori(heaped.x / EarthLedger.CELL) + dx, ht + dy, floori(heaped.y / EarthLedger.CELL) + dz), EarthStrata.SET_EARTH)
		bad.append_array(_sweep(w, t, near))
		_ok("HG3", w.stand_y_at(heaped.x, heaped.y) > float(ht) * EarthLedger.CELL + 0.5, "earth heaped up beside it, %.2f m" % (w.stand_y_at(heaped.x, heaped.y) - float(ht) * EarthLedger.CELL))
		_ok("HG3", dug > 0 and w.stand_y_at(pit.x, pit.y) < before - 0.1 and bad.is_empty(), "a pit at %s, %.2f m deep (%d cells): %d of %d differ: %s" % [pit.snappedf(0.1), before - w.stand_y_at(pit.x, pit.y), dug, bad.size(), near.size(), bad.slice(0, 4)])
	lv.prepare_for_teardown()
	lv.queue_free()
	for _i in 6:
		await process_frame
	print("HORSE GROUND: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(_bad)
