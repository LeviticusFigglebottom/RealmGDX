extends SceneTree
## Cloud MQ, TownMatters: the rules of a town's quarrel (docs/cloud/mq/DRAWN_IN.md), without a scene.
##   TM1  the data is sound; planted: a matter with no work for one side, and a line too long to be heard, are named
##   TM2  nothing on the first day; a matter begins only on true ground, one at a time, and rests after
##   TM3  the same seed and days give the same matters and endings
##   TM4  his weight decides: for each price matter in both directions his work turns what the town alone would have done
##   TM5  he works for one side, once; the other is shut
##   TM6  a council matter ends with the vote and not by its day
##   TM7  a week later each side speaks of it once, his name in it when it was his doing; the price term falls to nothing
##   TM8  saved in the middle and loaded: the same end
##   TM9  a town with nothing true to quarrel about, and the planted silence, say nothing
##   TM11 the runner comes from the side he stood by, won or lost
##   TM10 the war's matter needs a war
##   TM12 the guild seat: three want it, the book decides, his names turn it, and the seat is held for its weeks; planted:
##        a third side without work, and one with no word for whoever stood by it, are named
##   TM13 the great events keep their bounds over sixty days of one true thing a day; planted: without the bounds they do not
##   TM14 the claimant's matter needs a claimant on the wanted board, and is let go when he is gone
##   TM15 whoever holds the seat votes with the realm's council, keeps it when the council is read again, and leaves it empty
##   TM16 afterwards winner and losers each have their own words, for him who stood by them and for him who did not
##   TM18 the seat is held for a term, empty again on its day, and asked for anew; TM19 nobody else in town says he wants it
##   TM20 saves of both older forms load (the seat as a name and a day, or as one dictionary; the matter's older name)
##   TM22 a matter whose people are not in the town does not begin (planted: somebody else is away)
##   TM21 what is named is what he did: his word is not thanked as work
##   TM17 his rank's act counts, once, and where he stood is remembered from it
##   godot --headless --path game --script res://tests/matters/test_town_matters.gd

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(400)])


func _snap(d: int, bands := {"grain": "glut"}, extra := {}) -> Dictionary:
	var s := {"seed": 11, "day": d, "bands": bands, "situations": [], "motions": {}, "closed": {}, "can_table": []}
	s.merge(extra, true)
	return s


## Runs `t` from day 100 for `days`; `play` (t, day) is called each day. Returns the log.
func _run(t: TownMatters, days: int, bands: Dictionary, play := Callable()) -> Array:
	var log: Array = []
	for d in range(100, 100 + days):
		for e: Dictionary in t.advance(_snap(d, bands)):
			log.append([d, e.keys()[0], e["began"] if e.has("began") else [(e["ended"] as Dictionary)["id"], (e["ended"] as Dictionary)["won"]]])
		if play.is_valid():
			play.call(t, d)
	return log


