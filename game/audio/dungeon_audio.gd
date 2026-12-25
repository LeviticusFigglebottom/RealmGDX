class_name DungeonAudio
extends Node3D
## Everything the dungeon sounds like. Four layers:
##  - Music and ambience beds per area, chosen by where the listener stands. Each crossfades;
##    a track you leave remembers where it was and resumes there when you come back.
##  - Positioned loops pinned to things (fires, water, flies, sleepers, the praying priest),
##    paused when you are out of earshot so only the near ones cost anything.
##  - One-shots from a small pool of 3D players (play()); names with _1, _2.. variants pick one.
##  - The player's footsteps and landings (step(), land()), non-positional.
## Which files loop comes from audio/sounds.json, the list tools/audio/gen_audio.py makes them from.

const LIST := "res://audio/sounds.json"
const FOLDER := {"music": "music", "amb": "amb", "loop": "sfx", "sfx": "sfx"}
const FADE := 2.5                      # seconds for a bed or track to cross over
const POOL := 32
const MUSIC_DB := -9.0
const AMB_DB := -6.0

var _streams := {}                     # name -> Array[AudioStream] (variants)
var _zones: Array = []                 # [{lo: Vector3, hi: Vector3, amb, music}] in scene metres, first match wins
var _listener: Callable
var _beds := {}                        # name -> AudioStreamPlayer (music and amb), each with a fade target
var _music_pos := {}                   # track -> where it was left
var _music := &""
var _amb := &""
var music_on := true               # false: a music director above this one plays the score (the inn's world HUD); beds only
var bed_gain: Dictionary = {}     # bed's name -> its share, 1 when it is not told (the inn's murmur by how many guests are there)
var _loops: Array = []                 # [{player, range}]
var _pool: Array[AudioStreamPlayer3D] = []
var _next := 0
var _last := {}                        # name -> time last played (throttle)
var _steps: AudioStreamPlayer
var _cull_t := 0.0
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_SYS_DIAG, RealmRng.hash_string("dungeon_audio"))


## P1 perf: starts loading every sound on worker threads (ResourceLoader.load_threaded_request), so setup()'s load()
## calls find them done. The launcher's staged inn build calls it a few frames before the inn's audio step.
static func prefetch() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	if not (doc is Dictionary):
		return
	for e: Dictionary in (doc as Dictionary).get("sounds", []):
		var path := "res://audio/%s/%s.mp3" % [FOLDER[e.kind], e.name]
		if ResourceLoader.exists(path) and not ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path, "", false, ResourceLoader.CACHE_MODE_REUSE)


func setup(zones: Array, listener: Callable) -> void:
	_zones = zones
	_listener = listener
	_buses()
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(LIST)).sounds
	for e: Dictionary in list:
		var path := "res://audio/%s/%s.mp3" % [FOLDER[e.kind], e.name]
		if not ResourceLoader.exists(path):
			continue
		var s: AudioStream = load(path)
		if s is AudioStreamMP3:
			(s as AudioStreamMP3).loop = e.kind != "sfx"
		var base: String = e.name
		var cut := base.rfind("_")
		if cut > 0 and base.substr(cut + 1).is_valid_int():
			base = base.left(cut)              # rat_squeak_2 -> a variant of rat_squeak
		if not _streams.has(base):
			_streams[base] = []
		_streams[base].append(s)
	for i in POOL:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool.append(p)
	_steps = AudioStreamPlayer.new()
	_steps.bus = &"SFX"
	_steps.max_polyphony = 3
	add_child(_steps)


## The mix: music, ambience and effects on their own buses; effects through a stone-room reverb.
func _buses() -> void:
	if AudioBuses.need([&"Music", &"Ambience", &"SFX"]).has(&"SFX"):
		var rv := AudioEffectReverb.new()
		rv.room_size = 0.62
		rv.damping = 0.45
		rv.wet = 0.16
		rv.dry = 1.0
		rv.spread = 0.8
		AudioServer.add_bus_effect(AudioServer.get_bus_index(&"SFX"), rv)


func has(name: StringName) -> bool:
	return _streams.has(name)


func _pick(name: StringName) -> AudioStream:
	var v: Array = _streams.get(name, [])
	return _rng.next_pick(v) as AudioStream if not v.is_empty() else null


