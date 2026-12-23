class_name AdaptiveMusicDirector
extends Node
## M14 Ship Quality Pack — State-Driven Adaptive Soundtrack Director for RealmGDX.
##
## Integrates cleanly with `SoundBank` (`res://audio/sound_bank.gd`) and `ClientPrefsStore`
## (`audio.music_volume`, `audio.master_volume`) across all 7 gameplay mood states:
##   - `peaceful_settlement`  (studio `shop_theme` asset-first + Dorian pastoral procedural fallback)
##   - `tavern_hearth`        (studio `inn_theme` asset-first + Dorian 6/8 hearth procedural fallback)
##   - `wilderness_travel`    (procedural medieval D Dorian lute/flute/drone stem)
##   - `dungeon_tension`      (procedural medieval A Aeolian brooding drone/harp/pulse stem)
##   - `combat_skirmish`      (procedural medieval D Dorian war-drum + bowed strings stem)
##   - `dark_place_dread`     (studio `chapel_theme` asset-first + Aeolian plainchant organ fallback)
##   - `victory_flourish`     (procedural bright D Dorian horn/harp/chime flourish stem)
##
## Guarantees:
##   - ZERO player singletons (strictly per-slot `listener_slot` mixer isolation).
##   - ZERO raw engine RNG calls (`RealmRng` exclusively).
##   - Deterministic 16-bit mono `AudioStreamWAV` procedural stems: clip-free `|sample| <= 0.90`,
##     zero DC offset, finite samples, seamless integer-cycle overlap-wrapped loops (`LOOP_FORWARD`).
##   - Smooth A/B crossfade via deterministic `tick_music(delta)` with track resume positions.
##   - Dual-threshold threat hysteresis + dwell timer preventing rapid state flapping.
##   - Clean zero-leak teardown (`teardown()` & `_exit_tree()`).

signal state_changed(prev_state: StringName, next_state: StringName, meta: Dictionary)
signal flap_suppressed(current_state: StringName, candidate_state: StringName, reason: String)

const SAMPLE_RATE := 22050
const DEFAULT_STEM_SEC := 3.0
const MAX_STEM_PEAK := 0.88          # Strictly <= 0.90 clip-free guarantee
const HARD_CLIP_LIMIT := 0.90
const SILENT_DB := -80.0
const MIN_LINEAR_GAIN := 0.0001
const DEFAULT_TARGET_DB := -8.0
const LIVE_SOFT_STUDIO_DB := -18.0

const STATE_PEACEFUL_SETTLEMENT := &"peaceful_settlement"
const STATE_TAVERN_HEARTH := &"tavern_hearth"
const STATE_WILDERNESS_TRAVEL := &"wilderness_travel"
const STATE_DUNGEON_TENSION := &"dungeon_tension"
const STATE_COMBAT_SKIRMISH := &"combat_skirmish"
const STATE_DARK_PLACE_DREAD := &"dark_place_dread"
const STATE_VICTORY_FLOURISH := &"victory_flourish"

const ALL_STATES: Array[StringName] = [
	&"peaceful_settlement",
	&"tavern_hearth",
	&"wilderness_travel",
	&"dungeon_tension",
	&"combat_skirmish",
	&"dark_place_dread",
	&"victory_flourish",
]

## Studio `.mp3`/`.ogg` cues mapped via SoundBank (game/audio/music/).
const STUDIO_STATE_CUES := {
	&"peaceful_settlement": &"shop_theme",
	&"tavern_hearth": &"inn_theme",
	&"dark_place_dread": &"chapel_theme",
}

## Musical mode tag for each state's procedural medieval stem.
const STATE_MODES := {
	&"peaceful_settlement": "D_Dorian",
	&"tavern_hearth": "D_Dorian",
	&"wilderness_travel": "D_Dorian",
	&"dungeon_tension": "A_Aeolian",
	&"combat_skirmish": "D_Dorian",
	&"dark_place_dread": "A_Aeolian",
	&"victory_flourish": "D_Dorian",
}

## Default crossfade durations (seconds) per target state.
const STATE_FADE_SEC := {
	&"peaceful_settlement": 2.4,
	&"tavern_hearth": 2.0,
	&"wilderness_travel": 2.5,
	&"dungeon_tension": 1.8,
	&"combat_skirmish": 0.9,
	&"dark_place_dread": 2.2,
	&"victory_flourish": 0.6,
}

# Threat hysteresis & anti-flap dwell configuration
var combat_enter_threshold: float = 0.65
var combat_exit_threshold: float = 0.35
var tension_enter_threshold: float = 0.30
var tension_exit_threshold: float = 0.15
var min_state_dwell_s: float = 2.5
var combat_release_hold_s: float = 2.0
var victory_default_hold_s: float = 5.0
var prefer_procedural: bool = false
var stem_seed: int = 14014
var yields: bool = false                     # ScoreVoice plays the music: the states are kept, nothing sounds
var suppress_procedural_stems_in_live_play: bool = false:
	set(v):
		suppress_procedural_stems_in_live_play = v
		if v:
			_silence_procedural_channels()
		else:
			_give_back_muted_stems()

var _sound_bank: SoundBank = null
var _prefs: ClientPrefsStore = null
var _listener_slot: int = 0
var _initialized: bool = false

# Dedicated A/B crossfade pair on SoundBank.BUS_MUSIC
var _players: Array[AudioStreamPlayer] = []
var _ch_states: Array[StringName] = [&"", &""]
var _ch_sources: Array[String] = ["", ""]
var _ch_gains: Array[float] = [0.0, 0.0]
var _ch_targets: Array[float] = [0.0, 0.0]
var _ch_fade_rates: Array[float] = [0.5, 0.5]
var _active_idx: int = 0
var _resume_positions: Dictionary = {}      # StringName -> float sec
var _stem_cache: Dictionary = {}            # String key -> Dictionary{stream, source, path, mode}
# Background synthesis of the procedural stems (prewarm_stems): one ~100 ms synth per state would otherwise run
# on the main thread the first time the context moves to that state (a 120 ms hitch on the east highroad).
var _prewarm_task: int = -1
var _prewarm_states: Array[StringName] = []
var _prewarm_out: Array = []
var _prewarm_seed: int = 0

