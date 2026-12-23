extends SceneTree
## Where an arrival out in the country waits: page, block, commit queue or a site's houses, twice a second.
##   REALM_REGION=1 godot --headless --path game --script res://tools/perf/slow_ground.gd -- --saves-root=<dir> --prefs-dir=<dir> [biomes=a,b,c] [only=x,z] [carry=neither|order|growers|both]
## only=: there, 700 m off, and there again; places=x,z;x,z: each once. knobs=<JSON of [knob, value] pairs>: the world asked for. carry=: which of the two cures of a held arrival work (the pager's held_sites_first and
## held_alone); empty user://cache first, or the houses of an earlier run come from disk.
var PLACES: Array[Vector2] = [Vector2(-10, 620), Vector2(-320, 59.5), Vector2(-72, 858), Vector2(287, -610), Vector2(-390, 177), Vector2(287, -610)]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var launcher: Node = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	root.add_child(launcher)
	await create_timer(2.0).timeout
	var menu: Node = launcher.get("menu_node")
	menu.call("start_new_game_flow", 1)
	await create_timer(1.0).timeout
	menu.call("set_world_seed", 1)
	for u: String in OS.get_cmdline_user_args():
		if u.begins_with("biomes="):                         # the lands Nature's tour asks for
			print("GROUND set ", (menu.get("schema_config") as Object).call("set_knob", "biomes.enabled", Array(u.get_slice("=", 1).split(",")), true))
		elif u.begins_with("knobs="):
			for kv: Array in JSON.parse_string(u.trim_prefix("knobs=")):
				print("GROUND set ", (menu.get("schema_config") as Object).call("set_knob", kv[0], kv[1], true))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	menu.call("launch_new_world")
	var until := Time.get_ticks_msec() + 300000
	while launcher.get("active_world") == null and Time.get_ticks_msec() < until:
		await process_frame
	var lv := launcher.get("active_world") as LivingValley
	await create_timer(8.0).timeout
	var vw := lv.world
	var rg := vw.region
	print("GROUND country %s, visuals %s" % [rg != null, rg != null and rg.visuals])
	var who: Node3D = lv.player_actor
	print("GROUND who ", who)
	for u: String in OS.get_cmdline_user_args():
		var v := u.get_slice("=", 1)
		if u.begins_with("only="):
			var at := Vector2(v.get_slice(",", 0).to_float(), v.get_slice(",", 1).to_float())
			PLACES.assign([at, Vector2(-390, 177), at])
		elif u.begins_with("places="):                       # x,z;x,z: each once
			PLACES.assign(Array(v.split(";")).map(func(q: String) -> Vector2: return Vector2(q.get_slice(",", 0).to_float(), q.get_slice(",", 1).to_float())))
		elif u.begins_with("carry="):
			rg.set(&"held_sites_first", v in ["order", "both"])
			rg.set(&"held_alone", v in ["growers", "both"])
			rg.set(&"steps_own_share", v == "both")
	print("GROUND order %s, held alone %s, growers %d, held growers %d" % [rg.held_sites_first, rg.held_alone, rg.growers, rg.held_growers])
	for p: Vector2 in PLACES:
		var from := rg.log_lines.size()
		var t0 := Time.get_ticks_msec()
		var sites: Array = rg.site_runs.filter(func(r: Variant) -> bool: return r.rect.grow(8.0).has_point(p))
		print("GROUND -> %s: sites on it %s, sites in 60 m %d of %d" % [p, sites.map(func(r: Variant) -> Array: return [r.keys, r.rect, r.state]),
			rg.site_runs.filter(func(r: Variant) -> bool: return r.rect.grow(60.0).has_point(p)).size(), rg.site_runs.size()])
		vw.arrive(who, Vector3(p.x, vw.ground_y_at(p.x, p.y) + 0.3, p.y))
		var last := ""
		while Time.get_ticks_msec() - t0 < 120000:
			for _i in 30:
				await process_frame
			var b: Variant = rg.block_at(p.x, p.y)
			var working := rg.site_runs.filter(func(r: Variant) -> bool: return r.state == 1).size()
			var building := rg.pages.values().filter(func(g: Variant) -> bool: return g.task >= 0).map(func(g: Variant) -> Vector2i: return g.id)
			var s := "page ready %s building %s, block state %s (place %d of %d), misc %d, uploading %s, sites working %d grow %d, near states %s, live round %s, held %s" % [
				b != null and b.page.ready, building, b.state if b != null else -9, rg._commit.find(b), rg._commit.size(), rg._misc_steps.size(), rg._uploading(), working, rg._grow.size(),
				sites.map(func(r: Variant) -> int: return r.state), vw._ground_live_round(p.x, p.y), vw.is_held(who)]
			if s != last:
				print("GROUND   %6d ms %s" % [Time.get_ticks_msec() - t0, s])
				last = s
			if not vw.is_held(who):
				break
		print("GROUND %s came in %d ms; memory now %.0f MB, most so far %.0f MB, video %.0f MB" % [p, Time.get_ticks_msec() - t0, OS.get_static_memory_usage() / 1e6,
			OS.get_static_memory_peak_usage() / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6])
		for l: String in rg.log_lines.slice(from).filter(func(x: String) -> bool: return not x.contains("let go")).slice(0, 14):
			print("GROUND      log ", l.left(170))
	print("GROUND steps starved: %s (frames with steps to do, frames whose budget was gone before the first); over budget %s" % [rg.stats.get("starved", [0, 0]), rg.stats.get("over", {})])
	quit()
