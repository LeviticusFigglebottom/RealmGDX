class_name BiomeSoundscapeSynth
extends RefCounted
## Deterministic 37-Biome Procedural Soundscape, Weather & Diurnal AudioStreamWAV Synthesizer
## for REALM: Living World (docs/GAME_PLAN.md §7.1 Risk #12).
##
## Features & Guarantees:
##   - Maps ALL 37 canonical biomes from `data/biomes/_index.json` + `data/biomes/*.json` (via `DataRoot`)
##     into 8 distinct acoustic bed families with biome-specific diurnal, wind, reverb, and shelter metadata.
##   - Synthesizes rich, seamless-loop 16-bit mono `AudioStreamWAV` beds for:
##       * 8 Biome Beds: `meadow_breeze_birds`, `forest_canopy_rustle`, `alpine_high_wind`,
##         `wetland_water_frogs`, `coastal_surf_gulls`, `desert_dry_wind`, `tundra_ice_creak`,
##         `underdeep_cavern_drips`
##       * 5 Weather & Shelter Overlays: `rain_patter_steady`, `storm_thunder_rumble`,
##         `blizzard_howl`, `sandstorm_grit_hiss`, `hearth_fire_crackle`
##       * 2 Diurnal Modulators: `diurnal_day_birds`, `diurnal_night_crickets`
##   - Asset-first upgrade hook: resolves existing studio `.ogg`/`.wav`/`.mp3` beds via `SoundBank`
##     or an override directory when dropped on disk, seamlessly synthesizing deterministic loops otherwise.
##   - Strict DSP & Determinism Guarantees:
##       * Uses ONLY canonical `RealmRng` (res://core/rng.gd) — ZERO raw engine RNG calls.
##       * Clip-safe (`|sample| <= 0.85`), DC-free (`abs(dc_offset) < 0.005`), finite samples.
##       * Seamless loop boundaries (`|end - start| < 0.05`) via overlap-wrap + circular zero-crossing alignment.
##       * Pure derived state — ZERO player singletons, ZERO raw keys, ZERO `var_to_bytes`.

const SAMPLE_RATE := 22050
const DEFAULT_LOOP_SEC := 3.0
const MAX_PEAK := 0.80
const HARD_CLIP_LIMIT := 0.85
const MAX_DC_OFFSET := 0.005
const MAX_LOOP_SEAM := 0.05
const DEFAULT_SEED := 37012
const TWO_PI := TAU

## 8 canonical biome acoustic bed families covering all 37 biomes.
const BIOME_BED_FAMILIES: Array[StringName] = [
	&"meadow_breeze_birds",
	&"forest_canopy_rustle",
	&"alpine_high_wind",
	&"wetland_water_frogs",
	&"coastal_surf_gulls",
	&"desert_dry_wind",
	&"tundra_ice_creak",
	&"underdeep_cavern_drips",
]

## 5 canonical weather & indoor-shelter acoustic overlays (coupled to WeatherClimateSim).
const WEATHER_OVERLAYS: Array[StringName] = [
	&"rain_patter_steady",
	&"storm_thunder_rumble",
	&"blizzard_howl",
	&"sandstorm_grit_hiss",
	&"hearth_fire_crackle",
]

## 2 diurnal acoustic modulator loops (dawn/day birdsong & cicadas vs night crickets & owls).
const DIURNAL_OVERLAYS: Array[StringName] = [
	&"diurnal_day_birds",
	&"diurnal_night_crickets",
]

## All 15 deterministic looping acoustic layers synthesized by BiomeSoundscapeSynth.
const ALL_LAYERS: Array[StringName] = [
	&"meadow_breeze_birds",
	&"forest_canopy_rustle",
	&"alpine_high_wind",
	&"wetland_water_frogs",
	&"coastal_surf_gulls",
	&"desert_dry_wind",
	&"tundra_ice_creak",
	&"underdeep_cavern_drips",
	&"rain_patter_steady",
	&"storm_thunder_rumble",
	&"blizzard_howl",
	&"sandstorm_grit_hiss",
	&"hearth_fire_crackle",
	&"diurnal_day_birds",
	&"diurnal_night_crickets",
]

## Optional studio disk-asset cue mappings probed via SoundBank when studio assets are present.
const STUDIO_LAYER_CUES := {
	&"underdeep_cavern_drips": &"amb_crypt",
	&"hearth_fire_crackle": &"fire_hearth",
}

## Explicit 1-to-1 acoustic bed family assignment for all 37 canonical biomes.
const BIOME_TO_BED_FAMILY := {
	# 1. Meadow breeze & birds (5)
	"temperate_meadow": &"meadow_breeze_birds",
	"blossom_vale": &"meadow_breeze_birds",
	"chalk_downs": &"meadow_breeze_birds",
	"steppe": &"meadow_breeze_birds",
	"savanna": &"meadow_breeze_birds",
	# 2. Forest canopy rustle (7)
	"mixed_forest": &"forest_canopy_rustle",
	"deepwood": &"forest_canopy_rustle",
	"birch_hills": &"forest_canopy_rustle",
	"witchwood": &"forest_canopy_rustle",
	"pine_upland": &"forest_canopy_rustle",
	"jungle": &"forest_canopy_rustle",
	"fungal_forest": &"forest_canopy_rustle",
	# 3. Alpine high wind (5)
	"alpine": &"alpine_high_wind",
	"highland_moor": &"alpine_high_wind",
	"skyshard_reach": &"alpine_high_wind",
	"karst": &"alpine_high_wind",
	"crystal_barrens": &"alpine_high_wind",
	# 4. Wetland water & frogs (5)
	"lakeland": &"wetland_water_frogs",
	"fen": &"wetland_water_frogs",
	"river_delta": &"wetland_water_frogs",
	"mangrove": &"wetland_water_frogs",
	"oasis": &"wetland_water_frogs",
	# 5. Coastal surf & gulls (3)
	"coastal_cliffs": &"coastal_surf_gulls",
	"archipelago": &"coastal_surf_gulls",
	"salt_marsh": &"coastal_surf_gulls",
	# 6. Desert dry wind (8)
	"desert_dunes": &"desert_dry_wind",
	"redrock_canyon": &"desert_dry_wind",
	"badlands": &"desert_dry_wind",
	"ashlands": &"desert_dry_wind",
	"obsidian_fields": &"desert_dry_wind",
	"blighted_land": &"desert_dry_wind",
	"necropolis_plain": &"desert_dry_wind",
	"warscar": &"desert_dry_wind",
	# 7. Tundra ice creak (3)
	"tundra": &"tundra_ice_creak",
	"glacier": &"tundra_ice_creak",
	"taiga": &"tundra_ice_creak",
	# 8. Underdeep cavern drips (1)
	"underdeep": &"underdeep_cavern_drips",
}

## Human-readable display labels for telemetry, HUD, and Acoustic Studio dashboards.
const LAYER_DISPLAY_NAMES := {
	&"meadow_breeze_birds": "Meadow Breeze & Birds",
	&"forest_canopy_rustle": "Forest Canopy Rustle",
	&"alpine_high_wind": "Alpine High Wind",
	&"wetland_water_frogs": "Wetland Water & Frogs",
	&"coastal_surf_gulls": "Coastal Surf & Gulls",
	&"desert_dry_wind": "Desert Dry Wind",
	&"tundra_ice_creak": "Tundra Ice Creak",
	&"underdeep_cavern_drips": "Underdeep Cavern Drips",
	&"rain_patter_steady": "Steady Rain Patter",
	&"storm_thunder_rumble": "Storm Thunder Rumble",
	&"blizzard_howl": "Blizzard Gale Howl",
	&"sandstorm_grit_hiss": "Sandstorm Grit Hiss",
	&"hearth_fire_crackle": "Sheltered Hearth Crackle",
	&"diurnal_day_birds": "Dawn/Day Birdsong & Cicadas",
	&"diurnal_night_crickets": "Night Crickets & Owls",
}

