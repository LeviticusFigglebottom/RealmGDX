extends SceneTree
## The plants, trees and set pieces by themselves under the valley's kind of sun, for judging shapes and colours before
## walking to them. Needs a window.
##   godot --path game --script res://world/nature/tools/nature_studio.gd -- out=<dir> [rows=plants,trees,under,pieces,cave] [dress=sand|red|ash|white]
##     [only=a,b] [season=0..4, its fraction how far through it] [hour=low] [snow=0..1, as much as lies at their feet]

const Plants := preload("res://world/nature/plant_meshes.gd")
const Cave := preload("res://world/nature/cave_plants.gd")
const Pieces := preload("res://world/nature/nature_pieces.gd")
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")

var _out := ""
var _dress := ""                       # pieces as a land wears them: dress=sand|red|ash|white
var _rows: PackedStringArray = ["plants", "under", "trees", "pieces"]
var _only: PackedStringArray = []
var _season := 0.0
var _low := false
var _snow := 0.0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"out": _out = a.substr(4)
			"rows": _rows = v.split(",", false)
			"only": _only = v.split(",", false)
			"dress": _dress = v
			"season": _season = float(v)
			"hour": _low = v == "low"
			"snow": _snow = float(v)
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	root.msaa_3d = Viewport.MSAA_2X
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.6, 0.8, 30.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#a9c4dc")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#a8bcd8")
	env.environment.ambient_light_energy = 0.9
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-18 if _low else -48, 150 if _low else 35, 0)
	sun.light_energy = 2.6
	sun.light_color = Color("#fff0d4")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	root.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(600, 600)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.050, 0.085, 0.022).linear_to_srgb()
	fm.roughness = 1.0
	floor_mi.material_override = fm
	root.add_child(floor_mi)
	var cam := Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	cam.make_current()
	var pmat := ShaderMaterial.new()
	pmat.shader = load("res://shaders/nature_plant.gdshader")
	var tmat := ShaderMaterial.new()
	tmat.shader = load("res://shaders/nature_tree.gdshader")
	tmat.set_shader_parameter(&"year", GroundCarpet.year_of(int(_season), fposmod(_season, 1.0)))
	if _snow > 0.0:                                          # one snowy land under everything (RegionBiomeLook's tables, by hand)
		var pal := Image.create(152, 1, false, Image.FORMAT_RGBAF)
		pal.set_pixel(0, 0, Color(1, 1, 1, 2.0))
		pal.set_pixel(145, 0, Color("#eef0f4").srgb_to_linear())
		pal.set_pixel(146, 0, Color(1.0 - 2.0 * _snow, 1.0, 1.0, 0.0))
		pal.set_pixel(147, 0, Color(1, 1, 1, 1))
		var map := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		map.set_pixel(0, 0, Color(0, 0, 0, 0))
		tmat.set_shader_parameter(&"region_look", true)
		tmat.set_shader_parameter(&"snowy", true)
		tmat.set_shader_parameter(&"look_map", ImageTexture.create_from_image(map))
		tmat.set_shader_parameter(&"look_pal", ImageTexture.create_from_image(pal))
		tmat.set_shader_parameter(&"look_rect", Vector4(-500, -500, 1000, 1))
		fm.albedo_color = Color("#8a9284").lerp(Color("#eef0f4"), _snow)
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://shaders/voxel_glow.gdshader")
	for row: String in _rows:
		var names: Array = []
		var made := {}
		var step := 1.0
		match row:
			"plants":
				names = Plants.KINDS.keys()
			"trees", "under":
				var fs := FloraSet.new()
				for v: String in fs.variants.keys() + Bank.FINE_SPECS.keys():
					var spec: Dictionary = fs.variants.get(v, Bank.FINE_SPECS.get(v, {}))
					if bool(spec.get("tree", false)) == (row == "trees") and _wanted(v):
						var lv := fs.fine_levels(v)
						if not lv.is_empty():
							names.append(v)
							made[v] = lv
				step = 9.0 if row == "trees" else 3.2
			"pieces":
				names = Pieces.KINDS
				step = 17.0
			"cave":                                         # as a cave shows them: no sun, a torch in the room, their own small lights
				names = Cave.kinds()
				step = 3.4
				sun.visible = false
				env.environment.background_color = Color("#0b0d12")
				env.environment.ambient_light_energy = 0.16
				fm.albedo_color = Color("#4c4a48")
		names = names.filter(_wanted)
		var per := 8 if row != "pieces" else 3
		if row == "trees":
			per = 6
		elif row == "cave":
			per = 5
		var page := 0
		while page * per < names.size():
			var holder := Node3D.new()
			root.add_child(holder)
			var part: Array = names.slice(page * per, (page + 1) * per)
			for i in part.size():
				var x := (float(i) - float(per - 1) * 0.5) * step
				var nm := String(part[i])
				if row == "plants":
					var am := ArrayMesh.new()
					am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Plants.build(nm))
					am.surface_set_material(0, pmat)
					for k in 3:
						var mm := MultiMesh.new()
						mm.transform_format = MultiMesh.TRANSFORM_3D
						mm.use_custom_data = true
						mm.mesh = am
						mm.instance_count = 1
						mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 2.1 * k), Vector3(x + 0.27 * (k - 1), 0, -0.35 * float(k % 2))))
						mm.set_instance_custom_data(0, Color(0.050, 0.085, 0.022, 0.2 + 0.3 * k))
						var mi := MultiMeshInstance3D.new()
						mi.multimesh = mm
						holder.add_child(mi)
				elif row == "cave":
					_cave(holder, nm, Vector3(x, 0, 0))
				elif row == "pieces":
					var r := Pieces.make(nm, 77 + i, Pieces.NEAR, _dress)
					_mesh(holder, r, tmat, gmat, Vector3(x, 0, 0), 1.0, 2.0)
				else:
					var sc := 1.36 if row == "trees" else 1.0
					_mesh(holder, made[nm][0], tmat, gmat, Vector3(x, 0, 0), sc, 1.0, nm)
					if row == "trees":
						_mesh(holder, made[nm][1], tmat, gmat, Vector3(x, 0, -16), sc, 1.0, nm)
						_mesh(holder, made[nm][2], tmat, gmat, Vector3(x, 0, -32), sc, 1.0, nm)
				var lb := Label3D.new()
				lb.text = nm
				lb.pixel_size = 0.0011 * step if row != "pieces" else 0.012
				lb.font_size = 48
				lb.position = Vector3(x, 0.03 * step, 0.55 * step if row != "pieces" else 7.5)
				lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				holder.add_child(lb)
			match row:
				"plants":
					cam.position = Vector3(0, 1.5, 5.6)
					cam.look_at(Vector3(0, 0.45, 0))
				"cave":
					var torch := OmniLight3D.new()
					torch.position = Vector3(-3.0, 2.6, 5.0)
					torch.light_color = Color("#ffb070")
					torch.light_energy = 2.4
					torch.omni_range = 16.0
					holder.add_child(torch)
					cam.position = Vector3(0, 3.0, 19.0 if page < 2 else 24.0)
					cam.look_at(Vector3(0, 1.4 if page < 2 else 3.0, 0))
				"under":
					cam.position = Vector3(0, 4.0, 19.0)
					cam.look_at(Vector3(0, 0.9, 0))
				"trees":
					cam.position = Vector3(0, 7.0, 42.0)
					cam.look_at(Vector3(0, 6.0, 0))
				"pieces":
					cam.position = Vector3(0, 9.0, 36.0)
					cam.look_at(Vector3(0, 1.8, 0))
			for _f in 20:
				await process_frame
			RenderingServer.force_draw()
			root.get_texture().get_image().save_jpg(_out.path_join("%s_%d.jpg" % [row, page]), 0.93)
			holder.queue_free()
			page += 1
	quit()


