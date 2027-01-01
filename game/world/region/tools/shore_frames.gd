extends SceneTree
## The great water from its shores in the real game: each form of shore near by, from the saddle's height, and from the highest
## ground behind it. GPU:
##   godot --path game --script res://world/region/tools/shore_frames.gd -- out=<dir> [seed=2] [climate=temperate] [size=medium] [forms=beach,cliff,marsh,fjord]
##       [views=near,hill,town] [hour=12] [quit_s=280]
## Writes <climate>_s<seed>_<form>_<view>.jpg. "landing" among the forms: the one that rises highest and the shortest, from the foot and from the end. `kinds=`: places of these kinds as well. `only=`: the shots of these names alone. "town": from the shore toward the nearest place, if one lies within 260 m.

const Lib := preload("res://tests/saves/home_land_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var out := String(args.get("out", "user://shore_frames"))
	DirAccess.make_dir_recursive_absolute(out)
	var tmp := OS.get_user_data_dir().path_join("shore_frames")
	DirAccess.make_dir_recursive_absolute(tmp)
	create_timer(String(args.get("quit_s", "280")).to_float()).timeout.connect(func() -> void:
		print("SH stopped: watchdog")
		quit(3))
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	var climate := String(args.get("climate", "temperate"))
	var sd := int(args.get("seed", "2"))
	var lv: LivingValley = await Lib.open(self, tmp, {"seed": sd, "overrides": {"world.climate": climate, "world.size": String(args.get("size", "medium"))}, "great_water": "always",
		RegionSwitch.KEY: RegionSwitch.QUARTERED})      # (no country before this number has a sea)
	print("SH open after %.0f s" % (float(Time.get_ticks_msec()) / 1000.0))
	var w := lv.world
	var rg: RegionPager = w.region
	if rg == null or rg.design.great_water.is_empty():
		print("SH no country or no water in it")
		quit(2)
		return
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	lv.call("set_live_weather", "clear")
	for n: Node in root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 62.0
	root.add_child(cam)
	cam.make_current()
	lv.player_actor.visible = false
	var all := shots(rg.design, String(args.get("forms", "beach,cliff,marsh,fjord")).split(","), String(args.get("views", "near,hill,town")).split(","))
	if args.has("kinds"):                                # after the landings, before the rest: the clock may end the run
		var first := all.filter(func(q: Dictionary) -> bool: return String(q["name"]).contains("landing"))
		all = first + _places(lv, rg.design, String(args["kinds"]).split(",")) + all.filter(func(q: Dictionary) -> bool: return not first.has(q))
	if args.has("only"):                                 # a few of them by name
		var only := String(args["only"]).split(",")
		all = all.filter(func(q: Dictionary) -> bool: return only.has(String(q["name"])))
	print("SH %d shots: %s" % [all.size(), all.map(func(q: Dictionary) -> String: return q["name"])])
	for s: Dictionary in all:
		var at: Vector2 = s["at"]
		var to: Vector2 = s["look"]
		w.teleport_player(lv.player_actor, Vector3(at.x, w.ground_y_at(at.x, at.y) + 0.3, at.y))
		var till := Time.get_ticks_msec() + 45000
		while Time.get_ticks_msec() < till and not rg.collision_live(at.x, at.y):
			await process_frame
		till = Time.get_ticks_msec() + int(args.get("settle_ms", "9000"))      # the rings further out, the plants
		while Time.get_ticks_msec() < till:
			await process_frame
		var eye := Vector3(at.x, w.ground_y_at(at.x, at.y) + float(s["h"]), at.y)
		cam.global_position = eye
		cam.look_at(Vector3(to.x, float(s["y"]), to.y), Vector3.UP)
		var snap: Dictionary = (lv.session.sync_weather_to_world(String(w.biome_id), -1, true) as Dictionary).duplicate(true)
		snap["hour"] = int(args.get("hour", "12"))
		snap["minute"] = 0
		lv.atmosphere_rig.apply_snapshot(snap, {"target_center": eye, "volume_radius": 18.0, "volume_height": 13.0, "apply_shader_globals": true, "precip_density_scale": 1.0})
		till = Time.get_ticks_msec() + 2500
		while Time.get_ticks_msec() < till:
			await process_frame
		for n: Node in root.find_children("*", "CanvasLayer", true, false):      # the arrival's page came up since
			(n as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s_s%d_%s.jpg" % [out, climate, sd, s["name"]], 0.9)
		print("SH %s eye %s look %s, water at %.2f, fps %d" % [s["name"], eye, to, float(rg.design.great_water["level"]), int(Engine.get_frames_per_second())])
	print("SH done")
	quit(0)


## Where to stand and where to look, form by form: the middle of its longest stretch that a traveller can reach.
static func shots(d: RegionDesign, forms: PackedStringArray, views: PackedStringArray) -> Array:
	var gw: Dictionary = d.great_water
	var out_dir := Vector2(gw["ux"], gw["uz"])
	var along := Vector2(out_dir.y, -out_dir.x)
	var mouth: Vector2 = gw["mouth"]
	var kinds: PackedInt32Array = gw["kinds"]
	var land: PackedFloat32Array = gw["land"]
	var lv := float(gw["level"])
	var shore := func(i: int) -> Vector2:
		return mouth + along * (float(gw["v0"]) + float(i) * GreatWater.STEP_M) + out_dir * land[i]
	var list: Array = []
	for form: String in forms:
		if form == "landing":
			list.append_array(_landings(d, gw["landings"]))
			continue
		var k := GreatWater.FORM_NAMES.find(form)
		var best := -1
		var best_n := 0
		var i := 0
		while i < kinds.size():
			var j := i
			while j < kinds.size() and kinds[j] == kinds[i]:
				j += 1
			var mid := (i + j) / 2
			var p: Vector2 = shore.call(mid)
			if kinds[i] == k and maxf(absf(p.x), absf(p.y)) < d.half - 90.0 and j - i > best_n:
				best = mid
				best_n = j - i
			i = j
		if best < 0:
			print("SH no %s in this country" % form)
			continue
		var s: Vector2 = shore.call(best)
		if views.has("near"):
			var back := 16.0 if form != "cliff" else 9.0
			var a := s - out_dir * back - along * 26.0
			list.append({"name": form + "_near", "at": a, "look": s + along * 45.0 + out_dir * 14.0, "h": 1.8, "y": lv + 0.5})
		if form == "fjord" and not (gw["arms"] as Array).is_empty():
			var arm: PackedFloat32Array = (gw["arms"] as Array)[0]
			for a2: PackedFloat32Array in gw["arms"]:
				var a0 := Vector2(a2[0], a2[1])
				if a2.size() > arm.size() and absf(a0.x) < d.half - 90.0:
					arm = a2
			var n := arm.size() / 3
			var head := Vector2(arm[(n - 1) * 3], arm[(n - 1) * 3 + 1])
			var third := Vector2(arm[(n / 3) * 3], arm[(n / 3) * 3 + 1])
			list.append({"name": "fjord_head", "at": head + (head - third).normalized() * 46.0, "look": third, "h": 2.6, "y": lv})
		if views.has("hill"):
			var top := s - out_dir * 150.0
			var hi := -INF
			for q in 200:
				var c := s - out_dir * (110.0 + float(q % 10) * 22.0) + along * (float(q / 10) - 9.5) * 18.0
				if maxf(absf(c.x), absf(c.y)) > d.half - 60.0:
					continue
				var h := d.sample_height(c.x, c.y)
				if h <= hi or d.woods(c.x, c.y) > 0.2:
					continue
				var clear := true                             # nothing stands between the eye and the waterline
				for m in range(1, 12):
					var on := c.lerp(s, float(m) / 12.0)
					clear = clear and d.sample_height(on.x, on.y) < lerpf(h + 1.6, lv, float(m) / 12.0)
				if clear:
					hi = h
					top = c
			list.append({"name": form + "_hill", "at": top, "look": s + out_dir * 60.0, "h": 2.6 if hi > lv + 10.0 else 16.0, "y": lv})
		if views.has("town"):
			for r: Dictionary in d.settlement_recs:
				var c2: Vector2 = r["pos"]
				if c2.distance_to(s) < 260.0:
					list.append({"name": form + "_town", "at": s - out_dir * 12.0, "look": c2, "h": 1.8, "y": d.sample_height(c2.x, c2.y) + 4.0})
					break
	return list


## The first two places of each kind (`kinds=`, as the country's tour names them), from two sides, and looking down into the yard.
static func _places(lv: LivingValley, d: RegionDesign, kinds: PackedStringArray) -> Array:
	var list: Array = []
	var vp: ValleyPlaces = ValleyLife.of(lv).provider("places") as ValleyPlaces
	if vp == null:
		return list
	vp.ensure_plan(lv)
	var met := {}
	var has := {}
	for r: Dictionary in vp.plan_list:
		var kind := String(r["poi"]).replace(":", "_")
		has[kind] = true
		if not kinds.has(kind) or int(met.get(kind, 0)) >= 2:
			continue
		met[kind] = int(met.get(kind, 0)) + 1
		var p := Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)
		for k in 3:
			var at: Vector2 = p + Vector2.from_angle(0.6 + 2.2 * k) * float([11.0, 16.0, 9.0][k])
			list.append({"name": "%s_%d_%d" % [kind, met[kind], k], "at": at, "look": p, "h": [1.8, 1.8, 4.5][k], "y": d.design_height(p.x, p.y) + 0.8})
	print("SH places met %s; the country has %s" % [met, has.keys()])
	return list


static func _landings(d: RegionDesign, ls: PackedFloat32Array) -> Array:
	var highest := -1
	var shortest := -1
	var top := -INF
	for k in range(0, ls.size(), 5):
		var foot := Vector2(ls[k], ls[k + 1])
		if maxf(absf(foot.x), absf(foot.y)) > d.half - 90.0:
			continue
		var end := foot + Vector2(ls[k + 2], ls[k + 3]) * ls[k + 4]
		var h := d.design_height(end.x, end.y)
		if h > top:
			top = h
			highest = k
		if shortest < 0 or ls[k + 4] < ls[shortest + 4]:
			shortest = k
	var list: Array = []
	for pick: Array in [["high", highest], ["short", shortest]]:
		var k: int = pick[1]
		if k < 0:
			continue
		var foot := Vector2(ls[k], ls[k + 1])
		var end := foot + Vector2(ls[k + 2], ls[k + 3]) * ls[k + 4]
		list.append({"name": "landing_%s_up" % pick[0], "at": foot, "look": end, "h": 1.8, "y": d.design_height(end.x, end.y) + 1.0})
		list.append({"name": "landing_%s_down" % pick[0], "at": end, "look": foot, "h": 1.8, "y": d.design_height(foot.x, foot.y)})
	return list
