extends SceneTree
## The torch and the lantern in a hero's off hand, in the live valley and its barrow (seed 11):
##   CL1 a torch goes into the off hand by its quick key, burns, and the place he stands in is brighter by it; it goes out by
##       the same key
##   CL2 it burns down by its item's own wear, over `burn_s`; at the end the next one is lit from it, on the same key; after
##       the last he stands in the dark
##   CL3 with both hands on a weapon a torch is out and does not burn down; a lantern goes on at his belt, dimmer in reach
##   CL4 the lantern's candle is changed when he has another, and it stays dark when he has none
##   CL5 the light goes with him, and a wall hides it
##   CL6 a foe notices him from further off by his light and from less far in the dark
##   CL7 what is left of it is kept in the save
## Planted (`-- --plant=<name>`): `eternal` (nothing burns) CL2 red; `blind` (foes know nothing of light) CL6 red.
## godot --headless --fixed-fps 60 --path game --script res://world/light/tests/test_carried_light.gd

var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var L: LightHere
var G: PlayerGear


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _give(base_id: String, n: int) -> Array[int]:
	var out: Array[int] = []
	for i in n:
		var it := GearMaker.make(G.ledger.data, base_id, {"seed": 5, "salt": i, "person": 1}, {})
		out.append(int(G.ledger.add_item(lv.local_slot, it).get("item_id", 0)))
	return out


func _burn(secs: float) -> void:
	lv.carried_light.step(a, G, L, secs)


