class_name LockpickTrapStealthSim
extends RefCounted
## Deterministic Interactive Lockpicking, Trap-Disarming, Burglary Stealth & Watch-Patrol
## Acoustics Engine for REALM: Living World (`RealmGDX`).
##
## Architecture & Guarantees:
##   - Pure `$i64` fixed-point integer arithmetic (`MILLI = 1000`, positions in `mm`, angles in
##     `mdeg`, luminance/torque/awareness in `0..1000` milli-units) driven exclusively by
##     `RealmRng` (SplitMix64 counter-based RNG) — ZERO `randf()` / `randi()` / `RandomNumberGenerator`.
##   - Strictly `slot_id: int`-keyed (`PlayerSlots`, `MULTIPLAYER_READY.md`) supporting multiple
##     simultaneous burglars with zero cross-slot bleed and zero player-singleton assumptions.
##   - Pin-Tumbler & Ward-Lock Tension Physics across 5 lock tiers (`padlock_iron` 2-pin,
##     `coffer_brass` 3-pin, `guild_strongbox` 4-pin, `treasury_wardlock` 5-pin,
##     `arcane_rune_seal` 6-pin + arcane ward check) and 4 pick quality tiers (`bent_nail`,
##     `iron_pick`, `spring_steel`, `master_skeleton`).
##   - Dungeon & Manor Trap Disarming across 5 trap types (`tripwire_crossbow`,
##     `poison_needle_catch`, `pressure_portcullis`, `alchemical_fire_pot`, `pit_floor_latch`)
##     with light/perception-scaled detection, multi-step disarm salvage (`bowstring_coil`,
##     `poison_vial`, `oil_flask`, `iron_spring`), misfire MatterSim hazard emission, and
##     strict `gore_level="off"` gating on needle/crossbow traps.
##   - Light-Shadow Sight Cones & Surface Floor Acoustics across 7 floor surfaces (`moss_carpet`,
##     `packed_dirt`, `timber_planks`, `cobblestone`, `creaking_oak`, `broken_glass`,
##     `shallow_water`) x 3 stances (`crouch_creep`, `walk`, `sprint`), torchlight luminance pools
##     vs indigo shadow cover, guard FSM (`unaware -> suspicious -> searching -> alarmed`),
##     and legal sight-line witness event recording.
##   - G-33 Colour-Blind-Safe Stealth Indicators (`closed_crescent_hidden`, `half_diamond_caution`,
##     `open_eye_spotted`, `concentric_ear_heard`, `warning_triangle_trap`), 100% verified on-disk
##     MP3 audio cue mapping against `res://audio/sounds.json`, and per-slot isolated `CaptionStrip`.
##   - Plain-Dictionary `$i64` persistence (`export_state_dict` / `import_state_dict`) and
##     canonical SHA-256 `state_digest()` with zero `FileAccess` writes or `var_to_bytes`.

const SCHEMA_FORMAT := "realm_lockpick_trap_stealth_sim/1"
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"
const AUDIO_BASE_PATH := "res://audio"

const MILLI := 1000
const TICK_HZ := 60
const MAX_SLOT_ID := 254

const MAX_AUDIO_LOG := 256
const MAX_CAPTION_LOG := 192
const MAX_NOISE_LOG := 128
const MAX_HAZARD_LOG := 128
const MAX_WITNESS_LOG := 128

const STREAM_LOCK_PHYSICS := RealmRng.STREAM_PLR_GATHER
const STREAM_TRAP_MECH := RealmRng.STREAM_CNT_DUNGEON_PLAN
const STREAM_GUARD_WITNESS := RealmRng.STREAM_PPL_WITNESS

const LOCK_TIER_ORDER: Array[String] = [
	"padlock_iron",
	"coffer_brass",
	"guild_strongbox",
	"treasury_wardlock",
	"arcane_rune_seal",
]

const PICK_TIER_ORDER: Array[String] = [
	"bent_nail",
	"iron_pick",
	"spring_steel",
	"master_skeleton",
]

const TRAP_TYPE_ORDER: Array[String] = [
	"tripwire_crossbow",
	"poison_needle_catch",
	"pressure_portcullis",
	"alchemical_fire_pot",
	"pit_floor_latch",
]

const SURFACE_ORDER: Array[String] = [
	"moss_carpet",
	"packed_dirt",
	"timber_planks",
	"cobblestone",
	"creaking_oak",
	"broken_glass",
	"shallow_water",
]

const STANCE_ORDER: Array[String] = [
	"crouch_creep",
	"walk",
	"sprint",
]

const GUARD_STATES: Array[String] = [
	"unaware",
	"suspicious",
	"searching",
	"alarmed",
]

const STEALTH_GLYPH_ORDER: Array[String] = [
	"closed_crescent_hidden",
	"half_diamond_caution",
	"open_eye_spotted",
	"concentric_ear_heard",
	"warning_triangle_trap",
]

## 5 medieval lock tiers with pin counts, shear-line windows (milli-degrees), torque & ward gates.
const LOCK_TIERS := {
	"padlock_iron": {
		"label": "Iron Padlock",
		"pin_count": 2,
		"ward_required": false,
		"ward_dc_milli": 0,
		"sweet_half_mdeg": 18000,
		"false_set_band_mdeg": 11000,
		"ideal_torque_milli": 450,
		"torque_tol_milli": 220,
		"stress_rate_milli": 180,
		"spool_pins": 0,
		"value_cp": 80,
	},
	"coffer_brass": {
		"label": "Brass Coffer",
		"pin_count": 3,
		"ward_required": false,
		"ward_dc_milli": 0,
		"sweet_half_mdeg": 14000,
		"false_set_band_mdeg": 10000,
		"ideal_torque_milli": 520,
		"torque_tol_milli": 180,
		"stress_rate_milli": 230,
		"spool_pins": 1,
		"value_cp": 240,
	},
	"guild_strongbox": {
		"label": "Guild Strongbox",
		"pin_count": 4,
		"ward_required": false,
		"ward_dc_milli": 0,
		"sweet_half_mdeg": 10500,
		"false_set_band_mdeg": 9000,
		"ideal_torque_milli": 600,
		"torque_tol_milli": 150,
		"stress_rate_milli": 290,
		"spool_pins": 2,
		"value_cp": 750,
	},
	"treasury_wardlock": {
		"label": "Treasury Wardlock",
		"pin_count": 5,
		"ward_required": false,
		"ward_dc_milli": 0,
		"sweet_half_mdeg": 8000,
		"false_set_band_mdeg": 8500,
		"ideal_torque_milli": 680,
		"torque_tol_milli": 120,
		"stress_rate_milli": 360,
		"spool_pins": 3,
		"value_cp": 2200,
	},
	"arcane_rune_seal": {
		"label": "Arcane Rune Seal",
		"pin_count": 6,
		"ward_required": true,
		"ward_dc_milli": 650,
		"sweet_half_mdeg": 6200,
		"false_set_band_mdeg": 8000,
		"ideal_torque_milli": 740,
		"torque_tol_milli": 100,
		"stress_rate_milli": 430,
		"spool_pins": 3,
		"value_cp": 5400,
	},
}

## 4 lockpick quality tiers scaling durability, sweet-spot forgiveness & bind-stress resistance.
const PICK_TIERS := {
	"bent_nail": {
		"label": "Bent Nail",
		"max_durability_milli": 1000,
		"forgiveness_mdeg": 0,
		"stress_mult_milli": 1400,
		"false_set_clarity_milli": 300,
	},
	"iron_pick": {
		"label": "Wrought Iron Pick",
		"max_durability_milli": 1800,
		"forgiveness_mdeg": 2000,
		"stress_mult_milli": 1000,
		"false_set_clarity_milli": 550,
	},
	"spring_steel": {
		"label": "Spring-Steel Pick",
		"max_durability_milli": 3000,
		"forgiveness_mdeg": 4500,
		"stress_mult_milli": 700,
		"false_set_clarity_milli": 800,
	},
	"master_skeleton": {
		"label": "Master Skeleton Pick",
		"max_durability_milli": 4800,
		"forgiveness_mdeg": 7500,
		"stress_mult_milli": 450,
		"false_set_clarity_milli": 1000,
	},
}

## What the caption says when a trap catches someone: plain words, the person by name (%s), no HP or tags.
const TRAP_HURT_LINES := {
	"tripwire_crossbow": "A bolt springs from the wall and catches %s.",
	"poison_needle_catch": "A hidden needle pricks %s.",
	"pressure_portcullis": "The portcullis slams down and clips %s.",
	"alchemical_fire_pot": "Flame bursts from the fire-pot and scorches %s.",
	"pit_floor_latch": "The floor gives way under %s.",
}


## The name a caption calls someone by: the first name of a person ("Edda Thornwood" -> "Edda"); a slot's
## placeholder label ("Delver Slot 0", "Burglar Slot 1") is never shown, "the delver" stands in for it.
static func caption_name(display_name: String) -> String:
	var n := display_name.strip_edges()
	if n == "" or n.contains(" Slot "):
		return "the delver"
	return n.split(" ", false)[0]


## Renames a registered slot (the hero becomes known after the slot was made); captions use the new name.
func set_display_name(slot_id: int, display_name: String) -> void:
	if _slots.has(slot_id) and display_name.strip_edges() != "":
		(_slots[slot_id] as Dictionary)["display_name"] = display_name.strip_edges()


## 5 dungeon & manor trap types with detection range, disarm steps, salvage & MatterSim hazards.
const TRAP_SPECS := {
	"tripwire_crossbow": {
		"label": "Tripwire Crossbow",
		"base_detect_mm": 5200,
		"steps_required": 2,
		"disarm_dc_milli": 420,
		"salvage_item": "bowstring_coil",
		"salvage_label": "Bowstring Coil",
		"trigger_sound_mm": 13500,
		"trigger_db": 84,
		"damage_milli": 28000,
		"matter_hazard": "kinetic_bolt",
		"hazard_radius_mm": 4200,
		"hazard_intensity_milli": 760,
		"trigger_cue": "wpn_ranged_release",
		"gore_sensitive": true,
		"gore_full_caption": "Crossbow bolt snaps free, piercing leather with a sharp sting",
		"gore_off_caption": "Crossbow catch springs loose; blunt training bolt glances off cloak",
	},
	"poison_needle_catch": {
		"label": "Poison Needle Catch",
		"base_detect_mm": 3800,
		"steps_required": 3,
		"disarm_dc_milli": 540,
		"salvage_item": "poison_vial",
		"salvage_label": "Poison Vial",
		"trigger_sound_mm": 6400,
		"trigger_db": 56,
		"damage_milli": 22000,
		"matter_hazard": "corrosion",
		"hazard_radius_mm": 2200,
		"hazard_intensity_milli": 680,
		"trigger_cue": "spell_rot_impact",
		"gore_sensitive": true,
		"gore_full_caption": "Spring-loaded needle jabs the thumb, oozing green venom",
		"gore_off_caption": "Spring catch snaps shut with a stinging alchemical vapour puff",
	},
	"pressure_portcullis": {
		"label": "Pressure Portcullis",
		"base_detect_mm": 6200,
		"steps_required": 3,
		"disarm_dc_milli": 500,
		"salvage_item": "iron_spring",
		"salvage_label": "Tempered Iron Spring",
		"trigger_sound_mm": 18500,
		"trigger_db": 94,
		"damage_milli": 36000,
		"matter_hazard": "impact_crush",
		"hazard_radius_mm": 3400,
		"hazard_intensity_milli": 920,
		"trigger_cue": "clang_metal",
		"gore_sensitive": false,
		"gore_full_caption": "Heavy iron portcullis crashes into the flagstones with a deafening clang",
		"gore_off_caption": "Heavy iron portcullis crashes into the flagstones with a deafening clang",
	},
	"alchemical_fire_pot": {
		"label": "Alchemical Fire Pot",
		"base_detect_mm": 4800,
		"steps_required": 2,
		"disarm_dc_milli": 480,
		"salvage_item": "oil_flask",
		"salvage_label": "Alchemical Oil Flask",
		"trigger_sound_mm": 16800,
		"trigger_db": 90,
		"damage_milli": 32000,
		"matter_hazard": "ignition",
		"hazard_radius_mm": 4800,
		"hazard_intensity_milli": 960,
		"trigger_cue": "matter_ignite",
		"gore_sensitive": false,
		"gore_full_caption": "Clay fire-pot shatters and erupts in roaring alchemical flame",
		"gore_off_caption": "Clay fire-pot shatters and erupts in roaring alchemical flame",
	},
	"pit_floor_latch": {
		"label": "Pit Floor Latch",
		"base_detect_mm": 4400,
		"steps_required": 3,
		"disarm_dc_milli": 520,
		"salvage_item": "iron_spring",
		"salvage_label": "Tempered Iron Spring",
		"trigger_sound_mm": 15000,
		"trigger_db": 86,
		"damage_milli": 30000,
		"matter_hazard": "pit_collapse",
		"hazard_radius_mm": 3000,
		"hazard_intensity_milli": 840,
		"trigger_cue": "land_stone",
		"gore_sensitive": false,
		"gore_full_caption": "Counterweighted floor slab drops away with a booming stone thud",
		"gore_off_caption": "Counterweighted floor slab drops away with a booming stone thud",
	},
}

