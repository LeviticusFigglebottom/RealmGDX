class_name DungeonPuzzleEngine
extends RefCounted
## Deterministic Dungeon Environmental Puzzles, Rotating Rune Dials, Counterweight Portcullis,
## Floodgate Sluice Cisterns (MatterSim Quench), Brazier-Mirror Ray Relay, Acoustic Bell
## Flagstones (G-33 Deaf/Colour-Blind Accessible) & Master Reliquary Vault Seal Engine
## for REALM: Living World (`RealmGDX`).
##
## Guarantees:
##   - Pure `$i64` fixed-point integer math (`MILLI = 1000`, masses in milli-kg, water heights
##     in mm / volumes in mL, temperatures in milli-degrees C `m°C`, lift/integrity in milli).
##   - Driven exclusively by `RealmRng` (SplitMix64 counter-based RNG) — ZERO `randf()`,
##     ZERO `randi()`, ZERO `RandomNumberGenerator`.
##   - Multi-slot `PlayerSlots` native (`slot_id: int` passed on every action; ZERO `player_id = 0`
##     singleton assumptions; supports co-op coordination AND strict per-slot CaptionStrip isolation).
##   - 100% of emitted audio cues verified directly against `res://audio/sounds.json` (146 SFX).
##   - G-33 colour-blind-safe geometric relief symbols on Rune Dial Obelisk and explicit visual/caption
##     musical glyph cues on Acoustic Bell Flagstones so deaf or muted players solve 100% visually.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` and canonical
##     SHA-256 `state_digest()` (ZERO `var_to_bytes`, ZERO `store_var`, ZERO `FileAccess` writes).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SCHEMA_FORMAT := "realm_dungeon_puzzle_engine/1"
const SCHEMA_VERSION := 1
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"

const MILLI := 1000
const MAX_SLOT_ID := 254
const MAX_AUDIO_LOG := 320
const MAX_CAPTION_LOG := 240

## Positive 64-bit domain tags (> 2^53 - 1) exercising lossless `$i64` hex serialization.
const CHAMBER_ID_TAG := 0x6400000000000000
const CHRONICLE_ID_TAG := 0x6500000000000000

const MECHANISM_IDS: Array[String] = [
	"rune_dial_obelisk",
	"counterweight_portcullis",
	"floodgate_sluice_cistern",
	"brazier_mirror_relay",
	"acoustic_bell_flagstones",
]

# ==============================================================================
# 1. Rune Dial Obelisk Specifications (G-33 Colour-Blind-Safe Geometric Reliefs)
# ==============================================================================

const RUNE_SYMBOLS: Array[String] = [  # l10n: ok (ids of the runes)
	"SUN",
	"MOON",
	"CROWN",
	"STAG",
	"TOWER",
	"CHALICE",
]

const RUNE_SPECS := {
	"SUN": {
		"index": 0,
		"glyph": "◉",
		"shape_code": "dungeon.puzzle_engine.ring_dot",
		"relief": "dungeon.puzzle_engine.eight_rayed_solar_disc",
		"accessible_tag": "dungeon.puzzle_engine.amber_solid",
		"verse_phrase": "dungeon.puzzle_engine.the_eight_rayed_sun",
	},
	"MOON": {
		"index": 1,
		"glyph": "☽",
		"shape_code": "dungeon.puzzle_engine.crescent",
		"relief": "dungeon.puzzle_engine.horned_silver_lunette",
		"accessible_tag": "dungeon.puzzle_engine.cyan_arc",
		"verse_phrase": "dungeon.puzzle_engine.the_horned_crescent_moon",
	},
	"CROWN": {
		"index": 2,
		"glyph": "♛",
		"shape_code": "dungeon.puzzle_engine.tri_peak",
		"relief": "dungeon.puzzle_engine.three_peak_barony_diadem",
		"accessible_tag": "dungeon.puzzle_engine.gold_peaks",
		"verse_phrase": "dungeon.puzzle_engine.the_three_peak_crown",
	},
	"STAG": {
		"index": 3,
		"glyph": "Ψ",
		"shape_code": "dungeon.puzzle_engine.fork_tine",
		"relief": "dungeon.puzzle_engine.twin_branch_antler_sigil",
		"accessible_tag": "dungeon.puzzle_engine.teal_fork",
		"verse_phrase": "dungeon.puzzle_engine.the_crowned_hart",
	},
	"TOWER": {
		"index": 4,
		"glyph": "♜",
		"shape_code": "dungeon.puzzle_engine.battlement",
		"relief": "dungeon.puzzle_engine.square_merlon_bastion",
		"accessible_tag": "dungeon.puzzle_engine.slate_square",
		"verse_phrase": "dungeon.puzzle_engine.the_watchmans_tower",
	},
	"CHALICE": {
		"index": 5,
		"glyph": "☤",
		"shape_code": "dungeon.puzzle_engine.cup_stem",
		"relief": "dungeon.puzzle_engine.stemmed_reliquary_cup",
		"accessible_tag": "dungeon.puzzle_engine.ivory_bowl",
		"verse_phrase": "dungeon.puzzle_engine.the_sacred_chalice",
	},
}

const RING_NAMES: Array[String] = ["outer", "middle", "inner"]
## What a player is told of the machine: its own words are ids and numbers (mm, degrees, plate_a), which never go on screen.
const TURNS: Array[String] = ["", "dungeon.puzzle_engine.one_place", "dungeon.puzzle_engine.two_places", "dungeon.puzzle_engine.three_places", "dungeon.puzzle_engine.four_places", "dungeon.puzzle_engine.five_places"]
const PLATE_WORDS := {"plate_a": "dungeon.puzzle_engine.the_first_plate", "plate_b": "dungeon.puzzle_engine.the_second_plate"}
const CRATE_WORDS := {"ashlar_crate": "dungeon.puzzle_engine.a_stone_crate", "heavy_block": "dungeon.puzzle_engine.a_granite_block", "bronze_ballast": "dungeon.puzzle_engine.a_bronze_ingot"}
const WATER_WORDS := {"cistern_upper": "dungeon.puzzle_engine.the_upper_cistern", "cistern_canal": "dungeon.puzzle_engine.the_canal", "cistern_grate": "dungeon.puzzle_engine.the_grate"}
const BEAM_WORDS := {"wall": "dungeon.puzzle_engine.falls_on_the_bare_wall", "wax_seal": "dungeon.puzzle_engine.falls_on_the_red_wax", "pillar": "dungeon.puzzle_engine.breaks_on_a_pillar", "brazier_return": "dungeon.puzzle_engine.comes_back_to_the_brazier",
	"mirror_back": "dungeon.puzzle_engine.dies_on_the_back_of_a_mirror", "mirror_loop": "dungeon.puzzle_engine.runs_in_a_ring_and_goes_nowhere"}

## Coupled lower-triangular gear matrix (det = 1 mod 6 -> strictly invertible & always solvable):
##   Turning outer  (ring 0) by d -> shifts outer +d, middle +d, inner +0
##   Turning middle (ring 1) by d -> shifts outer +0, middle +d, inner +d
##   Turning inner  (ring 2) by d -> shifts outer +0, middle +0, inner +d
const RING_GEAR_RATIOS := [
	[1, 1, 0],
	[0, 1, 1],
	[0, 0, 1],
]

# ==============================================================================
# 2. Counterweight Portcullis Specifications ($i64 Milli-kg Fixed-Point)
# ==============================================================================

const PORTCULLIS_TARGET_MILLI_KG := 150000          # 150.0 kg exact target counterweight
const PORTCULLIS_TOLERANCE_MILLI_KG := 5000         # +-5.0 kg exact latch engagement band
const PORTCULLIS_OVERLOAD_MILLI_KG := 175000        # >175.0 kg triggers iron ratchet overload jam
const PORTCULLIS_JAM_LIFT_MILLI := 350              # 35.0% jammed gate stall height
const DEFAULT_ACTOR_WEIGHT_MILLI_KG := 75000        # 75.0 kg armoured adventurer

const CRATE_MASS_SPECS_MILLI_KG := {
	"ashlar_crate": 30000,       # 30.0 kg carved stone crate
	"heavy_block": 45000,        # 45.0 kg dense granite block
	"bronze_ballast": 15000,     # 15.0 kg cast bronze counterweight ingot
}

const PLATE_IDS: Array[String] = ["plate_a", "plate_b"]

# ==============================================================================
# 3. Floodgate Sluice Cistern Specifications ($i64 Water Volume Conservation)
# ==============================================================================

const CISTERN_IDS: Array[String] = ["cistern_upper", "cistern_canal", "cistern_grate"]
const CISTERN_AREA_MILLI_M2 := 1000                 # 1.000 m^2 each -> 1 mm height = 1000 mL (1 L)
const CISTERN_MAX_MM := {
	"cistern_upper": 3000,
	"cistern_canal": 2600,
	"cistern_grate": 2000,
}
const CISTERN_INIT_MM := {
	"cistern_upper": 2400,
	"cistern_canal": 300,
	"cistern_grate": 0,
}
const RAFT_LEDGE_MIN_MM := 1400                     # Timber raft floats to upper ledge at >= 1400 mm
const FIRE_QUENCH_MIN_MM := 500                     # Oil-fire curtain quenches to steam at >= 500 mm
const FIRE_CURTAIN_ACTIVE_MILLI_C := 680000         # 680.0 C blazing oil curtain
const FIRE_CURTAIN_QUENCHED_MILLI_C := 98000        # 98.0 C billowing MatterSim steam

