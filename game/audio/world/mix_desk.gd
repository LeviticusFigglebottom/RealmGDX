extends Node
## The mix: speech first, danger second, then what the player did, the world, and music last (data/audio/mix.json).
##
##   - Ducking: one AudioEffectAmplify on each of the four buses, made once (add_bus_effect takes the audio lock). The
##     sliders of the settings own the buses' volume and are never written here, so the two cannot fight.
##   - A limiter on Master: whatever comes together, nothing clips.
##   - Voices: the SoundBank asks this desk (voice_fn) which of its players a new sound may have. The least heard gives
##     way, never the oldest; a sound nobody would hear is not begun; of one cue only a few at once.
##   - Trim: the older files lie up to 60 dB apart; the bank is given what brings each to the plan (trim_db, made by
##     tools/audio_synth/trim.py). A sound nobody measured is played as it is.
##   - Walls: a sound that begins behind a wall is duller and quieter (one ray, a few a frame).
## WorldSound calls it last, so it sees what the other layers did in the same frame. Others ask for room with hold().

const DATA := "audio/mix.json"
const DUCKED: Array[StringName] = [&"Music", &"SFX", &"Voice", &"Ambience"]
const INV_LN10 := 0.4342944819032518

var ws: WorldSound = null
var cfg: Dictionary = {}
var offsets: Dictionary = {}               # bus -> dB now
var refused := 0                           # sounds not begun, and players taken from another (for the gauge)
var taken := 0
var _fx: Dictionary = {}                   # bus -> AudioEffectAmplify
var _limiter: AudioEffectHardLimiter = null
var _held: Dictionary = {}                 # state -> seconds it still holds
var _rays := 0
var _weights: Dictionary = {}               # bus -> {cue -> dB}
var _wall_ray: PhysicsRayQueryParameters3D = null
var _cfg_cached: Dictionary = {}
var _silent_below_db := -52.0
var _same_max := 4
var _aud_max := 24
var _open_hz := 5000.0
var _rays_max := 3
var _from_sq := 6.25
var _behind_db := -6.0
var _behind_hz := 900.0
var _last_ear := Vector3.INF
var _last_ear_fresh := false


func _sync_cfg_cache() -> void:
	if is_same(_cfg_cached, cfg) and not cfg.is_empty():
		return
	_cfg_cached = cfg
	var v: Dictionary = cfg.get("voices", {})
	_silent_below_db = float(v.get("silent_below_db", -52.0))
	_same_max = int(v.get("same_cue_max", 4))
	_aud_max = int(v.get("audible_max", 24))
	var w: Dictionary = cfg.get("walls", {})
	_open_hz = float(w.get("open_cutoff_hz", 5000.0))
	_rays_max = int(w.get("rays_a_frame", 3))
	var fm := float(w.get("from_m", 2.5))
	_from_sq = fm * fm
	_behind_db = float(w.get("behind_db", -6.0))
	_behind_hz = float(w.get("behind_cutoff_hz", 900.0))


func setup(p_ws: WorldSound) -> void:
	ws = p_ws
	var doc: Variant = DataRoot.load_json(DATA)
	cfg = doc if doc is Dictionary else {}
	AudioBuses.need(DUCKED)
	for bus: StringName in DUCKED:
		var amp := AudioEffectAmplify.new()
		amp.resource_name = "MixDesk"
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), amp)
		_fx[bus] = amp
		offsets[bus] = 0.0
	var lim: Dictionary = cfg.get("limiter", {})
	_limiter = AudioEffectHardLimiter.new()
	_limiter.resource_name = "MixDesk"
	_limiter.ceiling_db = float(lim.get("ceiling_db", -1.0))
	_limiter.release = float(lim.get("release_s", 0.12))
	AudioServer.add_bus_effect(0, _limiter)
	_take_bank()


func _take_bank() -> void:
	if ws != null and ws.bank != null and is_instance_valid(ws.bank) and not ws.bank.voice_fn.is_valid():
		ws.bank.voice_fn = choose_voice
		ws.bank.trim_db = cfg.get("trim_db", {})


func _exit_tree() -> void:
	if ws != null and is_instance_valid(ws.bank):
		ws.bank.voice_fn = Callable()
		ws.bank.trim_db = {}
	for bus: StringName in _fx:
		_take_off(AudioServer.get_bus_index(bus), _fx[bus])
	_take_off(0, _limiter)
	_fx.clear()
	_limiter = null