## 7 floor acoustic materials -> base sound radius ($i64 mm at walk), base dB & verified sounds.json cues.
const SURFACE_ACOUSTICS := {
	"moss_carpet": {
		"label": "Velvet / Moss Carpet",
		"base_radius_mm": 1200,
		"base_db": 18,
		"cues": ["step_grass"],
		"sprint_cue": "step_grass",
		"caption": "Soft muffled step on plush carpet",
	},
	"packed_dirt": {
		"label": "Packed Dirt",
		"base_radius_mm": 3600,
		"base_db": 32,
		"cues": ["step_dirt_1", "step_dirt_2"],
		"sprint_cue": "step_dirt_2",
		"caption": "Quiet boot scuff across packed earth",
	},
	"timber_planks": {
		"label": "Timber Planks",
		"base_radius_mm": 5400,
		"base_db": 42,
		"cues": ["step_wood_1", "step_wood_2"],
		"sprint_cue": "land_wood",
		"caption": "Measured step across seasoned oak parquet",
	},
	"cobblestone": {
		"label": "Cobblestone",
		"base_radius_mm": 6800,
		"base_db": 48,
		"cues": ["step_stone_1", "step_stone_2", "step_stone_3"],
		"sprint_cue": "land_stone",
		"caption": "Crisp sole tap over dressed flagstones",
	},
	"creaking_oak": {
		"label": "Creaking Oak",
		"base_radius_mm": 10800,
		"base_db": 66,
		"cues": ["step_wood_3"],
		"sprint_cue": "land_wood",
		"caption": "Dry floorboard groans sharply underfoot",
	},
	"broken_glass": {
		"label": "Broken Glass",
		"base_radius_mm": 13400,
		"base_db": 74,
		"cues": ["spell_cold_impact"],
		"sprint_cue": "spell_cold_impact",
		"caption": "Brittle glass shards crunch loudly beneath boot",
	},
	"shallow_water": {
		"label": "Shallow Water",
		"base_radius_mm": 9600,
		"base_db": 60,
		"cues": ["step_water_1", "step_water_2"],
		"sprint_cue": "splash",
		"caption": "Wet ripple splashes along the stone gutter",
	},
}

## 3 movement stances -> sound radius multiplier, dB delta & visual silhouette multiplier.
const STANCE_SPECS := {
	"crouch_creep": {
		"label": "Crouch Creep",
		"radius_mult_milli": 450,
		"db_delta": -12,
		"vis_mult_milli": 500,
	},
	"walk": {
		"label": "Measured Walk",
		"radius_mult_milli": 1000,
		"db_delta": 0,
		"vis_mult_milli": 1000,
	},
	"sprint": {
		"label": "Sprint Dash",
		"radius_mult_milli": 2150,
		"db_delta": 18,
		"vis_mult_milli": 1350,
	},
}

## G-33 colour-blind-safe stealth & hazard shape glyphs (Okabe-Ito safe contrast + distinct geometry).
const STEALTH_GLYPH_SPECS := {
	"closed_crescent_hidden": {
		"glyph_id": "closed_crescent_hidden",
		"symbol": "CRESCENT",
		"label": "HIDDEN IN SHADOW",
		"accent_hex": "#56b4e9",
		"cb_hex": "#56b4e9",
		"detail": "Low luminance cover · watch unaware",
	},
	"half_diamond_caution": {
		"glyph_id": "half_diamond_caution",
		"symbol": "HALF-DIA",
		"label": "WATCH SUSPICIOUS",
		"accent_hex": "#f0c850",
		"cb_hex": "#e69f00",
		"detail": "Partial exposure or subtle sound noticed",
	},
	"open_eye_spotted": {
		"glyph_id": "open_eye_spotted",
		"symbol": "OPEN-EYE",
		"label": "SPOTTED / ALARMED",
		"accent_hex": "#eb5844",
		"cb_hex": "#d55e00",
		"detail": "Direct sight-line detection · witness logged",
	},
	"concentric_ear_heard": {
		"glyph_id": "concentric_ear_heard",
		"symbol": "EAR-WAVE",
		"label": "ACOUSTIC SPIKE HEARD",
		"accent_hex": "#92e0a8",
		"cb_hex": "#009e73",
		"detail": "Footstep creak, glass, or pick-snap echoed",
	},
	"warning_triangle_trap": {
		"glyph_id": "warning_triangle_trap",
		"symbol": "WARN-TRI",
		"label": "ARMED TRAP DETECTED",
		"accent_hex": "#d88cf2",
		"cb_hex": "#cc79a7",
		"detail": "Mechanical hazard spotted · disarm ready",
	},
}

## Deterministic cosine table (degrees 0..180 in 10-degree steps, milli-units) for pure $i64 cone math.
const COS_TABLE_10DEG: PackedInt32Array = [
	1000, 985, 940, 866, 766, 643, 500, 342, 174, 0,
	-174, -342, -500, -643, -766, -866, -940, -985, -1000,
]

## Verified audio cue table for non-surface lock/trap/guard events (all verified in sounds.json).
const EVENT_AUDIO_CUES := {
	"lock_probe": "ui_click",
	"SET_PIN": "ui_coin_clink",
	"FALSE_SET": "door_locked",
	"PICK_BIND_STRESS": "bars_rattle",
	"PICK_SNAP": "combat_parry",
	"WARD_CHECK_PASS": "spell_sanctity_cast",
	"WARD_CHECK_FAIL": "matter_electric_arc",
	"UNLOCKED": "ui_level_unlock",
	"CHEST_OPEN": "door_open",
	"trap_detected": "ui_notice_chime",
	"trap_disarm_step": "ui_click",
	"trap_disarmed": "ui_panel_open",
	"trap_hurt_gore": "actor_humanoid_hurt",
	"trap_hurt_safe": "hit_leather",
	"guard_suspicious": "ui_notice_chime",
	"guard_searching": "wpn_swing_polearm",
	"guard_alarmed": "hit_plate",
	"witness_logged": "page_turn",
	"vault_ambience": "amb_hall",
	"torch_loop": "fire_torch",
}

var sim_seed: int = 8606860686068606
var current_tick: int = 0
var event_seq: int = 0
var ambient_luminance_milli: int = 90   # Midnight indigo vault baseline (0.09)
var knob_lock_rate: float = 1.0         # schema: content.lock_rate ([0.0, 3.0], default 1.0)

var _slots: Dictionary = {}             # int slot_id -> Dictionary
var _locks: Dictionary = {}             # String lock_id -> Dictionary
var _traps: Dictionary = {}             # String trap_id -> Dictionary
var _lights: Dictionary = {}            # String light_id -> Dictionary
var _shadow_zones: Dictionary = {}      # String zone_id -> Dictionary
var _occluders: Dictionary = {}         # String occ_id -> Dictionary (pillar circles blocking LOS)
var _guards: Dictionary = {}            # int guard_id -> Dictionary

var _audio_log: Array[Dictionary] = []
var _caption_log: Array[Dictionary] = []
var _noise_log: Array[Dictionary] = []
var _hazard_log: Array[Dictionary] = []
var _witness_log: Array[Dictionary] = []

var _catalog: Dictionary = {}           # cue_id (String) -> {kind, mp3_path, on_disk}
var _catalog_count: int = 0
var _player_slots: PlayerSlots = null
var _sound_bank: SoundBank = null
var _caption_strips: Dictionary = {}    # int slot_id -> CaptionStrip


func _init(p_seed: int = 8606860686068606, p_ambient_luminance_milli: int = 90) -> void:
	sim_seed = p_seed
	ambient_luminance_milli = clampi(p_ambient_luminance_milli, 10, MILLI)
	_read_sounds_catalog()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("content.lock_rate"):
		var raw_lr: Variant = overrides["content.lock_rate"]
		if (raw_lr is float or raw_lr is int) and not (raw_lr is bool) and is_finite(float(raw_lr)):
			knob_lock_rate = clampf(float(raw_lr), 0.0, 3.0)


func should_lock_container(entity_key: int, tick: int, base_prob: float = 0.35) -> bool:
	var rate := clampf(knob_lock_rate, 0.0, 3.0)
	if rate <= 0.0 or not is_finite(base_prob) or base_prob <= 0.0:
		return false
	var eff_prob := clampf(base_prob * rate, 0.0, 1.0)
	var roll := RealmRng.draw_f01(sim_seed, entity_key, RealmRng.STREAM_CNT_INTERIOR, tick, 0)
	return roll < eff_prob


func effective_lock_tier(base_tier: String) -> String:
	var idx := LOCK_TIER_ORDER.find(base_tier)
	if idx < 0:
		return base_tier
	var rate := clampf(knob_lock_rate, 0.0, 3.0)
	if is_equal_approx(rate, 1.0):
		return base_tier
	var shift := 0
	if rate <= 0.25:
		shift = -2
	elif rate < 0.75:
		shift = -1
	elif rate >= 2.5:
		shift = 2
	elif rate >= 1.5:
		shift = 1
	return LOCK_TIER_ORDER[clampi(idx + shift, 0, LOCK_TIER_ORDER.size() - 1)]


# ==============================================================================
# Catalog Verification & External Bridges (PlayerSlots, SoundBank, CaptionStrip)
# ==============================================================================

func _read_sounds_catalog() -> void:
	_catalog.clear()
	_catalog_count = 0
	var abs_path := ProjectSettings.globalize_path(SOUNDS_CATALOG_PATH)
	if not FileAccess.file_exists(abs_path):
		return
	var txt := FileAccess.get_file_as_string(abs_path)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var sounds_arr: Variant = (parsed as Dictionary).get("sounds", [])
	if not (sounds_arr is Array):
		return
	for item: Variant in (sounds_arr as Array):
		if not (item is Dictionary):
			continue
		var d: Dictionary = item
		var cname := String(d.get("name", "")).strip_edges()
		if cname == "":
			continue
		var kind := String(d.get("kind", "sfx")).strip_edges()
		var sub := "music" if kind == "music" else ("amb" if kind == "amb" else "sfx")
		var res_mp3 := "%s/%s/%s.mp3" % [AUDIO_BASE_PATH, sub, cname]
		var abs_mp3 := ProjectSettings.globalize_path(res_mp3)
		_catalog[cname] = {
			"name": cname,
			"kind": kind,
			"mp3_res": res_mp3,
			"on_disk": FileAccess.file_exists(abs_mp3),
		}
	_catalog_count = _catalog.size()


func catalog_count() -> int:
	return _catalog_count


func has_catalog_cue(cue_id: String, require_mp3_on_disk: bool = true) -> bool:
	if not _catalog.has(cue_id):
		return false
	if not require_mp3_on_disk:
		return true
	return bool((_catalog[cue_id] as Dictionary).get("on_disk", false))


func verify_all_mapped_cues() -> Dictionary:
	var missing: Array[String] = []
	var checked: Dictionary = {}
	for k: String in EVENT_AUDIO_CUES.keys():
		var c := String(EVENT_AUDIO_CUES[k])
		checked[c] = true
		if not has_catalog_cue(c, true):
			missing.append("%s->%s" % [k, c])
	for tk: String in TRAP_TYPE_ORDER:
		var tc := String((TRAP_SPECS[tk] as Dictionary)["trigger_cue"])
		checked[tc] = true
		if not has_catalog_cue(tc, true):
			missing.append("trap:%s->%s" % [tk, tc])
	for sk: String in SURFACE_ORDER:
		var sspec: Dictionary = SURFACE_ACOUSTICS[sk]
		for sc: Variant in (sspec["cues"] as Array):
			var cs := String(sc)
			checked[cs] = true
			if not has_catalog_cue(cs, true):
				missing.append("surface:%s->%s" % [sk, cs])
		var spc := String(sspec["sprint_cue"])
		checked[spc] = true
		if not has_catalog_cue(spc, true):
			missing.append("surface_sprint:%s->%s" % [sk, spc])
	return {
		"ok": missing.is_empty(),
		"checked_unique_cues": checked.size(),
		"catalog_count": _catalog_count,
		"missing": missing,
	}


