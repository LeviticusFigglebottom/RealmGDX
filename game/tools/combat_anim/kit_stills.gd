extends SceneTree
## The kit sheets the lead judges: every weapon kit against a man two metres ahead, in the real valley.
## Third person through the game's own LOCK-ON camera, and at the same tick a second lens that stands before him and to
## his left (a quarter view, what the foe sees); first person through the player's own view. Only the chosen moments are saved, so all twelve
## kits fit in one short window run:
##   godot --path game --fixed-fps 60 --script res://tools/combat_anim/kit_stills.gd -- out=<dir> [only=sword,spear] [view=tp|fp] [blows=right,left,overhead,thrust] [heavies=1] [full=1] [strip=axe:right] [more=<kits>]
## Writes <dir>/<kit>_<tp|qv|fp>_<moment>.jpg; tools/combat_anim/kit_stills_sheet.py lays them out.

const SPOT := Vector2(13.5, -0.6)
const FOE_M := 2.0
const RES := Vector2i(1920, 1080)
const QRES := Vector2i(900, 1080)
const KITS := {
	"sword": ["arming_sword", "heater_shield"], "kite": ["arming_sword", "kite_shield"], "buckler": ["arming_sword", "buckler"],
	"onehand": ["arming_sword", ""], "falchion": ["falchion", ""], "mace": ["flanged_mace", ""], "battleaxe": ["battle_axe", ""],
	"dagger": ["rondel_dagger", ""], "longsword": ["bastard_longsword", ""], "axe": ["great_dane_axe", ""], "hammer": ["lucerne_warhammer", ""],
	"halberd": ["halberd", ""], "spear": ["ash_spear", ""], "staff": ["spell_staff", ""], "bow": ["recurve_bow", ""],
	"bowkite": ["recurve_bow", "kite_shield"], "fists": ["", ""],
	"greatsword": ["wpn.blade.great", ""], "rapier": ["wpn.blade.thin", ""], "chopper": ["wpn.blade.chopper", ""], "knife": ["wpn.short.knife", ""],
	"sickle": ["wpn.short.sickle", ""], "hatchet": ["wpn.heavy.hatchet", ""], "warpick": ["wpn.heavy.war_pick", ""], "woodaxe": ["wpn.heavy.woodaxe", ""],
	"club": ["wpn.blunt.club", ""], "flail": ["wpn.blunt.flail", ""], "warhammer": ["wpn.blunt.warhammer", ""], "maul": ["wpn.blunt.maul", ""],
	"boarspear": ["wpn.polearm.boar_spear", ""], "glaive": ["wpn.polearm.glaive", ""], "pitchfork": ["wpn.polearm.pitchfork", ""], "billhook": ["wpn.polearm.billhook", ""],
	"crossbow": ["wpn.ranged.crossbow", ""], "sling": ["wpn.ranged.sling", ""], "javelin": ["wpn.thrown.javelin", ""], "flask": ["wpn.thrown.flask", ""],
	"throwaxe": ["wpn.thrown.axe", ""], "throwknife": ["wpn.thrown.knife", ""], "round": ["arming_sword", "shd.round"], "lid": ["arming_sword", "shd.barrel_lid"],
	"door": ["arming_sword", "shd.door"],
}

var _out := "user://kit_stills"
var _only: PackedStringArray = ["sword", "kite", "buckler", "onehand", "dagger", "longsword", "axe", "hammer", "halberd", "spear", "staff", "bow"]
var _views: PackedStringArray = ["tp", "fp"]
var _blows: PackedStringArray = []       # empty: the kit's own simple chain and its heavy
var _more: PackedStringArray = []
var _strip := ""                         # strip=<kit>:<dir>: that heavy blow in eight pictures evenly through its clip, third person
var _heavies := false                    # heavies=1: every blow of `blows` light and heavy
var _full := false                       # full=1: also the coil, the follow-through and the way home of every blow
var _open := false                       # open=1: also a man before him with no lock
var _guards := false                     # guards=1: only the four side guards of combat.style = directional, with the HUD's mark
var _lv: Node
var _pc: PlayerController
var _a: RigActor
var _foe: RigActor
var _qv: SubViewport
var _qcam: Camera3D
var _kit := ""


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("view="):
			_views = a.substr(5).split(",")
		elif a.begins_with("blows="):
			_blows = a.substr(6).split(",")
		elif a.begins_with("more="):
			_more = a.substr(5).split(",")
		elif a.begins_with("strip="):
			_strip = a.substr(6)
		elif a == "heavies=1":
			_heavies = true
		elif a == "full=1":
			_full = true
		elif a == "open=1":
			_open = true
		elif a == "guards=1":
			_guards = true
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _save(im: Image, name: String, res: Vector2i) -> void:
	im.convert(Image.FORMAT_RGB8)
	if im.get_size() != res:
		im.resize(res.x, res.y, Image.INTERPOLATE_LANCZOS)
	im.save_jpg("%s/%s_%s.jpg" % [_out, _kit, name], 0.9)


