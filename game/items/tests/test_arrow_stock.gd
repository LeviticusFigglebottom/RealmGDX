extends SceneTree
## A bow is worth the arrows its bearer has (ArrowStock), in the real valley with the real keys of the body.
##   AQ1  a bow taken in hand by one without arrows brings its quiver, once; the quick bar shows how many
##   AQ2  a shot takes one; saved and loaded there are as many
##   AQ3  with none he is told and nothing is loosed; a sling is not counted; planted: with one again it is
##   AQ4  what stands in the ground he gathers as he walks by, the whole ones only, and no more than his quiver holds
##   AQ5  what struck a foe he draws from him when he has fallen
##   AQ6  a crossbow's bolt has its whole force however short the press; taken away half wound it comes back half wound
##   AQ7  a bolt goes through a raised shield that stops an arrow, and through mail
##   AQ8  every smith and every market stall of a hamlet has arrows, at a price a poor man can pay
##   AQ9  a foe's archer has as many as he has: then he draws his knife and comes; planted: with a full quiver he shoots on
##   godot --headless --fixed-fps 60 --path game --script res://items/tests/test_arrow_stock.gd

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var g: PlayerGear


func _init() -> void:
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_run.call_deferred()


func _ok(id: String, good: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if good else "FAIL", id, what])
	_p += int(good)
	_f += int(not good)


