extends SceneTree
## Cloud W: a day he stands behind his own stall (StallDay): the rules, headless, no world.
##   SD1 the same day comes again to the letter, also half way through a save
##   SD2 each answer does what it says: held, met, taken, sent away; the goods and the coin agree
##   SD3 what the place lacks is asked for first, and who has it earns more than who has what everybody makes
##   SD4 what it pays: four ways to stand there, over places and loads; who reads the people earns most, nobody over the bound;
##       a square without end of coin is caught (planted)
##   SD5 goods bought at the stalls there and sold at his own: no living
##   SD6 who comes again next day finds fewer; three days later all are back
##   SD7 every event and every answer to it; what is lost and fined is counted
##   SD8 the words: every answer, event and tell has its own, and no gap is left open in them
##   SD9 variety: how many different first lines a day has
##   XDG_DATA_HOME="$(mktemp -d)" "$GODOT" --headless --path game --script res://world/townlife/tests/test_stall_day.gd

const HONEST_DAY_CP := 75
const SEED := 4711

var _fails := 0


func _ok(id: String, cond: bool, what: String, more := "") -> void:
	print("PASS " if cond else "FAIL ", id, " ", what, "" if cond else ": " + more)
	if not cond:
		_fails += 1


## A place's board: some goods it makes, some it lacks (bp of the usual price), by the seed.
static func _board(s: int) -> Dictionary:
	var out: Dictionary = {}
	var i := 0
	for g: StringName in ValleySurfaces.BASE_PRICES:
		out[String(g)] = [6000, 8000, 10000, 10000, 11500, 13500, 16500][RealmRng.draw_int_range(SEED, s, RealmRng.STREAM_TWN_ACT, 0x0BF0, i, 0, 6)] if g != &"luxury" else 9000
		i += 1
	return out


static func _row(g: String, m: int, n: int) -> Dictionary:
	var p := maxi(1, int(ValleySurfaces.BASE_PRICES[StringName(g)]) * m / 10000)
	var sp: Array = []
	for k in n:                                            # the stalls pay three quarters, and less for each more
		sp.append(maxi(1, int(p * 0.75 * (1.0 - 0.03 * (k + 1)))))
	return {"good": g, "n": n, "p": p, "m": m, "sp": sp}


## The load a trader brings (dear here), a load of what the place makes, or whatever.
static func _load(b: Dictionary, what: String) -> Array:
	var ids: Array = b.keys()
	ids.sort_custom(func(x: String, y: String) -> bool: return int(b[x]) > int(b[y]) if int(b[x]) != int(b[y]) else x < y)
	if what == "cheap":
		ids.reverse()
	elif what == "luxury":
		ids = ["luxury", "tools_weapons", "iron", "cloth"]
	return ids.slice(0, 4).map(func(g: String) -> Dictionary: return _row(g, int(b[g]), 8))


## Who reads the people: he holds with the keen, meets the doubtful when he asks more than the stalls, and lets the cool have it for less.
static func _read(t: Dictionary, w: Dictionary, ids: Array) -> String:
	var r := StallDay.row(t, w["good"])
	if w["tell"] == "keen" or (w["tell"] == "even" and int(w["ask"]) < int(r["p"])):
		return "hold"
	if w["tell"] == "cool" and int(w["offer"]) * int(w["n"]) >= StallDay.stalls_pay(r, int(w["n"])) and int(w["offer"]) > 0:
		return "take"
	return "meet" if "meet" in ids else "hold"


static func _play(t: Dictionary, b: Dictionary, how: String) -> void:
	for r: Dictionary in t["rows"]:
		StallDay.set_ask(t, r["good"], "low" if how == "cheap" else ("high" if how == "greedy" or (how == "reads" and int(r["m"]) >= 12000) else "fair"))
	while true:
		StallDay.next(t, b)
		while not (t["who"] as Dictionary).is_empty():
			var w: Dictionary = t["who"]
			var ids: Array = StallDay.answers(t).map(func(a: Dictionary) -> String: return a["id"])
			var id := String(ids[0])
			if not w.has("event") and how == "reads":
				id = _read(t, w, ids)
			elif not w.has("event") and how == "yields":
				id = "take" if "take" in ids else ("meet" if "meet" in ids else "hold")
			StallDay.answer(t, id)
		if bool(t["over"]):
			return


