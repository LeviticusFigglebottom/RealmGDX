extends SceneTree
## Cloud W (the lead, 1 January; docs/cloud/w/DEEDS_AND_TRADE.md): what the player's own deeds do to trade, and that people say it, truly. A
## session and its live Chronicle, no walking (the road's own look: test_w_road_den_live, test_grounded_props, test_country_war).
##   DF1  a den emptied: the town says so the same day, without a promise; a week on, that no cart has been stopped. Planted: one was
##        stopped since, and nobody says it
##   DF2  he robs the cart the town waits for: the good costs more the day after, a resident names cart, good and both prices and accuses
##        nobody; the next morning's word on the road says it was robbed. Planted: the word of before, "the host of an enemy", is caught
##   DF3  how long it lasts: the price the town pays on the days after, as printed; within DAYS_BACK it is back to what it would have been
##   DF4  a war: no carter speaks of one in peace; then he names whom he no longer drives to, and it is so: in a month no cart sets out
##        between the two realms. Arms or iron cost more in the town than in the same world without the war
##   DF5  a cart that comes home comes from where it has been, never from the town it reaches (INTERFACE: "from Belorgard reached Belorgard").
##        Planted: as before, home from home
##   godot --headless --path game --script res://tests/w_travel/test_w_deeds_felt.gd   (exit = failures)

const DAYS_BACK := 90

var fails := 0
var cart: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


func _open(sd := 5) -> ValleySession:
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": sd, "jump_in_year": 5, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	return s


func _cp(s: ValleySession, sid: int, good: String) -> int:
	return ValleyDeedConsequences.price_cp(s, sid, good)


func _days(s: ValleySession, n: int) -> void:
	s.chronicle.call(&"advance_days", n)


func _den() -> void:
	var s := _open()
	var sid := s.active_settlement_id
	var before := ValleyDeedConsequences.snapshot(s, sid)
	RoadDen.listen(s, RoadDen.rec(s, 0))
	s.deed_history.append({"player_slot": 0, "deed": "clear_lair", "settlement_id": sid, "tick": int(before["tick"])})
	ValleyDeedConsequences.note(s, 0, "clear_lair", sid, before)
	var now := ValleyDeedConsequences.talk_line(s, 0, true)
	_ok("DF1", now.contains("emptied the den") and now.contains("whether"), "the same day: it is empty, and they wait and see", now)
	_days(s, 7)
	var r := RoadDen.rec(s, 0)
	RoadDen.listen(s, r)
	r.erase("ev")                            # (whatever this seed's beasts did in that week: the two cases are set by hand)
	var week := ValleyDeedConsequences.talk_line(s, 0, false)
	_ok("DF1", week.contains("Not a cart has been stopped") and week.contains("7 days") or week.contains("Seven days"), "a week on: not a cart stopped", week)
	r["ev"] = {"id": "1", "tick": int(before["tick"]) + 2 * 1440, "lost": false, "from": str(sid)}
	_ok("DF1", ValleyDeedConsequences.talk_line(s, 0, true) == "", "PLANTED: a cart was stopped since, and nobody says otherwise")


func _roster() -> Array:
	return [cart]


