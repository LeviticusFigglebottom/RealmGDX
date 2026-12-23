class_name HeardGauge
extends Node
## What a player hears, written down: every AudioStreamPlayer (plain, 2D, 3D) under the tree is watched from the moment
## it enters it, and each sound it starts is one row: cue or file, where it comes from (disk, procedural), bus, volume,
## and for a placed one the distance and the level left of it at the listener. Nobody has to listen.
##
##   var g := HeardGauge.mount(tree, "user://heard.jsonl")
##   g.host = living_valley                 # optional: where and when (SoundFacts), the bank, the directors
##   g.mark("inn", "common room")           # from here on a new scene; the last one is summed up
##   var sums := g.finish()                 # Array of summaries, one a scene, also written to the JSONL
##
## Level: the player's own volume, the engine's falling off with distance (AudioStreamPlayer3D's three models, unit_size,
## max_db, the straight fade to max_distance), every bus on the way to Master, and the file's own loudness (LUFS out of
## file_levels.json, else the RMS of a WAV's samples). An estimate: reverb, filters, panning and masking are left out.
##
## A sound "played" at -79 dB or less, on a muted bus or that never comes above it is SILENT and listed apart. A sound above
## that but out of a placed sound's max_distance for its whole life is BEYOND: a voice spent on nothing. One that is
## in reach but under AUDIBLE_DB at the listener is FAINT: it runs, and is not counted as heard. Checks that run headless mute Master
## themselves; that mute is no player's, so headless it is left out (`count_master_mute` = true counts it).
##
## Seen besides: a voice taken away from a sound that had not ended (`stolen`, pools steal in turn), requests the bank
## threw away for coming too soon (`throttled`), streams made or read in the frame that wanted them (`cold`), what the
## music and weather directors ask for and does not sound (`wanted`), captions that tell of a sound while none sounds.

const SILENT_DB := -79.0
const AUDIBLE_DB := -62.0             # LUFS at the listener; under it a sound is lost in a quiet room
const LEVELS := "res://tools/audio/file_levels.json"
const PLACE_S := 0.5
const CAP_WORDS := {"rain": "rain", "Rain": "rain", "thunder": "storm", "Crickets": "crickets", "birdsong": "birds", "Blizzard": "blizzard",
	"gale": "blizzard", "sand": "sandstorm", "drips": "drip", "Hearth": "fire_hearth"}


class Voice:
	var node: Node = null
	var kind := 0                       # 0 plain, 1 3D, 2 2D
	var row: Dictionary = {}            # the sound it plays now ({} none)
	var stream: AudioStream = null
	var last_pos := 0.0
	var age := 0.0
	var ends := INF                     # seconds of life the sound has (one-shots)
	var top := -200.0                   # loudest it got at the listener
	var sum := 0.0                      # of level * time, while sounding
	var span := 0.0
	var gain_top := -200.0              # loudest gain without the file's own level: tells silent from quiet
	var was_on := false
	var near := INF                     # its distances in this scene
	var far := 0.0
	var reached := true                 # a placed one: ever within its max_distance


var host: Node = null:                    # LivingValley or another scene; duck typed
	set(v):
		host = v
		_find_banks()
var facts: SoundFacts = null
var count_master_mute := false
var scene := "start"
var place := ""
var rows: Array[Dictionary] = []          # every sound of this scene that has ended or been summed
var sums: Array[Dictionary] = []
var out: FileAccess = null
var trace_s := 0.0                        # so often everything that sounds is kept with its level at the ear (0: not): `trace`
var trace: Array = []                     # [[t, [[cue, level, loop, began], ...]], ...], as day_rule.gd reads it; mark() empties it

