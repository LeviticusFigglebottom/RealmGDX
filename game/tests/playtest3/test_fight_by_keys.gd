extends SceneTree
## Playtest 3's cures of the fight, by the player's own keys in the rooms he meets them in (the audit of the tests found that no
## suite noticed when these were taken out).
##   K1  the inn: with his wind gone a blow asked for during a blow does not follow it
##   K2  the inn: the lock button with nobody there says so
##   K3  the inn: Q goes to the axe and back; with both hands on the axe the shield of the other place hangs on his back
##   K4  the inn: a blow struck with the button is heard across the room, by backs turned on it too far off to hear a purse go
##   K5  the vault: Q changes the weapon in his hand
##   KQ  planted: a queue that asks nobody lets the blow follow
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/playtest3/test_fight_by_keys.gd

var fails := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(tag: String, good: bool, msg: String) -> void:
	checks += 1
	fails += 0 if good else 1
	print("  %s %s: %s" % ["ok  " if good else "FAIL", tag, msg])


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame


func _key(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	e.strength = 1.0 if down else 0.0
	Input.parse_input_event(e)


func _tap(action: StringName, n := 2) -> void:
	_key(action, true)
	await _frames(n)
	_key(action, false)
	await _frames(2)


func _still(a: RigActor) -> void:
	for i in 240:
		if a.fsm.state == ActionFSM.State.IDLE:
			return
		await _frames(1)


## A blow by the button, and another asked for while it lasts, his wind gone in between: how many came.
func _two_blows(a: RigActor) -> int:
	await _still(a)
	a.vitals.reset()
	var id0 := a.fsm.swing_id
	_key(&"attack", true)
	await _frames(2)
	_key(&"attack", false)
	for i in 60:
		if a.fsm.state == ActionFSM.State.ACTIVE:
			break
		await _frames(1)
	a.vitals.stamina = 0.0
	a.vitals.regen_per_s = 0.0
	await _tap(&"attack")
	await _still(a)
	a.vitals.regen_per_s = float((CombatData.vitals().get("stamina", {}) as Dictionary).get("regen_per_s", 24.0))
	return a.fsm.swing_id - id0


func _give(g: PlayerGear) -> void:
	var ctx := {"seed": 7, "person": 1, "year": 100, "tick": 0, "place": ""}
	var led := g.ledger
	var sw := int(led.add_item(g.slot, GearMaker.make(led.data, "wpn.blade.arming", ctx, {"tier": "iron"})).get("item_id", 0))
	led.add_item(g.slot, GearMaker.make(led.data, "shd.heater", ctx, {"tier": "iron"}), "off_hand")
	var ax := int(led.add_item(g.slot, GearMaker.make(led.data, "wpn.heavy.great_axe", ctx, {"tier": "iron"})).get("item_id", 0))
	g.set_quick(1, {"kind": "item", "item_id": sw})
	g.set_quick(2, {"kind": "item", "item_id": ax})
	g.equip(sw, "main_hand")


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	await _inn()
	await _vault()
	print("FIGHT BY KEYS: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _inn() -> void:
	var inn: Node = (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	inn.auto_local_player = true
	inn.staged_build = false
	root.add_child(inn)
	await _frames(20)
	var pc: PlayerController = inn.pc
	var a := pc.actor
	var g: PlayerGear = inn.player_gear
	_give(g)
	g.sync_loadout(inn.weapon_loadout)
	inn._apply_inn_loadout()
	await _frames(20)
	# K1
	var n := await _two_blows(a)
	var held := a.fsm.can_start_attack
	a.fsm.can_start_attack = Callable()
	var p := await _two_blows(a)
	a.fsm.can_start_attack = held
	_ok("K1", n == 1, "a blow, and one asked for with the wind gone: %d came" % n)
	_ok("KQ", p >= 2, "planted, the queue asks nobody: %d came" % p)
	await _still(a)
	a.vitals.reset()
	# K2
	var bank: Object = inn.sound_bank
	var lone: Array[Callable] = pc.lock.providers.duplicate()
	pc.lock.providers.clear()
	inn._lock_miss_ms = -10000
	var seq0 := int((bank.get(&"_slot_seq") as Dictionary).get(inn.local_slot, 0)) if bank.get(&"_slot_seq") is Dictionary else -1
	await _tap(&"lock_on")
	_ok("K2", int(inn._lock_miss_ms) > 0 and not pc.is_locked(), "nobody to lock: it is said (sound number %d)" % seq0)
	pc.lock.providers = lone
	# K3
	var lo: WeaponLoadoutController = inn.weapon_loadout
	var s0 := lo.get_active_slot()
	var arm0 := not a.arm_shield().is_empty()
	await _tap(&"swap_weapon")
	await _frames(25)
	var off: Node3D = a.rig.held(&"weapon_l")
	var back: bool = off != null and off.get_parent() == a.rig.sockets.get(&"shield_back")
	_ok("K3", s0 == 1 and arm0 and lo.get_active_slot() == 2 and a.family == &"heavy" and a.arm_shield().is_empty(), "Q: place %d to %d, %s in hand" % [s0, lo.get_active_slot(), a.family])
	_ok("K3", back and not lo.carried_shield_slot().is_empty(), "the shield hangs on his back (%s)" % back)
	await _tap(&"swap_weapon")
	await _frames(25)
	_ok("K3", lo.get_active_slot() == 1 and a.family == &"blade" and not a.arm_shield().is_empty(), "Q again: place %d, %s, the shield on his arm" % [lo.get_active_slot(), a.family])
	# K4: whoever has the most backs turned on him far off
	var bubble: Object = inn.bubble
	var best: RigActor = null
	var most := 0
	for id: int in bubble.npcs:
		var who: RigActor = bubble.npcs[id]
		if not who.is_present() or who.is_down():
			continue
		var quiet: Array = bubble.witnesses_of(a.actor_id, id, who.global_position, false)
		var loud: Array = bubble.witnesses_of(a.actor_id, id, who.global_position, true)
		if loud.size() - quiet.size() > most:
			most = loud.size() - quiet.size()
			best = who
	_ok("K4", best != null, "somebody whose fall not everybody would see (%d would only hear it)" % most)
	if best != null:
		var from: int = (bubble.deed_log as Array).size()
		var rec: Dictionary = {}
		var soft: Array = []
		for side in 8:
			a.global_position = best.global_position + Vector3(sin(TAU * side / 8.0), 0.05, cos(TAU * side / 8.0)) * 1.0
			var to := best.global_position - a.global_position
			pc.cam_yaw = atan2(-to.x, -to.z)
			pc.cam_pitch = -0.15
			await _frames(8)
			soft = bubble.witnesses_of(a.actor_id, best.actor_id, best.global_position, false)
			a.vitals.reset()
			await _tap(&"attack")
			await _frames(50)
			for i in range(from, (bubble.deed_log as Array).size()):
				if String(bubble.deed_log[i].get("kind_name", "")) in ["Assault", "Wound", "Kill"]:
					rec = bubble.deed_log[i]
					break
			if not rec.is_empty():
				break
		var saw: Array = rec.get("witnesses", [])
		_ok("K4", not rec.is_empty() and saw.size() > soft.size(), "%s by the button: %d know of it, %d would of a purse" % [rec.get("kind_name", "no deed"), saw.size(), soft.size()])
	if inn.has_method(&"prepare_for_teardown"):
		inn.call(&"prepare_for_teardown")
	if inn.world_hud != null and is_instance_valid(inn.world_hud):
		inn.world_hud.prepare_for_teardown()
	inn.queue_free()
	await _frames(8)


func _vault() -> void:
	var d: Node = (load("res://scenes/dungeon/dungeon.tscn") as PackedScene).instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	await _frames(90)
	var hero: RigActor = d.get("vault_hero")
	var g: PlayerGear = d.get("vault_gear")
	var lo: WeaponLoadoutController = d.get("vault_loadout")
	_ok("K5", hero != null and g != null and lo != null, "he stands in the vault")
	if hero == null or g == null or lo == null:
		return
	_give(g)
	g.sync_loadout(lo)
	d.call(&"_vault_equip_active")
	await _frames(20)
	var was := [lo.get_active_slot(), hero.family]
	await _tap(&"swap_weapon")
	await _frames(25)
	_ok("K5", lo.get_active_slot() != int(was[0]) and hero.family == &"heavy", "Q: place %d, %s to place %d, %s" % [was[0], was[1], lo.get_active_slot(), hero.family])
	d.queue_free()
	await _frames(8)
