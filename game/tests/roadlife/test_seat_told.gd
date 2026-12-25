extends "res://tests/roadlife/test_region_ride.gd"
## Cloud U: the seat of the realm and the nearest city, as he hears of them (SeatWays; docs/cloud/u/SEAT.md). New Journey with the country
## as every new journey has it; everything is read off what the player reads, and held against the Chronicle's own rows.
##   ST1  the notice board at home has them, by name, with the way
##   ST2  a fingerpost out in the country, read by the key: the arm that leads there names them
##   ST3  two travellers asked the way each add a sentence, and not the same one
##   ST4  the board of a country town, and a keeper there who is asked about the town
##   A world with neither (preset=frontier_colonies seed=4 has no city, seed=9 neither): none of them says a word of it.
##   ST5  planted: a way turned about, and silence, are caught by the same reading; a realm that has fallen has no seat any more
## Run: godot --headless --path game --script res://tests/roadlife/test_seat_told.gd   -- seed=1 preset=old_empire

var truth := {}                       # {seat: {sid, name}, city: {...}}, off the Chronicle and the ground


func _run() -> void:
	var sd := 1
	var preset := "old_empire"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			sd = int(a.get_slice("=", 1))
		elif a.begins_with("preset="):
			preset = a.get_slice("=", 1)
	var j := await LJ.begin(self, "seat_told", preset, sd)
	v = j.get("v")
	var up := bool(j.get("ok", false)) and v.world.region != null and v.world.region.design != null
	_gate("ST0", up, "New Journey boots the valley with its country", String(j.get("error", "")))
	if not up:
		await _end(j)
		return
	v.enable_autosave = false
	v.world.arrival_timeout_s = 300.0
	v.session.game_session.config_overrides["travel.encounter_rate"] = 0.0
	for _i in 10:
		await physics_frame
	rl = ValleyLife.of(v).provider("roadlife") as RoadLife
	_pass_to(11.0)
	_read_truth(AwayTown.home_of(v))
	print("  the Chronicle: seat %s, city %s" % [str(truth["seat"]), str(truth["city"])])
	_board_at_home()
	await _post()
	await _travellers()
	await _country_town()
	await _end(j)


func _pass_to(h: float) -> void:
	ValleyOrientation.pass_minutes(v, maxi(1, roundi(fposmod(h * 60.0 - rl.now_min(v), 1440.0))))
	(v.living_clock as LivingClock).flush_jobs()


## The seat and the city as one finds them without SeatWays: the row of the town, its realm's capital; the nearest place of tier 3 with a
## city's ground, else the nearest without ground.
func _read_truth(sid: int) -> void:
	truth = {"seat": {}, "city": {}}
	var by := {}
	for r: Dictionary in v.session.chronicle.call(&"get_settlements"):
		by[int(r["id"])] = r
	for l: Dictionary in v.session.chronicle.call(&"get_realms"):
		if int(l["id"]) == int(by[sid]["owner"]) and bool(l["alive"]) and by.has(int(l["capital"])) and int(by[int(l["capital"])]["owner"]) == int(l["id"]):
			truth["seat"] = {"sid": int(l["capital"]), "realm": String(l["name"])}
	var ground := _ground()
	var tier := {}
	for rec: Dictionary in v.world.region.design.settlement_recs:
		tier[int(rec["settlement_id"])] = String(rec["tier"])
	var best := INF
	for id: int in by:
		if int(by[id]["tier"]) < 3 or int(by[id]["population"]) <= 0 or (ground.has(id) and not String(tier.get(id, "")) in ["city", "metropolis", "capital"]):
			continue
		var d := (ground[id] as Vector2).distance_to(ground[sid]) if ground.has(id) else 1.0e6 + _chron(id, sid, by).length()
		if d < best:
			best = d
			truth["city"] = {"sid": id}
	for k: String in truth:
		if not (truth[k] as Dictionary).is_empty():
			var id2 := int(truth[k]["sid"])
			truth[k]["name"] = v.session.settlement_name(id2)
			truth[k]["walked"] = ground.has(id2)


func _ground() -> Dictionary:
	var out := {}
	for h: Dictionary in v.world.region.design.plan["hamlets"]:
		out[int(h["settlement_id"])] = h["pos"]
	return out


static func _chron(id: int, from: int, by: Dictionary) -> Vector2:
	return Vector2(float(by[id]["x"]) - float(by[from]["x"]), float(by[id]["z"]) - float(by[from]["z"]))


