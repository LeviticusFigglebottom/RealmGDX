extends SceneTree
## Why the ground of a far jump comes late: a New Journey's country, jumps from place to place, and for each the wait split into
## the page's field, the wait for a worker, the block's own job (by its parts) and the hand-over. Lines begin with "G".
##
##   REALM_REGION=1 godot [--headless] --path game --script res://world/region/tools/late_ground.gd -- [seed=1] \
##       [set=<knob>=<json>]... [at=<x>,<z>]... [limit_s=90] --saves-root=<dir> --prefs-dir=<dir>
##
## Without at= it jumps into every settlement and to a place 300 m beside each. A second round goes over the same places warm.

var _seed := 1
var _sets: Array = []
var _at: Array[Vector2] = []
var _limit_s := 90.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		var v := a.substr(a.get_slice("=", 0).length() + 1)
		match a.get_slice("=", 0):
			"seed": _seed = v.to_int()
			"set": _sets.append([v.get_slice("=", 0), JSON.parse_string(v.substr(v.get_slice("=", 0).length() + 1))])
			"at": _at.append(Vector2(v.get_slice(",", 0).to_float(), v.get_slice(",", 1).to_float()))
			"limit_s": _limit_s = v.to_float()
	var menu := MainMenu.new()
	root.add_child(menu)
	await process_frame
	menu.start_new_game_flow(1)
	if _seed > 0:                                 # (0: the seed the menu itself offers)
		menu.set_world_seed(_seed)
	for kv: Array in _sets:
		print("G set %s %s" % [str(kv), str((menu.get("schema_config") as Object).call("set_knob", kv[0], kv[1], true))])
	var cfg := menu.launch_new_world()
	var s := ValleySession.new()
	var got := s.boot({"preset": String(cfg.get("preset", "old_empire")), "seed": int(cfg.get("seed", _seed)), "jump_in_year": 2, "player_slots": [0],
		"config_overrides": cfg.get("overrides", {}), "settlement_id": int(cfg.get("settlement_id", 0)), "background": cfg.get("background", {}),
		"chronicle": cfg.get("chronicle"), "chronicle_state_hash": String(cfg.get("state_hash", "")), "opening_start": true, "journey_mode": "new_game"})
	print("G journey seed %s: %s %s" % [str(cfg.get("seed", "?")), str(got.get("ok", false)), String(got.get("error", ""))])
	menu.queue_free()
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(s, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false})
	var rg := vw.region
	if rg == null:
		print("G no country")
		quit(1)
		return
	for rec: Dictionary in rg.design.settlement_recs:
		print("G place %s %s %s at %s, %d buildings" % [rec["hamlet_id"], rec["culture"], rec["tier"], str(rec["pos"]), (rec["buildings"] as Array).size()])
	if _at.is_empty():
		for rec2: Dictionary in rg.design.settlement_recs:
			_at.append(rec2["pos"])
			_at.append((rec2["pos"] as Vector2) * 0.5)
	var now := [Vector3(-12, 5, 20)]
	var held := [[] as Array[Vector3]]
	rg.focus_fn = func() -> Array[Vector3]: return [now[0]] as Array[Vector3]
	rg.priority_fn = func() -> Array[Vector3]: return held[0]
	for round_i in 2:
		for p: Vector2 in _at:
			await _jump(rg, p, now, held, round_i)
	quit(0)


func _jump(rg: RegionPager, p: Vector2, now: Array, held: Array, round_i: int) -> void:
	var at := Vector3(p.x, rg.design.sample_height(p.x, p.y) + 1.0, p.y)
	now[0] = at
	held[0] = [at] as Array[Vector3]
	var t0 := Time.get_ticks_msec()
	var lines := rg.log_lines.size()
	var b := rg.block_at(p.x, p.y)
	var seen := {}
	var frames := 0
	var worst := 0.0
	var last := Time.get_ticks_usec()
	while not rg.ground_live(p.x, p.y) and Time.get_ticks_msec() - t0 < int(_limit_s * 1000.0):
		await process_frame
		frames += 1
		worst = maxf(worst, (Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
		if b != null:
			if b.page.ready and not seen.has("page ready"):
				seen["page ready"] = Time.get_ticks_msec() - t0
			if b.state == RegionPager.WORKING and not seen.has("block asked for"):
				seen["block asked for"] = Time.get_ticks_msec() - t0
			if b.state == RegionPager.COMMITTING and not seen.has("block built"):
				seen["block built"] = Time.get_ticks_msec() - t0
	print("G round %d jump to %s: %s after %.1f s, %d frames, longest %.0f ms; %s; its job %s ms by %s" % [round_i, str(p), "live" if rg.ground_live(p.x, p.y) else "NOT LIVE",
		(Time.get_ticks_msec() - t0) / 1000.0, frames, worst, str(seen), str(b.out.get("ms", "?")) if b != null else "-", str(b.out.get("parts", {})) if b != null else "-"])
	print("G    at work then: %d houses growing, %d far ground jobs, %d steps waiting" % [rg._grow.size(), rg._far_jobs.size(), rg._misc_steps.size()])
	for k in range(lines, rg.log_lines.size()):
		var l: String = rg.log_lines[k]
		if l.contains("field ready") or (b != null and l.contains("block %s %s " % [str(b.page.id), str(b.at)])):
			print("G    ", l.left(420))
	held[0] = [] as Array[Vector3]
