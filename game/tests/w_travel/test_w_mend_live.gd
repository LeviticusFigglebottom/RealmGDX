extends SceneTree
## Cloud W: worn gear mended at the forge, by his own hand or the smith's (docs/cloud/w/reach/craft.md section 7; spec P26).
## Played as QA plays: New Journey, the life whose card lists a notched spear, the body walked to the forge, E, card rows.
##   MD1  gear wears where he walks: the spear he owns is worn, its tag says so and it bites less; a blow wears it on
##   MD2  the forge's card offers the mending; without iron his own hand can do nothing; with a bar it can
##   MD3  mended himself: slips of iron, an hour, cheaper than the smith; back to what his hand can do, not to its make; it
##        bites as a sound one in his hand; practice grows and brings the reach up, never above the make
##   MD4  the smith makes it whole for coin; planted: a smith who forgets to charge is caught by the same check
##   MD5  F5, F9: the wear, the mend and the slips left are as they were saved
##   MD6  mending to sell never pays, for any weapon there is; a broken one only the smith remakes; a whetstone keeps an edge
##        and does not mend a worn blade
##   godot --headless --path game --script res://tests/w_travel/test_w_mend_live.gd
const TC := preload("res://tests/w_travel/w_table_common.gd")

var p: TC
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_passed += int(good)
	_failed += int(not good)
	print("  [%s] [%s] %s%s" % ["PASS" if good else "FAIL", id, what, ("  -- " + detail) if detail != "" else ""])


func _sc() -> StationCraft:
	return StationCraft.of(p.v.session)


func _iron() -> int:
	return p.v.session.surfaces.goods_of(p.v.local_slot, &"iron")


func _last() -> Dictionary:
	return _sc().last_by_slot.get(p.v.local_slot, {})


## The harm the weapon in his hand does, as the fight reads it.
func _bite() -> float:
	return float((p.v.weapon_loadout.get_active_slot_data() as Dictionary).get("quality_mult", -1.0))


## The forge's card at its mending page.
func _mending() -> bool:
	if not await p.station("forge"):
		return false
	await p.click_choice(["mend:open"])
	return not p.row("mend:back").is_empty()


static func _paid(before: int, after: int, price: int) -> bool:
	return price > 0 and before - after == price


func _run() -> void:
	p = TC.new(self, "mend")
	var b: Dictionary = await p.boot_life("", "Notched Spear")
	if not bool(b.get("ok", false)):
		_ok("MD0", false, "the life with the notched spear begins", str(b))
		quit(1)
		return
	var slot := p.v.local_slot
	await p.sleep_flagon()
	var spear: ItemModel = null
	for it: ItemModel in p.ledger().list_items(slot):
		if it.display_name.containsn("notched spear"):
			spear = it
	_ok("MD1", spear != null and String(spear.condition["state"]) == "worn", "the spear his life left him is worn", "%s, purse %d" % [spear.condition if spear != null else {}, p.purse()])
	if spear == null:
		await _finish()
		return
	var id := spear.item_id
	var make := int(spear.condition["max_durability_hits"])
	var bite0 := float(GearCatalog.moveset(spear)["base_damage"])
	var lo0 := _bite()
	var h0 := int(spear.condition["durability_hits"])
	p.v.valley_gear.on_blow_landed()                     # what LivingValley._on_combat_hit calls for a blow that lands on a foe
	_ok("MD1", int(spear.condition["durability_hits"]) == h0 - 1 and p.v.valley_gear.gear.in_hand() == spear, "a landed blow wears it on", "%d of %d" % [spear.condition["durability_hits"], make])

	var up := await _mending()
	_ok("MD2", up and String(p.row("mend:next").get("text", "")).containsn("notched spear") and _iron() == 0 and not bool(p.row("mend:self").get("on", true)), "the forge's card: the worn spear; no iron, no mending by hand", str(p.read_card().get("choices", [])))
	var smith_cp := MendRules.smith_price(spear, float(_sc().town_cost(p.v.session, {"goods": {"iron": 1}, "flora": {}})) / 8.0)
	var slip_cp := float(_sc().town_cost(p.v.session, {"goods": {"iron": 1}, "flora": {}})) / 8.0
	# He earns the iron: the smithy's own day labour until he can pay for a bar (the Market page's command).
	var price := p.v.session.surfaces.buy_price(&"iron")
	var shifts := 0
	while p.purse() < price + smith_cp + 5 and shifts < 12:
		p.v.session.submit_sim_command(slot, &"work_shift", {"workplace": "smithy"})
		shifts += 1
		await p.sleep_flagon()
	p.v.session.submit_sim_command(slot, &"buy", {"item": "iron", "qty": 1})
	_ok("MD2", _iron() == 1, "a bar of iron, earned and bought", "%d shifts, iron %d, purse %d" % [shifts, _iron(), p.purse()])

	await _mending()
	var hint := String(p.row("mend:self").get("hint", ""))
	var reach := MendRules.reach_of(_sc().hand_of(p.v.session, slot, "forge"))
	var skill0 := _sc().skill_of(slot, "forge")
	var c0 := p.purse()
	var t0 := p.fine_tick()
	await p.click_choice(["mend:self"])
	var note := String(p.read_card().get("notice", ""))
	var left := MendRules.share_left(spear)
	_ok("MD3", bool(_last().get("ok", false)) and _iron() == 0 and int(_last().get("slips_left", 0)) == 7 and p.purse() == c0 and p.fine_tick() - t0 >= 50, "mended by his own hand: slips of a bar and an hour", "%s | %s" % [hint, note])
	_ok("MD3", absf(left - reach) < 0.01 and left < 0.99 and note.contains("mended"), "to what his hand can do, not to its make", "%.2f of its make, reach %.2f" % [left, reach])
	_ok("MD3", slip_cp < float(smith_cp), "cheaper than the smith", "a slip %.1f, the smith %d" % [slip_cp, smith_cp])
	await p.close_all()
	await p.frames(4)
	_ok("MD3", float(GearCatalog.moveset(spear)["base_damage"]) > bite0 and _bite() > lo0, "it bites as a sound one in the hand again", "damage %.1f -> %.1f, loadout %.2f -> %.2f" % [bite0, GearCatalog.moveset(spear)["base_damage"], lo0, _bite()])
	_ok("MD3", _sc().skill_of(slot, "forge") > skill0 and MendRules.reach_of(55.0) > reach and MendRules.reach_of(100.0) <= 1.0, "practice brings the reach up, never above the make", "%.2f, %.2f, %.3f" % [reach, MendRules.reach_of(55.0), MendRules.reach_of(100.0)])

	# ---- saved here
	p.v.quick_save_base = OS.get_user_data_dir().path_join("w_mend.rlmsav")
	await p.press(&"quick_save")
	await p.frames(4)

	# ---- the smith, honest and planted
	await _mending()
	var asks := MendRules.smith_price(spear, slip_cp)
	c0 = p.purse()
	await p.click_choice(["mend:smith"])
	var c1 := p.purse()
	note = String(p.read_card().get("notice", ""))
	_ok("MD4", _paid(c0, c1, int(_last().get("paid_cp", 0))) and int(spear.condition["durability_hits"]) == make and int(spear.condition["max_durability_hits"]) == make and note.contains("smith"), "the smith makes it whole for coin", "%d -> %d, asked %d: %s" % [c0, c1, asks, note])
	await p.close_all()
	await p.press(&"quick_load")
	await p.frames(30)
	var back := p.ledger().get_item(slot, id)
	_ok("MD5", back != null and absf(MendRules.share_left(back) - left) < 0.01 and back.condition.has(MendRules.PATCHED) and int(_sc().slips_by_slot.get(slot, 0)) == 7, "F5 and F9: the wear, his own mend and the slips are as saved", "%s, slips %s" % [back.condition if back != null else {}, _sc().slips_by_slot])
	await _mending()
	StationCraft.planted_free_mend = true
	c0 = p.purse()
	await p.click_choice(["mend:smith"])
	StationCraft.planted_free_mend = false
	_ok("MD4", bool(_last().get("ok", false)) and not _paid(c0, p.purse(), int(_last().get("paid_cp", 0))), "planted: a smith who forgets his coin is caught", "%d -> %d" % [c0, p.purse()])
	await p.close_all()

	_rules(back, slip_cp)
	await _finish()


