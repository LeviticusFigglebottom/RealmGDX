class_name StallDay
extends RefCounted
## Cloud W (the lead, 30 December): a day he stands behind his own stall. The rules, pure: no node, no purse, no clock. The part that lets
## the place and shows the card is TownStand (parts/town_stand.gd); every number and word is the theme's towns/stand.json.
##
## A day `t` is a plain dictionary that goes into the save as it is (whole numbers, words, lists):
##   v, seed, ent, day     the dice: RealmRng STREAM_TWN_ACT, keys 0x0B00.., so a load finds the same people coming
##   rows                  [{good, n (left on the table), laid, p (what the stalls ask), m (their price against the usual, bp), sp [what they
##                         would pay him for the first, the second ...], ask "low" | "fair" | "high", firm (the neighbour went under him)}]
##   plan, i               what comes, in order: "" somebody, or an event's id; how far the day is
##   step, idle            the minutes each of them takes; how many of them have passed since his last answer
##   who                   whoever stands before him now, {} for nobody
##   wealth                the town's: what people have in their purses
##   most, gain            what the square has for him today over what the stalls would have paid, and how much of it he has
##   sold, missed, lost    [{good, n, cp}], {good: how many asked}, {good: n}; fines, fame, wet, covered, dear (the just price is watched)
## A visitor comes for what the place lacks (`m`), and `tell` (keen | even | cool) shows in their words how much they want it: that is
## what he has to read. They buy when the price is not over what it is worth to them, which nobody says.

const _ThemeData = preload("res://themes/theme_data.gd")
const REL := "towns/stand.json"
const BP := 10000
const VERSION := 1
const K_PLAN := 0x0B00
const K_WHO := 0x0B10
const K_COIN := 0x0B20
const K_ACT := 0x0B40

## The planted faults (tests).
static var planted_deep_purse := false          # the square has no end of coin


static func doc() -> Dictionary:
	return _ThemeData.int_table(REL)


static func cfg(section: String) -> Dictionary:
	return doc().get(section, {}) as Dictionary


static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func _at(a: Variant, i: int, dflt: int) -> int:
	return int((a as Array)[clampi(i, 0, (a as Array).size() - 1)]) if a is Array and not (a as Array).is_empty() else dflt


static func _f(t: Dictionary, key: int, n: int) -> float:
	return RealmRng.draw_f01(int(t["seed"]), int(t["ent"]), RealmRng.STREAM_TWN_ACT, key, int(t["day"]) * 64 + n)


static func _bp(t: Dictionary, key: int, n: int, band: Array) -> int:
	return int(band[0]) + int(_f(t, key, n) * float(int(band[1]) - int(band[0]) + 1))


# ------------------------------------------------------------------ the morning

## The rent of the place for a day.
static func rent(wealth: int, market_day: bool) -> int:
	var r := _at(cfg("place").get("rent_by_wealth"), wealth, 3)
	return r + r * int(cfg("place").get("market_more_bp", 0)) / BP


## How many come by in the `hours` that are left, `ago` days since he last stood in this town (0: never, or long since).
static func comers(hours: float, market_day: bool, ago: int) -> int:
	var c := cfg("day")
	var n := hours * float(c.get("per_hour", 1.4)) * (float(int(c.get("market_bp", BP))) / BP if market_day else 1.0)
	if ago > 0 and ago <= (c.get("again_bp", []) as Array).size():
		n *= float(_at(c.get("again_bp"), ago - 1, BP)) / BP          # who was served yesterday does not buy today
	return clampi(roundi(n), 0, int(c.get("most", 14)))