## 8 logarithmic center frequencies (Hz) for spectral band energy analysis.
const SPECTRUM_BAND_HZ: Array[float] = [70.0, 160.0, 360.0, 780.0, 1550.0, 2950.0, 5100.0, 7800.0]
const SPECTRUM_BAND_LABELS: PackedStringArray = ["70", "160", "360", "780", "1.6k", "3.0k", "5.1k", "7.8k"]

var _stream_cache: Dictionary = {}   # cache_key -> Dictionary{stream, source, path, layer}
var _biome_catalog: Dictionary = {}  # biome_id -> Dictionary
var _biome_order: Array[String] = []
var _catalog_loaded: bool = false


func _init(auto_load_catalog: bool = true) -> void:
	if auto_load_catalog:
		load_biome_catalog()


func clear_cache() -> void:
	_stream_cache.clear()


func cache_size() -> int:
	return _stream_cache.size()


## P1 perf: takes a loop made by synthesize_layer on a worker, so resolve_layer_stream finds it (same key, same bytes).
func adopt_procedural(layer_id: StringName, p_seed: int, wav: AudioStreamWAV) -> void:
	var norm := StringName(String(layer_id).strip_edges().to_lower())
	var key := "proc:%s:%d" % [String(norm), p_seed]
	if wav != null and is_valid_layer(norm) and not _stream_cache.has(key):
		_stream_cache[key] = {"stream": wav, "source": "procedural", "path": "", "layer": norm}


static func all_layers() -> Array[StringName]:
	return ALL_LAYERS.duplicate()


static func biome_bed_families() -> Array[StringName]:
	return BIOME_BED_FAMILIES.duplicate()


static func weather_overlays() -> Array[StringName]:
	return WEATHER_OVERLAYS.duplicate()


static func diurnal_overlays() -> Array[StringName]:
	return DIURNAL_OVERLAYS.duplicate()


static func is_valid_layer(layer_id: StringName) -> bool:
	return layer_id in ALL_LAYERS


static func layer_display_name(layer_id: StringName) -> String:
	return String(LAYER_DISPLAY_NAMES.get(layer_id, String(layer_id).capitalize()))


# ==============================================================================
# Canonical 37-Biome Acoustic Catalog Loader (DataRoot)
# ==============================================================================

## Loads all 37 canonical biomes from `data/biomes/_index.json` + `data/biomes/*.json` via `DataRoot`
## and constructs deterministic acoustic bed, reverb, shelter, and diurnal profiles for each.
func load_biome_catalog() -> Dictionary:
	_biome_catalog.clear()
	_biome_order.clear()
	_catalog_loaded = true

	var idx_raw: Variant = DataRoot.load_json("biomes/_index.json")
	if not (idx_raw is Dictionary):
		return {"ok": false, "error": "missing_biome_index", "count": 0}
	var entries: Variant = (idx_raw as Dictionary).get("biomes", [])
	if not (entries is Array):
		return {"ok": false, "error": "invalid_biome_index", "count": 0}

	for item_v: Variant in (entries as Array):
		if not (item_v is Dictionary):
			continue
		var idx_entry := item_v as Dictionary
		var bid := String(idx_entry.get("id", "")).strip_edges().to_lower()
		if bid == "":
			continue
		var raw_b: Variant = DataRoot.load_json("biomes/%s.json" % bid)
		var bdict: Dictionary = raw_b if (raw_b is Dictionary) else {}
		var prof := _build_biome_acoustic_profile(bid, idx_entry, bdict)
		_biome_catalog[bid] = prof
		_biome_order.append(bid)

	return {
		"ok": not _biome_order.is_empty(),
		"count": _biome_order.size(),
		"biomes": _biome_order.duplicate(),
	}


func all_biome_ids() -> Array[String]:
	if not _catalog_loaded:
		load_biome_catalog()
	return _biome_order.duplicate()


func has_biome(biome_id: String) -> bool:
	if not _catalog_loaded:
		load_biome_catalog()
	return _biome_catalog.has(biome_id.strip_edges().to_lower())


func resolve_biome_profile(biome_id: String) -> Dictionary:
	if not _catalog_loaded:
		load_biome_catalog()
	var key := biome_id.strip_edges().to_lower().replace("-", "_").replace(" ", "_")
	if _biome_catalog.has(key):
		return (_biome_catalog[key] as Dictionary).duplicate(true)
	if key != "" and BIOME_TO_BED_FAMILY.has(key):
		return _build_biome_acoustic_profile(key, {"id": key}, {})
	if _biome_catalog.has("temperate_meadow"):
		return (_biome_catalog["temperate_meadow"] as Dictionary).duplicate(true)
	return _build_biome_acoustic_profile("temperate_meadow", {"id": "temperate_meadow", "family": "temperate", "layer": "surface"}, {})


## Returns the exact mapping of all loaded biome_ids -> bed_family counts for verification & dashboards.
func family_distribution() -> Dictionary:
	if not _catalog_loaded:
		load_biome_catalog()
	var counts: Dictionary = {}
	for fam: StringName in BIOME_BED_FAMILIES:
		counts[String(fam)] = 0
	for bid: String in _biome_order:
		var prof: Dictionary = _biome_catalog[bid]
		var bf := String(prof["bed_family"])
		counts[bf] = int(counts.get(bf, 0)) + 1
	return counts


static func _classify_bed_family(bid: String, family: String, layer: String) -> StringName:
	if layer == "underground" or family == "subterranean" or bid == "underdeep":
		return &"underdeep_cavern_drips"
	if BIOME_TO_BED_FAMILY.has(bid):
		return BIOME_TO_BED_FAMILY[bid] as StringName
	match family:
		"coastal":
			return &"coastal_surf_gulls"
		"wetland":
			return &"wetland_water_frogs"
		"cold":
			return &"tundra_ice_creak"
		"highland":
			return &"alpine_high_wind"
		"arid", "hot", "volcanic", "dark":
			return &"desert_dry_wind"
		"tropical":
			return &"forest_canopy_rustle"
		_:
			return &"meadow_breeze_birds"


