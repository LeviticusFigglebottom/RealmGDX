extends "res://scenes/valley/n/tests/test_n_country_family_e2e.gd"
## Lane N, the wishes of the second month (docs/cloud/n/reach/wishes.md): a house in a village of the country, bought, entered, lived in and
## lost, by keys. From New Journey; he is set down before the door (code), the purse is filled (code), the weeks go by (code). E, the card's
## buttons, W, F5 and F9 are his.
##   WH1 BUY     at the door of an empty house: for sale, bought, and he walks in through his own door with the same key
##   WH2 ROOM    within: a bed, a chest and (where that people's houses have one) a hearth, each on the key where he stands before it; he
##               walks to each with W, over the floor there is, from one to the next
##   WH3 LIVED   money into the chest; a night in the bed; F5 and F9 in the room: he stands in it, the money lies there
##   WH4 LEAVE   out by the doorway: he stands before the house, and the deed hangs beside the door
##   WH5 LOST    weeks without paying: the notice, the door is shut to him; paid, and he goes in again
##   WH6 EVERY   the empty houses of every town of this country have such a room (read, not walked)
## Planted: N_WISH_PLANT=bare (the room is read, nothing in it): WH1, WH2, WH6 red. =thin (braces and posts are not seen): WH2 red with seed=1 on batch 11's country.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_wish_house_e2e.gd [-- seed=1]


var off_by := 0.0                # the farthest he ever stood from a place he walked to


func _run() -> void:
	CountryRoom.planted = OS.get_environment("N_WISH_PLANT")
	await super._run()


func life() -> ValleyHomesLife:
	return ValleyLife.of(v).provider("property") as ValleyHomesLife


func frame(site: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000:              # (until its house has grown and been read; till then its door has the card)
		var f := life().room.frame(v, site)
		if not f.is_empty():
			return f
		await physics_frame
	return {}


## With W to the place before `kind`, looking at it; the words of the key there.
func before(f: Dictionary, kind: String) -> String:
	await shut()
	for l: Dictionary in f["looks"]:
		if HomeVisits.plain_kind(String(l["kind"])) == kind:
			var p: Vector3 = l["pos"]
			var yaw := float(l["yaw"])
			var look := p + Vector3(sin(yaw), 0.0, cos(yaw))
			var sill: float = (f["door"] as Vector3).y
			if absf(p.y - sill) < 1.0 and absf(v.player_actor.global_position.y - sill) < 1.0:
				await walk(p)
			else:                                          # STAGED: on the upper floor, or down from it; the stair is not climbed here
				v.world.teleport_player(v.player_actor, p + Vector3(0.0, 0.1, 0.0))
				v.player_actor.velocity = Vector3.ZERO
				await D.frames(12)
			LJ.face(v, look)
			await D.frames(12)
			print("NOTE before the %s: %.2f m off, '%s'" % [kind, Vector2(p.x - v.player_actor.global_position.x, p.z - v.player_actor.global_position.z).length(), v.interact_prompt()])
			off_by = maxf(off_by, Vector2(p.x - v.player_actor.global_position.x, p.z - v.player_actor.global_position.z).length())
			return v.interact_prompt()
	return ""


## Over the floor of the room he is in to `to`, by the cells reached from its door: back to the door, then on. A place no way leads to is not reached.
func walk(to: Vector3) -> void:
	var h := _house_now()
	if h.is_empty():
		await D.run_to(to, to, 0.35)
		return
	var b: Dictionary = h["building"]
	var pf: Dictionary = (v.world.region.sites_kit as Object).call(&"prefab", h["part"])
	var g: Dictionary = CountryRoom.floor_of(pf) if pf.has("room") else CountryRoom.lay(pf).get("grid", {})
	var seen: Dictionary = g["seen"]
	var w := int(g["w"])
	var world := func(i: int) -> Vector3:
		var c := InnRoom._at(i, g["lo"], w)
		var q: Vector2 = (b["pos"] as Vector2) + SettlementPlanner.in_world(b, c)
		return Vector3(q.x, v.player_actor.global_position.y, q.y)
	var way := func(at: Vector3) -> Array:                  # from the cell nearest `at` to the door
		var here := -1
		var m := INF
		for i: int in seen:
			var p: Vector3 = world.call(i)
			var e := Vector2(p.x - at.x, p.z - at.z).length()
			if e < m:
				m = e
				here = i
		var out: Array = [here]
		while int(seen[here]) > 0:
			for o: int in [1, -1, w, -w]:
				if seen.has(here + o) and int(seen[here + o]) == int(seen[here]) - 1:
					here += o
					break
			out.append(here)
		return out
	var there: Array = way.call(to)
	there.reverse()
	var from: Array = way.call(v.player_actor.global_position)
	while from.size() > 1 and there.size() > 1 and from[-2] == there[1]:      # no farther back than where the two ways part
		from.pop_back()
		there.pop_front()
	var all: Array = from + there.slice(1)
	for k in all.size():
		if k % 3 == 2 or k == all.size() - 1:
			await w_to(world.call(int(all[k])), 0.2 if k == all.size() - 1 else 0.3)


## W held, the eyes toward `to`, until he is within `stop` or has got no nearer for a second.
func w_to(to: Vector3, stop: float) -> void:
	Input.action_press(&"move_forward")
	var best := INF
	var still := 0
	while still < 60:
		var p := v.player_actor.global_position
		var left := Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop:
			break
		LJ.face(v, to)
		still = 0 if left < best - 0.02 else still + 1
		best = minf(best, left)
		await physics_frame
	Input.action_release(&"move_forward")
	await D.frames(3)


func _house_now() -> Dictionary:
	for site: String in ValleyHomes.of(v.session).site_ids():
		var h := ValleyHomes.of(v.session).house(site)
		if h.has("part") and (h["building"] as Dictionary)["pos"].distance_to(Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)) < 12.0 and inside(life().room.frame(v, site)):
			return h
	return {}


