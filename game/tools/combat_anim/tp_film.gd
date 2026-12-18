extends SceneTree
## Third person in motion, from the real valley, through the game's own camera behind the hero: one picture per game
## frame, so the pictures are the time that passes (after the weapons lane's tools/visual_audit/fp_film.gd).
## Per kit: walk in, draw, the three blows a click gives (the kit's simple chain), one held heavy, guard, a roll.
## Needs a window; run it at the film's own rate:
##   godot --path game --fixed-fps 30 --script res://tools/combat_anim/tp_film.gd -- out=<dir> [only=sword,spear,...] [wall=1]
## Writes <dir>/<kit>/<NNN>_<part>.jpg; make the film with
##   ffmpeg -framerate 30 -pattern_type glob -i '<dir>/<kit>/*.jpg' -c:v libx264 -pix_fmt yuv420p <kit>.mp4
## wall=1 adds a lunge at a wall for each kit (parts wall_*): the drawn body must stop short of it (VoxelRig.step_room).

const SPOT := Vector2(13.5, -0.6)
const RES := Vector2i(1920, 1080)
const KITS := {
	"sword": ["arming_sword", "heater_shield"], "longsword": ["bastard_longsword", ""], "spear": ["ash_spear", ""],
	"axe": ["great_dane_axe", ""], "bow": ["recurve_bow", ""], "staff": ["spell_staff", ""], "dagger": ["rondel_dagger", ""],
	"kite": ["arming_sword", "kite_shield"], "buckler": ["arming_sword", "buckler"], "onehand": ["arming_sword", ""],
	"hammer": ["lucerne_warhammer", ""], "halberd": ["halberd", ""],
}

var _out := "user://tp_film"
var _only: PackedStringArray = ["sword", "longsword", "spear", "axe", "bow", "staff", "dagger"]
var _wall := false
var _lv: Node
var _n := 0
var _dir := ""
var _log: PackedStringArray = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a == "wall=1":
			_wall = true
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _film(part: String, n: int) -> void:
	for i in n:
		await process_frame
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if im.get_width() != RES.x:
			im.resize(RES.x, RES.y, Image.INTERPOLATE_LANCZOS)
		im.save_jpg("%s/%03d_%s.jpg" % [_dir, _n, part], 0.9)
		_n += 1


## One blow, filmed from the press until the fighter is idle again (and `tail` frames more).
func _blow(a: RigActor, part: String, dir: StringName, heavy: bool, tail: int) -> void:
	a.vitals.stamina = a.vitals.max_stamina
	var from := _n
	a.command(&"attack_press", {"dir": dir})
	var held := 0
	for i in 150:
		await _film(part, 1)
		held += 1
		if held == (24 if heavy else 2):
			a.command(&"attack_release", {})
		if i > 6 and not a.fsm.is_attack():
			break
	_log.append("%s %s: frames %d..%d" % [part, dir, from, _n - 1])
	await _film(part, tail)


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("tp_film: needs a real window")
		quit(2)
		return
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _wait(150)
	var pc: PlayerController = _lv.get("player_ctrl")
	pc.input_enabled = false
	_lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	_lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var world: Variant = _lv.get("world")
	var a: RigActor = _lv.get("player_actor")
	for kit: String in _only:
		if not KITS.has(kit):
			continue
		_dir = "%s/%s" % [_out, kit]
		DirAccess.make_dir_recursive_absolute(_dir)
		_n = 0
		_log.clear()
		world.call("teleport_player", a, Vector3(SPOT.x, float(world.call("ground_y_at", SPOT.x, SPOT.y)) + 0.4, SPOT.y))
		_lv.call("action_equip_weapon_in_slot", 2, KITS[kit][0], "steel", KITS[kit][1])
		_lv.call("action_select_weapon_slot", 1)
		pc.set_view(&"tp")
		pc.cam_yaw = -PI * 0.5
		pc.cam_pitch = -0.12
		await _wait(60)
		# Walk in with the other weapon put away, then draw this one.
		pc.input_enabled = true
		Input.action_press(&"move_forward")
		await _film("walk", 36)
		Input.action_release(&"move_forward")
		pc.input_enabled = false
		_lv.call("action_select_weapon_slot", 2)
		await _film("draw", 30)
		if kit == "bow":
			for shot in 2:
				a.vitals.stamina = a.vitals.max_stamina
				a.fsm.begin_attack(&"right", true)
				await _film("bowdraw", 45)
				a.fsm.release_attack()
				await _film("loose", 30)
		else:
			# The spear thrusts first (movesets.json "polearm"; the weapons lane wires the same chain into play).
			var fam: StringName = &"polearm" if KITS[kit][0] == "ash_spear" else a.family
			var chain: Array = CombatData.simple_chain(fam)
			for i in 3:
				await _blow(a, "light%d" % (i + 1), chain[i % chain.size()], false, 4)
			await _film("ready", 8)
			await _blow(a, "heavy", CombatData.simple_heavy(fam), true, 10)
		a.command(&"block", {"on": true})
		await _film("guard", 30)
		a.command(&"block", {"on": false})
		await _film("ready", 10)
		a.vitals.stamina = a.vitals.max_stamina
		a.dodge(a.global_transform.basis.z)
		await _film("roll", 36)
		if _wall:
			await _wall_lunge(pc, a, kit)
		print("TP_FILM %s: %d frames; %s" % [kit, _n, "; ".join(_log)])
	quit()


## A lunge at a wall: a box is stood 0.75 m before the hero's chest and the kit's heavy is thrown at it.
func _wall_lunge(_pc: PlayerController, a: RigActor, _kit: String) -> void:
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 0.3)
	shape.shape = box
	wall.add_child(shape)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mesh.mesh = bm
	wall.add_child(mesh)
	_lv.add_child(wall)
	var fwd := a.global_transform.basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	wall.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), a.global_position + fwd * 0.9 + Vector3(0, 1.0, 0))
	await _film("wall_ready", 10)
	await _blow(a, "wall_light", CombatData.simple_chain(a.family)[0], false, 4)
	await _blow(a, "wall_heavy", CombatData.simple_heavy(a.family), true, 6)
	wall.queue_free()
	await _wait(2)
