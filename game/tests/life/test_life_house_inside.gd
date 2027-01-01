extends SceneTree
## Cloud X, A39 / P15 / G156: the house one buys is a house one goes into. From New Journey, by player commands (walk,
## face, the interact key, the cards' buttons, the wait key, quick save and quick load).
##   HI0  New Journey boots; the three houses of the walked town and every house for sale in the towns of the country (grown here as
##        they grow when he comes near) have an inside with a bed, a chest and a hearth
##   HI0p planted fault: a house grown without its room (as they all were) is caught by HI0's question
##   HI1  planted fault: before it is bought the door is shut: his body pushed at the doorway stops on the step
##   HI2  bought at its door, E there takes him in: he stands on the floor and can walk on
##   HI3  on the free floor E furnishes: three pieces bought and each set down where he looks; the purse pays, they stand
##   HI4  planted fault: a piece does not go into the way to the door, nor on another piece: the words say so, nothing is set
##   HI5  the pieces are solid; one is moved, one is put by and set out again without paying twice
##   HI6  the chest: money in; three pieces standing make the house fit to let (the deed beside the door)
##   HI7  his bed: asleep to first light in the room
##   HI8  F5 / F9 in the room: he stands in it, the pieces where they stood, the chest as it was
##   HI9  out by the key at the doorway and in again; the money out of the chest
##   HI10 planted fault: a save without the furniture is told apart by HI8's question
##   HI11 Orchard End and Alden's Cottage: in, a piece set down, out again
##   HI12 the ledger's civic page offers no house without a door; planted: the deed roll itself names some
##   HI13 the will: at the hearth he names the younger child; after his death that child plays on in the house, the
##        furniture and the chest with it; planted: without the will it is the elder
## Staged by code, said here: the price of the houses and the standing Orchard End asks (days of work and deeds); the
## deed of Alden's Cottage (test_life_inheritance earns it); the two children (test_n_family_e2e courts, weds and waits
## for them); the death (hand_on, "permadeath": the call the family makes at it). Inside the house he is set down at
## the piece or spot he uses, not walked there.
## Run: godot --headless --path game --script res://tests/life/test_life_house_inside.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var _orphans0 := 0
var v: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _homes() -> ValleyHomes:
	return ValleyHomes.of(v.session)


func _life() -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


func _frame(site: String) -> Dictionary:
	return _life().room.frame(v, site)


func _is_bare(site: String) -> bool:
	var fr := _frame(site)
	return fr.is_empty() or not ["bed", "chest", "hearth"].all(func(k: String) -> bool: return ValleyHouseRoom.look_at_kind(fr, k).is_finite())


func _use() -> void:
	await LJ.press(self, v, &"interact")
	await _frames(2)


func _card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(2)
	return ok


func _credit(up_to: int) -> void:
	_homes().purse_move(v.local_slot, up_to - _homes().purse_of(v.local_slot))


func _go_door(hs: Dictionary) -> void:
	await LJ.out_of_house(self, v, hs)
	await LJ.walk_to(self, v, ValleyHomesLife.door_point(hs), 0.9)
	LJ.face(v, hs["door"] as Vector3)
	await physics_frame


## Pushes his own body `m` metres along `dir` through whatever stands there; how far it came.
func _push(dir: Vector3, m: float) -> float:
	var a := v.player_actor.global_position
	for _i in int(m / 0.05):
		v.player_actor.move_and_collide(dir * 0.05)
	var b := v.player_actor.global_position
	return Vector2(b.x - a.x, b.z - a.z).length()


func _at(f: Dictionary, q: Vector3, look: Vector3) -> void:
	v.world.teleport_player(v.player_actor, ValleyHouseRoom.to_world(f, q) + Vector3(0.0, 0.1, 0.0))
	v.player_actor.velocity = Vector3.ZERO
	LJ.face(v, v.player_actor.global_position + (f["side"] as Vector3) * look.x - (f["out"] as Vector3) * look.z)
	for _i in 6:
		await physics_frame


## Walks the free floor for a place where the words offer to set the piece in his arms down, and does it.
func _put_somewhere(f: Dictionary) -> bool:
	for zi in 14:
		for xi in 15:
			for look: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1)]:
				var q := Vector3(-2.8 + 0.4 * xi, 0.0, 0.8 + 0.4 * zi)
				if not ValleyHouseRoom.in_house(f, ValleyHouseRoom.to_world(f, q)) or not _stands(f, q):
					continue
				await _at(f, q, look)
				if LJ.prompt(v).contains("Set down"):
					await _use()
					return _life().room.held == ""
	return false


