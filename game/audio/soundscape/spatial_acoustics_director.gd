class_name SpatialAcousticsDirector
extends Node
## Live Multi-Layer 37-Biome Soundscape Mixer, Spatial Reverb/Occlusion Engine &
## Accessibility Caption Director for REALM: Living World (docs/GAME_PLAN.md §7.1 Risk #12).
##
## Features:
##   - Drives multi-layer ambient mixing over `BiomeSoundscapeSynth` + `SoundBank`:
##       * A/B crossfaded Biome Acoustic Bed (8 families mapped from all 37 canonical biomes)
##       * Diurnal Day/Night Modulators (dawn/day birdsong & cicadas vs night crickets & owls)
##       * Weather & Shelter Overlays (`rain_patter_steady`, `storm_thunder_rumble`,
##         `blizzard_howl`, `sandstorm_grit_hiss`, `hearth_fire_crackle`)
##   - 5 Spatial Reverb / Roof-Occlusion Presets:
##       `open_meadow`, `dense_forest`, `timber_interior`, `stone_hall_chapel`, `underdeep_crypt`
##     Smoothly modulates `AudioEffectReverb` (room_size, damping, wet, dry, predelay) and
##     `AudioEffectLowPassFilter` (roof occlusion cutoff) on the `Ambience` bus while attenuating
##     exterior rain/wind and raising sheltered hearth crackle indoors.
##   - Coupled directly to `WeatherClimateSim` (9 weather states, wind speed, precipitation,
##     per-slot shelter roof factor, subterranean rain-blocking, and time-of-day hour).
##   - Strictly MULTIPLAYER_READY (Rule 10): per-slot `ClientPrefsStore` volume isolation
##     (`audio.master_volume`, `audio.ambience_volume`, `audio.sfx_volume`) and non-spammy
##     deduplicated `CaptionStrip` accessibility captions respecting `accessibility.bark_captions`
##     and `accessibility.subtitles`.
##   - Zero-leak teardown (`orphan_delta == 0`), zero raw keys, zero player singletons,
##     zero raw RNG, zero `var_to_bytes`, zero `to_dict`/`from_dict` (pure derived `export_state_dict`).

signal preset_changed(prev_preset: StringName, next_preset: StringName, meta: Dictionary)
signal biome_changed(prev_biome: String, next_biome: String, bed_family: StringName)
signal soundscape_caption_emitted(slot: int, key: StringName, text: String, bus: StringName)

const SILENT_DB := -80.0
const MIN_LINEAR_GAIN := 0.0001
const DEFAULT_FADE_RATE := 1.4
const DEFAULT_CAPTION_COOLDOWN_S := 12.0
const MAX_CAPTION_LOG := 64

const PRESET_OPEN_MEADOW := &"open_meadow"
const PRESET_DENSE_FOREST := &"dense_forest"
const PRESET_TIMBER_INTERIOR := &"timber_interior"
const PRESET_STONE_HALL_CHAPEL := &"stone_hall_chapel"
const PRESET_UNDERDEEP_CRYPT := &"underdeep_crypt"

const ALL_PRESETS: Array[StringName] = [
	&"open_meadow",
	&"dense_forest",
	&"timber_interior",
	&"stone_hall_chapel",
	&"underdeep_crypt",
]

## Canonical acoustic parameters for all 5 spatial reverb & occlusion presets.
const ACOUSTIC_PRESETS := {
	&"open_meadow": {
		"id": &"open_meadow",
		"display_name": "Open Meadow",
		"room_size": 0.15,
		"damping": 0.74,
		"wet": 0.08,
		"dry": 1.00,
		"spread": 0.90,
		"predelay_msec": 12.0,
		"rt60_approx_s": 0.24,
		"roof_occlusion": 0.00,
		"lpf_cutoff_hz": 18000.0,
		"wind_attenuation": 1.00,
		"rain_attenuation": 1.00,
		"thunder_attenuation": 1.00,
		"hearth_boost": 0.00,
		"is_indoor": false,
		"blocks_open_sky": false,
	},
	&"dense_forest": {
		"id": &"dense_forest",
		"display_name": "Dense Forest",
		"room_size": 0.34,
		"damping": 0.82,
		"wet": 0.18,
		"dry": 0.96,
		"spread": 0.85,
		"predelay_msec": 22.0,
		"rt60_approx_s": 0.56,
		"roof_occlusion": 0.18,
		"lpf_cutoff_hz": 13200.0,
		"wind_attenuation": 0.72,
		"rain_attenuation": 0.82,
		"thunder_attenuation": 0.92,
		"hearth_boost": 0.00,
		"is_indoor": false,
		"blocks_open_sky": false,
	},
	&"timber_interior": {
		"id": &"timber_interior",
		"display_name": "Timber Interior",
		"room_size": 0.38,
		"damping": 0.62,
		"wet": 0.24,
		"dry": 0.94,
		"spread": 0.68,
		"predelay_msec": 18.0,
		"rt60_approx_s": 0.68,
		"roof_occlusion": 0.78,
		"lpf_cutoff_hz": 1650.0,
		"wind_attenuation": 0.20,
		"rain_attenuation": 0.34,
		"thunder_attenuation": 0.50,
		"hearth_boost": 0.85,
		"is_indoor": true,
		"blocks_open_sky": false,
	},
	&"stone_hall_chapel": {
		"id": &"stone_hall_chapel",
		"display_name": "Stone Hall / Chapel",
		"room_size": 0.78,
		"damping": 0.30,
		"wet": 0.44,
		"dry": 0.86,
		"spread": 0.95,
		"predelay_msec": 48.0,
		"rt60_approx_s": 1.85,
		"roof_occlusion": 0.88,
		"lpf_cutoff_hz": 1180.0,
		"wind_attenuation": 0.12,
		"rain_attenuation": 0.24,
		"thunder_attenuation": 0.42,
		"hearth_boost": 0.58,
		"is_indoor": true,
		"blocks_open_sky": false,
	},
	&"underdeep_crypt": {
		"id": &"underdeep_crypt",
		"display_name": "Underdeep Crypt",
		"room_size": 0.88,
		"damping": 0.24,
		"wet": 0.54,
		"dry": 0.80,
		"spread": 1.00,
		"predelay_msec": 62.0,
		"rt60_approx_s": 2.45,
		"roof_occlusion": 1.00,
		"lpf_cutoff_hz": 920.0,
		"wind_attenuation": 0.00,
		"rain_attenuation": 0.00,
		"thunder_attenuation": 0.00,
		"hearth_boost": 0.20,
		"is_indoor": true,
		"blocks_open_sky": true,
	},
}

## Environmental soundscape accessibility caption dictionary.
const CAPTION_TEXTS := {
	&"storm_thunder": "[Storm thunder rolls overhead]",
	&"rain_roof": "[Rain patters against the roof]",
	&"rain_open": "[Rain falls steadily overhead]",
	&"cavern_drips": "[Cavern water drips in the dark]",
	&"hearth_crackle": "[Hearth fire crackles warmly]",
	&"blizzard_open": "[Blizzard wind howls fiercely]",
	&"gale_shutters": "[Muffled gale beats against the shutters]",
	&"sandstorm_open": "[Blowing sand hisses across the dunes]",
	&"night_crickets": "[Crickets chirp in the cool night air]",
	&"dawn_birds": "[Morning birdsong carries on the breeze]",
}

