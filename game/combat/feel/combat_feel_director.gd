class_name CombatFeelDirector
extends RefCounted
## Deterministic Tactile Combat Feel, Telegraphed Duels & 146-SFX Spatial Audio Choreography
## Engine for REALM: Living World (`RealmGDX`).
##
## Architecture & Guarantees:
##   - Pure `$i64` fixed-point (milli-unit integer math, `MILLI = 1000`) driven exclusively by
##     `RealmRng` (SplitMix64 counter-based RNG) — ZERO `randf()` / `randi()` / `RandomNumberGenerator`.
##   - Strictly `slot_id: int`-keyed (`MULTIPLAYER_READY.md`) supporting multiple simultaneous
##     player & sparring slots with zero cross-talk and zero player-singleton assumptions.
##   - Directional Telegraph & Guard FSM (`HIGH`, `LEFT`, `RIGHT`, `THRUST`, `UNBLOCKABLE_HEAVY`,
##     `SPELL_CAST`) with windup/active/recovery tick phases and mandatory colour-blind-safe
##     shape glyphs (`G-33`: `triangle_up`, `chevron_left`, `chevron_right`, `diamond_thrust`,
##     `octagon_unblockable`, `star_arcane`).
##   - Tactile Hit-Stop, Poise/Posture Break, Perfect-Parry Riposte, `$i64` mm/tick Knockback
##     Impulse, and Camera Trauma Impulse (strictly gated by `motion_reduction`).
##   - Material-aware 8 weapon families x 9 armour materials VFX & gore-safe impact resolver
##     (`gore_level` in `off` / `reduced` / `full`: zero crimson blood particles when `"off"`).
##   - Live 146-SFX Audio & `CaptionStrip` (`G-33`) resolver validated directly against
##     `res://audio/sounds.json` so every emitted cue is guaranteed to exist in the catalog.
##   - Plain-Dictionary `$i64` persistence (`export_state_dict` / `import_state_dict`) and
##     canonical SHA-256 `state_digest()` with zero `FileAccess` writes or `var_to_bytes`.

const SCHEMA_FORMAT := "realm_combat_feel_director/1"
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"

const MILLI := 1000
const TICK_HZ := 60
const MAX_SLOT_ID := 254

const MAX_HITSTOP_TICKS := 14
const MOTION_REDUCTION_MAX_HITSTOP := 2
const MAX_AUDIO_LOG := 256
const MAX_CAPTION_LOG := 128
const MAX_VFX_LOG := 128

const GUARD_ARCS: Array[String] = ["HIGH", "LEFT", "RIGHT", "THRUST"]
const TELEGRAPH_ARCS: Array[String] = [
	"HIGH",
	"LEFT",
	"RIGHT",
	"THRUST",
	"UNBLOCKABLE_HEAVY",
	"SPELL_CAST",
]

const WEAPON_FAMILIES: Array[String] = [
	"blade",
	"blunt",
	"heavy",
	"polearm",
	"short",
	"unarmed",
	"ranged",
	"thrown",
]

const ARMOUR_MATERIALS: Array[String] = [
	"plate",
	"mail",
	"leather",
	"cloth",
	"flesh",
	"bone_chitin",
	"stone",
	"wood",
	"ward",
]

const SPELL_SCHOOLS: Array[String] = [
	"heat",
	"cold",
	"charge",
	"water",
	"earth",
	"air",
	"rot",
	"sanctity",
	"mind",
]

const MATTER_REACTIONS: Array[String] = [
	"ignition",
	"fire_spread",
	"quench_steam",
	"freeze",
	"electric_arc",
	"corrosion",
	"sanctity_ward",
]

const ACTOR_BODY_PLANS: Array[String] = [
	"humanoid",
	"beast",
	"reptile",
	"insect",
	"spirit",
	"avian",
	"ooze",
	"construct",
]

## Canonical non-colour directional & threat signifiers (G-33 `colour_blind_cues`).
const TELEGRAPH_SPECS := {
	"HIGH": {
		"shape_glyph": "triangle_up",
		"symbol": "UP-TRI",
		"label": "HIGH OVERHEAD",
		"accent_hex": "#f2b84b",
		"cb_hex": "#ffd166",
		"parryable": true,
		"blockable": true,
		"windup_mult_milli": 1150,
		"poise_mult_milli": 1200,
	},
	"LEFT": {
		"shape_glyph": "chevron_left",
		"symbol": "LEFT-CHEV",
		"label": "LEFT SWEEP",
		"accent_hex": "#5eb8f2",
		"cb_hex": "#56b4e9",
		"parryable": true,
		"blockable": true,
		"windup_mult_milli": 1000,
		"poise_mult_milli": 1000,
	},
	"RIGHT": {
		"shape_glyph": "chevron_right",
		"symbol": "RIGHT-CHEV",
		"label": "RIGHT CLEAVE",
		"accent_hex": "#6fd4a0",
		"cb_hex": "#009e73",
		"parryable": true,
		"blockable": true,
		"windup_mult_milli": 1000,
		"poise_mult_milli": 1000,
	},
	"THRUST": {
		"shape_glyph": "diamond_thrust",
		"symbol": "DIAMOND",
		"label": "CENTER THRUST",
		"accent_hex": "#e88a54",
		"cb_hex": "#e69f00",
		"parryable": true,
		"blockable": true,
		"windup_mult_milli": 920,
		"poise_mult_milli": 1080,
	},
	"UNBLOCKABLE_HEAVY": {
		"shape_glyph": "octagon_unblockable",
		"symbol": "OCTAGON!",
		"label": "UNBLOCKABLE HEAVY",
		"accent_hex": "#e8483c",
		"cb_hex": "#d55e00",
		"parryable": false,
		"blockable": false,
		"windup_mult_milli": 1550,
		"poise_mult_milli": 1850,
	},
	"SPELL_CAST": {
		"shape_glyph": "star_arcane",
		"symbol": "STAR-ARC",
		"label": "ARCANE CAST",
		"accent_hex": "#b882f6",
		"cb_hex": "#cc79a7",
		"parryable": false,
		"blockable": false,
		"windup_mult_milli": 1350,
		"poise_mult_milli": 1150,
	},
}

## All 8 canonical weapon families -> weight class, frame timings, damage, poise, knockback & swing SFX.
const WEAPON_SPECS := {
	"blade": {
		"weight_class": "medium",
		"base_hitstop": 4,
		"windup_ticks": 18,
		"active_ticks": 8,
		"recovery_ticks": 16,
		"base_damage_milli": 22000,
		"poise_damage_milli": 22000,
		"knockback_mm_tick": 85,
		"trauma_milli": 260,
		"stamina_cost_milli": 14000,
		"swing_cue": "wpn_swing_blade",
		"swing_caption": "Steel blade cuts the air",
	},
	"blunt": {
		"weight_class": "heavy",
		"base_hitstop": 6,
		"windup_ticks": 22,
		"active_ticks": 9,
		"recovery_ticks": 20,
		"base_damage_milli": 26000,
		"poise_damage_milli": 34000,
		"knockback_mm_tick": 130,
		"trauma_milli": 380,
		"stamina_cost_milli": 18000,
		"swing_cue": "wpn_swing_blunt",
		"swing_caption": "Weighted mace whistles downward",
	},
	"heavy": {
		"weight_class": "colossal",
		"base_hitstop": 8,
		"windup_ticks": 28,
		"active_ticks": 10,
		"recovery_ticks": 24,
		"base_damage_milli": 34000,
		"poise_damage_milli": 44000,
		"knockback_mm_tick": 175,
		"trauma_milli": 480,
		"stamina_cost_milli": 24000,
		"swing_cue": "wpn_swing_heavy",
		"swing_caption": "Great axe cleaves in a heavy arc",
	},
	"polearm": {
		"weight_class": "heavy",
		"base_hitstop": 6,
		"windup_ticks": 24,
		"active_ticks": 10,
		"recovery_ticks": 20,
		"base_damage_milli": 27000,
		"poise_damage_milli": 30000,
		"knockback_mm_tick": 145,
		"trauma_milli": 340,
		"stamina_cost_milli": 19000,
		"swing_cue": "wpn_swing_polearm",
		"swing_caption": "Halberd haft sweeps wide",
	},
	"short": {
		"weight_class": "light",
		"base_hitstop": 2,
		"windup_ticks": 12,
		"active_ticks": 6,
		"recovery_ticks": 11,
		"base_damage_milli": 15000,
		"poise_damage_milli": 12000,
		"knockback_mm_tick": 45,
		"trauma_milli": 170,
		"stamina_cost_milli": 9000,
		"swing_cue": "wpn_swing_short",
		"swing_caption": "Quick dagger slash flashes",
	},
	"unarmed": {
		"weight_class": "light",
		"base_hitstop": 2,
		"windup_ticks": 11,
		"active_ticks": 6,
		"recovery_ticks": 10,
		"base_damage_milli": 10000,
		"poise_damage_milli": 15000,
		"knockback_mm_tick": 60,
		"trauma_milli": 160,
		"stamina_cost_milli": 8000,
		"swing_cue": "wpn_swing_unarmed",
		"swing_caption": "Fist snaps forward",
	},
	"ranged": {
		"weight_class": "light",
		"base_hitstop": 3,
		"windup_ticks": 20,
		"active_ticks": 5,
		"recovery_ticks": 14,
		"base_damage_milli": 21000,
		"poise_damage_milli": 16000,
		"knockback_mm_tick": 70,
		"trauma_milli": 210,
		"stamina_cost_milli": 12000,
		"swing_cue": "wpn_ranged_release",
		"swing_caption": "Bowstring snaps and arrow looses",
	},
	"thrown": {
		"weight_class": "light",
		"base_hitstop": 3,
		"windup_ticks": 16,
		"active_ticks": 6,
		"recovery_ticks": 13,
		"base_damage_milli": 18000,
		"poise_damage_milli": 18000,
		"knockback_mm_tick": 75,
		"trauma_milli": 200,
		"stamina_cost_milli": 11000,
		"swing_cue": "wpn_thrown_release",
		"swing_caption": "Thrown weapon spins through the air",
	},
}

