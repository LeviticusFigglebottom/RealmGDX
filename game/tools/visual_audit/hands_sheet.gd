extends SceneTree
## Hands at the distances a player meets them: six townspeople at their trade and six fighters, each seen with the
## game's third-person camera (PlayerController.TP_FOV) from 2 m, 6 m and 15 m, from the front and from three-quarters
## on the side of the working hand. Every cell is the same cut of the window, never scaled: what is small in the game
## is small here.
##
## godot --path game --script res://tools/visual_audit/hands_sheet.gd -- out=<dir> [only=people|fighters|things] [t=0.3]
## Writes <out>/hands_people.png and <out>/hands_fighters.png.

const DT := 1.0 / 60.0
const WINDOW := Vector2i(1280, 720)
const CELL := Vector2i(360, 400)
const DIST: Array[float] = [2.0, 6.0, 15.0]
## `things`: what is carried and worked with, from 2 m only.
const THINGS: Array[StringName] = [&"broom", &"poker", &"pail", &"lantern", &"basket", &"ladle", &"sack"]
const YAWS: Array[float] = [0.0, -40.0]
const HEAD := 22
## [name, prop in the right hand, prop in the left, pose (ResidentPoses), role]
const PEOPLE: Array = [
	["smith, hammer", &"hammer", &"", &"hammer", &"commoner"],
	["sweeper, broom", &"broom", &"", &"sweep", &"commoner"],
	["farmer, hoe", &"hoe", &"", &"hoe", &"commoner"],
	["mower, scythe", &"scythe", &"", &"mow", &"commoner"],
	["drinker, tankard", &"tankard", &"", &"stand_drink", &"commoner"],
	["clerk, ledger", &"", &"ledger", &"tally", &"commoner"],
	["water carrier, pail", &"pail", &"", &"", &"commoner"],
	["watch, spear and lantern", &"spear", &"lantern", &"guard", &"commoner"],
	["stoker, poker", &"poker", &"", &"tend", &"commoner"],
	["market wife, basket", &"", &"basket", &"", &"commoner"],
	["cook, ladle", &"ladle", &"", &"tend", &"commoner"],
	["carrier, sack", &"sack", &"", &"", &"commoner"],
]
## [name, weapon, shield, on guard]
const FIGHTERS: Array = [
	["arming sword and heater shield", "arming_sword", "heater_shield", false],
	["bastard longsword", "bastard_longsword", "", false],
	["great Dane axe", "great_dane_axe", "", false],
	["ash spear", "ash_spear", "", false],
	["flanged mace and buckler", "flanged_mace", "buckler", false],
	["recurve bow", "recurve_bow", "", false],
	["arming sword and heater shield, on guard", "arming_sword", "heater_shield", true],
]

var _out := "user://hands_sheet"
var _only := ""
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
	if _only != "fighters":
		await _people(stage, cam)
	if _only != "people" and _only != "things":
		await _fighters(stage, cam)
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
		if _only == "things" and not THINGS.has(e[1]) and not THINGS.has(e[2]):
			continue
		var person := {person_seed = 4242 + i * 97, lineage_seed = 3 + i, culture = &"hearthfolk", role = e[4], wealth = &"common",
			sex = &"m" if i % 2 == 0 else &"f", age_band = &"adult"}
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
		var pose := {}
		for k in 30:
			pose = anim.evaluate(DT)
		pose = NpcAssembler.apply_posture(pose, look, false, 7.0)
		ResidentPoses.apply(pose, e[3], _t, rig.leg_drop_m)
		if e[2] == &"lantern":
			ResidentPoses.apply(pose, &"lantern", _t)
		rig.set_pose(pose)
		rows.append(await _row(cam, rig, String(e[0]) + "  (pose " + String(e[3]) + ")", pose))
		rig.queue_free()
		await process_frame
	factory.close()
	await _save(rows, "hands_people")


func _fighters(stage: Node3D, cam: Camera3D) -> void:
	var desc := GearLayers.hero_desc(&"soldier")
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, RigBake.material(), null, desc)
	actor.standalone = false
	var rows: Array[Image] = []
	for e: Array in FIGHTERS:
		var arch := String(e[1])
		var shield := String(e[2])
		var mv := WeaponLoadoutController.get_moveset_profile(arch, "", shield != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.fsm.set_block(false)
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.anim.bow_draw_weight = 0.0
		actor.anim.ready = true
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := WeaponKit.make_archetype(arch, "steel")
		actor.rig.hold(&"weapon_r", item)
		actor.weapon = item
		actor.rig.hold(&"weapon_l", WeaponKit.make_shield(shield, "steel") if shield != "" else null)
		actor.fsm.set_block(bool(e[3]))
		for k in 90:
			actor.fsm.tick(DT)
			actor._pose(actor.anim.evaluate(DT))
		rows.append(await _row(cam, actor.rig, String(e[0]), {}))
	actor.fsm.set_block(false)
	actor.queue_free()
	await process_frame
	await _save(rows, "hands_fighters")


## One subject: six cells. The camera looks at the height of the hands; the cut is the middle of the window.
func _row(cam: Camera3D, rig: VoxelRig, title: String, pose: Dictionary) -> Image:
	var far := DIST.slice(0, 1) if _only == "things" else DIST
	var out := Image.create(CELL.x * far.size() * YAWS.size(), CELL.y + HEAD, false, Image.FORMAT_RGB8)
	out.fill(Color(0.07, 0.07, 0.09))
	_label(out, title, Vector2i(6, 3))
	var hr := (rig.bones[&"hand_r"] as Node3D).global_position
	var hl := (rig.bones[&"hand_l"] as Node3D).global_position
	var mid := (hr + hl) * 0.5
	var c := 0
	for d: float in far:
		for yaw: float in YAWS:
			var dir := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(yaw))
			var at := Vector3(mid.x, clampf(mid.y, 0.9, 1.25), mid.z)
			cam.global_position = at + dir * d + Vector3(0, 0.25, 0)
			cam.look_at(at)
			for k in (40 if c == 0 else 20):      # the sculpted body and the full meshes come in over some frames
				if not pose.is_empty():
					rig.set_pose(pose)
				await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var from := (im.get_size() - CELL) / 2
			out.blit_rect(im, Rect2i(from, CELL), Vector2i(c * CELL.x, HEAD))
			_label(out, "%d m, %s" % [int(d), "front" if yaw == 0.0 else "three-quarter"], Vector2i(c * CELL.x + 6, HEAD + 4))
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