var _trace_wait := 0.0
var _voices: Dictionary = {}              # instance id -> Voice
var _levels: Dictionary = {}              # file name -> LUFS
var _wav_db: Dictionary = {}              # stream instance id -> dB
var _bus_db: Dictionary = {}              # bus -> dB to Master (once a frame)
var _t := 0.0                             # seconds since mount
var _scene_t := 0.0
var _place_wait := 0.0
var _live_t := 0.0
var _live_sum := 0.0
var _live_max := 0
var _quiet := 0.0
var _quiet_max := 0.0
var _quiet_at := ""
var _no_event := 0.0
var _no_event_max := 0.0
var _music2 := 0.0
var _music_s := 0.0
var _stolen: Array[Dictionary] = []
var _wanted: Dictionary = {}              # "music wilderness_travel" -> seconds asked for and not heard
var _captions: Dictionary = {}            # caption -> {n, silent}
var _banks: Dictionary = {}               # SoundBank -> {seq, got, cache}
var _throttled := 0
var _asked := 0                           # requests the banks counted, and how many of them they played
var _got := 0
var _cold: Dictionary = {}                # cache key -> times it was made or read on the main thread
var _by_receipt: Dictionary = {}          # player id -> receipts this frame
var _own_us := 0
var _frames := 0


static func mount(tree: SceneTree, path := "") -> HeardGauge:
	var g := HeardGauge.new()
	g.name = "HeardGauge"
	if path != "":
		g.out = FileAccess.open(path, FileAccess.WRITE)
	tree.root.add_child(g)
	return g


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000                  # after everybody who plays


func _enter_tree() -> void:
	if _levels.is_empty() and FileAccess.file_exists(LEVELS):
		_levels = (JSON.parse_string(FileAccess.get_file_as_string(LEVELS)) as Dictionary).get("lufs", {})
	get_tree().node_added.connect(_on_added)
	get_tree().node_removed.connect(_on_removed)
	for cls: String in ["AudioStreamPlayer", "AudioStreamPlayer3D", "AudioStreamPlayer2D"]:      # those that were there before
		for n: Node in get_tree().root.find_children("*", cls, true, false):
			_on_added(n)
	for n: Node in get_tree().root.find_children("*", "SoundBank", true, false):
		_bank(n as SoundBank)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_added)
	get_tree().node_removed.disconnect(_on_removed)
	for b: Variant in _banks:
		if is_instance_valid(b) and (b as SoundBank).sound_played.is_connected(_on_receipt):
			(b as SoundBank).sound_played.disconnect(_on_receipt)
			(b as SoundBank).caption_emitted.disconnect(_on_caption)


func _on_added(n: Node) -> void:
	if n is SoundBank:
		_bank(n as SoundBank)
	elif (n is AudioStreamPlayer or n is AudioStreamPlayer3D or n is AudioStreamPlayer2D) and not _voices.has(n.get_instance_id()):
		var v := Voice.new()
		v.node = n
		v.kind = 1 if n is AudioStreamPlayer3D else (2 if n is AudioStreamPlayer2D else 0)
		_voices[n.get_instance_id()] = v


func _on_removed(n: Node) -> void:
	var v := _voices.get(n.get_instance_id()) as Voice
	if v != null:
		_end(v, "left the tree")
		_voices.erase(n.get_instance_id())


func _find_banks() -> void:
	if host != null and host.get(&"sound_bank") is SoundBank:
		_bank(host.get(&"sound_bank") as SoundBank)


func _bank(b: SoundBank) -> void:
	if _banks.has(b):
		return
	_banks[b] = {"seq": _seq_of(b), "got": 0, "cache": b._stream_cache.size(), "keys": b._stream_cache.keys()}
	b.sound_played.connect(_on_receipt)
	b.caption_emitted.connect(_on_caption)


static func _seq_of(b: SoundBank) -> int:
	var n := 0
	for s: Variant in b._slot_seq:
		n += int(b._slot_seq[s])
	return n


# ------------------------------------------------------------------ the level at the listener

func ear() -> Vector3:
	var vp := get_viewport()
	var l := vp.get_audio_listener_3d() if vp != null else null
	if l != null:
		return l.global_position
	var c := vp.get_camera_3d() if vp != null else null
	if c != null:
		return c.global_position
	return facts.pos + Vector3.UP * 1.6 if facts != null else Vector3.ZERO


## Gain of a placed sound by distance, as AudioStreamPlayer3D has it (scene/3d/audio_stream_player_3d.cpp).
static func falloff_db(p: AudioStreamPlayer3D, d: float) -> float:
	var a := 0.0
	match p.attenuation_model:
		AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE:
			a = linear_to_db(1.0 / (d / p.unit_size + 0.00001))
		AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE:
			a = linear_to_db(1.0 / (d / p.unit_size * (d / p.unit_size) + 0.00001))
		AudioStreamPlayer3D.ATTENUATION_LOGARITHMIC:
			a = -20.0 * log(d / p.unit_size + 0.00001)
	a = minf(a + p.volume_db, p.max_db)
	if p.max_distance > 0.0:
		a += linear_to_db(maxf(0.0, 1.0 - d / p.max_distance)) if d < p.max_distance else -200.0
	return a