## A one-shot at a point. Skipped beyond reach, and repeats of one name are spaced a little.
func play(name: StringName, at: Vector3, db := 0.0, reach := 18.0, spacing := 0.06) -> void:
	var s := _pick(name)
	if s == null or at.distance_to(_listener.call()) > reach:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name, -10.0)) < spacing:
		return
	_last[name] = now
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.global_position = at
	p.volume_db = db
	p.unit_size = 2.0
	p.max_distance = reach
	p.pitch_scale = _rng.next_range(0.92, 1.08)
	p.play()


## A loop pinned at a point (or riding on a node, if parent is given).
func loop(name: StringName, at: Vector3, db := 0.0, reach := 14.0, parent: Node3D = null) -> void:
	var s := _pick(name)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.bus = &"SFX"
	p.volume_db = db
	p.unit_size = 2.0
	p.max_distance = reach
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	if parent:
		parent.add_child(p)
		p.position = at
	else:
		add_child(p)
		p.global_position = at
	p.stream_paused = true
	p.play(_rng.next_f01() * s.get_length())      # not all in step
	p.stream_paused = true
	_loops.append({player = p, range = reach})


## A footstep on a surface: wood, stone, dirt or water.
func step(surface: StringName, db := 0.0) -> void:
	var s := _pick(StringName("step_" + surface))
	if s == null:
		return
	_steps.stream = s
	_steps.volume_db = db - 4.0
	_steps.pitch_scale = _rng.next_range(0.9, 1.1)
	_steps.play()


func land(surface: StringName) -> void:
	var s := _pick(&"land_wood" if surface == &"wood" else &"land_stone")
	if surface == &"water":
		s = _pick(&"splash")
	if s:
		_steps.stream = s
		_steps.volume_db = -2.0
		_steps.pitch_scale = _rng.next_range(0.95, 1.05)
		_steps.play()


func _process(delta: float) -> void:
	if not _listener.is_valid():
		return
	var at: Vector3 = _listener.call()
	var zone := _zone_at(at)
	_set_bed(&"_music", zone.get("music", &"") if music_on else &"", &"Music", MUSIC_DB)
	_set_bed(&"_amb", zone.get("amb", &""), &"Ambience", AMB_DB)
	for p: AudioStreamPlayer in _beds.values():
		var want: float = float(p.get_meta(&"want")) * float(bed_gain.get(p.get_meta(&"name"), 1.0))
		var lin := move_toward(db_to_linear(p.volume_db), want, delta / FADE)
		p.volume_db = linear_to_db(maxf(lin, 0.0001))
		if lin <= 0.0002 and p.playing:
			if p.bus == &"Music":
				_music_pos[p.get_meta(&"name")] = p.get_playback_position()
			p.stop()
	_cull_t -= delta
	if _cull_t <= 0.0:
		_cull_t = 0.4
		for l: Dictionary in _loops:
			var p: AudioStreamPlayer3D = l.player
			p.stream_paused = p.global_position.distance_to(at) > float(l.range) + 1.0


func _zone_at(at: Vector3) -> Dictionary:
	for z: Dictionary in _zones:
		var lo: Vector3 = z.lo
		var hi: Vector3 = z.hi
		if at.x >= lo.x and at.x <= hi.x and at.y >= lo.y and at.y <= hi.y and at.z >= lo.z and at.z <= hi.z:
			return z
	return {}


## Fade the layer's current bed out and the named one in (music resumes where it was left).
func _set_bed(layer: StringName, name: StringName, bus: StringName, db: float) -> void:
	var current: StringName = _music if layer == &"_music" else _amb
	if name == current:
		return
	if layer == &"_music":
		_music = name
	else:
		_amb = name
	for p: AudioStreamPlayer in _beds.values():
		if p.bus == bus:
			p.set_meta(&"want", 0.0)
	if name == &"":
		return
	var p: AudioStreamPlayer = _beds.get(name)
	if p == null:
		var s := _pick(name)
		if s == null:
			return
		p = AudioStreamPlayer.new()
		p.stream = s
		p.bus = bus
		p.volume_db = -80.0
		p.set_meta(&"name", name)
		add_child(p)
		_beds[name] = p
	p.set_meta(&"want", db_to_linear(db))
	if not p.playing:
		p.play(float(_music_pos.get(name, 0.0)))
