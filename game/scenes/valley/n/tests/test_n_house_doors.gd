extends "res://scenes/valley/n/tests/test_n_country_family_e2e.gd"
## Lane N: how the doors of the houses stand by the hour, and who goes through them (HouseDoors, docs/cloud/n/reach/house_doors.md). From New Journey,
## in Belorgard and in a village of the country; he is set down there (code), the hours go by (code), the purse is filled (code).
##   HD1 RULE     the rule by itself: a shop by day, in the rain, in winter, shut; a home; an empty house; his own, and his own under a notice
##   HD2 NIGHT    at eleven at night no door stands open, and where people sleep it is barred
##   HD3 DAY      at ten a trade's door stands open, and no door says another thing than the card at it
##   HD4 THROUGH  whoever is seen to go into a house or come out of one is named at its door while he does
##   HD5 HIS      the empty house is barred to him until he has bought it; then it gives way to him at any hour
##   HD6 WITHIN   whoever is in a house at night is not shut in
##   HD7 HOURS    the day told beforehand is the day as it comes
## Planted: N_DOORS_PLANT=wide (every door stands open, as it was): HD1, HD2, HD3, HD5, HD6 red. =locked_out (nobody is seen going through, his own door does not know him): HD4, HD6 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_house_doors.gd [-- seed=1]

const DAY_SHOP := {"biz": "smith", "trade_open": true, "day": true}


func _run() -> void:
	HouseDoors.planted = OS.get_environment("N_DOORS_PLANT")
	_rule()
	await super._run()


func _rule() -> void:
	var said := PackedStringArray()
	for row: Array in [
			[DAY_SHOP, "open"], [DAY_SHOP.merged({"wet": true}), "latch"], [DAY_SHOP.merged({"winter": true}), "open"], [DAY_SHOP.merged({"day": false}, true), "latch"],
			[{"biz": "general_shop", "trade_open": true, "day": true, "winter": true}, "latch"], [{"biz": "bank", "trade_open": true, "day": true}, "latch"],
			[DAY_SHOP.merged({"trade_open": false}, true), "bar"], [{"home_open": true, "day": true}, "latch"], [{"home_open": false}, "bar"],
			[{"empty": true, "home_open": true}, "bar"], [{"empty": true, "his": "mine"}, "latch"], [{"empty": true, "his": "held"}, "bar"]]:
		var got := String(HouseDoors.rule(row[0])["leaf"])
		if got != String(row[1]):
			said.append("%s: %s" % [row[0], got])
	_ok("HD1", said.is_empty(), "the rule by itself", "; ".join(said))


func doors() -> Dictionary:
	var out := HouseDoors.of(v).near(v.player_actor.global_position, 90.0)
	for id: String in out:
		out[id] = HouseDoors.of(v).leaf(id)          # (as of this minute)
	return out


func visits() -> HomeVisits:
	return ValleyLife.of(v).provider("home_visits") as HomeVisits


## The doors about him at night: {open: [], unbarred: [], homes: n}.
func night_of() -> Dictionary:
	var out := {"open": PackedStringArray(), "unbarred": PackedStringArray(), "homes": 0, "n": 0}
	var d := doors()
	for id: String in d:
		out["n"] += 1
		if String(d[id]["leaf"]) == "open":
			(out["open"] as PackedStringArray).append(id)
		if String(d[id]["why"]) == "night" or String(d[id]["why"]) == "someone_home":
			out["homes"] += 1
			if String(d[id]["leaf"]) != "bar":
				(out["unbarred"] as PackedStringArray).append(id)
	return out


## The homes about him whose card says another thing than their door.
func against_cards() -> PackedStringArray:
	var out := PackedStringArray()
	var d := doors()
	for id: String in d:
		if HouseDoors.of(v)._business(v, id).is_empty() and String(d[id]["why"]) != "empty" and String(d[id]["why"]) != "mine" and String(d[id]["kind"]) == "house":
			if HouseDoors.of(v)._country.has(id):
				visits().knock_town(v, id)
			else:
				visits().knock(v, id)
			var c := visits().last_card
			var in_ok := (c.get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x["id"]) == "go_in")
			await shut()
			if in_ok != (String(d[id]["leaf"]) != "bar"):
				out.append("%s %s, card %s" % [id, d[id]["leaf"], in_ok])
	return out


func against_hours() -> PackedStringArray:
	var out := PackedStringArray()
	var d := doors()
	for id: String in d:
		var row: Dictionary = HouseDoors.of(v).day(id)[int(TownLife.hour_of(v))]
		if String(row["leaf"]) != String(d[id]["leaf"]) and not String(d[id]["why"]) in ["weather", "cold"]:
			out.append("%s: told %s (%s), is %s (%s)" % [id, row["leaf"], row["why"], d[id]["leaf"], d[id]["why"]])
	return out


