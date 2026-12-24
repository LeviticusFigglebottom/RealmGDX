extends SceneTree
## Cloud Y, the hunt (docs/cloud/y/HUNT.md): its rules and data, pure. test_wild_hunt_journey.gd plays it by keys.
##   HD0  the data loads; every body is a beast the arrow knows (ValleyHunt) and the herds have, with numbers of its own
##        (planted: a body nobody has is caught)
##   HD1  the wind: twenty paces before the wind he is smelled, against it and across it not; rain halves it; in a calm only
##        close by (planted: a nose that does not ask the wind smells him from every side, and the check says so)
##   HD2  what he is told of the wind is what the beast smells
##   HD3  the prints lead all the way, a stride apart, and the oldest go first (planted: a trail cut in the middle)
##   HD4  the buyer: each piece fetches a little less, never under half; days bring the price back (planted: a buyer who never
##        tires)
##   HD5  what lies there and what the buyer took go through a save; an old save has neither; a load is noticed
##   HD6  every ground of the valley and the country has either a body to hunt or its card
##   HD7  the words: none missing, none unfilled
## Run: godot --headless --path game --script res://tests/wild/test_wild_hunt.gd   (seconds)

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## The bodies nobody could hunt; [] = none.
static func _bad_bodies(d: Dictionary) -> Array:
	var bad: Array = []
	for animal: String in d["bodies"]:
		var b := String(d["bodies"][animal])
		if ValleyHunt.kind(b).is_empty() or not (b in WildlifeHerds.SPECIES) or not (d["herds"] as Dictionary).has(b) or not (d["nose_m"] as Dictionary).has(b):
			bad.append(animal)
	return bad


## The wind blows east (from the west) at 5 m/s. `nose` (rel, wind) -> bool says whether a beast at `rel` has him.
static func _wind_check(nose: Callable) -> bool:
	var w := {"to": Vector2(1, 0), "mps": 5.0, "wet": false}
	var wet := {"to": Vector2(1, 0), "mps": 5.0, "wet": true}
	var calm := {"to": Vector2(1, 0), "mps": 0.2, "wet": false}
	return bool(nose.call(Vector2(20, 0), w)) and not bool(nose.call(Vector2(-20, 0), w)) and not bool(nose.call(Vector2(0, 20), w)) \
		and bool(nose.call(Vector2(30, 0), w)) and not bool(nose.call(Vector2(30, 0), wet)) and not bool(nose.call(Vector2(20, 0), calm)) and bool(nose.call(Vector2(-6, 0), calm))


static func _leads(marks: Array, from: Vector2, to: Vector2, step: float) -> bool:
	var last := from
	for m: Dictionary in marks:
		if String(m["kind"]) != "print":
			continue
		var at := Vector2((m["pos"] as Vector3).x, (m["pos"] as Vector3).z)
		if last.distance_to(at) > step * 1.6:
			return false
		last = at
	return last.distance_to(to) <= step * 1.6


static func _tires(price_of: Callable) -> bool:
	var one := int(price_of.call(1, 0.0))
	var ten := int(price_of.call(10, 0.0))
	return ten < one * 10 and ten >= one * 5 and int(price_of.call(1, 40.0)) * 2 >= one and int(price_of.call(10, 10.0)) < ten