func inside(f: Dictionary) -> bool:
	return ValleyHouseRoom.in_house(f, v.player_actor.global_position)


func _play() -> void:
	var slot := v.local_slot
	var homes := ValleyHomes.of(v.session)
	var rows := TownDuties.homes_of(v, int(rec["settlement_id"]))
	if rows.is_empty():
		_ok("WH1", false, "the village has an empty house", rec["name"])
		return
	var h: Dictionary = rows[0]
	var bid := int(h["bid"])
	var site := String(h["site"])
	v.session.surfaces.credit_coin(slot, 1500)          # STAGED: the price is not earned here
	v.session.purse.reconcile(slot)
	await hour_to(11.0)
	var card := await home_door(h)
	var f := await frame(site)                           # (asked at the door: a house over 60 m off is not read)
	var bought: bool = await D.click("home_buy")
	await D.frames(60)
	await shut()
	await D.run_to((f.get("door", h["door"]) as Vector3) + (h["out"] as Vector3) * 0.9, h["door"], 0.3)
	await D.frames(20)
	var said := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(30)
	_ok("WH1", bought and homes.owner_of(bid) == slot and not f.is_empty() and inside(f) and LJ.card_ids(v).is_empty(), "he buys %s and goes in by its door" % h["label"], str([bought, f.is_empty(), said, card.left(120)]))
	if f.is_empty() or not inside(f):
		return
	var words := {}
	for kind: String in ["hearth", "bed", "chest"]:
		words[kind] = await before(f, kind)
	var has := (f["looks"] as Array).map(func(l: Dictionary) -> String: return HomeVisits.plain_kind(String(l["kind"])))
	_ok("WH2", inside(f) and off_by < 0.5 and has.has("bed") and has.has("chest") and String(words["bed"]).contains("Sleep") and String(words["chest"]).contains("chest") and (not has.has("hearth") or String(words["hearth"]).contains("hearth")),
		"in the room a bed, a chest and the hearth are on the key", str([has, words, (f.get("fitted", []) as Array).map(func(p: Dictionary) -> String: return String(p["kind"]))]))
	await before(f, "chest")
	await D.press(&"interact")
	await D.frames(8)
	var put: bool = await D.click("chest_put_money")
	await shut()
	await hour_to(21.5)
	var day0 := TownLife.today(v)
	await before(f, "bed")
	await D.press(&"interact")
	for _i in 1800:
		await physics_frame
		if TownLife.today(v) > day0 and TownLife.hour_of(v) >= 5.0 and not v.back_is_taken():
			break
	await D.frames(60)
	var slept := TownLife.today(v) == day0 + 1
	var stood := v.player_actor.global_position
	await reload()
	homes = ValleyHomes.of(v.session)
	var f2 := await frame(site)
	var now := v.player_actor.global_position
	_ok("WH3", put and slept and int(homes.stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0)) == 10 and not f2.is_empty() and inside(f2) and now.distance_to(stood) < 0.6,
		"money in the chest, a night in the bed, and F5 and F9 leave him in his room", str([put, slept, homes.stash_of(slot, bid), stood, now]))
	await shut()
	await D.run_to((f2["door"] as Vector3) - (f2["out"] as Vector3) * 0.6, (f2["door"] as Vector3) + (f2["out"] as Vector3) * 2.0, 0.35)
	await D.frames(12)
	var out_words := v.interact_prompt()
	await D.press(&"interact")
	await D.frames(30)
	var is_out := not inside(f2)
	var by := ValleyHomesLife.deed_point(f2)
	await D.run_to(by + (f2["out"] as Vector3) * 0.9, by, 0.35)
	await D.frames(20)
	_ok("WH4", out_words.contains("Step outside") and is_out and v.interact_prompt().contains("deed"), "out by the doorway, and the deed hangs beside it", str([out_words, is_out, v.interact_prompt()]))
	await _lost(slot, homes, h, bid, site)
	await _every()


