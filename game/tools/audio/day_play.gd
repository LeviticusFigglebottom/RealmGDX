extends RefCounted
## The world's sound without a world and without a mixer: the real layers (places, people, score) are ticked by hand through
## hours of play in seconds, with made-up facts and people, and what they decide is written down as day_rule.gd reads it.
## Not rendered: levels are each file's own loudness with the volume, distance and bus it was given. For test_day_rule.gd and
## for trying a change of data/audio in a minute where a real session takes an hour.
##
##   var d := DayPlay.new(); await d.setup(tree, 11)            docs: {"places": .., "people": .., "score": ..} in place of the data
##   var frames := d.stay("square", 9.0, 240.0)                 -> [[t, [[cue, level, loop, began], ...]], ...]
##   d.free_all()

const STEP := 0.1
const KEEP := 2                               # every so many steps a frame is kept
const LEVELS := "res://tools/audio/file_levels.json"


class Folk extends RefCounted:                # as much of a resident as the people's layer looks at
	var eid := 1
	var pos := Vector3.ZERO
	var yaw := 0.0
	var speed_now := 0.0
	var anim: RigAnimator = null
	var phase: StringName = &"at"
	var pose_kind: StringName = &""
	var t := 0.0
	var talk_look := NAN
	var held_r: StringName = &""
	var age := "adult"
	var act := {}
	var cycle_main := true
	var way := Vector3.ZERO
	var work: StringName = &""


## What the square is by the hour: people near (26 m) and in the wide ring, how many of the near walk, doors a minute, whose
## hands sound and how far off. Counted in real sessions (scen=round3, `ears`; docs/cloud/au/THREE_PLACES.md); between two
## rows the earlier counts.
const SQUARE := {
	0: {"near": 2, "wide": 2, "walk": 2, "doors": 0.0, "hands": []},
	5: {"near": 5, "wide": 8, "walk": 3, "doors": 1.0, "hands": []},
	8: {"near": 11, "wide": 14, "walk": 4, "doors": 0.5, "hands": [[&"hammer", 27.0]]},
	17: {"near": 9, "wide": 13, "walk": 4, "doors": 1.0, "hands": []},
	20: {"near": 4, "wide": 5, "walk": 2, "doors": 0.5, "hands": []},
	22: {"near": 2, "wide": 2, "walk": 2, "doors": 0.0, "hands": []},
}
const HANDS_S := [15.0, 9.0]                  # the smith strikes so long, then the iron lies in the fire

var ws: WorldSound = null
var places: Node = null
var people: Node = null
var score: ScoreVoice = null
var levels: Dictionary = {}
var t := 0.0
var _host: Node3D = null
var _bridge: WorldAudioBridge = null
var _on: Array = []                           # [cue, level, began, ends]
var _bus := {"music": 0.0, "sfx": 0.0, "ambience": 0.0}
var _rng := RandomNumberGenerator.new()


func setup(tree: SceneTree, p_seed: int, docs := {}) -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	levels = (JSON.parse_string(FileAccess.get_file_as_string(LEVELS)) as Dictionary)["lufs"]
	_rng.seed = p_seed
	_read_sliders(DataRoot.load_json("config/client_prefs.json"))
	_host = Node3D.new()
	tree.root.add_child(_host)
	var bank := SoundBank.new()
	_host.add_child(bank)
	bank.setup()
	_bridge = WorldAudioBridge.new()
	_bridge.auto_tick = false
	_host.add_child(_bridge)
	_bridge.setup(bank, null, 0, p_seed)
	ws = WorldSound.mount(_host, bank, _bridge, p_seed, 0, [&"places", &"people", &"score"] as Array[StringName])
	ws.host = null
	ws.set_process(false)
	places = ws.layer(&"places")
	people = ws.layer(&"people")
	score = ws.layer(&"score") as ScoreVoice
	people.set(&"ears_off", true)
	people.call(&"load_all")
	if docs.has("places"):
		places.set(&"rule", PlacesRule.new(docs["places"]))
	if docs.has("people"):
		people.set(&"cfg", docs["people"])
	if docs.has("score"):
		score.rules = docs["score"]
	score.by_hand = true
	bank.sound_played.connect(_played)
	for where: String in ["temperate_meadow", "mixed_forest", "birch_hills", "under"]:      # everything they need is read first
		_facts("under" if where == "under" else "wood", 12.0)
		ws.facts.biome = where
		for i in 400:
			places.call(&"tick", 0.05, ws.facts)
			score._take_loaded()
			if not (places.get(&"_streams") as Dictionary).values().has(null):
				break
			await tree.process_frame


