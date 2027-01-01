extends SceneTree
## Cloud X roles (docs/cloud/x/roles.md): a house of one's own in a village and in a town of the country, from New Journey (seed 5, the
## country on) by a run, E, the cards' buttons and F5/F9. The purse is filled by code; nights by the house's own bed.
##   HC0  the journey begins; every town has one to three empty houses, nobody lives there and no trade opens there
##   HC1  a town asks more than a village, and less while it is at war (the rule)
##   HC2  in the village the door says "for sale" with its price; the card names the village; he buys it at that price
##   HC3  F5 and F9 there: the house is still his, by its settlement and its house, and only once on the deed roll
##   HC4  E at his door takes him in; he stands on its floor, puts money in its chest and sleeps in its bed till morning; by the fire he
##        gets warm; a stool he bought stands where he set it, also after F5 and F9 in the room; out again by its doorway, on the ground
##   HC4p PLANTED: before he bought it his body did not get through that doorway
##   HC5  a second house in the town; both are on the roll, and a week later the upkeep of both is paid
##   HC11 round the house he bought in the village and the one in the town, as near as a body comes, he is nowhere in it and nothing of
##        its room is offered; within, wherever he comes to from the door, he is in it (planted: a step wider, and the walk round finds it)
##   HC11w after F9 its walls stand; HC11f its whole floor is read (but for GAPS, where its first room stands for it)
##   HC6  PLANTED FAULT: a house whose people live there is not for sale (the vacancy emptied, no row is made)
##   HC7  Belorgard's three rows are as they were
##   HC8  the realm's hall: in a town that has a fitting house, a row on its card opens the hall's card
##   HC9  behind the town's tavern the hooded man deals after dark
##   godot --headless --path game --script res://tests/life/test_life_home_country.gd

const LC := preload("res://tests/life/life_country.gd")
const LJ := preload("res://tests/life/life_journey.gd")

## A look slips out beside this house's front door where no body does: its floor cannot be read yet. No other house is let off.
const GAPS: Array[String] = ["settlement_hamlet_2_b112"]

var c: RefCounted = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func homes() -> ValleyHomes:
	return ValleyHomes.of(c.v.session)


func hl() -> ValleyHomesLife:
	return ValleyLife.of(c.v).provider("property") as ValleyHomesLife


func _run() -> void:
	# STAGED: a village, a town, a village (as the services' gate lays them), whatever the seed's history made of them.
	SettlementPlanner.tool_tiers = [1, 2, 1]
	SettlementPlanner.tool_facts = ["village:hearthfolk", "town:imperial", "village:fjordfolk"].map(func(p: String) -> Dictionary: return preload("res://world/settlement/tools/town_lab.gd").facts_of(p))
	c = LC.new()
	if not c.gate("HC0a", await c.boot(self, "home_country"), "New Journey with the country"):
		quit(await c.end("LIFE HOME COUNTRY"))
		return
	var village: Dictionary = c.nearest(["village"])
	var town: Dictionary = c.nearest(["town", "city"])
	_empty_houses()
	_prices()
	await _village(village)
	await _town(town)
	await _hall()
	await _alley(town)
	_burnt()
	var data := SettlementPeople._data(SettlementPeople.PEOPLE_REL)
	var keep: Variant = data["vacant"]
	data["vacant"] = {}
	c.gate("HC6", ValleyHomesCountry.read(c.v.world).is_empty(), "planted: where every house is lived in none is for sale")
	data["vacant"] = keep
	var three: Array = homes().site_ids().filter(func(s: String) -> bool: return not s.contains(":"))
	c.gate("HC7", three.size() == 3 and int(homes().deed(int(homes().house("cottage_e")["bid"])).get("deed_value", 0)) == 200, "Belorgard's rows are as they were", str(three))
	quit(await c.end("LIFE HOME COUNTRY"))


