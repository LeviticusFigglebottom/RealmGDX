extends SceneTree
## A horse's step asks the ground by a short way (HorseTerrain.prepare_step, 27 December: fields read directly, whole discs taken for dry).
## Every answer of the short way is the valley's own, to the millimetre, over the whole basin, its bridge, decks, river and borders:
##   HG1  the ground, the water, the road, where her hooves are
##        and a disc taken for clear holds no water, no bridge and no deck, and its ground is the field's
##   HG3  after ground was dug (a pit where the disc was clear) both are still so. The pit is seen by the ledger's own count (EarthLedger._top_ver)
##   HG4  she trots over the stone bridge on its deck (26 to 28 December's numbers for it lay 32 m beside it: she took the river's bed for ground)
##   godot --headless --path game --script res://mounts/tests/test_horse_ground.gd

const VALLEY := "res://scenes/valley/living_valley.tscn"
const DRAFT := 1.15

var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_bad += 0 if c else 1


func _same(a: float, b: float) -> bool:
	return a == b or absf(a - b) < 0.001


## The valley's own answers against the short way's at `at`, asked from a step taken there.
func _differs(w: ValleyWorld, t: HorseTerrain, at: Vector2) -> String:
	var g := w.stand_y_at(at.x, at.y)
	var wy := w.query_water_y(Vector3(at.x, g, at.y))
	var foot := maxf(g, wy - DRAFT) if is_finite(wy) else g
	t.prepare_step(at.x, at.y)
	var out := ""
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
			var qg := w.stand_y_at(q.x, q.y)
			if not _same(clear.surface_at(q.x, q.y), qg) or is_finite(w.query_water_y(Vector3(q.x, qg, q.y))):
				out += " disc: %s is %.3f, water %.2f" % [q, qg, w.query_water_y(Vector3(q.x, qg, q.y))]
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
		_ok("HG3", dug > 0 and w.stand_y_at(pit.x, pit.y) < before - 0.1 and bad.is_empty(), "a pit at %s, %.2f m deep (%d cells): %d of %d differ: %s" % [pit.snappedf(0.1), before - w.stand_y_at(pit.x, pit.y), dug, bad.size(), near.size(), bad.slice(0, 4)])
	lv.prepare_for_teardown()
	lv.queue_free()
	for _i in 6:
		await process_frame
	print("HORSE GROUND: %s" % ("PASS" if _bad == 0 else "FAIL (%d)" % _bad))
	quit(_bad)
