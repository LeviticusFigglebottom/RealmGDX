extends SceneTree
## A plan of the ground round a landmark, for placing flocks and pens (data/ai/yard_animals.json): height as shade,
## steps too high for a fence in red, roads brown, water blue, buildings black, trunks dark green, props purple, older boundaries
## yellow, pens white (posts) and grey (rails), stock orange. One metre is 8 pixels; a grid line every 10 m.
##   godot --headless --path game --script res://tools/creatures/pen_map.gd -- near=farmland_barn half=60,40 out=<dir>

const PX := 8


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var opt := {"near": "farmland_barn", "half": "60,40", "out": OS.get_user_data_dir()}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var tmp := OS.get_user_data_dir().path_join("pen_map")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv := (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 4:
		await physics_frame
		await process_frame
	var lm: Dictionary = lv.world.get_landmarks()
	print("landmarks: ", lm)
	var d := lv.ai_director
	var field: Object = lv.world.landscape.get(&"voxel_field")
	var hv: PackedStringArray = String(opt["half"]).split(",")
	var half := Vector2(float(hv[0]), float(hv[1]))
	for near: String in String(opt["near"]).split("+"):
		var c := Vector2.ZERO
		if lm.has(near):
			c = Vector2((lm[near] as Vector3).x, (lm[near] as Vector3).z)
		elif near == "stable":
			var sp: Vector3 = ValleyMounts.of(lv).stable["pos"]
			c = Vector2(sp.x, sp.z)
		else:
			printerr("no landmark ", near)
			continue
		var img := Image.create(int(half.x * 2.0) * PX, int(half.y * 2.0) * PX, false, Image.FORMAT_RGB8)
		var lo := c - half
		for j in int(half.y * 4.0):
			for i in int(half.x * 4.0):
				var p := lo + Vector2(i + 0.5, j + 0.5) * 0.5
				var hr: Vector2 = field.call(&"height_range", p.x, p.y, 0.25, 0.25)
				var t := fposmod(hr.x, 8.0) / 8.0
				var col := Color(0.35, 0.5, 0.3).lerp(Color(0.75, 0.85, 0.6), t)
				if not int(field.call(&"mat_at", p.x, p.y)) in YardAnimals.GRASS:
					col = col.lerp(Color(0.7, 0.6, 0.4), 0.6)
				if float(field.call(&"road_edge_at", p.x, p.y)) < 0.0:
					col = Color(0.5, 0.35, 0.2)
				if float(field.call(&"river_edge_at", p.x, p.y)) < 0.0:
					col = Color(0.2, 0.4, 0.8)
				if hr.y - hr.x >= StockPens.STEP_MAX_M:
					col = Color(0.8, 0.15, 0.1)
				if d.nav != null and d.nav.box_index_at(p, 0.0) >= 0:
					col = Color(0.05, 0.05, 0.05)
				img.fill_rect(Rect2i(i * PX / 2, j * PX / 2, PX / 2, PX / 2), col)
		var dot := func(p: Vector2, r: int, col: Color) -> void:
			var q := Vector2i((p - lo) * PX)
			img.fill_rect(Rect2i(q - Vector2i(r, r), Vector2i(r * 2, r * 2)).intersection(Rect2i(Vector2i.ZERO, img.get_size())), col)
		var solids := YardAnimals.flora_solids(lv.world)
		for sp2 in solids:
			dot.call(sp2, 4, Color(0.0, 0.25, 0.05))
		# Carts, ricks, stalls and other standing things: purple rings (what flora keeps clear of, and the props' own list).
		var rings: Array = (lv.world.overworld.get(&"keep_clear") as Array).duplicate()
		rings.append_array(ValleyGroundedProps.of(lv)._keep)
		for k_v: Variant in rings:
			if k_v is Vector3 and Vector2(k_v.x, k_v.y).distance_to(c) < half.length() + 5.0:
				for i in 48:
					dot.call(Vector2(k_v.x, k_v.y) + Vector2.from_angle(TAU * i / 48.0) * k_v.z, 1, Color(0.6, 0.1, 0.8))
		var plan: Object = lv.world.landscape.get(&"site_plan") if lv.world.landscape.get(&"site_plan") is Object else null
		if plan != null:
			for run: Dictionary in plan.get("runs"):
				for p: Vector2 in run["pts"]:
					dot.call(p, 2, Color(0.95, 0.9, 0.2))
		if d.yard != null and d.yard.pens != null:
			for pc: Dictionary in d.yard.pens.pieces:
				dot.call(Vector2((pc["pos"] as Vector3).x, (pc["pos"] as Vector3).z), 3 if pc["post"] else 2, Color.WHITE if pc["post"] else Color(0.8, 0.8, 0.8))
			print("pens: ", d.yard.pens.pens, d.yard.pens.counts)
		if d.yard != null:
			for b in d.yard.beasts:
				dot.call(b.pos, 3, Color(1.0, 0.55, 0.1))
		# find=<pen>,<pen>: the nearest place for each where no tree stands in or near it and its whole fence can stand.
		var rings2: Array = rings
		for id: String in String(opt.get("find", "")).split(",", false):
			if d.yard == null or d.yard.pens == null or not d.yard.pens.pens.has(id):
				continue
			var pc0: Vector2 = d.yard.pens.pens[id]["centre"]
			var ph: Vector2 = d.yard.pens.pens[id]["half"]
			var keep := float(opt.get("clear", "3.0"))
			var near_trees := 0
			for sp3 in solids:
				near_trees += 1 if absf(sp3.x - pc0.x) < ph.x + keep and absf(sp3.y - pc0.y) < ph.y + keep else 0
			var best := Vector2.INF
			for dj in range(-40, 41):
				for di in range(-40, 41):
					var cc := pc0 + Vector2(di, dj)
					if best != Vector2.INF and (cc - pc0).length() >= (best - pc0).length():
						continue
					var ok := true
					for sp3 in solids:
						if absf(sp3.x - cc.x) < ph.x + keep and absf(sp3.y - cc.y) < ph.y + keep:
							ok = false
							break
					if not ok:
						continue
					for oid: String in d.yard.pens.pens:
						var oc: Vector2 = d.yard.pens.pens[oid]["centre"]
						var oh: Vector2 = d.yard.pens.pens[oid]["half"]
						if oid != id and absf(oc.x - cc.x) < oh.x + ph.x + 3.0 and absf(oc.y - cc.y) < oh.y + ph.y + 3.0:
							ok = false
					for k_v: Variant in rings2:
						if k_v is Vector3 and absf(k_v.x - cc.x) < ph.x + k_v.z + 1.0 and absf(k_v.y - cc.y) < ph.y + k_v.z + 1.0:
							ok = false
					if plan != null and ok:
						for run: Dictionary in plan.get("runs"):
							for rp: Vector2 in run["pts"]:
								if absf(rp.x - cc.x) < ph.x + 1.0 and absf(rp.y - cc.y) < ph.y + 1.0:
									ok = false
					var qy := -ph.y - 1.0
					while ok and qy <= ph.y + 1.0:
						var qx := -ph.x - 1.0
						while ok and qx <= ph.x + 1.0:
							var q := cc + Vector2(qx, qy)
							var hr2: Vector2 = field.call(&"height_range", q.x, q.y, 0.25, 0.25)
							if float(field.call(&"road_edge_at", q.x, q.y)) < 1.0 or float(field.call(&"river_edge_at", q.x, q.y)) < 1.0 \
									or hr2.y - hr2.x >= StockPens.STEP_MAX_M or not int(field.call(&"mat_at", q.x, q.y)) in YardAnimals.GRASS \
									or (d.nav != null and d.nav.box_index_at(q, 0.5) >= 0):
								ok = false
							qx += 0.5
						qy += 0.5
					if ok:
						best = cc
			print("find %s: %d trees in or within %.1f m of it now; nearest clear place %s (move by %s), relative to %s: %s" % [id, near_trees, keep, best, best - pc0, near, best - c])
		for k in range(-int(half.x / 10.0), int(half.x / 10.0) + 1):
			img.fill_rect(Rect2i(int((half.x + k * 10.0) * PX), 0, 1, img.get_height()), Color(0, 0, 0) if k == 0 else Color(0.3, 0.3, 0.3))
		for k in range(-int(half.y / 10.0), int(half.y / 10.0) + 1):
			img.fill_rect(Rect2i(0, int((half.y + k * 10.0) * PX), img.get_width(), 1), Color(0, 0, 0) if k == 0 else Color(0.3, 0.3, 0.3))
		img.save_png(String(opt["out"]).path_join("pen_map_%s.png" % near))
		print("map of %s round %s" % [near, c])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	quit(0)
