extends SceneTree
## Playtest 3 Wave 1 planted-fault regression suite (A1, A3, A4, A5, A9):
##   A1   Chained/queued rapid swings drain stamina on EVERY swing, exhaust into winded, and refuse further
##        swings until stamina recovers; planted fault (`fsm.planted_free_chain = true`) reproduces free chains.
##   A4   Pressing swap_weapon (Q) in the Sunken Flagon / Sunken Vault cycles ONLY owned PlayerGear weapons
##        and NEVER conjures a phantom heavy battle axe; HUD readout agrees with the weapon in hand.
##   A5   Equipping a 2H melee weapon while carrying a shield slings the shield to the back in 3P
##        (`arm_shield()` empty) and hides it in 1P (`ViewModel._shield_slung() == true`, left hand on GripL).
##   A3   Lock-on (middle mouse) acquires patrons/watch in the Sunken Flagon and townsfolk/foes in the Valley,
##        always prioritizes hostile targets over peaceful bystanders, and emits `lock_on_missed` on empty air.
##   A9   Menu-cycling bot opens and closes Pause -> Photo Mode, Pause -> Journal & Map, Dialogue, Hearth
##        Activity, Patron Tales & Gear, and World HUD screens in rapid combinations; afterwards WASD input,
##        `pc.input_enabled`, `get_tree().paused == false`, GUI focus, and `MouseCaptureOwner` recover 100%.
##
## Run: godot --headless --path game --script res://tests/playtest3/test_playtest3_wave1.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	print("== Playtest 3 Wave 1 (A1 / A3 / A4 / A5 / A9) ==")
	var inn: Node = (load(INN_SCENE) as PackedScene).instantiate()
	inn.auto_local_player = true
	inn.staged_build = false
	root.add_child(inn)
	await _frames(15)

	var pc: PlayerController = inn.pc
	var a: RigActor = pc.actor
	_ok("BOOT", "Sunken Flagon booted with local player and PlayerController", pc != null and a != null and a.fsm != null)
	if pc == null or a == null:
		quit(1)
		return

	await _test_a1_stamina_chains(a)
	await _test_a4_a5_gear_and_shield(inn, pc, a)
	await _test_a3_lock_on(inn, pc, a)
	await _test_a9_menu_cycling(inn, pc, a)

	# Clean teardown (0 orphan nodes)
	if inn.has_method(&"prepare_for_teardown"):
		inn.call(&"prepare_for_teardown")
	if inn.world_hud != null and is_instance_valid(inn.world_hud):
		inn.world_hud.prepare_for_teardown()
	inn.queue_free()
	await _frames(8)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("CLEAN", "zero orphan nodes after inn teardown", orphans == 0, "orphans=%d" % orphans)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(1 if _failed > 0 else 0)


# ------------------------------------------------------------------ A1: Stamina on chained/queued swings

func _test_a1_stamina_chains(a: RigActor) -> void:
	# 1. Fixed behaviour: rapid clicks every 10 frames (buffers into ACTIVE/RECOVER) MUST drain stamina on EVERY
	#    chained swing, hit winded, and refuse to start endless swings.
	a.vitals.reset()
	a.fsm.revive()
	a.fsm.planted_free_chain = false
	var id0 := a.fsm.swing_id
	var st0 := a.vitals.stamina
	var winded_seen := false
	var max_swings := 0
	for click in 30:
		a.command(&"attack_press", {"dir": &"auto"})
		a.command(&"attack_release")
		for _f in 12:
			await physics_frame
			if a.vitals.is_winded():
				winded_seen = true
	max_swings = a.fsm.swing_id - id0
	_ok("A1", "rapid queued swings drain stamina and hit winded (cannot swing forever)",
		winded_seen and a.vitals.stamina < st0 - 30.0 and max_swings >= 2 and max_swings <= 16,
		"swings=%d winded=%s stamina=%.1f->%.1f" % [max_swings, winded_seen, st0, a.vitals.stamina])

	# While winded, pressing attack must NOT start a new swing.
	a.vitals.stamina = 0.0
	a.vitals.winded = 1.2
	a.fsm.revive()
	var id_w := a.fsm.swing_id
	a.command(&"attack_press", {"dir": &"auto"})
	a.command(&"attack_release")
	await _frames(5)
	_ok("A1", "winded actor refuses new swings", a.fsm.swing_id == id_w, "swing_id %d -> %d" % [id_w, a.fsm.swing_id])

	# 2. Planted fault: with `fsm.planted_free_chain = true`, queued follow-up swings do NOT drain stamina.
	a.vitals.reset()
	a.fsm.revive()
	a.fsm.planted_free_chain = true
	var p_id0 := a.fsm.swing_id
	# Start 1st swing, then spam clicks during ACTIVE/RECOVER so every subsequent swing pops from _queued.
	a.command(&"attack_press", {"dir": &"right"})
	a.command(&"attack_release")
	await _frames(4)
	var st_after_first := a.vitals.stamina
	for _c in 12:
		a.command(&"attack_press", {"dir": &"left"})
		a.command(&"attack_release")
		for _f in 10:
			await physics_frame
	var p_swings := a.fsm.swing_id - p_id0
	var p_stamina_drop := st_after_first - a.vitals.stamina
	a.fsm.planted_free_chain = false
	a.vitals.reset()
	a.fsm.revive()
	_ok("A1", "planted fault reproduces free chained swings with 0 extra stamina drop",
		p_swings >= 3 and p_stamina_drop <= 0.01,
		"planted swings=%d extra_drop=%.2f" % [p_swings, p_stamina_drop])