# State machine & hysteresis runtime
var _current_state: StringName = &""
var _ambient_fallback_state: StringName = STATE_WILDERNESS_TRAVEL
var _state_elapsed_s: float = 0.0
var _low_threat_hold_s: float = 0.0
var _victory_remaining_s: float = 0.0
var _smoothed_threat: float = 0.0
var _transition_count: int = 0
var _suppressed_flap_count: int = 0
var _last_context: Dictionary = {}
var _history: Array[Dictionary] = []
const MAX_HISTORY := 64


func _ready() -> void:
	if name == "":
		name = "AdaptiveMusicDirector"
	if not _initialized:
		setup()


func _exit_tree() -> void:
	teardown(false)


func _process(delta: float) -> void:
	if _prewarm_task >= 0 and WorkerThreadPool.is_group_task_completed(_prewarm_task):
		_harvest_prewarm()
	tick_music(delta)


## Synthesizes every procedural stem the director may need on worker threads, so a state change never builds one
## on the main thread. Studio cues are resolved here too (they load from disk once). Results land in the cache when
## the task finishes (polled in _process); a state needed earlier waits for the task instead of synthesizing twice.
func prewarm_stems() -> void:
	if _prewarm_task >= 0:
		return
	var todo: Array[StringName] = []
	for st: StringName in ALL_STATES:
		if suppress_procedural_stems_in_live_play and (prefer_procedural or not STUDIO_STATE_CUES.has(st)):
			continue                    # nobody would hear it
		if not prefer_procedural and STUDIO_STATE_CUES.has(st):
			var r := resolve_state_stream(st)
			if String(r.get("source", "")) == "disk" or suppress_procedural_stems_in_live_play:
				continue
		if not _stem_cache.has("proc:%s:%d" % [String(st), stem_seed]):
			todo.append(st)
	if todo.is_empty():
		return
	_prewarm_states = todo
	_prewarm_seed = stem_seed
	_prewarm_out = []
	_prewarm_out.resize(todo.size())
	var out := _prewarm_out
	var seed_v := _prewarm_seed
	_prewarm_task = WorkerThreadPool.add_group_task(func(i: int) -> void:
		out[i] = synthesize_stem(todo[i], seed_v), todo.size(), -1, true, "music stems")


func _harvest_prewarm() -> void:
	if _prewarm_task < 0:
		return
	WorkerThreadPool.wait_for_group_task_completion(_prewarm_task)
	_prewarm_task = -1
	for i in _prewarm_states.size():
		var wav: Variant = _prewarm_out[i]
		if wav is AudioStreamWAV:
			var key := "proc:%s:%d" % [String(_prewarm_states[i]), _prewarm_seed]
			if not _stem_cache.has(key):
				_stem_cache[key] = {
					"stream": wav,
					"source": "procedural",
					"path": "",
					"mode": String(STATE_MODES.get(_prewarm_states[i], "D_Dorian")),
				}
	_prewarm_states = []
	_prewarm_out = []


## Idempotent initialization (works both inside and outside the SceneTree).
func setup(
	p_sound_bank: SoundBank = null,
	p_prefs: ClientPrefsStore = null,
	p_listener_slot: int = 0,
	p_seed: int = 14014
) -> Dictionary:
	stem_seed = p_seed
	_sound_bank = p_sound_bank
	_ensure_buses()
	_ensure_players()
	if p_prefs != null:
		bind_prefs(p_prefs, p_listener_slot)
	else:
		_listener_slot = maxi(0, p_listener_slot)
	_initialized = true
	return {
		"ok": true,
		"states": ALL_STATES.size(),
		"listener_slot": _listener_slot,
		"has_sound_bank": _sound_bank != null,
		"has_prefs": _prefs != null,
	}


## Clean zero-leak teardown (stops playback, releases stream references, frees child players if requested).
func teardown(free_children: bool = true) -> void:
	if _prewarm_task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_prewarm_task)
		_prewarm_task = -1
		_prewarm_states = []
		_prewarm_out = []
	for i in _players.size():
		var p := _players[i]
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			p.volume_db = SILENT_DB
			if free_children:
				if p.get_parent() == self:
					remove_child(p)
				p.free()
	if free_children:
		_players.clear()
	_ch_states = [&"", &""]
	_ch_sources = ["", ""]
	_ch_gains = [0.0, 0.0]
	_ch_targets = [0.0, 0.0]
	_ch_fade_rates = [0.5, 0.5]
	_active_idx = 0
	_current_state = &""
	_resume_positions.clear()
	_stem_cache.clear()
	_history.clear()
	_sound_bank = null
	_prefs = null
	_initialized = false


static func known_states() -> Array[StringName]:
	return ALL_STATES.duplicate()


static func is_valid_state(state_id: StringName) -> bool:
	return state_id in ALL_STATES


# ==============================================================================
# SoundBank & ClientPrefsStore Mixer Integration
# ==============================================================================

func _ensure_buses() -> void:
	if _sound_bank != null:
		_sound_bank.ensure_buses()
		return
	AudioBuses.need(SoundBank.SUB_BUSES)


func _ensure_players() -> void:
	if _players.size() == 2 and is_instance_valid(_players[0]) and is_instance_valid(_players[1]):
		return
	_players.clear()
	for i in 2:
		var pm := AudioStreamPlayer.new()
		pm.name = "AdaptiveStem_%d" % i
		pm.bus = SoundBank.BUS_MUSIC
		pm.volume_db = SILENT_DB
		add_child(pm)
		_players.append(pm)


func bind_sound_bank(p_sound_bank: SoundBank) -> void:
	_sound_bank = p_sound_bank
	_ensure_buses()
	if _sound_bank != null and _prefs != null:
		_sound_bank.bind_prefs(_prefs, _listener_slot)


func bind_prefs(p_prefs: ClientPrefsStore, p_listener_slot: int = 0) -> Dictionary:
	_prefs = p_prefs
	_listener_slot = maxi(0, p_listener_slot)
	if _sound_bank != null and _prefs != null:
		_sound_bank.bind_prefs(_prefs, _listener_slot)
	return apply_prefs(_listener_slot)


func set_listener_slot(slot: int) -> Dictionary:
	_listener_slot = maxi(0, slot)
	if _sound_bank != null:
		_sound_bank.set_listener_slot(_listener_slot)
	return apply_prefs(_listener_slot)


func listener_slot() -> int:
	return _listener_slot


