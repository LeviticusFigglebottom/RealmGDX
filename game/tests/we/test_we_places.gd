extends SceneTree
## Cloud WE: weather, season and water at the 88 kinds of place (PoiSky, docs/cloud/we/places.md). Pure, no world.
##   PW1  every kind has its row; every condition is one of PoiSky.STEPS; every act that is shut is on its card, and says why
##   PW2  a winter lays snow and ice on a place, a summer none; another land's ground is read without touching the one he stands in;
##        after a save and a load the same
##   PW3  a mild day changes no body; in frost ice hangs under eaves, a man's height kept clear
##   PW4  a cold land's ground is bare in its own summer
##   PW8  pans, gates, sails and weir are drawn as the weather has them
##   PW5  only what is drawn grows a body anew; sails stand in a storm and turn after it; its people go in, those with a duty stay
##   PW9  the well, the ice shrine, the hot spring and the grotto as well
##   PW7  iced, a body keeps to the faces it may have (test_place_bodies NEAR_TRIS)
##   PW6  planted: a row lost, a wrong word, sails that never stop: each is caught
## godot --headless --path game --script res://tests/we/test_we_places.gd

const PB := preload("res://tests/wild/test_place_bodies.gd")

var checks := 0
var fails := 0


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(300)])


func _initialize() -> void:
	_run.call_deferred()


