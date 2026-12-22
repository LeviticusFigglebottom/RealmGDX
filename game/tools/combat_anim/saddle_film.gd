extends SceneTree
## Films of fighting from the saddle, in an open field of the real valley: a camera rides alongside and saves strips. Needs a window.
##   godot --path game --fixed-fps 60 --script res://tools/combat_anim/saddle_film.gd -- out=<dir> acts=lance:-0.9,lance:0.85,sword:-1.2,sword:1.15,axe:-1.2,guard,bow:70,bow:0,struck,javelin

const Stage := preload("res://mounts/tests/saddle_stage.gd")
const RES := Vector2i(960, 540)
const RUN_M := 62.0

var _out := "user://saddle_film"
var _acts: PackedStringArray = ["lance:-0.9"]
var _lv: Node
var _cam: Camera3D
var _st: Stage
var _name := ""
var _n := 0
var _every := 3
var _on := false
var _side := -1.0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("acts="):
			_acts = a.substr(5).split(",")
	_main.call_deferred()


## A straight, even, open run of RUN_M along +z somewhere round the crag's field.
func _field(world: Variant, near: Vector3) -> Vector3:
	var best := near
	var best_c := INF
	for ix in range(-10, 11):
		for iz in range(-10, 5):
			var o := near + Vector3(ix * 8.0, 0.0, iz * 8.0)
			var y0 := float(world.call("ground_y_at", o.x, o.z))
			var c := Vector2(ix, iz).length() * 0.02
			for k in 32:
				for dx: float in [-2.0, 0.0, 2.0]:
					var x := o.x + dx
					var z := o.z + float(k) * RUN_M / 31.0
					var y := float(world.call("ground_y_at", x, z))
					if not is_finite(y) or not bool(world.call("is_walkable", Vector3(x, y, z))):
						c += 100.0
						continue
					c += absf(y - y0) * 0.4
			if c < best_c:
				best_c = c
				best = Vector3(o.x, y0, o.z)
	print("FIELD %s cost %.2f" % [best, best_c])
	return best


func _follow() -> void:
	if _st == null or _st.hb == null or not is_instance_valid(_st.hb):
		return
	var at := _st.hb.global_position + Vector3(0.0, 1.35, 1.0)
	_cam.look_at_from_position(at + Vector3(4.6 * _side, 0.75, 2.6), at)


func _step() -> void:
	_st.step()
	for m in _st.host.foes.men:
		m.tick(1.0 / 60.0)
	_follow()
	await process_frame
	if _on:
		_n += 1
		if _n % _every == 0:
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(RES.x, RES.y, Image.INTERPOLATE_LANCZOS)
			im.save_jpg("%s/%s_%03d.jpg" % [_out, _name, _n / _every], 0.9)