func _shot(view: String, moment: String) -> void:
	if view == "tp":
		# The foe's side: before him, to his left, at chest height.
		var f := _a.global_basis.z
		var side := _a.global_basis.x
		var mid := _a.global_position + Vector3(0, 1.0, 0) + f * 0.3
		_qcam.look_at_from_position(mid + f * 2.9 + side * 1.9 + Vector3(0, 0.35, 0), mid)
		_foe.visible = true
		_qv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_save(root.get_texture().get_image(), "%s_%s" % [view, moment], RES)
	if view == "tp":
		_save(_qv.get_texture().get_image(), "qv_" + moment, QRES)


## What he threw is replaced (the kit lends him one).
func _rearm() -> void:
	if String(KITS[_kit][0]).begins_with("wpn.thrown.") and (_a.weapon == null or not is_instance_valid(_a.weapon)):
		_lv.call("action_equip_weapon_in_slot", 2, KITS[_kit][0], "steel", "")
		_lv.call("action_select_weapon_slot", 2)
		await _wait(40)


## One blow, saved at the end of its wind-up, at the middle of its live frames, at their end and on the way home.
func _blow(view: String, dir: StringName, heavy: bool) -> void:
	await _rearm()
	_a.vitals.stamina = _a.vitals.max_stamina
	_foe.vitals.hp = _foe.vitals.max_hp
	_a.fsm.begin_attack(dir, false, heavy)
	if dir == &"overhead" and Throwing.model(_a.weapon) != "":
		_a.throwing = _a.fsm.swing_id           # it is thrown, and flies
	var tag := ("h_" if heavy else "l_") + String(dir)
	var done := {}
	for i in 260:
		await process_frame
		if not _a.fsm.is_attack():
			break
		var c := _a.style.clip(_a.fsm.clip)
		var t := _a.fsm.clip_t
		var a0 := float(c.active[0])
		var a1 := float(c.active[1])
		var len := float(c.length)
		var want := ""
		if t >= a0 * 0.5 and t < a0 * 0.9 and _full:
			want = "0coil"
		elif t >= a0 * 0.9 and t < a0:
			want = "1wind"
		elif t >= lerpf(a0, a1, 0.45) and t < a1 * 0.98:
			want = "2hit"
		elif t >= a1 and t < lerpf(a1, len, 0.3) and _full:
			want = "3end"
		elif t >= lerpf(a1, len, 0.55) and _full:
			want = "4home"
		if want != "" and not done.has(want):
			done[want] = true
			await _shot(view, "%s_%s" % [tag, want])
	await _wait(20)


func _eight(view: String, dir: StringName) -> void:
	_a.vitals.stamina = _a.vitals.max_stamina
	_foe.vitals.hp = _foe.vitals.max_hp
	_a.fsm.begin_attack(dir, false, true)
	var n := 0
	for i in 260:
		await process_frame
		if not _a.fsm.is_attack():
			break
		var len := float(_a.style.clip(_a.fsm.clip).length)
		if n < 8 and _a.fsm.clip_t >= len * (float(n) + 0.6) / 8.0:
			print("KIT strip %d: %s, clip %.2f of %.2f s, %.2f s since the blow began" % [n, ActionFSM.State.keys()[_a.fsm.state], _a.fsm.clip_t, len, i / 60.0])
			await _shot(view, "strip_%d" % n)
			n += 1
	await _wait(20)


