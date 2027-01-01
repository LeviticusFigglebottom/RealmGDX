extends Node
## The places: beds, wind and its gusts, rain and thunder, water, the birds and beasts round the listener, a town from
## afar, what a dungeon does in the dark, and the echo of the room one stands in. What sounds where is data
## (data/audio/places.json, PlacesRule); this file only plays it.
##
##   - Loops: at most rule.max_loops players. A place's share fades over seconds, so a border is walked, not cut; what the
##     wind does follows at once. Streams come from threads; nothing is read from the disk in a frame.
##   - Singers: somebody sings from one place, a few phrases with pauses, then somebody else elsewhere. When something
##     hunts they stop, and come back slowly. Calls go through the SoundBank's pool, so the mix desk and the gauge see them.
##   - Outside is the Ambience bus (its low pass closes behind walls), inside the SFX bus: rain on the roof, the hearth.
##     Both effects of the Ambience bus are the SpatialAcousticsDirector's, lent to this layer; its captions go on.
##   - Waterfalls stand where they are (falls_voice.gd): a broad crash near by, a low roar over the land, at most two at once.
## While this layer lives the old bed (WorldAudioBridge.set_biome_ambience) and NatureVoice's birds are silent.

## Lightning somewhere: how far (metres) and in which direction. The thunder follows by itself. A picture of the flash may
## listen to this, or say `strike()` when it makes its own.
signal struck(dist_m: float, dir: Vector3)

const THINK_S := 0.2
const STAY := 0.35                         # a loop that sounds stays until it is this part of the floor: no coming and going
const STAY_LOUDER := 1.4                   # and counts for so much more when only a few may sound: two of a loudness do not take turns
const LOOKS_S := 1.0                       # how often it looks for the world's other voices to take over from
const MANIFEST := "res://audio/place_sounds.json"
const CREATURES := "res://audio/creature_sounds.json"
const OUT_BUS := &"Ambience"
const IN_BUS := &"SFX"
const SILENT := 0.0004
const CAPTION_LEAST := 0.1                 # a layer softer than this is not worth a caption
const CAPTION_CALL_S := 4.0


class Loop extends RefCounted:
	var player: AudioStreamPlayer
	var layer := ""
	var weight := 0.0                      # the recipe's share: slow
	var weight_to := 0.0
	var pitch := 1.0
	var level := 0.0                       # what wind, hour and rain make of it: quick
	var level_to := 0.0


class Singer extends RefCounted:
	var call := ""
	var at := Vector3.ZERO
	var left := 0
	var wait := 0.0
	var pitch := 1.0
	var db := 0.0


var ws: WorldSound = null
var rule: PlacesRule = null
var place := ""                            # the recipe that sounds: a biome's id or "under:<kind>"
var air := ""                              # the row of `airs` of the room he is in (PlacesRule.air_of), "" as the kind sounds
var x: PackedFloat64Array = []             # the numbers of now (PlacesRule.NAMES)
var shut := 0.0
var hush := 0.0
var loops: Array[Loop] = []
var singers: Array[Singer] = []
var played: Array = []                     # the last calls [cue, place, s] (tests, the gauge)
var strikes := 0
var falls: FallsVoice = null
var _t := 0.0
var _think := 0.0
var _threshold := 0.0                      # s left of a step over a threshold: the old place goes quickly
var _next_room := 0.0                      # s left of a step from one room into the next
var _look := 0.0
var _own: Dictionary = {}                  # layers_of(place)
var _wants: Dictionary = {}                # layer -> amplitude without its weight
var _streams: Dictionary = {}              # path -> AudioStream, or null while a thread reads it
var _variants: Dictionary = {}             # a call's cue -> Array[StringName] that are ready
var _n := 0
var _rest := {"life": 3.0, "land": 9.0}
var _active := {"life": 0.0, "land": 0.0}
var _calls: Dictionary = {}
var _thunder: Array = []                   # [seconds till it is heard, km, direction]
var _next_flash := 1.0                     # in units of the mean time between two
var _reverb: AudioEffectReverb = null
var _lpf: AudioEffectLowPassFilter = null
var _room: AudioEffectReverb = null
var _own_fx: Array = []                    # [bus, effect] that this layer put there
var _director: SpatialAcousticsDirector = null
var _nature: NatureVoice = null
var _space := PackedFloat64Array([0.1, 0.5, 0.0, 0.0])     # size, damp, wet outside, wet in the room: as they are now
var _alone := 0                            # looks for a director that found none