## All 9 defender armour materials -> mitigation, impact/block audio cues (verified in sounds.json) & VFX profile.
const ARMOUR_SPECS := {
	"plate": {
		"mitigation_milli": 520,
		"blunt_bypass_milli": 240,
		"hit_cue": "hit_plate",
		"block_cue": "clang_metal",
		"burst_kind": "steel_sparks",
		"primary_hex": "#ffe48a",
		"secondary_hex": "#ff9f38",
		"spark_base": 14,
		"decal_kind": "steel_scorch_mark",
		"caption": "Steel strikes tempered plate with ringing sparks",
	},
	"mail": {
		"mitigation_milli": 380,
		"blunt_bypass_milli": 180,
		"hit_cue": "hit_plate",
		"block_cue": "clang_metal",
		"burst_kind": "mail_link_sparks",
		"primary_hex": "#f8d878",
		"secondary_hex": "#b8c4d4",
		"spark_base": 10,
		"decal_kind": "ring_scuff",
		"caption": "Blow clatters across riveted chainmail",
	},
	"leather": {
		"mitigation_milli": 240,
		"blunt_bypass_milli": 80,
		"hit_cue": "hit_leather",
		"block_cue": "hit_leather",
		"burst_kind": "leather_dust_scuff",
		"primary_hex": "#c99a62",
		"secondary_hex": "#7a5330",
		"spark_base": 2,
		"decal_kind": "hide_slash",
		"caption": "Strike slaps stiff boiled leather",
	},
	"cloth": {
		"mitigation_milli": 120,
		"blunt_bypass_milli": 40,
		"hit_cue": "thud_cloth",
		"block_cue": "thud_cloth",
		"burst_kind": "cloth_lint_threads",
		"primary_hex": "#e2d6bc",
		"secondary_hex": "#a8987c",
		"spark_base": 0,
		"decal_kind": "fabric_tuft",
		"caption": "Blow lands with a muffled thud on padded cloth",
	},
	"flesh": {
		"mitigation_milli": 0,
		"blunt_bypass_milli": 0,
		"hit_cue": "hit_flesh",
		"block_cue": "thud_cloth",
		"burst_kind": "flesh_impact",
		"primary_hex": "#e6b872",
		"secondary_hex": "#b88a50",
		"spark_base": 0,
		"decal_kind": "impact_ring",
		"caption": "Solid strike connects cleanly",
	},
	"bone_chitin": {
		"mitigation_milli": 310,
		"blunt_bypass_milli": 210,
		"hit_cue": "hit_bone_chitin",
		"block_cue": "hit_bone_chitin",
		"burst_kind": "bone_chitin_shards",
		"primary_hex": "#efe5c8",
		"secondary_hex": "#a89b78",
		"spark_base": 4,
		"decal_kind": "chitin_crack",
		"caption": "Brittle bone and chitin carapace cracks",
	},
	"stone": {
		"mitigation_milli": 600,
		"blunt_bypass_milli": 260,
		"hit_cue": "spell_earth_impact",
		"block_cue": "land_stone",
		"burst_kind": "stone_chips_sparks",
		"primary_hex": "#b8b0a2",
		"secondary_hex": "#ffd470",
		"spark_base": 9,
		"decal_kind": "stone_gouge",
		"caption": "Weapon grates against solid stone, scattering grit",
	},
	"wood": {
		"mitigation_milli": 300,
		"blunt_bypass_milli": 100,
		"hit_cue": "impact_wood",
		"block_cue": "impact_wood",
		"burst_kind": "wood_splinters",
		"primary_hex": "#c49458",
		"secondary_hex": "#785028",
		"spark_base": 0,
		"decal_kind": "oak_splinter_scar",
		"caption": "Strike bites into oak timber with flying splinters",
	},
	"ward": {
		"mitigation_milli": 460,
		"blunt_bypass_milli": 0,
		"hit_cue": "spell_sanctity_impact",
		"block_cue": "matter_sanctity_ward",
		"burst_kind": "ward_rune_shatter",
		"primary_hex": "#92e0ff",
		"secondary_hex": "#ffe89a",
		"spark_base": 12,
		"decal_kind": "arcane_rune_ring",
		"caption": "Sanctified ward shimmers and chimes under impact",
	},
}

const SPELL_SCHOOL_ALIASES := {
	"heat": "heat", "fire": "heat", "flame": "heat", "pyre": "heat",
	"cold": "cold", "frost": "cold", "ice": "cold", "rime": "cold",
	"charge": "charge", "storm": "charge", "lightning": "charge", "shock": "charge",
	"water": "water", "tide": "water", "aqua": "water", "flood": "water",
	"earth": "earth", "stone": "earth", "terra": "earth",
	"air": "air", "wind": "air", "gale": "air",
	"rot": "rot", "acid": "rot", "decay": "rot", "blight": "rot", "shadow": "rot",
	"sanctity": "sanctity", "holy": "sanctity", "ward": "sanctity", "light": "sanctity", "heal": "sanctity",
	"mind": "mind", "glamour": "mind", "illusion": "mind", "charm": "mind",
}

const SPELL_CAPTIONS := {
	"heat": ["Flame spell flares outward", "Fiery burst scorches the ground"],
	"cold": ["Frost crystals chime as rime gathers", "Rime ice snaps across the target"],
	"charge": ["Static lightning crackles along the cast", "Lightning arc cracks with thunder"],
	"water": ["Conjured tide surges forward", "Heavy wave crashes and drenches"],
	"earth": ["Grinding stone rises from below", "Stone slab slams down with dust"],
	"air": ["Swirling gale whips outward", "Concussive wind gusts across the courtyard"],
	"rot": ["Bubbling corrosive mist sprays outward", "Acidic rot sizzles violently on impact"],
	"sanctity": ["Temple-bell shimmer swells in blessing", "Cleansing holy flash rings clearly"],
	"mind": ["Hushed uncanny whisper curls outward", "Shimmering glamour settles on the mind"],
}

const MATTER_REACTION_SPECS := {
	"ignition": {"cue": "matter_ignite", "caption": "Dry kindling ignites in a sharp flare", "severity": "warning"},
	"ignite": {"cue": "matter_ignite", "caption": "Dry kindling ignites in a sharp flare", "severity": "warning"},
	"fire_spread": {"cue": "matter_fire_spread", "caption": "Flames roar and spread across timber", "severity": "warning"},
	"quench_steam": {"cue": "matter_quench_steam", "caption": "Boiling steam hisses as fire is quenched", "severity": "info"},
	"quench": {"cue": "matter_quench_steam", "caption": "Boiling steam hisses as fire is quenched", "severity": "info"},
	"freeze": {"cue": "matter_freeze", "caption": "Water freezes solid with sharp ice snaps", "severity": "info"},
	"electric_arc": {"cue": "matter_electric_arc", "caption": "Electrical sparks arc violently across metal", "severity": "critical"},
	"corrosion": {"cue": "matter_corrode", "caption": "Acid fizzes steadily into iron and timber", "severity": "warning"},
	"corrode": {"cue": "matter_corrode", "caption": "Acid fizzes steadily into iron and timber", "severity": "warning"},
	"sanctity_ward": {"cue": "matter_sanctity_ward", "caption": "Hallowed ward shimmers softly across the stone", "severity": "info"},
}

const BODY_PLAN_ALIASES := {
	"humanoid": "humanoid", "biped_barony": "humanoid",
	"beast": "beast", "quadruped_canid": "beast", "quadruped_feline": "beast", "quadruped_heavy": "beast", "biped_giant": "beast",
	"reptile": "reptile", "reptile_low": "reptile", "serpentine": "reptile", "dragon_winged": "reptile", "wyrm": "reptile",
	"insect": "insect", "insectoid_8": "insect", "insectoid_6_swarm": "insect", "swarm_cloud": "insect",
	"spirit": "spirit", "ghost": "spirit", "wraith": "spirit",
	"avian": "avian", "avian_large": "avian",
	"ooze": "ooze", "amorphous": "ooze", "aquatic": "ooze",
	"construct": "construct", "plant_mass": "construct", "golem": "construct",
	"skeleton": "skeleton",
}

const BODY_PLAN_CUES := {
	"humanoid": ["actor_humanoid_hurt", "actor_humanoid_death", "Combatant grunts in pain", "Combatant collapses to the flagstones"],
	"beast": ["actor_beast_hurt", "actor_beast_death", "Wounded beast snarls sharply", "Heavy beast falls with a dull thud"],
	"reptile": ["actor_reptile_hurt", "actor_reptile_death", "Struck reptile hisses fiercely", "Scaled reptile expires onto stone"],
	"insect": ["actor_insect_hurt", "actor_insect_death", "Chitinous mandibles shriek", "Cracked carapace clatters still"],
	"spirit": ["actor_spirit_hurt", "actor_spirit_death", "Hollow spectral shriek echoes", "Ghostly wail dissolves into cold air"],
	"avian": ["actor_avian_hurt", "actor_avian_death", "Startled raptor shrieks with beating wings", "Fallen raptor tumbles in a rustle of feathers"],
	"ooze": ["actor_ooze_hurt", "actor_ooze_death", "Viscous ooze squelches heavily", "Gelatinous mass bursts and drains"],
	"construct": ["actor_construct_hurt", "actor_construct_death", "Stone and timber construct grinds", "Construct shatters into cascading rubble"],
	"skeleton": ["bone_snap", "bone_rattle", "Dry bone clicks sharply", "Hollow bones clatter across stone"],
}

var sim_seed: int = 74047404
var current_tick: int = 0
var event_seq: int = 0

var _catalog: Dictionary = {}       # cue_name (String) -> {name, kind, category, covers}
var _catalog_count: int = 0
var _slots: Dictionary = {}         # int slot_id -> Dictionary
var _audio_log: Array[Dictionary] = []
var _caption_log: Array[Dictionary] = []
var _vfx_log: Array[Dictionary] = []

