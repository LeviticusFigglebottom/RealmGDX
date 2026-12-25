extends SceneTree
## Review (b-review, finding F3): ValleyGroundedProps were placed once, on the terrain of the hamlet the valley
## booted in. Travel to another hamlet (and a quick load into one) rebuilds ValleyWorld in place for that hamlet,
## but the props stayed where the first terrain had them: floating or sunk, and re-hosted mechanics opened from
## the old spots. Headless:
##   godot --headless --path game --script res://scenes/valley/tests/test_review_props_travel.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _tmp: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("test_review_props_travel_%d_%s" % [OS.get_process_id(), tag])
	DirAccess.make_dir_recursive_absolute(base)
	_tmp.append(base)
	return base


static func _rm(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var it := d.get_next()
	while it != "":
		if it != "." and it != "..":
			var full := path.path_join(it)
			if d.current_is_dir():
				_rm(full)
			else:
				DirAccess.remove_absolute(full)
		it = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


## The worst gap between a placed prop's bottom and the terrain under its origin, footprint and use point.
static func _worst_gap(sc: LivingValley, gp: ValleyGroundedProps) -> float:
	var worst := 0.0
	for id: String in gp.placed:
		var rec: Dictionary = gp.placed[id]
		var pos: Vector3 = rec["pos"]
		worst = maxf(worst, absf(pos.y - sc.world.ground_y_at(pos.x, pos.z)))
		for s: Vector3 in (rec["samples"] as Array):
			worst = maxf(worst, pos.y - sc.world.ground_y_at(s.x, s.z))
	return worst


func _run() -> void:
	print("=== review: grounded props follow the hamlet's terrain ===")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var sc: LivingValley = ps.instantiate() as LivingValley
	sc.autosave_root = _temp_dir("saves")
	sc.prefs_dir = _temp_dir("prefs")
	sc.enable_autosave = false
	root.add_child(sc)
	await _frames(3)
	var gp := ValleyGroundedProps.of(sc)
	var n_hamlets := sc.session.valley_map.hamlets.size()
	_ok("the valley has more than one hamlet to travel to", n_hamlets > 1, "hamlets=%d" % n_hamlets)
	_ok("props are placed and grounded at boot", not gp.placed.is_empty() and _worst_gap(sc, gp) <= 0.1,
		"placed=%d worst=%.3f" % [gp.placed.size(), _worst_gap(sc, gp)])
	if n_hamlets > 1:
		var to := (sc._hamlet_idx + 1) % n_hamlets
		sc._travel_to_hamlet(to)
		await _frames(3)
		await create_timer(ValleyGroundedProps.TICK_S * 3.0).timeout
		await _frames(2)
		var worst := _worst_gap(sc, gp)
		_ok("after travel to hamlet %d the props stand on that hamlet's terrain" % to, not gp.placed.is_empty() and worst <= 0.1,
			"placed=%d worst=%.3f" % [gp.placed.size(), worst])
	sc.prepare_for_teardown()
	sc.queue_free()
	await _frames(4)
	AiVoxelModels.clear_cache()
	_ok("no orphan nodes after the valley is freed", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0,
		"orphans=%d" % int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	for d: String in _tmp:
		_rm(d)
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