func _take_off(bus: int, fx: AudioEffect) -> void:
	if bus < 0 or fx == null:
		return
	for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) == fx:
			AudioServer.remove_bus_effect(bus, i)


## A layer asks for room: "alarm" for the length of a bell, "speech" for a line without a voice.
func hold(state: StringName, seconds: float) -> void:
	_held[state] = maxf(float(_held.get(state, 0.0)), seconds)


func tick(dt: float, f: SoundFacts) -> void:
	_rays = 0
	_take_bank()                                       # (the inn and the Vault have theirs only after a while)
	var states: Dictionary = cfg.get("states", {})
	if f.talking or _speech_heard():
		hold(&"speech", float((states.get("speech", {}) as Dictionary).get("hold_s", 0.5)))
	if f.talking:
		hold(&"talk", float((states.get("talk", {}) as Dictionary).get("hold_s", 0.5)))
	if f.in_fight:
		hold(&"danger", float((states.get("danger", {}) as Dictionary).get("hold_s", 2.0)))
	if f.paused:
		hold(&"paused", dt * 2.0)
	if f.head_under:
		hold(&"under_water", dt * 2.0)
	for bus: StringName in DUCKED:
		var want := 0.0
		var t := 0.0
		for st: StringName in _held:
			var row: Dictionary = states.get(String(st), {})
			var o := float((row.get("offsets_db", {}) as Dictionary).get(String(bus), 0.0))
			if float(_held[st]) > 0.0 and o < want:
				want = o
				t = float(row.get("in_s", 0.2))
		if want >= float(offsets[bus]):                    # coming back: as slowly as the slowest state that asked
			for st: StringName in _held:
				t = maxf(t, float((states.get(String(st), {}) as Dictionary).get("out_s", 1.0)))
		var rate := 12.0 / maxf(t, 0.05)                   # dB a second: 12 dB in the state's time
		offsets[bus] = move_toward(float(offsets[bus]), want, rate * dt)
		if _fx.has(bus) and absf((_fx[bus] as AudioEffectAmplify).volume_db - float(offsets[bus])) > 0.01:
			(_fx[bus] as AudioEffectAmplify).volume_db = float(offsets[bus])
	for st: StringName in _held.keys():
		_held[st] = float(_held[st]) - dt
		if float(_held[st]) < -8.0:                       # long over: its slow way back is done
			_held.erase(st)


func _speech_heard() -> bool:
	var folk := ws.layer(&"voices") as FolkVoices if ws != null else null
	if folk != null and folk.sounding():               # who mutters in passing does not speak to him: nothing makes room
		return false
	var i := AudioServer.get_bus_index(&"Voice")
	return i >= 0 and AudioServer.get_bus_peak_volume_left_db(i, 0) > float(cfg.get("speech_floor_db", -42.0))


## How loud a sound at `p` is at the ear, in dB, by the pool's own law (inverse distance over its unit size).
static func heard_db(volume_db: float, unit_size: float, dist: float, reach: float) -> float:
	if reach > 0.0 and dist >= reach:
		return -80.0
	return volume_db - 20.0 * log(maxf(dist / maxf(unit_size, 0.01), 0.35)) * INV_LN10


## A cue's weight never changes: it is worked out once (its name against the list of beginnings) and then looked up.
func weight_db(cue: StringName, bus: StringName) -> float:
	var on_bus: Dictionary = _weights.get_or_add(bus, {})
	var known: Variant = on_bus.get(cue)
	if known != null:
		return known
	var v: Dictionary = cfg.get("voices", {})
	var w := float((v.get("bus_weight_db", {}) as Dictionary).get(String(bus), 0.0))
	for head: String in (v.get("cue_weight_db", {}) as Dictionary):
		if String(cue).begins_with(head):
			w += float(v["cue_weight_db"][head])
			break
	on_bus[cue] = w
	return w


