extends SceneTree
## The places: every biome and dungeon kind has a recipe whose cues are on disk, the rule says what place_mix.py says, and the
## layer plays it: rain under the sky and under a roof, birds that stop, thunder after its lightning, a border without a jump.
## godot --headless --path game --script res://audio/world/tests/test_places_voice.gd     Each check has a planted fault.

const LAYER := preload("res://audio/world/places_voice.gd")
const AGREE := "res://audio/world/tests/places_agree.json"
const ROOMS := "res://audio/world/tests/composed_rooms.json"

var _fails := 0
var _n := 0


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rule := PlacesRule.new()
	_recipes(rule)
	_agree(rule)
	_where_he_is()
	await _rooms(rule)
	await _play()
	await process_frame
	print("PLACES VOICE: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)


# ------------------------------------------------------------------------------------------------ the data
## What is missing: a place without a recipe, a layer or call nobody wrote down, a cue without its file.
func _missing(doc: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var want: Array[String] = []
	for row: Dictionary in (DataRoot.load_json("biomes/_index.json") as Dictionary)["biomes"]:
		want.append("biomes/" + String(row["id"]))
	for kind: String in (DataRoot.load_json("themes/fantasy/dungeons/moods.json") as Dictionary)["kinds"]:
		want.append("dungeons/under:" + kind)
	want.append_array(["dungeons/under:hollowbone", "dungeons/under:vault"] as Array[String])
	var bank := SoundBank.new()
	bank.setup()
	for f: String in ["res://audio/place_sounds.json", "res://audio/creature_sounds.json"]:
		bank.add_manifest(f)
	for w: String in want:
		var r: Dictionary = (doc[w.get_slice("/", 0)] as Dictionary).get(w.get_slice("/", 1), {})
		if (r.get("layers", {}) as Dictionary).is_empty() or (r.get("calls", {}) as Dictionary).is_empty():
			out.append(w)
		for part: String in ["layers", "calls"]:
			for key: String in r.get(part, {}):
				if not (doc[part] as Dictionary).has(key):
					out.append("%s: %s" % [w, key])
	for air: String in doc["airs"]:
		for part: String in ["layers", "calls"]:
			for key: String in (doc["airs"][air] as Dictionary).get(part, {}):
				if not (doc[part] as Dictionary).has(key):
					out.append("%s: %s" % [air, key])
	for part: String in ["layers", "calls"]:
		for key: String in doc[part]:
			var cue := StringName(String(doc[part][key]["cue"]))
			var names := bank.variants_of(cue)
			if names.is_empty():
				out.append("%s: no cue %s" % [key, cue])
			for v: StringName in names:
				var e := bank.get_entry(v)
				if not FileAccess.file_exists("res://audio/%s/%s.%s" % ["amb" if e["kind"] == "amb" else "sfx", v, e.get("ext", "mp3")]):
					out.append("%s: no file %s" % [key, v])
	bank.free()
	return out


func _recipes(rule: PlacesRule) -> void:
	var gone := _missing(rule.doc)
	_check(gone.is_empty(), "every place has its recipe and every cue its file: %s" % [gone.slice(0, 8)])
	var bad := rule.doc.duplicate(true)
	(bad["dungeons"] as Dictionary).erase("under:sewer")
	bad["layers"]["surf"]["cue"] = "pl_no_such"
	bad["airs"]["ship"]["calls"]["no_such_call"] = 1.0
	gone = _missing(bad)
	_check(gone.has("ship: no_such_call"), "planted: a room that asks for a call nobody wrote down is found")
	_check(gone.has("dungeons/under:sewer") and gone.has("surf: no cue pl_no_such"), "planted: a kind without a recipe and a cue without a file are found")


## The worst difference between this rule and what place_mix.py wrote down.
func _differs(rule: PlacesRule) -> float:
	var worst := 0.0
	for row: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(AGREE)) as Dictionary)["rows"]:
		var a: Dictionary = {"hour": 12.0, "wind": 0.2, "rain": 0.0, "temp": 14.0, "woods": 0.35, "town": 0.0, "people": 0, "market": 0, "siege": 0, "hearth": 0,
			"level": 0, "mouth": 0.0, "asleep": 0.0, "roof": 0.0, "walls": 0.0, "hush": 0.0}
		a.merge(row["facts"], true)
		var f := SoundFacts.new(0)
		f.asleep = a["asleep"]
		f.room.assign(row.get("room", []))
		f.hour = a["hour"]
		f.wind = a["wind"]
		f.rain = a["rain"]
		f.temp_c = a["temp"]
		f.woods = a["woods"]
		f.town_near = a["town"]
		f.town_people = int(a["people"])
		f.market_day = int(a["market"]) == 1
		f.siege = int(a["siege"]) == 1
		f.hearth = int(a["hearth"]) == 1
		f.dungeon_level = int(a["level"])
		f.mouth = a["mouth"]
		var x := rule.numbers_of(f, rule.shut_of(a["roof"], a["walls"]), a["hush"], row["t"])
		worst = maxf(worst, absf(x[PlacesRule.X_GUST] - float(row["gust"])))
		for pair: Array in [[rule.heard(row["place"], x, row["season"], row["weather"], rule.air_of(row["place"], f.room)), row["loops"]],
				[rule.calls_now(row["place"], x, row["season"], row["weather"], rule.air_of(row["place"], f.room)), row["calls"]]]:
			var mine: Dictionary = pair[0]
			var theirs: Dictionary = pair[1]
			for key: String in mine:
				worst = maxf(worst, absf(float(mine[key]) - float(theirs.get(key, 9.0))) if theirs.has(key) or float(mine[key]) > 0.0001 else 0.0)
			for key: String in theirs:
				worst = maxf(worst, 9.0 if not mine.has(key) and float(theirs[key]) > 0.0001 else 0.0)
	return worst