func setup(p_ws: WorldSound) -> void:
	ws = p_ws
	rule = PlacesRule.new()
	AudioBuses.need([OUT_BUS, IN_BUS])
	if ws.bank != null:
		ws.bank.add_manifest(MANIFEST)
		ws.bank.add_manifest(CREATURES)
	if ws.bridge != null:
		ws.bridge.give_way_to_places(true)
	_t = 600.0 * NatureDesign.h2(ws.seed_val, 7, 5501)      # two journeys do not begin on the same gust
	_n = ws.seed_val & 0xFFFF
	for i in int(rule.rule.get("max_loops", 10)):
		var l := Loop.new()
		l.player = AudioStreamPlayer.new()
		l.player.name = "Loop%d" % i
		l.player.volume_db = -80.0
		add_child(l.player)
		loops.append(l)
	falls = FallsVoice.new()
	falls.name = "Falls"
	add_child(falls)
	falls.setup(rule, OUT_BUS)
	_take_room()


func _exit_tree() -> void:
	if ws != null and is_instance_valid(ws.bridge):
		ws.bridge.give_way_to_places(false)
	if is_instance_valid(_nature):
		_nature.places_sing = false
	if is_instance_valid(_director):
		_director.take_back_effects()
	for row: Array in _own_fx:
		var bus := AudioServer.get_bus_index(row[0])
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == row[1]:
				AudioServer.remove_bus_effect(bus, i)
	_own_fx.clear()
	for path: String in _streams:                        # a thread that still reads is waited for, or it leaks
		if _streams[path] == null:
			ResourceLoader.load_threaded_get(path)
	_streams.clear()


func tick(dt: float, f: SoundFacts) -> void:
	_t += dt
	_think -= dt
	_look -= dt
	_ease(dt, f)
	if _look <= 0.0:
		_look = LOOKS_S
		_take_over()
	if _think <= 0.0:
		_think = THINK_S
		_consider(f)
	_slew(dt)
	_fall(dt, f)
	_sing(dt, f)
	_storm(dt, f)
	_echo(dt, f)


# ------------------------------------------------------------------------------------------------ what is heard here
func _ease(dt: float, f: SoundFacts) -> void:
	var to := 0.0 if f.place == SoundFacts.DUNGEON else rule.shut_of(f.roof, f.walls)
	shut = lerpf(shut, to, 1.0 - exp(-dt / float(rule.rule.get("shut_s", 0.6))))
	var fear := maxf(f.danger, float(rule.rule.get("siege_hush", 0.5)) if f.siege else 0.0)      # a host before the gate: no bird sings
	hush = fear if fear > hush else move_toward(hush, fear, dt / float(rule.rule.get("hush_out_s", 75.0)))


static func place_of(f: SoundFacts) -> String:
	if f.place != SoundFacts.DUNGEON:
		return f.biome
	return "under:hollowbone" if f.dungeon_kind == "barrow" and f.dungeon_site < 0 else "under:" + f.dungeon_kind


