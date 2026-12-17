extends SceneTree
## One sheet per weapon and shield for the owner's review (briefs/A_FIT.md): the hero holding it at idle, on guard,
## at the top of the wind-up, at contact and in the follow-through, from the front, the side and first person.
## The bow shows idle, nock, half draw, full draw and the loose; the staff its walk-stand, guard and a cast.
## Armed the way the valley arms him; a plain stage in the valley's noon light. Needs a window (hold the render lock).
## godot --path game --script res://tools/visual_audit/weapon_sheet.gd -- out=<dir> [only=a,b] [kit=soldier] [dir=right] [heavy=1] [tier=steel]
## Writes <dir>/<item>.png: rows front / side / first person, columns the five poses.
## overview=1: writes ONE <dir>/overview.jpg instead, every item in two rows: the five poses from the front three-quarter,
## cut close round the man and his weapon (one zoom per item, so nothing runs out of its cell), and first person below.

const DT := 1.0 / 60.0
const WINDOW := Vector2i(1280, 720)
const CELL := Vector2i(480, 576)         # the two outside views: cut from the middle of the window, never squeezed
const FP_CELL := Vector2i(480, 270)      # his own eyes: the whole 16:9 view
const COLS: Array[String] = ["idle", "guard", "wind", "contact", "follow"]
const WIDE := 1500                       # overview: the square picture the cells are cut from, in pixels ...
const WIDE_M := 5.2                      # ... and how many metres of him and his weapon it shows
const OV_CELL := Vector2i(480, 440)
const OV_HEAD := 34                      # the line with the item's name

var _out := "user://weapon_sheets"
var _cols := COLS                  # strip=1: ten moments in a row through the blow itself, to see what passes through what
var _only: PackedStringArray = []
var _kit := "soldier"
var _dir := &"right"
var _heavy := false
var _tier := "steel"
var _overview := false
var _wide: SubViewport                   # overview: the second camera, on the same stage
var _rows: Array[Image] = []
var _floor: MeshInstance3D


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("kit="):
			_kit = a.substr(4)
		elif a.begins_with("dir="):
			_dir = StringName(a.substr(4))
		elif a.begins_with("tier="):
			_tier = a.substr(5)
		elif a == "strip=1":
			_cols = ["wind", "s", "s", "s", "s", "s", "s", "s", "s", "s"]
		elif a == "overview=1":
			_overview = true
		elif a == "heavy=1":
			_heavy = true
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
	pm.size = Vector2(30, 30)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.36, 0.35, 0.32)
	fm.roughness = 1.0
	pm.material = fm
	fl.mesh = pm
	stage.add_child(fl)
	_floor = fl
	return stage


func _run() -> void:
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		push_error("weapon_sheet: cannot make %s" % _out)
		quit(1)
		return
	DisplayServer.window_set_size(WINDOW)
	var stage := _stage()
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.make_current()
	if _overview:
		_wide = SubViewport.new()
		_wide.size = Vector2i(WIDE, WIDE)
		_wide.msaa_3d = Viewport.MSAA_4X
		_wide.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(_wide)
		_wide.add_child(Camera3D.new())
	var desc := GearLayers.hero_desc(StringName(_kit))
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, RigBake.material(), null, desc)
	actor.standalone = false
	for i in 150:                   # the sculpted body is built in the background: the coarse one stands in until then
		await process_frame
	var entries: Array = []
	for arch: String in WeaponKit.list_archetypes():
		entries.append([arch, ""])
	for kind: String in WeaponKit.list_shields():
		entries.append(["arming_sword", kind])
	for e: Array in entries:
		var name: String = e[1] if e[1] != "" else e[0]
		if not _only.is_empty() and not name in _only:
			continue
		await _sheet(stage, cam, actor, desc, e[0], e[1], name)
	if _overview:
		_save_overview()
		_wide.queue_free()
	stage.queue_free()
	await process_frame
	print("weapon sheets done: ", _out)
	quit()