## The day begins. `rows` as above without ask, laid and firm. `opts`: wealth, hours (left of the day), market_day, ago, week_left (what the
## town still spends with him this week), dear (goods whose price is watched), stolen ({good: how many pieces are somebody else's}).
static func open(seed_v: int, ent: int, day: int, rows: Array, opts: Dictionary) -> Dictionary:
	var c := cfg("day")
	var most := mini(_at(c.get("gain_by_wealth"), int(opts.get("wealth", 1)), 60), int(opts.get("week_left", 1 << 20)))
	var t := {"v": VERSION, "seed": seed_v, "ent": ent, "day": day, "rows": [], "plan": [], "i": 0, "who": {}, "most": most, "gain": 0, "wealth": clampi(int(opts.get("wealth", 1)), 0, 3), "step": int(c.get("minutes", 35)), "idle": 0, "sold": [],
		"missed": {}, "lost": {}, "fines": 0, "fame": 0, "wet": false, "covered": false, "dear": (opts.get("dear", []) as Array).duplicate(),
		"stolen": (opts.get("stolen", {}) as Dictionary).duplicate(), "over": false}
	for r: Dictionary in rows:
		t["rows"].append({"good": String(r["good"]), "n": int(r["n"]), "laid": int(r["n"]), "p": maxi(1, int(r["p"])), "m": int(r["m"]),
			"sp": (r["sp"] as Array).duplicate(), "ask": "fair", "firm": false})
	var n := comers(float(opts.get("hours", 8.0)), bool(opts.get("market_day", false)), int(opts.get("ago", 0)))
	for _i in n:
		t["plan"].append("")
	var ev: Array = (c.get("events", []) as Array).duplicate()
	var want := clampi(n / maxi(1, int(c.get("one_event_in", 5))), 0, ev.size())
	for k in want:                                 # each kind at most once, never the first to come and never two together
		var e := String(ev.pop_at(int(_f(t, K_PLAN, k) * ev.size()) % ev.size()))
		var lo := 1 + k * n / want
		t["plan"].insert(mini((t["plan"] as Array).size(), lo + k + int(_f(t, K_PLAN + 1, k) * maxi(1, n / want - 1))), e)
	# They are spread over what is left of the day, so that the last goes with the light.
	t["step"] = clampi(int(float(opts.get("hours", 8.0)) * 60.0 / maxf(1.0, (t["plan"] as Array).size())), 10, int(c.get("minutes", 60)))
	return t


static func row(t: Dictionary, good: String) -> Dictionary:
	for r: Dictionary in t["rows"]:
		if r["good"] == good:
			return r
	return {}


static func set_ask(t: Dictionary, good: String, level: String) -> bool:
	var r := row(t, good)
	if r.is_empty() or not (cfg("price").get("levels", {}) as Dictionary).has(level):
		return false
	r["ask"] = level
	return true


static func ask_cp(r: Dictionary) -> int:
	return price_at(r, int((cfg("price").get("levels", {}) as Dictionary).get(r["ask"], BP)))


static func price_at(r: Dictionary, bp: int) -> int:
	return maxi(1, roundi(float(int(r["p"])) * bp / BP))


## What the stalls would have paid him for the next `n` pieces of `r`.
static func stalls_pay(r: Dictionary, n: int) -> int:
	var sp: Array = r["sp"]
	var gone := int(r["laid"]) - int(r["n"])
	var sum := 0
	for k in n:
		sum += int(sp[mini(gone + k, sp.size() - 1)]) if not sp.is_empty() else 0
	return sum


static func left(t: Dictionary) -> int:
	var n := 0
	for r: Dictionary in t["rows"]:
		n += int(r["n"])
	return n


# ------------------------------------------------------------------ who comes

## How much a place asks for a good that stands there at `m` of its usual price.
static func pull(m: int) -> float:
	return pow(clampf(float(m) / BP, 0.25, 4.0), float(cfg("day").get("pull", 1.4)))


## The next one steps up: {who, notes [{key, good}]} (those who asked for what he has not and went on). `t.who` is {} when the day is over.
## `goods`: {good: m} of all the town's stalls deal in.
static func next(t: Dictionary, goods: Dictionary, raining := false) -> Array:
	var notes: Array = []
	t["who"] = {}
	while not bool(t["over"]):
		if left(t) == 0:
			t["over"] = true
			t["why"] = "bare"
			break
		if raining and not bool(t["wet"]):
			t["wet"] = true
			t["who"] = {"event": "rain"}
			break
		if int(t["i"]) >= (t["plan"] as Array).size():
			t["over"] = true
			t["why"] = "evening"
			break
		var i := int(t["i"])
		t["i"] = i + 1
		t["idle"] = int(t["idle"]) + 1
		var e := String(t["plan"][i])
		if e != "":
			var ev := _event(t, e, i)
			if ev.is_empty():
				continue
			t["who"] = ev
			break
		if bool(t["covered"]) and _f(t, K_WHO + 9, i) * BP < int(cfg("rain").get("stay_away_bp", 5000)):
			continue
		var w := _visitor(t, goods, i)
		if w.is_empty():
			continue
		if w.has("missed"):
			t["missed"][w["missed"]] = int((t["missed"] as Dictionary).get(w["missed"], 0)) + 1
			notes.append(w)
			continue
		t["who"] = w
		break
	return notes