func _consider(f: SoundFacts) -> void:
	var now := place_of(f)
	var now_air := rule.air_of(now, f.room)
	if now != place or now_air != air:
		_enter(now, now_air)
	x = rule.numbers_of(f, shut, hush, _t)
	var under := rule.is_under(place)
	var floor_ := float(rule.rule.get("floor", 0.03))
	var rows: Array = []
	var on: Dictionary = {}
	for l: Loop in loops:
		on[l.layer] = true
	_wants.clear()
	for key: String in _own:
		var g := rule.layer_level(key, x, f.season, f.weather, under) * rule.turn_of(place, key, f.season, x)
		var whole := g * float((_own[key] as Array)[0])
		if whole >= (floor_ * STAY if on.has(key) else floor_):
			_wants[key] = g
			rows.append([whole * (STAY_LOUDER if on.has(key) else 1.0), key])
	var most := mini(loops.size(), rule.most(x))
	if rows.size() > most:
		rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
		for i in range(most, rows.size()):
			_wants.erase(rows[i][1])
	for l: Loop in loops:
		if l.layer == "":
			continue
		var mine: Variant = _own.get(l.layer)
		l.weight_to = float((mine as Array)[0]) if mine != null and _wants.has(l.layer) else 0.0
		if mine != null:
			l.level_to = float(_wants.get(l.layer, l.level_to))
	_collect()
	for key: String in _wants:
		if not on.has(key) and _begin(key):
			break                                         # one a turn: a decoder is made in the frame that begins it
	_calls = rule.calls_now(place, x, f.season, f.weather, air)
	_active["life"] = 0.0
	_active["land"] = 0.0
	for key: String in _calls:
		_active[_choir(key)] += float(_calls[key])


func _enter(now: String, now_air := "") -> void:
	var first := place == ""
	if not first and rule.is_under(now) != rule.is_under(place):
		_threshold = 2.0 * float(rule.rule.get("fade_threshold_s", 1.6))
	if now == place:
		_next_room = 2.0 * float(rule.rule.get("fade_room_s", 3.0))
	place = now
	air = now_air
	_own = rule.layers_of(place, air)
	var lives := rule.calls_of(place, air)
	for key: String in lives:
		_ask_call((rule.calls[key] as PlacesRule.Row).cue)
	if not rule.is_under(place):
		for d: String in ["near", "mid", "far"]:
			_ask_call(StringName("pl_thunder_" + d))
	if not first:
		for i in range(singers.size() - 1, -1, -1):       # whoever does not live here has said his last
			if not lives.has(singers[i].call):
				singers.remove_at(i)


func _choir(key: String) -> String:
	return "land" if String((rule.calls[key] as PlacesRule.Row).spec.get("kind", "land")) == "land" else "life"


# ------------------------------------------------------------------------------------------------ streams, off the frame
func _path(cue: StringName) -> String:
	if ws.bank != null:
		var e := ws.bank.get_entry(cue)
		if not e.is_empty():
			return "res://audio/%s/%s.%s" % ["amb" if String(e["kind"]) == "amb" else "sfx", e["name"], e.get("ext", "mp3")]
	return "res://audio/amb/%s.ogg" % cue


func _ask(path: String) -> void:
	if not _streams.has(path) and ResourceLoader.exists(path):
		_streams[path] = null
		ResourceLoader.load_threaded_request(path, "", false, ResourceLoader.CACHE_MODE_REUSE)


func _ask_call(cue: StringName) -> void:
	if _variants.has(cue) or ws.bank == null:
		return
	_variants[cue] = [] as Array[StringName]
	for v: StringName in ws.bank.variants_of(cue):
		_ask(_path(v))


## Takes what the threads have read: at most two a turn, so that a new place costs no frame.
func _collect() -> void:
	var took := 0
	for path: String in _streams:
		if _streams[path] != null or took >= 2:
			continue
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var s := ResourceLoader.load_threaded_get(path) as AudioStream
		took += 1
		if s == null:
			push_warning("places: %s cannot be read" % path)
			_streams[path] = AudioStreamWAV.new()          # silence, once
			continue
		_streams[path] = s
		if path.contains("/amb/"):
			if s is AudioStreamOggVorbis:
				(s as AudioStreamOggVorbis).loop = true
			continue
		var name_ := StringName(path.get_file().get_basename())
		ws.bank.take_stream(name_, s, path)
		var base := SoundBank._base_cue_name(String(name_))
		for key: StringName in [base, name_]:
			if _variants.has(key):
				(_variants[key] as Array).append(name_)