func bind_player_slots(ps: PlayerSlots) -> void:
	_player_slots = ps


func attach_sound_bank(bank: SoundBank) -> void:
	_sound_bank = bank


func attach_caption_strip(slot_id: int, strip: CaptionStrip) -> void:
	if slot_id < 0 or slot_id > MAX_SLOT_ID:
		return
	if strip == null:
		_caption_strips.erase(slot_id)
	else:
		_caption_strips[slot_id] = strip


func detach_audio() -> void:
	_sound_bank = null
	_caption_strips.clear()


# ==============================================================================
# Pure `$i64` Fixed-Point Math Helpers
# ==============================================================================

static func _isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) >> 1
	while y < x:
		x = y
		y = (x + n / x) >> 1
	return x


static func _dist_mm_2d(ax: int, az: int, bx: int, bz: int) -> int:
	var dx := ax - bx
	var dz := az - bz
	return _isqrt(dx * dx + dz * dz)


static func _cos_deg_milli(deg: int) -> int:
	var d := clampi(absi(deg), 0, 180)
	var idx := d / 10
	var rem := d % 10
	if idx >= 18:
		return COS_TABLE_10DEG[18]
	var c0 := int(COS_TABLE_10DEG[idx])
	var c1 := int(COS_TABLE_10DEG[idx + 1])
	return c0 + ((c1 - c0) * rem) / 10


static func _norm_dir_milli(vx: int, vz: int) -> Array[int]:
	var len_v := _isqrt(vx * vx + vz * vz)
	if len_v <= 0:
		return [0, MILLI]
	return [(vx * MILLI) / len_v, (vz * MILLI) / len_v]


## Pure `$i64` segment-vs-circle intersection test (for stone pillar LOS occlusion).
static func _segment_hits_pillar_mm(ax: int, az: int, bx: int, bz: int, cx: int, cz: int, r_mm: int) -> bool:
	if r_mm <= 0:
		return false
	var abx := bx - ax
	var abz := bz - az
	var ab_len2 := abx * abx + abz * abz
	if ab_len2 <= 0:
		return false
	var acx := cx - ax
	var acz := cz - az
	var proj := acx * abx + acz * abz
	if proj <= 0 or proj >= ab_len2:
		return false
	# Distance squared from circle center to line = (cross^2) / ab_len2
	var cross := abx * acz - abz * acx
	var r2 := r_mm * r_mm
	# Compare cross^2 <= r2 * ab_len2 safely using scaled mm (div by 10 to stay well within int64)
	var cross_s := cross / 100
	var ab_s := ab_len2 / 100
	var r2_s := r2 / 100
	return (cross_s * cross_s) <= (r2_s * ab_s)


# ==============================================================================
# Multi-Slot Actor Registration (`PlayerSlots`, Zero Singletons)
# ==============================================================================

func register_slot(slot_id: int, config: Dictionary = {}) -> Dictionary:
	if slot_id < 0 or slot_id > MAX_SLOT_ID:
		return {"ok": false, "error": "invalid_slot_id"}
	var pick_tier := String(config.get("pick_tier", "iron_pick"))
	if not PICK_TIERS.has(pick_tier):
		pick_tier = "iron_pick"
	var pspec: Dictionary = PICK_TIERS[pick_tier]
	var stance := String(config.get("stance", "crouch_creep"))
	if not STANCE_SPECS.has(stance):
		stance = "crouch_creep"
	var surface := String(config.get("surface", "moss_carpet"))
	if not SURFACE_ACOUSTICS.has(surface):
		surface = "moss_carpet"
	var gore_lvl := String(config.get("gore_level", "reduced")).to_lower()
	if not (gore_lvl in ["off", "reduced", "full"]):
		gore_lvl = "reduced"
	var cb_mode := String(config.get("colour_blind_cues", "high_contrast_symbols"))

	var pick_counts := {
		"bent_nail": int(config.get("bent_nail_count", 2)),
		"iron_pick": int(config.get("iron_pick_count", 4)),
		"spring_steel": int(config.get("spring_steel_count", 2)),
		"master_skeleton": int(config.get("master_skeleton_count", 1)),
	}
	if int(pick_counts.get(pick_tier, 0)) <= 0:
		pick_counts[pick_tier] = 1

	var rec := {
		"slot_id": slot_id,
		"person_id": int(config.get("person_id", 90000 + slot_id)),
		"display_name": String(config.get("display_name", "Burglar Slot %d" % slot_id)),
		"pos_x_mm": int(config.get("pos_x_mm", 0)),
		"pos_z_mm": int(config.get("pos_z_mm", 0)),
		"stance": stance,
		"surface": surface,
		"hp_milli": int(config.get("hp_milli", 100000)),
		"max_hp_milli": int(config.get("max_hp_milli", 100000)),
		"lockpick_skill_milli": clampi(int(config.get("lockpick_skill_milli", 600)), 0, MILLI),
		"trap_disarm_skill_milli": clampi(int(config.get("trap_disarm_skill_milli", 620)), 0, MILLI),
		"perception_milli": clampi(int(config.get("perception_milli", 680)), 0, MILLI),
		"stealth_skill_milli": clampi(int(config.get("stealth_skill_milli", 650)), 0, MILLI),
		"arcane_ward_skill_milli": clampi(int(config.get("arcane_ward_skill_milli", 720)), 0, MILLI),
		"cloak_shadow_milli": clampi(int(config.get("cloak_shadow_milli", 220)), 0, 500),
		"active_pick_tier": pick_tier,
		"pick_durability_milli": int(pspec["max_durability_milli"]),
		"pick_max_durability_milli": int(pspec["max_durability_milli"]),
		"pick_inventory": pick_counts,
		"salvage_inventory": {
			"bowstring_coil": 0,
			"poison_vial": 0,
			"oil_flask": 0,
			"iron_spring": 0,
		},
		"detected_traps": [],
		"unlocked_locks": [],
		"last_noise_db": 0,
		"last_noise_radius_mm": 0,
		"last_noise_tick": -999,
		"last_luminance_milli": ambient_luminance_milli,
		"last_exposure_milli": ambient_luminance_milli,
		"last_glyph": "closed_crescent_hidden",
		"gore_level": gore_lvl,
		"colour_blind_cues": cb_mode,
		"subtitles_enabled": bool(config.get("subtitles_enabled", true)),
		"bark_captions_enabled": bool(config.get("bark_captions_enabled", true)),
		"caption_speaker_names": bool(config.get("caption_speaker_names", true)),
		"action_seq": 0,
		"stats": {
			"pins_set": 0,
			"false_sets": 0,
			"picks_snapped": 0,
			"locks_unlocked": 0,
			"wards_dispelled": 0,
			"traps_detected": 0,
			"traps_disarmed": 0,
			"traps_triggered": 0,
			"footsteps_taken": 0,
			"witness_incidents": 0,
		},
	}
	_slots[slot_id] = rec

	# A slot somebody plays keeps its person: joining it again as burglar 90000 took the player's place from him, and
	# every command of the bus after it (a room, a sale) was refused.
	if _player_slots != null and _player_slots.is_active(slot_id):
		rec["person_id"] = _player_slots.person_of(slot_id)
	elif _player_slots != null:
		_player_slots.join(int(rec["person_id"]), current_tick, slot_id)

	# Ensure every existing guard initializes an isolated alert row for this slot.
	for gid: int in guard_ids():
		var g: Dictionary = _guards[gid]
		var tbl: Dictionary = g["alert_by_slot"]
		if not tbl.has(slot_id):
			tbl[slot_id] = _default_guard_alert_row()

	return {"ok": true, "slot_id": slot_id}


func sync_client_prefs(slot_id: int, prefs: ClientPrefsStore) -> bool:
	if not _slots.has(slot_id) or prefs == null:
		return false
	var sd: Dictionary = _slots[slot_id]
	sd["gore_level"] = String(prefs.get_pref(slot_id, "gameplay.gore")).to_lower()
	sd["colour_blind_cues"] = String(prefs.get_pref(slot_id, "accessibility.colour_blind_cues"))
	sd["subtitles_enabled"] = bool(prefs.get_pref(slot_id, "accessibility.subtitles"))
	sd["bark_captions_enabled"] = bool(prefs.get_pref(slot_id, "accessibility.bark_captions"))
	sd["caption_speaker_names"] = bool(prefs.get_pref(slot_id, "accessibility.caption_speaker_names"))
	return true


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {}
	return (_slots[slot_id] as Dictionary).duplicate(true)


func set_slot_position_and_stance(
	slot_id: int,
	pos_x_mm: int,
	pos_z_mm: int,
	stance: String = "",
	surface: String = ""
) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var sd: Dictionary = _slots[slot_id]
	sd["pos_x_mm"] = pos_x_mm
	sd["pos_z_mm"] = pos_z_mm
	if stance != "" and STANCE_SPECS.has(stance):
		sd["stance"] = stance
	if surface != "" and SURFACE_ACOUSTICS.has(surface):
		sd["surface"] = surface
	var lum := compute_slot_luminance(slot_id)
	return {"ok": true, "slot_id": slot_id, "luminance": lum}


## `n` more picks of the kind in hand (bought); a snapped last pick is replaced by a whole one.
func add_picks(slot_id: int, n: int) -> void:
	if not _slots.has(slot_id) or n <= 0:
		return
	var sd: Dictionary = _slots[slot_id]
	var tier := String(sd["active_pick_tier"])
	var inv: Dictionary = sd["pick_inventory"]
	if int(inv.get(tier, 0)) <= 0 or int(sd["pick_durability_milli"]) <= 0:
		sd["pick_durability_milli"] = int((PICK_TIERS[tier] as Dictionary)["max_durability_milli"])
	inv[tier] = maxi(0, int(inv.get(tier, 0))) + n


func equip_pick_tier(slot_id: int, pick_tier: String) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	if not PICK_TIERS.has(pick_tier):
		return {"ok": false, "error": "unknown_pick_tier"}
	var sd: Dictionary = _slots[slot_id]
	var inv: Dictionary = sd["pick_inventory"]
	if int(inv.get(pick_tier, 0)) <= 0:
		return {"ok": false, "error": "no_picks_of_tier"}
	var pspec: Dictionary = PICK_TIERS[pick_tier]
	sd["active_pick_tier"] = pick_tier
	sd["pick_durability_milli"] = int(pspec["max_durability_milli"])
	sd["pick_max_durability_milli"] = int(pspec["max_durability_milli"])
	return {"ok": true, "pick_tier": pick_tier, "durability_milli": int(sd["pick_durability_milli"])}


# ==============================================================================
# Environment Lights, Shadow Cover Zones, Pillar Occluders & Watch Guards
# ==============================================================================

func add_torch_light(
	light_id: String,
	pos_x_mm: int,
	pos_z_mm: int,
	radius_mm: int = 5500,
	intensity_milli: int = 850,
	enabled: bool = true
) -> Dictionary:
	if light_id.strip_edges() == "" or radius_mm <= 0:
		return {"ok": false, "error": "invalid_light_params"}
	_lights[light_id] = {
		"light_id": light_id,
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"radius_mm": clampi(radius_mm, 500, 30000),
		"intensity_milli": clampi(intensity_milli, 0, 1500),
		"enabled": enabled,
	}
	return {"ok": true, "light_id": light_id}


func add_shadow_zone(
	zone_id: String,
	pos_x_mm: int,
	pos_z_mm: int,
	radius_mm: int = 2400,
	cover_milli: int = 620
) -> Dictionary:
	if zone_id.strip_edges() == "" or radius_mm <= 0:
		return {"ok": false, "error": "invalid_shadow_zone"}
	_shadow_zones[zone_id] = {
		"zone_id": zone_id,
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"radius_mm": clampi(radius_mm, 300, 15000),
		"cover_milli": clampi(cover_milli, 0, 900),
	}
	return {"ok": true, "zone_id": zone_id}


