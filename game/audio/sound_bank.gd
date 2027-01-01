class_name SoundBank
extends Node
## Unified runtime audio bank, 5-bus mixer, asset-first resolver, procedural fallback,
## MaterialAudio bridge, 3D spatial pool, looping ambience crossfader, and accessibility
## caption dispatcher for RealmGDX (JOB-034, GAPS G-26 & G-33).
##
## Architecture:
##   - Loads both game/audio/sounds.json (146 on-disk MP3 assets: 71 studio dungeon + 75
##     Batch-1 combat/magic/MatterSim/actor/surface/biome/UI cues) and optional pending cues
##     from data/audio/sound_requests.json (via DataRoot) into a single lookup table with
##     variant folding and semantic cover-tag indexing.
##   - Asset-first resolution: checks disk (.ogg, .wav, .mp3) under override/asset dirs first;
##     falls back seamlessly to cached deterministic ProceduralFoley AudioStreamWAV synthesis
##     so combat, magic, MatterSim, actors, biomes, and UI are never silent today and upgrade
##     automatically whenever studio assets drop onto disk.
##   - Configures Godot AudioServer 5-bus hierarchy (Master -> Music, SFX, Voice, Ambience)
##     idempotently and safely in headless mode, bound to ClientPrefsStore per-slot volumes.
##   - Emits `caption_emitted(slot, cue_name, text, bus)` respecting each slot's
##     `accessibility.subtitles`, `accessibility.bark_captions`, and `accessibility.caption_speaker_names`.
##   - ZERO player singletons; ZERO raw engine RNG calls; strictly per-slot isolated.

signal caption_emitted(slot: int, cue_name: StringName, text: String, bus: StringName)
signal sound_played(receipt: Dictionary)

const DEFAULT_SOUNDS_JSON := "res://audio/sounds.json"
const DEFAULT_REQUESTS_REL := "audio/sound_requests.json"
const DEFAULT_ASSET_DIR := "res://audio"

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const BUS_VOICE := &"Voice"
const BUS_AMBIENCE := &"Ambience"
const MIXER_BUSES: Array[StringName] = [&"Master", &"Music", &"SFX", &"Voice", &"Ambience"]
const SUB_BUSES: Array[StringName] = [&"Music", &"SFX", &"Voice", &"Ambience"]

const BUS_PREF_KEYS := {
	&"Master": "audio.master_volume",
	&"Music": "audio.music_volume",
	&"SFX": "audio.sfx_volume",
	&"Voice": "audio.voice_volume",
	&"Ambience": "audio.ambience_volume",
}

const KIND_FOLDER := {
	"music": "music",
	"amb": "amb",
	"loop": "sfx",
	"sfx": "sfx",
}

const ASSET_EXTS: PackedStringArray = [".ogg", ".wav", ".mp3"]
const DEFAULT_POOL_3D_SIZE := 32
const DEFAULT_POOL_UI_SIZE := 8
const SILENT_DB := -80.0
const MIN_LINEAR_GAIN := 0.0001
const MAX_HISTORY_PER_SLOT := 128
const DEFAULT_AMBIENCE_DB := -15.0
const DEFAULT_CUE_COOLDOWN_SEC := 0.14

## Known semantic coverage already satisfied by legacy game/audio/sounds.json entries
## (mirrors tools/audio_audit/audio_audit.py EXISTING_SEMANTIC_COVERS).
const EXISTING_SEMANTIC_COVERS := {
	"page_turn": ["ui:parchment_turn"],
	"amb_hall": ["biome:subterranean"],
	"amb_tunnel": ["biome:subterranean"],
	"amb_crypt": ["biome:subterranean"],
	"amb_drains": ["biome:subterranean"],
}

## Short cue aliases connecting MaterialAudio / ValleySurfaces emitters to canonical manifest cues.
const CUE_ALIASES := {
	&"coin_clink": &"ui_coin_clink",
	&"hover_click": &"ui_click",
	&"panel_open": &"ui_panel_open",
	&"panel_close": &"ui_panel_close",
	&"toast_notice": &"ui_notice_chime",
	&"level_unlock": &"ui_level_unlock",
	&"parchment_turn": &"page_turn",
}

var asset_base_dir: String = DEFAULT_ASSET_DIR
var override_asset_dir: String = ""
var pool_3d_size: int = DEFAULT_POOL_3D_SIZE
var pool_ui_size: int = DEFAULT_POOL_UI_SIZE
var cue_cooldown_sec: float = DEFAULT_CUE_COOLDOWN_SEC
var enforce_cue_cooldown_in_headless: bool = false

var _initialized: bool = false
var _last_cue_play_ms: Dictionary = {}    # StringName -> int ticks_msec
var _entries: Dictionary = {}             # exact_name (StringName) -> Dictionary
var _existing_order: Array[StringName] = []
var _request_order: Array[StringName] = []
var _variants: Dictionary = {}            # base_cue (StringName) -> Array[StringName]
var _cover_index: Dictionary = {}         # cover_tag (String) -> Array[StringName]

var _stream_cache: Dictionary = {}        # cache_key (String) -> Dictionary{stream, source, path, kind}
var _disk_cache: Dictionary = {}          # resolved (StringName) -> same Dictionary for O(1) lookup without string formatting
var _is_headless: bool = DisplayServer.get_name() == "headless"
var _warm_task := -1                      # warm(): the worker that reads the sounds ...
var _warm_out: Dictionary = {}            # ... and what it has read, as _stream_cache keeps it
var _prefs: ClientPrefsStore = null
var _active_listener_slot: int = 0

var _pool_3d: Array[AudioStreamPlayer3D] = []
var _pool_3d_next: int = 0
var _pool_3d_cues: Array[StringName] = []
## The mix desk's say (game/audio/world/mix_desk.gd): (pool, cues, cue, bus, at, volume_db, reach) -> the player's index, or
## -1: not begun. Without it the first free player, else the oldest.
var voice_fn := Callable()
## Playtest 3 item E: centralized speech & ambient chatter arbiter (default owned until WorldSound attaches its shared instance).
var voice_conductor: VoiceConductor = VoiceConductor.new()
var _owns_conductor := true
var _pool_ui: Array[AudioStreamPlayer] = []
var _pool_ui_next: int = 0
var _voice_player: AudioStreamPlayer = null

# A/B crossfade pairs for looping ambience and music beds
var _amb_players: Array[AudioStreamPlayer] = []
var _amb_targets: Array[float] = [0.0, 0.0]
var _amb_fade_rates: Array[float] = [0.5, 0.5]
var _amb_active_idx: int = 0
var _amb_current_cue: StringName = &""

## Cue -> dB that brings an older file to the plan of loudness (data/audio/mix.json, trim_db): the mix desk hands it over.
## The files themselves are not touched. "voice": what play_voice speaks.
var trim_db: Dictionary = {}
## Where the player of `slot` stands (WorldAudioBridge): a sound without a place of its own (a shift's stroke, a coin) is
## his, and was played at the world's origin, out of his hearing.
var body_fn := Callable()
## PeopleVoice, asked first about such a sound: (cue, pos, slot) -> true when it has made its own of it.
var ask_fn := Callable()
## FolkVoices: (speaker, profile, line, slot) says a bark of MaterialAudio in place of the formula.
var bark_fn := Callable()
var music_yields := false                  # ScoreVoice plays the music (world/score_voice.gd): set_music begins nothing
var _music_players: Array[AudioStreamPlayer] = []
var _music_ch_cues: Array[StringName] = [&"", &""]
var _music_targets: Array[float] = [0.0, 0.0]
var _music_fade_rates: Array[float] = [0.4, 0.4]
var _music_active_idx: int = 0
var _music_current_cue: StringName = &""
var _music_positions: Dictionary = {}     # StringName -> float playback sec

# Per-slot isolated runtime state (ZERO cross-slot coupling, ZERO player singletons)
var _slot_seq: Dictionary = {}            # slot (int) -> int
var _slot_captions: Dictionary = {}       # slot (int) -> Array[Dictionary]
var _slot_history: Dictionary = {}        # slot (int) -> Array[Dictionary] (ring buffer when size == MAX_HISTORY_PER_SLOT)
var _slot_history_head: Dictionary = {}   # slot (int) -> int oldest index in ring
var _disk_fast: Dictionary = {}           # StringName -> [stream, source, path, kind]
var _bridged_materials: Array[MaterialAudio] = []


func _ready() -> void:
	if not _initialized:
		setup()


func _exit_tree() -> void:
	_take_warm(true)
	unbridge_all_material_audio()


