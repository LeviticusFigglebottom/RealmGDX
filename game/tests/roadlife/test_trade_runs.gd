extends SceneTree
## Cloud U: who brings what one place makes to the one that lacks it (TradeRuns; docs/cloud/u/TRADE_ROADS.md). Six seeds under the real
## Chronicle, the countries New Journey plans, no scene: each place's niche (cloud W) and a home in the middle of plain roads.
##   TR1  each carter's load is made where he loads it and lacked where he takes it; no pair twice; a village and its hamlets
##        are one market; planted "anywhere" and "the last hamlet for the whole parish": both are seen
##   TR2  every carter goes out and home again within twelve days; at noon, on nine days of ten, one at least is on the roads; planted "none"
##   TR3  who is where at a minute is the same for whoever asks for the first time (a load) as for whoever has watched all along
##   TR4  while something stops them nobody sets out, and who is on the way already arrives
##   TR5  every line is whole, and every trouble that stops a cart has its words
##   TR6  a price's level: nobody speaks of a fair one
##   TR7  the rumour of a load that does not come says why, and who goes without where the board shows it; a lie has no such reason;
##        planted "no words for the sickness" and "the reason in every tale": both are seen
## Run: godot --headless --path game --script res://tests/roadlife/test_trade_runs.gd

const Table := preload("res://world/settlement/tools/niche_table.gd")
const DAY := 1440
const HOME := 777

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(tag: String, good: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not good)
	print("%s [%s] %s  (%s)" % ["PASS" if good else "FAIL", tag, what, detail])