func _agree(rule: PlacesRule) -> void:
	_check(_differs(rule) < 0.0001, "the game and the sheets mix by the same sums (worst %.6f)" % _differs(rule))
	var bad := rule.doc.duplicate(true)
	bad["layers"]["rain_steady"]["by"][0][1][3] = 0.61
	_check(_differs(PlacesRule.new(bad)) > 0.0001, "planted: one hundredth in one curve is seen")
	bad = rule.doc.duplicate(true)
	bad["airs"]["ship"]["bed"] = 0.81
	_check(_differs(PlacesRule.new(bad)) > 0.0001, "planted: ... and one hundredth in a room's bed")


# ------------------------------------------------------------------------------------------------ which room he is in
## What SoundFacts makes of the site's own answer (ValleySiteDungeons.room_at): the real one, over a level of two rooms written down here.
func _where_he_is() -> void:
	var sites := ValleySiteDungeons.new(null)
	var plan := {"preset": "house_that_counts", "levels": [{"rooms": {
		"R0": {"id": "R0", "name": "child", "shapes": [["stair", 5, 5, "n", "windlass"], ["stair", 7, 7, "n"], ["wax", 1, 2], ["toybier", 4, 4, "n"], ["wax", 9, 9]], "features": [{"id": "pool"}]},
		"R1": {"id": "R1", "name": "", "features": ["lake"]}}}]}
	var st := {"site_id": "s1", "level": 0, "plan": plan, "local_off": Vector3.ZERO, "built": {"kind": "crypt", "origin": Vector3i.ZERO, "rooms": {
		"R0": {"lo": Vector3i(0, 0, 0), "hi": Vector3i(160, 60, 160)}, "R1": {"lo": Vector3i(200, 0, 0), "hi": Vector3i(300, 60, 160)}}}}
	sites.slots[0] = st
	var f := SoundFacts.new(0)
	var none: Array[String] = []
	f.pos = sites.cell_world(0, Vector3(80, 2, 80))
	f._read_room(sites, 0, st, none)
	_check(f.room == (["the_childs_room", "windlass", "stair", "wax", "toybier", "pool"] as Array[String]), "a room is known by its author's name, by what is laid in it and by the planner's things: %s" % [f.room])
	var was := f.room
	f.room = []
	f._read_room(sites, 0, st, was)
	_check(is_same(f.room, was), "... and is read once, not five times a second")
	f.room = []
	f.pos = sites.cell_world(0, Vector3(180, 2, 80))
	f._read_room(sites, 0, st, was)
	_check(f.room.is_empty(), "a passage is no room")
	f.pos = sites.cell_world(0, Vector3(250, 2, 80))
	f._read_room(sites, 0, st, f.room)
	_check(f.room == (["lake"] as Array[String]), "the next room is another: %s" % [f.room])
	f.room = []
	f._read_room(RefCounted.new(), 0, st, none)
	_check(f.room.is_empty(), "planted: a site that does not say which room it is leaves everything as it was")
	# Who sleeps here.
	var foes := DungeonBestiary.new()
	root.add_child(foes)
	foes.set_process(false)
	foes.set_physics_process(false)
	var at := foes.to_global((Vector3(40, 2, 40) + foes.local_off) * DungeonBestiary.S)
	foes.occupants.append({"cell": Vector3i(48, 2, 40), "alive": true, "awake": false, "asleep": true})
	foes.occupants.append({"cell": Vector3i(40, 2, 60), "alive": false, "awake": false, "dormant": true})
	foes.occupants.append({"cell": Vector3i(40, 2, 60), "alive": true, "awake": false})
	foes.occupants.append({"cell": Vector3i(640, 2, 60), "alive": true, "awake": false, "asleep": true})
	_check(absf(SoundFacts.sleepers_near(foes, at) - 2.0 / 3.0) < 0.001, "a sleeper and a heap of bones are asleep near him; one who only stands there and one far off are not (%.2f)" % SoundFacts.sleepers_near(foes, at))
	foes.occupants[0]["awake"] = true
	foes.occupants[1]["waking"] = true
	_check(SoundFacts.sleepers_near(foes, at) == 0.0, "planted: awake they are not heard breathing")
	foes.occupants.clear()
	foes.free()


