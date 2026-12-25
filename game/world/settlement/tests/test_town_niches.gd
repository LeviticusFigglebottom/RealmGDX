extends SceneTree
## Cloud W: TownNiches, what each place of a country lives by (docs/cloud/w/NICHES.md; the owner's order, docs/cloud/TOWNS_PLAN.md 2).
##   TN1  the data holds: trades, goods, special goods, sites, reasons, sizes and words are all known elsewhere, no id twice
##   TN2  each niche is some place's own: a place made for it gets it
##   TN3  forty made-up countries on every kind of land: no two places alike where the land gives one of them something else worth the name
##   TN4  the same places in another order, and asked twice, get the same; and the answer is the one written down here (every machine's)
##   TN5  nobody sends for what he makes, and whoever is named as having a thing does have it
##   TN6  a real country (New Journey's seeds 1 and 2): begun today its niches give the trades; one of an older number keeps every trade,
##        house and door it had, and its niche is one of that trade
##   TNp1 planted "alike" (each takes its own best): TN3 sees twins.  TNp2 planted "flat" (no ground read): the fishers leave the water
##   godot --headless --path game --script res://world/settlement/tests/test_town_niches.gd [-- pure=1]

const Table := preload("res://world/settlement/tools/niche_table.gd")
const D := preload("res://world/region/region_design.gd")
const KNOWN := "a1f5e0a7f1b3572a"      # the answer of TN4, every machine's; a change of niches.json or of a biome's economy changes it on purpose

