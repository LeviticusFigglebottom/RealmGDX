extends SceneTree
## Cloud Y part 3: data/surfacing/wild_places.json gives every one of the 88 POI types in data/biomes/_pois.json a
## reason to go, and the pure planner/card logic (WildPlaces) reads it. Headless, no world.
##   WD1  all 88 registry ids resolve (entry, template, prompt, title, a line of its own)
##   WD2  planted fault: one id removed from the data is caught and named
##   WD3  planted fault: two places sharing a line are caught
##   WD4  every template choice, boon and item a place names exists; non-nest places have 3-5 choices
##   WD5  a shrine's offering: the boon, the cost, tended for days; once a day; a purse too light is refused
##   WD6  a battlefield's looters: searching is refused while they are there, driving them off clears it
##   WD7  the planner: bounded, spaced, outside the town, deterministic; a Chronicle battle near the valley appears
##   WD8  planted fault: a planner without the spacing rule would crowd places (the spacing check fails)
##   WD9  every place has, at every hour, a free act with a consequence (QA audit 1 #10)
##   WD10 planted fault: a shrine whose prayer only talks is caught
##   WD14 running past a place is told from standing at it, a hitch included
##   WD12 no act of any place reads "the a ..." or keeps a brace; planted: the old "stow the {item_name}"
##   WD13 a Chronicle line is told as a sentence (ValleyPlaces.told)
##   WD21 each kind with a card has a deed that finds a thing of its own, once: named, worth something, in no other kind; a second time and
##        after a save it is not there again; planted: a kind without one, and a thing two kinds share, are told
##   WD11 a prayer points you on (reveal); a boon's result says what it does
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_places_data.gd

const MOUTHS: Array[String] = ["crypt", "barrow", "ossuary", "necromancer_tower", "sacrificial_altar", "blight_heart"]      # mouths of dungeons: never a place with a card

var checks := 0
var fails := 0


class FlatTerrain extends WildPlaces.Terrain:
	## A gentle valley with one road along z = 40 and a river along x = -120.
	func height(x: float, z: float) -> float:
		return 2.0 + 0.01 * x + 0.004 * z
	func road_edge(_x: float, z: float) -> float:
		return absf(z - 40.0) - 3.0
	func river_edge(x: float, _z: float) -> float:
		return absf(x + 120.0) - 8.0
	func forest(x: float, _z: float) -> float:
		return 0.7 if x > 80.0 else 0.1
	func rock(_x: float, z: float) -> float:
		return 0.5 if z < -120.0 else 0.0
	func district(x: float, z: float) -> String:
		if x > 62.0 and z > 88.0:
			return "Deepwood Glade & Standing Stones"
		if z < -95.0:
			return "Northern Pine Uplands & Quarry"
		return "Belorgard Valley"
	func landmark(name: String) -> Vector3:
		return {"wayside_shrine": Vector3(88.0, 0.0, 34.0), "standing_stones": Vector3(136.0, 0.0, 152.0),
			"watchtower_crag": Vector3(-42.0, 0.0, 172.0)}.get(name, Vector3.INF)