static func _build_biome_acoustic_profile(bid: String, idx_entry: Dictionary, raw: Dictionary) -> Dictionary:
	var family := String(raw.get("family", idx_entry.get("family", "temperate"))).strip_edges().to_lower()
	var layer := String(idx_entry.get("layer", "underground" if family == "subterranean" else "surface")).strip_edges().to_lower()
	var display_name := String(raw.get("name", idx_entry.get("name", bid.capitalize())))
	var is_sub := (layer == "underground" or family == "subterranean" or bid == "underdeep")
	var bed_family := _classify_bed_family(bid, family, layer)

	var default_reverb := &"open_meadow"
	if is_sub or bed_family == &"underdeep_cavern_drips":
		default_reverb = &"underdeep_crypt"
	elif bed_family == &"forest_canopy_rustle":
		default_reverb = &"dense_forest"

	var wth: Dictionary = raw.get("weather", {}) if raw.get("weather") is Dictionary else {}
	var wind_mult := clampf(float(wth.get("wind_mult", 0.0 if is_sub else 1.0)), 0.0, 2.5)
	if not is_finite(wind_mult):
		wind_mult = 1.0

	var tone: Dictionary = raw.get("tone", {}) if raw.get("tone") is Dictionary else {}
	var dread := clampf(float(tone.get("dread", 0.3)), 0.0, 1.0)
	var whimsy := clampf(float(tone.get("whimsy", 0.5)), 0.0, 1.0)

	var amb: Dictionary = raw.get("ambience", {}) if raw.get("ambience") is Dictionary else {}
	var day_tags: Array[String] = []
	var night_tags: Array[String] = []
	if amb.get("day") is Array:
		for dv: Variant in (amb["day"] as Array):
			day_tags.append(String(dv).strip_edges().to_lower())
	if amb.get("night") is Array:
		for nv: Variant in (amb["night"] as Array):
			night_tags.append(String(nv).strip_edges().to_lower())

	# Diurnal acoustic weights derived cleanly from biome family & ambience tags
	var day_activity := 0.0
	var night_activity := 0.0
	if not is_sub:
		match bed_family:
			&"meadow_breeze_birds":
				day_activity = 0.78
				night_activity = 0.72
			&"forest_canopy_rustle":
				day_activity = 0.72
				night_activity = 0.65
			&"wetland_water_frogs":
				day_activity = 0.55
				night_activity = 0.80
			&"coastal_surf_gulls":
				day_activity = 0.42
				night_activity = 0.28
			&"alpine_high_wind":
				day_activity = 0.34
				night_activity = 0.24
			&"desert_dry_wind":
				day_activity = 0.26
				night_activity = 0.36
			&"tundra_ice_creak":
				day_activity = 0.18
				night_activity = 0.14
			_:
				day_activity = 0.45
				night_activity = 0.45
		if bid in ["glacier", "ashlands", "obsidian_fields", "blighted_land", "warscar"]:
			day_activity *= 0.35
			night_activity *= 0.40
		elif bid in ["blossom_vale", "jungle", "temperate_meadow", "savanna"]:
			day_activity = minf(1.0, day_activity * 1.15)
			night_activity = minf(1.0, night_activity * 1.10)

	return {
		"biome_id": bid,
		"biome_name": display_name,
		"family": family,
		"layer": layer,
		"bed_family": bed_family,
		"default_reverb": default_reverb,
		"blocks_open_sky_rain": is_sub,
		"wind_sensitivity": snappedf(wind_mult, 0.01),
		"dread_bias": snappedf(dread, 0.01),
		"whimsy_bias": snappedf(whimsy, 0.01),
		"diurnal_day_layer": &"" if is_sub else &"diurnal_day_birds",
		"diurnal_night_layer": &"" if is_sub else &"diurnal_night_crickets",
		"day_activity": snappedf(day_activity, 0.01),
		"night_activity": snappedf(night_activity, 0.01),
		"day_tags": day_tags,
		"night_tags": night_tags,
	}


# ==============================================================================
# Asset-First Resolution Hook (SoundBank / Disk Upgrade -> Procedural Fallback)
# ==============================================================================

## Resolves an acoustic layer stream asset-first:
##   1. Checks `override_dir` (`.ogg`, `.wav`, `.mp3` under `amb/`, `soundscape/`, or root) when provided.
##   2. Checks `sound_bank` for on-disk studio assets (`source == "disk"` ONLY) matching either the
##      exact layer cue name or `STUDIO_LAYER_CUES` when `allow_studio_aliases` is true.
##   3. Falls back seamlessly to cached deterministic procedural `AudioStreamWAV` synthesis.
func resolve_layer_stream(
	layer_id: StringName,
	sound_bank: SoundBank = null,
	p_seed: int = DEFAULT_SEED,
	prefer_procedural: bool = false,
	override_dir: String = "",
	allow_studio_aliases: bool = false,
	recorded_only: bool = false
) -> Dictionary:
	var norm := StringName(String(layer_id).strip_edges().to_lower())
	if not is_valid_layer(norm):
		norm = &"meadow_breeze_birds"

	# 1. Asset-first disk probe
	if not prefer_procedural:
		if override_dir.strip_edges() != "":
			var ov_hit := _try_load_override_disk_asset(String(norm), override_dir.strip_edges())
			if ov_hit.get("stream", null) != null:
				return {
					"ok": true,
					"layer": norm,
					"source": "disk",
					"path": String(ov_hit["path"]),
					"stream": ov_hit["stream"],
					"cached": false,
				}
		if sound_bank != null:
			var disk_key := "disk:%s:%d" % [String(norm), 1 if allow_studio_aliases else 0]
			if _stream_cache.has(disk_key):
				var cd: Dictionary = _stream_cache[disk_key]
				return {
					"ok": true,
					"layer": norm,
					"source": "disk",
					"path": String(cd["path"]),
					"stream": cd["stream"],
					"cached": true,
				}
			var candidates: Array[StringName] = [norm, StringName("amb_" + String(norm))]
			if allow_studio_aliases and STUDIO_LAYER_CUES.has(norm):
				candidates.append(STUDIO_LAYER_CUES[norm] as StringName)
			for cand: StringName in candidates:
				var info := sound_bank.resolve_stream_info(cand, p_seed, 0, 0)
				if String(info.get("source", "")) == "disk" and info.get("stream", null) != null:
					var st := info["stream"] as AudioStream
					_set_stream_loop(st, true)
					var rec := {"stream": st, "source": "disk", "path": String(info.get("path", "")), "layer": norm}
					_stream_cache[disk_key] = rec
					return {
						"ok": true,
						"layer": norm,
						"source": "disk",
						"path": rec["path"],
						"stream": st,
						"cached": false,
					}

	# 2. Deterministic procedural seamless-loop AudioStreamWAV (cached by layer + seed)
	var proc_key := "proc:%s:%d" % [String(norm), p_seed]
	if _stream_cache.has(proc_key):
		var cp: Dictionary = _stream_cache[proc_key]
		return {
			"ok": true,
			"layer": norm,
			"source": "procedural",
			"path": "",
			"stream": cp["stream"],
			"cached": true,
		}

	if recorded_only:                  # nobody would hear a made loop (150 to 400 ms of the caller's frame): no stream
		return {"ok": false, "layer": norm, "source": "procedural", "path": "", "stream": null, "cached": false}
	var wav := synthesize_layer(norm, p_seed, DEFAULT_LOOP_SEC)
	_stream_cache[proc_key] = {"stream": wav, "source": "procedural", "path": "", "layer": norm}
	return {
		"ok": wav != null,
		"layer": norm,
		"source": "procedural",
		"path": "",
		"stream": wav,
		"cached": false,
	}


static func _try_load_override_disk_asset(layer_name: String, override_dir: String) -> Dictionary:
	var subdirs: PackedStringArray = ["soundscape", "amb", ""]
	for sub: String in subdirs:
		var base_dir := override_dir if sub == "" else override_dir.path_join(sub)
		for ext: String in SoundBank.ASSET_EXTS:
			var full_path := base_dir.path_join(layer_name + ext)
			if not FileAccess.file_exists(full_path):
				continue
			var st: AudioStream = null
			var low := full_path.to_lower()
			if low.ends_with(".wav"):
				st = SoundBank._load_raw_wav(full_path)
			elif low.ends_with(".ogg"):
				st = AudioStreamOggVorbis.load_from_file(full_path)
			elif low.ends_with(".mp3"):
				st = AudioStreamMP3.load_from_file(full_path)
			if st != null:
				_set_stream_loop(st, true)
				return {"stream": st, "path": full_path}
	return {"stream": null, "path": ""}


static func _set_stream_loop(stream: AudioStream, is_loop: bool) -> void:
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


# ==============================================================================
# Deterministic Seamless-Loop AudioStreamWAV Synthesizer (RealmRng ONLY!)
# ==============================================================================

## Synthesizes a deterministic, clip-safe (|sample| <= 0.85), DC-free (|dc| < 0.005),
## seamless-loop (`|end - start| < 0.05`) 16-bit mono `AudioStreamWAV` for `layer_id`.
static func synthesize_layer(
	layer_id: StringName,
	p_seed: int = DEFAULT_SEED,
	duration_sec: float = DEFAULT_LOOP_SEC
) -> AudioStreamWAV:
	var lname := String(layer_id).strip_edges().to_lower()
	if lname == "":
		lname = "meadow_breeze_birds"
	var dur := clampf(duration_sec if is_finite(duration_sec) else DEFAULT_LOOP_SEC, 1.5, 8.0)
	var n_samples := maxi(8192, int(round(dur * float(SAMPLE_RATE))))
	var overlap := mini(n_samples / 4, int(round(0.36 * float(SAMPLE_RATE))))
	var total_n := n_samples + overlap

	var buf := PackedFloat32Array()
	buf.resize(total_n)
	buf.fill(0.0)

	var lhash := RealmRng.hash_string("realm_soundscape:" + lname)
	var target_peak := _render_layer_recipe(buf, total_n, n_samples, lname, p_seed, lhash)
	return _finalize_seamless_loop(buf, n_samples, overlap, target_peak)