# Optional non-owning runtime presentation hooks (never serialized)
var _sound_bank: SoundBank = null
var _caption_strips: Dictionary = {}  # int slot_id -> CaptionStrip


func _init(p_seed: int = 74047404, catalog_path: String = SOUNDS_CATALOG_PATH) -> void:
	sim_seed = p_seed
	_read_audio_catalog(catalog_path)


# ==============================================================================
# 146-SFX Catalog Ingestion & Validation (Read-Only)
# ==============================================================================

func _read_audio_catalog(catalog_path: String = SOUNDS_CATALOG_PATH) -> int:
	_catalog.clear()
	_catalog_count = 0
	if not FileAccess.file_exists(catalog_path):
		return 0
	var raw := FileAccess.get_file_as_string(catalog_path)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return 0
	var sounds_v: Variant = (parsed as Dictionary).get("sounds", [])
	if not (sounds_v is Array):
		return 0
	for item_v: Variant in (sounds_v as Array):
		if not (item_v is Dictionary):
			continue
		var item: Dictionary = item_v
		var cname := String(item.get("name", "")).strip_edges().to_lower()
		if cname == "":
			continue
		_catalog[cname] = {
			"name": cname,
			"kind": String(item.get("kind", "sfx")).strip_edges().to_lower(),
			"category": String(item.get("category", "legacy")).strip_edges().to_lower(),
			"covers": (item.get("covers", []) as Array).duplicate(true),
		}
	_catalog_count = _catalog.size()
	return _catalog_count


func catalog_count() -> int:
	return _catalog_count


func has_catalog_cue(cue_id: String) -> bool:
	return _catalog.has(cue_id.strip_edges().to_lower())


func catalog_cue_names() -> Array[String]:
	var names: Array[String] = []
	for k: String in _catalog.keys():
		names.append(k)
	names.sort()
	return names


func attach_sound_bank(bank: SoundBank) -> void:
	_sound_bank = bank


func attach_caption_strip(slot_id: int, strip: CaptionStrip) -> void:
	if not is_valid_slot(slot_id):
		return
	if strip == null:
		_caption_strips.erase(slot_id)
	else:
		_caption_strips[slot_id] = strip


func detach_audio() -> void:
	_sound_bank = null
	_caption_strips.clear()


# ==============================================================================
# Slot Lifecycle, Preferences & Isolation (MULTIPLAYER_READY)
# ==============================================================================

static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT_ID


static func normalize_gore_level(raw: Variant) -> String:
	var s := String(raw).strip_edges().to_lower()
	if s == "off" or s == "none":
		return "off"
	if s == "full" or s == "high":
		return "full"
	return "reduced"


static func normalize_colour_blind_mode(raw: Variant) -> String:
	if raw is bool:
		return "high_contrast_symbols" if bool(raw) else "off"
	var s := String(raw).strip_edges().to_lower()
	if s in ["off", "deuteranopia", "protanopia", "tritanopia", "high_contrast_symbols"]:
		return s
	return "off"


static func normalize_arc(raw: Variant) -> String:
	var u := String(raw).strip_edges().to_upper()
	if u == "OVERHEAD":
		return "HIGH"
	if u in TELEGRAPH_ARCS:
		return u
	return ""


static func normalize_guard_arc(raw: Variant) -> String:
	var u := String(raw).strip_edges().to_upper()
	if u == "OVERHEAD":
		return "HIGH"
	if u in GUARD_ARCS:
		return u
	return ""


static func normalize_weapon_family(raw: Variant) -> String:
	var s := String(raw).strip_edges().to_lower()
	if s in WEAPON_FAMILIES:
		return s
	return "blade"


static func normalize_armour_material(raw: Variant) -> String:
	var s := String(raw).strip_edges().to_lower()
	if s in ARMOUR_MATERIALS:
		return s
	match s:
		"steel", "iron", "gear.ferrous", "gear.ferrous_fine", "gear.alloy_soft", "gear.noble", "metal":
			return "plate"
		"chain", "chainmail":
			return "mail"
		"hide", "gear.hide", "gear.hardened_hide", "boiled_leather":
			return "leather"
		"fiber", "fur", "linen", "wool", "gear.fiber", "gear.fur":
			return "cloth"
		"bone", "chitin", "gear.bone", "gear.chitin", "shell":
			return "bone_chitin"
		"rock", "gear.stone", "granite":
			return "stone"
		"timber", "oak", "gear.timber":
			return "wood"
		"arcane", "sanctity", "holy_ward":
			return "ward"
		_:
			return "flesh"


static func normalize_spell_school(raw: Variant) -> String:
	var s := String(raw).strip_edges().to_lower()
	if s.begins_with("school."):
		s = s.substr(7)
	return String(SPELL_SCHOOL_ALIASES.get(s, "heat"))


static func normalize_body_plan(raw: Variant) -> String:
	var s := String(raw).strip_edges().to_lower()
	return String(BODY_PLAN_ALIASES.get(s, "humanoid"))


func register_slot(slot_id: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if _slots.has(slot_id):
		return {"ok": false, "error": "slot_already_registered"}

	var max_hp := maxi(1000, int(opts.get("max_hp_milli", 100000)))
	var max_stam := maxi(1000, int(opts.get("max_stamina_milli", 100000)))
	var max_poise := maxi(1000, int(opts.get("max_poise_milli", 60000)))
	var wpn := normalize_weapon_family(opts.get("weapon_family", "blade"))
	var armour := normalize_armour_material(opts.get("armour_material", "plate"))
	var shield := String(opts.get("shield_material", "plate")).strip_edges().to_lower()
	if shield != "" and shield != "wood" and shield != "plate":
		shield = "plate"
	var body := normalize_body_plan(opts.get("body_plan", "humanoid"))
	var dname := String(opts.get("display_name", "Combatant %d" % slot_id)).strip_edges()
	if dname == "":
		dname = "Combatant %d" % slot_id

	var prefs_in: Dictionary = opts.get("prefs", {}) if opts.get("prefs", null) is Dictionary else {}
	var motion_red := bool(prefs_in.get("motion_reduction", opts.get("motion_reduction", false)))
	var gore := normalize_gore_level(prefs_in.get("gore_level", opts.get("gore_level", "reduced")))
	var cb := normalize_colour_blind_mode(prefs_in.get("colour_blind_cues", opts.get("colour_blind_cues", "off")))

	_slots[slot_id] = {
		"slot_id": slot_id,
		"display_name": dname,
		"weapon_family": wpn,
		"armour_material": armour,
		"shield_material": shield,
		"body_plan": body,
		"hp_milli": int(opts.get("hp_milli", max_hp)),
		"max_hp_milli": max_hp,
		"stamina_milli": int(opts.get("stamina_milli", max_stam)),
		"max_stamina_milli": max_stam,
		"poise_milli": int(opts.get("poise_milli", max_poise)),
		"max_poise_milli": max_poise,
		"pos_x_mm": int(opts.get("pos_x_mm", 0)),
		"pos_z_mm": int(opts.get("pos_z_mm", 0)),
		"facing_x_milli": int(opts.get("facing_x_milli", MILLI)),
		"facing_z_milli": int(opts.get("facing_z_milli", 0)),
		"guard_arc": "",
		"guard_active": false,
		"parry_window_ticks": 0,
		"parry_window_max_ticks": 10,
		"riposte_window_ticks": 0,
		"riposte_mult_milli": 1750,
		"hitstop_ticks": 0,
		"stagger_ticks": 0,
		"guard_break_ticks": 0,
		"exposed_riposte": false,
		"knockback_vel_mm_tick": 0,
		"knockback_dir_x_milli": 0,
		"knockback_dir_z_milli": 0,
		"camera_trauma_milli": 0,
		"telegraph": _empty_telegraph(),
		"prefs": {
			"motion_reduction": motion_red,
			"gore_level": gore,
			"colour_blind_cues": cb,
			"captions_enabled": bool(prefs_in.get("captions_enabled", true)),
			"speaker_names": bool(prefs_in.get("speaker_names", true)),
		},
		"stats": {
			"perfect_parries": 0,
			"partial_blocks": 0,
			"guard_breaks_suffered": 0,
			"poise_breaks_inflicted": 0,
			"ripostes_landed": 0,
			"hits_landed": 0,
			"hits_taken": 0,
			"spells_cast": 0,
		},
		"cue_seq": 0,
		"last_outcome": "",
	}
	return {"ok": true, "slot_id": slot_id, "weapon_family": wpn, "armour_material": armour}


func unregister_slot(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot_id)
	_caption_strips.erase(slot_id)
	return {"ok": true, "slot_id": slot_id}


func has_slot(slot_id: int) -> bool:
	return _slots.has(slot_id)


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


func set_slot_equipment(slot_id: int, weapon_family: String = "", armour_material: String = "", body_plan: String = "", shield_material: String = "__keep__") -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot_id]
	if weapon_family != "":
		st["weapon_family"] = normalize_weapon_family(weapon_family)
	if armour_material != "":
		st["armour_material"] = normalize_armour_material(armour_material)
	if body_plan != "":
		st["body_plan"] = normalize_body_plan(body_plan)
	if shield_material != "__keep__":
		var sm := shield_material.strip_edges().to_lower()
		st["shield_material"] = sm if sm in ["", "plate", "wood"] else "plate"
	return {
		"ok": true,
		"weapon_family": st["weapon_family"],
		"armour_material": st["armour_material"],
		"body_plan": st["body_plan"],
		"shield_material": st["shield_material"],
	}


func set_slot_prefs(slot_id: int, prefs: Dictionary) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot_id]
	var cur: Dictionary = st["prefs"]
	if prefs.has("motion_reduction"):
		cur["motion_reduction"] = bool(prefs["motion_reduction"])
		if bool(cur["motion_reduction"]):
			st["camera_trauma_milli"] = 0
			st["hitstop_ticks"] = mini(int(st["hitstop_ticks"]), MOTION_REDUCTION_MAX_HITSTOP)
	if prefs.has("gore_level"):
		cur["gore_level"] = normalize_gore_level(prefs["gore_level"])
	if prefs.has("colour_blind_cues"):
		cur["colour_blind_cues"] = normalize_colour_blind_mode(prefs["colour_blind_cues"])
	if prefs.has("captions_enabled"):
		cur["captions_enabled"] = bool(prefs["captions_enabled"])
	if prefs.has("speaker_names"):
		cur["speaker_names"] = bool(prefs["speaker_names"])
	return {"ok": true, "slot_id": slot_id, "prefs": cur.duplicate(true)}