## A body has room at `q` on the ground floor.
func _stands(f: Dictionary, q: Vector3) -> bool:
	var s := CapsuleShape3D.new()
	s.radius = 0.28
	s.height = 1.6
	var p := PhysicsShapeQueryParameters3D.new()
	p.shape = s
	p.transform = Transform3D(Basis.IDENTITY, ValleyHouseRoom.to_world(f, q) + Vector3(0.0, 0.95, 0.0))
	p.collision_mask = 1
	p.exclude = [v.player_actor.get_rid()]
	return v.get_world_3d().direct_space_state.intersect_shape(p, 1).is_empty()


## Stands where E means the free floor, opens its card and takes `id`.
func _furnish(f: Dictionary, id: String) -> bool:
	for zi in 14:
		for xi in 15:
			var q := Vector3(-2.8 + 0.4 * xi, 0.0, 0.8 + 0.4 * zi)
			if not ValleyHouseRoom.in_house(f, ValleyHouseRoom.to_world(f, q)) or not _stands(f, q):
				continue
			await _at(f, q, Vector3(0, 0, 1))
			if LJ.prompt(v).contains("Furnish the room"):
				await _use()
				return await _card(id)
	return false


func _pieces(bid: int) -> Array:
	return _homes().pieces_of(v.local_slot, bid)


## Stands beside piece `i`, facing it, until the words are its own, and presses E.
func _to_piece(f: Dictionary, bid: int, i: int) -> bool:
	var r: Dictionary = _pieces(bid)[i]
	var c := Vector3(float(r["x"]), float(r["y"]), float(r["z"])) * 0.01
	var the := String(ValleyHomes.piece_def(String(r["k"]))["the"])
	for dist: float in [0.8, 1.0, 1.2]:
		for look: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var q := c - look * dist
			if not ValleyHouseRoom.in_house(f, ValleyHouseRoom.to_world(f, q)) or not _stands(f, Vector3(q.x, 0.0, q.z)):
				continue
			await _at(f, Vector3(q.x, 0.0, q.z), look)
			if LJ.prompt(v).contains("Move " + the):
				await _use()
				return true
	return false


func _wait_for_night() -> void:
	for _n in 14:
		if ValleyOrientation.may_sleep(v):
			return
		for down: bool in [true, false]:
			Input.parse_input_event(LJ.action_event(&"rest_wait", down))
			await _frames(2)
		await _card("wait_dusk" if LJ.card_ids(v).has("wait_dusk") else "wait_hour")


func _save_load() -> void:
	await LJ.press(self, v, &"quick_save")
	await _frames(4)
	await LJ.press(self, v, &"quick_load")
	await _frames(40)


