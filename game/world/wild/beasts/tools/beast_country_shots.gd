extends "res://tests/wild/test_place_bodies_stand.gd"
## The bodies photographed where they stand in the living country (REALM_REGION=1, New Journey by clicks), on its own ground, under its
## own sky: what the studio's bare floor cannot show. He is set down near each; the pictures are taken in a viewport of their own,
## without the HUD. Three a kind: three quarters, a man's eyes at its spot, and from 60 m. Needs a display; some minutes.
##   godot --path game --script res://world/wild/beasts/tools/beast_country_shots.gd    env Y_BODIES=<kinds> SHOTS=<dir>


const LENDS: Array[String] = ["fossil_bed", "dragon_skeleton", "mammoth_graveyard"]   # their open ground stands in for a den the seed has nowhere


func _run() -> void:
	var out := OS.get_environment("SHOTS")
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var kinds := OS.get_environment("Y_BODIES").split(",", false)
	# A deck of these kinds only, in this run's copy of the lands' data: so the country itself lays them, on ground that suits them,
	# and keeps its trees and its other places off. Which land a kind stands in is then no more than a guess.
	for f: String in DirAccess.get_files_at(DataRoot.path("biomes")):
		var rel := "biomes/" + f
		var d := WildPlaces.load_json(rel).duplicate()
		d["pois"] = (Array(kinds) + LENDS).map(func(k: String) -> Dictionary: return {"poi": k, "weight": 1.0})
		WildPlaces._cache[rel] = d
	var p := QP.new(self, "cr_shots")
	if not await p.boot(true, "old_empire", 5):
		print("SHOTS no boot")
		quit(1)
		return
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var free: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) in LENDS)
	free = free.filter(func(r: Dictionary) -> bool: return not String(r["poi"]) in kinds)
	if free.is_empty():                                      # none of them in this country: any place with wide ground of its own lends it
		free = pl.country_list.filter(func(r: Dictionary) -> bool: return pl.bodies.rows.has(String(r["id"])) and not String(r["poi"]) in kinds)
		free.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return PoiBody.half_of(String(a["poi"])).length() > PoiBody.half_of(String(b["poi"])).length())
	print("SHOTS %d places in the country, %d with a body, %d to lend" % [pl.country_list.size(), pl.bodies.rows.size(), free.size()])
	var wear := {}
	var todo: Array = []
	for k: String in kinds:
		var own: Array = pl.bodies.rows.values().filter(func(r: Dictionary) -> bool: return String(r["kind"]) == k and not ValleyPlaces.BASIN.has_point(Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z)))
		if own.is_empty():
			own = pl.bodies.rows.values().filter(func(r: Dictionary) -> bool: return String(r["kind"]) == k)
		if own.is_empty() and not free.is_empty():
			var r: Dictionary = free.pop_front()
			print("SHOTS %s wears the place of the %s" % [k, r["poi"]])
			wear[String(r["id"])] = k
			own = [r]
		if not own.is_empty():
			todo.append([k, String(own[0]["id"])])
	_dress(pl, v, wear)
	print("SHOTS booted after %d s, %d to do" % [(Time.get_ticks_msec() - t0) / 1000, todo.size()])
	var cam := Camera3D.new()
	cam.far = 900.0
	var vp := SubViewport.new()                              # the game draws its world in a viewport of its own: so does this
	vp.size = Vector2i(1280, 720)
	vp.world_3d = v.world.get_world_3d()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	vp.add_child(cam)
	cam.current = true
	for t: Array in todo:
		var kind := String(t[0])
		var id := String(t[1])
		var at: Vector3 = pl.bodies.rows[id]["pos"]
		var lie: Dictionary = pl.bodies.rows[id]["lie"]
		var turn := Basis(Vector3.UP, float(lie["yaw"]))
		if ValleyPlaces.hour(v) < 9.0 or ValleyPlaces.hour(v) > 16.0:
			await _clock(p, 15)
		v.set_live_weather(OS.get_environment("SHOT_SKY") if OS.has_environment("SHOT_SKY") else "clear")
		var on_floor := await _stand_near(p, at, float(lie["yaw"]), 24.0)
		var up := await _up(p, pl, id)
		await p.frames(40)
		var node := pl.bodies.node_of(id)
		print("SHOTS %s: floor %s up %s after %d s, hour %.1f, biome %s" % [kind, on_floor, up, (Time.get_ticks_msec() - t0) / 1000, ValleyPlaces.hour(v), v.world.region.get(&"design").call(&"biome_at", at.x, at.z)])
		if node == null:
			continue
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var half := PoiBody.half_of(kind)
		var tall := PoiBody.tall_m(kind)
		var o := node.global_position
		var rad := maxf(half.length(), tall * 0.8)
		var spot := PoiBody.spot_of(kind)
		var mid := o + Vector3(0, tall * 0.4, 0)
		for s: Array in [["three", 50.0, mid + turn * (Vector3(0.75, 0.35, 1.0).normalized() * rad * 1.7), mid],
				["eye", 70.0, o + turn * Vector3(spot.x, 1.65, spot.y + 1.5), o + Vector3(0, clampf(tall * 0.4, 1.0, 4.0), 0)],
				["far", 60.0, o + turn * Vector3(-18.0, 0.0, 57.0), mid], ["night", 70.0, o + turn * Vector3(spot.x + 2.0, 1.65, spot.y + 5.0), o + Vector3(0, clampf(tall * 0.4, 1.0, 4.0), 0)]]:
			if String(s[0]) == "night":
				if not OS.has_environment("SHOT_NIGHT"):
					continue
				await _clock(p, 22)
				v.set_live_weather("clear")
				await p.frames(60)
			var from: Vector3 = s[2]
			from.y = maxf(from.y, v.world.ground_y_at(from.x, from.z) + 1.65)
			cam.fov = float(s[1])
			cam.look_at_from_position(from, s[3], Vector3.UP)
			for f in 6:
				await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(out.path_join("%s_%s.jpg" % [kind, s[0]]), 0.92)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("SHOTS done after %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	quit(0)
