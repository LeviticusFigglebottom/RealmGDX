extends SceneTree
## The beasts' places by themselves, for judging before anyone walks to them: a sloping ground of their land, a grown man for size, the
## living where they stand. Needs a display. Four views a form: from 80 m, from the way in, at his eyes, and from above.
##   godot --path game --script res://world/wild/beasts/tools/beast_places_studio.gd -- out=<dir> [only=a,b] [key=7,8,9 or 7p2: by its third plan] [hour=day|dusk|night]
##     [state={'cleared':true}] [land=temperate|dry|cold|ash] [slope=0.08] [views=far,way,eye,top] [size=1280x720] [tag=x]

const FLOOR := {"dragon_skeleton": "#66793f", "termite_cathedral": "#a89455", "wolf_den": "#57703a"}
const LAND := {"dry": "#a89455", "cold": "#8a8a72", "ash": "#5a5654"}

var world: Node3D
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var out := String(a.get("out", "user://beast_places"))
	DirAccess.make_dir_recursive_absolute(out)
	var sz := String(a.get("size", "1280x720")).split("x")
	DisplayServer.window_set_size(Vector2i(int(sz[0]), int(sz[1])))
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	var hour := String(a.get("hour", "day"))
	world = Node3D.new()
	root.add_child(world)
	_light(hour)
	cam = Camera3D.new()
	cam.fov = 50.0
	cam.far = 400.0
	root.add_child(cam)
	cam.make_current()
	var ow := VoxelOverworld.new()
	var stand := ScenicStand.new()
	var mats: Array = [ow.tree_material(), ow.glow_material()]
	BeastPlaces.groups()
	var slope := float(a.get("slope", "0.07"))
	var hill := func(x: float, z: float) -> float:
		return -slope * z + 0.35 * sin(x * 0.11) * cos(z * 0.09) + 0.05 * sin(x * 0.9 + 1.0) * cos(z * 0.8) - 0.0
	var h0 := float(hill.call(0.0, 0.0))
	var g := func(x: float, z: float) -> float: return float(hill.call(x, z)) - h0
	var st: Variant = JSON.parse_string(String(a.get("state", "{}")).replace("'", "\""))
	var views := String(a.get("views", "far,way,eye,top")).split(",")
	for id: String in (String(a["only"]).split(",") if a.has("only") else PackedStringArray(BeastPlaces.IDS)):
		for ks: String in String(a.get("key", "7")).split(","):
			var with: Dictionary = (st as Dictionary).duplicate() if st is Dictionary else {}
			if ks.contains("p"):                              # key=7p2: by its third plan (BeastPlaces.PLANS)
				with["plan"] = int(ks.get_slice("p", 1))
			await _one(id, int(ks.get_slice("p", 0)), g, with, a, views, out, mats, stand, hour)
	stand.free()
	ow.free()
	quit()