func _run() -> void:
	_orphans0 = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_house_inside")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("HI0", false, "New Journey boots the valley", String(j.get("error", "")))
		await _end(j)
		return
	await _frames(40)
	var slot := v.local_slot
	var east := _homes().house("cottage_e")
	var bid := int(east["bid"])
	var country: Array = _homes().site_ids().filter(func(s: String) -> bool: return s.contains(":"))
	var kit: Object = v.world.region.sites_kit
	for site0: String in country:
		SettlementDoors.learn(_homes().house(site0)["part"], kit.call(&"prefab", _homes().house(site0)["part"]))
	ValleyHomesCountry.doors_again(_homes().houses, v.world)
	var bare: Array = _homes().site_ids().filter(_is_bare)
	_gate("HI0", _homes().site_ids().size() == 3 + country.size() and country.size() >= 3 and bare.is_empty(), "New Journey boots; each of the %d houses one can buy has an inside with a bed, a chest and a hearth" % _homes().site_ids().size(), "without: %s" % str(bare))
	if not country.is_empty():
		var one := _homes().house(country[0])
		var kept: Dictionary = one["inside"]
		one["inside"] = {}
		one["raised"] = false
		_life().room._frames.erase(country[0])
		_gate("HI0p", _is_bare(country[0]), "planted fault: a house without its room is caught")
		one["inside"] = kept
		one["raised"] = true
	if not bare.is_empty():
		await _end(j)
		return
	var f := _frame("cottage_e")

	# HI1
	await _go_door(east)
	await _frames(20)
	var shut0 := await _knock_through(f)
	_gate("HI1", _life().room.is_shut("cottage_e") and not shut0, "planted fault: a house that is for sale is not walked into", LJ.prompt(v))

	# HI2
	_credit(500)
	await _go_door(east)
	await _use()
	await _card("home_buy")
	await _frames(30)
	var pr := LJ.prompt(v)
	await _use()
	await _frames(20)
	var p := v.player_actor.global_position
	var inside := ValleyHouseRoom.in_house(f, p)
	var went := _push(-(f["out"] as Vector3), 0.6)
	_gate("HI2", _homes().owner_of(bid) == slot and pr.contains("Your home: Eastgate Cottage") and inside and LJ.card_ids(v).is_empty() and absf(p.y - (f["door"] as Vector3).y) < 0.5
		and went > 0.35 and not _life().room.is_shut("cottage_e"), "bought: E at the door takes him in, on the floor, and he walks on", "%s | %.2f m over the sill, %.2f m further" % [pr, p.y - (f["door"] as Vector3).y, went])

	# HI3
	var purse := _homes().purse_of(slot)
	var set_down := 0
	for kind: String in ["table", "bench", "barrel"]:
		if await _furnish(f, "room_buy:" + kind) and _life().room.held == kind and await _put_somewhere(f):
			set_down += 1
	await _frames(20)
	_gate("HI3", set_down == 3 and _pieces(bid).size() == 3 and _life().room.piece_count("cottage_e") == 3 and _homes().purse_of(slot) == purse - 34,
		"three pieces bought and set down by him", "%d; purse %d -> %d; %s" % [set_down, purse, _homes().purse_of(slot), str(_pieces(bid))])
	if _pieces(bid).size() < 3:
		await _end(j)
		return

	# HI4
	await _furnish(f, "room_buy:stool")
	await _at(f, Vector3(0.0, 0.0, 1.6), Vector3(0, 0, -1))
	var at_door := LJ.prompt(v)
	await _use()
	var why := LJ.card_ids(v)
	await _card("home_leave")
	var on_top := _life().room.spot(v, f, "stool")
	var r0: Dictionary = _pieces(bid)[0]
	var c0 := Vector3(float(r0["x"]), float(r0["y"]), float(r0["z"])) * 0.01
	for look: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		if _stands(f, Vector3(c0.x, 0, c0.z) - look * 0.95):
			await _at(f, Vector3(c0.x, 0, c0.z) - look * 0.95, look)
			on_top = _life().room.spot(v, f, "stool")
			break
	_gate("HI4", at_door.contains("No room for the stool") and why.has("held_store") and not bool(on_top["fits"]) and _pieces(bid).size() == 3 and _life().room.held == "stool",
		"planted fault: not into the way to the door, not on the table; it stays in his arms", "%s | %s | %s" % [at_door, str(why), str(on_top)])
	await _at(f, Vector3(0.0, 0.0, 1.6), Vector3(0, 0, -1))
	await _use()
	await _card("held_store")

	# HI5
	var solid := _solid_ahead(f, bid, 0)
	var was := (_pieces(bid)[1] as Dictionary).duplicate()
	var moved := await _to_piece(f, bid, 1) and await _card("piece_move") and _life().room.held == String(was["k"]) and await _put_somewhere(f)
	var purse5 := _homes().purse_of(slot)
	var took := false
	if moved:
		took = await _to_piece(f, bid, 0) and await _card("piece_store")
	var stored := _homes().store_of(slot, bid).duplicate()
	var back := took and await _furnish(f, "room_set:" + String(r0["k"] if took else "")) if not stored.is_empty() else false
	if back:
		back = await _put_somewhere(f)
	_gate("HI5", solid and moved and took and int(stored.get("stool", 0)) == 1 and stored.size() == 2 and back and _pieces(bid).size() == 3 and _homes().purse_of(slot) == purse5,
		"the pieces are solid; one moved, one put by and set out again, unpaid", "solid %s moved %s took %s store %s back %s" % [solid, moved, took, str(stored), back])

	# HI6
	await LJ.at_home(self, v, east, "chest")
	await _card("chest_put_money")
	await _card("chest_back")
	var by_door := await LJ.at_home(self, v, east, "deed")
	var ids := LJ.card_ids(v)
	await _card("home_let")
	_gate("HI6", int(_homes().stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10 and by_door and ids.has("home_let") and ids.size() <= 4 and not ids.has("home_rest")
		and _homes().sets_of(slot, bid) == 0 and String(_homes().home_state(slot, bid)["lodger"]) != "", "money in the chest; the deed beside the door lets the furnished house", str(ids))
	await _card("home_leave")

	# HI7
	await _wait_for_night()
	var t0 := int(v.session.chronicle.get_tick())
	var bed := await LJ.at_home(self, v, east, "bed")
	await _frames(6)
	var t1 := int(v.session.chronicle.get_tick())
	_gate("HI7", bed and t1 > t0 and posmod(t1, 1440) == ValleyOrientation.WAKE_HOUR * 60 and ValleyHouseRoom.in_house(f, v.player_actor.global_position),
		"his own bed to first light, and he wakes in the room", "+%d min, %s" % [t1 - t0, _life().last_text])

	# HI8
	var kept := RealmRng.canonical_json(_homes().to_dict(slot))
	var stood := v.player_actor.global_position
	await LJ.press(self, v, &"quick_save")
	await _frames(4)
	_homes().take_piece(slot, bid, 0)
	await LJ.press(self, v, &"quick_load")
	await _frames(40)
	f = _frame("cottage_e")
	var now := v.player_actor.global_position
	_gate("HI8", RealmRng.canonical_json(_homes().to_dict(slot)) == kept and _life().room.piece_count("cottage_e") == 3 and now.distance_to(stood) < 0.4 and ValleyHouseRoom.in_house(f, now)
		and int(_homes().stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10, "F5 / F9 in the room: he, the three pieces and the chest are as they were", "%s -> %s, %d pieces" % [stood, now, _life().room.piece_count("cottage_e")])

	# HI9
	await LJ.out_of_house(self, v, _homes().house("cottage_e"))
	var outside := not ValleyHouseRoom.in_house(f, v.player_actor.global_position)
	var purse9 := _homes().purse_of(slot)
	var again := await LJ.at_home(self, v, _homes().house("cottage_e"), "chest")
	await _card("chest_take_money")
	await _card("chest_back")
	_gate("HI9", outside and again and _homes().purse_of(slot) == purse9 + 10 and _life().room.piece_count("cottage_e") == 3, "out by the doorway, in again; the money back from the chest", "purse %d -> %d" % [purse9, _homes().purse_of(slot)])

	# HI10
	var d := _homes().to_dict(slot)
	var plucked := d.duplicate(true)
	for k: String in (plucked["homes"] as Dictionary):
		((plucked["homes"] as Dictionary)[k] as Dictionary).erase("pieces")
	_homes().from_dict(slot, plucked)
	await _frames(30)
	var gone := _pieces(bid).is_empty() and _life().room.piece_count("cottage_e") == 0
	_homes().from_dict(slot, d)
	await _frames(30)
	_gate("HI10", gone and _life().room.piece_count("cottage_e") == 3, "planted fault: a save without the pieces is a bare room (and an older save loads)")

	_ledger()
	await _other_houses()
	await _the_will(bid)
	await _end(j)


## His body pushed from the step through the doorway: true when it came inside.
func _knock_through(f: Dictionary) -> bool:
	var from := (f["door"] as Vector3) + (f["out"] as Vector3) * 1.2
	from.y = v.world.ground_y_at(from.x, from.z) + 0.12
	v.world.teleport_player(v.player_actor, from)
	await physics_frame
	for _i in 60:
		var c := v.player_actor.move_and_collide(-(f["out"] as Vector3) * 0.05)
		if c != null:
			v.player_actor.move_and_collide(Vector3(0, 0.3, 0))
			v.player_actor.move_and_collide(-(f["out"] as Vector3) * 0.05)
			v.player_actor.move_and_collide(Vector3(0, -0.35, 0))
	return ValleyHouseRoom.in_house(f, v.player_actor.global_position)


func _solid_ahead(f: Dictionary, bid: int, i: int) -> bool:
	var r: Dictionary = _pieces(bid)[i]
	var c := ValleyHouseRoom.to_world(f, Vector3(float(r["x"]), float(r["y"]), float(r["z"])) * 0.01)
	var hit := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.4, 0), c + Vector3(0, 0.05, 0), 1))
	return not hit.is_empty() and (hit["position"] as Vector3).y > c.y + 0.3