func _settle(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


func _take(id: String) -> void:
	lv.action_equip_weapon_in_slot(1, id, "steel")
	lv.action_select_weapon_slot(1)
	await _settle(30)
	g = lv.valley_gear.gear


func _set_left(what: String, n: int) -> void:
	for it: ItemModel in ArrowStock.carried(g, what):
		g._do(&"count_shots", {"item_id": it.item_id, "left": n})


## Presses, holds `ticks`, lets go: what flew ({} = nothing).
func _shoot(ticks: int) -> Dictionary:
	lv.last_projectile_fired = {}
	a.vitals.reset()
	a.command(&"attack_press", {"dir": &"auto"})
	await _settle(ticks)
	a.command(&"attack_release", {})
	for i in 90:
		await physics_frame
		if not lv.last_projectile_fired.is_empty() or a.fsm.state == ActionFSM.State.IDLE and i > 10:
			break
	var out := lv.last_projectile_fired
	for i in 90:
		if a.fsm.state == ActionFSM.State.IDLE:
			break
		await physics_frame
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("== test_arrow_stock ==")
	var base := OS.get_user_data_dir().path_join("arrow_stock")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = base.path_join("quick.rlmsav")
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	await _settle(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	lv.player_ctrl.input_enabled = false
	a = lv.player_actor
	lv.world.teleport_player(a, (lv.combat_encounters.get_target_status("dummy_timber")["pos"] as Vector3) + Vector3(0.0, 0.2, 9.0))
	lv.player_ctrl.set_view(&"fp")
	lv.player_ctrl.cam_pitch = 0.5
	g = lv.valley_gear.gear
	for it: ItemModel in ArrowStock.carried(g, "arrow_quiver"):
		g.ledger.remove_item(g.slot, it.item_id)
	await _take("wpn.ranged.longbow")
	var n0 := ArrowStock.left(g)
	var cell := QuickBar.cell(g, 1)
	_ok("AQ1", n0 == ArrowStock.FULL and int(cell.count) == n0 and bool(cell.shots), "%d arrows, the bar shows %d" % [n0, cell.count])
	for it: ItemModel in ArrowStock.carried(g, "arrow_quiver"):
		g.ledger.remove_item(g.slot, it.item_id)
	await _settle(10)
	_ok("AQ1", ArrowStock.left(g) == 0, "the same bow brings no second one: %d" % ArrowStock.left(g))
	var none := await _shoot(70)
	_ok("AQ3", none.is_empty(), "with none nothing flies")
	g.take_new(GearMaker.make(g.ledger.data, "arrow_quiver", GearMaker.context(lv.session, 0, "middling", 5)), false)
	_set_left("arrow_quiver", 7)
	var one := await _shoot(70)
	_ok("AQ2", not one.is_empty() and ArrowStock.left(g) == 6, "one flies, %d of 7 are left" % ArrowStock.left(g))
	var path := base.path_join("one.realm")
	var s := lv.session.save_valley(path)
	_set_left("arrow_quiver", 2)
	var l := lv.session.load_valley(path)
	await _settle(10)
	g = lv.valley_gear.gear
	_ok("AQ2", bool(s.get("ok", false)) and bool(l.get("ok", false)) and ArrowStock.left(g) == 6, "saved and loaded: %d" % ArrowStock.left(g))
	# gathered
	_set_left("arrow_quiver", ArrowStock.FULL - 3)
	RangedArrowProjectile.clear_lodged_pool(true)
	var shafts: Array[RangedArrowProjectile] = []
	var good := 0
	for i in 12:
		var p := RangedArrowProjectile.create_launched(a.global_position + Vector3(0.4, 0.3, 0.0), Vector3(0, -5, 0), "arrow", "steel", 1.0, 0.1, 0)
		lv.player_projectiles_root.add_child(p)
		p.lodge_at(a.global_position + Vector3(0.4 if i < 11 else 6.0, 0.05, 0.0), Vector3.UP)
		shafts.append(p)
		good += int(i < 11 and ArrowStock.whole(p.projectile_id, "arrow_quiver"))
	lv.valley_gear.arrows.gather(a.global_position)
	await _settle(3)
	var there := shafts.filter(func(p: Variant) -> bool: return is_instance_valid(p)).size()
	_ok("AQ4", ArrowStock.left(g) == ArrowStock.FULL and good > 3 and good < 11 and there == 1 + good - 3, "%d of 11 whole, 3 had room; still there: %d, among them the one 6 m off" % [good, there])
	RangedArrowProjectile.clear_lodged_pool(true)
	# out of the fallen
	_set_left("arrow_quiver", 1)
	var st := lv.valley_gear.arrows
	for i in 10:
		st.on_hit({target_id = "x", source = "arrow", defeated = i == 9, spark_pos = a.global_position + Vector3.UP})
	var lay := 0
	for r: Dictionary in st._lying:
		lay += int(r.n)
	st.gather(a.global_position)
	_ok("AQ5", lay >= 3 and lay <= 9 and ArrowStock.left(g) == 1 + lay and st._lying.is_empty(), "of 10 that struck him %d are whole, and he has %d" % [lay, ArrowStock.left(g)])
	await _take("wpn.ranged.sling")
	var stone := await _shoot(60)
	_ok("AQ3", ArrowStock.left(g) == -1 and not stone.is_empty(), "a sling is not counted")
	# the crossbow
	await _take("wpn.ranged.crossbow")
	lv._reload_t = 0.0
	var snap := await _shoot(2)
	var wound := lv._reload_t
	await _take("wpn.ranged.longbow")
	await _settle(60)
	var bow := await _shoot(70)
	var away := lv._reload_t
	await _take("wpn.ranged.crossbow")
	var early := await _shoot(3)
	await _settle(int(ceilf(lv._reload_t * 60.0)) + 5)
	var full := await _shoot(70)
	_ok("AQ6", not snap.is_empty() and not full.is_empty() and is_equal_approx(float(snap.damage), float(full.damage)) and float(snap.armor_pierce) > 0.5, "a short press %.1f, a long one %.1f, pierce %.2f" % [snap.get("damage", 0.0), full.get("damage", 0.0), snap.get("armor_pierce", 0.0)])
	_ok("AQ6", away > 0.0 and away <= wound and not bow.is_empty() and early.is_empty(), "winding %.1f s, %.1f after a turn with the bow, which looses meanwhile; the crossbow does not yet" % [wound, away])
	# a shield, mail
	var ce := lv.combat_encounters
	var man: Dictionary = (ce.get(&"_targets_by_id") as Dictionary)["bandit_skirmisher"]
	var struck := func(variant: String, ap: float, up: bool, dr: float) -> float:
		man["hp"] = man["max_hp"]
		man["poise"] = man["max_poise"]
		man["state"] = "chase"
		man["blocking"] = up
		man["armor_dr"] = dr
		var r: Dictionary = ce.register_projectile_hit({position = (man["pos"] as Vector3) + Vector3.UP * 0.9, dir = Vector3(-1, 0, 0), normal = Vector3(1, 0, 0), variant = variant, damage = 40.0, armor_pierce = ap})
		return float(r.damage)
	var v := [struck.call("arrow", 0.25, true, 0.0), struck.call("bolt", 0.6, true, 0.0), struck.call("arrow", 0.25, false, 0.45), struck.call("bolt", 0.6, false, 0.45)]
	_ok("AQ7", is_equal_approx(v[0], 11.2) and is_equal_approx(v[1], 28.0) and v[3] > v[2] + 4.0, "of 40: through a shield arrow %.1f, bolt %.1f; through mail arrow %.1f, bolt %.1f" % v)
	# every village sells them, and a poor man can pay
	var without := 0
	var only_by_rule := 0
	for keeper: String in ["smith", "market"]:
		for place in 60:
			var shop := ItemSources.shop_plan(keeper, place, 3 + place % 5, 42, 90)
			var on: Array = shop.filter(func(e: Dictionary) -> bool: return String(e["base"]) == "arrow_quiver")
			without += int(on.is_empty())
			only_by_rule += int(on.size() == 1 and int(on[0]["salt"]) >= 900)
	var price := int(GearCatalog.thing_row("kit.arrow_quiver")["price_cp"])
	var loaf := int(GearCatalog.thing_row("kit.bread")["price_cp"])
	_ok("AQ8", without == 0 and only_by_rule > 20 and price <= loaf * 6, "of 120 boards in hamlets %d are without arrows; planted, but for the rule %d would be; two dozen cost %d copper, a loaf %d" % [without, only_by_rule, price, loaf])
	# the foe's archer lives by the same count
	var had := int(((ce.get(&"_targets_by_id") as Dictionary)["bandit_marksman"] as Dictionary)["quiver"])
	for few: bool in [false, true]:                    # (the full quiver first: once he has drawn his knife he keeps it)
		var f: Dictionary = (ce.get(&"_targets_by_id") as Dictionary)["bandit_marksman"]
		for o: Dictionary in ce.get(&"_fighters") as Array:
			if String(o["kind"]) == "bandit" and not is_same(o, f):
				o["alive"] = false
		f["rallied"] = true
		f["hp"] = f["max_hp"]
		f["quiver"] = 2 if few else 24
		f["aggro"] = true
		var ea := f["actor"] as EncounterActor
		var loosed := 0
		var stabs := 0
		var was := String(f["state"])
		var secs := 0.0
		lv.world.teleport_player(a, (f["pos"] as Vector3) + Vector3(12.0, 0.5, 0.0))
		while secs < 30.0 and (stabs == 0 if few else loosed < 4):
			a.vitals.reset()
			await _settle(1)
			secs += 1.0 / 60.0
			var now := String(f["state"])
			if now == "active" and was != "active":
				loosed += int(String(f["attack_id"]) == "bow_loose")
				stabs += int(String(f["attack_id"]) == "stab")
			was = now
		if few:
			_ok("AQ9", had >= 9 and had <= 16 and loosed == 2 and stabs > 0 and ea.archetype == "rondel_dagger" and not ea.is_ranged(), "he had %d; with two he looses %d, then comes with a %s: %d stabs after %.1f s" % [had, loosed, ea.archetype, stabs, secs])
		else:
			_ok("AQ9", loosed >= 4 and ea.is_ranged(), "planted, a full quiver: he shoots on, %d" % loosed)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await process_frame
	quit(0 if _f == 0 else 1)