func _one(id: String, key: int, g: Callable, st: Dictionary, a: Dictionary, views: PackedStringArray, out: String, mats: Array, stand: ScenicStand, hour: String) -> void:
	var land := String(a.get("land", "dry" if id == "termite_cathedral" else "temperate"))
	var shade := Color(String(LAND.get(land, FLOOR.get(id, "#66793f"))))
	var lies := shade.srgb_to_linear() * VoxelOverworld.ALBEDO_GAIN      # the body asks the ground it stands on, here as in the country
	lies.a = 1.0
	st["tint"] = func(_x: float, _z: float) -> Color: return lies
	st["land"] = [lies, lies, lies, lies]
	var t0 := Time.get_ticks_usec()
	var made := BeastPlaces.grow(id, key, g, st, land)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var far := (BeastPlaces.grow(id, key, g, st, land, 1)["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var node := Node3D.new()
	world.add_child(node)
	ScenicView.dress(node, made, mats[0], mats[1], stand.pool_material())
	node.add_child(_floor(g, shade))
	for l: Dictionary in made["lamps"]:
		var om := OmniLight3D.new()
		om.light_color = l["color"]
		om.omni_range = float(l["range"])
		om.light_energy = float(l["energy"]) if hour != "day" else 0.0
		node.add_child(om)
		om.position = l["at"]
	CreatureSpec.add_dir(DataRoot.path("themes/fantasy/lands/fauna_creatures"))      # as RegionFaunaView does in the country
	var si := StandIns.make(node, "Beasts")
	for b: Dictionary in made["beasts"]:
		var rec := si.beast(String(b["species"]), b["at"], float(b["yaw"]), String(b["clip"]), 0, float(b["scale"]))
		if rec.is_empty():
			print("NO BEAST ", b)
	var man := _man()
	node.add_child(man)
	man.position = Vector3(1.0, float(g.call(1.0, 1.2)), 1.2)
	man.rotation.y = PI
	var box := (node.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_aabb()
	print("PLACE %s key %d: %d triangles (%d farther off), %.0f ms, %s, %d walls, %d beasts, %d ways" % [id, key, (made["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3, far, ms, str(box.size.snappedf(0.1)), (made["solids"] as Array).size(), (made["beasts"] as Array).size(), (made["paths"] as Array).size()])
	var tall := float(BeastPlaces.ASKS[id]["tall"])
	var rad := float(BeastPlaces.ASKS[id]["radius"])
	for vw in views:
		var eye := Vector3.ZERO
		var to := Vector3(0, tall * 0.4, -2.0)
		cam.fov = 50.0
		match vw:
			"far":
				eye = Vector3(14, 0, 78)
				eye.y = float(g.call(eye.x, eye.z)) + 1.7
				cam.fov = 34.0
			"way":
				eye = Vector3(rad * 0.75, 0, rad * 1.15)
				eye.y = float(g.call(eye.x, eye.z)) + 2.0
			"eye":
				eye = Vector3(-1.1, 0, 5.4)
				eye.y = float(g.call(eye.x, eye.z)) + 1.65
				to = Vector3(0.3, minf(tall * 0.3, 1.8), -3.0)
			"top":
				eye = Vector3(-rad * 0.9, rad * 1.05, rad * 0.95)
				to = Vector3(0, 0.8, 0)
			"side":
				eye = Vector3(-rad * 1.3, 0, -1.0)
				eye.y = float(g.call(eye.x, eye.z)) + 2.0
				to = Vector3(0, tall * 0.35, -2.0)
		cam.position = eye
		cam.look_at(to)
		for _f in 6:
			await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_png(out.path_join("%s_%d%s%s_%s.png" % [id, key, "p%d" % int(st["plan"]) if st.has("plan") else "", String(a.get("tag", "")), vw]))
	node.queue_free()
	await process_frame


func _floor(g: Callable, shade: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 90
	const C := 2.0
	var base := shade.srgb_to_linear() * VoxelOverworld.ALBEDO_GAIN
	for j in N:
		for i in N:
			var x := (float(i) - N * 0.5) * C
			var z := (float(j) - N * 0.55) * C
			var k := 0.92 + 0.16 * VoxelVolume.hash3(i, j, 5)
			for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(Color(base.r * k, base.g * k, base.b * k))
				var px := x + q.x * C
				var pz := z + q.y * C
				st.set_normal(Vector3(float(g.call(px - 0.5, pz)) - float(g.call(px + 0.5, pz)), 1.0, float(g.call(px, pz - 0.5)) - float(g.call(px, pz + 0.5))).normalized())
				st.add_vertex(Vector3(px, float(g.call(px, pz)) - 0.01, pz))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	mi.material_override = m
	return mi


func _light(hour: String) -> void:
	var night := hour == "night"
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.6, 0.8, 30.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"sky_night", 1.0 if night else (0.35 if hour == "dusk" else 0.0))
	RenderingServer.global_shader_parameter_set(&"sky_horizon", Color("#a9c4dc"))
	RenderingServer.global_shader_parameter_set(&"sky_zenith", Color("#5a88c0"))
	var we := WorldEnvironment.new()
	var env := Environment.new()
	we.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = {"night": Color("#0c1220"), "dusk": Color("#c98a72")}.get(hour, Color("#a9c4dc"))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = {"dusk": Color("#8a86b4")}.get(hour, Color("#a8bcd8"))
	env.ambient_light_energy = {"night": 0.12, "dusk": 0.55}.get(hour, 0.9)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.0012
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-9, 62, 0) if hour == "dusk" else Vector3(-38, 40, 0)
	sun.light_energy = {"night": 0.12, "dusk": 1.7}.get(hour, 2.6)
	sun.light_color = {"night": Color("#8fa8d8"), "dusk": Color("#ff9a58")}.get(hour, Color("#fff0d4"))
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_max_distance = 110.0
	world.add_child(sun)


func _man() -> Node3D:
	var got := PersonFoe._describe({"person": {"role": "farmer", "culture": "hearthfolk"}, "kit": FigureSpec.NPC_KITS[&"working"], "acc": {}}, 77)
	var r := CrowdRig.from_desc(got["desc"] as Dictionary, RigBake.material(), null)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.on_floor = true
	an.leg_k = r.leg_k
	r.set_pose(an.evaluate(0.1))
	return r
