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
	["heavy_left", "great_dane_axe", 60, false], ["heavy_thrust", "great_dane_axe", 60, false],
	["block_raise", "arming_sword", 20, false], ["parry", "arming_sword", 30, false],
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
	var want_ride := _only.is_empty()
	for r: String in RIDE_ROWS:
		want_ride = want_ride or _only.has(r)
	if want_ride:
		await _ride()
	if _only.is_empty() or _only.has("enemy_windups"):
		await _enemy_windups()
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
		"block_raise":
			if f == 2:
				a.call("command", &"block", {"on": true})
		"parry":
			if f == 2:
				a.call("command", &"block", {"on": true})
			elif f == 5:
				a.call("receive_hit", _blow(a, false, 4.0))
		"heavy_overhead", "heavy_right", "heavy_left", "heavy_thrust":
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


# ------------------------------------------------------------------ riding (the valley's own horse)

const RIDE_ROWS := ["ride_mount", "ride_walk", "ride_trot", "ride_canter", "ride_gallop", "ride_dismount", "ride_whistle"]


## The open heading from `p`: the one whose ground stays walkable and gentle the furthest (40 m at most).
func _open_heading(p: Vector3) -> float:
	var world: Variant = _lv.get("world")
	var best := 0.0
	var best_n := -1
	for i in 24:
		var yaw := TAU * float(i) / 24.0
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var prev := float(world.call("ground_y_at", p.x, p.z))
		var n := 0
		for k in range(1, 36):
			var q := p + fwd * (2.0 * k)
			var gy := float(world.call("ground_y_at", q.x, q.z))
			if absf(gy - prev) > 0.7 or not bool(world.call("is_walkable", Vector3(q.x, gy, q.z))):
				break
			prev = gy
			n += 1
		if n > best_n:
			best_n = n
			best = yaw
	_note("ride: open heading %.2f rad, %d m clear" % [best, best_n * 2])
	return best


## The rider's strips: mount from beside her, walk, trot, canter, gallop, dismount, and the whistle that calls her.
## The third-person camera rides beside her at a fixed offset (side-on, 6.5 m), so the horse stays in frame.
func _ride() -> void:
	var vm_script: Variant = load("res://scenes/valley/valley_mounts.gd")
	var mounts: Variant = vm_script.call("of", _lv)
	if mounts == null:
		_note("ride: no ValleyMounts")
		return
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("camera_override", false)
	var a := _actor()
	mounts.call("grant_horse", 0)
	var hb: Node3D = mounts.call("body", 0)
	if hb == null:
		_note("ride: no horse")
		return
	if String(hb.get("mode")) == "stabled":
		mounts.call("saddle_horse", 0)
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	_lv.call("action_select_weapon_slot", 1)
	# Out on the open road south of the stable (test_valley_mounts' ride), heading down it.
	var start: Vector3 = (mounts.call("stable_anchor") as Vector3) + Vector3(-6.0, 0.0, 12.0)
	var yaw := PI                  # down the road (trees are not in the walkable test, so _open_heading is not used)
	hb.call("place", start, yaw)
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var left := Vector3(fwd.z, 0.0, -fwd.x)
	# The hero stands at her near (left) side by the saddle, facing along her.
	_place_hero(start + left * 1.25, yaw)
	pc.call("set_view", _view)
	await _frames(40)
	_heal()
	var shots_cam := func() -> void:
		if _view == &"tp":
			var c := hb.global_position
			var f := (hb.call("forward") as Vector3)
			var side := Vector3(f.z, 0.0, -f.x) * _cam_side
			_cam.global_position = c + side * 6.5 + Vector3(0, 1.7, 0) + f * 0.3
			_cam.look_at(c + Vector3(0, 1.45, 0) + f * 0.3)
			_cam.make_current()
			pc.set("camera_override", true)
		else:
			pc.set("cam_yaw", float(hb.get("heading")) + PI)
			pc.set("cam_pitch", -0.12)
			var main: Camera3D = pc.get("cam")
			if main != null:
				main.make_current()
	# mount
	_mounts = mounts
	_pick_cam_side(hb)
	await _ride_strip("ride_mount", 36, shots_cam, _ride_drive.bind("mount"))
	# walk (crouch collects her), trot (forward), canter (sprint, under 1.2 s), gallop (sprint held)
	await _ride_go(a, hb, false, true, 1.5, shots_cam)
	await _ride_strip("ride_walk", 30, shots_cam, Callable())
	await _ride_go(a, hb, false, false, 1.5, shots_cam)
	await _ride_strip("ride_trot", 30, shots_cam, Callable())
	await _ride_go(a, hb, true, false, 0.5, shots_cam)
	await _ride_strip("ride_canter", 24, shots_cam, Callable())
	await _ride_go(a, hb, true, false, 1.2, shots_cam)
	await _ride_strip("ride_gallop", 30, shots_cam, Callable())
	# halt, then step down
	a.call("command", &"move", {"dir": Vector3.ZERO, "sprint": false})
	a.call("command", &"crouch", {"on": false})
	for i in 150:
		shots_cam.call()
		await process_frame
		if absf(float(hb.get("speed"))) < 0.05:
			break
	await _frames(20)
	# The camera on the side he steps down to.
	var spot: Vector3 = mounts.call("dismount_spot", 0)
	var hf := (hb.call("forward") as Vector3)
	_cam_side = 1.0 if (spot - hb.global_position).dot(Vector3(hf.z, 0.0, -hf.x)) >= 0.0 else -1.0
	await _ride_strip("ride_dismount", 36, shots_cam, _ride_drive.bind("dismount"))
	# the whistle: she is sent 30 m off, the hero calls her
	pc.set("camera_override", false)
	var away := a.global_position + fwd * 30.0
	hb.call("place", away, yaw)
	_place_hero(a.global_position, yaw)
	await _frames(30)
	if _view == &"tp":
		_aim_tp(a, yaw)
	else:
		var main2: Camera3D = pc.get("cam")
		if main2 != null:
			main2.make_current()
	await _ride_strip("ride_whistle", 40, Callable(), _ride_drive.bind("call_horse"))
	a.call("command", &"move", {"dir": Vector3.ZERO, "sprint": false})