func _other_houses() -> void:
	var slot := v.local_slot
	_credit(700)
	var prog := v.session.progression
	var fk := prog.faction_ledger.factions.keys()
	fk.sort()
	for _k in 6:
		prog.dispatch_deed(slot, String(fk[0]), "defend_town", _homes().hub_settlement_id(), 4.0)
	for site: String in ["cottage_back_se", "cottage_back_sw"]:
		var hs := _homes().house(site)
		var bid := int(hs["bid"])
		await _go_door(hs)
		if site == "cottage_back_sw":
			var deed: Dictionary = _homes().deeds_book().properties[bid]
			deed["npc_alive"] = false
			deed["available_for_sale"] = true
		await _use()
		await _card("home_buy")
		await _frames(30)
		var came := await LJ.at_home(self, v, hs, "in")
		var f := _frame(site)
		var put := await _furnish(f, "room_buy:stool") and await _put_somewhere(f)
		var chest := await LJ.at_home(self, v, hs, "chest") and LJ.card_ids(v).has("chest_back")
		await _card("chest_back")
		var hearth := await LJ.at_home(self, v, hs, "hearth") and LJ.card_ids(v).has("hearth_warm")
		await _card("home_leave")
		await LJ.out_of_house(self, v, hs)
		_gate("HI11", _homes().owner_of(bid) == slot and came and put and chest and hearth and not ValleyHouseRoom.in_house(f, v.player_actor.global_position),
			"%s: bought, gone into, furnished, its chest and hearth used, left" % String(hs["label"]), "in %s put %s chest %s hearth %s, %s" % [came, put, chest, hearth, _life().last_text])