func _run() -> void:
	var d := WildHunt.doc()
	var faulty: Dictionary = d.duplicate(true)
	faulty["bodies"]["elk"] = "elk"
	_gate("HD0", not d.is_empty() and _bad_bodies(d).is_empty() and _bad_bodies(faulty) == ["elk"], "every body can be shot, stands in a herd and has a nose (planted: an elk nobody has)", str(_bad_bodies(d)))

	var rules: Dictionary = d["scent"]
	var nose := float(d["nose_m"]["deer"])
	var real := func(rel: Vector2, w: Dictionary) -> bool: return WildScent.smells(rules, nose, Vector2.ZERO, rel, w)
	var blind := func(rel: Vector2, _w: Dictionary) -> bool: return rel.length() <= nose
	_gate("HD1", _wind_check(real) and not _wind_check(blind), "smelled before the wind, not against or across it; rain halves it, a calm keeps it close (planted: a nose without wind)",
		"reach %.0f m down the wind, %.0f across" % [WildScent.reach(rules, nose, Vector2(1, 0), {"to": Vector2(1, 0), "mps": 5.0, "wet": false}), WildScent.reach(rules, nose, Vector2(0, 1), {"to": Vector2(1, 0), "mps": 5.0, "wet": false})])
	var agree := true
	for k in 36:
		var rel := Vector2.from_angle(TAU * float(k) / 36.0) * 15.0
		var w := {"to": Vector2(1, 0), "mps": 5.0, "wet": false}
		if WildScent.smells(rules, nose, Vector2.ZERO, rel, w) != (WildScent.stance(rules, Vector2.ZERO, rel, w) == "back"):
			agree = false
	var ws := WeatherClimateSim.new(7)
	ws.wind_azimuth_deg = 270
	ws.wind_speed_dkts = 100
	var from_west := WildScent.wind_of(ws)
	_gate("HD2", agree and (from_west["to"] as Vector2).distance_to(Vector2(1, 0)) < 0.01 and absf(float(from_west["mps"]) - 5.14) < 0.01 and float(WildScent.wind_of(null)["mps"]) == 0.0,
		"at your back means it smells you; a west wind blows east", str(from_west))

	var t := WildTracks.new()
	t.ground = func(_x: float, _z: float) -> float: return 1.0
	t.trail("a", Vector2(3, 4), Vector2(60, -20), 2.6)
	var whole := t.of("a")
	var cut := whole.duplicate()
	for _i in 8:
		cut.remove_at(10)
	var leads := _leads(whole, Vector2(3, 4), Vector2(60, -20), 2.6)
	t.cap = 30
	t.add("b", "blood", Vector2.ZERO, 0.0)
	_gate("HD3", leads and not _leads(cut, Vector2(3, 4), Vector2(60, -20), 2.6) and t.marks.size() == 30 and t.of("b").size() == 1 and t.of("a", "stalk").size() > 0,
		"the prints lead all the way; the oldest go first (planted: a gap)", "%d marks" % whole.size())
	t.drop("b")
	var dropped := t.of("b").is_empty()
	t.free()

	var fair := func(n: int, lately: float) -> int: return int(WildHunt.worth([{"id": "beast_hide", "count": n, "cp": 12}] as Array[Dictionary], lately)["cp"])
	var fool := func(n: int, _l: float) -> int: return n * 12
	var st := WildPlacesStore.new()
	st.hides = {"day": 10, "n": 8}
	var back: Array[float] = [WildHunt._lately(st, 10), WildHunt._lately(st, 11), WildHunt._lately(st, 14)]
	_gate("HD4", _tires(fair) and not _tires(fool) and back[0] == 8.0 and back[1] == 4.0 and back[2] == 0.5, "each piece fetches a little less, never under half, and days bring it back (planted: a buyer who never tires)",
		"1 for %d, 10 for %d; %s" % [fair.call(1, 0.0), fair.call(10, 0.0), str(back)])

	st.lies = [{"id": (1 << 40) + 35, "species": "deer", "x": 12.5, "z": -3.25, "yaw": 1.5, "at": 2876000}]
	var json: Variant = JSON.parse_string(JSON.stringify(st.save_shared_dict()))
	var s2 := WildPlacesStore.new()
	var ok2 := bool(s2.load_shared_dict(json)["ok"])
	var plain := WildPlacesStore.new().save_shared_dict()
	var s3 := WildPlacesStore.new()
	s3.lies = [{"id": 1}]
	var ok3 := bool(s3.load_shared_dict(plain)["ok"])
	_gate("HD5", ok2 and s2.lies == st.lies and s2.hides == st.hides and s2.gen == 1 and ok3 and s3.lies.is_empty() and s3.hides.is_empty() and not plain.has("lies") and not plain.has("hides") and dropped,
		"through a save and back; an old save has neither", JSON.stringify(s2.lies))

	var wn := WildNests.new()
	var walk: Array = []
	var card: Array = []
	var grounds: Array = (wn.data.get("grounds", []) as Array) + ((wn.data["country"] as Dictionary).get("grounds", []) as Array)
	for g: Dictionary in grounds:
		(walk if (d["bodies"] as Dictionary).has(String(g["animal"])) else card).append(String(g["id"]))
	_gate("HD6", "stag_hollow" in walk and "east_warren" in walk and walk.size() + card.size() == grounds.size() and wn.floor_of("stag_hollow") == 4.0, "grounds hunted with bow and body, and those that keep their card", "%s | %s" % [str(walk), str(card)])

	var need := ["sign", "sign_near", "sign_cold", "sign_gone", "wind_face", "wind_back", "wind_side", "wind_none", "smelled", "heard", "warned", "bow", "bow_pack", "ask", "ask_hint",
		"warden", "post", "blind", "none_warden", "none_post", "none_blind", "sell", "sold", "sell_none", "read", "read_hint"]
	var vars := {"Count": "Four", "count": "four", "beasts": "deer", "Beasts": "Deer", "name": "Stag Hollow", "paces": 140, "dir": "north", "from": "west", "key": 3, "n": 2, "cp": 20}
	var bad: Array = []
	for k: String in need:
		var line := WildPlaces.fill(WildHunt.word(k), vars)
		if line == "" or line.contains("{") or line.contains("\u2014"):
			bad.append(k)
	_gate("HD7", bad.is_empty() and WildHunt.word("nothing_here") == "", "every word is there and filled", str(bad))
	print("test_wild_hunt: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
