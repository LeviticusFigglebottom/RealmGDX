extends SceneTree
## combat-anim evidence: frame strips of every combat action from the real running valley, one frame per
## game frame at 30 fps (run with --fixed-fps 30), in third person (a fixed 3/4 camera on the actor) and first
## person (the hero's own camera and view model). Each action is one contact sheet, frames in reading order.
##
## Run (never headless; hold the render lock):
##   godot --fixed-fps 30 --path game --script res://tools/combat_anim/capture_combat_anim.gd -- out=<dir> view=tp|fp [only=a,b] [tag=after]
##
## The tool only drives the game's own APIs (RigActor commands, receive_hit, the valley's equip and spell
## actions, a camp bandit's react_hit / stagger_for / fall), with dynamic calls so the same file also runs on
## the code before combat-anim (the before strips).

const RES := Vector2i(1920, 1080)
const TP_CELL := Vector2i(240, 300)     # crop 480 x 600 around the actor, halved
const FP_CELL := Vector2i(384, 216)
const COLS := 10
const FP_COLS := 6

var _out := "user://combat_anim"
var _view := &"tp"
var _tag := "after"
var _only: PackedStringArray = []
var _lv: Node
var _cam: Camera3D
var _home := Vector3.ZERO
var _camp := Vector3.ZERO

## [name, weapon (archetype or ""), frames, npc?]
const ACTIONS := [
	["light_right", "arming_sword", 30, false], ["light_left", "arming_sword", 30, false],
	["light_overhead", "arming_sword", 30, false], ["light_thrust", "arming_sword", 30, false],
	["heavy_overhead", "great_dane_axe", 60, false], ["heavy_right", "great_dane_axe", 60, false],
	["heavy_left", "great_dane_axe", 60, false],
	["block_impact", "arming_sword", 24, false], ["dodge", "arming_sword", 24, false],
	["hit_light", "arming_sword", 24, false], ["hit_heavy", "arming_sword", 36, false],
	["knockdown", "arming_sword", 48, false],
	["bow", "recurve_bow", 70, false],
	["staff_flame", "spell_staff", 50, false], ["staff_tide", "spell_staff", 50, false],
	["staff_storm", "spell_staff", 50, false],
	["npc_hit_light", "", 20, true], ["npc_hit_heavy", "", 24, true], ["npc_stagger", "", 40, true],
	["npc_death_light", "", 50, true], ["npc_death_heavy", "", 50, true],
]


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("view="):
			_view = StringName(a.substr(5))
		elif a.begins_with("tag="):
			_tag = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
	call_deferred("_main")


func _note(s: String) -> void:
	print("combat_anim: ", s)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _actor() -> Node3D:
	return _lv.get("player_actor") as Node3D


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("capture_combat_anim: needs a real window")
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
	_camp = ((world.call("get_combat_anchors") as Dictionary).get("watchtower_bandit_camp", {}) as Dictionary).get("center", Vector3(-42, 20.6, 172))
	# The hero's own actions are shot at the edge of the village training yard (open ground, nobody walking
	# through the shot); the bandits' reactions at their camp.
	var yard: Dictionary = (world.call("get_combat_anchors") as Dictionary).get("village_training_yard", {})
	_home = (yard.get("center", _actor().global_position) as Vector3) + Vector3(-6.0, 0.0, -7.0)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 400.0
	root.add_child(_cam)
	for row: Array in ACTIONS:
		if not _only.is_empty() and not _only.has(String(row[0])):
			continue
		if bool(row[3]) and _view == &"fp":
			continue
		await _action(row)
	_note("done")
	quit()


func _place_hero(at: Vector3, yaw: float) -> void:
	var world: Variant = _lv.get("world")
	var a := _actor()
	world.call("teleport_player", a, Vector3(at.x, float(world.call("ground_y_at", at.x, at.z)) + 0.3, at.z))
	a.set("face_yaw", yaw)
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("cam_yaw", yaw + PI)
	pc.set("cam_pitch", -0.08)