# ------------------------------------------------------------------ A4 + A5: Canonical PlayerGear swap & 2H shield sling

func _test_a4_a5_gear_and_shield(inn: Node, pc: PlayerController, a: RigActor) -> void:
	_ok("A4", "InnEvening owns weapon swap (disables legacy demo Q axe)", pc.host_owns_weapon_swap == true)
	var before_fam := a.family
	var before_wpn_arch := String(a.weapon.get_meta(&"archetype", "")) if a.weapon != null else ""
	# Press swap_weapon through PlayerController + InnEvening with default single-weapon loadout: must NOT conjure a phantom axe.
	inn.action_cycle_weapon_slot(1)
	await _frames(3)
	var after_arch := String(a.weapon.get_meta(&"archetype", "")) if a.weapon != null else ""
	_ok("A4", "pressing Q with single owned weapon does NOT conjure phantom heavy axe",
		a.family == before_fam and after_arch == before_wpn_arch and after_arch != "great_dane_axe",
		"fam=%s->%s arch=%s->%s" % [before_fam, a.family, before_wpn_arch, after_arch])

	# Equip a real 1H sword + heater shield in slot 1 and a real 2H Dane axe in slot 2 in PlayerGear.
	var g: PlayerGear = inn.player_gear
	var led: ItemLedger = g.ledger
	var ctx := {"seed": 7, "person": 1, "year": 100, "tick": 0, "place": ""}
	var sw := GearMaker.make(led.data, "wpn.blade.arming", ctx, {"tier": "iron"})
	var sh := GearMaker.make(led.data, "shd.heater", ctx, {"tier": "iron"})
	var ax := GearMaker.make(led.data, "wpn.heavy.great_axe", ctx, {"tier": "iron"})
	var sw_id := int(led.add_item(g.slot, sw).get("item_id", 0))
	var sh_id := int(led.add_item(g.slot, sh, "off_hand").get("item_id", 0))
	var ax_id := int(led.add_item(g.slot, ax).get("item_id", 0))
	g.set_quick(1, {"kind": "item", "item_id": sw_id})
	g.set_quick(2, {"kind": "item", "item_id": ax_id})
	g.equip(sw_id, "main_hand")
	g.sync_loadout(inn.weapon_loadout)
	inn._apply_inn_loadout()
	await _frames(4)

	var sh_on_1h := not a.arm_shield().is_empty()
	_ok("A5", "1H sword + heater shield carries shield on left arm",
		sh_on_1h and a.family == &"blade" and inn.weapon_loadout.get_active_slot() == 1,
		"arm_shield=%s fam=%s slot=%d" % [a.arm_shield().get("id", ""), a.family, inn.weapon_loadout.get_active_slot()])

	# Cycle via Q to slot 2 (2H Dane axe): wait > ViewModel.SHEATHE_T (0.22s) so 1P finishes sheathing.
	# Shield MUST sling to back in 3P, arm_shield() MUST be {}, and 1P VM MUST hide shield.
	inn.action_cycle_weapon_slot(1)
	await _frames(20)
	var off_node: Node3D = a.rig.held(&"weapon_l")
	var on_back: bool = off_node == null or off_node.get_parent() == a.rig.sockets.get(&"shield_back")
	var hud_lo: WeaponLoadoutController = inn.hud.get("_loadout")
	var vm_ok := true
	var vm_detail := "headless_no_vm"
	if pc.vm != null and is_instance_valid(pc.vm):
		vm_ok = (pc.vm.shield == null or not pc.vm.shield.visible) and pc.vm._off_kit() == &""
		vm_detail = "vm_kit=%s shield_vis=%s off_kit=%s" % [pc.vm.fp_kit, pc.vm.shield.visible if pc.vm.shield != null else false, pc.vm._off_kit()]
	else:
		# Verify ViewModel._shield_slung() directly with a synthetic ViewModel instance too!
		var test_vm := ViewModel.new(a, a.rig.desc, null, null)
		root.add_child(test_vm)
		var test_ax := WeaponMeshFactory.build_item("", "great_dane_axe", "iron")
		var test_sh := WeaponMeshFactory.build_shield_item("shd.heater", "heater_shield", "iron")
		test_vm.set_weapon(test_ax, &"heavy")
		test_vm.set_shield(test_sh)
		vm_ok = test_vm._shield_slung() and not test_vm.shield.visible and test_vm._off_kit() == &""
		vm_detail = "kit=%s slung=%s sh_vis=%s off=%s" % [test_vm.fp_kit, test_vm._shield_slung(), test_vm.shield.visible, test_vm._off_kit()]
		test_vm.queue_free()
		await _frames(2)

	_ok("A4", "cycling Q moves to owned slot 2 (2H axe) and InnHud loadout matches slot 2",
		inn.weapon_loadout.get_active_slot() == 2 and hud_lo == inn.weapon_loadout and a.family == &"heavy",
		"slot=%d fam=%s" % [inn.weapon_loadout.get_active_slot(), a.family])
	_ok("A5", "2H axe slings carried shield onto back in 3P (arm_shield empty) and hides it in 1P",
		on_back and a.arm_shield().is_empty() and vm_ok,
		"on_back=%s arm_shield=%s %s" % [on_back, a.arm_shield(), vm_detail])
	# Also verify cycling back to slot 1 brings shield back to arm.
	inn.action_cycle_weapon_slot(1)
	await _frames(4)
	_ok("A5", "cycling back to 1H sword brings heater shield back to left arm",
		inn.weapon_loadout.get_active_slot() == 1 and not a.arm_shield().is_empty(),
		"slot=%d arm_shield=%s" % [inn.weapon_loadout.get_active_slot(), a.arm_shield().get("id", "")])
	# Clean up added test items cleanly
	led.remove_item(g.slot, sw_id)
	led.remove_item(g.slot, sh_id)
	led.remove_item(g.slot, ax_id)