func add_pillar_occluder(occ_id: String, pos_x_mm: int, pos_z_mm: int, radius_mm: int = 480) -> Dictionary:
	if occ_id.strip_edges() == "" or radius_mm <= 0:
		return {"ok": false, "error": "invalid_occluder"}
	_occluders[occ_id] = {
		"occ_id": occ_id,
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"radius_mm": clampi(radius_mm, 100, 6000),
	}
	return {"ok": true, "occ_id": occ_id}


func has_clear_los_mm(ax: int, az: int, bx: int, bz: int) -> bool:
	var keys: Array = _occluders.keys()
	keys.sort()
	for k: Variant in keys:
		var oc: Dictionary = _occluders[k]
		if _segment_hits_pillar_mm(ax, az, bx, bz, int(oc["pos_x_mm"]), int(oc["pos_z_mm"]), int(oc["radius_mm"])):
			return false
	return true


func compute_slot_luminance(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "luminance_milli": 0, "exposure_milli": 0, "in_shadow": true}
	var sd: Dictionary = _slots[slot_id]
	var ax := int(sd["pos_x_mm"])
	var az := int(sd["pos_z_mm"])

	var torch_sum := 0
	var lkeys: Array = _lights.keys()
	lkeys.sort()
	for lk: Variant in lkeys:
		var lt: Dictionary = _lights[lk]
		if not bool(lt["enabled"]):
			continue
		var lx := int(lt["pos_x_mm"])
		var lz := int(lt["pos_z_mm"])
		var rad := int(lt["radius_mm"])
		var d := _dist_mm_2d(ax, az, lx, lz)
		if d >= rad:
			continue
		var falloff := ((rad - d) * MILLI) / rad
		var contrib := (int(lt["intensity_milli"]) * falloff * falloff) / (MILLI * MILLI)
		if not has_clear_los_mm(lx, lz, ax, az):
			contrib = contrib / 16
		torch_sum += contrib

	var shadow_cover := 0
	var zkeys: Array = _shadow_zones.keys()
	zkeys.sort()
	for zk: Variant in zkeys:
		var sz: Dictionary = _shadow_zones[zk]
		var d := _dist_mm_2d(ax, az, int(sz["pos_x_mm"]), int(sz["pos_z_mm"]))
		if d <= int(sz["radius_mm"]):
			shadow_cover = maxi(shadow_cover, int(sz["cover_milli"]))

	var raw_lum := clampi(ambient_luminance_milli + torch_sum, 20, MILLI)
	var after_shadow := clampi((raw_lum * (MILLI - shadow_cover)) / MILLI, 20, MILLI)

	var st_spec: Dictionary = STANCE_SPECS.get(String(sd["stance"]), STANCE_SPECS["walk"])
	var vis_mult := int(st_spec["vis_mult_milli"])
	var cloak_red := MILLI - int(sd["cloak_shadow_milli"])
	var skill_red := MILLI - (int(sd["stealth_skill_milli"]) * 220) / MILLI
	var exposure := clampi((((after_shadow * vis_mult) / MILLI) * cloak_red) / MILLI, 15, MILLI)
	exposure = clampi((exposure * skill_red) / MILLI, 15, MILLI)
	var in_shadow := after_shadow <= 260

	sd["last_luminance_milli"] = after_shadow
	sd["last_exposure_milli"] = exposure
	return {
		"ok": true,
		"raw_luminance_milli": raw_lum,
		"shadow_cover_milli": shadow_cover,
		"luminance_milli": after_shadow,
		"exposure_milli": exposure,
		"in_shadow": in_shadow,
	}


# ==============================================================================
# 1. Pin-Tumbler & Ward-Lock Tension Physics (5 Lock Tiers x 4 Pick Tiers)
# ==============================================================================

func add_lock(lock_id: String, tier: String, pos_x_mm: int, pos_z_mm: int, owner_name: String = "Lord Ashcroft") -> Dictionary:
	if lock_id.strip_edges() == "" or not LOCK_TIERS.has(tier):
		return {"ok": false, "error": "invalid_lock_spec"}
	var resolved_tier := effective_lock_tier(tier)
	var tspec: Dictionary = LOCK_TIERS[resolved_tier]
	var pin_count := int(tspec["pin_count"])
	var spool_count := int(tspec["spool_pins"])
	var lid_hash := RealmRng.hash_string(lock_id)

	var pins: Array[Dictionary] = []
	for pi in pin_count:
		# Sweet spot distributed cleanly in [22.0°, 158.0°] (22000..158000 mdeg)
		var sweet := RealmRng.draw_int_range(sim_seed, lid_hash, STREAM_LOCK_PHYSICS, 100 + pi, 0, 22000, 158000)
		var is_spool := (pi > 0 and pi <= spool_count)
		var fs_sign := 1 if (RealmRng.draw_int_range(sim_seed, lid_hash, STREAM_LOCK_PHYSICS, 200 + pi, 0, 0, 1) == 0) else -1
		var fs_offset := fs_sign * (int(tspec["sweet_half_mdeg"]) + 4200)
		pins.append({
			"pin_index": pi,
			"sweet_spot_mdeg": sweet,
			"is_spool": is_spool,
			"false_set_mdeg": clampi(sweet + fs_offset, 5000, 175000),
			"state": "unset",        # unset | false_set | set
			"set_by_slot": -1,
		})

	_locks[lock_id] = {
		"lock_id": lock_id,
		"tier": resolved_tier,
		"label": String(tspec["label"]),
		"owner_name": owner_name,
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"pin_count": pin_count,
		"pins": pins,
		"active_pin_index": 0,
		"ward_required": bool(tspec["ward_required"]),
		"ward_dispelled": not bool(tspec["ward_required"]),
		"ward_dc_milli": int(tspec["ward_dc_milli"]),
		"unlocked": false,
		"unlocked_by_slot": -1,
		"last_pick_angle_mdeg": 90000,
		"last_torque_milli": 0,
		"plug_rotation_mdeg": 0,
		"value_cp": int(tspec["value_cp"]),
		"attempt_count": 0,
	}
	return {"ok": true, "lock_id": lock_id, "tier": resolved_tier, "pin_count": pin_count}


func get_lock_state(lock_id: String) -> Dictionary:
	if not _locks.has(lock_id):
		return {}
	return (_locks[lock_id] as Dictionary).duplicate(true)


func apply_lockpick_tension(
	slot_id: int,
	lock_id: String,
	pick_angle_mdeg: int,
	tension_torque_milli: int,
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	if not _locks.has(lock_id):
		return {"ok": false, "error": "unknown_lock"}

	var sd: Dictionary = _slots[slot_id]
	var lk: Dictionary = _locks[lock_id]
	if bool(lk["unlocked"]):
		return {"ok": true, "outcome": "ALREADY_UNLOCKED", "lock_id": lock_id}

	var pick_tier := String(sd["active_pick_tier"])
	var inv: Dictionary = sd["pick_inventory"]
	if int(inv.get(pick_tier, 0)) <= 0:
		return {"ok": false, "error": "no_active_pick_available"}

	var tspec: Dictionary = LOCK_TIERS[String(lk["tier"])]
	var pspec: Dictionary = PICK_TIERS[pick_tier]
	var clamped_angle := clampi(pick_angle_mdeg, 0, 180000)
	var clamped_torque := clampi(tension_torque_milli, 0, MILLI)

	lk["last_pick_angle_mdeg"] = clamped_angle
	lk["last_torque_milli"] = clamped_torque
	lk["attempt_count"] = int(lk["attempt_count"]) + 1
	sd["action_seq"] = int(sd["action_seq"]) + 1

	var pins: Array = lk["pins"]
	var pin_idx := int(lk["active_pin_index"])
	if pin_idx >= pins.size():
		# All pins already set; check arcane ward if needed
		if bool(lk["ward_required"]) and not bool(lk["ward_dispelled"]):
			return attempt_arcane_ward_check(slot_id, lock_id, int(opts.get("ward_attunement_milli", int(sd["arcane_ward_skill_milli"]))))
		lk["unlocked"] = true
		lk["unlocked_by_slot"] = slot_id
		return {"ok": true, "outcome": "UNLOCKED", "lock_id": lock_id}

	var pin: Dictionary = pins[pin_idx]
	var sweet := int(pin["sweet_spot_mdeg"])
	var err_mdeg := absi(clamped_angle - sweet)
	var ideal_torque := int(tspec["ideal_torque_milli"])
	var torque_tol := int(tspec["torque_tol_milli"])
	var torque_err := absi(clamped_torque - ideal_torque)

	# Skill & pick quality widen the forgiving shear-line angle window deterministically.
	var skill_bonus_mdeg := (int(sd["lockpick_skill_milli"]) * 3500) / MILLI
	var eff_window_mdeg := int(tspec["sweet_half_mdeg"]) + int(pspec["forgiveness_mdeg"]) + skill_bonus_mdeg
	var eff_torque_tol := torque_tol + (int(sd["lockpick_skill_milli"]) * 40) / MILLI

	var pos_x := int(lk["pos_x_mm"])
	var pos_z := int(lk["pos_z_mm"])
	var sts: Dictionary = sd["stats"]

	# Case A: Clean shear-line set!
	if err_mdeg <= eff_window_mdeg and torque_err <= eff_torque_tol:
		pin["state"] = "set"
		pin["set_by_slot"] = slot_id
		lk["active_pin_index"] = pin_idx + 1
		lk["plug_rotation_mdeg"] = ((pin_idx + 1) * 45000) / maxi(1, pins.size())
		sts["pins_set"] = int(sts["pins_set"]) + 1

		var set_ev := _emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["SET_PIN"]),
			"Pin %d/%d clicks cleanly onto the shear line (%s)" % [pin_idx + 1, pins.size(), String(lk["label"])],
			"info",
			pos_x,
			pos_z,
			1020 + pin_idx * 35
		)
		var set_noise := _propagate_noise(slot_id, pos_x, pos_z, 1800, 26, "lock_pin_set")

		var all_pins_done := (pin_idx + 1 >= pins.size())
		if all_pins_done:
			if bool(lk["ward_required"]) and not bool(lk["ward_dispelled"]):
				return {
					"ok": true,
					"outcome": "SET_PIN",
					"awaiting_ward_check": true,
					"lock_id": lock_id,
					"pin_index": pin_idx,
					"pins_set": pin_idx + 1,
					"pin_count": pins.size(),
					"err_mdeg": err_mdeg,
					"eff_window_mdeg": eff_window_mdeg,
					"durability_milli": int(sd["pick_durability_milli"]),
					"noise": set_noise,
					"audio_event": set_ev,
				}
			lk["unlocked"] = true
			lk["unlocked_by_slot"] = slot_id
			lk["plug_rotation_mdeg"] = 90000
			sts["locks_unlocked"] = int(sts["locks_unlocked"]) + 1
			var ul_arr: Array = sd["unlocked_locks"]
			if not ul_arr.has(lock_id):
				ul_arr.append(lock_id)
			var ul_ev := _emit_audio_and_caption(
				slot_id,
				String(EVENT_AUDIO_CUES["UNLOCKED"]),
				"%s bolt slides back — lock opened!" % String(lk["label"]),
				"triumph",
				pos_x,
				pos_z,
				1000
			)
			var ul_noise := _propagate_noise(slot_id, pos_x, pos_z, 2600, 32, "lock_unlocked")
			return {
				"ok": true,
				"outcome": "UNLOCKED",
				"awaiting_ward_check": false,
				"lock_id": lock_id,
				"pin_index": pin_idx,
				"pins_set": pins.size(),
				"pin_count": pins.size(),
				"err_mdeg": err_mdeg,
				"eff_window_mdeg": eff_window_mdeg,
				"durability_milli": int(sd["pick_durability_milli"]),
				"noise": ul_noise,
				"audio_event": ul_ev,
			}

		return {
			"ok": true,
			"outcome": "SET_PIN",
			"awaiting_ward_check": false,
			"lock_id": lock_id,
			"pin_index": pin_idx,
			"pins_set": pin_idx + 1,
			"pin_count": pins.size(),
			"err_mdeg": err_mdeg,
			"eff_window_mdeg": eff_window_mdeg,
			"durability_milli": int(sd["pick_durability_milli"]),
			"noise": set_noise,
			"audio_event": set_ev,
		}

	# Case B: False-set spool catch!
	var fs_band := eff_window_mdeg + int(tspec["false_set_band_mdeg"])
	var is_false_set_hit: bool = (
		bool(pin["is_spool"])
		and err_mdeg <= fs_band
		and clamped_torque >= (ideal_torque - eff_torque_tol - 80)
		and clamped_torque <= (ideal_torque + eff_torque_tol + 120)
	)
	if is_false_set_hit:
		pin["state"] = "false_set"
		sts["false_sets"] = int(sts["false_sets"]) + 1
		var counter_rot_mdeg := 4200 if clamped_angle < sweet else -4200
		lk["plug_rotation_mdeg"] = maxi(int(lk["plug_rotation_mdeg"]), 12000)
		var mild_stress := (int(tspec["stress_rate_milli"]) * int(pspec["stress_mult_milli"])) / (MILLI * 3)
		sd["pick_durability_milli"] = maxi(1, int(sd["pick_durability_milli"]) - mild_stress)
		var fs_ev := _emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["FALSE_SET"]),
			"False set on pin %d — spool catches with counter-rotation tension" % (pin_idx + 1),
			"warning",
			pos_x,
			pos_z,
			960
		)
		var fs_noise := _propagate_noise(slot_id, pos_x, pos_z, 2800, 36, "lock_false_set")
		return {
			"ok": true,
			"outcome": "FALSE_SET",
			"lock_id": lock_id,
			"pin_index": pin_idx,
			"counter_rotation_mdeg": counter_rot_mdeg,
			"err_mdeg": err_mdeg,
			"stress_delta_milli": mild_stress,
			"durability_milli": int(sd["pick_durability_milli"]),
			"noise": fs_noise,
			"audio_event": fs_ev,
		}

	# Case C: Pick bind stress or catastrophic PICK_SNAP!
	var torque_factor := 650 + (clamped_torque * 650) / MILLI
	var err_factor := 750 + mini(750, (err_mdeg * 750) / 45000)
	var base_stress := int(tspec["stress_rate_milli"])
	var stress_delta := (((base_stress * torque_factor) / MILLI) * err_factor) / MILLI
	stress_delta = clampi((stress_delta * int(pspec["stress_mult_milli"])) / MILLI, 90, (int(pspec["max_durability_milli"]) * 620) / MILLI)

	var new_dur := int(sd["pick_durability_milli"]) - stress_delta
	if new_dur > 0:
		sd["pick_durability_milli"] = new_dur
		var b_ev := _emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["PICK_BIND_STRESS"]),
			"Pick binds tightly against tumbler housing (durability %d/%d)" % [new_dur, int(sd["pick_max_durability_milli"])],
			"warning",
			pos_x,
			pos_z,
			920
		)
		var b_noise := _propagate_noise(slot_id, pos_x, pos_z, 3800, 44, "lock_pick_bind")
		return {
			"ok": true,
			"outcome": "PICK_BIND_STRESS",
			"lock_id": lock_id,
			"pin_index": pin_idx,
			"err_mdeg": err_mdeg,
			"stress_delta_milli": stress_delta,
			"durability_milli": new_dur,
			"noise": b_noise,
			"audio_event": b_ev,
		}

	# Pick snaps! Decrement kit, load replacement if available, emit sharp acoustic spike!
	sts["picks_snapped"] = int(sts["picks_snapped"]) + 1
	inv[pick_tier] = maxi(0, int(inv.get(pick_tier, 0)) - 1)
	if int(inv[pick_tier]) > 0:
		sd["pick_durability_milli"] = int(pspec["max_durability_milli"])
	else:
		sd["pick_durability_milli"] = 0
	if String(pin["state"]) == "false_set":
		pin["state"] = "unset"

	var snap_ev := _emit_audio_and_caption(
		slot_id,
		String(EVENT_AUDIO_CUES["PICK_SNAP"]),
		"CRACK! %s snaps inside the %s — metallic ping echoes!" % [String(pspec["label"]), String(lk["label"])],
		"critical",
		pos_x,
		pos_z,
		1180
	)
	var snap_noise := _propagate_noise(slot_id, pos_x, pos_z, 12200, 78, "pick_snap")
	return {
		"ok": true,
		"outcome": "PICK_SNAP",
		"lock_id": lock_id,
		"pin_index": pin_idx,
		"err_mdeg": err_mdeg,
		"stress_delta_milli": stress_delta,
		"durability_milli": int(sd["pick_durability_milli"]),
		"remaining_picks": int(inv[pick_tier]),
		"noise_db": 78,
		"noise_radius_mm": 12200,
		"noise": snap_noise,
		"audio_event": snap_ev,
	}