func _heal() -> void:
	var vit: Variant = _actor().get("vitals")
	if vit != null:
		if (vit as Object).has_method("heal"):
			vit.call("heal", 999.0)
		vit.set("stamina", 999.0)


## The camera for a third-person strip: 3/4 front-right of the subject, at chest height, fixed for the strip.
func _aim_tp(subject: Node3D, yaw: float) -> void:
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	# The 3/4 front-right view, or the first of the other sides with a clear line from the chest to the lens
	# (a bandit at its camp can stand against a hut).
	var chest := subject.global_position + Vector3(0, 1.2, 0)
	var space := subject.get_world_3d().direct_space_state
	var pick := fwd.rotated(Vector3.UP, deg_to_rad(-62.0))
	for deg: float in [-62.0, 62.0, -100.0, 100.0, -30.0, 30.0]:
		var side := fwd.rotated(Vector3.UP, deg_to_rad(deg))
		var q := PhysicsRayQueryParameters3D.create(chest, subject.global_position + side * 5.9 + Vector3(0, 1.4, 0))
		q.exclude = [subject.get_rid()] if subject is CollisionObject3D else []
		if space.intersect_ray(q).is_empty():
			pick = side
			break
	_cam.global_position = subject.global_position + pick * 5.6 + Vector3(0, 1.4, 0)
	_cam.look_at(subject.global_position + Vector3(0, 0.95, 0) + fwd * 0.4)
	_cam.make_current()
	_lv.get("player_ctrl").set("camera_override", true)


func _action(row: Array) -> void:
	var name := String(row[0])
	var weapon := String(row[1])
	var n := int(row[2])
	var npc := bool(row[3])
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("camera_override", false)
	var a := _actor()
	var subject: Node3D = a
	var yaw := 0.0
	if npc:
		# Far enough that the camp has not seen the hero: the bandit stands its post or walks its patrol.
		_place_hero(_camp + Vector3(30.0, 0, -30.0), atan2(-1.0, 1.0))
		await _frames(30)
		var b := _bandit()
		if b == null:
			_note("%s: no bandit" % name)
			return
		subject = b
		yaw = float(b.get("face_yaw"))
	else:
		_place_hero(_home, PI)
		if weapon != "":
			_lv.call("action_equip_weapon_in_slot", 1, weapon, "steel", "heater_shield" if weapon == "arming_sword" else "")
			_lv.call("action_select_weapon_slot", 1)
		pc.call("set_view", _view)
		await _frames(45)
		_heal()
		yaw = float(a.get("face_yaw"))
	if _view == &"tp" or npc:
		_aim_tp(subject, yaw)
	else:
		var main: Camera3D = pc.get("cam")
		if main != null:
			main.make_current()
	# Pre-roll (not captured): the guard up long enough to block rather than parry, a spell picked.
	if name == "block_impact":
		a.call("command", &"block", {"on": true})
		await _frames(24)
	elif name.begins_with("staff_"):
		_lv.call("action_select_spell", ["staff_flame", "staff_tide", "staff_storm"].find(name))
		await _frames(4)
	var shots: Array[Image] = []
	var centres: Array[Vector2] = []
	# The hooks P3 drives feel from, as the real game emits them on this action (frame: kind).
	var beats: Array[String] = []
	var beat_frame := [0]
	var on_beat := func(kind: StringName, _info: Dictionary) -> void: beats.append("%d:%s" % [beat_frame[0], kind])
	if subject.has_signal(&"anim_event"):
		subject.connect(&"anim_event", on_beat)
	var cam_off := _cam.global_position - subject.global_position
	var track0 := subject.global_position
	for f in n:
		beat_frame[0] = f
		_drive(name, f, a, subject)
		if npc and is_instance_valid(subject):
			# A bandit may walk its patrol: the camera keeps its offset from the walking body (a hit or a stagger
			# plays on the move). A death is shot from where the blow landed, so the fall travels in the frame.
			var walk := Vector3(subject.global_position.x - track0.x, 0.0, subject.global_position.z - track0.z)
			if f < 4 or not name.begins_with("npc_death"):
				_cam.global_position = track0 + walk + cam_off
		await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
		if f == 0:
			_note("%s: frame %s" % [name, shots[0].get_size()])
		if OS.get_environment("CA_DEBUG") != "" and f in [0, 20]:
			shots[-1].save_png("%s/full_%s_f%d.png" % [_out, name, f])
			_note("cam %s at %s looking %s; actor %s; centre %s" % [root.get_camera_3d().name, root.get_camera_3d().global_position, -root.get_camera_3d().global_basis.z, subject.global_position, centres])
		if OS.get_environment("CA_DEBUG") != "":
			var vc := root.get_camera_3d()
			_note("f%d cam=%s d=%.2f yaw=%.2f pos=%s st=%s" % [f, vc.name, vc.global_position.distance_to(subject.global_position), float(subject.get("face_yaw")), subject.global_position, str(a.get("fsm").get("state"))])
		if f == 0:
			# The strip's frame: from above the head to below the feet on the first frame, padded so a lunge,
			# a roll or a fall stays in it.
			var feet := subject.global_position
			var w := world_feet(feet)
			var top := _cam.unproject_position(w + Vector3(0, 2.3, 0))
			var bot := _cam.unproject_position(w + Vector3(0, -0.25, 0))
			# unproject_position is in the viewport's own (stretch base) pixels; the image is the window's.
			var k := Vector2(shots[0].get_size()) / root.get_visible_rect().size
			_note("%s: viewport %s, image %s" % [name, root.get_visible_rect().size, shots[0].get_size()])
			centres.append(Vector2(top.x, (top.y + bot.y) * 0.5) * k)
			centres.append(Vector2(0, absf(bot.y - top.y) * k.y))
	if subject.has_signal(&"anim_event") and subject.is_connected(&"anim_event", on_beat):
		subject.disconnect(&"anim_event", on_beat)
	_note("%s beats: %s" % [name, " ".join(beats)])
	a.call("command", &"block", {"on": false})
	a.call("command", &"attack_release", {})
	_save_sheet(name, shots, centres, _view == &"tp" or npc)
	if npc and subject != null and is_instance_valid(subject) and subject.has_method("stand_up"):
		subject.call("stand_up", subject.global_position, yaw)
	if not npc and a.has_method("is_down") and bool(a.call("is_down")) and a.has_method("get_up"):
		a.call("get_up", 1.0)
	await _frames(30)
	_heal()