func _play() -> void:
	var slot := v.local_slot
	var there := v.player_actor.global_position
	# ---- Belorgard
	var home := Vector3.INF
	var hs := visits().homes(v)
	for site: String in hs:
		if site.begins_with("cottage"):
			home = (hs[site]["door"] as Vector3) + (hs[site]["out"] as Vector3) * 3.0
	LJ.stand(v, home)
	await D.frames(60)
	await hour_to(10.0)
	var b_cards := await against_cards()
	var b_day := doors()
	var b_hours := against_hours()
	await hour_to(23.0)
	var b_night := night_of()
	# ---- the village
	LJ.stand(v, there)
	await D.frames(120)
	await hour_to(10.0)
	var v_cards := await against_cards()
	var v_day := doors()
	var v_hours := against_hours()
	var open_n := 0
	for d0: Dictionary in [b_day, v_day]:
		for id: String in d0:
			open_n += int(String(d0[id]["leaf"]) == "open")
			print("NOTE ten o'clock: %s %s (%s)" % [id, d0[id]["leaf"], d0[id]["why"]])
	_ok("HD3", open_n > 0 and b_day.size() >= 4 and v_day.size() >= 4 and b_cards.is_empty() and v_cards.is_empty(), "by day %d doors stand open, and none says another thing than its card" % open_n, "; ".join(b_cards + v_cards))
	await _own(slot)
	await _through()
	LJ.stand(v, there)
	await hour_to(23.0)
	var v_night := night_of()
	_ok("HD2", (b_night["open"] as PackedStringArray).is_empty() and (v_night["open"] as PackedStringArray).is_empty() and (b_night["unbarred"] as PackedStringArray).is_empty() and (v_night["unbarred"] as PackedStringArray).is_empty()
		and int(b_night["homes"]) > 2 and int(v_night["homes"]) > 2, "at eleven at night no door stands open, and where people sleep it is barred", str([b_night, v_night]))
	b_hours.append_array(v_hours)
	b_hours.append_array(against_hours())
	_ok("HD7", b_hours.is_empty(), "the day told beforehand is the day as it comes", "; ".join(b_hours))
	await _within()


func _own(slot: int) -> void:
	var rows := TownDuties.homes_of(v, int(rec["settlement_id"]))
	if rows.is_empty():
		_ok("HD5", false, "the village has an empty house")
		return
	var h: Dictionary = rows[0]
	var id := String((h["building"] as Dictionary)["id"])
	var before_it := HouseDoors.of(v).leaf(id)
	v.session.surfaces.credit_coin(slot, 1500)          # STAGED: the price is not earned here
	v.session.purse.reconcile(slot)
	await home_door(h)
	var bought: bool = await D.click("home_buy")
	await shut()
	await hour_to(22.5)
	var after := HouseDoors.of(v).leaf(id)
	_ok("HD5", String(before_it["leaf"]) == "bar" and not bool(before_it["yields"]) and bought and String(after["leaf"]) == "latch" and bool(after["yields"]), "the empty house is barred to him until it is his", str([before_it, bought, after]))


## Two stretches of the day by the running clock, in the middle of the village.
func _through() -> void:
	var tw := town(rec)
	var hd := HouseDoors.of(v)
	var was := {}                    # who -> his phase
	var named := {}                  # "who house" -> the frame he was last named at it
	var missed := PackedStringArray()
	var seen := 0
	var frame_n := 0
	LJ.stand(v, Vector3((rec["pos"] as Vector2).x, 0.0, (rec["pos"] as Vector2).y))
	for h: float in [11.95, 17.95]:
		await hour_to(h)
		was.clear()
		for _i in 2400:
			await physics_frame
			frame_n += 1
			var d := hd.near(v.player_actor.global_position, 70.0)
			for id: String in d:
				for p: Dictionary in d[id]["passing"]:
					named["%s %s" % [p["key"], id]] = frame_n
			for a: SettlementCrowd.Agent in tw.agents:
				var ph: StringName = a.phase if a.drawn and a.synced else &""
				var old: StringName = was.get(a.key, &"")
				was[a.key] = a.phase if a.drawn or a.phase == SettlementCrowd.PH_INDOORS else &""
				if old == SettlementCrowd.PH_WALK and a.phase == SettlementCrowd.PH_INDOORS:      # he went in: somebody named him at that door just now
					var an := String(a.spots[a.entry]["anchor"]).trim_prefix("b:")
					if d.has(an):
						seen += 1
						if frame_n - int(named.get("%s %s" % [a.key, an], -999)) > 30:
							missed.append("in %s %s" % [a.name, an])
				elif old == SettlementCrowd.PH_INDOORS and ph == SettlementCrowd.PH_WALK:
					for id2: String in d:
						if HouseDoors._at_door(a.pos2, Vector2((d[id2]["door"] as Vector3).x, (d[id2]["door"] as Vector3).z), Vector2((d[id2]["out"] as Vector3).x, (d[id2]["out"] as Vector3).z)):
							seen += 1
							if not (d[id2]["passing"] as Array).any(func(p2: Dictionary) -> bool: return String(p2["key"]) == a.key):
								missed.append("out %s %s" % [a.name, id2])
							break
	_ok("HD4", seen >= 4 and missed.is_empty(), "%d times somebody went in or came out, each time named at the door" % seen, "; ".join(missed))


func _within() -> void:
	var d := doors()
	for id: String in d:
		if String(d[id]["leaf"]) != "bar" or String(d[id]["why"]) != "night" or bool(d[id]["yields"]):
			continue
		visits()._step_town(v, visits().town_house(v, id), true)      # STAGED: he is set in the house, as by its card
		await D.frames(30)
		var r := HouseDoors.of(v).leaf(id)
		_ok("HD6", String(r["leaf"]) == "bar" and bool(r["yields"]), "who is in a house at night is not shut in", str(r))
		return
	_ok("HD6", false, "a barred house to stand in", str(d.size()))
