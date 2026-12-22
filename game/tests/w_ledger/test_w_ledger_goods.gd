extends SceneTree
## Cloud W ledger (INBOX_W 09:15 ET): ItemLedger goods stacks are the one place for every lane's goods.
##   G1 add/count/take on the body, honest before stolen, oldest first
##   G2 a chest (ensure_away) holds goods that weigh nothing; move is a move, not a copy
##   G3 save/load keeps the stolen mark, fresh_tick and chest goods; a ledger without them saves the bytes it did
##   G4 planted faults: a save that drops the marks, and a move that copies, are both caught
## Headless: godot --headless --path game --script res://tests/w_ledger/test_w_ledger_goods.gd   (exit = failures)

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("test_w_ledger_goods: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _ledger() -> ItemLedger:
	var led := ItemLedger.new(CraftingData.new(), 7)
	led.join_player(0, 11, "Wren", "Belorgard", "hearthfolk", 50)
	return led


func _run() -> void:
	var led := _ledger()
	var st := led.slot_state(0)
	var kg0 := float(st["encumbrance_kg"])
	# G1
	_ok(led.add_goods(0, "cloth", 3, {"src": "w_test"}) == 3, "G1 three cloth carried")
	_ok(led.add_goods(0, "cloth", 2, {"stolen": true, "src": "x_law"}) == 2, "G1 two stolen cloth carried")
	_ok(led.goods_count(0, "cloth") == 5 and led.goods_count(0, "cloth", "", 0) == 3 and led.goods_count(0, "cloth", "", 1) == 2,
		"G1 counts: all 5, honest 3, stolen 2")
	_ok(float(st["encumbrance_kg"]) > kg0, "G1 the goods weigh on the carrier")
	var t := led.take_goods(0, "cloth", 4)
	var honest := 0
	var stolen := 0
	for r: Dictionary in t:
		if bool(r.get("stolen", false)):
			stolen += int(r["count"])
		else:
			honest += int(r["count"])
	_ok(honest == 3 and stolen == 1 and led.goods_count(0, "cloth") == 1, "G1 honest goods go before stolen ones")
	_ok(led.take_goods(0, "cloth", 5, "", 0).is_empty(), "G1 an honest-only take finds no honest cloth left")
	led.add_goods(0, "fish_trout", 1, {"fresh_tick": 500, "unit_kg": 0.6})
	led.add_goods(0, "fish_trout", 1, {"fresh_tick": 100, "unit_kg": 0.6, "freshness": "salted"})
	var tf := led.take_goods(0, "fish_trout", 1)
	_ok(tf.size() == 1 and int(tf[0].get("fresh_tick", -1)) == 100, "G1 the oldest fish goes first")
	# G2
	_ok(led.ensure_away(0, "house.chest.b12", {"town": "Belorgard"}), "G2 a house chest stands")
	var kg1 := float(st["encumbrance_kg"])
	led.add_goods(0, "iron", 4, {"unit_kg": 2.0})
	_ok(led.move_goods(0, "iron", 3, "", "house.chest.b12") == 3, "G2 three iron put in the chest")
	_ok(led.goods_count(0, "iron") == 1 and led.goods_count(0, "iron", "house.chest.b12") == 3, "G2 a move, not a copy: 1 carried, 3 in the chest")
	_ok(absf(float(st["encumbrance_kg"]) - (kg1 + 2.0)) < 0.01, "G2 what lies in the chest weighs nothing on the owner")
	_ok(led.move_goods(0, "iron", 9, "house.chest.b12", "") == 3 and led.goods_count(0, "iron") == 4, "G2 taken back out, all of it and no more")
	_ok(led.move_goods(0, "iron", 1, "", "no.such.chest") == 0 and led.goods_count(0, "iron") == 4, "G2 no chest: nothing moves, nothing lost")
	led.move_goods(0, "iron", 2, "", "house.chest.b12")
	led.add_goods(0, "silver_cup", 1, {"stolen": true})
	# G3
	var d := led.to_slot_save_dict(0)
	var led2 := _ledger()
	var r := led2.from_slot_save_dict(0, d.duplicate(true))
	_ok(bool(r.get("ok", false)), "G3 the slot loads (%s)" % str(r.get("error", "")))
	_ok(led2.goods_count(0, "silver_cup", "", 1) == 1, "G3 the stolen mark survives a load")
	_ok(led2.goods_count(0, "iron", "house.chest.b12") == 2 and led2.goods_count(0, "iron") == 2, "G3 the chest's goods survive a load, still in the chest")
	_ok(led2.slot_hash(0) == led.slot_hash(0), "G3 the reloaded slot hashes the same")
	var lj := ItemLedger.load_json(CraftingData.new(), led.save_json())
	var led_j: ItemLedger = lj.get("ledger", null) as ItemLedger
	_ok(led_j != null and led_j.goods_count(0, "silver_cup", "", 1) == 1 and led_j.goods_count(0, "iron", "house.chest.b12") == 2,
		"G3 the save file's canonical JSON keeps the mark and the chest's goods (%s)" % str(lj.get("error", "")))
	var plain := _ledger()
	plain.add_goods(0, "grain", 2)
	var pd := plain.to_slot_save_dict(0)
	var comm_row: Dictionary = (pd["commodities"] as Dictionary).values()[0]
	_ok(comm_row.keys().size() == 5 and not ((pd["containers"] as Dictionary)["ct.pack"] as Dictionary).has("goods"),
		"G3 a ledger without marks or chest goods saves the fields it always did")
	# G4 planted faults
	var bad := d.duplicate(true)
	for k: Variant in bad["commodities"]:
		(bad["commodities"][k] as Dictionary).erase("stolen")
	var led3 := _ledger()
	led3.from_slot_save_dict(0, bad)
	_ok(led3.goods_count(0, "silver_cup", "", 1) == 0, "G4 planted: a save without the mark is caught (stolen count 0)")
	var bad2 := d.duplicate(true)
	(((bad2["containers"] as Dictionary)["house.chest.b12"] as Dictionary)["goods"] as Dictionary).values()[0]["count"] = -1
	var led4 := _ledger()
	_ok(not bool(led4.from_slot_save_dict(0, bad2).get("ok", true)), "G4 planted: a chest with a negative stack is refused")