func _run(secs: float, until := Callable()) -> void:
	for i in roundi(secs * 60.0):
		await _step()
		if until.is_valid() and bool(until.call()):
			return


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("saddle_film: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.set("enable_autosave", false)
	root.add_child(_lv)
	var t0 := Time.get_ticks_msec()
	while not bool(_lv.get("_ready_done")) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	for i in 60:
		await process_frame
	_lv.get("player_ctrl").input_enabled = false
	_lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	_lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var hud: Variant = _lv.get("hud")
	if hud is CanvasItem:
		(hud as CanvasItem).visible = false
	for c: Node in root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var world: Variant = _lv.get("world")
	var home: Vector3 = _lv.get("combat_encounters").get("_bandit_home")
	var at := _field(world, home + Vector3(60.0, 0.0, -30.0))
	world.call("teleport_player", _lv.get("player_actor"), at + Vector3(9.0, 0.5, 30.0))
	_cam = Camera3D.new()
	_cam.fov = 50.0
	root.add_child(_cam)
	_cam.make_current()
	for i in 90:
		await process_frame
	var ground: HorseTerrain = ValleyMounts.find(_lv).terrain
	for act: String in _acts:
		var what := act.get_slice(":", 0)
		var arg := float(act.get_slice(":", 1)) if act.contains(":") else 0.0
		_name = act.replace(":", "_").replace(".", "")
		_n = 0
		_on = false
		_side = 1.0 if (what in ["lance", "sword", "axe"] and arg > 0.0) or what == "bow" else -1.0
		_st = Stage.new()
		_st.build(world, {"lance": "ash_spear", "axe": "battle_axe", "bow": "recurve_bow", "javelin": "javelin", "crossbow": "crossbow"}.get(what, "arming_sword"), "heater_shield" if what in ["guard", "struck"] else "", true, at, ground)
		_cam.make_current()
		for i in 40:
			await _step()
		await call("_" + ("cut" if what in ["sword", "axe"] else "shot" if what in ["bow", "crossbow"] else what), arg)
		_on = false
		_st.free_all()
		await process_frame
		print("FILM %s: %d pictures" % [_name, _n / _every])
	quit()


func _man(side: float, ahead: float) -> RigActor:
	var p := _st.hb.global_position + Vector3(side, 0.0, ahead)
	p.y = float(_lv.get("world").call("ground_y_at", p.x, p.z))
	var m := _st.foe(p)
	var sword := WeaponKit.make_archetype("arming_sword")
	m.rig.hold(&"weapon_r", sword)
	m.weapon = sword
	m.family = &"blade"
	m.set_weapon_stance(&"blade_1h")
	m.anim.ready = true
	return m


func _hit_him(m: RigActor, push: Vector3) -> void:
	m.anim.hit_react(m.global_basis.inverse() * push, 1.6)
	m.knock += push * 6.0


func _lance(side: float) -> void:
	_st.go(Vector3(0, 0, 1), true)
	await _run(3.6)
	_on = true
	var m := _man(side, 14.0)
	await _run(3.0, func() -> bool: return m.global_position.z - _st.hb.global_position.z < 5.5)
	_st.rider.command(&"attack_press", {"dir": &"auto"})
	await _run(1.0, func() -> bool: return not _st.told.is_empty())
	_hit_him(m, Vector3(0, 0.2, 1))
	_st.rider.fsm.hitstop = 0.12
	await _run(0.9)


func _cut(side: float) -> void:
	_st.go(Vector3(0, 0, 1), true)
	await _run(1.9)
	var m := _man(side, 9.0)
	await _run(3.0, func() -> bool: return m.global_position.z - _st.hb.global_position.z < 4.6)
	_on = true
	_st.rider.command(&"attack_press", {"dir": &"auto"})
	await _run(0.05)
	_st.rider.command(&"attack_release")
	await _run(1.4, func() -> bool: return not _st.told.is_empty())
	_hit_him(m, Vector3(signf(side) * 0.6, 0, 0.8))
	_st.rider.fsm.hitstop = 0.07
	await _run(0.6)


func _guard(_a: float) -> void:
	_st.go(Vector3(0, 0, 1))
	await _run(1.5)
	_on = true
	_st.rider.saddle.look(_st.hb.heading, 0.0)
	_st.rider.command(&"block", {"on": true, "dir": &""})
	await _run(0.6)
	_side = 1.0
	_st.rider.saddle.look(_st.hb.heading + 1.4, 0.0)
	await _run(0.8)


func _struck(_a: float) -> void:
	_st.go(Vector3(0, 0, 1), true)
	await _run(2.2)
	_on = true
	await _run(0.15)
	var push := Vector3(1.0, 0.0, 0.1)
	_st.rider.receive_hit({attacker = null, attacker_id = 99, target = _st.rider, target_id = _st.rider.actor_id, zone = &"torso", bone = &"", point = _st.rider.global_position, from = _st.rider.global_position - push,
		dir = push, push = push, swing = &"right", heavy = true, family = &"heavy", kind = &"swing", style = &"simple", stance = &"guard", from_back = false, damage = 10.0, dtype = "cut", knock = 1.0, poise = 5.0})
	await _run(0.9)


func _shot(deg: float) -> void:
	_st.go(Vector3(0, 0, 1), true)
	await _run(1.6)
	_st.rider.saddle.look(_st.hb.heading + deg_to_rad(deg), 0.0)
	_st.rider.fsm.begin_attack(&"right", true)
	_on = true
	for i in 56:
		_st.rider.anim.bow_draw_weight = minf(i / 36.0, 1.0)
		await _step()
	_st.rider.fsm.release_attack()
	for i in 24:
		if _st.rider.fsm.state != ActionFSM.State.WINDUP:
			_st.rider.anim.bow_draw_weight = 0.0
		await _step()


func _javelin(_a: float) -> void:
	_st.go(Vector3(0, 0, 1), true)
	await _run(1.6)
	_on = true
	_st.rider.throw_judge = func() -> bool: return true
	_st.rider.command(&"attack_press", {"dir": &"auto"})
	await _run(0.7)
	_st.rider.command(&"attack_release")
	await _run(0.7, func() -> bool:
		if _st.rider.fsm.state != ActionFSM.State.WINDUP and _st.rider.weapon.visible:
			_st.rider.weapon.visible = false
		return false)