# ------------------------------------------------------------------------------------------------ the loops
func _begin(key: String) -> bool:
	var free: Loop = null
	for l: Loop in loops:
		if l.layer == "":
			free = l
			break
	var row: PlacesRule.Row = rule.layers[key]
	var path := _path(row.cue)
	_ask(path)
	if free == null or _streams.get(path) == null:
		return false
	free.layer = key
	free.weight = 0.0
	free.weight_to = float((_own[key] as Array)[0])
	free.pitch = float((_own[key] as Array)[1])
	free.level = float(_wants[key])
	free.level_to = free.level
	var s: AudioStream = _streams[path]
	free.player.stream = s
	free.player.bus = IN_BUS if row.inside and not rule.is_under(place) else OUT_BUS
	free.player.pitch_scale = free.pitch
	free.player.volume_db = -80.0
	free.player.play()                                    # from its quiet joint: to seek in it costs milliseconds; the lengths differ, so none keeps step
	_tell(row.cue, free.player.bus)
	return true


func _slew(dt: float) -> void:
	_threshold -= dt
	_next_room -= dt
	var fade := dt / float(rule.rule.get("fade_threshold_s" if _threshold > 0.0 else ("fade_room_s" if _next_room > 0.0 else "fade_s"), 4.0))
	var follow := 1.0 - exp(-dt / float(rule.rule.get("follow_s", 0.7)))
	for l: Loop in loops:
		if l.layer == "":
			continue
		l.weight = move_toward(l.weight, l.weight_to, fade)
		l.level += (l.level_to - l.level) * follow
		var a := l.weight * l.level
		if l.weight_to <= 0.0 and a <= SILENT:
			l.player.stop()
			l.player.stream = null
			l.layer = ""
			continue
		l.player.volume_db = linear_to_db(maxf(a, 0.0001))


## The falls near him. Their two files are asked for when the first fall comes into his country, not before.
func _fall(dt: float, f: SoundFacts) -> void:
	if x.is_empty() or f.falls.is_empty() and falls.heard().is_empty():
		return
	var s: Array[AudioStream] = []
	var g: Array[float] = []
	var under := rule.is_under(place)
	for key: String in [FallsVoice.NEAR, FallsVoice.FAR]:
		var path := _path((rule.layers[key] as PlacesRule.Row).cue)
		if not _streams.has(path):
			_ask(path)
		s.append(_streams.get(path) as AudioStream)
		g.append(0.0 if under else rule.layer_level(key, x, f.season, f.weather, false))
	if s.has(null):
		_collect()
	var was := falls.heard()
	falls.tick(dt, f, Vector2(g[0], g[1]), s[0], s[1])
	if falls.heard().size() > was.size():
		_tell((rule.layers[FallsVoice.FAR] as PlacesRule.Row).cue, OUT_BUS)


## The gauge that logs what a session plays listens to the bank; the loops are told to it as they begin.
func _tell(cue: StringName, bus: StringName) -> void:
	if ws.bank != null:
		ws.bank.sound_played.emit({"ok": true, "mode": &"loop", "cue": cue, "resolved_name": cue, "source": "disk", "path": _path(cue), "bus": bus,
			"slot": ws.facts.slot, "playing": true, "caption_emitted": false})


# ------------------------------------------------------------------------------------------------ who sings
func _u(k: int) -> float:
	return NatureDesign.h2(_n, k, ws.seed_val + 5507)


static func _between(a: Variant, u: float) -> float:
	return lerpf(float((a as Array)[0]), float((a as Array)[1]), u)