func _ledger() -> void:
	var sale: Array = CivicCardsModel.new(v.session, v.local_slot, UiPanelModel.shared_strings()).property_cards()["for_sale"]
	var ghosts := 0
	for p: Dictionary in _homes().deeds_book().properties.values():
		ghosts += int(bool(p["available_for_sale"]) and _homes().house_by_bid(int(p["building_id"])).is_empty())
	_gate("HI12", ghosts > 0 and sale.size() == 1 and String(sale[0]["title"]) == "Orchard End" and sale.all(func(c: Dictionary) -> bool: return not _homes().house_by_bid(int(c["building_id"])).is_empty()),
		"the civic page offers only houses with a door; planted: the roll names %d without one" % ghosts, "%d offered" % sale.size())


func _the_will(bid: int) -> void:
	var slot := v.local_slot
	var vf := ValleyFamily.of(v)
	var live := vf._live_state(slot)
	for nm: String in ["Wenna", "Corin"]:
		vf._family().welcome_child(slot, nm, _homes().today(), true)
	var kids: Array = live["children"]
	var elder := String((kids[0] as Dictionary)["heir_id"])
	var unnamed := String(vf.state(slot)["designated_heir_id"]) == elder
	var hs := _homes().house("cottage_e")
	var sat := await LJ.at_home(self, v, hs, "hearth")
	await _card("hearth_will")
	await _card("heir:" + String((kids[1] as Dictionary)["heir_id"]))
	var said := _life().last_text
	var pieces := _pieces(bid).size()
	var r := vf.hand_on(slot, "permadeath")
	await _frames(30)
	var who := String(vf.state(slot).get("given_name", ""))
	var home := await LJ.at_home(self, v, hs, "in")
	_gate("HI13", unnamed and sat and said.contains("Corin shall have Eastgate Cottage") and bool(r.get("ok", false)) and who == "Corin" and _homes().owner_of(bid) == slot
		and _pieces(bid).size() == pieces and pieces == 3 and home, "the will names the younger child, who plays on in the house (planted: unnamed it is the elder)", "%s | %s plays on | %d pieces" % [said, who, _pieces(bid).size()])


func _end(j: Dictionary) -> void:
	v = null
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - _orphans0
	_gate("HI_ORPH", orphans <= 0, "no orphan nodes at the end", "delta=%d" % orphans)
	print("LIFE HOUSE INSIDE: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
