extends SceneTree
## People at their trades as ValleyResidents poses them (the weapons lane's hands sheet, cut down to the trades): each
## loop at two moments, from 2 m and 6 m, front, three-quarter and side, with the game's third-person lens.
## godot --path game --script res://rig/figure/tools/trade_sheet.gd -- out=<dir> [only=cloaks]
## Writes <out>/trades.png.

const DT := 1.0 / 60.0
const WINDOW := Vector2i(1920, 1080)
const CELL := Vector2i(420, 620)
const DIST: Array[float] = [2.2, 5.0]
const YAWS: Array[float] = [0.0, -40.0, -90.0]
const HEAD := 22
## [name, prop in the right hand, prop in the left, pose (ResidentPoses), time in the loop, walking, who]. `who` is what
## the valley gives that person (ValleyResidents._look_person): a role dresses its bearer, so a smith has his apron.
const PEOPLE: Array = [
	["smith, hammer raised", &"hammer", &"", &"hammer", 0.45, false, {named = "orin_forge", role = &"blacksmith"}],
	["smith, hammer struck", &"hammer", &"", &"hammer", 0.6, false, {role = &"smith", sex = &"f"}],
	["farmer, hoe raised", &"hoe", &"", &"hoe", 0.5, false, {named = "wendel_marsh", role = &"farmer", age_band = &"elder"}],
	["farmer, hoe bites", &"hoe", &"", &"hoe", 1.2, false, {role = &"farmer", sex = &"f"}],
	["clerk, ledger, writing", &"", &"ledger", &"tally", 0.3, false, {role = &"scholar"}],
	["clerk, ledger, looks up", &"", &"ledger", &"tally", 4.6, false, {role = &"merchant", sex = &"f"}],
	["walking with a hoe", &"hoe", &"", &"shoulder", 0.3, true, {role = &"farmer"}],
	["walking with a scythe", &"scythe", &"", &"shoulder", 0.7, true, {role = &"farmer", sex = &"f"}],
]

var _out := "user://trade_sheet"
var _only := ""
var _yaws: Array[float] = YAWS
var _t := 0.3


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("t="):
			_t = float(a.substr(2))
	_run.call_deferred()


func _stage() -> Node3D:
	var stage := Node3D.new()
	root.add_child(stage)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.56, 0.74)
	sm.sky_horizon_color = Color(0.74, 0.80, 0.86)
	sm.ground_bottom_color = Color(0.24, 0.23, 0.20)
	sm.ground_horizon_color = Color(0.50, 0.50, 0.47)
	sky.sky_material = sm
	env.sky = sky
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.46, 0.50)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -40, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.36, 0.35, 0.32)
	fm.roughness = 1.0
	pm.material = fm
	fl.mesh = pm
	stage.add_child(fl)
	return stage


func _run() -> void:
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("hands_sheet: cannot make %s" % _out)
		quit(1)
		return
	DisplayServer.window_set_size(WINDOW)
	var stage := _stage()
	var cam := Camera3D.new()
	cam.fov = PlayerController.TP_FOV
	stage.add_child(cam)
	cam.make_current()
	if _only == "cloaks":
		await _cloaks(stage, cam)
	else:
		await _people(stage, cam)
	stage.queue_free()
	await process_frame
	print("hands sheets done: ", _out)
	quit()