func _raid() -> void:
	var s := _open()
	var twin := _open()
	var sid := s.active_settlement_id
	var news := ValleyEconomyNews.new(s)
	news.reset()
	var load := ""
	var cid := 0
	for _d in 60:
		for c: Dictionary in s.chronicle.call(&"view").call(&"get_active_caravans"):
			var g := ValleyEconomyNews._main_good(c.get("cargo_manifest", {}))
			if int(c.get("destination", 0)) == sid and g != "" and cid == 0:
				cid = int(c["id"])
				load = g
		if cid != 0:
			break
		_days(s, 1)
		_days(twin, 1)
	news._caravans = news._valley_caravans()
	cart = {"id": 7, "type": "cart", "pos": Vector3.ZERO, "s": 10.0, "road": "east_road", "wagon": true, "names": ["Maud Wain"]}
	var cv := ValleyCaravanParties.new(s, Callable(self, &"_roster"))
	(cv._st(7) as Dictionary)["caravan_id"] = cid
	var was := _cp(s, sid, load)
	var out := cv.raid(0, 7, {"power": 100000.0})
	_days(s, 1)                              # the Chronicle takes a deed in with its next hour; the town's price is read the day after
	_days(twin, 1)
	var dear := _cp(s, sid, load)
	_ok("DF2", cid != 0 and String(out.get("outcome", "")) == "raid_plundered" and bool(out.get("chronicle_deed_ok", false)) and dear > was, "the cart's good costs more the day after", [load, was, dear, out.get("caravan_id")])
	var said := ValleyDeedConsequences.talk_line(s, 0, true)
	_ok("DF2", said.contains("never came in") and said.contains(VoiceWords.money(dear)) and said.contains(VoiceWords.money(was)) and not said.to_lower().contains("you"), "a resident says what came of it and accuses nobody", said)
	for planted in [false, true]:
		ValleyEconomyNews.planted_host = planted
		var texts: Array = []
		for e: Dictionary in s.chronicle.call(&"events_since", 0, 0.0, false):
			if int(e.get("kind", 0)) == preload("res://people/people_enums.gd").EVENT_KINDS.find(&"CaravanLost") and int(e.get("place", 0)) == sid and (e["actors"] as Array).size() > 1 and int(e["actors"][1]["type"]) == ValleyEconomyNews.T_PERSON:
				news._pending_road.clear()
				news._road_event(e, news.valley_ids())
				texts.append_array(news._pending_road.map(func(x: Dictionary) -> String: return news.road_text(x)))
		if planted:
			_ok("DF2", texts.size() == 1 and String(texts[0]).contains("the host of"), "PLANTED: the word of before blames a host nobody saw", texts)
		else:
			_ok("DF2", texts.size() == 1 and String(texts[0]).contains("robbed on the road") and String(texts[0]).contains(s.settlement_name(sid)), "the word on the road is true", texts)
	ValleyEconomyNews.planted_host = false
	var why := String((news.price_reasons(sid).get(load, {}) as Dictionary).get("cause", ""))
	_ok("DF2", why.contains("robbed on the road") and not why.contains("jumps"), "the stall's own reason for the price is the cart", why)
	var line := ""
	var back := -1
	for d in DAYS_BACK:
		_days(s, 1)
		_days(twin, 1)
		var a := _cp(s, sid, load)
		var b := _cp(twin, sid, load)
		if d + 1 in [1, 3, 7, 14, 30, 60, 90]:
			line += "  day %d: %d, without the deed %d" % [d + 1, a, b]
		if back < 0 and a <= roundi(float(b) * 1.1):
			back = d + 1
	print("  ", load, line)
	_ok("DF3", back > 0, "the price comes back", "within a tenth of the twin's after %d days" % back)


