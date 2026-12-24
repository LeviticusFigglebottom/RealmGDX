extends "res://tests/wild/test_place_bodies_stand.gd"
## The bodies photographed where they stand in the living country (REALM_REGION=1, New Journey by clicks), on its own ground, under its
## own sky: what the studio's bare floor cannot show. He is set down near each; the pictures are taken by a camera of their own,
## without the HUD. Three a kind: three quarters, a man's eyes at its spot, and from 60 m. Needs a display; some minutes.
##   godot --path game --script res://world/wild/beasts/tools/beast_country_shots.gd    env Y_BODIES=<kinds> SHOTS=<dir>


func _run() -> void:
	var out := OS.get_environment("SHOTS")
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var p := QP.new(self, "cr_shots")
	if not await p.boot(true, "old_empire", 5):
		print("SHOTS no boot")
		quit(1)
		return
	var v: LivingValley = p.v
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var kinds := OS.get_environment("Y_BODIES").split(",", false)
	var free: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return not String(r["poi"]).contains(":") and not PoiBody.has_body(String(r["poi"])))
	var wear := {}
	var todo: Array = []
	for k: String in kinds:
		var own: Array = pl.country_list.filter(func(r: Dictionary) -> bool: return String(r["poi"]) == k)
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
	root.add_child(cam)
	for t: Array in todo:
		var kind := String(t[0])
		var id := String(t[1])
		var at: Vector3 = pl.plan_row(id)["pos"]
		var lie: Dictionary = pl.bodies.rows[id]["lie"]
		var turn := Basis(Vector3.UP, float(lie["yaw"]))
		var on_floor := await _stand_near(p, at, float(lie["yaw"]), 24.0)
		var up := await _up(p, pl, id)
		await p.frames(40)
		var node := pl.bodies.node_of(id)
		print("SHOTS %s: floor %s up %s after %d s, hour %.1f, biome %s" % [kind, on_floor, up, (Time.get_ticks_msec() - t0) / 1000, ValleyPlaces.hour(v), v.world.region.get(&"design").call(&"biome_at", at.x, at.z)])
		if node == null:
			continue
		var layers: Array = root.find_children("*", "CanvasLayer", true, false).filter(func(c: Node) -> bool: return (c as CanvasLayer).visible)
		for c: CanvasLayer in layers:
			c.visible = false
		var half := PoiBody.half_of(kind)
		var tall := PoiBody.tall_m(kind)
		var o := node.global_position
		var rad := maxf(half.length(), tall * 0.8)
		var spot := PoiBody.spot_of(kind)
		var mid := o + Vector3(0, tall * 0.4, 0)
		for s: Array in [["three", 50.0, mid + turn * (Vector3(0.75, 0.35, 1.0).normalized() * rad * 1.7), mid],
				["eye", 70.0, o + turn * Vector3(spot.x, 1.65, spot.y + 1.5), o + Vector3(0, clampf(tall * 0.4, 1.0, 4.0), 0)],
				["far", 60.0, o + turn * Vector3(-18.0, 0.0, 57.0), mid]]:
			var from: Vector3 = s[2]
			from.y = maxf(from.y, v.world.ground_y_at(from.x, from.z) + 1.65)
			cam.fov = float(s[1])
			cam.look_at_from_position(from, s[3], Vector3.UP)
			for f in 6:
				cam.make_current()
				await process_frame
			cam.make_current()
			RenderingServer.force_draw()
			root.get_texture().get_image().save_jpg(out.path_join("%s_%s.jpg" % [kind, s[0]]), 0.92)
		for c: CanvasLayer in layers:
			if is_instance_valid(c):
				c.visible = true
		cam.clear_current()
	print("SHOTS done after %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	quit(0)