func _run() -> void:
	var d := RoadLifeMix.doc()
	var wrong: Array = []
	var seen_wrong := 0
	var as_hamlet := 0
	var days := [0, 0, 0]
	var never: Array = []
	var differ: Array = []
	var stops: Array = []
	var broken: Array = []
	for sd in range(1, 7):
		var recs: Array = []
		for r: Array in Table.country(sd, ["old_empire", "free_cities"][sd % 2], 4):
			var pf: Dictionary = r[2]              # as SettlementPlanner writes it on the record
			recs.append({"settlement_id": int((pf["hamlet"] as Dictionary)["settlement_id"]), "name": String(r[0]["name"]), "pos": r[0]["pos"], "makes": pf["makes"], "wares": pf["wares"], "lacks": pf["lacks"]})
			if (pf["hamlet"] as Dictionary).has("of"):
				recs[-1]["of"] = pf["hamlet"]["of"]
		var home := {"settlement_id": HOME, "name": "Home", "pos": Vector2.ZERO}
		var prs := TradeRuns.pairs(recs, home)
		wrong.append_array(_wrong(prs, recs))
		TradeRuns.planted = "anywhere"
		seen_wrong += _wrong(TradeRuns.pairs(recs, home), recs).size()
		TradeRuns.planted = "last_hamlet"
		as_hamlet += _wrong(TradeRuns.pairs(recs, home), recs).size()
		TradeRuns.planted = ""
		print("  seed %d: %s" % [sd, "; ".join(PackedStringArray(prs.map(func(p: Dictionary) -> String: return "%s %s to %s%s" % [p["from_name"], p["ware"], p["to_name"], ", home with " + String(p["back"]) if p["back"] != "" else ""])))])
		var names := {HOME: "Home", 0: ""}
		for r2: Dictionary in recs:
			names[int(r2["settlement_id"])] = r2["name"]
		var net := _net(recs)
		var free := func(_p: Dictionary) -> String: return ""
		var watch := {}
		var out_n := {}
		var back_n := {}
		for h in range(0, 24 * 12):
			var T := float(100 * DAY + h * 60)
			var on := TradeRuns.on_the_road(prs, d, net, sd, T, names, free, watch)
			var anew := TradeRuns.on_the_road(prs, d, net, sd, T, names, free, {})
			if str(on) != str(anew):
				differ.append([sd, h])
			for id: int in on:
				var rec: Dictionary = on[id][0]
				(back_n if bool(rec["trade"]["back"]) else out_n)[id] = true
				var body: Array = [rec["load"], rec["from"], rec["to"], (rec["names"] as Array)[0]]
				if String(rec["from"]) == String(rec["to"]) or body.slice(1).has("") or (not bool(rec["trade"]["back"]) and body[0] == ""):
					broken.append(body)
			if h % 24 == 12:
				days[0] += 1
				days[1] += int(not on.is_empty())
				TradeRuns.planted = "none"
				days[2] += int(not TradeRuns.on_the_road(TradeRuns.pairs(recs, home), d, net, sd, T, names, free, {}).is_empty())
				TradeRuns.planted = ""
		for p: Dictionary in prs:
			var id2 := TradeRuns.ID_BASE + int(p["i"])
			if not out_n.has(id2) or not back_n.has(id2):
				never.append([sd, p["from_name"], p["to_name"]])
		stops.append_array(_stopping(prs, d, net, sd, names))
	_gate("TR1", wrong.is_empty() and seen_wrong > 3 and as_hamlet > 3, "a load is made where it comes from and lacked where it goes",
		"%s; planted: %d and %d seen" % [str(wrong.slice(0, 4)), seen_wrong, as_hamlet])
	_gate("TR2", never.is_empty() and days[1] * 10 >= days[0] * 9 and days[2] == 0, "carters come and go", "never seen %s; at noon %d of %d days; planted %d" % [str(never), days[1], days[0], days[2]])
	_gate("TR3", differ.is_empty(), "the same after a load", str(differ.slice(0, 5)))
	_gate("TR4", stops.is_empty(), "stopped, nobody sets out; who is on the way arrives", str(stops.slice(0, 4)))
	_words(broken)
	_gate("TR5", broken.is_empty(), "every line is whole", str(broken.slice(0, 4)))
	_gate("TR6", [0.6, 1.0, 1.19, 1.2, 1.9, 3.0].map(func(x: float) -> int: return TradeRuns.dear_level(x)) == [0, 0, 0, 1, 2, 3], "the level of a price")
	var told := _reasons(RumourMill.load_data(), false)
	var mute := RumourMill.load_data().duplicate(true)
	(mute["topics"]["trade"]["because"] as Dictionary).erase("plague")
	_gate("TR7", told.is_empty() and not _reasons(mute, false).is_empty() and not _reasons(RumourMill.load_data(), true).is_empty(),
		"a load that does not come has its reason in the rumour", str(told.slice(0, 3)))
	print("%d/%d checks" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _wrong(prs: Array, recs: Array) -> Array:
	var out: Array = []
	var by := {}
	for r: Dictionary in recs:
		var sid := int(r["settlement_id"])
		if not by.has(sid):
			by[sid] = {"makes": [], "lacks": []}
		(by[sid]["makes"] as Array).append_array(r["makes"])
		if not r.has("of"):
			(by[sid]["lacks"] as Array).append_array(r["lacks"])
	var had := {}
	for p: Dictionary in prs:
		for w: Array in [[p["from"], p["to"], p["good"]], [p["to"], p["from"], p["back_good"]]]:
			if String(w[2]) == "":
				continue
			var key := "%d>%d" % [w[0], w[1]]
			var makes: Array = (by[int(w[0])]["makes"] as Array) if by.has(int(w[0])) else TradeRuns.doc()["home"]["goods"]
			var lacks: Array = (by[int(w[1])]["lacks"] as Array).map(func(l: Dictionary) -> String: return l["good"]) if by.has(int(w[1])) else [w[2]]
			if had.has(key) or not w[2] in makes or not w[2] in lacks or w[0] == w[1]:
				out.append([p["from_name"], p["to_name"], w[2]])
			had[key] = true
	return out


## Home in the middle and a road of its own to every place, each a day's walk or less.
func _net(recs: Array) -> Dictionary:
	var roads := {}
	var rows: Array = []
	var hs: Array = [{"settlement_id": HOME, "node": "h0"}]
	for r: Dictionary in recs:
		var id := "r%d" % int(r["settlement_id"])
		roads[id] = {"pts": PackedVector2Array([Vector2.ZERO, r["pos"]]), "len": (r["pos"] as Vector2).length()}
		rows.append({"id": id, "from": "h0", "to": "h%d" % int(r["settlement_id"])})
		hs.append({"settlement_id": int(r["settlement_id"]), "node": "h%d" % int(r["settlement_id"])})
	return RoadRoutes.graph(roads, {"nodes": hs.map(func(h: Dictionary) -> Dictionary: return {"id": h["node"]}), "roads": rows, "hamlets": hs})


func _stopping(prs: Array, d: Dictionary, net: Dictionary, sd: int, names: Dictionary) -> Array:
	var out: Array = []
	var no := func(_p: Dictionary) -> String: return "siege"
	var yes := func(_p: Dictionary) -> String: return ""
	for h in range(0, 24 * 6, 6):
		if not TradeRuns.on_the_road(prs, d, net, sd, float(100 * DAY + h * 60), names, no, {}).is_empty():
			out.append(["set out", sd, h])
	var kept := {}
	for h2 in range(0, 24 * 6):
		var T := float(100 * DAY + h2 * 60)
		var on := TradeRuns.on_the_road(prs, d, net, sd, T, names, yes, kept)
		if on.is_empty():
			continue
		var after := TradeRuns.on_the_road(prs, d, net, sd, T + 1.0, names, no, kept)
		for id: int in on:
			var L := RoadRoutes.length((prs[id - TradeRuns.ID_BASE]["way"] as Array)[0])
			if not after.has(id) and TradeRuns.gone_m(d, float(on[id][0]["t_at"]), T + 1.0) < L:
				out.append(["gone from the road", sd, id])
		break
	return out


## What is wrong with the rumours of every trouble that stops a cart, told by six people each; `everywhere` plants the reason in a lie too.
func _reasons(data: Dictionary, everywhere: bool) -> Array:
	var out: Array = []
	var mill := RumourMill.new(data)
	var names: Dictionary = data["topics"]["trade"]
	var doc := TradeRuns.doc()
	var pr := {"i": 0, "good": "stone", "ware": "stone", "from_name": "Ashford", "to_name": "Thornby"}
	for why: String in (doc["stops"]["maker"] as Array) + ["flood"]:
		for lvl in [0, 2]:
			var tail := ValleyRumours.trade_because(names, {"pair": pr, "why": why, "place": "" if why == "flood" else "Ashford", "level": lvl})
			if tail == "" or tail.contains("{") or tail.contains("Thornby") != (lvl > 0):
				out.append([why, lvl, tail])
			var sb := {"id": "trade:shut:1:stone", "topic": "trade_shut", "level": 2, "name": "stone from Ashford", "pos": Vector3(200, 0, 0), "because": tail}
			for k in 40:
				var r := mill.compose(5, {"kind": "innkeeper", "id": "t%d" % k, "pos": Vector3.ZERO}, [sb], {}, 1, 0)
				if r.is_empty():
					continue
				if k == 0 and not everywhere and (names["because"] as Dictionary).has("plague"):
					print("  %s: %s" % [why, r["line"]])
				var said := String(r["text"]) + (tail if everywhere and String(r["claim_topic"]) != "trade_shut" else "")
				if said.ends_with(tail) != (String(r["claim_topic"]) == "trade_shut"):
					out.append([why, lvl, said])
	var theirs := ValleyRumours.trade_because(names, {"pair": pr, "why": "siege", "place": "Thornby", "level": 0})
	if not theirs.contains("Thornby"):
		out.append(["the buyer's trouble", theirs])
	if ValleyRumours.trade_because(names, {"pair": pr, "why": "", "place": "", "level": 2}) != "":
		out.append("a reason for a price")
	return out


func _words(broken: Array) -> void:
	var doc := TradeRuns.doc()
	var pr := {"i": 0, "good": "stone", "ware": "cut stone", "from_name": "A", "to_name": "B"}
	for why: String in (doc["stops"]["maker"] as Array) + (doc["stops"]["buyer"] as Array) + ["flood"]:
		var t := RoadLife.trade_line({"pair": pr, "why": why, "place": "A", "level": 0})
		if t.length() < 20 or t.contains("{"):
			broken.append([why, t])
	for lvl in [1, 2, 3]:
		var t2 := RoadLife.trade_line({"pair": pr, "why": "", "place": "", "level": lvl})
		if t2.length() < 20 or t2.contains("{"):
			broken.append([lvl, t2])
	var known := ["name", "ware", "Ware", "load", "Load", "from", "to", "place"]
	var re := RegEx.create_from_string("\\{(\\w+)\\}")
	for how: String in doc["body"]:
		for line: String in doc["body"][how]:
			for m: RegExMatch in re.search_all(line):
				if not m.get_string(1) in known:
					broken.append(line)
