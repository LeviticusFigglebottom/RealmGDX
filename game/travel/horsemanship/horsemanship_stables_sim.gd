class_name HorsemanshipStablesSim
extends RefCounted
## Deterministic Equestrian Horsemanship, Barded Warhorses, Farrier Hot-Shoeing Forge &
## Courier Post-Stables Simulator for REALM: Living World (`RealmGDX`).
##
## Guarantees:
##   - Pure `$i64` fixed-point milli-unit integer math (`MILLI = 1000`): speeds in `milli-m/s`,
##     mass & cargo loads in `milli-kg`, kinetic impact energy in `milli-J`, bond/lather/stamina/
##     shoe durability/armour deflection in milli-units (`0..1000+`).
##   - Driven exclusively by `RealmRng` (SplitMix64 counter-based RNG) — ZERO `randf()`,
##     ZERO `randi()`, ZERO `RandomNumberGenerator`.
##   - Strictly `slot_id: int`-keyed (`PlayerSlots` / `MULTIPLAYER_READY.md`) supporting multiple
##     simultaneous players' stables, mounts, saddlebags, vouchers & CaptionStrips with zero bleed.
##   - 5 authentic medieval horse breeds, 5 gaits across 4 road surfaces, lather/wind-breaking &
##     walk cool-down, couched lance kinetic impact & barding deflection, 5-tier bond & spook FSM,
##     farrier hot-shoeing (iron / tempered steel / winter calkins), barding armour vs speed,
##     saddlebag encumbrance & courier mount-swap vouchers.
##   - G-33 colour-blind-safe gait & temperament shape glyphs (`circle_walk`, `chevron_trot`,
##     `double_chevron_canter`, `triple_bolt_gallop`, `spear_charge`, `diamond_steady`,
##     `triangle_spooked`) + 100% `res://audio/sounds.json` verified cues.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` and
##     canonical SHA-256 `state_digest()` (ZERO `var_to_bytes`, ZERO `store_var`, ZERO disk writes).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SCHEMA_FORMAT := "realm_horsemanship_stables_sim/1"
const SCHEMA_VERSION := 1
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"

const MILLI := 1000
const MAX_SLOT_ID := 254
const MAX_AUDIO_LOG := 256
const MAX_CAPTION_LOG := 192
const RIDER_MASS_MILLI_KG := 85000  # 85.0 kg armoured rider

## Strictly positive 64-bit domain tags (> 2^53 - 1) exercising lossless `$i64` hex serialization.
const STABLE_ID_TAG := 0x6500000000000000
const MOUNT_ID_TAG := 0x6600000000000000
const VOUCHER_ID_TAG := 0x6700000000000000

const BREED_ORDER: Array[String] = [
	"destrier_warhorse",
	"courser_swift",
	"rouncey_allround",
	"palfrey_ambler",
	"draft_sumpter",
]

const GAIT_ORDER: Array[String] = [
	"walk",
	"trot",
	"canter",
	"gallop",
	"couched_lance_charge",
]

const SURFACE_ORDER: Array[String] = [
	"dirt_track",
	"cobblestone",
	"wet_mud",
	"alpine_snow",
]

const BOND_TIERS: Array[String] = [
	"skittish",
	"broken",
	"steadied",
	"battle_trained",
	"bonded_steed",
]

const SPOOK_HAZARDS: Array[String] = [
	"wolf_howl",
	"battle_horn",
	"lightning_strike",
	"fire_smoke",
]

const SHOE_TYPES: Array[String] = [
	"unshod",
	"iron_shoes",
	"tempered_steel_shoes",
	"winter_calkin_shoes",
]

const BARDING_TIERS: Array[String] = [
	"none",
	"quilted_caparison",
	"mail_barding",
	"fluted_plate_barding",
]

const RATION_TYPES: Array[String] = [
	"oat_bag",
	"sweet_apples",
	"warm_bran_mash",
]

## 5 Authentic Medieval Horse Breeds (fixed-point `$i64` milli-units).
const BREED_SPECS := {
	"destrier_warhorse": {
		"label": "Destrier Warhorse",
		"role": "Heavy Shock Cavalry & Jousting",
		"coat": "Dapple Iron-Grey",
		"mass_milli_kg": 680000,            # 680.0 kg muscular destrier
		"top_gallop_milli_mps": 11600,      # 11.6 m/s (slower top gallop, huge charge impulse)
		"stamina_max_milli": 1100,
		"stamina_drain_mult_milli": 1020,
		"lather_rate_mult_milli": 980,
		"rider_fatigue_mult_milli": 980,
		"hoof_wear_mult_milli": 950,
		"cargo_cap_milli_kg": 135000,       # 135.0 kg saddlebag + tack capacity
		"charge_shock_mult_milli": 1380,    # 1.38x couched lance shock power
		"spook_resist_milli": 260,          # High battlefield nerve
		"fire_spook_penalty_milli": 40,
		"max_barding_tier": "fluted_plate_barding",
		"barding_agility_bonus_milli": 70,  # Trained to move under full plate barding
		"starting_bond_milli": 440,
	},
	"courser_swift": {
		"label": "Swift Courser",
		"role": "Courier Relay & Pursuit Galloper",
		"coat": "Blood Bay",
		"mass_milli_kg": 470000,            # 470.0 kg lean athletic frame
		"top_gallop_milli_mps": 15400,      # 15.4 m/s fastest breed
		"stamina_max_milli": 1040,
		"stamina_drain_mult_milli": 1060,
		"lather_rate_mult_milli": 1140,     # Hot-blooded: heats up faster at full gallop
		"rider_fatigue_mult_milli": 1040,
		"hoof_wear_mult_milli": 1050,
		"cargo_cap_milli_kg": 85000,        # 85.0 kg light courier pack
		"charge_shock_mult_milli": 940,
		"spook_resist_milli": -80,          # High-strung spirit
		"fire_spook_penalty_milli": 240,    # Nervous near MatterSim fire & smoke!
		"max_barding_tier": "mail_barding",
		"barding_agility_bonus_milli": 0,
		"starting_bond_milli": 320,
	},
	"rouncey_allround": {
		"label": "Rouncey Man-at-Arms",
		"role": "All-Round Squire & Campaign Mount",
		"coat": "Chestnut Roan",
		"mass_milli_kg": 540000,            # 540.0 kg compact sturdy build
		"top_gallop_milli_mps": 13200,      # 13.2 m/s balanced speed
		"stamina_max_milli": 1120,
		"stamina_drain_mult_milli": 940,
		"lather_rate_mult_milli": 920,
		"rider_fatigue_mult_milli": 920,
		"hoof_wear_mult_milli": 740,        # Tough resilient horn & hooves (26% slower shoe wear!)
		"cargo_cap_milli_kg": 115000,       # 115.0 kg campaign pack
		"charge_shock_mult_milli": 1080,
		"spook_resist_milli": 110,
		"fire_spook_penalty_milli": 90,
		"max_barding_tier": "fluted_plate_barding",
		"barding_agility_bonus_milli": 20,
		"starting_bond_milli": 380,
	},
	"palfrey_ambler": {
		"label": "Palfrey Ambler",
		"role": "Long-Distance Road & Noble Ambler",
		"coat": "Silver Buckskin",
		"mass_milli_kg": 495000,            # 495.0 kg refined roadster
		"top_gallop_milli_mps": 12600,      # 12.6 m/s smooth road pace
		"stamina_max_milli": 1180,
		"stamina_drain_mult_milli": 760,    # Smooth lateral amble saves stamina on long stages
		"lather_rate_mult_milli": 800,
		"rider_fatigue_mult_milli": 520,    # Almost half normal rider fatigue!
		"hoof_wear_mult_milli": 880,
		"cargo_cap_milli_kg": 95000,        # 95.0 kg travel panniers
		"charge_shock_mult_milli": 820,
		"spook_resist_milli": 130,
		"fire_spook_penalty_milli": 110,
		"max_barding_tier": "quilted_caparison",
		"barding_agility_bonus_milli": 0,
		"starting_bond_milli": 460,
	},
	"draft_sumpter": {
		"label": "Draft Sumpter",
		"role": "Heavy Saddlebag & Pack Logistics",
		"coat": "Dark Shire Brown",
		"mass_milli_kg": 760000,            # 760.0 kg massive feathered draft
		"top_gallop_milli_mps": 9800,       # 9.8 m/s heavy lumbering gallop
		"stamina_max_milli": 1260,
		"stamina_drain_mult_milli": 840,
		"lather_rate_mult_milli": 860,
		"rider_fatigue_mult_milli": 860,
		"hoof_wear_mult_milli": 820,
		"cargo_cap_milli_kg": 240000,       # 240.0 kg massive pack/saddlebag load!
		"charge_shock_mult_milli": 960,
		"spook_resist_milli": 220,          # Steady phlegmatic temperament
		"fire_spook_penalty_milli": 70,
		"max_barding_tier": "mail_barding",
		"barding_agility_bonus_milli": 30,
		"starting_bond_milli": 480,
	},
}

## 5 Equestrian Gaits with speed ratio, stamina delta, lather buildup, hoof wear & G-33 glyphs.
const GAIT_SPECS := {
	"walk": {
		"label": "Cool-Down Walk",
		"speed_ratio_milli": 260,
		"stamina_delta_per_min_milli": 125,    # Recovers stamina while walking!
		"lather_delta_per_min_milli": -145,    # Cools down sweat & lather!
		"rider_fatigue_per_min_milli": 14,
		"hoof_wear_per_min_milli": 14,
		"bond_gain_per_min_milli": 6,
		"g33_shape": "circle_walk",
	},
	"trot": {
		"label": "Steady Road Trot",
		"speed_ratio_milli": 520,
		"stamina_delta_per_min_milli": -24,
		"lather_delta_per_min_milli": 22,
		"rider_fatigue_per_min_milli": 32,
		"hoof_wear_per_min_milli": 34,
		"bond_gain_per_min_milli": 22,         # Gentle rhythmic trotting builds mount bond!
		"g33_shape": "chevron_trot",
	},
	"canter": {
		"label": "Collected Canter",
		"speed_ratio_milli": 760,
		"stamina_delta_per_min_milli": -74,
		"lather_delta_per_min_milli": 78,
		"rider_fatigue_per_min_milli": 58,
		"hoof_wear_per_min_milli": 64,
		"bond_gain_per_min_milli": 12,
		"g33_shape": "double_chevron_canter",
	},
	"gallop": {
		"label": "Full Pursuit Gallop",
		"speed_ratio_milli": 1000,
		"stamina_delta_per_min_milli": -158,
		"lather_delta_per_min_milli": 190,
		"rider_fatigue_per_min_milli": 96,
		"hoof_wear_per_min_milli": 115,
		"bond_gain_per_min_milli": 4,
		"g33_shape": "triple_bolt_gallop",
	},
	"couched_lance_charge": {
		"label": "Couched Lance Charge",
		"speed_ratio_milli": 1140,             # Peak cavalry charge surge!
		"stamina_delta_per_min_milli": -245,
		"lather_delta_per_min_milli": 265,
		"rider_fatigue_per_min_milli": 130,
		"hoof_wear_per_min_milli": 155,
		"bond_gain_per_min_milli": 8,
		"g33_shape": "spear_charge",
	},
}