func _wanted(v: String) -> bool:
	return _only.is_empty() or _only.has(v)


## A plant of the caves with its light, beside a post as high as a man.
func _cave(holder: Node3D, kind: String, at: Vector3) -> void:
	var d := Cave.grow(kind, 0)
	var am := ArrayMesh.new()
	for side: Array in [[d["arrays"], false], [d["glow_arrays"], true]]:
		if not (side[0] as Array).is_empty():
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, side[0])
			am.surface_set_material(am.get_surface_count() - 1, Cave.material(side[1]))
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = at + (Vector3(0, 1.3, 0) if kind == Cave.WALL else Vector3.ZERO)
	holder.add_child(mi)
	if d["glow"] != Color.BLACK:
		var l := OmniLight3D.new()
		l.light_color = d["glow"]
		l.light_energy = 0.7
		l.omni_range = 4.0
		l.position = at + Vector3(0, float(d["height_m"]) * 0.6, 0.7)
		holder.add_child(l)
	var post := MeshInstance3D.new()
	post.mesh = BoxMesh.new()
	(post.mesh as BoxMesh).size = Vector3(0.08, 1.8, 0.08)
	post.position = at + Vector3(1.6, 0.9, 0)
	holder.add_child(post)


func _mesh(holder: Node3D, r: Dictionary, tmat: Material, gmat: Material, at: Vector3, s: float, like: float, kind := "") -> void:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r["arrays"])
	am.surface_set_material(0, tmat)
	if r.has("glow"):
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r["glow"])
		am.surface_set_material(1, gmat)
	var mi := MeshInstance3D.new()
	mi.mesh = am
	mi.position = at
	mi.scale = Vector3.ONE * s
	holder.add_child(mi)
	mi.set_instance_shader_parameter(&"tree_like", like)
	if kind != "":
		var au := (Bank.new() as RefCounted).call(&"autumn_of", kind) as Color
		mi.set_instance_shader_parameter(&"autumn", Vector4(au.r, au.g, au.b, au.a))
