extends SceneTree
## Cloud T, the country's own row beside the nights at the Flagon (test_flagon_night_counts, test_sleep_frame), which are all in
## Belorgard: a night in the next town of the country. New Journey, no rule touched; a run, E, the cards' buttons, the wait key, F5, F9.
##   CN1  the next town has a house that lets a bed, and E at its door opens that house's card
##   CN2  by day no bed is let, and the card says from when
##   CN3  from dusk it is: he pays what the row says and wakes the next morning
##   CN4  he wakes where he lay down: in that town, on its ground, and it is that town's morning (its people about)
##   CN5  one sleep a night: the same bed straight away again is refused
##   CN6  F5 and F9: the same morning, the same place, the same purse
##   CN8  a wait in the street between its houses is no night in the open (ValleyWaking), out on the field it is; PLANTED: with one town
##        in the world the village street was the wild
##   CN7  PLANTED: a night that ended in Belorgard fails CN4's look
##   godot --headless --path game --script res://tests/country/test_country_night.gd

const CR := preload("res://tests/country/country_rows.gd")

var c: RefCounted = null


func _initialize() -> void:
	_run.call_deferred()


## Presses the bed on the open card of `b`: {ok, text, price}.
func _bed(b: Dictionary) -> Dictionary:
	if String(b["kind"]) in ["inn", "slum_lodging"]:                # its beds stand among what it sells
		await c.D.click("buy")
		for id: String in c.D.card_ids():
			if id.begins_with("buy:") and (TownModel.row_of(b, id.substr(4)).get("use", {}) as Dictionary).has("sleep"):
				var r := _state(id)
				r["ok"] = await c.D.click(id)
				return r
		return {"ok": false, "text": "no bed among %s" % str(c.D.card_ids()), "price": 0, "hint": ""}
	await c.D.click("service:bed")
	var r2 := _state("service:bed:sleep")
	r2["ok"] = await c.D.click("service:bed:sleep")
	return r2


func _state(id: String) -> Dictionary:
	for ch: Dictionary in (c.tl().last_card.get("choices", []) as Array):
		if String(ch["id"]) == id:
			return {"text": String(ch["text"]), "hint": String(ch.get("hint", "")), "enabled": bool(ch.get("enabled", true))}
	return {"text": "", "hint": "no row " + id, "enabled": false}


func _there(at: Vector3, rec: Dictionary) -> bool:
	return Vector2(at.x, at.z).distance_to(rec["pos"]) < 90.0


func _run() -> void:
	c = CR.new()
	if not await c.begin(self, "country_night"):
		quit(await c.end("COUNTRY NIGHT"))
		return
	var home: Vector3 = c.pos()
	c.money(120)
	var town: Dictionary = c.next_town()
	await c.into(town)
	var b: Dictionary = c.serves(town, "bed")
	var opened: bool = not b.is_empty() and await c.knock(b)
	if not c.gate("CN1", opened, "%s has a bed to let at %s" % [town["name"], b.get("name", "no house")]):
		quit(await c.end("COUNTRY NIGHT"))
		return
	if not ValleyOrientation.may_sleep(c.v):
		var p0: int = c.purse()
		var day := await _bed(b)
		c.gate("CN2", c.purse() == p0 and not ValleyOrientation.may_sleep(c.v) and (not bool(day["ok"]) or String(c.tl().last_outcome.get("text", "")).contains(":00")), "by day no bed is let, and he is told from when",
			"%s | %s | %s" % [day["text"], day["hint"], c.tl().last_outcome.get("text", "")])
	else:
		c.gate("CN2", false, "he came by day", "%.1f h" % c.hour())
	await c.leave()
	var vw := ValleyWaking.of(c.v)
	var street: bool = vw._in_the_open(c.slot())
	ValleyWorld.planted_one_town = true
	var as_was: bool = vw._in_the_open(c.slot())
	ValleyWorld.planted_one_town = false
	var spot: Vector3 = c.pos()
	var out := (Vector2(home.x, home.z) - (town["pos"] as Vector2)).normalized() * 190.0 + (town["pos"] as Vector2)
	await c.go(out)
	var field: bool = vw._in_the_open(c.slot())
	await c.go(Vector2(spot.x, spot.z))
	c.gate("CN8", not street and field and as_was, "the street is no night in the open, the field is; planted", "street %s, field %s, as it was %s" % [street, field, as_was])
	var dusk: bool = await c.D.to_dusk()
	var knocked: bool = await c.knock(b)
	var before: int = c.purse()
	var t0 := TownLife.now_min(c.v)
	var bed := await _bed(b)
	await c.D.frames(20)
	await c.leave()
	await c.D.wait_ground()
	var paid: int = before - c.purse()
	var h: float = c.hour()
	c.gate("CN3", dusk and knocked and bool(bed["ok"]) and paid > 0 and paid <= 40 and TownLife.now_min(c.v) - t0 > 240.0 and h >= 5.0 and h < 11.0,
		"he pays and sleeps till morning", "%s; paid %d, %.1f h later it is %.1f h" % [bed["text"], paid, (TownLife.now_min(c.v) - t0) / 60.0, h])
	await c.seconds(3.0)
	var tw: SettlementCrowd.Town = c.life().towns_of(c.v).town(int(town["settlement_id"]))
	var about := 0
	if tw != null:
		for a: SettlementCrowd.Agent in tw.agents:
			about += int(a.phase != SettlementCrowd.PH_INDOORS)
	c.gate("CN4", _there(c.pos(), town) and c.grounded() and tw != null and tw.live and about > 0, "he wakes in %s, its people about" % town["name"], "%.0f m from its middle, %d out of doors" % [c.off(town), about])
	c.gate("CN7", not _there(home, town), "planted: waking in Belorgard would be seen")
	var p1: int = c.purse()
	var t1 := TownLife.now_min(c.v)
	if await c.knock(b):
		await _bed(b)
		await c.D.frames(6)
	await c.leave()
	c.gate("CN5", c.purse() == p1 and TownLife.now_min(c.v) - t1 < 60.0, "in the morning no second sleep is sold")
	var was: Vector3 = c.pos()
	var purse: int = c.purse()
	var at: float = c.hour()
	await c.save_load()
	await c.D.wait_ground()
	c.gate("CN6", c.pos().distance_to(was) < 3.0 and c.purse() == purse and absf(c.hour() - at) < 0.5 and c.grounded(), "F5 and F9 keep the morning, the place and the purse",
		"%.1f m, %d of %d, %.1f to %.1f h" % [c.pos().distance_to(was), c.purse(), purse, at, c.hour()])
	quit(await c.end("COUNTRY NIGHT"))