## The quarter the place `t` lies in, from `p` on this ground: by its own place, or past the edge on its true bearing from home.
func _quarter(t: Dictionary, p: Vector2) -> String:
	var g := _ground()
	if g.has(int(t["sid"])):
		return TownWorld.way_word((g[int(t["sid"])] as Vector2) - p)
	var by := {}
	for r: Dictionary in v.session.chronicle.call(&"get_settlements"):
		by[int(r["id"])] = r
	var d := _chron(int(t["sid"]), AwayTown.home_of(v), by)
	return TownWorld.way_word(d.normalized() * maxf(d.length() / 16.0, float(v.world.region.design.plan["bounds"]["size_m"])) - p)


## What is wrong with `text`, read at `p` in the town `sid` (0: on the road): it must name the seat with its realm and the city, each with its way,
## and say of neither where there is none. `any`: one of the two is enough.
func _wrong(text: String, p: Vector2, sid: int, any := false) -> String:
	var faults: Array = []
	var good := 0
	for k: String in ["seat", "city"]:
		var t: Dictionary = truth[k]
		if t.is_empty():
			if text.contains("seat of") if k == "seat" else (text.contains("nearest city") or text.contains("a city")):
				return "tells of a %s where there is none: %s" % [k, text]
		elif not text.contains(String(t["name"])) and not (int(t["sid"]) == sid and k == "seat" and text.contains(String(t["realm"]))):
			faults.append("no word of %s" % t["name"])
		elif int(t["sid"]) != sid and not text.contains(_quarter(t, p)):
			return "%s does not lie that way (%s)" % [t["name"], _quarter(t, p)]
		else:
			good += 1
	if text.contains("{"):
		return "unfilled"
	return "" if faults.is_empty() or (any and good > 0) else ", ".join(PackedStringArray(faults))


## The same reading with a planted fault: true when `_wrong` sees it.
func _planted(read: Callable, p: Vector2, sid: int) -> bool:
	if _bare():
		return _guessed(read, p, sid)
	SeatWays.planted_turned = true
	var turned := _wrong(read.call(), p, sid) != "" or [truth["seat"], truth["city"]].all(func(t: Dictionary) -> bool: return t.is_empty() or int(t["sid"]) == sid)
	SeatWays.planted_turned = false
	SeatWays.planted_silent = true
	var silent := _wrong(read.call(), p, sid) != ""
	SeatWays.planted_silent = false
	return turned and silent


## A world with neither seat nor city: the planted fault there is one who names a place all the same.
func _bare() -> bool:
	return truth["seat"].is_empty() and truth["city"].is_empty()


func _guessed(read: Callable, p: Vector2, sid: int) -> bool:
	SeatWays.planted_guess = true
	var out := _wrong(read.call(), p, sid) != ""
	SeatWays.planted_guess = false
	return out


static func _facts(card: Dictionary) -> String:
	return " | ".join(PackedStringArray((card.get("facts", []) as Array).map(func(f: Dictionary) -> String: return "%s: %s" % [f["k"], f["v"]])))


func _board_at_home() -> void:
	var home := AwayTown.home_of(v)
	var vd: Object = v.deeds_presenter
	var read := func() -> String:
		vd.call(&"open_board")
		var card: Control = v.hud_orchestrator.interaction_card
		# Only the rows about them, each with what stands beside it: the town's own name is on the card in any case.
		var labels: Array = card.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
		var rows: Array = []
		for i in labels.size() - 1:
			if String(labels[i]).begins_with("The seat of ") or String(labels[i]).begins_with("The nearest city"):
				rows.append("%s: %s" % [labels[i], labels[i + 1]])
		var out := " | ".join(PackedStringArray(rows))
		LJ.press_card(v, "leave")
		if v._is_any_modal_open():
			vd.get(&"_card").call(&"dismiss")
		return out
	var said: String = read.call()
	_gate("ST1", _wrong(said, Vector2.ZERO, home) == "", "the notice board at home", "%s; %s" % [_wrong(said, Vector2.ZERO, home), said])
	_gate("ST1p", _planted(read, Vector2.ZERO, home), "planted: turned about or left out, it is caught")