static func _pick(t: Dictionary, weights: Dictionary, key: int, n: int) -> String:
	var ids: Array = weights.keys()
	ids.sort()
	var sum := 0.0
	for id: String in ids:
		sum += float(weights[id])
	var x := _f(t, key, n) * sum
	for id: String in ids:
		x -= float(weights[id])
		if x < 0.0:
			return id
	return String(ids.back())


static func _visitor(t: Dictionary, goods: Dictionary, i: int) -> Dictionary:
	var pulls: Dictionary = {}
	for g: String in goods:
		pulls[g] = pull(int(goods[g]))
	var good := _pick(t, pulls, K_WHO, i)
	var r := row(t, good)
	if r.is_empty() or int(r["n"]) <= 0:
		if _f(t, K_WHO + 1, i) * BP < int(cfg("day").get("miss_bp", 4000)):
			return {"missed": good, "i": i}
		var mine: Dictionary = {}                       # they look at what there is
		for q: Dictionary in t["rows"]:
			if int(q["n"]) > 0:
				mine[q["good"]] = pull(int(q["m"]))
		good = _pick(t, mine, K_WHO + 2, i)
		r = row(t, good)
	var c := cfg("worth")
	var lack := int(r["m"]) >= int(c.get("lack_from_bp", 12000))
	var plenty := int(r["m"]) <= int(c.get("plenty_to_bp", 8500))
	# A price over the stalls' for what every stall has: a good part of them read it and go on.
	if r["ask"] == "high" and not lack and _f(t, K_ACT + 3, i) * BP < int(cfg("price").get("pass_by_bp", 4500)):
		return {}
	var kinds: Dictionary = {}
	for k: String in cfg("people"):
		var pk: Dictionary = cfg("people")[k]
		if pk.has("goods") and not (good in (pk["goods"] as Array)):
			continue
		kinds[k] = int(pk["weight"])
	var kind := _pick(t, kinds, K_WHO + 3, i)
	var p: Dictionary = cfg("people")[kind]
	var tell := _pick(t, c["tells_lack" if lack else ("tells_plenty" if plenty else "tells")], K_WHO + 4, i)
	if p.has("tell"):
		tell = String(p["tell"])
	var ask := ask_cp(r)
	var coin := means(t, i) * int(p.get("means_bp", BP)) / BP
	var n := clampi(mini(_bp(t, K_WHO + 5, i, p.get("n", [1, 2])), coin / ask), 1, int(r["n"]))
	var worth := _bp(t, K_WHO + 6, i, (c["bands"] as Dictionary)[tell]) + int(p.get("worth_bp", 0)) - (int(c.get("firm_bp", 1000)) if bool(r["firm"]) else 0)
	var unit := price_at(r, worth)
	# Nobody gives more than they have on them; and past what the square has left for him today they give no more than the stalls would.
	if not planted_deep_purse:
		@warning_ignore("integer_division")
		unit = mini(unit, maxi(1, coin / n))
		@warning_ignore("integer_division")
		unit = mini(unit, (stalls_pay(r, n) + maxi(0, int(t["most"]) - int(t["gain"]))) / n)
	if not p.has("tell"):                            # the words tell what they will really give, whatever it is that holds them back
		tell = "keen" if unit >= price_at(r, int(c.get("keen_from_bp", 11200))) else ("even" if unit >= price_at(r, int(c.get("even_from_bp", 9400))) else "cool")
	var out := {"i": i, "kind": kind, "good": good, "n": n, "tell": tell, "most": unit, "p": int(r["p"]), "ask": ask, "offer": 0, "said": 0, "line": int(_f(t, K_WHO + 7, i) * 1000.0),
		"name": int(_f(t, K_WHO + 8, i) * 100000.0)}
	if p.has("offers"):
		out["offer"] = clampi(price_at({"p": ask}, _bp(t, K_ACT, i, p["offers"])), 1, maxi(1, mini(unit, ask - 1)))
	return out


## What the comer `i` has on them: most little, a few a good deal.
static func means(t: Dictionary, i: int) -> int:
	var band: Array = (cfg("worth").get("means_by_wealth", [[8, 60]]) as Array)[clampi(int(t["wealth"]), 0, (cfg("worth").get("means_by_wealth", [[8, 60]]) as Array).size() - 1)]
	var u := _f(t, K_COIN, i)
	return int(band[0]) + int(float(int(band[1]) - int(band[0])) * u * u)