func _side_guards(view: String) -> void:
	_pc.combat.style = &"directional"
	_a.command(&"prefs", {"style": &"directional"})
	for side: StringName in [&"left", &"right", &"overhead", &"thrust"]:
		_a.command(&"block", {"on": true, "dir": side})
		# The foe winds up the blow this guard meets.
		_foe.fsm.begin_attack(CombatRules.guard_side(side), true, false)
		await _wait(26)
		await _shot(view, "guard_" + String(side))
		_foe.fsm.release_attack()
		await _wait(4)
	_a.command(&"block", {"on": false, "dir": &""})
	_pc.combat.style = &"simple"
	_a.command(&"prefs", {"style": &"simple"})
	if _pc.is_locked():
		_pc.press_lock_on()
	await _wait(30)


## The cast key per spell: at the ground an arm's length before him (the touch) and at a wall far off (the bolt).
func _casts(view: String) -> void:
	_foe.global_position += Vector3(0, 0, 6.0)
	for spell in 3:
		_lv.call("action_select_spell", spell)
		for far: bool in [false, true]:
			_pc.cam_yaw = -PI * 0.5
			_pc.cam_pitch = (-0.04 if far else -0.88) if view == "fp" else (-0.12 if far else -0.85)
			await _wait(40)
			var touch: bool = _lv.call("spell_touch_wanted")
			_lv.call("action_press_cast")
			var id := _a.fsm.swing_id
			var cast_at := -1.0
			var tag := "%s_%s" % [["flame", "tide", "storm"][spell], "bolt" if far else "touch"]
			var was := ActionFSM.State.IDLE
			var shown := false
			for i in 120:
				await process_frame
				if _a.fsm.state != was:
					was = _a.fsm.state
					if was == ActionFSM.State.ACTIVE:
						cast_at = _a.fsm.state_t
						await _shot(view, tag + "_1cast")
				if cast_at >= 0.0 and _a.fsm.is_attack() and _a.fsm.state_t >= cast_at + 0.06 and not shown:
					shown = true
					await _shot(view, tag + "_1glow")
				if _a.fsm.state == ActionFSM.State.WINDUP and i == 12:
					await _shot(view, tag + "_0wind")
				if _a.fsm.state == ActionFSM.State.RECOVER and _a.fsm.clip_t > float(_a.style.clip(_a.fsm.clip).length) * 0.72:
					await _shot(view, tag + "_2after")
					break
				if not _a.fsm.is_attack() and i > 5:
					break
			print("KIT staff %s %s: touch wanted %s, swing %d, went live %s" % [view, tag, str(touch), id, str(cast_at >= 0.0)])
			await _wait(50)


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("kit_stills: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _wait(150)
	_pc = _lv.get("player_ctrl")
	_pc.input_enabled = false
	_lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	_lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var world: Variant = _lv.get("world")
	_a = _lv.get("player_actor")
	_qv = SubViewport.new()
	_qv.size = QRES
	_qv.own_world_3d = false
	_qv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_qv.msaa_3d = Viewport.MSAA_2X
	root.add_child(_qv)
	_qcam = Camera3D.new()
	_qcam.fov = 42.0
	_qv.add_child(_qcam)
	_qcam.current = true
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	var at := Vector3(SPOT.x, float(world.call("ground_y_at", SPOT.x, SPOT.y)) + 0.05, SPOT.y)
	var fx := SPOT.x + FOE_M
	var foe_at := Vector3(fx, float(world.call("ground_y_at", fx, SPOT.y)) + 0.05, SPOT.y)
	_foe = RigWorld.spawn_actor(world, foe_at, -PI * 0.5, mat, mat, GearLayers.hero_desc(&"knight"))
	_foe.collision_layer = 0
	var sword := WeaponKit.make_archetype("arming_sword")
	_foe.rig.hold(&"weapon_r", sword)
	_foe.weapon = sword
	_foe.anim.ready = true
	_pc.lock.providers.append(func(_slot: int) -> Array:
		return [{"id": "stills_foe", "point": _foe.global_position + Vector3(0, 1.2, 0), "valid": true, "height": 1.8}])
	for n in _only.size() + _more.size():
		var kit: String = _only[n] if n < _only.size() else _more[n - _only.size()]
		if n == _only.size():                  # more=: these after the others in one start, both views, the kit's own blows
			_views = ["tp", "fp"]
			_blows = []
			_heavies = false
		if not KITS.has(kit):
			continue
		_kit = kit
		if KITS[kit][0] == "":
			# (a sword without a shield first, or the last kit's shield stays on the arm)
			_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "")
			_lv.call("action_select_weapon_slot", 1)
			await _wait(5)
			_lv.call("action_equip_weapon_in_slot", 2, "arming_sword", "steel", "")
			_lv.call("action_select_weapon_slot", 2)
			await _wait(5)
			_lv.call("action_press_quick", _lv.weapon_loadout.active_slot)      # the weapon in hand put away: bare fists
			await _wait(5)
			if _lv.weapon_loadout.is_armed():
				_lv.call("action_press_quick", _lv.weapon_loadout.active_slot)
			print("KIT fists: armed %s" % str(_lv.weapon_loadout.is_armed()))
		else:
			# (the other cell first: arming a cell takes the last lent shield away)
			_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", KITS[kit][1] if kit.begins_with("bow") else "")
			_lv.call("action_select_weapon_slot", 1)
			await _wait(5)
			_lv.call("action_equip_weapon_in_slot", 2, KITS[kit][0], "steel", KITS[kit][1])
		if KITS[kit][0] != "":
			_lv.call("action_select_weapon_slot", 2)
		for view: String in _views:
			world.call("teleport_player", _a, at)
			_foe.global_position = foe_at          # (the blows push him back)
			_foe.velocity = Vector3.ZERO
			_a.face_yaw = PI * 0.5
			_a.rotation.y = PI * 0.5
			_pc.set_view(StringName(view))
			_pc.cam_yaw = -PI * 0.5
			_pc.cam_pitch = -0.12 if view == "tp" else -0.04
			_foe.visible = true
			await _rearm()
			await _wait(50)
			if view == "tp" and _open:
				await _wait(60)
				await _shot(view, "open")             # not locked: the lens over a shoulder by itself
			if view == "tp":
				_pc.press_lock_on()
			await _wait(60)
			await _shot(view, "ready")
			if view == "tp":
				print("KIT %s locked %s, lens %.2f m from the head, foe %.2f m" % [kit, str(_pc.is_locked()),
					_pc.cam.global_position.distance_to((_a.rig.bones[&"head"] as Node3D).global_position), _a.global_position.distance_to(_foe.global_position)])
			if kit.begins_with("bow") or kit in ["crossbow", "sling"]:
				_a.fsm.begin_attack(&"right", true)
				await _wait(80)
				await _shot(view, "drawn")
				_a.fsm.release_attack()
				await _wait(4)
				await _shot(view, "loosed")
				await _wait(50)
				if kit == "crossbow":
					await _wait(20)
					await _shot(view, "wound")
					await _wait(80)
			else:
				_a.fsm.set_block(true)
				await _wait(40)
				await _shot(view, "guard")
				_a.fsm.set_block(false)
				await _wait(30)
				if _guards:
					await _side_guards(view)
					continue
				var fam: StringName = _a.call("_chain_family")
				var blows: Array = Array(CombatData.simple_chain(fam)) if _blows.is_empty() else Array(_blows)
				var seen := {}
				for d: Variant in blows:
					if not seen.has(StringName(d)):
						seen[StringName(d)] = true
						await _blow(view, StringName(d), false)
				if view == "tp" and _strip.get_slice(":", 0) == kit:
					await _eight(view, StringName(_strip.get_slice(":", 1)))
				if _heavies:
					for d: Variant in seen:
						await _blow(view, d, true)
				else:
					await _blow(view, CombatData.simple_heavy(fam), true)
			if _pc.is_locked():
				_pc.press_lock_on()
			await _wait(10)
			if kit == "staff":
				await _casts(view)
			# Out of the fight, seen from behind: how it is carried or slung.
			var rd: CombatReadiness = _pc.readiness
			var linger := rd.linger_s
			rd.linger_s = 0.0
			rd._since = 1e9
			rd._scan_t = 1e9
			rd._foe_near = false
			await _wait(60)
			await _shot(view, "relaxed")
			rd.linger_s = linger
			rd._scan_t = 0.0
		print("KIT %s done" % kit)
	quit()
