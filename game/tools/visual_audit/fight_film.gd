extends "res://tools/visual_audit/blood_film.gd"
## Pictures of one fight in the game's own valley, seven a second, by the hero's own keys, and what was said and shown:
## godot --path game --script res://tools/visual_audit/fight_film.gd -- out=C:/dir scene=winded|quarter|refused|net|flask|brace|tempers|polearm
##        [view=tp|fp] [hour=12]      (needs a window)

var _t := 0.0
var _foe: Dictionary = {}


func _valley() -> void:
	_args.place = "stone"
	_args.kits = ""
	await super()
	_lv.action_equip_weapon_in_slot(1, "ash_spear" if _args.scene == "brace" else "arming_sword", "steel", "")
	_lv.action_select_weapon_slot(1)
	var c := _paved()
	var at := Vector3(c.x, _lv.world.ground_y_at(c.x, c.y), c.y)
	_lv.world.teleport_player(_a, at + Vector3(0.0, 0.3, 3.0))
	await _phys(60)
	await _settled()
	at.y = _lv.world.ground_y_at(at.x, at.z)
	_lv.hud.toast_shown.connect(func(t: String) -> void: print("%.1f TOAST %s" % [_t, t])) if _lv.hud.has_signal(&"toast_shown") else null
	match String(_args.scene):
		"winded":
			_foe = _robber("cutter", at, {"bold": 90, "hot": 60}, "falchion")
			await _film(40.0, _patient)
		"quarter", "refused":
			var gives := {"kind": 60, "greedy": 90} if _args.scene == "quarter" else {"kind": -90, "hot": 90, "greedy": 0}
			_foe = _robber("chief", at, gives, "falchion")
			_robber("other", at + Vector3(1.6, 0.0, -1.0), gives, "arming_sword")
			await _film(16.0, _kneels)
		"net", "flask":
			_foe = _robber("thrower", at + Vector3(0.0, 0.0, -3.5), {"bold": -20}, "falchion")
			_foe["throws"] = {"name": "casting_net" if _args.scene == "net" else "oil_flask", "at": 0.0, "left": 1}
			await _film(14.0, func() -> void: _look(_foe["pos"]))
		"brace":
			await _wolf_comes(at)
		"polearm":                 # a spear he owns on his back, the sword in his hand: does it cover the view?
			_lv.action_equip_weapon_in_slot(2, "ash_spear", "steel", "")
			_a.command(&"sheathe", {})
			await _film(5.0, func() -> void:
				_pc.cam_yaw += 0.004
				_a.command(&"move", {"dir": Vector3(sin(_pc.cam_yaw), 0.0, cos(_pc.cam_yaw)) * -1.0 if _t > 2.0 else Vector3.ZERO}))
		"tempers":
			for row: Array in [["presses", {"bold": 95, "hot": 80}], ["circles", {"honest": -95, "hot": -60}], ["guards", {"bold": -95, "hot": -50}]]:
				_foe = _robber(row[0], at + Vector3(0.0, 0.0, -1.0), row[1], "falchion", "buckler")      # one after another: three circle out of the picture
				_foe["cooldown_t"] = 60.0
				await _phys(150)                      # (his body in full by then)
				print("temper ", row[0], " from picture ", _shot)
				await _film(4.0, func() -> void:
					_foe["cooldown_t"] = 60.0
					_look(_foe["pos"]))
				_lv.combat_encounters._fighters.erase(_foe)
				(_foe["actor"] as Node).queue_free()
				await _phys(5)


