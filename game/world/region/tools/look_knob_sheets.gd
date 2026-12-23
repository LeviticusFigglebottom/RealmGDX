extends SceneTree
## The look rules (LookKnobs) side by side, one picture a rule: the same homes of a village street grown at the rule's
## low (back row, left third), default (middle) and high (right third) value, in the game's own materials. Needs a window:
##   godot --path game --script res://world/region/tools/look_knob_sheets.gd -- out=<dir> [only=content.age_bias,...]
## Rules that move whole places (flora, places of interest, overlays, clutter, contrast) are photographed in the real
## game instead: region_tour.gd with set=<knob>=<value>.

const Craft := preload("res://world/grammar/voxel_craft.gd")
const HOMES := [["cottage", 153, "hearthfolk", "mixed_forest"], ["longhouse", 166, "fjordfolk", "pine_upland"], ["townhouse", 179, "imperial", "temperate_meadow"], ["cottage", 192, "clanfolk", "birch_hills"]]
const RULES := [["content.storeys_max", 1, 2, 3], ["content.variety", 0.0, 1.0, 2.0], ["content.age_bias", -1.0, 0.0, 1.0],
	["culture.style_spread", 0.0, 1.0, 2.0], ["culture.biome_adaptation", 0.0, 0.8, 1.0]]

var _out := "user://look_knobs"
var _only: PackedStringArray = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",", false)
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.75, 0.9)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.9)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.30, 0.42, 0.19)
	pm.material = gm
	ground.mesh = pm
	root.add_child(ground)
	var ow := VoxelOverworld.new()
	var mat := ow.material()
	var glow := ow.glow_material()
	var cam := Camera3D.new()
	cam.fov = 46.0
	root.add_child(cam)
	cam.make_current()
	var craft := Craft.new()
	for rule: Array in RULES:
		var key := String(rule[0])
		if not _only.is_empty() and not _only.has(key):
			continue
		var holder := Node3D.new()
		root.add_child(holder)
		for v in 3:
			var k := LookKnobs.of_building(LookKnobs.from({key: rule[v + 1]}))
			for h in HOMES.size() * 2:
				var spec: Array = HOMES[h % HOMES.size()]
				var ctx := {"culture": spec[2], "biome": spec[3], "wealth": 1}
				if not k.is_empty():
					ctx["k"] = k
				var pf: Dictionary = craft.finish_structure(craft.grow_structure(spec[0], int(spec[1]) + (h / HOMES.size()) * 13, ctx))
				var msh: ArrayMesh = pf["mesh"]
				var mi := MeshInstance3D.new()
				mi.mesh = msh
				for si in msh.get_surface_count():
					mi.set_surface_override_material(si, glow if msh.surface_get_name(si) == "glow" else mat)
				# A row a value, the low one nearest: eight homes side by side.
				mi.position = Vector3((float(h) - 3.5) * 11.0, 0.0, -float(v) * 20.0)
				holder.add_child(mi)
			var lb := Label3D.new()
			lb.text = "%s = %s%s" % [key, str(rule[v + 1]), "  (default)" if v == 1 else ""]
			lb.font_size = 160
			lb.outline_size = 24
			lb.pixel_size = 0.009
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.position = Vector3(-34.0, 1.4, -float(v) * 20.0 + 8.0)
			holder.add_child(lb)
		for vw: Array in [["all", Vector3(0.0, 34.0, 52.0), Vector3(0.0, 1.0, -16.0)]]:
			cam.global_position = vw[1]
			cam.look_at(vw[2])
			for _f in 24:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [_out, key.replace(".", "_"), vw[0]])
			print("look_knob_sheets: ", key)
		holder.queue_free()
		await process_frame
	quit()