static func _render_layer_recipe(
	buf: PackedFloat32Array,
	total_n: int,
	loop_n: int,
	lname: String,
	p_seed: int,
	lhash: int
) -> float:
	var loop_dur := float(loop_n) / float(SAMPLE_RATE)
	var total_dur := float(total_n) / float(SAMPLE_RATE)

	match lname:
		# ---------- 8 Biome Acoustic Bed Families ----------
		"meadow_breeze_birds":
			# Warm grass breeze + airy hedgerow rustle + skylark warbles + faint meadow bee hum
			_add_lfo_noise_bed(buf, total_n, loop_dur, 260.0, 760.0, 1.35, "bp", 0.33, 0.56, p_seed, lhash, 10)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 1850.0, 3200.0, 1.25, "bp", 0.66, 0.24, p_seed, lhash, 11)
			_add_periodic_harmonic_bed(buf, total_n, loop_dur, [188.0, 376.0], [0.09, 0.05], 1.0, p_seed, lhash, 12)
			_add_bird_phrases(buf, total_n, 0.22, total_dur - 0.55, 6, 2850.0, 4450.0, 0.11, 0.28, p_seed, lhash, 13)
			return 0.64

		"forest_canopy_rustle":
			# Layered canopy foliage sway + soft woodland brook + low timber creak + distant thrush
			_add_lfo_noise_bed(buf, total_n, loop_dur, 460.0, 1320.0, 1.3, "bp", 0.33, 0.52, p_seed, lhash, 20)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 2300.0, 4100.0, 1.15, "bp", 0.66, 0.30, p_seed, lhash, 21)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 95.0, 210.0, 1.6, "lp", 0.33, 0.34, p_seed, lhash, 22)
			_add_droplets(buf, total_n, 0.15, total_dur - 0.35, 14, 460.0, 1250.0, 0.18, p_seed, lhash, 23)
			_add_bird_phrases(buf, total_n, 0.35, total_dur - 0.70, 4, 1950.0, 3050.0, 0.13, 0.20, p_seed, lhash, 24)
			return 0.66

		"alpine_high_wind":
			# High-altitude resonant mountain ridge wind + deep valley draught + crisp ice-air tail
			_add_lfo_noise_bed(buf, total_n, loop_dur, 380.0, 1180.0, 3.8, "bp", 0.33, 0.58, p_seed, lhash, 30)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 72.0, 220.0, 1.3, "lp", 0.33, 0.44, p_seed, lhash, 31)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 1650.0, 3150.0, 1.8, "bp", 0.66, 0.24, p_seed, lhash, 32)
			return 0.70

		"wetland_water_frogs":
			# Lapping marsh reeds + abundant liquid bubbles + resonant frog croaks + marsh hum
			_add_lfo_noise_bed(buf, total_n, loop_dur, 210.0, 620.0, 1.45, "bp", 0.66, 0.46, p_seed, lhash, 40)
			_add_droplets(buf, total_n, 0.12, total_dur - 0.28, 28, 280.0, 1180.0, 0.30, p_seed, lhash, 41)
			for k in 4:
				var t0 := 0.28 + float(k) * (loop_dur / 3.9)
				if t0 < total_dur - 0.28:
					_add_frog_croak(buf, total_n, t0, 0.19, 118.0 + float(k % 2) * 22.0, 154.0, 0.32, p_seed, lhash, 42 + k)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 2900.0, 4200.0, 2.2, "bp", 0.66, 0.14, p_seed, lhash, 48)
			return 0.66

		"coastal_surf_gulls":
			# Synchronized rolling surf swell (low wave body + whitecap spray) + wheeling seagull calls
			_add_surf_waves(buf, total_n, loop_dur, 2, 0.76, p_seed, lhash, 50)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 1200.0, 2400.0, 1.4, "bp", 0.33, 0.22, p_seed, lhash, 52)
			_add_gull_calls(buf, total_n, 0.45, total_dur - 0.85, 3, 0.24, p_seed, lhash, 54)
			return 0.72

		"desert_dry_wind":
			# Hollow warm canyon formant + fine sand-shimmer hiss + dry sunlit shimmer drone
			_add_lfo_noise_bed(buf, total_n, loop_dur, 330.0, 880.0, 2.9, "bp", 0.33, 0.54, p_seed, lhash, 60)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 2100.0, 4050.0, 1.5, "bp", 0.66, 0.34, p_seed, lhash, 61)
			_add_periodic_harmonic_bed(buf, total_n, loop_dur, [260.0, 520.0], [0.10, 0.05], 0.33, p_seed, lhash, 62)
			_add_grains(buf, total_n, 0.10, total_dur - 0.20, 24, 2400.0, 5600.0, 0.012, 0.18, p_seed, lhash, 63)
			return 0.66

		"tundra_ice_creak":
			# Piercing arctic wind whistle + deep glacial stress groan + sharp crystalline ice creaks
			_add_lfo_noise_bed(buf, total_n, loop_dur, 580.0, 1540.0, 4.5, "bp", 0.33, 0.56, p_seed, lhash, 70)
			_add_ice_groans(buf, total_n, 0.30, total_dur - 0.70, 3, 0.36, p_seed, lhash, 71)
			_add_crystalline_pings(buf, total_n, 0.25, total_dur - 0.60, 8, 1850.0, 4900.0, 0.18, 0.26, p_seed, lhash, 72)
			return 0.68

		"underdeep_cavern_drips":
			# Deep subterranean stone room tone + faint cold shaft draft + echoing cave water-pool drips
			_add_lfo_noise_bed(buf, total_n, loop_dur, 42.0, 128.0, 1.35, "lp", 0.33, 0.58, p_seed, lhash, 80)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 155.0, 310.0, 3.4, "bp", 0.33, 0.22, p_seed, lhash, 81)
			_add_cavern_drips(buf, total_n, 0.20, total_dur - 0.55, 7, 0.44, p_seed, lhash, 82)
			return 0.68

		# ---------- 5 Weather & Indoor-Shelter Overlays ----------
		"rain_patter_steady":
			# Broadband steady rain curtain + thatch/earth body + dense stochastic raindrop patter
			_add_lfo_noise_bed(buf, total_n, loop_dur, 320.0, 880.0, 1.1, "lp", 0.33, 0.38, p_seed, lhash, 90)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 1300.0, 3600.0, 1.05, "bp", 0.66, 0.52, p_seed, lhash, 91)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 3800.0, 6200.0, 1.1, "hp", 0.66, 0.34, p_seed, lhash, 92)
			_add_grains(buf, total_n, 0.04, total_dur - 0.08, 110, 1800.0, 6600.0, 0.010, 0.32, p_seed, lhash, 93)
			_add_droplets(buf, total_n, 0.05, total_dur - 0.12, 34, 650.0, 2400.0, 0.22, p_seed, lhash, 94)
			return 0.74

		"storm_thunder_rumble":
			# Deep rolling sub-bass thunder swells + pressure squall + resonant sky-crack tail
			_add_lfo_noise_bed(buf, total_n, loop_dur, 36.0, 140.0, 1.5, "lp", 0.33, 0.78, p_seed, lhash, 100)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 150.0, 410.0, 1.7, "bp", 0.66, 0.42, p_seed, lhash, 101)
			_add_thunder_rolls(buf, total_n, loop_dur, 0.65, p_seed, lhash, 102)
			return 0.78

		"blizzard_howl":
			# Dual screaming high-Q arctic gale bands + stinging ice-pellet hiss + deep whiteout roar
			_add_lfo_noise_bed(buf, total_n, loop_dur, 440.0, 1380.0, 5.2, "bp", 0.33, 0.62, p_seed, lhash, 110)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 920.0, 2150.0, 4.0, "bp", 0.66, 0.36, p_seed, lhash, 111)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 62.0, 190.0, 1.3, "lp", 0.33, 0.48, p_seed, lhash, 112)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 2900.0, 5600.0, 1.2, "hp", 0.66, 0.28, p_seed, lhash, 113)
			return 0.76

		"sandstorm_grit_hiss":
			# Abrasive dense sand curtain + howling dune gusts + rapid crisp grit-grain impacts
			_add_lfo_noise_bed(buf, total_n, loop_dur, 1650.0, 4700.0, 1.15, "bp", 0.66, 0.56, p_seed, lhash, 120)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 4100.0, 7100.0, 1.2, "hp", 0.33, 0.38, p_seed, lhash, 121)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 310.0, 940.0, 2.5, "bp", 0.33, 0.44, p_seed, lhash, 122)
			_add_grains(buf, total_n, 0.03, total_dur - 0.08, 120, 2600.0, 7400.0, 0.008, 0.42, p_seed, lhash, 123)
			return 0.76

		"hearth_fire_crackle":
			# Cozy low ember rumble + flickering warm flame flutter + crisp dry oak-log crackles & pops
			_add_lfo_noise_bed(buf, total_n, loop_dur, 90.0, 310.0, 1.25, "lp", 0.66, 0.58, p_seed, lhash, 130)
			_add_lfo_noise_bed(buf, total_n, loop_dur, 390.0, 980.0, 1.5, "bp", 1.33, 0.34, p_seed, lhash, 131)
			_add_grains(buf, total_n, 0.04, total_dur - 0.10, 76, 2200.0, 7500.0, 0.009, 0.58, p_seed, lhash, 132)
			return 0.72

		# ---------- 2 Diurnal Modulators ----------
		"diurnal_day_birds":
			# Bright dawn/daytime skylark & songthrush melodic chirps + gentle warm cicada buzz
			_add_bird_phrases(buf, total_n, 0.14, total_dur - 0.34, 9, 2600.0, 4650.0, 0.12, 0.54, p_seed, lhash, 140)
			_add_bird_phrases(buf, total_n, 0.28, total_dur - 0.45, 5, 1750.0, 2850.0, 0.15, 0.36, p_seed, lhash, 141)
			_add_periodic_harmonic_bed(buf, total_n, loop_dur, [3680.0, 4180.0], [0.12, 0.10], 2.0, p_seed, lhash, 142)
			return 0.62

		"diurnal_night_crickets":
			# Pulsed rhythmic night cricket stridulation chorus + soft distant owl hoots
			_add_cricket_chorus(buf, total_n, loop_dur, 0.52, p_seed, lhash, 150)
			_add_owl_hoots(buf, total_n, 0.42, total_dur - 0.80, 2, 0.34, p_seed, lhash, 152)
			return 0.60

		_:
			_add_lfo_noise_bed(buf, total_n, loop_dur, 320.0, 820.0, 1.6, "bp", 0.33, 0.48, p_seed, lhash, 190)
			return 0.60


