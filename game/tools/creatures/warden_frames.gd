extends SceneTree
## Lane creatures: the Vault Warden for judging, through VaultWardenBody (what the fight calls), a villager beside him for
## his size.
##   godot --path game --script res://tools/creatures/warden_frames.gd -- out=<dir> [part=day,vault,strip,face]
## day: standing at his post, each stroke raised and landing, the shield falling, the kneel, in daylight.
## vault: the same in a dark hall with one brazier, the light behind his visor to see by. strip: each stroke in ten moments,
## his walk, and the kneel. face: the broken helm, close. eyes (only when asked for): each wind-up at its half and its end
## as a hero two metres before him sees it in first person, one file a moment: can the stroke be told?

const MOMENTS := [["plinth", 0.0, false], ["stand", 0.2, false], ["overhead", 0.5, false], ["overhead", 0.6, false], ["left_cut", 0.5, false], ["left_cut", 0.62, false],
	["right_cut", 0.5, false], ["right_cut", 0.62, false], ["thrust", 0.5, false], ["thrust", 0.6, false], ["great_sweep", 0.5, true], ["great_sweep", 0.64, true],
	["shield_falls", 0.5, true], ["stand", 0.2, true], ["overhead", 0.5, true], ["kneel", 1.0, true]]

var _out := "user://"
var _parts: PackedStringArray = ["day", "vault", "strip", "face"]
var _vp: SubViewport = null
var _world: Node3D = null
var _cam: Camera3D = null
var _env: Environment = null
var _sun: DirectionalLight3D = null
var _fire: OmniLight3D = null
var _cold: OmniLight3D = null
var _ground: StandardMaterial3D = null


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("part="):
			_parts = a.substr(5).split(",")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-42, 34, 0)
	_sun.light_color = Color("#fff0d8")
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	_world.add_child(_sun)
	_fire = OmniLight3D.new()
	_fire.position = Vector3(3.2, 1.6, 2.2)
	_fire.light_color = Color("#ff9a4a")
	_fire.omni_range = 11.0
	_fire.shadow_enabled = true
	_world.add_child(_fire)
	_cold = OmniLight3D.new()
	_cold.light_color = Color("#9fe4ff")
	_cold.omni_range = 4.0
	_world.add_child(_cold)
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.glow_enabled = true
	_env.glow_intensity = 0.7
	var we := WorldEnvironment.new()
	we.environment = _env
	_world.add_child(we)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	g.mesh = pm
	_ground = StandardMaterial3D.new()
	_ground.roughness = 1.0
	g.material_override = _ground
	_world.add_child(g)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_world.add_child(_cam)
	_cam.make_current()
	var man := _villager()
	man.position = Vector3(-1.75, 0.0, -0.1)
	man.rotation.y = 0.35
	for part: String in _parts:
		_light(part in ["vault", "eyes"])
		match part:
			"strip":
				await _strips(man)
			"face":
				await _face(man)
			"eyes":
				await _eyes(man)
			_:
				await _moments(part, man)
	_vp.queue_free()
	await process_frame
	quit(0)


func _light(dark: bool) -> void:
	_sun.light_energy = 0.0 if dark else 1.15
	_sun.visible = not dark
	_fire.light_energy = 3.0 if dark else 0.0
	_cold.light_energy = 0.7 if dark else 0.0
	_env.background_color = Color("#0c0e12") if dark else Color("#9db3c4")
	_env.ambient_light_color = Color("#3a4656") if dark else Color("#a8b8cc")
	_env.ambient_light_energy = 0.35 if dark else 0.55
	_ground.albedo_color = Color("#3a3b3e") if dark else Color("#77766c")


func _villager() -> Node3D:
	PersonFoe._warm = CrowdRigFactory.new(false)
	var got := PersonFoe._describe({"person": {"role": "farmer", "culture": "hearthfolk"}, "kit": FigureSpec.NPC_KITS[&"working"], "acc": {}}, 77)
	var r := CrowdRig.from_desc(got["desc"] as Dictionary, RigBake.material(), null)
	_world.add_child(r)
	var an := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
	an.on_floor = true
	an.leg_k = r.leg_k
	r.set_pose(an.evaluate(0.1))
	return r


func _warden(bare: bool) -> VaultWardenBody:
	var b := VaultWardenBody.new()
	_world.add_child(b)
	b.show_moment("stand", 0.0, 0.0)
	if bare:
		b.let_shield_fall()
	return b


## Plays him into a moment as the fight would, so that dust, fades and the shield are where they would be.
func _play_to(b: VaultWardenBody, state: String, t: float) -> void:
	var held := state in VaultWardenBody.STROKES or state in ["kneel", "shield_falls"]
	for i in 26:
		b.show_moment(state if held or i > 8 else "stand", t * float(i + 1) / 26.0 if held else 0.0, 0.05)
	for i in (24 if state == "kneel" else 0):
		b.show_moment(state, 1.0, 0.05)                    # he has knelt a while: the light has gone out
	b.show_moment(state, t, 0.02)
	_cold.visible = state != "kneel"
	_cold.position = b.point("visor") + Vector3(0, 0, 0.35)