## The ground under an actor (its origin may sit above it in the capsule).
func world_feet(p: Vector3) -> Vector3:
	var world: Variant = _lv.get("world")
	return Vector3(p.x, float(world.call("ground_y_at", p.x, p.z)), p.z)


func _bandit() -> Node3D:
	var ce: Variant = _lv.get("combat_encounters")
	var best: Node3D = null
	var bd := 1e9
	for t_v: Variant in ce.call("_all_targets"):
		var t := t_v as Dictionary
		if not String(t.get("id", "")).begins_with("bandit"):
			continue
		var act := t.get("actor", null) as Node3D
		if act == null or not is_instance_valid(act) or (act.has_method("is_down") and bool(act.call("is_down"))):
			continue
		var d := act.global_position.distance_to(_actor().global_position)
		if d < bd:
			bd = d
			best = act
	return best


## One frame of an action's input: what a player (or the encounter's blow) does on frame f.
func _drive(name: String, f: int, a: Node3D, subject: Node3D) -> void:
	var fwd := subject.global_transform.basis.z
	match name:
		"light_right", "light_left", "light_overhead", "light_thrust":
			if f == 2:
				a.call("command", &"attack_press", {"dir": StringName(name.substr(6))})
			elif f == 4:
				a.call("command", &"attack_release", {})
		"heavy_overhead", "heavy_right", "heavy_left":
			if f == 2:
				a.call("command", &"attack_press", {"dir": StringName(name.substr(6))})
			elif f == 30:
				a.call("command", &"attack_release", {})
		"bow":
			if f == 2:
				a.call("command", &"attack_press", {"dir": &"right"})
			elif f == 42:
				a.call("command", &"attack_release", {})
		"staff_flame", "staff_tide", "staff_storm":
			if f == 2:
				a.call("command", &"attack_press", {"dir": &"right"})
			elif f == 26:
				a.call("command", &"attack_release", {})
		"block_impact":
			if f == 3:
				a.call("receive_hit", _blow(a, true, 4.0))
		"dodge":
			if f == 2:
				a.call("command", &"dodge", {"dir": -fwd if _view == &"tp" else fwd.cross(Vector3.UP)})
		"hit_light":
			if f == 3:
				a.call("receive_hit", _blow(a, false, 4.0))
		"hit_heavy":
			if f == 3:
				a.call("receive_hit", _blow(a, true, 8.0))
		"knockdown":
			if f == 2:
				a.call("stagger_for", 1.4)
				var an: Variant = a.get("anim")
				an.call("hit_react", Vector3(0, 0, -1), 1.2)
		"npc_hit_light":
			if f == 3:
				subject.call("react_hit", -fwd, 0.6)
		"npc_hit_heavy":
			if f == 3:
				subject.call("react_hit", -fwd, 1.1)
		"npc_stagger":
			if f == 3:
				subject.call("react_hit", -fwd, 1.1)
				subject.call("stagger_for", 1.3)
		"npc_death_light":
			if f == 3:
				subject.call("react_hit", -fwd, 0.6)
				subject.call("fall", -fwd * 0.5)
		"npc_death_heavy":
			if f == 3:
				subject.call("react_hit", -fwd, 1.4)
				var lh: Variant = subject.get("last_hit")
				if lh is Dictionary:
					(lh as Dictionary)["heavy"] = true
				else:
					subject.set("last_hit", {"heavy": true})
				subject.call("fall", -fwd * 2.0)


