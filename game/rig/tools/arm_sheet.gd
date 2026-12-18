extends SceneTree
## combat-anim (arm review, 12-17): the weapons lane's weapon_sheet with four outside views instead of three
## rows: from the front (a little to his right), his left side, his right side and from above, to judge where
## the arms run against the chest. Writes <dir>/<item>_arms.png.
## (from weapon_sheet:) One sheet per weapon and shield for the owner's review (briefs/A_FIT.md): the hero holding it at idle, on guard,
## at the top of the wind-up, at contact and in the follow-through, from the front, the side and first person.
## The bow shows idle, nock, half draw, full draw and the loose; the staff its walk-stand, guard and a cast.
## Armed the way the valley arms him; a plain stage in the valley's noon light. Needs a window (hold the render lock).
## godot --path game --script res://tools/visual_audit/weapon_sheet.gd -- out=<dir> [only=a,b] [kit=soldier] [dir=right] [heavy=1] [tier=steel]
## Writes <dir>/<item>.png: rows front / side / first person, columns the five poses.

const DT := 1.0 / 60.0
const WINDOW := Vector2i(1280, 720)
const CELL := Vector2i(480, 576)         # the two outside views: cut from the middle of the window, never squeezed
const FP_CELL := Vector2i(480, 270)      # his own eyes: the whole 16:9 view
const COLS: Array[String] = ["idle", "guard", "wind", "contact", "follow"]

var _out := "user://weapon_sheets"
var _only: PackedStringArray = []
var _kit := "soldier"
var _dir := &"right"
var _heavy := false
var _tier := "steel"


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
	var desc := GearLayers.hero_desc(StringName(_kit))
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, RigBake.material(), null, desc)
	actor.standalone = false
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
	var sheet := Image.create(CELL.x * COLS.size(), CELL.y * 4, false, Image.FORMAT_RGB8)
	var bow := arch == "recurve_bow"
	var live := 0                   # ticks into the live frames at which the cut meets its mark
	for c in COLS.size():
		var draw := 0.0
		match COLS[c]:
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
					_begin(actor, _dir if arch != "spell_staff" else &"thrust")
					var w := float(actor.style.clip(actor.fsm.clip).get("windup", 0.25))
					for i in 200:
						if actor.fsm.state != ActionFSM.State.WINDUP or actor.fsm.clip_t >= w - DT * 1.5:
							break
						_tick(actor, vm, 1, item, vitem, 0.0)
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
		for r in 4:
			_aim(cam, actor, vm, r)
			for i in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var cell := CELL
			var got := im.get_size()
			var k := minf(float(got.x) / cell.x, float(got.y) / cell.y)
			var cut := Vector2i(int(cell.x * k), int(cell.y * k))
			im = im.get_region(Rect2i((got - cut) / 2, cut))
			im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(c * CELL.x, r * CELL.y))
	for i in 120:
		_tick(actor, vm, 1, item, vitem, 0.0)
	sheet.save_png("%s/%s_arms.png" % [_out, name])
	print("sheet ", name)
	vm.queue_free()
	await process_frame


## Begins a blow; one whose clip the actor's style does not have is not begun (the FSM would read its timing off an
## empty clip: action_fsm "windup" / rig_actor "active" SCRIPT ERRORs).
func _begin(actor: RigActor, dir: StringName) -> void:
	actor.fsm.begin_attack(dir, _heavy, false)
	if actor.fsm.is_attack() and actor.style.clip(actor.fsm.clip).is_empty():
		print("arm_sheet: the style has no clip ", actor.fsm.clip, "; the blow is skipped")
		actor.fsm._enter(ActionFSM.State.IDLE)


## Plays the swing once unseen: how many ticks into the live frames the tip is farthest ahead of him,
## which is where a cut meets somebody in front (test_weapon_fit's `meet`).
func _meets_at(actor: RigActor, vm: ViewModel, item: Node3D, vitem: Node3D, dir: StringName) -> int:
	var tip := item.get_node_or_null("Tip") as Node3D
	actor.vitals.stamina = actor.vitals.max_stamina
	_begin(actor, dir)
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


## Row 0 from the front (a little to his right), 1 his left side, 2 his right side, 3 from above.
func _aim(cam: Camera3D, actor: RigActor, vm: ViewModel, row: int) -> void:
	vm.set_shown(false)
	actor.rig.visible = true
	cam.fov = 33.0
	if row == 3:
		cam.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 5.2, 1.2))
		cam.look_at(Vector3(0, 1.1, 0.15), Vector3(0, 0, -1))
		return
	var d := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad([-20.0, 90.0, -90.0][row]))
	cam.global_position = d * 4.6 + Vector3(0, 1.35, 0)
	cam.look_at(Vector3(0, 1.05, 0.15))