## Pure per-slot volume readout (`audio.master_volume`, `audio.music_volume`, combined linear gain).
func music_gain_for_slot(slot: int) -> Dictionary:
	var master_g := 1.0
	var music_g := 0.7
	if _prefs != null:
		var mv: Variant = _prefs.get_pref(slot, "audio.master_volume")
		if mv is float or mv is int:
			var fmv := float(mv)
			if is_finite(fmv):
				master_g = clampf(fmv, 0.0, 1.0)
		var uv: Variant = _prefs.get_pref(slot, "audio.music_volume")
		if uv is float or uv is int:
			var fuv := float(uv)
			if is_finite(fuv):
				music_g = clampf(fuv, 0.0, 1.0)
	elif _sound_bank != null:
		var gains := _sound_bank.bus_gains_for_slot(slot)
		master_g = float(gains.get(SoundBank.BUS_MASTER, 1.0))
		music_g = float(gains.get(SoundBank.BUS_MUSIC, 0.7))
	return {
		"slot": slot,
		"master": master_g,
		"music": music_g,
		"effective": master_g * music_g,
	}


## Applies `slot`'s `audio.master_volume` and `audio.music_volume` onto AudioServer / SoundBank.
func apply_prefs(slot: int = -1) -> Dictionary:
	_ensure_buses()
	var target_slot := _listener_slot if slot < 0 else maxi(0, slot)
	if _sound_bank != null and _prefs != null:
		_sound_bank.apply_prefs(target_slot)
	var g := music_gain_for_slot(target_slot)
	_apply_bus_gain(SoundBank.BUS_MASTER, float(g["master"]))
	_apply_bus_gain(SoundBank.BUS_MUSIC, float(g["music"]))
	return g


static func _apply_bus_gain(bus_name: StringName, linear_gain: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var lin := clampf(linear_gain, 0.0, 1.0)
	if lin <= MIN_LINEAR_GAIN:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, SILENT_DB)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(lin))


# ==============================================================================
# Asset-First + Deterministic Procedural Stem Resolution
# ==============================================================================

func clear_stem_cache() -> void:
	_stem_cache.clear()


## Resolves the active AudioStream for `state_id`:
##   1. Checks mapped studio `.mp3`/`.ogg` theme via `SoundBank` (or direct `res://audio/music/`)
##      when `prefer_procedural` is false.
##   2. Synthesizes & caches a deterministic medieval Dorian/Aeolian seamless looping `AudioStreamWAV`.
func resolve_state_stream(state_id: StringName, seed_override: int = -1) -> Dictionary:
	if not is_valid_state(state_id):
		return {"ok": false, "error": "unknown music state '%s'" % String(state_id), "stream": null}
	var use_seed := stem_seed if seed_override < 0 else seed_override
	var mode_tag := String(STATE_MODES.get(state_id, "D_Dorian"))

	# 1. Studio theme asset-first when mapped and not forcing procedural
	if not prefer_procedural and STUDIO_STATE_CUES.has(state_id):
		var cue: StringName = STUDIO_STATE_CUES[state_id]
		var disk_key := "studio:%s" % String(state_id)
		if _stem_cache.has(disk_key):
			var c: Dictionary = _stem_cache[disk_key]
			return {
				"ok": true,
				"state": state_id,
				"cue": cue,
				"source": c["source"],
				"path": c["path"],
				"mode": mode_tag,
				"stream": c["stream"],
				"cached": true,
			}
		var disk_info := _try_load_studio_cue(cue)
		if disk_info.get("stream", null) != null:
			var rec := {
				"stream": disk_info["stream"],
				"source": "disk",
				"path": String(disk_info["path"]),
				"mode": mode_tag,
			}
			_stem_cache[disk_key] = rec
			return {
				"ok": true,
				"state": state_id,
				"cue": cue,
				"source": "disk",
				"path": rec["path"],
				"mode": mode_tag,
				"stream": rec["stream"],
				"cached": false,
			}

	# 2. Deterministic medieval Dorian/Aeolian procedural AudioStreamWAV stem. Muted, it is not made: 100 to 170 ms of the
	# main thread at the first journey, the first dungeon and the first fight, for a player that never starts.
	var proc_key := "proc:%s:%d" % [String(state_id), use_seed]
	if _prewarm_task >= 0 and not _stem_cache.has(proc_key) and _prewarm_states.has(state_id) and use_seed == _prewarm_seed:
		_harvest_prewarm()
	if _stem_cache.has(proc_key):
		var cp: Dictionary = _stem_cache[proc_key]
		return {
			"ok": true,
			"state": state_id,
			"cue": state_id,
			"source": "procedural",
			"path": "",
			"mode": mode_tag,
			"stream": cp["stream"],
			"cached": true,
		}

	if suppress_procedural_stems_in_live_play:
		return {
			"ok": true,
			"state": state_id,
			"cue": state_id,
			"source": "procedural",
			"path": "",
			"mode": mode_tag,
			"stream": null,
			"cached": false,
		}

	var wav := synthesize_stem(state_id, use_seed)
	var rec_p := {
		"stream": wav,
		"source": "procedural",
		"path": "",
		"mode": mode_tag,
	}
	_stem_cache[proc_key] = rec_p
	return {
		"ok": wav != null,
		"state": state_id,
		"cue": state_id,
		"source": "procedural",
		"path": "",
		"mode": mode_tag,
		"stream": wav,
		"cached": false,
	}


func _try_load_studio_cue(cue: StringName) -> Dictionary:
	if _sound_bank != null:
		var info := _sound_bank.resolve_stream_info(cue, stem_seed, _listener_slot, 0)
		if String(info.get("source", "")) == "disk" and info.get("stream", null) != null:
			var st: AudioStream = info["stream"] as AudioStream
			_set_stream_loop(st, true)
			return {"stream": st, "path": String(info.get("path", ""))}
	# Direct res://audio/music/<cue>.(ogg|wav|mp3) lookup if standalone without SoundBank
	for ext: String in SoundBank.ASSET_EXTS:
		var path := "res://audio/music/%s%s" % [String(cue), ext]
		if ResourceLoader.exists(path):
			var res := ResourceLoader.load(path)
			if res is AudioStream:
				var st2 := res as AudioStream
				_set_stream_loop(st2, true)
				return {"stream": st2, "path": path}
		elif FileAccess.file_exists(path):
			var st3: AudioStream = null
			if ext == ".ogg":
				st3 = AudioStreamOggVorbis.load_from_file(path)
			elif ext == ".mp3":
				st3 = AudioStreamMP3.load_from_file(path)
			if st3 != null:
				_set_stream_loop(st3, true)
				return {"stream": st3, "path": path}
	return {"stream": null, "path": ""}


