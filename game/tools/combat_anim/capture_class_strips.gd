extends "res://tools/combat_anim/capture_combat_anim.gd"
## combat-anim, the owner's direction of 2026-12-17 (third person like Dark Souls): per weapon class, one strip from
## the real valley of rest, walk, ready, wind-up, contact, follow-through, recovery and guard, from behind the hero
## and from his right side; and the blow itself, every frame at 30 fps.
##   godot --fixed-fps 30 --path game --script res://tools/combat_anim/capture_class_strips.gd -- out=<dir> [kits=a,b] [blow=right] [heavy=1]
## Kits: arming_sword+heater_shield, bastard_longsword, ash_spear by default.

const CELL := Vector2i(300, 400)
const PHASES := ["rest", "walk", "ready", "windup", "contact", "follow", "recovery", "guard"]

var _kits := "arming_sword+heater_shield,bastard_longsword,ash_spear"
var _blow_dir := &"right"
var _heavy := false
var _game_cam := false        # cam=game: the player's own third-person camera (behind only), not a fixed one


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		match kv[0]:
			"out": _out = kv[1]
			"kits": _kits = kv[1]
			"blow": _blow_dir = StringName(kv[1])
			"heavy": _heavy = kv[1] == "1"
			"cam": _game_cam = kv[1] == "game"
	call_deferred("_main_strips")


func _main_strips() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_class_strips: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _frames(180)
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(RES)
	await _frames(10)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	var rig: Variant = _lv.get("atmosphere_rig")
	if rig != null:
		rig.call("set_hour", 10.5, true)
	var world: Variant = _lv.get("world")
	var yard: Dictionary = (world.call("get_combat_anchors") as Dictionary).get("village_training_yard", {})
	_home = (yard.get("center", _actor().global_position) as Vector3) + Vector3(-6.0, 0.0, -7.0)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 400.0
	root.add_child(_cam)
	for kit: String in _kits.split(","):
		for side: String in (["game"] if _game_cam else ["behind", "side"]):
			await _strip(kit, side)
	_note("done")
	quit()


func _follow(side: String) -> void:
	if _game_cam:
		return
	var a := _actor()
	var fwd := a.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)    # the hero's right (his +z forward, y up)
	var feet := world_feet(a.global_position)
	if side == "behind":
		_cam.global_position = feet - fwd * 4.2 + Vector3(0, 1.9, 0) + right * 0.3
	else:
		_cam.global_position = feet + right * 4.4 + Vector3(0, 1.2, 0) + fwd * 0.4
	_cam.look_at(feet + Vector3(0, 1.0, 0) + fwd * 0.4)
	_cam.make_current()


func _shot(side: String) -> Image:
	_follow(side)
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	# Crop round the hero: from above the head to below the feet, 3:4.
	var a := _actor()
	var feet := world_feet(a.global_position)
	var k := Vector2(img.get_size()) / root.get_visible_rect().size
	var cam := root.get_camera_3d()
	var top := cam.unproject_position(feet + Vector3(0, 2.5, 0)) * k
	var bot := cam.unproject_position(feet + Vector3(0, -0.3, 0)) * k
	var ch := mini(int(absf(bot.y - top.y) * 1.1), img.get_size().y)
	var cw := int(ch * 0.75)
	var r := Rect2i(Vector2i(int(top.x) - cw / 2, int((top.y + bot.y) * 0.5) - ch / 2), Vector2i(cw, ch))
	r.position = r.position.clamp(Vector2i.ZERO, img.get_size() - r.size)
	var part := img.get_region(r)
	part.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return part