## SoundBank.voice_fn: which player of `pool` the sound may have, -1 for none. `cues` is what each last played.
func choose_voice(pool: Array[AudioStreamPlayer3D], cues: Array[StringName], cue: StringName, bus: StringName, at: Vector3, volume_db: float, reach: float) -> int:
	if not is_same(_cfg_cached, cfg):
		_sync_cfg_cache()
	var ear := _ear(pool)
	_last_ear = ear
	_last_ear_fresh = true
	var has_ear := ear.is_finite()
	var mine: float
	if has_ear:
		var d0 := ear.distance_to(at)
		mine = -80.0 if (reach > 0.0 and d0 >= reach) else volume_db - 20.0 * log(maxf(d0 / 2.5, 0.35)) * INV_LN10
	else:
		mine = volume_db
	if mine < _silent_below_db:
		refused += 1
		return -1
	var same_max := _same_max
	var aud_max := _aud_max
	var free := -1
	var busy := 0
	var same := 0
	var n := pool.size()
	for i in n:
		if not pool[i].playing:
			if free < 0:
				free = i
		else:
			busy += 1
			if cues[i] == cue:
				same += 1
	if same < same_max and free >= 0 and busy < aud_max:
		return free
	var cue_w := weight_db(cue, bus)
	mine += cue_w
	if same >= same_max:
		var least_same := INF
		var least_same_i := -1
		for i in n:
			if cues[i] != cue:
				continue
			var p := pool[i]
			if not p.playing:
				continue
			var h: float
			if has_ear:
				var dp := ear.distance_to(p.global_position)
				var pr := p.max_distance
				h = (-80.0 if (pr > 0.0 and dp >= pr) else p.volume_db - 20.0 * log(maxf(dp / maxf(p.unit_size, 0.01), 0.35)) * INV_LN10) + (cue_w if p.bus == bus else weight_db(cue, p.bus))
			else:
				h = p.volume_db + (cue_w if p.bus == bus else weight_db(cue, p.bus))
			if h < least_same:
				least_same = h
				least_same_i = i
		if mine <= least_same:
			refused += 1
			return -1
		taken += 1
		return least_same_i
	var least := INF
	var least_i := -1
	for i in n:
		var p := pool[i]
		if not p.playing:
			continue
		var h: float
		if has_ear:
			var dp := ear.distance_to(p.global_position)
			var pr := p.max_distance
			h = (-80.0 if (pr > 0.0 and dp >= pr) else p.volume_db - 20.0 * log(maxf(dp / maxf(p.unit_size, 0.01), 0.35)) * INV_LN10) + weight_db(cues[i], p.bus)
		else:
			h = p.volume_db + weight_db(cues[i], p.bus)
		if h < least:
			least = h
			least_i = i
	if mine <= least:
		refused += 1
		return -1
	taken += 1
	return least_i


func _ear(pool: Array[AudioStreamPlayer3D]) -> Vector3:
	if pool.is_empty():
		return Vector3.INF
	return _ear_node(pool[0])


func _ear_node(node: Node) -> Vector3:
	if node == null or not node.is_inside_tree():
		return Vector3.INF
	var cam := node.get_viewport().get_camera_3d()
	if cam != null and cam.is_inside_tree():
		return cam.global_position
	return ws.facts.pos + Vector3.UP * 1.5 if ws != null and ws.facts.pos != Vector3.ZERO else Vector3.INF


## Called by the SoundBank as a sound begins: how it reaches the ear through what stands between.
func reach_ear(p: AudioStreamPlayer3D) -> void:
	if not is_same(_cfg_cached, cfg):
		_sync_cfg_cache()
	if p.attenuation_filter_cutoff_hz != _open_hz:
		p.attenuation_filter_cutoff_hz = _open_hz
	if _rays >= _rays_max:
		_last_ear_fresh = false
		return
	var ear := _last_ear if _last_ear_fresh else _ear_node(p)
	_last_ear_fresh = false
	if not ear.is_finite() or ear.distance_squared_to(p.global_position) < _from_sq:
		return
	_rays += 1
	var space := p.get_world_3d().direct_space_state
	if space == null:
		return
	var to := p.global_position
	if _wall_ray == null:
		_wall_ray = PhysicsRayQueryParameters3D.new()
		_wall_ray.collision_mask = 1
	_wall_ray.from = ear
	_wall_ray.to = to + (ear - to).normalized() * 0.6      # not the thing itself
	if not space.intersect_ray(_wall_ray).is_empty():
		p.volume_db += _behind_db
		p.attenuation_filter_cutoff_hz = _behind_hz