var soundscape_seed: int = BiomeSoundscapeSynth.DEFAULT_SEED
var prefer_procedural: bool = true
var override_asset_dir: String = ""
var allow_studio_aliases: bool = false
var caption_cooldown_s: float = DEFAULT_CAPTION_COOLDOWN_S
var auto_tick: bool = true
## The real clock: returns the hour (0..24) the sky shows, or a negative value when it has none. When set, it wins over
## the `hour` a caller passes (the weather sim's snapshot hour stays at its start value in the Living Valley, which
## put night crickets in the midday caption), and tick() re-evaluates the scene when the hour turns. The valley's
## AiDirector binds it to its clock, which follows the AtmosphereRig.
var hour_source: Callable = Callable()
var _hour_check_t := 0.0
var _last_emit_captions := true
var _last_slot := -1
var suppress_procedural_audio_in_live_play: bool = false:
	set(v):
		suppress_procedural_audio_in_live_play = v
		if v:
			_silence_procedural_players()
		elif _initialized and _bed_active_idx < _bed_players.size() and is_instance_valid(_bed_players[_bed_active_idx]) and _bed_players[_bed_active_idx].stream == null:
			_switch_biome_bed(_current_bed_family)       # the bed that was not made while nobody would have heard it

var _synth: BiomeSoundscapeSynth = null
var _sound_bank: SoundBank = null
var _prefs: ClientPrefsStore = null
var _listener_slot: int = 0
var _initialized: bool = false
var _sim_clock: float = 0.0

# AudioServer DSP effect handles managed strictly by this director (removed on teardown)
var _reverb_fx: AudioEffectReverb = null
var _lpf_fx: AudioEffectLowPassFilter = null
var _effects_lent := false
## The places' layer says whether what a caption of CAPTION_TEXTS tells of is heard now: (key) -> bool. No caption without its
## sound. Not set (no such layer): the weather and the place decide alone, as before.
var heard_fn := Callable()

# Multi-layer AudioStreamPlayer fleet
var _bed_players: Array[AudioStreamPlayer] = []       # 2 A/B crossfade biome bed players
var _bed_layers: Array[StringName] = [&"", &""]
var _bed_sources: Array[String] = ["", ""]
var _bed_gains: Array[float] = [0.0, 0.0]
var _bed_targets: Array[float] = [0.0, 0.0]
var _bed_active_idx: int = 0

var _overlay_players: Dictionary = {}                 # layer_id (StringName) -> AudioStreamPlayer
var _overlay_sources: Dictionary = {}                 # layer_id (StringName) -> String ("disk" | "procedural")
var _overlay_gains: Dictionary = {}                   # layer_id (StringName) -> float current linear
var _overlay_targets: Dictionary = {}                 # layer_id (StringName) -> float target linear

# Current acoustic state (smoothly interpolated during tick())
var _current_biome_id: String = "temperate_meadow"
var _current_biome_profile: Dictionary = {}
var _current_bed_family: StringName = &"meadow_breeze_birds"
var _current_weather_state: String = "clear"
var _current_preset_id: StringName = PRESET_OPEN_MEADOW
var _current_hour: int = 12
var _current_wind_knots: float = 8.0
var _current_precip_01: float = 0.0
var _current_lightning_01: float = 0.0
var _current_roof_factor: float = 0.0
var _current_has_hearth: bool = false
var _current_blocks_open_sky: bool = false

# Smoothly interpolated DSP parameters
var _cur_room_size: float = 0.15
var _cur_damping: float = 0.74
var _cur_wet: float = 0.08
var _cur_dry: float = 1.00
var _cur_predelay_msec: float = 12.0
var _cur_lpf_hz: float = 18000.0
var _cur_occlusion: float = 0.0

var _tgt_room_size: float = 0.15
var _tgt_damping: float = 0.74
var _tgt_wet: float = 0.08
var _tgt_dry: float = 1.00
var _tgt_predelay_msec: float = 12.0
var _tgt_lpf_hz: float = 18000.0
var _tgt_occlusion: float = 0.0

# Per-slot accessibility caption state & attached CaptionStrip overlays (MULTIPLAYER_READY)
var _caption_strips: Array[CaptionStrip] = []
var _slot_caption_cooldowns: Dictionary = {}          # slot (int) -> Dictionary{cap_key: last_time}
var _slot_caption_log: Dictionary = {}                # slot (int) -> Array[Dictionary]
var _slot_caption_counts: Dictionary = {}             # slot (int) -> int
var _preset_transition_count: int = 0
var _biome_transition_count: int = 0


func _ready() -> void:
	if name == "":
		name = "SpatialAcousticsDirector"
	if not _initialized:
		setup()


func _exit_tree() -> void:
	teardown(false)


func _process(delta: float) -> void:
	if auto_tick:
		tick(delta)


## Idempotent initialization (works both inside and outside the SceneTree).
func setup(
	p_sound_bank: SoundBank = null,
	p_prefs: ClientPrefsStore = null,
	p_listener_slot: int = 0,
	p_seed: int = BiomeSoundscapeSynth.DEFAULT_SEED,
	p_synth: BiomeSoundscapeSynth = null
) -> Dictionary:
	soundscape_seed = p_seed
	_sound_bank = p_sound_bank
	_synth = p_synth if p_synth != null else BiomeSoundscapeSynth.new(true)
	_ensure_buses()
	_ensure_bus_effects()
	_ensure_players()
	if p_prefs != null:
		bind_prefs(p_prefs, p_listener_slot)
	else:
		_listener_slot = maxi(0, p_listener_slot)
	_current_biome_profile = _synth.resolve_biome_profile(_current_biome_id)
	_current_bed_family = _current_biome_profile.get("bed_family", &"meadow_breeze_birds") as StringName
	_initialized = true
	return {
		"ok": true,
		"biomes_loaded": _synth.all_biome_ids().size(),
		"presets": ALL_PRESETS.size(),
		"listener_slot": _listener_slot,
		"has_sound_bank": _sound_bank != null,
		"has_prefs": _prefs != null,
	}


## Clean zero-leak teardown: stops all players, removes AudioServer DSP effects, unbinds strips,
## clears caches, and frees owned child AudioStreamPlayer nodes when `free_children == true`.
func teardown(free_children: bool = true) -> void:
	_remove_bus_effects()

	for p: AudioStreamPlayer in _bed_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			p.volume_db = SILENT_DB
			if free_children:
				if p.get_parent() == self:
					remove_child(p)
				p.free()
	if free_children:
		_bed_players.clear()

	for k: Variant in _overlay_players.keys():
		var op: AudioStreamPlayer = _overlay_players[k] as AudioStreamPlayer
		if is_instance_valid(op):
			op.stop()
			op.stream = null
			op.volume_db = SILENT_DB
			if free_children:
				if op.get_parent() == self:
					remove_child(op)
				op.free()
	if free_children:
		_overlay_players.clear()

	_bed_layers = [&"", &""]
	_bed_sources = ["", ""]
	_bed_gains = [0.0, 0.0]
	_bed_targets = [0.0, 0.0]
	_bed_active_idx = 0
	_overlay_sources.clear()
	_overlay_gains.clear()
	_overlay_targets.clear()
	_caption_strips.clear()
	_slot_caption_cooldowns.clear()
	_slot_caption_log.clear()
	_slot_caption_counts.clear()
	if _synth != null:
		_synth.clear_cache()
	_sound_bank = null
	_prefs = null
	_initialized = false