## MD6: the rules over every weapon there is, on things made for the purpose (not played).
func _rules(own: ItemModel, slip_cp: float) -> void:
	var led := p.ledger()
	var worst := -1.0e9
	var worst_id := ""
	var n := 0
	for w: Dictionary in CombatData.combat("weapons").get("weapons", []):
		for used: float in [0.45, 0.75, 1.0]:
			var it := GearMaker.make(led.data, String(w["id"]), GearMaker.context(p.v.session, 7, "rich", 600 + n), {"tier": "steel"})
			if it == null:
				continue
			n += 1
			it.condition["durability_hits"] = int(float(it.condition["max_durability_hits"]) * (1.0 - used))
			it.condition["state"] = "broken" if used >= 1.0 else ("damaged" if used >= 0.7 else "worn")
			var pays0 := float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS * ItemTrade.PAYS_INDEX_MAX
			var cost := MendRules.smith_price(it, slip_cp)
			it.repair(1, "a smith", "x", 1, 1, 1.0, true)
			var gain := float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS * ItemTrade.PAYS_INDEX_MAX - pays0 - float(cost)
			if gain > worst:
				worst = gain
				worst_id = "%s at %.2f" % [w["id"], used]
	_ok("MD6", n > 20 and worst <= 0.0, "paid mending to sell never pays", "%d pieces, best %s: %.1f copper" % [n, worst_id, worst])
	var g := p.v.valley_gear.gear
	own.condition["durability_hits"] = int(own.condition["max_durability_hits"] * 0.5)
	own.condition["state"] = "worn"
	var r := g.submit.call(&"repair_item", {"item_id": own.item_id}) as Dictionary
	_ok("MD6", not bool(r.get("ok", true)) and String(r.get("error", "")).contains("forge"), "a whetstone (his ledger's Mend too) does not mend a worn blade", str(r))
	own.condition["durability_hits"] = int(own.condition["max_durability_hits"] * 0.8)
	own.condition["state"] = "sound"
	r = g.submit.call(&"repair_item", {"item_id": own.item_id})
	_ok("MD6", bool(r.get("ok", false)) and MendRules.has_stone(led, p.v.local_slot), "it keeps the edge of one in good order", str(r))
	own.condition["durability_hits"] = 0
	own.condition["state"] = "broken"
	var by_hand := p.v.session.submit_sim_command(p.v.local_slot, &"station_mend", {"station": "forge", "item_id": own.item_id, "by": "self"}).get("result", {}) as Dictionary
	var by_smith := p.v.session.submit_sim_command(p.v.local_slot, &"station_mend", {"station": "forge", "item_id": own.item_id, "by": "smith"}).get("result", {}) as Dictionary
	_ok("MD6", String(by_hand.get("error", "")) == "broken" and (bool(by_smith.get("ok", false)) or String(by_smith.get("error", "")) == "short of coin"), "a broken one is the smith's to remake, not his", "%s; %s" % [by_hand, by_smith])


func _finish() -> void:
	print("W MEND: %d passed, %d failed" % [_passed, _failed])
	await p.close_journey()
	await process_frame
	quit(1 if _failed > 0 else 0)