func _post() -> void:
	var vr := ValleyLife.of(v).provider("rumours") as ValleyRumours
	var posts: Array = v.world.region.roadside.items.filter(func(it: Dictionary) -> bool: return String(it["kind"]) == "signpost")
	print("  %d posts" % posts.size())
	var before := v.world.region.roadside.digest()
	var read_ok := 0
	for it: Dictionary in posts:
		var w := SeatWays.of(v, 0, it["pos"])
		_read_truth(int(w["here"]))
		var line := SeatWays.post_line(v, it)
		# By the net itself: is there a road from here to them that an arm of the post stands for?
		var want := 0
		var bad := ""
		for k: String in ["seat", "city"]:
			var t: Dictionary = truth[k]
			if t.is_empty():
				continue
			var road := _road_to(String(it["node"]), t)
			var arm: Array = (it["arms"] as Array).filter(func(a: Dictionary) -> bool: return String(a["road"]) == road)
			if arm.is_empty():
				continue
			want += 1
			if not line.contains(String(t["name"])):
				bad = "%s leaves out %s" % [it["node"], t["name"]]
			elif not line.contains(TownWorld.way_word(arm[0]["dir"])) and not arm.any(func(a: Dictionary) -> bool: return String(a["place"]) == String(t["name"])):
				bad = "%s has it on another arm: %s" % [it["node"], line]
		if want == 0 and line != "":
			bad = "%s says what no road leads to: %s" % [it["node"], line]
		if bad != "":
			_gate("ST2", false, "every fingerpost", bad)
			return
		read_ok += int(want > 0)
	_gate("ST2", read_ok > 0 or (truth["seat"].is_empty() and truth["city"].is_empty()), "every fingerpost names them on the arm that leads there", "%d of %d posts" % [read_ok, posts.size()])
	var best: Dictionary = {}
	for it: Dictionary in posts:
		if SeatWays.post_line(v, it) != "" and (best.is_empty() or (it["pos"] as Vector2).length() < (best["pos"] as Vector2).length()):
			best = it
	if best.is_empty():
		return
	var at: Vector2 = best["pos"]
	var stand := at + (best["face"] as Vector2) * 1.6
	await _stand(stand, at)
	for _i in 12:
		await physics_frame
		await process_frame
	var prompt := LJ.prompt(v)
	await LJ.press(self, v, &"interact")
	for _i in 4:
		await process_frame
	var small := String(vr.last_sign.get("small", ""))
	v.session.surfaces.flush()
	var journal := str(v.session.surfaces.player_state(v.local_slot).get("journal", ""))
	_gate("ST2a", small != "" and small == SeatWays.post_line(v, best) and journal.contains(small.left(40)), "read by the key, it stands in his journal", "%s -> %s" % [prompt, small])
	_gate("ST2b", v.world.region.roadside.digest() == before, "the posts stand as they were planned")
	SeatWays.planted_silent = true
	var mute := SeatWays.post_line(v, best)
	SeatWays.planted_silent = false
	SeatWays.planted_fallen_seat = true
	SeatWays.planted_guess = true
	var still := SeatWays.post_line(v, best)
	SeatWays.planted_fallen_seat = false
	SeatWays.planted_guess = false
	_gate("ST2p", mute == "" and mute != small and still != "", "planted: a post that says nothing is not taken for this one")
	if v._is_any_modal_open():
		await LJ.press(self, v, &"ui_cancel")


func _road_to(node: String, t: Dictionary) -> String:
	var g := rl.net()
	var to := String((g.sids as Dictionary).get(int(t["sid"]), ""))
	if to == "":
		var by := {}
		for r: Dictionary in v.session.chronicle.call(&"get_settlements"):
			by[int(r["id"])] = r
		var home := AwayTown.home_of(v)
		to = RoadRoutes.gate_toward(g, String(g.sids[home]), _chron(int(t["sid"]), home, by))
	var w := RoadRoutes.way(g, node, to)
	return String(w[0].road) if not w.is_empty() else ""


## Two travellers, met on the road and asked by the card's button.
func _travellers() -> void:
	var said: Array = []
	var asked := {}
	var bad := ""
	var ids: Array = rl.roads(v).keys()
	ids.sort()
	for id: String in ids:
		var r: Dictionary = rl.roads(v)[id]
		if said.size() >= 2 or not bool(r.get("region", false)):
			continue
		var s := 60.0
		while s < float(r["len"]) - 40.0 and said.size() < 2:
			var p: Vector2 = rl.road_point(r, s).p
			s += 120.0
			if not await _stand(p, p + Vector2(1, 0)):
				continue
			rl._t_acc = 1.0
			for _i in 4:
				await physics_frame
			for q: Dictionary in rl.near():
				if asked.has(q["sid"]) or String(q.get("state", "")) == "flee" or said.size() >= 2:
					continue
				var pp: Vector3 = q["pos"]
				if not await _stand(Vector2(pp.x, pp.z) + Vector2(1.6, 0.0), Vector2(pp.x, pp.z)):
					continue
				for _i in 8:
					await physics_frame
					await process_frame
				if not LJ.prompt(v).begins_with("[@interact] Talk to "):
					continue
				await LJ.press(self, v, &"interact")
				if not rl._card_open() or not LJ.press_card(v, "way"):
					continue
				await process_frame
				var text := String(rl.last_card.get("body", ""))
				var who: Vector3 = rl._talk["pos"]
				asked[String(rl._talk["sid"])] = true
				_read_truth(int(SeatWays.of(v, 0, Vector2(who.x, who.z))["here"]))
				# His first sentences are about the road he stands on; what he adds is judged.
				var more := text.trim_prefix(RoadLife.fill(String(RoadLife._talk_doc().get("reply_way", "")), rl.vars_of(rl._talk)).trim_suffix("\"")).strip_edges()
				var inside := int(SeatWays.of(v, 0, Vector2(who.x, who.z))["here"]) if more.contains("here") or more.contains("You are") else 0
				var fault := _wrong(more, Vector2(who.x, who.z), inside, true)
				bad = fault if fault != "" else bad
				print("  asked %s: %s" % [rl._talk.get("names", ["?"]), text])
				said.append(more)
				var way := func() -> String: return SeatWays.way_line("", v, who, 0)
				if said.size() == 1:
					_gate("ST3p", _one_wrong(way, Vector2(who.x, who.z)), "planted: a traveller who points the wrong way, or says nothing, is caught")
				LJ.press_card(v, "leave")
				await process_frame
	_gate("ST3", said.size() == 2 and bad == "" and (said[0] != said[1] or _bare()), "two travellers asked the way", "%s; %s" % [bad, str(said)])