func _strip(kit: String, side: String) -> void:
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("camera_override", false)
	var a := _actor()
	var parts := kit.split("+")
	_place_hero(_home, PI)
	_lv.call("action_equip_weapon_in_slot", 1, parts[0], "steel", parts[1] if parts.size() > 1 else "")
	_lv.call("action_select_weapon_slot", 1)
	pc.call("set_view", &"tp")
	pc.set("camera_override", not _game_cam)
	if _game_cam:
		var main: Camera3D = pc.get("cam")
		if main != null:
			main.make_current()
	var rd: Variant = pc.get("readiness")
	rd.set("always", false)
	await _frames(20)
	_heal()
	var cells := {}
	# rest: out of the fight (no cue for longer than the linger)
	rd.set("_since", 1e9)
	await _frames(40)
	cells["rest"] = await _shot(side)
	# walk: relaxed, walking ahead
	var fwd := a.global_transform.basis.z
	a.call("command", &"move", {"dir": Vector3(fwd.x, 0, fwd.z).normalized(), "sprint": false})
	for i in 24:
		a.call("command", &"move", {"dir": Vector3(fwd.x, 0, fwd.z).normalized(), "sprint": false})
		_follow(side)
		await process_frame
	cells["walk"] = await _shot(side)
	a.call("command", &"move", {"dir": Vector3.ZERO, "sprint": false})
	await _frames(30)
	# ready
	rd.set("always", true)
	await _frames(40)
	cells["ready"] = await _shot(side)
	# the blow, every frame
	_heal()
	var seq: Array[Image] = []
	var states: Array[int] = []
	var fsm: Variant = a.get("fsm")
	a.call("command", &"attack_press", {"dir": _blow_dir})
	for f in 120:
		if f == (24 if _heavy else 2):
			a.call("command", &"attack_release", {})
		seq.append(await _shot(side))
		states.append(int(fsm.get("state")))
		if f > 6 and int(fsm.get("state")) == ActionFSM.State.IDLE:
			break
	var idx := {}
	for i in states.size():
		var s := states[i]
		if s == ActionFSM.State.WINDUP:
			idx["windup"] = i
		elif s == ActionFSM.State.ACTIVE:
			if not idx.has("a0"):
				idx["a0"] = i
			idx["a1"] = i
		elif s == ActionFSM.State.RECOVER:
			if not idx.has("r0"):
				idx["r0"] = i
			idx["r1"] = i
	cells["windup"] = seq[int(idx.get("windup", 0))]
	cells["contact"] = seq[(int(idx.get("a0", 0)) + int(idx.get("a1", 0))) / 2]
	cells["follow"] = seq[mini(int(idx.get("r0", 0)) + 1, seq.size() - 1)]
	cells["recovery"] = seq[(int(idx.get("r0", 0)) + int(idx.get("r1", 0)) * 2) / 3]
	_note("%s %s: %d frames, windup %s active %s..%s recover %s..%s" % [kit, side, seq.size(), idx.get("windup"), idx.get("a0"), idx.get("a1"), idx.get("r0"), idx.get("r1")])
	await _frames(20)
	# guard
	a.call("command", &"block", {"on": true})
	await _frames(24)
	cells["guard"] = await _shot(side)
	a.call("command", &"block", {"on": false})
	rd.set("always", false)
	var name := kit.replace("+", "_")
	var sheet := Image.create(CELL.x * PHASES.size(), CELL.y, false, Image.FORMAT_RGB8)
	for i in PHASES.size():
		sheet.blit_rect(cells[PHASES[i]], Rect2i(Vector2i.ZERO, CELL), Vector2i(i * CELL.x, 0))
	sheet.save_png("%s/%s_%s_phases.png" % [_out, name, side])
	var cols := 10
	var rows := int(ceil(float(seq.size()) / cols))
	var reel := Image.create(CELL.x / 2 * cols, CELL.y / 2 * rows, false, Image.FORMAT_RGB8)
	reel.fill(Color(0.1, 0.1, 0.1))
	for i in seq.size():
		var s := seq[i].duplicate() as Image
		s.resize(CELL.x / 2, CELL.y / 2, Image.INTERPOLATE_LANCZOS)
		reel.blit_rect(s, Rect2i(Vector2i.ZERO, CELL / 2), Vector2i((i % cols) * CELL.x / 2, (i / cols) * CELL.y / 2))
	reel.save_png("%s/%s_%s_blow30fps.png" % [_out, name, side])
	_note("%s %s -> %s" % [kit, side, _out])