# ==============================================================================
# DSP Analysis, Hashing & Hygiene Inspection
# ==============================================================================

## Deterministic SHA-256 hex digest of an AudioStreamWAV's format header & PCM16 payload.
static func pcm_sha256(stream: AudioStreamWAV) -> String:
	if stream == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var hdr := "sndsc_wav:%d:%d:%d:%d:%d:%d|" % [
		stream.mix_rate,
		int(stream.format),
		1 if stream.stereo else 0,
		int(stream.loop_mode),
		stream.loop_begin,
		stream.loop_end,
	]
	ctx.update(hdr.to_utf8_buffer())
	ctx.update(stream.data)
	return ctx.finish().hex_encode()


## Inspects a 16-bit mono AudioStreamWAV for audio hygiene:
## sample_count, peak_abs, dc_offset, rms, loop_seam_delta, clipped, has_nan.
static func inspect_wav(stream: AudioStreamWAV) -> Dictionary:
	if stream == null or stream.data.is_empty():
		return {
			"sample_count": 0,
			"duration_s": 0.0,
			"peak_abs": 0.0,
			"dc_offset": 0.0,
			"rms": 0.0,
			"loop_seam_delta": 0.0,
			"first_sample": 0.0,
			"last_sample": 0.0,
			"loop_mode": 0,
			"clipped": false,
			"has_nan": false,
		}
	var bytes := stream.data
	var n := bytes.size() / 2
	var peak := 0.0
	var sum_v := 0.0
	var sum_sq := 0.0
	var first_v := 0.0
	var last_v := 0.0
	for i in n:
		var v := float(bytes.decode_s16(i * 2)) / 32767.0
		if i == 0:
			first_v = v
		if i == n - 1:
			last_v = v
		var av := absf(v)
		if av > peak:
			peak = av
		sum_v += v
		sum_sq += v * v
	var mean := sum_v / float(maxi(1, n))
	var rms := sqrt(sum_sq / float(maxi(1, n)))
	return {
		"sample_count": n,
		"duration_s": snappedf(float(n) / float(maxi(1, stream.mix_rate)), 0.001),
		"peak_abs": peak,
		"dc_offset": mean,
		"rms": rms,
		"loop_seam_delta": absf(last_v - first_v),
		"first_sample": first_v,
		"last_sample": last_v,
		"loop_mode": int(stream.loop_mode),
		"clipped": peak > HARD_CLIP_LIMIT + 1e-4,
		"has_nan": (not is_finite(peak)) or (not is_finite(mean)) or (not is_finite(rms)),
	}


## Extracts a downsampled waveform envelope (min/max pairs in [-1, 1]) for oscillogram rendering.
static func extract_waveform_peaks(stream: AudioStreamWAV, bins: int = 128) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var count := clampi(bins, 8, 512)
	if stream == null or stream.data.is_empty():
		for _i in count:
			out.append(Vector2.ZERO)
		return out
	var bytes := stream.data
	var n := bytes.size() / 2
	var span := float(n) / float(count)
	for b in count:
		var i0 := clampi(int(floor(float(b) * span)), 0, n - 1)
		var i1 := clampi(int(ceil(float(b + 1) * span)), i0 + 1, n)
		var lo := 1.0
		var hi := -1.0
		var stride := maxi(1, (i1 - i0) / 32)
		var i := i0
		while i < i1:
			var v := float(bytes.decode_s16(i * 2)) / 32767.0
			if v < lo:
				lo = v
			if v > hi:
				hi = v
			i += stride
		if lo > hi:
			lo = 0.0
			hi = 0.0
		out.append(Vector2(lo, hi))
	return out