## 4 Road Surfaces affecting footing speed, iron-shoe abrasion, unshod/smooth slip & verified SFX.
const SURFACE_SPECS := {
	"dirt_track": {
		"label": "Packed Dirt Track",
		"base_traction_milli": 1000,
		"calkin_traction_milli": 1010,
		"unshod_traction_milli": 940,
		"shoe_wear_mult_milli": 1000,
		"hoof_bruise_risk_milli": 40,
		"slip_hazard_milli": 40,
		"cues": ["step_dirt_1", "step_dirt_2"],
		"ambience_cue": "amb_temperate",
	},
	"cobblestone": {
		"label": "Town Cobblestone",
		"base_traction_milli": 1040,
		"calkin_traction_milli": 960,
		"unshod_traction_milli": 820,
		"shoe_wear_mult_milli": 2250,          # Cobblestone grinds iron horseshoes 2.25x faster!
		"hoof_bruise_risk_milli": 260,         # Unshod hooves bruise rapidly on stone!
		"slip_hazard_milli": 140,
		"cues": ["step_stone_1", "step_stone_2", "step_stone_3"],
		"ambience_cue": "amb_temperate",
	},
	"wet_mud": {
		"label": "Rain-Slick Wet Mud",
		"base_traction_milli": 680,            # Smooth iron shoes bog & slide in mud
		"calkin_traction_milli": 880,          # Winter calkin studs bite cleanly through mud!
		"unshod_traction_milli": 560,          # Bare hooves struggle badly
		"shoe_wear_mult_milli": 850,
		"hoof_bruise_risk_milli": 60,
		"slip_hazard_milli": 380,
		"cues": ["step_water_1", "step_water_2", "splash"],
		"ambience_cue": "amb_highland",
	},
	"alpine_snow": {
		"label": "Packed Alpine Snow & Ice",
		"base_traction_milli": 620,            # Smooth shoes lose footing on ice/snow
		"calkin_traction_milli": 910,          # Forged winter calkins grip snow & ice!
		"unshod_traction_milli": 500,
		"shoe_wear_mult_milli": 920,
		"hoof_bruise_risk_milli": 120,
		"slip_hazard_milli": 480,
		"cues": ["step_grass", "matter_freeze"],
		"ambience_cue": "amb_cold",
	},
}

## Farrier Horse-Shoe Specifications.
const SHOE_SPECS := {
	"unshod": {
		"label": "Unshod Bare Hooves",
		"max_durability_milli": 0,
		"cobble_wear_mult_milli": 1800,
		"snow_mud_grip_bonus_milli": -140,
		"slip_mitigation_milli": 0,
		"forge_cost_silver": 0,
		"forge_cue": "step_dirt_1",
	},
	"iron_shoes": {
		"label": "Forged Iron Shoes",
		"max_durability_milli": 1000,
		"cobble_wear_mult_milli": 1000,
		"snow_mud_grip_bonus_milli": 0,
		"slip_mitigation_milli": 120,
		"forge_cost_silver": 12,
		"forge_cue": "clang_metal",
	},
	"tempered_steel_shoes": {
		"label": "Tempered Steel Road Shoes",
		"max_durability_milli": 1650,
		"cobble_wear_mult_milli": 520,         # Half cobblestone wear!
		"snow_mud_grip_bonus_milli": 50,
		"slip_mitigation_milli": 210,
		"forge_cost_silver": 28,
		"forge_cue": "combat_parry",
	},
	"winter_calkin_shoes": {
		"label": "Winter Calkin Ice-Stud Shoes",
		"max_durability_milli": 1350,
		"cobble_wear_mult_milli": 1180,
		"snow_mud_grip_bonus_milli": 270,      # Massive traction boost in alpine_snow & wet_mud!
		"slip_mitigation_milli": 460,          # Eliminates snow/mud slip hazard!
		"forge_cost_silver": 24,
		"forge_cue": "clang_metal",
	},
}

## Horse Barding Armour Specifications (armour deflection vs mass & speed trade-off).
const BARDING_SPECS := {
	"none": {
		"label": "Unbarded Tack",
		"tier_rank": 0,
		"mass_milli_kg": 0,
		"armour_rating_milli": 0,
		"deflection_milli": 0,
		"speed_mult_milli": 1000,
		"stamina_mult_milli": 1000,
		"equip_cue": "hit_leather",
	},
	"quilted_caparison": {
		"label": "Quilted Heraldic Caparison",
		"tier_rank": 1,
		"mass_milli_kg": 14000,                # 14.0 kg padded gambeson cloth
		"armour_rating_milli": 290,
		"deflection_milli": 230,
		"speed_mult_milli": 960,
		"stamina_mult_milli": 1050,
		"equip_cue": "thud_cloth",
	},
	"mail_barding": {
		"label": "Riveted Mail Crinet & Trap",
		"tier_rank": 2,
		"mass_milli_kg": 34000,                # 34.0 kg steel mail
		"armour_rating_milli": 640,
		"deflection_milli": 560,
		"speed_mult_milli": 890,
		"stamina_mult_milli": 1140,
		"equip_cue": "hit_plate",
	},
	"fluted_plate_barding": {
		"label": "Fluted Steel Chanfron & Plate Barding",
		"tier_rank": 3,
		"mass_milli_kg": 58000,                # 58.0 kg full warhorse steel plate
		"armour_rating_milli": 950,
		"deflection_milli": 860,
		"speed_mult_milli": 815,
		"stamina_mult_milli": 1240,
		"equip_cue": "hit_plate",
	},
}

## Bond Tier Thresholds & Spook-Resistance Bonuses.
const BOND_TIER_SPECS := {
	"skittish": {
		"label": "Skittish Colt",
		"min_bond_milli": 0,
		"spook_bonus_milli": -220,
		"stamina_bonus_milli": 0,
		"charge_bonus_milli": 860,
	},
	"broken": {
		"label": "Saddle-Broken",
		"min_bond_milli": 200,
		"spook_bonus_milli": -40,
		"stamina_bonus_milli": 40,
		"charge_bonus_milli": 940,
	},
	"steadied": {
		"label": "Steadied Road Mount",
		"min_bond_milli": 400,
		"spook_bonus_milli": 130,
		"stamina_bonus_milli": 80,
		"charge_bonus_milli": 1000,
	},
	"battle_trained": {
		"label": "Battle-Trained Charger",
		"min_bond_milli": 650,
		"spook_bonus_milli": 320,
		"stamina_bonus_milli": 130,
		"charge_bonus_milli": 1100,
	},
	"bonded_steed": {
		"label": "Bonded War-Steed",
		"min_bond_milli": 850,
		"spook_bonus_milli": 480,
		"stamina_bonus_milli": 180,
		"charge_bonus_milli": 1180,
	},
}

## 4 Spook Hazard Profiles (wolf howls, battle-horns, lightning strikes, MatterSim fire/smoke).
const SPOOK_HAZARD_SPECS := {
	"wolf_howl": {
		"label": "Timber Wolf Pack Howl",
		"base_fear_milli": 540,
		"is_fire": false,
		"cue_id": "actor_beast_hurt",
	},
	"battle_horn": {
		"label": "Brass Battle-Horn Blast",
		"base_fear_milli": 500,
		"is_fire": false,
		"cue_id": "ui_notice_chime",
	},
	"lightning_strike": {
		"label": "Close Lightning Crack",
		"base_fear_milli": 640,
		"is_fire": false,
		"cue_id": "spell_charge_impact",
	},
	"fire_smoke": {
		"label": "MatterSim Flame & Acrid Smoke",
		"base_fear_milli": 620,
		"is_fire": true,
		"cue_id": "matter_ignite",
	},
}

## Ration & Feeding Specifications.
const RATION_SPECS := {
	"oat_bag": {
		"label": "Crushed Golden Oat-Bag",
		"stamina_restore_milli": 320,
		"lather_cool_milli": 80,
		"bond_gain_milli": 95,
		"cue_id": "thud_cloth",
	},
	"sweet_apples": {
		"label": "Orchard Sweet Apples",
		"stamina_restore_milli": 210,
		"lather_cool_milli": 60,
		"bond_gain_milli": 140,
		"cue_id": "step_grass",
	},
	"warm_bran_mash": {
		"label": "Warm Honey-Bran Recovery Mash",
		"stamina_restore_milli": 480,
		"lather_cool_milli": 220,
		"bond_gain_milli": 120,
		"cue_id": "sip",
	},
}

