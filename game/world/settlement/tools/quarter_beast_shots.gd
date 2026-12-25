extends "res://tests/wild/test_wild_scenic_stand.gd"
## The beasts people live with, photographed in the settlements of quarters of a journey (REALM_REGION=1 REALM_COUNTRY=quarters, New Journey
## by clicks), in a viewport without the HUD, he himself standing off: at each hour the whole quarter from over the roofs, and each flock from a
## man's eyes where a wall does not hide it. Prints who is there and what they do. Needs a display; some minutes.
##   godot --path game --script res://world/settlement/tools/quarter_beast_shots.gd
##   env SHOTS=<dir> Y_SEED=<journey> Q_KINDS=<kind,kind: which quarters, all without it> SHOT_HOURS=<8,12,17.6,21>


func _run() -> void:
	var out := OS.get_environment("SHOTS")
	DirAccess.make_dir_recursive_absolute(out)
	var seed_v := int(OS.get_environment("Y_SEED")) if OS.has_environment("Y_SEED") else 6
	var kinds := {}                              # kind -> its hours ("fold@7+18.3,landing@12"; without @ those of SHOT_HOURS)
	for k: String in OS.get_environment("Q_KINDS").split(",", false):
		kinds[k.get_slice("@", 0)] = Array(k.get_slice("@", 1).split("+", false)) if k.contains("@") else []
	var hours := (OS.get_environment("SHOT_HOURS") if OS.has_environment("SHOT_HOURS") else "12,17.6").split(",", false)
	var p := QP.new(self, "q_shots")
	if not await p.boot(true, "old_empire", seed_v):
		print("SHOTS no boot")
		quit(1)
		return
	var v: LivingValley = p.v
	var d: RegionDesign = v.world.region.get(&"design")
	var sa: SettlementAnimals = v.ai_director.settlement_animals
	var cam := Camera3D.new()
	cam.far = 900.0
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.world_3d = v.world.get_world_3d()
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	vp.add_child(cam)
	cam.current = true
	print("SHOTS quarters: %s" % ", ".join(d.settlement_recs.map(func(r: Dictionary) -> String: return "%s %s" % [r["id"], (r.get("quarters", []) as Array).map(func(q: Dictionary) -> String: return String(q["kind"]))])))
	for rec: Dictionary in d.settlement_recs:
		for q: Dictionary in rec.get("quarters", []):
			var kind := String(q["kind"])
			if not kinds.is_empty() and not kinds.has(kind):
				continue
			var mid: Vector2 = (q["common"] as Dictionary).get("pos", rec["pos"])
			var way: Vector2 = (q["ways"][0] as Vector2) if not (q["ways"] as PackedVector2Array).is_empty() else mid + Vector2(0, 20)
			var at := Vector3(mid.x, v.world.ground_y_at(mid.x, mid.y), mid.y)
			var off := (way - mid).normalized()
			var ctx := SettlementAnimals.clear_of(rec)
			for h: String in (kinds[kind] if not (kinds.get(kind, []) as Array).is_empty() else Array(hours)):
				var min_go := posmod(int(h.to_float() * 60.0) - posmod(int(v.session.chronicle.call(&"now_tick")), 1440), 1440)
				v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"now_tick")) + min_go)
				v.set_live_weather("clear")
				await p.frames(60)
				var floor_in := await _stand_near(p, at, atan2(off.x, off.y), way.distance_to(mid) + 6.0)
				var yard: YardAnimals = null
				for i in 900:
					for hd: SettlementAnimals.Herd in sa.herds:
						if hd.rec == rec and hd.yard != null:
							yard = hd.yard
					if yard != null and i > 200:
						break
					await p.frames(1)
				if yard == null:
					print("SHOTS %s %s at %s: no beasts (floor %s)" % [rec["id"], kind, h, floor_in])
					continue
				var by := {}
				for b: YardAnimals.Beast in yard.beasts:
					if not by.has(b.species):
						by[b.species] = []
					(by[b.species] as Array).append(b)
				print("SHOTS %s %s at %s: %s" % [rec["id"], kind, h, by.keys().map(func(s: String) -> String: return "%d %s (%s)" % [by[s].size(), s, (by[s][0] as YardAnimals.Beast).clip])])
				vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				var tag := "s%d_%s_%s" % [seed_v, kind, h]
				await _take(vp, cam, 55.0, at + Vector3(off.x * 34.0, 17.0, off.y * 34.0), at, out.path_join(tag + "_all.jpg"))
				for s: String in by:
					var c := Vector2.ZERO
					for b: YardAnimals.Beast in by[s]:
						c += b.pos
					c /= float((by[s] as Array).size())
					var small := s in ["hen", "cockerel", "songbird", "cat", "wild_gull", "goose"]
					var from := Vector2.INF
					for k in 48:
						var r := (3.6 if small else 7.0) + 1.5 * float(k / 16)
						var e := c + Vector2.from_angle(off.angle() + PI * 0.15 + TAU * float(k % 16) / 16.0) * r
						if SettlementAnimals._line_open(ctx, c, e) and yard.beasts.all(func(b: YardAnimals.Beast) -> bool: return b.pos.distance_to(e) > 1.8):
							from = e
							break
					if from == Vector2.INF:
						print("SHOTS   %s: hidden on every side" % s)
						continue
					var gy := v.world.ground_y_at(c.x, c.y)
					await _take(vp, cam, 55.0, Vector3(from.x, maxf(v.world.ground_y_at(from.x, from.y), gy - 1.0) + 1.65, from.y), Vector3(c.x, gy + (0.4 if small else 0.8), c.y), out.path_join("%s_%s.jpg" % [tag, s]))
				vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("SHOTS done")
	quit(0)


func _take(vp: SubViewport, cam: Camera3D, fov: float, from: Vector3, to: Vector3, path: String) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to, Vector3.UP)
	for f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(path, 0.92)