var _n := 0
var _fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_data()
	_each()
	var twins := _countries()
	_ok("TN3", twins.is_empty(), "no two places alike where the land allows another, in forty countries", str(twins.slice(0, 4)))
	TownNiches.planted = "alike"
	var seen := _countries()
	TownNiches.planted = ""
	_ok("TNp1", seen.size() > 20, "planted: each takes its own best, and twins are seen", "%d" % seen.size())
	_same()
	_lacks()
	var wet := _place("a", "lakeland", "village", {"river": 1.0, "flat": 0.6})
	var on := String(TownNiches.plan([wet], 5)[0]["id"])
	TownNiches.planted = "flat"
	var off := String(TownNiches.plan([wet], 5)[0]["id"])
	TownNiches.planted = ""
	_ok("TNp2", on == "fishing" and off != on, "planted: with no ground read the place at the lake is no fishers' any more", "%s, %s" % [on, off])
	if not OS.get_cmdline_user_args().has("pure=1"):
		_real()
	print("TOWN NICHES: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


static func _place(key: String, biome: String, tier: String, ground := {}, more := {}) -> Dictionary:
	return {"key": key, "name": key, "biome": biome, "tier": tier, "pos": Vector2(float(key.unicode_at(0)) * 100.0, 0.0), "ground": ground, "sites": {}, "reason": 0, "kind": "", "trade": ""}.merged(more, true)


func _data() -> void:
	var wrong: Array = []
	var trades: Array = (SettlementPlanner.rules()["trades"] as Array).map(func(t: Dictionary) -> String: return t["id"])
	var known_goods: Array = ValleySurfaces.BASE_PRICES.keys().map(func(g: StringName) -> String: return String(g))
	for t: Dictionary in SettlementPlanner.rules()["trades"]:
		known_goods.append_array(t["goods"])
	var specials := {}
	for b: String in _biomes():
		var e: Variant = (SettlementPlanner.biome_settlement(b).get("economy", {}) as Dictionary).get("extended")
		if e is Dictionary:
			specials.merge(e)
	var pois: Array = ((DataRoot.load_json(DataRoot.biomes_dir().path_join("_pois.json")) as Dictionary)["pois"] as Array).map(func(p: Dictionary) -> String: return p["id"])
	var sizes: Array = SettlementTown.TIER_BY_INDEX.duplicate()
	sizes.append_array(["farmstead", "metropolis", "capital"])
	var ids := {}
	var fits := ["first", "river", "hills", "flat", "woods", "roads", "bridge", "border", "by_site"]
	for n: Dictionary in TownNiches.doc()["niches"]:
		if ids.has(n["id"]) or not n["trade"] in trades or String(n["label"]) == "" or String(n["text"]) == "" or (n["wares"] as Array).is_empty():
			wrong.append(n["id"])
		ids[n["id"]] = true
		for g: String in (n["goods"] as Array) + (n["lacks"] as Dictionary).keys() + (n["yield"] as Dictionary).keys():
			if not g in known_goods:
				wrong.append([n["id"], g])
		for e2: String in (n.get("ext", {}) as Dictionary).keys() + (n["needs"] as Dictionary).get("ext", []):
			if not specials.has(e2):
				wrong.append([n["id"], e2])
		for s: String in n.get("sites", []):
			if not s.begins_with("#") and not s in pois:
				wrong.append([n["id"], s])
		for t2: String in n.get("tier", {}):
			if not t2 in sizes:
				wrong.append([n["id"], t2])
		for f: String in n["fit"]:
			if not f in fits or not (TownNiches.doc()["why"] as Dictionary).has(f):
				wrong.append([n["id"], f])
		for r: String in (n.get("reason", {}) as Dictionary).keys() + (n["needs"] as Dictionary).get("reason", []):
			if not r in (TownNiches.doc()["reasons"] as Array):
				wrong.append([n["id"], r])
	var used: Array = (TownNiches.doc()["niches"] as Array).map(func(n2: Dictionary) -> String: return n2["trade"])
	for t3: String in trades:
		if not t3 in used:
			wrong.append("no niche for the trade " + t3)
	_ok("TN1", wrong.is_empty() and ids.size() >= 12, "the %d niches name nothing unknown" % ids.size(), str(wrong))


static func _biomes() -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(DataRoot.biomes_dir()):
		if f.ends_with(".json") and not f.begins_with("_"):
			out.append(f.get_basename())
	out.sort()
	return out


func _each() -> void:
	var made := {
		"farms": _place("a", "temperate_meadow", "village", {"flat": 1.0}, {"reason": 1}),
		"mill": _place("a", "temperate_meadow", "village", {"river": 0.9, "hills": 0.8, "flat": 0.2}, {"reason": 1}),
		"orchard": _place("a", "blossom_vale", "village", {"flat": 0.8}),
		"fishing": _place("a", "lakeland", "village", {"river": 1.0, "flat": 0.6}, {"reason": 6}),
		"salt": _place("a", "salt_marsh", "village", {"flat": 1.0}, {"sites": {"salt_pans": 200}}),
		"wood": _place("a", "mixed_forest", "village", {"woods": 1.0}, {"reason": 3}),
		"trappers": _place("a", "tundra", "hamlet", {"woods": 0.2}, {"sites": {"mammoth_graveyard": 200}}),
		"quarry": _place("a", "karst", "village", {"hills": 1.0}, {"reason": 4}),
		"mine": _place("a", "alpine", "village", {"hills": 1.2}, {"reason": 5, "sites": {"abandoned_mine": 200}}),
		"forges": _place("a", "pine_upland", "town", {"river": 0.9, "woods": 0.4, "roads": 0.5}),
		"sheep": _place("a", "chalk_downs", "village", {"flat": 0.8}, {"reason": 2}),
		"herds": _place("a", "savanna", "village", {"flat": 1.0}, {"reason": 2}),
		"market": _place("a", "temperate_meadow", "town", {"roads": 1.0, "flat": 0.6}, {"reason": 7}),
		"crossing": _place("a", "mixed_forest", "hamlet", {"bridge": 1.0, "roads": 0.8}),
		"pilgrims": _place("a", "necropolis_plain", "village", {"flat": 0.4}, {"sites": {"wayshrine": 150}, "kind": "monastery_town"}),
		"garrison": _place("a", "highland_moor", "village", {"border": 1.0, "hills": 0.8}, {"kind": "fortress_town"}),
	}
	var wrong: Array = []
	for id: String in made:
		var got: Dictionary = TownNiches.plan([made[id]], 7)[0]
		if String(got["id"]) != id or int(got["sure"]) < 50 or (got["why"] as Array).is_empty() or (TownNiches.reasons(got) as Array).has(""):
			wrong.append([id, got["id"], got["sure"], TownNiches.reasons(got)])
	var missing: Array = (TownNiches.doc()["niches"] as Array).filter(func(n: Dictionary) -> bool: return not made.has(n["id"]))
	_ok("TN2", wrong.is_empty() and missing.is_empty(), "each niche has a place that is made for it", str(wrong))


## Made-up countries: five to eight places each, on lands and grounds drawn by the number.
static func _made(c: int) -> Array:
	var lands := _biomes()
	var out: Array = []
	for i in 5 + c % 4:
		var u := func(k: int) -> float: return roundf(RealmRng.draw_f01(c, i, RealmRng.STREAM_QST_TWIST, k) * 64.0) / 64.0
		var g := {"river": u.call(1), "hills": u.call(2), "woods": u.call(3), "roads": u.call(4), "bridge": u.call(5) if u.call(6) > 0.7 else 0.0}
		g["flat"] = 1.0 - float(g["hills"])
		g["first"] = 1.0 if i == 0 else 0.0
		out.append(_place(String.chr(97 + i), lands[(c * 7 + (i / 3) * 5) % lands.size()], SettlementTown.TIER_BY_INDEX[int(u.call(7) * 2.99)], g,
			{"reason": 1 + int(u.call(8) * 6.99), "pos": Vector2(float(u.call(9)), float(u.call(10))) * 4000.0, "sites": {"wayshrine": int(float(u.call(11)) * 4000.0), "abandoned_mine": int(float(u.call(12)) * 4000.0)}}))
	return out


## Pairs of one niche where one of the two had another the country did not yet have, worth `least` of its best.
func _countries() -> Array:
	var twins: Array = []
	for c in 40:
		var ps := _made(c)
		var got := TownNiches.plan(ps, c)
		var all: Array = TownNiches.doc()["niches"]
		var have: Array = got.map(func(n: Dictionary) -> String: return n["id"])
		for i in got.size():
			if have.count(have[i]) < 2:
				continue
			var row := TownNiches.scores(ps[i], c)
			var top := 0
			for r: Dictionary in row:
				top = maxi(top, int(r["score"]))
			var mine := top
			for k in all.size():
				if String(all[k]["id"]) == have[i]:
					mine = int(row[k]["score"])
			var free := range(all.size()).filter(func(k2: int) -> bool: return not String(all[k2]["id"]) in have and int(row[k2]["score"]) * 100 >= top * int(TownNiches.rule("least", 40)))
			if not free.is_empty() and mine < top or not free.is_empty() and bool(got[i].get("again", TownNiches.planted == "alike")):
				twins.append([c, ps[i]["key"], have[i], all[free[0]]["id"]])
	return twins


func _same() -> void:
	var differ: Array = []
	var text := ""
	for c in 40:
		var ps := _made(c)
		var a := TownNiches.plan(ps, c)
		var back := ps.duplicate()
		back.reverse()
		var b := TownNiches.plan(back, c)
		b.reverse()
		if var_to_str(a) != var_to_str(b) or var_to_str(a) != var_to_str(TownNiches.plan(ps, c)):
			differ.append(c)
		text += var_to_str(a.map(func(n: Dictionary) -> Array: return [n["id"], n["sure"], n["also"], n["goods"], n["lacks"]]))
	var sum := text.sha256_text().left(16)
	_ok("TN4", differ.is_empty() and sum == KNOWN, "the same places get the same, in any order and on every machine", "%s; %s" % [sum, str(differ)])


func _lacks() -> void:
	var wrong: Array = []
	var from_near := 0
	for c in 40:
		var ps := _made(c)
		var got := TownNiches.plan(ps, c)
		for i in got.size():
			if (got[i]["lacks"] as Array).is_empty():
				wrong.append([c, i, "lacks nothing"])
			for l: Dictionary in got[i]["lacks"]:
				if l["good"] in (got[i]["goods"] as Array):
					wrong.append([c, i, l["good"]])
				if l["from"] == "":
					continue
				from_near += 1
				for j in ps.size():
					if String(ps[j]["key"]) == String(l["from"]) and (j == i or not l["good"] in (got[j]["goods"] as Array)):
						wrong.append([c, i, l])
	_ok("TN5", wrong.is_empty() and from_near > 200, "each sends for what it has not, and to one who has it", "%d errands to a neighbour; %s" % [from_near, str(wrong.slice(0, 4))])


func _real() -> void:
	var wrong: Array = []
	var said: Array = []
	for sd in range(1, 3):
		for r: Array in Table.country(sd, "old_empire", TownNiches.FROM):
			said.append(r[1]["id"])
			if String(r[2]["niche"]) != String(r[1]["id"]) or (r[2]["lacks"] as Array).any(func(l: Dictionary) -> bool: return (int(l["from"]) != 0) != (l["at"] != "")):
				wrong.append([sd, r[0]["name"], "told"])
			if String(r[1]["trade"]) != String(r[2]["trade"]) or (r[2]["trade_rec"] as Dictionary)["goods"] != r[1]["goods"]:
				wrong.append([sd, r[0]["name"], "today"])
		for r2: Array in Table.country(sd, "old_empire", RegionSwitch.MOUTHS):
			if String(r2[1]["trade"]) != String(r2[2]["trade"]) or r2[2]["trade_rec"] != _trade(String(r2[2]["trade"])):
				wrong.append([sd, r2[0]["name"], "older"])
	_ok("TN6", wrong.is_empty() and said.size() >= 6, "a country begun today is built by its niches, an older one keeps its trades", "%s; %s" % [str(said), str(wrong)])


static func _trade(id: String) -> Dictionary:
	for t: Dictionary in SettlementPlanner.rules()["trades"]:
		if String(t["id"]) == id:
			return t
	return {}