## G-33 Colour-Blind-Safe Gait & Temperament Shape Indicators (Okabe-Ito high-contrast palette).
const G33_INDICATORS := {
	"circle_walk": {
		"shape": "circle_walk",
		"kind": "gait",
		"gait": "walk",
		"label": "Walk (Cool-Down)",
		"color_hex": "#56B4E9",        # Okabe-Ito sky blue
		"wcag_contrast_milli": 8600,
	},
	"chevron_trot": {
		"shape": "chevron_trot",
		"kind": "gait",
		"gait": "trot",
		"label": "Trot (Steady Bond)",
		"color_hex": "#009E73",        # Okabe-Ito bluish-green
		"wcag_contrast_milli": 6400,
	},
	"double_chevron_canter": {
		"shape": "double_chevron_canter",
		"kind": "gait",
		"gait": "canter",
		"label": "Canter (Road Pace)",
		"color_hex": "#F0E442",        # Okabe-Ito bright yellow
		"wcag_contrast_milli": 13200,
	},
	"triple_bolt_gallop": {
		"shape": "triple_bolt_gallop",
		"kind": "gait",
		"gait": "gallop",
		"label": "Gallop (High Heat)",
		"color_hex": "#E69F00",        # Okabe-Ito orange
		"wcag_contrast_milli": 8900,
	},
	"spear_charge": {
		"shape": "spear_charge",
		"kind": "gait",
		"gait": "couched_lance_charge",
		"label": "Couched Lance Charge",
		"color_hex": "#CC79A7",        # Okabe-Ito reddish purple
		"wcag_contrast_milli": 6200,
	},
	"diamond_steady": {
		"shape": "diamond_steady",
		"kind": "temperament",
		"temperament": "steady",
		"label": "Steady / Battle-Nerved",
		"color_hex": "#6EE7B7",        # High-contrast mint emerald
		"wcag_contrast_milli": 11400,
	},
	"triangle_spooked": {
		"shape": "triangle_spooked",
		"kind": "temperament",
		"temperament": "spooked",
		"label": "Spooked / Bolting Alert",
		"color_hex": "#F87171",        # High-contrast vermilion coral
		"wcag_contrast_milli": 6800,
	},
}

var sim_seed: int = 8904890489048904
var current_minute_milli: int = 0
var event_seq: int = 0
var _next_stable_seq: int = 1
var _next_mount_seq: int = 1
var _next_voucher_seq: int = 1

var _slots: Dictionary = {}            # slot_id (int) -> Dictionary stable/rider state
var _catalog: Dictionary = {}          # cue_name (String) -> {kind, category}
var _catalog_count: int = 0
var _audio_log: Array[Dictionary] = []
var _caption_log: Array[Dictionary] = []

var _sound_bank: SoundBank = null
var _caption_strips: Dictionary = {}   # slot_id (int) -> CaptionStrip


func _init(p_seed: int = 8904890489048904) -> void:
	sim_seed = p_seed
	_read_sounds_catalog()


# ==============================================================================
# 146-SFX Audio Catalog Verification & Per-Slot CaptionStrip Binding
# ==============================================================================

func _read_sounds_catalog() -> void:
	_catalog.clear()
	_catalog_count = 0
	if not FileAccess.file_exists(SOUNDS_CATALOG_PATH):
		return
	var text := FileAccess.get_file_as_string(SOUNDS_CATALOG_PATH)
	if text.is_empty():
		return
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var sounds_arr: Variant = (parsed as Dictionary).get("sounds", [])
	if not (sounds_arr is Array):
		return
	for entry_v: Variant in (sounds_arr as Array):
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		var cname := String(entry.get("name", "")).strip_edges()
		if cname == "":
			continue
		_catalog[cname] = {
			"kind": String(entry.get("kind", "sfx")),
			"category": String(entry.get("category", "dungeon")),
		}
	_catalog_count = _catalog.size()


func catalog_count() -> int:
	return _catalog_count


func has_catalog_cue(cue_id: String) -> bool:
	return _catalog.has(cue_id)


func attach_sound_bank(bank: SoundBank) -> void:
	_sound_bank = bank


func attach_caption_strip(slot_id: int, strip: CaptionStrip) -> void:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if strip == null:
		_caption_strips.erase(sid)
		return
	_caption_strips[sid] = strip


func detach_audio() -> void:
	_sound_bank = null
	_caption_strips.clear()


# ==============================================================================
# Multi-Slot PlayerSlots Registration & Isolation (ZERO Player Singleton)
# ==============================================================================

func sync_player_slots(player_slots: PlayerSlots, defaults: Dictionary = {}) -> Array[int]:
	var synced: Array[int] = []
	if player_slots == null:
		return synced
	for row_v: Variant in player_slots.players():
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v
		var sid := clampi(int(row.get("slot", 0)), 0, MAX_SLOT_ID)
		var pid := int(row.get("person", 0))
		if not _slots.has(sid):
			register_slot(sid, pid, defaults)
		else:
			(_slots[sid] as Dictionary)["person_id"] = pid
		synced.append(sid)
	return synced