## Every bus from `bus` to Master; -200 when one of them is muted.
func bus_db(bus: StringName) -> float:
	if _bus_db.has(bus):
		return _bus_db[bus]
	var i := AudioServer.get_bus_index(bus)
	i = maxi(i, 0)
	var a := 0.0
	for _k in 16:
		if AudioServer.is_bus_mute(i) and (i > 0 or count_master_mute or DisplayServer.get_name() != "headless"):
			a = -200.0
			break
		a += AudioServer.get_bus_volume_db(i)
		if i == 0:
			break
		i = maxi(AudioServer.get_bus_index(AudioServer.get_bus_send(i)), 0)
	_bus_db[bus] = a
	return a


func own_db(s: AudioStream) -> float:
	if s == null:
		return -200.0
	var f := s.resource_path.get_file()
	if _levels.has(f):
		return float(_levels[f])
	if s is AudioStreamWAV and (s as AudioStreamWAV).format == AudioStreamWAV.FORMAT_16_BITS:
		var id := s.get_instance_id()
		if not _wav_db.has(id):
			var d := (s as AudioStreamWAV).data
			var n := d.size() / 2
			var step := maxi(1, n / 8000)
			var e := 0.0
			var c := 0
			for k in range(0, n, step):
				var x := d.decode_s16(k * 2) / 32768.0
				e += x * x
				c += 1
			_wav_db[id] = 10.0 * log(maxf(e / maxi(c, 1), 1e-12)) / log(10.0)
		return _wav_db[id]
	return -20.0


# ------------------------------------------------------------------ one frame

func _process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_t += dt
	_scene_t += dt
	_bus_db.clear()
	_place_wait -= dt
	if _place_wait <= 0.0:
		_place_wait = PLACE_S
		_read_place()
	var at := ear()
	var live := 0
	var music := 0
	var events := 0
	_trace_wait -= dt
	var keep := trace_s > 0.0 and _trace_wait <= 0.0
	var kept: Array = []
	for id: int in _voices.keys():
		var v := _voices[id] as Voice
		if not is_instance_valid(v.node):
			_voices.erase(id)
			continue
		_watch(v, dt, at)
		if v.row.is_empty() or not v.was_on:
			continue
		var level: float = v.row["_now"]
		if keep and level > -90.0:
			kept.append([String(v.row["cue"]), snappedf(level, 0.1), bool(v.row["loop"]), float(v.row["t"])])
		if level > AUDIBLE_DB:
			live += 1
			if String(v.row["bus"]) == "Music":
				music += 1
			if not bool(v.row["loop"]):
				events += 1
	if keep:
		_trace_wait += trace_s
		if _trace_wait < 0.0:                                # a long frame: no catching up
			_trace_wait = trace_s
		trace.append([snappedf(_t, 0.01), kept])
	_live_sum += live * dt
	_live_t += dt
	_live_max = maxi(_live_max, live)
	_music_s += dt if music > 0 else 0.0
	_music2 += dt if music > 1 else 0.0
	_quiet = 0.0 if live > 0 else _quiet + dt
	if _quiet > _quiet_max:
		_quiet_max = _quiet
		_quiet_at = _where()
	_no_event = 0.0 if events > 0 else _no_event + dt
	_no_event_max = maxf(_no_event_max, _no_event)
	_look_at_banks()
	_by_receipt.clear()
	_look_at_directors(dt)
	_frames += 1
	_own_us += Time.get_ticks_usec() - t0


