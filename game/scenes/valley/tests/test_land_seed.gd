extends SceneTree
## The land's own seed is kept with the journey (ValleySession.land_seed): a save from before it, and a new journey, stand on the
## same ground as ever, and no journey's ground moves when a later version gives new journeys other lands.
##   godot --headless --path game --script res://scenes/valley/tests/test_land_seed.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## The hills and rivers, the roads and the towns of the country built with these options, as one number.
func _land(s: ValleySession, opts: Dictionary) -> String:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	opts.merge({"region": true, "build_visuals": false, "build_dungeon": false, "build_nav": false})
	vw.build_valley(s, 0, opts)
	var d: RegionDesign = vw.region.design
	var said: Array = [d.plan["roads"], d.plan["nodes"], d.bridges, d.site_pads]
	for i in 60:
		for j in 60:
			said.append(d.sample_height(-1000.0 + float(i) * 33.7, -1000.0 + float(j) * 33.7))
	vw.queue_free()
	await process_frame
	await process_frame
	return var_to_bytes(said).hex_encode().md5_text()


func _session(from: Dictionary) -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 1, "player_slots": [0], "jump_in_year": 5})
	if not from.is_empty():
		var got: Dictionary = ValleySession._ValleyStateSaveAdapter.new(s).load_shared_dict(from)
		_ok(bool(got["ok"]), "the journey loads %s" % String(got.get("error", "")))
	return s


func _run() -> void:
	var fresh := _session({})
	_ok(fresh.land_seed == 1, "a new journey stands on the land of today")
	var kept: Dictionary = ValleySession._ValleyStateSaveAdapter.new(fresh).save_shared_dict()
	_ok(int(kept.get("land_seed", 0)) == 1, "and writes it down")
	var old := kept.duplicate(true)
	old.erase("land_seed")                                # as every save was until 2026-12-22
	var other := kept.duplicate(true)
	other["land_seed"] = 7
	var s_other := _session(other)
	_ok(s_other.land_seed == 7, "a journey laid on another land keeps it")
	_ok(int((ValleySession._ValleyStateSaveAdapter.new(s_other).save_shared_dict() as Dictionary)["land_seed"]) == 7, "and writes it again")
	_ok(bool(ValleySession._ValleyStateSaveAdapter.new(s_other).load_shared_dict(old)["ok"]) and s_other.land_seed == 1, "an old save loaded over it goes back to the old land")
	var bad := kept.duplicate(true)
	bad["land_seed"] = "north"
	_ok(not bool(ValleySession._ValleyStateSaveAdapter.new(fresh).load_shared_dict(bad)["ok"]), "a land that is no number is refused")
	# Both places where the game builds its valley hand the journey's land over.
	var src := FileAccess.get_file_as_string("res://scenes/valley/living_valley.gd")
	var calls := src.split("world.build_valley(session")
	var told := 0
	for i in range(1, calls.size()):
		told += 1 if calls[i].get_slice("})", 0).contains("seed = session.land_seed") else 0
	_ok(calls.size() == 3 and told == 2, "LivingValley builds on the journey's land, %d of %d places" % [told, calls.size() - 1])
	var today := await _land(_session({}), {})            # no seed named, as it was built until now
	_ok(await _land(fresh, {"seed": fresh.land_seed}) == today, "a new journey: the same land as before the change")
	var s_old := _session(old)
	_ok(await _land(s_old, {"seed": s_old.land_seed}) == today, "an old save: the same land as before the change")
	_ok(await _land(_session({}), {"seed": 7}) != today, "another seed is another land (so the check can fail)")
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