func get_synth() -> BiomeSoundscapeSynth:
	if _synth == null:
		_synth = BiomeSoundscapeSynth.new(true)
	return _synth


static func known_presets() -> Array[StringName]:
	return ALL_PRESETS.duplicate()


static func is_valid_preset(preset_id: StringName) -> bool:
	return ACOUSTIC_PRESETS.has(preset_id)


static func get_preset_spec(preset_id: StringName) -> Dictionary:
	var norm := StringName(String(preset_id).strip_edges().to_lower())
	if ACOUSTIC_PRESETS.has(norm):
		return (ACOUSTIC_PRESETS[norm] as Dictionary).duplicate(true)
	return (ACOUSTIC_PRESETS[PRESET_OPEN_MEADOW] as Dictionary).duplicate(true)


# ==============================================================================
# Continuous Indoor/Outdoor Occlusion & Diurnal Transfer Curves (Pure Math)
# ==============================================================================

## Evaluates physical indoor/outdoor occlusion transfer curves for `roof_factor` in [0.0, 1.0].
##   - Rain & wind smoothly muffle under roofs (and drop strictly to 0.0 when `blocks_open_sky`).
##   - Low-pass cutoff sweeps logarithmically from 18 kHz (open air) down to 1.15 kHz (sheltered roof).
##   - Sheltered hearth crackle rises cleanly once `roof_factor > 0.35` when `has_hearth` is true.
static func occlusion_transfer(
	roof_factor: float,
	has_hearth: bool = true,
	blocks_open_sky: bool = false
) -> Dictionary:
	var occ := 1.0 if blocks_open_sky else clampf(roof_factor if is_finite(roof_factor) else 0.0, 0.0, 1.0)
	var rain_mult := 0.0 if blocks_open_sky else lerpf(1.0, 0.24, pow(occ, 0.85))
	var wind_mult := 0.0 if blocks_open_sky else lerpf(1.0, 0.14, pow(occ, 0.90))
	var thunder_mult := 0.0 if blocks_open_sky else lerpf(1.0, 0.42, occ)
	var lpf_hz := exp(lerpf(log(18000.0), log(1150.0), pow(occ, 0.80)))
	if blocks_open_sky:
		lpf_hz = 920.0
	var hearth_mult := 0.0
	if has_hearth:
		hearth_mult = clampf((occ - 0.35) / 0.55, 0.0, 1.0) * 0.78
	return {
		"occlusion": snappedf(occ, 0.0001),
		"rain_gain_mult": snappedf(rain_mult, 0.0001),
		"wind_gain_mult": snappedf(wind_mult, 0.0001),
		"thunder_gain_mult": snappedf(thunder_mult, 0.0001),
		"hearth_gain_mult": snappedf(hearth_mult, 0.0001),
		"lpf_cutoff_hz": snappedf(lpf_hz, 0.1),
		"rain_muffle_db": snappedf(SILENT_DB if rain_mult <= MIN_LINEAR_GAIN else linear_to_db(rain_mult), 0.05),
	}


## Computes smooth dawn/day vs dusk/night acoustic activity weights for `hour` in 0..23.
static func diurnal_weights(hour: int) -> Dictionary:
	var h := posmod(hour, 24)
	var day_w := 0.0
	var night_w := 0.0
	var phase := "day"
	if h >= 5 and h <= 7:
		# Dawn chorus peak
		var u := float(h - 5) / 2.0
		day_w = lerpf(0.65, 1.0, u)
		night_w = lerpf(0.40, 0.05, u)
		phase = "dawn"
	elif h >= 8 and h <= 17:
		day_w = 0.85
		night_w = 0.0
		phase = "day"
	elif h >= 18 and h <= 20:
		# Dusk transition into crickets
		var u := float(h - 18) / 2.0
		day_w = lerpf(0.50, 0.0, u)
		night_w = lerpf(0.25, 0.90, u)
		phase = "dusk"
	else:
		day_w = 0.0
		night_w = 0.95
		phase = "night"
	return {
		"hour": h,
		"phase": phase,
		"day_weight": snappedf(day_w, 0.01),
		"night_weight": snappedf(night_w, 0.01),
	}


# ==============================================================================
# AudioServer 5-Bus Setup, DSP Reverb/LPF & Per-Slot ClientPrefsStore Isolation
# ==============================================================================

func _ensure_buses() -> void:
	if _sound_bank != null:
		_sound_bank.ensure_buses()
		return
	AudioBuses.need(SoundBank.SUB_BUSES)


func _ensure_bus_effects() -> void:
	_ensure_buses()
	var amb_idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if amb_idx == -1:
		return
	if _lpf_fx == null:
		_lpf_fx = AudioEffectLowPassFilter.new()
		_lpf_fx.cutoff_hz = _cur_lpf_hz
		_lpf_fx.resonance = 0.5
		AudioServer.add_bus_effect(amb_idx, _lpf_fx)
	if _reverb_fx == null:
		_reverb_fx = AudioEffectReverb.new()
		_reverb_fx.room_size = _cur_room_size
		_reverb_fx.damping = _cur_damping
		_reverb_fx.wet = _cur_wet
		_reverb_fx.dry = _cur_dry
		_reverb_fx.predelay_msec = _cur_predelay_msec
		AudioServer.add_bus_effect(amb_idx, _reverb_fx)


func _remove_bus_effects() -> void:
	var amb_idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if amb_idx != -1:
		for fx: AudioEffect in [_reverb_fx, _lpf_fx]:
			if fx == null:
				continue
			var cnt := AudioServer.get_bus_effect_count(amb_idx)
			for ei in range(cnt - 1, -1, -1):
				if AudioServer.get_bus_effect(amb_idx, ei) == fx:
					AudioServer.remove_bus_effect(amb_idx, ei)
					break
	_reverb_fx = null
	_lpf_fx = null


## Lends the Ambience bus's low pass and reverb to the places' layer (game/audio/world/places_voice.gd), which knows the
## roof and the walls themselves. Until they are taken back, tick() leaves both alone; everything else goes on.
func lend_effects() -> Array[AudioEffect]:
	_ensure_bus_effects()
	_effects_lent = true
	return [_lpf_fx, _reverb_fx] as Array[AudioEffect]


func take_back_effects() -> void:
	_effects_lent = false
	heard_fn = Callable()


func has_active_bus_effects() -> bool:
	return _reverb_fx != null and _lpf_fx != null


