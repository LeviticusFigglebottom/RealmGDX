extends "res://scenes/valley/dg/tests/test_dg_works_e2e.gd"
## Lane DG, the brief's item 7: one man lives by his hands, from New Journey, with the player's own keys. He buys a pick,
## finds a seam by its stain, digs the ore out and sells it, raises a hut, sleeps in it, and comes back after a season,
## through a save, the title and Continue. (Out of the gaol by a hole of his own: test_dg_ways_cell_e2e.)
##   ORE     from bare ground down to ore with the pick, and on from ore to ore; a measure of iron in the pack
##   SOLD    the buyer at the market cross pays for it, over her own card
##   HUT     walls, a door, a roof, a bed: a house by its shape
##   SLEPT   a night in his own bed
##   SEASON  ninety days on, and after Continue, the hut and the diggings are as he left them
## By code, not reached by play: where he stands and looks; coin and timber the first days would have to earn; the days of
## the season (the living clock's own nights, one after another).
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_bot_e2e.gd

var e: ValleyEarth = null
var h: ValleyEarthHand = null


func _play() -> void:
	_bind()
	e = ValleyEarth.of(lv)
	h = e.hand(slot)
	lv.session.surfaces.credit_coin(slot, 1500)
	w._reconcile(slot)
	var earned := await _ore()
	if earned:
		await _sell()
	await _hut()
	await _season()


func _press(land: ValleyLand, id: String) -> bool:
	var i := land.choice_index(id)
	if i < 0:
		return false
	land.card().choice_button_at(i).pressed.emit()
	await _frames(4)
	return true


func _open(land: ValleyLand, id: String) -> bool:
	var at := land.place_pos(id)
	for d: Vector3 in [Vector3(0, 0, 1.2), Vector3(1.2, 0, 0), Vector3(0, 0, -1.2), Vector3(-1.2, 0, 0)]:
		await _stand(at + d)
		lv.player_actor.face_yaw = atan2(-d.x, -d.z)
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await _look(at + Vector3(0.0, 0.8, 0.0))
		await _key(KEY_E)
		if land.card_open() and land._card_place == id:
			return true
		_met(id)
		await _key(KEY_ESCAPE)
	return false


## What the interact key found there, for the log.
func _met(what: String) -> void:
	var t: Dictionary = lv.interact_target()
	print("  [%s] %.1f h, target %s '%s', hands stowed by '%s', input %s" % [what, ValleyLand.of(lv)._hour(), str(t.get("kind", "-")), str(t.get("id", t.get("ref", ""))),
		str(lv.hands_stowed_by), str(lv.player_ctrl.input_enabled)])


## One blow at a cell: looks, waits for breath, strikes with the mouse.
func _strike(c: Vector3i) -> void:
	var end := Time.get_ticks_msec() + 20000
	while (lv.player_actor.fsm.is_busy() or lv.player_actor.vitals.stamina < 14.0) and Time.get_ticks_msec() < end:
		await _frames(1)
	await _look(EarthLedger.centre(c) + Vector3(0.0, 0.12, 0.0))
	var n := h.strokes
	await _click()
	end = Time.get_ticks_msec() + 3000
	while h.strokes == n and Time.get_ticks_msec() < end:
		await _frames(1)


## The ore nearest to the open sky within a walk of the quarry, with what lies over it.
func _seam(near: Vector3) -> Vector3i:
	var best := Vector3i(0, -9999, 0)
	var least := 9
	for r in range(4, 60, 1):
		for a in 48:
			var p := Vector2(near.x, near.z) + Vector2.from_angle(TAU * float(a) / 48.0) * float(r)
			var x := floori(p.x * 4.0)
			var z := floori(p.y * 4.0)
			var top := e.ledger.base_top(x, z)
			for d in least:
				if e.material(Vector3i(x, top - 1 - d, z)) == EarthStrata.ORE_RED:
					var hr := lv.world.height_range_at(p.x, p.y + 0.6, 0.8, 1.2)
					var may := e.may_dig(slot, Vector3i(x, top - 1, z))
					if hr.y - hr.x < 0.3 and bool(may["ok"]) and StringName(may["deed"]) == &"":
						least = d
						best = Vector3i(x, top - 1 - d, z)
					break
	return best