func register_slot(slot_id: int, person_id: int = 0, config: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	var stable_id := STABLE_ID_TAG + _next_stable_seq
	_next_stable_seq += 1

	var slot_state := {
		"slot_id": sid,
		"person_id": person_id,
		"stable_id": stable_id,
		"rider_name": String(config.get("rider_name", "Rider Slot %d" % sid)),
		"post_station": String(config.get("post_station", "King's Cross Coaching Stables")),
		"surface": _norm_surface(String(config.get("surface", "dirt_track"))),
		"silver_coins": int(config.get("silver_coins", 180)),
		"riding_skill_milli": clampi(int(config.get("riding_skill_milli", 620)), 0, MILLI),
		"rider_fatigue_milli": 0,
		"active_mount_id": 0,
		"mounts": {},                # mount_id (int) -> Dictionary
		"mount_order": [],           # Array[int] deterministic ordering
		"vouchers": [],              # Array[Dictionary] royal courier relay vouchers
		"supplies": {
			"oat_bag": int((config.get("supplies", {}) as Dictionary).get("oat_bag", 6)),
			"sweet_apples": int((config.get("supplies", {}) as Dictionary).get("sweet_apples", 4)),
			"warm_bran_mash": int((config.get("supplies", {}) as Dictionary).get("warm_bran_mash", 3)),
			"curry_comb_uses": int((config.get("supplies", {}) as Dictionary).get("curry_comb_uses", 20)),
		},
		"stats": {
			"distance_ridden_mm": 0,
			"charges_executed": 0,
			"spooks_checked": 0,
			"spooks_held": 0,
			"rider_throws": 0,
			"farrier_shoeings": 0,
			"relay_swaps": 0,
		},
		"cue_seq": 0,
		"last_charge_report": {},
		"last_spook_report": {},
	}
	_slots[sid] = slot_state

	var starter_breed := String(config.get("starter_breed", ""))
	if starter_breed != "":
		var m_res := acquire_mount(sid, starter_breed, String(config.get("starter_name", "")), config)
		if bool(m_res["ok"]):
			slot_state["active_mount_id"] = int((m_res["mount"] as Dictionary)["mount_id"])

	return (slot_state as Dictionary).duplicate(true)


func has_slot(slot_id: int) -> bool:
	return _slots.has(clampi(slot_id, 0, MAX_SLOT_ID))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slots.has(sid):
		return {}
	return (_slots[sid] as Dictionary).duplicate(true)


func _ensure_slot(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slots.has(sid):
		register_slot(sid)
	return _slots[sid] as Dictionary


# ==============================================================================
# Stable Roster & Mount Acquisition
# ==============================================================================

func acquire_mount(slot_id: int, breed_id: String, mount_name: String = "", opts: Dictionary = {}) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var nb := _norm_breed(breed_id)
	var bspec: Dictionary = BREED_SPECS[nb]

	var mid := MOUNT_ID_TAG + _next_mount_seq
	_next_mount_seq += 1

	var shoe := _norm_shoe(String(opts.get("shoe_type", "iron_shoes")))
	var sspec: Dictionary = SHOE_SPECS[shoe]
	var barding := _norm_barding(String(opts.get("barding_tier", "none")))
	if not _breed_allows_barding(nb, barding):
		barding = String(bspec["max_barding_tier"])

	var start_bond := clampi(int(opts.get("bond_milli", int(bspec["starting_bond_milli"]))), 0, MILLI)
	var mname := mount_name.strip_edges()
	if mname == "":
		mname = "%s #%d" % [String(bspec["label"]), _next_mount_seq - 1]

	var mount := {
		"mount_id": mid,
		"breed_id": nb,
		"name": mname,
		"coat": String(opts.get("coat", String(bspec["coat"]))),
		"gait": "walk",
		"temperament": "steady",
		"stamina_milli": int(bspec["stamina_max_milli"]),
		"stamina_max_milli": int(bspec["stamina_max_milli"]),
		"lather_milli": 0,
		"wind_broken": false,
		"wind_break_penalty_milli": 0,
		"bond_milli": start_bond,
		"bond_tier": bond_tier_for_value(start_bond),
		"coat_sheen_milli": 650,
		"hoof_health_milli": MILLI,
		"shoe_type": shoe,
		"shoe_durability_milli": int(sspec["max_durability_milli"]),
		"shoe_max_durability_milli": int(sspec["max_durability_milli"]),
		"barding_tier": barding,
		"cargo_cap_milli_kg": int(bspec["cargo_cap_milli_kg"]),
		"saddlebags": {},                 # item_id (String) -> {label, qty, unit_mass_milli_kg}
		"saddlebag_load_milli_kg": 0,
		"distance_ridden_mm": 0,
		"stabled": false,
		"rider_mounted": true,
	}

	var mounts: Dictionary = st["mounts"]
	mounts[mid] = mount
	var morder: Array = st["mount_order"]
	morder.append(mid)
	if int(st["active_mount_id"]) == 0:
		st["active_mount_id"] = mid

	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		"door_open",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.leads_from_the_timber_stall", {"rider_name": String(st["rider_name"]), "mname": mname, "label": String(bspec["label"])}),
		"info",
		SoundBank.BUS_SFX
	)
	return {"ok": true, "mount_id": mid, "mount": mount.duplicate(true)}


func set_active_mount(slot_id: int, mount_id: int) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var mounts: Dictionary = st["mounts"]
	if not mounts.has(mount_id):
		return {"ok": false, "error": "mount_not_found"}
	st["active_mount_id"] = mount_id
	var m: Dictionary = mounts[mount_id]
	m["stabled"] = false
	m["rider_mounted"] = true
	return {"ok": true, "active_mount_id": mount_id, "mount": m.duplicate(true)}


func get_mount_state(slot_id: int, mount_id: int = 0) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slots.has(sid):
		return {}
	var st: Dictionary = _slots[sid]
	var target_id := mount_id if mount_id != 0 else int(st["active_mount_id"])
	var mounts: Dictionary = st["mounts"]
	if not mounts.has(target_id):
		return {}
	return (mounts[target_id] as Dictionary).duplicate(true)


func _get_mount_ref(st: Dictionary, mount_id: int = 0) -> Dictionary:
	var target_id := mount_id if mount_id != 0 else int(st["active_mount_id"])
	var mounts: Dictionary = st["mounts"]
	if not mounts.has(target_id):
		return {}
	return mounts[target_id] as Dictionary


# ==============================================================================
# Gait Physics, Surface Traction, Stamina/Lather, Hoof Wear & Couched Lance Charge
# ==============================================================================

func compute_gait_telemetry(slot_id: int, mount_id: int, gait_id: String, surface_id: String) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var ng := _norm_gait(gait_id)
	var ns := _norm_surface(surface_id)
	var nb := String(m["breed_id"])
	var bspec: Dictionary = BREED_SPECS[nb]
	var gspec: Dictionary = GAIT_SPECS[ng]
	var sspec: Dictionary = SURFACE_SPECS[ns]
	var shoe_id := String(m["shoe_type"])
	var shspec: Dictionary = SHOE_SPECS[shoe_id]
	var bard_id := String(m["barding_tier"])
	var bardspec: Dictionary = BARDING_SPECS[bard_id]
	var btier := bond_tier_for_value(int(m["bond_milli"]))
	var btspec: Dictionary = BOND_TIER_SPECS[btier]

	# 1. Surface & Shoe Traction Multiplier (milli)
	var effective_shoe := shoe_id
	if shoe_id != "unshod" and int(m["shoe_durability_milli"]) <= 0:
		effective_shoe = "unshod"
	var traction_milli: int
	if effective_shoe == "unshod":
		traction_milli = int(sspec["unshod_traction_milli"])
	elif effective_shoe == "winter_calkin_shoes":
		traction_milli = int(sspec["calkin_traction_milli"])
	else:
		traction_milli = int(sspec["base_traction_milli"])
		if effective_shoe == "tempered_steel_shoes" and (ns == "cobblestone" or ns == "dirt_track"):
			traction_milli += 25

	# Slip penalty on mud & alpine snow when unshod or smooth-shod
	var raw_slip := int(sspec["slip_hazard_milli"])
	var effective_slip_milli := maxi(0, raw_slip - int(SHOE_SPECS[effective_shoe]["slip_mitigation_milli"]))
	if effective_shoe == "unshod" and (ns == "wet_mud" or ns == "alpine_snow"):
		effective_slip_milli += 140

	# 2. Saddlebag Encumbrance Multiplier (milli)
	var load_mkg := int(m["saddlebag_load_milli_kg"])
	var cap_mkg := maxi(1, int(m["cargo_cap_milli_kg"]))
	var load_ratio_milli := (load_mkg * MILLI) / cap_mkg
	var encumb_speed_mult := MILLI
	var encumb_stamina_mult := MILLI
	if load_ratio_milli > 500:
		var excess := load_ratio_milli - 500
		encumb_speed_mult = clampi(MILLI - (excess * 380) / 500, 560, MILLI)
		encumb_stamina_mult = MILLI + (excess * 460) / 500

	# 3. Barding Speed Multiplier (destriers & rounceys mitigate drag proportionally, preserving real weight trade-off)
	var raw_barding_penalty := MILLI - int(bardspec["speed_mult_milli"])
	var mitigated_penalty := raw_barding_penalty
	if raw_barding_penalty > 0 and int(bspec["barding_agility_bonus_milli"]) > 0:
		var mitigation_milli := mini(350, int(bspec["barding_agility_bonus_milli"]) * 4)
		mitigated_penalty = maxi(10, (raw_barding_penalty * (MILLI - mitigation_milli)) / MILLI)
	var barding_speed_mult := MILLI - mitigated_penalty

	# 4. Lather / Wind-Break & Hoof Health Factor
	var condition_mult := MILLI
	if bool(m["wind_broken"]):
		condition_mult -= int(m["wind_break_penalty_milli"])
	elif int(m["lather_milli"]) >= 750:
		condition_mult -= 90
	if int(m["hoof_health_milli"]) < 650:
		condition_mult -= (650 - int(m["hoof_health_milli"])) / 3
	condition_mult = clampi(condition_mult, 480, MILLI)

	# 5. Final Speed (milli-m/s)
	var base_speed := (int(bspec["top_gallop_milli_mps"]) * int(gspec["speed_ratio_milli"])) / MILLI
	var speed_milli_mps := base_speed
	speed_milli_mps = (speed_milli_mps * traction_milli) / MILLI
	speed_milli_mps = (speed_milli_mps * encumb_speed_mult) / MILLI
	speed_milli_mps = (speed_milli_mps * barding_speed_mult) / MILLI
	speed_milli_mps = (speed_milli_mps * condition_mult) / MILLI
	speed_milli_mps = maxi(1200, speed_milli_mps)

	# 6. Per-Minute Hoof/Shoe Wear Rate
	var wear_per_min := int(gspec["hoof_wear_per_min_milli"])
	wear_per_min = (wear_per_min * int(sspec["shoe_wear_mult_milli"])) / MILLI
	wear_per_min = (wear_per_min * int(bspec["hoof_wear_mult_milli"])) / MILLI
	if ns == "cobblestone":
		wear_per_min = (wear_per_min * int(shspec["cobble_wear_mult_milli"])) / MILLI
	wear_per_min = maxi(5, wear_per_min)

	# 7. Per-Minute Rider Fatigue & Stamina Cost
	var rider_fat_per_min := (int(gspec["rider_fatigue_per_min_milli"]) * int(bspec["rider_fatigue_mult_milli"])) / MILLI
	var stam_delta_per_min := int(gspec["stamina_delta_per_min_milli"])
	if stam_delta_per_min < 0:
		var drain := -stam_delta_per_min
		drain = (drain * int(bspec["stamina_drain_mult_milli"])) / MILLI
		drain = (drain * int(bardspec["stamina_mult_milli"])) / MILLI
		drain = (drain * encumb_stamina_mult) / MILLI
		if ns == "wet_mud" or ns == "alpine_snow":
			drain = (drain * (1220 if effective_shoe != "winter_calkin_shoes" else 1040)) / MILLI
		stam_delta_per_min = -drain
	else:
		stam_delta_per_min += int(btspec["stamina_bonus_milli"]) / 4

	var lather_delta_per_min := int(gspec["lather_delta_per_min_milli"])
	if lather_delta_per_min > 0:
		lather_delta_per_min = (lather_delta_per_min * int(bspec["lather_rate_mult_milli"])) / MILLI
		lather_delta_per_min = (lather_delta_per_min * encumb_stamina_mult) / MILLI

	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"breed_id": nb,
		"gait": ng,
		"surface": ns,
		"effective_shoe": effective_shoe,
		"speed_milli_mps": speed_milli_mps,
		"traction_milli": traction_milli,
		"slip_hazard_milli": effective_slip_milli,
		"load_ratio_milli": load_ratio_milli,
		"encumb_speed_mult_milli": encumb_speed_mult,
		"barding_speed_mult_milli": barding_speed_mult,
		"condition_mult_milli": condition_mult,
		"wear_per_min_milli": wear_per_min,
		"stamina_delta_per_min_milli": stam_delta_per_min,
		"lather_delta_per_min_milli": lather_delta_per_min,
		"rider_fatigue_per_min_milli": rider_fat_per_min,
		"g33_gait": get_gait_indicator_for(ng),
	}