func _sing(dt: float, f: SoundFacts) -> void:
	if f.talking:                                         # nobody sings into somebody's words
		return
	for i in range(singers.size() - 1, -1, -1):
		var s := singers[i]
		s.wait -= dt
		if s.wait > 0.0:
			continue
		if s.left <= 0 or not _calls.has(s.call) or s.at.distance_to(f.pos) > 90.0 or _shies(s, f):      # done, or it is no time to sing
			singers.remove_at(i)
			continue
		s.left -= 1
		_n += 1
		var spec: Dictionary = (rule.calls[s.call] as PlacesRule.Row).spec
		s.wait = 2.5 + _between(spec.get("gap", [2, 5]), _u(1))
		_call((rule.calls[s.call] as PlacesRule.Row).cue, s.at, s.db + lerpf(-3.0, 0.0, _u(2)), s.pitch * lerpf(0.985, 1.015, _u(3)), 90.0)
	for choir: String in ["life", "land"]:
		var a := float(_active[choir])
		if a <= 0.0:
			continue
		var want := int(PlacesRule.curve(rule.c["singers"], a)) if choir == "life" else 1
		if _busy(choir) >= want:
			continue
		_rest[choir] = float(_rest[choir]) - dt * minf(a, float(rule.rule.get("activity_max", 3.0)))
		if float(_rest[choir]) > 0.0:
			continue
		_n += 1
		_rest[choir] = _between(rule.rule.get(choir + "_rest_s", [6, 14]), _u(4))
		_choose(choir, a, f)


## He has walked up to it. A stag that roars eight metres from him and is not there is a ghost; so it holds its tongue, as a stag would.
func _shies(s: Singer, f: SoundFacts) -> bool:
	if _choir(s.call) != "life":
		return false
	var least := float(((rule.calls[s.call] as PlacesRule.Row).spec.get("dist", [10, 30]) as Array)[0])
	return Vector2(s.at.x - f.pos.x, s.at.z - f.pos.z).length() < least * float(rule.rule.get("shy", 0.0))


func _busy(choir: String) -> int:
	var n := 0
	for s: Singer in singers:
		n += 1 if _choir(s.call) == choir else 0
	return n


func _choose(choir: String, whole: float, f: SoundFacts) -> void:
	var left := whole * _u(5)
	for key: String in _calls:
		if _choir(key) != choir:
			continue
		left -= float(_calls[key])
		if left > 0.0:
			continue
		var row: PlacesRule.Row = rule.calls[key]
		if (_variants.get(row.cue, []) as Array).is_empty():
			return                                        # not read yet: somebody else, later
		var a := TAU * _u(6)
		var d := _between(row.spec.get("dist", [10, 30]), _u(7))
		var s := Singer.new()
		s.call = key
		s.at = f.pos + Vector3(cos(a) * d, 1.5 + _between(row.spec.get("up", [0, 2]), _u(8)), sin(a) * d)
		s.left = roundi(_between(row.spec.get("phrases", [1, 1]), _u(9)))
		s.pitch = lerpf(0.93, 1.08, _u(10))                # this one's own voice
		s.db = float(row.spec.get("db", 0.0))
		singers.append(s)
		return


func _call(cue: StringName, at: Vector3, db: float, pitch: float, reach: float) -> void:
	var ready: Array = _variants.get(cue, [])
	if ready.is_empty() or ws.bank == null:
		return
	var v: StringName = ready[mini(int(_u(11) * ready.size()), ready.size() - 1)]
	db += float(rule.rule.get("call_db", 0.0)) + linear_to_db(maxf(PlacesRule.curve(rule.c["shut_gain"], x[PlacesRule.X_SHUT]), 0.001))
	played.append([v, at, _t])
	if played.size() > 24:
		played.pop_front()
	ws.bank.play_3d(v, at, OUT_BUS, ws.seed_val + _n, ws.facts.slot, pitch, db, reach)