func _ore() -> bool:
	var land := ValleyLand.of(lv)
	await _open(land, "quarry")
	await _press(land, "buy:pick")
	if land.card_open():
		await _key(KEY_ESCAPE)
	await _key(KEY_BRACKETLEFT)
	_ok("ORE", "a pick of the foreman's, in hand by the key", h.held == &"pick", not h.has(&"pick"), h.last_line)
	var c := _seam(land.place_pos("quarry"))
	if c.y < -9000:
		_ok("ORE", "there is a seam within a walk of the quarry", false, false)
		return false
	var top := e.ledger.base_top(c.x, c.z)
	print("  a seam at %s, %d cells down, %.0f m from the quarry" % [c, top - 1 - c.y, EarthLedger.centre(c).distance_to(land.place_pos("quarry"))])
	await _stand(EarthLedger.centre(Vector3i(c.x, top, c.z)) + Vector3(0.0, 0.0, 1.1))
	var iron0 := lv.session.surfaces.goods_of(slot, &"iron")
	var blows := 0
	var todo: Array[Vector3i] = [c]
	var seen := {c: true}
	var ore := 0
	while not todo.is_empty() and lv.session.surfaces.goods_of(slot, &"iron") == iron0 and blows < 260:
		var o: Vector3i = todo.pop_front()
		if absi(o.x - c.x) > 3 or absi(o.z - c.z) > 3 or top - o.y > 8:
			continue
		# what lies over it first, from the grass down
		for y in range(e.ledger.top(o.x, o.z) - 1, o.y - 1, -1):
			var q := Vector3i(o.x, y, o.z)
			var tries := 0
			while e.solid(q) and tries < 9 and blows < 260:
				await _strike(q)
				blows += 1
				tries += 1
		ore += int(not e.solid(o))
		for d in 27:
			var n := o + Vector3i(d % 3 - 1, (d / 3) % 3 - 1, d / 9 - 1)
			if not seen.has(n) and e.solid(n) and e.material(n) == EarthStrata.ORE_RED:
				seen[n] = true
				todo.append(n)
	var got := lv.session.surfaces.goods_of(slot, &"iron") - iron0
	_ok("ORE", "from ore to ore he digs a measure of iron out of the ground", got >= 1 and not e.solid(c), got >= 1 and e.ledger.natural(c) == EarthStrata.AIR, "%d ore cells, %d blows, %d cells dug, parts %s; %s" % [ore, blows, e.ledger.count, str(h.part), h.last_line])
	while h.held != &"":
		await _key(KEY_BRACKETLEFT)
	return got >= 1


func _sell() -> void:
	var land := ValleyLand.of(lv)
	var iron := lv.session.surfaces.goods_of(slot, &"iron")
	var coin := lv.session.surfaces.coin_of(slot)
	var end := 0
	while not land.keeper_here("buyer") and end < 24:       # she keeps hours: he waits for the morning
		land.pass_time(60)
		await _frames(4)
		end += 1
	var opened := await _open(land, "buyer")
	await _frames(4)
	var none := lv.session.surfaces.coin_of(slot) > coin           # the fault: a card opened and nothing sold is no sale
	await _press(land, "sell:iron")
	await _frames(4)
	_ok("SOLD", "the buyer at the market cross pays for the ore", opened and lv.session.surfaces.goods_of(slot, &"iron") == iron - 1 and lv.session.surfaces.coin_of(slot) > coin, none,
		"%d copper; '%s'" % [lv.session.surfaces.coin_of(slot) - coin, land.last_line])
	if land.card_open():
		await _key(KEY_ESCAPE)


var _hut_at := Vector3.ZERO
var _rests := 0