func _people(stage: Node3D, cam: Camera3D) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = ResourceLoader.load("res://shaders/voxel.gdshader") as Shader
	mat.set_shader_parameter(&"conditions", 0.0)
	mat.set_shader_parameter(&"sky_occlusion", 0.0)
	var glow := ShaderMaterial.new()
	glow.shader = ResourceLoader.load("res://shaders/voxel_glow.gdshader") as Shader
	var style := ResourceLoader.load("res://rig/styles/default.tres") as RigStyle
	var factory := CrowdRigFactory.new(false)
	var rows: Array[Image] = []
	for i in PEOPLE.size():
		var e := PEOPLE[i] as Array
		var person := {person_seed = 4242 + i * 97, lineage_seed = 3 + i, culture = &"hearthfolk", role = &"commoner", wealth = &"common",
			sex = &"m", age_band = &"adult"}
		person.merge(e[6] as Dictionary, true)
		factory.begin_frame()
		factory.request(i, person, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var got := factory.take(i, mat, glow)
		var rig := got["rig"] as CrowdRig
		var look := got["look"] as NpcLook
		stage.add_child(rig)
		if e[1] != &"":
			rig.hold(&"weapon_r", AiProps.make_prop(e[1]))
		if e[2] != &"":
			rig.hold(&"weapon_l", AiProps.make_prop(e[2]))
		var anim := RigAnimator.new(style)
		anim.on_floor = true
		if e[5]:
			anim.speed = 1.3
			anim.local_vel = Vector3(0, 0, 1.3)
		var pose := {}
		for k in 30:
			pose = anim.evaluate(DT)
		pose = NpcAssembler.apply_posture(pose, look, false, 7.0)
		ResidentPoses.apply(pose, e[3], float(e[4]), rig.leg_drop_m)
		rig.set_pose(pose)
		var anvil: Node3D = null
		if e[3] == &"hammer":
			# the smith's left hand holds the work on the anvil: show the anvil and the work under that hand, or the open
			# hand reads as hanging in the air
			await process_frame
			anvil = _anvil((rig.get(&"bones") as Dictionary)[&"hand_l"] as Node3D)
			stage.add_child(anvil)
		rows.append(await _row(cam, rig, String(e[0]) + "  (pose " + String(e[3]) + ")", pose))
		if anvil != null:
			anvil.queue_free()
		rig.queue_free()
		await process_frame
	factory.close()
	await _save(rows, "trades")


## What is worn over the shoulders, one person for each kind, at rest: front, three-quarter and back.
func _cloaks(stage: Node3D, cam: Camera3D) -> void:
	_yaws = [0.0, -40.0, 180.0]
	var rows: Array[Image] = []
	var seen := {}
	for e: Array in (load("res://rig/figure/tests/test_body_rules.gd") as GDScript).call(&"people"):
		var rd: Dictionary = e[1]
		var over := String((rd.look as NpcLook).acc(&"over", &""))
		if String(e[0]).contains("hero fem") and String(rd.get("dress", "")) == "ranger":
			over = "hood and mantle"
		if not over in ["cloak", "fur_cloak", "mantle", "plaid", "stole", "coat", "hood and mantle"] or seen.has(over) or String(e[0]).contains("child"):
			continue
		seen[over] = true
		var rig := VoxelRig.new()
		rig.build(rd, null, null)
		stage.add_child(rig)
		var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		var pose := {}
		for k in 30:
			pose = anim.evaluate(DT)
		rig.set_pose(pose)
		rows.append(await _row(cam, rig, over.replace("_", " ") + "  (" + String(e[0]) + ")", pose))
		rig.queue_free()
		await process_frame
	await _save(rows, "cloaks")


## An anvil with a bar of hot iron on it, its face just under the palm of `hand` (a stage prop for the sheet only).
func _anvil(hand: Node3D) -> Node3D:
	var at := hand.global_position
	var n := Node3D.new()
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#3a3d42")
	iron.metallic = 0.6
	iron.roughness = 0.5
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Color("#ff8a3a")
	hot.emission_enabled = true
	hot.emission = Color("#ff6a1a")
	var top := at.y - 0.07
	for part: Array in [[Vector3(0.42, 0.1, 0.16), top - 0.05, iron], [Vector3(0.16, 0.3, 0.12), top - 0.25, iron], [Vector3(0.3, 0.1, 0.22), top - 0.45, iron], [Vector3(0.36, 0.025, 0.035), top + 0.012, hot]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[0]
		mi.mesh = bm
		mi.material_override = part[2]
		mi.position = Vector3(at.x - 0.06, float(part[1]), at.z)
		n.add_child(mi)
	return n


## One subject: six cells. The camera looks at the height of the hands; the cut is the middle of the window.
func _row(cam: Camera3D, rig: VoxelRig, title: String, pose: Dictionary) -> Image:
	var out := Image.create(CELL.x * DIST.size() * _yaws.size(), CELL.y + HEAD, false, Image.FORMAT_RGB8)
	out.fill(Color(0.07, 0.07, 0.09))
	_label(out, title, Vector2i(6, 3))
	var hr := (rig.bones[&"hand_r"] as Node3D).global_position
	var hl := (rig.bones[&"hand_l"] as Node3D).global_position
	var mid := (hr + hl) * 0.5
	var whole := AABB(rig.global_position, Vector3(0, 1.75, 0))
	for held: StringName in [&"weapon_r", &"weapon_l"]:
		var it := rig.held(held)
		if it != null:
			for m: Node in it.find_children("*", "MeshInstance3D", true, false) + ([it] if it is MeshInstance3D else []):
				whole = whole.merge((m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb())
	var c := 0
	for d: float in DIST:
		for yaw: float in _yaws:
			var dir := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw))
			var at := Vector3(mid.x, 1.12, mid.z)
			if d > 3.0:                    # the whole figure and the whole tool
				at = whole.get_center()
			cam.global_position = at + dir * d + Vector3(0, 0.25, 0)
			cam.look_at(at)
			for k in (40 if c == 0 else 20):      # the sculpted body and the full meshes come in over some frames
				if not pose.is_empty():
					rig.set_pose(pose)
				await process_frame
			for k in 240:             # the near mesh is in, and not in a blink
				if rig._full and rig._shown.get(&"eyes", &"eyes_open") == &"eyes_open":
					break
				await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var from := (im.get_size() - CELL) / 2
			out.blit_rect(im, Rect2i(from, CELL), Vector2i(c * CELL.x, HEAD))
			_label(out, "%.1f m, %s" % [d, "front" if yaw == 0.0 else ("back" if yaw > 90.0 else ("three-quarter" if yaw > -60.0 else "side"))], Vector2i(c * CELL.x + 6, HEAD + 4))
			c += 1
	return out


func _label(im: Image, text: String, at: Vector2i) -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var vp := SubViewport.new()
	var w := maxi(8, int(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 8)
	vp.size = Vector2i(w, 18)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", 14)
	l.add_theme_color_override(&"font_color", Color(0.95, 0.93, 0.85))
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.07, 0.09)
	bg.size = Vector2(w, 18)
	vp.add_child(bg)
	vp.add_child(l)
	root.add_child(vp)
	_labels.append([vp, im, at])


var _labels: Array = []


func _save(rows: Array[Image], name: String) -> void:
	if rows.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	for e: Array in _labels:
		var vp := e[0] as SubViewport
		var t := vp.get_texture().get_image()
		t.convert(Image.FORMAT_RGB8)
		(e[1] as Image).blit_rect(t, Rect2i(Vector2i.ZERO, t.get_size()), e[2])
		vp.queue_free()
	_labels.clear()
	var h := 0
	for r: Image in rows:
		h += r.get_height()
	var all := Image.create(rows[0].get_width(), h, false, Image.FORMAT_RGB8)
	var y := 0
	for r: Image in rows:
		all.blit_rect(r, Rect2i(Vector2i.ZERO, r.get_size()), Vector2i(0, y))
		y += r.get_height()
	all.save_png(_out.path_join(name + ".png"))
	print("sheet ", name, " ", all.get_size())