func _initialize() -> void:
	var d := TownMatters.data()
	var broken := d.duplicate(true)
	(broken["matters"]["cheap_grain"]["work"] as Dictionary).erase("b")
	broken["matters"]["tariff"]["talk"][0][0][1] = "This is a sentence nobody could ever hear said in passing."
	var errs := TownMatters.validate(broken)
	_ok("TM1", TownMatters.validate(d).is_empty() and errs.size() == 2 and TownMatters.ids().size() >= 5, "the data is sound, two planted faults are named", [TownMatters.validate(d), errs])

	var all_true := {"grain": "glut", "iron": "scarce"}
	var a := TownMatters.new()
	var la := _run(a, 40, all_true)
	var open := 0
	var alone := true
	var last_end := -99
	for e: Array in la:
		open += 1 if e[1] == "began" else -1
		alone = alone and open in [0, 1] and (e[1] != "began" or int(e[0]) >= last_end + TownMatters.rule("rest_days"))
		if e[1] == "ended":
			last_end = int(e[0])
	_ok("TM2", la.size() >= 5 and int(la[0][0]) == 101 and alone and la[0][2] != la[2][2], "from the second day, one at a time, a rest between, not the same twice running", la)
	var b := TownMatters.new()
	_ok("TM3", str(_run(b, 40, all_true)) == str(la), "the same again")

	var turned: Array = []
	for id: String in ["cheap_grain", "dear_bread", "whose_iron"]:
		var g: Dictionary = TownMatters.matter(id)["ground"]
		for s: String in TownMatters.SIDES:
			for sd in 12:
				var t := TownMatters.new()
				var sn := func(dd: int) -> Dictionary: return _snap(dd, {String(g["band"]): String((g["in"] as Array)[0])}, {"seed": sd})
				t.advance(sn.call(100))
				t.advance(sn.call(101))
				if String(t.cur.get("id", "")) != id:
					continue
				t.work(0, s)
				t.advance(sn.call(107))
				turned.append([id, s, String((t.past[0] as Dictionary)["won"]) == s])
	_ok("TM4", turned.size() == 72 and turned.all(func(r: Array) -> bool: return r[2]), "his work turns it either way, every time", turned.size())

	var c := TownMatters.new()
	_run(c, 2, all_true)
	var said := c.side(0, "a", 0)
	var again := c.side(0, "b", 0)
	var did := c.work(0, "a")
	_ok("TM5", bool(said["ok"]) and not bool(again["ok"]) and bool(did["ok"]) and c.work_why(0, "a") == "done" and c.work_why(0, "b") == "other" and c.work_why(1, "b") == "",
		"one word, one side's work; another player is his own man", [said, again, did])

	var e := TownMatters.new()
	e.advance(_snap(100, {}, {"can_table": ["lower_tariff"]}))
	e.advance(_snap(101, {}, {"can_table": ["lower_tariff"]}))
	e.cur["motion"] = "m1"
	var late := e.advance(_snap(112, {}, {"motions": {"lower_tariff": "m1"}}))
	var voted := e.advance(_snap(113, {}, {"closed": {"m1": false}}))
	_ok("TM6", late.is_empty() and voted.size() >= 1 and String((voted[0]["ended"] as Dictionary)["won"]) == "b", "the council's matter waits for the council", [late, voted])

	var g := TownMatters.new()
	g.advance(_snap(100, {}, {"war": true}))
	var peace := TownMatters.new()
	peace.advance(_snap(100, {}))
	peace.advance(_snap(101, {}))
	g.advance(_snap(101, {}, {"war": true}))
	_ok("TM10", String(g.cur.get("id", "")) == "war_grain" and peace.cur.is_empty(), "a realm at war is quarrelled about, a realm at peace is not", [g.cur.get("id"), peace.cur])

	var nw := TownMatters.new()
	nw.day = 107
	nw.past = [{"id": "cheap_grain", "day": 107, "won": "b", "heard": 1, "said": {"0": "b"}, "worked": {"0": "a"}, "told": {}, "text": ""}, ]
	nw.add_news(0, "ends", "cheap_grain", "b")
	nw.add_news(1, "ends", "cheap_grain", "b")
	nw.past[0]["said"]["1"] = "b"
	var lost := ValleyMatters.news_text(nw, nw.next_news(0), 0)
	var won := ValleyMatters.news_text(nw, nw.next_news(1), 1)
	_ok("TM11", lost.contains("Wendel wanted you to hear it") and won.contains("Dain said to find you first"), "his own side sends to him, won or lost", [lost, won])

	var sp := TownMatters.new()
	sp.day = 114
	sp.past = [{"id": "tariff", "day": 107, "won": "a", "heard": 1, "said": {"0": "a"}, "worked": {}, "told": {}, "text": ""}]
	var for_a := String(sp.after_line(0, "vela_loom")["text"])
	var for_b := String(sp.after_line(0, "torwald_reed")["text"])
	sp.past[0]["worked"] = {"0": "a"}
	var did_a := String(sp.after_line(0, "vela_loom")["text"])
	_ok("TM21", for_a.contains("spoke up for me") and not for_a.contains("names") and for_b.contains("spoke against me") and did_a.contains("Those names"), "he is thanked for what he did: a word for a word, names for names", [for_a, for_b, did_a])

	# TM18
	var g3 := TownMatters.new()
	var snap3 := func(dd: int) -> Dictionary: return _snap(dd, {}, {"seed": 40, "council": true})
	var log3: Array = []
	var held3: Array = []
	for dd in range(100, 100 + 7 + TownMatters.rule("seat_days") + 9):
		for e3: Dictionary in g3.advance(snap3.call(dd)):
			log3.append([dd, e3.keys()[0]])
		if held3.is_empty() or held3[-1][1] != g3.seat:
			held3.append([dd, g3.seat])
	var ended3 := 107 + TownMatters.rule("seat_days")
	var signs := g3.cur.is_empty() or ["rowan_ash", "edyth_barrow", "vela_loom", "dain_copper", "wendel_marsh"].all(func(k: String) -> bool: return TownMatters.sides("guild_seat").filter(func(s: String) -> bool: return g3.would_sign(k, s)).size() == 1)
	_ok("TM18", held3.size() >= 3 and held3[1][0] == 107 and held3[1][1] != "" and held3[2] == [ended3, ""] and log3[2] == [ended3, "began"] and signs, "a term with an end: held, empty again on its day, and asked for anew", [held3, log3, signs])

	# TM22
	var here := TownMatters.new()
	var off := TownMatters.new()
	for dd in [100, 101, 102]:
		here.advance(_snap(dd, {}, {"war": true, "absent": ["rowan_ash"]}))
		off.advance(_snap(dd, {}, {"war": true, "absent": ["torwald_reed"]}))
	_ok("TM22", String(here.cur.get("id", "")) == "war_grain" and off.cur.is_empty(), "who marched with the levy quarrels with nobody at home", [here.cur.get("id"), off.cur])

	# TM19
	var wants := {}
	for k: String in ["orin_forge", "marta_quillfeather", "lyra_fenwick", "vela_loom", "wendel_marsh", "rowan_ash", "edyth_barrow"]:
		wants[TownMatters.ambition(k, "role.guard")] = true
	_ok("TM19", TownMatters.ambition("orin_forge", "role.artisan") == "the guild seat" and TownMatters.ambition("orin_forge", "role.artisan", "orin_forge") == "a second term in the guild seat"
		and TownMatters.ambition("vela_loom", "role.merchant") != "the guild seat" and wants.size() == 5, "only the three want it; the rest want something of their own", wants.keys())

	# TM20
	var old := {"schema_version": 1, "day": 120, "seed": "11", "rest_until": 90, "count": 2, "past": [], "news": {}}
	var first_form := old.merged({"cur": {"id": "guild_seat", "began": 118, "decide": 124, "lean": 0, "talked_day": -1, "heard": 1, "said": {"0": "b"}, "worked": {}, "names": {}, "motion": ""}, "seat": "", "seat_until": 110,
		"named": {"0": ["77"]}, "came": {"0": 119}}, true)
	var second_form := old.merged({"cur": {"id": "tariff", "began": 118, "decide": 124, "lean": 0, "talked_day": -1, "heard": 1, "said": {}, "worked": {}, "names": {}, "motion": "m1"}, "seat": {"key": "lyra_fenwick", "since": 110, "until": 152},
		"past": [{"id": "trades_seat", "began": 104, "day": 110, "won": "c", "heard": 1, "said": {"0": "c"}, "worked": {}, "told": {}, "text": ""}], "news": {"0": [{"kind": "ends", "id": "trades_seat", "day": 119, "won": "c"}, {"kind": "word", "id": "", "day": 119, "won": "", "title": "x", "text": "y"}]}}, true)
	var o1 := TownMatters.new()
	var o2 := TownMatters.new()
	var l1 := o1.load_shared_dict(JSON.parse_string(JSON.stringify(first_form)))
	var l2 := o2.load_shared_dict(JSON.parse_string(JSON.stringify(second_form)))
	var ended_old := o1.advance(snap3.call(124))
	_ok("TM20", bool(l1["ok"]) and bool(l2["ok"]) and ended_old.size() == 1 and o1.seat != "" and o1.named == {"0": [77]} and o1.came_day(0) == 119 and o2.seat == "lyra_fenwick" and o2.seat_until == 152 and String(o2.past[0]["id"]) == "guild_seat"
		and (o2.news["0"] as Array).size() == 2 and String(o2.after_line(0, "lyra_fenwick").get("text", "")) != "", "a save of either older form loads", [l1, l2, ended_old, o1.seat, o2.seat, o2.past])

	var f := TownMatters.new()
	_run(f, 2, {"grain": "glut"})
	f.work(0, "a")
	for dd in range(102, 108):
		f.advance(_snap(dd))
	var at_end := f.price_bp("grain")
	var early := f.after_line(0, "wendel_marsh")
	f.day = 114
	var w := f.after_line(0, "wendel_marsh")
	var other := f.after_line(1, "wendel_marsh")
	f.told(0, int(w["row"]), String(w["side"]))
	var mid := f.price_bp("grain")
	f.day = 121
	_ok("TM7", early.is_empty() and bool(w["yours"]) and String(w["text"]).contains("You paid my price") and not bool(other["yours"]) and f.after_line(0, "wendel_marsh").is_empty()
		and at_end == 2000 and mid == 1000 and f.price_bp("grain") == 0, "named a week later, once, as his; the price eases off", [w, other["text"], at_end, mid])

	var g1 := TownMatters.new()
	_run(g1, 4, all_true)
	g1.side(0, "b", 2)
	var g2 := TownMatters.new()
	var ld := g2.load_shared_dict(JSON.parse_string(JSON.stringify(g1.save_shared_dict())))
	for dd in range(104, 130):
		g1.advance(_snap(dd, all_true))
		g2.advance(_snap(dd, all_true))
	_ok("TM8", bool(ld["ok"]) and JSON.stringify(g1.save_shared_dict()) == JSON.stringify(g2.save_shared_dict()) and g1.past.size() >= 2, "saved in the middle: the same end", g1.past.size())

	var h := TownMatters.new()
	var calm := _run(h, 30, {"grain": "fair"})
	TownMatters.planted_silent = true
	var silent := _run(TownMatters.new(), 30, all_true)
	TownMatters.planted_silent = false
	_ok("TM9", calm.is_empty() and silent.is_empty(), "nothing true, nothing said; the planted silence")

	# TM12
	var seat_snap := func(dd: int, sd: int) -> Dictionary: return _snap(dd, {}, {"seed": sd, "council": true})
	var won_alone := {}
	var won_with := 0
	var runs := 0
	var held_ok := true
	for sd in 24:
		for his: String in ["", "a", "b", "c"]:
			var sm := TownMatters.new()
			sm.advance(seat_snap.call(100, sd))
			sm.advance(seat_snap.call(101, sd))
			held_ok = held_ok and String(sm.cur.get("id", "")) == "guild_seat"
			var b0 := sm.tally()
			if his != "":
				sm.side(0, his, 0)
				sm.work(0, his)
			var b1 := sm.tally()
			held_ok = held_ok and (int(b0["a"]) + int(b0["b"]) + int(b0["c"]) == 7) and (his == "" or int(b1[his]) == int(b0[his]) + 5)
			sm.advance(seat_snap.call(107, sd))
			var w1 := String((sm.past[0] as Dictionary)["won"])
			held_ok = held_ok and sm.seat == String((TownMatters.matter("guild_seat")[w1] as Dictionary)["key"]) and not sm.holds("guild_seat", seat_snap.call(108, sd))
			if his == "":
				won_alone[w1] = int(won_alone.get(w1, 0)) + 1
			else:
				runs += 1
				won_with += int(w1 == his)
			sm.advance(seat_snap.call(107 + TownMatters.rule("seat_days"), sd))
			held_ok = held_ok and sm.seat == ""
	var br3 := d.duplicate(true)
	(br3["matters"]["guild_seat"]["work"] as Dictionary).erase("c")
	(br3["matters"]["guild_seat"]["after"]["a"] as Dictionary).erase("c_with")
	_ok("TM12", held_ok and won_alone.size() == 3 and won_with >= runs * 9 / 10 and TownMatters.validate(br3).size() == 2, "three claimants, one book, any of them may win and he can turn it", [won_alone, "%d/%d his way" % [won_with, runs], TownMatters.validate(br3)])

	# TM13
	var rules: Dictionary = TownMatters.data()["rules"]
	var kept_rules := rules.duplicate(true)
	var measure := func() -> Dictionary:
		var em := TownMatters.new()
		var began: Array = []
		var refs := {}
		for dd in range(100, 160):
			em.advance(_snap(dd, {}))
			var evs: Array = []
			var all_ev := ["host_near", "peace_made", "new_ruler", "feast_soon", "caravan_lost", "refugees", "war_goes_on", "two_claimants"]
			for i in all_ev.size():
				evs.append({"id": all_ev[(dd + i) % all_ev.size()], "ref": "%s|%d" % [all_ev[(dd + i) % all_ev.size()], dd / 4], "args": {}})
			var got := em.offer(evs)
			if got != "":
				began.append(dd)
				refs[String(em.ev["ref"])] = true
				em.side_event(0, "a")
				em.ev["heard"] = 1
		var most := 0
		var least := 99
		for i in began.size():
			most = maxi(most, began.filter(func(x: int) -> bool: return x >= int(began[i]) and x < int(began[i]) + 7).size())
			if i > 0:
				least = mini(least, int(began[i]) - int(began[i - 1]))
		return {"n": began.size(), "first": began[0], "most_in_7": most, "least_gap": least, "refs": refs.size(), "past": em.past.size()}
	var kept: Dictionary = measure.call()
	rules["events_per_week"] = 99
	rules["event_gap_days"] = 0
	rules["event_first_day"] = 0
	var loose: Dictionary = measure.call()
	for k: String in ["events_per_week", "event_gap_days", "event_first_day"]:
		rules[k] = kept_rules[k]
	var within := func(m: Dictionary) -> bool: return int(m["first"]) >= 102 and int(m["most_in_7"]) <= 2 and int(m["least_gap"]) >= 3 and int(m["refs"]) == int(m["n"])
	_ok("TM13", int(kept["n"]) >= 10 and within.call(kept) and not within.call(loose), "a strong moment is rare, new, and never on the first evenings", [kept, loose])

	# TM14
	var cl := {"vid": "v2", "person": 9, "who": "Lord Aldan Reeve", "first": "Aldan", "realm": "Selorwyn", "ruler": "Queen Isa"}
	var um := TownMatters.new()
	um.advance(_snap(100, {}))
	var none := um.advance(_snap(101, {}))
	um.advance(_snap(102, {}, {"usurper": cl}))
	var on := String(um.cur.get("id", ""))
	um.side(0, "b", 0)
	var gone := um.advance(_snap(104, {}))
	var um2 := TownMatters.new()
	um2.advance(_snap(100, {}))
	um2.advance(_snap(101, {}, {"usurper": cl}))
	um2.work(0, "a")
	um2.advance(_snap(107, {}, {"usurper": cl}))
	um2.day = 114
	_ok("TM14", none.is_empty() and on == "usurper" and um.cur.is_empty() and gone.is_empty() and um.past.is_empty() and String(um2.past[0]["text"]).contains("Lord Aldan Reeve")
		and String(um2.after_line(0, "dain_copper")["text"]).contains("Aldan"), "nobody on the board, nobody to argue about; gone, and it is let go; his name is in the words", [on, um2.past[0]["text"], um2.after_line(0, "dain_copper").get("text", "")])

	# TM15
	var tally := func(side: String) -> Dictionary:
		var fl := FactionLedger.new(7)
		if side != "":
			fl.seat_delegate("iron_crown", (TownMatters.matter("guild_seat")[side] as Dictionary)["seat"])
		var out := {"n": ((fl.factions["iron_crown"] as Dictionary)["councillors"] as Array).size()}
		for k: String in ["lower_tariff", "fund_watch"]:
			var mo := String(fl.table_motion("iron_crown", k)["motion_id"])
			var lean := fl.leaning("iron_crown", mo)
			var res: Dictionary = fl.resolve_council_vote("iron_crown", mo)["result"]
			out[k] = Vector2i(int(res["ayes"]), int(res["nays"]))
			out[k + "_same"] = lean == out[k]
		return out
	var empty: Dictionary = tally.call("")
	var by_o: Dictionary = tally.call("a")
	var by_m: Dictionary = tally.call("b")
	var by_l: Dictionary = tally.call("c")
	var aye := Vector2i(1, 0)
	var nay := Vector2i(0, 1)
	var fl2 := FactionLedger.new(7)
	var row: Dictionary = (TownMatters.matter("guild_seat")["c"] as Dictionary)["seat"]
	fl2.seat_delegate("iron_crown", row)
	fl2.seat_delegate("iron_crown", row)
	var twice := ((fl2.factions["iron_crown"] as Dictionary)["councillors"] as Array).size()
	var fl3 := FactionLedger.new(7)
	var ld3 := fl3.from_shared_save_dict(JSON.parse_string(JSON.stringify(fl2.to_shared_save_dict())))
	var kept3 := int(((fl3.factions["iron_crown"] as Dictionary)["delegate"] as Dictionary)["id"])
	fl2.seat_delegate("iron_crown", {})
	_ok("TM15", int(by_o["n"]) == int(empty["n"]) + 1 and by_o["lower_tariff"] - empty["lower_tariff"] == aye and by_o["fund_watch"] - empty["fund_watch"] == aye
		and by_m["lower_tariff"] - empty["lower_tariff"] == aye and by_m["fund_watch"] - empty["fund_watch"] == nay
		and by_l["lower_tariff"] - empty["lower_tariff"] == nay and by_l["fund_watch"] - empty["fund_watch"] == aye and bool(by_l["lower_tariff_same"])
		and twice == int(empty["n"]) + 1 and bool(ld3["ok"]) and kept3 == int(row["id"]) and ((fl2.factions["iron_crown"] as Dictionary)["councillors"] as Array).size() == int(empty["n"]),
		"one voter more, who votes as was promised for the seat", [empty, by_o, by_m, by_l, twice, ld3])

	# TM16
	var texts := {}
	var n16 := 0
	for won_s: String in ["a", "b", "c"]:
		for his: String in ["", "a", "b", "c"]:
			for who: String in ["a", "b", "c"]:
				var am := TownMatters.new()
				am.day = 110
				am.past = [{"id": "guild_seat", "day": 103, "won": won_s, "heard": 1, "said": {} if his == "" else {"0": his}, "worked": {}, "told": {}, "text": ""}]
				var ln := am.after_line(0, String((TownMatters.matter("guild_seat")[who] as Dictionary)["key"]))
				var kind := "you" if his == won_s else ("with" if his == who else "plain")
				texts[String(ln["text"])] = "%s%s%s" % [won_s, who, kind]
				n16 += int(ln["yours"] == (kind != "plain"))
	_ok("TM16", texts.size() == 9 + 9 + 6 and n16 == 36, "their own words for each way it went", [texts.size(), n16])

	# TM17
	var rm := TownMatters.new()
	rm.advance(_snap(100, {}, {"war": true}))
	rm.advance(_snap(101, {}, {"war": true}))
	rm.cur["lean"] = 2
	var first := rm.acted(0, "b")
	var second := rm.acted(0, "a")
	rm.advance(_snap(107, {}, {"war": true}))
	_ok("TM17", first and not second and String(rm.past[0]["won"]) == "b" and TownMatters.stood(rm.past[0], 0) == "b" and TownMatters.stood(rm.past[0], 1) == "", "what his rank let him do turns it", rm.past)
	print("TOWN MATTERS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