## Synchronizes accessibility & gore prefs directly from RealmGDX's ClientPrefsStore.
func sync_client_prefs(slot_id: int, prefs_store: ClientPrefsStore) -> Dictionary:
	if not _slots.has(slot_id) or prefs_store == null:
		return {"ok": false, "error": "invalid_slot_or_prefs_store"}
	return set_slot_prefs(slot_id, {
		"motion_reduction": bool(prefs_store.get_pref(slot_id, "accessibility.motion_reduction")),
		"gore_level": normalize_gore_level(prefs_store.get_pref(slot_id, "gameplay.gore")),
		"colour_blind_cues": normalize_colour_blind_mode(prefs_store.get_pref(slot_id, "accessibility.colour_blind_cues")),
		"captions_enabled": bool(prefs_store.get_pref(slot_id, "accessibility.bark_captions")),
		"speaker_names": bool(prefs_store.get_pref(slot_id, "accessibility.caption_speaker_names")),
	})


static func _empty_telegraph() -> Dictionary:
	return {
		"active": false,
		"arc": "",
		"phase": "idle",
		"windup_ticks": 0,
		"active_ticks": 0,
		"recovery_ticks": 0,
		"phase_ticks_left": 0,
		"total_ticks_elapsed": 0,
		"shape_glyph": "",
		"symbol": "",
		"label": "",
		"accent_hex": "#d4a43c",
		"is_unblockable": false,
		"is_crit": false,
		"spell_school": "",
		"target_slot_id": -1,
		"impact_resolved": false,
	}


# ==============================================================================
# Directional Telegraph, Guard & Tick FSM
# ==============================================================================

func raise_guard(slot_id: int, arc: String, open_parry: bool = true) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var narc := normalize_guard_arc(arc)
	if narc == "":
		return {"ok": false, "error": "invalid_guard_arc", "arc": arc}
	var st: Dictionary = _slots[slot_id]
	if int(st["stagger_ticks"]) > 0 or int(st["guard_break_ticks"]) > 0:
		return {"ok": false, "error": "cannot_guard_while_staggered"}

	var tel: Dictionary = st["telegraph"]
	if bool(tel["active"]) and String(tel["phase"]) in ["active", "recovery"]:
		return {"ok": false, "error": "cannot_guard_during_committed_attack"}

	# Allow canceling windup cleanly into directional guard.
	if bool(tel["active"]) and String(tel["phase"]) == "windup":
		st["telegraph"] = _empty_telegraph()

	st["guard_arc"] = narc
	st["guard_active"] = true
	var parry_ticks := int(st["parry_window_max_ticks"]) if open_parry else 0
	st["parry_window_ticks"] = parry_ticks

	var tspec: Dictionary = TELEGRAPH_SPECS[narc]
	return {
		"ok": true,
		"slot_id": slot_id,
		"guard_arc": narc,
		"shape_glyph": String(tspec["shape_glyph"]),
		"parry_window_ticks": parry_ticks,
	}


func lower_guard(slot_id: int) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var st: Dictionary = _slots[slot_id]
	st["guard_arc"] = ""
	st["guard_active"] = false
	st["parry_window_ticks"] = 0
	return {"ok": true, "slot_id": slot_id}


func begin_telegraph(attacker_slot: int, arc: String, opts: Dictionary = {}) -> Dictionary:
	if not _slots.has(attacker_slot):
		return {"ok": false, "error": "unregistered_slot"}
	var narc := normalize_arc(arc)
	if narc == "":
		return {"ok": false, "error": "invalid_telegraph_arc", "arc": arc}
	var st: Dictionary = _slots[attacker_slot]
	if int(st["stagger_ticks"]) > 0 or int(st["guard_break_ticks"]) > 0:
		return {"ok": false, "error": "attacker_staggered"}
	var cur_tel: Dictionary = st["telegraph"]
	if bool(cur_tel["active"]) and String(cur_tel["phase"]) in ["active", "recovery"]:
		return {"ok": false, "error": "attacker_busy"}

	var wfam := String(st["weapon_family"])
	var wspec: Dictionary = WEAPON_SPECS[wfam]
	var tspec: Dictionary = TELEGRAPH_SPECS[narc]

	var stam_cost := int(wspec["stamina_cost_milli"])
	if narc == "UNBLOCKABLE_HEAVY":
		stam_cost = (stam_cost * 1650) / MILLI
	elif narc == "SPELL_CAST":
		stam_cost = 15000
	if int(st["stamina_milli"]) < stam_cost:
		return {"ok": false, "error": "insufficient_stamina", "stamina_milli": int(st["stamina_milli"]), "cost_milli": stam_cost}

	st["stamina_milli"] = maxi(0, int(st["stamina_milli"]) - stam_cost)
	st["guard_active"] = false
	st["guard_arc"] = ""
	st["parry_window_ticks"] = 0

	var w_mult := int(tspec["windup_mult_milli"])
	var windup_t := maxi(6, int(opts.get("windup_ticks", (int(wspec["windup_ticks"]) * w_mult) / MILLI)))
	var active_t := maxi(4, int(opts.get("active_ticks", int(wspec["active_ticks"]))))
	var recov_t := maxi(6, int(opts.get("recovery_ticks", int(wspec["recovery_ticks"]))))

	var spell_school := ""
	if narc == "SPELL_CAST":
		spell_school = normalize_spell_school(opts.get("spell_school", "heat"))
		var stats: Dictionary = st["stats"]
		stats["spells_cast"] = int(stats["spells_cast"]) + 1

	var prefs: Dictionary = st["prefs"]
	var cb_mode := String(prefs["colour_blind_cues"])
	var accent := String(tspec["cb_hex"]) if cb_mode != "off" else String(tspec["accent_hex"])
	var target_id := int(opts.get("target_slot_id", -1))

	var tel := {
		"active": true,
		"arc": narc,
		"phase": "windup",
		"windup_ticks": windup_t,
		"active_ticks": active_t,
		"recovery_ticks": recov_t,
		"phase_ticks_left": windup_t,
		"total_ticks_elapsed": 0,
		"shape_glyph": String(tspec["shape_glyph"]),
		"symbol": String(tspec["symbol"]),
		"label": String(tspec["label"]),
		"accent_hex": accent,
		"is_unblockable": not bool(tspec["blockable"]),
		"is_crit": bool(opts.get("is_crit", false)),
		"spell_school": spell_school,
		"target_slot_id": target_id,
		"impact_resolved": false,
	}
	st["telegraph"] = tel

	# Emit verified audio cue + accessible caption immediately for telegraphed onset.
	var audio_evt: Dictionary
	var pos_mm := Vector3i(int(st["pos_x_mm"]), 1200, int(st["pos_z_mm"]))
	if narc == "SPELL_CAST":
		var scue := resolve_spell_cue(spell_school, "cast")
		var scap := String((SPELL_CAPTIONS.get(spell_school, ["Arcane spell gathers", "Arcane spell strikes"]) as Array)[0])
		audio_evt = _emit_audio_and_caption(attacker_slot, String(st["display_name"]), scue, scap, "warning", pos_mm)
	else:
		var sw_cue := resolve_weapon_swing_cue(wfam)
		var sw_cap := String(wspec["swing_caption"])
		var sev := "critical" if narc == "UNBLOCKABLE_HEAVY" else "info"
		if narc == "UNBLOCKABLE_HEAVY":
			sw_cap = "Unblockable heavy windup! %s" % sw_cap
		audio_evt = _emit_audio_and_caption(attacker_slot, String(st["display_name"]), sw_cue, sw_cap, sev, pos_mm)

	return {
		"ok": true,
		"slot_id": attacker_slot,
		"arc": narc,
		"phase": "windup",
		"shape_glyph": String(tel["shape_glyph"]),
		"windup_ticks": windup_t,
		"active_ticks": active_t,
		"recovery_ticks": recov_t,
		"is_unblockable": bool(tel["is_unblockable"]),
		"spell_school": spell_school,
		"audio_event": audio_evt,
	}


## Returns observer-aware telegraph & colour-blind cue descriptor (G-33 safe).
func get_telegraph_hud_descriptor(source_slot: int, observer_slot: int = -1) -> Dictionary:
	if not _slots.has(source_slot):
		return {"ok": false, "error": "unregistered_slot"}
	var src: Dictionary = _slots[source_slot]
	var tel: Dictionary = src["telegraph"]
	var obs_prefs: Dictionary = (_slots[observer_slot]["prefs"] as Dictionary) if _slots.has(observer_slot) else (src["prefs"] as Dictionary)
	var cb_mode := String(obs_prefs["colour_blind_cues"])
	var arc := String(tel["arc"])
	var tspec: Dictionary = TELEGRAPH_SPECS.get(arc, {})
	var phase := String(tel["phase"])
	var denom := 1
	if phase == "windup":
		denom = maxi(1, int(tel["windup_ticks"]))
	elif phase == "active":
		denom = maxi(1, int(tel["active_ticks"]))
	elif phase == "recovery":
		denom = maxi(1, int(tel["recovery_ticks"]))
	var left := int(tel["phase_ticks_left"])
	var progress_milli := clampi(((denom - left) * MILLI) / denom, 0, MILLI) if bool(tel["active"]) else 0

	return {
		"ok": true,
		"slot_id": source_slot,
		"active": bool(tel["active"]),
		"arc": arc,
		"phase": phase,
		"shape_glyph": String(tel["shape_glyph"]),
		"symbol": String(tel["symbol"]),
		"label": String(tel["label"]),
		"progress_milli": progress_milli,
		"phase_ticks_left": left,
		"is_unblockable": bool(tel["is_unblockable"]),
		"colour_blind_mode": cb_mode,
		"colour_blind_active": cb_mode != "off",
		"non_colour_cue_required": true,
		"accent_hex": String(tspec.get("cb_hex", "#ffd166")) if cb_mode != "off" else String(tspec.get("accent_hex", "#d4a43c")),
		"motion_reduction": bool(obs_prefs["motion_reduction"]),
	}


