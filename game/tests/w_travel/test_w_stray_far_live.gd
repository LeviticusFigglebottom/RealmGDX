extends "res://tests/w_travel/test_w_far_haggle_live.gd"
## Cloud W: a horse lost out in the country is asked for at another town's stable (TownDuties row "stray", ValleyHorseFetch), or at
## its inn where it has none; New Journey, the road post's trip, E at the house's door and the card's buttons.
##   SF1  every town of the country has a house that sends for strays; planted: without the row's kinds none has
##   SF2  no row while he has lost no horse; with her out of reach the card names the fee
##   SF3  paid, she stands before that house after the time named, on ground she can walk off
##   SF4  he mounts her there by E
##   SF5  a horse in the yard is no stray: the row is gone
##   godot --headless --path game --script res://tests/w_travel/test_w_stray_far_live.gd


func _house(tl: TownLife) -> Dictionary:
	return TownDuties.house_of(tl, v, "s%d" % v.session.active_settlement_id, "stray")


func _at_door(b: Dictionary) -> Array[String]:
	var at: Vector3 = b["pos"]
	for k in 8:
		var a := TAU * float(k) / 8.0
		await _stand(v, at + Vector3(sin(a), 0.0, cos(a)) * 1.2, at)
		await _press_action(&"interact")
		await _frames(3)
		var ids := _card_ids(v)
		if ids.any(func(x: String) -> bool: return x == "leave" or x.begins_with("service:") or x.begins_with("buy")):
			return ids
	return []


func _by_day() -> void:
	var now := posmod(ValleyOrientation.visible_minute(v), 1440)
	if now < 8 * 60 or now > 14 * 60:
		ValleyOrientation.pass_minutes(v, posmod(9 * 60 - now, 1440))
		await _frames(60)


func _far() -> void:
	var s := v.session
	var slot := v.local_slot
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var mo := ValleyMounts.of(v)
	var towns := tl.towns(v).filter(func(t: Dictionary) -> bool: return int((t["town"] as Dictionary).get("settlement_id", 0)) != 0)
	var lack := func() -> Array: return towns.filter(func(t: Dictionary) -> bool: return TownDuties.house_of(tl, v, String(t["town"]["sid"]), "stray").is_empty()).map(func(t: Dictionary) -> String: return String(t["town"]["name"]))
	var none: Array = lack.call()
	var row := TownDuties.row_of("stray")
	var kinds: Array = row["kinds"]
	row["kinds"] = []
	var bare: Array = lack.call()
	row["kinds"] = kinds
	_gate("SF1", towns.size() >= 2 and none.is_empty() and bare.size() == towns.size(), "each of %d towns has somebody who fetches strays; planted: with the row emptied none has" % towns.size(), str(none))
	_set_purse(v, 300)
	mo.grant_horse(slot)
	var b := {}
	for i in range(1, s.valley_map.hamlets.size()):
		if not v.world.hamlet_in_country(i):
			continue
		var went := await _trip_via_waystone(v, i)
		await _settle_road(v, ValleyRoadTravel.find(v), slot)
		b = _house(tl) if bool(went.get("ok", false)) else {}
		if not b.is_empty():
			break
	if b.is_empty():
		_gate("SF2", false, "a town with such a house can be travelled to")
		return
	await _by_day()
	var door: Vector3 = b["pos"]
	var hb := mo.body(slot)
	var ids0 := await _at_door(b)
	_click(v, "leave")
	await _frames(3)
	# Lost: loose on the open ground, 700 m from the house (code).
	var lost := Vector3.INF
	for k in 48:
		var a := TAU * float(k) / 16.0
		var p := door + Vector3(sin(a), 0.0, cos(a)) * (600.0 + 50.0 * float(k / 16))
		if v.world.region.design.in_bounds(p.x, p.z) if v.world.region.design.has_method(&"in_bounds") else true:
			p.y = mo.terrain.ground_y(p.x, p.z)
			lost = p
			break
	mo.show_horse(hb, true)
	hb.mode = &"idle"
	hb.place(lost, 0.0)
	var ids := await _at_door(b)
	var id := "service:stray:fetch:bramble"
	var btn := _card_button(v, id)
	var m := Vector2(lost.x - door.x, lost.z - door.z).length()
	var cp := ValleyHorseFetch.price(m)
	_gate("SF2", not ids0.is_empty() and not (id in ids0) and btn != null and not btn.disabled and btn.text.contains(VoiceWords.money(cp)), "at %s nobody speaks of strays until he has lost her; then the fee is named" % String(b["name"]),
		"%s | %s; %d for %.0f m" % [str(ids0).left(160), btn.text if btn != null else str(ids).left(200), cp, m])
	var p0 := s.purse.coin(slot)
	_click(v, id)
	await _frames(4)
	var f: Dictionary = mo.keep_of(slot).get("fetch", {})
	_click(v, "leave")
	await _frames(3)
	ValleyOrientation.pass_minutes(v, ValleyHorseFetch.minutes(m) + 5)
	await _frames(60)
	var at := hb.global_position
	var off := Vector2(at.x - door.x, at.z - door.z).length()
	var free := range(16).any(func(k: int) -> bool: return not hb.refuses_at(at + Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0)) * 2.0, TAU * k / 16.0))
	_gate("SF3", p0 - s.purse.coin(slot) == cp and not f.is_empty() and not mo.keep_of(slot).has("fetch") and off < 14.0 and hb.mode == &"idle" and free, "she stands before the house after her time", "%.1f m from the door, paid %d, %s" % [off, p0 - s.purse.coin(slot), str(f)])
	await _by_day()
	ids = await _at_door(b)
	_gate("SF5", not ids.is_empty() and not (id in ids), "a horse in the yard is no stray", str(ids).left(200))
	_click(v, "leave")
	await _frames(3)
	var beside := at + hb.forward().cross(Vector3.UP) * 1.3
	await _stand(v, beside, at)
	await _press_action(&"interact")
	await _frames(60)
	_gate("SF4", mo.is_mounted(slot), "he mounts her there by E", v.interact_prompt())
