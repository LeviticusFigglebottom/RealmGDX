extends SceneTree
## Cloud CT (the lead's order of 30 December, docs/cloud/ct/UNLIKE.md): no two places of a country alike. The near countries of New Journeys
## as the menu begins them (journey_places.gd), every preset; PlaceCharacter on each. The checker of the order.
##   PC1  no place of any size lacks its niche, form, landmark, custom, person or sight; no two of a country share landmark, custom, trait or
##        sight; no two of a size have niche and form alike           planted: "alike", nobody asks what is taken; "bare", places without a custom
##   PC2  what is said is there: the person lives there and keeps that house, and has that quirk in the talk the game builds; the thing they
##        gather at stands on the square, at least four come who live within 90 m of it   (planted: "far"); the sight stands in that direction, within reach
##   PC3  one sentence, no longer than 340 letters, no brace, in every place another
##   PC4  the same whoever asks first; what a journey had it keeps when the seed's say, the houses and the country's places turn, and only
##        what is gone is chosen anew                                 planted: without the record it changes
##   PC5  nothing of the country's plan is touched: records, houses, people are the same to the last byte
##   godot --headless --path game --script res://world/townlife/tests/test_place_character.gd [-- presets=a,b seeds=1,2 keep=DIR]
## One country takes half a minute and more: CI walks each preset on one seed (its own of `ONE`), the full forty-eight are run by hand with
## seeds=1,2,3,4,5,6,7,8 and a folder to keep them in.

const JP := preload("res://world/townlife/tools/journey_places.gd")
const ONE := {"old_empire": 1, "frontier_colonies": 1, "dark_age": 2, "free_cities": 2, "shattered_provinces": 1, "daggerfall_classic": 1}

var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail.left(1500) + "]") if detail != "" else ""])