const VALVE_SPECS := {
	"valve_upper_to_canal": {
		"label": "dungeon.puzzle_engine.upper_to_canal_brass_wheel",
		"from": "cistern_upper",
		"to": "cistern_canal",
	},
	"valve_canal_to_grate": {
		"label": "dungeon.puzzle_engine.canal_to_fire_grate_sluice",
		"from": "cistern_canal",
		"to": "cistern_grate",
	},
	"valve_upper_to_grate": {
		"label": "dungeon.puzzle_engine.upper_to_grate_overflow_weir",
		"from": "cistern_upper",
		"to": "cistern_grate",
	},
}

# ==============================================================================
# 4. Brazier-Mirror Relay Specifications (Deterministic 9x9 Grid, 45° Steps)
# ==============================================================================

const MIRROR_GRID_W := 9
const MIRROR_GRID_H := 9

## 8 cardinal/diagonal directions in 45° clockwise steps (+x East, +y South):
##   0:E  1:SE  2:S  3:SW  4:W  5:NW  6:N  7:NE
const DIR_DX: Array[int] = [1, 1, 0, -1, -1, -1, 0, 1]
const DIR_DY: Array[int] = [0, 1, 1, 1, 0, -1, -1, -1]
const DIR_NAMES: Array[String] = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]

const BRAZIER_POS_X := 1
const BRAZIER_POS_Y := 7
const BRAZIER_DIR := 6                              # Emits beam North (0, -1)

const WAX_CLASP_POS_X := 4
const WAX_CLASP_POS_Y := 6

## Stone pillars blocking mis-aligned beams on the 9x9 grid.
const MIRROR_PILLARS := [
	[1, 1],
	[4, 4],
	[5, 3],
	[7, 1],
	[3, 6],
]

## 3 bronze mirror pedestals:
##   M1 at (1, 2): solution angle 315 deg (step 7, '/' front SE -> reflects N -> E)
##   M2 at (7, 2): solution angle  45 deg (step 1, '\' front SW -> reflects E -> S)
##   M3 at (7, 6): solution angle 135 deg (step 3, '/' front NW -> reflects S -> W -> hits Clasp (4,6)!)
const MIRROR_LAYOUT := [
	{"id": "mirror_1", "label": "dungeon.puzzle_engine.north_west_bronze_mirror", "x": 1, "y": 2, "init_step": 1, "target_step": 7},
	{"id": "mirror_2", "label": "dungeon.puzzle_engine.north_east_bronze_mirror", "x": 7, "y": 2, "init_step": 7, "target_step": 1},
	{"id": "mirror_3", "label": "dungeon.puzzle_engine.south_east_bronze_mirror", "x": 7, "y": 6, "init_step": 5, "target_step": 3},
]

# ==============================================================================
# 5. Acoustic Bell Flagstones Specifications (G-33 Deaf/Muted 100% Visual Cues)
# ==============================================================================

const FLAGSTONE_IDS: Array[String] = [
	"LOW_BELL",
	"MID_CHIME",
	"HIGH_TOLL",
	"DEEP_GONG",
]

const FLAGSTONE_SPECS := {
	"LOW_BELL": {
		"label": "dungeon.puzzle_engine.low_vespers_bell",
		"glyph": "▽ I",
		"note": "C3",
		"pulse_pattern": "dungeon.puzzle_engine.double_ring",
		"visual_cue": "dungeon.puzzle_engine.the_low_bell_a_double_pulse",
		"accessible_tag": "dungeon.puzzle_engine.amber_chevron",
		"sfx_cue": "spell_earth_impact",
		"pitch_milli": 780,
	},
	"MID_CHIME": {
		"label": "dungeon.puzzle_engine.mid_cloister_chime",
		"glyph": "dungeon.puzzle_engine.ii",
		"note": "E3",
		"pulse_pattern": "dungeon.puzzle_engine.single_clear",
		"visual_cue": "dungeon.puzzle_engine.the_middle_chime_one_clear_note",
		"accessible_tag": "dungeon.puzzle_engine.cyan_diamond",
		"sfx_cue": "ui_notice_chime",
		"pitch_milli": 1000,
	},
	"HIGH_TOLL": {
		"label": "dungeon.puzzle_engine.high_sanctum_toll",
		"glyph": "dungeon.puzzle_engine.iii",
		"note": "G3",
		"pulse_pattern": "dungeon.puzzle_engine.triple_shimmer",
		"visual_cue": "dungeon.puzzle_engine.the_high_toll_a_triple_shimmer",
		"accessible_tag": "dungeon.puzzle_engine.gold_triangle",
		"sfx_cue": "spell_sanctity_cast",
		"pitch_milli": 1220,
	},
	"DEEP_GONG": {
		"label": "dungeon.puzzle_engine.deep_reliquary_gong",
		"glyph": "dungeon.puzzle_engine.iv",
		"note": "C2",
		"pulse_pattern": "dungeon.puzzle_engine.long_wave",
		"visual_cue": "dungeon.puzzle_engine.the_deep_gong_a_long_wave",
		"accessible_tag": "dungeon.puzzle_engine.ivory_ring",
		"sfx_cue": "spell_sanctity_impact",
		"pitch_milli": 680,
	},
}

## What the saint kept: real things of the items catalogue (items.json `things`, the same ids and prices). 900 pence by the
## book, about 495 in a market's hand: three times the purse a journey begins with, what a hard place should pay.
const VAULT_TREASURE_TABLE := [
	{"item_id": "saint_aldric_reliquary_chalice", "label": "dungeon.puzzle_engine.gilded_reliquary_chalice_of", "value_pence": 420, "rarity": "relic"},
	{"item_id": "sunforged_ward_signet", "label": "dungeon.puzzle_engine.sunforged_bronze_ward_signet", "value_pence": 150, "rarity": "masterwork"},
	{"item_id": "barony_chronicle_codex", "label": "dungeon.puzzle_engine.illuminated_barony_vault_codex", "value_pence": 190, "rarity": "lore"},
	{"item_id": "silver_groat_coffer", "label": "dungeon.puzzle_engine.coffer_of_worn_silver_groats", "value_pence": 140, "rarity": "coin"},
]

# ==============================================================================
# Runtime State
# ==============================================================================

var sim_seed: int = 7731773177317731
var chamber_id: int = 0
var vault_name: String = "Sunken Reliquary of Saint Aldric"
var tick_count: int = 0
var event_seq: int = 0
var _next_chronicle_seq: int = 1

var _catalog: Dictionary = {}             # cue_id -> Dictionary{name, kind, category}
var _catalog_count: int = 0
var _sound_bank: SoundBank = null
var _caption_strips: Dictionary = {}      # slot_id (int) -> CaptionStrip

var _slots: Dictionary = {}               # slot_id (int) -> Dictionary actor record
var _mechanisms: Dictionary = {}          # 5 mechanism state dicts
var _vault: Dictionary = {}               # master vault seal + chronicle discovery record
var _audio_log: Array[Dictionary] = []
var _caption_log: Array[Dictionary] = []


func _init(p_seed: int = 7731773177317731, p_vault_name: String = "Sunken Reliquary of Saint Aldric") -> void:
	sim_seed = p_seed
	vault_name = p_vault_name if p_vault_name.strip_edges() != "" else ScreenWords.w("dungeon.reliquary_bridge.sunken_reliquary_of_saint")
	chamber_id = CHAMBER_ID_TAG | (RealmRng.draw_u64(sim_seed, 1, RealmRng.STREAM_CNT_DUNGEON_PLAN, 101, 0) & 0x0000FFFFFFFFFFFF)
	_load_audio_catalog()
	_init_mechanisms()
	_init_master_vault()


# ==============================================================================
# 146-SFX Catalog & Per-Slot Audio / CaptionStrip Wiring
# ==============================================================================