func _ensure_players() -> void:
	if _bed_players.size() != 2 or not is_instance_valid(_bed_players[0]) or not is_instance_valid(_bed_players[1]):
		_bed_players.clear()
		for i in 2:
			var pb := AudioStreamPlayer.new()
			pb.name = "SoundscapeBed_%d" % i
			pb.bus = SoundBank.BUS_AMBIENCE
			pb.volume_db = SILENT_DB
			add_child(pb)
			_bed_players.append(pb)

	var overlay_ids: Array[StringName] = []
	overlay_ids.append_array(BiomeSoundscapeSynth.WEATHER_OVERLAYS)
	overlay_ids.append_array(BiomeSoundscapeSynth.DIURNAL_OVERLAYS)
	for lid: StringName in overlay_ids:
		if not _overlay_players.has(lid) or not is_instance_valid(_overlay_players[lid]):
			var po := AudioStreamPlayer.new()
			po.name = "Overlay_%s" % String(lid)
			po.bus = SoundBank.BUS_AMBIENCE
			po.volume_db = SILENT_DB
			add_child(po)
			_overlay_players[lid] = po
		if not _overlay_gains.has(lid):
			_overlay_gains[lid] = 0.0
		if not _overlay_targets.has(lid):
			_overlay_targets[lid] = 0.0


func bind_prefs(p_prefs: ClientPrefsStore, p_listener_slot: int = 0) -> Dictionary:
	_prefs = p_prefs
	_listener_slot = maxi(0, p_listener_slot)
	if _sound_bank != null and _prefs != null:
		_sound_bank.bind_prefs(_prefs, _listener_slot)
	for strip: CaptionStrip in _caption_strips:
		if is_instance_valid(strip):
			strip.sync_prefs(_prefs)
	return apply_prefs(_listener_slot)


func set_listener_slot(slot: int) -> Dictionary:
	_listener_slot = maxi(0, slot)
	if _sound_bank != null:
		_sound_bank.set_listener_slot(_listener_slot)
	return apply_prefs(_listener_slot)


func listener_slot() -> int:
	return _listener_slot


## Pure per-slot mixer readout (MULTIPLAYER_READY Rule 10: ZERO cross-slot mutation!).
## Reads `audio.master_volume`, `audio.ambience_volume`, `audio.sfx_volume` for `slot`
## and computes exact per-slot effective layer output gains.
func slot_audio_gains(slot: int) -> Dictionary:
	var master_g := 1.0
	var amb_g := 0.8
	var sfx_g := 1.0
	if _prefs != null:
		master_g = _read_pref_float(slot, "audio.master_volume", 1.0)
		amb_g = _read_pref_float(slot, "audio.ambience_volume", 0.8)
		sfx_g = _read_pref_float(slot, "audio.sfx_volume", 1.0)
	elif _sound_bank != null:
		var bg := _sound_bank.bus_gains_for_slot(slot)
		master_g = float(bg.get(SoundBank.BUS_MASTER, 1.0))
		amb_g = float(bg.get(SoundBank.BUS_AMBIENCE, 0.8))
		sfx_g = float(bg.get(SoundBank.BUS_SFX, 1.0))

	var eff_amb := master_g * amb_g
	var eff_sfx := master_g * sfx_g
	var active_bed_gain := float(_bed_gains[_bed_active_idx]) if _bed_gains.size() > _bed_active_idx else 0.0
	var eff_layers := {
		"biome_bed": snappedf(active_bed_gain * eff_amb, 0.0001),
		"rain_patter_steady": snappedf(float(_overlay_gains.get(&"rain_patter_steady", 0.0)) * eff_amb, 0.0001),
		"storm_thunder_rumble": snappedf(float(_overlay_gains.get(&"storm_thunder_rumble", 0.0)) * eff_sfx, 0.0001),
		"blizzard_howl": snappedf(float(_overlay_gains.get(&"blizzard_howl", 0.0)) * eff_amb, 0.0001),
		"sandstorm_grit_hiss": snappedf(float(_overlay_gains.get(&"sandstorm_grit_hiss", 0.0)) * eff_amb, 0.0001),
		"hearth_fire_crackle": snappedf(float(_overlay_gains.get(&"hearth_fire_crackle", 0.0)) * eff_amb, 0.0001),
		"diurnal_day_birds": snappedf(float(_overlay_gains.get(&"diurnal_day_birds", 0.0)) * eff_amb, 0.0001),
		"diurnal_night_crickets": snappedf(float(_overlay_gains.get(&"diurnal_night_crickets", 0.0)) * eff_amb, 0.0001),
	}
	return {
		"slot": slot,
		"master": snappedf(master_g, 0.0001),
		"ambience": snappedf(amb_g, 0.0001),
		"sfx": snappedf(sfx_g, 0.0001),
		"effective_ambience": snappedf(eff_amb, 0.0001),
		"effective_sfx": snappedf(eff_sfx, 0.0001),
		"ambience_muted": eff_amb <= MIN_LINEAR_GAIN,
		"effective_layers": eff_layers,
	}


func apply_prefs(slot: int = -1) -> Dictionary:
	_ensure_buses()
	var target_slot := _listener_slot if slot < 0 else maxi(0, slot)
	if _sound_bank != null and _prefs != null:
		_sound_bank.apply_prefs(target_slot)
	var g := slot_audio_gains(target_slot)
	_apply_bus_gain(SoundBank.BUS_MASTER, float(g["master"]))
	_apply_bus_gain(SoundBank.BUS_AMBIENCE, float(g["ambience"]))
	_apply_bus_gain(SoundBank.BUS_SFX, float(g["sfx"]))
	return g


func _read_pref_float(slot: int, key: String, fallback: float) -> float:
	var v: Variant = _prefs.get_pref(slot, key)
	if v is float or v is int:
		var fv := float(v)
		if is_finite(fv):
			return clampf(fv, 0.0, 1.0)
	return fallback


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
# Live WeatherClimateSim & Acoustic Preset Coupling
# ==============================================================================

## Synchronizes the entire acoustic soundscape directly from a live `WeatherClimateSim` instance!
##   - Reads biome, weather state, wind speed, precipitation, lightning, time-of-day hour,
##     subterranean rain-blocking, and per-slot `get_slot_shelter(slot)`.
##   - Automatically infers the best spatial preset unless `preset_override` is supplied.
func sync_from_weather(
	sim: WeatherClimateSim,
	preset_override: StringName = &"",
	has_hearth: bool = false,
	target_slot: int = -1,
	emit_captions: bool = true
) -> Dictionary:
	if sim == null:
		return {"ok": false, "error": "null_weather_sim"}
	var slot := _listener_slot if target_slot < 0 else maxi(0, target_slot)
	var snap := sim.get_snapshot()
	var bid := String(snap.get("biome_id", "temperate_meadow"))
	var wstate := String(snap.get("weather_state", "clear"))
	var wind_kt := float(snap.get("wind_speed_dkts", 80)) / 10.0
	var precip_01 := clampf(float(snap.get("precipitation_bps", 0)) / 10000.0, 0.0, 1.0)
	var lightning_01 := clampf(float(snap.get("lightning_risk_bps", 0)) / 10000.0, 0.0, 1.0)
	var hr := int(snap.get("hour", 12))
	var shelter_bps := sim.get_slot_shelter(slot)
	var roof_factor := clampf(float(shelter_bps) / 10000.0, 0.0, 1.0)
	var sub_blocked := bool(snap.get("surface_precipitation_blocked", false))

	var resolved_preset := preset_override
	if resolved_preset == &"":
		if sub_blocked:
			resolved_preset = PRESET_UNDERDEEP_CRYPT
		elif roof_factor >= 0.85:
			resolved_preset = PRESET_STONE_HALL_CHAPEL
		elif roof_factor >= 0.50:
			resolved_preset = PRESET_TIMBER_INTERIOR
		else:
			var bprof := get_synth().resolve_biome_profile(bid)
			resolved_preset = bprof.get("default_reverb", PRESET_OPEN_MEADOW) as StringName

	return set_environment(
		bid,
		wstate,
		resolved_preset,
		hr,
		wind_kt,
		precip_01,
		roof_factor,
		has_hearth,
		lightning_01,
		slot,
		emit_captions
	)