func _hut() -> void:
	var s := lv.session.surfaces
	var had := w.has_tool(slot)
	var cs := ValleyCraftStations.of(lv)
	var forge: Vector3 = ValleyCraftStations.anchor_of(lv, "forge")
	for d: Vector3 in [Vector3.ZERO, Vector3(-0.6, 0, 0), Vector3(0, 0, 0.8), Vector3(0.6, 0, 0), Vector3(0, 0, -0.8)]:
		await _stand(forge + d)
		await _key(KEY_E)
		if cs.is_open() and cs.open_station == "forge":
			break
		_met("forge")
		await _key(KEY_ESCAPE)
	if cs.is_open():
		cs.card.choice_selected.emit("works_tool")
		await _frames(2)
		cs.close()
		await _frames(2)
	_ok("HUT", "he has a mallet and a saw of the smith", w.has_tool(slot), had, w.last_toast)
	if not w.has_tool(slot):
		return
	s.credit_goods(slot, &"timber", 40)
	w._reconcile(slot)
	var o := _find_ground()
	var mid := o + Vector3(2.0, 0.0, 2.0)
	await _stand(mid)
	var ok := true
	for p: Array in [["wall", Vector3(1.0, 0, 0.02), 2], ["wall", Vector3(3.0, 0, 0.02), 2], ["wall", Vector3(0.02, 0, 1.0), 3], ["wall", Vector3(0.02, 0, 3.0), 3],
			["wall", Vector3(3.98, 0, 1.0), 1], ["wall", Vector3(3.98, 0, 3.0), 1], ["door", Vector3(1.0, 0, 3.98), 0], ["wall", Vector3(3.0, 0, 3.98), 0]]:
		ok = await _put(String(p[0]), o + (p[1] as Vector3), int(p[2])) and ok
	var bare := not w.buildings(slot).is_empty()
	var c := _corner(w.here(slot))
	for q: Vector3 in [Vector3(1, 0, 1), Vector3(3, 0, 1), Vector3(1, 0, 3), Vector3(3, 0, 3)]:
		ok = await _put("roof", c + q, 0) and ok
	await _stand(c + Vector3(3.0, 0.0, 3.0))
	ok = await _put("bed", c + Vector3(1.0, 0.0, 1.0), 0) and ok
	_hut_at = c
	_ok("HUT", "a hut raised by hand is a house by its shape", ok and w.buildings(slot).size() == 1, bare, str(w.buildings(slot)))
	await _key(KEY_BRACKETRIGHT)
	# no hole under his own wall
	var under := e.may_dig(slot, EarthLedger.cell_of(c + Vector3(1.0, -0.1, 0.02)))
	var open_ground := false                                     # the fault: ground without a wall on it, near by, is his to dig
	for r in range(3, 16):
		for a in 16:
			var q := Vector2(c.x + 2.0, c.z + 2.0) + Vector2.from_angle(TAU * float(a) / 16.0) * float(r)
			open_ground = open_ground or bool(e.may_dig(slot, Vector3i(floori(q.x * 4.0), e.ledger.top(floori(q.x * 4.0), floori(q.y * 4.0)) - 1, floori(q.y * 4.0)))["ok"])
	_ok("HUT", "and nobody digs its walls away, where the ground beside it can be dug", not bool(under["ok"]) and open_ground, bool(under["ok"]) or not open_ground, str(under.get("reason")))
	# to bed
	var bed := {}
	for r: Dictionary in w.here(slot):
		if String(r["kind"]) == "bed":
			bed = r
	var bp := w.use_point(slot, bed)
	var land := ValleyLand.of(lv)
	var waited := 0
	while not ValleyOrientation.may_sleep(lv) and waited < 24:
		land.pass_time(60)
		await _frames(4)
		waited += 1
	_rests = int(s.player_state(slot).get("rest_count", 0))
	await _stand(Vector3(bp.x + 1.1, 0.0, bp.z))
	await _look(bp)
	await _key(KEY_E)
	await _frames(20)
	_ok("SLEPT", "he sleeps the night in his own bed", int(s.player_state(slot).get("rest_count", 0)) == _rests + 1, bool(w.sleep(slot, slot, bed).get("ok", false)), "%d hours waited; '%s'" % [waited, w.last_toast])


func _season() -> void:
	var land := ValleyLand.of(lv)
	var cells := JSON.stringify(e.ledger.to_dict())
	var pieces := JSON.stringify(w.works(slot))
	var d0 := land._day()
	var s0 := land.season()
	var guard := 0
	while land._day() < d0 + 90 and guard < 200:
		ValleyOrientation.pass_minutes(lv, 1440)
		await _frames(2)
		guard += 1
	var sv: Dictionary = lv.action_quick_save(true)
	lv.request_return_to_menu()
	await _wait_title(120.0)
	(_launcher.get("menu_node") as Node).call(&"trigger_continue")
	var back := await _wait_valley(400.0)
	if not back:
		_ok("SEASON", "Continue brings the valley back", false, false, str(sv.get("error", "")))
		return
	_bind()
	e = ValleyEarth.of(lv)
	h = e.hand(slot)
	land = ValleyLand.of(lv)
	var there := JSON.stringify(e.ledger.to_dict()) == cells and e.ledger.count > 0
	var one := EarthLedger.cell_of_key(e.ledger.plots.keys()[0], (e.ledger.plots.values()[0] as Dictionary).keys()[0])
	var what := e.material(one)
	e.ledger.set_cell(one, e.ledger.natural(one))                  # the fault: one cell grown shut
	var shut := JSON.stringify(e.ledger.to_dict()) == cells
	e.ledger.set_cell(one, what)
	_ok("SEASON", "a season later, and through a save, his diggings are as he left them", there, shut, "%d days, %s to %s" % [land._day() - d0, s0, land.season()])
	var kept := JSON.stringify(w.works(slot)) == pieces and w.buildings(slot).size() == 1
	var roofs := w.here(slot).filter(func(q: Dictionary) -> bool: return String(q["kind"]) == "roof")
	if roofs.is_empty():
		_ok("SEASON", "and so is the hut", false, false, "no hut stands")
		return
	var roof: Dictionary = roofs[0]
	w._all(slot).erase(roof)                                       # the fault: a span of its roof gone
	var open_roof := w.buildings(slot).size() == 1
	w._all(slot).append(roof)
	_ok("SEASON", "and so is the hut", kept, open_roof, "%d pieces" % w.works(slot).size())