func _watch(v: Voice, dt: float, at: Vector3) -> void:
	var n := v.node
	var playing: bool = n.get(&"playing")
	var s := n.get(&"stream") as AudioStream
	var pos: float = n.call(&"get_playback_position") if playing else 0.0
	if not v.row.is_empty():
		# Another sound on the same voice, or the same from its beginning again, before the old one had ended.
		var again := playing and not bool(v.row["loop"]) and pos < v.last_pos - 0.05
		var other := playing and s != v.stream
		if other or again or int(_by_receipt.get(n.get_instance_id(), 0)) > 0 and v.age > 0.0:
			var left := v.ends - v.age
			if bool(v.row["loop"]) or left > 0.05:
				_end(v, "stolen" if String(n.name).begins_with("Pool") or bool(v.row.get("pooled", false)) else "cut")
			else:
				_end(v, "ended")
		elif not playing:
			_end(v, "ended" if not bool(v.row["loop"]) and v.age >= v.ends - 0.3 else "stopped")
	if playing and v.row.is_empty():
		_begin(v, s)
	if v.row.is_empty():
		return
	v.last_pos = pos
	var on: bool = n.can_process() and not bool(n.get(&"stream_paused"))
	v.was_on = on
	if not on:
		return
	v.age += dt
	var gain: float = n.get(&"volume_db")
	if v.kind == 1:
		var p := n as AudioStreamPlayer3D
		var d := p.global_position.distance_to(at)
		v.near = minf(v.near, d)
		v.far = maxf(v.far, d)
		v.reached = v.reached or p.max_distance <= 0.0 or d < p.max_distance or gain <= SILENT_DB
		gain = falloff_db(p, d) if gain > SILENT_DB else -200.0
	elif gain <= SILENT_DB:
		gain = -200.0
	gain = maxf(gain + bus_db(StringName(n.get(&"bus"))), -200.0)
	var level: float = maxf(gain + float(v.row["file_db"]), -200.0)
	v.gain_top = maxf(v.gain_top, gain)
	v.row["_now"] = level
	v.top = maxf(v.top, level)
	v.sum += db_to_linear(level) * db_to_linear(level) * dt
	v.span += dt


func _begin(v: Voice, s: AudioStream) -> void:
	v.stream = s
	v.age = 0.0
	v.top = -200.0
	v.gain_top = -200.0
	v.sum = 0.0
	v.span = 0.0
	v.reached = v.kind != 1
	v.near = INF
	v.far = 0.0
	v.last_pos = 0.0
	var len_s := s.get_length() if s != null else 0.0
	var pitch: float = v.node.get(&"pitch_scale")
	var looped := _loops(s)
	v.ends = INF if looped else len_s / maxf(pitch, 0.01)
	v.row = {"ev": "sound", "scene": scene, "t": snappedf(_t, 0.01), "cue": _name_of(s, v.node), "source": "disk" if s != null and s.resource_path != "" else "procedural",
		"file": s.resource_path if s != null else "", "node": String(v.node.name), "bus": String(v.node.get(&"bus")), "db": snappedf(float(v.node.get(&"volume_db")), 0.1),
		"loop": looped, "len": snappedf(len_s, 0.01), "file_db": snappedf(own_db(s), 0.1), "where": _where(), "_now": -200.0}
	if v.kind == 1 and s != null and s.resource_path != "" and not v.node.get_parent() is SoundBank and v.node.get_parent() is DungeonAudio and not looped:
		v.row["pooled"] = true