## Sets the active acoustic scene directly and recalculates all target layer gains,
## reverb/occlusion DSP targets, and accessibility captions.
func set_environment(
	biome_id: String,
	weather_state: String = "clear",
	preset_id: StringName = &"",
	hour: int = 12,
	wind_knots: float = 8.0,
	precip_01: float = -1.0,
	roof_factor: float = -1.0,
	has_hearth: bool = false,
	lightning_01: float = -1.0,
	target_slot: int = -1,
	emit_captions: bool = true
) -> Dictionary:
	if not _initialized:
		setup()
	_ensure_players()
	_ensure_bus_effects()

	var slot := _listener_slot if target_slot < 0 else maxi(0, target_slot)
	var real_hour := _real_hour()
	if real_hour >= 0:
		hour = real_hour
	_last_emit_captions = emit_captions
	_last_slot = target_slot
	var synth := get_synth()
	var prof := synth.resolve_biome_profile(biome_id)
	var prev_biome := _current_biome_id
	var next_biome := String(prof["biome_id"])
	var bed_fam := prof["bed_family"] as StringName
	var biome_blocks_sky := bool(prof.get("blocks_open_sky_rain", false))

	var use_preset := preset_id
	if use_preset == &"" or not is_valid_preset(use_preset):
		use_preset = prof.get("default_reverb", PRESET_OPEN_MEADOW) as StringName
	if biome_blocks_sky:
		use_preset = PRESET_UNDERDEEP_CRYPT
	var pspec := get_preset_spec(use_preset)
	var blocks_sky := biome_blocks_sky or bool(pspec.get("blocks_open_sky", false))

	var clean_w := weather_state.strip_edges().to_lower()
	if blocks_sky and clean_w in ["rain", "storm", "snow", "blizzard", "sandstorm"]:
		clean_w = "clear"

	var eff_precip := precip_01
	if eff_precip < 0.0 or not is_finite(eff_precip):
		match clean_w:
			"rain": eff_precip = 0.65
			"storm": eff_precip = 0.94
			"snow": eff_precip = 0.55
			"blizzard": eff_precip = 0.96
			"fog": eff_precip = 0.05
			_: eff_precip = 0.0
	eff_precip = 0.0 if blocks_sky else clampf(eff_precip, 0.0, 1.0)

	var eff_lightning := lightning_01
	if eff_lightning < 0.0 or not is_finite(eff_lightning):
		eff_lightning = 0.85 if clean_w == "storm" else (0.15 if clean_w == "rain" else 0.0)
	eff_lightning = 0.0 if blocks_sky else clampf(eff_lightning, 0.0, 1.0)

	var preset_occ := float(pspec["roof_occlusion"])
	var eff_roof := preset_occ if (roof_factor < 0.0 or not is_finite(roof_factor)) else clampf(maxf(preset_occ, roof_factor), 0.0, 1.0)
	if blocks_sky:
		eff_roof = 1.0

	var eff_wind := 0.0 if blocks_sky else clampf(wind_knots if is_finite(wind_knots) else 8.0, 0.0, 55.0)
	var wind_01 := clampf(eff_wind / 35.0, 0.0, 1.0)
	var wind_sens := float(prof.get("wind_sensitivity", 1.0))

	# Switch biome bed stream if family changed or uninitialized
	if bed_fam != _current_bed_family or _bed_layers[_bed_active_idx] != bed_fam:
		_switch_biome_bed(bed_fam)
	if next_biome != prev_biome:
		_biome_transition_count += 1
		biome_changed.emit(prev_biome, next_biome, bed_fam)

	if use_preset != _current_preset_id:
		var old_p := _current_preset_id
		_current_preset_id = use_preset
		_preset_transition_count += 1
		preset_changed.emit(old_p, use_preset, pspec)

	_current_biome_id = next_biome
	_current_biome_profile = prof
	_current_bed_family = bed_fam
	_current_weather_state = clean_w
	_current_hour = posmod(hour, 24)
	_current_wind_knots = eff_wind
	_current_precip_01 = eff_precip
	_current_lightning_01 = eff_lightning
	_current_roof_factor = eff_roof
	_current_has_hearth = has_hearth
	_current_blocks_open_sky = blocks_sky

	# Compute occlusion transfer & DSP reverb/LPF targets
	var xfer := occlusion_transfer(eff_roof, has_hearth, blocks_sky)
	var rain_att := minf(float(pspec["rain_attenuation"]), float(xfer["rain_gain_mult"]))
	var wind_att := minf(float(pspec["wind_attenuation"]), float(xfer["wind_gain_mult"]))
	var thunder_att := minf(float(pspec["thunder_attenuation"]), float(xfer["thunder_gain_mult"]))

	_tgt_occlusion = float(xfer["occlusion"])
	_tgt_room_size = float(pspec["room_size"])
	_tgt_damping = float(pspec["damping"])
	_tgt_wet = float(pspec["wet"])
	_tgt_dry = float(pspec["dry"])
	_tgt_predelay_msec = float(pspec["predelay_msec"])
	_tgt_lpf_hz = minf(float(pspec["lpf_cutoff_hz"]), float(xfer["lpf_cutoff_hz"]))

	# Target linear gains for every layer
	var bed_target := 0.72
	if blocks_sky:
		bed_target = 0.78
	else:
		var wind_lift := clampf(wind_01 * 0.22 * wind_sens, 0.0, 0.24)
		bed_target = clampf((0.68 + wind_lift) * lerpf(1.0, 0.30, _tgt_occlusion), 0.14, 0.88)
	_bed_targets[_bed_active_idx] = bed_target
	_bed_targets[1 - _bed_active_idx] = 0.0

	# Weather overlays (strictly 0.0 when subterranean!)
	var rain_t := 0.0
	var thunder_t := 0.0
	var blizzard_t := 0.0
	var sandstorm_t := 0.0
	if not blocks_sky:
		if clean_w == "rain":
			rain_t = clampf(0.45 + 0.45 * eff_precip, 0.0, 0.90) * rain_att
			thunder_t = clampf(eff_lightning * 0.25, 0.0, 0.25) * thunder_att
		elif clean_w == "storm":
			rain_t = clampf(0.60 + 0.35 * eff_precip, 0.0, 0.95) * rain_att
			thunder_t = clampf(0.50 + 0.42 * maxf(eff_lightning, eff_precip), 0.0, 0.92) * thunder_att
		elif clean_w == "blizzard":
			blizzard_t = clampf(0.55 + 0.40 * maxf(wind_01, eff_precip), 0.0, 0.95) * maxf(wind_att, 0.16)
		elif clean_w == "snow":
			blizzard_t = clampf(0.18 + 0.22 * wind_01, 0.0, 0.42) * maxf(wind_att, 0.12)
		elif clean_w == "sandstorm":
			sandstorm_t = clampf(0.58 + 0.36 * wind_01, 0.0, 0.94) * maxf(wind_att, 0.18)

	# Sheltered hearth crackle rises cleanly indoors (and stays quenched/off outdoors in rain/storm!)
	var hearth_t := 0.0
	if has_hearth:
		var preset_h := float(pspec["hearth_boost"])
		var xfer_h := float(xfer["hearth_gain_mult"])
		var indoor_factor := maxf(preset_h, xfer_h)
		if bool(pspec["is_indoor"]) or eff_roof >= 0.45:
			hearth_t = clampf(indoor_factor * 0.86, 0.0, 0.85)
		elif clean_w in ["clear", "overcast", "fog", "heatwave"]:
			# Dry outdoor campfire faint crackle when open sky & dry
			hearth_t = 0.22
		else:
			# Open-sky rain/storm/blizzard suppresses outdoor fire crackle
			hearth_t = 0.0

	# Diurnal overlays (suppressed underground, heavily muted indoors and during severe storms)
	var diu := diurnal_weights(_current_hour)
	var weather_fauna_damp := 1.0
	if clean_w in ["storm", "blizzard", "sandstorm"]:
		weather_fauna_damp = 0.05
	elif clean_w in ["rain", "snow"]:
		weather_fauna_damp = 0.30
	var shelter_fauna_damp := 0.0 if blocks_sky else lerpf(1.0, 0.18, _tgt_occlusion)
	var day_t := float(diu["day_weight"]) * float(prof.get("day_activity", 0.0)) * weather_fauna_damp * shelter_fauna_damp * 0.58
	var night_t := float(diu["night_weight"]) * float(prof.get("night_activity", 0.0)) * weather_fauna_damp * shelter_fauna_damp * 0.56

	_set_overlay_target(&"rain_patter_steady", rain_t)
	_set_overlay_target(&"storm_thunder_rumble", thunder_t)
	_set_overlay_target(&"blizzard_howl", blizzard_t)
	_set_overlay_target(&"sandstorm_grit_hiss", sandstorm_t)
	_set_overlay_target(&"hearth_fire_crackle", hearth_t)
	_set_overlay_target(&"diurnal_day_birds", day_t)
	_set_overlay_target(&"diurnal_night_crickets", night_t)

	var captions_sent: Array[Dictionary] = []
	if emit_captions:
		captions_sent = _evaluate_environmental_captions(slot, clean_w, pspec, blocks_sky, has_hearth, diu)

	return {
		"ok": true,
		"biome_id": _current_biome_id,
		"bed_family": _current_bed_family,
		"weather_state": _current_weather_state,
		"preset_id": _current_preset_id,
		"occlusion": _tgt_occlusion,
		"lpf_cutoff_hz": _tgt_lpf_hz,
		"captions_emitted": captions_sent,
	}