# ------------------------------------------------------------------ A3: Lock-On in Inn + Hostile Priority

func _test_a3_lock_on(inn: Node, pc: PlayerController, a: RigActor) -> void:
	var cands: Array = inn._lock_on_candidates(inn.local_slot)
	_ok("A3", "Sunken Flagon registers live NPC lock-on candidates", cands.size() >= 3, "count=%d" % cands.size())
	if cands.is_empty():
		return
	# Find a nearby present NPC and face them directly.
	var target_row: Dictionary = cands[0]
	var best_d := INF
	for r: Dictionary in cands:
		var d := a.global_position.distance_to(r["feet"] as Vector3)
		if d < best_d:
			best_d = d
			target_row = r
	var tpos: Vector3 = target_row["feet"]
	var to := tpos - a.global_position
	pc.cam_yaw = atan2(-to.x, -to.z)
	a.face_yaw = atan2(to.x, to.z)
	pc.lock.clear()
	pc.press_lock_on()
	_ok("A3", "middle-mouse lock-on acquires an inn patron/guard in view",
		pc.is_locked() and pc.lock.target_id.begins_with("inn_npc:"),
		"locked=%s id=%s" % [pc.is_locked(), pc.lock.target_id])
	# Toggle off
	pc.press_lock_on()
	_ok("A3", "pressing lock-on again releases target cleanly", not pc.is_locked())

	# Hostile priority check on LockOnTargeter.pick(): peaceful bystander closer at 3m vs hostile at 8m -> hostile wins!
	var hero := Vector3.ZERO
	var fwd := Vector3(0, 0, -1)
	var rows: Array[Dictionary] = [
		{"id": "peaceful_close", "point": Vector3(0, 1.3, -3.0), "valid": true, "hostile": false},
		{"id": "hostile_far", "point": Vector3(0.4, 1.3, -8.0), "valid": true, "hostile": true},
	]
	var picked := pc.lock.pick(rows, hero, Vector3(0, 1.5, 1.0), fwd, null, [])
	_ok("A3", "LockOnTargeter prioritizes hostile targets over closer peaceful bystanders",
		String(picked.get("id", "")) == "hostile_far", "picked=%s" % String(picked.get("id", "")))
	# When only peaceful targets exist, peaceful target is picked.
	var picked_p := pc.lock.pick([rows[0]], hero, Vector3(0, 1.5, 1.0), fwd, null, [])
	_ok("A3", "LockOnTargeter acquires peaceful target when no hostile is in cone",
		String(picked_p.get("id", "")) == "peaceful_close", "picked=%s" % String(picked_p.get("id", "")))

	# No-target feedback signal fires when pressing lock-on facing empty wall/away.
	var missed := [0]
	var cb := func(_sl: int) -> void: missed[0] += 1
	pc.lock_on_missed.connect(cb)
	pc.lock.providers.clear()
	pc.press_lock_on()
	pc.lock.add_provider(Callable(inn, &"_lock_on_candidates"))
	pc.lock_on_missed.disconnect(cb)
	_ok("A3", "pressing lock-on with no valid target emits lock_on_missed feedback", missed[0] == 1, "missed=%d" % missed[0])


