extends "res://scenes/valley/n/tests/test_n_siege_look_e2e.gd"
## Lane DG way (b): under the besiegers' palisade, from New Journey ("A Land at War", seed 1; the siege is laid by the
## console, as lane N's siege test does). Every step is a key or a button of the card.
##   SW1  by day the stakes' card offers no digging (fault: the row is shut), nor without a tool
##   SW2  by night a pick cuts the sap, spell by spell; the ground says there is a way under the stakes
##   SW3  the militia come through it: a real fight, six of the town on three of the camp, relief when it is won
##   SW4  the props fired: three runs of stakes lie down and stand in nobody's way; a day of relief, once
##   SW5  the next assault is three men, not five (fault: before it was five)
##   SW6  it is all still so after a quick save and load; the stakes lie when the camp is built again
##   SW7  zero script errors
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_siege_e2e.gd

const StandIn := preload("res://scenes/valley/dg/tests/earth_stand_in.gd")
const DT := 1.0 / 30.0


func ways() -> EarthWays:
	return EarthWays.of(v)


func rec() -> Dictionary:
	return EarthWaysSiege.rec(v.session)


func relief() -> int:
	return int(ValleySiege.state_of(v.session).siege.get("relief_days", 0))


func rows() -> Dictionary:
	var out := {}
	var card: Control = v.hud_orchestrator.interaction_card
	for i in 12:
		var b: Button = card.call(&"choice_button_at", i) as Button
		if b != null and card.call(&"is_open"):
			out[String(b.get_meta(&"choice_id", ""))] = not b.disabled
	return out


func open_card() -> Dictionary:
	await close_all()
	await go(ways().siege.start_pos(v), 0.6)
	for _i in 5:
		await key(KEY_E)
		await frames(3)
		if card_title() == EarthWays.word("siege_title"):
			break
		await close_all()
	return rows()


func settle_ground() -> void:
	var e := EarthWaysEarth.node(v)
	if e != null and e.has_method(&"settle"):
		e.call(&"settle")
	await frames(4)


func to_hour(h: int) -> void:
	ValleyLawLife.pass_minutes(v, posmod(h * 60 - EarthWays.minute_of_day(v), 1440))
	await frames(20)


## Runs the field's fight to its end (test_walked_siege_journey's loop).
func fight() -> Dictionary:
	var vb := ValleyBattle.of(v)
	var wb := ValleyWarBand.of(v)
	wb.auto_tick = false
	vb.auto_tick = false
	var n: Array = (vb.battle.n as Array).duplicate()
	var steps := 0
	while vb.is_active() and steps < 7000:
		v.combat_encounters.set_player_targets([{"slot": slot, "actor": v.player_actor, "sprinting": false, "gait": "", "untouchable": true}])
		v.combat_encounters.tick_encounters(DT, v.player_actor.global_position, false, false, false)
		wb.tick(DT)
		vb.tick(DT)
		steps += 1
		if steps % 200 == 0:
			await frames(1)
	if vb.is_active():
		vb.close_battle(RealmBattle.OUT_UNDECIDED)
	wb.auto_tick = true
	vb.auto_tick = true
	var last: Dictionary = vb.history.back() if not vb.history.is_empty() else {}
	vb.clear_field()
	await frames(4)
	return {"n": n, "outcome": last.get("outcome", ""), "steps": steps}


func fallen_stakes() -> Array:
	var out: Array = []
	var root_n: Node3D = ValleySiege.of(v).props
	for i in ValleySiegeProps.STAKES:
		var n := root_n.get_node_or_null(NodePath("Stake%d" % i)) as Node3D if root_n != null else null
		if n != null and n.rotation.x < -1.0:
			var solid := false
			for c: Node in n.get_children():
				solid = solid or c is CollisionObject3D
			out.append([i, solid])
	return out