func _sheet(stage: Node3D, cam: Camera3D, actor: RigActor, desc: Dictionary, arch: String, shield: String, name: String) -> void:
	var mv := WeaponLoadoutController.get_moveset_profile(arch, "", shield != "", _tier)
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	actor.fsm.set_block(false)
	actor.family = fam
	actor.fsm.family = fam
	actor.anim.family = fam
	actor.anim.bow_draw_weight = 0.0
	actor.anim.ready = true
	actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	var item := WeaponKit.make_archetype(arch, _tier)
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item
	actor.rig.hold(&"weapon_l", WeaponKit.make_shield(shield, _tier) if shield != "" else null)
	if arch == "spell_staff":
		actor.anim.spell_gesture = &"flame"
	var vm := ViewModel.new(actor, desc, null, null)
	stage.add_child(vm)
	var vitem := WeaponKit.make_archetype(arch, _tier)
	vm.set_weapon(vitem, vitem.get_meta(&"family", &"blade"))
	vm.set_shield(WeaponKit.make_shield(shield, _tier) if shield != "" else null)
	vm.attach_to_camera(cam, true)
	for i in 600:                   # the sculpted arms take the place of the coarse four-piece ones when they are ready
		if vm.arm_r != null and vm.arm_r.find_children("*", "MeshInstance3D", false, false).size() <= 3:
			break
		vm.update_pose(DT)
		await process_frame
	var sheet := Image.create(CELL.x * _cols.size(), CELL.y * 2 + FP_CELL.y, false, Image.FORMAT_RGB8)
	var bow := arch == "recurve_bow"
	var shots: Array[Image] = []     # overview: one wide picture per pose, and what he and his gear cover in it
	var boxes: Array[Rect2] = []
	var eyes: Array[Image] = []
	var live := 0                   # ticks into the live frames at which the cut meets its mark
	for c in _cols.size():
		var draw := 0.0
		match _cols[c]:
			"idle":
				_tick(actor, vm, 90, item, vitem, 0.0)
			"guard":
				if bow:
					draw = 0.15
				else:
					actor.fsm.set_block(true)
				_tick(actor, vm, 60, item, vitem, draw)
			"wind":
				if bow:
					draw = 0.55
					_tick(actor, vm, 40, item, vitem, draw)
				else:
					actor.fsm.set_block(false)
					_tick(actor, vm, 60, item, vitem, 0.0)
					live = _meets_at(actor, vm, item, vitem, _dir if arch != "spell_staff" else &"thrust")
					actor.vitals.stamina = actor.vitals.max_stamina
					actor.fsm.begin_attack(_dir if arch != "spell_staff" else &"thrust", _heavy, false)
					var w := float(actor.style.clip(actor.fsm.clip).get("windup", 0.25))
					for i in 200:
						if actor.fsm.state != ActionFSM.State.WINDUP or actor.fsm.clip_t >= w - DT * 1.5:
							break
						_tick(actor, vm, 1, item, vitem, 0.0)
			"s":
				for i in 200:
					_tick(actor, vm, 1, item, vitem, 0.0)
					if actor.fsm.state != ActionFSM.State.WINDUP:
						break
			"contact":
				if bow:
					_tick(actor, vm, 60, item, vitem, 1.0)
				else:
					for i in 200:
						if actor.fsm.state == ActionFSM.State.ACTIVE:
							break
						_tick(actor, vm, 1, item, vitem, 0.0)
					_tick(actor, vm, live, item, vitem, 0.0)
			"follow":
				if bow:
					_tick(actor, vm, 3, item, vitem, 0.0)
				else:
					for i in 200:
						if actor.fsm.state != ActionFSM.State.ACTIVE:
							break
						_tick(actor, vm, 1, item, vitem, 0.0)
					_tick(actor, vm, 2, item, vitem, 0.0)
		if _overview:
			_aim(cam, actor, vm, 0)
			_aim_wide(35.0 if shield != "" else -35.0)
			for floor_on: bool in [false, true]:      # without the floor: what stands out from the plain sky is him
				_floor.visible = floor_on
				for i in 2:
					await process_frame
				await RenderingServer.frame_post_draw
				if floor_on:
					shots.append(_wide.get_texture().get_image())
				else:
					boxes.append(_covered(_wide.get_texture().get_image()))
		for r in ([2] if _overview else [0, 1, 2]):
			_aim(cam, actor, vm, r)
			for i in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var cell := FP_CELL if r == 2 else CELL
			var got := im.get_size()
			var k := minf(float(got.x) / cell.x, float(got.y) / cell.y)
			var cut := Vector2i(int(cell.x * k), int(cell.y * k))
			im = im.get_region(Rect2i((got - cut) / 2, cut))
			im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			if _overview:
				eyes.append(im)
				continue
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c * CELL.x, r * CELL.y))
	for i in 120:
		_tick(actor, vm, 1, item, vitem, 0.0)
	if _overview:
		_rows.append(await _overview_row(name, shots, boxes, eyes))
	else:
		sheet.save_png("%s/%s.png" % [_out, name])
	print("sheet ", name)
	vm.queue_free()
	await process_frame