## What is wrong with the table, as `kinds` has it.
func _faults(kinds: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var wp := WildPlaces.new()
	for poi: Dictionary in DataRoot.load_json("biomes/_pois.json")["pois"]:
		var id := String(poi["id"])
		if not kinds.has(id):
			out.append("%s has no row" % id)
			continue
		var r: Dictionary = kinds[id]
		var said: Dictionary = r.get("say", {})
		if said.is_empty():
			out.append("%s says nothing" % id)
		for s: String in said.keys() + (r.get("shut", {}) as Dictionary).keys() + (r.get("still", []) as Array):
			if s not in PoiSky.STEPS:
				out.append("%s: no such condition as %s" % [id, s])
		var on_card := wp.choices_of(id, ["day"] as Array[String]).map(func(c: Dictionary) -> String: return String(c["id"]))
		for s: String in (r.get("shut", {}) as Dictionary):
			for c: String in r["shut"][s]:
				if c not in on_card or String(r["shut"][s][c]).length() < 12 or not said.has(s):
					out.append("%s: %s in %s is shut, and not on its card, or without a word" % [id, c, s])
	return out


func _sky(more: Dictionary) -> Dictionary:
	var s := PoiSky.MILD.duplicate()
	s["live"] = true
	s["acts"] = true
	s.merge(more, true)
	return s


func _count(c: PoiCanvas, role: String) -> int:
	var ids := {}
	for v: int in c.ids(role):
		ids[v] = true
	var n := 0
	for k in c.sz:
		for i in c.sx:
			var t := c.vol.get_column_top(i, k)
			for y in range(maxi(t - 12, 0), t + 1):
				if ids.has(c.vol.get_voxel(i, y, k)):
					n += 1
	return n


func _make(kind: String, biome: String, more: Dictionary) -> Dictionary:
	more["keep_canvas"] = true
	return PoiBody.make(PoiBody.spec_of(kind, 77, biome, "hearthfolk", more), false)


func _run() -> void:
	var kinds: Dictionary = PoiSky.data()["kinds"]
	var bad := _faults(kinds)
	_ok("PW1", bad.is_empty() and kinds.size() == 88, "88 kinds, each with its words", bad)
	_reads()
	_bodies()
	_stands()
	var broken := kinds.duplicate(true)
	broken.erase("tor")
	broken["windmill"]["say"]["hail"] = "Hail."
	broken["salt_pans"]["shut"]["wet"]["dance"] = "Nobody dances here today."
	_ok("PW6", _faults(broken).size() == 3, "planted: a row lost, a condition nobody knows, an act no card has", _faults(broken))
	print("WE PLACES: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _reads() -> void:
	var cold := WeatherClimateSim.new(5, "temperate_meadow", 0, true)
	cold.advance_to_tick(1440 * 325)
	var was := str(cold.export_state_dict(true))
	var t0 := Time.get_ticks_usec()
	var up := PoiSky.of(cold, "taiga")
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	_ok("PW2", int(up["snow"]) >= 1 and bool(up["frost"]), "deep winter lies on a place in the taiga", up)
	_ok("PW2", str(cold.export_state_dict(true)) == was, "and looking changed nothing where he stands", "%.1f ms" % ms)
	var twin := WeatherClimateSim.new(5, "temperate_meadow", 0, true)
	twin.import_state_dict(cold.export_state_dict(true), true)
	_ok("PW2", str(PoiSky.of(twin, "taiga")) == str(up) and str(PoiSky.of(twin, "temperate_meadow")) == str(PoiSky.of(cold, "temperate_meadow")), "a load gives the same")
	var there := WeatherClimateSim.new(5, "temperate_meadow", 0, true)
	there.import_state_dict(cold.export_state_dict(true), true)
	there.set_biome("taiga", true)
	var met := PoiSky.of(there, "taiga")
	_ok("PW2", str(met) == str(up), "what was seen from afar is what he meets when he comes", [up, met])
	var warm := WeatherClimateSim.new(5, "temperate_meadow", 0, true)
	warm.advance_to_tick(1440 * 135)
	var su := PoiSky.of(warm, "taiga")
	_ok("PW4", int(su["snow"]) == 0 and not bool(su["frost"]), "in its own summer the taiga is bare", su)
	warm.knob_consequences = 0.0
	warm.advance_ticks(60)
	_ok("PW2", not bool(PoiSky.of(warm, "taiga")["acts"]) and PoiSky.shut("salt_pans", "help", PoiSky.of(warm, "taiga")) == "", "with the weather harmless nothing is shut")


func _bodies() -> void:
	var with_body := PoiBody.rows().keys()
	with_body.sort()
	var iced := 0
	for kind: String in with_body:
		var old := _make(kind, "taiga", {})
		var mild := _make(kind, "taiga", {"sky": _sky({})})
		var rime := _make(kind, "taiga", {"sky": _sky({"frost": true})})
		_ok("PW3", String(old["vdigest"]) == String(mild["vdigest"]), "%s: a mild day changes nothing of it" % kind)
		iced += int(String(rime["vdigest"]) != String(mild["vdigest"]))
		var low := 0
		var c: PoiCanvas = rime["canvas"]
		var bare: PoiCanvas = mild["canvas"]
		for h: Dictionary in rime["hooks"]:
			if not String(h["kind"]).begins_with("act:"):
				continue
			var i := c.vi((h["pos"] as Vector3).x)
			var k := c.vk((h["pos"] as Vector3).z)
			var y := c.gy + roundi((h["pos"] as Vector3).y * PoiCanvas.INV)
			for dy in range(3, 14):
				if c.vol.get_voxel(i, y + dy, k) != 0 and bare.vol.get_voxel(i, y + dy, k) == 0:
					low += 1
		_ok("PW3", low == 0, "%s: no ice hangs where a man stands to do a thing" % kind, low)
		var a := PB.tris(PoiBody.make(PoiBody.spec_of(kind, 77, "taiga", "fjordfolk"))["mesh"])
		var b := PB.tris(PoiBody.make(PoiBody.spec_of(kind, 77, "taiga", "fjordfolk", {"sky": _sky({"frost": true})}))["mesh"])
		_ok("PW7", b < maxi(PB.NEAR_TRIS, a), "%s: the ice keeps to the faces a body may have" % kind, [a, b])
	_ok("PW3", iced * 2 > with_body.size(), "ice hangs from most of them in frost", "%d of %d" % [iced, with_body.size()])
	_drawn()


## The kinds whose own scripts draw the weather (W's, by W's word): each is another in it.
func _drawn() -> void:
	var white := func(sky: Dictionary) -> int: return _count(_make("salt_pans", "coastal_cliffs", {"sky": _sky(sky)})["canvas"], "water")
	var pans: Array = [white.call({"dry": true}), white.call({}), white.call({"wet": 2})]
	_ok("PW8", int(pans[0]) < int(pans[1]) and int(pans[1]) < int(pans[2]), "the pans: more water after rain, less in a drought", pans)
	var gates := func(sky: Dictionary) -> float:
		var up := 0.0
		for p: Dictionary in _make("floodgate", "temperate_meadow", {"sky": _sky(sky)})["parts"]:
			up += float((p["at"] as Vector3).y)
		return up
	var g: Array = [gates.call({"frost": true, "flood": 1}), gates.call({}), gates.call({"flood": 1})]
	_ok("PW8", float(g[2]) > float(g[1]) + 0.5 and is_equal_approx(float(g[0]), float(g[1])), "the gates: up in high water, down when frozen in", g)
	var sails := func(sky: Dictionary) -> int:                   # the faces of what turns: laths alone, or laths and cloth
		return PB.tris((PoiBody.make(PoiBody.spec_of("windmill", 77, "temperate_meadow", "hearthfolk", {"sky": _sky(sky)}))["parts"] as Array)[0]["mesh"])
	_ok("PW8", sails.call({"storm": true}) != sails.call({}), "the mill: its cloths are furled in a storm", [sails.call({}), sails.call({"storm": true})])
	var hung := func(sky: Dictionary) -> int: return _count(_make("fishing_weir", "temperate_meadow", {"sky": _sky(sky)})["canvas"], "straw")
	_ok("PW8", int(hung.call({"frost": true})) < int(hung.call({})), "the weir: no trap hangs under the ice", [hung.call({}), hung.call({"frost": true})])
	# ---- Y's four, by Y's word
	var dig := func(kind: String, sky: Dictionary) -> String: return String(_make(kind, "temperate_meadow", {"sky": _sky(sky)})["vdigest"])
	_ok("PW9", dig.call("wishing_well", {}) != dig.call("wishing_well", {"flood": 2}) and dig.call("wishing_well", {}) != dig.call("wishing_well", {"dry": true}), "the well: high in a flood, low in a drought")
	_ok("PW9", dig.call("ice_shrine", {}) != dig.call("ice_shrine", {"thaw": true}) and PoiSky.sig("ice_shrine", _sky({"thaw": true})) != PoiSky.sig("ice_shrine", _sky({})), "the shrine: meltwater stands in its hollows in a thaw")
	var steams := func(sky: Dictionary) -> int: return (_make("hot_spring", "taiga", {"sky": _sky(sky)})["hooks"] as Array).filter(func(h: Dictionary) -> bool: return String(h["kind"]).begins_with("steam")).size()
	_ok("PW9", int(steams.call({"frost": true})) >= int(steams.call({})) + 3, "the spring: thick with steam in frost", [steams.call({}), steams.call({"frost": true})])
	_ok("PW9", dig.call("waterfall_grotto", {}) != dig.call("waterfall_grotto", {"frost": true}), "the grotto: its curtain frozen at the edges")
	_ok("PW6", white.call({"storm": true}) == white.call({}), "planted: weather the pans do not ask for changes nothing in them")


func _stands() -> void:
	var kind := "windmill"
	var mild := _sky({})
	_ok("PW5", PoiSky.sig("crypt", mild) == PoiSky.sig("crypt", _sky({"storm": true, "snow": 3, "wet": 2, "season": "winter"})) and PoiSky.sig("crypt", mild) != PoiSky.sig("crypt", _sky({"frost": true}))
		and PoiSky.sig(kind, mild) != PoiSky.sig(kind, _sky({"storm": true})), "frost grows a body anew, a storm only the mill, whose cloths are furled")
	var node := Node3D.new()
	var parts: Array = [{"p": {"motion": "wind", "rate": 1.0, "when": "always", "axis": Vector3.RIGHT}, "node": node, "ang": 0.0, "speed": 1.0}]
	var storm := _sky({"storm": true, "state": "storm"})
	for held: bool in [true, false]:
		parts[0]["speed"] = 1.0
		for _i in 300:
			PoiBodyStand.move_parts(parts, 0.05, 0.0, 2.0, 12.0, true, held)
		if held:
			_ok("PW5", PoiSky.still(kind, storm) and float(parts[0]["speed"]) == 0.0, "the sails run down in a storm and stand", parts[0]["speed"])
		else:
			_ok("PW6", not PoiSky.still(kind, mild) and float(parts[0]["speed"]) > 1.5, "planted: not tied down they race, and after it they turn", parts[0]["speed"])
	node.free()
	_ok("PW5", PoiSky.gone_in(kind, storm) and not PoiSky.gone_in(kind, _sky({"state": "rain"})) and not PoiSky.gone_in("lighthouse", storm), "the miller goes in from a storm, not from rain; the keeper keeps his lamp")
	_ok("PW5", PoiSky.shut("salt_pans", "help", _sky({"wet": 1})) != "" and PoiSky.shut("salt_pans", "help", mild) == "" and PoiSky.words("salt_pans", _sky({"wet": 1})) != "", "rain in the pans: nothing to rake, and it says so")
	_ok("PW5", PoiSky.leads("fishing_weir", _sky({"snow": 3, "frost": true, "flood": 1})) == "flood", "of several the one that matters is told")