func _shoot(size: Vector2i, at: Vector3, from: Vector3) -> Image:
	_vp.size = size
	_cam.position = from
	_cam.look_at(at)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := _vp.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func _moments(part: String, man: Node3D) -> void:
	var cell := Vector2i(480, 460)
	var cols := 4
	var sheet := Image.create_empty(cell.x * cols, cell.y * int(ceil(MOMENTS.size() / float(cols))), false, Image.FORMAT_RGB8)
	for i in MOMENTS.size():
		var m: Array = MOMENTS[i]
		var b := _warden(bool(m[2]))
		b.rotation.y = 0.30
		_play_to(b, String(m[0]), float(m[1]))
		var im := await _shoot(cell, Vector3(-0.3, 1.35, 0.3), Vector3(0.7, 2.0, 7.6))
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(i % cols * cell.x, i / cols * cell.y))
		_world.remove_child(b)
		b.free()
	sheet.save_jpg(_out.path_join("warden_%s.jpg" % part), 0.92)
	print("saved warden_", part)
	# and one large, at his post
	var one := _warden(false)
	one.rotation.y = 0.25
	_play_to(one, "plinth", 0.0)
	(await _shoot(Vector2i(1200, 1350), Vector3(-0.35, 1.4, 0.0), Vector3(0.6, 1.75, 6.6))).save_jpg(_out.path_join("warden_%s_large.jpg" % part), 0.93)
	_world.remove_child(one)
	one.free()
	man.visible = true


func _strips(_man: Node3D) -> void:
	var cell := Vector2i(360, 340)
	var rows: Array = [["walk", false], ["overhead", false], ["left_cut", false], ["right_cut", false], ["thrust", false], ["great_sweep", true], ["shield_falls", true], ["kneel", true]]
	var n := 10
	var sheet := Image.create_empty(cell.x * n, cell.y * rows.size(), false, Image.FORMAT_RGB8)
	for r in rows.size():
		var state := String(rows[r][0])
		var b := _warden(bool(rows[r][1]) and state != "shield_falls")
		b.rotation.y = 0.55
		for i in 12:
			b.show_moment("stand", 0.0, 0.05)
		if state == "shield_falls":
			b.let_shield_fall()
		for c in n:
			var t := float(c) / (n - 1)
			for k in 4:
				if state == "walk":
					b.position += b.global_transform.basis.z * 0.055
				b.show_moment(state, t, 0.035)
			var at := b.position + Vector3(-0.3, 1.3, 0.3)
			var im := await _shoot(cell, at, at + Vector3(1.0, 0.7, 7.6))
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, r * cell.y))
		_world.remove_child(b)
		b.free()
	sheet.save_jpg(_out.path_join("warden_strip.jpg"), 0.9)
	print("saved warden_strip")


func _face(man: Node3D) -> void:
	man.visible = false
	var cell := Vector2i(640, 640)
	var sheet := Image.create_empty(cell.x * 3, cell.y, false, Image.FORMAT_RGB8)
	for i in 3:
		_light(i > 0)
		var b := _warden(i == 2)
		b.two_handed = true                              # (the shield would stand before him)
		b.rotation.y = -0.62
		_play_to(b, ["stand", "thrust", "kneel"][i], [0.0, 0.5, 1.0][i])
		if i == 1:
			b.rotation.y = 0.1
		var h := b.point("visor") - Vector3(0, 0.05, 0.1)
		var im := await _shoot(cell, h, h + Vector3(0.25, 0.05 if i < 2 else -0.5, 1.9))
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(i * cell.x, 0))
		_world.remove_child(b)
		b.free()
	sheet.save_jpg(_out.path_join("warden_face.jpg"), 0.93)
	print("saved warden_face")
	man.visible = true


func _eyes(man: Node3D) -> void:
	man.visible = false
	_cam.fov = 62.0
	for bare: bool in [false, true]:
		for state: String in VaultWardenBody.STROKES:
			for t: float in [VaultWardenBody.HELD * 0.5, VaultWardenBody.HELD]:
				var b := _warden(bare)
				_play_to(b, state, t)
				var im := await _shoot(Vector2i(960, 540), Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 2.0))
				im.save_jpg(_out.path_join("eyes_%s_%s_%d.jpg" % ["bare" if bare else "shield", state, int(round(t * 100.0))]), 0.93)
				_world.remove_child(b)
				b.free()
	_cam.fov = 30.0
	man.visible = true
	print("saved eyes")
