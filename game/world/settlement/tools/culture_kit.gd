extends SceneTree
## Every culture's buildings side by side on a bare green (no game, no terrain): what a culture's houses, its hall, its
## temple look like from the street, before a town is made of them. GPU, short:
##
##   godot --path game --script res://world/settlement/tools/culture_kit.gd -- out=/abs/dir \
##       [rows=imperial:whitewash/tile_terracotta:cottage+townhouse+shop_house,fjordfolk::longhouse] [biome=temperate_meadow] [wealth=2]
##
## A row is culture:walls/roof:type+type+...; walls/roof may be empty (the grammar's own choice). One picture a row
## (kit_<n>_<culture>.png, 1920x720) and one of all rows from above.

const Craft := preload("res://world/grammar/voxel_craft.gd")

var _specs: Array = []
var _built: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _grow(i: int) -> void:
	var sp: Dictionary = _specs[i]
	var craft := Craft.new()
	_built[i] = craft.build_structure(String(sp["type"]), int(sp["seed"]), sp["ctx"])


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	var out := String(args.get("out", ""))
	DirAccess.make_dir_recursive_absolute(out)
	var biome := String(args.get("biome", "temperate_meadow"))
	var wealth := String(args.get("wealth", "2")).to_int()
	var rows: Array = String(args.get("rows", "")).split(",", false)
	for ri in rows.size():
		var f: PackedStringArray = String(rows[ri]).split(":")
		var types: PackedStringArray = f[2].split("+", false)
		for ti in types.size():
			var ctx := {"culture": f[0], "biome": biome, "wealth": wealth}
			if f[1] != "":
				ctx["look"] = {"walls": f[1].get_slice("/", 0), "roof": f[1].get_slice("/", 1)}
			_specs.append({"type": types[ti].get_slice("#", 0), "seed": 101 + ti * 13 + (types[ti].get_slice("#", 1).to_int() if types[ti].contains("#") else 0), "ctx": ctx, "row": ri, "col": ti, "culture": f[0]})
	_built.resize(_specs.size())
	var t0 := Time.get_ticks_msec()
	var grp := WorkerThreadPool.add_group_task(_grow, _specs.size(), -1, true, "culture kit")
	while not WorkerThreadPool.is_group_task_completed(grp):
		await process_frame
	WorkerThreadPool.wait_for_group_task_completion(grp)
	print("culture_kit: %d buildings grown in %d ms" % [_specs.size(), Time.get_ticks_msec() - t0])
	root.size = Vector2i(1920, 720)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.86)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ow := VoxelOverworld.new()
	var mat := ow.material()
	var glow := ow.glow_material()
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.32, 0.42, 0.2)
	pm.material = gm
	ground.mesh = pm
	root.add_child(ground)
	var widths := {}
	for i in _specs.size():
		var pf: Dictionary = _built[i]
		if not pf.has("mesh"):
			print("culture_kit: %s has no mesh" % str(_specs[i]))
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = pf["mesh"]
		for si in mi.mesh.get_surface_count():
			mi.set_surface_override_material(si, glow if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else mat)
		var row := int(_specs[i]["row"])
		var bb := mi.mesh.get_aabb()
		var x := float(widths.get(row, 0.0))
		mi.position = Vector3(x - bb.position.x, 0.0, float(row) * -26.0)
		widths[row] = x + bb.size.x + 1.5
		root.add_child(mi)
		print("culture_kit: %s %s %.1f x %.1f x %.1f m" % [_specs[i]["culture"], _specs[i]["type"], bb.size.x, bb.size.y, bb.size.z])
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 600.0
	root.add_child(cam)
	cam.make_current()
	for ri2 in rows.size():
		var w := float(widths.get(ri2, 10.0))
		for m2: Node in root.get_children():
			if m2 is MeshInstance3D and m2 != ground:
				(m2 as MeshInstance3D).visible = absf((m2 as MeshInstance3D).position.z + float(ri2) * 26.0) < 1.0
		var dist := maxf(w * 0.66, 14.0)
		cam.position = Vector3(w * 0.5 - w * 0.12, 5.0 + w * 0.07, float(ri2) * -26.0 + dist + 4.0)
		cam.look_at(Vector3(w * 0.5, 2.6, float(ri2) * -26.0))
		for _k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("kit_%02d_%s.png" % [ri2, String(rows[ri2]).get_slice(":", 0)]))
		# The silhouette of the same row: black on white, level with the eye. The cultures must still be told apart.
		sun.visible = false
		ground.visible = false
		env.background_color = Color.WHITE
		env.ambient_light_energy = 0.0
		cam.position = Vector3(w * 0.5, 3.4, float(ri2) * -26.0 + w * 0.8 + 4.0)
		cam.look_at(Vector3(w * 0.5, 3.4, float(ri2) * -26.0))
		var black := StandardMaterial3D.new()
		black.albedo_color = Color.BLACK
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		for m3: Node in root.get_children():
			if m3 is MeshInstance3D:
				(m3 as MeshInstance3D).material_override = black
		for _k3 in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("shape_%02d_%s.png" % [ri2, String(rows[ri2]).get_slice(":", 0)]))
		for m4: Node in root.get_children():
			if m4 is MeshInstance3D:
				(m4 as MeshInstance3D).material_override = null
		sun.visible = true
		ground.visible = true
		env.background_color = Color(0.62, 0.74, 0.86)
		env.ambient_light_energy = 0.7
	ow.free()
	quit(0)