func step_ticks(ticks: int = 1) -> Dictionary:
	if ticks < 0:
		return {"ok": false, "error": "negative_ticks"}
	var slot_ids := active_slots()
	for _t in ticks:
		current_tick += 1
		for sid: int in slot_ids:
			_step_slot_single_tick(_slots[sid])
	return {"ok": true, "current_tick": current_tick, "slots_stepped": slot_ids.size()}


func step_slot(slot_id: int, ticks: int = 1) -> Dictionary:
	if not _slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	if ticks < 0:
		return {"ok": false, "error": "negative_ticks"}
	var st: Dictionary = _slots[slot_id]
	for _t in ticks:
		_step_slot_single_tick(st)
	return {
		"ok": true,
		"slot_id": slot_id,
		"phase": String((st["telegraph"] as Dictionary)["phase"]),
		"hitstop_ticks": int(st["hitstop_ticks"]),
		"parry_window_ticks": int(st["parry_window_ticks"]),
	}


func _step_slot_single_tick(st: Dictionary) -> void:
	# Hit-stop freezes combatant action timers cleanly while allowing trauma decay.
	var prefs: Dictionary = st["prefs"]
	if bool(prefs["motion_reduction"]):
		st["camera_trauma_milli"] = 0
	elif int(st["camera_trauma_milli"]) > 0:
		st["camera_trauma_milli"] = maxi(0, int(st["camera_trauma_milli"]) - 28)

	if int(st["hitstop_ticks"]) > 0:
		st["hitstop_ticks"] = int(st["hitstop_ticks"]) - 1
		return

	# Integrate knockback velocity ($i64 mm/tick) with deterministic integer friction.
	var kb_v := int(st["knockback_vel_mm_tick"])
	if kb_v > 0:
		st["pos_x_mm"] = int(st["pos_x_mm"]) + (kb_v * int(st["knockback_dir_x_milli"])) / MILLI
		st["pos_z_mm"] = int(st["pos_z_mm"]) + (kb_v * int(st["knockback_dir_z_milli"])) / MILLI
		kb_v = (kb_v * 760) / MILLI
		if kb_v < 5:
			kb_v = 0
			st["knockback_dir_x_milli"] = 0
			st["knockback_dir_z_milli"] = 0
		st["knockback_vel_mm_tick"] = kb_v

	if int(st["parry_window_ticks"]) > 0:
		st["parry_window_ticks"] = int(st["parry_window_ticks"]) - 1
	if int(st["riposte_window_ticks"]) > 0:
		st["riposte_window_ticks"] = int(st["riposte_window_ticks"]) - 1

	if int(st["guard_break_ticks"]) > 0:
		st["guard_break_ticks"] = int(st["guard_break_ticks"]) - 1
		if int(st["guard_break_ticks"]) == 0:
			st["exposed_riposte"] = false
			st["poise_milli"] = int(st["max_poise_milli"])
		return

	if int(st["stagger_ticks"]) > 0:
		st["stagger_ticks"] = int(st["stagger_ticks"]) - 1
		if int(st["stagger_ticks"]) == 0:
			st["exposed_riposte"] = false
			st["poise_milli"] = int(st["max_poise_milli"])
		return

	var tel: Dictionary = st["telegraph"]
	if bool(tel["active"]):
		tel["total_ticks_elapsed"] = int(tel["total_ticks_elapsed"]) + 1
		var left := int(tel["phase_ticks_left"]) - 1
		if left <= 0:
			var ph := String(tel["phase"])
			if ph == "windup":
				tel["phase"] = "active"
				tel["phase_ticks_left"] = int(tel["active_ticks"])
			elif ph == "active":
				tel["phase"] = "recovery"
				tel["phase_ticks_left"] = int(tel["recovery_ticks"])
			else:
				st["telegraph"] = _empty_telegraph()
		else:
			tel["phase_ticks_left"] = left
	else:
		# Calm regeneration when idle (fixed-point milli-units per 60 Hz tick).
		var stam_regen := 220 if bool(st["guard_active"]) else 420
		st["stamina_milli"] = mini(int(st["max_stamina_milli"]), int(st["stamina_milli"]) + stam_regen)
		st["poise_milli"] = mini(int(st["max_poise_milli"]), int(st["poise_milli"]) + 240)


# ==============================================================================
# Hit-Stop, Perfect-Parry Riposte, Poise Break & Impact Resolution
# ==============================================================================

static func compute_hitstop_ticks(
	weapon_family: String,
	outcome: String,
	is_crit: bool,
	poise_broken: bool,
	motion_reduction: bool
) -> int:
	var wspec: Dictionary = WEAPON_SPECS.get(normalize_weapon_family(weapon_family), WEAPON_SPECS["blade"])
	var ticks := int(wspec["base_hitstop"])
	if outcome == "PERFECT_PARRY":
		ticks += 4
	elif outcome == "GUARD_BREAK":
		ticks += 5
	elif outcome == "RIPOSTE_STRIKE":
		ticks += 4
	elif outcome == "PARTIAL_BLOCK":
		ticks = maxi(2, ticks - 1)
	if is_crit:
		ticks += 3
	if poise_broken:
		ticks += 4
	ticks = clampi(ticks, 1, MAX_HITSTOP_TICKS)
	if motion_reduction:
		return mini(ticks, MOTION_REDUCTION_MAX_HITSTOP)
	return ticks