func _lost(slot: int, homes: ValleyHomes, h: Dictionary, bid: int, site: String) -> void:
	await shut()
	var have := homes.purse_of(slot)
	v.session.surfaces.credit_coin(slot, -have)          # STAGED: he has lost all he had
	v.session.purse.reconcile(slot)
	var late := {}
	for _w in 6:
		if homes.is_seized(slot, bid):
			break
		if late.is_empty() and int(homes.home_state(slot, bid)["weeks_late"]) > 0:
			late = holding("house:%d" % bid)
		for _d in 7:
			ValleyOrientation.pass_minutes(v, 1440)
			await D.frames(20)
		await shut()
	await hour_to(11.0)
	var seized := homes.is_seized(slot, bid)
	var shut_row := holding("house:%d" % bid)
	var told: bool = String(late.get("urgent", "")).contains("at its door") and int(late["lost_in_days"]) in range(1, 22) and late["cure_pos"] is Vector3 and int((late["week"] as Dictionary).get("tick", 0)) > 0 \
		and int(shut_row.get("lost_in_days", -1)) == 0 and String(shut_row["urgent"]).contains("yours again")
	_ok("WH5", told, "the page of what he owns names the danger, its day and its cure", str(late.get("urgent", "no row")))
	var card := await home_door(h)
	var f := await frame(site)                           # (asked at the door: a house over 60 m off is not read)
	var barred := life().room.is_shut(site) and not inside(f)
	var owed := int(homes.deed(bid).get("tax_arrears_cp", 0))
	v.session.surfaces.credit_coin(slot, 600)
	v.session.purse.reconcile(slot)
	await home_door(h)
	var paid: bool = await D.click("home_pay")
	await D.frames(60)
	await shut()
	await D.run_to((f["door"] as Vector3) + (h["out"] as Vector3) * 0.9, h["door"], 0.3)
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(30)
	_ok("WH5", seized and barred and owed > 0 and paid and not homes.is_seized(slot, bid) and inside(f), "unpaid for weeks the town shuts it to him; paid, and he goes in again", str([seized, barred, owed, paid, inside(f), card.left(160)]))


## The row `id` begins with of the page of what he owns; asked twice it must be the same and change nothing.
func holding(begins: String) -> Dictionary:
	var state := func() -> String:
		var s := v.session
		return str([ValleyHomes.of(s).to_dict(v.local_slot), ValleyManor.of(s).to_dict(v.local_slot), ValleyLand.of(v).capture_slot(v.local_slot), ValleyShare.of(v).capture_slot(v.local_slot),
			s.surfaces.coin_of(v.local_slot), v.get_child_count()])
	var was: String = state.call()
	var a := ValleyHoldings.holdings(v.session, v.local_slot)
	if str(a) != str(ValleyHoldings.holdings(v.session, v.local_slot)) or was != state.call():
		print("NOTE the page changed what it read")
		return {}
	for r: Dictionary in a:
		if String(r["id"]).begins_with(begins):
			print("NOTE holding: %s" % str(r))
			return r
	return {}


func _every() -> void:
	var bare := PackedStringArray()
	var n := 0
	var t0 := Time.get_ticks_msec()
	var kit: Object = v.world.region.sites_kit
	var seen := {}
	for site: String in ValleyHomes.of(v.session).site_ids():
		var h := ValleyHomes.of(v.session).house(site)
		if not h.has("rec") or seen.has(SettlementDoors.key_of(h["part"])):
			continue
		seen[SettlementDoors.key_of(h["part"])] = true
		n += 1
		var pf: Dictionary = kit.call(&"prefab", h["part"])
		var t1 := Time.get_ticks_msec()
		var r: Dictionary = {"looks": pf["looks"], "pieces": []} if pf.has("room") else CountryRoom.lay(pf)      # its own room (OwnRoom), or the one read
		var kinds := (r["looks"] as Array).map(func(l: Dictionary) -> String: return HomeVisits.plain_kind(String(l["kind"])))
		print("NOTE %s (%s, %s): %s; set down: %s; own uses %s; %d ms" % [h["label"], h["rec"]["culture"], h["part"]["type"], kinds, (r["pieces"] as Array).map(func(p: Dictionary) -> String: return String(p["kind"])), (pf.get("uses", []) as Array).map(func(u: Dictionary) -> String: return String(u["kind"])), Time.get_ticks_msec() - t1])
		if not (kinds.has("bed") and kinds.has("chest")):
			bare.append("%s (%s, %s) %s" % [h["label"], h["rec"]["culture"], h["part"]["type"], kinds])
	_ok("WH6", n > 0 and bare.is_empty(), "each of the %d empty houses of this country has a room with bed and chest" % n, "%s; %d s" % [", ".join(bare), (Time.get_ticks_msec() - t0) / 1000])