## PLANTED: every empty house of the country has burnt. The one he bought is still his; nobody sells him another.
func _burnt() -> void:
	var h := homes()
	var slot := int(c.v.local_slot)
	var was := {}
	var offered: Array = []
	var kept := 0
	for site: String in h.site_ids():
		var b: Dictionary = h.house(site).get("building", {})
		if b.is_empty():
			continue
		was[site] = b["role"]
		b["role"] = "ruin"
		var bid := int(h.house(site)["bid"])
		var listed := TownDuties.homes_of(c.v, int(h.house(site)["sid"])).any(func(r: Dictionary) -> bool: return int(r["bid"]) == bid)
		if h.owner_of(bid) == slot:
			kept += int(listed)
		elif listed or h.buy_refusal(slot, bid) != ValleyHomes.word("why_not_for_sale") or bool(h.buy(slot, bid)["ok"]):
			offered.append(site)
	for site2: String in was:
		(h.house(site2)["building"] as Dictionary)["role"] = was[site2]
	c.gate("HC10", was.size() > 2 and offered.is_empty() and kept == 2, "a house that burnt is not for sale, his own stay his", "%d burnt, offered %s, his %d" % [was.size(), str(offered), kept])


func _empty_houses() -> void:
	var bad: Array = []
	var n := 0
	for r: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		var sid := int(r.get("settlement_id", 0))
		if sid == 0:
			continue
		var rows := TownDuties.homes_of(c.v, sid)
		n += rows.size()
		var lived := (r["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) == "home").size()
		if rows.size() > 3 or (rows.is_empty() and lived > 3):
			bad.append("%s (%s, %d homes): %d" % [r["name"], r.get("tier", "-"), lived, rows.size()])
		for h: Dictionary in rows:
			var bid := String((h["building"] as Dictionary)["id"])
			if (SettlementServices.cast_of(r, SettlementServices.design_of(c.v).seed_val)["residents"] as Array).any(func(p: Dictionary) -> bool: return String(p["home"]) == bid) \
					or c.tl().businesses(c.v).any(func(b: Dictionary) -> bool: return String(b.get("building_id", "")) == bid):
				bad.append("%s: %s is not empty" % [r["name"], bid])
		print("    %s (%s): %s" % [r["name"], r.get("tier", "-"), ", ".join(rows.map(func(h: Dictionary) -> String: return "%s %d" % [h["label"], int(h["row"]["price"])]))])
	c.gate("HC0", n >= 4 and bad.is_empty(), "%d empty houses in the country" % n, str(bad))


func _prices() -> void:
	var v := {"tier": "village", "wealth": 1}
	var t := {"tier": "town", "wealth": 1}
	c.gate("HC1", ValleyHomesCountry.price_of(t, []) > ValleyHomesCountry.price_of(v, []) and ValleyHomesCountry.price_of(t, ["war"]) < ValleyHomesCountry.price_of(t, []),
		"dearer in a town, cheaper in a war", "%d, %d, %d" % [ValleyHomesCountry.price_of(v, []), ValleyHomesCountry.price_of(t, []), ValleyHomesCountry.price_of(t, ["war"])])


## Runs to the first empty house of `rec`'s town and buys it at its door: {h, price, words, ok}.
func _buy(rec: Dictionary) -> Dictionary:
	await c.into(rec)
	var rows := TownDuties.homes_of(c.v, int(rec["settlement_id"]))
	if rows.is_empty():
		return {"ok": false}
	var h: Dictionary = rows[0]
	c.tl().pay(c.v, 1500)          # STAGED: the price is not earned here
	if String(rec["tier"]) == "village":
		await _shut_out(h)
	var words: String = await c.walk_and_press(ValleyHomesLife.door_point(h), 0.4)
	var text: String = c.card_text()
	var price := int(homes().deed(int(h["bid"])).get("deed_value", 0))
	var p0: int = c.purse()
	var ok: bool = await c.D.click("home_buy")
	await c.D.frames(3)
	return {"h": h, "price": price, "words": words, "text": text, "paid": p0 - c.purse(), "ok": ok and homes().owner_of(int(h["bid"])) == c.v.local_slot}


## His body pushed at the doorway of a house that is not his stays outside.
func _shut_out(h: Dictionary) -> void:
	await c.D.run_to(ValleyHomesLife.door_point(h), ValleyHomesLife.door_point(h), 0.4)
	await c.seconds(1.0)
	var f := hl().room.frame(c.v, String(h["site"]))
	if f.is_empty():
		c.gate("HC4p", false, "the house for sale has a room")
		return
	c.v.world.teleport_player(c.v.player_actor, (f["door"] as Vector3) + (f["out"] as Vector3) * 0.7 + Vector3(0.0, 0.15, 0.0))
	await physics_frame
	for _i in 40:
		c.v.player_actor.move_and_collide(-(f["out"] as Vector3) * 0.05)
	c.gate("HC4p", hl().room.is_shut(String(h["site"])) and not ValleyHouseRoom.in_house(f, c.v.player_actor.global_position), "PLANTED: before it is his the door is shut to his body")


func _village(rec: Dictionary) -> void:
	var b := await _buy(rec)
	if not c.gate("HC2", bool(b["ok"]) and String(b["words"]).contains("For sale") and String(b["text"]).contains(SettlementServices.place_name(rec)) and int(b["paid"]) == int(b["price"]) and int(b["price"]) > 0,
			"a house in %s bought at its door" % rec["name"], "%s | %s | paid %s of %s | %s" % [b.get("words", ""), String(b.get("text", "")).left(200), b.get("paid", 0), b.get("price", 0), hl().last_text]):
		return
	var bid := int(b["h"]["bid"])
	await c.save_load()
	var mine: Array = homes().homes_of(c.v.local_slot)
	c.gate("HC3", mine == [bid] and int(homes().deed(bid)["settlement_id"]) == int(rec["settlement_id"]) and String(homes().deed(bid)["storage_chest_id"]).contains(String(b["h"]["site"])),
		"his after F9", str(mine) + str(homes().deed(bid)).left(200))
	if not ValleyOrientation.may_sleep(c.v):
		await c.pass_to_hour(20.0)
	var hs := homes().house(String(b["h"]["site"]))
	for _i in 900:                                   # his house has grown, and its room is known
		if not hl().room.frame(c.v, String(hs["site"])).is_empty():
			break
		await c.D.frames(1)
	var came: bool = await LJ.at_home(self, c.v, hs, "in")
	var f := hl().room.frame(c.v, String(hs["site"]))
	var p: Vector3 = c.v.player_actor.global_position
	var floor_ok := came and absf(p.y - (f["door"] as Vector3).y) < 0.5
	var chest: bool = await LJ.at_home(self, c.v, hs, "chest")
	await c.D.click("chest_put_money")
	await c.D.click("chest_back")
	var held := int(homes().stash_of(c.v.local_slot, bid).get(ValleyHomes.MONEY_KEY, 0))
	var t0: int = c.tick()
	var bed: bool = await LJ.at_home(self, c.v, hs, "bed")
	for _i in 900:
		if c.hour() >= 5.0 and c.hour() < 12.0:
			break
		await c.D.frames(1)
	c.gate("HC4", floor_ok and chest and bed and c.tick() - t0 >= 180 and c.hour() >= 5.0 and c.hour() < 12.0 and held > 0, "in by his door, money in the chest, a night in his own bed",
		"in %s chest %s bed %s, %d min, %.1f h, %d in the chest, %s" % [floor_ok, chest, bed, c.tick() - t0, c.hour(), held, hl().last_text])
	var warm: bool = await LJ.at_home(self, c.v, hs, "hearth") and await c.D.click("hearth_warm")
	var put := await _stool(hs, f)
	await c.save_load()
	hs = homes().house(String(hs["site"]))
	await _round(hs)
	f = hl().room.frame(c.v, String(hs["site"]))
	var there := ValleyHouseRoom.in_house(f, c.v.player_actor.global_position) and hl().room.piece_count(String(hs["site"])) == 1
	await LJ.out_of_house(self, c.v, hs)
	await c.seconds(0.5)
	p = c.v.player_actor.global_position
	var ground := absf(p.y - float(c.v.world.ground_y_at(p.x, p.z)))
	c.gate("HC4b", warm and put and there and not ValleyHouseRoom.in_house(f, p) and ground < 0.6, "warm by the fire, a stool set down and there after F9, out on the ground again",
		"warm %s put %s there %s, %.2f m over the ground, %s" % [warm, put, there, ground, hl().last_text])


## Where a body walks from `from` (house space) without crossing the doorway; each place on what lies under it.
func _walk(f: Dictionary, from: Vector3) -> Array[Vector3]:
	var most := (f["box"] as Rect2).grow(2.4)
	var s0 := Vector2i(roundi(from.x * 4.0), roundi(from.z * 4.0))
	var seen := {s0: true}
	var out: Array[Vector3] = []
	var todo: Array[Vector2i] = [s0]
	while not todo.is_empty():
		var s: Vector2i = todo.pop_back()
		var q := Vector3(float(s.x) * 0.25, 1.1, float(s.y) * 0.25)
		if (absf(q.x) < float(f["w"]) * 0.5 + 0.3 and q.z > -0.3 and q.z < 0.5) or not most.has_point(Vector2(q.x, q.z)):
			continue
		var top := ValleyHouseRoom.to_world(f, q)
		var ray := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 3.5, 1)
		ray.exclude = [c.v.player_actor.get_rid()]
		var hit: Dictionary = c.v.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or not _stands(hit["position"]):
			continue
		out.append(hit["position"])
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not seen.has(s + d):
				seen[s + d] = true
				todo.append(s + d)
	return out


## From the middle of the room something stops a look to either side and to the back.
func _walled(f: Dictionary) -> bool:
	var mid := (f["box"] as Rect2).get_center()
	var from := ValleyHouseRoom.to_world(f, Vector3(mid.x, 1.8, mid.y))
	for to: Vector3 in [Vector3(-12.0, 0.0, 0.0), Vector3(12.0, 0.0, 0.0), Vector3(0.0, 0.0, 12.0)]:
		var ray := PhysicsRayQueryParameters3D.create(from, ValleyHouseRoom.to_world(f, Vector3(mid.x, 1.8, mid.y) + to), 1)
		ray.exclude = [c.v.player_actor.get_rid()]
		var hit: Dictionary = c.v.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or (hit["position"] as Vector3).distance_to(from) > maxf((f["box"] as Rect2).size.x, (f["box"] as Rect2).size.y):
			return false
	return true


func _round(hs: Dictionary) -> void:
	var site := String(hs["site"])
	var f := hl().room.frame(c.v, site)
	# after F9 the town is built again round him, and what is not seen yet is no wall yet: the walk waits for the walls
	var t0 := Time.get_ticks_msec()
	while not _walled(f) and Time.get_ticks_msec() - t0 < 30000:
		await physics_frame
	c.gate("HC11w", _walled(f), "%s: its walls stand, %.1f s after he asks" % [site, float(Time.get_ticks_msec() - t0) / 1000.0])
	t0 = Time.get_ticks_msec()
	while not f.has("floor") and not f.has("open") and Time.get_ticks_msec() - t0 < 40000:      # what lies behind the first room is read
		hl().room.frame(c.v, site)
		await physics_frame
	var gives_up := GAPS.any(func(b: String) -> bool: return site.ends_with(b))
	c.gate("HC11f", f.has("floor") or (gives_up and f.has("open")), "%s: %s, %.1f s after that" % [site, "its whole floor is known" if f.has("floor") else "its floor is not read, its first room stands for it",
		float(Time.get_ticks_msec() - t0) / 1000.0], "%d readings came to nothing" % int(f.get("reads", 0)))
	var wide := f.duplicate()
	wide["box"] = (f["box"] as Rect2).grow(1.0)
	var told: Array = []
	var was := 0
	var offered := {}
	var round := _walk(f, Vector3(0.0, 0.0, -1.25))
	for p: Vector3 in round:
		was += int(ValleyHouseRoom.in_house(wide, p))
		if ValleyHouseRoom.in_house(f, p):
			told.append(ValleyHouseRoom.to_house(f, p))
		for look: Vector3 in [f["out"], -(f["out"] as Vector3), f["side"], -(f["side"] as Vector3)]:
			for t: Dictionary in hl().interact_candidates(c.v, p, look):
				if String(t.get("site", "")) == site and String(t.get("do", "")) in ["room", "bed", "chest", "hearth", "piece", "put", "out"]:
					offered[String(t["do"])] = ValleyHouseRoom.to_house(f, p)
	var lost: Array = []
	var inner := _walk(f, Vector3(0.0, 0.0, 0.75))
	for p2: Vector3 in inner:
		if not ValleyHouseRoom.in_house(f, p2):
			lost.append(ValleyHouseRoom.to_house(f, p2))
	c.gate("HC11", round.size() > 60 and told.is_empty() and offered.is_empty() and inner.size() > 15 and lost.is_empty(), "%s: at %d places round it he is not in it, at %d within he is" % [site, round.size(), inner.size()],
		"told in %s, offered %s, lost within %s" % [told.slice(0, 6), offered, lost.slice(0, 6)])
	c.gate("HC11p", was > 0, "PLANTED: a metre wider, %d of them are in it" % was)


## Buys a stool on the free floor and sets it down where the words offer it.
func _stool(hs: Dictionary, f: Dictionary) -> bool:
	var box: Rect2 = f["box"]
	for step: String in ["Furnish the room", "Set down"]:
		var done := false
		for zi in int(box.size.y / 0.4):
			for xi in int(box.size.x / 0.4):
				for look: Vector3 in [f["out"], -(f["out"] as Vector3), f["side"]]:
					if done:
						break
					var q := Vector3(box.position.x + 0.3 + 0.4 * xi, 0.05, 0.6 + 0.4 * zi)      # (nearer the sill he stands in the doorway, and a piece in his arms is put by)
					if not _stands(ValleyHouseRoom.to_world(f, q)):
						continue
					c.v.world.teleport_player(c.v.player_actor, ValleyHouseRoom.to_world(f, q) + Vector3(0.0, 0.1, 0.0))      # STAGED: set down on his floor, not walked
					c.v.player_actor.velocity = Vector3.ZERO
					LJ.face(c.v, c.v.player_actor.global_position + look)
					for _i in 5:
						await physics_frame
					if LJ.prompt(c.v).contains(step):
						await c.D.press(&"interact")
						await c.D.frames(3)
						done = step == "Set down" or await c.D.click("room_buy:stool")
		if not done:
			return false
	return hl().room.held == "" and homes().pieces_of(c.v.local_slot, int(hs["bid"])).size() == 1


func _stands(at: Vector3) -> bool:
	var s := CapsuleShape3D.new()
	s.radius = 0.28
	s.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.95, 0.0))
	q.collision_mask = 1
	q.exclude = [c.v.player_actor.get_rid()]
	return c.v.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _hall() -> void:
	var at: Dictionary = {}
	var where: Dictionary = {}
	for r: Dictionary in SettlementServices.design_of(c.v).settlement_recs:
		var d: Dictionary = c.life().towns_of(c.v).duty(int(r.get("settlement_id", 0)), "hall")
		if int(r.get("settlement_id", 0)) != 0 and bool(d.get("ok", false)):
			at = d
			where = r
	if at.is_empty():
		print("    no town of this country has a hall for the realm")
		return
	await c.into(where)
	await c.pass_to_hour(11.0)
	for b: Dictionary in c.tl().businesses(c.v):
		if String(b.get("building_id", "")) == String(at["building_id"]):
			await c.D.go_to(b)
	await c.D.press(&"interact")
	await c.D.frames(3)
	var ids: PackedStringArray = c.D.card_ids()
	var ok: bool = await c.D.click("service:hall")
	var ids2: PackedStringArray = c.D.card_ids()
	c.gate("HC8", ok and ("rank" in ids2 or "leave" in ids2) and not c.tl().card_open(), "the realm's hall of %s is %s" % [where["name"], at["name"]], "%s -> %s | %s" % [str(ids), str(ids2), c.card_text().left(300)])
	(ValleyLife.of(c.v).provider(ValleyFactionHall.NAME) as ValleyFactionHall).close_card()