func set_live_synth_muted(muted: bool) -> void:
	suppress_procedural_audio_in_live_play = muted


func _silence_procedural_players() -> void:
	for i in _bed_players.size():
		var p := _bed_players[i]
		if is_instance_valid(p) and i < _bed_sources.size() and _bed_sources[i] == "procedural":
			p.stop()
			p.volume_db = SILENT_DB
	for lid_v: Variant in _overlay_players.keys():
		var lid := lid_v as StringName
		var op := _overlay_players[lid] as AudioStreamPlayer
		if is_instance_valid(op) and String(_overlay_sources.get(lid, "procedural")) == "procedural":
			op.stop()
			op.volume_db = SILENT_DB


func _switch_biome_bed(bed_family: StringName) -> void:
	var synth := get_synth()
	var res := synth.resolve_layer_stream(
		bed_family,
		_sound_bank,
		soundscape_seed,
		prefer_procedural,
		override_asset_dir,
		allow_studio_aliases,
		suppress_procedural_audio_in_live_play
	)
	var st := res.get("stream", null) as AudioStream
	var src := String(res.get("source", "procedural"))
	var next_idx := 1 - _bed_active_idx
	_bed_active_idx = next_idx
	_bed_layers[next_idx] = bed_family
	_bed_sources[next_idx] = src
	var p := _bed_players[next_idx]
	p.stop()
	p.bus = SoundBank.BUS_AMBIENCE
	p.stream = st
	_bed_gains[next_idx] = 0.0
	p.volume_db = SILENT_DB
	var mute_proc := suppress_procedural_audio_in_live_play and src == "procedural"
	if p.is_inside_tree() and st != null and not mute_proc:
		p.play()


func _set_overlay_target(layer_id: StringName, target_gain: float) -> void:
	var clamped := clampf(target_gain if is_finite(target_gain) else 0.0, 0.0, 1.0)
	_overlay_targets[layer_id] = clamped
	if clamped > MIN_LINEAR_GAIN and _overlay_players.has(layer_id):
		var p := _overlay_players[layer_id] as AudioStreamPlayer
		if is_instance_valid(p) and p.stream == null:
			var res := get_synth().resolve_layer_stream(
				layer_id,
				_sound_bank,
				soundscape_seed,
				prefer_procedural,
				override_asset_dir,
				allow_studio_aliases,
				suppress_procedural_audio_in_live_play
			)
			_overlay_sources[layer_id] = String(res.get("source", "procedural"))
			p.stream = res.get("stream", null) as AudioStream
		var mute_proc := suppress_procedural_audio_in_live_play and String(_overlay_sources.get(layer_id, "procedural")) == "procedural"
		if mute_proc and is_instance_valid(p):
			if p.playing:
				p.stop()
			p.volume_db = SILENT_DB
		elif is_instance_valid(p) and p.is_inside_tree() and p.stream != null and not p.playing:
			p.play()


## The hour from `hour_source` (0..23), or -1 when there is no real clock.
func _real_hour() -> int:
	if not hour_source.is_valid():
		return -1
	var h: Variant = hour_source.call()
	if not (h is float or h is int) or float(h) < 0.0:
		return -1
	return posmod(int(floor(float(h))), 24)