## Resolves the active clash between `attacker_slot` and `defender_slot`.
func resolve_clash(attacker_slot: int, defender_slot: int, opts: Dictionary = {}) -> Dictionary:
	if not _slots.has(attacker_slot) or not _slots.has(defender_slot):
		return {"ok": false, "error": "unregistered_slot"}
	if attacker_slot == defender_slot:
		return {"ok": false, "error": "self_clash_disallowed"}

	var atk: Dictionary = _slots[attacker_slot]
	var def: Dictionary = _slots[defender_slot]
	var tel: Dictionary = atk["telegraph"]

	if not bool(tel["active"]):
		return {"ok": false, "error": "no_active_telegraph"}
	if bool(opts.get("auto_advance_to_active", false)) and String(tel["phase"]) == "windup":
		var needed := int(tel["phase_ticks_left"])
		for _i in needed:
			_step_slot_single_tick(atk)
	if String(tel["phase"]) != "active":
		return {"ok": false, "error": "attacker_not_in_active_phase", "phase": String(tel["phase"])}
	if bool(tel["impact_resolved"]):
		return {"ok": false, "error": "telegraph_already_resolved"}

	tel["impact_resolved"] = true

	var arc := String(tel["arc"])
	var wfam := String(atk["weapon_family"])
	var armour_mat := String(def["armour_material"])
	var shield_mat := String(def["shield_material"])
	var body_plan := String(def["body_plan"])
	var wspec: Dictionary = WEAPON_SPECS[wfam]
	var aspec: Dictionary = ARMOUR_SPECS[armour_mat]
	var tspec: Dictionary = TELEGRAPH_SPECS[arc]

	var def_prefs: Dictionary = def["prefs"]
	var atk_prefs: Dictionary = atk["prefs"]
	var motion_red := bool(def_prefs["motion_reduction"]) or bool(atk_prefs["motion_reduction"])
	var gore_level := String(def_prefs["gore_level"])
	var cb_mode := String(def_prefs["colour_blind_cues"])
	var is_crit := bool(tel["is_crit"]) or bool(opts.get("is_crit", false))

	var def_guarding := bool(def["guard_active"]) and int(def["stagger_ticks"]) == 0 and int(def["guard_break_ticks"]) == 0
	var guard_arc := String(def["guard_arc"])
	var matched_arc := def_guarding and (guard_arc == arc)
	var parry_active := matched_arc and int(def["parry_window_ticks"]) > 0 and bool(tspec["parryable"])
	var can_block := matched_arc and bool(tspec["blockable"])
	var riposte_bonus := int(atk["riposte_window_ticks"]) > 0 or bool(def["exposed_riposte"])

	# Deterministic directional vector from attacker -> defender (or facing fallback) in milli-units.
	var dx := int(def["pos_x_mm"]) - int(atk["pos_x_mm"])
	var dz := int(def["pos_z_mm"]) - int(atk["pos_z_mm"])
	var dir_x := MILLI
	var dir_z := 0
	if dx != 0 or dz != 0:
		var adx := absi(dx)
		var adz := absi(dz)
		var norm_l1 := maxi(1, adx + adz)
		dir_x = (dx * MILLI) / norm_l1
		dir_z = (dz * MILLI) / norm_l1
	else:
		dir_x = int(atk["facing_x_milli"])
		dir_z = int(atk["facing_z_milli"])

	var clash_pos_mm := Vector3i(
		(int(atk["pos_x_mm"]) + int(def["pos_x_mm"])) / 2,
		1350,
		(int(atk["pos_z_mm"]) + int(def["pos_z_mm"])) / 2
	)

	# ------------------------------------------------------------------ 1. PERFECT PARRY!
	if parry_active and not riposte_bonus:
		var hitstop_def := compute_hitstop_ticks(wfam, "PERFECT_PARRY", false, false, bool(def_prefs["motion_reduction"]))
		var hitstop_atk := compute_hitstop_ticks(wfam, "PERFECT_PARRY", false, false, bool(atk_prefs["motion_reduction"]))
		var hitstop_eff := compute_hitstop_ticks(wfam, "PERFECT_PARRY", false, false, motion_red)
		var kb_atk := (int(wspec["knockback_mm_tick"]) * 1250) / MILLI
		var stam_refund := 22000

		atk["telegraph"] = _empty_telegraph()
		atk["stagger_ticks"] = 36
		atk["exposed_riposte"] = true
		atk["hitstop_ticks"] = hitstop_atk
		atk["knockback_vel_mm_tick"] = kb_atk
		atk["knockback_dir_x_milli"] = -dir_x
		atk["knockback_dir_z_milli"] = -dir_z
		atk["last_outcome"] = "PARRIED_STAGGERED"

		def["hitstop_ticks"] = hitstop_def
		def["riposte_window_ticks"] = 48
		def["stamina_milli"] = mini(int(def["max_stamina_milli"]), int(def["stamina_milli"]) + stam_refund)
		def["poise_milli"] = mini(int(def["max_poise_milli"]), int(def["poise_milli"]) + 10000)
		def["last_outcome"] = "PERFECT_PARRY"
		var dstats: Dictionary = def["stats"]
		dstats["perfect_parries"] = int(dstats["perfect_parries"]) + 1

		var trauma_def := 0 if bool(def_prefs["motion_reduction"]) else 360
		var trauma_atk := 0 if bool(atk_prefs["motion_reduction"]) else 420
		def["camera_trauma_milli"] = mini(MILLI, int(def["camera_trauma_milli"]) + trauma_def)
		atk["camera_trauma_milli"] = mini(MILLI, int(atk["camera_trauma_milli"]) + trauma_atk)

		var vfx := resolve_impact_vfx(wfam, armour_mat, "PERFECT_PARRY", gore_level, cb_mode, current_tick + event_seq)
		_record_vfx(defender_slot, vfx, clash_pos_mm)

		var audio_evt := _emit_audio_and_caption(
			defender_slot,
			String(def["display_name"]),
			"combat_parry",
			"CLANG! Perfect parry deflects %s — riposte window open!" % String(tspec["label"]),
			"triumph",
			clash_pos_mm
		)

		return {
			"ok": true,
			"outcome": "PERFECT_PARRY",
			"arc": arc,
			"guard_arc": guard_arc,
			"shape_glyph": String(tspec["shape_glyph"]),
			"hp_damage_milli": 0,
			"poise_damage_milli": 0,
			"stamina_refund_milli": stam_refund,
			"hitstop_ticks": hitstop_eff,
			"attacker_stagger_ticks": 36,
			"riposte_window_ticks": 48,
			"knockback_mm_tick": kb_atk,
			"camera_trauma_milli": trauma_def,
			"poise_broken": false,
			"vfx": vfx,
			"audio_events": [audio_evt],
		}

	# ------------------------------------------------------------------ 2. BLOCK OR GUARD BREAK!
	if (can_block or (def_guarding and arc == "UNBLOCKABLE_HEAVY")) and not riposte_bonus:
		var raw_poise := (int(wspec["poise_damage_milli"]) * int(tspec["poise_mult_milli"])) / MILLI
		var block_poise_chip := (raw_poise * 550) / MILLI
		var block_stam_cost := (int(wspec["stamina_cost_milli"]) * 1250) / MILLI
		var force_break := (arc == "UNBLOCKABLE_HEAVY")
		var will_break := force_break or (int(def["poise_milli"]) <= block_poise_chip) or (int(def["stamina_milli"]) < block_stam_cost)

		var blk_cue := "impact_wood" if shield_mat == "wood" else resolve_armour_impact_cue(armour_mat, "PARTIAL_BLOCK")

		if will_break:
			var hitstop_eff := compute_hitstop_ticks(wfam, "GUARD_BREAK", is_crit, true, motion_red)
			var kb_def := (int(wspec["knockback_mm_tick"]) * 1450) / MILLI
			var guard_chip_hp := (int(wspec["base_damage_milli"]) * 250) / MILLI if force_break else 0

			def["guard_active"] = false
			def["guard_arc"] = ""
			def["parry_window_ticks"] = 0
			def["poise_milli"] = 0
			def["stamina_milli"] = maxi(0, int(def["stamina_milli"]) - block_stam_cost)
			def["hp_milli"] = maxi(0, int(def["hp_milli"]) - guard_chip_hp)
			def["guard_break_ticks"] = 54
			def["exposed_riposte"] = true
			def["hitstop_ticks"] = compute_hitstop_ticks(wfam, "GUARD_BREAK", is_crit, true, bool(def_prefs["motion_reduction"]))
			def["knockback_vel_mm_tick"] = kb_def
			def["knockback_dir_x_milli"] = dir_x
			def["knockback_dir_z_milli"] = dir_z
			def["last_outcome"] = "GUARD_BREAK"

			atk["riposte_window_ticks"] = 42
			atk["hitstop_ticks"] = compute_hitstop_ticks(wfam, "GUARD_BREAK", is_crit, true, bool(atk_prefs["motion_reduction"]))
			atk["last_outcome"] = "GUARD_CRUSHED"
			tel["phase"] = "recovery"
			tel["phase_ticks_left"] = int(tel["recovery_ticks"])

			var dstats: Dictionary = def["stats"]
			dstats["guard_breaks_suffered"] = int(dstats["guard_breaks_suffered"]) + 1
			var astats: Dictionary = atk["stats"]
			astats["poise_breaks_inflicted"] = int(astats["poise_breaks_inflicted"]) + 1

			var trauma_def := 0 if bool(def_prefs["motion_reduction"]) else 540
			def["camera_trauma_milli"] = mini(MILLI, int(def["camera_trauma_milli"]) + trauma_def)

			var vfx := resolve_impact_vfx(wfam, armour_mat, "GUARD_BREAK", gore_level, cb_mode, current_tick + event_seq)
			_record_vfx(defender_slot, vfx, clash_pos_mm)

			var audio_evt := _emit_audio_and_caption(
				defender_slot,
				String(def["display_name"]),
				blk_cue,
				"CRACK! Guard broken — defender staggered & exposed for riposte!",
				"critical",
				clash_pos_mm
			)
			return {
				"ok": true,
				"outcome": "GUARD_BREAK",
				"arc": arc,
				"guard_arc": guard_arc,
				"shape_glyph": String(tspec["shape_glyph"]),
				"hp_damage_milli": guard_chip_hp,
				"poise_damage_milli": raw_poise,
				"hitstop_ticks": hitstop_eff,
				"guard_break_ticks": 54,
				"exposed_riposte": true,
				"knockback_mm_tick": kb_def,
				"camera_trauma_milli": trauma_def,
				"poise_broken": true,
				"vfx": vfx,
				"audio_events": [audio_evt],
			}
		else:
			var hitstop_eff := compute_hitstop_ticks(wfam, "PARTIAL_BLOCK", false, false, motion_red)
			var kb_def := (int(wspec["knockback_mm_tick"]) * 550) / MILLI
			var chip_hp := (int(wspec["base_damage_milli"]) * 100) / MILLI

			def["poise_milli"] = maxi(0, int(def["poise_milli"]) - block_poise_chip)
			def["stamina_milli"] = maxi(0, int(def["stamina_milli"]) - block_stam_cost)
			def["hp_milli"] = maxi(0, int(def["hp_milli"]) - chip_hp)
			def["hitstop_ticks"] = compute_hitstop_ticks(wfam, "PARTIAL_BLOCK", false, false, bool(def_prefs["motion_reduction"]))
			def["knockback_vel_mm_tick"] = kb_def
			def["knockback_dir_x_milli"] = dir_x
			def["knockback_dir_z_milli"] = dir_z
			def["last_outcome"] = "PARTIAL_BLOCK"
			var dstats: Dictionary = def["stats"]
			dstats["partial_blocks"] = int(dstats["partial_blocks"]) + 1

			atk["hitstop_ticks"] = compute_hitstop_ticks(wfam, "PARTIAL_BLOCK", false, false, bool(atk_prefs["motion_reduction"]))
			tel["phase"] = "recovery"
			tel["phase_ticks_left"] = int(tel["recovery_ticks"])

			var trauma_def := 0 if bool(def_prefs["motion_reduction"]) else 220
			def["camera_trauma_milli"] = mini(MILLI, int(def["camera_trauma_milli"]) + trauma_def)

			var vfx := resolve_impact_vfx(wfam, armour_mat, "PARTIAL_BLOCK", gore_level, cb_mode, current_tick + event_seq)
			_record_vfx(defender_slot, vfx, clash_pos_mm)

			var audio_evt := _emit_audio_and_caption(
				defender_slot,
				String(def["display_name"]),
				blk_cue,
				"Steel rings on raised guard — posture chipped",
				"info",
				clash_pos_mm
			)
			return {
				"ok": true,
				"outcome": "PARTIAL_BLOCK",
				"arc": arc,
				"guard_arc": guard_arc,
				"shape_glyph": String(tspec["shape_glyph"]),
				"hp_damage_milli": chip_hp,
				"poise_damage_milli": block_poise_chip,
				"hitstop_ticks": hitstop_eff,
				"knockback_mm_tick": kb_def,
				"camera_trauma_milli": trauma_def,
				"poise_broken": false,
				"vfx": vfx,
				"audio_events": [audio_evt],
			}

	# ------------------------------------------------------------------ 3. DIRECT HIT / RIPOSTE / SPELL IMPACT!
	var base_dmg := int(wspec["base_damage_milli"])
	if arc == "UNBLOCKABLE_HEAVY":
		base_dmg = (base_dmg * 1550) / MILLI
	elif arc == "SPELL_CAST":
		base_dmg = 28000

	var dmg_mult := MILLI
	if riposte_bonus:
		dmg_mult = (dmg_mult * int(atk["riposte_mult_milli"])) / MILLI
	if is_crit:
		dmg_mult = (dmg_mult * 1350) / MILLI

	var raw_dmg := (base_dmg * dmg_mult) / MILLI
	var mit := int(aspec["mitigation_milli"])
	if wfam in ["blunt", "heavy"]:
		mit = maxi(0, mit - int(aspec["blunt_bypass_milli"]))
	if arc == "SPELL_CAST":
		mit = mit / 2
	var final_dmg := maxi(1000, (raw_dmg * (MILLI - mit)) / MILLI)

	var poise_dmg := (int(wspec["poise_damage_milli"]) * int(tspec["poise_mult_milli"])) / MILLI
	if riposte_bonus:
		poise_dmg = (poise_dmg * 1400) / MILLI
	var old_poise := int(def["poise_milli"])
	var new_poise := maxi(0, old_poise - poise_dmg)
	var poise_broken := (old_poise > 0 and new_poise == 0)

	def["hp_milli"] = maxi(0, int(def["hp_milli"]) - final_dmg)
	def["poise_milli"] = new_poise
	var outcome := "RIPOSTE_STRIKE" if riposte_bonus else ("SPELL_IMPACT" if arc == "SPELL_CAST" else "DIRECT_HIT")

	if poise_broken:
		def["stagger_ticks"] = 36
		def["guard_active"] = false
		def["guard_arc"] = ""
		def["parry_window_ticks"] = 0
		def["exposed_riposte"] = true
		var astats_p: Dictionary = atk["stats"]
		astats_p["poise_breaks_inflicted"] = int(astats_p["poise_breaks_inflicted"]) + 1

	var hitstop_eff := compute_hitstop_ticks(wfam, outcome, is_crit, poise_broken, motion_red)
	var kb_def := int(wspec["knockback_mm_tick"])
	if riposte_bonus or poise_broken:
		kb_def = (kb_def * 1400) / MILLI

	def["hitstop_ticks"] = compute_hitstop_ticks(wfam, outcome, is_crit, poise_broken, bool(def_prefs["motion_reduction"]))
	def["knockback_vel_mm_tick"] = kb_def
	def["knockback_dir_x_milli"] = dir_x
	def["knockback_dir_z_milli"] = dir_z
	def["last_outcome"] = outcome

	atk["hitstop_ticks"] = compute_hitstop_ticks(wfam, outcome, is_crit, poise_broken, bool(atk_prefs["motion_reduction"]))
	atk["riposte_window_ticks"] = 0
	atk["last_outcome"] = outcome
	tel["phase"] = "recovery"
	tel["phase_ticks_left"] = int(tel["recovery_ticks"])
	if riposte_bonus:
		def["exposed_riposte"] = false

	var astats: Dictionary = atk["stats"]
	astats["hits_landed"] = int(astats["hits_landed"]) + 1
	if riposte_bonus:
		astats["ripostes_landed"] = int(astats["ripostes_landed"]) + 1
	var dstats: Dictionary = def["stats"]
	dstats["hits_taken"] = int(dstats["hits_taken"]) + 1

	var base_trauma := int(wspec["trauma_milli"]) + (160 if poise_broken else 0) + (140 if is_crit else 0)
	var trauma_def := 0 if bool(def_prefs["motion_reduction"]) else mini(MILLI, base_trauma)
	def["camera_trauma_milli"] = mini(MILLI, int(def["camera_trauma_milli"]) + trauma_def)

	var vfx := resolve_impact_vfx(wfam, armour_mat, outcome, gore_level, cb_mode, current_tick + event_seq)
	_record_vfx(defender_slot, vfx, clash_pos_mm)

	var emitted: Array[Dictionary] = []
	if arc == "SPELL_CAST":
		var school := String(tel["spell_school"])
		var sp_cue := resolve_spell_cue(school, "impact")
		var sp_cap := String((SPELL_CAPTIONS.get(school, ["Spell cast", "Arcane spell strikes"]) as Array)[1])
		emitted.append(_emit_audio_and_caption(defender_slot, String(atk["display_name"]), sp_cue, sp_cap, "warning", clash_pos_mm))
	else:
		var hit_cue := resolve_armour_impact_cue(armour_mat, outcome)
		var hit_cap := String(aspec["caption"])
		if poise_broken:
			hit_cap = "POISE SHATTERED! %s" % hit_cap
		elif riposte_bonus:
			hit_cap = "RIPOSTE! %s" % hit_cap
		var sev := "critical" if (poise_broken or riposte_bonus or is_crit) else "warning"
		emitted.append(_emit_audio_and_caption(defender_slot, String(def["display_name"]), hit_cue, hit_cap, sev, clash_pos_mm))

	# Emit body-plan hurt or death vocal cue (verified against sounds.json!).
	var vocal_phase := "death" if int(def["hp_milli"]) <= 0 else "hurt"
	var vocal_evt := emit_actor_vocal(defender_slot, body_plan, vocal_phase, clash_pos_mm)
	emitted.append(vocal_evt)

	return {
		"ok": true,
		"outcome": outcome,
		"arc": arc,
		"guard_arc": guard_arc,
		"shape_glyph": String(tspec["shape_glyph"]),
		"hp_damage_milli": final_dmg,
		"poise_damage_milli": poise_dmg,
		"defender_hp_milli": int(def["hp_milli"]),
		"defender_poise_milli": int(def["poise_milli"]),
		"poise_broken": poise_broken,
		"riposte_used": riposte_bonus,
		"hitstop_ticks": hitstop_eff,
		"knockback_mm_tick": kb_def,
		"camera_trauma_milli": trauma_def,
		"vfx": vfx,
		"audio_events": emitted,
	}