# ------------------------------------------------------------------------------------------------ thunder
func _storm(dt: float, f: SoundFacts) -> void:
	for i in range(_thunder.size() - 1, -1, -1):
		_thunder[i][0] -= dt
		if float(_thunder[i][0]) <= 0.0:
			var th: Dictionary = rule.rule.get("thunder", {})
			var km := float(_thunder[i][1])
			var cue := &"pl_thunder_near" if km < float(th.get("near_km", 1.2)) else (&"pl_thunder_mid" if km < float(th.get("mid_km", 4.0)) else &"pl_thunder_far")
			_n += 1
			_call(cue, f.pos + (_thunder[i][2] as Vector3) * 3.0 + Vector3.UP * 1.5, float(th.get("db", 0.0)) - 0.9 * km, lerpf(0.94, 1.05, _u(12)), 90.0)
			_thunder.remove_at(i)
	if f.lightning <= 0.0 or rule.is_under(place):
		return
	var t: Dictionary = rule.rule.get("thunder", {})
	var w: Dictionary = t.get("weather", {})
	var a_minute := PlacesRule.curve(rule.c["a_minute"], f.lightning) * float(w.get(f.weather, w.get("*", 1.0)))
	_next_flash -= dt * a_minute / 60.0
	if _next_flash > 0.0:
		return
	_n += 1
	_next_flash = -log(maxf(1.0 - _u(13), 0.02))             # as flashes come: at random, not by the clock
	var skew := PlacesRule.curve(rule.c["skew"], f.lightning)
	var km := _between(t.get("km", [0.3, 9.0]), pow(_u(14), skew))
	strike(km * 1000.0, Vector3(cos(TAU * _u(15)), 0.35, sin(TAU * _u(15))).normalized())


## Lightning at `dist_m`: seen at once, heard when the sound has come.
func strike(dist_m: float, dir: Vector3) -> void:
	strikes += 1
	var km := dist_m / 1000.0
	_thunder.append([km / float((rule.rule.get("thunder", {}) as Dictionary).get("sound_km_s", 0.34)), km, dir])
	struck.emit(dist_m, dir)


# ------------------------------------------------------------------------------------------------ the room's echo, the wall
func _take_room() -> void:
	var bus := AudioServer.get_bus_index(IN_BUS)
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectReverb:
			_room = AudioServer.get_bus_effect(bus, i)
	if _room == null:
		_room = AudioEffectReverb.new()
		_room.wet = 0.0
		_room.dry = 1.0
		AudioServer.add_bus_effect(bus, _room)
		_own_fx.append([IN_BUS, _room])


func _own_outside() -> void:                              # nobody lends them (a test, a scene without the HUD)
	_lpf = AudioEffectLowPassFilter.new()
	_lpf.cutoff_hz = 20000.0
	_reverb = AudioEffectReverb.new()
	_reverb.wet = 0.0
	_reverb.dry = 1.0
	for fx: AudioEffect in [_lpf, _reverb]:
		AudioServer.add_bus_effect(AudioServer.get_bus_index(OUT_BUS), fx)
		_own_fx.append([OUT_BUS, fx])


func _take_over() -> void:
	var host := ws.host
	if host != null and _nature == null:
		var world: Variant = host.get(&"world")
		if world is Object and is_instance_valid(world) and (world as Object).get(&"nature_voice") is NatureVoice:
			_nature = (world as Object).get(&"nature_voice")
			_nature.places_sing = true
	elif not is_instance_valid(_nature):
		_nature = null
	if _lpf != null:
		return
	var hud: Variant = host.get(&"hud_orchestrator") if host != null else null
	if hud is Object and is_instance_valid(hud) and (hud as Object).get(&"acoustics_director") is SpatialAcousticsDirector:
		_director = (hud as Object).get(&"acoustics_director")
		_director.heard_fn = hears
		var fx := _director.lend_effects()
		_lpf = fx[0]
		_reverb = fx[1]
	else:
		_alone += 1
		if _alone > 4 or host == null:
			_own_outside()


