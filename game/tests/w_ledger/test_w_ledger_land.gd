extends SceneTree
## Cloud W one inventory, lane N land (docs/cloud/z/OWNERS.md "One inventory"): the creel and the land's tools are in
## the ItemLedger. Played from New Journey by the buttons a player clicks (game/tests/qa/qa_play_common.gd: "A
## Merchant's Life", seed typed), walked to the mill race, the interact key pressed, the card's buttons clicked,
## nights slept at the Flagon, F5/F9 through Input.parse_input_event.
##   L1 TOOL     the rod bought at the race is a thing in the pack: an ItemLedger item the K sheet's pack shows;
##               the land's record keeps no tool of its own; has_tool reads the ledger (the rod put in a chest does
##               not fish)
##   L2 CATCH    casting lands fish as Meat & Fish stacks in the ledger marked with the tick they were caught (src
##               n_land); the purse counts them; FarmingFishingSim's creel keeps no second copy
##   L3 SALT     salting moves the fish from the fresh stack to a salted one (same tick), nothing added or lost
##   L4 SPOIL    after the nights a fresh fish has spoilt (ItemLedger.compute_item_freshness on its fresh_tick) and
##               is thrown out of the ledger and the purse; the salted fish keep
##   L5 SAVE     F5/F9: the rod and the creel's stacks (salted, fresh_tick) come back from the ledger's own save
##   L6 SELL     the produce buyer sells the catch: the purse grows, the fish leave the ledger
##   L7 MIGRATE  an old save's shape (tools in valley_land, fish in the livelihoods' fish_creel, the purse already
##               counting them) moves into the ledger once on load: the tool is a thing, the fish are re-marked
##               stacks (not counted twice), the old places are empty
##   L8 PLANTED  a fish left in FarmingFishingSim's creel beside the ledger (the old double store) is caught by the
##               one-place check; a record that still holds the rod is caught by the record check
##   godot --headless --path game --script res://tests/w_ledger/test_w_ledger_land.gd   (exit = failures)
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	var ln := "[%s] %s%s" % [gid, title, ("" if d == "" else " -- " + d.left(600))]
	if cond:
		_passed += 1
		print("  [PASS] " + ln)
	else:
		_failed += 1
		printerr("  [FAIL] " + ln)


func _land() -> ValleyLand:
	return ValleyLand.of(p.v)


func _led() -> ItemLedger:
	return p.v.session.m9_world.item_ledger


func _slot() -> int:
	return p.v.local_slot


## The slot's Meat & Fish stacks on the body: [{key, count, freshness_state, fresh_tick?, src?}].
func _fish_rows() -> Array:
	var out: Array = []
	for r: Dictionary in _led().goods_rows(_slot()):
		if String(r.get("id", "")) == "meat_fish":
			out.append(r)
	return out


func _sim_creel() -> Array:
	return p.v.session.livelihoods.farming_fishing.ensure_slot(_slot()).get("fish_creel", []) as Array


## One place: no fish in the sim's creel while the ledger holds the catch, and the purse's Meat & Fish equals the
## ledger's honest stacks. "" when it holds; the fault otherwise.
static func one_place_fault(sim_creel: Array, ledger_meat: int, purse_meat: int) -> String:
	if not sim_creel.is_empty():
		return "a second creel: %d fish in FarmingFishingSim beside the ledger" % sim_creel.size()
	if ledger_meat != purse_meat:
		return "the purse counts %d Meat & Fish, the ledger holds %d" % [purse_meat, ledger_meat]
	return ""


static func record_fault(rec: Dictionary) -> String:
	return "the land's record still holds tools %s" % str(rec["tools"]) if rec.has("tools") else ""


func _one_place() -> String:
	return one_place_fault(_sim_creel(), _led().goods_count(_slot(), "meat_fish", "", 0), p.v.session.surfaces.goods_of(_slot(), &"meat_fish"))


## Walks to the place `id`, a step back from it on its own ground, faces it and presses E. True when its card is up.
func _open(id: String) -> bool:
	var land := _land()
	var at := land.place_pos(id)
	var back := Vector3(0.0, 0.0, 1.2)
	for dir: Vector3 in [Vector3(0, 0, 1.2), Vector3(1.2, 0, 0), Vector3(0, 0, -1.2), Vector3(-1.2, 0, 0)]:
		var q := at + dir
		if absf(p.v.world.ground_y_at(q.x, q.z) - at.y) < 0.6:
			back = dir
			break
	await p.run_to(at + back)
	p.v.player_actor.face_yaw = atan2(-back.x, -back.z)
	p.v.player_actor.rotation.y = p.v.player_actor.face_yaw
	p.v.player_ctrl.cam_yaw = p.v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await p.frames(3)
	await p.press(&"interact")
	await p.frames(2)
	return land.card_open() and land._card_place == id


