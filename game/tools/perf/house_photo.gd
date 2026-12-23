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
	var pf: Dictionary = craft.finish_structure(craft.grow_structure("apothecary", 101, {"culture": "hearthfolk", "biome": "mixed_forest", "wealth": 1}))
	var msh: ArrayMesh = pf["mesh"]
	var mi := MeshInstance3D.new()
	mi.mesh = msh
	for si in msh.get_surface_count():
		mi.set_surface_override_material(si, glow if msh.surface_get_name(si) == "glow" else mat)
	root.add_child(mi)
	for vw: Array in [["front", Vector3(1.0, 3.2, 13.0)], ["corner", Vector3(9.0, 4.5, 10.0)], ["back", Vector3(-8.0, 4.5, -11.0)]]:
		cam.global_position = vw[1]
		cam.look_at(Vector3(0.0, 2.8, 0.0))
		for _f in 24:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/apothecary_%s.png" % [_out, vw[0]])
	print("house photo done")
	ow.free()
	quit()