func _read_sliders(doc: Variant) -> void:
	if doc is Array:
		for v: Variant in doc:
			_read_sliders(v)
	elif doc is Dictionary:
		for b: String in _bus:
			if (doc as Dictionary).get("key", "") == "audio.%s_volume" % b:
				_bus[b] = linear_to_db(float((doc as Dictionary)["default"]))
		for v: Variant in (doc as Dictionary).values():
			_read_sliders(v)


func free_all() -> void:
	ws.host = _host
	_host.free()


func _played(r: Dictionary) -> void:
	if r.get("mode") != &"3d" or int(r.get("player_index", -1)) < 0:
		return
	var cue := String(r["resolved_name"])
	var far: Array = people.get(&"_far")
	var is_far: bool = r["bus"] == SoundBank.BUS_SFX and _is_far(cue)
	var p: AudioStreamPlayer3D = far[int(r["player_index"])] if is_far else ws.bank._pool_3d[int(r["player_index"])]
	var d := p.global_position.distance_to(ws.facts.pos + Vector3.UP * 1.6)
	_on.append([cue, HeardGauge.falloff_db(p, d) + _own(cue), t, t + (r["stream"] as AudioStream).get_length() / p.pitch_scale])


func _is_far(cue: String) -> bool:
	return cue.begins_with("pe_bell") or cue.begins_with("pe_toll") or cue.begins_with("pe_horn") or cue.begins_with("pe_drum")


## The file's own loudness and its bus as the settings leave it (data/config/client_prefs.json, the defaults).
func _own(cue: String) -> float:
	return _file(cue) + float(_bus["music" if cue.begins_with("sc_") else ("sfx" if cue.begins_with("pe_") and not cue.begins_with("pe_crowd") else "ambience")])


func _file(cue: String) -> float:
	for ext: String in [".ogg", ".mp3"]:
		if levels.has(cue + ext):
			return float(levels[cue + ext])
	return -20.0


func _facts(place: String, hour: float) -> void:
	var f := ws.facts
	f.hour = hour
	f.night = SoundFacts.night_of(hour)
	f.wind = 0.25
	f.temp_c = 13.0 - 4.0 * f.night
	f.season = "spring"
	f.roof = 0.0
	f.walls = 0.0
	f.place = SoundFacts.OPEN
	f.dungeon_kind = ""
	f.town = ""
	f.town_near = 0.0
	f.town_people = 0
	f.road_m = 99.0
	f.woods = 0.35
	f.biome = "temperate_meadow"
	match place:
		"square":
			f.place = SoundFacts.TOWN
			f.town = "home"
			f.town_near = 1.0
			f.town_people = 48
			f.woods = 0.0
		"wood":
			f.biome = "mixed_forest"
			f.woods = 0.85
		"home_wood":                             # the trees round the home valley: a meadow by its biome, a wood to the ear
			f.woods = 0.95
		_:
			f.place = SoundFacts.DUNGEON
			f.dungeon_kind = "barrow"
			f.dungeon_site = -1
			f.room_m = 6.0
			f.wind = 0.0
			f.roof = 1.0
			f.walls = 1.0


static func _row(hour: float) -> Dictionary:
	var out: Dictionary = SQUARE[0]
	for h: int in SQUARE:
		if hour >= float(h):
			out = SQUARE[h]
	return out