func ride_gait(slot_id: int, mount_id: int, gait_id: String, surface_id: String, duration_minutes: int = 2) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var mins := clampi(duration_minutes, 1, 120)
	var ng := _norm_gait(gait_id)
	var ns := _norm_surface(surface_id)
	st["surface"] = ns
	m["gait"] = ng
	m["stabled"] = false
	m["rider_mounted"] = true

	var telem := compute_gait_telemetry(sid, int(m["mount_id"]), ng, ns)
	var speed_milli_mps := int(telem["speed_milli_mps"])
	var dist_mm := speed_milli_mps * mins * 60

	# Update stamina & lather
	var stam_before := int(m["stamina_milli"])
	var lather_before := int(m["lather_milli"])
	var stam_max := int(m["stamina_max_milli"])
	if bool(m["wind_broken"]):
		stam_max = maxi(400, (stam_max * (MILLI - int(m["wind_break_penalty_milli"]))) / MILLI)

	var stam_delta := int(telem["stamina_delta_per_min_milli"]) * mins
	var lather_delta := int(telem["lather_delta_per_min_milli"]) * mins

	var stam_after := clampi(stam_before + stam_delta, 0, stam_max)
	var lather_after := clampi(lather_before + lather_delta, 0, MILLI)

	# Wind-breaking check: pushing hard gallop/charge when already heavily lathered or exhausted!
	var wind_broke_now := false
	var cooled_wind_break := false
	if (ng == "gallop" or ng == "couched_lance_charge") and (lather_after >= 820 or (lather_before >= 700 and stam_after <= 180)):
		if not bool(m["wind_broken"]):
			m["wind_broken"] = true
			m["wind_break_penalty_milli"] = 260
			wind_broke_now = true
	elif ng == "walk" and lather_after <= 180 and bool(m["wind_broken"]):
		m["wind_broken"] = false
		m["wind_break_penalty_milli"] = 0
		cooled_wind_break = true

	m["stamina_milli"] = stam_after
	m["lather_milli"] = lather_after

	# Hoof-shoe wear & bare hoof bruising
	var shoe_before := int(m["shoe_durability_milli"])
	var wear_total := int(telem["wear_per_min_milli"]) * mins
	var hoof_damage := 0
	if String(m["shoe_type"]) == "unshod" or shoe_before <= 0:
		var bruise := (int((SURFACE_SPECS[ns] as Dictionary)["hoof_bruise_risk_milli"]) * mins) / 2
		hoof_damage = maxi(4, bruise)
		m["hoof_health_milli"] = clampi(int(m["hoof_health_milli"]) - hoof_damage, 150, MILLI)
	else:
		m["shoe_durability_milli"] = maxi(0, shoe_before - wear_total)
		if int(m["shoe_durability_milli"]) == 0:
			hoof_damage = 25
			m["hoof_health_milli"] = clampi(int(m["hoof_health_milli"]) - hoof_damage, 150, MILLI)

	# Slip check on mud / alpine snow
	var slip_hazard := int(telem["slip_hazard_milli"])
	var slipped := false
	if slip_hazard >= 220 and (ng == "canter" or ng == "gallop" or ng == "couched_lance_charge"):
		var slip_roll := RealmRng.draw_int_range(
			sim_seed,
			int(m["mount_id"]) ^ sid,
			RealmRng.STREAM_TRV_ENCOUNTER,
			RealmRng.hash_string(ns + ":" + ng),
			event_seq + 1,
			0,
			999
		)
		if slip_roll < slip_hazard:
			slipped = true
			speed_milli_mps = (speed_milli_mps * 720) / MILLI
			dist_mm = speed_milli_mps * mins * 60
			m["stamina_milli"] = maxi(0, int(m["stamina_milli"]) - 65)

	# Gentle trotting & walking calm temperament and raise mount bond
	var gspec: Dictionary = GAIT_SPECS[ng]
	var bond_gain := int(gspec["bond_gain_per_min_milli"]) * mins
	if wind_broke_now:
		bond_gain = -45
	elif slipped:
		bond_gain = 0
	var old_tier := String(m["bond_tier"])
	m["bond_milli"] = clampi(int(m["bond_milli"]) + bond_gain, 0, MILLI)
	m["bond_tier"] = bond_tier_for_value(int(m["bond_milli"]))
	if ng == "walk" or ng == "trot":
		m["temperament"] = "steady"

	# Rider fatigue & odometer
	var rider_fat_gain := int(telem["rider_fatigue_per_min_milli"]) * mins
	st["rider_fatigue_milli"] = clampi(int(st["rider_fatigue_milli"]) + rider_fat_gain, 0, MILLI)
	m["distance_ridden_mm"] = int(m["distance_ridden_mm"]) + dist_mm
	var stats: Dictionary = st["stats"]
	stats["distance_ridden_mm"] = int(stats["distance_ridden_mm"]) + dist_mm
	current_minute_milli += mins * MILLI

	# Emit verified surface hoofbeat cue
	var s_cues: Array = (SURFACE_SPECS[ns] as Dictionary)["cues"]
	var cue_idx := int(event_seq) % s_cues.size()
	var hoof_cue := String(s_cues[cue_idx])
	var sev := "warning" if (wind_broke_now or slipped) else "info"
	var cap_txt := ""
	if wind_broke_now:
		cap_txt = "%s foams with hot lather on %s — wind-broken! Drop to Walk to cool down." % [String(m["name"]), String((SURFACE_SPECS[ns] as Dictionary)["label"])]
	elif cooled_wind_break:
		cap_txt = "%s walks calmly on loose reins; breathing steadies and wind-break clears." % String(m["name"])
	elif slipped:
		cap_txt = "%s loses footing on %s (smooth/unshod hooves — winter calkins advised!)." % [String(m["name"]), String((SURFACE_SPECS[ns] as Dictionary)["label"])]
	else:
		cap_txt = "%s holds a %s on %s (%.1f m/s · lather %d%% · shoe %d%%)." % [
			String(m["name"]),
			String(gspec["label"]),
			String((SURFACE_SPECS[ns] as Dictionary)["label"]),
			float(speed_milli_mps) / 1000.0,
			lather_after / 10,
			(int(m["shoe_durability_milli"]) * 100) / maxi(1, int(m["shoe_max_durability_milli"])) if int(m["shoe_max_durability_milli"]) > 0 else 0,
		]

	_emit_audio_and_caption(sid, String(st["rider_name"]), hoof_cue, cap_txt, sev, SoundBank.BUS_SFX)
	if old_tier != String(m["bond_tier"]):
		_emit_audio_and_caption(
			sid,
			String(st["rider_name"]),
			"ui_level_unlock",
			ScreenWords.w("horsemanship.horsemanship_stables_sim.advances_to_bond_tier", {"name": String(m["name"]), "label": String((BOND_TIER_SPECS[String(m["bond_tier"])] as Dictionary)["label"])}),
			"triumph",
			SoundBank.BUS_SFX
		)

	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"gait": ng,
		"surface": ns,
		"speed_milli_mps": speed_milli_mps,
		"distance_mm": dist_mm,
		"stamina_before_milli": stam_before,
		"stamina_after_milli": stam_after,
		"lather_before_milli": lather_before,
		"lather_after_milli": lather_after,
		"wind_broken": bool(m["wind_broken"]),
		"wind_broke_now": wind_broke_now,
		"cooled_wind_break": cooled_wind_break,
		"shoe_wear_applied_milli": wear_total,
		"shoe_durability_after_milli": int(m["shoe_durability_milli"]),
		"hoof_damage_milli": hoof_damage,
		"slipped": slipped,
		"slip_hazard_milli": slip_hazard,
		"rider_fatigue_gain_milli": rider_fat_gain,
		"bond_after_milli": int(m["bond_milli"]),
		"bond_tier": String(m["bond_tier"]),
		"g33_gait": get_gait_indicator(sid, int(m["mount_id"])),
		"g33_temperament": get_temperament_indicator(sid, int(m["mount_id"])),
	}


func execute_couched_lance_charge(
	slot_id: int,
	mount_id: int,
	surface_id: String,
	incoming_counter_force_milli: int = 600
) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var ns := _norm_surface(surface_id)
	var nb := String(m["breed_id"])
	var bspec: Dictionary = BREED_SPECS[nb]
	var bard_id := String(m["barding_tier"])
	var bardspec: Dictionary = BARDING_SPECS[bard_id]
	var btier := bond_tier_for_value(int(m["bond_milli"]))
	var btspec: Dictionary = BOND_TIER_SPECS[btier]

	# Step 1: Run charge physics telemetry BEFORE applying post-charge lather drain
	var pre_telem := compute_gait_telemetry(sid, int(m["mount_id"]), "couched_lance_charge", ns)
	var charge_speed := int(pre_telem["speed_milli_mps"])

	# Total combined mass (horse + armoured knight + steel barding + saddlebags) in milli-kg
	var total_mass_mkg := int(bspec["mass_milli_kg"]) + RIDER_MASS_MILLI_KG + int(bardspec["mass_milli_kg"]) + int(m["saddlebag_load_milli_kg"])

	# Exact `$i64` linear momentum (milli-kg·m/s) & kinetic impact energy `0.5 * m * v^2` (milli-Joules)
	var momentum_milli := (total_mass_mkg * charge_speed) / MILLI
	var v2_milli := (charge_speed * charge_speed) / MILLI
	var kinetic_energy_milli_j := (total_mass_mkg * v2_milli) / (2 * MILLI)

	# Shock power scaled by breed charge impulse (destrier 1.38x) & bond tier courage
	var shock_power_milli_j := (kinetic_energy_milli_j * int(bspec["charge_shock_mult_milli"])) / MILLI
	shock_power_milli_j = (shock_power_milli_j * int(btspec["charge_bonus_milli"])) / MILLI

	# Barding deflection against incoming spear/arrow counter-impact
	var base_deflect := int(bardspec["deflection_milli"])
	var deflected_milli := (maxi(0, incoming_counter_force_milli) * base_deflect) / MILLI
	var penetrating_force_milli := maxi(0, incoming_counter_force_milli - deflected_milli)

	# Apply 1 minute of high-exertion charge wear/lather
	var ride_res := ride_gait(sid, int(m["mount_id"]), "couched_lance_charge", ns, 1)
	var stats: Dictionary = st["stats"]
	stats["charges_executed"] = int(stats["charges_executed"]) + 1

	var impact_cue := "hit_plate" if bard_id == "fluted_plate_barding" or bard_id == "mail_barding" else "impact_wood"
	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		"wpn_swing_polearm",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.couches_the_ashwood_lance", {"rider_name": String(st["rider_name"]), "name": String(m["name"]), "charge_speed": "%.1f" % [float(charge_speed) / 1000.0]}),
		"triumph",
		SoundBank.BUS_SFX
	)
	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		impact_cue,
		ScreenWords.w("horsemanship.horsemanship_stables_sim.couched_impact_kj_shock", {"shock_power_milli_j": int(shock_power_milli_j / 1000000), "shock_power_milli_j2": int((shock_power_milli_j % 1000000) / 100000), "label": String(bardspec["label"]), "base_deflect": int(base_deflect / 10)}),
		"triumph",
		SoundBank.BUS_SFX
	)

	var report := {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"breed_id": nb,
		"surface": ns,
		"total_mass_milli_kg": total_mass_mkg,
		"charge_speed_milli_mps": charge_speed,
		"momentum_milli_kg_mps": momentum_milli,
		"kinetic_energy_milli_j": kinetic_energy_milli_j,
		"shock_power_milli_j": shock_power_milli_j,
		"barding_tier": bard_id,
		"barding_deflection_milli": base_deflect,
		"deflected_force_milli": deflected_milli,
		"penetrating_force_milli": penetrating_force_milli,
		"lather_after_milli": int(ride_res["lather_after_milli"]),
		"stamina_after_milli": int(ride_res["stamina_after_milli"]),
		"g33_gait": get_gait_indicator_for("couched_lance_charge"),
	}
	st["last_charge_report"] = report.duplicate(true)
	return report


# ==============================================================================
# Mount Bond Progression & Spook-Resistance FSM
# ==============================================================================

static func bond_tier_for_value(bond_milli: int) -> String:
	var b := clampi(bond_milli, 0, MILLI)
	if b >= 850:
		return "bonded_steed"
	if b >= 650:
		return "battle_trained"
	if b >= 400:
		return "steadied"
	if b >= 200:
		return "broken"
	return "skittish"