func _process(delta: float) -> void:
	if _warm_task >= 0:
		_take_warm(false)
	if _owns_conductor and voice_conductor != null:
		voice_conductor.advance(delta, voice_conductor.talking)
	tick_crossfade(delta)


## Explicit idempotent initialization (works both inside and outside the SceneTree).
func setup(
	sounds_json_path: String = DEFAULT_SOUNDS_JSON,
	requests_rel_path: String = DEFAULT_REQUESTS_REL,
	prefs: ClientPrefsStore = null,
	listener_slot: int = 0
) -> Dictionary:
	ensure_buses()
	_ensure_players()
	var load_res := load_manifests(sounds_json_path, requests_rel_path)
	if prefs != null:
		bind_prefs(prefs, listener_slot)
	_initialized = true
	return load_res


# ==============================================================================
# 5-Bus AudioServer Hierarchy & ClientPrefsStore Mixer Binding
# ==============================================================================

var _buses_ready := false

## Configures Master -> Music, SFX, Voice, Ambience idempotently (headless-safe).
func ensure_buses() -> Dictionary:
	AudioBuses.need(SUB_BUSES)
	_buses_ready = true
	return bus_status()


## Returns current AudioServer state for all 5 canonical buses.
func bus_status() -> Dictionary:
	var out: Dictionary = {}
	for bus_name: StringName in MIXER_BUSES:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			out[bus_name] = {"index": -1, "send": &"", "volume_db": SILENT_DB, "linear": 0.0, "mute": true}
		else:
			var db := AudioServer.get_bus_volume_db(idx)
			var muted := AudioServer.is_bus_mute(idx)
			out[bus_name] = {
				"index": idx,
				"send": AudioServer.get_bus_send(idx),
				"volume_db": db,
				"linear": 0.0 if muted else db_to_linear(db),
				"mute": muted,
			}
	return out


## Binds a ClientPrefsStore and applies `listener_slot`'s 5 bus volumes to AudioServer.
func bind_prefs(prefs: ClientPrefsStore, listener_slot: int = 0) -> Dictionary:
	_prefs = prefs
	_active_listener_slot = listener_slot
	return apply_prefs(listener_slot)


func set_listener_slot(slot: int) -> Dictionary:
	_active_listener_slot = slot
	return apply_prefs(slot)


func active_listener_slot() -> int:
	return _active_listener_slot


## Pure per-slot volume query (never mutates AudioServer or other slots).
func bus_gains_for_slot(slot: int) -> Dictionary:
	var gains: Dictionary = {}
	for bus_name: StringName in MIXER_BUSES:
		var pkey: String = String(BUS_PREF_KEYS[bus_name])
		var default_gain := 1.0
		if bus_name == BUS_MUSIC:
			default_gain = 0.7
		elif bus_name == BUS_AMBIENCE:
			default_gain = 0.8
		var g := default_gain
		if _prefs != null:
			var v: Variant = _prefs.get_pref(slot, pkey)
			if v != null and (v is float or v is int):
				var fv := float(v)
				if is_finite(fv):
					g = clampf(fv, 0.0, 1.0)
		gains[bus_name] = g
	return gains


## Applies `slot`'s ClientPrefsStore audio volume sliders onto Godot's 5-bus AudioServer.
func apply_prefs(slot: int = -1) -> Dictionary:
	ensure_buses()
	var target_slot := _active_listener_slot if slot < 0 else slot
	var gains := bus_gains_for_slot(target_slot)
	for bus_name: StringName in MIXER_BUSES:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx == -1:
			continue
		var lin := clampf(float(gains.get(bus_name, 1.0)), 0.0, 1.0)
		if lin <= MIN_LINEAR_GAIN:
			AudioServer.set_bus_mute(idx, true)
			AudioServer.set_bus_volume_db(idx, SILENT_DB)
		else:
			AudioServer.set_bus_mute(idx, false)
			AudioServer.set_bus_volume_db(idx, linear_to_db(lin))
	return gains


func subtitles_enabled(slot: int) -> bool:
	if _prefs == null:
		return true
	return bool(_prefs.get_pref(slot, "accessibility.subtitles"))


func bark_captions_enabled(slot: int) -> bool:
	if _prefs == null:
		return true
	return bool(_prefs.get_pref(slot, "accessibility.bark_captions"))


## How much of the made-up voices of people in passing the player wants to hear: "off" (the default), "few" or "many".
func passing_voices(slot: int) -> String:
	return String(_prefs.get_pref(slot, "audio.passing_voices")) if _prefs != null else "off"


func caption_speaker_names_enabled(slot: int) -> bool:
	if _prefs == null:
		return true
	return bool(_prefs.get_pref(slot, "accessibility.caption_speaker_names"))


# ==============================================================================
# Manifest Loading & Lookup (sounds.json + data/audio/sound_requests.json)
# ==============================================================================

static var _manifest_bundle_cache: Dictionary = {}   # "sounds|req|root|ver" -> compiled read-only bundle
static var _add_manifest_json_cache: Dictionary = {} # path -> parsed sounds Array
static var _sfx_dir_cache: Dictionary = {}           # sfx_dir -> PackedStringArray


func load_manifests(sounds_json_path: String = DEFAULT_SOUNDS_JSON, requests_rel_path: String = DEFAULT_REQUESTS_REL) -> Dictionary:
	_entries.clear()
	_existing_order.clear()
	_request_order.clear()
	_variants.clear()
	_cover_index.clear()
	_stream_cache.clear()
	_disk_cache.clear()
	_disk_fast.clear()

	_hook_shared_exit()
	var bkey := "%s|%s|%s|%d" % [sounds_json_path, requests_rel_path, DataRoot.dir(), DataRoot.shared_version]
	var cached_b: Variant = _manifest_bundle_cache.get(bkey, null)
	if cached_b is Dictionary:
		var cb := cached_b as Dictionary
		_entries = (cb["entries"] as Dictionary).duplicate(false)
		_existing_order.assign(cb["existing_order"])
		_request_order.assign(cb["request_order"])
		var src_v: Dictionary = cb["variants"]
		for bk: Variant in src_v:
			var arr_v: Array[StringName] = []
			arr_v.assign(src_v[bk])
			_variants[bk] = arr_v
		var src_c: Dictionary = cb["covers"]
		for ck: Variant in src_c:
			var arr_c: Array[StringName] = []
			arr_c.assign(src_c[ck])
			_cover_index[ck] = arr_c
		return (cb["res"] as Dictionary).duplicate(false)

	# 1. Existing studio manifest: game/audio/sounds.json
	var existing_ok := false
	if FileAccess.file_exists(sounds_json_path):
		var raw_s := FileAccess.get_file_as_string(sounds_json_path)
		var parsed_s: Variant = JSON.parse_string(raw_s)
		if parsed_s is Dictionary and (parsed_s as Dictionary).get("sounds") is Array:
			existing_ok = true
			for item_v: Variant in ((parsed_s as Dictionary)["sounds"] as Array):
				if not (item_v is Dictionary):
					continue
				_register_entry(item_v as Dictionary, "sounds.json")

	# 2. Batch-1 request manifest: data/audio/sound_requests.json (via DataRoot)
	var requests_ok := false
	var parsed_r: Variant = DataRoot.load_json(requests_rel_path)
	if parsed_r is Dictionary and (parsed_r as Dictionary).get("sounds") is Array:
		requests_ok = true
		for item_v: Variant in ((parsed_r as Dictionary)["sounds"] as Array):
			if not (item_v is Dictionary):
				continue
			_register_entry(item_v as Dictionary, "sound_requests.json")

	# Sort variant lists and cover lists deterministically
	for bk: Variant in _variants.keys():
		var arr: Array = _variants[bk]
		arr.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for ck: Variant in _cover_index.keys():
		var carr: Array = _cover_index[ck]
		carr.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	var res := {
		"ok": existing_ok and requests_ok,
		"existing_loaded": existing_ok,
		"requests_loaded": requests_ok,
		"existing_count": _existing_order.size(),
		"requests_count": _request_order.size(),
		"total_entries": _entries.size(),
		"base_cues": _variants.size(),
		"cover_tags": _cover_index.size(),
	}
	if existing_ok and requests_ok:
		var snap_v := {}
		for bk2: Variant in _variants:
			snap_v[bk2] = (_variants[bk2] as Array).duplicate()
		var snap_c := {}
		for ck2: Variant in _cover_index:
			snap_c[ck2] = (_cover_index[ck2] as Array).duplicate()
		_manifest_bundle_cache[bkey] = {
			"entries": _entries.duplicate(false),
			"existing_order": _existing_order.duplicate(),
			"request_order": _request_order.duplicate(),
			"variants": snap_v,
			"covers": snap_c,
			"res": res.duplicate(false),
		}
	return res


