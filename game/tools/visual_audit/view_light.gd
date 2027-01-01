extends SceneTree
## The same hand and blade at the same place and hour in his own eyes and from outside: both must take the light alike, and the plane
## that faces the sun must still read as skin.
## For every row a picture as it is, one of the light before the tone curve (linear, LINEAR of it, no glow) and a mask (red and blue: his hand, green:
## what it holds). tools/visual_audit/view_light_read.py reads the numbers out of them.
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/view_light.gd -- out=<dir> [hours=12,17.5] [snow=1]
## A window (gdrun.sh -w).

const LINEAR := 0.12
const ROWS := [["own", "", ""], ["own_body_material", "", ""], ["own_full_sun", "", ""], ["pale_full_sun", "porcelain", "plain"], ["pale", "porcelain", "plain"], ["bronze", "bronze", "plain"], ["ebony", "ebony", "plain"], ["glove", "", "man_at_arms"]]

var _args := {"out": "user://view_light", "hours": "12,17.5"}
var _env: Environment
var _eye: CameraAttributesPractical
var _pc: PlayerController


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			_args[a.get_slice("=", 0)] = a.substr(a.find("=") + 1)
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_args["out"], name])


## As it is, and its light before the curve.
func _shot(name: String) -> void:
	await _save(name)
	var was := [_env.tonemap_mode, _env.tonemap_exposure, _env.glow_enabled]
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.tonemap_exposure = LINEAR
	_env.glow_enabled = false
	await _wait(2)
	await _save(name + ".lin")
	if name.ends_with("_own") and _eye != null:              # ... and without the eye's own getting used to the light
		print("LIGHT eye: auto %s, scale %.2f, times %.2f" % [_eye.auto_exposure_enabled, _eye.auto_exposure_scale, _eye.exposure_multiplier])
		var auto := _eye.auto_exposure_enabled
		_eye.auto_exposure_enabled = false
		await _wait(3)
		await _save(name + ".sum")
		_eye.auto_exposure_enabled = auto
	_env.tonemap_mode = was[0]
	_env.tonemap_exposure = was[1]
	_env.glow_enabled = was[2]
	print("LIGHT ", name)


func _flat(c: Vector3) -> ShaderMaterial:
	var m := _pc.vm._vm_mat.duplicate() as ShaderMaterial
	m.set_shader_parameter(&"use_voxel_surface_pbr", false)
	m.set_shader_parameter(&"use_vertex_color", false)
	m.set_shader_parameter(&"albedo_color", Color.BLACK)
	m.set_shader_parameter(&"specular", 0.0)
	m.set_shader_parameter(&"emission_color", c)
	m.set_shader_parameter(&"emission_energy", 60.0)
	return m


func _arm_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n: Node in _pc.vm.arm_r.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).is_visible_in_tree() and (n as MeshInstance3D).mesh != null:
			out.append(n as MeshInstance3D)
	return out


## Every mesh of the arm in `to` (by its name) instead of its own, `during` that.
func _in(to: Callable, during: Callable) -> void:
	var were: Array = []
	for mi: MeshInstance3D in _arm_meshes():
		for s in mi.mesh.get_surface_count():
			were.append([mi, s, mi.get_surface_override_material(s), mi.material_override])
			mi.material_override = null
			mi.set_surface_override_material(s, to.call(mi))
	await _wait(6)
	await during.call()
	for w: Array in were:
		if is_instance_valid(w[0]):
			(w[0] as MeshInstance3D).set_surface_override_material(w[1], w[2])
			(w[0] as MeshInstance3D).material_override = w[3]


func _skin(mesh: Mesh) -> String:
	var sum := Vector3.ZERO
	var most := Color.BLACK
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var c: Variant = a[Mesh.ARRAY_COLOR]
		var uv: Variant = a[Mesh.ARRAY_TEX_UV]
		if c == null or uv == null:
			continue
		for i in (c as PackedColorArray).size():
			if absf((uv as PackedVector2Array)[i].y - 8.0) < 0.5:
				sum += Vector3(c[i].r, c[i].g, c[i].b)
				most = c[i] if (c[i] as Color).get_luminance() > most.get_luminance() else most
				n += 1
	return "%d points of skin, mean %s, palest %s" % [n, (sum / maxf(n, 1)).snappedf(0.001), most]