static func _loops(s: AudioStream) -> bool:
	if s is AudioStreamWAV:
		return (s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED
	return s != null and s.get(&"loop") == true


func _name_of(s: AudioStream, n: Node) -> String:
	if s == null:
		return "(none)"
	if s.resource_path != "":
		return s.resource_path.get_file().get_basename()
	if s.has_meta(&"heard_name"):
		return String(s.get_meta(&"heard_name"))
	for b: Variant in _banks:                                   # a stream the bank made itself: its cache knows the cue
		if is_instance_valid(b):
			for k: String in (b as SoundBank)._stream_cache:
				if (b as SoundBank)._stream_cache[k]["stream"] == s:
					return k.get_slice(":", 1)
	var dir := n.get_parent()                                   # the directors' own: by the layer or the state they play
	if dir is SpatialAcousticsDirector:
		var i := (dir as SpatialAcousticsDirector)._bed_players.find(n)
		return "(%s)" % (("bed " + String((dir as SpatialAcousticsDirector)._bed_layers[i])) if i >= 0 else String(n.name).trim_prefix("Overlay_"))
	if dir is AdaptiveMusicDirector:
		return "(stem %s)" % (dir as AdaptiveMusicDirector)._ch_states[(dir as AdaptiveMusicDirector)._players.find(n)]
	return "(%s)" % (n.name if not String(n.name).begins_with("@") else n.get_parent().name)


func _end(v: Voice, how: String) -> void:
	if v.row.is_empty():
		return
	var r := v.row
	v.row = {}
	v.was_on = false
	r.erase("_now")
	r["how"] = how
	r["s"] = snappedf(v.span, 0.01)
	r["top"] = snappedf(v.top, 0.1)
	r["level"] = snappedf(linear_to_db(sqrt(v.sum / v.span)), 0.1) if v.span > 0.0 and v.sum > 0.0 else -200.0
	r["heard"] = _verdict(v)
	_distances(r, v)
	if how == "stolen":
		r["left"] = snappedf(v.ends - v.age, 0.01) if v.ends < INF else -1.0
		_stolen.append(r)
	rows.append(r)
	_write(r)


static func _distances(r: Dictionary, v: Voice) -> void:
	if v.near < INF:
		r["near"] = snappedf(v.near, 0.1)
		r["far"] = snappedf(v.far, 0.1)


static func _verdict(v: Voice) -> String:
	if not v.reached:
		return "beyond"
	return "silent" if v.gain_top <= SILENT_DB else ("heard" if v.top > AUDIBLE_DB else "faint")


func _write(r: Dictionary) -> void:
	if out != null:
		out.store_line(JSON.stringify(r))


# ------------------------------------------------------------------ where, the bank, the directors

func _read_place() -> void:
	if host == null or not is_instance_valid(host):
		return
	if host.has_method(&"site_dungeon_slot_here"):          # LivingValley: its own facts, or a set read here
		var ws := WorldSound.of(host)
		if ws != null:
			facts = ws.facts
		else:
			if facts == null:
				facts = SoundFacts.new(0)
			facts.read(host, PLACE_S)


func _where() -> String:
	var a := place
	if facts != null:
		a += "%s%s %s %s %05.2f" % ["; " if a != "" else "", facts.place, facts.biome, facts.weather, facts.hour]
	return a


func _on_receipt(r: Dictionary) -> void:
	_got += 1
	for b: Variant in _banks:
		if not is_instance_valid(b):
			continue
		var i := int(r.get("player_index", -1))
		var pool: Array = (b as SoundBank)._pool_3d if r.get("mode") == &"3d" else (b as SoundBank)._pool_ui
		if i >= 0 and i < pool.size() and (pool[i] as Node).get(&"stream") == r.get("stream"):
			var id := (pool[i] as Node).get_instance_id()
			_by_receipt[id] = int(_by_receipt.get(id, 0)) + 1
			if int(_by_receipt[id]) > 1:                   # two in one frame on one voice: the first was never heard
				var gone := {"ev": "sound", "scene": scene, "t": snappedf(_t, 0.01), "cue": String(r.get("resolved_name", "")), "how": "stolen", "s": 0.0, "heard": "silent", "loop": false, "where": _where()}
				_stolen.append(gone)
				_write(gone)
			break


func _look_at_banks() -> void:
	for b: Variant in _banks.keys():
		if not is_instance_valid(b):
			_banks.erase(b)
			continue
		var bank := b as SoundBank
		var rec: Dictionary = _banks[b]
		var seq := _seq_of(bank)
		_asked += seq - int(rec["seq"])
		rec["seq"] = seq
		if bank._stream_cache.size() != int(rec["cache"]):
			for k: String in bank._stream_cache:
				if not (rec["keys"] as Array).has(k):
					(rec["keys"] as Array).append(k)
					var lent: bool = (bank._stream_cache[k] as Dictionary).get("lent", false) == true      # read by a thread, handed over
					if bank.is_warm() and not bool(rec.get("warming", false)) and not lent:
						_cold[k] = int(_cold.get(k, 0)) + 1
			rec["cache"] = bank._stream_cache.size()
		rec["warming"] = not bank.is_warm()


func _look_at_directors(dt: float) -> void:
	if host == null or not is_instance_valid(host):
		return
	var o := host.get(&"hud_orchestrator") as Object
	if o == null or not is_instance_valid(o):
		return
	var md := o.get(&"music_director") as AdaptiveMusicDirector
	if md != null and md.current_state() != &"":
		_want("music %s" % md.current_state(), md._players, dt, md._ch_states, String(md.current_state()))
	var ad := o.get(&"acoustics_director") as SpatialAcousticsDirector
	if ad != null:
		for id: StringName in ad._overlay_targets:
			if float(ad._overlay_targets[id]) > 0.02:
				_want("layer %s" % id, [ad._overlay_players[id]], dt)
		if float(ad._bed_targets[ad._bed_active_idx]) > 0.02:
			_want("layer bed %s" % ad._current_bed_family, ad._bed_players, dt)


## `what` is asked for in this frame: does one of its players sound?
func _want(what: String, players: Array, dt: float, tags: Array = [], tag := "") -> void:
	var sounds := false
	for i in players.size():
		var p := players[i] as AudioStreamPlayer
		if p != null and is_instance_valid(p) and p.playing and p.volume_db > SILENT_DB and (tags.is_empty() or String(tags[i]) == tag):
			sounds = true
	var w: Dictionary = _wanted.get(what, {"asked_s": 0.0, "silent_s": 0.0})
	w["asked_s"] += dt
	w["silent_s"] += 0.0 if sounds else dt
	_wanted[what] = w


func _on_caption(_slot: int, _cue: StringName, text: String, bus: StringName) -> void:
	if not text.begins_with("[") or bus != &"Ambience":
		return
	var there := false
	for key: String in CAP_WORDS:
		if text.contains(key):
			for id: int in _voices:
				var r: Dictionary = (_voices[id] as Voice).row
				if not r.is_empty() and String(r["cue"]).contains(String(CAP_WORDS[key])) and float(r["_now"]) > AUDIBLE_DB:
					there = true
	var c: Dictionary = _captions.get(text, {"n": 0, "silent": 0})
	c["n"] += 1
	c["silent"] += 0 if there else 1
	_captions[text] = c


# ------------------------------------------------------------------ scenes and sums

## A new scene from here on. The last one is summed (when it lasted at all).
func mark(p_scene: String, p_place := "") -> void:
	if _scene_t > 0.0:
		sums.append(sum_up())
		_write(sums[-1])
	rows.clear()
	trace.clear()
	_stolen.clear()
	_wanted.clear()
	_captions.clear()
	_cold.clear()
	for k: StringName in [&"_scene_t", &"_live_t", &"_live_sum", &"_quiet", &"_quiet_max", &"_no_event", &"_no_event_max", &"_music2", &"_music_s"]:
		set(k, 0.0)
	_live_max = 0
	_asked = 0
	_got = 0
	_own_us = 0
	_frames = 0
	scene = p_scene
	place = p_place


## The scene so far: by cue what was heard, and what was played and not heard.
func sum_up() -> Dictionary:
	var by: Dictionary = {}
	var all: Array[Dictionary] = rows.duplicate()
	for id: int in _voices:                                    # what still runs counts too
		var v := _voices[id] as Voice
		if not v.row.is_empty() and v.span > 0.0:
			var r := v.row.duplicate()
			r["s"] = v.span
			r["top"] = v.top
			r["level"] = linear_to_db(sqrt(v.sum / v.span)) if v.sum > 0.0 else -200.0
			r["heard"] = _verdict(v)
			_distances(r, v)
			all.append(r)
			v.reached = v.kind != 1
			v.near = INF
			v.far = 0.0
			v.sum = 0.0                                          # a loop that runs on is told anew in the next scene
			v.span = 0.0
			v.top = -200.0
			v.gain_top = -200.0
	var starts := 0
	for r: Dictionary in all:
		if float(r.get("s", 0.0)) <= 0.0:
			continue
		var key := "%s|%s" % [r["heard"], r["cue"]]
		var c: Dictionary = by.get(key, {"cue": r["cue"], "heard": r["heard"], "file": r["file"], "source": r["source"], "bus": r["bus"], "loop": r["loop"], "n": 0, "s": 0.0, "level": -200.0, "near": INF, "far": 0.0, "len": r["len"], "_e": 0.0})
		c["n"] += 1
		c["s"] = float(c["s"]) + float(r["s"])
		c["_e"] = float(c["_e"]) + pow(10.0, float(r["level"]) / 10.0) * float(r["s"])
		if r.has("near"):
			c["near"] = minf(c["near"], r["near"])
			c["far"] = maxf(c["far"], r["far"])
		by[key] = c
		if r["heard"] == "heard" and not bool(r["loop"]):
			starts += 1
	var cues: Array = by.values()
	for c: Dictionary in cues:
		c["level"] = snappedf(10.0 * log(maxf(float(c["_e"]) / maxf(c["s"], 0.001), 1e-20)) / log(10.0), 0.1)
		c["s"] = snappedf(c["s"], 0.1)
		c.erase("_e")
		if c["near"] == INF:
			c.erase("near")
			c.erase("far")
		else:
			c["near"] = snappedf(c["near"], 0.1)
			c["far"] = snappedf(c["far"], 0.1)
	cues.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a["heard"], -float(a["level"])] < [b["heard"], -float(b["level"])])
	var stolen: Dictionary = {}
	for r: Dictionary in _stolen:
		stolen[r["cue"]] = int(stolen.get(r["cue"], 0)) + 1
	var wanted: Dictionary = {}
	for k: String in _wanted:
		wanted[k] = {"asked_s": snappedf(_wanted[k]["asked_s"], 0.1), "silent_s": snappedf(_wanted[k]["silent_s"], 0.1)}
	var span := maxf(_scene_t, 0.001)
	return {"ev": "sum", "scene": scene, "place": place, "s": snappedf(span, 0.1), "facts": facts.row() if facts != null else {}, "cues": cues,
		"starts_per_min": snappedf(starts * 60.0 / span, 0.1), "voices_max": _live_max, "voices_mean": snappedf(_live_sum / maxf(_live_t, 0.001), 0.01),
		"silence_max_s": snappedf(_quiet_max, 0.1), "silence_at": _quiet_at if _quiet_max > 0.0 else "", "only_beds_max_s": snappedf(_no_event_max, 0.1),
		"music_s": snappedf(_music_s, 0.1), "two_musics_s": snappedf(_music2, 0.1), "asked": _asked, "played": _got, "throttled": maxi(0, _asked - _got),
		"stolen": stolen, "stolen_n": _stolen.size(), "wanted": wanted, "captions": _captions.duplicate(true), "cold": _cold.keys(),
		"gauge_us": roundi(float(_own_us) / maxi(_frames, 1))}