static func _event(t: Dictionary, e: String, i: int) -> Dictionary:
	var line := int(_f(t, K_WHO + 7, i) * 1000.0)
	match e:
		"thief":                                     # theme-lint: ok (an event's id)
			var r := _dearest(t)
			return {"event": "thief", "good": r["good"], "child": _f(t, K_ACT + 1, i) < 0.5, "i": i, "line": line} if not r.is_empty() else {}
		"neighbour":
			for r: Dictionary in t["rows"]:
				if r["ask"] == "low" and int(r["n"]) > 0:
					return {"event": "undercut", "good": r["good"], "i": i, "line": line}
			return {"event": "mind", "i": i, "line": line}
		"warden":
			for r: Dictionary in t["rows"]:
				if int(r["n"]) > 0 and int((t["stolen"] as Dictionary).get(r["good"], 0)) > 0:
					return {"event": "stolen", "good": r["good"], "n": mini(int(r["n"]), int(t["stolen"][r["good"]])), "i": i, "line": line}
			for r: Dictionary in t["rows"]:
				if int(r["n"]) > 0 and r["ask"] == "high" and r["good"] in (t["dear"] as Array):
					return {"event": "just_price", "good": r["good"], "fine": int(cfg("warden").get("fine", 8)), "i": i, "line": line}
			return {"event": "weights", "i": i, "line": line}
	return {}