func groom_mount(slot_id: int, mount_id: int = 0) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var bond_before := int(m["bond_milli"])
	var tier_before := String(m["bond_tier"])
	m["bond_milli"] = clampi(bond_before + 115, 0, MILLI)
	m["bond_tier"] = bond_tier_for_value(int(m["bond_milli"]))
	m["coat_sheen_milli"] = clampi(int(m["coat_sheen_milli"]) + 180, 0, MILLI)
	m["lather_milli"] = maxi(0, int(m["lather_milli"]) - 110)
	m["temperament"] = "steady"

	var sup: Dictionary = st["supplies"]
	sup["curry_comb_uses"] = maxi(0, int(sup.get("curry_comb_uses", 1)) - 1)

	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		"innkeeper_polish",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.brushes_with_the_curry_comb", {"rider_name": String(st["rider_name"]), "name": String(m["name"]), "bond_before": int(bond_before / 10), "bond_milli": int(int(m["bond_milli"]) / 10), "label": String((BOND_TIER_SPECS[String(m["bond_tier"])] as Dictionary)["label"])}),
		"info",
		SoundBank.BUS_SFX
	)
	if tier_before != String(m["bond_tier"]):
		_emit_audio_and_caption(
			sid,
			String(st["rider_name"]),
			"ui_level_unlock",
			ScreenWords.w("horsemanship.horsemanship_stables_sim.reaches_bond_tier", {"name": String(m["name"]), "label": String((BOND_TIER_SPECS[String(m["bond_tier"])] as Dictionary)["label"])}),
			"triumph",
			SoundBank.BUS_SFX
		)

	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"bond_before_milli": bond_before,
		"bond_after_milli": int(m["bond_milli"]),
		"bond_tier": String(m["bond_tier"]),
		"coat_sheen_milli": int(m["coat_sheen_milli"]),
	}


func feed_mount(slot_id: int, mount_id: int = 0, ration_type: String = "oat_bag") -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var nr := _norm_ration(ration_type)
	var rspec: Dictionary = RATION_SPECS[nr]
	var sup: Dictionary = st["supplies"]
	if int(sup.get(nr, 0)) <= 0:
		return {"ok": false, "error": "out_of_ration"}
	sup[nr] = int(sup[nr]) - 1

	var bond_before := int(m["bond_milli"])
	var tier_before := String(m["bond_tier"])
	m["bond_milli"] = clampi(bond_before + int(rspec["bond_gain_milli"]), 0, MILLI)
	m["bond_tier"] = bond_tier_for_value(int(m["bond_milli"]))
	m["stamina_milli"] = clampi(int(m["stamina_milli"]) + int(rspec["stamina_restore_milli"]), 0, int(m["stamina_max_milli"]))
	m["lather_milli"] = maxi(0, int(m["lather_milli"]) - int(rspec["lather_cool_milli"]))
	m["temperament"] = "steady"

	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		String(rspec["cue_id"]),
		ScreenWords.w("horsemanship.horsemanship_stables_sim.feeds_a_stamina_bond", {"rider_name": String(st["rider_name"]), "name": String(m["name"]), "label": String(rspec["label"]), "stamina_max_milli": int((int(m["stamina_milli"]) * 100) / maxi(1, int(m["stamina_max_milli"]))), "bond_milli": int(int(m["bond_milli"]) / 10)}),
		"info",
		SoundBank.BUS_SFX
	)
	if tier_before != String(m["bond_tier"]):
		_emit_audio_and_caption(
			sid,
			String(st["rider_name"]),
			"ui_level_unlock",
			ScreenWords.w("horsemanship.horsemanship_stables_sim.reaches_bond_tier", {"name": String(m["name"]), "label": String((BOND_TIER_SPECS[String(m["bond_tier"])] as Dictionary)["label"])}),
			"triumph",
			SoundBank.BUS_SFX
		)

	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"ration": nr,
		"bond_after_milli": int(m["bond_milli"]),
		"bond_tier": String(m["bond_tier"]),
		"stamina_after_milli": int(m["stamina_milli"]),
		"lather_after_milli": int(m["lather_milli"]),
	}


func water_mount(slot_id: int, mount_id: int = 0) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var lather_before := int(m["lather_milli"])
	m["lather_milli"] = maxi(0, lather_before - 360)
	m["stamina_milli"] = clampi(int(m["stamina_milli"]) + 280, 0, int(m["stamina_max_milli"]))
	m["bond_milli"] = clampi(int(m["bond_milli"]) + 65, 0, MILLI)
	m["bond_tier"] = bond_tier_for_value(int(m["bond_milli"]))
	if int(m["lather_milli"]) <= 200 and bool(m["wind_broken"]):
		m["wind_broken"] = false
		m["wind_break_penalty_milli"] = 0
	m["temperament"] = "steady"

	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		"water_lap",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.drinks_deeply_at_the_stone", {"name": String(m["name"]), "lather_before": int(lather_before / 10), "lather_milli": int(int(m["lather_milli"]) / 10)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"lather_before_milli": lather_before,
		"lather_after_milli": int(m["lather_milli"]),
		"stamina_after_milli": int(m["stamina_milli"]),
		"bond_after_milli": int(m["bond_milli"]),
		"bond_tier": String(m["bond_tier"]),
		"wind_broken": bool(m["wind_broken"]),
	}


func check_spook_hazard(slot_id: int, mount_id: int, hazard_type: String, intensity_milli: int = 600) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var nh := _norm_hazard(hazard_type)
	var hspec: Dictionary = SPOOK_HAZARD_SPECS[nh]
	var nb := String(m["breed_id"])
	var bspec: Dictionary = BREED_SPECS[nb]
	var btier := bond_tier_for_value(int(m["bond_milli"]))
	var btspec: Dictionary = BOND_TIER_SPECS[btier]

	var clamp_int := clampi(intensity_milli, 100, MILLI)
	var fear_pressure := (int(hspec["base_fear_milli"]) * clamp_int) / 600
	if bool(hspec["is_fire"]):
		fear_pressure += int(bspec["fire_spook_penalty_milli"])
	if int(m["lather_milli"]) >= 700:
		fear_pressure += 80

	# Composure combines base nerve (500), breed resistance, bond tier bonus & rider seat skill
	var rider_bonus := int(st["riding_skill_milli"]) / 5
	var composure := 480 + int(bspec["spook_resist_milli"]) + int(btspec["spook_bonus_milli"]) + rider_bonus
	var jitter := RealmRng.draw_int_range(
		sim_seed,
		int(m["mount_id"]) ^ sid,
		RealmRng.STREAM_TRV_ENCOUNTER,
		RealmRng.hash_string("spook:" + nh),
		event_seq + 1,
		-45,
		45
	)
	var net_margin := composure + jitter - fear_pressure

	var outcome := "held_steady"
	var rider_thrown := false
	var bolted := false

	if btier == "skittish" and net_margin < 80:
		outcome = "thrown_rider"
		rider_thrown = true
		bolted = true
		m["temperament"] = "spooked"
		m["rider_mounted"] = false
	elif net_margin < -120:
		outcome = "thrown_rider"
		rider_thrown = true
		bolted = true
		m["temperament"] = "spooked"
		m["rider_mounted"] = false
	elif net_margin < 0:
		outcome = "bolted"
		bolted = true
		m["temperament"] = "spooked"
	elif net_margin < 120:
		outcome = "shied"
		m["temperament"] = "spooked"
	elif (btier == "battle_trained" or btier == "bonded_steed") and (String(m["gait"]) == "couched_lance_charge" or net_margin >= 340):
		outcome = "charged_through"
		m["temperament"] = "steady"
	else:
		outcome = "held_steady"
		m["temperament"] = "steady"

	var stats: Dictionary = st["stats"]
	stats["spooks_checked"] = int(stats["spooks_checked"]) + 1
	if rider_thrown:
		stats["rider_throws"] = int(stats["rider_throws"]) + 1
	elif outcome == "held_steady" or outcome == "charged_through":
		stats["spooks_held"] = int(stats["spooks_held"]) + 1

	var hcue := String(hspec["cue_id"])
	var sev := "critical" if rider_thrown else ("warning" if bolted or outcome == "shied" else "triumph")
	var cap_line := ""
	match outcome:
		"thrown_rider":
			cap_line = "%s! %s (%s) panics, bolts & throws %s from the saddle!" % [String(hspec["label"]), String(m["name"]), btier, String(st["rider_name"])]
		"bolted":
			cap_line = "%s! %s shies hard and bolts down the lane!" % [String(hspec["label"]), String(m["name"])]
		"shied":
			cap_line = "%s! %s dances sideways, ears pinned, before the reins settle." % [String(hspec["label"]), String(m["name"])]
		"charged_through":
			cap_line = "%s! %s (%s) snorts fearless and drives straight through!" % [String(hspec["label"]), String(m["name"]), btier]
		_:
			cap_line = "%s! %s (%s) holds rock-steady under the rider's knee." % [String(hspec["label"]), String(m["name"]), btier]

	_emit_audio_and_caption(sid, String(st["rider_name"]), hcue, cap_line, sev, SoundBank.BUS_SFX)

	var rep := {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"breed_id": nb,
		"bond_tier": btier,
		"hazard": nh,
		"intensity_milli": clamp_int,
		"fear_pressure_milli": fear_pressure,
		"composure_milli": composure,
		"net_margin_milli": net_margin,
		"outcome": outcome,
		"rider_thrown": rider_thrown,
		"bolted": bolted,
		"temperament": String(m["temperament"]),
		"g33_temperament": get_temperament_indicator(sid, int(m["mount_id"])),
	}
	st["last_spook_report"] = rep.duplicate(true)
	return rep


# ==============================================================================
# Farrier Hot-Shoeing Forge, Barding & Saddlebag Logistics + Courier Swap Relay
# ==============================================================================

func farrier_hot_shoe(slot_id: int, mount_id: int, shoe_type: String) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var nshoe := _norm_shoe(shoe_type)
	var shspec: Dictionary = SHOE_SPECS[nshoe]
	var cost := int(shspec["forge_cost_silver"])
	if int(st["silver_coins"]) < cost:
		return {"ok": false, "error": "insufficient_silver"}
	st["silver_coins"] = int(st["silver_coins"]) - cost

	var old_shoe := String(m["shoe_type"])
	m["shoe_type"] = nshoe
	m["shoe_durability_milli"] = int(shspec["max_durability_milli"])
	m["shoe_max_durability_milli"] = int(shspec["max_durability_milli"])
	m["hoof_health_milli"] = MILLI
	var stats: Dictionary = st["stats"]
	stats["farrier_shoeings"] = int(stats["farrier_shoeings"]) + 1

	_emit_audio_and_caption(
		sid,
		ScreenWords.w("horsemanship.horsemanship_stables_sim.master_farrier"),
		String(shspec["forge_cue"]),
		ScreenWords.w("horsemanship.horsemanship_stables_sim.hammer_rings_on_the_anvil", {"name": String(m["name"]), "label": String(shspec["label"]), "cost": VoiceWords.money(cost)}),
		"info",
		SoundBank.BUS_SFX
	)
	if nshoe != "unshod":
		_emit_audio_and_caption(
			sid,
			ScreenWords.w("horsemanship.horsemanship_stables_sim.master_farrier"),
			"matter_quench_steam",
			ScreenWords.w("horsemanship.horsemanship_stables_sim.red_hot_hissed_into_the_quench", {"label": String(shspec["label"]), "name": String(m["name"])}),
			"info",
			SoundBank.BUS_SFX
		)

	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"previous_shoe": old_shoe,
		"shoe_type": nshoe,
		"shoe_durability_milli": int(m["shoe_durability_milli"]),
		"hoof_health_milli": int(m["hoof_health_milli"]),
		"silver_spent": cost,
		"silver_remaining": int(st["silver_coins"]),
	}