func attempt_arcane_ward_check(
	slot_id: int,
	lock_id: String,
	ward_attunement_milli: int = -1
) -> Dictionary:
	if not _slots.has(slot_id) or not _locks.has(lock_id):
		return {"ok": false, "error": "invalid_ward_target"}
	var sd: Dictionary = _slots[slot_id]
	var lk: Dictionary = _locks[lock_id]
	if not bool(lk["ward_required"]):
		return {"ok": true, "outcome": "NO_WARD_REQUIRED", "lock_id": lock_id}
	if bool(lk["ward_dispelled"]):
		return {"ok": true, "outcome": "WARD_ALREADY_DISPELLED", "lock_id": lock_id}

	var eff_attune := ward_attunement_milli if ward_attunement_milli >= 0 else int(sd["arcane_ward_skill_milli"])
	var dc := int(lk["ward_dc_milli"])
	var pos_x := int(lk["pos_x_mm"])
	var pos_z := int(lk["pos_z_mm"])
	var sts: Dictionary = sd["stats"]

	if eff_attune >= dc:
		lk["ward_dispelled"] = true
		sts["wards_dispelled"] = int(sts["wards_dispelled"]) + 1
		var all_pins_set := int(lk["active_pin_index"]) >= int(lk["pin_count"])
		if all_pins_set:
			lk["unlocked"] = true
			lk["unlocked_by_slot"] = slot_id
			lk["plug_rotation_mdeg"] = 90000
			sts["locks_unlocked"] = int(sts["locks_unlocked"]) + 1
			var ul_arr: Array = sd["unlocked_locks"]
			if not ul_arr.has(lock_id):
				ul_arr.append(lock_id)
		var w_ev := _emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["WARD_CHECK_PASS"]),
			"Arcane rune seal unravels silently; ward sigil quenched",
			"triumph",
			pos_x,
			pos_z,
			1040
		)
		if all_pins_set:
			_emit_audio_and_caption(
				slot_id,
				String(EVENT_AUDIO_CUES["UNLOCKED"]),
				"%s unlocked after arcane ward dismissal!" % String(lk["label"]),
				"triumph",
				pos_x,
				pos_z,
				1000
			)
		return {
			"ok": true,
			"outcome": "UNLOCKED" if all_pins_set else "WARD_DISPELLED",
			"ward_dispelled": true,
			"lock_id": lock_id,
			"audio_event": w_ev,
		}

	# Ward backlash -> MatterSim electric_arc hazard + acoustic spike + HP shock!
	var dmg := 16000
	sd["hp_milli"] = maxi(0, int(sd["hp_milli"]) - dmg)
	var haz := _record_matter_hazard("electric_arc", pos_x, pos_z, 3200, 820, slot_id, lock_id)
	var fail_ev := _emit_audio_and_caption(
		slot_id,
		String(EVENT_AUDIO_CUES["WARD_CHECK_FAIL"]),
		"Arcane rune ward lashes back with crackling sparks!",
		"critical",
		pos_x,
		pos_z,
		1060
	)
	var noise := _propagate_noise(slot_id, pos_x, pos_z, 14500, 84, "arcane_ward_backlash")
	return {
		"ok": false,
		"outcome": "WARD_BACKLASH",
		"ward_dispelled": false,
		"damage_milli": dmg,
		"matter_hazard": haz,
		"noise": noise,
		"audio_event": fail_ev,
	}


# ==============================================================================
# 2. Dungeon & Manor Trap Disarming, Salvage, Misfire & Gore-Safe Gating
# ==============================================================================

func add_trap(trap_id: String, trap_type: String, pos_x_mm: int, pos_z_mm: int) -> Dictionary:
	if trap_id.strip_edges() == "" or not TRAP_SPECS.has(trap_type):
		return {"ok": false, "error": "invalid_trap_spec"}
	var sp: Dictionary = TRAP_SPECS[trap_type]
	_traps[trap_id] = {
		"trap_id": trap_id,
		"trap_type": trap_type,
		"label": String(sp["label"]),
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"state": "armed",                 # armed | disarmed | triggered
		"steps_required": int(sp["steps_required"]),
		"steps_done_by_slot": {},         # slot_id (int) -> int
		"detected_by_slots": [],          # Array[int]
		"salvaged_by_slot": -1,
		"triggered_by_slot": -1,
	}
	return {"ok": true, "trap_id": trap_id, "trap_type": trap_type}


func get_trap_state(trap_id: String) -> Dictionary:
	if not _traps.has(trap_id):
		return {}
	return (_traps[trap_id] as Dictionary).duplicate(true)


func compute_trap_detect_distance_mm(slot_id: int, trap_id: String) -> int:
	if not _slots.has(slot_id) or not _traps.has(trap_id):
		return 0
	var sd: Dictionary = _slots[slot_id]
	var tr: Dictionary = _traps[trap_id]
	var sp: Dictionary = TRAP_SPECS[String(tr["trap_type"])]
	var lum := int(compute_slot_luminance(slot_id)["luminance_milli"])
	var perc := int(sd["perception_milli"])
	# Light factor: 0.62 in pitch dark up to 1.25 in torchlight; perception factor: 0.65..1.45
	var light_factor := 620 + (lum * 630) / MILLI
	var perc_factor := 650 + (perc * 800) / MILLI
	return ((int(sp["base_detect_mm"]) * light_factor) / MILLI * perc_factor) / MILLI


func detect_trap(slot_id: int, trap_id: String) -> Dictionary:
	if not _slots.has(slot_id) or not _traps.has(trap_id):
		return {"ok": false, "error": "invalid_detect_target"}
	var sd: Dictionary = _slots[slot_id]
	var tr: Dictionary = _traps[trap_id]
	var dist_mm := _dist_mm_2d(int(sd["pos_x_mm"]), int(sd["pos_z_mm"]), int(tr["pos_x_mm"]), int(tr["pos_z_mm"]))
	var eff_range_mm := compute_trap_detect_distance_mm(slot_id, trap_id)
	var detected := (dist_mm <= eff_range_mm) and (String(tr["state"]) == "armed")

	if detected:
		var det_slots: Array = tr["detected_by_slots"]
		var newly := false
		if not det_slots.has(slot_id):
			det_slots.append(slot_id)
			det_slots.sort()
			newly = true
		var slot_det: Array = sd["detected_traps"]
		if not slot_det.has(trap_id):
			slot_det.append(trap_id)
			slot_det.sort()
		if newly:
			var sts: Dictionary = sd["stats"]
			sts["traps_detected"] = int(sts["traps_detected"]) + 1
			_emit_audio_and_caption(
				slot_id,
				String(EVENT_AUDIO_CUES["trap_detected"]),
				"Spotted %s at %.1f m — disarm kit ready" % [String(tr["label"]), float(dist_mm) / 1000.0],
				"warning",
				int(tr["pos_x_mm"]),
				int(tr["pos_z_mm"]),
				1080
			)
	return {
		"ok": true,
		"detected": detected,
		"trap_id": trap_id,
		"trap_type": String(tr["trap_type"]),
		"dist_mm": dist_mm,
		"effective_range_mm": eff_range_mm,
		"glyph_id": "warning_triangle_trap" if detected else "",
	}