## Clicks the card's button for `choice_id`. The choice's result.
func _click(choice_id: String) -> Dictionary:
	var land := _land()
	var i := land.choice_index(choice_id)
	if i < 0:
		return {"ok": false, "line": "not offered: " + choice_id}
	var b := land.card().choice_button_at(i)
	if b == null:
		return {"ok": false, "line": "no button"}
	land.last_result = {}
	b.pressed.emit()
	await p.frames(2)
	return land.last_result


func _leave() -> void:
	if _land().card_open():
		await _click("leave")
	await p.close_all()


func _rest_breath(need: float) -> void:
	var end := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end:
		var vt := p.v.player_actor.vitals
		if vt == null or (vt.stamina >= need and vt.winded <= 0.0):
			return
		await process_frame


## Casts until `want` fish more are in the creel (or `tries` casts). Fish landed.
func _cast_for(want: int, tries: int) -> int:
	var land := _land()
	var got := 0
	var n := 0
	while got < want and n < tries:
		await _rest_breath(10.0)
		var r := await _click("cast")
		n += 1
		got += int(r.get("caught", 0))
	return got


func _run() -> void:
	print("== cloud W ledger, lane N land: the creel and the tools in the one inventory ==")
	p = QP.new(self, "w_ledger_land")
	var b: Dictionary = await p.boot("trade")
	_gate("BOOT", bool(b.get("ok", false)), "New Journey by the buttons: the valley is up", b.get("status", ""))
	if not bool(b.get("ok", false)):
		_finish()
		return
	var slot := _slot()
	var s := p.v.session
	var land := _land()

	# L1 TOOL
	var opened := await _open("fishing")
	_gate("L1", opened and land.choice_index("buy:rod") >= 0, "the race's card opens and offers a rod", land._card_place)
	var purse0 := p.purse()
	var r := await _click("buy:rod")
	var rod := land.tool_item(slot, "rod")
	var on_sheet := false
	for c: Dictionary in CharacterInventoryModel.new(s, slot).pack_cards():
		if rod != null and String(c.get("title", "")) == rod.display_name:
			on_sheet = true
	_gate("L1", bool(r.get("ok", false)) and rod != null and rod.base_id == "kit.fishing_rod" and p.purse() == purse0 - int(ValleyLand.tool_row("rod")["price_cp"]),
		"the rod is bought from the purse and is an ItemLedger item", "%s purse %d -> %d item %s" % [String(r.get("line", "")), purse0, p.purse(), rod.display_name if rod != null else "none"])
	_gate("L1", on_sheet, "the K sheet's pack shows the rod")
	_gate("L1", record_fault(land.slot_state(slot)) == "" and land.has_tool(slot, "rod"), "the land's record keeps no tool; has_tool reads the ledger", str(land.slot_state(slot)))
	if rod != null:
		_led().ensure_away(slot, "w_test_chest", {"at": "race"})
		var away := _led().submit_command(slot, "put_away", {"item_id": rod.item_id, "container_id": "w_test_chest"})
		var gone := not land.has_tool(slot, "rod")
		_led().submit_command(slot, "take_up", {"item_id": rod.item_id})
		_gate("L1", bool(away.get("ok", false)) and gone and land.has_tool(slot, "rod"), "a rod left in a chest does not fish; taken up again it does", str(away))
	await _leave()

	# L2 CATCH
	opened = await _open("fishing")
	var caught := await _cast_for(1, 24)
	var rows := _fish_rows()
	var marked := 0
	for fr: Dictionary in rows:
		if fr.has("fresh_tick"):
			marked += int(fr["count"])
	_gate("L2", caught >= 1 and marked >= caught and land.creel_count(slot) == marked, "the catch is Meat & Fish in the ledger, marked with its caught tick",
		"caught %d rows %s" % [caught, str(rows)])
	_gate("L2", _one_place() == "", "one place: no second creel in FarmingFishingSim; the purse counts the ledger's fish", _one_place())

	# L3 SALT
	var n_before := _led().goods_count(slot, "meat_fish")
	var tick_before := -1
	for fr2: Dictionary in _fish_rows():
		if String(fr2.get("freshness_state", "")) == "fresh" and fr2.has("fresh_tick"):
			tick_before = int(fr2["fresh_tick"])
	var p1 := p.purse()
	r = await _click("salt")
	var salted := 0
	var salted_tick := -2
	for fr3: Dictionary in _fish_rows():
		if String(fr3.get("freshness_state", "")) == "salted":
			salted += int(fr3["count"])
			salted_tick = int(fr3.get("fresh_tick", -3))
	_gate("L3", bool(r.get("ok", false)) and salted == int(r.get("salted", -1)) and salted >= 1 and salted_tick == tick_before and _led().goods_count(slot, "meat_fish") == n_before
		and p.purse() == p1 - salted, "salting moves the fish to a salted stack with the same tick; none added or lost; a copper a fish",
		"%s rows %s" % [String(r.get("line", "")), str(_fish_rows())])
	# The K page's "salt the catch" (its button calls the model with the page's first catch): one fresh fish of the
	# ledger, salted for the same copper; with none fresh the button has nothing to name and the order is refused.
	var page := HomesteadFamilyModel.new(p.v.session, slot)
	var none: int = Specs._first_catch(_creel_card(page))
	var refused := page.fish_salt(ValleyLand.LEDGER_CATCH)
	land._land_catch(slot, 1)
	var pid: int = Specs._first_catch(_creel_card(page))
	var p3 := p.purse()
	page.fish_salt(pid)
	_gate("L3", none == 0 and not bool((refused.get("result", refused) as Dictionary).get("ok", true)) and pid == ValleyLand.LEDGER_CATCH and land._unsalted(slot) == 0
		and land.creel_count(slot) == marked + 1 and p.purse() == p3 - 1 and _one_place() == "",
		"the K page's button salts a fresh fish of the ledger too, and is off when none is fresh",
		"none %d refused %s id %d fresh %d creel %d purse %d -> %d" % [none, str(refused).left(120), pid, land._unsalted(slot), land.creel_count(slot), p3, p.purse()])
	salted += 1
	# one more, left fresh, to spoil
	var fresh_more := await _cast_for(1, 24)
	print("  (info) a second, fresh catch: %d; rows %s" % [fresh_more, str(_fish_rows())])
	await _leave()

	# L4 SPOIL: two nights
	var day0 := land._day()
	await p.sleep_flagon()
	await p.idle(1.0)
	var after_one := _fish_rows()
	var salted_kept := 0
	for fr4: Dictionary in after_one:
		if String(fr4.get("freshness_state", "")) == "salted":
			salted_kept += int(fr4["count"])
	_gate("L4", land._day() > day0 and salted_kept == salted, "a night: the salted fish keep", "day %d -> %d rows %s" % [day0, land._day(), str(after_one)])
	await p.sleep_flagon()
	await p.idle(1.0)
	var fresh_left := 0
	salted_kept = 0
	for fr5: Dictionary in _fish_rows():
		if String(fr5.get("freshness_state", "")) == "fresh" and fr5.has("fresh_tick"):
			fresh_left += int(fr5["count"])
		elif String(fr5.get("freshness_state", "")) == "salted":
			salted_kept += int(fr5["count"])
	_gate("L4", (fresh_more == 0 or fresh_left == 0) and salted_kept == salted and _one_place() == "",
		"two nights: the fresh fish has spoilt and left the ledger and the purse; the salted keep", "fresh %d salted %d rows %s %s" % [fresh_left, salted_kept, str(_fish_rows()), _one_place()])

	# L5 SAVE
	var rows_saved := str(_fish_rows())
	var rod_id := rod.item_id if rod != null else -1
	await p.press(&"quick_save")
	await p.frames(4)
	await p.press(&"quick_load")
	await p.frames(12)
	p.v = p.launcher.active_world as LivingValley
	land = _land()
	var rod2 := land.tool_item(_slot(), "rod")
	_gate("L5", rows_saved == str(_fish_rows()) and rod2 != null and rod2.item_id == rod_id and land.has_tool(_slot(), "rod"),
		"F5/F9: the rod and the creel's stacks come back from the ledger", "%s vs %s rod %s" % [rows_saved, str(_fish_rows()), str(rod2)])
	_gate("L5", _one_place() == "" and record_fault(land.slot_state(_slot())) == "", "after the load the catch is still in one place", _one_place())

	# L6 SELL
	opened = await _open("buyer")
	var have := s.surfaces.goods_of(_slot(), &"meat_fish")
	var p2 := p.purse()
	r = await _click("sell:meat_fish")
	_gate("L6", opened and have >= 1 and bool(r.get("ok", false)) and p.purse() > p2 and _led().goods_count(_slot(), "meat_fish") == 0 and land.creel_count(_slot()) == 0,
		"the buyer takes the catch: the purse grows, the fish leave the ledger", "%s have %d purse %d -> %d rows %s" % [String(r.get("line", "")), have, p2, p.purse(), str(_fish_rows())])
	await _leave()

	# L7 MIGRATE: an old save's shape goes through the land's load path (the adapter's staged slot, then build).
	var sl := _slot()
	var ad := ValleyLandSave.adapter_of(p.v.session)
	var old := ValleyLandSave.make_slot(land._ensure_slot(sl))
	old["tools"] = {"rod": 1, "pick": 1}
	var creel := _sim_creel()
	creel.append({"catch_id": 901, "fish_id": "brook_trout", "name": "Brook Trout", "weight_kg": 0.6, "value_cp": 8,
		"freshness": 0.9, "salted": false, "spoiled": false, "caught_day": land._day()})
	creel.append({"catch_id": 902, "fish_id": "brook_trout", "name": "Brook Trout", "weight_kg": 0.5, "value_cp": 7,
		"freshness": 0.6, "salted": true, "spoiled": false, "caught_day": land._day()})
	p.v.session.surfaces.credit_goods(sl, &"meat_fish", 2)     # the old purse counted the creel's fish already
	p.v.session.purse.reconcile(sl)
	var meat_old := p.v.session.surfaces.goods_of(sl, &"meat_fish")
	var fault_old := _one_place()
	ad.begin_staged_load()
	var fr_res := ad.from_dict(sl, JSON.parse_string(JSON.stringify(old)))
	land.build(land.world, false)
	var pick := land.tool_item(sl, "pick")
	var marked2 := 0
	var salted2 := 0
	for fr6: Dictionary in _fish_rows():
		if fr6.has("fresh_tick"):
			marked2 += int(fr6["count"])
			if String(fr6.get("freshness_state", "")) == "salted":
				salted2 += int(fr6["count"])
	_gate("L7", bool(fr_res.get("ok", false)) and pick != null and land.tool_item(sl, "rod") != null and record_fault(land.slot_state(sl)) == "",
		"an old save's tools become things in the pack, once (the rod already there is not made twice)", "%s rec %s" % [str(fr_res), str(land.slot_state(sl))])
	var rods := 0
	for it: ItemModel in _led().list_items(sl):
		if it.base_id == "kit.fishing_rod":
			rods += 1
	_gate("L7", rods == 1, "one rod in the pack after the migration", "rods=%d" % rods)
	_gate("L7", marked2 == 2 and salted2 == 1 and p.v.session.surfaces.goods_of(sl, &"meat_fish") == meat_old and _one_place() == "",
		"an old creel's fish are re-marked ledger stacks (one salted), counted once by the purse; the sim's creel is empty",
		"marked %d salted %d meat %d -> %d %s" % [marked2, salted2, meat_old, p.v.session.surfaces.goods_of(sl, &"meat_fish"), _one_place()])
	land.build(land.world, false)
	_gate("L7", land.creel_count(sl) == 2 and _led().goods_count(sl, "meat_fish") == meat_old, "a second build moves nothing again", str(_fish_rows()))

	# L8 PLANTED
	_gate("L8", fault_old != "", "the one-place check catches the old double store (fish in the sim beside the ledger)", fault_old)
	_gate("L8", one_place_fault([], 3, 5) != "", "the one-place check catches a purse that counts other fish than the ledger")
	_gate("L8", record_fault({"tools": {"rod": true}}) != "", "the record check catches a tool kept in the land's record")
	_finish()


func _finish() -> void:
	print("W LEDGER LAND: %d passed, %d failed" % [_passed, _failed])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await process_frame
	await process_frame
	quit(_failed)


func _creel_card(m: HomesteadFamilyModel) -> Dictionary:
	for c: Dictionary in m.farm_cards():
		if String(c.get("card_kind", "")) == "creel":
			return c
	return {}