## Takes in a manifest that lies beside sounds.json (place_sounds.json, people_sounds.json ...): same schema, its kinds,
## variants and covers are known from then on. The pinned catalogue of sounds.json is not touched. Before warm().
func add_manifest(path: String) -> int:
	var items: Variant = _add_manifest_json_cache.get(path, null)
	if not (items is Array):
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not (doc is Dictionary and (doc as Dictionary).get("sounds") is Array):
			return 0
		items = (doc as Dictionary)["sounds"] as Array
		_hook_shared_exit()
		_add_manifest_json_cache[path] = items
	var before := _entries.size()
	var fname := path.get_file()
	for item: Variant in (items as Array):
		if item is Dictionary:
			_register_entry(item as Dictionary, fname)
	for bk: Variant in _variants:
		(_variants[bk] as Array).sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return _entries.size() - before


## The entries that are variants of `cue` (crow_caw -> crow_caw_1 ...), or itself.
func variants_of(cue: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if _entries.has(cue):
		out.append(cue)
	else:
		out.assign(_variants.get(cue, []))
	return out


## A sound that somebody else's thread has read already: play_3d finds it as if it had read it itself.
func take_stream(cue: StringName, stream: AudioStream, path: String) -> void:
	if stream != null and not _stream_cache.has("disk:%s" % cue):
		var lent_rec := {"stream": stream, "source": "disk", "path": path, "kind": String((_entries.get(cue, {}) as Dictionary).get("kind", "sfx")), "lent": true}
		_stream_cache["disk:%s" % cue] = lent_rec
		_disk_cache[cue] = lent_rec
		_disk_fast[cue] = [stream, "disk", path, lent_rec["kind"]]


func _register_entry(raw: Dictionary, manifest_tag: String) -> void:
	var name_str := String(raw.get("name", "")).strip_edges().to_lower()
	if name_str == "":
		return
	var sname := StringName(name_str)
	if _entries.has(sname):
		return
	var entry := raw.duplicate(true)
	entry["name"] = name_str
	entry["kind"] = String(entry.get("kind", "sfx")).strip_edges().to_lower()
	entry["manifest"] = manifest_tag
	_entries[sname] = entry

	if manifest_tag == "sounds.json":
		_existing_order.append(sname)
	elif manifest_tag == "sound_requests.json":
		_request_order.append(sname)

	# Variant folding matching DungeonAudio & audio_audit.py (step_stone_1..3 -> base step_stone)
	var base := _base_cue_name(name_str)
	if not _variants.has(base):
		_variants[base] = [] as Array[StringName]
	var vlist: Array = _variants[base]
	if not (sname in vlist):
		vlist.append(sname)

	# Cover tags
	var covers_v: Variant = entry.get("covers", null)
	if covers_v is Array:
		for tag_v: Variant in (covers_v as Array):
			var tag := String(tag_v).strip_edges()
			if tag != "":
				_add_cover(tag, sname)
	if EXISTING_SEMANTIC_COVERS.has(name_str):
		for tag_s: String in (EXISTING_SEMANTIC_COVERS[name_str] as Array):
			_add_cover(tag_s, sname)


func _add_cover(tag: String, cue: StringName) -> void:
	if not _cover_index.has(tag):
		_cover_index[tag] = [] as Array[StringName]
	var arr: Array = _cover_index[tag]
	if not (cue in arr):
		arr.append(cue)


static func _base_cue_name(name_str: String) -> StringName:
	var cut := name_str.rfind("_")
	if cut > 0 and name_str.substr(cut + 1).is_valid_int():
		return StringName(name_str.left(cut))
	return StringName(name_str)


func entry_count() -> int:
	return _entries.size()


func existing_manifest_count() -> int:
	return _existing_order.size()


func request_manifest_count() -> int:
	return _request_order.size()


func existing_cues() -> Array[StringName]:
	return _existing_order.duplicate()


func request_cues() -> Array[StringName]:
	return _request_order.duplicate()


func all_registered_cues() -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(_existing_order)
	out.append_array(_request_order)
	return out


## Returns all registered cues matching `kind` ("sfx", "amb", "loop", "music") in deterministic order.
func cues_by_kind(kind: String) -> Array[StringName]:
	var want := kind.strip_edges().to_lower()
	var out: Array[StringName] = []
	for sname: StringName in all_registered_cues():
		var entry: Dictionary = _entries.get(sname, {})
		if String(entry.get("kind", "")) == want:
			out.append(sname)
	return out


## Returns all registered cues matching audit `category` ("combat", "magic", "matter", "surface", "actor", "biome", "ui").
func cues_by_category(category: String) -> Array[StringName]:
	var want := category.strip_edges().to_lower()
	var out: Array[StringName] = []
	for sname: StringName in all_registered_cues():
		var entry: Dictionary = _entries.get(sname, {})
		if String(entry.get("category", "")).strip_edges().to_lower() == want:
			out.append(sname)
	return out


## Returns the canonical on-disk MP3 path under `asset_base_dir` for `cue`.
func asset_path_for(cue: StringName) -> String:
	var norm := _apply_alias(cue)
	var entry: Dictionary = _entries.get(norm, {})
	if entry.is_empty() and _variants.has(norm):
		var vlist: Array = _variants[norm]
		if not vlist.is_empty():
			norm = vlist[0]
			entry = _entries.get(norm, {})
	var kind := String(entry.get("kind", ""))
	if kind == "":
		kind = _infer_kind(String(norm))
	var folder := String(KIND_FOLDER.get(kind, "sfx"))
	return asset_base_dir.path_join(folder).path_join(String(norm) + ".mp3")


func has_cue(cue: StringName) -> bool:
	var norm := _apply_alias(cue)
	return _entries.has(norm) or _variants.has(norm)


func get_entry(cue: StringName) -> Dictionary:
	var norm := _apply_alias(cue)
	if _entries.has(norm):
		return (_entries[norm] as Dictionary).duplicate(true)
	if _variants.has(norm):
		var vlist: Array = _variants[norm]
		if not vlist.is_empty() and _entries.has(vlist[0]):
			return (_entries[vlist[0]] as Dictionary).duplicate(true)
	return {}


func _apply_alias(cue: StringName) -> StringName:
	var clean := StringName(String(cue).strip_edges().to_lower())
	if CUE_ALIASES.has(clean):
		return CUE_ALIASES[clean]
	return clean


## Deterministically resolves a cue name, alias, or variant base cue using RealmRng.
func resolve_cue_name(cue: StringName, seed: int = 0, slot: int = 0, seq: int = 0) -> StringName:
	if _entries.has(cue):
		return cue
	var norm := _apply_alias(cue)
	if _entries.has(norm):
		return norm
	if _variants.has(norm):
		var vlist: Array = _variants[norm]
		if vlist.size() == 1:
			return vlist[0]
		if vlist.size() > 1:
			var idx := RealmRng.draw_int_range(
				seed,
				slot,
				RealmRng.STREAM_CNT_TEXT,
				RealmRng.hash_string(String(norm)),
				seq,
				0,
				vlist.size() - 1
			)
			return vlist[idx]
	return norm


## Resolves a semantic audio_audit coverage tag (e.g. "weapon:blade:swing", "biome:temperate").
func resolve_cover(tag: String, seed: int = 0, slot: int = 0, seq: int = 0) -> StringName:
	var key := tag.strip_edges()
	if not _cover_index.has(key):
		return &""
	var arr: Array = _cover_index[key]
	if arr.is_empty():
		return &""
	if arr.size() == 1:
		return arr[0]
	var idx := RealmRng.draw_int_range(
		seed,
		slot,
		RealmRng.STREAM_CNT_TEXT,
		RealmRng.hash_string(key),
		seq,
		0,
		arr.size() - 1
	)
	return arr[idx]


# ==============================================================================
# Asset-First Resolution + On-Demand ProceduralFoley Caching
# ==============================================================================

## What warm() still reads is waited for: else it would come in after the clearing, and a bank freed next (its tree never
## entered, so no _exit_tree) would go from under the worker's feet.
func clear_cache() -> void:
	_take_warm(true)
	_stream_cache.clear()
	_disk_cache.clear()
	_disk_fast.clear()


var warm_unlisted := true                 # (test_audio_bank's plant)
static var _shared_disk: Dictionary = {}  # path -> AudioStream (default asset_base_dir only, cleared on tree_exiting)
static var _shared_lock := Mutex.new()
static var _shared_exit_hooked := false


static func clear_shared_cache() -> void:
	_shared_lock.lock()
	_shared_disk.clear()
	_shared_lock.unlock()
	_manifest_bundle_cache.clear()
	_add_manifest_json_cache.clear()
	_sfx_dir_cache.clear()


static func _hook_shared_exit() -> void:
	if _shared_exit_hooked:
		return
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var rt := (ml as SceneTree).root
		if rt != null and not rt.tree_exiting.is_connected(clear_shared_cache):
			rt.tree_exiting.connect(clear_shared_cache)
			_shared_exit_hooked = true


## Reads every effect and loop of the manifest, and every effect without a row, on a worker (9 MB in all), so that no sound is read from the disk in the
## frame that first needs it: the first blow of a journey stood still for it.
func warm(only := "") -> void:                    # `only`: the cues of one manifest ("deed_sounds.json")
	if _warm_task >= 0:
		return
	_hook_shared_exit()
	var want: Array[String] = []
	for n: StringName in _entries:
		var kind := String((_entries[n] as Dictionary).get("kind", ""))
		if only != "" and String((_entries[n] as Dictionary).get("manifest", "")) != only:
			continue
		if (kind == "sfx" or kind == "loop") and not _stream_cache.has("disk:%s" % String(n)):
			want.append(String(n))
			_warm_out[String(n)] = {"kind": kind}
	# The effects that lie in the folder and have no row (a hundred: every animal's voice): each held the frame that first needed it 30 to 50 ms.
	if warm_unlisted:
		var sfx_dir := asset_base_dir.path_join("sfx")
		var listing: PackedStringArray
		if sfx_dir.begins_with("res://") and _sfx_dir_cache.has(sfx_dir):
			listing = _sfx_dir_cache[sfx_dir]
		else:
			listing = ResourceLoader.list_directory(sfx_dir)
			if sfx_dir.begins_with("res://"):
				_sfx_dir_cache[sfx_dir] = listing
		for f: String in listing:
			var n2 := f.get_basename()
			if "." + f.get_extension() in ASSET_EXTS and not _warm_out.has(n2) and not _stream_cache.has("disk:%s" % n2):
				want.append(n2)
				_warm_out[n2] = {"kind": _infer_kind(n2)}
	# Load directly via AudioStreamMP3/Ogg/WAV on the worker thread (prefer_raw=true) rather than ResourceLoader.load(),
	# avoiding Godot 4.8 worker-thread ResourceLoader LoadToken ObjectDB leaks and ResourceCache lock contention.
	_warm_task = WorkerThreadPool.add_task(func() -> void:
		for n: String in want:
			var row: Dictionary = _warm_out[n]
			row["got"] = _try_load_disk_asset(n, String(row["kind"]), String(row["kind"]) == "loop", true), false, "SoundBank.warm")


## A layer that reads its own files on a worker (WorldSound's) hands them over: play_3d then never reads them itself.
func lend(cue: StringName, stream: AudioStream, path: String, kind := "sfx") -> void:
	var lent_rec2 := {"stream": stream, "source": "disk", "path": path, "kind": kind, "lent": true}
	_stream_cache["disk:%s" % String(cue)] = lent_rec2
	_disk_cache[cue] = lent_rec2
	_disk_fast[cue] = [stream, "disk", path, kind]


## Stops the pool's player `index` if it still plays `stream` (its place was asked for by something that matters more).
func hush(index: int, stream: AudioStream) -> void:
	if index >= 0 and index < _pool_3d.size() and _pool_3d[index].stream == stream:
		_pool_3d[index].stop()


func is_warm() -> bool:
	return _warm_task < 0


func _take_warm(wait: bool) -> void:
	if _warm_task < 0 or not (wait or WorkerThreadPool.is_task_completed(_warm_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_warm_task)
	_warm_task = -1
	for n: String in _warm_out:
		var row: Dictionary = _warm_out[n]
		var got: Dictionary = row.get("got", {})
		if got.get("stream", null) != null and not _stream_cache.has("disk:%s" % n):
			var warm_rec := {"stream": got["stream"], "source": "disk", "path": String(got["path"]), "kind": row["kind"], "lent": true}
			_stream_cache["disk:%s" % n] = warm_rec
			var wsn := StringName(n)
			_disk_cache[wsn] = warm_rec
			_disk_fast[wsn] = [got["stream"], "disk", warm_rec["path"], row["kind"]]
	_warm_out = {}


func cache_size() -> int:
	return _stream_cache.size()


## Resolves `cue` asset-first (disk .ogg/.wav/.mp3), falling back to deterministic ProceduralFoley.
func get_stream(cue: StringName, seed: int = 0, slot: int = 0) -> AudioStream:
	var info := resolve_stream_info(cue, seed, slot, 0)
	return info.get("stream", null) as AudioStream


## Full stream resolution with provenance metadata (`source`: "disk" | "procedural" | "fallback").
func resolve_stream_info(cue: StringName, seed: int = 0, slot: int = 0, seq: int = 0) -> Dictionary:
	var resolved := resolve_cue_name(cue, seed, slot, seq)
	var entry: Dictionary = _entries.get(resolved, {})
	var known := not entry.is_empty()
	var kind := String(entry.get("kind", ""))
	if kind == "":
		kind = _infer_kind(String(resolved))
	var is_loop := (kind == "amb" or kind == "loop" or kind == "music")

	# 1. Check disk asset cache first (disk assets are seed-independent).
	if _disk_cache.has(resolved):
		var cached_d: Dictionary = _disk_cache[resolved]
		return {
			"stream": cached_d["stream"],
			"requested_cue": cue,
			"resolved_name": resolved,
			"source": cached_d["source"],
			"path": cached_d["path"],
			"kind": cached_d["kind"],
			"known": known,
			"cached": true,
		}
	var disk_key := "disk:%s" % String(resolved)
	if _stream_cache.has(disk_key):
		var cached_d2: Dictionary = _stream_cache[disk_key]
		_disk_cache[resolved] = cached_d2
		return {
			"stream": cached_d2["stream"],
			"requested_cue": cue,
			"resolved_name": resolved,
			"source": cached_d2["source"],
			"path": cached_d2["path"],
			"kind": cached_d2["kind"],
			"known": known,
			"cached": true,
		}

	# 2. Probe disk (.ogg, .wav, .mp3) under override_asset_dir (if set) then asset_base_dir.
	var disk_res := _try_load_disk_asset(String(resolved), kind, is_loop)
	if disk_res.get("stream", null) != null:
		var rec_d := {
			"stream": disk_res["stream"],
			"source": "disk",
			"path": String(disk_res["path"]),
			"kind": kind,
		}
		_stream_cache[disk_key] = rec_d
		_disk_cache[resolved] = rec_d
		_disk_fast[resolved] = [rec_d["stream"], "disk", rec_d["path"], kind]
		return {
			"stream": rec_d["stream"],
			"requested_cue": cue,
			"resolved_name": resolved,
			"source": "disk",
			"path": rec_d["path"],
			"kind": kind,
			"known": known,
			"cached": false,
		}

	# 3. Procedural synthesis (cached by resolved cue name + seed).
	var proc_key := "proc:%s:%d" % [String(resolved), seed]
	if _stream_cache.has(proc_key):
		var cached_p: Dictionary = _stream_cache[proc_key]
		return {
			"stream": cached_p["stream"],
			"requested_cue": cue,
			"resolved_name": resolved,
			"source": cached_p["source"],
			"path": "",
			"kind": cached_p["kind"],
			"known": known,
			"cached": true,
		}

	var wav: AudioStreamWAV
	var src_tag := "procedural"
	if known:
		wav = ProceduralFoley.synthesize_with_spec(entry, seed)
	else:
		var known_extra := String(resolved) in ProceduralFoley.EXTRA_CUES
		wav = ProceduralFoley.synthesize(resolved, seed, -1.0, kind)
		src_tag = "procedural" if known_extra else "fallback"

	var rec_p := {
		"stream": wav,
		"source": src_tag,
		"path": "",
		"kind": kind,
	}
	_stream_cache[proc_key] = rec_p
	return {
		"stream": wav,
		"requested_cue": cue,
		"resolved_name": resolved,
		"source": src_tag,
		"path": "",
		"kind": kind,
		"known": known,
		"cached": false,
	}


func _try_load_disk_asset(name_str: String, kind: String, is_loop: bool, prefer_raw := false) -> Dictionary:
	if name_str == "":
		return {"stream": null, "path": ""}
	var folders: Array[String] = []
	var primary := String(KIND_FOLDER.get(kind, "sfx"))
	folders.append(primary)
	for f: String in ["sfx", "amb", "music"]:
		if not (f in folders):
			folders.append(f)

	var roots: Array[String] = []
	var has_override := override_asset_dir.strip_edges() != ""
	if has_override:
		roots.append(override_asset_dir.strip_edges())
	if asset_base_dir.strip_edges() != "" and not (asset_base_dir.strip_edges() in roots):
		roots.append(asset_base_dir.strip_edges())

	var use_shared := not has_override and not DataPacks.is_active()
	for root_dir: String in roots:
		for folder: String in folders:
			for ext: String in ASSET_EXTS:
				var path := root_dir.path_join(folder).path_join(name_str + ext)
				if use_shared:
					var sk := "%s|%d" % [path, 1 if is_loop else 0]
					_shared_lock.lock()
					var hit: Variant = _shared_disk.get(sk, null)
					_shared_lock.unlock()
					if hit is AudioStream and is_instance_valid(hit):
						return {"stream": hit, "path": path}
				var s := _load_audio_file(path, is_loop, prefer_raw)
				if is_instance_valid(s):
					if use_shared:
						var sk2 := "%s|%d" % [path, 1 if is_loop else 0]
						_shared_lock.lock()
						_shared_disk[sk2] = s
						_shared_lock.unlock()
					return {"stream": s, "path": path}
	return {"stream": null, "path": ""}


func _load_audio_file(path: String, is_loop: bool, prefer_raw := false) -> AudioStream:
	if prefer_raw and FileAccess.file_exists(path):
		var raw_s := _load_raw_audio(path, is_loop)
		if is_instance_valid(raw_s):
			return raw_s

	# 1. Imported project resource (e.g. res://audio/sfx/*.mp3 with .import)
	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is AudioStream:
			var st := res as AudioStream
			_apply_loop_mode(st, is_loop)
			return st

	# 2. Raw on-disk file (e.g. freshly dropped ElevenLabs .ogg/.wav/.mp3 without editor reimport)
	if not FileAccess.file_exists(path):
		return null
	return _load_raw_audio(path, is_loop)


func _load_raw_audio(path: String, is_loop: bool) -> AudioStream:
	var low := path.to_lower()
	if low.ends_with(".wav"):
		var wav := _load_raw_wav(path)
		if is_instance_valid(wav):
			_apply_loop_mode(wav, is_loop)
			return wav
	elif low.ends_with(".ogg"):
		var ogg := AudioStreamOggVorbis.load_from_file(path)
		if is_instance_valid(ogg):
			_apply_loop_mode(ogg, is_loop)
			return ogg
	elif low.ends_with(".mp3"):
		var mp3 := AudioStreamMP3.load_from_file(path)
		if is_instance_valid(mp3):
			_apply_loop_mode(mp3, is_loop)
			return mp3
	return null


## Loads a raw RIFF PCM WAV file from disk safely across Godot versions and res:// or user:// paths.
static func _load_raw_wav(path: String) -> AudioStreamWAV:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null
	var channels := 1
	var sample_rate := ProceduralFoley.SAMPLE_RATE
	var bits_per_sample := 16
	var pcm_data := PackedByteArray()
	var pos := 12
	while pos + 8 <= bytes.size():
		var cid := bytes.slice(pos, pos + 4).get_string_from_ascii()
		var csize := bytes.decode_u32(pos + 4)
		pos += 8
		if pos + csize > bytes.size():
			break
		if cid == "fmt " and csize >= 16:
			var audio_fmt := bytes.decode_u16(pos)
			if audio_fmt != 1:
				return null
			channels = bytes.decode_u16(pos + 2)
			sample_rate = bytes.decode_u32(pos + 4)
			bits_per_sample = bytes.decode_u16(pos + 14)
		elif cid == "data":
			pcm_data = bytes.slice(pos, pos + csize)
		pos += csize + (csize & 1)
	if pcm_data.is_empty():
		return null
	var wav := AudioStreamWAV.new()
	wav.mix_rate = maxi(8000, sample_rate)
	wav.stereo = channels >= 2
	wav.format = AudioStreamWAV.FORMAT_8_BITS if bits_per_sample == 8 else AudioStreamWAV.FORMAT_16_BITS
	wav.data = pcm_data
	return wav


static func _apply_loop_mode(stream: AudioStream, is_loop: bool) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = is_loop
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = is_loop
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if is_loop:
			var bps := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var ch := 2 if wav.stereo else 1
			var frames := wav.data.size() / maxi(1, bps * ch)
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = frames
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED


static func _infer_kind(name_str: String) -> String:
	if name_str.begins_with("amb_"):
		return "amb"
	if name_str == "matter_fire_spread" or name_str == "matter_sanctity_ward":
		return "loop"
	if name_str.ends_with("_theme"):
		return "music"
	return "sfx"


# ==============================================================================
# Pooled Playback: 3D Spatial, 2D UI, Voice, Looping Ambience & Music Crossfade
# ==============================================================================

func _ensure_players() -> void:
	if _pool_3d.is_empty():
		for i in maxi(1, pool_3d_size):
			var p3 := AudioStreamPlayer3D.new()
			p3.name = "Pool3D_%d" % i
			p3.bus = BUS_SFX
			p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			p3.unit_size = 2.5
			p3.max_distance = 24.0
			add_child(p3)
			_pool_3d.append(p3)
			_pool_3d_cues.append(&"")
	if _pool_ui.is_empty():
		for i in maxi(1, pool_ui_size):
			var p2 := AudioStreamPlayer.new()
			p2.name = "PoolUI_%d" % i
			p2.bus = BUS_SFX
			add_child(p2)
			_pool_ui.append(p2)
	if _voice_player == null:
		_voice_player = AudioStreamPlayer.new()
		_voice_player.name = "VoicePlayer"
		_voice_player.bus = BUS_VOICE
		_voice_player.max_polyphony = 1
		add_child(_voice_player)
	if _amb_players.is_empty():
		for i in 2:
			var pa := AudioStreamPlayer.new()
			pa.name = "AmbBed_%d" % i
			pa.bus = BUS_AMBIENCE
			pa.volume_db = SILENT_DB
			add_child(pa)
			_amb_players.append(pa)
	if _music_players.is_empty():
		for i in 2:
			var pm := AudioStreamPlayer.new()
			pm.name = "MusicBed_%d" % i
			pm.bus = BUS_MUSIC
			pm.volume_db = SILENT_DB
			add_child(pm)
			_music_players.append(pm)


func _normalize_bus(bus: StringName) -> StringName:
	if _buses_ready and (bus == BUS_SFX or bus == BUS_MUSIC or bus == BUS_VOICE or bus == BUS_AMBIENCE or bus == BUS_MASTER):
		return bus
	if not _buses_ready:
		AudioBuses.need(SUB_BUSES)
		_buses_ready = true
	if bus == BUS_SFX or bus == BUS_MUSIC or bus == BUS_VOICE or bus == BUS_AMBIENCE or bus == BUS_MASTER:
		return bus
	return bus if AudioServer.get_bus_index(bus) != -1 else BUS_SFX


func _next_slot_seq(slot: int) -> int:
	var n: int = int(_slot_seq.get(slot, 0)) + 1
	_slot_seq[slot] = n
	return n


func _record_history(slot: int, receipt: Dictionary) -> void:
	if not _slot_history.has(slot):
		_slot_history[slot] = [receipt] as Array[Dictionary]
		_slot_history_head[slot] = 0
		return
	var arr: Array = _slot_history[slot]
	if arr.size() < MAX_HISTORY_PER_SLOT:
		arr.append(receipt)
	else:
		var head := int(_slot_history_head.get(slot, 0))
		arr[head] = receipt
		_slot_history_head[slot] = (head + 1) % MAX_HISTORY_PER_SLOT


func _acquire_3d_player() -> int:
	_ensure_players()
	var n := _pool_3d.size()
	for offset in n:
		var idx := (_pool_3d_next + offset) % n
		if not _pool_3d[idx].playing:
			_pool_3d_next = (idx + 1) % n
			return idx
	# All voices busy: round-robin steal oldest slot without growing pool.
	var stolen := _pool_3d_next
	_pool_3d_next = (_pool_3d_next + 1) % n
	return stolen


func _acquire_ui_player() -> int:
	_ensure_players()
	var n := _pool_ui.size()
	for offset in n:
		var idx := (_pool_ui_next + offset) % n
		if not _pool_ui[idx].playing:
			_pool_ui_next = (idx + 1) % n
			return idx
	var stolen := _pool_ui_next
	_pool_ui_next = (_pool_ui_next + 1) % n
	return stolen


func pool_3d_count() -> int:
	_ensure_players()
	return _pool_3d.size()


func pool_ui_count() -> int:
	_ensure_players()
	return _pool_ui.size()


func _should_throttle_cue(cue: StringName) -> bool:
	if cue_cooldown_sec <= 0.0 or cue == &"":
		return false
	if _is_headless and not enforce_cue_cooldown_in_headless:
		return false
	var now_ms := Time.get_ticks_msec()
	var min_gap_ms := int(round(cue_cooldown_sec * 1000.0))
	var prev_ms := int(_last_cue_play_ms.get(cue, -1000000))
	if now_ms - prev_ms < min_gap_ms:
		return true
	_last_cue_play_ms[cue] = now_ms
	return false


## A pooled player sounds once. Nobody holds it and so nobody can stop it: a loop begun here ran for ever, and a burning
## house, which asks every 2.4 s, had all 32 players within 75 s (docs/cloud/au/HEARD.md, fault 1). The same data, not looped.
func _once(info: Dictionary, stream: AudioStream) -> AudioStream:
	if stream == null:
		return stream
	var k := String(info["kind"])
	if k != "loop" and k != "amb" and k != "music":
		return stream
	var key := "once:%d" % stream.get_instance_id()
	if not _stream_cache.has(key):
		var copy := stream.duplicate() as AudioStream
		_apply_loop_mode(copy, false)
		_stream_cache[key] = {"stream": copy, "source": info["source"], "path": info["path"], "kind": k}
	return _stream_cache[key]["stream"]


var _trim_sn_src: Dictionary = {}
var _trim_sn: Dictionary = {}

func _trimmed(cue: StringName, volume_db: float) -> float:
	var base := volume_db if is_finite(volume_db) else 0.0
	if trim_db.is_empty():
		return base
	if not is_same(_trim_sn_src, trim_db) or _trim_sn.size() != trim_db.size():
		_trim_sn_src = trim_db
		_trim_sn.clear()
		for k: Variant in trim_db:
			_trim_sn[StringName(String(k))] = float(trim_db[k])
	return base + float(_trim_sn.get(cue, 0.0))


## Plays a 3D spatial sound cue from the bounded AudioStreamPlayer3D pool.
func play_3d(
	cue: StringName,
	pos: Vector3,
	bus: StringName = BUS_SFX,
	seed: int = 0,
	slot: int = 0,
	pitch_scale: float = 1.0,
	volume_db: float = 0.0,
	max_distance: float = 24.0,
	caption_text: String = ""
) -> Dictionary:
	if _pool_3d.is_empty():
		_ensure_players()
	var sseq: int = int(_slot_seq.get(slot, 0)) + 1
	_slot_seq[slot] = sseq
	var resolved_name: StringName = cue if _entries.has(cue) else resolve_cue_name(cue, seed, slot, sseq)
	var stream: AudioStream
	var src_str: String
	var path_str: String
	var kind_str: String
	var cached_f: Variant = _disk_fast.get(resolved_name)
	if cached_f is Array:
		var cf := cached_f as Array
		stream = cf[0]
		src_str = cf[1]
		path_str = cf[2]
		kind_str = cf[3]
	else:
		var info := resolve_stream_info(cue, seed, slot, sseq)
		resolved_name = info["resolved_name"]
		stream = info["stream"]
		src_str = info["source"]
		path_str = info["path"]
		kind_str = info["kind"]
	var safe_bus := bus if (_buses_ready and (bus == BUS_SFX or bus == BUS_MUSIC or bus == BUS_VOICE or bus == BUS_AMBIENCE or bus == BUS_MASTER)) else _normalize_bus(bus)
	if cue_cooldown_sec > 0.0 and (not _is_headless or enforce_cue_cooldown_in_headless) and _should_throttle_cue(cue):
		return {
			"ok": stream != null,
			"mode": &"3d",
			"cue": cue,
			"resolved_name": resolved_name,
			"source": src_str,
			"path": path_str,
			"bus": safe_bus,
			"pos": pos,
			"slot": slot,
			"slot_seq": sseq,
			"player_index": -1,
			"playing": false,
			"throttled": true,
			"caption_emitted": false,
			"stream": stream,
		}
	volume_db = _trimmed(resolved_name, volume_db)
	var has_voice_fn := voice_fn.is_valid()
	var p_idx := _acquire_3d_player() if not has_voice_fn else int(voice_fn.call(_pool_3d, _pool_3d_cues, cue, safe_bus, pos, volume_db, max_distance))
	if p_idx < 0:                                       # not begun; its words are still shown to who reads them
		var said := caption_text != "" and caption_text.strip_edges() != "" and emit_caption(slot, resolved_name, caption_text, safe_bus, "", safe_bus == BUS_VOICE)
		return {"ok": stream != null, "mode": &"3d", "cue": cue, "resolved_name": resolved_name, "source": src_str, "path": path_str, "bus": safe_bus,
			"pos": pos, "slot": slot, "slot_seq": sseq, "player_index": -1, "playing": false, "refused": true, "caption_emitted": said, "stream": stream}
	_pool_3d_cues[p_idx] = cue
	var p := _pool_3d[p_idx]
	var target_stream := _once({"source": src_str, "path": path_str, "kind": kind_str}, stream) if (kind_str == "loop" or kind_str == "amb" or kind_str == "music") else stream
	if p.stream != target_stream:
		if p.playing:
			p.stop()
		p.stream = target_stream
	if p.bus != safe_bus:
		p.bus = safe_bus
	p.volume_db = clampf(volume_db if is_finite(volume_db) else 0.0, SILENT_DB, 12.0)
	p.pitch_scale = clampf(pitch_scale if is_finite(pitch_scale) else 1.0, 0.25, 4.0)
	var eff_dist := maxf(1.0, max_distance if is_finite(max_distance) else 24.0)
	if p.max_distance != eff_dist:
		p.max_distance = eff_dist
	if p.is_inside_tree():
		p.global_position = pos
		if has_voice_fn:
			voice_fn.get_object().call(&"reach_ear", p)
		p.play()
	else:
		p.position = pos

	var cap_sent := false
	if caption_text != "" and caption_text.strip_edges() != "":
		cap_sent = emit_caption(slot, resolved_name, caption_text, safe_bus, "", safe_bus == BUS_VOICE)

	var receipt := {
		"ok": stream != null,
		"mode": &"3d",
		"cue": cue,
		"resolved_name": resolved_name,
		"source": src_str,
		"path": path_str,
		"bus": safe_bus,
		"pos": pos,
		"slot": slot,
		"slot_seq": sseq,
		"player_index": p_idx,
		"playing": p.playing,
		"caption_emitted": cap_sent,
		"stream": stream,
	}
	_record_history(slot, receipt)
	sound_played.emit(receipt)
	return receipt


## Plays a non-positional 2D UI or global cue from the bounded UI AudioStreamPlayer pool.
func play_ui(
	cue: StringName,
	seed: int = 0,
	slot: int = 0,
	bus: StringName = BUS_SFX,
	volume_db: float = 0.0,
	pitch_scale: float = 1.0,
	caption_text: String = ""
) -> Dictionary:
	_ensure_players()
	var sseq := _next_slot_seq(slot)
	var info := resolve_stream_info(cue, seed, slot, sseq)
	var stream: AudioStream = info["stream"]
	var safe_bus := _normalize_bus(bus)
	if _should_throttle_cue(cue):
		return {
			"ok": stream != null,
			"mode": &"ui",
			"cue": cue,
			"resolved_name": info["resolved_name"],
			"source": info["source"],
			"path": info["path"],
			"bus": safe_bus,
			"slot": slot,
			"slot_seq": sseq,
			"player_index": -1,
			"playing": false,
			"throttled": true,
			"caption_emitted": false,
			"stream": stream,
		}
	var p_idx := _acquire_ui_player()
	var p := _pool_ui[p_idx]
	p.stop()
	p.stream = stream
	p.bus = safe_bus
	p.volume_db = clampf(_trimmed(info["resolved_name"], volume_db), SILENT_DB, 12.0)
	p.pitch_scale = clampf(pitch_scale if is_finite(pitch_scale) else 1.0, 0.25, 4.0)
	if p.is_inside_tree():
		p.play()

	var cap_sent := false
	if caption_text.strip_edges() != "":
		cap_sent = emit_caption(slot, info["resolved_name"], caption_text, safe_bus, "", safe_bus == BUS_VOICE)

	var receipt := {
		"ok": stream != null,
		"mode": &"ui",
		"cue": cue,
		"resolved_name": info["resolved_name"],
		"source": info["source"],
		"path": info["path"],
		"bus": safe_bus,
		"slot": slot,
		"slot_seq": sseq,
		"player_index": p_idx,
		"playing": p.playing,
		"caption_emitted": cap_sent,
		"stream": stream,
	}
	_record_history(slot, receipt)
	sound_played.emit(receipt)
	return receipt


## Plays a spoken dialogue or bark AudioStream (or cue) on the Voice bus and dispatches captions.
func play_voice(
	stream_or_cue: Variant,
	slot: int = 0,
	speaker: String = "",
	text: String = "",
	seed: int = 0,
	is_dialogue: bool = true,
	volume_db: float = 0.0
) -> Dictionary:
	_ensure_players()
	var sseq := _next_slot_seq(slot)
	var stream: AudioStream = null
	var cue_name := &"voice"
	var src_tag := "procedural"
	if stream_or_cue is AudioStream:
		stream = stream_or_cue as AudioStream
		cue_name = StringName("voice_%s" % (speaker.to_lower() if speaker != "" else "line"))
	else:
		var c := StringName(str(stream_or_cue))
		var info := resolve_stream_info(c, seed, slot, sseq)
		stream = info["stream"]
		cue_name = info["resolved_name"]
		src_tag = String(info["source"])

	_voice_player.bus = _normalize_bus(BUS_VOICE)
	var play_allowed := true
	if voice_conductor != null:
		if is_dialogue:
			voice_conductor.begin_dialogue_voice(stream.get_length() if stream != null else 1.2)
		else:
			play_allowed = voice_conductor.request_ambient(speaker, 1 if _voice_player.playing else 0, false)
	if play_allowed:
		if _voice_player.playing:
			_voice_player.stop()
		_voice_player.stream = stream
		_voice_player.volume_db = clampf(_trimmed(&"voice", volume_db), SILENT_DB, 12.0)
		if _voice_player.is_inside_tree() and stream != null:
			_voice_player.play()

	var cap_sent := false
	if text.strip_edges() != "":
		cap_sent = emit_caption(slot, cue_name, text, BUS_VOICE, speaker, is_dialogue)

	var receipt := {
		"ok": stream != null,
		"mode": &"voice",
		"cue": cue_name,
		"resolved_name": cue_name,
		"source": src_tag,
		"bus": BUS_VOICE,
		"slot": slot,
		"slot_seq": sseq,
		"speaker": speaker,
		"playing": _voice_player.playing,
		"caption_emitted": cap_sent,
		"stream": stream,
	}
	_record_history(slot, receipt)
	sound_played.emit(receipt)
	return receipt


## Plays a cue looked up directly from a semantic audio_audit cover tag (e.g. "spell:heat:cast").
func play_cover(
	tag: String,
	pos: Vector3 = Vector3.ZERO,
	is_3d: bool = true,
	bus: StringName = BUS_SFX,
	seed: int = 0,
	slot: int = 0
) -> Dictionary:
	var next_seq := int(_slot_seq.get(slot, 0)) + 1
	var cue := resolve_cover(tag, seed, slot, next_seq)
	if cue == &"":
		cue = StringName(tag.replace(":", "_"))
	if is_3d:
		return play_3d(cue, pos, bus, seed, slot)
	return play_ui(cue, seed, slot, bus)


## Smoothly crossfades the looping Ambience bus bed to `cue` (pass &"" to fade out to silence).
func set_ambience(
	cue: StringName,
	fade_sec: float = 2.0,
	seed: int = 0,
	slot: int = 0,
	volume_db: float = DEFAULT_AMBIENCE_DB
) -> Dictionary:
	_ensure_players()
	ensure_buses()
	var target_lin := db_to_linear(clampf(volume_db if is_finite(volume_db) else DEFAULT_AMBIENCE_DB, SILENT_DB, 6.0))
	var rate := 1.0 / maxf(0.05, fade_sec if is_finite(fade_sec) else 2.0)

	if cue == &"":
		_amb_current_cue = &""
		_amb_targets[0] = 0.0
		_amb_targets[1] = 0.0
		_amb_fade_rates[0] = rate
		_amb_fade_rates[1] = rate
		if fade_sec <= 0.001:
			for pa: AudioStreamPlayer in _amb_players:
				pa.volume_db = SILENT_DB
				pa.stop()
		return {"ok": true, "cue": &"", "resolved_name": &"", "source": "none", "crossfading": fade_sec > 0.001}

	var resolved := resolve_cue_name(cue, seed, slot, 0)
	if resolved == _amb_current_cue:
		_amb_targets[_amb_active_idx] = target_lin
		_amb_fade_rates[_amb_active_idx] = rate
		return {
			"ok": true,
			"cue": cue,
			"resolved_name": resolved,
			"source": "unchanged",
			"crossfading": false,
			"active_channel": _amb_active_idx,
		}

	var info := resolve_stream_info(resolved, seed, slot, 0)
	var stream: AudioStream = info["stream"]
	_apply_loop_mode(stream, true)

	var prev_idx := _amb_active_idx
	var next_idx := 1 - _amb_active_idx
	_amb_active_idx = next_idx
	_amb_current_cue = resolved

	# Fade outgoing bed down
	_amb_targets[prev_idx] = 0.0
	_amb_fade_rates[prev_idx] = rate

	# Start incoming bed cleanly from silence and fade up
	var p := _amb_players[next_idx]
	p.stop()
	p.bus = BUS_AMBIENCE
	p.stream = stream
	p.volume_db = SILENT_DB
	_amb_targets[next_idx] = target_lin
	_amb_fade_rates[next_idx] = rate
	if fade_sec <= 0.001:
		p.volume_db = linear_to_db(maxf(target_lin, MIN_LINEAR_GAIN))
		_amb_players[prev_idx].volume_db = SILENT_DB
		_amb_players[prev_idx].stop()
	if p.is_inside_tree() and stream != null:
		p.play()

	return {
		"ok": stream != null,
		"cue": cue,
		"resolved_name": resolved,
		"source": info["source"],
		"crossfading": fade_sec > 0.001,
		"active_channel": next_idx,
		"stream": stream,
	}


## Smoothly crossfades the looping Music bus bed to `cue` (remembers track resume position).
func set_music(
	cue: StringName,
	fade_sec: float = 2.5,
	seed: int = 0,
	volume_db: float = -9.0
) -> Dictionary:
	if music_yields and cue != &"":
		return {"ok": true, "cue": cue, "resolved_name": &"", "source": "yields", "crossfading": false}
	_ensure_players()
	ensure_buses()
	var target_lin := db_to_linear(clampf(volume_db if is_finite(volume_db) else -9.0, SILENT_DB, 6.0))
	var rate := 1.0 / maxf(0.05, fade_sec if is_finite(fade_sec) else 2.5)

	if cue == &"":
		if _music_current_cue != &"" and _music_players[_music_active_idx].playing:
			_music_positions[_music_current_cue] = _music_players[_music_active_idx].get_playback_position()
		_music_current_cue = &""
		_music_targets[0] = 0.0
		_music_targets[1] = 0.0
		_music_fade_rates[0] = rate
		_music_fade_rates[1] = rate
		if fade_sec <= 0.001:
			for pm: AudioStreamPlayer in _music_players:
				pm.volume_db = SILENT_DB
				pm.stop()
		return {"ok": true, "cue": &"", "resolved_name": &"", "source": "none", "crossfading": fade_sec > 0.001}

	var resolved := resolve_cue_name(cue, seed, 0, 0)
	if resolved == _music_current_cue:
		_music_targets[_music_active_idx] = target_lin
		_music_fade_rates[_music_active_idx] = rate
		return {"ok": true, "cue": cue, "resolved_name": resolved, "source": "unchanged", "crossfading": false}

	var info := resolve_stream_info(resolved, seed, 0, 0)
	var stream: AudioStream = info["stream"]
	_apply_loop_mode(stream, true)

	var prev_idx := _music_active_idx
	if _music_current_cue != &"" and _music_players[prev_idx].playing:
		_music_positions[_music_current_cue] = _music_players[prev_idx].get_playback_position()

	var next_idx := 1 - _music_active_idx
	_music_active_idx = next_idx
	_music_current_cue = resolved
	_music_ch_cues[next_idx] = resolved

	_music_targets[prev_idx] = 0.0
	_music_fade_rates[prev_idx] = rate

	var p := _music_players[next_idx]
	p.stop()
	p.bus = BUS_MUSIC
	p.stream = stream
	p.volume_db = SILENT_DB
	_music_targets[next_idx] = target_lin
	_music_fade_rates[next_idx] = rate
	if fade_sec <= 0.001:
		p.volume_db = linear_to_db(maxf(target_lin, MIN_LINEAR_GAIN))
		_music_players[prev_idx].volume_db = SILENT_DB
		_music_players[prev_idx].stop()
	if p.is_inside_tree() and stream != null:
		p.play(float(_music_positions.get(resolved, 0.0)))

	return {
		"ok": stream != null,
		"cue": cue,
		"resolved_name": resolved,
		"source": info["source"],
		"crossfading": fade_sec > 0.001,
		"active_channel": next_idx,
		"stream": stream,
	}


## Deterministic crossfade step (called from _process and directly testable headlessly).
func tick_crossfade(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	_step_pair(_amb_players, _amb_targets, _amb_fade_rates, delta, false)
	_step_pair(_music_players, _music_targets, _music_fade_rates, delta, true)


func _step_pair(players: Array[AudioStreamPlayer], targets: Array[float], rates: Array[float], delta: float, track_pos: bool) -> void:
	for i in players.size():
		var p := players[i]
		var cur_lin := 0.0 if p.volume_db <= SILENT_DB + 0.1 else db_to_linear(p.volume_db)
		var want := float(targets[i])
		var step := delta * float(rates[i])
		var next_lin := move_toward(cur_lin, want, step)
		if next_lin <= MIN_LINEAR_GAIN:
			p.volume_db = SILENT_DB
			if p.playing and want <= MIN_LINEAR_GAIN:
				if track_pos and _music_ch_cues[i] != &"":
					_music_positions[_music_ch_cues[i]] = p.get_playback_position()
				p.stop()
		else:
			p.volume_db = linear_to_db(next_lin)


func current_ambience() -> StringName:
	return _amb_current_cue


func current_music() -> StringName:
	return _music_current_cue


func ambience_state() -> Dictionary:
	_ensure_players()
	return {
		"current_cue": _amb_current_cue,
		"active_channel": _amb_active_idx,
		"ch0_db": _amb_players[0].volume_db,
		"ch1_db": _amb_players[1].volume_db,
		"ch0_target": _amb_targets[0],
		"ch1_target": _amb_targets[1],
		"ch0_playing": _amb_players[0].playing,
		"ch1_playing": _amb_players[1].playing,
	}


# ==============================================================================
# Accessibility Caption Dispatch (G-33, per-slot isolated)
# ==============================================================================

func emit_subtitle(slot: int, cue_name: StringName, text: String, speaker: String = "", bus: StringName = BUS_VOICE) -> bool:
	return emit_caption(slot, cue_name, text, bus, speaker, true)


func emit_bark_caption(slot: int, cue_name: StringName, text: String, speaker: String = "", bus: StringName = BUS_VOICE) -> bool:
	return emit_caption(slot, cue_name, text, bus, speaker, false)


## While true the cues still sound but nobody reads their captions: ValleyActivityStations holds it while its
## simulators work (they caption in torque and metres a second), and then says the one plain line itself.
var captions_hushed := false


func emit_caption(
	slot: int,
	cue_name: StringName,
	text: String,
	bus: StringName = BUS_SFX,
	speaker: String = "",
	is_dialogue: bool = false
) -> bool:
	var clean_text := text.strip_edges()
	if clean_text == "" or captions_hushed:
		return false
	var allowed := subtitles_enabled(slot) if is_dialogue else bark_captions_enabled(slot)
	if not allowed:
		return false
	var formatted := clean_text
	var sp := speaker.strip_edges()
	if sp != "" and caption_speaker_names_enabled(slot):
		formatted = "%s: %s" % [sp, clean_text]
	var safe_bus := _normalize_bus(bus)
	if not _slot_captions.has(slot):
		_slot_captions[slot] = [] as Array[Dictionary]
	var rec := {
		"slot": slot,
		"cue_name": cue_name,
		"text": formatted,
		"raw_text": clean_text,
		"speaker": sp,
		"bus": safe_bus,
		"is_dialogue": is_dialogue,
	}
	(_slot_captions[slot] as Array).append(rec)
	caption_emitted.emit(slot, cue_name, formatted, safe_bus)
	return true


func captions_for_slot(slot: int) -> Array[Dictionary]:
	if not _slot_captions.has(slot):
		return []
	var out: Array[Dictionary] = []
	for d: Dictionary in (_slot_captions[slot] as Array):
		out.append(d.duplicate(true))
	return out


func history_for_slot(slot: int) -> Array[Dictionary]:
	if not _slot_history.has(slot):
		return []
	var arr: Array = _slot_history[slot]
	var n := arr.size()
	var head := int(_slot_history_head.get(slot, 0))
	var out: Array[Dictionary] = []
	if head == 0 or n < MAX_HISTORY_PER_SLOT:
		for d: Dictionary in arr:
			out.append(d.duplicate(true))
	else:
		for i in n:
			out.append((arr[(head + i) % n] as Dictionary).duplicate(true))
	return out


func clear_slot_logs(slot: int = -1) -> void:
	if slot < 0:
		_slot_captions.clear()
		_slot_history.clear()
		_slot_history_head.clear()
	else:
		_slot_captions.erase(slot)
		_slot_history.erase(slot)
		_slot_history_head.erase(slot)


# ==============================================================================
# MaterialAudio Bridge (res://surfaces/material_audio.gd)
# ==============================================================================

func bridge_material_audio(mat_audio: MaterialAudio) -> void:
	if mat_audio == null:
		return
	if not mat_audio.sfx_played.is_connected(_on_material_sfx_played):
		mat_audio.sfx_played.connect(_on_material_sfx_played)
	if not mat_audio.bark_voiced.is_connected(_on_material_bark_voiced):
		mat_audio.bark_voiced.connect(_on_material_bark_voiced)
	if not (mat_audio in _bridged_materials):
		_bridged_materials.append(mat_audio)


func unbridge_material_audio(mat_audio: MaterialAudio) -> void:
	if mat_audio == null:
		return
	if mat_audio.sfx_played.is_connected(_on_material_sfx_played):
		mat_audio.sfx_played.disconnect(_on_material_sfx_played)
	if mat_audio.bark_voiced.is_connected(_on_material_bark_voiced):
		mat_audio.bark_voiced.disconnect(_on_material_bark_voiced)
	_bridged_materials.erase(mat_audio)


func unbridge_all_material_audio() -> void:
	for ma: MaterialAudio in _bridged_materials.duplicate():
		unbridge_material_audio(ma)
	_bridged_materials.clear()


func _on_material_sfx_played(ev: Dictionary) -> void:
	var slot := int(ev.get("player_slot", 0))
	var cue := StringName(ev.get("cue", &""))
	var pos_v: Variant = ev.get("pos", Vector3.ZERO)
	var pos := pos_v as Vector3 if pos_v is Vector3 else Vector3.ZERO
	var pitch := float(ev.get("pitch", 1.0))
	if pos == Vector3.ZERO and body_fn.is_valid():       # MaterialAudio.play_sfx was not told where
		var at: Variant = body_fn.call(slot)
		if at is Vector3:
			pos = at
	if ask_fn.is_valid() and bool(ask_fn.call(cue, pos, slot)):
		return
	play_3d(cue, pos, BUS_SFX, 0, slot, pitch)


func _on_material_bark_voiced(ev: Dictionary) -> void:
	var slot := int(ev.get("player_slot", 0))
	var speaker := String(ev.get("speaker", ""))
	var profile := String(ev.get("profile", "hearthfolk"))
	var text := String(ev.get("text", ""))
	if bark_fn.is_valid():                             # FolkVoices: a voice made beforehand, or none; nothing is made here
		bark_fn.call(speaker, profile, text, slot)
		if text.strip_edges() != "":
			emit_caption(slot, StringName("voice_%s" % (speaker.to_lower() if speaker != "" else "line")), text, BUS_VOICE, speaker, false)
		return
	if passing_voices(slot) == "off":                  # the words are shown, no voice is made up for them
		if text.strip_edges() != "":
			emit_caption(slot, StringName("voice_%s" % (speaker.to_lower() if speaker != "" else "line")), text, BUS_VOICE, speaker, false)
		return
	var notes: Array = ev.get("notes_hz", []) if ev.get("notes_hz") is Array else []
	var cadence := float(ev.get("cadence_s", 0.08))
	var sseq := int(ev.get("slot_seq", 0))
	var bark_seed := RealmRng.hash_string("%s:%s:%d" % [speaker, profile, sseq])
	var wav := ProceduralFoley.synthesize_bark(notes, cadence, bark_seed)
	play_voice(wav, slot, speaker, text, bark_seed, false)