func _run() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var bad: Array = []
	var untrue: Array = []
	var words: Array = []
	var turned: Array = []
	var touched: Array = []
	var caught := {"alike": 0, "bare": 0, "forgot": 0, "far": 0}
	var countries := 0
	var many := 0
	var places := 0
	var longest := 0
	for pr: String in String(args.get("presets", ",".join(JP.presets()))).split(","):
		for sd: String in String(args.get("seeds", str(ONE.get(pr, 1)))).split(","):
			var c: RefCounted = JP.kept(self, pr, int(sd), String(args.get("keep", "")))
			await process_frame
			var where := "%s %s" % [pr, sd]
			if c.error != "" or c.places.is_empty():
				bad.append("%s: no country, %s" % [where, c.error])
				c.done()
				continue
			countries += 1
			many += int(c.places.size() > 1)
			places += c.places.size()
			var before := var_to_bytes(c.places)
			var all: Dictionary = c.characters()
			for f: Array in PlaceCharacter.faults(all):
				bad.append("%s: %s" % [where, f])
			PlaceCharacter.planted = "alike"
			caught["alike"] += int(not PlaceCharacter.faults(c.characters()).is_empty())
			PlaceCharacter.planted = "bare"
			caught["bare"] += int(PlaceCharacter.faults(c.characters()).any(func(f: Array) -> bool: return f[0] == "no custom"))
			PlaceCharacter.planted = "far"
			for p0: Dictionary in c.places:
				var row0 := PlaceCharacter.custom_row(String(all[p0["sid"]]["custom"]))
				caught["far"] += int(not row0.is_empty() and _near(p0, row0, PlaceCharacter.hours_of(row0, p0, c.world_seed)) < 4)
			PlaceCharacter.planted = ""
			var said := {}
			for p: Dictionary in c.places:
				var ch: Dictionary = all[p["sid"]]
				for u: String in _untrue(c, p, ch):
					untrue.append("%s, %s: %s" % [where, p["rec"]["name"], u])
				var l := PlaceCharacter.line(ch, p["town"])
				longest = maxi(longest, l.length())
				if l == "" or l.length() > 340 or l.contains("{") or l.contains("  ") or not l.ends_with(".") or l.trim_suffix(".").contains(". ") or said.has(l) or not l.begins_with(String(p["rec"]["name"])):
					words.append("%s: %s" % [where, l])
				said[l] = true
			turned.append_array(_kept(c, all, caught))
			if var_to_bytes(c.places) != before:
				touched.append(where)
			c.done()
			await process_frame
	_ok("PC1", bad.is_empty() and countries > 0, "%d places of %d countries, none alike and none without" % [places, countries], str(bad))
	_ok("PC1p", caught["alike"] >= many and caught["bare"] == countries, "planted: asked of nobody, %d of the %d countries with more than one place have two alike; %d have a place without a custom" % [caught["alike"], many, caught["bare"]])
	_ok("PC2", untrue.is_empty() and caught["far"] > 0, "everything said is there, and who keeps a custom lives near it (planted: asked nobody where they live, %d places have too few)" % caught["far"], str(untrue))
	_ok("PC3", words.is_empty(), "one sentence a place, the longest of %d letters" % longest, str(words))
	_ok("PC4", turned.is_empty() and caught["forgot"] > 0, "kept, whoever asks first and whatever turns (planted: without the record %d countries change)" % caught["forgot"], str(turned))
	_ok("PC5", touched.is_empty(), "the country's plan is as it was", str(touched))
	print("RESULT place_character %s" % ("ALL_PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))


func _untrue(c: RefCounted, p: Dictionary, ch: Dictionary) -> Array:
	var out: Array = []
	var rec: Dictionary = p["rec"]
	var folk := {}
	for r: Dictionary in p["cast"]["residents"]:
		folk[String(r["id"])] = r
	if not folk.has(ch["key"]) or folk[ch["key"]]["name"] != ch["who"] or not (p["businesses"] as Array).any(func(b: Dictionary) -> bool: return b["keeper"] == ch["who"] and b["name"] == ch["house"]):
		out.append("%s does not keep %s" % [ch["who"], ch["house"]])
	else:
		var r2: Dictionary = folk[ch["key"]]         # as SettlementTalk.book hands them to the store
		var st: Object = HamletPeople.build(SettlementTalk.people_seed(c.design_seed, String(rec["id"])), 0, [{"resident_id": ch["key"], "name": r2["name"], "sex": r2.get("sex", "m"), "age_band": r2.get("age_band", "adult"),
			"role": r2.get("role", "commoner"), "household_id": 0, "is_notable": true}], {"wealth_tier": 1, "biome": rec["biome"]}, String(rec["name"]), String(rec["culture"]))
		var q: Array = st.call(&"quirk_tokens", st.call(&"person_by_key", StringName(String(ch["key"]))))
		if not q.any(func(x: Variant) -> bool: return String(x) == ch["trait"] or String(x).ends_with("." + String(ch["trait"]))):
			out.append("%s has %s, not %s" % [ch["who"], q, ch["trait"]])
	var row := PlaceCharacter.custom_row(String(ch["custom"]))
	var who := PlaceCharacter.hours_of(row, p, c.world_seed) if not row.is_empty() else {}
	if who.size() < 4 or not who.keys().all(func(k: String) -> bool: return folk.has(k)):
		out.append("%d keep %s" % [who.size(), ch["custom"]])
	elif _near(p, row, who) < 4:
		out.append("only %d of those who keep %s live near enough" % [_near(p, row, who), ch["custom"]])
	elif bool(row.get("needs_piece", false)) and not (rec["centre_pieces"] as Array).any(func(x: Dictionary) -> bool: return String(x["type"]) in (row["at"] as Array)):
		out.append("no %s here" % str(row["at"]))
	var site: Array = c.sights.filter(func(w: Dictionary) -> bool: return w["id"] == ch["sight"])
	if site.is_empty() or (site[0]["pos"] as Vector2).distance_to(rec["pos"]) > PlaceCharacter.rule("near_m") or SettlementVoice._dir((site[0]["pos"] as Vector2) - (rec["pos"] as Vector2)) != ch["dir"] or site[0]["poi"] != ch["poi"]:
		out.append("no sight %s" % ch["sight"])
	return out


## How many of `who` live within 90 m of where they come together: so far somebody walks within the hour.
static func _near(p: Dictionary, row: Dictionary, who: Dictionary) -> int:
	var at := PlaceCharacter.spot(row, p["rec"])
	var n := 0
	for r: Dictionary in p["cast"]["residents"]:
		if who.has(String(r["id"])):
			n += int((p["rec"]["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b["id"]) == String(r["home"]) and (b["door"] as Vector2).distance_to(at) < 90.0))
	return n


static func _had(all: Dictionary) -> Dictionary:
	var out := {}
	for sid: String in all:
		out[sid] = {"custom": all[sid]["custom"], "who": all[sid]["who"], "sight": all[sid]["sight"]}
	return JSON.parse_string(JSON.stringify(out))


func _kept(c: RefCounted, all: Dictionary, caught: Dictionary) -> Array:
	var out: Array = []
	var back: Array = c.places.duplicate()
	back.reverse()
	if PlaceCharacter.compose(back, c.sights, c.world_seed, c.design_seed) != all:
		out.append("another order gives other places")
	var had := _had(all)
	var other := PlaceCharacter.compose(c.places, c.sights, c.world_seed + 77, c.design_seed, had)
	if other != all:
		out.append("another draw turns what was kept")
	caught["forgot"] += int(PlaceCharacter.compose(c.places, c.sights, c.world_seed + 77, c.design_seed) != all)
	# The first place's person is gone, and its sight: only these two are another, and nobody else's.
	var first: String = all.keys()[0]
	var gone: Array = c.places.map(func(p: Dictionary) -> Dictionary: return p.merged({"businesses": (p["businesses"] as Array).filter(func(b: Dictionary) -> bool: return b["keeper"] != all[first]["who"])}, true) if p["sid"] == first else p)
	var fewer: Array = c.sights.filter(func(w: Dictionary) -> bool: return w["id"] != all[first]["sight"])
	var then := PlaceCharacter.compose(gone, fewer, c.world_seed, c.design_seed, had)
	for sid: String in all:
		for k: String in ["niche", "form", "landmark", "custom", "who", "sight"]:
			if then[sid][k] != all[sid][k] and not (sid == first and k in ["who", "sight"]):
				out.append("%s of %s turned with somebody else" % [k, sid])
	if then[first]["who"] == all[first]["who"] or then[first]["sight"] == all[first]["sight"]:
		out.append("who is gone is still told of")
	return out