func _run() -> void:
	var plant := ""
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("--plant="):
			plant = s.trim_prefix("--plant=")
	var base := OS.get_user_data_dir().path_join("test_carried_light")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 11
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	a = lv.player_actor
	lv.player_ctrl.input_enabled = false
	lv.action_equip_weapon_in_slot(1, "arming_sword", "iron")
	lv.action_toggle_dungeon()
	await _phys(20)
	var b := lv.world.dungeon_bestiary
	for rec: Dictionary in b.occupants:
		rec.hold_t = 1e9
	L = lv.world.light_here
	G = lv.valley_gear.gear
	for it: ItemModel in G.ledger.list_items(lv.local_slot):          # what he was given at the start does not count here
		if it.base_id == "kit.torch" or it.base_id == "kit.lantern":
			G.ledger.remove_item(lv.local_slot, it.item_id)
	G.unequip("off_hand")
	# the darkest place he can stand in
	var dark := Vector3.INF
	var least := 2.0
	for rec2: Dictionary in b.occupants:
		var w := b.cell_to_world(rec2.cell as Vector3)
		var k := L.light_at(w + Vector3(0.0, 1.2, 0.0))
		if k < least:
			least = k
			dark = w
	if dark.is_finite():
		lv.world.teleport_player(a, dark)
	await _phys(5)
	var chest := func() -> Vector3: return a.global_position + Vector3(0.0, 1.2, 0.0)
	var torches := _give("torch", 2)
	G.set_quick(5, {"kind": "item", "item_id": torches[0]})
	var before := L.light_at(chest.call() as Vector3)
	lv.action_press_quick(5)
	await _phys(3)
	var lit := L.light_at(chest.call() as Vector3)
	var lamp := lv.carried_light.get_child_count()
	lv.action_press_quick(5)
	await _phys(3)
	_ok("CL1", before < 0.3 and lit > 0.85 and lamp == 1 and lv.carried_light.get_child_count() == 0 and is_equal_approx(L.light_at(chest.call() as Vector3), before), "without %.2f, with the torch %.2f, put away %.2f" % [before, lit, L.light_at(chest.call() as Vector3)])

	lv.action_press_quick(5)
	await _phys(2)
	var burn := float(CarriedLight.row_of(G.worn("off_hand")).get("burn_s", 0.0))
	if plant == "eternal":
		lv.carried_light.burn_k = 0.0
	_burn(burn * 0.5)
	var half := int(G.worn("off_hand").condition["durability_hits"])
	var ends: Array = []
	lv.carried_light.burned_out.connect(func(_s: int, id: String, next: bool) -> void: ends.append([id, next]))
	_burn(burn * 0.55)
	var second := G.worn("off_hand")
	var on_key := int(G.quick(5).get("item_id", 0))
	await _phys(2)
	var still := L.carries(lv.local_slot)
	_burn(burn * 1.1)
	await _phys(2)
	_ok("CL2", half >= 45 and half <= 55 and second != null and second.item_id == torches[1] and on_key == torches[1] and still and G.item(torches[0]) == null and G.item(torches[1]) == null and ends == [["kit.torch", true], ["kit.torch", false]] and G.worn("off_hand") == null and L.light_at(chest.call() as Vector3) < 0.3,
		"half way %d of 100 left; the next is lit and on the key: %s; then dark: %.2f; %s" % [half, second != null and on_key == torches[1], L.light_at(chest.call() as Vector3), str(ends)])

	var third := _give("torch", 1)[0]
	var lantern := _give("lantern", 1)[0]
	G.equip(_give("wpn.blade.great", 1)[0], "main_hand")
	G.equip(third, "off_hand")
	await _phys(3)
	var two := GearCatalog.hands_of(G.in_hand()) if G.in_hand() != null else 0
	var out := not L.carries(lv.local_slot)
	_burn(100.0)
	var kept := int(G.item(third).condition["durability_hits"])
	G.equip(lantern, "off_hand")
	await _phys(3)
	var belt := L.light_at(chest.call() as Vector3)
	_ok("CL3", two == 2 and out and kept == 100 and L.carries(lv.local_slot) and belt > before + 0.2, "%d hands on it: the torch is out (%s) and whole (%d); the lantern at his belt gives %.2f" % [two, out, kept, belt])

	var candle := _give("tallow_candle", 1)[0]
	var long := float(CarriedLight.row_of(G.item(lantern)).get("burn_s", 0.0))
	_burn(long * 1.02)
	var full := int(G.item(lantern).condition["durability_hits"])
	var gone := G.item(candle) == null
	_burn(long * 1.05)
	await _phys(2)
	_ok("CL4", full > 90 and gone and G.item(lantern) != null and not L.carries(lv.local_slot), "a new candle: %d of 100, the candle used %s; then none: the lantern is his still and dark" % [full, gone])

	G.unequip("main_hand")
	G.equip(third, "off_hand")
	await _phys(3)
	var flame := CarriedLight.flame_at(a)
	var there := Vector3.INF
	for i in 64:                                             # a place behind the nearest wall, within the torch's reach
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 64.0)
		for m in range(2, 12):
			var q := flame + dir * (0.5 * m)
			if lv.world._stone_at(q) and not lv.world._stone_at(q + dir * 0.8):
				there = q + dir * 0.8
				break
		if there.is_finite():
			break
	var seen := L.brightest_near(chest.call() as Vector3, 3.0)
	L.put_out(lv.local_slot)
	var no_torch := L.light_at(there) if there.is_finite() else 0.0
	await _phys(2)
	_ok("CL5", int(seen.get("carrier_slot", -2)) == lv.local_slot and (not there.is_finite() or L.light_at(there) <= no_torch + 0.01), "the brightest beside him is his own; behind a wall%s it adds %.2f" % ["" if there.is_finite() else " (none near)", (L.light_at(there) - no_torch) if there.is_finite() else 0.0])

	if plant == "blind":
		b.light_here = null
	var by_flame := b.by_light(lv.local_slot, a.global_position)
	G.unequip("off_hand")
	await _phys(3)
	var in_dark := b.by_light(lv.local_slot, a.global_position)
	_ok("CL6", by_flame > 1.4 and in_dark < 0.95, "noticed from %.2f as far with it, %.2f in the dark" % [by_flame, in_dark])

	G.equip(third, "off_hand")
	_burn(burn * 0.3)
	var left := int(G.item(third).condition["durability_hits"])
	var d := G.ledger.to_slot_save_dict(lv.local_slot)
	var row: Dictionary = (d.get("items", {}) as Dictionary).get(RealmRng.to_hex64(third), {})
	var back := ItemModel.new()
	if not row.is_empty():
		back.from_save_dict(row)
	_ok("CL7", left < 80 and int(back.condition["durability_hits"]) == left, "%d of 100 left, and as many in the save" % left)
	print("SUMMARY test_carried_light: %d passed, %d failed" % [_p, _f])
	lv.queue_free()
	await _phys(3)
	quit(int(_f > 0))