func _one_wrong(read: Callable, p: Vector2) -> bool:
	if _bare():
		return _guessed(read, p, 0)
	SeatWays.planted_turned = true
	var turned := _wrong(read.call(), p, 0, true) != ""
	SeatWays.planted_turned = false
	SeatWays.planted_silent = true
	var silent := _wrong(read.call(), p, 0, true) != ""
	SeatWays.planted_silent = false
	return turned and silent


## The nearest country town with a board: its board by the key, and a keeper asked about the town.
func _country_town() -> void:
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var boards := TownBoard.boards(v.world.region.design)
	if boards.is_empty():
		_gate("ST4", false, "a country town with a board", "none")
		return
	boards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).length() < (b["pos"] as Vector2).length())
	var bd: Dictionary = boards[0]
	var sid := int(String(bd["sid"]).trim_prefix("s"))
	_read_truth(sid)
	var at: Vector2 = bd["pos"]
	var mid: Vector2 = _ground()[sid]
	var spec := {}
	for a in 8:
		await _stand(at + Vector2.from_angle(TAU * a / 8.0) * 1.8, at)
		for _i in 10:
			await physics_frame
			await process_frame
		if LJ.prompt(v) == TownBoard.word("prompt"):
			await LJ.press(self, v, &"interact")
			await process_frame
			spec = tl.last_card
			break
	var facts := _facts(spec)
	_gate("ST4", _wrong(facts, mid, sid) == "", "the board of %s" % v.session.settlement_name(sid), "%s; %s" % [_wrong(facts, mid, sid), facts])
	tl.put_down()
	await process_frame
	# A keeper of the place, by his card's own buttons: "Ask about <town>".
	var said := ""
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) != String(bd["sid"]) or said != "":
			continue
		tl.open_card(v, b)
		await process_frame
		if not LJ.press_card(v, "about:town"):
			tl.put_down()
			continue
		await process_frame
		var body := String(tl.last_card.get("body", ""))
		for l: String in body.split("\n\n"):
			if SeatWays.keeper_lines(v, String(bd["sid"])).has(l):
				said = l
		tl.put_down()
		await process_frame
	_gate("ST4a", (said != "") != _bare() and _wrong(said, mid, sid, true) == "", "a keeper asked about the town", said)
	_gate("ST4p", _planted(func() -> String: return " | ".join(PackedStringArray(SeatWays.board_facts(v, String(bd["sid"])).map(func(f: Dictionary) -> String: return "%s: %s" % [f["k"], f["v"]]))), mid, sid),
		"planted: the board turned about or left bare is caught")
	# A realm that has fallen since: the same reading of the same world, with its row dead.
	var rows: Array = v.session.chronicle.call(&"get_settlements")
	var fallen: Array = (v.session.chronicle.call(&"get_realms") as Array).map(func(r: Dictionary) -> Dictionary: return r.merged({"alive": false}, true))
	var w := func() -> Dictionary: return SeatWays.find(rows, fallen, {"hub": sid, "places": []}, {"sid": sid, "pos": Vector2.ZERO, "inside": true})["seat"]
	var none: bool = (w.call() as Dictionary).is_empty()
	SeatWays.planted_fallen_seat = true
	_gate("ST5", none and (truth["seat"].is_empty() or not (w.call() as Dictionary).is_empty()), "a realm that has fallen has no seat any more; planted, it would be told")
	SeatWays.planted_fallen_seat = false