func _robber(id: String, at: Vector3, traits: Dictionary, arm: String, shield := "") -> Dictionary:
	at.y = _lv.world.ground_y_at(at.x, at.z)
	var f := _lv.combat_encounters.spawn_battle_fighter({"id": "film:" + id, "display_name": "Robber", "kind": "bandit", "faction": "bandit", "role": &"commoner", "gear_kit": &"outlaw",
		"archetype": arm, "shield_kind": shield, "material_tier": "iron", "hp": 90.0, "poise": 40.0, "attack_damage": 12.0, "attack_poise": 14.0, "move_speed": 3.2, "hostile": true, "mortal": true,
		"side": "b", "pos": at, "person_seed": 77 + id.length(), "brain_id": "bandit_skirmisher", "traits": traits, "patrol_points": [at], "impact_material": "flesh"})
	f["aggro"] = true
	f["state"] = "chase"
	return f


func _film(secs: float, each: Callable) -> void:
	var was := ""
	for i in int(secs * 60.0):
		_t = float(i) / 60.0
		_a.vitals.hp = maxf(_a.vitals.hp, 60.0)
		each.call()
		await physics_frame
		if not _foe.is_empty():
			var now := "%s%s stance %s wind %.0f hp %.0f" % [_foe["state"], " BLOWN" if FoeTemper.blown(_foe) else "", _foe.get("stance", ""), snappedf((_foe["actor"] as RigActor).vitals.stamina, 25.0), _foe["hp"]]
			if now != was:
				was = now
				print("%.1f %s" % [_t, now])
		if i % 8 == 0:
			await _save(String(_args.scene) + "_" + String(_args.view))
		if not _foe.is_empty() and not bool(_foe["alive"]) and _args.scene == "winded":
			await _phys(60)
			return


## He keeps his guard up until the other is out of breath; then he strikes.
var _blown_since := -1.0
var _nearest := 9.0
func _patient() -> void:
	_look(_foe["pos"])
	var gap := _flat_gap()
	if gap < _nearest - 0.05:
		_nearest = gap
		print("%.1f nearest yet %.2f m, state %s" % [_t, gap, _foe["state"]])
	if not FoeTemper.blown(_foe):
		_blown_since = -1.0
	elif _blown_since < 0.0:
		_blown_since = _t
	# a second to see him as he stands
	var open := FoeTemper.blown(_foe) and _t - _blown_since > 1.0 and String(_foe["state"]) in ["chase", "staggered"]
	_a.command(&"block", {"on": not open, "dir": &""})
	if open:
		var way := ((_foe["pos"] as Vector3) - _a.global_position) * Vector3(1, 0, 1)
		_a.command(&"move", {"dir": way.normalized() if gap > 1.5 else Vector3.ZERO})
		if gap < 2.0 and _a.fsm.state == ActionFSM.State.IDLE:
			_a.command(&"attack_press", {"dir": &"right"})
			_a.command(&"attack_release", {})
	else:
		_a.command(&"move", {"dir": Vector3.ZERO})
		_a.vitals.stamina = maxf(_a.vitals.stamina, 60.0)


func _flat_gap() -> float:
	return Vector2(_foe["pos"].x - _a.global_position.x, _foe["pos"].z - _a.global_position.z).length()


func _kneels() -> void:
	_look(_foe["pos"])
	if is_equal_approx(_t, 1.0):
		_a.command(&"yield", {})
	if _t > 9.0 and _a.yielded:
		_a.command(&"yield", {"rise": true})


## A wolf of the deepwood springs at a man with a set spear.
func _wolf_comes(at: Vector3) -> void:
	var enc := _lv.combat_encounters
	var w: Dictionary = {}
	for o: Dictionary in enc._wolves:
		enc._brain_init(o)
		if String(o["role"]) == "runner":
			w = o
	at = (w["pos"] as Vector3) + Vector3(0.0, 0.0, 8.0)
	_lv.world.teleport_player(_a, at + Vector3(0.0, 0.3, 0.0))
	await _settled()
	_foe = {}
	await _film(18.0, func() -> void:
		for o: Dictionary in enc._wolves:                # by day the pack starts on nobody (set_wolves_wary)
			o["aggro"] = true
		_look(w["pos"])
		_a.command(&"block", {"on": true, "dir": &""})
		_a.command(&"move", {"dir": Vector3.ZERO}))