## People for the hour, standing, walking and at work round the middle of the square. `crowd` puts others in their place.
func _people(place: String, hour: float, crowd: Dictionary) -> Dictionary:
	var e: PeopleEars = people.get(&"ears")
	e.folk = []
	e.folk_n = 0
	e.folk_wide = 0
	e.towns = [{"id": "home", "pos": Vector3(20, 0, 20), "tier": "village", "size": "small", "bell": Vector3(20, 9, 20), "culture": ""}] if place == "square" else []
	if place != "square":
		return {}
	var row: Dictionary = crowd if not crowd.is_empty() else _row(hour)
	var hands: Array = row["hands"]
	for i in int(row["near"]) + hands.size():
		var a := Folk.new()
		a.eid = 200 + i * 3
		var turn := TAU * _rng.randf()
		if i < hands.size():
			a.work = hands[i][0]
			a.held_r = &"tool"
			a.pos = Vector3(cos(turn), 0, sin(turn)) * float(hands[i][1])
			a.t = _rng.randf() * 5.0
		else:
			a.pos = Vector3(cos(turn), 0, sin(turn)) * _rng.randf_range(4.0, 25.0)
			if i - hands.size() < int(row["walk"]):
				a.speed_now = 1.3
				a.way = Vector3(-sin(turn), 0, cos(turn)) * 1.3
		e.folk.append(a)
	e.folk_n = int(row["near"])
	e.folk_wide = maxi(int(row["wide"]), e.folk_n)
	e.folk_at = Vector3(6, 0, 4)
	return row


## `seconds` at `place` round `hour` (it lies in their middle); the clock runs as in play, 20 game minutes a real one.
func stay(place: String, hour: float, seconds: float, crowd := {}) -> Array:
	_on.clear()
	_facts(place, hour)
	var row := _people(place, hour, crowd)
	var e: PeopleEars = people.get(&"ears")
	var frames: Array = []
	var warm := 25.0                            # what sounded at the last place has gone, the new beds stand
	var n := int((seconds + warm) / STEP)
	var f := ws.facts
	for i in n:
		t += STEP
		f.hour = fposmod(hour + (i * STEP - warm - 0.5 * seconds) * 20.0 / 3600.0, 24.0)
		f.night = SoundFacts.night_of(f.hour)
		for a: Folk in e.folk:
			a.t += STEP
			if a.held_r == &"tool":
				a.pose_kind = a.work if fmod(a.t, HANDS_S[0] + HANDS_S[1]) < HANDS_S[0] else &""
			if a.way != Vector3.ZERO:                 # goes a while, stands a while
				a.speed_now = 1.3 if fmod(a.t + a.eid * 3.7, 45.0) < 20.0 else 0.0
			a.pos += a.way * STEP if a.speed_now > 0.0 else Vector3.ZERO
			if a.pos.length() > 25.0:
				a.way = -a.way
		if not row.is_empty() and _rng.randf() < float(row["doors"]) * STEP / 60.0:
			e.doors.append({"id": 1, "pos": Vector3(12, 0, 5).rotated(Vector3.UP, TAU * _rng.randf()), "in": true})
		for l: Node in [places, people, score]:
			l.call(&"tick", STEP, f)
		if i * STEP >= warm and i % KEEP == 0:
			frames.append([t, _now()])
	return frames


func _now() -> Array:
	var out: Array = []
	for i in range(_on.size() - 1, -1, -1):
		if float(_on[i][3]) <= t:
			_on.remove_at(i)
		elif float(_on[i][1]) > -90.0:
			out.append([_on[i][0], _on[i][1], false, _on[i][2]])
	for l: Object in places.get(&"loops"):
		if String(l.get(&"layer")) != "":
			var cue := String((places.get(&"rule") as PlacesRule).layers[String(l.get(&"layer"))].cue)
			out.append([cue, (l.get(&"player") as AudioStreamPlayer).volume_db + _own(cue), true, 0.0])
	for l: Dictionary in people.get(&"_loops"):
		if String(l["cue"]) != "" and float(l["lin"]) > 0.0:
			var p: AudioStreamPlayer3D = l["player"]
			out.append([String(l["cue"]), HeardGauge.falloff_db(p, p.global_position.distance_to(ws.facts.pos)) + _own(String(l["cue"])), true, 0.0])
	if score.sounding() and not score.now.is_empty():
		out.append([String(score.now["name"]), score._voices[score._on].player.volume_db + _own(String(score.now["name"])), false, 0.0])
	return out


## Hours of one place, the score alone: the share of the time with music. (Each second is one step.)
func music_share(place: String, hour: float, seconds: float) -> float:
	_facts(place, hour)
	var with := 0
	var n := int(seconds / 0.25)
	for i in n:
		score.tick(0.25, ws.facts)
		with += 1 if score.sounding() else 0
	return float(with) / n