# ------------------------------------------------------------------------------------------------ the rooms at work
func _into(names: Array, asleep := 0.0) -> void:
	var r: Array[String] = []
	r.assign(names)
	ws.facts.room = r
	ws.facts.asleep = asleep


## The loops that sound in a room once it has settled: layer -> dB, without what is still going out.
func _settled() -> Dictionary:
	await _go(1.0)
	await _ready_streams()
	await _go(9.0)
	return layer.row()["loops"]


func _rooms(rule: PlacesRule) -> void:
	# Every room of the composed places: whatever its row asks for is really asked for, and has a file.
	var rows := 0
	for place: String in (JSON.parse_string(FileAccess.get_file_as_string(ROOMS)) as Dictionary)["places"]:
		for r: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(ROOMS)) as Dictionary)["places"][place]:
			var names: Array[String] = [SoundFacts.name_id(r["label"])]
			names.append_array(r["things"])
			rows += 1 if rule.air_of(place, names) != "" else 0
	_check(rows >= 45, "most rooms of the composed barrow, cove and mine have an air of their own (%d)" % rows)
	_mount()
	var f := ws.facts
	f.place = SoundFacts.DUNGEON
	f.dungeon_kind = "barrow"
	f.dungeon_site = 1
	_into([])
	var kind: Dictionary = await _settled()
	_check(layer.place == "under:barrow" and layer.air == "" and kind.has("crypt_air") and kind.has("deep_drone"), "a passage sounds as the barrow does: %s" % layer.row())
	_into(["the_lamp_room", "lamptree", "wax"])
	var lamp: Dictionary = await _settled()
	_check(layer.air == "" and lamp.keys() == kind.keys(), "a room without a row is as its kind: %s" % layer.row())
	_into(["the_ember_room", "crown"])
	var ember: Dictionary = await _settled()
	_check(layer.air == "the_ember_room" and ember.has("hearth_under"), "embers are heard in their room: %s" % layer.row())
	_into(["the_hall_of_draughts", "cloth"])
	var hall: Dictionary = await _settled()
	_check(not hall.has("hearth_under") and not hall.has("deep_drone") and hall.has("draught") and float(hall["draught"]) > float(ember.get("draught", -80.0)) + 2.0,
		"two rooms are told apart by what they play: %s" % layer.row())
	_into(["the_low_shelves", "dead", "bonewall"], 1.0)
	var shelves: Dictionary = await _settled()
	_check(shelves.has("sleepers"), "the sleepers breathe: %s" % layer.row())
	_check(absf(_loop("sleepers").player.pitch_scale - 0.84) < 0.001 and _loop("draught").pitch == 1.0, "... lower than the living, and the draught kept its pitch")
	ws.facts.asleep = 0.0
	var woken: Dictionary = await _settled()
	_check(layer.air == "the_low_shelves" and not woken.has("sleepers"), "and no longer once they are up: %s" % layer.row())
	_into(["the_childs_place", "toybier"])
	await _settled()
	heard.clear()
	await _go(60.0)
	var said := heard.filter(func(r: Array) -> bool: return r[2] == &"3d").size()
	_check(said == 0 and db_to_linear(_db("crypt_air")) < 0.45 * db_to_linear(float(kind["crypt_air"])), "the child's place is nearly silent (%d calls in a minute, %.1f dB of %.1f)" % [said, _db("crypt_air"), kind["crypt_air"]])
	_into([])
	await _go(1.0)
	heard.clear()
	await _go(60.0)
	said = heard.filter(func(r: Array) -> bool: return r[2] == &"3d").size()
	_check(said > 0, "planted: in the passage beside it something is heard (%d)" % said)
	# A door is walked through.
	_into(["the_ember_room"])
	await _settled()
	var jump := await _steps(func() -> void: _into(["the_hall_of_draughts"]), 600)
	_check(jump < 0.02 and jump > 0.0 and _loop("hearth_under") == null, "from room to room no loop jumps: largest step %.4f of full" % jump)
	for i in 40:                                         # to and fro on the threshold
		_into(["the_ember_room"] if i % 2 == 0 else ["the_hall_of_draughts"])
		jump = maxf(jump, await _steps(func() -> void: pass, 20))
	_check(jump < 0.02, "... nor to and fro on the threshold (%.4f)" % jump)
	await _go(12.0)
	_check(_loop("draught") != null and _loop("hearth_under") == null, "to and fro leaves no loop behind: %s" % layer.row())
	f.place = SoundFacts.OPEN
	await _go(8.0)
	_check(layer.air == "", "above ground there is no such room")
	_unmount()
	var bad := rule.doc.duplicate(true)
	bad["rule"]["fade_room_s"] = 0.01
	_mount(bad)
	ws.facts.place = SoundFacts.DUNGEON
	ws.facts.dungeon_kind = "barrow"
	ws.facts.dungeon_site = 1
	_into(["the_ember_room"])
	await _settled()
	jump = await _steps(func() -> void: _into(["the_hall_of_draughts"]), 300)
	_check(jump > 0.02, "planted: a door that cuts is caught (%.3f)" % jump)
	_unmount()
	await process_frame