## Points the overview's camera at him from `yaw` degrees beside straight ahead (- = his right).
func _aim_wide(yaw: float) -> void:
	var cam := _wide.get_child(0) as Camera3D
	const FAR := 7.5
	cam.fov = rad_to_deg(2.0 * atan(WIDE_M * 0.5 / FAR))
	var at := Vector3(0, 1.25, 0.4)
	cam.global_position = at + Vector3(0, 0.12, 1).normalized().rotated(Vector3.UP, deg_to_rad(yaw)) * FAR
	cam.look_at(at)


## The rectangle, in picture pixels, that differs from the plain sky in the corner.
func _covered(im: Image) -> Rect2:
	const STEP := 3
	var sky := im.get_pixel(2, 2)
	var box := Rect2()
	var any := false
	for y in range(0, im.get_height(), STEP):
		for x in range(0, im.get_width(), STEP):
			var c := im.get_pixel(x, y)
			if absf(c.r - sky.r) + absf(c.g - sky.g) + absf(c.b - sky.b) > 0.06:
				box = box.expand(Vector2(x, y)) if any else Rect2(x, y, 0, 0)
				any = true
	return box


## One item: its name, the five poses at one zoom, each centred on what he and the weapon cover, and his own eyes below.
func _overview_row(name: String, shots: Array[Image], boxes: Array[Rect2], eyes: Array[Image]) -> Image:
	var k := 0.0                     # picture pixels per cell pixel
	for b: Rect2 in boxes:
		k = maxf(k, maxf(b.size.x / (OV_CELL.x - 24.0), b.size.y / (OV_CELL.y - 24.0)))
	var out := Image.create(OV_CELL.x * _cols.size(), OV_HEAD + OV_CELL.y + FP_CELL.y, false, Image.FORMAT_RGB8)
	var head := Label.new()
	head.text = name.replace("_", " ").capitalize()
	head.add_theme_font_size_override(&"font_size", 22)
	head.position = Vector2(12, 1)
	var strip := SubViewport.new()
	strip.size = Vector2i(out.get_width(), OV_HEAD)
	strip.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	strip.add_child(head)
	const SAYS := {"idle": "at rest", "guard": "guard", "wind": "wind-up", "contact": "contact", "follow": "follow-through"}
	const BOW := ["at rest", "nock", "half draw", "full draw", "after the loose"]
	for c in _cols.size():
		var l := Label.new()
		l.text = BOW[c] if name == "recurve_bow" and c < BOW.size() else String(SAYS.get(_cols[c], ""))
		l.add_theme_font_size_override(&"font_size", 16)
		l.modulate = Color(0.75, 0.78, 0.82)
		l.size = Vector2(OV_CELL.x - 12, OV_HEAD)
		l.position = Vector2(OV_CELL.x * c, 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		strip.add_child(l)
	root.add_child(strip)
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := strip.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	strip.queue_free()
	for c in shots.size():
		var cut := Vector2i(Vector2(OV_CELL) * k)
		var from := Vector2i(boxes[c].get_center()) - cut / 2
		from = from.clamp(Vector2i.ZERO, (Vector2i(WIDE, WIDE) - cut).max(Vector2i.ZERO))
		var shot := shots[c].get_region(Rect2i(from, cut.min(Vector2i(WIDE, WIDE))))
		shot.convert(Image.FORMAT_RGB8)
		shot.resize(OV_CELL.x, OV_CELL.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(shot, Rect2i(Vector2i.ZERO, OV_CELL), Vector2i(c * OV_CELL.x, OV_HEAD))
		out.blit_rect(eyes[c], Rect2i(Vector2i.ZERO, FP_CELL), Vector2i(c * FP_CELL.x, OV_HEAD + OV_CELL.y))
	return out


func _save_overview() -> void:
	if _rows.is_empty():
		return
	var h := _rows[0].get_height()
	var all := Image.create(_rows[0].get_width(), h * _rows.size(), false, Image.FORMAT_RGB8)
	for i in _rows.size():
		all.blit_rect(_rows[i], Rect2i(Vector2i.ZERO, _rows[i].get_size()), Vector2i(0, h * i))
	for q: float in [0.9, 0.85, 0.8, 0.7, 0.6]:           # the owner opens it on any device: keep it under 3 MB
		all.save_jpg(_out.path_join("overview.jpg"), q)
		if FileAccess.open(_out.path_join("overview.jpg"), FileAccess.READ).get_length() < 3000000:
			break


## Plays the swing once unseen: how many ticks into the live frames the tip is farthest ahead of him,
## which is where a cut meets somebody in front (test_weapon_fit's `meet`).
func _meets_at(actor: RigActor, vm: ViewModel, item: Node3D, vitem: Node3D, dir: StringName) -> int:
	var tip := item.get_node_or_null("Tip") as Node3D
	actor.vitals.stamina = actor.vitals.max_stamina
	actor.fsm.begin_attack(dir, _heavy, false)
	var best := -1e9
	var at := 0
	var n := -1
	for i in 400:
		_tick(actor, vm, 1, item, vitem, 0.0)
		var ahead := actor.to_local(tip.global_position).z
		if actor.fsm.state == ActionFSM.State.ACTIVE:
			n += 1
			if ahead > best:
				best = ahead
				at = n
		elif n >= 0 and actor.fsm.state == ActionFSM.State.IDLE:
			break
	_tick(actor, vm, 60, item, vitem, 0.0)
	return at


func _tick(actor: RigActor, vm: ViewModel, n: int, item: Node3D, vitem: Node3D, draw: float) -> void:
	for i in n:
		if item.has_method(&"set_draw_amount"):
			actor.anim.bow_draw_weight = draw
			vitem.call(&"set_draw_amount", draw)
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		vm.update_pose(DT)


## Row 0 from the front (a little to his right), 1 from his right side, 2 through his own eyes.
func _aim(cam: Camera3D, actor: RigActor, vm: ViewModel, row: int) -> void:
	vm.set_shown(row == 2)
	actor.rig.visible = row != 2
	if row == 2:
		cam.fov = PlayerController.FP_FOV    # what a player sees by default
		cam.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 1.62, 0.0))
		vm.update_pose(0.0)
		return
	var d := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(-20.0 if row == 0 else -90.0))
	cam.fov = 33.0
	cam.global_position = d * 4.6 + Vector3(0, 1.35, 0)
	cam.look_at(Vector3(0, 1.05, 0.15))
