extends SceneTree
## A lineup of buildings and props under one light, to choose styles by eye (needs a window):
##   godot --path game --script res://world/settlement/dress/tools/dress_lineup.gd -- out=<dir> [rows=inns,homes,props,mine]
## Each row is a line of prefabs 16 m apart, photographed four at a time; prints each prefab's name and size.

const DressProps := preload("res://world/settlement/dress/dress_props.gd")

var _out := "user://dress_lineup"
var _rows: Array[String] = ["inns", "homes", "props", "mine"]


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("rows="):
			_rows.clear()
			for r: String in a.substr(5).split(",", false):
				_rows.append(r)
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.75, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.7
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 150.0, 0.0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.36, 0.52, 0.22)
	pm.material = gm
	ground.mesh = pm
	root.add_child(ground)
	var ow := VoxelOverworld.new()
	var mat := ow.material()
	var glow := ow.glow_material()
	var kit := RegionSites.new()
	var cam := Camera3D.new()
	cam.fov = 50.0
	root.add_child(cam)
	cam.make_current()
	var rows := {}
	var inns: Array = []
	for cu: String in ["hearthfolk", "hedgefolk", "fenfolk", "fjordfolk", "clanfolk", "forgefolk", "wellfolk", "imperial"]:
		inns.append(["tavern %s mixed_forest" % cu, {"kind": "structure", "type": "tavern", "seed": 114, "style": {"culture": cu, "biome": "mixed_forest", "wealth": 1}}])
	for bi: String in ["temperate_meadow", "pine_upland", "lakeland", "deepwood"]:
		inns.append(["tavern hearthfolk %s" % bi, {"kind": "structure", "type": "tavern", "seed": 127, "style": {"culture": "hearthfolk", "biome": bi, "wealth": 1}}])
	for ty: String in ["trading_post", "granary", "longhouse", "shop_house"]:
		inns.append(["%s hearthfolk mixed" % ty, {"kind": "structure", "type": ty, "seed": 140, "style": {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 2}}])
	inns.append(["tavern_hall prop", {"kind": "prop", "type": "tavern_hall", "seed": 1}])
	rows["inns"] = inns
	var homes: Array = []
	for cu2: String in ["hearthfolk", "hedgefolk", "fenfolk", "fjordfolk", "clanfolk", "forgefolk", "wellfolk", "canopy_kin"]:
		homes.append(["cottage %s mixed_forest w1" % cu2, {"kind": "structure", "type": "cottage", "seed": 153, "style": {"culture": cu2, "biome": "mixed_forest", "wealth": 1}}])
	for bi2: String in ["temperate_meadow", "pine_upland", "lakeland", "deepwood", "taiga", "fen", "birch_hills", "coastal_cliffs"]:
		homes.append(["cottage hearthfolk %s w1" % bi2, {"kind": "structure", "type": "cottage", "seed": 166, "style": {"culture": "hearthfolk", "biome": bi2, "wealth": 1}}])
	for ty2: String in ["croft", "longhouse", "townhouse", "shop_house"]:
		for w: int in [0, 2]:
			homes.append(["%s hearthfolk mixed w%d" % [ty2, w], {"kind": "structure", "type": ty2, "seed": 179, "style": {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": w}}])
	rows["homes"] = homes
	var props: Array = []
	for pk: String in ["garden", "woodpile", "washing_line", "barrels", "crates", "handcart", "chicken_coop", "beehive_garden", "flower_tubs", "water_trough",
			"hitching_rail", "sign", "junction_signpost", "milestone", "shepherd_fold", "jetty", "hay_wagon", "cart_rest", "smith_stock", "bench",
			"hay_rick_and_wain", "field_corner_scarecrow", "woodcutters_camp", "tree_ring"]:
		props.append([pk, {"kind": "prop", "type": pk, "seed": 3}])
	rows["props"] = props
	var mine: Array = []
	for mk: String in DressProps.KINDS:
		mine.append([mk, {"dress": mk, "seed": 3}])
	rows["mine"] = mine
	var z := 0.0
	var craft := RegionSites.Craft.new()
	for rn: String in _rows:
		var list: Array = rows.get(rn, [])
		var holder := Node3D.new()
		root.add_child(holder)
		for i in list.size():
			var spec: Dictionary = list[i][1]
			var pf: Dictionary = DressProps.build(craft, String(spec["dress"]), int(spec["seed"])) if spec.has("dress") else kit.prefab(spec)
			if pf.is_empty() or not pf.has("mesh"):
				print("lineup: %s EMPTY" % list[i][0])
				continue
			var msh: ArrayMesh = pf["mesh"]
			var mi := MeshInstance3D.new()
			mi.mesh = msh
			for si in msh.get_surface_count():
				mi.set_surface_override_material(si, glow if msh.surface_get_name(si) == "glow" else mat)
			mi.position = Vector3(float(i) * 16.0, 0.0, z)
			holder.add_child(mi)
			var ab := msh.get_aabb()
			print("lineup: %s #%d %s size %s aabb %s .. %s top %s" % [rn, i, list[i][0], str(pf.get("size", Vector3.ZERO)), str(ab.position.snappedf(0.01)), str(ab.end.snappedf(0.01)), str(pf.get("top", "-"))])
		for k in range(0, list.size(), 4):
			var close := rn == "props" or rn == "mine"
			cam.global_position = Vector3(float(k) * 16.0 + 24.0, 9.0 if close else 12.0, z + (34.0 if close else 44.0))
			cam.look_at(Vector3(float(k) * 16.0 + 24.0, 2.0 if close else 4.0, z))
			if close:
				cam.fov = 38.0
			else:
				cam.fov = 50.0
			for _f in 20:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%02d.png" % [_out, rn, k / 4])
		holder.queue_free()
		await process_frame
	quit()