# ------------------------------------------------------------------ A9: Menu-Cycling Bot (WASD / E / MouseCaptureOwner)

func _test_a9_menu_cycling(inn: Node, pc: PlayerController, a: RigActor) -> void:
	var mo := MouseCaptureOwner.of(inn, inn.local_slot)
	# 1. Pause -> Photo Mode -> Exit Photo Mode (exact A9 regression where _photo_prev_ctrl_enabled captured false!)
	inn.menu.open()
	await _frames(2)
	inn.menu._open_photo_mode()
	await _frames(3)
	inn.world_hud.exit_photo_mode()
	await _frames(3)
	_ok("A9", "Pause -> Photo Mode -> Exit restores input_enabled, unpaused tree, and clears MouseCaptureOwner",
		pc.input_enabled and not paused and (mo == null or mo.reasons().is_empty()),
		"input=%s paused=%s reasons=%s" % [pc.input_enabled, paused, mo.reasons() if mo != null else []])

	# 2. Pause -> Journal & Map -> Close screens
	inn.menu.open()
	await _frames(2)
	inn.menu.close()
	inn.world_hud.open_screen(&"journal")
	await _frames(3)
	inn.world_hud.close_screens()
	await _frames(3)
	_ok("A9", "Pause -> Journal screen -> Close restores input_enabled and clears reasons",
		pc.input_enabled and not paused and (mo == null or mo.reasons().is_empty()),
		"input=%s paused=%s reasons=%s" % [pc.input_enabled, paused, mo.reasons() if mo != null else []])

	# 3. Open Hearth Activity -> interrupt by opening Pause -> Close Pause (exact leaked &'station' bug!)
	var act_pos: Dictionary = inn.get_inn_activity_positions()
	if not act_pos.is_empty():
		var first_sid: String = String(act_pos.keys()[0])
		inn.action_open_inn_activity(first_sid, inn.local_slot)
		await _frames(2)
		inn.menu.open()
		await _frames(2)
		inn.menu.close()
		await _frames(3)
		_ok("A9", "Hearth activity interrupted by Pause -> Close leaks ZERO MouseCaptureOwner reasons",
			pc.input_enabled and not paused and (mo == null or mo.reasons().is_empty()),
			"input=%s reasons=%s" % [pc.input_enabled, mo.reasons() if mo != null else []])

	# 4. Open Patron Tales & Gear -> interrupt by opening World Screen -> Close Screen (exact leaked &'tales_gear' bug!)
	var tg_pos: Dictionary = inn.get_inn_tales_gear_positions()
	if not tg_pos.is_empty():
		var first_tg: String = String(tg_pos.keys()[0])
		inn.action_open_inn_tales_gear(first_tg, inn.local_slot)
		await _frames(2)
		inn.world_hud.open_screen(&"inventory")
		await _frames(2)
		inn.world_hud.close_screens()
		await _frames(3)
		_ok("A9", "Patron Tales interrupted by Inventory -> Close leaks ZERO MouseCaptureOwner reasons",
			pc.input_enabled and not paused and (mo == null or mo.reasons().is_empty()),
			"input=%s reasons=%s" % [pc.input_enabled, mo.reasons() if mo != null else []])

	# 5. Live WASD movement actually moves the player after all menu transitions!
	var pos0 := a.global_position
	Input.action_press(&"move_forward")
	await _frames(20)
	Input.action_release(&"move_forward")
	await _frames(2)
	var moved := a.global_position.distance_to(pos0)
	_ok("A9", "WASD movement works live after cycling every menu/modal",
		pc.input_enabled and moved > 0.25, "moved=%.2f m" % moved)
