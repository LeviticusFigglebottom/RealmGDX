extends SceneTree
## Contact sheets of the gear in voxel_gear_volumes.json as the game draws it: the rig's own material under weapon_sheet's
## noon light, 1920 x 1080, every item named. Then people holding it, and their hands close up.
## Needs a window (gdrun.sh -w); about two minutes.
## godot --path game --script res://tools/visual_audit/new_gear_sheet.gd -- out=<dir> [pages=steel,tiers,held,hands]
## steel: every item, the flat a little turned. tiers: iron beside masterwork gilt. held: eight people a page, standing
## ready. hands: the fist on the handle.

const DT := 1.0 / 60.0
const PAGE := Vector2i(1920, 1080)
const PAGES := [
	[["great_sword", "rapier", "chopper", "woodaxe", "war_pick", "hatchet", "warhammer", "maul", "club", "flail"],
		["belt_knife", "stiletto", "parrying_dagger", "sickle", "knuckles", "throwing_knife", "throwing_axe", "sling_stone", "oil_flask"]],
	[["quarterstaff", "boar_spear", "glaive", "pitchfork", "billhook", "javelin", "shortbow", "longbow"],
		["crossbow", "bolt", "sling", "casting_net", "round_shield", "tower_shield", "barrel_lid", "plank_door"]],
]
## [item, an older archetype that stands the same way, shield]
const PEOPLE := [
	["great_sword", "bastard_longsword", ""], ["rapier", "arming_sword", ""], ["woodaxe", "great_dane_axe", ""], ["maul", "great_dane_axe", ""],
	["pitchfork", "ash_spear", ""], ["flail", "flanged_mace", "round_shield"], ["crossbow", "arming_sword", ""], ["sickle", "rondel_dagger", ""],
	["warhammer", "lucerne_warhammer", ""], ["glaive", "halberd", ""], ["quarterstaff", "spell_staff", ""], ["club", "flanged_mace", "barrel_lid"],
	["chopper", "falchion", "tower_shield"], ["longbow", "recurve_bow", ""], ["shortbow", "recurve_bow", ""], ["hatchet", "battle_axe", "plank_door"],
]
const HANDS := [
	["knuckles", "rondel_dagger", ""], ["sling_stone", "rondel_dagger", ""], ["oil_flask", "rondel_dagger", ""], ["sling", "rondel_dagger", ""],
	["casting_net", "rondel_dagger", ""], ["crossbow", "arming_sword", ""], ["rapier", "arming_sword", ""], ["throwing_knife", "rondel_dagger", ""],
]

var _out := "user://new_gear"
var _pages := PackedStringArray(["steel", "tiers", "held", "hands"])
var _cam: Camera3D
var _stage: Node3D
var _ui: CanvasLayer
var _floor: MeshInstance3D
var _actors: Array[RigActor] = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("pages="):
			_pages = a.substr(6).split(",")
	_run.call_deferred()


func _run() -> void:
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("new_gear_sheet: cannot make %s" % _out)
		quit(1)
		return
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.size = PAGE
	root.msaa_3d = Viewport.MSAA_4X
	_light()
	_ui = CanvasLayer.new()
	root.add_child(_ui)
	for p in PAGES.size():
		if "steel" in _pages:
			await _grid(PAGES[p], ["steel"], "steel_%d" % (p + 1))
		if "tiers" in _pages:
			await _grid(PAGES[p], ["iron", "masterwork_gilt"], "iron_gilt_%d" % (p + 1))
	_floor.visible = true
	if "held" in _pages or "hands" in _pages:
		await _people()
	print("new gear sheets done: ", _out)
	quit()


func _light() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	var env := Environment.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.42, 0.56, 0.74)
	sm.sky_horizon_color = Color(0.74, 0.80, 0.86)
	sm.ground_bottom_color = Color(0.24, 0.23, 0.20)
	sm.ground_horizon_color = Color(0.50, 0.50, 0.47)
	env.sky = Sky.new()
	env.sky.sky_material = sm
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.30, 0.33, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -40, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	_stage.add_child(sun)
	_floor = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.36, 0.35, 0.32)
	fm.roughness = 1.0
	pm.material = fm
	_floor.mesh = pm
	_floor.visible = false
	_stage.add_child(_floor)
	_cam = Camera3D.new()
	_stage.add_child(_cam)
	_cam.make_current()


func _build(name: String, tier: String) -> Node3D:
	match String(VoxelGear.item(name).get("kind", "")):
		"shield":
			return VoxelGear.build_shield(name, tier)
		"arrow":
			return VoxelGear.build_arrow(tier, name)
	return VoxelGear.build_weapon(name, tier)


func _box(n: Node3D, xf: Transform3D) -> AABB:
	var mi := n.get_node("Mesh") as MeshInstance3D
	return (xf * mi.transform) * mi.mesh.get_aabb()