func attempt_trap_disarm_step(
	slot_id: int,
	trap_id: String,
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot_id) or not _traps.has(trap_id):
		return {"ok": false, "error": "invalid_trap_disarm_target"}
	var sd: Dictionary = _slots[slot_id]
	var tr: Dictionary = _traps[trap_id]
	if String(tr["state"]) != "armed":
		return {"ok": false, "error": "trap_not_armed", "state": String(tr["state"])}

	var sp: Dictionary = TRAP_SPECS[String(tr["trap_type"])]
	var pos_x := int(tr["pos_x_mm"])
	var pos_z := int(tr["pos_z_mm"])
	var steps_map: Dictionary = tr["steps_done_by_slot"]
	var cur_steps := int(steps_map.get(slot_id, 0))
	var req_steps := int(tr["steps_required"])

	sd["action_seq"] = int(sd["action_seq"]) + 1
	var force_misfire := bool(opts.get("force_misfire", false))
	var tool_bonus := int(opts.get("tool_bonus_milli", 160))
	var eff_skill := int(sd["trap_disarm_skill_milli"]) + tool_bonus
	var dc := int(sp["disarm_dc_milli"])

	# Deterministic check: if skill + bonus >= dc + 220 -> guaranteed steady hands unless forced;
	# otherwise roll deterministically via RealmRng.
	var succeeded := false
	if not force_misfire:
		if eff_skill >= dc + 220:
			succeeded = true
		else:
			var chance_milli := clampi(520 + (eff_skill - dc), 120, 960)
			var roll_milli := RealmRng.draw_int_range(
				sim_seed,
				RealmRng.hash_string(trap_id) ^ slot_id,
				STREAM_TRAP_MECH,
				current_tick,
				int(sd["action_seq"]),
				0,
				999
			)
			succeeded = roll_milli < chance_milli

	var sts: Dictionary = sd["stats"]
	if succeeded:
		cur_steps += 1
		steps_map[slot_id] = cur_steps
		if cur_steps >= req_steps:
			tr["state"] = "disarmed"
			tr["salvaged_by_slot"] = slot_id
			var salv_item := String(sp["salvage_item"])
			var sinv: Dictionary = sd["salvage_inventory"]
			sinv[salv_item] = int(sinv.get(salv_item, 0)) + 1
			sts["traps_disarmed"] = int(sts["traps_disarmed"]) + 1
			var slot_det: Array = sd["detected_traps"]
			slot_det.erase(trap_id)
			var d_ev := _emit_audio_and_caption(
				slot_id,
				String(EVENT_AUDIO_CUES["trap_disarmed"]),
				"Disarmed %s — salvaged %s" % [String(tr["label"]), String(sp["salvage_label"])],
				"triumph",
				pos_x,
				pos_z,
				1040
			)
			return {
				"ok": true,
				"outcome": "DISARMED_SALVAGED",
				"trap_id": trap_id,
				"trap_type": String(tr["trap_type"]),
				"steps_done": cur_steps,
				"steps_required": req_steps,
				"salvaged_item": salv_item,
				"salvaged_count": int(sinv[salv_item]),
				"audio_event": d_ev,
			}

		var step_ev := _emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["trap_disarm_step"]),
			"Disarming %s (%d/%d catches released)" % [String(tr["label"]), cur_steps, req_steps],
			"info",
			pos_x,
			pos_z,
			1000
		)
		return {
			"ok": true,
			"outcome": "DISARM_STEP",
			"trap_id": trap_id,
			"trap_type": String(tr["trap_type"]),
			"steps_done": cur_steps,
			"steps_required": req_steps,
			"audio_event": step_ev,
		}

	# Misfire triggered!
	return trigger_trap(slot_id, trap_id, "disarm_misfire")


func trigger_trap(slot_id: int, trap_id: String, reason: String = "tripped") -> Dictionary:
	if not _slots.has(slot_id) or not _traps.has(trap_id):
		return {"ok": false, "error": "invalid_trap_trigger"}
	var sd: Dictionary = _slots[slot_id]
	var tr: Dictionary = _traps[trap_id]
	var sp: Dictionary = TRAP_SPECS[String(tr["trap_type"])]
	var pos_x := int(tr["pos_x_mm"])
	var pos_z := int(tr["pos_z_mm"])

	tr["state"] = "triggered"
	tr["triggered_by_slot"] = slot_id
	var slot_det: Array = sd["detected_traps"]
	slot_det.erase(trap_id)

	var dmg := int(sp["damage_milli"])
	sd["hp_milli"] = maxi(0, int(sd["hp_milli"]) - dmg)
	var sts: Dictionary = sd["stats"]
	sts["traps_triggered"] = int(sts["traps_triggered"]) + 1

	var gore_lvl := String(sd["gore_level"])
	var gore_off := (gore_lvl == "off")
	var gore_sensitive := bool(sp["gore_sensitive"])
	var blood_particles := 0
	if gore_sensitive and not gore_off:
		blood_particles = 12 if gore_lvl == "full" else 4

	var cap_text := String(sp["gore_off_caption"]) if (gore_off or not gore_sensitive) else String(sp["gore_full_caption"])
	var haz := _record_matter_hazard(
		String(sp["matter_hazard"]),
		pos_x,
		pos_z,
		int(sp["hazard_radius_mm"]),
		int(sp["hazard_intensity_milli"]),
		slot_id,
		trap_id
	)
	var trig_ev := _emit_audio_and_caption(
		slot_id,
		String(sp["trigger_cue"]),
		cap_text,
		"critical",
		pos_x,
		pos_z,
		1000
	)
	var hurt_cue := String(EVENT_AUDIO_CUES["trap_hurt_safe"]) if gore_off else String(EVENT_AUDIO_CUES["trap_hurt_gore"])
	_emit_audio_and_caption(
		slot_id,
		hurt_cue,
		String(TRAP_HURT_LINES.get(String(tr["trap_type"]), "The trap catches %s.")) % caption_name(String(sd["display_name"])),
		"critical",
		pos_x,
		pos_z,
		980
	)
	var noise := _propagate_noise(
		slot_id,
		pos_x,
		pos_z,
		int(sp["trigger_sound_mm"]),
		int(sp["trigger_db"]),
		"trap_trigger:" + String(tr["trap_type"])
	)
	return {
		"ok": true,
		"outcome": "TRAP_TRIGGERED",
		"reason": reason,
		"trap_id": trap_id,
		"trap_type": String(tr["trap_type"]),
		"damage_milli": dmg,
		"matter_hazard": haz,
		"gore_level": gore_lvl,
		"has_crimson_blood": blood_particles > 0,
		"blood_particle_count": blood_particles,
		"caption_text": cap_text,
		"trigger_cue": String(sp["trigger_cue"]),
		"noise_db": int(sp["trigger_db"]),
		"noise_radius_mm": int(sp["trigger_sound_mm"]),
		"noise": noise,
		"audio_event": trig_ev,
	}


func _record_matter_hazard(
	hazard_kind: String,
	pos_x_mm: int,
	pos_z_mm: int,
	radius_mm: int,
	intensity_milli: int,
	source_slot: int,
	source_id: String
) -> Dictionary:
	event_seq += 1
	var rec := {
		"seq": event_seq,
		"tick": current_tick,
		"hazard_kind": hazard_kind,
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"radius_mm": radius_mm,
		"intensity_milli": intensity_milli,
		"source_slot": source_slot,
		"source_id": source_id,
	}
	_hazard_log.append(rec)
	if _hazard_log.size() > MAX_HAZARD_LOG:
		_hazard_log.pop_front()
	return rec


# ==============================================================================
# 3. Surface Floor Acoustics (7 Surfaces x 3 Stances) & Sound Propagation
# ==============================================================================

func compute_footstep_acoustics(surface: String, stance: String, stealth_skill_milli: int = 500) -> Dictionary:
	var surf_key := surface if SURFACE_ACOUSTICS.has(surface) else "cobblestone"
	var st_key := stance if STANCE_SPECS.has(stance) else "walk"
	var sspec: Dictionary = SURFACE_ACOUSTICS[surf_key]
	var stspec: Dictionary = STANCE_SPECS[st_key]

	var skill_mult := MILLI - (clampi(stealth_skill_milli, 0, MILLI) * 200) / MILLI
	var base_rad := int(sspec["base_radius_mm"])
	var radius_mm := ((base_rad * int(stspec["radius_mult_milli"])) / MILLI * skill_mult) / MILLI
	radius_mm = maxi(350, radius_mm)
	var db := clampi(int(sspec["base_db"]) + int(stspec["db_delta"]) - (clampi(stealth_skill_milli, 0, MILLI) * 4) / MILLI, 8, 100)

	var cue_list: Array = sspec["cues"]
	var cue_id := String(sspec["sprint_cue"]) if st_key == "sprint" else String(cue_list[0])
	return {
		"surface": surf_key,
		"stance": st_key,
		"radius_mm": radius_mm,
		"db": db,
		"cue_id": cue_id,
		"caption": String(sspec["caption"]),
	}


func step_actor_footstep(slot_id: int, surface: String = "", stance: String = "") -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unknown_slot"}
	var sd: Dictionary = _slots[slot_id]
	if surface != "" and SURFACE_ACOUSTICS.has(surface):
		sd["surface"] = surface
	if stance != "" and STANCE_SPECS.has(stance):
		sd["stance"] = stance
	var surf_key := String(sd["surface"])
	var st_key := String(sd["stance"])
	var ac := compute_footstep_acoustics(surf_key, st_key, int(sd["stealth_skill_milli"]))

	var sspec: Dictionary = SURFACE_ACOUSTICS[surf_key]
	var cue_list: Array = sspec["cues"]
	var sts: Dictionary = sd["stats"]
	var step_n := int(sts["footsteps_taken"]) + 1
	sts["footsteps_taken"] = step_n
	var cue_id := String(sspec["sprint_cue"]) if st_key == "sprint" else String(cue_list[step_n % cue_list.size()])

	var pos_x := int(sd["pos_x_mm"])
	var pos_z := int(sd["pos_z_mm"])
	var sev := "warning" if int(ac["db"]) >= 58 else "info"
	var a_ev := _emit_audio_and_caption(
		slot_id,
		cue_id,
		"%s (%s · %d dB)" % [String(ac["caption"]), String((STANCE_SPECS[st_key] as Dictionary)["label"]), int(ac["db"])],
		sev,
		pos_x,
		pos_z,
		980 + ((step_n * 29) % 70)
	)
	var noise := _propagate_noise(slot_id, pos_x, pos_z, int(ac["radius_mm"]), int(ac["db"]), "footstep:%s:%s" % [surf_key, st_key])
	return {
		"ok": true,
		"slot_id": slot_id,
		"surface": surf_key,
		"stance": st_key,
		"radius_mm": int(ac["radius_mm"]),
		"db": int(ac["db"]),
		"cue_id": cue_id,
		"noise": noise,
		"audio_event": a_ev,
	}


# ==============================================================================
# 4. Watch-Patrol Guards, Vision Cones, Acoustic Hearing & Witness Recording
# ==============================================================================

func add_guard(
	guard_id: int,
	guard_name: String,
	pos_x_mm: int,
	pos_z_mm: int,
	facing_x_milli: int = 0,
	facing_z_milli: int = 1000,
	fov_deg: int = 90,
	sight_range_mm: int = 14000,
	hearing_range_mm: int = 12000
) -> Dictionary:
	if guard_id < 0:
		return {"ok": false, "error": "invalid_guard_id"}
	var fdir := _norm_dir_milli(facing_x_milli, facing_z_milli)
	var alerts: Dictionary = {}
	for sid: int in active_slots():
		alerts[sid] = _default_guard_alert_row()
	_guards[guard_id] = {
		"guard_id": guard_id,
		"name": guard_name if guard_name != "" else ("Watchman_%d" % guard_id),
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"facing_x_milli": fdir[0],
		"facing_z_milli": fdir[1],
		"fov_deg": clampi(fov_deg, 20, 180),
		"sight_range_mm": clampi(sight_range_mm, 2000, 36000),
		"hearing_range_mm": clampi(hearing_range_mm, 2000, 36000),
		"move_step_mm": 650,
		"alert_by_slot": alerts,
	}
	return {"ok": true, "guard_id": guard_id}


func guard_ids() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _guards.keys():
		out.append(int(k))
	out.sort()
	return out


func get_guard_state(guard_id: int) -> Dictionary:
	if not _guards.has(guard_id):
		return {}
	return (_guards[guard_id] as Dictionary).duplicate(true)


func get_guard_alert(guard_id: int, slot_id: int) -> Dictionary:
	if not _guards.has(guard_id):
		return _default_guard_alert_row()
	var tbl: Dictionary = (_guards[guard_id] as Dictionary)["alert_by_slot"]
	if not tbl.has(slot_id):
		return _default_guard_alert_row()
	return (tbl[slot_id] as Dictionary).duplicate(true)


func _default_guard_alert_row() -> Dictionary:
	return {
		"state": "unaware",
		"awareness_milli": 0,
		"last_known_x_mm": 0,
		"last_known_z_mm": 0,
		"in_cone": false,
		"has_los": false,
		"visible": false,
		"last_reason": "none",
		"ticks_since_stim": 99,
		"heard_spike_ticks": 0,
		"witness_recorded": false,
	}