func _war() -> void:
	var s := _open()
	var twin := _open()
	var sid := s.active_settlement_id
	var news := ValleyEconomyNews.new(s)
	var owner := {}
	for t: Dictionary in s.chronicle.call(&"get_settlements"):
		owner[int(t["id"])] = int(t["owner"])
	var ours := int(owner[sid])
	var at_peace := false
	var foe := 0
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if int(r["id"]) == ours:
			at_peace = (r["enemies"] as PackedInt64Array).is_empty()
	var quiet := news.carters_shun()
	var links := {}                           # the realm most of our carts went to
	for _d in 20:
		for w: ValleySession in [s, twin]:
			_days(w, 1)
		for c: Dictionary in s.chronicle.call(&"view").call(&"get_active_caravans"):
			var a := int(owner.get(int(c.get("origin", c.get("home", 0))), 0))
			var b := int(owner.get(int(c.get("destination", 0)), 0))
			if a != b and ours in [a, b] and a != 0 and b != 0:
				var o := b if a == ours else a
				links[o] = int(links.get(o, 0)) + 1
	for k: int in links:
		if foe == 0 or int(links[k]) > int(links[foe]):
			foe = k
	_ok("DF4", at_peace and quiet == "", "in peace no carter speaks of a war", [at_peace, quiet, links])
	_ok("DF4", foe != 0 and bool(s.chronicle.call(&"debug_declare_war", ours, foe)), "SETUP: the town's realm is at war with the one it traded with most", links.get(foe, 0))
	var t0 := int(s.chronicle.call(&"get_tick"))
	_days(s, 1)
	_days(twin, 1)
	var word := news.carters_shun()
	_ok("DF4", word.contains(news._realm_name(foe)) and word.contains("No cart sets out"), "the carter names whom he no longer drives to", word)
	var broke := 0
	var twin_went := 0
	var t1 := t0 + 2 * 1440
	var most := {"iron": 0.0, "tools_weapons": 0.0}
	var line := ""
	for d in 30:
		for w2: ValleySession in [s, twin]:
			_days(w2, 1)
			for c2: Dictionary in w2.chronicle.call(&"view").call(&"get_active_caravans"):
				var a2 := int(owner.get(int(c2.get("origin", c2.get("home", 0))), 0))
				var b2 := int(owner.get(int(c2.get("destination", 0)), 0))
				if a2 != b2 and ours in [a2, b2] and foe in [a2, b2] and int(c2.get("depart", c2.get("depart_tick", 0))) > t1:
					if w2 == s:
						broke += 1
					else:
						twin_went += 1
		for g: String in most:
			var q := float(_cp(s, sid, g)) / maxf(1.0, float(_cp(twin, sid, g)))
			most[g] = maxf(float(most[g]), q)
			if d + 2 in [2, 7, 14, 31]:
				line += "  day %d %s %d, in peace %d" % [d + 2, g, _cp(s, sid, g), _cp(twin, sid, g)]
	print("  ", line)
	_ok("DF4", broke == 0 and twin_went > 0, "and so it is: none sets out between the two", "%d in the war, %d in the same month of peace" % [broke, twin_went])
	_ok("DF4", most.values().max() >= 1.15, "arms or iron cost more than in peace", most)


func _homeward() -> void:
	for planted: bool in [false, true]:
		ValleyEconomyNews.planted_round = planted
		var s := _open()
		var news := ValleyEconomyNews.new(s)
		news.reset()
		var runs := 0
		var bare := 0
		var round_trips := 0
		var wrong: Array = []
		var one := ""
		for _d in 60:
			var seen := {}
			for c: Dictionary in s.chronicle.call(&"view").call(&"get_active_caravans"):
				seen[int(c["id"])] = [int(c["origin_x"]), int(c["origin_z"]), String(c["status"])]
				if String(c["status"]) == "return" and news._caravans.has(int(c["id"])):      # SETUP: each is held up on its way home, and the Chronicle names its home as where it set out
					(news._caravans[int(c["id"])] as Dictionary)["origin"] = int(c["home"])
			_days(s, 1)
			for a: Dictionary in news._diff_caravans():
				var txt := news.arrival_text(a)
				if int(a["origin"]) == int(a["destination"]):
					round_trips += 1
				if not bool(a["home_run"]):
					continue
				runs += 1
				if int(a["origin"]) == 0:
					bare += 1
				elif not planted:
					one = txt
					var at: Array = seen.get(int(a["caravan_id"]), [])
					for t: Dictionary in s.chronicle.call(&"get_settlements"):      # the Chronicle's own map: the way home began in that town
						if int(t["id"]) == int(a["origin"]) and not at.is_empty() and String(at[2]) == "return" and int(a["delay_days"]) == 0 and (int(t["x"]) != int(at[0]) or int(t["z"]) != int(at[1])):
							wrong.append(txt)
		if planted:
			_ok("DF5", round_trips > 0, "PLANTED: home from home is caught", round_trips)
		else:
			_ok("DF5", runs >= 5 and round_trips == 0 and wrong.is_empty() and bare < runs, "a cart comes home from where it has been", ["%d home, %d seen on the way only" % [runs, bare], one, wrong.slice(0, 2)])
	ValleyEconomyNews.planted_round = false


func _run() -> void:
	_homeward()
	_den()
	_raid()
	_war()
	print("W_DEEDS_FELT: %d failed" % fails)
	quit(fails)