func _main() -> void:
	DirAccess.make_dir_recursive_absolute(String(_args["out"]))
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(lv)
	await _wait(150)
	_pc = lv.get("player_ctrl")
	_pc.input_enabled = false
	lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	var hero: RigActor = lv.get("player_actor")
	var yard: Vector3 = (((lv.get("world") as Node).call("get_combat_anchors") as Dictionary)["village_training_yard"] as Dictionary)["center"]
	lv.get("world").call("teleport_player", hero, yard + Vector3(1.0, 0.1, 1.5))
	for n: Node in root.find_children("*", "WorldEnvironment", true, false):
		if n.get_viewport() == root:                       # (the hero's picture has a world of its own)
			_env = (n as WorldEnvironment).environment
			_eye = (n as WorldEnvironment).camera_attributes as CameraAttributesPractical
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.03
	root.add_child(cam)
	print("LIGHT skins ", HeroLook.ids("skin"), " dresses ", HeroLook.DRESSES)
	for mi: Node in hero.rig.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).mesh is ArrayMesh and (mi as MeshInstance3D).is_visible_in_tree():
			print("LIGHT body ", mi.name, " ", _skin((mi as MeshInstance3D).mesh))
	var own := _pc.vm._desc
	var sights: Array = []
	for h: String in String(_args["hours"]).split(","):
		sights.append([float(h), "clear", h.get_slice(".", 0)])
	if _args.has("snow"):
		sights.append([12.0, "snow", "snow"])
	for sight: Array in sights:
		lv.call("set_live_weather", sight[1])
		lv.get("atmosphere_rig").call("set_hour", sight[0], true)
		_pc.set_view(&"fp")
		_pc.cam.make_current()
		hero.fsm.set_block(true)
		await _wait(120)
		for l: Node in root.find_children("*", "Light3D", true, false):
			var li := l as Light3D
			if li.get_viewport() == root and li.is_visible_in_tree() and li.light_energy > 0.01 and (li is DirectionalLight3D or li.global_position.distance_to(_pc.cam.global_position) < 8.0):
				print("LIGHT %s: %s %s energy %.2f %s specular %.2f mask %x" % [sight[2], li.name, li.get_class(), li.light_energy, li.light_color, li.light_specular, li.light_cull_mask])
		print("LIGHT %s: ambient %.2f curve %d exposure %.2f glow %s %.2f bloom %.2f from %.2f" % [sight[2], _env.ambient_light_energy, _env.tonemap_mode, _env.tonemap_exposure, _env.glow_enabled, _env.glow_intensity, _env.glow_bloom, _env.glow_hdr_threshold])
		for row: Array in ROWS:
			if row[1] != "" or row[2] != "":
				var a := HeroLook.default_appearance()
				if row[1] != "":
					a["skin"] = row[1] if HeroLook.ids("skin").has(row[1]) else HeroLook.ids("skin")[0]
				_pc.vm._desc = HeroLook.rig_desc(a, row[2])
				_pc.vm._sculpt_arms()
				await _wait(50)
			elif row[0] == "own" and not is_same(_pc.vm._desc, own):
				_pc.vm._desc = own
				_pc.vm._sculpt_arms()
				await _wait(50)
			var name := "%s_%s" % [sight[2], row[0]]
			_pc.vm._vm_mat.set_shader_parameter(&"skin_sun", 0.0 if String(row[0]).ends_with("full_sun") else 1.0)
			if row[0] == "own_body_material":
				await _in(func(_mi: MeshInstance3D) -> Material: return RigBake.material(), _shot.bind(name))
				continue
			if sight == sights[0]:
				for mi: MeshInstance3D in _arm_meshes():
					if mi.name == "Hand":
						print("LIGHT hand %s: %s" % [row[0], _skin(mi.mesh)])
			await _shot(name)
			await _in(func(mi: MeshInstance3D) -> Material: return _flat(Vector3(1, 0, 1) if mi.name == "Hand" else Vector3(0, 1, 0) if mi.name != "Sleeve" else Vector3.ZERO), _save.bind(name + ".mask"))
		_pc.set_view(&"tp")
		await _wait(40)
		var c: Vector3 = hero.weapon.global_position if is_instance_valid(hero.weapon) else hero.global_position + Vector3.UP * 1.2
		cam.look_at_from_position(hero.global_position + Vector3(0, 1.75, 0) + hero.global_basis.z * 0.25 - hero.global_basis.x * 0.1, c)
		cam.make_current()
		await _wait(8)
		cam.make_current()
		await _shot("%s_tp" % sight[2])
		cam.clear_current(true)
	quit()