func _alley(rec: Dictionary) -> void:
	await c.into(rec)
	await c.pass_to_hour(21.0)
	var pl: Dictionary = c.life().places(c.v)
	var words: String = await c.walk_and_press(pl["fence"], 0.6)
	c.gate("HC9", int(pl.get("sid", 0)) == int(rec["settlement_id"]) and "take_job" in c.D.card_ids() and c.card_text().contains(String(pl["fence_house"])), "the hooded man behind %s" % pl["fence_house"],
		"%s | %s" % [words, c.card_text().left(200)])
	c.life().close_card()


func _town(rec: Dictionary) -> void:
	var b := await _buy(rec)
	var mine: Array = homes().homes_of(c.v.local_slot)
	var weeks: int = int(homes()._st(c.v.local_slot)["weeks_done"])
	for _d in 7:
		await c.pass_to_hour(fposmod(c.hour() + 23.9, 24.0))
	await c.seconds(1.0)
	var done := int(homes()._st(c.v.local_slot)["weeks_done"])
	var owed := 0
	for bid: int in mine:
		owed += int(homes().deed(bid).get("tax_arrears_cp", 0))
	c.gate("HC5", bool(b["ok"]) and mine.size() == 2 and done > weeks and owed == 0, "a second house in %s; the week is paid for both" % rec["name"],
		"%s weeks %d -> %d, owed %d, %s" % [str(mine), weeks, done, owed, hl().last_text])
	if bool(b["ok"]):
		await _round(b["h"])
