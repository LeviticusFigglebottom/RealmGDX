extends SceneTree
## The scenic places' forms by themselves, for judging outline and colour before walking to them. Needs a display.
##   godot --path game --script res://world/wild/places/tools/scenic_studio.gd -- out=<dir> [only=a,b] [spec={..}] [tag=x] [hour=day|dusk|night] [key=7] [size=1280x720] [near=1]

const Forms := preload("res://world/wild/places/scenic_forms.gd")
const Dark := preload("res://world/wild/places/scenic_forms_dark.gd")
const GROUND := {"door_in_sand": "#c8a26a", "one_tree": "#8a8a72", "scarecrow_wedding": "#6f8a3c", "long_swing": "#d8b088", "down_moon": "#64843e", "stray_field": "#5e5844",
	"eleven_shirts": "#5c6440", "returned_things": "#c4ccd2", "glass_shore": "#6a8050", "lamp_trees": "#4e5a3a",
	"acorn_bank": "#7a6a48", "gourd_council": "#4a4038", "hay_cathedral": "#a8a050", "borrowed_axe": "#4e6a34", "letter_trees": "#7c9448", "crooked_house": "#453c38",
	"bell_field": "#6c9048", "hour_graves": "#6c5e74", "basket_shop": "#4e7a44", "leashed_stone": "#7c8a62", "answering_hollow": "#7c9448", "two_crofts": "#5c6440",
	"stump_school": "#4e6a34", "echo_saw": "#6a6a48"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(a.get("out", "user://scenic"))
	DirAccess.make_dir_recursive_absolute(out)
	var sz := String(a.get("size", "1280x720")).split("x")
	DisplayServer.window_set_size(Vector2i(int(sz[0]), int(sz[1])))
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	var night := String(a.get("hour", "day")) == "night"
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.6, 0.8, 30.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"sky_night", 1.0 if night else 0.0)
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Color("#a9c4dc"))
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Color("#5a88c0"))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#0c1220") if night else Color("#a9c4dc")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#a8bcd8")
	env.environment.ambient_light_energy = 0.12 if night else 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 0.12 if night else 2.6
	sun.light_color = Color("#8fa8d8") if night else Color("#fff0d4")
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04                       # as AtmosphereRig's
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_max_distance = 60.0
	var dusk := String(a.get("hour", "day")) == "dusk"
	if dusk:                                       # the sun a hand above the hills, the sky half gone
		sun.rotation_degrees = Vector3(-9, 62, 0)
		sun.light_energy = 1.7
		sun.light_color = Color("#ff9a58")
		env.environment.background_color = Color("#c98a72")
		env.environment.ambient_light_color = Color("#8a86b4")
		env.environment.ambient_light_energy = 0.55
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.35)
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 45.0
	root.add_child(cam)
	cam.make_current()
	var stand := ScenicStand.new()
	var ow := VoxelOverworld.new()
	var mats: Array = [ow.tree_material(), ow.glow_material()]
	Forms.warm()
	var only := String(a.get("only", "")).split(",", false)
	var spec: Variant = JSON.parse_string(String(a.get("spec", "{}")).replace("'", "\""))        # the dark places' forms: only=told_stone spec={'scene':'battle','stage':0}
	for id: String in Forms.forms().keys() + Dark.DARK.keys():
		if not only.is_empty() and not only.has(id):
			continue
		var t0 := Time.get_ticks_usec()
		var made := Forms.make_form(id, int(a.get("key", "7"))) if Forms.has_form(id) else Dark.make_dark(id, int(a.get("key", "7")), PackedFloat32Array(), Dark.sample(spec))
		if made.has("kit"):
			ScenicView.grow_trees(made)
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		var node := ScenicStand.build(made, true, stand.material(), stand.pool_material(), mats if made.has("kit") else [])
		root.add_child(node)
		var floor_mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(300, 300)
		floor_mi.mesh = pm
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(String(GROUND.get(id, "#6a7a48")))
		var lc := fm.albedo_color.srgb_to_linear() * VoxelOverworld.ALBEDO_GAIN
		lc.a = 1.0
		fm.albedo_color = lc.linear_to_srgb()
		fm.roughness = 1.0
		floor_mi.material_override = fm
		node.add_child(floor_mi)
		for l: Dictionary in made["lights"]:
			var om := OmniLight3D.new()
			om.light_color = l["color"]
			om.omni_range = float(l["range"])
			om.light_energy = float(l["energy"]) if night or dusk else 0.0
			node.add_child(om)
			om.position = l["at"]
		for b: Dictionary in made["beasts"]:              # a stand-in: where the living one stands
			var bm := MeshInstance3D.new()
			var cap := CapsuleMesh.new()
			cap.radius = 0.07
			cap.height = 0.28
			bm.mesh = cap
			node.add_child(bm)
			bm.position = (b["at"] as Vector3) + Vector3(0, 0.14, 0)
		var box := (node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_aabb()
		var tris := (made["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		print("FORM %s: %d triangles, %.0f ms, %s, %d walls, %d beasts" % [id, tris, ms, str(box.size.snappedf(0.1)), (made["solids"] as Array).size(), (made["beasts"] as Array).size()])
		var r := maxf(float(made["radius"]), box.size.y * 0.62)
		var views: Array = [["", Vector3(0.45, 0.42, 1.0), 2.35], ["_eye", Vector3(0.12, 0.0, 1.0), 0.0]]
		for vw: Array in views:
			var mid := Vector3(box.get_center().x * 0.5, box.size.y * 0.42, box.get_center().z * 0.6)
			if float(vw[2]) > 0.0:
				cam.position = mid + (vw[1] as Vector3).normalized() * r * float(vw[2])
			else:                                          # a man's eyes, a few steps behind where he will stand
				var sp: Vector3 = made["spot"]
				cam.position = sp + Vector3(1.2, 1.7, 3.2)
			cam.look_at(mid if float(vw[2]) > 0.0 else Vector3(mid.x, clampf(mid.y, 0.9, 2.6), mid.z))
			for _f in 2:
				await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_jpg(out.path_join("%s%s%s%s.jpg" % [id, String(a.get("tag", "")), vw[0], "_night" if night else ("_dusk" if dusk else "")]), 0.9)
		node.queue_free()
		await process_frame
	stand.free()
	ow.free()
	quit()