static func _set_stream_loop(stream: AudioStream, loop_on: bool) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop_on
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop_on
	elif stream is AudioStreamWAV:
		var w := stream as AudioStreamWAV
		if loop_on:
			var bps := 2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var ch := 2 if w.stereo else 1
			var frames := w.data.size() / maxi(1, bps * ch)
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = frames
		else:
			w.loop_mode = AudioStreamWAV.LOOP_DISABLED


# ==============================================================================
# Adaptive State Machine, Context Evaluation & Threat Hysteresis
# ==============================================================================

## The mute is lifted: the state that is on gets the stem that was not made for it.
func _give_back_muted_stems() -> void:
	if _active_idx >= _players.size() or _current_state == &"" or _ch_sources[_active_idx] != "procedural":
		return
	var p := _players[_active_idx]
	if not is_instance_valid(p) or p.stream != null:
		return
	p.stream = resolve_state_stream(_current_state).get("stream", null) as AudioStream
	_ch_targets[_active_idx] = db_to_linear(DEFAULT_TARGET_DB)
	if p.is_inside_tree() and p.stream != null:
		p.play()


func _silence_procedural_channels() -> void:
	var soft_lin := db_to_linear(LIVE_SOFT_STUDIO_DB)
	for i in _players.size():
		var p := _players[i]
		if not is_instance_valid(p):
			continue
		if i < _ch_sources.size() and _ch_sources[i] == "procedural":
			p.stop()
			p.volume_db = SILENT_DB
		elif i < _ch_sources.size() and _ch_sources[i] == "disk" and _ch_targets[i] > soft_lin:
			_ch_targets[i] = soft_lin
			if _ch_gains[i] > soft_lin:
				_ch_gains[i] = soft_lin
				p.volume_db = linear_to_db(maxf(soft_lin, MIN_LINEAR_GAIN))


## Forces an immediate transition to `state_id` (bypassing hysteresis dwell guards).
func set_state(
	state_id: StringName,
	fade_sec: float = -1.0,
	volume_db: float = DEFAULT_TARGET_DB,
	reason: String = "explicit"
) -> Dictionary:
	if not is_valid_state(state_id):
		return {"ok": false, "error": "unknown adaptive music state '%s'" % String(state_id)}
	_ensure_buses()
	_ensure_players()

	var resolved := resolve_state_stream(state_id)
	var src := String(resolved.get("source", "procedural"))
	var mute_proc := suppress_procedural_stems_in_live_play and src == "procedural"
	if not bool(resolved.get("ok", false)) or (resolved.get("stream", null) == null and not mute_proc):
		return {"ok": false, "error": "failed to resolve stream for '%s'" % String(state_id)}

	var eff_vol_db := volume_db if is_finite(volume_db) else DEFAULT_TARGET_DB
	if suppress_procedural_stems_in_live_play and src == "disk":
		eff_vol_db = minf(eff_vol_db, LIVE_SOFT_STUDIO_DB)
	var target_lin := 0.0 if mute_proc else db_to_linear(clampf(eff_vol_db, SILENT_DB, 0.0))
	var eff_fade := fade_sec if (fade_sec >= 0.0 and is_finite(fade_sec)) else float(STATE_FADE_SEC.get(state_id, 2.0))
	var rate := 1.0 / maxf(0.05, eff_fade)

	if state_id == _current_state:
		_ch_sources[_active_idx] = src
		_ch_targets[_active_idx] = target_lin
		_ch_fade_rates[_active_idx] = rate
		if mute_proc:
			_players[_active_idx].stop()
			_players[_active_idx].volume_db = SILENT_DB
		return {
			"ok": true,
			"changed": false,
			"state": state_id,
			"source": resolved["source"],
			"path": resolved["path"],
			"active_channel": _active_idx,
		}

	var prev_state := _current_state
	var prev_idx := _active_idx
	if prev_state != &"" and _players[prev_idx].playing:
		_resume_positions[prev_state] = _players[prev_idx].get_playback_position()

	var next_idx := 1 - _active_idx
	_active_idx = next_idx
	_current_state = state_id
	_ch_states[next_idx] = state_id
	_ch_sources[next_idx] = src
	_state_elapsed_s = 0.0
	_low_threat_hold_s = 0.0
	_transition_count += 1

	if state_id != STATE_VICTORY_FLOURISH and state_id != STATE_COMBAT_SKIRMISH:
		_ambient_fallback_state = state_id
	if state_id == STATE_VICTORY_FLOURISH and _victory_remaining_s <= 0.0:
		_victory_remaining_s = victory_default_hold_s

	# Fade outgoing bed down
	_ch_targets[prev_idx] = 0.0
	_ch_fade_rates[prev_idx] = rate

	# Configure incoming bed
	var p := _players[next_idx]
	p.stop()
	p.bus = SoundBank.BUS_MUSIC
	p.stream = resolved["stream"] as AudioStream
	_ch_targets[next_idx] = target_lin
	_ch_fade_rates[next_idx] = rate
	if eff_fade <= 0.001:
		_ch_gains[next_idx] = target_lin
		p.volume_db = SILENT_DB if mute_proc else linear_to_db(maxf(target_lin, MIN_LINEAR_GAIN))
		_ch_gains[prev_idx] = 0.0
		_players[prev_idx].volume_db = SILENT_DB
		_players[prev_idx].stop()
	else:
		_ch_gains[next_idx] = 0.0
		p.volume_db = SILENT_DB

	if p.is_inside_tree() and p.stream != null and not mute_proc and not yields:
		p.play(float(_resume_positions.get(state_id, 0.0)))

	var meta := {
		"prev_state": prev_state,
		"next_state": state_id,
		"source": String(resolved["source"]),
		"path": String(resolved["path"]),
		"mode": String(resolved["mode"]),
		"fade_sec": eff_fade,
		"reason": reason,
		"transition_count": _transition_count,
	}
	_history.append(meta)
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
	state_changed.emit(prev_state, state_id, meta)
	return {
		"ok": true,
		"changed": true,
		"state": state_id,
		"prev_state": prev_state,
		"source": resolved["source"],
		"path": resolved["path"],
		"active_channel": next_idx,
		"fade_sec": eff_fade,
	}