func _echo(dt: float, f: SoundFacts) -> void:
	if _reverb == null or _room == null or x.is_empty():
		return
	var rooms: Dictionary = rule.doc.get("rooms", {})
	var part: Dictionary = rooms.get("sfx_part", {})
	var e: Array = rule.recipe(place).get("echo", [0.05, 0.2])
	var wet := float(e[0])
	var size := float(e[1])
	var damp := float((rooms.get("open", {}) as Dictionary).get("damp", 0.55))
	var in_room := wet * float(part.get("open", 0.3))
	if rule.is_under(place):
		var u: Dictionary = rooms.get("under", {})
		size = clampf(size * PlacesRule.curve(rule.c["under.size"], f.room_m), 0.0, 1.0)
		wet = wet * PlacesRule.curve(rule.c["under.wet"], f.room_m)
		damp = float(u.get("damp", 0.35))
		in_room = wet * float(part.get("under", 0.8))
	elif shut > 0.02:
		var h: Dictionary = rooms.get("house", {})
		var hs := PlacesRule.curve(rule.c["house.size"], f.room_m)
		var hw := PlacesRule.curve(rule.c["house.wet"], f.room_m)
		in_room = lerpf(in_room, hw * float(part.get("house", 0.9)), shut)
		wet = lerpf(wet, 0.03, shut)
		size = lerpf(size, hs, shut)
		damp = lerpf(damp, float(h.get("damp", 0.6)), shut)
	var k := 1.0 - exp(-dt / float(rooms.get("slew_s", 0.8)))
	_space[0] += (size - _space[0]) * k
	_space[1] += (damp - _space[1]) * k
	_space[2] += (wet - _space[2]) * k
	_space[3] += (in_room - _space[3]) * k
	for row: Array in [[_reverb, _space[2]], [_room, _space[3]]]:
		var r: AudioEffectReverb = row[0]
		if absf(r.wet - float(row[1])) + absf(r.room_size - _space[0]) + absf(r.damping - _space[1]) > 0.004:
			r.wet = float(row[1])
			r.dry = 1.0
			r.room_size = _space[0]
			r.damping = _space[1]
	var cut := minf(pow(10.0, PlacesRule.curve(rule.c["shut_cut_log"], shut)), 20400.0)
	if absf(_lpf.cutoff_hz - cut) > cut * 0.01:
		_lpf.cutoff_hz = cut


## Whether what a caption of the environment tells of is heard now (data/audio/places.json, captions): one of its layers
## sounds, or one of its calls began a moment ago. A key without a row there is not ours to judge.
func hears(key: StringName) -> bool:
	var doc: Dictionary = rule.doc.get("captions", {})
	if not doc.has(String(key)):
		return true
	var spec: Dictionary = doc[String(key)]
	for l: Loop in loops:
		if (spec.get("layers", []) as Array).has(l.layer) and l.weight * l.level >= CAPTION_LEAST:
			return true
	for row_: Array in played:
		if _t - float(row_[2]) < CAPTION_CALL_S:
			for head: String in spec.get("cues", []):
				if String(row_[0]).begins_with(head):
					return true
	return false


## For the gauge and the tests.
func row() -> Dictionary:
	var on: Dictionary = {}
	for l: Loop in loops:
		if l.layer != "":
			on[l.layer] = snappedf(linear_to_db(maxf(l.weight * l.level, 0.0001)), 0.1)
	return {"place": place, "air": air, "loops": on, "singers": singers.map(func(s: Singer) -> String: return s.call), "shut": snappedf(shut, 0.01), "hush": snappedf(hush, 0.01),
		"falls": falls.row(), "wet": snappedf(_space[2], 0.01), "room_wet": snappedf(_space[3], 0.01)}
