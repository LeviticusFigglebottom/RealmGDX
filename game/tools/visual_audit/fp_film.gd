extends SceneTree
## First person in motion, from the real valley: one picture per game frame, so the pictures ARE the time that passes.
## Needs a window; run it at the film's own rate:
##   godot --path game --fixed-fps 30 --script res://tools/visual_audit/fp_film.gd -- out=<dir> [only=sword,axe,bow,...]
## Writes <dir>/<kit>/<NNN>_<part>.jpg (parts: rest, walk, sprint, right, left, overhead, heavy, guard / draw, loose).
## An uncounted frame between two parts is never dropped: the parts follow on from each other as in play.

const SPOT := Vector2(13.5, -0.6)
const RES := Vector2i(1280, 720)
const KITS := {
	"sword": ["arming_sword", "heater_shield"], "axe": ["great_dane_axe", ""], "bow": ["recurve_bow", ""],
	"kite": ["arming_sword", "kite_shield"], "buckler": ["arming_sword", "buckler"], "onehand": ["arming_sword", ""],
	"dagger": ["rondel_dagger", ""], "hammer": ["lucerne_warhammer", ""], "halberd": ["halberd", ""],
	"bastard": ["bastard_longsword", ""], "spear": ["ash_spear", ""], "staff": ["spell_staff", ""],
}

var _out := "user://fp_film"
var _only: PackedStringArray = ["sword", "axe", "bow"]
var _lv: Node
var _n := 0
var _dir := ""
var _view := &"fp"                  # view=tp films the same from behind the hero
var _chain := false                 # the blows a simple click gives: the first of the chain, then the held heavy
var _extras := false                # also: changing weapons both ways, and the weapon distance setting at its far end
var _hold := 50                     # hold=<frames> the bow is drawn and held
var _tired := false                 # tired=1: out of wind while he holds it
var _shots := true                  # false hides what the player has shot, to tell it from the weapon in his hand


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a == "shots=0":
			_shots = false
		elif a == "view=tp":
			_view = &"tp"
		elif a.begins_with("hold="):
			_hold = int(a.substr(5))
		elif a == "tired=1":
			_tired = true
		elif a == "chain=1":
			_chain = true
		elif a == "extras=1":
			_extras = true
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


func _main() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _wait(150)
	var pc: PlayerController = _lv.get("player_ctrl")
	pc.input_enabled = false
	(_lv.get("player_projectiles_root") as Node3D).visible = _shots
	_lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	_lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var world: Variant = _lv.get("world")
	var a: RigActor = _lv.get("player_actor")
	for kit: String in _only:
		_dir = "%s/%s" % [_out, kit]
		DirAccess.make_dir_recursive_absolute(_dir)
		_n = 0
		world.call("teleport_player", a, Vector3(SPOT.x, float(world.call("ground_y_at", SPOT.x, SPOT.y)) + 0.4, SPOT.y))
		_lv.call("action_equip_weapon_in_slot", 2, KITS[kit][0], "steel", KITS[kit][1])
		_lv.call("action_select_weapon_slot", 2)
		pc.set_view(_view)
		pc.cam_yaw = -PI * 0.5
		pc.cam_pitch = -0.04
		await _wait(60)
		_lv.call("action_select_weapon_slot", 1)
		await _wait(20)
		_lv.call("action_select_weapon_slot", 2)
		await _film("out", 24)
		pc.input_enabled = true
		Input.action_press(&"move_forward")
		await _film("walk", 45)
		Input.action_press(&"sprint")
		await _film("sprint", 40)
		Input.action_release(&"sprint")
		Input.action_release(&"move_forward")
		pc.input_enabled = false
		await _film("rest", 15)
		if kit == "bow":
			a.fsm.begin_attack(&"right", true)
			for i in _hold:
				if _tired:
					a.vitals.stamina = a.vitals.max_stamina * 0.12
				await _film("draw", 1)
			a.fsm.release_attack()
			await _film("loose", 40)
		else:
			var cuts: Array = [[&"right", false], [&"left", false], [&"overhead", false], [&"overhead", true]]
			if _chain:
				var fam: StringName = a.call("_chain_family")
				cuts = [[CombatData.simple_chain(fam)[0], false], [CombatData.simple_heavy(fam), true]]
			for cut: Array in cuts:
				a.vitals.stamina = a.vitals.max_stamina
				a.fsm.begin_attack(cut[0], false, cut[1])
				var part := ("heavy" if cut[1] else String(cut[0])) if not _chain else ("h_" if cut[1] else "c_") + String(cut[0])
				for i in 90:
					await _film(part, 1)
					if not a.fsm.is_attack():
						break
				await _film(part, 10)
			a.fsm.set_block(true)
			await _film("guard", 30)
			pc.vm._on_anim_event(&"block_impact", {"result": &"blocked", "heavy": true})
			await _film("blocked", 20)
			a.fsm.set_block(false)
			await _film("rest", 15)
		if _extras:
			await _film_extras(pc, a, kit)
		print("film %s: %d frames" % [kit, _n])
	quit()


## Changing weapons (the one in hand is put away, the next is drawn), then the setting camera.fp_weapon_distance: the
## settings window with its row, and the same hold and cut with the hands set back as far as the setting goes.
func _film_extras(pc: PlayerController, a: RigActor, kit: String) -> void:
	var other := "great_dane_axe" if KITS[kit][0] != "great_dane_axe" else "arming_sword"
	_lv.call("action_equip_weapon_in_slot", 1, other, "steel", "")
	await _wait(5)
	_lv.call("action_select_weapon_slot", 1)
	await _film("change", 30)
	_lv.call("action_select_weapon_slot", 2)
	await _film("change", 30)
	var key := "camera.fp_weapon_distance"
	var sw: Control = (load("res://ui/settings_window.gd") as GDScript).new()
	root.add_child(sw)
	sw.call("setup", _lv.get("prefs_store"), int(_lv.get("local_slot")), {"scene": _lv, "persist": false})
	sw.call("open", "display")
	await _wait(3)
	var row: Dictionary = (sw.get("_rows") as Dictionary).get(key, {})
	for v: Variant in row.values():
		if v is Control and (v as Control).focus_mode != Control.FOCUS_NONE:
			(v as Control).grab_focus()
	await _film("setting", 2)
	sw.call("_write", key, 1.0)
	sw.call("_refresh_row", key)
	sw.call("_after_change", key, 1.0)
	await _film("setting", 2)
	sw.call("close")
	sw.queue_free()
	await _film("far", 12)
	a.vitals.stamina = a.vitals.max_stamina
	a.fsm.begin_attack(&"right", false, false)
	for i in 90:
		await _film("far", 1)
		if not a.fsm.is_attack():
			break
	a.fsm.set_block(true)
	await _film("far", 20)
	a.fsm.set_block(false)
	pc.vm.set_distance(0.0)
	(_lv.get("prefs_store") as ClientPrefsStore).set_pref(int(_lv.get("local_slot")), key, 0.0)
	await _wait(10)
