extends SceneTree
## One sheet per weapon and shield for the owner's review (briefs/A_FIT.md): the hero holding it at idle, on guard,
## at the top of the wind-up, at contact and in the follow-through, from the front, the side and first person.
## The bow shows idle, nock, half draw, full draw and the loose; the staff its walk-stand, guard and a cast.
## Armed the way the valley arms him; a plain stage in the valley's noon light. Needs a window (hold the render lock).
## godot --path game --script res://tools/visual_audit/weapon_sheet.gd -- out=<dir> [only=a,b] [kit=soldier] [dir=right] [heavy=1] [tier=steel]
## Writes <dir>/<item>.png: rows front / side / first person, columns the five poses.
## overview=1: writes <dir>/overview_1.jpg and overview_2.jpg instead, every item in two rows: the five poses from the front
## three-quarter, cut close round the man and his weapon (one zoom per item, so nothing runs out of its cell), and first
## person below. "At rest" is the carry out of a fight. A two-handed weapon has a sixth column from his LEFT side, the
## wind-up above and contact below: an arm or a haft that passes through him hides there.

const DT := 1.0 / 60.0
const WINDOW := Vector2i(1280, 720)
const CELL := Vector2i(480, 576)         # the two outside views: cut from the middle of the window, never squeezed
const HANDS_CELL := Vector2i(800, 450)
const FP_CELL := Vector2i(480, 270)      # his own eyes: the whole 16:9 view
const COLS: Array[String] = ["idle", "guard", "wind", "contact", "follow"]
const WIDE := 1500                       # overview: the square picture the cells are cut from, in pixels ...
const WIDE_M := 5.2                      # ... and how many metres of him and his weapon it shows
const OV_WIDTH := 2400
const OV_CELL := Vector2i(480, 440)
const OV_HEAD := 34                      # the line with the item's name

var _out := "user://weapon_sheets"
var _cols := COLS                  # strip=1: ten moments in a row through the blow itself, to see what passes through what
var _hands := false
var _eyes := false
var _close := false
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
		elif a == "hands=1":            # <item>.png: his own eyes, and his hands from two sides, in four poses, large
			_hands = true
			_cols = ["idle", "guard", "wind", "contact"]
		elif a == "eyes=1":             # <item>.png: eight moments through his own eyes only, two by four
			_hands = true
			_eyes = true
			_cols = ["carry", "idle", "walk", "guard", "wind", "contact", "follow", "sprint"]
		elif a == "close=1":            # <item>_<pose>_<l|r>.png: each fist through his own eyes, three times enlarged
			_hands = true
			_eyes = true
			_close = true
			_cols = ["idle", "guard", "wind", "contact"]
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
			_cols = ["carry", "guard", "wind", "contact", "follow"]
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
	if _overview or _close:
		_wide = SubViewport.new()
		_wide.size = Vector2i(3840, 2160) if _close else Vector2i(WIDE, WIDE)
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
	if _wide != null:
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
		if vm._hand_meshes.size() == 2:
			break
		vm.update_pose(DT)
		await process_frame
	var sheet := Image.create(CELL.x * _cols.size(), CELL.y * 2 + FP_CELL.y, false, Image.FORMAT_RGB8)
	var bow := arch == "recurve_bow"
	var shots: Array[Image] = []     # overview: one wide picture per pose, and what he and his gear cover in it
	var boxes: Array[Rect2] = []
	var eyes: Array[Image] = []
	var left: Array[Image] = []      # overview, two-handers: the wind-up and contact from his left
	var left_box: Array[Rect2] = []
	var live := 0                   # ticks into the live frames at which the cut meets its mark
	for c in _cols.size():
		var draw := 0.0
		match _cols[c]:
			"carry":                    # out of a fight: people who are not alert, and the hero while he sprints
				actor.anim.ready = false
				_tick(actor, vm, 120, item, vitem, 0.0)
			"idle":                     # the hero as he stands in play: ready whenever a weapon is in his hand
				actor.anim.ready = true
				_tick(actor, vm, 90, item, vitem, 0.0)
			"walk":
				actor.anim.ready = true
				actor.anim.speed = 1.6
				_tick(actor, vm, 75, item, vitem, 0.0)
				actor.anim.speed = 0.0
			"sprint":
				_tick(actor, vm, 90, item, vitem, 0.0)
				actor.anim.speed = 6.0
				_tick(actor, vm, 80, item, vitem, 0.0)
				actor.anim.speed = 0.0
			"guard":
				actor.anim.ready = true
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
		if _close:
			await _shoot_fists(cam, actor, vm, "%s/%s_%s" % [_out, name, _cols[c]])
			continue
		if _hands:
			for r in (1 if _eyes else 3):
				if r == 0:
					_aim(cam, actor, vm, 2)
				else:
					_aim(cam, actor, vm, 0)
					_aim_hands(cam, actor, Vector3(-0.7, 0.35, 1.0) if r == 1 else Vector3(0.9, 0.25, 0.6))
				for i in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				if not _eyes:
					im.resize(HANDS_CELL.x, HANDS_CELL.y, Image.INTERPOLATE_LANCZOS)
				shots.append(im)
			continue
		if _overview:
			_aim(cam, actor, vm, 0)
			await _shoot_wide(35.0 if shield != "" else -35.0, shots, boxes)
			if fam == &"heavy" and arch not in ["recurve_bow", "spell_staff"] and _cols[c] in ["wind", "contact"]:
				await _shoot_wide(90.0, left, left_box)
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
	if _close:
		pass
	elif _hands:
		var cell := shots[0].get_size()
		var grid := Vector2i(2, 4) if _eyes else Vector2i(_cols.size(), 3)
		var all := Image.create(cell.x * grid.x, cell.y * grid.y, false, Image.FORMAT_RGB8)
		for i in shots.size():
			all.blit_rect(shots[i], Rect2i(Vector2i.ZERO, cell), (Vector2i(i % 2, i / 2) if _eyes else Vector2i(i / 3, i % 3)) * cell)
		all.save_png("%s/%s.png" % [_out, name])
	elif _overview:
		_rows.append(await _overview_row(name, shots, boxes, eyes, left, left_box))
	else:
		sheet.save_png("%s/%s.png" % [_out, name])
	print("sheet ", name)
	vm.queue_free()
	await process_frame


