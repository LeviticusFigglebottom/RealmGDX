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
##   TM13 the guild seat: three rivals, a day, a holder, empty again later; TM14 nobody else in town says he wants it
##   TM12 what is named is what he did: his word is not thanked as work
##   TM11 the runner comes from the side he stood by, won or lost
##   TM10 the war's matter needs a war
##   godot --headless --path game --script res://tests/matters/test_town_matters.gd

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(400)])


func _snap(d: int, bands := {"grain": "glut"}, extra := {}) -> Dictionary:
	var s := {"seed": 11, "day": d, "bands": bands, "situations": [], "motions": {}, "closed": {}, "can_table": [], "seat_empty": false}
	s.merge(extra, true)
	if bool(extra.get("seat_as_is", false)):
		s.erase("seat_empty")             # whatever the matter itself says of the seat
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
	_ok("TM12", for_a.contains("spoke up for me") and not for_a.contains("names") and for_b.contains("spoke against me") and did_a.contains("Those names"), "he is thanked for what he did: a word for a word, names for names", [for_a, for_b, did_a])

	var turned3: Array = []
	for sd in range(1, 13):
		for s: String in TownMatters.ALL_SIDES:
			var q := TownMatters.new()
			var sn3 := func(dd: int) -> Dictionary: return _snap(dd, {}, {"seed": sd, "seat_as_is": true})
			q.advance(sn3.call(100))
			q.advance(sn3.call(101))
			if String(q.cur.get("id", "")) != "guild_seat":
				turned3.append(["not begun", q.cur])
				continue
			q.side(0, s, 0)
			q.work(0, s)
			q.advance(sn3.call(107))
			turned3.append([s, String(q.past[0]["won"]) == s, q.seat])
	var by_itself := {}
	var g3 := TownMatters.new()
	for sd in range(1, 41):
		var q := TownMatters.new()
		q.advance(_snap(100, {}, {"seed": sd, "seat_as_is": true}))
		q.advance(_snap(101, {}, {"seed": sd, "seat_as_is": true}))
		q.advance(_snap(107, {}, {"seed": sd, "seat_as_is": true}))
		by_itself[String(q.past[0]["won"])] = true
		g3 = q
	var again3 := g3.advance(_snap(120, {}, {"seed": 40, "seat_as_is": true}))
	var later3 := g3.advance(_snap(107 + 41, {}, {"seed": 40, "seat_as_is": true}))
	var signs := ["rowan_ash", "edyth_barrow", "vela_loom", "dain_copper", "wendel_marsh"].all(func(k: String) -> bool: return TownMatters.ALL_SIDES.filter(func(s: String) -> bool: return g3.would_sign(k, s)).size() == 1)
	_ok("TM13", turned3.size() == 36 and turned3.all(func(r: Array) -> bool: return r.size() == 3 and bool(r[1]) and r[2] != "") and by_itself.size() == 3 and again3.is_empty() and later3.size() == 1 and signs,
		"three want one seat: any of them may have it, his work decides, each townsman holds with one, and it falls empty again in time", [turned3.slice(0, 3), by_itself, again3, later3, signs])
	var wants := {}
	for k: String in ["orin_forge", "marta_quillfeather", "lyra_fenwick", "vela_loom", "wendel_marsh", "rowan_ash", "edyth_barrow"]:
		wants[TownMatters.ambition(k, "role.guard")] = true
	_ok("TM14", TownMatters.ambition("orin_forge", "role.artisan") == "the guild seat" and TownMatters.ambition("vela_loom", "role.merchant") != "the guild seat" and wants.size() == 5, "only the three want it; the rest want something of their own", wants.keys())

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
	print("TOWN MATTERS: %s (%d checks, %d failed)" % ["PASS" if _failed == 0 else "FAIL", _checks, _failed])
	quit(1 if _failed > 0 else 0)
