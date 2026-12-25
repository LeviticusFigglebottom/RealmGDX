extends SceneTree
## P3 combat-feel round six: the strike window of the two-handed weapons (headless, the real Living Valley, real presses).
## Their active frames are longer than the others', so this proves the longer window gives nothing away:
##   SW-01  one swing lands at most once on one foe, whatever the weapon, the cut, the view and the bearing
##   SW-02  nothing lands from outside the weapon's own cone: never on a foe behind him
##   SW-03  third person: whenever it lands, the steel passed within MeleeContact.MISS_M of the body
##   SW-04  straight ahead it always lands
##   SW-05  a thrust lands from farther off than a cut of the same sword (thrust_reach_m beside reach_m)
##   godot --headless --fixed-fps 60 --path game --script res://combat/feel/tests/test_strike_window.gd

const ARCHS: Array[String] = ["great_dane_axe", "lucerne_warhammer", "bastard_longsword"]
const BEARINGS: Array[int] = [0, 30, 60, 70, 80, 95, 120, 180, -30, -60, -70, -80, -95, -120]

var _passed := 0
var _failed := 0
var _lv: LivingValley = null
var _hits: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, title: String, detail: Variant = "") -> void:
	if ok:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, str(detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s -- %s" % [id, title, str(detail)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame


func _stand(p: Vector3, face_to: Vector3) -> void:
	var y := float(_lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	_lv.world.teleport_player(_lv.player_actor, Vector3(p.x, y, p.z))
	_lv.player_actor.velocity = Vector3.ZERO
	_look(face_to)


func _look(face_to: Vector3) -> void:
	var p := _lv.player_actor.global_position
	_lv.player_actor.face_yaw = atan2(face_to.x - p.x, face_to.z - p.z)


## A script error would leave the script without quit(): the wall clock ends it.
func _process(_d: float) -> bool:
	if Time.get_ticks_msec() > 900000:
		printerr("test_strike_window: wall clock limit")
		quit(3)
	return false


func _swing(bearing_deg: float, post: Vector3, heavy: bool, dir: StringName = &"auto") -> void:
	var a := _lv.player_actor
	_hits.clear()
	_lv.last_melee_swing = {}
	var yaw := atan2(post.x - a.global_position.x, post.z - a.global_position.z) + deg_to_rad(bearing_deg)
	a.face_yaw = yaw
	_lv.player_ctrl.cam_yaw = yaw + PI      # unlocked, he strikes the way the player looks, in both views
	for i in 90:                       # the body is slower than the aim: press once he stands that way
		a.command(&"look", {"yaw": yaw})
		await physics_frame
		if i > 10 and absf(angle_difference(a.rotation.y, yaw)) < 0.03:
			break
	a.command(&"attack_press", {"dir": dir})
	if not heavy:
		a.command(&"attack_release", {})
	for i in 170:
		if heavy and i == 20:
			a.command(&"attack_release", {})
		a.command(&"look", {"yaw": yaw})
		await physics_frame
		a.vitals.reset()
		if i > 24 and a.fsm.state == ActionFSM.State.IDLE:
			break


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("test_strike_window_%d" % Time.get_ticks_msec())
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	_lv.valley_seed = 11
	_lv.autosave_root = tmp.path_join("saves")
	_lv.prefs_dir = tmp.path_join("prefs")
	_lv.enable_autosave = false
	root.add_child(_lv)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and (_lv.player_actor == null or _lv.combat_encounters == null or not _lv._ready_done):
		await process_frame
	await _physics(30)
	_lv.player_ctrl.input_enabled = false
	_lv.combat_encounters.combat_hit.connect(func(h: Dictionary) -> void: _hits.append(String(h.target_id)))
	var post: Vector3 = _lv.combat_encounters.get_target_status("dummy_timber")["pos"]
	for arg: String in OS.get_cmdline_user_args():      # active=8,9: the same table with other active frames, to compare
		if arg.begins_with("active="):
			var fam: Dictionary = (CombatProfiles.doc()["families"] as Dictionary)["two_hand_heavy"]
			for v: String in ["tp", "fp"]:
				fam[v]["light"]["a"] = int(arg.substr(7).get_slice(",", 0))
				fam[v]["heavy"]["a"] = int(arg.substr(7).get_slice(",", 1))
			CombatProfiles._cache.clear()
	var twice: Array = []
	var wide: Array = []
	var far: Array = []
	var missed_ahead: Array = []
	var widest := {}
	for arch: String in ARCHS:
		_lv.action_equip_weapon_in_slot(1, arch, "steel", "")
		_lv.action_select_weapon_slot(1)
		await _physics(30)
		for view: StringName in [&"tp", &"fp"]:
			_lv.player_ctrl.set_view(view)
			await _physics(10)
			var half := float(CombatProfiles.resolve(arch, String(view)).get("arc_deg", 150.0)) * 0.5
			for heavy: bool in [false, true]:
				var key := "%s %s %s" % [arch, view, "heavy" if heavy else "light"]
				for deg: int in BEARINGS:
					_stand(post + Vector3(0.0, 0.0, 1.5), post)
					await _swing(float(deg), post, heavy)
					var n := _hits.count("dummy_timber")
					if n > 1:
						twice.append("%s at %d: %d" % [key, deg, n])
					if n > 0:
						widest[key] = maxi(int(widest.get(key, 0)), absi(deg))
						if absf(deg) > half + 5.0:
							wide.append("%s at %d" % [key, deg])
						var gap := float(_lv.last_melee_swing.get("contact_gap_m", INF))
						if view == &"tp" and gap > MeleeContact.MISS_M:
							far.append("%s at %d: %.2f m" % [key, deg, gap])
					elif deg == 0:
						var a := _lv.player_actor
						missed_ahead.append({"swing": key, "last": _lv.last_melee_swing, "state": a.fsm.state, "swing_id": a.fsm.swing_id,
							"face_off": snappedf(angle_difference(a.rotation.y, atan2(post.x - a.global_position.x, post.z - a.global_position.z)), 0.01),
							"dist": snappedf(Vector2(post.x - a.global_position.x, post.z - a.global_position.z).length(), 0.01),
							"blade": a.weapon_segment(), "hero": a.global_position})
	_gate("SW-01", twice.is_empty(), "one swing lands at most once on one foe", twice)
	_gate("SW-02", wide.is_empty(), "nothing lands from outside the weapon's cone; widest bearing that landed (degrees)", wide if not wide.is_empty() else widest)
	_gate("SW-03", far.is_empty(), "third person: the steel passed the body whenever it landed", far)
	_gate("SW-04", missed_ahead.is_empty(), "straight ahead it always lands", missed_ahead)
	_lv.player_ctrl.set_view(&"tp")
	_lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "")
	_lv.action_select_weapon_slot(1)
	await _physics(30)
	var farthest := {&"right": 0.0, &"thrust": 0.0}
	var used := {}
	for dir: StringName in farthest:
		for i in 14:
			var d := 1.5 + 0.1 * i
			_stand(post + Vector3(0.0, 0.0, d), post)
			await _swing(0.0, post, false, dir)
			used[dir] = _lv.last_melee_swing.get("reach_m", 0.0)
			if _hits.has("dummy_timber"):
				farthest[dir] = d
	_gate("SW-05", float(farthest[&"thrust"]) > float(farthest[&"right"]) + 0.05 and float(farthest[&"right"]) > 1.5,
		"a thrust lands from farther off than a cut", {"farthest_m": farthest, "reach_m": used})
	# SW-06 (round seven): the staff is also a stick. A light attack with a foe inside its thrust is a blow with the
	# wood (no Will spent, the bolt's damage scaled down); from across the yard it is the bolt; with the Will gone
	# every attack is a blow, and the spell HUD's word says so.
	_lv.action_equip_weapon_in_slot(4, "spell_staff", "masterwork_gilt", "")
	_lv.action_select_weapon_slot(4)
	await _physics(30)
	var sp := _lv._valley_spells()
	var will := sp.will_of(_lv.player_actor.actor_id)
	will.cur = float(will.max)
	_stand(post + Vector3(0.0, 0.0, 1.5), post)
	var near_word := _lv.staff_blow_wanted(false)
	await _swing(0.0, post, false)
	var st_near := {"hit": _hits.has("dummy_timber"), "will_spent": float(will.max) - float(will.cur), "swing": _lv.last_melee_swing.get("archetype", "")}
	will.cur = float(will.max)
	_stand(post + Vector3(0.0, 0.0, 7.0), post)
	var far_word := _lv.staff_blow_wanted(false)
	await _swing(0.0, post, false)
	var st_far := {"will_spent": float(will.max) - float(will.cur), "swing": _lv.last_melee_swing.get("archetype", "")}
	will.cur = -0.5 * float(will.max)
	var dry_word := _lv.staff_blow_wanted(false) and _lv.staff_blow_wanted(true)
	await _swing(0.0, post, false)
	var st_dry := {"will_spent": -0.5 * float(will.max) - float(will.cur), "swing": _lv.last_melee_swing.get("archetype", "")}
	var word := ""
	if _lv.spell_hud != null and is_instance_valid(_lv.spell_hud):
		_lv.spell_hud._process(0.0)
		word = _lv.spell_hud._words[0].text
	will.cur = float(will.max)
	_gate("SW-06", bool(st_near.hit) and float(st_near.will_spent) < 0.01 and String(st_near.swing) == "spell_staff" and near_word
			and float(st_far.will_spent) > 0.5 and String(st_far.swing) == "" and not far_word
			and absf(float(st_dry.will_spent)) < 0.01 and String(st_dry.swing) == "spell_staff" and dry_word and word == UiPanelModel.shared_strings().tr_key(ValleySpellHud.BLOW_WORD),
		"the staff strikes at arm's length or with the Will gone, casts with room, and the HUD says which",
		{"near": st_near, "far": st_far, "dry": st_dry, "hud_word": word})
	print("STRIKE WINDOW: %d passed, %d failed" % [_passed, _failed])
	_lv.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)