# ------------------------------------------------------------------------------------------------ the layer at work
var ws: WorldSound
var layer: Node
var heard: Array = []                       # [cue, bus, db, s of the layer's clock]


func _on_played(r: Dictionary) -> void:
	heard.append([String(r["resolved_name"]), r["bus"], r.get("mode")])


func _mount(doc: Dictionary = {}) -> void:
	ws = WorldSound.new()
	ws.bank = SoundBank.new()
	root.add_child(ws.bank)
	ws.bank.setup()
	ws.bridge = WorldAudioBridge.new()
	root.add_child(ws.bridge)
	ws.bridge.setup(ws.bank, null, 0, 1)
	ws.bridge.set_biome_ambience("temperate_meadow", 0.0)
	root.add_child(ws)
	ws.set_process(false)
	layer = LAYER.new()
	ws.add_child(layer)
	layer.setup(ws)
	if not doc.is_empty():
		layer.rule = PlacesRule.new(doc)
	ws.bank.sound_played.connect(_on_played)
	ws.facts.hour = 9.0
	ws.facts.wind = 0.3


func _unmount() -> void:
	var rest: Array[Node] = [ws, ws.bridge, ws.bank]
	for n: Node in rest:
		n.free()


## Lets `s` seconds of the layer's time go by, and as many real frames as the threads need.
func _go(s: float, dt := 0.05) -> void:
	for i in int(s / dt):
		layer.tick(dt, ws.facts)
		if i % 10 == 0:
			await process_frame