func equip_barding(slot_id: int, mount_id: int, barding_tier: String) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var nb := String(m["breed_id"])
	var nbard := _norm_barding(barding_tier)
	if not _breed_allows_barding(nb, nbard):
		return {"ok": false, "error": "barding_too_heavy_for_breed", "max_allowed": String((BREED_SPECS[nb] as Dictionary)["max_barding_tier"])}

	var bardspec: Dictionary = BARDING_SPECS[nbard]
	var prev := String(m["barding_tier"])
	m["barding_tier"] = nbard

	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		String(bardspec["equip_cue"]),
		ScreenWords.w("horsemanship.horsemanship_stables_sim.outfitted_with_armour", {"name": String(m["name"]), "label": String(bardspec["label"]), "armour_rating_milli": int(int(bardspec["armour_rating_milli"]) / 10), "deflection_milli": int(int(bardspec["deflection_milli"]) / 10)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"previous_barding": prev,
		"barding_tier": nbard,
		"armour_rating_milli": int(bardspec["armour_rating_milli"]),
		"deflection_milli": int(bardspec["deflection_milli"]),
		"speed_mult_milli": int(bardspec["speed_mult_milli"]),
	}


func load_saddlebag_item(
	slot_id: int,
	mount_id: int,
	item_id: String,
	label: String,
	unit_mass_milli_kg: int,
	qty: int = 1
) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var iid := item_id.strip_edges().to_lower()
	var unit_m := maxi(100, unit_mass_milli_kg)
	var want_qty := maxi(1, qty)
	var cur_load := int(m["saddlebag_load_milli_kg"])
	var cap_mkg := int(m["cargo_cap_milli_kg"])
	var free_mkg := maxi(0, cap_mkg - cur_load)
	var fit_qty := mini(want_qty, free_mkg / unit_m)
	var clamped := (fit_qty < want_qty)

	if fit_qty <= 0:
		return {
			"ok": false,
			"error": "saddlebag_capacity_exceeded",
			"clamped": true,
			"loaded_qty": 0,
			"load_milli_kg": cur_load,
			"cap_milli_kg": cap_mkg,
		}

	var bags: Dictionary = m["saddlebags"]
	if bags.has(iid):
		var rec: Dictionary = bags[iid]
		rec["qty"] = int(rec["qty"]) + fit_qty
	else:
		bags[iid] = {
			"item_id": iid,
			"label": label if label.strip_edges() != "" else iid,
			"unit_mass_milli_kg": unit_m,
			"qty": fit_qty,
		}
	m["saddlebag_load_milli_kg"] = _recompute_saddlebag_load(bags)

	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		"hit_leather",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.buckled_x_into_s_saddlebags_kg", {"fit_qty": fit_qty, "label": label, "name": String(m["name"]), "saddlebag_load_milli": int(int(m["saddlebag_load_milli_kg"]) / MILLI), "saddlebag_load_milli2": int((int(m["saddlebag_load_milli_kg"]) % MILLI) / 100), "cap_mkg": int(cap_mkg / MILLI), "cap_mkg2": int((cap_mkg % MILLI) / 100)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"mount_id": int(m["mount_id"]),
		"item_id": iid,
		"loaded_qty": fit_qty,
		"requested_qty": want_qty,
		"clamped": clamped,
		"load_milli_kg": int(m["saddlebag_load_milli_kg"]),
		"cap_milli_kg": cap_mkg,
	}


func unload_saddlebag_item(slot_id: int, mount_id: int, item_id: String, qty: int = 1) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var m := _get_mount_ref(st, mount_id)
	if m.is_empty():
		return {"ok": false, "error": "mount_not_found"}

	var iid := item_id.strip_edges().to_lower()
	var bags: Dictionary = m["saddlebags"]
	if not bags.has(iid):
		return {"ok": false, "error": "item_not_in_saddlebag"}
	var rec: Dictionary = bags[iid]
	var take := mini(maxi(1, qty), int(rec["qty"]))
	rec["qty"] = int(rec["qty"]) - take
	if int(rec["qty"]) <= 0:
		bags.erase(iid)
	m["saddlebag_load_milli_kg"] = _recompute_saddlebag_load(bags)
	return {
		"ok": true,
		"removed_qty": take,
		"load_milli_kg": int(m["saddlebag_load_milli_kg"]),
	}


func issue_courier_voucher(slot_id: int, station_name: String, relay_breed: String = "courser_swift", silver_fee: int = 15) -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var fee := maxi(0, silver_fee)
	if int(st["silver_coins"]) < fee:
		return {"ok": false, "error": "insufficient_silver"}
	st["silver_coins"] = int(st["silver_coins"]) - fee

	var vid := VOUCHER_ID_TAG + _next_voucher_seq
	_next_voucher_seq += 1
	var nb := _norm_breed(relay_breed)
	var voucher := {
		"voucher_id": vid,
		"station": station_name.strip_edges() if station_name.strip_edges() != "" else "Royal Post-House",
		"relay_breed": nb,
		"redeemed": false,
		"issued_minute_milli": current_minute_milli,
	}
	var vlist: Array = st["vouchers"]
	vlist.append(voucher)

	_emit_audio_and_caption(
		sid,
		ScreenWords.w("horsemanship.horsemanship_stables_sim.post_master"),
		"page_turn",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.wax_sealed_courier_post_voucher", {"station": String(voucher["station"]), "label": String((BREED_SPECS[nb] as Dictionary)["label"])}),
		"info",
		SoundBank.BUS_SFX
	)
	_emit_audio_and_caption(
		sid,
		String(st["rider_name"]),
		"ui_coin_clink",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.silver_paid_to_the_royal_post", {"fee": VoiceWords.money(fee)}),
		"info",
		SoundBank.BUS_SFX
	)
	return {"ok": true, "voucher_id": vid, "voucher": voucher.duplicate(true), "silver_remaining": int(st["silver_coins"])}


func redeem_courier_relay_swap(slot_id: int, voucher_id: int, new_mount_name: String = "", shoe_type: String = "tempered_steel_shoes") -> Dictionary:
	var st := _ensure_slot(slot_id)
	var sid := int(st["slot_id"])
	var vlist: Array = st["vouchers"]
	var found_v: Dictionary = {}
	for v_v: Variant in vlist:
		var vd: Dictionary = v_v
		if int(vd["voucher_id"]) == voucher_id and not bool(vd["redeemed"]):
			found_v = vd
			break
	if found_v.is_empty():
		return {"ok": false, "error": "voucher_invalid_or_redeemed"}

	var prev_mid := int(st["active_mount_id"])
	var prev_bags: Dictionary = {}
	if prev_mid != 0 and (st["mounts"] as Dictionary).has(prev_mid):
		var old_m: Dictionary = (st["mounts"] as Dictionary)[prev_mid]
		prev_bags = (old_m["saddlebags"] as Dictionary).duplicate(true)
		old_m["stabled"] = true
		old_m["rider_mounted"] = false
		old_m["gait"] = "walk"
		old_m["lather_milli"] = maxi(0, int(old_m["lather_milli"]) - 400)
		old_m["wind_broken"] = false
		old_m["wind_break_penalty_milli"] = 0
		old_m["saddlebags"] = {}
		old_m["saddlebag_load_milli_kg"] = 0

	var relay_breed := String(found_v["relay_breed"])
	var relay_name := new_mount_name.strip_edges()
	if relay_name == "":
		relay_name = "Relay %s" % String((BREED_SPECS[relay_breed] as Dictionary)["label"])

	var acq := acquire_mount(sid, relay_breed, relay_name, {
		"shoe_type": _norm_shoe(shoe_type),
		"bond_milli": 520,
	})
	var new_mid := int(acq["mount_id"])
	st["active_mount_id"] = new_mid
	st["post_station"] = String(found_v["station"])
	found_v["redeemed"] = true

	# Transfer saddlebag cargo cleanly up to the fresh relay mount's capacity!
	var transferred_items := 0
	var left_in_locker := 0
	var sorted_keys: Array[String] = []
	for k: Variant in prev_bags.keys():
		sorted_keys.append(String(k))
	sorted_keys.sort()
	for ik: String in sorted_keys:
		var item: Dictionary = prev_bags[ik]
		var lr := load_saddlebag_item(sid, new_mid, ik, String(item["label"]), int(item["unit_mass_milli_kg"]), int(item["qty"]))
		if bool(lr["ok"]):
			transferred_items += int(lr["loaded_qty"])
			left_in_locker += int(item["qty"]) - int(lr["loaded_qty"])
		else:
			left_in_locker += int(item["qty"])

	var stats: Dictionary = st["stats"]
	stats["relay_swaps"] = int(stats["relay_swaps"]) + 1

	_emit_audio_and_caption(
		sid,
		ScreenWords.w("horsemanship.horsemanship_stables_sim.post_master"),
		"ui_notice_chime",
		ScreenWords.w("horsemanship.horsemanship_stables_sim.courier_relay_swap_at_fresh", {"station": String(found_v["station"]), "relay_name": relay_name}),
		"triumph",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"voucher_id": voucher_id,
		"previous_mount_id": prev_mid,
		"new_mount_id": new_mid,
		"station": String(found_v["station"]),
		"transferred_items": transferred_items,
		"left_in_locker": left_in_locker,
		"new_mount": get_mount_state(sid, new_mid),
	}


# ==============================================================================
# G-33 Colour-Blind-Safe Gait & Temperament Indicators
# ==============================================================================