## The player's own view at 3840 x 2160, cut out round each fist that is in it.
func _shoot_fists(cam: Camera3D, actor: RigActor, vm: ViewModel, path: String) -> void:
	_aim(cam, actor, vm, 2)
	var eye := _wide.get_child(0) as Camera3D
	eye.global_transform = cam.global_transform
	eye.fov = cam.fov
	eye.cull_mask = cam.cull_mask
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := _wide.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	const CUT := Vector2i(1280, 960)
	for side: String in ["l", "r"]:
		var arm := vm.arm_l if side == "l" else vm.arm_r
		var p := arm.transform * (arm.get_node("Socket") as Node3D).position
		var at := Vector2(0.5 + p.x / (-2.0 * p.z * ViewStances.TX), 0.5 - p.y / (-2.0 * p.z * ViewStances.TY)) * Vector2(im.get_size())
		if not Rect2(Vector2(-200, -200), Vector2(im.get_size()) + Vector2(400, 400)).has_point(at):
			continue
		var from := (Vector2i(at) - CUT / 2).clamp(Vector2i.ZERO, im.get_size() - CUT)
		im.get_region(Rect2i(from, CUT)).save_png("%s_%s.png" % [path, side])


## Close on his hands: both, when both hold something.
func _aim_hands(cam: Camera3D, actor: RigActor, from: Vector3) -> void:
	var r: Vector3 = (actor.rig.bones[&"hand_r"] as Node3D).global_transform * Vector3(0, -0.08, 0)
	var l: Vector3 = (actor.rig.bones[&"hand_l"] as Node3D).global_transform * Vector3(0, -0.08, 0)
	var near := r.distance_to(l) < 0.75
	var at := (r + l) * 0.5 if near else r
	cam.fov = 30.0
	cam.global_position = at + from.normalized() * (1.6 if near else 1.0)
	cam.look_at(at)


## Points the overview's camera at him from `yaw` degrees beside straight ahead (- = his right).
func _aim_wide(yaw: float) -> void:
	var cam := _wide.get_child(0) as Camera3D
	const FAR := 7.5
	cam.fov = rad_to_deg(2.0 * atan(WIDE_M * 0.5 / FAR))
	var at := Vector3(0, 1.25, 0.4)
	cam.global_position = at + Vector3(0, 0.12, 1).normalized().rotated(Vector3.UP, deg_to_rad(yaw)) * FAR
	cam.look_at(at)


func _shoot_wide(yaw: float, shots: Array[Image], boxes: Array[Rect2]) -> void:
	_aim_wide(yaw)
	for floor_on: bool in [false, true]:      # without the floor: what stands out from the plain sky is him
		_floor.visible = floor_on
		for i in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		if floor_on:
			shots.append(_wide.get_texture().get_image())
		else:
			boxes.append(_covered(_wide.get_texture().get_image()))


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


