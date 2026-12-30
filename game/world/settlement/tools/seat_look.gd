extends SceneTree
## Cloud CT: the seat of a realm as the planner lays it, by itself on a green (docs/cloud/ct/SEATS.md): a capital of the people is planned, and of all
## its parts only those on the seat's ground are grown and set down where the plan has them. No terrain, no town, nobody there. For the eye only; with a
## software renderer it is NOT GPU-verified.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path game --rendering-driver opengl3 --script res://world/settlement/tools/seat_look.gd -- \
##       out=/abs/dir [people=hearthfolk] [rev=5] [small=1] [seed=1]
## Three pictures a people: <people>_road.png from 70 m before the gate at a man's eye, <people>_court.png inside the gate, <people>_above.png.

const T := preload("res://world/settlement/tests/test_seats.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var people := String(args.get("people", "hearthfolk"))
	var out := String(args.get("out", ""))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	T.rev = String(args.get("rev", "5")).to_int()
	T.small = args.has("small")
	var sd := String(args.get("seed", "1")).to_int()
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	SettlementPlanner.tool_facts = [T.Lab.facts_of(("village:" if T.small else "capital:") + people).merged({"seat": true})]
	SeatPlan.tool_on = true
	var d := RegionDesign.new()
	d.country_rev = T.rev
	d.setup(bel, sd, T.D.make_plan(sd, [], 0, {}, "?", T.rev), true)
	var seat := {}
	var rec := {}
	for r: Dictionary in d.settlement_recs:
		if not r.has("compounds") or not seat.is_empty():
			continue
		seat = T.seat_of(r)
		rec = r
	if seat.is_empty():
		print("seat_look: no seat")
		quit(1)
		return
	var ground: Rect2 = (seat["rect"] as Rect2).grow(3.0)
	var parts: Array = []
	for st: Dictionary in d.sites:
		for p: Dictionary in st.get("parts", []):
			if p.has("pos") and ground.has_point(p["pos"]) and String(p["kind"]) in ["structure", "prop"]:
				parts.append(p)
	var kit := RegionSites.new()
	var built: Array = []
	built.resize(parts.size())
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void: built[i] = kit.prefab(parts[i]), parts.size(), 3, true, "seat look")
	while not WorkerThreadPool.is_group_task_completed(grp):
		await process_frame
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var y0 := float(seat["y"])
	var mid: Vector2 = (seat["rect"] as Rect2).get_center()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 1.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	root.add_child(sun)
	var ow := VoxelOverworld.new()
	var mat := ow.material()
	var glow := ow.glow_material()
	for g: Array in [[Vector2(600, 600), Color(0.13, 0.19, 0.07), 0.0], [(seat["rect"] as Rect2).size, Color(0.24, 0.2, 0.14), 0.03]]:
		var pl := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = g[0]
		var gm := StandardMaterial3D.new()
		gm.albedo_color = g[1]
		pm.material = gm
		pl.mesh = pm
		pl.position = Vector3(mid.x, y0 + float(g[2]), mid.y)
		root.add_child(pl)
	var n := 0
	var top := 0.0
	for i in parts.size():
		var pf: Dictionary = built[i] if built[i] is Dictionary else {}
		if not is_instance_valid(pf.get("mesh")):
			print("seat_look: no mesh for ", parts[i]["type"])
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = pf["mesh"]
		for si in mi.mesh.get_surface_count():
			mi.set_surface_override_material(si, glow if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else mat)
		mi.transform = RegionSites.part_xf(parts[i])
		root.add_child(mi)
		top = maxf(top, (mi.transform * mi.mesh.get_aabb()).end.y - y0)
		n += 1
	var arms := HeraldryGenerator.generate_for_faction({"id": 7 + T.PEOPLES.find(people), "serial": 7, "name": people, "heraldry_seed": 4711 + T.PEOPLES.find(people)}, 1, people)
	var cloth := RealmArms._bake(arms)
	for q: Array in seat["arms"]:
		var bm := MeshInstance3D.new()
		bm.mesh = cloth
		for si2 in cloth.get_surface_count() if cloth != null else 0:
			bm.set_surface_override_material(si2, RigBake.material())
		bm.transform = Transform3D(Basis(Vector3.UP, float(int(q[1])) * PI * 0.5), Vector3((q[0] as Vector2).x, y0, (q[0] as Vector2).y))
		root.add_child(bm)
	print("seat_look: %s, %d parts, highest %.1f m, %s" % [people, n, top, str(seat["rect"])])
	var half: Vector2 = (seat["rect"] as Rect2).size * 0.5
	var out_dir := SettlementPlanner.SitePlan.turn(int(seat["rot"]), Vector2(0, 1))
	var deep := absf(out_dir.x) * half.x + absf(out_dir.y) * half.y
	var side := Vector2(-out_dir.y, out_dir.x)
	var from := out_dir * 0.8 + side * 0.55                      # the sun shines on the gate, from the left
	sun.look_at_from_position(Vector3(from.x, 0.85, from.y), Vector3.ZERO)
	var cam := Camera3D.new()
	cam.far = 900.0
	root.add_child(cam)
	cam.make_current()
	var at := func(along: float, across: float, h: float) -> Vector3:
		var p := mid + out_dir * along + side * across
		return Vector3(p.x, y0 + h, p.y)
	for v: Array in [["road", 42.0, at.call(deep + 46.0, 16.0, 3.0), at.call(0.0, 0.0, 6.0)], ["court", 68.0, at.call(deep - 5.0, 1.0, 1.7), at.call(-deep, 0.0, 4.5)], ["above", 45.0, at.call(deep + 38.0, 30.0, 52.0), at.call(-2.0, 0.0, 0.0)]]:
		cam.fov = float(v[1])
		cam.position = v[2]
		cam.look_at(v[3])
		for _k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("%s%s_%s.jpg" % [people, "_small" if T.small else "", v[0]]), 0.88)
	ow.free()
	quit(0)