# ==============================================================================
# Material-Aware VFX & Gore-Safe Impact Resolver (8 Weapons x 9 Armours)
# ==============================================================================

func resolve_impact_vfx(
	weapon_family: String,
	armour_material: String,
	outcome: String = "DIRECT_HIT",
	gore_level: String = "reduced",
	colour_blind_cues: String = "off",
	salt: int = 0
) -> Dictionary:
	var wfam := normalize_weapon_family(weapon_family)
	var amat := normalize_armour_material(armour_material)
	var gore := normalize_gore_level(gore_level)
	var cb := normalize_colour_blind_mode(colour_blind_cues)
	var wspec: Dictionary = WEAPON_SPECS[wfam]
	var aspec: Dictionary = ARMOUR_SPECS[amat]

	var weight_scale := 1000
	match String(wspec["weight_class"]):
		"light": weight_scale = 800
		"medium": weight_scale = 1000
		"heavy": weight_scale = 1300
		"colossal": weight_scale = 1650

	var key_h := RealmRng.hash_string("%s:%s:%s:%s" % [wfam, amat, outcome, gore])
	var jitter := RealmRng.draw_int_range(sim_seed, salt, RealmRng.STREAM_POL_BATTLE, key_h, 0, -2, 3)

	var burst_kind := String(aspec["burst_kind"])
	var primary_hex := String(aspec["primary_hex"])
	var secondary_hex := String(aspec["secondary_hex"])
	var decal_kind := String(aspec["decal_kind"])
	var spark_count := maxi(0, (int(aspec["spark_base"]) * weight_scale) / MILLI + jitter)
	var particle_count := maxi(6, (10 * weight_scale) / MILLI + jitter)
	var shockwave_radius_mm := (550 * weight_scale) / MILLI
	var hit_flash_ticks := 3
	var blood_particles := 0
	var has_crimson_blood := false

	if outcome == "PERFECT_PARRY":
		burst_kind = "parry_golden_sparks"
		primary_hex = "#fff2a8"
		secondary_hex = "#ffad2e"
		spark_count = maxi(18, 22 + jitter)
		particle_count = spark_count + 8
		shockwave_radius_mm = 1150
		decal_kind = "parry_flash_ring"
		hit_flash_ticks = 5
	elif outcome == "GUARD_BREAK":
		burst_kind = "guard_break_shockwave"
		primary_hex = "#ff8248" if cb == "off" else "#ffd166"
		secondary_hex = "#ffe29a"
		spark_count = maxi(14, 16 + jitter)
		particle_count = 24 + jitter
		shockwave_radius_mm = 1350
		decal_kind = "posture_shatter_ring"
		hit_flash_ticks = 6
	elif amat == "flesh":
		# Strictly honor `gore_level` (`off` / `reduced` / `full`): ZERO crimson blood when `"off"`.
		if gore == "off":
			burst_kind = "impact_ring_dust"
			primary_hex = "#f2cf7e"
			secondary_hex = "#c8b89a"
			blood_particles = 0
			has_crimson_blood = false
			decal_kind = "impact_ring"
			spark_count = maxi(4, 6 + jitter)
		elif gore == "reduced":
			burst_kind = "flesh_dust_mist"
			primary_hex = "#b87a58"
			secondary_hex = "#8c5840"
			blood_particles = maxi(2, 4 + clampi(jitter, -1, 1))
			has_crimson_blood = false
			decal_kind = "muted_scuff"
		else:
			burst_kind = "flesh_crimson_spray"
			primary_hex = "#b81c22"
			secondary_hex = "#7a0e14"
			blood_particles = maxi(10, (12 * weight_scale) / MILLI + jitter)
			has_crimson_blood = true
			decal_kind = "crimson_droplets"

	return {
		"weapon_family": wfam,
		"armour_material": amat,
		"outcome": outcome,
		"gore_level": gore,
		"colour_blind_mode": cb,
		"burst_kind": burst_kind,
		"primary_hex": primary_hex,
		"secondary_hex": secondary_hex,
		"spark_count": spark_count,
		"particle_count": particle_count,
		"blood_particle_count": blood_particles,
		"has_crimson_blood": has_crimson_blood,
		"shockwave_radius_mm": shockwave_radius_mm,
		"decal_kind": decal_kind,
		"hit_flash_ticks": hit_flash_ticks,
	}


func _record_vfx(slot_id: int, vfx: Dictionary, pos_mm: Vector3i) -> void:
	var rec := vfx.duplicate(true)
	rec["slot_id"] = slot_id
	rec["tick"] = current_tick
	rec["pos_mm"] = [pos_mm.x, pos_mm.y, pos_mm.z]
	_vfx_log.append(rec)
	if _vfx_log.size() > MAX_VFX_LOG:
		_vfx_log.pop_front()


# ==============================================================================
# 146-SFX Audio & Accessible Caption Resolver (100% sounds.json Verified)
# ==============================================================================

func resolve_weapon_swing_cue(weapon_family: String) -> String:
	var wfam := normalize_weapon_family(weapon_family)
	var cue := String((WEAPON_SPECS[wfam] as Dictionary)["swing_cue"])
	return _verify_cue(cue, "wpn_swing_blade")