var _mounts: Variant = null


## Two valley fighters side by side, 4.5 m from the lens, wind up together: the sword's light slash (0.6 s) on the
## left of the picture, the great axe's overhead chop (0.85 s) on the right, the wind-ups of
## data/ai/combat_enemies.json. What a player reads from their bodies alone (RigAnimator.telegraph).
func _enemy_windups() -> void:
	var world: Variant = _lv.get("world")
	var c := _home + Vector3(0.0, 0.0, 8.0)
	var gy := float(world.call("ground_y_at", c.x, c.z))
	var style := load("res://rig/styles/default.tres") as RigStyle
	var mk := func(arch: String, x: float, id: int) -> EncounterActor:
		var e := EncounterActor.new()
		_lv.add_child(e)
		var look: NpcLook = NpcAssembler.look_for({person_seed = 700 + id, lineage_seed = (700 + id) / 3, culture = &"hearthfolk",
			role = &"guard", gear_kit = &"outlaw", wealth = &"common", sex = &"m", age_band = &"adult"},
			{culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
		e.setup_fighter(NpcAssembler.build_rig_desc(look), style, arch, "steel", "", id)
		e.place(Vector3(c.x + x, float(world.call("ground_y_at", c.x + x, c.z)), c.z), 0.0)
		return e
	var light: EncounterActor = mk.call("arming_sword", 0.75, 9101)
	var heavy: EncounterActor = mk.call("great_dane_axe", -0.75, 9102)
	# The hero out of the picture, behind the lens.
	_place_hero(c + Vector3(0, 0, 9.0), PI)
	_cam.global_position = Vector3(c.x, gy + 1.55, c.z + 4.5)
	_cam.look_at(Vector3(c.x, gy + 1.05, c.z))
	_cam.make_current()
	_lv.get("player_ctrl").set("camera_override", true)
	for i in 20:
		light.encounter_tick(1.0 / 30.0)
		heavy.encounter_tick(1.0 / 30.0)
		await process_frame
	var shots: Array[Image] = []
	var centres: Array[Vector2] = []
	var beats: Array[String] = []
	for f in 48:
		if f == 2:
			heavy.begin({id = "overhead_chop", windup_s = 0.85, active_s = 0.2, recover_s = 1.3, dir = "overhead", heavy = true, guard_break = true})
		if f == 9:                     # so both blows land together: 0.85 - 0.6 s = 7.5 frames later
			light.begin({id = "light_slash", windup_s = 0.6, active_s = 0.15, recover_s = 0.5, dir = "right", heavy = false})
		for e: EncounterActor in [light, heavy]:
			var was := e.fsm.state
			e.encounter_tick(1.0 / 30.0)
			if was != e.fsm.state:
				beats.append("%d:%s>%d" % [f, "light" if e == light else "heavy", e.fsm.state])
		await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
		if f == 0:
			var cam := root.get_camera_3d()
			var top := cam.unproject_position(Vector3(c.x, gy + 3.0, c.z))
			var bot := cam.unproject_position(Vector3(c.x, gy - 0.2, c.z))
			var k := Vector2(shots[0].get_size()) / root.get_visible_rect().size
			centres.append(Vector2((top.x + bot.x) * 0.5, (top.y + bot.y) * 0.5) * k)
			centres.append(Vector2(0, absf(bot.y - top.y) * k.y))
	_note("enemy_windups states: %s" % " ".join(beats))
	_save_sheet("enemy_windups", shots, centres, true)
	_lv.get("player_ctrl").set("camera_override", false)
	light.queue_free()
	heavy.queue_free()
var _cam_side := 1.0           # 1: the camera on her left (the mounting side); -1 her right


## Before a strip: the side-on camera goes on her left unless something (a wall, a passer-by) stands between.
func _pick_cam_side(hb: Node3D) -> void:
	var space := hb.get_world_3d().direct_space_state
	var c := hb.global_position + Vector3(0, 1.5, 0)
	var f := (hb.call("forward") as Vector3)
	var side := Vector3(f.z, 0.0, -f.x)
	var blocked := func(s: float) -> bool:
		var q := PhysicsRayQueryParameters3D.create(c + side * s * 1.4, c + side * s * 6.8 + Vector3(0, 0.2, 0))
		q.collide_with_areas = false
		return not space.intersect_ray(q).is_empty()
	_cam_side = 1.0 if not blocked.call(1.0) or blocked.call(-1.0) else -1.0


func _ride_drive(f: int, what: String) -> void:
	if f == 3:
		_note("ride: %s -> %s" % [what, str(_mounts.call(what, 0))])


## Rides on for `secs` (not captured) at the asked gait.
func _ride_go(a: Node3D, hb: Node3D, sprint: bool, collect: bool, secs: float, cam_fn: Callable) -> void:
	a.call("command", &"move", {"dir": hb.call("forward"), "sprint": sprint})
	a.call("command", &"crouch", {"on": collect})
	for i in int(secs * 30.0):
		a.call("command", &"move", {"dir": hb.call("forward"), "sprint": sprint})
		cam_fn.call()
		await process_frame
	_note("ride: gait %s %.2f m/s" % [str(hb.get("gait")), float(hb.get("speed"))])


## One riding strip: the camera keeps its place beside her every frame, `drive` is called per frame.
func _ride_strip(name: String, n: int, cam_fn: Callable, drive: Callable) -> void:
	var a := _actor()
	var shots: Array[Image] = []
	var centres: Array[Vector2] = []
	var beats: Array[String] = []
	var beat_frame := [0]
	var on_beat := func(kind: StringName, _info: Dictionary) -> void: beats.append("%d:%s" % [beat_frame[0], kind])
	if a.has_signal(&"anim_event"):
		a.connect(&"anim_event", on_beat)
	var carrier: Variant = a.get("carrier")
	if carrier != null and _view == &"tp" and name != "ride_dismount":
		_pick_cam_side(carrier as Node3D)
	for f in n:
		beat_frame[0] = f
		if drive.is_valid():
			drive.call(f)
		if (a.get("carrier") != null) and not name in ["ride_mount", "ride_dismount"]:
			var hb: Node3D = a.get("carrier")
			a.call("command", &"move", {"dir": a.get("move_dir") if (a.get("move_dir") as Vector3).length() < 0.01 else hb.call("forward"), "sprint": a.get("sprint")})
		if cam_fn.is_valid():
			cam_fn.call()
		await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
		if f == 0:
			var feet := world_feet(a.global_position)
			var cam := root.get_camera_3d()
			var top := cam.unproject_position(feet + Vector3(0, 3.1, 0))
			var bot := cam.unproject_position(feet + Vector3(0, -0.3, 0))
			var k := Vector2(shots[0].get_size()) / root.get_visible_rect().size
			centres.append(Vector2((top.x + bot.x) * 0.5, (top.y + bot.y) * 0.5) * k)
			centres.append(Vector2(0, absf(bot.y - top.y) * k.y))
	if a.has_signal(&"anim_event") and a.is_connected(&"anim_event", on_beat):
		a.disconnect(&"anim_event", on_beat)
	_note("%s beats: %s" % [name, " ".join(beats)])
	_save_sheet(name, shots, centres, _view == &"tp")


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