func _initialize() -> void:
	_run()
	print("WILD PLACES DATA: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var wp := WildPlaces.new()
	var ids := WildPlaces.registry_ids()
	var errs := WildPlaces.check(wp.data, ids)
	_gate("WD1", ids.size() == 88 and errs.is_empty() and wp.places.size() == 88, "all 88 POI types resolve",
		"ids=%d places=%d errs=%s" % [ids.size(), wp.places.size(), str(errs.slice(0, 3))])

	var broken: Dictionary = wp.data.duplicate(true)
	(broken["places"] as Dictionary).erase("hot_spring")
	var e2 := WildPlaces.check(broken, ids)
	_gate("WD2", e2.size() == 1 and String(e2[0]).begins_with("hot_spring"), "planted fault: a missing POI is caught and named", str(e2))

	var dup: Dictionary = wp.data.duplicate(true)
	(dup["places"]["tor"] as Dictionary)["line"] = String(dup["places"]["wayshrine"]["line"])
	var e3 := WildPlaces.check(dup, ids)
	_gate("WD3", e3.size() == 1 and String(e3[0]).contains("same line"), "planted fault: a shared line is caught", str(e3))

	var bad: Array[String] = []
	for poi: String in ids:
		var e: Dictionary = wp.places[poi]
		for k: String in ["boon"]:
			if e.has(k) and not (wp.data["boons"] as Dictionary).has(String(e[k])):
				bad.append("%s boon %s" % [poi, String(e[k])])
		if e.has("item") and not (wp.data["items"] as Dictionary).has(String(e["item"])):
			bad.append("%s item %s" % [poi, String(e["item"])])
		if String(e["template"]) == WildPlaces.KIND_NEST:
			continue
		var cs := wp.choices_of(poi, ["day"] as Array[String])
		if cs.size() < 3 or cs.size() > 5:
			bad.append("%s has %d choices" % [poi, cs.size()])
		for c: Dictionary in cs:
			if String(c["text"]).contains("{") or String(c.get("hint", "")).contains("{"):
				bad.append("%s/%s unfilled words: %s" % [poi, String(c["id"]), String(c["text"])])
			var eff: Dictionary = c.get("effect", {})
			if eff.has("boon") and String(eff["boon"]) != "" and not (wp.data["boons"] as Dictionary).has(String(eff["boon"])):
				bad.append("%s/%s boon %s" % [poi, String(c["id"]), String(eff["boon"])])
	_gate("WD4", bad.is_empty(), "every choice, boon and item named exists; 3-5 choices a place", str(bad.slice(0, 4)))

	var ctx := {"day": 10, "hour": 9.0, "money": 10, "st": {}, "slot_st": {"used": {}}, "facts": {"prosperity": 0.2}}
	var r := wp.resolve("wayshrine", "offer", ctx)
	var ok5 := bool(r.ok) and int(r.cost_cp) == 2 and String(r.boon) == "wayfarers_grace" and int((r["set"] as Dictionary).get("tended_until", 0)) == 15 \
		and String(r.text).contains("Your shoulders loosen") and String(r.rumour) == "tended"
	ctx["slot_st"] = {"used": {String(r.used_key): 10}}
	var again := wp.resolve("wayshrine", "offer", ctx)
	ctx["slot_st"] = {"used": {}}
	ctx["money"] = 1
	var broke := wp.resolve("wayshrine", "offer", ctx)
	var neglected := wp.states_of("wayshrine", {}, 10, 9.0, {"prosperity": 0.2})
	var tended := wp.states_of("wayshrine", {"tended_until": 15}, 10, 9.0, {"prosperity": 0.2})
	_gate("WD5", ok5 and String(again.refused) == "today" and String(broke.refused) == "broke" and "neglected" in neglected and "tended" in tended,
		"a shrine's offering blesses and tends it; once a day; the purse must cover it", "%s / %s / %s" % [String(r.text), String(again.refused), String(broke.refused)])

	var bctx := {"day": 20, "hour": 14.0, "money": 0, "st": {}, "slot_st": {"used": {}}, "facts": {"battle_years_ago": 2}}
	var s1 := wp.resolve("battlefield", "search", bctx)
	var d1 := wp.resolve("battlefield", "drive", bctx)
	var st6: Dictionary = {"cleared_until": int((d1["set"] as Dictionary).get("cleared_until", -1))}
	bctx["st"] = st6
	var s2 := wp.resolve("battlefield", "search", bctx)
	var back := wp.states_of("battlefield", st6, 20 + int(wp.rules["looters_return_days"]), 14.0, {"battle_years_ago": 2})
	_gate("WD6", String(s1.refused) == "state" and bool(d1.ok) and bool(s2.ok) and String(s2.item) == "old_weapon" and "fresh" in back,
		"looters block the search until driven off, and come back after days", "%s | %s | %s" % [String(s1.text), String(d1.text), str(back)])

	var t := FlatTerrain.new()
	var rows := [{"id": 77, "kind": "battlefield", "poi": "battlefield", "near": 5, "near_m": 900.0, "x": 1000, "z": 4000, "year": 98}]
	var a := wp.plan(11, t, rows, 5, Vector2(1000, 1000))
	var b := wp.plan(11, t, rows, 5, Vector2(1000, 1000))
	var spaced := _spacing_ok(wp, a)
	var outside := true
	var has_battle := false
	for p: Dictionary in a:
		var at: Vector3 = p["pos"]
		if not bool(p.anchor) and Vector2(at.x, at.z).length() < float(wp.valley["town_clear_m"]):
			outside = false
		if String(p.id) == "wp:battlefield:s77":
			has_battle = at.z > 0.0     # on the bearing the Chronicle gives (south of the town in valley z)
	_gate("WD7", a.size() >= 6 and a.size() <= int(wp.valley["max_places"]) and spaced and outside and has_battle and str(a) == str(b),
		"the planner: bounded, spaced, outside town, deterministic, a recorded battle appears", "n=%d spaced=%s outside=%s battle=%s" % [a.size(), spaced, outside, has_battle])

	var crowd := a.duplicate(true)
	if crowd.size() >= 2:
		(crowd[1] as Dictionary)["pos"] = (crowd[0] as Dictionary)["pos"] + Vector3(4.0, 0.0, 0.0)
	_gate("WD8", not _spacing_ok(wp, crowd), "planted fault: two places 4 m apart fail the spacing check")

	# QA audit 1 #10: every place has a free act with a consequence at every hour; lore alone is not one.
	var gaps := wp.consequence_gaps(ids)
	_gate("WD9", gaps.is_empty(), "every place, at night, dawn, noon and dusk, has a free act that changes something", str(gaps.slice(0, 6)))
	var mute: Dictionary = wp.data.duplicate(true)
	for c_v: Variant in (mute["templates"]["shrine"] as Dictionary)["choices"]:
		((c_v as Dictionary).get("effect", {}) as Dictionary).erase("reveal")       # a prayer that only talks
	var gaps2 := WildPlaces.new(mute).consequence_gaps(ids)
	_gate("WD10", gaps2.has("wayshrine@2") and gaps2.has("wayshrine@12") and gaps.size() + 12 == gaps2.size(),
		"planted fault: a shrine whose prayer only talks is caught", str(gaps2.slice(0, 4)))
	var r9 := wp.resolve("wayshrine", "pray", {"day": 10, "hour": 9.0, "money": 0, "st": {}, "slot_st": {"used": {}}, "facts": {"prosperity": 0.5}})
	var r10 := wp.resolve("ruined_tower", "view", {"day": 10, "hour": 9.0, "money": 0, "st": {}, "slot_st": {"used": {}}, "facts": {"prosperity": 0.5}})
	_gate("WD11", bool(r9.ok) and bool(r9.get("reveal", false)) and bool(r10.ok) and String(r10.boon) == "far_sight" and String(r10.text).contains("Far sight:"),
		"a prayer points you on (reveal); a boon says what it does", "%s | %s" % [str(r9.get("reveal")), String(r10.text)])


	# WD14: running past is told from standing, and a hitch does not keep the words away once he stands
	var run := 0.0
	for _i in 30:
		run = ValleyPlaces.eased_speed(run, 5.0 / 60.0, 1.0 / 60.0)
	var hitch := ValleyPlaces.eased_speed(run, 3.0, 0.02)          # 3 m in a short frame
	var loose := lerpf(run, 3.0 / 0.02, 0.2)                       # planted fault: the same without the bound
	for _i in 6:
		hitch = ValleyPlaces.eased_speed(hitch, 0.0, 1.0 / 60.0)
		loose = lerpf(loose, 0.0, 1.0 / 6.0)
	_gate("WD14", run > ValleyPlaces.RUN_MPS and hitch < ValleyPlaces.RUN_MPS and loose > ValleyPlaces.RUN_MPS,
		"running is known; a tenth of a second after he stops the words are back, even after a hitch (planted: unbounded they are not)", "run %.1f, stopped %.1f, unbounded %.1f" % [run, hitch, loose])
	var slips := _slips(wp, ids)
	var old: Dictionary = wp.data.duplicate(true)
	for c_v: Variant in (old["templates"]["work"] as Dictionary)["choices"]:
		if String((c_v as Dictionary)["id"]) == "buy":
			(c_v as Dictionary)["result"] = "You pay and stow the {item_name}."
	var slips2 := _slips(WildPlaces.new(old), ids)
	_gate("WD12", slips.is_empty() and slips2.size() > 0, "every act of every place reads as a sentence; planted: 'stow the a sack' is caught", "%s / %d planted" % [str(slips.slice(0, 3)), slips2.size()])
	var t1 := ValleyPlaces.told("SITUATION threat opens in Pellaemund")
	var t2 := ValleyPlaces.told("ARMY      the Empire of Caeliabrook raises a host of 174 at Pellaemund")
	_gate("WD13", t1 == "A threat troubles Pellaemund." and t2 == "The Empire of Caeliabrook raises a host of 174 at Pellaemund.", "a Chronicle line is told as a sentence", "%s | %s" % [t1, t2])
	# WD16: news is told once, and by where one asks: near before far, new before old, no two places the same; planted: with nothing
	# remembered and no towns known one place tells the same thing again and again.
	var towns := [{"sid": 1, "pos": Vector2.ZERO, "name": "Belorgard"}, {"sid": 2, "pos": Vector2(2000, 0), "name": "Selomar"}]
	var evs: Array = []
	for i in 6:
		evs.append({"id": i, "tick": 100000 - i * 1440, "place": 1 + i % 2, "text": "Host %d is raised at %s" % [i, ["Belorgard", "Selomar"][i % 2]], "importance": 0.3})
	evs.append({"id": 9, "tick": 100000, "place": 77, "text": "A far city burns", "importance": 0.3})
	var used := {"wayshrine|offer": 3}
	var by_home := ValleyPlaces.news_at(evs, towns, Vector2(100, 0), "a", {}, 10, 100000)
	var by_town := ValleyPlaces.news_at(evs, towns, Vector2(1700, 0), "a", {}, 10, 100000)
	var heard := {}
	var none := {}
	for i in 8:
		var got := ValleyPlaces.news_at(evs, towns, Vector2(100, 0), "p%d" % i, used, 10, 100000)
		heard[String(got.get("line", ""))] = true
		none[String(ValleyPlaces.news_at(evs, towns, Vector2(100, 0), "p0", {}, 10, 100000)["line"])] = true
		if not got.is_empty():
			ValleyPlaces.hear(used, String(got["line"]), 10)
	var later := ValleyPlaces.news_at(evs, towns, Vector2(100, 0), "p0", used, 10 + ValleyPlaces.NEWS_DAYS, 100000)
	_gate("WD16", heard.size() == 8 and heard.has("") and none.size() == 1 and not later.is_empty() and used.has("wayshrine|offer") and String(by_home["town"]) == "Belorgard" and bool(by_home["near"])
		and String(by_town["town"]) == "Selomar" and int(by_town["dir"]) == 2, "nobody tells him the same news twice in a week, and each place tells its own town's first", "%s | %s | %s" % [by_home, by_town, heard.keys()])
	var vp := ValleyPlaces.new()
	var near_w := vp.news_words(by_town)
	var far_w := vp.news_words({"line": "A far city burns.", "near": false, "days": 0, "m": 6000.0, "dir": 0, "town": ""})
	_gate("WD18", near_w.count("Selomar") == 1 and near_w.contains("east of here") and near_w.contains("day") and far_w.contains("far off") and not (near_w + far_w).contains("{"), "near by they know when and where, from far off it comes thin", "%s | %s" % [near_w, far_w])
	# WD17: a blessing does one of the things it can do, and no one thing is most of them
	var kinds := {}
	for bn: String in wp.data["boons"]:
		var does := String((wp.data["boons"][bn] as Dictionary)["does"])
		kinds[does] = int(kinds.get(does, 0)) + 1
	_gate("WD17", kinds.size() == 14 and int(kinds["luck"]) == 1 and kinds.values().max() * 3 <= (wp.data["boons"] as Dictionary).size() and kinds.keys().all(func(k: String) -> bool: return String((wp.data["words"]["does"] as Dictionary).get(k, "")) != ""),
		"fourteen things a blessing can do, each said in words, none more than a third of them", str(kinds))
	# WD19: whoever takes his money on the road says how much, on the button or after it (PR's blind playing: 11 and 14 coppers gone)
	var enc: Dictionary = DataRoot.load_json("surfacing/wild_encounters.json")
	var takes := [0]
	var silent := func(c: Dictionary, amounts: Dictionary) -> Array:
		var out: Array = []
		for part: String in ["", "win", "lose"]:
			var e: Dictionary = c if part == "" else c.get(part, {})
			var sum := str(e.get("money", ""))
			if sum.begins_with("-"):
				takes[0] += 1
				var named := "{%s}" % sum.trim_prefix("-")
				var one: Dictionary = amounts.get(sum.trim_prefix("-"), {})
				if int(one.get("max", 0)) == 1 and String(c["label"]).contains(" a coin"):      # one coin, and the button says so
					continue
				if not String(e.get("outcome", "")).contains(named) and (part != "" or not String(c["label"]).contains(named)):
					out.append("%s %s: %s" % [c["id"], part, e.get("outcome", "")])
		return out
	var unsaid: Array = []
	for k: String in enc["kinds"]:
		for c: Dictionary in enc["kinds"][k].get("choices", []):
			unsaid.append_array(silent.call(c, enc["kinds"][k].get("amounts", {})))
	var fault: Array = silent.call({"id": "talk", "label": "Talk your way past", "lose": {"money": "-toll", "outcome": "They take the toll anyway."}}, {"toll": {"min": 6, "max": 60}})
	_gate("WD19", unsaid.is_empty() and int(takes[0]) >= 9 and fault.size() == 1, "whoever takes his money on the road names the sum (planted: a line that does not)", "%d takings, silent %s" % [takes[0], unsaid])
	# WD20: the wood's pack rests by day in a calm world, and in no other
	var rests := [[12.0, 1, 4, 10, "summer", true], [7.0, 0, 4, 10, "autumn", true], [21.0, 1, 4, 10, "summer", false], [4.0, 1, 4, 10, "summer", false],
		[12.0, 2, 4, 10, "summer", false], [12.0, 1, 12, 10, "summer", false], [12.0, 1, 4, 10, "winter", false]]
	var wrong20 := rests.filter(func(q: Array) -> bool: return ValleyPlaces.pack_rests(q[0], q[1], q[2], q[3], q[4]) != q[5])
	_gate("WD20", wrong20.is_empty(), "wolves lie low by day where the land is not wild, the den not strong, and it is not winter", str(wrong20))
	# WD15: what an act brings is told in the place's own words, never another's (QA audit 8: rope in the manor, sand on the moor).
	var shared := _shared_words(wp)
	var plant := WildPlaces.new(wp.data.duplicate(true))
	(plant.places["haunted_manor"] as Dictionary).erase("says")
	var shared2 := _shared_words(plant)
	_gate("WD15", shared.is_empty() and not shared2.is_empty(), "ruins, graves, haunts and working places answer an act in words of their own; planted: a manor without them is told", "%s / %s" % [str(shared.slice(0, 4)), str(shared2.slice(0, 2))])

	# WD21: one thing to find that belongs to the place (docs/cloud/y/WORTH.md, "One of each").
	var lost := _finds_wrong(wp)
	var bare := WildPlaces.new(wp.data.duplicate(true))
	(bare.places["windmill"] as Dictionary).erase("more")
	(((bare.places["tor"] as Dictionary)["more"] as Array)[0]["effect"]["first"] as Dictionary)["item"] = "root_offering"
	var lost2 := _finds_wrong(bare)
	_gate("WD21", lost.is_empty() and lost2.size() == 2, "each kind has one thing to find that is its own, once; planted: a bare mill and a shared thing are told", "%s / %s" % [str(lost.slice(0, 5)), str(lost2)])


## Every act's result text of every place that reads "the a ..." or keeps a brace: ["poi/choice: text"].
func _slips(wp: WildPlaces, ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("(?i)\\b(the|a|an) (a|an|the)\\b|[{}]")
	for poi: String in ids:
		if String((wp.places[poi] as Dictionary)["template"]) == WildPlaces.KIND_NEST:
			continue
		for h: float in WildPlaces.CHECK_HOURS:
			for c: Dictionary in wp.choices_of(poi, ["day"] as Array[String]):
				var r := wp.resolve(poi, String(c["id"]), {"day": 10, "hour": h, "money": 99, "st": {}, "slot_st": {"used": {}}, "facts": {"prosperity": 0.5}})
				if re.search(String(r.get("text", "")) + " " + String(c["text"])) != null:
					out.append("%s/%s: %s" % [poi, String(c["id"]), String(r.get("text", ""))])
	return out


func _spacing_ok(wp: WildPlaces, ps: Array) -> bool:
	for i in ps.size():
		for j in range(i + 1, ps.size()):
			var a: Dictionary = ps[i]
			var b: Dictionary = ps[j]
			var need := minf(wp.spacing_m(String(a.poi)), wp.spacing_m(String(b.poi))) * 0.5
			if Vector2((a.pos as Vector3).x, (a.pos as Vector3).z).distance_to(Vector2((b.pos as Vector3).x, (b.pos as Vector3).z)) < need:
				return false
	return true


## Acts whose words two places share, or that speak their template's.
static func _shared_words(w: WildPlaces) -> Array[String]:
	var out: Array[String] = []
	var seen := {}
	for poi: String in w.places:
		var tpl := String((w.places[poi] as Dictionary).get("template", ""))
		if poi.contains(":") or not {"ruin": 1, "grave": 1, "haunt": 1, "work": 1}.has(tpl):
			continue
		for c: Dictionary in w.choices_of(poi, ["night"] as Array[String]):
			var id := String(c["id"])
			if id not in ["search", "rob", "respects", "take", "lay", "listen", "help"]:
				continue
			var line := String(c.get("refused_hours" if id == "listen" else "result", ""))
			if line == "" or seen.has(id + line):
				out.append("%s and %s: %s" % [poi, seen.get(id + line, "nobody"), id])
			seen[id + line] = poi
			for t: Dictionary in (w.templates[tpl] as Dictionary)["choices"]:
				if String(t["id"]) == id and String(t.get("refused_hours" if id == "listen" else "result", "")) == line:
					out.append("%s speaks its template's %s" % [poi, id])
	return out


## What is wrong with the one thing each kind with a card has to find: ["kind: why"].
static func _finds_wrong(w: WildPlaces) -> Array[String]:
	var out: Array[String] = []
	var goods: Dictionary = (WildPlaces.load_json("monsters/loot.json") as Dictionary)["items"]
	var names: Dictionary = (WildPlaces.load_json("themes/fantasy/monsters/items.json") as Dictionary)["items"]
	var whose := {}
	for poi: String in w.places:
		var t := String((w.places[poi] as Dictionary)["template"])
		if poi.contains(":") or t == WildPlaces.KIND_NEST or t == "entrance" or poi in MOUTHS:
			continue
		var n := 0
		for c: Dictionary in w.choices_of(poi, ["day"] as Array[String]):
			var first: Dictionary = (c.get("effect", {}) as Dictionary).get("first", {})
			if first.is_empty():
				continue
			n += 1
			var item := String(first["item"])
			if whose.has(item):
				out.append("%s: its %s lies at %s too" % [poi, item, whose[item]])
			whose[item] = poi
			if not (w.data["items"] as Dictionary).has(item) or float((goods.get(item, {}) as Dictionary).get("value", 0.0)) <= 0.0 or String((names.get(item, {}) as Dictionary).get("name", "")) == "":
				out.append("%s: %s has no name or no worth" % [poi, item])
			var hour := 1.0 if String((c["effect"] as Dictionary).get("hours", "")) == "night" else 12.0
			var st := {}
			var ctx := {"day": 10, "hour": hour, "money": 99, "st": st, "slot_st": {"used": {}}, "facts": {"prosperity": 0.5}}
			var a := w.resolve(poi, String(c["id"]), ctx)
			st.merge(a.get("set", {}) as Dictionary, true)
			ctx["day"] = 60
			var b := w.resolve(poi, String(c["id"]), ctx)
			ctx["st"] = JSON.parse_string(JSON.stringify(st))
			var after_load := w.resolve(poi, String(c["id"]), ctx)
			if not bool(a.get("ok", false)) or String(a.get("find", "")) != item or not String(a["text"]).contains(String(first["text"])):
				out.append("%s: %s does not find it" % [poi, String(c["id"])])
			if not bool(b.get("ok", false)) or b.has("find") or after_load.has("find") or String(b["text"]) == "":
				out.append("%s: it is found twice, or the deed is no deed the second time" % poi)
		if n != 1:
			out.append("%s: %d things to find" % [poi, n])
	return out