func _initialize() -> void:
	_same_day()
	_answers()
	_money()
	_events()
	_words()
	print("test_stall_day: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _open(s: int, load: Array, opts := {}) -> Dictionary:
	return StallDay.open(SEED, s, 100 + s, load, {"wealth": 1, "hours": 9.0}.merged(opts, true))


func _same_day() -> void:
	var b := _board(3)
	var one := _open(3, _load(b, "dear"))
	_play(one, b, "reads")
	var two := _open(3, _load(b, "dear"))
	for r: Dictionary in two["rows"]:
		StallDay.set_ask(two, r["good"], StallDay.row(one, r["good"])["ask"])
	var k := 0
	while not bool(two["over"]):
		StallDay.next(two, b)
		two = StallDay.normalize(JSON.parse_string(JSON.stringify(two)))
		while not (two["who"] as Dictionary).is_empty():
			var w: Dictionary = two["who"]
			var ids: Array = StallDay.answers(two).map(func(a: Dictionary) -> String: return a["id"])
			var id := String(ids[0])
			if not w.has("event"):
				id = _read(two, w, ids)
			StallDay.answer(two, id)
			k += 1
	_ok("SD1", JSON.stringify(one, "", true) == JSON.stringify(two, "", true) and k >= 6, "a day saved and loaded after each comer ends the same (%d answers)" % k, JSON.stringify(one) + "\n" + JSON.stringify(two))
	_ok("SD1", StallDay.normalize(null).is_empty() and StallDay.normalize({}).is_empty(), "no day is no day")


func _answers() -> void:
	var seen: Dictionary = {}
	var fits := true
	for s in 60:
		var b := _board(s)
		for id: String in ["hold", "meet", "take", "go"]:
			var t := _open(s, _load(b, "dear"))
			while true:
				StallDay.next(t, b)
				if bool(t["over"]):
					break
				while not (t["who"] as Dictionary).is_empty():
					var w: Dictionary = (t["who"] as Dictionary).duplicate()
					var rows := StallDay.answers(t)
					var mine := rows.filter(func(a: Dictionary) -> bool: return a["id"] == id)
					var use: Dictionary = mine[0] if not mine.is_empty() else rows[0]
					var before := StallDay.left(t)
					var g0 := int(t["gain"])
					var o := StallDay.answer(t, use["id"])
					seen[String(o["say"])] = true
					var sold: Dictionary = o["sold"]
					if not sold.is_empty():
						fits = fits and int(sold["cp"]) == int(use["cp"]) and before - StallDay.left(t) == int(sold["n"]) and int(sold["cp"]) <= int(w["most"]) * int(w["n"]) and int(t["gain"]) >= g0 - 1000
					elif (o["lost"] as Dictionary).is_empty():
						fits = fits and StallDay.left(t) == before
					fits = fits and (use["id"] != "go" or sold.is_empty())
					if use["id"] == "take" and int(w["offer"]) > int(w["most"]):
						fits = false
	_ok("SD2", fits, "what is sold leaves the table for the sum that was said, and an offer once made is meant")
	_ok("SD2", ["sold_hold", "sold_meet", "sold_take", "more", "too_dear", "went"].all(func(k: String) -> bool: return seen.has(k)), "held, met, taken, one word more, too dear, sent away", str(seen.keys()))
	var t0 := _open(1, _load(_board(1), "dear"))
	_ok("SD2", (StallDay.answer(t0, "hold")["sold"] as Dictionary).is_empty() and t0["sold"].is_empty(), "nobody there, nothing sold")


func _mean(how: String, what: String, wealth := 1, opts := {}, n := 240) -> Dictionary:
	var sum := 0
	var top := -9999
	var sold := 0
	var acts := 0
	for s in n:
		var b := _board(s)
		var t := _open(s, _load(b, what), {"wealth": wealth}.merged(opts))
		acts += (t["plan"] as Array).size()
		_play(t, b, how)
		var c := StallDay.count(t, StallDay.rent(wealth, bool(opts.get("market_day", false))))
		sum += int(c["gain"])
		sold += int(c["n"])
		top = maxi(top, int(c["gain"]))
	return {"mean": sum / n, "top": top, "sold": sold / n, "comers": acts / n}


func _money() -> void:
	var by: Dictionary = {}
	for how: String in ["reads", "holds", "yields", "greedy", "cheap"]:
		by[how] = _mean(how, "dear")
		print("  %-7s what the place lacks: %s" % [how, by[how]])
	var plenty := _mean("reads", "cheap")
	var fine := _mean("reads", "luxury")
	var fair := _mean("reads", "dear", 3, {"market_day": true})
	print("  reads   what the place makes: %s\n  reads   fine things: %s\n  reads   a rich town's market day: %s" % [plenty, fine, fair])
	_ok("SD3", int(by["reads"]["mean"]) > int(plenty["mean"]) * 3 / 2, "what is wanted there pays more than what everybody makes")
	_ok("SD4", int(by["reads"]["mean"]) >= 25 and int(by["reads"]["mean"]) <= HONEST_DAY_CP, "a day pays about an honest day's part (%d)" % by["reads"]["mean"])
	_ok("SD4", ["holds", "yields", "greedy", "cheap"].all(func(h: String) -> bool: return int(by[h]["mean"]) < int(by["reads"]["mean"])), "who reads the people earns most", str(by))
	_ok("SD4", [by["reads"], by["greedy"], plenty, fine, fair].all(func(d: Dictionary) -> bool: return int(d["top"]) <= HONEST_DAY_CP), "no day of 1200 is over an honest one")
	StallDay.planted_deep_purse = true
	var deep := _mean("reads", "luxury")
	StallDay.planted_deep_purse = false
	_ok("SD4", int(deep["top"]) > HONEST_DAY_CP, "planted: a square with no end of coin is over it (%d)" % deep["top"])

	# Bought at the stalls there in the morning, sold beside them.
	var loop := 0
	var worst := -9999
	for s in 240:
		var b := _board(s)
		var t := _open(s, _load(b, "dear"))
		_play(t, b, "reads")
		var made := -StallDay.rent(1, false)
		for x: Dictionary in t["sold"]:
			made += int(x["cp"]) - int(x["n"]) * int(StallDay.row(t, x["good"])["p"])      # each more would cost him more still
		loop += made
		worst = maxi(worst, made)
	print("  bought there, sold there: %d a day, at most %d" % [loop / 240, worst])
	_ok("SD5", loop / 240 < HONEST_DAY_CP / 4, "who buys at the stalls and sells beside them has no living of it (%d a day)" % (loop / 240))
	var again := StallDay.comers(9.0, false, 1)
	_ok("SD6", again < StallDay.comers(9.0, false, 2) and StallDay.comers(9.0, false, 2) < StallDay.comers(9.0, false, 0) and StallDay.comers(9.0, false, 3) == StallDay.comers(9.0, false, 0), "yesterday's customers are served")
	_ok("SD6", StallDay.comers(9.0, true, 0) <= 14 and StallDay.comers(9.0, true, 0) > StallDay.comers(9.0, false, 0) and StallDay.comers(0.0, false, 0) == 0, "more on a market day")
	var tight := _mean("reads", "dear", 1, {"week_left": 10})
	_ok("SD6", int(tight["top"]) <= 10, "a town that has spent its week with him gives no more than the stalls", str(tight))


func _force(ev: String, opts := {}, low := false, high := false) -> Dictionary:
	var rows := [_row("grain", 13000, 6), _row("cloth", 10000, 5)]
	var t := _open(9, rows, opts)
	t["plan"] = [ev, "", ""]
	for r: Dictionary in t["rows"]:
		StallDay.set_ask(t, r["good"], "low" if low else ("high" if high else "fair"))
	StallDay.next(t, _board(9))
	return t


func _events() -> void:
	var got: Array[String] = []
	var cases := [["thief", {}, false, false], ["neighbour", {}, true, false], ["neighbour", {}, false, false], ["warden", {}, false, false],
		["warden", {"dear": ["grain"]}, false, true], ["warden", {"stolen": {"cloth": 2}}, false, false]]
	var sound := true
	for c: Array in cases:
		var first := _force(c[0], c[1], c[2], c[3])
		for a: Dictionary in StallDay.answers(first):
			var t := _force(c[0], c[1], c[2], c[3])
			var had := StallDay.left(t)
			var ev := String(t["who"]["event"])
			var o := StallDay.answer(t, a["id"])
			got.append("%s:%s" % [ev, a["id"]])
			var gone := 0
			for n: Variant in (t["lost"] as Dictionary).values():
				gone += int(n)
			sound = sound and had - StallDay.left(t) == gone and (t["who"] as Dictionary).is_empty() and int(t["fines"]) == int(o["fine"]) and int(o["fine"]) == int(a["cp"])
	_ok("SD7", sound and got.size() == 3 + 2 + 2 + 1 + 2 + 2, "each event, each answer: what is gone and what is fined is counted", str(got))
	var u := _force("neighbour", {}, true)
	StallDay.answer(u, "refuse")
	_ok("SD7", bool(StallDay.row(u, "grain")["firm"]), "stay under him and he goes under you")
	var j := _force("warden", {"dear": ["grain"]}, false, true)
	StallDay.answer(j, "lower")
	_ok("SD7", StallDay.row(j, "grain")["ask"] == "fair" and StallDay.row(j, "cloth")["ask"] == "high", "the just price is for bread alone")
	var st := _force("warden", {"stolen": {"cloth": 2}})
	StallDay.answer(st, "hand_over")
	_ok("SD7", int(StallDay.row(st, "cloth")["n"]) == 3 and (st["stolen"] as Dictionary).is_empty(), "the warden takes what is not his and leaves the rest")
	var wet := _open(4, _load(_board(4), "dear"))
	StallDay.next(wet, _board(4), true)
	_ok("SD7", wet["who"].get("event") == "rain", "rain is met when it falls", str(wet["who"]))
	StallDay.answer(wet, "cover")
	StallDay.next(wet, _board(4), true)
	_ok("SD7", wet["who"].get("event", "") != "rain" and bool(wet["covered"]), "and asked about once")
	_ok("SD7", TownStand.covered_now(wet, true).size() > 0 and TownStand.covered_now(wet, false).is_empty() and TownStand.covered_now(_open(4, _load(_board(4), "dear")), true).is_empty(),
		"what rain spoils lies under a cloth while it rains, and only when he has covered it", str(TownStand.covered_now(wet, true)))
	for g: String in StallDay.cfg("stand")["goods"]:
		var m := AiVoxelModels.model(String(StallDay.cfg("stand")["goods"][g]))
		_ok("SD7", String(m.get("stance", "")) == "ground", "what stands for %s beside the table stands on the ground" % g, str(m.get("stance")))
	var spoilt := _force("", {})
	spoilt["who"] = {"event": "rain"}
	StallDay.answer(spoilt, "open")
	_ok("SD7", int((spoilt["lost"] as Dictionary).get("grain", 0)) == 2, "left open, the grain gets wet", str(spoilt["lost"]))


func _words() -> void:
	var d := StallDay.doc()
	var w: Dictionary = d["words"]
	var lacks: Array[String] = []
	for ev: String in d["answers"]:
		if not (w["ev"] as Dictionary).has(ev):
			lacks.append("ev " + ev)
		for a: String in d["answers"][ev]:
			for part: String in ["ans", "done"]:
				if not (w[part] as Dictionary).has("%s_%s" % [ev, a]):
					lacks.append("%s %s_%s" % [part, ev, a])
	for k: String in ["thief_child"]:
		if not (w["ev"] as Dictionary).has(k):
			lacks.append(k)
	for k: String in ["thief_catch_lost", "thief_watch_child", "thief_let_child", "stolen_deny_known", "rain_open_wet"]:
		if not (w["done"] as Dictionary).has(k):
			lacks.append(k)
	for p: String in d["people"]:
		var tells: Array = [d["people"][p]["tell"]] if (d["people"][p] as Dictionary).has("tell") else ["keen", "even", "cool"]
		for t: String in tells:
			if ((w["lines"] as Dictionary).get(p, {}) as Dictionary).get(t, []).is_empty():
				lacks.append("line %s %s" % [p, t])
	_ok("SD8", lacks.is_empty(), "every answer, event and tell has its words", str(lacks))
	var kinds: Dictionary = {}
	var few := 99
	for s in 60:
		var b := _board(s)
		var t := _open(s, _load(b, "dear"))
		var lines: Dictionary = {}
		var n := 0
		while true:
			StallDay.next(t, b)
			if bool(t["over"]):
				break
			var who: Dictionary = t["who"]
			if not who.has("event"):
				var pool: Array = w["lines"][who["kind"]][who["tell"]]
				lines["%s%s%d" % [who["kind"], who["tell"], int(who["line"]) % pool.size()]] = true
				n += 1
			else:
				kinds[who["event"]] = true
			StallDay.answer(t, "go" if not who.has("event") else String(StallDay.answers(t)[0]["id"]))
		few = mini(few, lines.size() * 100 / maxi(1, n))
	_ok("SD9", few >= 50 and kinds.size() >= 3, "a day hardly repeats itself (%d in a hundred lines differ at the least; %s)" % [few, str(kinds.keys())])