func _ready_streams() -> void:
	for i in 600:
		layer.tick(0.01, ws.facts)
		if not (layer._streams as Dictionary).values().has(null):
			return
		await process_frame


func _loop(id: String) -> Variant:
	for l: Variant in layer.loops:
		if l.layer == id:
			return l
	return null


func _db(id: String) -> float:
	var l: Variant = _loop(id)
	return l.player.volume_db if l != null else -80.0


func _songs(what := "bird") -> int:
	var n := 0
	for r: Array in heard:
		if r[2] == &"3d":
			for key: String in layer.rule.calls:
				var c: PlacesRule.Row = layer.rule.calls[key]
				if String(r[0]).begins_with(String(c.cue)) and String(c.spec["kind"]) == what:
					n += 1
					break
	return n


func _play() -> void:
	var nodes := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var fx_out := AudioServer.get_bus_effect_count(AudioServer.get_bus_index(&"Ambience")) if AudioServer.get_bus_index(&"Ambience") >= 0 else 0
	_mount()
	var f := ws.facts
	_check(ws.bank.current_ambience() == &"" and ws.bridge.current_biome() == "temperate_meadow", "the old bed gives way")
	ws.bridge.set_biome_ambience("fen", 0.0)
	_check(ws.bank.current_ambience() == &"" and ws.bridge.current_biome() == "fen", "... and stays silent when the biome changes")
	await _ready_streams()
	await _go(12.0)
	_check(_loop("wind_grass") != null and _loop("rain_steady") == null, "a meadow in the morning: %s" % layer.row())
	heard.clear()
	await _go(60.0)
	var calm := _songs()
	_check(calm >= 5, "birds sing on a calm morning (%d calls in a minute)" % calm)

	# Danger: they stop, and come back slowly.
	f.danger = 1.0
	await _go(1.0)
	heard.clear()
	await _go(40.0)
	_check(_songs() == 0, "nothing sings while something hunts (%d)" % _songs())
	f.danger = 0.0
	heard.clear()
	await _go(20.0)
	var soon := _songs()
	await _go(100.0)
	_check(soon == 0 and _songs() > 3, "they come back, slowly: %d in 20 s, %d in two minutes" % [soon, _songs()])

	f.siege = true
	await _go(4.0)
	heard.clear()
	await _go(25.0)
	_check(_songs() == 0, "nor before a besieging host (%d)" % _songs())
	f.siege = false
	layer.hush = 0.0
	await _go(25.0)
	heard.clear()
	await _go(40.0)
	_check(_songs() > 0, "planted: without the host they do")

	# Rain: heard under the open sky; behind walls dull and quiet, and on the roof.
	f.weather = "rain"
	f.rain = 0.62
	await _go(3.0)
	await _ready_streams()
	await _go(15.0)
	var open_db := _db("rain_steady")
	var cut_open: float = layer._lpf.cutoff_hz
	_check(open_db > -6.0 and cut_open > 18000.0, "rain is heard under the open sky: %.1f dB, open to %.0f Hz" % [open_db, cut_open])
	_check(_loop("rain_steady").player.bus == &"Ambience" and _loop("rain_steady").player.playing, "... on the bus of the outside")
	_check(layer.hears(&"rain_open") and not layer.hears(&"night_crickets") and not layer.hears(&"cavern_drips"), "a caption is shown for the rain that is heard, not for crickets or drips that are not")
	var said: Dictionary = (layer.rule.doc["captions"] as Dictionary).duplicate()
	(layer.rule.doc["captions"] as Dictionary).erase("night_crickets")
	_check(layer.hears(&"night_crickets"), "planted: without its row in places.json a caption is not held back")
	layer.rule.doc["captions"] = said
	f.roof = 1.0
	f.walls = 1.0
	f.room_m = 4.0
	f.place = SoundFacts.INSIDE
	var last_cut := cut_open
	var step := 0.0
	for i in 40:
		layer.tick(0.05, f)
		step = maxf(step, last_cut / layer._lpf.cutoff_hz)
		last_cut = layer._lpf.cutoff_hz
	await _ready_streams()
	await _go(12.0)
	_check(_db("rain_steady") < open_db - 8.0 and layer._lpf.cutoff_hz < 900.0, "behind walls it is dull and quiet: %.1f dB, %.0f Hz" % [_db("rain_steady"), layer._lpf.cutoff_hz])
	_check(step < 1.6, "the wall closes smoothly (largest step x%.2f)" % step)
	_check(_db("rain_roof") > -8.0 and _loop("rain_roof").player.bus == &"SFX", "the rain on the roof is heard inside: %.1f dB" % _db("rain_roof"))
	_check(layer._room.wet > 0.04, "the room answers (%.2f)" % layer._room.wet)
	_check(_loop("room_timber") != null and _loop("mouth_air") == null, "a house creaks: %s" % layer.row())
	f.mouth = 1.0
	await _go(3.0)
	await _ready_streams()
	await _go(20.0)
	_check(_loop("room_timber") == null and _loop("mouth_air") != null, "the stone mouth of the barrow has no timber, it breathes: %s" % layer.row())
	f.mouth = 0.0
	f.roof = 0.0                                        # planted: a room that has lost its roof does not muffle
	f.walls = 0.0
	f.place = SoundFacts.OPEN
	await _go(6.0)
	_check(not (layer._lpf.cutoff_hz < 900.0), "planted: without the roof the rain is not dull")

	# A storm: no birds, thunder after its lightning, the farther the later.
	f.weather = "storm"
	f.rain = 0.94
	f.wind = 0.75
	f.lightning = 0.82
	await _go(2.0)
	heard.clear()
	var before: int = layer.strikes
	await _go(90.0)
	var th := heard.filter(func(r: Array) -> bool: return String(r[0]).begins_with("pl_thunder")).size()
	_check(_songs() == 0 and layer.strikes - before >= 3 and th >= 2, "in a storm nothing sings; %d flashes, %d thunders" % [layer.strikes - before, th])
	f.lightning = 0.0
	await _go(30.0)
	heard.clear()
	layer.strike(3400.0, Vector3.RIGHT)
	await _go(9.5)
	var early := heard.any(func(r: Array) -> bool: return String(r[0]).begins_with("pl_thunder"))
	await _go(1.0)
	_check(not early and heard.any(func(r: Array) -> bool: return String(r[0]).begins_with("pl_thunder_mid")), "lightning 3.4 km off is heard ten seconds later")

	# Night is another country.
	f.weather = "clear"
	f.rain = 0.0
	f.wind = 0.2
	f.season = "summer"
	f.temp_c = 22.0
	f.hour = 14.0
	await _go(20.0)
	await _ready_streams()
	await _go(8.0)
	var day: Array = (layer.row()["loops"] as Dictionary).keys()
	f.hour = 1.0
	await _go(20.0)
	await _ready_streams()
	await _go(8.0)
	var night: Array = (layer.row()["loops"] as Dictionary).keys()
	_check(day.has("grasshoppers") and not night.has("grasshoppers") and night.has("crickets") and not day.has("crickets"), "night is not day: %s / %s" % [day, night])

	# Who calls holds its tongue when he has come up to it.
	var key := ""
	for k: String in layer._calls:
		if layer._choir(k) == "life" and not (layer._variants.get((layer.rule.calls[k] as PlacesRule.Row).cue, []) as Array).is_empty():
			key = k
			break
	var least := float((((layer.rule.calls[key] as PlacesRule.Row).spec as Dictionary)["dist"] as Array)[0]) if key != "" else 0.0
	var called := {}
	for how: String in ["near", "where it began", "near, without the rule"]:
		if how.ends_with("rule"):
			layer.rule.rule["shy"] = 0.0
		layer.singers.clear()
		layer._rest["life"] = 1.0e6
		layer._rest["land"] = 1.0e6
		var one: Variant = LAYER.Singer.new()
		one.call = key
		one.at = f.pos + Vector3(least * (1.0 if how == "where it began" else 0.4), 1.5, 0.0)
		one.left = 2
		one.pitch = 1.0
		layer.singers.append(one)
		heard.clear()
		await _go(1.0)
		called[how] = heard.size()
	layer.rule.rule["shy"] = 0.6
	layer.singers.clear()
	layer._rest["life"] = 5.0
	layer._rest["land"] = 5.0
	_check(key != "" and called["near"] == 0 and called["where it began"] == 1 and called["near, without the rule"] == 1, "who calls (%s) is silent when he stands beside where it should be: %s" % [key, called])

	# A border: no loop jumps. Down into a cave: the wind is gone within seconds.
	f.hour = 12.0
	await _go(12.0)
	var jump := await _border("coastal_cliffs")
	_check(jump < 0.02 and _loop("surf") != null, "a border is walked: largest step of any loop %.3f of full" % jump)
	f.place = SoundFacts.DUNGEON
	f.dungeon_kind = "sewer"
	f.dungeon_site = 2
	await _go(3.0)
	await _ready_streams()
	await _go(5.0)
	_check(_loop("sewer_flow") != null and _loop("surf") == null and _loop("wind_grass") == null, "under ground nothing of the sky is left: %s" % layer.row())
	f.dungeon_kind = "barrow"
	f.dungeon_site = -1
	await _go(0.5)
	_check(layer.place == "under:hollowbone", "Hollowbone is not any barrow")

	# Among houses: a quiet bed of a few, and no throat in it.
	f.place = SoundFacts.TOWN
	f.biome = "temperate_meadow"
	f.town_near = 1.0
	f.town_people = 180
	f.hour = 10.0
	await _go(3.0)
	await _ready_streams()
	await _go(16.0)
	var bed: Dictionary = layer.row()["loops"]
	var going := bed.keys().filter(func(k: String) -> bool: return not layer._wants.has(k))      # (one that has had to make room is on its way out for some seconds: with a gust the wind comes in and the stillness goes, since the houses take 5 dB of the wind)
	_check(layer._wants.size() <= 4 and bed.size() - going.size() <= 4 and going.size() <= 1 and bed.has("town_air"), "in a town at ten in the morning the bed is %s, on its way out %s" % [bed, going])
	var turns := {}
	var there: Array = layer._wants.keys()
	for i in 60:
		await _go(1.0)
		for k: String in layer._wants:
			if not there.has(k):
				turns[k] = int(turns.get(k, 0)) + 1
		there = layer._wants.keys()
	_check(turns.values().all(func(n: int) -> bool: return n <= 1), "and in a minute none of it comes and goes: %s" % turns)
	_check(not PlacesRule.new().doc["layers"].values().any(func(r: Dictionary) -> bool: return String(r["cue"]) in ["pl_town_day", "pl_town_market", "pl_town_evening", "pl_town_night"]), "no layer is a town's talk without a talker")
	for ghost: Array in [["witchwood", "whispers", "murmur"], ["blighted_land", "", "moan"]]:       # the land's ghosts keep out of its towns
		var xs: Array = []
		for near: float in [1.0, 0.0]:
			f.town_near = near
			f.hour = 1.0
			var at := layer.rule.numbers_of(f, 0.0, 0.0, 20.0) as PackedFloat64Array
			at[PlacesRule.X_SWELL] = 1.0
			xs.append([layer.rule.heard(ghost[0], at, "autumn", "clear").has(ghost[1]), layer.rule.calls_now(ghost[0], at, "autumn", "clear").has(ghost[2])])
		_check(xs[0] == [false, false] and xs[1][1] and (ghost[1] == "" or xs[1][0]), "%s: its whispers stay out of its towns: %s" % [ghost[0], xs])
	f.town_near = 1.0
	f.hour = 10.0
	layer.rule.rule["town_loops"] = 10
	await _go(16.0)
	_check((layer.row()["loops"] as Dictionary).size() > 4, "planted: without the town's own cap the meadow sings in the market place: %s" % layer.row()["loops"])
	layer.rule.rule["town_loops"] = 4
	f.town_near = 0.0
	f.talking = true
	heard.clear()
	await _go(40.0)
	_check(_songs() == 0, "under a talk no bird begins")
	f.talking = false
	await _go(60.0)
	_check(_songs() > 0, "and after it they do")
	f.town_people = 0

	# What it costs.
	f.place = SoundFacts.OPEN
	f.biome = "jungle"
	await _go(3.0)
	await _ready_streams()
	await _go(8.0)
	var worst := 0
	var all := 0
	for i in 3000:
		var t0 := Time.get_ticks_usec()
		layer.tick(1.0 / 60.0, f)
		var us := Time.get_ticks_usec() - t0
		worst = maxi(worst, us)
		all += us
	print("cost of tick(): mean %.1f us, worst %d us, %d loops" % [all / 3000.0, worst, (layer.row()["loops"] as Dictionary).size()])
	_check(all / 3000.0 < 250.0, "a frame's share is small")
	_check((layer.row()["loops"] as Dictionary).size() <= 10 and layer.loops.size() == 10, "no more than ten loops")
	_unmount()
	_check(AudioServer.get_bus_effect_count(AudioServer.get_bus_index(&"Ambience")) == fx_out, "its effects are gone with it")

	# Planted: birds that fear nothing, and a border that is cut.
	var bad := PlacesRule.new().doc.duplicate(true)
	bad["rule"]["kinds"]["bird"]["by"] = []
	bad["rule"]["fade_s"] = 0.01
	_mount(bad)
	await _ready_streams()
	ws.facts.danger = 1.0
	await _go(2.0)
	heard.clear()
	await _go(60.0)
	_check(_songs() > 0, "planted: a bird without fear is caught")
	ws.facts.danger = 0.0
	jump = await _border("coastal_cliffs")
	_check(jump > 0.02, "planted: a cut border is caught (%.3f)" % jump)
	_unmount()
	await process_frame
	_check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= nodes, "nothing is left over")


## Walks over a border and answers the largest step of any loop's amplitude in one frame of a sixtieth.
func _border(to: String) -> float:
	return await _steps(func() -> void: ws.facts.biome = to)


func _steps(change: Callable, frames := 900) -> float:
	var worst := 0.0
	var was: Dictionary = {}
	for l: Variant in layer.loops:
		was[l.player.get_instance_id()] = db_to_linear(l.player.volume_db) if l.layer != "" else 0.0
	change.call()
	for i in frames:
		layer.tick(1.0 / 60.0, ws.facts)
		if i % 6 == 0:
			await process_frame
		for l: Variant in layer.loops:
			var a := db_to_linear(l.player.volume_db) if l.layer != "" else 0.0
			var key: int = l.player.get_instance_id()
			worst = maxf(worst, absf(a - float(was.get(key, 0.0))))
			was[key] = a
	return worst