## Computes normalized 8-band spectral energy (Goertzel DFT over Hann-windowed frames) in [0.0, 1.0].
static func analyze_spectrum_bands(stream: AudioStreamWAV) -> PackedFloat32Array:
	var energies := PackedFloat32Array()
	energies.resize(SPECTRUM_BAND_HZ.size())
	energies.fill(0.0)
	if stream == null or stream.data.is_empty():
		return energies
	var bytes := stream.data
	var n := bytes.size() / 2
	var sr := float(maxi(8000, stream.mix_rate))
	var win_len := mini(1024, n)
	if win_len < 64:
		return energies
	var frames := mini(8, maxi(1, n / win_len))
	var step := maxi(1, (n - win_len) / maxi(1, frames - 1)) if frames > 1 else 0

	var raw_e := PackedFloat32Array()
	raw_e.resize(SPECTRUM_BAND_HZ.size())
	raw_e.fill(0.0)

	# Precompute Hann window
	var hann := PackedFloat32Array()
	hann.resize(win_len)
	for i in win_len:
		hann[i] = 0.5 - 0.5 * cos(TWO_PI * float(i) / float(win_len - 1))

	for f_idx in frames:
		var base := clampi(f_idx * step, 0, n - win_len)
		var frame := PackedFloat32Array()
		frame.resize(win_len)
		for i in win_len:
			frame[i] = (float(bytes.decode_s16((base + i) * 2)) / 32767.0) * hann[i]
		for b in SPECTRUM_BAND_HZ.size():
			var hz := SPECTRUM_BAND_HZ[b]
			# Average 3 tightly spaced probes around each band center for smooth broadband estimation
			var band_pow := 0.0
			for mult: float in [0.85, 1.0, 1.18]:
				var probe_hz := clampf(hz * mult, 25.0, sr * 0.46)
				var omega := TWO_PI * probe_hz / sr
				var coeff := 2.0 * cos(omega)
				var q0 := 0.0
				var q1 := 0.0
				var q2 := 0.0
				for i in win_len:
					q0 = coeff * q1 - q2 + frame[i]
					q2 = q1
					q1 = q0
				var mag2 := maxf(0.0, q1 * q1 + q2 * q2 - q1 * q2 * coeff)
				band_pow += sqrt(mag2) / float(win_len)
			raw_e[b] += band_pow / 3.0

	var max_e := 1e-6
	for b in raw_e.size():
		raw_e[b] /= float(frames)
		if raw_e[b] > max_e:
			max_e = raw_e[b]
	for b in raw_e.size():
		# Mild perceptual log compression so both bass & high-band air stay readable
		var ratio := raw_e[b] / max_e
		energies[b] = clampf(pow(ratio, 0.58), 0.0, 1.0)
	return energies


# ==============================================================================
# Deterministic DSP Primitives (RealmRng SplitMix64 ONLY — ZERO raw RNG!)
# ==============================================================================

static func _rng_f(p_seed: int, lhash: int, key: int) -> float:
	return RealmRng.draw_f01(p_seed, lhash, RealmRng.STREAM_CNT_TEXT, key, 0)


static func _rng_state(p_seed: int, lhash: int, layer: int) -> int:
	return RealmRng.draw_u64(p_seed, lhash, RealmRng.STREAM_CNT_TEXT, layer, 0)