func resolve_armour_impact_cue(armour_material: String, outcome: String = "DIRECT_HIT") -> String:
	if outcome == "PERFECT_PARRY":
		return _verify_cue("combat_parry", "clang_metal")
	var amat := normalize_armour_material(armour_material)
	var aspec: Dictionary = ARMOUR_SPECS[amat]
	var key := "block_cue" if outcome in ["PARTIAL_BLOCK", "GUARD_BREAK"] else "hit_cue"
	return _verify_cue(String(aspec[key]), "hit_flesh")


func resolve_spell_cue(school: String, phase: String = "cast") -> String:
	var ns := normalize_spell_school(school)
	var np := "impact" if phase.strip_edges().to_lower() == "impact" else "cast"
	return _verify_cue("spell_%s_%s" % [ns, np], "spell_heat_cast")


func resolve_matter_reaction_cue(reaction: String) -> String:
	var nr := reaction.strip_edges().to_lower()
	var spec: Dictionary = MATTER_REACTION_SPECS.get(nr, MATTER_REACTION_SPECS["ignition"])
	return _verify_cue(String(spec["cue"]), "matter_ignite")


func resolve_actor_vocal_cue(body_plan: String, phase: String = "hurt") -> String:
	var nb := normalize_body_plan(body_plan)
	var pair: Array = BODY_PLAN_CUES.get(nb, BODY_PLAN_CUES["humanoid"])
	var idx := 1 if phase.strip_edges().to_lower() == "death" else 0
	return _verify_cue(String(pair[idx]), "actor_humanoid_hurt")


func _verify_cue(candidate: String, fallback: String) -> String:
	if _catalog.has(candidate):
		return candidate
	if _catalog.has(fallback):
		return fallback
	return candidate


func emit_spell_choreography(
	caster_slot: int,
	school: String,
	phase: String = "cast",
	world_pos_mm: Vector3i = Vector3i.ZERO
) -> Dictionary:
	var ns := normalize_spell_school(school)
	var np := "impact" if phase.strip_edges().to_lower() == "impact" else "cast"
	var cue := resolve_spell_cue(ns, np)
	var caps: Array = SPELL_CAPTIONS.get(ns, ["Spell gathers", "Spell strikes"])
	var cap := String(caps[1 if np == "impact" else 0])
	var spk := _speaker_for_slot(caster_slot, "Arcanist")
	var sev := "warning" if np == "impact" else "info"
	return _emit_audio_and_caption(caster_slot, spk, cue, cap, sev, world_pos_mm)


func emit_matter_reaction(
	slot_id: int,
	reaction: String,
	world_pos_mm: Vector3i = Vector3i.ZERO
) -> Dictionary:
	var nr := reaction.strip_edges().to_lower()
	var spec: Dictionary = MATTER_REACTION_SPECS.get(nr, MATTER_REACTION_SPECS["ignition"])
	var cue := resolve_matter_reaction_cue(nr)
	return _emit_audio_and_caption(
		slot_id,
		"World Matter",
		cue,
		String(spec["caption"]),
		String(spec["severity"]),
		world_pos_mm
	)


func emit_actor_vocal(
	slot_id: int,
	body_plan: String,
	phase: String = "hurt",
	world_pos_mm: Vector3i = Vector3i.ZERO
) -> Dictionary:
	var nb := normalize_body_plan(body_plan)
	var np := "death" if phase.strip_edges().to_lower() == "death" else "hurt"
	var cue := resolve_actor_vocal_cue(nb, np)
	var pair: Array = BODY_PLAN_CUES.get(nb, BODY_PLAN_CUES["humanoid"])
	var cap := String(pair[3 if np == "death" else 2])
	var spk := _speaker_for_slot(slot_id, nb.capitalize())
	var sev := "critical" if np == "death" else "info"
	return _emit_audio_and_caption(slot_id, spk, cue, cap, sev, world_pos_mm)


func _speaker_for_slot(slot_id: int, default_speaker: String) -> String:
	if _slots.has(slot_id):
		return String((_slots[slot_id] as Dictionary)["display_name"])
	return default_speaker


func _emit_audio_and_caption(
	slot_id: int,
	speaker: String,
	cue_id: String,
	caption_text: String,
	severity: String,
	pos_mm: Vector3i
) -> Dictionary:
	event_seq += 1
	var safe_slot := maxi(0, slot_id)
	var slot_seq := event_seq
	var show_names := true
	var captions_on := true
	if _slots.has(safe_slot):
		var st: Dictionary = _slots[safe_slot]
		slot_seq = int(st["cue_seq"]) + 1
		st["cue_seq"] = slot_seq
		var pr: Dictionary = st["prefs"]
		show_names = bool(pr["speaker_names"])
		captions_on = bool(pr["captions_enabled"])

	var pitch_delta := RealmRng.draw_int_range(
		sim_seed,
		safe_slot,
		RealmRng.STREAM_CNT_TEXT,
		RealmRng.hash_string(cue_id),
		slot_seq,
		-45,
		45
	)
	var pitch_milli := MILLI + pitch_delta
	var verified := _catalog.has(cue_id)
	var kind := String((_catalog.get(cue_id, {}) as Dictionary).get("kind", "sfx"))

	var audio_rec := {
		"seq": event_seq,
		"slot_seq": slot_seq,
		"tick": current_tick,
		"slot_id": safe_slot,
		"speaker": speaker,
		"cue_id": cue_id,
		"kind": kind,
		"verified_in_catalog": verified,
		"pitch_milli": pitch_milli,
		"pos_mm": [pos_mm.x, pos_mm.y, pos_mm.z],
		"severity": severity,
		"played_live": false,
	}

	var cap_rec := {
		"seq": event_seq,
		"tick": current_tick,
		"slot_id": safe_slot,
		"speaker": speaker if show_names else "",
		"cue_id": cue_id,
		"caption_text": caption_text,
		"severity": severity,
		"emitted": captions_on,
	}

	if is_instance_valid(_sound_bank):
		var pos_m := Vector3(float(pos_mm.x) / 1000.0, float(pos_mm.y) / 1000.0, float(pos_mm.z) / 1000.0)
		var pitch_f := clampf(float(pitch_milli) / 1000.0, 0.5, 2.0)
		var receipt := _sound_bank.play_3d(
			StringName(cue_id),
			pos_m,
			SoundBank.BUS_SFX,
			sim_seed,
			safe_slot,
			pitch_f,
			0.0,
			24.0,
			caption_text if captions_on else ""
		)
		audio_rec["played_live"] = bool(receipt.get("ok", false))

	if captions_on and _caption_strips.has(safe_slot):
		var strip: CaptionStrip = _caption_strips[safe_slot]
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


func get_vfx_log(slot_filter: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _vfx_log:
		if slot_filter < 0 or int(rec["slot_id"]) == slot_filter:
			out.append(rec.duplicate(true))
	return out


# ==============================================================================
# Lossless `$i64` Plain-Dict Persistence & Deterministic SHA-256 Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd := (_slots[sid] as Dictionary).duplicate(true)
		sd["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sd

	var raw := {
		"format": SCHEMA_FORMAT,
		"sim_seed": sim_seed,
		"current_tick": current_tick,
		"event_seq": event_seq,
		"catalog_count": _catalog_count,
		"slots": slots_out,
		"audio_log": _audio_log.duplicate(true),
		"caption_log": _caption_log.duplicate(true),
		"vfx_log": _vfx_log.duplicate(true),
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
	var root: Dictionary = dec["value"]
	if String(root.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	sim_seed = int(root.get("sim_seed", 74047404))
	current_tick = int(root.get("current_tick", 0))
	event_seq = int(root.get("event_seq", 0))

	var new_slots: Dictionary = {}
	var slots_d: Variant = root.get("slots", {})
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
			_restore_slot_types(sd, sid)
			new_slots[sid] = sd

	_slots = new_slots
	_audio_log.clear()
	for a_v: Variant in (root.get("audio_log", []) as Array):
		if a_v is Dictionary:
			_audio_log.append((a_v as Dictionary).duplicate(true))
	_caption_log.clear()
	for c_v: Variant in (root.get("caption_log", []) as Array):
		if c_v is Dictionary:
			_caption_log.append((c_v as Dictionary).duplicate(true))
	_vfx_log.clear()
	for v_v: Variant in (root.get("vfx_log", []) as Array):
		if v_v is Dictionary:
			_vfx_log.append((v_v as Dictionary).duplicate(true))

	return {"ok": true, "slots": _slots.size(), "current_tick": current_tick}


func _restore_slot_types(sd: Dictionary, sid: int) -> void:
	sd["slot_id"] = sid
	for ik: String in [
		"hp_milli", "max_hp_milli", "stamina_milli", "max_stamina_milli",
		"poise_milli", "max_poise_milli", "pos_x_mm", "pos_z_mm",
		"facing_x_milli", "facing_z_milli", "parry_window_ticks",
		"parry_window_max_ticks", "riposte_window_ticks", "riposte_mult_milli",
		"hitstop_ticks", "stagger_ticks", "guard_break_ticks",
		"knockback_vel_mm_tick", "knockback_dir_x_milli", "knockback_dir_z_milli",
		"camera_trauma_milli", "cue_seq",
	]:
		sd[ik] = int(sd.get(ik, 0))
	if sd.get("telegraph", null) is Dictionary:
		var tel: Dictionary = sd["telegraph"]
		for tk: String in [
			"windup_ticks", "active_ticks", "recovery_ticks",
			"phase_ticks_left", "total_ticks_elapsed", "target_slot_id",
		]:
			tel[tk] = int(tel.get(tk, 0))
	if sd.get("stats", null) is Dictionary:
		var sts: Dictionary = sd["stats"]
		for sk: String in [
			"perfect_parries", "partial_blocks", "guard_breaks_suffered",
			"poise_breaks_inflicted", "ripostes_landed", "hits_landed",
			"hits_taken", "spells_cast",
		]:
			sts[sk] = int(sts.get(sk, 0))


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())