func _run() -> void:
	print("== lane DG: under the stakes ==")
	var tmp := OS.get_user_data_dir().path_join("dg_siege_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	launcher = FD.make_launcher(self, tmp, "dg_siege")
	await frames(3)
	var menu := launcher.menu_node
	menu.select_experience("war")
	menu.set_world_seed(SEED)
	menu.start_watch_world(5)
	var ch0: Object = menu.watch_mode.ch
	var roster: Array = menu.spawn_picker.inspect_settlements(ch0)
	var gen := menu.spawn_picker.generate_backgrounds(ch0, int((roster[0] as Dictionary).id), 0)
	menu.spawn_picker.select_background(0, String(((gen.get("backgrounds", []) as Array)[0] as Dictionary).id))
	var cfg := menu.launch_new_world()
	await frames(4)
	v = launcher.active_world as LivingValley
	_ok("BOOT", "New Journey (A Land at War) reaches the walked valley", bool(cfg.get("ok", false)) and v != null and ways() != null, String(cfg.get("error", "")))
	if v == null:
		await _finish()
		quit(_failed)
		return
	v.enable_autosave = false
	slot = v.local_slot
	if EarthWaysEarth.node(v) == null:
		StandIn.under(v)
		print("  (no ValleyEarth in this tree: the stand-in holds the ground)")
	await frames(60)
	await close_all()
	await console("siege")
	_ok("BOOT", "a host lays siege to the town", ValleySiege.of(v).is_besieged())
	await frames(30)
	await to_hour(13)

	# ---- SW1
	var r0 := await open_card()
	_ok("SW1", "E at the stakes opens their card; with no tool and by day there is no digging", card_title() == EarthWays.word("siege_title") and r0.get("dig", true) == false, "%s %s" % [card_title(), str(r0)])
	EarthWays.give_thing(v, slot, "quarry_pick")                 # setup: the foreman sells it
	r0 = await open_card()
	_ok("SW1", "FAULT held: nor by day with one", r0.get("dig", true) == false and not r0.has("fire") and not r0.has("raid"), str(r0))

	# ---- SW2
	await to_hour(21)
	var p0 := ways().siege.progress(v)
	var way0 := EarthWaysEarth.way_through(v, ways().siege.path(v))
	var spells := 0
	var heard := 0
	var hp0 := v.player_actor.vitals.hp
	for _i in 14:
		var r := await open_card()
		if r.has("raid"):
			break
		if r.get("dig", false) == false:
			await to_hour(21)
			continue
		LJ.press_card(v, "dig")
		await frames(6)
		spells += 1
		if ways().last_line == EarthWays.word("siege_heard"):
			heard += 1
	await settle_ground()
	var g := ways().siege.run_at(v, ways().siege.sap_run())
	_ok("SW2", "by night the pick cuts the sap through", p0 == 0.0 and ways().siege.progress(v) >= 0.999, "%d spells, heard %d times, hp %.0f to %.0f" % [spells, heard, hp0, v.player_actor.vitals.hp])
	_ok("SW2", "the ground itself says there is a way under the stakes", not way0 and EarthWaysEarth.way_through(v, ways().siege.path(v)), "none before: %s" % str(not way0))
	_ok("SW2", "FAULT held: a tunnel alone brings nothing down", EarthWaysSiege.fallen(v.session) == 0 and fallen_stakes().is_empty())

	# ---- SW5's measure before: five men at the walls
	_ok("SW5", "with the stakes up five would come", EarthWaysSiege.besiegers(v.session, 5) == 5)

	# ---- SW3
	if not EarthWays.in_hours(EarthWays.minute_of_day(v), [20, 6]):
		await to_hour(21)
	var rl0 := relief()
	var r3 := await open_card()
	LJ.press_card(v, "raid")
	await frames(4)
	var vb := ValleyBattle.of(v)
	var on := vb.is_active()
	var past: float = (v.player_actor.global_position - (g.at as Vector3)).dot(g.dir as Vector3)
	_ok("SW3", "the militia come up among the tents, and he with them", r3.get("raid", false) and on and past > 0.0, "%s, %.1f m past the stakes" % [str(r3), past])
	if on:
		var f := await fight()
		var won := relief() == rl0 + 2
		var stopped := ways().siege.progress(v) < 0.999
		_ok("SW3", "six on three, and its end is the siege's: two days' relief, or the hole stopped", f.n == [6, 3] and (won or stopped), "%s, relief %d to %d" % [str(f), rl0, relief()])
		if stopped:                      # lost: dig it out again for the fire
			EarthWaysEarth.dig(v, -1, ways().siege.path(v), &"pick")
			await frames(4)

	# ---- SW4
	if not EarthWays.in_hours(EarthWays.minute_of_day(v), [20, 6]):
		await to_hour(21)
	var rl1 := relief()
	var r4 := await open_card()
	LJ.press_card(v, "fire")
	await frames(40)
	await settle_ground()
	var st := fallen_stakes()
	_ok("SW4", "the props burn: three runs of the palisade lie down, out of everybody's way", r4.get("fire", false) and st.size() == 3 and not st.any(func(q: Array) -> bool: return bool(q[1])), str(st))
	_ok("SW4", "a day of relief, once", relief() == rl1 + 1 and EarthWaysSiege.fallen(v.session) == 3, "%d to %d" % [rl1, relief()])

	# ---- SW5
	var works := ValleySiege.of(v).asks.post()           # the serjeant of the watch asks for the town's side (SiegeWatch)
	await to_hour(9)
	await close_all()
	await go(works, 1.4)
	for _i in 5:
		await key(KEY_E)
		await frames(3)
		if "defend" in LJ.card_ids(v):
			break
		await close_all()
	LJ.press_card(v, "defend")
	await frames(4)
	_ok("SW5", "the next assault comes with three men", vb.is_active() and (vb.battle.n as Array)[1] == 3, str(vb.battle.get("n", [])))
	if vb.is_active():
		await fight()

	# ---- SW6
	var had := JSON.stringify(EarthWaysSave.state_of(v.session).save_shared_dict())
	await LJ.press(self, v, &"quick_save")
	await frames(3)
	await LJ.press(self, v, &"quick_load")
	await frames(40)
	await settle_ground()
	_ok("SW6", "after a load the record is the same and the stakes lie", JSON.stringify(EarthWaysSave.state_of(v.session).save_shared_dict()) == had and fallen_stakes().size() == 3,
		"%s; %d lie" % [had.left(160), fallen_stakes().size()])
	_ok("SW7", "0 SCRIPT ERROR in the run", trap.count == 0, str(trap.lines))
	await _finish()
	quit(_failed)