static func get_gait_indicator_for(gait_id: String) -> Dictionary:
	var ng := _norm_gait(gait_id)
	var shape := String((GAIT_SPECS[ng] as Dictionary)["g33_shape"])
	return (G33_INDICATORS[shape] as Dictionary).duplicate(true)


static func get_temperament_indicator_for(temperament: String) -> Dictionary:
	var shape := "triangle_spooked" if temperament.strip_edges().to_lower() == "spooked" else "diamond_steady"
	return (G33_INDICATORS[shape] as Dictionary).duplicate(true)


func get_gait_indicator(slot_id: int, mount_id: int = 0) -> Dictionary:
	var m := get_mount_state(slot_id, mount_id)
	if m.is_empty():
		return get_gait_indicator_for("walk")
	return get_gait_indicator_for(String(m["gait"]))


func get_temperament_indicator(slot_id: int, mount_id: int = 0) -> Dictionary:
	var m := get_mount_state(slot_id, mount_id)
	if m.is_empty():
		return get_temperament_indicator_for("steady")
	return get_temperament_indicator_for(String(m["temperament"]))


# ==============================================================================
# Audio & Caption Emission (Strictly Verified Against `res://audio/sounds.json`)
# ==============================================================================

func _emit_audio_and_caption(
	slot_id: int,
	speaker: String,
	cue_id: String,
	caption_text: String,
	severity: String,
	bus: StringName
) -> Dictionary:
	event_seq += 1
	var safe_slot := clampi(slot_id, 0, MAX_SLOT_ID)
	var slot_seq := event_seq
	if _slots.has(safe_slot):
		var st: Dictionary = _slots[safe_slot]
		slot_seq = int(st["cue_seq"]) + 1
		st["cue_seq"] = slot_seq

	var verified := _catalog.has(cue_id)
	var kind := String((_catalog.get(cue_id, {}) as Dictionary).get("kind", "sfx"))
	var pitch_delta := RealmRng.draw_int_range(
		sim_seed,
		safe_slot,
		RealmRng.STREAM_CNT_TEXT,
		RealmRng.hash_string(cue_id),
		slot_seq,
		-35,
		35
	)
	var pitch_milli := MILLI + pitch_delta

	var audio_rec := {
		"seq": event_seq,
		"slot_seq": slot_seq,
		"minute_milli": current_minute_milli,
		"slot_id": safe_slot,
		"speaker": speaker,
		"cue_id": cue_id,
		"kind": kind,
		"bus": String(bus),
		"verified_in_catalog": verified,
		"pitch_milli": pitch_milli,
		"severity": severity,
		"played_live": false,
	}

	var cap_rec := {
		"seq": event_seq,
		"minute_milli": current_minute_milli,
		"slot_id": safe_slot,
		"speaker": speaker,
		"cue_id": cue_id,
		"caption_text": caption_text,
		"bus": String(bus),
		"severity": severity,
	}

	if is_instance_valid(_sound_bank):
		var pitch_f := clampf(float(pitch_milli) / 1000.0, 0.5, 2.0)
		var receipt := _sound_bank.play_3d(
			StringName(cue_id),
			Vector3.ZERO,
			bus,
			sim_seed,
			safe_slot,
			pitch_f,
			0.0,
			24.0,
			caption_text
		)
		audio_rec["played_live"] = bool(receipt.get("ok", false))

	# Strictly per-slot isolated CaptionStrip push (Slot 0 never leaks to Slot 1!)
	if _caption_strips.has(safe_slot):
		var strip: CaptionStrip = _caption_strips[safe_slot]
		if is_instance_valid(strip):
			strip.push_caption(
				StringName(cue_id),
				caption_text,
				bus,
				speaker,
				bus == SoundBank.BUS_VOICE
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


# ==============================================================================
# Lossless `$i64` Plain-Dict Persistence & Canonical SHA-256 Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd := (_slots[sid] as Dictionary).duplicate(true)
		sd["slot_id_i64"] = RealmRng.to_hex64(sid)
		# String-key mounts map with hex64 keys so JSON keys are strictly String
		var mounts_raw: Dictionary = sd["mounts"]
		var mounts_str: Dictionary = {}
		for mid_v: Variant in sd["mount_order"]:
			var mid := int(mid_v)
			if mounts_raw.has(mid):
				mounts_str[RealmRng.to_hex64(mid)] = (mounts_raw[mid] as Dictionary).duplicate(true)
		sd["mounts"] = mounts_str
		slots_out[str(sid)] = sd

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"sim_seed": sim_seed,
		"current_minute_milli": current_minute_milli,
		"event_seq": event_seq,
		"next_stable_seq": _next_stable_seq,
		"next_mount_seq": _next_mount_seq,
		"next_voucher_seq": _next_voucher_seq,
		"catalog_count": _catalog_count,
		"slots": slots_out,
		"audio_log": _audio_log.duplicate(true),
		"caption_log": _caption_log.duplicate(true),
	}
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

	sim_seed = int(root_d.get("sim_seed", 8904890489048904))
	current_minute_milli = int(root_d.get("current_minute_milli", 0))
	event_seq = int(root_d.get("event_seq", 0))
	_next_stable_seq = int(root_d.get("next_stable_seq", 1))
	_next_mount_seq = int(root_d.get("next_mount_seq", 1))
	_next_voucher_seq = int(root_d.get("next_voucher_seq", 1))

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
			if not _restore_slot_types(sd, sid):
				return {"ok": false, "error": "slot_mount_restore_failed"}
			new_slots[sid] = sd

	_slots = new_slots
	_audio_log.clear()
	for a_v: Variant in (root_d.get("audio_log", []) as Array):
		if a_v is Dictionary:
			_audio_log.append((a_v as Dictionary).duplicate(true))
	_caption_log.clear()
	for c_v: Variant in (root_d.get("caption_log", []) as Array):
		if c_v is Dictionary:
			_caption_log.append((c_v as Dictionary).duplicate(true))

	return {"ok": true, "slots": _slots.size(), "current_minute_milli": current_minute_milli}


func _restore_slot_types(sd: Dictionary, sid: int) -> bool:
	sd["slot_id"] = sid
	for ik: String in [
		"person_id", "stable_id", "silver_coins", "riding_skill_milli",
		"rider_fatigue_milli", "active_mount_id", "cue_seq",
	]:
		sd[ik] = int(sd.get(ik, 0))

	var morder: Array = []
	for mv: Variant in (sd.get("mount_order", []) as Array):
		morder.append(int(mv))
	sd["mount_order"] = morder

	var mounts_restored: Dictionary = {}
	var mounts_raw: Variant = sd.get("mounts", {})
	if mounts_raw is Dictionary:
		for mk: Variant in (mounts_raw as Dictionary).keys():
			var parsed_mid := RealmRng.from_hex64(String(mk))
			if not bool(parsed_mid["ok"]):
				return false
			var mid := int(parsed_mid["value"])
			var md := ((mounts_raw as Dictionary)[mk] as Dictionary).duplicate(true)
			md["mount_id"] = mid
			for mik: String in [
				"stamina_milli", "stamina_max_milli", "lather_milli", "wind_break_penalty_milli",
				"bond_milli", "coat_sheen_milli", "hoof_health_milli", "shoe_durability_milli",
				"shoe_max_durability_milli", "cargo_cap_milli_kg", "saddlebag_load_milli_kg",
				"distance_ridden_mm",
			]:
				md[mik] = int(md.get(mik, 0))
			if md.get("saddlebags", null) is Dictionary:
				var sb: Dictionary = md["saddlebags"]
				for sk: Variant in sb.keys():
					var item: Dictionary = sb[sk]
					item["unit_mass_milli_kg"] = int(item.get("unit_mass_milli_kg", 0))
					item["qty"] = int(item.get("qty", 0))
			mounts_restored[mid] = md
	sd["mounts"] = mounts_restored

	var vlist: Array = []
	for vv: Variant in (sd.get("vouchers", []) as Array):
		if vv is Dictionary:
			var vd := (vv as Dictionary).duplicate(true)
			vd["voucher_id"] = int(vd.get("voucher_id", 0))
			vd["issued_minute_milli"] = int(vd.get("issued_minute_milli", 0))
			vlist.append(vd)
	sd["vouchers"] = vlist

	if sd.get("supplies", null) is Dictionary:
		var sp: Dictionary = sd["supplies"]
		for sk: String in sp.keys():
			sp[sk] = int(sp[sk])
	if sd.get("stats", null) is Dictionary:
		var st_d: Dictionary = sd["stats"]
		for stk: String in st_d.keys():
			st_d[stk] = int(st_d[stk])
	return true


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())


# ==============================================================================
# Normalization & Utility Helpers
# ==============================================================================

static func _recompute_saddlebag_load(bags: Dictionary) -> int:
	var total := 0
	for k: Variant in bags.keys():
		var rec: Dictionary = bags[k]
		total += int(rec["unit_mass_milli_kg"]) * int(rec["qty"])
	return total


static func _breed_allows_barding(breed_id: String, barding_tier: String) -> bool:
	var max_b := String((BREED_SPECS[breed_id] as Dictionary)["max_barding_tier"])
	return int((BARDING_SPECS[barding_tier] as Dictionary)["tier_rank"]) <= int((BARDING_SPECS[max_b] as Dictionary)["tier_rank"])


static func _norm_breed(b: String) -> String:
	var s := b.strip_edges().to_lower()
	return s if BREED_SPECS.has(s) else "rouncey_allround"


static func _norm_gait(g: String) -> String:
	var s := g.strip_edges().to_lower()
	return s if GAIT_SPECS.has(s) else "walk"


static func _norm_surface(sf: String) -> String:
	var s := sf.strip_edges().to_lower()
	return s if SURFACE_SPECS.has(s) else "dirt_track"


static func _norm_shoe(sh: String) -> String:
	var s := sh.strip_edges().to_lower()
	return s if SHOE_SPECS.has(s) else "iron_shoes"


static func _norm_barding(bd: String) -> String:
	var s := bd.strip_edges().to_lower()
	return s if BARDING_SPECS.has(s) else "none"


static func _norm_hazard(hz: String) -> String:
	var s := hz.strip_edges().to_lower()
	return s if SPOOK_HAZARD_SPECS.has(s) else "wolf_howl"


static func _norm_ration(r: String) -> String:
	var s := r.strip_edges().to_lower()
	return s if RATION_SPECS.has(s) else "oat_bag"