## Deterministic smooth crossfade, occlusion LPF, and reverb interpolation step.
func tick(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	if not _initialized:
		setup()
	_sim_clock += delta
	_hour_check_t += delta
	if _hour_check_t >= 1.0:
		_hour_check_t = 0.0
		var real_hour := _real_hour()
		if real_hour >= 0 and real_hour != _current_hour:
			# The day moved on (dawn, dusk): the diurnal layers and their caption follow the real hour.
			set_environment(_current_biome_id, _current_weather_state, _current_preset_id, real_hour, _current_wind_knots,
				_current_precip_01, _current_roof_factor, _current_has_hearth, _current_lightning_01, _last_slot, _last_emit_captions)
	var step := delta * DEFAULT_FADE_RATE
	var smooth := clampf(delta * 2.8, 0.0, 1.0)

	# 1. Step A/B biome bed crossfade pair
	for i in _bed_players.size():
		var p := _bed_players[i]
		if not is_instance_valid(p):
			continue
		var nxt := move_toward(float(_bed_gains[i]), float(_bed_targets[i]), step)
		_bed_gains[i] = nxt
		var mute_bed := suppress_procedural_audio_in_live_play and i < _bed_sources.size() and _bed_sources[i] == "procedural"
		if mute_bed or nxt <= MIN_LINEAR_GAIN:
			p.volume_db = SILENT_DB
			if p.playing and (mute_bed or float(_bed_targets[i]) <= MIN_LINEAR_GAIN):
				p.stop()
		else:
			p.volume_db = linear_to_db(nxt)

	# 2. Step weather, hearth & diurnal overlay gains
	for lid_v: Variant in _overlay_players.keys():
		var lid := lid_v as StringName
		var p := _overlay_players[lid] as AudioStreamPlayer
		if not is_instance_valid(p):
			continue
		var cur := float(_overlay_gains.get(lid, 0.0))
		var want := float(_overlay_targets.get(lid, 0.0))
		var nxt := move_toward(cur, want, step)
		_overlay_gains[lid] = nxt
		var mute_ov := suppress_procedural_audio_in_live_play and String(_overlay_sources.get(lid, "procedural")) == "procedural"
		if mute_ov or nxt <= MIN_LINEAR_GAIN:
			p.volume_db = SILENT_DB
			if p.playing and (mute_ov or want <= MIN_LINEAR_GAIN):
				p.stop()
		else:
			p.volume_db = linear_to_db(nxt)

	# 3. Smoothly interpolate reverb & roof-occlusion LPF onto live AudioServer bus effects
	_cur_occlusion = lerpf(_cur_occlusion, _tgt_occlusion, smooth)
	_cur_room_size = lerpf(_cur_room_size, _tgt_room_size, smooth)
	_cur_damping = lerpf(_cur_damping, _tgt_damping, smooth)
	_cur_wet = lerpf(_cur_wet, _tgt_wet, smooth)
	_cur_dry = lerpf(_cur_dry, _tgt_dry, smooth)
	_cur_predelay_msec = lerpf(_cur_predelay_msec, _tgt_predelay_msec, smooth)
	_cur_lpf_hz = lerpf(_cur_lpf_hz, _tgt_lpf_hz, smooth)

	if _effects_lent:
		return
	if _reverb_fx != null:
		_reverb_fx.room_size = clampf(_cur_room_size, 0.0, 1.0)
		_reverb_fx.damping = clampf(_cur_damping, 0.0, 1.0)
		_reverb_fx.wet = clampf(_cur_wet, 0.0, 1.0)
		_reverb_fx.dry = clampf(_cur_dry, 0.0, 1.0)
		_reverb_fx.predelay_msec = clampf(_cur_predelay_msec, 0.0, 150.0)
	if _lpf_fx != null:
		_lpf_fx.cutoff_hz = clampf(_cur_lpf_hz, 200.0, 20500.0)


# ==============================================================================
# Per-Slot Accessibility Caption Bridge (CaptionStrip + Deduplication)
# ==============================================================================

func attach_caption_strip(strip: CaptionStrip, slot: int = -1) -> bool:
	if not is_instance_valid(strip):
		return false
	if slot >= 0:
		strip.player_slot = slot
	if _sound_bank != null:
		strip.bind(_sound_bank, strip.player_slot, _prefs)
	elif _prefs != null:
		strip.sync_prefs(_prefs)
	if not (strip in _caption_strips):
		_caption_strips.append(strip)
	return true


func detach_caption_strip(strip: CaptionStrip) -> void:
	if is_instance_valid(strip) and strip.sound_bank == _sound_bank and _sound_bank != null:
		strip.unbind()
	_caption_strips.erase(strip)


func _slot_caption_mode(slot: int) -> Dictionary:
	var allow_bark := true
	var allow_sub := true
	if _prefs != null:
		allow_bark = bool(_prefs.get_pref(slot, "accessibility.bark_captions"))
		allow_sub = bool(_prefs.get_pref(slot, "accessibility.subtitles"))
	elif _sound_bank != null:
		allow_bark = _sound_bank.bark_captions_enabled(slot)
		allow_sub = _sound_bank.subtitles_enabled(slot)
	return {
		"allowed": allow_bark or allow_sub,
		"is_dialogue": (not allow_bark) and allow_sub,
	}


func _evaluate_environmental_captions(
	slot: int,
	wstate: String,
	pspec: Dictionary,
	blocks_sky: bool,
	has_hearth: bool,
	diu: Dictionary
) -> Array[Dictionary]:
	var emitted: Array[Dictionary] = []
	var is_indoor := bool(pspec.get("is_indoor", false)) or _tgt_occlusion >= 0.50

	if blocks_sky:
		var r_cav := emit_environmental_caption(slot, &"cavern_drips", String(CAPTION_TEXTS[&"cavern_drips"]))
		if bool(r_cav["emitted"]):
			emitted.append(r_cav)
		return emitted

	if wstate == "storm":
		if is_indoor:
			var r_roof := emit_environmental_caption(slot, &"rain_roof", String(CAPTION_TEXTS[&"rain_roof"]))
			if bool(r_roof["emitted"]):
				emitted.append(r_roof)
		else:
			var r_st := emit_environmental_caption(slot, &"storm_thunder", String(CAPTION_TEXTS[&"storm_thunder"]))
			if bool(r_st["emitted"]):
				emitted.append(r_st)
	elif wstate == "rain":
		var key := &"rain_roof" if is_indoor else &"rain_open"
		var r_rn := emit_environmental_caption(slot, key, String(CAPTION_TEXTS[key]))
		if bool(r_rn["emitted"]):
			emitted.append(r_rn)
	elif wstate == "blizzard":
		var key := &"gale_shutters" if is_indoor else &"blizzard_open"
		var r_bz := emit_environmental_caption(slot, key, String(CAPTION_TEXTS[key]))
		if bool(r_bz["emitted"]):
			emitted.append(r_bz)
	elif wstate == "sandstorm":
		var key := &"gale_shutters" if is_indoor else &"sandstorm_open"
		var r_sd := emit_environmental_caption(slot, key, String(CAPTION_TEXTS[key]))
		if bool(r_sd["emitted"]):
			emitted.append(r_sd)
	elif not is_indoor:
		var phase := String(diu.get("phase", "day"))
		if phase == "night" and float(_overlay_targets.get(&"diurnal_night_crickets", 0.0)) >= 0.15:
			var r_nc := emit_environmental_caption(slot, &"night_crickets", String(CAPTION_TEXTS[&"night_crickets"]))
			if bool(r_nc["emitted"]):
				emitted.append(r_nc)
		elif phase == "dawn" and float(_overlay_targets.get(&"diurnal_day_birds", 0.0)) >= 0.15:
			var r_db := emit_environmental_caption(slot, &"dawn_birds", String(CAPTION_TEXTS[&"dawn_birds"]))
			if bool(r_db["emitted"]):
				emitted.append(r_db)

	if has_hearth and is_indoor and float(_overlay_targets.get(&"hearth_fire_crackle", 0.0)) >= 0.25:
		var r_hf := emit_environmental_caption(slot, &"hearth_crackle", String(CAPTION_TEXTS[&"hearth_crackle"]))
		if bool(r_hf["emitted"]):
			emitted.append(r_hf)

	return emitted


## Emits a deduplicated, cooldown-throttled accessibility caption for `slot` to `SoundBank` and
## attached `CaptionStrip` overlays whenever `accessibility.bark_captions` or `subtitles` is on.
func emit_environmental_caption(
	slot: int,
	cap_key: StringName,
	text: String,
	bus: StringName = SoundBank.BUS_AMBIENCE,
	force: bool = false
) -> Dictionary:
	var clean := text.strip_edges()
	if clean == "":
		return {"emitted": false, "reason": "empty"}
	var mode := _slot_caption_mode(slot)
	if not bool(mode["allowed"]):
		return {"emitted": false, "reason": "prefs_disabled"}
	if not force and heard_fn.is_valid() and not bool(heard_fn.call(cap_key)):
		return {"emitted": false, "reason": "not_heard"}

	if not _slot_caption_cooldowns.has(slot):
		_slot_caption_cooldowns[slot] = {}
	var cds: Dictionary = _slot_caption_cooldowns[slot]
	if not force and cds.has(cap_key):
		var elapsed := _sim_clock - float(cds[cap_key])
		if elapsed < caption_cooldown_s:
			return {"emitted": false, "reason": "cooldown", "remaining_s": snappedf(caption_cooldown_s - elapsed, 0.01)}

	cds[cap_key] = _sim_clock
	var is_dlg := bool(mode["is_dialogue"])
	var delivered_via_bank := false
	if _sound_bank != null:
		delivered_via_bank = _sound_bank.emit_caption(slot, cap_key, clean, bus, "", is_dlg)

	for strip: CaptionStrip in _caption_strips:
		if not is_instance_valid(strip) or strip.player_slot != slot:
			continue
		if delivered_via_bank and strip.sound_bank == _sound_bank:
			continue
		strip.push_caption(cap_key, clean, bus, "", is_dlg)

	var rec := {
		"emitted": true,
		"slot": slot,
		"key": String(cap_key),
		"text": clean,
		"bus": String(bus),
		"sim_clock": snappedf(_sim_clock, 0.01),
	}
	if not _slot_caption_log.has(slot):
		_slot_caption_log[slot] = [] as Array[Dictionary]
	var log_arr: Array = _slot_caption_log[slot]
	log_arr.append(rec)
	if log_arr.size() > MAX_CAPTION_LOG:
		log_arr.pop_front()
	_slot_caption_counts[slot] = int(_slot_caption_counts.get(slot, 0)) + 1
	soundscape_caption_emitted.emit(slot, cap_key, clean, bus)
	return rec


func captions_for_slot(slot: int) -> Array[Dictionary]:
	if not _slot_caption_log.has(slot):
		return []
	var out: Array[Dictionary] = []
	for d: Dictionary in (_slot_caption_log[slot] as Array):
		out.append(d.duplicate(true))
	return out


func caption_count_for_slot(slot: int) -> int:
	return int(_slot_caption_counts.get(slot, 0))


func clear_caption_cooldowns(slot: int = -1) -> void:
	if slot < 0:
		_slot_caption_cooldowns.clear()
	else:
		_slot_caption_cooldowns.erase(slot)


# ==============================================================================
# Read-Only Telemetry & Pure Derived State Export (Zero to_dict / from_dict!)
# ==============================================================================

func current_preset() -> StringName:
	return _current_preset_id


func current_biome() -> String:
	return _current_biome_id


func current_bed_family() -> StringName:
	return _current_bed_family


func layer_gain(layer_id: StringName) -> float:
	if layer_id == _current_bed_family:
		return float(_bed_gains[_bed_active_idx]) if _bed_gains.size() > _bed_active_idx else 0.0
	return float(_overlay_gains.get(layer_id, 0.0))


func layer_target(layer_id: StringName) -> float:
	if layer_id == _current_bed_family:
		return float(_bed_targets[_bed_active_idx]) if _bed_targets.size() > _bed_active_idx else 0.0
	return float(_overlay_targets.get(layer_id, 0.0))


func export_state_dict() -> Dictionary:
	var overlays_cur: Dictionary = {}
	var overlays_tgt: Dictionary = {}
	var keys: Array[String] = []
	for k: Variant in _overlay_gains.keys():
		keys.append(String(k))
	keys.sort()
	for ks: String in keys:
		var sn := StringName(ks)
		overlays_cur[ks] = snappedf(float(_overlay_gains.get(sn, 0.0)), 0.0001)
		overlays_tgt[ks] = snappedf(float(_overlay_targets.get(sn, 0.0)), 0.0001)

	return {
		"schema": "realm-soundscape-acoustics/1",
		"biome_id": _current_biome_id,
		"bed_family": String(_current_bed_family),
		"weather_state": _current_weather_state,
		"preset_id": String(_current_preset_id),
		"hour": _current_hour,
		"wind_knots": snappedf(_current_wind_knots, 0.01),
		"precip_01": snappedf(_current_precip_01, 0.0001),
		"lightning_01": snappedf(_current_lightning_01, 0.0001),
		"roof_factor": snappedf(_current_roof_factor, 0.0001),
		"has_hearth": _current_has_hearth,
		"blocks_open_sky": _current_blocks_open_sky,
		"listener_slot": _listener_slot,
		"bed_gain": snappedf(float(_bed_gains[_bed_active_idx]) if _bed_gains.size() > _bed_active_idx else 0.0, 0.0001),
		"bed_target": snappedf(float(_bed_targets[_bed_active_idx]) if _bed_targets.size() > _bed_active_idx else 0.0, 0.0001),
		"overlays_gain": overlays_cur,
		"overlays_target": overlays_tgt,
		"dsp": {
			"occlusion": snappedf(_cur_occlusion, 0.0001),
			"room_size": snappedf(_cur_room_size, 0.0001),
			"damping": snappedf(_cur_damping, 0.0001),
			"wet": snappedf(_cur_wet, 0.0001),
			"dry": snappedf(_cur_dry, 0.0001),
			"predelay_msec": snappedf(_cur_predelay_msec, 0.01),
			"lpf_cutoff_hz": snappedf(_cur_lpf_hz, 0.1),
		},
		"transitions": {
			"preset_count": _preset_transition_count,
			"biome_count": _biome_transition_count,
		},
		"slot_gains": slot_audio_gains(_listener_slot),
	}