func _load_audio_catalog() -> void:
	_catalog.clear()
	_catalog_count = 0
	if not FileAccess.file_exists(SOUNDS_CATALOG_PATH):
		return
	var raw := FileAccess.get_file_as_string(SOUNDS_CATALOG_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var entries: Variant = (parsed as Dictionary).get("sounds", [])
	if not (entries is Array):
		return
	for item: Variant in (entries as Array):
		if item is Dictionary:
			var d: Dictionary = item
			var cname := String(d.get("name", "")).strip_edges()
			if cname != "":
				_catalog[cname] = {
					"name": cname,
					"kind": String(d.get("kind", "sfx")),
					"category": String(d.get("category", "dungeon")),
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
	else:
		_caption_strips[sid] = strip


func detach_audio() -> void:
	_sound_bank = null
	_caption_strips.clear()


# ==============================================================================
# Multi-Slot PlayerSlots Registration & Co-op Coordination (ZERO Singletons!)
# ==============================================================================

func sync_player_slots(pslots: PlayerSlots, opts: Dictionary = {}) -> Array[int]:
	var registered: Array[int] = []
	if pslots == null:
		return registered
	for row_v: Variant in pslots.players():
		if row_v is Dictionary:
			var row: Dictionary = row_v
			var sid := int(row.get("slot", -1))
			var pid := int(row.get("person", 0))
			if sid >= 0 and sid <= MAX_SLOT_ID:
				register_slot(sid, pid, opts)
				registered.append(sid)
	registered.sort()
	return registered


func register_slot(slot_id: int, person_id: int = 0, opts: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if _slots.has(sid):
		var existing: Dictionary = _slots[sid]
		if person_id != 0:
			existing["person_id"] = person_id
		if opts.has("actor_name"):
			existing["actor_name"] = String(opts["actor_name"])
		if opts.has("weight_milli_kg"):
			existing["weight_milli_kg"] = maxi(10000, int(opts["weight_milli_kg"]))
		return existing.duplicate(true)

	var default_name := ScreenWords.w("dungeon.hazards_warden.delver_slot", {"sid": sid})
	var actor_name := String(opts.get("actor_name", default_name))
	var weight_mkg := maxi(10000, int(opts.get("weight_milli_kg", DEFAULT_ACTOR_WEIGHT_MILLI_KG)))
	var rec := {
		"slot_id": sid,
		"person_id": person_id,
		"actor_name": actor_name,
		"weight_milli_kg": weight_mkg,
		"standing_plate": "",
		"on_raft": false,
		"at_upper_ledge": false,
		"actions_taken": 0,
		"clues_inspected": 0,
		"cue_seq": 0,
	}
	_slots[sid] = rec
	return rec.duplicate(true)


func remove_slot(slot_id: int) -> void:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if _slots.has(sid):
		var plate := String((_slots[sid] as Dictionary).get("standing_plate", ""))
		if plate != "":
			_remove_slot_from_plates(sid)
			_recompute_portcullis_state()
		_slots.erase(sid)
	_caption_strips.erase(sid)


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
		register_slot(sid, 0, {})
	return _slots[sid] as Dictionary


# ==============================================================================
# Mechanism Initialization (100% Deterministic via RealmRng)
# ==============================================================================

func _init_mechanisms() -> void:
	_mechanisms.clear()

	# 1. Rune Dial Obelisk (deterministic seed target + guaranteed non-solved start + clue inscription)
	var target_rings: Array[int] = [
		RealmRng.draw_int_range(sim_seed, 10, RealmRng.STREAM_CNT_DUNGEON_PLAN, 201, 0, 0, 5),
		RealmRng.draw_int_range(sim_seed, 11, RealmRng.STREAM_CNT_DUNGEON_PLAN, 202, 0, 0, 5),
		RealmRng.draw_int_range(sim_seed, 12, RealmRng.STREAM_CNT_DUNGEON_PLAN, 203, 0, 0, 5),
	]
	# Ensure all 3 target symbols are distinct for richer heraldic readability
	if target_rings[1] == target_rings[0]:
		target_rings[1] = (target_rings[1] + 2) % 6
	while target_rings[2] == target_rings[0] or target_rings[2] == target_rings[1]:
		target_rings[2] = (target_rings[2] + 1) % 6

	var start_rings: Array[int] = [
		(target_rings[0] + 2 + RealmRng.draw_int_range(sim_seed, 13, RealmRng.STREAM_CNT_DUNGEON_PLAN, 204, 0, 0, 2)) % 6,
		(target_rings[1] + 1 + RealmRng.draw_int_range(sim_seed, 14, RealmRng.STREAM_CNT_DUNGEON_PLAN, 205, 0, 0, 3)) % 6,
		(target_rings[2] + 3 + RealmRng.draw_int_range(sim_seed, 15, RealmRng.STREAM_CNT_DUNGEON_PLAN, 206, 0, 0, 1)) % 6,
	]
	if start_rings == target_rings:
		start_rings[0] = (start_rings[0] + 2) % 6

	var t_sym0 := RUNE_SYMBOLS[target_rings[0]]
	var t_sym1 := RUNE_SYMBOLS[target_rings[1]]
	var t_sym2 := RUNE_SYMBOLS[target_rings[2]]
	# The clue, a sentence a ring: each is a caption of its own, so none of it is cut off
	var clue_lines: Array[String] = [
		ScreenWords.w("dungeon.puzzle_engine.the_outer_ring_bears", {"verse_phrase": String((ScreenWords.said(RUNE_SPECS[t_sym0]) as Dictionary)["verse_phrase"]), "glyph": String((ScreenWords.said(RUNE_SPECS[t_sym0]) as Dictionary)["glyph"])}),
		ScreenWords.w("dungeon.puzzle_engine.the_middle_ring_honours", {"verse_phrase": String((ScreenWords.said(RUNE_SPECS[t_sym1]) as Dictionary)["verse_phrase"]), "glyph": String((ScreenWords.said(RUNE_SPECS[t_sym1]) as Dictionary)["glyph"])}),
		ScreenWords.w("dungeon.puzzle_engine.the_inmost_is_sealed_with", {"verse_phrase": String((ScreenWords.said(RUNE_SPECS[t_sym2]) as Dictionary)["verse_phrase"]), "glyph": String((ScreenWords.said(RUNE_SPECS[t_sym2]) as Dictionary)["glyph"])}),
	]
	var clue_text := " ".join(clue_lines)

	_mechanisms["rune_dial_obelisk"] = {
		"id": "rune_dial_obelisk",
		"label": ScreenWords.w("dungeon.puzzle_engine.concentric_rune_dial_obelisk"),
		"rings": start_rings,
		"target_rings": target_rings,
		"clue_inscription": clue_text,
		"turns_count": 0,
		"solved": false,
		"solved_by_slot": -1,
	}

	# 2. Counterweight Portcullis ($i64 milli-kg plates, crates & co-op actor weights)
	_mechanisms["counterweight_portcullis"] = {
		"id": "counterweight_portcullis",
		"label": ScreenWords.w("dungeon.puzzle_engine.iron_chain_counterweight"),
		"target_milli_kg": PORTCULLIS_TARGET_MILLI_KG,
		"tolerance_milli_kg": PORTCULLIS_TOLERANCE_MILLI_KG,
		"overload_milli_kg": PORTCULLIS_OVERLOAD_MILLI_KG,
		"plates": {
			"plate_a": {"crates": [], "actor_slots": [], "load_milli_kg": 0},
			"plate_b": {"crates": [], "actor_slots": [], "load_milli_kg": 0},
		},
		"total_load_milli_kg": 0,
		"lift_pct_milli": 0,
		"jammed": false,
		"jam_count": 0,
		"coop_synchronized": false,
		"latched_open": false,
		"solved": false,
		"solved_by_slots": [],
	}

	# 3. Floodgate Sluice Cistern (3 interconnected chambers + conserved $i64 volume + MatterSim quench)
	var init_total_mm := int(CISTERN_INIT_MM["cistern_upper"]) + int(CISTERN_INIT_MM["cistern_canal"]) + int(CISTERN_INIT_MM["cistern_grate"])
	_mechanisms["floodgate_sluice_cistern"] = {
		"id": "floodgate_sluice_cistern",
		"label": ScreenWords.w("dungeon.puzzle_engine.three_chamber_floodgate_sluice"),
		"heights_mm": {
			"cistern_upper": int(CISTERN_INIT_MM["cistern_upper"]),
			"cistern_canal": int(CISTERN_INIT_MM["cistern_canal"]),
			"cistern_grate": int(CISTERN_INIT_MM["cistern_grate"]),
		},
		"total_conserved_mm": init_total_mm,
		"total_conserved_ml": init_total_mm * CISTERN_AREA_MILLI_M2,
		"raft_height_mm": int(CISTERN_INIT_MM["cistern_canal"]),
		"upper_ledge_reachable": false,
		"fire_curtain_active": true,
		"fire_quenched": false,
		"fire_heat_milli_c": FIRE_CURTAIN_ACTIVE_MILLI_C,
		"steam_plume_milli": 0,
		"valve_turns": 0,
		"solved": false,
		"solved_by_slot": -1,
	}

	# 4. Brazier-Mirror Relay (Sacred oil brazier + 3 rotatable 45° mirrors + wax-sealed clasp)
	var mirrors: Array[Dictionary] = []
	for ml: Dictionary in ScreenWords.said(MIRROR_LAYOUT):
		mirrors.append({
			"id": String(ml["id"]),
			"label": String(ml["label"]),
			"x": int(ml["x"]),
			"y": int(ml["y"]),
			"angle_step": int(ml["init_step"]),
			"angle_deg": int(ml["init_step"]) * 45,
			"target_step": int(ml["target_step"]),
		})
	_mechanisms["brazier_mirror_relay"] = {
		"id": "brazier_mirror_relay",
		"label": ScreenWords.w("dungeon.puzzle_engine.sacred_brazier_bronze_mirror"),
		"brazier_lit": false,
		"mirrors": mirrors,
		"beam_segments": [],
		"beam_hit_type": "unlit",
		"beam_hit_pos": [BRAZIER_POS_X, BRAZIER_POS_Y],
		"wax_seal_integrity_milli": MILLI,
		"wax_seal_melted": false,
		"rotations_count": 0,
		"solved": false,
		"solved_by_slot": -1,
	}

	# 5. Acoustic Bell Flagstones (deterministic Fisher-Yates permutation + G-33 deaf-accessible cues)
	var seq: Array[String] = FLAGSTONE_IDS.duplicate()
	for i in range(seq.size() - 1, 0, -1):
		var j := RealmRng.draw_int_range(sim_seed, 50 + i, RealmRng.STREAM_CNT_DUNGEON_PLAN, 505, i, 0, i)
		var tmp := seq[i]
		seq[i] = seq[j]
		seq[j] = tmp

	var visual_key: Array[String] = []
	for sid_name: String in seq:
		visual_key.append(String((ScreenWords.said(FLAGSTONE_SPECS[sid_name]) as Dictionary)["glyph"]))

	_mechanisms["acoustic_bell_flagstones"] = {
		"id": "acoustic_bell_flagstones",
		"label": ScreenWords.w("dungeon.puzzle_engine.acoustic_bell_flagstones"),
		"target_sequence": seq,
		"target_visual_glyphs": visual_key,
		"progress_index": 0,
		"lit_stones": [],
		"steps_taken": 0,
		"reset_count": 0,
		"last_visual_cue": "",
		"solved": false,
		"solved_by_slot": -1,
	}


func _init_master_vault() -> void:
	_vault = {
		"vault_name": vault_name,
		"required_locks": MECHANISM_IDS.duplicate(),
		"engaged_locks": [],
		"locks_engaged_count": 0,
		"locks_required_count": MECHANISM_IDS.size(),
		"vault_unlocked": false,
		"unlocked_at_tick": -1,
		"unlocked_by_slot": -1,
		"chronicle_record": {},
	}


# ==============================================================================
# MECHANISM 1: Concentric Rotating Rune Dial Obelisk
# ==============================================================================

func inspect_rune_obelisk(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	actor["clues_inspected"] = int(actor["clues_inspected"]) + 1
	tick_count += 1
	var ob: Dictionary = _mechanisms["rune_dial_obelisk"]
	var clue := String(ob["clue_inscription"])
	for ln: String in clue.split(". ", false):
		_emit_audio_caption(sid, ScreenWords.w("dungeon.puzzle_engine.the_carved_frieze"), "ui_click", ln.trim_suffix(".") + ".", "info", SoundBank.BUS_SFX)
	return {
		"ok": true,
		"slot_id": sid,
		"clue_inscription": clue,
		"current_rings": _obelisk_ring_descriptors(ob["rings"] as Array),
		"target_rings": _obelisk_ring_descriptors(ob["target_rings"] as Array),
		"gear_ratios": RING_GEAR_RATIOS.duplicate(true),
		"solved": bool(ob["solved"]),
	}


func turn_rune_ring(slot_id: int, ring_index: int, delta_steps: int = 1) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	if ring_index < 0 or ring_index >= 3:
		return {"ok": false, "error": "invalid_ring_index"}
	if delta_steps == 0:
		return {"ok": false, "error": "zero_delta"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var ob: Dictionary = _mechanisms["rune_dial_obelisk"]
	if bool(ob["solved"]):
		return {
			"ok": true,
			"already_solved": true,
			"rings": (ob["rings"] as Array).duplicate(),
			"ring_symbols": _obelisk_ring_descriptors(ob["rings"] as Array),
			"solved": true,
		}

	var rings: Array = ob["rings"]
	var ratios: Array = RING_GEAR_RATIOS[ring_index]
	var shifted: Array[String] = []
	for i in 3:
		var ratio := int(ratios[i])
		if ratio != 0:
			var next_v := posmod(int(rings[i]) + delta_steps * ratio, RUNE_SYMBOLS.size())
			rings[i] = next_v
			var sym := RUNE_SYMBOLS[next_v]
			shifted.append(ScreenWords.w("dungeon.puzzle_engine.the_to_the", {"ring_names": RING_NAMES[i], "sym": sym.to_lower()}))

	ob["turns_count"] = int(ob["turns_count"]) + 1
	var aligned := _rings_match(rings, ob["target_rings"] as Array)

	_emit_audio_caption(
		sid,
		String(actor["actor_name"]),
		"spell_earth_cast",
		ScreenWords.w("dungeon.puzzle_engine.turns_the_ring", {"actor_name": String(actor["actor_name"]), "ring_names": RING_NAMES[ring_index], "turns": ScreenWords.w(TURNS[clampi(posmod(absi(delta_steps), 6), 0, 5)]) if posmod(absi(delta_steps), 6) != 0 else ScreenWords.w("dungeon.puzzle_engine.full_round"), "delta_steps": " back" if delta_steps < 0 else "", "join": " and ".join(shifted)}),
		"info",
		SoundBank.BUS_SFX
	)

	var newly_solved := false
	if aligned:
		ob["solved"] = true
		ob["solved_by_slot"] = sid
		newly_solved = true
		_emit_audio_caption(
			sid,
			ScreenWords.w("dungeon.puzzle_engine.rune_obelisk"),
			"spell_sanctity_cast",
			ScreenWords.w("dungeon.puzzle_engine.the_three_rings_stand_as_the"),
			"success",
			SoundBank.BUS_SFX
		)
		_engage_vault_lock("rune_dial_obelisk", sid)

	return {
		"ok": true,
		"slot_id": sid,
		"ring_turned": RING_NAMES[ring_index],
		"delta_steps": delta_steps,
		"rings": rings.duplicate(),
		"ring_symbols": _obelisk_ring_descriptors(rings),
		"turns_count": int(ob["turns_count"]),
		"solved": bool(ob["solved"]),
		"newly_solved": newly_solved,
	}


## Computes the exact minimal coupled-gear delta vector [d_outer, d_middle, d_inner] (each in 0..5)
## to solve the obelisk from its current state via inverse of RING_GEAR_RATIOS mod 6.
func compute_rune_obelisk_solution_deltas() -> Array[int]:
	var ob: Dictionary = _mechanisms["rune_dial_obelisk"]
	var cur: Array = ob["rings"]
	var tgt: Array = ob["target_rings"]
	var d0 := posmod(int(tgt[0]) - int(cur[0]), 6)
	var mid_after_0 := posmod(int(cur[1]) + d0, 6)
	var d1 := posmod(int(tgt[1]) - mid_after_0, 6)
	var inner_after_1 := posmod(int(cur[2]) + d1, 6)
	var d2 := posmod(int(tgt[2]) - inner_after_1, 6)
	return [d0, d1, d2]


static func _rings_match(a: Array, b: Array) -> bool:
	if a.size() != 3 or b.size() != 3:
		return false
	return int(a[0]) == int(b[0]) and int(a[1]) == int(b[1]) and int(a[2]) == int(b[2])


static func _obelisk_ring_descriptors(rings: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in mini(3, rings.size()):
		var sym := RUNE_SYMBOLS[posmod(int(rings[i]), RUNE_SYMBOLS.size())]
		var sp: Dictionary = ScreenWords.said(RUNE_SPECS[sym])
		out.append({
			"ring": RING_NAMES[i],
			"symbol": sym,
			"glyph": String(sp["glyph"]),
			"shape_code": String(sp["shape_code"]),
			"relief": String(sp["relief"]),
			"accessible_tag": String(sp["accessible_tag"]),
		})
	return out


# ==============================================================================
# MECHANISM 2: Iron-Chain Counterweight Portcullis ($i64 Milli-kg + Co-op)
# ==============================================================================

func place_counterweight_crate(slot_id: int, plate_id: String, crate_kind: String = "ashlar_crate") -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	if not (plate_id in PLATE_IDS):
		return {"ok": false, "error": "invalid_plate_id"}
	if not CRATE_MASS_SPECS_MILLI_KG.has(crate_kind):
		return {"ok": false, "error": "invalid_crate_kind"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	var plate: Dictionary = (pc["plates"] as Dictionary)[plate_id]
	var crates: Array = plate["crates"]
	var mass := int(CRATE_MASS_SPECS_MILLI_KG[crate_kind])
	crates.append({"kind": crate_kind, "mass_milli_kg": mass, "placed_by_slot": sid})

	var prev_jam := bool(pc["jammed"])
	var prev_solved := bool(pc["solved"])
	_recompute_portcullis_state()
	return _emit_portcullis_feedback(sid, [sid], ScreenWords.w("dungeon.puzzle_engine.sets_on", {"actor_name": String(actor["actor_name"]), "crate_words": ScreenWords.w(CRATE_WORDS.get(crate_kind, "a weight")), "plate_words": ScreenWords.w(PLATE_WORDS.get(plate_id, "a plate"))}), prev_jam, prev_solved)


func remove_counterweight_crate(slot_id: int, plate_id: String) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	if not (plate_id in PLATE_IDS):
		return {"ok": false, "error": "invalid_plate_id"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	var plate: Dictionary = (pc["plates"] as Dictionary)[plate_id]
	var crates: Array = plate["crates"]
	if crates.is_empty():
		return {"ok": false, "error": "plate_empty"}
	var removed: Dictionary = crates.pop_back()

	var prev_jam := bool(pc["jammed"])
	var prev_solved := bool(pc["solved"])
	_recompute_portcullis_state()
	return _emit_portcullis_feedback(sid, [sid], ScreenWords.w("dungeon.puzzle_engine.lifts_off", {"actor_name": String(actor["actor_name"]), "kind": ScreenWords.w(CRATE_WORDS.get(String(removed["kind"]), "a weight")), "plate_words": ScreenWords.w(PLATE_WORDS.get(plate_id, "a plate"))}), prev_jam, prev_solved)


func step_on_portcullis_plate(slot_id: int, plate_id: String) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	if not (plate_id in PLATE_IDS):
		return {"ok": false, "error": "invalid_plate_id"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	_remove_slot_from_plates(sid)
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	var plate: Dictionary = (pc["plates"] as Dictionary)[plate_id]
	var actor_slots: Array = plate["actor_slots"]
	if not (sid in actor_slots):
		actor_slots.append(sid)
		actor_slots.sort()
	actor["standing_plate"] = plate_id

	var prev_jam := bool(pc["jammed"])
	var prev_solved := bool(pc["solved"])
	_recompute_portcullis_state()
	var participants := _portcullis_active_slots()
	return _emit_portcullis_feedback(
		sid,
		participants if not participants.is_empty() else [sid],
		ScreenWords.w("dungeon.puzzle_engine.steps_onto", {"actor_name": String(actor["actor_name"]), "plate_words": ScreenWords.w(PLATE_WORDS.get(plate_id, "a plate"))}),
		prev_jam,
		prev_solved
	)


func step_off_portcullis_plate(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var old_plate := String(actor["standing_plate"])
	_remove_slot_from_plates(sid)

	var prev_jam := bool((_mechanisms["counterweight_portcullis"] as Dictionary)["jammed"])
	var prev_solved := bool((_mechanisms["counterweight_portcullis"] as Dictionary)["solved"])
	_recompute_portcullis_state()
	return _emit_portcullis_feedback(
		sid,
		[sid],
		ScreenWords.w("dungeon.puzzle_engine.steps_off", {"actor_name": String(actor["actor_name"]), "plate_words": ScreenWords.w(PLATE_WORDS.get(old_plate, ScreenWords.w("dungeon.puzzle_engine.the_plate")))}),
		prev_jam,
		prev_solved
	)


func reset_portcullis_jam(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	if int(pc["total_load_milli_kg"]) > int(pc["overload_milli_kg"]):
		_emit_audio_caption(
			sid,
			ScreenWords.w("dungeon.puzzle_engine.portcullis_ratchet"),
			"door_locked",
			ScreenWords.w("dungeon.puzzle_engine.the_ratchet_will_not_come_free"),
			"warning",
			SoundBank.BUS_SFX
		)
		return {"ok": false, "error": "still_overloaded", "total_load_milli_kg": int(pc["total_load_milli_kg"]), "jammed": true}

	pc["jammed"] = false
	var prev_solved := bool(pc["solved"])
	_recompute_portcullis_state()
	_emit_audio_caption(
		sid,
		ScreenWords.w("dungeon.puzzle_engine.portcullis_ratchet"),
		"clang_metal",
		ScreenWords.w("dungeon.puzzle_engine.the_ratchet_comes_free_and_the"),
		"info",
		SoundBank.BUS_SFX
	)
	if bool(pc["solved"]) and not prev_solved:
		_engage_vault_lock("counterweight_portcullis", sid)
	return _portcullis_result_dict(sid, true, bool(pc["solved"]) and not prev_solved)


func clear_portcullis_plates(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	tick_count += 1
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	for pid: String in PLATE_IDS:
		var plate: Dictionary = (pc["plates"] as Dictionary)[pid]
		for asid: int in (plate["actor_slots"] as Array):
			if _slots.has(asid):
				(_slots[asid] as Dictionary)["standing_plate"] = ""
		plate["crates"] = []
		plate["actor_slots"] = []
		plate["load_milli_kg"] = 0
	pc["jammed"] = false
	pc["latched_open"] = false
	pc["coop_synchronized"] = false
	_recompute_portcullis_state()
	_emit_audio_caption(sid, ScreenWords.w("dungeon.puzzle_engine.portcullis"), "bars_rattle", ScreenWords.w("dungeon.puzzle_engine.the_plates_are_bare_the_gate"), "info", SoundBank.BUS_SFX)
	return _portcullis_result_dict(sid, true, false)


func _remove_slot_from_plates(sid: int) -> void:
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	for pid: String in PLATE_IDS:
		var plate: Dictionary = (pc["plates"] as Dictionary)[pid]
		var arr: Array = plate["actor_slots"]
		var idx := arr.find(sid)
		if idx >= 0:
			arr.remove_at(idx)
	if _slots.has(sid):
		(_slots[sid] as Dictionary)["standing_plate"] = ""


func _portcullis_active_slots() -> Array[int]:
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	var out: Array[int] = []
	for pid: String in PLATE_IDS:
		var plate: Dictionary = (pc["plates"] as Dictionary)[pid]
		for asid: int in (plate["actor_slots"] as Array):
			if not (asid in out):
				out.append(asid)
	out.sort()
	return out


func _recompute_portcullis_state() -> void:
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	var total := 0
	var plate_a_actors := 0
	var plate_b_actors := 0
	for pid: String in PLATE_IDS:
		var plate: Dictionary = (pc["plates"] as Dictionary)[pid]
		var load_mkg := 0
		for cr: Dictionary in (plate["crates"] as Array):
			load_mkg += int(cr["mass_milli_kg"])
		for asid: int in (plate["actor_slots"] as Array):
			if _slots.has(asid):
				load_mkg += int((_slots[asid] as Dictionary)["weight_milli_kg"])
		plate["load_milli_kg"] = load_mkg
		total += load_mkg
		if pid == "plate_a":
			plate_a_actors = (plate["actor_slots"] as Array).size()
		else:
			plate_b_actors = (plate["actor_slots"] as Array).size()

	pc["total_load_milli_kg"] = total
	var target := int(pc["target_milli_kg"])
	var tol := int(pc["tolerance_milli_kg"])
	var overload := int(pc["overload_milli_kg"])

	if total > overload:
		if not bool(pc["jammed"]):
			pc["jam_count"] = int(pc["jam_count"]) + 1
		pc["jammed"] = true
		pc["latched_open"] = false
		pc["lift_pct_milli"] = PORTCULLIS_JAM_LIFT_MILLI
		pc["coop_synchronized"] = false
		return

	if bool(pc["jammed"]):
		pc["lift_pct_milli"] = PORTCULLIS_JAM_LIFT_MILLI
		pc["latched_open"] = false
		pc["coop_synchronized"] = false
		return

	var balanced := absi(total - target) <= tol
	pc["coop_synchronized"] = balanced and plate_a_actors >= 1 and plate_b_actors >= 1
	if balanced:
		pc["lift_pct_milli"] = MILLI
		pc["latched_open"] = true
		pc["solved"] = true
		pc["solved_by_slots"] = _portcullis_active_slots()
	else:
		pc["latched_open"] = false
		if total <= target:
			pc["lift_pct_milli"] = clampi((total * MILLI) / maxi(1, target), 0, 950)
		else:
			var over := total - target
			var span := maxi(1, overload - target)
			pc["lift_pct_milli"] = clampi(MILLI - (over * 450) / span, 450, 950)


func _emit_portcullis_feedback(acting_slot: int, notify_slots: Array[int], action_text: String, prev_jam: bool, prev_solved: bool) -> Dictionary:
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	var total := int(pc["total_load_milli_kg"])
	var is_jam := bool(pc["jammed"])
	var is_solved := bool(pc["solved"])
	var newly_solved := is_solved and not prev_solved

	if is_jam and not prev_jam:
		_emit_audio_caption_many(
			notify_slots,
			ScreenWords.w("dungeon.puzzle_engine.portcullis_chain"),
			"bars_rattle",
			ScreenWords.w("dungeon.puzzle_engine.it_is_too_much_the_ratchet_jams", {"action_text": action_text}),
			"warning",
			SoundBank.BUS_SFX
		)
	elif bool(pc["latched_open"]):
		_emit_audio_caption_many(
			notify_slots,
			ScreenWords.w("dungeon.puzzle_engine.portcullis_gate"),
			"door_open",
			ScreenWords.w("dungeon.puzzle_engine.the_weights_balance_the_gate", {"action_text": action_text}),
			"success",
			SoundBank.BUS_SFX
		)
		if newly_solved:
			_engage_vault_lock("counterweight_portcullis", acting_slot)
	else:
		_emit_audio_caption(
			acting_slot,
			ScreenWords.w("dungeon.puzzle_engine.portcullis_chain"),
			"clang_metal",
			ScreenWords.w("dungeon.puzzle_engine.the_chain_carries_kg_it_wants", {"action_text": action_text, "roundi": roundi(total * 0.001), "target_milli_kg": roundi(int(pc["target_milli_kg"]) * 0.001)}),
			"info",
			SoundBank.BUS_SFX
		)
	return _portcullis_result_dict(acting_slot, true, newly_solved)


func _portcullis_result_dict(slot_id: int, ok: bool, newly_solved: bool) -> Dictionary:
	var pc: Dictionary = _mechanisms["counterweight_portcullis"]
	return {
		"ok": ok,
		"slot_id": slot_id,
		"total_load_milli_kg": int(pc["total_load_milli_kg"]),
		"target_milli_kg": int(pc["target_milli_kg"]),
		"lift_pct_milli": int(pc["lift_pct_milli"]),
		"jammed": bool(pc["jammed"]),
		"coop_synchronized": bool(pc["coop_synchronized"]),
		"latched_open": bool(pc["latched_open"]),
		"solved": bool(pc["solved"]),
		"newly_solved": newly_solved,
	}


# ==============================================================================
# MECHANISM 3: Three-Chamber Floodgate Sluice Cistern & MatterSim Fire Quench
# ==============================================================================

func turn_sluice_valve(slot_id: int, valve_id: String, transfer_mm: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	if not VALVE_SPECS.has(valve_id):
		return {"ok": false, "error": "invalid_valve_id"}
	if transfer_mm == 0:
		return {"ok": false, "error": "zero_transfer"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var fl: Dictionary = _mechanisms["floodgate_sluice_cistern"]
	var heights: Dictionary = fl["heights_mm"]
	var vspec: Dictionary = ScreenWords.said(VALVE_SPECS[valve_id])

	var src := String(vspec["from"]) if transfer_mm > 0 else String(vspec["to"])
	var dst := String(vspec["to"]) if transfer_mm > 0 else String(vspec["from"])
	var want_mm := absi(transfer_mm)
	var avail_mm := int(heights[src])
	var headroom_mm := int(CISTERN_MAX_MM[dst]) - int(heights[dst])
	var moved_mm := mini(want_mm, mini(avail_mm, headroom_mm))

	if moved_mm <= 0:
		_emit_audio_caption(
			sid,
			String(vspec["label"]),
			"door_locked",
			ScreenWords.w("dungeon.puzzle_engine.the_wheel_strains_and_stops_no", {"water_words": ScreenWords.w(WATER_WORDS[src]), "water_words2": ScreenWords.w(WATER_WORDS[dst])}),
			"warning",
			SoundBank.BUS_SFX
		)
		return {
			"ok": false,
			"error": "no_transfer_headroom",
			"moved_mm": 0,
			"heights_mm": heights.duplicate(true),
			"total_mm": _sum_cistern_mm(heights),
		}

	# Strictly volume-conserving $i64 integer transfer!
	heights[src] = int(heights[src]) - moved_mm
	heights[dst] = int(heights[dst]) + moved_mm
	fl["valve_turns"] = int(fl["valve_turns"]) + 1
	fl["raft_height_mm"] = int(heights["cistern_canal"])
	fl["upper_ledge_reachable"] = int(fl["raft_height_mm"]) >= RAFT_LEDGE_MIN_MM

	# Sync actor raft height state if standing on raft
	for asid: int in active_slots():
		var st: Dictionary = _slots[asid]
		if bool(st["on_raft"]):
			st["at_upper_ledge"] = bool(fl["upper_ledge_reachable"])

	var quench_triggered := false
	if bool(fl["fire_curtain_active"]) and int(heights["cistern_grate"]) >= FIRE_QUENCH_MIN_MM:
		fl["fire_curtain_active"] = false
		fl["fire_quenched"] = true
		fl["fire_heat_milli_c"] = FIRE_CURTAIN_QUENCHED_MILLI_C
		fl["steam_plume_milli"] = MILLI
		quench_triggered = true

	var prev_solved := bool(fl["solved"])
	var newly_solved := false
	if bool(fl["upper_ledge_reachable"]) and bool(fl["fire_quenched"]) and not prev_solved:
		fl["solved"] = true
		fl["solved_by_slot"] = sid
		newly_solved = true

	_emit_audio_caption(
		sid,
		String(vspec["label"]),
		"water_stream",
		ScreenWords.w("dungeon.puzzle_engine.cm_of_water_run_from_to", {"roundi": roundi(moved_mm * 0.1), "water_words": ScreenWords.w(WATER_WORDS[src]), "water_words2": ScreenWords.w(WATER_WORDS[dst])}),
		"info",
		SoundBank.BUS_SFX
	)

	if quench_triggered:
		_emit_audio_caption(
			sid,
			ScreenWords.w("dungeon.puzzle_engine.the_burning_grate"),
			"matter_quench_steam",
			ScreenWords.w("dungeon.puzzle_engine.the_water_reaches_the_burning"),
			"success",
			SoundBank.BUS_SFX
		)

	if newly_solved:
		_emit_audio_caption(
			sid,
			ScreenWords.w("dungeon.puzzle_engine.sluice_cistern"),
			"splash",
			ScreenWords.w("dungeon.puzzle_engine.the_raft_floats_level_with_the"),
			"success",
			SoundBank.BUS_SFX
		)
		_engage_vault_lock("floodgate_sluice_cistern", sid)

	return {
		"ok": true,
		"slot_id": sid,
		"valve_id": valve_id,
		"moved_mm": moved_mm,
		"heights_mm": heights.duplicate(true),
		"total_mm": _sum_cistern_mm(heights),
		"total_ml": _sum_cistern_mm(heights) * CISTERN_AREA_MILLI_M2,
		"raft_height_mm": int(fl["raft_height_mm"]),
		"upper_ledge_reachable": bool(fl["upper_ledge_reachable"]),
		"fire_curtain_active": bool(fl["fire_curtain_active"]),
		"fire_quenched": bool(fl["fire_quenched"]),
		"quench_triggered": quench_triggered,
		"steam_plume_milli": int(fl["steam_plume_milli"]),
		"solved": bool(fl["solved"]),
		"newly_solved": newly_solved,
	}


func board_timber_raft(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	tick_count += 1
	var fl: Dictionary = _mechanisms["floodgate_sluice_cistern"]
	actor["on_raft"] = true
	actor["at_upper_ledge"] = bool(fl["upper_ledge_reachable"])
	_emit_audio_caption(
		sid,
		String(actor["actor_name"]),
		"step_water_1",
		ScreenWords.w("dungeon.puzzle_engine.steps_onto_the_raft", {"actor_name": String(actor["actor_name"]), "upper_ledge_reachabl": ScreenWords.w("dungeon.puzzle_engine.the_ledge_is_an_easy_step_away") if bool(fl["upper_ledge_reachable"]) else ScreenWords.w("dungeon.puzzle_engine.it_lies_too_low_the_ledge_is")}),
		"info",
		SoundBank.BUS_SFX
	)
	return {
		"ok": true,
		"slot_id": sid,
		"on_raft": true,
		"raft_height_mm": int(fl["raft_height_mm"]),
		"upper_ledge_reachable": bool(fl["upper_ledge_reachable"]),
	}


static func _sum_cistern_mm(heights: Dictionary) -> int:
	return int(heights.get("cistern_upper", 0)) + int(heights.get("cistern_canal", 0)) + int(heights.get("cistern_grate", 0))


# ==============================================================================
# MECHANISM 4: Sacred Oil Brazier & 3 Rotatable 45° Bronze Mirrors
# ==============================================================================

func ignite_brazier(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var bm: Dictionary = _mechanisms["brazier_mirror_relay"]
	bm["brazier_lit"] = true

	var prev_solved := bool(bm["solved"])
	var trace := _retrace_mirror_beam()
	_emit_audio_caption(
		sid,
		ScreenWords.w("dungeon.puzzle_engine.sacred_brazier"),
		"matter_ignite",
		ScreenWords.w("dungeon.puzzle_engine.the_oil_in_the_brazier_takes"),
		"info",
		SoundBank.BUS_SFX
	)
	var newly_solved := _check_mirror_wax_melt(sid, prev_solved)
	return {
		"ok": true,
		"slot_id": sid,
		"brazier_lit": true,
		"beam_segments": trace["segments"],
		"beam_hit_type": String(trace["hit_type"]),
		"beam_hit_pos": trace["hit_pos"],
		"wax_seal_melted": bool(bm["wax_seal_melted"]),
		"solved": bool(bm["solved"]),
		"newly_solved": newly_solved,
	}


func rotate_mirror(slot_id: int, mirror_id: String, step_delta: int = 1) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	var bm: Dictionary = _mechanisms["brazier_mirror_relay"]
	var target_mirror: Dictionary = {}
	for m: Dictionary in (bm["mirrors"] as Array):
		if String(m["id"]) == mirror_id:
			target_mirror = m
			break
	if target_mirror.is_empty():
		return {"ok": false, "error": "invalid_mirror_id"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var new_step := posmod(int(target_mirror["angle_step"]) + step_delta, 8)
	target_mirror["angle_step"] = new_step
	target_mirror["angle_deg"] = new_step * 45
	bm["rotations_count"] = int(bm["rotations_count"]) + 1

	var prev_solved := bool(bm["solved"])
	var trace := _retrace_mirror_beam()
	_emit_audio_caption(
		sid,
		String(target_mirror["label"]),
		"clang_metal",
		ScreenWords.w("dungeon.puzzle_engine.the_mirror_turns", {"brazier_lit": (ScreenWords.w("dungeon.puzzle_engine.the_light", {"hit_type": ScreenWords.w(BEAM_WORDS.get(String(trace["hit_type"]), ScreenWords.w("dungeon.puzzle_engine.is_lost_in_the_dark")))}) if bool(bm["brazier_lit"]) else ScreenWords.w("dungeon.puzzle_engine.there_is_no_light_yet_for_it_to"))}),
		"info",
		SoundBank.BUS_SFX
	)
	var newly_solved := _check_mirror_wax_melt(sid, prev_solved)
	return {
		"ok": true,
		"slot_id": sid,
		"mirror_id": mirror_id,
		"angle_step": new_step,
		"angle_deg": int(target_mirror["angle_deg"]),
		"brazier_lit": bool(bm["brazier_lit"]),
		"beam_segments": trace["segments"],
		"beam_hit_type": String(trace["hit_type"]),
		"beam_hit_pos": trace["hit_pos"],
		"wax_seal_melted": bool(bm["wax_seal_melted"]),
		"solved": bool(bm["solved"]),
		"newly_solved": newly_solved,
	}


func set_mirror_angle_step(slot_id: int, mirror_id: String, angle_step: int) -> Dictionary:
	var bm: Dictionary = _mechanisms["brazier_mirror_relay"]
	for m: Dictionary in (bm["mirrors"] as Array):
		if String(m["id"]) == mirror_id:
			var cur := int(m["angle_step"])
			var delta := posmod(angle_step - cur, 8)
			if delta == 0:
				return rotate_mirror(slot_id, mirror_id, 0)
			return rotate_mirror(slot_id, mirror_id, delta)
	return {"ok": false, "error": "invalid_mirror_id"}


func _check_mirror_wax_melt(slot_id: int, prev_solved: bool) -> bool:
	var bm: Dictionary = _mechanisms["brazier_mirror_relay"]
	if bool(bm["brazier_lit"]) and String(bm["beam_hit_type"]) == "wax_seal":
		bm["wax_seal_integrity_milli"] = 0
		bm["wax_seal_melted"] = true
		bm["solved"] = true
		if not prev_solved:
			bm["solved_by_slot"] = slot_id
			_emit_audio_caption(
				slot_id,
				ScreenWords.w("dungeon.puzzle_engine.reliquary_clasp"),
				"spell_heat_impact",
				ScreenWords.w("dungeon.puzzle_engine.the_light_finds_the_clasp_and"),
				"success",
				SoundBank.BUS_SFX
			)
			_engage_vault_lock("brazier_mirror_relay", slot_id)
			return true
	return false


func _retrace_mirror_beam() -> Dictionary:
	var bm: Dictionary = _mechanisms["brazier_mirror_relay"]
	if not bool(bm["brazier_lit"]):
		bm["beam_segments"] = []
		bm["beam_hit_type"] = "unlit"
		bm["beam_hit_pos"] = [BRAZIER_POS_X, BRAZIER_POS_Y]
		return {"segments": [], "hit_type": "unlit", "hit_pos": [BRAZIER_POS_X, BRAZIER_POS_Y]}

	var mirror_by_cell: Dictionary = {}
	for m: Dictionary in (bm["mirrors"] as Array):
		var key := "%d,%d" % [int(m["x"]), int(m["y"])]
		mirror_by_cell[key] = m

	var pillar_set: Dictionary = {}
	for p: Array in MIRROR_PILLARS:
		pillar_set["%d,%d" % [int(p[0]), int(p[1])]] = true

	var segments: Array[Dictionary] = []
	var visited_bounces: Dictionary = {}
	var x := BRAZIER_POS_X
	var y := BRAZIER_POS_Y
	var dir := BRAZIER_DIR
	var hit_type := "wall"
	var hit_pos := [x, y]

	for _bounce in 12:
		var seg_start_x := x
		var seg_start_y := y
		var dx := DIR_DX[dir]
		var dy := DIR_DY[dir]
		var terminated := false

		for _step in 24:
			var nx := x + dx
			var ny := y + dy
			if nx < 0 or nx >= MIRROR_GRID_W or ny < 0 or ny >= MIRROR_GRID_H:
				segments.append({
					"x0": seg_start_x, "y0": seg_start_y, "x1": x, "y1": y,
					"dir": DIR_NAMES[dir], "end_kind": "wall",
				})
				hit_type = "wall"
				hit_pos = [x, y]
				terminated = true
				break

			x = nx
			y = ny
			var ckey := "%d,%d" % [x, y]

			if x == WAX_CLASP_POS_X and y == WAX_CLASP_POS_Y:
				segments.append({
					"x0": seg_start_x, "y0": seg_start_y, "x1": x, "y1": y,
					"dir": DIR_NAMES[dir], "end_kind": "wax_seal",
				})
				hit_type = "wax_seal"
				hit_pos = [x, y]
				terminated = true
				break

			if pillar_set.has(ckey):
				segments.append({
					"x0": seg_start_x, "y0": seg_start_y, "x1": x, "y1": y,
					"dir": DIR_NAMES[dir], "end_kind": "pillar",
				})
				hit_type = "pillar"
				hit_pos = [x, y]
				terminated = true
				break

			if x == BRAZIER_POS_X and y == BRAZIER_POS_Y:
				segments.append({
					"x0": seg_start_x, "y0": seg_start_y, "x1": x, "y1": y,
					"dir": DIR_NAMES[dir], "end_kind": "brazier_return",
				})
				hit_type = "brazier_return"
				hit_pos = [x, y]
				terminated = true
				break

			if mirror_by_cell.has(ckey):
				var m: Dictionary = mirror_by_cell[ckey]
				var m_step := int(m["angle_step"])
				var normal_dir := posmod(m_step + 2, 8)
				var dot_val := DIR_DX[dir] * DIR_DX[normal_dir] + DIR_DY[dir] * DIR_DY[normal_dir]
				var grazing := (dir % 4) == (m_step % 4)
				if dot_val >= 0 or grazing:
					segments.append({
						"x0": seg_start_x, "y0": seg_start_y, "x1": x, "y1": y,
						"dir": DIR_NAMES[dir], "end_kind": "mirror_back",
					})
					hit_type = "mirror_back"
					hit_pos = [x, y]
					terminated = true
					break

				var next_dir := posmod(2 * m_step - dir, 8)
				var bkey := "%d,%d,%d" % [x, y, next_dir]
				segments.append({
					"x0": seg_start_x, "y0": seg_start_y, "x1": x, "y1": y,
					"dir": DIR_NAMES[dir], "end_kind": String(m["id"]),
				})
				if visited_bounces.has(bkey):
					hit_type = "mirror_loop"
					hit_pos = [x, y]
					terminated = true
					break
				visited_bounces[bkey] = true
				dir = next_dir
				break

		if terminated:
			break

	bm["beam_segments"] = segments
	bm["beam_hit_type"] = hit_type
	bm["beam_hit_pos"] = hit_pos
	return {"segments": segments.duplicate(true), "hit_type": hit_type, "hit_pos": hit_pos.duplicate()}


# ==============================================================================
# MECHANISM 5: Acoustic Bell Flagstones (G-33 Deaf/Muted 100% Visual Cues)
# ==============================================================================

func inspect_acoustic_frieze(slot_id: int) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	actor["clues_inspected"] = int(actor["clues_inspected"]) + 1
	tick_count += 1
	var ac: Dictionary = _mechanisms["acoustic_bell_flagstones"]
	var seq: Array = ac["target_sequence"]
	var glyphs: Array[String] = []
	var cue_cards: Array[Dictionary] = []
	for st_id: String in seq:
		var sp: Dictionary = ScreenWords.said(FLAGSTONE_SPECS[st_id])
		glyphs.append(String(sp["glyph"]))
		cue_cards.append({
			"stone_id": st_id,
			"glyph": String(sp["glyph"]),
			"note": String(sp["note"]),
			"pulse_pattern": String(sp["pulse_pattern"]),
			"visual_cue": String(sp["visual_cue"]),
			"accessible_tag": String(sp["accessible_tag"]),
		})
	var caption := ScreenWords.w("dungeon.puzzle_engine.the_frieze_gives_the_order", {"join": ", then ".join(glyphs)})
	_emit_audio_caption(sid, ScreenWords.w("dungeon.puzzle_engine.bell_frieze"), "ui_notice_chime", caption, "info", SoundBank.BUS_SFX)
	return {
		"ok": true,
		"slot_id": sid,
		"target_sequence": seq.duplicate(),
		"visual_glyph_sequence": (ac["target_visual_glyphs"] as Array).duplicate(),
		"cue_cards": cue_cards,
		"caption_text": caption,
	}


func step_flagstone(slot_id: int, stone_id: String) -> Dictionary:
	var actor := _ensure_slot(slot_id)
	var sid := int(actor["slot_id"])
	if not FLAGSTONE_SPECS.has(stone_id):
		return {"ok": false, "error": "invalid_flagstone_id"}

	tick_count += 1
	actor["actions_taken"] = int(actor["actions_taken"]) + 1
	var ac: Dictionary = _mechanisms["acoustic_bell_flagstones"]
	var sp: Dictionary = ScreenWords.said(FLAGSTONE_SPECS[stone_id])
	var sfx_cue := String(sp["sfx_cue"])
	var visual_cue := String(sp["visual_cue"])
	var glyph := String(sp["glyph"])
	ac["steps_taken"] = int(ac["steps_taken"]) + 1
	ac["last_visual_cue"] = visual_cue

	if bool(ac["solved"]):
		_emit_audio_caption(sid, String(sp["label"]), sfx_cue, ScreenWords.w("dungeon.puzzle_engine.the_stone_hums_softly_its_seal", {"glyph": glyph}), "info", SoundBank.BUS_SFX)
		return {
			"ok": true,
			"slot_id": sid,
			"stone_id": stone_id,
			"matched": true,
			"reset_triggered": false,
			"visual_glyph": glyph,
			"visual_cue": visual_cue,
			"sfx_cue": sfx_cue,
			"progress_index": int(ac["progress_index"]),
			"solved": true,
			"newly_solved": false,
		}

	var seq: Array = ac["target_sequence"]
	var prog := int(ac["progress_index"])
	var expected := String(seq[prog])

	if stone_id == expected:
		prog += 1
		ac["progress_index"] = prog
		(ac["lit_stones"] as Array).append(stone_id)
		_emit_audio_caption(
			sid,
			String(sp["label"]),
			sfx_cue,
			ScreenWords.w("dungeon.puzzle_engine.the_stone_rings_true_and_its", {"glyph": glyph, "prog": prog, "seq": seq.size()}),
			"info",
			SoundBank.BUS_SFX
		)
		var newly_solved := false
		if prog >= seq.size():
			ac["solved"] = true
			ac["solved_by_slot"] = sid
			newly_solved = true
			_emit_audio_caption(
				sid,
				ScreenWords.w("dungeon.puzzle_engine.bell_choir"),
				"ui_level_unlock",
				ScreenWords.w("dungeon.puzzle_engine.all_four_marks_are_lit_and_the"),
				"success",
				SoundBank.BUS_SFX
			)
			_engage_vault_lock("acoustic_bell_flagstones", sid)
		return {
			"ok": true,
			"slot_id": sid,
			"stone_id": stone_id,
			"matched": true,
			"reset_triggered": false,
			"visual_glyph": glyph,
			"visual_cue": visual_cue,
			"sfx_cue": sfx_cue,
			"progress_index": prog,
			"solved": bool(ac["solved"]),
			"newly_solved": newly_solved,
		}
	else:
		ac["progress_index"] = 0
		ac["lit_stones"] = []
		ac["reset_count"] = int(ac["reset_count"]) + 1
		var reset_visual := ScreenWords.w("dungeon.puzzle_engine.rings_out_of_turn_the_stones", {"glyph": glyph})
		ac["last_visual_cue"] = reset_visual
		_emit_audio_caption(
			sid,
			ScreenWords.w("dungeon.reliquary_bridge.the_bell_stones_2"),
			"spell_earth_cast",
			ScreenWords.w("dungeon.puzzle_engine.the_wrong_stone_the_floor", {"glyph": glyph}),
			"warning",
			SoundBank.BUS_SFX
		)
		return {
			"ok": true,
			"slot_id": sid,
			"stone_id": stone_id,
			"matched": false,
			"reset_triggered": true,
			"visual_glyph": glyph,
			"visual_cue": reset_visual,
			"sfx_cue": "spell_earth_cast",
			"progress_index": 0,
			"reset_count": int(ac["reset_count"]),
			"solved": false,
			"newly_solved": false,
		}


# ==============================================================================
# Master Reliquary Vault Seal & Chronicle Discovery Record
# ==============================================================================

## A vault that was emptied on an earlier visit: the seals stay broken and nothing lies in it.
func open_emptied() -> void:
	for id: String in _mechanisms:
		(_mechanisms[id] as Dictionary)["solved"] = true
	_vault["engaged_locks"] = MECHANISM_IDS.duplicate()
	_vault["locks_engaged_count"] = MECHANISM_IDS.size()
	_vault["vault_unlocked"] = true
	_vault["emptied"] = true
	_vault["chronicle_record"] = {"relics": [], "total_treasure_pence": 0,
		"chronicle_summary": ScreenWords.w("dungeon.puzzle_engine.the_seals_are_broken_and_the")}


func _engage_vault_lock(mechanism_id: String, acting_slot: int) -> void:
	var engaged: Array = _vault["engaged_locks"]
	if not (mechanism_id in engaged):
		engaged.append(mechanism_id)
		engaged.sort()
		_vault["locks_engaged_count"] = engaged.size()

	if engaged.size() >= int(_vault["locks_required_count"]) and not bool(_vault["vault_unlocked"]):
		_vault["vault_unlocked"] = true
		_vault["unlocked_at_tick"] = tick_count
		_vault["unlocked_by_slot"] = acting_slot

		var rec_id := CHRONICLE_ID_TAG | (_next_chronicle_seq << 16) | (RealmRng.draw_u64(sim_seed, acting_slot, RealmRng.STREAM_QST_REWARD, 901, _next_chronicle_seq) & 0xFFFF)
		_next_chronicle_seq += 1

		var total_pence := 0
		var loot_copy: Array[Dictionary] = []
		for item: Dictionary in ScreenWords.said(VAULT_TREASURE_TABLE):
			loot_copy.append(item.duplicate(true))
			total_pence += int(item["value_pence"])

		_vault["chronicle_record"] = {
			"record_id": rec_id,
			"entry_kind": "secret_vault_discovery",
			"vault_name": vault_name,
			"chamber_id": chamber_id,
			"unlocked_at_tick": tick_count,
			"unlocked_by_slot": acting_slot,
			"party_slots": active_slots(),
			"locks_engaged": engaged.duplicate(),
			"total_treasure_pence": total_pence,
			"relics": loot_copy,
			"chronicle_summary": ScreenWords.w("dungeon.puzzle_engine.all_five_ancient_seals_of_the", {"vault_name": vault_name, "money": VoiceWords.money(total_pence)}),
		}

		_emit_audio_caption(
			acting_slot,
			ScreenWords.w("dungeon.puzzle_engine.master_vault"),
			"door_open",
			ScreenWords.w("dungeon.puzzle_engine.the_last_seal_lets_go_the_iron", {"vault_name": vault_name}),
			"success",
			SoundBank.BUS_SFX
		)
		_emit_audio_caption(
			acting_slot,
			ScreenWords.w("dungeon.puzzle_engine.the_coffer"),
			"ui_coin_clink",
			ScreenWords.w("dungeon.puzzle_engine.what_the_saint_kept_lies_open", {"loot_copy": loot_copy.size(), "money": VoiceWords.money(total_pence)}),
			"success",
			SoundBank.BUS_SFX
		)


func get_mechanism_state(mechanism_id: String) -> Dictionary:
	if not _mechanisms.has(mechanism_id):
		return {}
	return (_mechanisms[mechanism_id] as Dictionary).duplicate(true)


func get_all_mechanisms() -> Dictionary:
	return _mechanisms.duplicate(true)


func get_master_vault_state() -> Dictionary:
	return _vault.duplicate(true)


func get_full_telemetry() -> Dictionary:
	return {
		"vault_name": vault_name,
		"chamber_id": chamber_id,
		"tick_count": tick_count,
		"active_slots": active_slots(),
		"mechanisms": _mechanisms.duplicate(true),
		"vault": _vault.duplicate(true),
		"catalog_count": _catalog_count,
	}


# ==============================================================================
# Verified 146-SFX Audio & Strictly Per-Slot Isolated CaptionStrip Emitter
# ==============================================================================

func _emit_audio_caption(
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
		-30,
		30
	)
	var pitch_milli := MILLI + pitch_delta

	var audio_rec := {
		"seq": event_seq,
		"slot_seq": slot_seq,
		"tick": tick_count,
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
		"tick": tick_count,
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
			28.0,
			caption_text
		)
		audio_rec["played_live"] = bool(receipt.get("ok", false))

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


func _emit_audio_caption_many(
	slot_ids: Array[int],
	speaker: String,
	cue_id: String,
	caption_text: String,
	severity: String,
	bus: StringName
) -> void:
	var seen: Dictionary = {}
	var sorted_ids := slot_ids.duplicate()
	sorted_ids.sort()
	for sid: int in sorted_ids:
		if not seen.has(sid):
			seen[sid] = true
			_emit_audio_caption(sid, speaker, cue_id, caption_text, severity, bus)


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
# Lossless `$i64` Export / Import & Canonical SHA-256 Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd := (_slots[sid] as Dictionary).duplicate(true)
		sd["slot_id_i64"] = RealmRng.to_hex64(sid)
		slots_out[str(sid)] = sd

	var raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"sim_seed": sim_seed,
		"chamber_id": chamber_id,
		"vault_name": vault_name,
		"tick_count": tick_count,
		"event_seq": event_seq,
		"next_chronicle_seq": _next_chronicle_seq,
		"catalog_count": _catalog_count,
		"slots": slots_out,
		"mechanisms": _mechanisms.duplicate(true),
		"vault": _vault.duplicate(true),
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

	sim_seed = int(root_d.get("sim_seed", 7731773177317731))
	chamber_id = int(root_d.get("chamber_id", CHAMBER_ID_TAG))
	vault_name = String(root_d.get("vault_name", ScreenWords.w("dungeon.reliquary_bridge.sunken_reliquary_of_saint")))
	tick_count = int(root_d.get("tick_count", 0))
	event_seq = int(root_d.get("event_seq", 0))
	_next_chronicle_seq = int(root_d.get("next_chronicle_seq", 1))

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
			_restore_slot_types(sd, sid)
			new_slots[sid] = sd

	_slots = new_slots
	var mech_v: Variant = root_d.get("mechanisms", {})
	if mech_v is Dictionary:
		_mechanisms = (mech_v as Dictionary).duplicate(true)
	var vault_v: Variant = root_d.get("vault", {})
	if vault_v is Dictionary:
		_vault = (vault_v as Dictionary).duplicate(true)

	_audio_log.clear()
	for a_v: Variant in (root_d.get("audio_log", []) as Array):
		if a_v is Dictionary:
			_audio_log.append((a_v as Dictionary).duplicate(true))
	_caption_log.clear()
	for c_v: Variant in (root_d.get("caption_log", []) as Array):
		if c_v is Dictionary:
			_caption_log.append((c_v as Dictionary).duplicate(true))

	return {"ok": true, "slots": _slots.size(), "tick_count": tick_count}


func _restore_slot_types(sd: Dictionary, sid: int) -> void:
	sd["slot_id"] = sid
	for ik: String in ["person_id", "weight_milli_kg", "actions_taken", "clues_inspected", "cue_seq"]:
		sd[ik] = int(sd.get(ik, 0))
	for bk: String in ["on_raft", "at_upper_ledge"]:
		sd[bk] = bool(sd.get(bk, false))


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())


# ==============================================================================
# Fixed-Point Formatting Helpers
# ==============================================================================

static func format_milli_kg(milli_kg: int) -> String:
	var abs_v := absi(milli_kg)
	var whole := abs_v / MILLI
	var tenth := (abs_v % MILLI) / 100
	var sign_s := "-" if milli_kg < 0 else ""
	return "%s%d.%d kg" % [sign_s, whole, tenth]