static func _add_lfo_noise_bed(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	fc_min: float,
	fc_max: float,
	q: float,
	mode: String,
	lfo_hz: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var max_fc := 0.45 * sr_f
	var k := clampf(1.0 / maxf(q, 0.5), 0.12, 2.0)
	var mode_id := 0 if mode == "lp" else (2 if mode == "hp" else 1)
	var cycles := maxf(1.0, round(lfo_hz * loop_dur))
	var q_lfo := cycles / maxf(loop_dur, 0.25)
	var lfo_ph := _rng_f(p_seed, lhash, layer + 500) * TWO_PI
	var st := _rng_state(p_seed, lhash, layer)
	var ic1 := 0.0
	var ic2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var a3 := 0.0

	for i in total_n:
		if (i & 31) == 0:
			var t := float(i) * inv_sr
			var m := 0.5 + 0.5 * sin(TWO_PI * q_lfo * t + lfo_ph)
			var fc := clampf(lerpf(fc_min, fc_max, m), 24.0, max_fc)
			var g := tan(PI * fc / sr_f)
			a1 = 1.0 / (1.0 + g * (g + k))
			a2 = g * a1
			a3 = g * a2
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3 := v0 - ic2
		var v1 := a1 * ic1 + a2 * v3
		var v2 := ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var sig := v2 if mode_id == 0 else ((v0 - k * v1 - v2) if mode_id == 2 else v1)
		buf[i] += sig * amp


static func _add_periodic_harmonic_bed(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	freqs: Array,
	amps: Array,
	am_hz: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	var q_am := maxf(1.0, round(am_hz * loop_dur)) / maxf(loop_dur, 0.25)
	var cnt := mini(freqs.size(), amps.size())
	for k in cnt:
		var f_q := maxf(1.0, round(float(freqs[k]) * loop_dur)) / maxf(loop_dur, 0.25)
		var a := float(amps[k])
		var ph := _rng_f(p_seed, lhash, layer + k) * TWO_PI
		for i in total_n:
			var t := float(i) * inv_sr
			var mod := 0.72 + 0.28 * sin(TWO_PI * q_am * t + float(k))
			buf[i] += sin(TWO_PI * f_q * t + ph) * mod * a


static func _add_surf_waves(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	wave_cycles: int,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var w_hz := float(maxi(1, wave_cycles)) / maxf(loop_dur, 0.5)
	var st_lo := _rng_state(p_seed, lhash, layer)
	var st_hi := _rng_state(p_seed, lhash, layer + 1)
	var ic1_l := 0.0
	var ic2_l := 0.0
	var ic1_h := 0.0
	var ic2_h := 0.0
	var a1_l := 0.0
	var a2_l := 0.0
	var a3_l := 0.0
	var a1_h := 0.0
	var a2_h := 0.0
	var a3_h := 0.0
	var k_l := 0.85
	var k_h := 0.75

	for i in total_n:
		var t := float(i) * inv_sr
		var swell := 0.5 - 0.5 * cos(TWO_PI * w_hz * t)
		var foam := pow(swell, 2.2)
		if (i & 31) == 0:
			var g_l := tan(PI * clampf(lerpf(110.0, 520.0, swell), 30.0, 0.44 * sr_f) / sr_f)
			a1_l = 1.0 / (1.0 + g_l * (g_l + k_l))
			a2_l = g_l * a1_l
			a3_l = g_l * a2_l
			var g_h := tan(PI * clampf(lerpf(850.0, 3100.0, foam), 80.0, 0.44 * sr_f) / sr_f)
			a1_h = 1.0 / (1.0 + g_h * (g_h + k_h))
			a2_h = g_h * a1_h
			a3_h = g_h * a2_h

		st_lo += -7046029254386353131
		var zl: int = st_lo
		zl = (zl ^ (((zl >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		zl = (zl ^ (((zl >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		zl = zl ^ (((zl >> 1) & 0x7fffffffffffffff) >> 30)
		var v0l := float((zl >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3l := v0l - ic2_l
		var v1l := a1_l * ic1_l + a2_l * v3l
		var v2l := ic2_l + a2_l * ic1_l + a3_l * v3l
		ic1_l = 2.0 * v1l - ic1_l
		ic2_l = 2.0 * v2l - ic2_l

		st_hi += -7046029254386353131
		var zh: int = st_hi
		zh = (zh ^ (((zh >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		zh = (zh ^ (((zh >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		zh = zh ^ (((zh >> 1) & 0x7fffffffffffffff) >> 30)
		var v0h := float((zh >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3h := v0h - ic2_h
		var v1h := a1_h * ic1_h + a2_h * v3h
		var v2h := ic2_h + a2_h * ic1_h + a3_h * v3h
		ic1_h = 2.0 * v1h - ic1_h
		ic2_h = 2.0 * v2h - ic2_h

		buf[i] += (v2l * (0.45 + 0.55 * swell) + v1h * (0.18 + 0.55 * foam)) * amp


static func _add_bird_phrases(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	f_min: float,
	f_max: float,
	phrase_dur: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var len_n := maxi(32, int(round(phrase_dur * sr_f)))
	for idx in count:
		var kc := layer * 67 + idx * 5
		var t0 := start_s + _rng_f(p_seed, lhash, kc) * maxf(0.05, span_s)
		var f_a := lerpf(f_min, f_max * 0.85, _rng_f(p_seed, lhash, kc + 1))
		var f_b := lerpf(f_min * 1.05, f_max, _rng_f(p_seed, lhash, kc + 2))
		var trill_hz := lerpf(16.0, 34.0, _rng_f(p_seed, lhash, kc + 3))
		var ca := (0.48 + 0.52 * _rng_f(p_seed, lhash, kc + 4)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + len_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var phase := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var dt := float(i - i0) * inv_sr
			var f := lerpf(f_a, f_b, u) * (1.0 + 0.055 * sin(TWO_PI * trill_hz * dt))
			phase += TWO_PI * f * inv_sr
			var env := sin(u * PI)
			buf[i] += (sin(phase) * 0.76 + sin(phase * 2.0) * 0.24) * env * ca


static func _add_gull_calls(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var call_n := int(round(0.28 * sr_f))
	for idx in count:
		var kc := layer * 53 + idx * 4
		var t0 := start_s + _rng_f(p_seed, lhash, kc) * maxf(0.1, span_s)
		var f_top := lerpf(2100.0, 2650.0, _rng_f(p_seed, lhash, kc + 1))
		var f_bot := lerpf(1220.0, 1560.0, _rng_f(p_seed, lhash, kc + 2))
		var ca := (0.55 + 0.45 * _rng_f(p_seed, lhash, kc + 3)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + call_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var phase := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var f := lerpf(f_top, f_bot, pow(u, 0.75))
			phase += TWO_PI * f * inv_sr
			var env := sin(minf(1.0, u / 0.18) * PI * 0.5) * cos(maxf(0.0, (u - 0.35) / 0.65) * PI * 0.5)
			buf[i] += (sin(phase) * 0.68 + sin(phase * 2.02) * 0.22 + sin(phase * 3.01) * 0.10) * env * ca


static func _add_frog_croak(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	dur_s: float,
	f0_start: float,
	f0_end: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var i0 := clampi(int(round(start_s * sr_f)), 0, total_n - 1)
	var len_n := maxi(32, int(round(dur_s * sr_f)))
	var i1 := mini(total_n, i0 + len_n)
	var inv_l := 1.0 / float(maxi(1, i1 - i0))
	var g1 := tan(PI * 410.0 / sr_f)
	var a11 := 1.0 / (1.0 + g1 * (g1 + 0.20))
	var a12 := g1 * a11
	var a13 := g1 * a12
	var ic1 := 0.0
	var ic2 := 0.0
	var phase := _rng_f(p_seed, lhash, layer) * 0.5
	for i in range(i0, i1):
		var u := float(i - i0) * inv_l
		var dt := float(i - i0) * inv_sr
		var f0 := lerpf(f0_start, f0_end, u) * (1.0 + 0.08 * sin(TWO_PI * 26.0 * dt))
		phase += f0 * inv_sr
		if phase >= 1.0:
			phase -= floorf(phase)
		var pulse := (2.0 * phase - 1.0) * 0.70 + sin(TWO_PI * phase) * 0.30
		var v3 := pulse - ic2
		var v1 := a11 * ic1 + a12 * v3
		var v2 := ic2 + a12 * ic1 + a13 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var env := sin(u * PI)
		buf[i] += v1 * env * amp


static func _add_ice_groans(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var len_n := int(round(0.42 * sr_f))
	for idx in count:
		var kc := layer * 47 + idx * 3
		var t0 := start_s + _rng_f(p_seed, lhash, kc) * maxf(0.1, span_s)
		var f_a := lerpf(64.0, 96.0, _rng_f(p_seed, lhash, kc + 1))
		var f_b := f_a * lerpf(1.22, 1.55, _rng_f(p_seed, lhash, kc + 2))
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + len_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var ph := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var f := lerpf(f_a, f_b, sin(u * PI))
			ph += TWO_PI * f * inv_sr
			var env := sin(u * PI)
			buf[i] += (sin(ph) * 0.62 + sin(ph * 1.51) * 0.25 + sin(ph * 2.38) * 0.13) * env * amp


static func _add_crystalline_pings(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	f_min: float,
	f_max: float,
	decay_s: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var max_n := int(round(decay_s * 4.5 * sr_f))
	var inv_d := 1.0 / maxf(decay_s, 0.02)
	for idx in count:
		var kc := layer * 71 + idx * 3
		var t0 := start_s + _rng_f(p_seed, lhash, kc) * maxf(0.05, span_s)
		var f := lerpf(f_min, f_max, _rng_f(p_seed, lhash, kc + 1))
		var ca := (0.40 + 0.60 * _rng_f(p_seed, lhash, kc + 2)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + max_n)
		var p1 := 0.0
		var p2 := 0.0
		for i in range(i0, i1):
			var dt := float(i - i0) * inv_sr
			p1 += TWO_PI * f * inv_sr
			p2 += TWO_PI * (f * 1.498) * inv_sr
			var env := minf(1.0, dt / 0.003) * exp(-dt * inv_d * 3.0)
			buf[i] += (sin(p1) * 0.68 + sin(p2) * 0.32) * env * ca


static func _add_cavern_drips(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var tap_delays: Array[float] = [0.0, 0.095, 0.215, 0.365]
	var tap_gains: Array[float] = [1.0, 0.44, 0.22, 0.10]
	for idx in count:
		var kc := layer * 79 + idx * 4
		var t0 := start_s + _rng_f(p_seed, lhash, kc) * maxf(0.1, span_s)
		var f0 := lerpf(680.0, 1580.0, _rng_f(p_seed, lhash, kc + 1))
		var d_dur := lerpf(0.032, 0.055, _rng_f(p_seed, lhash, kc + 2))
		var da := (0.50 + 0.50 * _rng_f(p_seed, lhash, kc + 3)) * amp
		var len_n := maxi(24, int(round(d_dur * sr_f)))
		for tap in tap_delays.size():
			var ti0 := clampi(int(round((t0 + tap_delays[tap]) * sr_f)), 0, total_n - 1)
			var ti1 := mini(total_n, ti0 + len_n)
			var inv_l := 1.0 / float(maxi(1, ti1 - ti0))
			var ph := 0.0
			var g := da * tap_gains[tap]
			for i in range(ti0, ti1):
				var u := float(i - ti0) * inv_l
				var f := f0 * (1.0 + 1.15 * u * u)
				ph += TWO_PI * f * inv_sr
				var env := sin(minf(1.0, u / 0.12) * PI * 0.5) * exp(-u * 4.2)
				buf[i] += sin(ph) * env * g


static func _add_droplets(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	f_min: float,
	f_max: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	for idx in count:
		var kb := layer * 89 + idx * 4
		var t0 := start_s + _rng_f(p_seed, lhash, kb) * maxf(0.05, span_s)
		var f0 := lerpf(f_min, f_max * 0.65, _rng_f(p_seed, lhash, kb + 1))
		var b_dur := lerpf(0.015, 0.042, _rng_f(p_seed, lhash, kb + 2))
		var ba := (0.35 + 0.65 * _rng_f(p_seed, lhash, kb + 3)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var len_n := maxi(16, int(round(b_dur * sr_f)))
		var i1 := mini(total_n, i0 + len_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var ph := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var f := minf(f_max, f0 * (1.0 + 1.35 * u * u))
			ph += TWO_PI * f * inv_sr
			buf[i] += sin(ph) * sin(u * PI) * ba


static func _add_grains(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	fc_min: float,
	fc_max: float,
	grain_dur: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var g_len := clampi(int(round(grain_dur * sr_f)), 16, 768)
	var decay := 5.2 / maxf(grain_dur, 0.004)
	for idx in count:
		var kg := layer * 97 + idx * 3
		var t0 := start_s + _rng_f(p_seed, lhash, kg) * maxf(0.02, span_s)
		var fc := lerpf(fc_min, fc_max, _rng_f(p_seed, lhash, kg + 1))
		var ga := (0.35 + 0.65 * _rng_f(p_seed, lhash, kg + 2)) * amp
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + g_len)
		var g_c := tan(PI * clampf(fc, 100.0, 0.44 * sr_f) / sr_f)
		var a1 := 1.0 / (1.0 + g_c * (g_c + 0.25))
		var a2 := g_c * a1
		var a3 := g_c * a2
		var st := _rng_state(p_seed, lhash, kg + 701)
		var ic1 := 0.0
		var ic2 := 0.0
		for i in range(i0, i1):
			var dt := float(i - i0) * inv_sr
			st += -7046029254386353131
			var z: int = st
			z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
			z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
			z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
			var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
			var v3 := v0 - ic2
			var v1 := a1 * ic1 + a2 * v3
			var v2 := ic2 + a2 * ic1 + a3 * v3
			ic1 = 2.0 * v1 - ic1
			ic2 = 2.0 * v2 - ic2
			buf[i] += v1 * exp(-dt * decay) * ga


static func _add_thunder_rolls(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var st := _rng_state(p_seed, lhash, layer)
	var ic1 := 0.0
	var ic2 := 0.0
	var g := tan(PI * 95.0 / sr_f)
	var a1 := 1.0 / (1.0 + g * (g + 0.72))
	var a2 := g * a1
	var a3 := g * a2
	var roll_hz := 1.0 / maxf(loop_dur, 0.5)
	var rumble_hz := 3.0 / maxf(loop_dur, 0.5)
	var ph := _rng_f(p_seed, lhash, layer + 10) * TWO_PI
	for i in total_n:
		var t := float(i) * inv_sr
		st += -7046029254386353131
		var z: int = st
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 29)) * -4658895280553007687
		z = (z ^ (((z >> 1) & 0x7fffffffffffffff) >> 26)) * -7723592293110705685
		z = z ^ (((z >> 1) & 0x7fffffffffffffff) >> 30)
		var v0 := float((z >> 16) & 0xFFFF) * (2.0 / 65536.0) - 1.0
		var v3 := v0 - ic2
		var v1 := a1 * ic1 + a2 * v3
		var v2 := ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		var env := (0.45 + 0.55 * sin(TWO_PI * roll_hz * t + ph)) * (0.68 + 0.32 * sin(TWO_PI * rumble_hz * t))
		buf[i] += v2 * env * amp


static func _add_cricket_chorus(
	buf: PackedFloat32Array,
	total_n: int,
	loop_dur: float,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var inv_sr := 1.0 / float(SAMPLE_RATE)
	# Exact integer cycles over loop_dur for seamless looping stridulation
	var f1 := maxf(1.0, round(4120.0 * loop_dur)) / loop_dur
	var f2 := maxf(1.0, round(4540.0 * loop_dur)) / loop_dur
	var chirp_rate := maxf(2.0, round(3.0 * loop_dur)) / loop_dur
	var pulse_rate := maxf(8.0, round(24.0 * loop_dur)) / loop_dur
	var ph1 := _rng_f(p_seed, lhash, layer) * TWO_PI
	var ph2 := _rng_f(p_seed, lhash, layer + 1) * TWO_PI
	for i in total_n:
		var t := float(i) * inv_sr
		var burst := maxf(0.0, sin(TWO_PI * chirp_rate * t))
		var gate := pow(burst, 1.8) * (0.5 + 0.5 * sin(TWO_PI * pulse_rate * t))
		var burst2 := maxf(0.0, sin(TWO_PI * chirp_rate * t + 2.1))
		var gate2 := pow(burst2, 2.0) * (0.5 + 0.5 * sin(TWO_PI * (pulse_rate * 1.25) * t + 1.0))
		buf[i] += (sin(TWO_PI * f1 * t + ph1) * gate * 0.62 + sin(TWO_PI * f2 * t + ph2) * gate2 * 0.42) * amp


static func _add_owl_hoots(
	buf: PackedFloat32Array,
	total_n: int,
	start_s: float,
	span_s: float,
	count: int,
	amp: float,
	p_seed: int,
	lhash: int,
	layer: int
) -> void:
	var sr_f := float(SAMPLE_RATE)
	var inv_sr := 1.0 / sr_f
	var hoot_n := int(round(0.32 * sr_f))
	for idx in count:
		var kc := layer * 43 + idx * 3
		var t0 := start_s + _rng_f(p_seed, lhash, kc) * maxf(0.1, span_s)
		var f_hi := lerpf(410.0, 465.0, _rng_f(p_seed, lhash, kc + 1))
		var f_lo := f_hi * 0.84
		var i0 := clampi(int(round(t0 * sr_f)), 0, total_n - 1)
		var i1 := mini(total_n, i0 + hoot_n)
		var inv_l := 1.0 / float(maxi(1, i1 - i0))
		var ph := 0.0
		for i in range(i0, i1):
			var u := float(i - i0) * inv_l
			var f := lerpf(f_hi, f_lo, u * u)
			ph += TWO_PI * f * inv_sr
			var env := sin(u * PI) * (0.75 + 0.25 * sin(u * PI * 3.0))
			buf[i] += (sin(ph) * 0.88 + sin(ph * 2.0) * 0.12) * env * amp


# ==============================================================================
# Seamless Loop Finalizer: Overlap-Wrap + Zero-Crossing Alignment + DC Removal + Clip Guard
# ==============================================================================

static func _finalize_seamless_loop(
	buf: PackedFloat32Array,
	n_samples: int,
	overlap: int,
	target_peak: float
) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(n_samples)
	for i in n_samples:
		var v := buf[i]
		out[i] = v if is_finite(v) else 0.0

	# 1. Raised-cosine overlap-wrap of the tail into the head for natural periodicity
	if overlap > 0 and n_samples + overlap <= buf.size():
		var inv_ov := 1.0 / float(overlap)
		for i in overlap:
			var tail := buf[n_samples + i]
			if not is_finite(tail):
				tail = 0.0
			var w := 0.5 - 0.5 * cos(PI * float(i) * inv_ov)
			out[i] = out[i] * w + tail * (1.0 - w)

	# 2. Exact DC offset subtraction (preserves loop seam continuity identically!)
	var sum_v := 0.0
	for i in n_samples:
		sum_v += out[i]
	var mean_v := sum_v / float(n_samples)
	for i in n_samples:
		out[i] -= mean_v

	# 3. Linear peak normalization strictly inside [-MAX_PEAK, +MAX_PEAK] (<= 0.85)
	var peak := 0.0
	for i in n_samples:
		var av := absf(out[i])
		if av > peak:
			peak = av
	var desired := clampf(target_peak, 0.35, MAX_PEAK)
	if peak > 1e-6:
		var scale := desired / peak
		for i in n_samples:
			out[i] = clampf(out[i] * scale, -MAX_PEAK, MAX_PEAK)

	# 4. Circular rotation to cleanest zero-crossing boundary (preserves exact spectrum & periodicity
	#    while guaranteeing |out[n-1] - out[0]| << 0.05 without any audible click or dip!)
	var best_k := 0
	var best_cost := 999.0
	for k in n_samples:
		var prev_idx := (k - 1 + n_samples) % n_samples
		var a := out[prev_idx]
		var b := out[k]
		var cost := absf(b - a) + 0.35 * (absf(a) + absf(b))
		if cost < best_cost:
			best_cost = cost
			best_k = k
			if best_cost < 0.0004:
				break

	var aligned := PackedFloat32Array()
	aligned.resize(n_samples)
	if best_k == 0:
		for i in n_samples:
			aligned[i] = out[i]
	else:
		var tail_len := n_samples - best_k
		for i in tail_len:
			aligned[i] = out[best_k + i]
		for i in best_k:
			aligned[tail_len + i] = out[i]

	# Belt-and-suspenders guard in case an extreme waveform ever exceeded 0.02 at boundary
	if absf(aligned[n_samples - 1] - aligned[0]) > 0.02:
		var mid := 0.5 * (aligned[n_samples - 1] + aligned[0])
		aligned[0] = lerpf(aligned[0], mid, 0.75)
		aligned[n_samples - 1] = lerpf(aligned[n_samples - 1], mid, 0.75)

	# 5. Encode 16-bit signed little-endian PCM
	var pcm := PackedByteArray()
	pcm.resize(n_samples * 2)
	for i in n_samples:
		var s16 := clampi(int(round(aligned[i] * 32767.0)), -32767, 32767)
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
