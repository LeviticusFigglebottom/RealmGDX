extends SceneTree
## QA AUDIT_10 row 10: which village calls first, and with which matter, over many seeds (no scene). -- seeds=1,2,3 preset=old_empire
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seeds := "1,2,3"
	var preset := "old_empire"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("seeds="):
			seeds = s.trim_prefix("seeds=")
		elif s.begins_with("preset="):
			preset = s.trim_prefix("preset=")
	for ss: String in seeds.split(","):
		var t0 := Time.get_ticks_msec()
		var v := ValleySession.new()
		if not bool(v.boot({"preset": preset, "seed": int(ss), "jump_in_year": 100, "player_slots": [0]}).get("ok", false)):
			print("[matter] seed %s: no boot" % ss)
			continue
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(v.home_land_seed)
		var plan := RegionDesign.make_plan(v.world_seed, v.chronicle.call(&"get_settlements"), int(v.active_settlement_id), {}, v.home_land)
		var d := RegionDesign.new()
		d.setup(bel, v.world_seed, plan, true)
		var recs: Array = d.settlement_recs.duplicate()
		recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).length() < (b["pos"] as Vector2).length())
		print("[matter] seed %s %s: %s (%d ms)" % [ss, preset, ", ".join(recs.map(func(r: Dictionary) -> String: return "%s %d m %s = %s" % [r["name"], (r["pos"] as Vector2).length(), r["trade"], HamletBook.matter_of_trade(String(r["trade"])).get("title", "-")])), Time.get_ticks_msec() - t0])
		v.release()
	quit(0)