## Triggers a timed victory flourish that smoothly returns to the underlying ambient state.
func trigger_victory(hold_sec: float = -1.0, fade_sec: float = 0.6) -> Dictionary:
	_victory_remaining_s = hold_sec if (hold_sec > 0.0 and is_finite(hold_sec)) else victory_default_hold_s
	return set_state(STATE_VICTORY_FLOURISH, fade_sec, DEFAULT_TARGET_DB, "victory_flourish")


## Evaluates live world/player context with Schmitt-trigger threat hysteresis & minimum dwell time
## to prevent rapid flapping when threat or room boundaries oscillate.
func evaluate_context(ctx: Dictionary, delta: float = 0.0) -> Dictionary:
	var dt := delta if (delta > 0.0 and is_finite(delta)) else 0.0
	_last_context = ctx.duplicate(true)

	if dt > 0.0:
		tick_music(dt)

	var raw_threat := float(ctx.get("threat", 0.0))
	if not is_finite(raw_threat):
		raw_threat = 0.0
	raw_threat = clampf(raw_threat, 0.0, 1.0)
	if dt > 0.0:
		var alpha := clampf(dt * 3.5, 0.0, 1.0)
		_smoothed_threat = lerpf(_smoothed_threat, raw_threat, alpha)
	else:
		_smoothed_threat = raw_threat

	var in_combat := bool(ctx.get("in_combat", false))
	var in_dark_place := bool(ctx.get("in_dark_place", ctx.get("dark_place", false)))
	var in_dungeon := bool(ctx.get("in_dungeon", false))
	var in_tavern := bool(ctx.get("in_tavern", false))
	var in_settlement := bool(ctx.get("in_settlement", false))
	var victory_flag := bool(ctx.get("victory_triggered", false))

	var base_state := _resolve_base_ambient_state(in_dark_place, in_dungeon, in_tavern, in_settlement)
	_ambient_fallback_state = base_state

	# 1. Explicit victory flourish takes priority
	if victory_flag:
		return trigger_victory()

	# 2. If currently playing a victory flourish, wait until hold completes unless combat erupts
	if _current_state == STATE_VICTORY_FLOURISH:
		var combat_erupted := in_combat or raw_threat >= combat_enter_threshold
		if not combat_erupted and _victory_remaining_s > 0.0:
			return {"ok": true, "changed": false, "state": _current_state, "suppressed": false}

	# 3. Cold start: enter immediately without dwell delay
	if _current_state == &"":
		var initial := base_state
		if in_combat or raw_threat >= combat_enter_threshold:
			initial = STATE_COMBAT_SKIRMISH
		elif raw_threat >= tension_enter_threshold or in_dungeon:
			initial = STATE_DARK_PLACE_DREAD if in_dark_place else STATE_DUNGEON_TENSION
		return set_state(initial, -1.0, DEFAULT_TARGET_DB, "initial_context")

	# 4. Combat hysteresis (enter >= combat_enter_threshold; exit ONLY <= combat_exit_threshold + hold)
	if _current_state == STATE_COMBAT_SKIRMISH:
		if in_combat or raw_threat > combat_exit_threshold:
			_low_threat_hold_s = 0.0
			if not in_combat and raw_threat < combat_enter_threshold:
				_suppressed_flap_count += 1
				flap_suppressed.emit(_current_state, base_state, "combat_hysteresis_band")
			return {"ok": true, "changed": false, "state": _current_state, "suppressed": not in_combat and raw_threat < combat_enter_threshold}
		_low_threat_hold_s += dt
		if _state_elapsed_s < min_state_dwell_s or _low_threat_hold_s < combat_release_hold_s:
			_suppressed_flap_count += 1
			flap_suppressed.emit(_current_state, base_state, "combat_release_hold")
			return {"ok": true, "changed": false, "state": _current_state, "suppressed": true}
		var post_combat := base_state
		if in_dark_place:
			post_combat = STATE_DARK_PLACE_DREAD
		elif in_dungeon or raw_threat >= tension_enter_threshold:
			post_combat = STATE_DUNGEON_TENSION
		return set_state(post_combat, -1.0, DEFAULT_TARGET_DB, "combat_cleared")

	# 5. Urgent escalation into combat bypasses non-combat dwell timer
	if in_combat or raw_threat >= combat_enter_threshold:
		return set_state(STATE_COMBAT_SKIRMISH, -1.0, DEFAULT_TARGET_DB, "combat_engaged")

	# 6. Tension hysteresis (enter >= tension_enter_threshold; exit ONLY <= tension_exit_threshold)
	if _current_state == STATE_DUNGEON_TENSION:
		if in_dark_place and _state_elapsed_s >= min_state_dwell_s:
			return set_state(STATE_DARK_PLACE_DREAD, -1.0, DEFAULT_TARGET_DB, "entered_dark_place")
		if in_dungeon or raw_threat > tension_exit_threshold:
			if not in_dungeon and raw_threat < tension_enter_threshold:
				_suppressed_flap_count += 1
				flap_suppressed.emit(_current_state, base_state, "tension_hysteresis_band")
			return {"ok": true, "changed": false, "state": _current_state, "suppressed": not in_dungeon and raw_threat < tension_enter_threshold}
		if _state_elapsed_s < min_state_dwell_s:
			_suppressed_flap_count += 1
			flap_suppressed.emit(_current_state, base_state, "min_dwell_guard")
			return {"ok": true, "changed": false, "state": _current_state, "suppressed": true}
		return set_state(base_state, -1.0, DEFAULT_TARGET_DB, "tension_cleared")

	# 7. Compute desired non-combat target state
	var desired := base_state
	if raw_threat >= tension_enter_threshold and not in_dark_place:
		desired = STATE_DUNGEON_TENSION

	if desired == _current_state:
		return {"ok": true, "changed": false, "state": _current_state, "suppressed": false}

	# 8. General anti-flap minimum dwell guard for ambient transitions
	if _state_elapsed_s < min_state_dwell_s:
		_suppressed_flap_count += 1
		flap_suppressed.emit(_current_state, desired, "min_dwell_guard")
		return {"ok": true, "changed": false, "state": _current_state, "suppressed": true}

	return set_state(desired, -1.0, DEFAULT_TARGET_DB, "context_transition")