## A blow from in front (the guard faces it): the receive_hit info the encounter's fighters send.
func _blow(a: Node3D, heavy: bool, dmg: float) -> Dictionary:
	var fwd := a.global_transform.basis.z
	return {"push": -fwd, "dir": -fwd, "kind": &"swing", "dtype": &"slash", "swing": &"right", "damage": dmg, "heavy": heavy,
		"zone": &"torso", "knock": 1.5 if heavy else 0.6, "poise": 30.0 if heavy else 6.0,
		"point": a.global_position + Vector3(0, 1.2, 0) + fwd * 0.3, "attacker": null, "style": &"simple"}


func _save_sheet(name: String, shots: Array[Image], centres: Array[Vector2], tp: bool) -> void:
	var cell := TP_CELL if tp else FP_CELL
	var cols := COLS if tp else FP_COLS
	var rows := int(ceil(float(shots.size()) / cols))
	var sheet := Image.create(cell.x * cols, cell.y * rows, false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	# One crop for the whole strip (around the actor's first frame), so motion shows as motion.
	var c0: Vector2 = centres[0] if not centres.is_empty() else Vector2(RES) * 0.5
	var span: float = centres[1].y if centres.size() > 1 else 600.0
	for i in shots.size():
		var img := shots[i]
		img.convert(Image.FORMAT_RGB8)
		var size := img.get_size()
		var part: Image
		if tp:
			# The crop is 0.56 of the frame high, 4:5, around where the actor stood on the first frame
			# (unproject_position is in the root viewport's own pixels, the image's size).
			var ch := mini(int(span * 1.15), size.y)
			var cw := int(ch * 0.8)
			var r := Rect2i(Vector2i(c0) - Vector2i(cw / 2, ch / 2), Vector2i(cw, ch))
			r.position = r.position.clamp(Vector2i.ZERO, size - r.size)
			part = img.get_region(r)
		else:
			part = img.duplicate()
		part.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(part, Rect2i(Vector2i.ZERO, cell), Vector2i((i % cols) * cell.x, (i / cols) * cell.y))
	var path := "%s/%s_%s_%s.png" % [_out, _tag, String(_view), name]
	sheet.save_png(path)
	_note("%s: %d frames -> %s" % [name, shots.size(), path])