static func _dearest(t: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for r: Dictionary in t["rows"]:
		if int(r["n"]) > 0 and (best.is_empty() or int(r["p"]) > int(best["p"])):
			best = r
	return best


# ------------------------------------------------------------------ his answer

## What he may say to whoever stands there: [{id, cp (the whole sum, or the fine; 0 for none)}].
static func answers(t: Dictionary) -> Array:
	var w: Dictionary = t["who"]
	if w.is_empty():
		return []
	if w.has("event"):
		var out: Array = []
		for id: String in (cfg("answers").get(w["event"], []) as Array):
			out.append({"id": id, "cp": int(w.get("fine", 0)) if id == "pay" else 0})
		return out
	var n := int(w["n"])
	var ask := int(w["ask"])
	var rows: Array = [{"id": "hold", "cp": ask * n}]
	var low := meet_cp(w)
	if low < ask and low > int(w["offer"]):
		rows.append({"id": "meet", "cp": low * n})
	if int(w["offer"]) > 0:
		rows.append({"id": "take", "cp": int(w["offer"]) * n})
	rows.append({"id": "go", "cp": 0})
	return rows


## Half the way: to their offer; for who made none a step down, and under the stalls in any case.
static func meet_cp(w: Dictionary) -> int:
	if int(w["offer"]) > 0:
		return ceili((int(w["ask"]) + int(w["offer"])) / 2.0)
	var c := cfg("price")
	return maxi(1, mini(int(w["ask"]) - 1, mini(price_at({"p": w["ask"]}, BP - int(c.get("step_bp", 1200))), price_at(w, int(c.get("meet_bp", 9200))))))


## One answer: {say (a word's key), stay (they are still there), minutes, sold {good, n, cp}, lost {good, n}, fine, fame}.
static func answer(t: Dictionary, id: String) -> Dictionary:
	var w: Dictionary = t["who"]
	var out := {"say": "", "stay": false, "minutes": int(t["step"]) * maxi(1, int(t["idle"])), "sold": {}, "lost": {}, "fine": 0, "fame": 0}
	if w.is_empty() or not answers(t).any(func(a: Dictionary) -> bool: return a["id"] == id):
		return out
	if w.has("event"):
		_answer_event(t, w, id, out)
	elif id == "go":
		out["say"] = "went"
	else:
		var r := row(t, w["good"])
		var unit := int(w["ask"]) if id == "hold" else (meet_cp(w) if id == "meet" else int(w["offer"]))
		if unit <= int(w["most"]):
			out["sold"] = {"good": w["good"], "n": int(w["n"]), "cp": unit * int(w["n"])}
			out["say"] = "sold_" + id
			t["gain"] = int(t["gain"]) + unit * int(w["n"]) - stalls_pay(r, int(w["n"]))
			t["sold"].append(out["sold"])
			r["n"] = int(r["n"]) - int(w["n"])
		elif id == "hold" and int(w["said"]) == 0 and int((cfg("people")[w["kind"]] as Dictionary).get("patience", 1)) > 1:
			w["said"] = 1                            # who likes the talk stays for one word more, and offers a little more
			w["offer"] = clampi(ceili((int(w["offer"]) + int(w["most"])) / 2.0), 1, maxi(1, int(w["ask"]) - 1))
			out["say"] = "more"
			out["stay"] = true
			out["minutes"] = 0
		else:
			out["say"] = "too_dear"
	t["fame"] = int(t["fame"]) + int(out["fame"])
	t["fines"] = int(t["fines"]) + int(out["fine"])
	if not (out["lost"] as Dictionary).is_empty():
		var g := String(out["lost"]["good"])
		t["lost"][g] = int((t["lost"] as Dictionary).get(g, 0)) + int(out["lost"]["n"])
		row(t, g)["n"] = int(row(t, g)["n"]) - int(out["lost"]["n"])
	if not bool(out["stay"]):
		t["idle"] = 0
		t["who"] = {}
	return out


static func _answer_event(t: Dictionary, w: Dictionary, id: String, out: Dictionary) -> void:
	var i := int(w.get("i", 0))
	out["say"] = "%s_%s" % [w["event"], id]
	match "%s:%s" % [w["event"], id]:
		"thief:catch":                               # theme-lint: ok (an event's id)
			if _f(t, K_ACT + 2, i) * BP >= int(cfg("thief").get("catch_bp", 6000)):          # theme-lint: ok (an event's id)
				out["say"] += "_lost"
				out["lost"] = {"good": w["good"], "n": 1}
		"thief:watch":                               # theme-lint: ok (an event's id)
			out["minutes"] = int(out["minutes"]) * 2
			_drop_one(t)                             # whoever was on the way to him waits for the end of it elsewhere
			if bool(w["child"]):
				out["fame"] = -1
				out["say"] += "_child"
		"thief:let":                                 # theme-lint: ok (an event's id)
			out["lost"] = {"good": w["good"], "n": 1}
			if bool(w["child"]):
				out["fame"] = 1
				out["say"] += "_child"
		"undercut:agree":
			row(t, w["good"])["ask"] = "fair"
			(t["plan"] as Array).insert(mini((t["plan"] as Array).size(), int(t["i"]) + 1), "")      # they send one over
		"undercut:refuse":
			row(t, w["good"])["firm"] = true
		"mind:yes":
			out["fame"] = 1
		"just_price:lower":
			row(t, w["good"])["ask"] = "fair"
		"just_price:pay":
			out["fine"] = int(w["fine"])
			(t["dear"] as Array).erase(w["good"])
		"stolen:hand_over":
			out["lost"] = {"good": w["good"], "n": int(w["n"])}
			(t["stolen"] as Dictionary).erase(w["good"])
		"stolen:deny":
			out["deed"] = _f(t, K_ACT + 2, i) * BP < int(cfg("warden").get("know_bp", 6000))
			if out["deed"]:
				out["say"] += "_known"
				out["lost"] = {"good": w["good"], "n": int(w["n"])}
			(t["stolen"] as Dictionary).erase(w["good"])
		"rain:cover":
			t["covered"] = true
		"rain:open":
			for r: Dictionary in t["rows"]:
				if r["good"] in (cfg("rain").get("spoils", []) as Array) and int(r["n"]) > 0:
					out["lost"] = {"good": r["good"], "n": mini(int(r["n"]), int(cfg("rain").get("spoil_n", 2)))}
					out["say"] += "_wet"
					break


static func _drop_one(t: Dictionary) -> void:
	for k in range(int(t["i"]), (t["plan"] as Array).size()):
		if t["plan"][k] == "":
			(t["plan"] as Array).remove_at(k)
			return


# ------------------------------------------------------------------ the evening

## The count: {took, stalls (what the same goods would have brought at the stalls), sold n, fines, gain (over the stalls, after rent and fines),
## missed [goods, the most asked for first], lost}.
static func count(t: Dictionary, rent_cp: int) -> Dictionary:
	var took := 0
	var n := 0
	for s: Dictionary in t["sold"]:
		took += int(s["cp"])
		n += int(s["n"])
	var ask: Array = (t["missed"] as Dictionary).keys()
	ask.sort_custom(func(a: String, b: String) -> bool: return int(t["missed"][a]) > int(t["missed"][b]) if int(t["missed"][a]) != int(t["missed"][b]) else a < b)
	return {"took": took, "stalls": took - int(t["gain"]), "n": n, "fines": int(t["fines"]), "gain": int(t["gain"]) - rent_cp - int(t["fines"]), "missed": ask,
		"lost": (t["lost"] as Dictionary).duplicate()}


## A day read from a save, its numbers whole again; {} for none.
static func normalize(v: Variant) -> Dictionary:
	if not (v is Dictionary) or not (v as Dictionary).has("rows"):
		return {}
	return _whole(v) as Dictionary


static func _whole(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		return (v as Array).map(_whole)
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in v:
			out[String(k)] = _whole(v[k])
		return out
	return v