static func _resolve_base_ambient_state(
	in_dark_place: bool,
	in_dungeon: bool,
	in_tavern: bool,
	in_settlement: bool
) -> StringName:
	if in_dark_place:
		return STATE_DARK_PLACE_DREAD
	if in_dungeon:
		return STATE_DUNGEON_TENSION
	if in_tavern:
		return STATE_TAVERN_HEARTH
	if in_settlement:
		return STATE_PEACEFUL_SETTLEMENT
	return STATE_WILDERNESS_TRAVEL


## Deterministic crossfade & state-timer step (called from `_process` and testable headlessly).
func tick_music(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	_ensure_players()
	if _current_state != &"":
		_state_elapsed_s += delta

	# Step A/B crossfade gains smoothly
	for i in _players.size():
		var p := _players[i]
		if not is_instance_valid(p):
			continue
		var cur := float(_ch_gains[i])
		var want := float(_ch_targets[i])
		var step := delta * float(_ch_fade_rates[i])
		var nxt := move_toward(cur, want, step)
		_ch_gains[i] = nxt
		var mute_ch := yields or suppress_procedural_stems_in_live_play and i < _ch_sources.size() and _ch_sources[i] == "procedural"
		if mute_ch or nxt <= MIN_LINEAR_GAIN:
			p.volume_db = SILENT_DB
			if p.playing and (mute_ch or want <= MIN_LINEAR_GAIN):
				if _ch_states[i] != &"":
					_resume_positions[_ch_states[i]] = p.get_playback_position()
				p.stop()
		else:
			p.volume_db = linear_to_db(nxt)

	# Auto-exit victory flourish cleanly once its timer expires
	if _current_state == STATE_VICTORY_FLOURISH and _victory_remaining_s > 0.0:
		_victory_remaining_s = maxf(0.0, _victory_remaining_s - delta)
		if _victory_remaining_s <= 0.0:
			var ret := _ambient_fallback_state if is_valid_state(_ambient_fallback_state) else STATE_WILDERNESS_TRAVEL
			set_state(ret, 1.8, DEFAULT_TARGET_DB, "victory_complete")


# ==============================================================================
# Read-Only Telemetry & State Inspection
# ==============================================================================

func current_state() -> StringName:
	return _current_state


func transition_count() -> int:
	return _transition_count


func suppressed_flap_count() -> int:
	return _suppressed_flap_count


func is_crossfading() -> bool:
	return (
		absf(_ch_gains[0] - _ch_targets[0]) > 0.002
		or absf(_ch_gains[1] - _ch_targets[1]) > 0.002
	)


func mixer_snapshot() -> Dictionary:
	_ensure_players()
	return {
		"current_state": _current_state,
		"active_channel": _active_idx,
		"state_elapsed_s": snappedf(_state_elapsed_s, 0.001),
		"transition_count": _transition_count,
		"suppressed_flap_count": _suppressed_flap_count,
		"crossfading": is_crossfading(),
		"ch0_state": _ch_states[0],
		"ch1_state": _ch_states[1],
		"ch0_gain": snappedf(_ch_gains[0], 0.0001),
		"ch1_gain": snappedf(_ch_gains[1], 0.0001),
		"ch0_target": snappedf(_ch_targets[0], 0.0001),
		"ch1_target": snappedf(_ch_targets[1], 0.0001),
		"ch0_db": snappedf(_players[0].volume_db, 0.01),
		"ch1_db": snappedf(_players[1].volume_db, 0.01),
		"listener_slot": _listener_slot,
		"slot_gains": music_gain_for_slot(_listener_slot),
	}


# ==============================================================================
# Deterministic Medieval Dorian / Aeolian Procedural Stem Synthesizer (RealmRng)
# ==============================================================================

## Synthesizes a seamless loopable 16-bit mono medieval Dorian/Aeolian procedural stem
## (`AudioStreamWAV`) for any of the 7 states using ONLY `RealmRng`:
##   - Clip-free: `|sample| <= 0.90` (normalized to target peak <= 0.88)
##   - Zero DC offset: exact mean subtraction after overlap-wrap
##   - Seamless loop: integer-cycle harmonic drones + raised-cosine overlap-wrapped tails
static func synthesize_stem(
	state_id: StringName,
	seed_val: int = 14014,
	duration_sec: float = DEFAULT_STEM_SEC
) -> AudioStreamWAV:
	var st_name := String(state_id).strip_edges().to_lower()
	if st_name == "":
		st_name = "wilderness_travel"
	var dur := clampf(duration_sec if is_finite(duration_sec) else DEFAULT_STEM_SEC, 1.5, 8.0)
	var n_samples := maxi(4096, int(round(dur * float(SAMPLE_RATE))))
	var overlap := mini(int(n_samples / 4.0), int(round(0.30 * float(SAMPLE_RATE))))
	var total_n := n_samples + overlap

	var buf := PackedFloat32Array()
	buf.resize(total_n)
	buf.fill(0.0)

	var st_hash := RealmRng.hash_string("m14_music_stem:" + st_name)
	var target_peak := 0.82

	# Canonical medieval modal pitch sets (Hz)
	# D Dorian: D3, E3, F3, G3, A3, B3, C4, D4, E4, F4, G4, A4
	var d_dorian: Array[float] = [146.83, 164.81, 174.61, 196.00, 220.00, 246.94, 261.63, 293.66, 329.63, 349.23, 392.00, 440.00]
	# A Aeolian: A2, B2, C3, D3, E3, F3, G3, A3, B3, C4, D4, E4
	var a_aeolian: Array[float] = [110.00, 123.47, 130.81, 146.83, 164.81, 174.61, 196.00, 220.00, 246.94, 261.63, 293.66, 329.63]

	match st_name:
		"peaceful_settlement":
			# Warm D Dorian pastoral harp + wooden recorder over soft open-fifth drone
			_add_periodic_drone(buf, total_n, dur, [146.83, 220.00, 293.66], [0.24, 0.16, 0.08], 0.35, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, d_dorian, [7, 9, 11, 10, 7, 8, 9, 7], 0.42, 0.30, seed_val, st_hash, 20)
			_add_flute_phrase(buf, total_n, dur, d_dorian, [11, 10, 9, 7], 0.24, seed_val, st_hash, 30)
			target_peak = 0.78

		"tavern_hearth":
			# Lilting 6/8 D Dorian tavern lute dance + soft frame drum pulse
			_add_periodic_drone(buf, total_n, dur, [146.83, 220.00], [0.22, 0.15], 0.50, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, d_dorian, [7, 10, 11, 9, 10, 7, 6, 7, 9, 11, 9, 7], 0.46, 0.22, seed_val, st_hash, 20)
			_add_frame_drum_pattern(buf, total_n, dur, [0, 3, 6, 9], 12, 108.0, 0.34, seed_val, st_hash, 30)
			target_peak = 0.82

		"wilderness_travel":
			# Open-road D Dorian hurdy-gurdy fifth drone + striding lute + airy flute
			_add_periodic_drone(buf, total_n, dur, [146.83, 220.00, 293.66, 440.00], [0.26, 0.19, 0.11, 0.05], 0.40, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, d_dorian, [4, 7, 9, 11, 9, 7, 5, 7], 0.40, 0.32, seed_val, st_hash, 20)
			_add_flute_phrase(buf, total_n, dur, d_dorian, [7, 9, 11, 10, 9, 7], 0.26, seed_val, st_hash, 30)
			target_peak = 0.80

		"dungeon_tension":
			# Brooding A Aeolian low viol drone + sparse minor-second plucked echoes + slow heartbeat drum
			_add_periodic_drone(buf, total_n, dur, [110.00, 164.81, 174.61], [0.30, 0.16, 0.09], 0.28, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, a_aeolian, [7, 8, 5, 4, 7, 5], 0.34, 0.42, seed_val, st_hash, 20)
			_add_frame_drum_pattern(buf, total_n, dur, [0, 2, 6], 8, 72.0, 0.42, seed_val, st_hash, 30)
			target_peak = 0.82

		"combat_skirmish":
			# Driving D Dorian war-drum ostinato + aggressive bowed string fifths + brassy accents
			_add_periodic_drone(buf, total_n, dur, [146.83, 220.00, 293.66, 349.23], [0.28, 0.22, 0.16, 0.10], 1.25, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, d_dorian, [0, 4, 7, 6, 4, 7, 9, 7, 0, 4, 7, 10, 9, 7, 6, 4], 0.48, 0.16, seed_val, st_hash, 20)
			_add_frame_drum_pattern(buf, total_n, dur, [0, 2, 3, 4, 6, 7], 8, 92.0, 0.56, seed_val, st_hash, 30)
			target_peak = 0.86

		"dark_place_dread":
			# Hollow A Aeolian sunken-chapel organ pedal + sparse tolling chime + eerie shimmer
			_add_periodic_drone(buf, total_n, dur, [110.00, 130.81, 164.81, 220.00], [0.32, 0.14, 0.14, 0.08], 0.22, seed_val, st_hash, 10)
			_add_bell_tolls(buf, total_n, dur, [220.00, 261.63, 196.00], 0.34, seed_val, st_hash, 20)
			target_peak = 0.80

		"victory_flourish":
			# Triumphant D Dorian rising brass-harmonic fanfare + resonant bronze chimes + harp arpeggio
			_add_periodic_drone(buf, total_n, dur, [146.83, 220.00, 293.66, 440.00], [0.22, 0.20, 0.18, 0.12], 0.65, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, d_dorian, [4, 7, 9, 11, 7, 9, 11, 11], 0.44, 0.30, seed_val, st_hash, 20)
			_add_bell_tolls(buf, total_n, dur, [293.66, 440.00, 587.33], 0.38, seed_val, st_hash, 30)
			target_peak = 0.84

		_:
			_add_periodic_drone(buf, total_n, dur, [146.83, 220.00], [0.26, 0.18], 0.40, seed_val, st_hash, 10)
			_add_plucked_motif(buf, total_n, dur, d_dorian, [4, 7, 9, 7], 0.40, 0.30, seed_val, st_hash, 20)
			target_peak = 0.78

	return _finalize_loop_wav(buf, n_samples, overlap, target_peak)


## Deterministic PCM hygiene inspector (verifies |sample| <= 0.90, zero DC, non-silent RMS, seamless loop).
static func inspect_stem_pcm(stream: AudioStreamWAV) -> Dictionary:
	var base := ProceduralFoley.inspect_pcm(stream)
	base["clipped_90"] = float(base.get("peak_abs", 0.0)) > HARD_CLIP_LIMIT + 1e-4
	base["sha256"] = ProceduralFoley.pcm_sha256(stream)
	return base


static func _rng01(seed_val: int, st_hash: int, seq: int) -> float:
	return RealmRng.draw_f01(seed_val, 0, RealmRng.STREAM_CNT_TEXT, st_hash, seq)


static func _add_periodic_drone(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	freqs: Array,
	amps: Array,
	lfo_hz: float,
	seed_val: int,
	st_hash: int,
	layer: int
) -> void:
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var q_lfo := maxf(1.0, round(lfo_hz * loop_dur)) / maxf(loop_dur, 0.25)
	var cnt := mini(freqs.size(), amps.size())
	for k in cnt:
		var f_raw := float(freqs[k])
		# Quantize strictly to integer cycles over loop_dur for seamless phase continuity
		var f_q := maxf(1.0, round(f_raw * loop_dur)) / maxf(loop_dur, 0.25)
		var f_q2 := f_q * 2.0
		var a := float(amps[k])
		var ph := _rng01(seed_val, st_hash, layer + k) * TAU
		var lfo_ph := _rng01(seed_val, st_hash, layer + 100 + k) * TAU
		for i in total_n:
			var t := float(i) * inv_sr
			var mod := 0.76 + 0.24 * sin(TAU * q_lfo * t + lfo_ph)
			var w := sin(TAU * f_q * t + ph) + 0.22 * sin(TAU * f_q2 * t + ph * 0.5)
			buf[i] += w * mod * a


static func _add_plucked_motif(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	scale: Array[float],
	degrees: Array,
	amp: float,
	decay_s: float,
	seed_val: int,
	st_hash: int,
	layer: int
) -> void:
	if degrees.is_empty() or scale.is_empty():
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var step_s := loop_dur / float(degrees.size())
	var note_len := clampf(decay_s * 2.2, 0.12, step_s * 1.8)
	var note_samples := int(round(note_len * sr_f))
	var dec_rate := 1.0 / maxf(0.04, decay_s)

	for idx in degrees.size():
		var deg_raw := int(degrees[idx])
		# Subtle deterministic modal ornament based on seed_val
		var jitter_deg := 0
		if _rng01(seed_val, st_hash, layer + idx * 3) > 0.82:
			jitter_deg = 1 if _rng01(seed_val, st_hash, layer + idx * 3 + 1) > 0.5 else -1
		var deg := clampi(deg_raw + jitter_deg, 0, scale.size() - 1)
		var f0 := scale[deg]
		var start_i := int(round(float(idx) * step_s * sr_f))
		var vel := amp * (0.82 + 0.28 * _rng01(seed_val, st_hash, layer + idx * 3 + 2))
		var end_i := mini(total_n, start_i + note_samples)
		for i in range(start_i, end_i):
			var lt := float(i - start_i) * inv_sr
			var env := minf(1.0, lt / 0.008) * exp(-lt * dec_rate)
			var sig := (
				0.65 * sin(TAU * f0 * lt)
				+ 0.25 * sin(TAU * f0 * 2.0 * lt) * exp(-lt * dec_rate * 1.4)
				+ 0.10 * sin(TAU * f0 * 3.0 * lt) * exp(-lt * dec_rate * 2.0)
			)
			buf[i] += sig * env * vel


static func _add_flute_phrase(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	scale: Array[float],
	degrees: Array,
	amp: float,
	seed_val: int,
	st_hash: int,
	layer: int
) -> void:
	if degrees.is_empty() or scale.is_empty():
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var step_s := loop_dur / float(degrees.size())
	var dur_s := step_s * 0.86
	var note_samples := int(round(dur_s * sr_f))

	for idx in degrees.size():
		var deg := clampi(int(degrees[idx]), 0, scale.size() - 1)
		var f0 := scale[deg] * 2.0  # One octave above lute register
		var start_i := int(round((float(idx) * step_s + 0.04) * sr_f))
		var vib_hz := 4.5 + 1.2 * _rng01(seed_val, st_hash, layer + idx)
		var end_i := mini(total_n, start_i + note_samples)
		var inv_dur := 1.0 / maxf(0.05, dur_s)
		for i in range(start_i, end_i):
			var lt := float(i - start_i) * inv_sr
			var u := clampf(lt * inv_dur, 0.0, 1.0)
			var env := sin(PI * u)
			env = env * env
			var vib := 1.0 + 0.005 * sin(TAU * vib_hz * lt)
			var sig := 0.82 * sin(TAU * f0 * vib * lt) + 0.18 * sin(TAU * f0 * 2.0 * lt)
			buf[i] += sig * env * amp


static func _add_frame_drum_pattern(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	hit_steps: Array,
	grid_steps: int,
	base_hz: float,
	amp: float,
	seed_val: int,
	st_hash: int,
	layer: int
) -> void:
	if hit_steps.is_empty() or grid_steps <= 0:
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var step_s := loop_dur / float(grid_steps)
	var hit_samples := int(round(0.24 * sr_f))

	for h_idx in hit_steps.size():
		var step_i := int(hit_steps[h_idx])
		var start_i := int(round(float(step_i) * step_s * sr_f))
		var vel := amp * (0.85 + 0.25 * _rng01(seed_val, st_hash, layer + h_idx))
		var end_i := mini(total_n, start_i + hit_samples)
		var ph := 0.0
		for i in range(start_i, end_i):
			var lt := float(i - start_i) * inv_sr
			var inst_f := lerpf(base_hz * 1.45, base_hz * 0.62, minf(1.0, lt / 0.11))
			ph += TAU * inst_f * inv_sr
			var env := minf(1.0, lt / 0.004) * exp(-lt * 15.0)
			buf[i] += sin(ph) * env * vel


static func _add_bell_tolls(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	freqs: Array,
	amp: float,
	seed_val: int,
	st_hash: int,
	layer: int
) -> void:
	if freqs.is_empty():
		return
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var step_s := loop_dur / float(freqs.size())
	var toll_samples := int(round(minf(loop_dur * 0.65, 1.35) * sr_f))

	for k in freqs.size():
		var f0 := float(freqs[k]) * (0.995 + 0.01 * _rng01(seed_val, st_hash, layer + k))
		var start_i := int(round(float(k) * step_s * sr_f))
		var end_i := mini(total_n, start_i + toll_samples)
		for i in range(start_i, end_i):
			var lt := float(i - start_i) * inv_sr
			var atk := minf(1.0, lt / 0.012)
			var sig := (
				0.58 * sin(TAU * f0 * lt) * exp(-lt * 2.2)
				+ 0.28 * sin(TAU * f0 * 2.0 * lt) * exp(-lt * 3.8)
				+ 0.14 * sin(TAU * f0 * 2.756 * lt) * exp(-lt * 5.2)
			)
			buf[i] += sig * atk * amp


static func _finalize_loop_wav(buf: PackedFloat32Array, n_samples: int, overlap: int, target_peak: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(n_samples)
	for i in n_samples:
		var v := buf[i]
		out[i] = v if is_finite(v) else 0.0

	# Raised-cosine overlap-wrap of tail onto head for seamless zero-click looping
	if overlap > 0 and n_samples + overlap <= buf.size():
		var inv_ov := 1.0 / float(overlap)
		for i in overlap:
			var tail := buf[n_samples + i]
			if not is_finite(tail):
				tail = 0.0
			var w := 0.5 - 0.5 * cos(PI * float(i) * inv_ov)
			out[i] = out[i] * w + tail * (1.0 - w)

	# Exact zero DC offset via constant mean subtraction (preserves loop seam continuity)
	var sum_v := 0.0
	for i in n_samples:
		sum_v += out[i]
	var mean_v := sum_v / float(maxi(1, n_samples))
	for i in n_samples:
		out[i] -= mean_v

	# Peak-normalize strictly within MAX_STEM_PEAK (<= 0.88 < 0.90)
	var peak := 0.0
	for i in n_samples:
		var av := absf(out[i])
		if av > peak:
			peak = av
	var desired := clampf(target_peak, 0.30, MAX_STEM_PEAK)
	if peak > 1e-6:
		var scale := desired / peak
		for i in n_samples:
			out[i] = clampf(out[i] * scale, -MAX_STEM_PEAK, MAX_STEM_PEAK)

	# Encode 16-bit signed PCM little-endian
	var pcm := PackedByteArray()
	pcm.resize(n_samples * 2)
	for i in n_samples:
		var s16 := clampi(int(round(out[i] * 32767.0)), -32767, 32767)
		pcm.encode_s16(i * 2, s16)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n_samples
	return wav