func evaluate_guard_sight(guard_id: int, slot_id: int) -> Dictionary:
	if not _guards.has(guard_id) or not _slots.has(slot_id):
		return {"visible": false, "in_cone": false, "has_los": false, "dist_mm": 999999, "eff_sight_mm": 0, "exposure_milli": 0}
	var g: Dictionary = _guards[guard_id]
	var sd: Dictionary = _slots[slot_id]
	var lum := compute_slot_luminance(slot_id)
	var exposure := int(lum["exposure_milli"])

	var gx := int(g["pos_x_mm"])
	var gz := int(g["pos_z_mm"])
	var sx := int(sd["pos_x_mm"])
	var sz := int(sd["pos_z_mm"])
	var dx := sx - gx
	var dz := sz - gz
	var dist_mm := _isqrt(dx * dx + dz * dz)

	var in_cone := false
	if dist_mm <= 200:
		in_cone = true
	else:
		var dot_milli := (dx * int(g["facing_x_milli"]) + dz * int(g["facing_z_milli"])) / maxi(1, dist_mm)
		var cos_half := _cos_deg_milli(int(g["fov_deg"]) / 2)
		in_cone = (dot_milli >= cos_half)

	var eff_sight_mm := (int(g["sight_range_mm"]) * (140 + (exposure * 960) / MILLI)) / MILLI
	var clear_los := has_clear_los_mm(gx, gz, sx, sz)
	var visible := in_cone and clear_los and (dist_mm <= eff_sight_mm)
	return {
		"visible": visible,
		"in_cone": in_cone,
		"has_los": clear_los,
		"dist_mm": dist_mm,
		"eff_sight_mm": eff_sight_mm,
		"exposure_milli": exposure,
		"luminance_milli": int(lum["luminance_milli"]),
	}


func _propagate_noise(
	slot_id: int,
	origin_x_mm: int,
	origin_z_mm: int,
	radius_mm: int,
	db: int,
	kind: String
) -> Dictionary:
	event_seq += 1
	var sd: Dictionary = _slots[slot_id]
	sd["last_noise_db"] = db
	sd["last_noise_radius_mm"] = radius_mm
	sd["last_noise_tick"] = current_tick

	var heard_by: Array[int] = []
	for gid: int in guard_ids():
		var g: Dictionary = _guards[gid]
		var gx := int(g["pos_x_mm"])
		var gz := int(g["pos_z_mm"])
		var dist_mm := _dist_mm_2d(gx, gz, origin_x_mm, origin_z_mm)
		var eff_radius := (radius_mm * int(g["hearing_range_mm"])) / 12000
		if dist_mm > eff_radius:
			continue
		var falloff := ((eff_radius - dist_mm) * MILLI) / maxi(1, eff_radius)
		var pillar_atten := 720 if not has_clear_los_mm(origin_x_mm, origin_z_mm, gx, gz) else MILLI
		var perceived_db := ((db * falloff) / MILLI * pillar_atten) / MILLI
		if perceived_db < 14:
			continue

		var tbl: Dictionary = g["alert_by_slot"]
		if not tbl.has(slot_id):
			tbl[slot_id] = _default_guard_alert_row()
		var row: Dictionary = tbl[slot_id]
		var prev_state := String(row["state"])
		var gain := clampi(perceived_db * 7, 110, 620)
		row["awareness_milli"] = clampi(int(row["awareness_milli"]) + gain, 0, MILLI)
		row["last_known_x_mm"] = origin_x_mm
		row["last_known_z_mm"] = origin_z_mm
		row["ticks_since_stim"] = 0
		row["heard_spike_ticks"] = 18
		row["last_reason"] = "sound:" + kind

		# Guard turns immediately toward the heard noise
		var ndir := _norm_dir_milli(origin_x_mm - gx, origin_z_mm - gz)
		g["facing_x_milli"] = ndir[0]
		g["facing_z_milli"] = ndir[1]

		var aw := int(row["awareness_milli"])
		if prev_state != "alarmed":
			if aw >= 550 or db >= 82:
				row["state"] = "searching"
				row["awareness_milli"] = maxi(aw, 580)
			elif aw >= 250 or db >= 62:
				row["state"] = "suspicious"
				row["awareness_milli"] = maxi(aw, 280)

		if String(row["state"]) != prev_state:
			_on_guard_state_transition(gid, slot_id, prev_state, String(row["state"]), origin_x_mm, origin_z_mm, "sound:" + kind)
		heard_by.append(gid)

	var nrec := {
		"seq": event_seq,
		"tick": current_tick,
		"slot_id": slot_id,
		"pos_x_mm": origin_x_mm,
		"pos_z_mm": origin_z_mm,
		"radius_mm": radius_mm,
		"db": db,
		"kind": kind,
		"heard_by": heard_by,
	}
	_noise_log.append(nrec)
	if _noise_log.size() > MAX_NOISE_LOG:
		_noise_log.pop_front()
	return nrec


func _on_guard_state_transition(
	guard_id: int,
	slot_id: int,
	from_state: String,
	to_state: String,
	pos_x_mm: int,
	pos_z_mm: int,
	reason: String
) -> void:
	var g: Dictionary = _guards[guard_id]
	var gname := String(g["name"])
	if to_state == "suspicious":
		_emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["guard_suspicious"]),
			"Pauses, peering into the shadows ('Who goes there?')",
			"warning",
			pos_x_mm,
			pos_z_mm,
			1000,
			gname
		)
	elif to_state == "searching":
		_emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["guard_searching"]),
			"Hefts his halberd and sweeps the gallery!",
			"warning",
			pos_x_mm,
			pos_z_mm,
			980,
			gname
		)
	elif to_state == "alarmed":
		_emit_audio_and_caption(
			slot_id,
			String(EVENT_AUDIO_CUES["guard_alarmed"]),
			"Sounds the vault alarm — burglar spotted in torchlight!",
			"critical",
			pos_x_mm,
			pos_z_mm,
			1040,
			gname
		)
		var tbl: Dictionary = g["alert_by_slot"]
		var row: Dictionary = tbl[slot_id]
		if not bool(row["witness_recorded"]):
			row["witness_recorded"] = true
			_record_sightline_witness(guard_id, slot_id, pos_x_mm, pos_z_mm, reason)


func _record_sightline_witness(
	guard_id: int,
	slot_id: int,
	pos_x_mm: int,
	pos_z_mm: int,
	reason: String
) -> Dictionary:
	event_seq += 1
	var g: Dictionary = _guards[guard_id]
	var sd: Dictionary = _slots[slot_id]
	var sts: Dictionary = sd["stats"]
	sts["witness_incidents"] = int(sts["witness_incidents"]) + 1
	var wrec := {
		"crime_id": event_seq,
		"tick": current_tick,
		"deed_kind": "Burglary",
		"offender_slot": slot_id,
		"offender_person_id": int(sd["person_id"]),
		"witness_guard_id": guard_id,
		"witness_name": String(g["name"]),
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"confidence_milli": 960,
		"hops": 0,
		"reason": reason,
	}
	_witness_log.append(wrec)
	if _witness_log.size() > MAX_WITNESS_LOG:
		_witness_log.pop_front()
	_emit_audio_and_caption(
		slot_id,
		String(EVENT_AUDIO_CUES["witness_logged"]),
		"Watch ledger: %s witnessed burglary by %s" % [String(g["name"]), String(sd["display_name"])],
		"critical",
		pos_x_mm,
		pos_z_mm,
		1000
	)
	return wrec


func step_tick() -> Dictionary:
	current_tick += 1
	var transitions: Array[Dictionary] = []
	var slots := active_slots()
	var gids := guard_ids()

	for gid: int in gids:
		var g: Dictionary = _guards[gid]
		var tbl: Dictionary = g["alert_by_slot"]
		for sid: int in slots:
			if not tbl.has(sid):
				tbl[sid] = _default_guard_alert_row()
			var row: Dictionary = tbl[sid]
			var prev_state := String(row["state"])
			var sight := evaluate_guard_sight(gid, sid)
			row["in_cone"] = bool(sight["in_cone"])
			row["has_los"] = bool(sight["has_los"])
			row["visible"] = bool(sight["visible"])
			if int(row["heard_spike_ticks"]) > 0:
				row["heard_spike_ticks"] = int(row["heard_spike_ticks"]) - 1

			if bool(sight["visible"]):
				var eff_s := maxi(500, int(sight["eff_sight_mm"]))
				var prox := clampi(((eff_s - int(sight["dist_mm"])) * MILLI) / eff_s, 80, MILLI)
				var exp_m := int(sight["exposure_milli"])
				# Smooth ramp so a few ticks transition cleanly: unaware -> suspicious -> searching -> alarmed
				var gain := clampi(((130 + (prox * 180) / MILLI) * (360 + (exp_m * 740) / MILLI)) / MILLI, 75, 290)
				row["awareness_milli"] = clampi(int(row["awareness_milli"]) + gain, 0, MILLI)
				var sd: Dictionary = _slots[sid]
				row["last_known_x_mm"] = int(sd["pos_x_mm"])
				row["last_known_z_mm"] = int(sd["pos_z_mm"])
				row["ticks_since_stim"] = 0
				row["last_reason"] = "sight"

				var aw := int(row["awareness_milli"])
				if aw >= 900:
					row["state"] = "alarmed"
				elif aw >= 550 and prev_state != "alarmed":
					row["state"] = "searching"
				elif aw >= 250 and prev_state == "unaware":
					row["state"] = "suspicious"
			else:
				row["ticks_since_stim"] = int(row["ticks_since_stim"]) + 1
				if int(row["ticks_since_stim"]) >= 4:
					var decay := 35 if String(row["state"]) == "alarmed" else 65
					row["awareness_milli"] = maxi(0, int(row["awareness_milli"]) - decay)
					var aw := int(row["awareness_milli"])
					if aw < 250:
						row["state"] = "unaware"
						if aw <= 40:
							row["awareness_milli"] = 0
					elif aw < 550:
						row["state"] = "suspicious"
					elif aw < 900:
						row["state"] = "searching"

			if String(row["state"]) != prev_state:
				var sd_now: Dictionary = _slots[sid]
				_on_guard_state_transition(
					gid,
					sid,
					prev_state,
					String(row["state"]),
					int(sd_now["pos_x_mm"]),
					int(sd_now["pos_z_mm"]),
					String(row["last_reason"])
				)
				transitions.append({
					"tick": current_tick,
					"guard_id": gid,
					"slot_id": sid,
					"from": prev_state,
					"to": String(row["state"]),
					"awareness_milli": int(row["awareness_milli"]),
				})

	# Refresh each slot's G-33 stealth indicator glyph
	for sid: int in slots:
		get_slot_stealth_indicator(sid)

	return {"tick": current_tick, "transitions": transitions}