func _label(text: String, at: Vector2, size := 20) -> void:
	var l := Label.new()
	l.text = text.replace("_", " ")
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override(&"outline_size", 5)
	l.size = Vector2(300, 28)
	l.position = at - Vector2(150, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(l)


## Rows of items on a page 19.2 x 10.8 units. Each is as large as its row allows, but small things grow at most 3 times
## over the largest, so a knife still looks like a small thing.
func _grid(rows: Array, tiers: Array, name: String) -> void:
	var shelf := Node3D.new()
	_stage.add_child(shelf)
	_cam.fov = 14.0
	var far := 5.4 / tan(deg_to_rad(7.0))
	_cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(9.6, -5.4, far))
	var tall: Array[float] = [6.0, 3.5]
	var y := -0.25
	for r in rows.size():
		var got: Array = []
		var wide := 0.0
		for it: String in rows[r]:
			for tier: String in tiers:
				var n := _build(it, tier)
				var shield := String(VoxelGear.item(it).get("kind", "")) == "shield"
				var turn := Basis(Vector3.UP, deg_to_rad(-22.0) if shield else -PI / 2.0 + deg_to_rad(28.0))
				if String(VoxelGear.item(it).get("kind", "")) == "arrow":
					turn = turn * Basis(Vector3.RIGHT, -PI / 2.0)
				var b := _box(n, Transform3D(turn, Vector3.ZERO))
				var k := minf(tall[r] / b.size.y, 9.0 if r == 1 else 5.4)
				k = minf(k, (4.6 if tiers.size() == 1 else 2.4) / b.size.x)
				got.append([n, turn, b, k, it, tier])
				wide += b.size.x * k
		var gap := (19.2 - wide) / (got.size() + 1.0)
		if gap < 0.12:
			for g: Array in got:
				g[3] = float(g[3]) * (19.2 - 0.12 * (got.size() + 1.0)) / wide
			gap = 0.12
		var x := gap
		for i in got.size():
			var g: Array = got[i]
			var b: AABB = g[2]
			var k: float = g[3]
			var n: Node3D = g[0]
			n.transform = Transform3D((g[1] as Basis).scaled(Vector3.ONE * k), Vector3(x, y - tall[r], 0) - Vector3(b.position.x, b.position.y, b.get_center().z) * k)
			shelf.add_child(n)
			if tiers.size() == 1:
				_label(g[4], Vector2(x + b.size.x * k * 0.5, -(y - tall[r]) + 0.02) * 100.0)
			elif i % 2 == 0:
				_label(g[4], Vector2(x + b.size.x * k + gap * 0.5, -(y - tall[r]) + 0.02) * 100.0, 17)
			x += b.size.x * k + gap
		y -= tall[r] + 0.62
	await _save(name)
	shelf.queue_free()


func _save(name: String) -> void:
	for i in 6:
		await process_frame
	if DisplayServer.get_name() != "headless":        # headless is a dry run for script errors
		await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	if im != null:
		var err := im.save_png("%s/%s.png" % [_out, name])
		print("sheet %s %s %s" % [name, im.get_size(), "ok" if err == OK else "FAILED"])
	for c in _ui.get_children():
		c.free()


func _people() -> void:
	for i in 8:
		var a: RigActor = RigWorld.spawn_actor(_stage, Vector3((i - 3.5) * 1.75, 0, 0), 0.0, RigBake.material(), null, GearLayers.hero_desc(&"soldier"))
		a.standalone = false
		_actors.append(a)
	for i in 240:                   # the sculpted bodies are built in the background
		await process_frame
	if "held" in _pages:
		for page in 2:
			await _pose(PEOPLE.slice(page * 8, page * 8 + 8))
			for side in 2:
				_cam.fov = 20.0
				var from := Vector3(-6.5, 1.8, 21.0) if side == 0 else Vector3(9.5, 1.8, 20.0)
				_cam.global_position = from
				_cam.look_at(Vector3(0, 1.12, 0))
				for i in 8:
					_label(PEOPLE[page * 8 + i][0], _cam.unproject_position(_actors[i].global_position + Vector3(0, -0.12, 0.3)))
				await _save("held_%d_%s" % [page + 1, "a" if side == 0 else "b"])
	if "hands" in _pages:
		await _pose(HANDS)
		var sheet := Image.create(PAGE.x, PAGE.y, false, Image.FORMAT_RGB8)
		for i in 8:
			for o in 8:
				_actors[o].visible = o == i
			var fist: Vector3 = (_actors[i].rig.sockets[&"weapon_r"] as Node3D).global_position
			_cam.fov = 32.0
			_cam.global_position = fist + Vector3(-0.95, 0.35, 1.05)
			_cam.look_at(fist)
			for k in 4:
				await process_frame
			if DisplayServer.get_name() != "headless":        # headless is a dry run for script errors
				await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			if im == null:
				continue
			im.convert(Image.FORMAT_RGB8)
			im = im.get_region(Rect2i(480, 0, 960, 1080))
			im.resize(480, 540, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(0, 0, 480, 540), Vector2i((i % 4) * 480, (i / 4) * 540))
		sheet.save_png("%s/hands.png" % _out)
		print("sheet hands ok")


func _pose(list: Array) -> void:
	for i in list.size():
		var a := _actors[i]
		var like: String = list[i][1]
		var shield: String = list[i][2]
		var mv := WeaponLoadoutController.get_moveset_profile(like, "", shield != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		a.family = fam
		a.fsm.family = fam
		a.anim.family = fam
		a.anim.ready = true
		a.anim.bow_draw_weight = 0.0
		a.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := VoxelGear.build_weapon(list[i][0], "steel")
		a.rig.hold(&"weapon_r", item)
		a.weapon = item
		a.rig.hold(&"weapon_l", VoxelGear.build_shield(shield, "steel") if shield != "" else null)
		if like == "recurve_bow":
			a.anim.bow_draw_weight = 1.0 if list[i][0] == "longbow" else 0.0
	for t in 100:
		for i in list.size():
			var a := _actors[i]
			a.fsm.tick(DT)
			a._pose(a.anim.evaluate(DT))
		if t % 10 == 0:
			await process_frame