## One item: its name, the poses at one zoom, each centred on what he and the weapon cover, and his own eyes below.
func _overview_row(name: String, shots: Array[Image], boxes: Array[Rect2], eyes: Array[Image], left: Array[Image], left_box: Array[Rect2]) -> Image:
	var n := shots.size() + (1 if left.size() == 2 else 0)
	var cell := Vector2i(OV_WIDTH / n, OV_CELL.y)
	var eye := Vector2i(cell.x, cell.x * 9 / 16)
	var says: Array[String] = []
	const SAYS := {"carry": "at rest", "idle": "ready", "guard": "guard", "wind": "wind-up", "contact": "contact", "follow": "follow-through"}
	const BOW := ["at rest", "nock", "half draw", "full draw", "after the loose"]
	for c in shots.size():
		says.append(BOW[c] if name == "recurve_bow" and c < BOW.size() else String(SAYS.get(_cols[c], "")))
	if n > shots.size():
		says.append("wind-up, contact: left side")
	var out := Image.create(OV_WIDTH, OV_HEAD + cell.y + eye.y, false, Image.FORMAT_RGB8)
	var im := await _caption(name.replace("_", " ").capitalize(), says, cell.x)
	out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i.ZERO)
	var k := _zoom(boxes, cell)
	for c in shots.size():
		out.blit_rect(_cut(shots[c], boxes[c], cell, k), Rect2i(Vector2i.ZERO, cell), Vector2i(c * cell.x, OV_HEAD))
		eyes[c].resize(eye.x, eye.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(eyes[c], Rect2i(Vector2i.ZERO, eye), Vector2i(c * cell.x, OV_HEAD + cell.y))
	if n > shots.size():
		var x := shots.size() * cell.x
		out.blit_rect(_cut(left[0], left_box[0], cell, _zoom([left_box[0]], cell)), Rect2i(Vector2i.ZERO, cell), Vector2i(x, OV_HEAD))
		out.blit_rect(_cut(left[1], left_box[1], eye, _zoom([left_box[1]], eye)), Rect2i(Vector2i.ZERO, eye), Vector2i(x, OV_HEAD + cell.y))
	return out


## Picture pixels per cell pixel at which every one of `boxes` fits into `cell`.
func _zoom(boxes: Array[Rect2], cell: Vector2i) -> float:
	var k := 0.0
	for b: Rect2 in boxes:
		k = maxf(k, maxf(b.size.x / (cell.x - 20.0), b.size.y / (cell.y - 20.0)))
	return k


func _cut(shot: Image, box: Rect2, cell: Vector2i, k: float) -> Image:
	var size := Vector2i(Vector2(cell) * k)
	var from := (Vector2i(box.get_center()) - size / 2).clamp(Vector2i.ZERO, (Vector2i(WIDE, WIDE) - size).max(Vector2i.ZERO))
	var im := shot.get_region(Rect2i(from, size.min(Vector2i(WIDE, WIDE))))
	im.convert(Image.FORMAT_RGB8)
	im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
	return im


## The line above an item: its name at the left, what each column shows at the column's right edge.
func _caption(title: String, says: Array[String], width: int) -> Image:
	var strip := SubViewport.new()
	strip.size = Vector2i(OV_WIDTH, OV_HEAD)
	strip.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var head := Label.new()
	head.text = title
	head.add_theme_font_size_override(&"font_size", 22)
	head.position = Vector2(12, 1)
	strip.add_child(head)
	for c in says.size():
		var l := Label.new()
		l.text = says[c]
		l.add_theme_font_size_override(&"font_size", 16)
		l.modulate = Color(0.75, 0.78, 0.82)
		l.size = Vector2(width - 12, OV_HEAD)
		l.position = Vector2(width * c, 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		strip.add_child(l)
	root.add_child(strip)
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := strip.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	strip.queue_free()
	return im


## Two pictures, so that a phone can show them.
func _save_overview() -> void:
	var half := ceili(_rows.size() / 2.0)
	for part in 2:
		var rows := _rows.slice(part * half, (part + 1) * half)
		if rows.is_empty():
			continue
		var tall := 0
		for im: Image in rows:
			tall += im.get_height()
		var all := Image.create(OV_WIDTH, tall, false, Image.FORMAT_RGB8)
		var y := 0
		for im: Image in rows:
			all.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, y))
			y += im.get_height()
		var path := _out.path_join("overview_%d.jpg" % (part + 1))
		for q: float in [0.9, 0.85, 0.8, 0.7, 0.6]:           # easy to send: each under 3 MB
			all.save_jpg(path, q)
			if FileAccess.open(path, FileAccess.READ).get_length() < 3000000:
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