func step_ticks(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for _i in maxi(0, count):
		var r := step_tick()
		for tr: Dictionary in (r["transitions"] as Array):
			out.append(tr)
	return out


# ==============================================================================
# 5. G-33 Colour-Blind-Safe Stealth Indicators
# ==============================================================================

func get_slot_stealth_indicator(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {}
	var sd: Dictionary = _slots[slot_id]
	var lum := compute_slot_luminance(slot_id)
	var max_aw := 0
	var worst_state := "unaware"
	var heard_recent := false
	for gid: int in guard_ids():
		var row := get_guard_alert(gid, slot_id)
		var aw := int(row["awareness_milli"])
		if aw > max_aw:
			max_aw = aw
			worst_state = String(row["state"])
		if int(row["heard_spike_ticks"]) > 0:
			heard_recent = true

	var trap_warn := not (sd["detected_traps"] as Array).is_empty()
	var glyph_id := "closed_crescent_hidden"
	if worst_state == "alarmed" or worst_state == "searching":
		glyph_id = "open_eye_spotted"
	elif heard_recent and int(sd["last_noise_db"]) >= 60:
		glyph_id = "concentric_ear_heard"
	elif worst_state == "suspicious" or int(lum["luminance_milli"]) >= 500:
		glyph_id = "half_diamond_caution"
	elif trap_warn:
		glyph_id = "warning_triangle_trap"
	else:
		glyph_id = "closed_crescent_hidden"

	sd["last_glyph"] = glyph_id
	var gspec: Dictionary = STEALTH_GLYPH_SPECS[glyph_id]
	return {
		"slot_id": slot_id,
		"glyph_id": glyph_id,
		"symbol": String(gspec["symbol"]),
		"label": String(gspec["label"]),
		"accent_hex": String(gspec["accent_hex"]),
		"cb_hex": String(gspec["cb_hex"]),
		"guard_state": worst_state,
		"awareness_milli": max_aw,
		"luminance_milli": int(lum["luminance_milli"]),
		"exposure_milli": int(lum["exposure_milli"]),
		"in_shadow": bool(lum["in_shadow"]),
		"noise_db": int(sd["last_noise_db"]),
		"trap_warning": trap_warn,
		"detected_trap_count": (sd["detected_traps"] as Array).size(),
	}


static func get_glyph_descriptor(glyph_id: String) -> Dictionary:
	if not STEALTH_GLYPH_SPECS.has(glyph_id):
		return {}
	return (STEALTH_GLYPH_SPECS[glyph_id] as Dictionary).duplicate(true)


# ==============================================================================
# 6. Audio Cue & Per-Slot Isolated CaptionStrip Dispatch
# ==============================================================================

func _emit_audio_and_caption(
	slot_id: int,
	cue_id: String,
	caption_text: String,
	severity: String,
	pos_x_mm: int,
	pos_z_mm: int,
	pitch_milli: int = 1000,
	speaker: String = ""
) -> Dictionary:
	event_seq += 1
	var verified := has_catalog_cue(cue_id, true)
	var sd: Dictionary = _slots.get(slot_id, {})
	var captions_on := bool(sd.get("bark_captions_enabled", true))
	var show_names := bool(sd.get("caption_speaker_names", true))

	var audio_rec := {
		"seq": event_seq,
		"tick": current_tick,
		"slot_id": slot_id,
		"cue_id": cue_id,
		"verified_in_catalog": verified,
		"pos_x_mm": pos_x_mm,
		"pos_z_mm": pos_z_mm,
		"pitch_milli": pitch_milli,
		"severity": severity,
		"played_live": false,
	}
	var cap_rec := {
		"seq": event_seq,
		"tick": current_tick,
		"slot_id": slot_id,
		"cue_id": cue_id,
		"speaker": speaker if show_names else "",
		"caption_text": caption_text,
		"severity": severity,
		"emitted": captions_on,
	}

	if is_instance_valid(_sound_bank):
		var pos_m := Vector3(float(pos_x_mm) / 1000.0, 0.9, float(pos_z_mm) / 1000.0)
		var pitch_f := clampf(float(pitch_milli) / 1000.0, 0.5, 2.0)
		var receipt := _sound_bank.play_3d(
			StringName(cue_id),
			pos_m,
			SoundBank.BUS_SFX,
			sim_seed,
			slot_id,
			pitch_f,
			0.0,
			24.0,
			caption_text if captions_on else ""
		)
		audio_rec["played_live"] = bool(receipt.get("ok", false))

	if captions_on and _caption_strips.has(slot_id):
		var strip: CaptionStrip = _caption_strips[slot_id]
		if is_instance_valid(strip):
			strip.push_caption(
				StringName(cue_id),
				caption_text,
				SoundBank.BUS_SFX,
				speaker if show_names else "",
				false
			)

	_audio_log.append(audio_rec)
	if _audio_log.size() > MAX_AUDIO_LOG:
		_audio_log.pop_front()
	_caption_log.append(cap_rec)
	if _caption_log.size() > MAX_CAPTION_LOG:
		_caption_log.pop_front()

	return {"audio": audio_rec, "caption": cap_rec}


func get_audio_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _audio_log:
		if slot_filter < 0 or int(rec["slot_id"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


func get_caption_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _caption_log:
		if slot_filter < 0 or int(rec["slot_id"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


func get_noise_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _noise_log:
		if slot_filter < 0 or int(rec["slot_id"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


func get_hazard_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _hazard_log:
		if slot_filter < 0 or int(rec["source_slot"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


func get_witness_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _witness_log:
		if slot_filter < 0 or int(rec["offender_slot"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


# ==============================================================================
# 7. Lossless `$i64` Plain-Dict Persistence & Canonical SHA-256 Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd := (_slots[sid] as Dictionary).duplicate(true)
		sd["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sd

	var locks_out: Dictionary = {}
	var lkeys: Array = _locks.keys()
	lkeys.sort()
	for lk: Variant in lkeys:
		locks_out[String(lk)] = (_locks[lk] as Dictionary).duplicate(true)

	var traps_out: Dictionary = {}
	var tkeys: Array = _traps.keys()
	tkeys.sort()
	for tk: Variant in tkeys:
		var td := (_traps[tk] as Dictionary).duplicate(true)
		var smap_out: Dictionary = {}
		var smap: Dictionary = td["steps_done_by_slot"]
		var sks: Array = smap.keys()
		sks.sort()
		for sk: Variant in sks:
			smap_out[str(int(sk))] = int(smap[sk])
		td["steps_done_by_slot"] = smap_out
		traps_out[String(tk)] = td

	var guards_out: Dictionary = {}
	for gid: int in guard_ids():
		var gd := (_guards[gid] as Dictionary).duplicate(true)
		var amap_out: Dictionary = {}
		var amap: Dictionary = gd["alert_by_slot"]
		var aks: Array = amap.keys()
		aks.sort()
		for ak: Variant in aks:
			amap_out[str(int(ak))] = (amap[ak] as Dictionary).duplicate(true)
		gd["alert_by_slot"] = amap_out
		guards_out[str(gid)] = gd

	var lights_out: Dictionary = {}
	var likeys: Array = _lights.keys()
	likeys.sort()
	for lik: Variant in likeys:
		lights_out[String(lik)] = (_lights[lik] as Dictionary).duplicate(true)

	var sz_out: Dictionary = {}
	var szkeys: Array = _shadow_zones.keys()
	szkeys.sort()
	for szk: Variant in szkeys:
		sz_out[String(szk)] = (_shadow_zones[szk] as Dictionary).duplicate(true)

	var occ_out: Dictionary = {}
	var okeys: Array = _occluders.keys()
	okeys.sort()
	for ok_k: Variant in okeys:
		occ_out[String(ok_k)] = (_occluders[ok_k] as Dictionary).duplicate(true)

	var raw := {
		"format": SCHEMA_FORMAT,
		"sim_seed": sim_seed,
		"current_tick": current_tick,
		"event_seq": event_seq,
		"ambient_luminance_milli": ambient_luminance_milli,
		"catalog_count": _catalog_count,
		"slots": slots_out,
		"locks": locks_out,
		"traps": traps_out,
		"guards": guards_out,
		"lights": lights_out,
		"shadow_zones": sz_out,
		"occluders": occ_out,
		"audio_log": _audio_log.duplicate(true),
		"caption_log": _caption_log.duplicate(true),
		"noise_log": _noise_log.duplicate(true),
		"hazard_log": _hazard_log.duplicate(true),
		"witness_log": _witness_log.duplicate(true),
	}
	if not is_equal_approx(knob_lock_rate, 1.0):
		raw["knob_lock_rate"] = knob_lock_rate
	return RealmRng.encode_json_safe(raw, true) as Dictionary


func import_state_dict(d: Dictionary) -> void:
	import_state_dict_checked(d)


func import_state_dict_checked(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	var dec := RealmRng.decode_json_safe_checked(d)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "decode_failed:" + String(dec.get("error", ""))}
	var root_d: Dictionary = dec["value"]
	if String(root_d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	sim_seed = int(root_d.get("sim_seed", 8606860686068606))
	current_tick = int(root_d.get("current_tick", 0))
	event_seq = int(root_d.get("event_seq", 0))
	ambient_luminance_milli = int(root_d.get("ambient_luminance_milli", 90))
	var lr_v: Variant = root_d.get("knob_lock_rate", 1.0)
	if (lr_v is float or lr_v is int) and not (lr_v is bool) and is_finite(float(lr_v)):
		knob_lock_rate = clampf(float(lr_v), 0.0, 3.0)
	else:
		knob_lock_rate = 1.0

	# Restore slots
	var new_slots: Dictionary = {}
	var slots_d: Variant = root_d.get("slots", {})
	if slots_d is Dictionary:
		for ks: Variant in (slots_d as Dictionary).keys():
			var kstr := String(ks).strip_edges()
			if not kstr.is_valid_int():
				return {"ok": false, "error": "invalid_slot_key"}
			var sid := kstr.to_int()
			var sv: Variant = (slots_d as Dictionary)[ks]
			if not (sv is Dictionary):
				return {"ok": false, "error": "slot_not_dict"}
			var sd := (sv as Dictionary).duplicate(true)
			var hex_check := RealmRng.from_hex64(sd.get("slot_id_i64", ""))
			if not bool(hex_check["ok"]) or int(hex_check["value"]) != sid:
				return {"ok": false, "error": "slot_id_hex_mismatch"}
			sd.erase("slot_id_i64")
			sd["slot_id"] = sid
			new_slots[sid] = sd

	# Restore locks
	var new_locks: Dictionary = {}
	var locks_d: Variant = root_d.get("locks", {})
	if locks_d is Dictionary:
		for lk: Variant in (locks_d as Dictionary).keys():
			if (locks_d as Dictionary)[lk] is Dictionary:
				new_locks[String(lk)] = ((locks_d as Dictionary)[lk] as Dictionary).duplicate(true)

	# Restore traps (converting steps_done_by_slot keys back to int)
	var new_traps: Dictionary = {}
	var traps_d: Variant = root_d.get("traps", {})
	if traps_d is Dictionary:
		for tk: Variant in (traps_d as Dictionary).keys():
			if not ((traps_d as Dictionary)[tk] is Dictionary):
				continue
			var td := ((traps_d as Dictionary)[tk] as Dictionary).duplicate(true)
			var smap_in: Variant = td.get("steps_done_by_slot", {})
			var smap_clean: Dictionary = {}
			if smap_in is Dictionary:
				for sk: Variant in (smap_in as Dictionary).keys():
					if String(sk).is_valid_int():
						smap_clean[String(sk).to_int()] = int((smap_in as Dictionary)[sk])
			td["steps_done_by_slot"] = smap_clean
			new_traps[String(tk)] = td

	# Restore guards (converting alert_by_slot keys back to int)
	var new_guards: Dictionary = {}
	var guards_d: Variant = root_d.get("guards", {})
	if guards_d is Dictionary:
		for gk: Variant in (guards_d as Dictionary).keys():
			if not String(gk).is_valid_int() or not ((guards_d as Dictionary)[gk] is Dictionary):
				continue
			var gid := String(gk).to_int()
			var gd := ((guards_d as Dictionary)[gk] as Dictionary).duplicate(true)
			var amap_in: Variant = gd.get("alert_by_slot", {})
			var amap_clean: Dictionary = {}
			if amap_in is Dictionary:
				for ak: Variant in (amap_in as Dictionary).keys():
					if String(ak).is_valid_int() and ((amap_in as Dictionary)[ak] is Dictionary):
						amap_clean[String(ak).to_int()] = ((amap_in as Dictionary)[ak] as Dictionary).duplicate(true)
			gd["alert_by_slot"] = amap_clean
			new_guards[gid] = gd

	_slots = new_slots
	_locks = new_locks
	_traps = new_traps
	_guards = new_guards
	_lights = (root_d.get("lights", {}) as Dictionary).duplicate(true)
	_shadow_zones = (root_d.get("shadow_zones", {}) as Dictionary).duplicate(true)
	_occluders = (root_d.get("occluders", {}) as Dictionary).duplicate(true)

	_audio_log.clear()
	for a_v: Variant in (root_d.get("audio_log", []) as Array):
		if a_v is Dictionary:
			_audio_log.append((a_v as Dictionary).duplicate(true))
	_caption_log.clear()
	for c_v: Variant in (root_d.get("caption_log", []) as Array):
		if c_v is Dictionary:
			_caption_log.append((c_v as Dictionary).duplicate(true))
	_noise_log.clear()
	for n_v: Variant in (root_d.get("noise_log", []) as Array):
		if n_v is Dictionary:
			_noise_log.append((n_v as Dictionary).duplicate(true))
	_hazard_log.clear()
	for h_v: Variant in (root_d.get("hazard_log", []) as Array):
		if h_v is Dictionary:
			_hazard_log.append((h_v as Dictionary).duplicate(true))
	_witness_log.clear()
	for w_v: Variant in (root_d.get("witness_log", []) as Array):
		if w_v is Dictionary:
			_witness_log.append((w_v as Dictionary).duplicate(true))

	return {"ok": true, "slots": _slots.size(), "locks": _locks.size(), "traps": _traps.size(), "guards": _guards.size()}


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())