func finish() -> Array[Dictionary]:
	if _scene_t > 0.0:
		sums.append(sum_up())
		_write(sums[-1])
	if out != null:
		out.flush()
	return sums


## One scene in a few lines.
static func text(s: Dictionary) -> String:
	var a: Array[String] = ["## %s%s: %.0f s, %s one-shots a minute, voices %d at most, %.1f on average; longest silence %.1f s, longest without an event %.1f s; music %.0f s (two at once %.1f s)" % [s["scene"],
		" (" + String(s["place"]) + ")" if String(s["place"]) != "" else "", s["s"], s["starts_per_min"], s["voices_max"], s["voices_mean"], s["silence_max_s"], s["only_beds_max_s"], s["music_s"], s["two_musics_s"]]]
	for c: Dictionary in s["cues"]:
		a.append("  %-7s %-26s %-10s %-8s x%-3d %6.1f s  %6.1f LUFS%s" % [c["heard"], c["cue"], c["source"], c["bus"], c["n"], c["s"], c["level"], "  %s..%s m" % [c["near"], c["far"]] if c.has("near") else ""])
	for k: String in s["wanted"]:
		if float(s["wanted"][k]["silent_s"]) > 1.0:
			a.append("  WANTED  %s: asked for %.0f s, silent %.0f s" % [k, s["wanted"][k]["asked_s"], s["wanted"][k]["silent_s"]])
	for k: String in s["captions"]:
		a.append("  CAPTION %s x%d, %d times with no such sound" % [k, s["captions"][k]["n"], s["captions"][k]["silent"]])
	if int(s["stolen_n"]) + int(s["throttled"]) > 0:
		a.append("  STOLEN %d %s  THROTTLED %d of %d" % [s["stolen_n"], s["stolen"], s["throttled"], s["asked"]])
	if not (s["cold"] as Array).is_empty():
		a.append("  COLD (main thread) %s" % ", ".join(s["cold"]))
	return "\n".join(a)
