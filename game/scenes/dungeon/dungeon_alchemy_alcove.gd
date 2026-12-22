class_name DungeonAlchemyAlcove
extends Node3D
## Wave 10A Live Interactive Sunken Vault Alchemist's Alcove, Sanctified Font &
## Crypt Lore Lectern mounted inside `SunkenVaultDungeon` (`game/scenes/dungeon/dungeon.gd`),
## grounded on verified solid floor flagstones and >= 3.5 m clear of the Wave 7 Reliquary
## Altar and all 8 Wave 8B Braziers, Traps & Vault Warden landmarks.
##
## Three grounded subterranean sanctuary landmarks:
##   1. Alchemist's Alembic Bench (`alchemy_bench`):
##        - Grounded stone apothecary table with brass alembic still, glowing emerald & amber
##          glass phials, mortar & pestle, and green-tinted lantern `OmniLight3D`.
##        - Backed live by `HerbalismSim` + `M9AlchemyForge` + `ItemLedger` (genuine `$i64`
##          alchemical items & Illustrated Herbal field entries).
##        - Actions: Distill Torch-Oil Flask (extends sightline & grants oil charges),
##          Brew Venom-Ward Antidote (counters vault needle trap venom),
##          Mix Ironbark Tincture (grants temporary poise buff for the Vault Warden duel!).
##   2. Sanctified Restorative Font (`sanctified_font`):
##        - Grounded carved limestone basin filled with shimmering sapphire spring water,
##          hammered bronze basin rim, and cool-cyan reflection `OmniLight3D`.
##        - Actions: Drink from the Vault Spring (restores delver HP & Stamina cleanly and
##          syncs live restoration into `hazards_warden` if mounted!), Anoint Blade with
##          Consecrated Water, Offer Silver Coin for Delver's Blessing (per-slot offerings).
##   3. Carved Crypt Lore Lectern (`crypt_lectern`):
##        - Grounded iron-bound stone reading lectern holding an illuminated vellum codex
##          with twin flickering tallow tapers and unlockable Crypt Scholar halo.
##        - Actions: Decipher 4 Carved Crypt Lore Tablets (`0/4 -> 4/4` per slot), earning
##          the Crypt Scholar bonus (+350p valor) and genuine Reliquary & Warden tactical hints.
##
## Strict Architectural Guarantees:
##   - ZERO player singletons (all phials, vitals, offerings, blessings, tablets keyed by `slot_id: int`).
##   - ZERO raw input tokens — canonical `InputMap` actions only.
##   - ZERO raw RNG — deterministic `DeterministicRng` (`RealmRng`) only.
##   - Lossless JSON-safe `$i64` `export_state_dict()` / `import_state_dict()` & 0-orphan teardown.

const ModalCard := preload("res://ui/kit/modal_card.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const DeterministicRng := preload("res://core/rng.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const GlowShadowsT := preload("res://scenes/dungeon/dungeon_glow_shadows.gd")

signal panel_opened(station_id: String, slot_id: int)
signal panel_closed(slot_id: int)
signal reagent_brewed(recipe_id: String, slot_id: int, receipt: Dictionary)
signal font_blessing_granted(rite_id: String, slot_id: int, receipt: Dictionary)
signal tablet_deciphered(tablet_id: String, slot_id: int, receipt: Dictionary)
signal scholar_mastery_awarded(slot_id: int, reward_record: Dictionary)

const SCHEMA_FORMAT := "realm_dungeon_alchemy_alcove/1"
const SCHEMA_VERSION := 1
const DEFAULT_SEED := 9104100410041004  # > 2^53 to genuinely exercise lossless $i64 JSON encoding
const MAX_SLOT_ID := 15
const SOUNDS_CATALOG_PATH := "res://audio/sounds.json"

const STATION_INTERACT_REACH_M := 3.4
const STARTING_SILVER_PENCE := 250
const SILVER_OFFERING_PENCE := 25
const CRYPT_SCHOLAR_BONUS_PENCE := 350
const TORCH_OIL_SIGHTLINE_STEP_MILLI := 150
const TORCH_OIL_SIGHTLINE_CAP_MILLI := 450
const IRONBARK_POISE_BONUS_MILLI := 25000
const IRONBARK_DUEL_BEATS := 6
const SPRING_HEAL_HP_MILLI := 45000
const SPRING_RESTORE_STAM_MILLI := 55000
const DEFAULT_MAX_HP_MILLI := 100000
const DEFAULT_MAX_STAM_MILLI := 100000
const DEFAULT_MAX_POISE_MILLI := 60000

const STATION_ORDER: Array[String] = [
	"alchemy_bench",
	"sanctified_font",
	"crypt_lectern",
]

## Grounded HALL north-central under-gallery alcove coordinates (voxel XZ).
## All 3 cells sit on verified solid flagstones strictly > 1.0 m inside HALL walls
## and >= 3.5 m clear of Reliquary Altar (283, 196), all 4 Braziers, all 3 Traps,
## the Vault Warden (212, 222), both Great Hall Pillars, and gallery timber posts.
const DEFAULT_STATION_SPECS := {
	"alchemy_bench": {
		"label": "old still",
		"short_label": "ALEMBIC BENCH",
		"voxel_xz": Vector2i(254, 118),
		"facing_deg": 24.0,
	},
	"sanctified_font": {
		"label": "spring",
		"short_label": "SANCTIFIED FONT",
		"voxel_xz": Vector2i(271, 135),
		"facing_deg": 0.0,
	},
	"crypt_lectern": {
		"label": "carved tablets",
		"short_label": "CRYPT LECTERN",
		"voxel_xz": Vector2i(286, 117),
		"facing_deg": -22.0,
	},
}

const RECIPE_ORDER: Array[String] = [
	"torch_oil_flask",
	"venom_ward_antidote",
	"ironbark_tincture",
]

const RECIPE_SPECS := {
	"torch_oil_flask": {
		"label": "Torch-Oil Flask",
		"button_text": "DISTILL TORCH-OIL FLASK",
		"reagent_summary": "Dune Myrrh Resin -> Oil Alembic Flask (heat)",
		"effect_summary": "+2 oil charges & +15% subterranean sightline (max +45%)",
		"audio_cue": "matter_ignite",
	},
	"venom_ward_antidote": {
		"label": "Venom-Ward Antidote",
		"button_text": "BREW VENOM-WARD ANTIDOTE",
		"reagent_summary": "Luminous Mycelia + Crimson Bloodcap -> Broad Decoction",
		"effect_summary": "+2 venom-ward charges countering Needle Trap venom",
		"audio_cue": "spell_water_cast",
	},
	"ironbark_tincture": {
		"label": "Ironbark Tincture",
		"button_text": "MIX IRONBARK TINCTURE",
		"reagent_summary": "Alpine Frostleaf + Bog-Willow Bark -> Poise Tonic",
		"effect_summary": "+25 temporary Poise for 6 Vault Warden duel beats",
		"audio_cue": "spell_earth_cast",
	},
}

const BLESSING_TIER_NAMES: Array[String] = [
	"None",
	"Lantern-Bearer's Grace (Tier I)",
	"Ward of Saint Aldric (Tier II)",
	"Sanctified Vanguard (Tier III)",
]

const TABLET_ORDER: Array[String] = [
	"builders_mirror_axiom",
	"song_of_five_flagstones",
	"oath_of_iron_warden",
	"seal_of_sunken_reliquary",
]

const TABLET_SPECS := {
	"builders_mirror_axiom": {
		"numeral": "I",
		"title": "The Builder's Mirror Axiom",
		"subtitle": "Reliquary Prism Geometry & Vault Sightlines",
		"inscription": "\"Fire travels straight where masonry stands proud. From the southern bronze brazier, send the beam due North, deflect East past the corner column, then bend South onto the crimson wax clasp.\"",
		"tactical_hint": "RELIQUARY HINT (Mechanism 4): Rotate bronze mirrors in 45° steps around pillars (1,1), (4,4), (5,3) & (7,1) to melt the wax seal at (4,6). Igniting the 4 Sunken Braziers grants +15% sightline each.",
	},
	"song_of_five_flagstones": {
		"numeral": "II",
		"title": "Song of the Five Flagstones",
		"subtitle": "Acoustic Bell Cadence & Coupled Rune Gears",
		"inscription": "\"Strike the inlaid apron bells in ascending choir, whether by ear or by carved glyph crest. On the Rune Dial turret, outer teeth drive the middle ring and middle teeth drive the inner; align Outer first, then Middle, then Inner.\"",
		"tactical_hint": "RELIQUARY HINT (Mechanisms 1 & 5): The 3-ring Rune Dial is lower-triangular — solve Outer -> Middle -> Inner in order. Every Acoustic Flagstone carries a G-33 visual glyph so silent delvers match the cadence cleanly.",
	},
	"oath_of_iron_warden": {
		"numeral": "III",
		"title": "Oath of the Iron Warden",
		"subtitle": "Crypt Sentinel Halberd Cadence & Poise Discipline",
		"inscription": "\"The Sentinel opens with a High Overhead sweep that yields to a crisp Timed Parry, leaving his stone cuirass staggered for a Riposte. Beware every fourth beat: his Unblockable Heavy shatters any raised shield and must be evaded by Sidestep Dodge.\"",
		"tactical_hint": "WARDEN DUEL HINT: Timed Parry the opening HIGH [UP-TRI] sweep -> punish with Heavy Overhead Riposte (1.75x) -> Sidestep Dodge UNBLOCKABLE HEAVY [OCTAGON!]. Mix Ironbark Tincture here for +25 Poise.",
	},
	"seal_of_sunken_reliquary": {
		"numeral": "IV",
		"title": "Seal of the Sunken Reliquary",
		"subtitle": "Counterweight Tolerance, Cistern Quench & Relics",
		"inscription": "\"Load the counterweight arch to exactly 150 kg within five — beyond 175 kg the iron ratchet jams fast. Open the sluice valves to float the raft at 1400 mm and drown the 680°C oil grate at 500 mm, unsealing Saint Aldric's four sacred relics.\"",
		"tactical_hint": "RELIQUARY HINT (Mechanisms 2 & 3): Hit 150 kg (±5 kg) on the Portcullis plates without crossing 175 kg. Transfer upper cistern water to float the raft (>= 1400 mm) and steam-quench the fire grate (>= 500 mm) for what the saint kept.",
	},
}

var alcove_seed: int = DEFAULT_SEED
var active_slot_id: int = 0
var active_station_id: String = "alchemy_bench"
var active_tablet_id: String = "builders_mirror_axiom"
var elapsed_s: float = 0.0
var is_panel_open: bool = false
var collision_enabled: bool = true

# Live simulations owned cleanly by DungeonAlchemyAlcove
var herbalism_sim: HerbalismSim = null
var craft_data: CraftingData = null
var item_ledger: ItemLedger = null
var alchemy_forge: M9AlchemyForge = null

var _is_setup: bool = false
var _torn_down: bool = false
var _owns_sound_bank: bool = false
var _sound_bank: SoundBank = null
var _dungeon_audio: DungeonAudio = null
var _hazards_warden: DungeonHazardsWarden = null
var _catalog_cues: Dictionary = {}
var _slot_caption_strips: Dictionary = {}      # int slot_id -> CaptionStrip
var _owned_caption_strips: Array[CaptionStrip] = []

# Grounded anchor coordinates
var _station_positions: Dictionary = {}        # String station_id -> Vector3
var _station_voxels: Dictionary = {}           # String station_id -> Vector2i

# Authoritative per-slot state (ZERO singletons)
var _slot_profiles: Dictionary = {}            # int slot_id -> Dictionary
var _station_stats: Dictionary = {}            # total aggregate counters
var _audio_receipts: Array[Dictionary] = []

# 3D scene handles
var _world_root: Node3D = null
var _bench_root: Node3D = null
var _bench_lantern_light: OmniLight3D = null
var _bench_phial_mats: Array[StandardMaterial3D] = []
var _bench_vapor_motes: Array[Dictionary] = []
var _bench_coil_glow_mat: StandardMaterial3D = null

var _font_root: Node3D = null
var _font_water_mesh: MeshInstance3D = null
var _font_water_mat: StandardMaterial3D = null
var _font_ripple_rings: Array[MeshInstance3D] = []
var _font_droplets: Array[Dictionary] = []
var _font_light: OmniLight3D = null
var _font_pulse_timer: float = 0.0

var _lectern_root: Node3D = null
var _lectern_taper_flames: Array[MeshInstance3D] = []
var _lectern_light: OmniLight3D = null
var _lectern_scholar_halo: MeshInstance3D = null

# Upright Dark-Stone UiSkin Overlay handles
var _overlay_canvas: CanvasLayer = null
var _dark_theme: Theme = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null
var _panel_root: Control = null
var _main_panel: PanelContainer = null

var _font_title: Font = null
var _font_label: Font = null
var _font_body: Font = null
var _font_body_bold: Font = null

var _lbl_panel_title: Label = null
var _lbl_panel_subtitle: Label = null
var _pill_panel_status: PanelContainer = null
var _tab_buttons: Dictionary = {}              # String station_id -> Button

var _lbl_strip_brews: Label = null
var _lbl_strip_vitals: Label = null
var _lbl_strip_lore: Label = null

# View 1: Alchemist's Alembic Bench
var _alchemy_view_box: VBoxContainer = null
var _lbl_alchemy_mastery: Label = null
var _lbl_alchemy_buffs: Label = null
var _lbl_alchemy_reagents: Label = null
var _lbl_alchemy_ledger: Label = null
var _lbl_alchemy_triad_status: Label = null
var _btn_torch_oil: Button = null
var _btn_venom_antidote: Button = null
var _btn_ironbark_tincture: Button = null

# View 2: Sanctified Restorative Font
var _font_view_box: VBoxContainer = null
var _lbl_font_vitals: Label = null
var _bar_font_hp: ProgressBar = null
var _bar_font_stam: ProgressBar = null
var _lbl_font_sync_note: Label = null
var _lbl_font_blade_status: Label = null
var _lbl_font_blessing_status: Label = null
var _btn_drink_spring: Button = null
var _btn_anoint_blade: Button = null
var _btn_offer_coin: Button = null

# View 3: Carved Crypt Lore Lectern
var _lectern_view_box: VBoxContainer = null
var _lbl_lectern_progress: Label = null
var _pill_scholar_badge: PanelContainer = null
var _tablet_buttons: Dictionary = {}           # String tablet_id -> Button
var _lbl_tablet_title: Label = null
var _lbl_tablet_subtitle: Label = null
var _lbl_tablet_inscription: Label = null
var _lbl_tablet_hint: Label = null

# Shared Footer
var _lbl_footer_meta: Label = null
var _lbl_footer_receipt: Label = null


func _ready() -> void:
	set_process(true)


func _exit_tree() -> void:
	if not _torn_down:
		prepare_for_teardown()


func _process(delta: float) -> void:
	if not _is_setup or _torn_down:
		return
	step_visuals(delta)


# ==============================================================================
# Lifecycle: Setup & Zero-Orphan Teardown
# ==============================================================================

func setup(
	placements: Dictionary,
	p_seed: int = DEFAULT_SEED,
	p_sound_bank: SoundBank = null,
	p_dungeon_audio: DungeonAudio = null,
	p_hazards_warden: DungeonHazardsWarden = null,
	p_collision_enabled: bool = true
) -> Dictionary:
	if _is_setup:
		prepare_for_teardown()

	_torn_down = false
	alcove_seed = p_seed
	elapsed_s = 0.0
	active_slot_id = 0
	active_station_id = "alchemy_bench"
	active_tablet_id = TABLET_ORDER[0]
	is_panel_open = false
	collision_enabled = p_collision_enabled
	_font_pulse_timer = 0.0
	_audio_receipts.clear()
	_slot_profiles.clear()
	_station_stats = {
		"total_brews": 0,
		"total_spring_drinks": 0,
		"total_blade_anointings": 0,
		"total_silver_offerings": 0,
		"total_tablets_deciphered": 0,
	}

	_parse_placements(placements)
	_load_sound_catalog()

	# Live HerbalismSim + CraftingData + ItemLedger + M9AlchemyForge
	herbalism_sim = HerbalismSim.new(alcove_seed + 101, 720, true)
	herbalism_sim.set_climate_state("Spring", "rain", 6500, 140)
	craft_data = CraftingData.new()
	item_ledger = ItemLedger.new(craft_data, alcove_seed + 202, 100, 720)
	alchemy_forge = M9AlchemyForge.new(craft_data, item_ledger, alcove_seed + 303)

	_dungeon_audio = p_dungeon_audio
	_hazards_warden = p_hazards_warden
	_setup_audio_bank(p_sound_bank)

	_build_3d_sanctuary_props()
	_build_overlay_ui()
	register_slot(0, {"actor_name": "Delver Slot 0"})
	ensure_slot_caption_strip(0)

	_sync_all_3d_visuals()
	_refresh_overlay_ui()
	step_visuals(0.05)

	_is_setup = true
	return {
		"ok": true,
		"stations": STATION_ORDER.size(),
		"alchemy_bench_position": _station_positions["alchemy_bench"],
		"sanctified_font_position": _station_positions["sanctified_font"],
		"crypt_lectern_position": _station_positions["crypt_lectern"],
		"biomes_loaded": herbalism_sim.biome_ids().size(),
		"catalog_cues": _catalog_cues.size(),
	}


func attach_hazards_warden(hw: DungeonHazardsWarden) -> void:
	_hazards_warden = hw
	if _is_setup:
		_refresh_overlay_ui()


func _parse_placements(placements: Dictionary) -> void:
	_station_positions.clear()
	_station_voxels.clear()
	var pos_map: Dictionary = placements.get("stations", placements) as Dictionary
	var vox_map: Dictionary = placements.get("station_voxels", {}) as Dictionary
	for sid_k: String in STATION_ORDER:
		_station_positions[sid_k] = pos_map.get(sid_k, Vector3.ZERO) as Vector3
		var dv: Vector2i = (DEFAULT_STATION_SPECS[sid_k] as Dictionary)["voxel_xz"] as Vector2i
		_station_voxels[sid_k] = vox_map.get(sid_k, dv) as Vector2i


func _load_sound_catalog() -> void:
	_catalog_cues.clear()
	if not FileAccess.file_exists(SOUNDS_CATALOG_PATH):
		return
	var raw := FileAccess.get_file_as_string(SOUNDS_CATALOG_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	for item_v: Variant in ((parsed as Dictionary).get("sounds", []) as Array):
		if item_v is Dictionary:
			var nm := String((item_v as Dictionary).get("name", "")).strip_edges().to_lower()
			if nm != "":
				_catalog_cues[nm] = true


func catalog_count() -> int:
	return _catalog_cues.size()


func _setup_audio_bank(external_bank: SoundBank) -> void:
	var was_master_muted := AudioServer.is_bus_mute(0)
	if external_bank != null and is_instance_valid(external_bank):
		_sound_bank = external_bank
		_owns_sound_bank = false
	else:
		var bank := SoundBank.new()
		bank.name = "AlchemyAlcoveSoundBank"
		bank.pool_3d_size = 6
		bank.pool_ui_size = 4
		add_child(bank)
		bank.setup()
		_sound_bank = bank
		_owns_sound_bank = true
	if was_master_muted:
		AudioServer.set_bus_mute(0, true)


func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_is_setup = false
	is_panel_open = false
	set_process(false)

	_hazards_warden = null
	_dungeon_audio = null

	if is_instance_valid(_sound_bank):
		for ch: Node in _sound_bank.get_children():
			if ch is AudioStreamPlayer:
				(ch as AudioStreamPlayer).stop()
				(ch as AudioStreamPlayer).stream = null
			elif ch is AudioStreamPlayer3D:
				(ch as AudioStreamPlayer3D).stop()
				(ch as AudioStreamPlayer3D).stream = null
		if _owns_sound_bank:
			if _sound_bank.get_parent() == self:
				remove_child(_sound_bank)
			_sound_bank.free()
	_sound_bank = null
	_owns_sound_bank = false

	for strip: CaptionStrip in _owned_caption_strips:
		if is_instance_valid(strip):
			strip.unbind()
			strip.clear_captions()
			if strip.get_parent() != null:
				strip.get_parent().remove_child(strip)
			strip.free()
	_owned_caption_strips.clear()
	_slot_caption_strips.clear()

	if is_instance_valid(_overlay_canvas):
		if _overlay_canvas.get_parent() == self:
			remove_child(_overlay_canvas)
		_overlay_canvas.free()
	_overlay_canvas = null
	_dark_theme = null
	_prompt_panel = null
	_prompt_label = null
	_panel_root = null
	_main_panel = null

	if is_instance_valid(_world_root):
		if _world_root.get_parent() == self:
			remove_child(_world_root)
		_world_root.free()
	_world_root = null

	_bench_root = null
	_bench_lantern_light = null
	_bench_phial_mats.clear()
	_bench_vapor_motes.clear()
	_bench_coil_glow_mat = null
	_font_root = null
	_font_water_mesh = null
	_font_water_mat = null
	_font_ripple_rings.clear()
	_font_droplets.clear()
	_font_light = null
	_lectern_root = null
	_lectern_taper_flames.clear()
	_lectern_light = null
	_lectern_scholar_halo = null

	_tab_buttons.clear()
	_tablet_buttons.clear()
	_lbl_panel_title = null
	_lbl_panel_subtitle = null
	_pill_panel_status = null
	_lbl_strip_brews = null
	_lbl_strip_vitals = null
	_lbl_strip_lore = null
	_alchemy_view_box = null
	_lbl_alchemy_mastery = null
	_lbl_alchemy_buffs = null
	_lbl_alchemy_reagents = null
	_lbl_alchemy_ledger = null
	_lbl_alchemy_triad_status = null
	_btn_torch_oil = null
	_btn_venom_antidote = null
	_btn_ironbark_tincture = null
	_font_view_box = null
	_lbl_font_vitals = null
	_bar_font_hp = null
	_bar_font_stam = null
	_lbl_font_sync_note = null
	_lbl_font_blade_status = null
	_lbl_font_blessing_status = null
	_btn_drink_spring = null
	_btn_anoint_blade = null
	_btn_offer_coin = null
	_lectern_view_box = null
	_lbl_lectern_progress = null
	_pill_scholar_badge = null
	_lbl_tablet_title = null
	_lbl_tablet_subtitle = null
	_lbl_tablet_inscription = null
	_lbl_tablet_hint = null
	_lbl_footer_meta = null
	_lbl_footer_receipt = null

	herbalism_sim = null
	alchemy_forge = null
	item_ledger = null
	craft_data = null


# ==============================================================================
# Multi-Slot Registration & Per-Slot CaptionStrip Isolation (Zero Singletons)
# ==============================================================================

func register_slot(slot_id: int, opts: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	var actor_name := String(opts.get("actor_name", "Delver Slot %d" % sid)).strip_edges()
	if actor_name == "":
		actor_name = "Delver Slot %d" % sid
	var person_id := int(opts.get("person_id", 6001 + sid))

	# A slot registered again with a name given (the vault, once its hero is known) takes that name.
	if _slot_profiles.has(sid) and opts.has("actor_name") and actor_name != "":
		(_slot_profiles[sid] as Dictionary)["actor_name"] = actor_name
	if not _slot_profiles.has(sid):
		_slot_profiles[sid] = {
			"slot_id": sid,
			"person_id": person_id,
			"actor_name": actor_name,
			# Alchemy Bench state (backed live by HerbalismSim + M9AlchemyForge)
			"torch_oil_flasks": 0,
			"oil_charges": 0,
			"sightline_bonus_milli": 0,
			"venom_antidotes": 0,
			"venom_ward_charges": 0,
			"venom_ward_active": false,
			"ironbark_tinctures": 0,
			"ironbark_poise_buff_active": false,
			"ironbark_poise_bonus_milli": 0,
			"ironbark_duel_beats_remaining": 0,
			"minted_alchemy_items": [],        # Array[Dictionary{recipe_id, item_id_hex, potency_milli}]
			# Sanctified Restorative Font state
			"delver_hp_milli": int(opts.get("hp_milli", DEFAULT_MAX_HP_MILLI)),
			"delver_max_hp_milli": int(opts.get("max_hp_milli", DEFAULT_MAX_HP_MILLI)),
			"delver_stamina_milli": int(opts.get("stamina_milli", DEFAULT_MAX_STAM_MILLI)),
			"delver_max_stamina_milli": int(opts.get("max_stamina_milli", DEFAULT_MAX_STAM_MILLI)),
			"spring_drinks_count": 0,
			"blade_anointed": false,
			"anointed_strikes_remaining": 0,
			"sanctified_edge_bonus_milli": 0,
			"silver_purse_pence": int(opts.get("silver_purse_pence", STARTING_SILVER_PENCE)),
			"silver_offerings_count": 0,
			"total_silver_offered_pence": 0,
			"delvers_blessing_active": false,
			"blessing_tier": 0,
			# Carved Crypt Lore Lectern state
			"discovered_tablets": [],          # Array[String] of tablet_ids
			"crypt_scholar_awarded": false,
			"scholar_valor_pence": 0,
			"last_receipt_text": "Sanctuary Alcove ready beneath the Vault gallery.",
		}
	else:
		(_slot_profiles[sid] as Dictionary)["actor_name"] = actor_name

	if item_ledger != null and not item_ledger.is_slot_active(sid):
		item_ledger.join_player(sid, person_id, actor_name, "Sunken Vault", "hearthfolk", 150)
	if herbalism_sim != null and not herbalism_sim.is_slot_active(sid):
		herbalism_sim.join_slot(sid, person_id, actor_name)
		_provision_slot_apothecary_stock(sid)
	if alchemy_forge != null and not alchemy_forge.has_slot(sid):
		alchemy_forge.register_slot(sid, {
			"person_id": person_id,
			"name": actor_name,
			"alchemy_skill": float(opts.get("alchemy_skill", 66.0)),
		})

	if _is_setup:
		_refresh_overlay_ui()
	return {"ok": true, "slot_id": sid, "actor_name": actor_name}


func _provision_slot_apothecary_stock(slot_id: int) -> void:
	if herbalism_sim == null or not herbalism_sim.is_slot_active(slot_id):
		return
	var stock_plan := [
		["myrrh_resin", "desert_dunes"],
		["luminous_mycelia", "underdeep"],
		["crimson_bloodcap", "mixed_forest"],
		["frostleaf", "alpine"],
		["bog_willow_bark", "fen"],
	]
	for idx in stock_plan.size():
		var pair: Array = stock_plan[idx]
		var sp_id := String(pair[0])
		var bio_id := String(pair[1])
		var sp_res := herbalism_sim.spawn_patch(sp_id, bio_id, 250 + slot_id * 7 + idx, 118 + idx, 1)
		if bool(sp_res.get("ok", false)):
			var pid := int(sp_res["patch_id"])
			herbalism_sim.forage_specimen(slot_id, pid, "root_sparing", item_ledger)
			herbalism_sim.dry_herb(slot_id, sp_id, 1, item_ledger)


func _ensure_slot_herb_stock(slot_id: int, required_species: Array) -> void:
	if herbalism_sim == null or not herbalism_sim.is_slot_active(slot_id):
		return
	var st := herbalism_sim.get_slot_state(slot_id)
	var dry_m: Dictionary = st.get("dried_herbs", {}) as Dictionary
	var fresh_m: Dictionary = st.get("fresh_herbs", {}) as Dictionary
	var biome_map := {
		"myrrh_resin": "desert_dunes",
		"luminous_mycelia": "underdeep",
		"crimson_bloodcap": "mixed_forest",
		"frostleaf": "alpine",
		"bog_willow_bark": "fen",
	}
	for sp_v: Variant in required_species:
		var sp_id := String(sp_v)
		var have_dry := int((dry_m.get(sp_id, {}) as Dictionary).get("qty", 0))
		var have_fresh := int((fresh_m.get(sp_id, {}) as Dictionary).get("qty", 0))
		if have_dry + have_fresh < 1:
			var bio := String(biome_map.get(sp_id, "underdeep"))
			var p_res := herbalism_sim.spawn_patch(sp_id, bio, 250 + slot_id * 11, 118, 1)
			if bool(p_res.get("ok", false)):
				herbalism_sim.forage_specimen(slot_id, int(p_res["patch_id"]), "root_sparing", item_ledger)
				herbalism_sim.dry_herb(slot_id, sp_id, 1, item_ledger)


func ensure_slot_caption_strip(slot_id: int, parent_override: Node = null) -> CaptionStrip:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if _slot_caption_strips.has(sid) and is_instance_valid(_slot_caption_strips[sid]):
		return _slot_caption_strips[sid] as CaptionStrip

	var strip := CaptionStrip.new()
	strip.name = "AlchemyAlcoveCaptionStrip_Slot%d" % sid
	strip.player_slot = sid
	strip.dark_override = true
	strip.max_visible_captions = 3
	strip.caption_duration_s = 5.5
	strip.rotation = 0.0
	var host: Node = parent_override if is_instance_valid(parent_override) else _overlay_canvas
	if host != null and is_instance_valid(host):
		host.add_child(strip)
	else:
		add_child(strip)
	strip.set_dark_override(true, false)
	strip.set_suppressed(sid != active_slot_id)
	_slot_caption_strips[sid] = strip
	_owned_caption_strips.append(strip)
	return strip


func get_slot_caption_strip(slot_id: int) -> CaptionStrip:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if _slot_caption_strips.has(sid) and is_instance_valid(_slot_caption_strips[sid]):
		return _slot_caption_strips[sid] as CaptionStrip
	return null


func get_slot_profile(slot_id: int) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		return {}
	return (_slot_profiles[sid] as Dictionary).duplicate(true)


func get_station_position(station_id: String) -> Vector3:
	return _station_positions.get(station_id, Vector3.ZERO) as Vector3


func get_station_voxel(station_id: String) -> Vector2i:
	return _station_voxels.get(station_id, Vector2i.ZERO) as Vector2i


func get_station_state(station_id: String) -> Dictionary:
	if not (station_id in STATION_ORDER):
		return {}
	var spec: Dictionary = DEFAULT_STATION_SPECS[station_id]
	return {
		"station_id": station_id,
		"label": String(spec["label"]),
		"world_position": _station_positions.get(station_id, Vector3.ZERO),
		"voxel_xz": _station_voxels.get(station_id, Vector2i.ZERO),
		"interact_reach_m": STATION_INTERACT_REACH_M,
	}


# ==============================================================================
# Station 1: Alchemist's Alembic Bench (Backed Live by HerbalismSim + M9AlchemyForge)
# ==============================================================================

func action_alchemy_brew(recipe_id: String, slot_id: int = -1) -> Dictionary:
	var rid := recipe_id.strip_edges().to_lower()
	if not RECIPE_SPECS.has(rid):
		return {"ok": false, "error": "unknown_recipe", "recipe_id": rid}
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var prof: Dictionary = _slot_profiles[sid]

	var sim_res: Dictionary = {}
	var item_id := 0
	var potency_milli := 0
	var dominant := ""
	var cap_txt := ""
	var cue_id := String((RECIPE_SPECS[rid] as Dictionary)["audio_cue"])
	var warden_poise_synced := false

	match rid:
		"torch_oil_flask":
			_ensure_slot_herb_stock(sid, ["myrrh_resin"])
			sim_res = herbalism_sim.supply_alchemy_reagent(sid, "myrrh_resin", alchemy_forge, item_ledger, "flask")
			if not bool(sim_res.get("ok", false)):
				return {"ok": false, "error": String(sim_res.get("error", "brew_failed")), "recipe_id": rid}
			herbalism_sim.record_herbal(sid, "myrrh_resin", "desert_dunes", "Distilled into Sunken Vault torch-oil lamp flask.")
			item_id = int(sim_res.get("item_id", 0))
			var alch_p: Dictionary = sim_res.get("profile", {}) as Dictionary
			var myrrh_pot_bps := int((HerbalismSim.FLORA_CATALOG["myrrh_resin"] as Dictionary)["base_potency_bps"])
			potency_milli = (myrrh_pot_bps * (10000 + HerbalismSim.DRY_POTENCY_BONUS_BPS)) / 100000
			dominant = String(alch_p.get("dominant_substance", "heat"))

			prof["torch_oil_flasks"] = int(prof["torch_oil_flasks"]) + 1
			prof["oil_charges"] = int(prof["oil_charges"]) + 2
			prof["sightline_bonus_milli"] = mini(
				TORCH_OIL_SIGHTLINE_CAP_MILLI,
				int(prof["sightline_bonus_milli"]) + TORCH_OIL_SIGHTLINE_STEP_MILLI
			)
			cap_txt = "Distilled Torch-Oil Flask (+2 oil charges · +%d%% sightline · %s)" % [
				int(prof["sightline_bonus_milli"]) / 10,
				DeterministicRng.to_hex64(item_id),
			]

		"venom_ward_antidote":
			_ensure_slot_herb_stock(sid, ["luminous_mycelia", "crimson_bloodcap"])
			sim_res = herbalism_sim.brew_poultice(sid, "mycelia_antidote", item_ledger, null, alchemy_forge)
			if not bool(sim_res.get("ok", false)):
				return {"ok": false, "error": String(sim_res.get("error", "brew_failed")), "recipe_id": rid}
			herbalism_sim.record_herbal(sid, "luminous_mycelia", "underdeep", "Vault bioluminescent fungus steeped into broad needle-venom antidote.")
			item_id = int(sim_res.get("alchemy_item_id", 0))
			potency_milli = int(sim_res.get("potency_bps", 8000)) / 10
			var ap2: Dictionary = sim_res.get("alchemy_profile", {}) as Dictionary
			dominant = String(ap2.get("dominant_substance", "rot"))

			prof["venom_antidotes"] = int(prof["venom_antidotes"]) + 1
			prof["venom_ward_charges"] = int(prof["venom_ward_charges"]) + 2
			prof["venom_ward_active"] = true
			cap_txt = "Brewed Venom-Ward Antidote (%d charges active vs Needle Trap venom · %s)" % [
				int(prof["venom_ward_charges"]),
				DeterministicRng.to_hex64(item_id),
			]

		"ironbark_tincture":
			_ensure_slot_herb_stock(sid, ["frostleaf", "bog_willow_bark"])
			sim_res = herbalism_sim.brew_poultice(sid, "frostleaf_tonic", item_ledger, null, alchemy_forge)
			if not bool(sim_res.get("ok", false)):
				return {"ok": false, "error": String(sim_res.get("error", "brew_failed")), "recipe_id": rid}
			herbalism_sim.record_herbal(sid, "bog_willow_bark", "fen", "Tannin-rich ironbark decoction toughening posture against Warden sweeps.")
			item_id = int(sim_res.get("alchemy_item_id", 0))
			potency_milli = int(sim_res.get("potency_bps", 8000)) / 10
			var ap3: Dictionary = sim_res.get("alchemy_profile", {}) as Dictionary
			dominant = String(ap3.get("dominant_substance", "earth"))

			prof["ironbark_tinctures"] = int(prof["ironbark_tinctures"]) + 1
			prof["ironbark_poise_buff_active"] = true
			prof["ironbark_poise_bonus_milli"] = IRONBARK_POISE_BONUS_MILLI
			prof["ironbark_duel_beats_remaining"] = IRONBARK_DUEL_BEATS
			warden_poise_synced = _sync_ironbark_poise_to_warden(sid)
			cap_txt = "Mixed Ironbark Tincture (+%d Poise for %d Vault Warden duel beats%s)" % [
				IRONBARK_POISE_BONUS_MILLI / 1000,
				IRONBARK_DUEL_BEATS,
				" · synced live" if warden_poise_synced else "",
			]

	var item_hex := DeterministicRng.to_hex64(item_id)
	var minted: Array = prof["minted_alchemy_items"] as Array
	minted.append({
		"recipe_id": rid,
		"label": String((RECIPE_SPECS[rid] as Dictionary)["label"]),
		"item_id_hex": item_hex,
		"potency_milli": potency_milli,
		"dominant_substance": dominant,
	})
	while minted.size() > 6:
		minted.pop_front()
	prof["minted_alchemy_items"] = minted
	prof["last_receipt_text"] = cap_txt
	_station_stats["total_brews"] = int(_station_stats["total_brews"]) + 1

	var bpos: Vector3 = _station_positions["alchemy_bench"]
	var au := _play_3d_cue(StringName(cue_id), bpos + Vector3(0.0, 1.0, 0.0), sid, cap_txt, "Alembic Bench")
	_sync_all_3d_visuals()
	_refresh_overlay_ui()

	var receipt := {
		"ok": true,
		"recipe_id": rid,
		"slot_id": sid,
		"item_id": item_id,
		"item_id_hex": item_hex,
		"potency_milli": potency_milli,
		"dominant_substance": dominant,
		"torch_oil_flasks": int(prof["torch_oil_flasks"]),
		"oil_charges": int(prof["oil_charges"]),
		"sightline_bonus_milli": int(prof["sightline_bonus_milli"]),
		"venom_antidotes": int(prof["venom_antidotes"]),
		"venom_ward_charges": int(prof["venom_ward_charges"]),
		"venom_ward_active": bool(prof["venom_ward_active"]),
		"ironbark_tinctures": int(prof["ironbark_tinctures"]),
		"ironbark_poise_buff_active": bool(prof["ironbark_poise_buff_active"]),
		"ironbark_poise_bonus_milli": int(prof["ironbark_poise_bonus_milli"]),
		"warden_poise_synced": warden_poise_synced,
		"audio_cue": String(au.get("cue_id", cue_id)),
		"caption": cap_txt,
	}
	reagent_brewed.emit(rid, sid, receipt)
	return receipt


func _sync_ironbark_poise_to_warden(slot_id: int) -> bool:
	if not is_instance_valid(_hazards_warden) or _hazards_warden.combat_director == null:
		return false
	var cd := _hazards_warden.combat_director
	if not cd.has_slot(slot_id):
		_hazards_warden.register_slot(slot_id, {"actor_name": String((_slot_profiles[slot_id] as Dictionary).get("actor_name", "Delver Slot %d" % slot_id))})
	var slots_dict: Variant = cd.get("_slots")
	if not (slots_dict is Dictionary) or not (slots_dict as Dictionary).has(slot_id):
		return false
	var st: Dictionary = (slots_dict as Dictionary)[slot_id]
	var boosted_max := DEFAULT_MAX_POISE_MILLI + IRONBARK_POISE_BONUS_MILLI
	st["max_poise_milli"] = maxi(int(st.get("max_poise_milli", DEFAULT_MAX_POISE_MILLI)), boosted_max)
	st["poise_milli"] = int(st["max_poise_milli"])
	_hazards_warden.call(&"_refresh_overlay_ui")
	return true


# ==============================================================================
# Station 2: Sanctified Restorative Font (Live HP/Stamina Sync into HazardsWarden)
# ==============================================================================

func action_font_drink_spring(slot_id: int = -1) -> Dictionary:
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var prof: Dictionary = _slot_profiles[sid]

	var hp_before := int(prof["delver_hp_milli"])
	var max_hp := int(prof["delver_max_hp_milli"])
	var stam_before := int(prof["delver_stamina_milli"])
	var max_stam := int(prof["delver_max_stamina_milli"])
	var synced_to_warden := false

	if is_instance_valid(_hazards_warden) and _hazards_warden.combat_director != null:
		var cd := _hazards_warden.combat_director
		if not cd.has_slot(sid):
			_hazards_warden.register_slot(sid, {"actor_name": String(prof["actor_name"])})
		var slots_dict: Variant = cd.get("_slots")
		if slots_dict is Dictionary and (slots_dict as Dictionary).has(sid):
			var st: Dictionary = (slots_dict as Dictionary)[sid]
			hp_before = int(st.get("hp_milli", max_hp))
			max_hp = int(st.get("max_hp_milli", max_hp))
			stam_before = int(st.get("stamina_milli", max_stam))
			max_stam = int(st.get("max_stamina_milli", max_stam))

			var new_hp := mini(max_hp, hp_before + SPRING_HEAL_HP_MILLI)
			var new_stam := mini(max_stam, stam_before + SPRING_RESTORE_STAM_MILLI)
			st["hp_milli"] = new_hp
			st["stamina_milli"] = new_stam
			st["stagger_ticks"] = 0
			st["guard_break_ticks"] = 0
			prof["delver_hp_milli"] = new_hp
			prof["delver_max_hp_milli"] = max_hp
			prof["delver_stamina_milli"] = new_stam
			prof["delver_max_stamina_milli"] = max_stam
			synced_to_warden = true
			_hazards_warden.call(&"_refresh_overlay_ui")

	if not synced_to_warden:
		prof["delver_hp_milli"] = mini(max_hp, hp_before + SPRING_HEAL_HP_MILLI)
		prof["delver_stamina_milli"] = mini(max_stam, stam_before + SPRING_RESTORE_STAM_MILLI)

	var hp_after := int(prof["delver_hp_milli"])
	var stam_after := int(prof["delver_stamina_milli"])
	prof["spring_drinks_count"] = int(prof["spring_drinks_count"]) + 1
	_station_stats["total_spring_drinks"] = int(_station_stats["total_spring_drinks"]) + 1
	_font_pulse_timer = 1.2

	var cap_txt := "Drank from Sanctified Vault Spring: HP %d->%d · STAM %d->%d%s" % [
		hp_before / 1000, hp_after / 1000,
		stam_before / 1000, stam_after / 1000,
		" (synced to Warden duel)" if synced_to_warden else "",
	]
	prof["last_receipt_text"] = cap_txt
	var fpos: Vector3 = _station_positions["sanctified_font"]
	var au := _play_3d_cue(&"spell_sanctity_cast", fpos + Vector3(0.0, 1.0, 0.0), sid, cap_txt, "Sanctified Font")
	_sync_all_3d_visuals()
	_refresh_overlay_ui()

	var receipt := {
		"ok": true,
		"rite_id": "drink_spring",
		"slot_id": sid,
		"hp_before_milli": hp_before,
		"hp_after_milli": hp_after,
		"hp_restored_milli": hp_after - hp_before,
		"stamina_before_milli": stam_before,
		"stamina_after_milli": stam_after,
		"stamina_restored_milli": stam_after - stam_before,
		"synced_to_hazards_warden": synced_to_warden,
		"spring_drinks_count": int(prof["spring_drinks_count"]),
		"audio_cue": String(au.get("cue_id", "spell_sanctity_cast")),
		"caption": cap_txt,
	}
	font_blessing_granted.emit("drink_spring", sid, receipt)
	return receipt


func action_font_anoint_blade(slot_id: int = -1) -> Dictionary:
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var prof: Dictionary = _slot_profiles[sid]

	prof["blade_anointed"] = true
	prof["anointed_strikes_remaining"] = 5
	prof["sanctified_edge_bonus_milli"] = 200
	_station_stats["total_blade_anointings"] = int(_station_stats["total_blade_anointings"]) + 1
	_font_pulse_timer = 1.4

	var cap_txt := "Anointed blade with consecrated spring water (+20% sanctified strike edge · 5 strikes)."
	prof["last_receipt_text"] = cap_txt
	var fpos: Vector3 = _station_positions["sanctified_font"]
	var au := _play_3d_cue(&"spell_sanctity_impact", fpos + Vector3(0.0, 1.0, 0.0), sid, cap_txt, "Sanctified Font")
	_sync_all_3d_visuals()
	_refresh_overlay_ui()

	var receipt := {
		"ok": true,
		"rite_id": "anoint_blade",
		"slot_id": sid,
		"blade_anointed": true,
		"anointed_strikes_remaining": 5,
		"sanctified_edge_bonus_milli": 200,
		"audio_cue": String(au.get("cue_id", "spell_sanctity_impact")),
		"caption": cap_txt,
	}
	font_blessing_granted.emit("anoint_blade", sid, receipt)
	return receipt


func action_font_offer_silver_coin(slot_id: int = -1) -> Dictionary:
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var prof: Dictionary = _slot_profiles[sid]

	var purse := int(prof["silver_purse_pence"])
	if purse < SILVER_OFFERING_PENCE:
		return {
			"ok": false,
			"error": "insufficient_silver_pence",
			"slot_id": sid,
			"silver_purse_pence": purse,
			"required_pence": SILVER_OFFERING_PENCE,
		}

	prof["silver_purse_pence"] = purse - SILVER_OFFERING_PENCE
	prof["silver_offerings_count"] = int(prof["silver_offerings_count"]) + 1
	prof["total_silver_offered_pence"] = int(prof["total_silver_offered_pence"]) + SILVER_OFFERING_PENCE
	prof["delvers_blessing_active"] = true
	var tier := clampi(int(prof["silver_offerings_count"]), 1, 3)
	prof["blessing_tier"] = tier
	_station_stats["total_silver_offerings"] = int(_station_stats["total_silver_offerings"]) + 1
	_font_pulse_timer = 1.6

	var tier_label := BLESSING_TIER_NAMES[tier]
	var cap_txt := "Offered %dp silver coin into the Font -> %s granted (%dp left)!" % [
		SILVER_OFFERING_PENCE, tier_label, int(prof["silver_purse_pence"])
	]
	prof["last_receipt_text"] = cap_txt
	var au := _play_ui_cue(&"ui_coin_clink", sid, cap_txt, "Sanctified Font")
	_sync_all_3d_visuals()
	_refresh_overlay_ui()

	var receipt := {
		"ok": true,
		"rite_id": "offer_silver_coin",
		"slot_id": sid,
		"offered_pence": SILVER_OFFERING_PENCE,
		"silver_purse_pence": int(prof["silver_purse_pence"]),
		"silver_offerings_count": int(prof["silver_offerings_count"]),
		"total_silver_offered_pence": int(prof["total_silver_offered_pence"]),
		"delvers_blessing_active": true,
		"blessing_tier": tier,
		"blessing_label": tier_label,
		"audio_cue": String(au.get("cue_id", "ui_coin_clink")),
		"caption": cap_txt,
	}
	font_blessing_granted.emit("offer_silver_coin", sid, receipt)
	return receipt


# ==============================================================================
# Station 3: Carved Crypt Lore Lectern (4 Tablets -> Crypt Scholar Award)
# ==============================================================================

func action_decipher_tablet(tablet_id: String, slot_id: int = -1) -> Dictionary:
	var tid := tablet_id.strip_edges().to_lower()
	if not TABLET_SPECS.has(tid):
		return {"ok": false, "error": "unknown_tablet", "tablet_id": tid}
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var prof: Dictionary = _slot_profiles[sid]
	var spec: Dictionary = TABLET_SPECS[tid]

	active_tablet_id = tid
	var disc: Array = prof["discovered_tablets"] as Array
	var newly_discovered := false
	if not disc.has(tid):
		disc.append(tid)
		newly_discovered = true
		_station_stats["total_tablets_deciphered"] = int(_station_stats["total_tablets_deciphered"]) + 1
	prof["discovered_tablets"] = disc

	var scholar_just_awarded := false
	var reward_record: Dictionary = {}
	if disc.size() >= TABLET_ORDER.size() and not bool(prof["crypt_scholar_awarded"]):
		prof["crypt_scholar_awarded"] = true
		prof["scholar_valor_pence"] = CRYPT_SCHOLAR_BONUS_PENCE
		scholar_just_awarded = true
		reward_record = {
			"award_id": "crypt_scholar",
			"label": "Crypt Scholar of the Sunken Vault",
			"slot_id": sid,
			"tablets_count": disc.size(),
			"valor_pence": CRYPT_SCHOLAR_BONUS_PENCE,
			"lore_insight_bonus_milli": 150,
		}

	var cap_txt := "Deciphered Tablet %s: %s (%d/%d)%s" % [
		String(spec["numeral"]),
		String(spec["title"]),
		disc.size(),
		TABLET_ORDER.size(),
		" — CRYPT SCHOLAR BONUS EARNED (+%dp)!" % CRYPT_SCHOLAR_BONUS_PENCE if scholar_just_awarded else "",
	]
	prof["last_receipt_text"] = cap_txt

	var lpos: Vector3 = _station_positions["crypt_lectern"]
	var au := _play_3d_cue(&"page_turn", lpos + Vector3(0.0, 1.1, 0.0), sid, cap_txt, "Crypt Lore Lectern")
	if scholar_just_awarded:
		_play_ui_cue(&"ui_level_unlock", sid, "Crypt Scholar mastery unlocked! All 4 Vault Tablets deciphered (+%dp valor)." % CRYPT_SCHOLAR_BONUS_PENCE, "Crypt Lore Lectern")

	_sync_all_3d_visuals()
	_refresh_overlay_ui()

	var receipt := {
		"ok": true,
		"tablet_id": tid,
		"slot_id": sid,
		"title": String(spec["title"]),
		"newly_discovered": newly_discovered,
		"discovered_count": disc.size(),
		"total_tablets": TABLET_ORDER.size(),
		"crypt_scholar_awarded": bool(prof["crypt_scholar_awarded"]),
		"scholar_just_awarded": scholar_just_awarded,
		"scholar_valor_pence": int(prof["scholar_valor_pence"]),
		"tactical_hint": String(spec["tactical_hint"]),
		"audio_cue": String(au.get("cue_id", "page_turn")),
		"caption": cap_txt,
	}
	tablet_deciphered.emit(tid, sid, receipt)
	if scholar_just_awarded:
		scholar_mastery_awarded.emit(sid, reward_record)
	return receipt


# ==============================================================================
# Proximity Detection, Diegetic Prompt & Overlay Open / Close API
# ==============================================================================

func find_nearest_station(world_pos: Vector3) -> Dictionary:
	var best := {"station_id": "none", "label": "", "dist_m": 999.0}
	for sid_k: String in STATION_ORDER:
		var spos: Vector3 = _station_positions.get(sid_k, Vector3.ZERO) as Vector3
		var d := _horiz_dist(world_pos, spos)
		if d <= STATION_INTERACT_REACH_M and absf(world_pos.y - spos.y) <= 3.2 and d < float(best["dist_m"]):
			best = {
				"station_id": sid_k,
				"label": String((DEFAULT_STATION_SPECS[sid_k] as Dictionary)["label"]),
				"dist_m": d,
			}
	return best


## Lane scenes: when the scene draws one player HUD (ScenePlayerHud), it sets `host_prompt` and shows `prompt_words`
## (the player's words; the key is drawn as a key cap) instead of this module's own prompt card.
var host_prompt := false
var prompt_words := ""


func update_proximity_prompt(viewer_pos: Vector3, walking_mode: bool, suppressed: bool = false) -> bool:
	prompt_words = ""
	if not is_instance_valid(_prompt_panel) or not is_instance_valid(_prompt_label):
		return false
	if is_panel_open or suppressed:
		_prompt_panel.visible = false
		return false
	var hit := find_nearest_station(viewer_pos)
	var st_id := String(hit["station_id"])
	if st_id == "none":
		_prompt_panel.visible = false
		return false
	var key_hint := preload("res://ui/kit/ui_keycap.gd").action_text(&"interact" if walking_mode else &"shove")
	var prof: Dictionary = _slot_profiles.get(active_slot_id, {})
	if st_id == "alchemy_bench":
		_prompt_label.text = "[%s] Work at the still" % key_hint
		prompt_words = "Work at the alchemist's bench"
	elif st_id == "sanctified_font":
		_prompt_label.text = "[%s] Drink from the spring" % key_hint
		prompt_words = "Drink from the sanctified font"
	else:
		var disc_n := (prof.get("discovered_tablets", []) as Array).size()
		_prompt_label.text = "[%s] Read the tablets" % key_hint
		prompt_words = "Read the crypt lectern · %d of %d tablets found" % [disc_n, TABLET_ORDER.size()]
	_prompt_panel.visible = not host_prompt
	return true


func open_station_panel(station_id: String = "alchemy_bench", slot_id: int = 0) -> Dictionary:
	if not _is_setup or _torn_down:
		return {"ok": false, "error": "alcove_not_ready"}
	var st_id := station_id if station_id in STATION_ORDER else "alchemy_bench"
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	_activate_slot_ui(sid)
	active_station_id = st_id
	is_panel_open = true
	if is_instance_valid(_panel_root):
		_panel_root.visible = true
	if is_instance_valid(_prompt_panel):
		_prompt_panel.visible = false
	_play_ui_cue(&"ui_panel_open", sid, "You step up to the %s." % String((DEFAULT_STATION_SPECS[st_id] as Dictionary)["label"]), "Vault Sanctuary")
	_sync_all_3d_visuals()
	_refresh_overlay_ui()
	panel_opened.emit(st_id, sid)
	return {
		"ok": true,
		"open": true,
		"station_id": st_id,
		"slot_id": sid,
		"summary": get_summary(),
	}


func switch_station_tab(station_id: String) -> Dictionary:
	if not (station_id in STATION_ORDER):
		return {"ok": false, "error": "unknown_station", "station_id": station_id}
	active_station_id = station_id
	_play_ui_cue(&"ui_click", active_slot_id, "", "")
	_refresh_overlay_ui()
	return {"ok": true, "station_id": active_station_id, "slot_id": active_slot_id}


func close_panel() -> Dictionary:
	if not is_panel_open:
		return {"ok": true, "open": false, "station_id": active_station_id, "slot_id": active_slot_id}
	is_panel_open = false
	if is_instance_valid(_panel_root):
		_panel_root.visible = false
	_play_ui_cue(&"ui_panel_close", active_slot_id, "", "")
	panel_closed.emit(active_slot_id)
	return {"ok": true, "open": false, "station_id": active_station_id, "slot_id": active_slot_id}


func handle_canonical_action(action: StringName) -> bool:
	if is_panel_open and (action == &"menu_back" or action == &"pause" or action == &"ui_cancel"):
		close_panel()
		return true
	return false


func _activate_slot_ui(sid: int) -> void:
	active_slot_id = sid
	if not _slot_profiles.has(sid):
		register_slot(sid)
	ensure_slot_caption_strip(sid)
	for k: Variant in _slot_caption_strips.keys():
		var k_sid := int(k)
		var st: CaptionStrip = _slot_caption_strips[k_sid]
		if is_instance_valid(st):
			st.set_suppressed(k_sid != active_slot_id)


## The slot's own record here (not a copy): VaultJourney keeps the real purse in it.
func purse_of(slot_id: int) -> Dictionary:
	return _slot_profiles.get(slot_id, {}) as Dictionary


func _resolve_live_vitals(slot_id: int) -> Dictionary:
	var prof: Dictionary = _slot_profiles.get(slot_id, {}) as Dictionary
	var hp := int(prof.get("delver_hp_milli", DEFAULT_MAX_HP_MILLI))
	var mhp := int(prof.get("delver_max_hp_milli", DEFAULT_MAX_HP_MILLI))
	var stam := int(prof.get("delver_stamina_milli", DEFAULT_MAX_STAM_MILLI))
	var mstam := int(prof.get("delver_max_stamina_milli", DEFAULT_MAX_STAM_MILLI))
	var poise := DEFAULT_MAX_POISE_MILLI + int(prof.get("ironbark_poise_bonus_milli", 0))
	var mpoise := poise
	var live_linked := false
	if is_instance_valid(_hazards_warden) and _hazards_warden.combat_director != null and _hazards_warden.combat_director.has_slot(slot_id):
		var cs := _hazards_warden.combat_director.get_slot_state(slot_id)
		hp = int(cs.get("hp_milli", hp))
		mhp = int(cs.get("max_hp_milli", mhp))
		stam = int(cs.get("stamina_milli", stam))
		mstam = int(cs.get("max_stamina_milli", mstam))
		poise = int(cs.get("poise_milli", poise))
		mpoise = int(cs.get("max_poise_milli", mpoise))
		live_linked = true
	return {
		"hp_milli": hp,
		"max_hp_milli": maxi(1000, mhp),
		"stamina_milli": stam,
		"max_stamina_milli": maxi(1000, mstam),
		"poise_milli": poise,
		"max_poise_milli": maxi(1000, mpoise),
		"linked_to_hazards_warden": live_linked,
	}


# ==============================================================================
# Read-Only Summary, Layout Hygiene & Lossless `$i64` Persistence
# ==============================================================================

func get_summary() -> Dictionary:
	var prof: Dictionary = _slot_profiles.get(active_slot_id, {}) as Dictionary
	var vitals := _resolve_live_vitals(active_slot_id)
	return {
		"is_panel_open": is_panel_open,
		"active_station_id": active_station_id,
		"active_tablet_id": active_tablet_id,
		"active_slot_id": active_slot_id,
		"stations": STATION_ORDER.duplicate(),
		"station_positions": {
			"alchemy_bench": _station_positions.get("alchemy_bench", Vector3.ZERO),
			"sanctified_font": _station_positions.get("sanctified_font", Vector3.ZERO),
			"crypt_lectern": _station_positions.get("crypt_lectern", Vector3.ZERO),
		},
		"slot_torch_oil_flasks": int(prof.get("torch_oil_flasks", 0)),
		"slot_oil_charges": int(prof.get("oil_charges", 0)),
		"slot_sightline_bonus_milli": int(prof.get("sightline_bonus_milli", 0)),
		"slot_venom_antidotes": int(prof.get("venom_antidotes", 0)),
		"slot_venom_ward_charges": int(prof.get("venom_ward_charges", 0)),
		"slot_ironbark_tinctures": int(prof.get("ironbark_tinctures", 0)),
		"slot_ironbark_poise_bonus_milli": int(prof.get("ironbark_poise_bonus_milli", 0)),
		"slot_blade_anointed": bool(prof.get("blade_anointed", false)),
		"slot_silver_offerings": int(prof.get("silver_offerings_count", 0)),
		"slot_blessing_tier": int(prof.get("blessing_tier", 0)),
		"slot_tablets_discovered": (prof.get("discovered_tablets", []) as Array).size(),
		"total_tablets": TABLET_ORDER.size(),
		"slot_crypt_scholar_awarded": bool(prof.get("crypt_scholar_awarded", false)),
		"vitals": vitals,
		"station_stats": _station_stats.duplicate(true),
		"audio_receipt_count": _audio_receipts.size(),
	}


func all_ui_upright() -> bool:
	if not is_instance_valid(_overlay_canvas):
		return true
	return _check_upright_recursive(_overlay_canvas)


static func _check_upright_recursive(n: Node) -> bool:
	if n is Control and not is_zero_approx((n as Control).rotation):
		return false
	for ch: Node in n.get_children():
		if not _check_upright_recursive(ch):
			return false
	return true


func check_panel_fits_viewport(viewport_size: Vector2) -> Dictionary:
	if not is_instance_valid(_main_panel):
		return {"ok": false, "error": "panel_missing"}
	var panel_rect := Rect2(
		Vector2(_main_panel.anchor_left * viewport_size.x, _main_panel.anchor_top * viewport_size.y),
		Vector2(
			(_main_panel.anchor_right - _main_panel.anchor_left) * viewport_size.x,
			(_main_panel.anchor_bottom - _main_panel.anchor_top) * viewport_size.y
		)
	)
	var min_sz := _main_panel.get_combined_minimum_size()
	var inside_vp := (
		panel_rect.position.x >= -0.5
		and panel_rect.position.y >= -0.5
		and panel_rect.end.x <= viewport_size.x + 0.5
		and panel_rect.end.y <= viewport_size.y + 0.5
	)
	var fits_min := min_sz.x <= panel_rect.size.x + 1.0 and min_sz.y <= panel_rect.size.y + 1.0
	return {
		"ok": inside_vp and fits_min and all_ui_upright(),
		"viewport": viewport_size,
		"panel_rect": panel_rect,
		"min_size": min_sz,
		"inside_viewport": inside_vp,
		"fits_min_size": fits_min,
		"upright": all_ui_upright(),
	}


func export_state_dict() -> Dictionary:
	var profiles_out: Dictionary = {}
	var pkeys: Array = _slot_profiles.keys()
	pkeys.sort()
	for pk: Variant in pkeys:
		profiles_out[str(int(pk))] = (_slot_profiles[pk] as Dictionary).duplicate(true)

	var meta_raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"alcove_seed": alcove_seed,
		"active_slot_id": active_slot_id,
		"active_station_id": active_station_id,
		"active_tablet_id": active_tablet_id,
		"slot_profiles": profiles_out,
		"station_stats": _station_stats.duplicate(true),
	}
	var encoded: Dictionary = DeterministicRng.encode_json_safe(meta_raw, true) as Dictionary
	encoded["herbalism_sim_state"] = DeterministicRng.encode_json_safe(
		herbalism_sim.export_state_dict(false), true
	) if herbalism_sim != null else {}
	encoded["alchemy_forge_state"] = DeterministicRng.encode_json_safe(
		alchemy_forge.call(&"to_dict"), true
	) if alchemy_forge != null else {}
	return encoded


func import_state_dict(state: Dictionary) -> bool:
	var res := import_state_dict_checked(state)
	return bool(res.get("ok", false))


func import_state_dict_checked(state: Dictionary) -> Dictionary:
	if not (state is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	if not state.has("herbalism_sim_state") or not (state["herbalism_sim_state"] is Dictionary):
		return {"ok": false, "error": "missing_herbalism_sim_state"}
	if not state.has("alchemy_forge_state") or not (state["alchemy_forge_state"] is Dictionary):
		return {"ok": false, "error": "missing_alchemy_forge_state"}

	var meta_copy := state.duplicate(false)
	var herb_raw: Dictionary = (state["herbalism_sim_state"] as Dictionary).duplicate(true)
	var forge_raw: Dictionary = (state["alchemy_forge_state"] as Dictionary).duplicate(true)
	meta_copy.erase("herbalism_sim_state")
	meta_copy.erase("alchemy_forge_state")

	var dec := DeterministicRng.decode_json_safe_checked(meta_copy)
	if not bool(dec.get("ok", false)) or not (dec.get("value") is Dictionary):
		return {"ok": false, "error": "meta_decode_failed:" + String(dec.get("error", ""))}
	var meta: Dictionary = dec["value"]
	if String(meta.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	var h_dec := DeterministicRng.decode_json_safe_checked(herb_raw)
	if not bool(h_dec.get("ok", false)) or not (h_dec.get("value") is Dictionary):
		return {"ok": false, "error": "herbalism_decode_failed"}
	var f_dec := DeterministicRng.decode_json_safe_checked(forge_raw)
	if not bool(f_dec.get("ok", false)) or not (f_dec.get("value") is Dictionary):
		return {"ok": false, "error": "forge_decode_failed"}

	alcove_seed = int(meta.get("alcove_seed", DEFAULT_SEED))
	active_slot_id = clampi(int(meta.get("active_slot_id", 0)), 0, MAX_SLOT_ID)
	active_station_id = String(meta.get("active_station_id", "alchemy_bench"))
	if not (active_station_id in STATION_ORDER):
		active_station_id = "alchemy_bench"
	active_tablet_id = String(meta.get("active_tablet_id", TABLET_ORDER[0]))
	if not (active_tablet_id in TABLET_ORDER):
		active_tablet_id = TABLET_ORDER[0]

	if herbalism_sim == null:
		herbalism_sim = HerbalismSim.new(alcove_seed + 101, 720, true)
	var h_imp := herbalism_sim.import_state_dict(h_dec["value"], false)
	if not bool(h_imp.get("ok", false)):
		return h_imp

	if craft_data == null:
		craft_data = CraftingData.new()
	if item_ledger == null:
		item_ledger = ItemLedger.new(craft_data, alcove_seed + 202, 100, 720)
	if alchemy_forge == null:
		alchemy_forge = M9AlchemyForge.new(craft_data, item_ledger, alcove_seed + 303)
	var f_imp: Dictionary = alchemy_forge.call(&"from_dict", f_dec["value"]) as Dictionary
	if not bool(f_imp.get("ok", false)):
		return f_imp

	_slot_profiles.clear()
	var p_in: Dictionary = meta.get("slot_profiles", {}) as Dictionary
	for pk: Variant in p_in.keys():
		if String(pk).is_valid_int() and p_in[pk] is Dictionary:
			var sid := String(pk).to_int()
			var pd := (p_in[pk] as Dictionary).duplicate(true)
			_normalize_slot_profile_types(pd, sid)
			_slot_profiles[sid] = pd
			if not item_ledger.is_slot_active(sid):
				item_ledger.join_player(sid, int(pd["person_id"]), String(pd["actor_name"]), "Sunken Vault", "hearthfolk", 150)

	var st_in: Dictionary = meta.get("station_stats", {}) as Dictionary
	for sk: String in [
		"total_brews", "total_spring_drinks", "total_blade_anointings",
		"total_silver_offerings", "total_tablets_deciphered",
	]:
		_station_stats[sk] = int(st_in.get(sk, 0))

	if _is_setup:
		_sync_all_3d_visuals()
		_refresh_overlay_ui()
	return {"ok": true, "alcove_seed": alcove_seed, "slots": _slot_profiles.size()}


static func _normalize_slot_profile_types(pd: Dictionary, sid: int) -> void:
	pd["slot_id"] = sid
	for ik: String in [
		"person_id", "torch_oil_flasks", "oil_charges", "sightline_bonus_milli",
		"venom_antidotes", "venom_ward_charges", "ironbark_tinctures",
		"ironbark_poise_bonus_milli", "ironbark_duel_beats_remaining",
		"delver_hp_milli", "delver_max_hp_milli", "delver_stamina_milli",
		"delver_max_stamina_milli", "spring_drinks_count",
		"anointed_strikes_remaining", "sanctified_edge_bonus_milli",
		"silver_purse_pence", "silver_offerings_count",
		"total_silver_offered_pence", "blessing_tier", "scholar_valor_pence",
	]:
		pd[ik] = int(pd.get(ik, 0))
	for bk: String in [
		"venom_ward_active", "ironbark_poise_buff_active",
		"blade_anointed", "delvers_blessing_active", "crypt_scholar_awarded",
	]:
		pd[bk] = bool(pd.get(bk, false))
	var minted_clean: Array = []
	for m_v: Variant in (pd.get("minted_alchemy_items", []) as Array):
		if m_v is Dictionary:
			var md := (m_v as Dictionary).duplicate(true)
			md["potency_milli"] = int(md.get("potency_milli", 0))
			minted_clean.append(md)
	pd["minted_alchemy_items"] = minted_clean
	var disc_clean: Array = []
	for t_v: Variant in (pd.get("discovered_tablets", []) as Array):
		disc_clean.append(String(t_v))
	pd["discovered_tablets"] = disc_clean


func state_digest() -> String:
	return DeterministicRng.hash_variant(export_state_dict())


# ==============================================================================
# Audio & Caption Helpers (Preserving Headless Master Bus Mute)
# ==============================================================================

func _play_ui_cue(cue: StringName, slot_id: int, caption_text: String, speaker: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var played := false
	if is_instance_valid(_sound_bank):
		var receipt := _sound_bank.play_ui(cue, alcove_seed, slot_id, SoundBank.BUS_SFX, -3.0, 1.0, caption_text)
		played = bool(receipt.get("ok", false))
	if was_muted:
		AudioServer.set_bus_mute(0, true)
	if caption_text != "":
		var strip := get_slot_caption_strip(slot_id)
		if strip != null:
			strip.push_caption(cue, caption_text, SoundBank.BUS_SFX, speaker, false)
	var rec := _record_audio_receipt(slot_id, String(cue), "ui")
	rec["played_live"] = played
	return rec


func _play_3d_cue(cue: StringName, pos: Vector3, slot_id: int, caption_text: String, speaker: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var played := false
	if is_instance_valid(_sound_bank):
		var receipt := _sound_bank.play_3d(cue, pos, SoundBank.BUS_SFX, alcove_seed, slot_id, 1.0, 0.0, 24.0, caption_text)
		played = bool(receipt.get("ok", false))
	if was_muted:
		AudioServer.set_bus_mute(0, true)
	if caption_text != "":
		var strip := get_slot_caption_strip(slot_id)
		if strip != null:
			strip.push_caption(cue, caption_text, SoundBank.BUS_SFX, speaker, false)
	var rec := _record_audio_receipt(slot_id, String(cue), "3d")
	rec["played_live"] = played
	return rec


func _record_audio_receipt(slot_id: int, cue_id: String, tag: String) -> Dictionary:
	var verified := _catalog_cues.has(cue_id.strip_edges().to_lower())
	var rec := {
		"seq": _audio_receipts.size() + 1,
		"slot_id": slot_id,
		"cue_id": cue_id,
		"tag": tag,
		"verified_in_catalog": verified,
	}
	_audio_receipts.append(rec)
	if _audio_receipts.size() > 128:
		_audio_receipts.pop_front()
	return rec


func get_audio_receipts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in _audio_receipts:
		out.append(r.duplicate(true))
	return out


# ==============================================================================
# 3D Grounded Sanctuary Landmarks Construction & Live Deterministic Animation
# ==============================================================================

func _build_3d_sanctuary_props() -> void:
	_world_root = Node3D.new()
	_world_root.name = "SunkenVaultAlchemyAlcoveRoot"
	add_child(_world_root)

	_build_alchemy_bench(_station_positions["alchemy_bench"] as Vector3)
	_build_sanctified_font(_station_positions["sanctified_font"] as Vector3)
	_build_crypt_lectern(_station_positions["crypt_lectern"] as Vector3)
	PropBakerT.bake_owned(_world_root, self, true, true, 0.15)   # WS9: one mesh per moving part; WS9b: + per held material; tiny parts cast none
	GlowShadowsT.off(_world_root)   # scenes lane: glowing parts cast no shadow


func _build_alchemy_bench(world_pos: Vector3) -> void:
	_bench_root = Node3D.new()
	_bench_root.name = "AlchemistAlembicBench"
	_bench_root.position = world_pos
	_bench_root.rotation.y = deg_to_rad(float((DEFAULT_STATION_SPECS["alchemy_bench"] as Dictionary)["facing_deg"]))
	_world_root.add_child(_bench_root)

	var stone_dark := _mat_pbr(Color("#2b3138"), 0.88, 0.08)
	var stone_top := _mat_pbr(Color("#4f5760"), 0.78, 0.12)
	var oak_dark := _mat_pbr(Color("#3a281c"), 0.82, 0.06)
	var iron_mat := _mat_pbr(Color("#22262d"), 0.38, 0.86)
	var brass_mat := _mat_pbr(Color("#d8a642"), 0.24, 0.90)
	var copper_mat := _mat_pbr(Color("#c47240"), 0.26, 0.88)
	var basalt_mat := _mat_pbr(Color("#23272e"), 0.86, 0.10)
	var cork_mat := _mat_pbr(Color("#8c6b46"), 0.90, 0.02)

	# Grounded stone base plinth & heavy apothecary trestle table (table top at y = 0.86 m)
	_add_box(_bench_root, "BenchPlinth", Vector3(1.48, 0.08, 0.84), Vector3(0.0, 0.04, 0.0), stone_dark)
	for sx: float in [-0.56, 0.56]:
		_add_box(_bench_root, "StoneLeg", Vector3(0.18, 0.72, 0.62), Vector3(sx, 0.44, 0.0), stone_dark)
		_add_box(_bench_root, "IronStrap", Vector3(0.20, 0.05, 0.64), Vector3(sx, 0.36, 0.0), iron_mat)
	_add_box(_bench_root, "LowerShelf", Vector3(1.06, 0.05, 0.52), Vector3(0.0, 0.32, 0.0), oak_dark)
	_add_box(_bench_root, "StoneTableTop", Vector3(1.42, 0.09, 0.76), Vector3(0.0, 0.82, 0.0), stone_top)
	_add_box(_bench_root, "TableBrassTrimF", Vector3(1.44, 0.035, 0.04), Vector3(0.0, 0.82, 0.37), brass_mat)

	# Stocked lower shelf dried herb bundles & mycelia jars
	var shelf_jar_mat := _mat_glow(Color("#36d88a"), 0.9)
	for ji in 4:
		var jx := -0.36 + float(ji) * 0.24
		_add_cyl(_bench_root, "ShelfJar_%d" % ji, 0.055, 0.062, 0.16, 10, Vector3(jx, 0.425, 0.08), shelf_jar_mat if ji % 2 == 0 else _mat_pbr(Color("#6b5234"), 0.76, 0.06))
		_add_cyl(_bench_root, "ShelfCork_%d" % ji, 0.038, 0.042, 0.035, 8, Vector3(jx, 0.52, 0.08), cork_mat)

	# 1. Brass & Copper Alembic Still (Left side of table, y = 0.865+)
	var burner_glow := _mat_glow(Color("#44f096"), 2.4)
	_add_cyl(_bench_root, "AlembicTrivet", 0.16, 0.18, 0.09, 10, Vector3(-0.40, 0.91, -0.02), iron_mat)
	_add_cyl(_bench_root, "SpiritBurnerCore", 0.11, 0.11, 0.05, 10, Vector3(-0.40, 0.915, -0.02), burner_glow)
	_add_cyl(_bench_root, "AlembicBoiler", 0.15, 0.17, 0.24, 14, Vector3(-0.40, 1.07, -0.02), copper_mat)
	_add_cyl(_bench_root, "AlembicCollar", 0.165, 0.165, 0.04, 14, Vector3(-0.40, 1.19, -0.02), brass_mat)
	_add_cyl(_bench_root, "AlembicDome", 0.06, 0.145, 0.16, 12, Vector3(-0.40, 1.29, -0.02), brass_mat)

	# Swan-neck condensing pipe leading right to glass receiver flask
	var neck := _add_cyl(_bench_root, "AlembicSwanNeck", 0.022, 0.026, 0.36, 8, Vector3(-0.24, 1.32, -0.02), copper_mat)
	neck.rotation_degrees = Vector3(0.0, 0.0, -72.0)
	_bench_coil_glow_mat = _mat_glow(Color("#46f6a2"), 2.0)
	_add_cyl(_bench_root, "CondenserStand", 0.025, 0.035, 0.34, 8, Vector3(-0.08, 1.04, -0.02), iron_mat)
	_add_cyl(_bench_root, "ReceiverFlask", 0.035, 0.095, 0.17, 12, Vector3(-0.08, 0.96, 0.06), _bench_coil_glow_mat)
	_add_cyl(_bench_root, "ReceiverNeck", 0.024, 0.032, 0.08, 10, Vector3(-0.08, 1.08, 0.06), brass_mat)

	# 2. Glowing Emerald & Amber Glass Phials Rack (Center-Right of table)
	_bench_phial_mats.clear()
	_add_box(_bench_root, "PhialRackBase", Vector3(0.46, 0.03, 0.18), Vector3(0.28, 0.88, -0.14), oak_dark)
	var phial_specs := [
		{"pos": Vector3(0.11, 0.96, -0.14), "r": 0.042, "h": 0.16, "col": Color("#38f49c"), "e": 2.6},
		{"pos": Vector3(0.22, 0.98, -0.14), "r": 0.046, "h": 0.20, "col": Color("#ffb638"), "e": 2.5},
		{"pos": Vector3(0.33, 0.95, -0.14), "r": 0.038, "h": 0.14, "col": Color("#46e8b8"), "e": 2.4},
		{"pos": Vector3(0.44, 0.97, -0.14), "r": 0.044, "h": 0.18, "col": Color("#ff962c"), "e": 2.6},
		{"pos": Vector3(0.18, 0.94, 0.12), "r": 0.052, "h": 0.14, "col": Color("#2cf088"), "e": 2.7},
	]
	for pi in phial_specs.size():
		var ps: Dictionary = phial_specs[pi]
		var pmat := _mat_glow(ps["col"] as Color, float(ps["e"]))
		_bench_phial_mats.append(pmat)
		var ppos := ps["pos"] as Vector3
		var pr := float(ps["r"])
		var ph := float(ps["h"])
		_add_cyl(_bench_root, "AlchemyPhial_%d" % pi, pr * 0.55, pr, ph, 10, ppos, pmat)
		_add_cyl(_bench_root, "PhialStopper_%d" % pi, pr * 0.42, pr * 0.50, 0.036, 8, ppos + Vector3(0.0, ph * 0.5 + 0.018, 0.0), cork_mat)

	# 3. Carved Basalt Mortar & Pestle (Front-Right of table)
	_add_cyl(_bench_root, "MortarBowl", 0.095, 0.068, 0.11, 12, Vector3(0.46, 0.92, 0.16), basalt_mat)
	_add_cyl(_bench_root, "MortarPowder", 0.072, 0.065, 0.025, 10, Vector3(0.46, 0.965, 0.16), _mat_glow(Color("#62f6aa"), 1.6))
	var pestle := _add_cyl(_bench_root, "Pestle", 0.022, 0.016, 0.18, 8, Vector3(0.50, 1.02, 0.16), stone_top)
	pestle.rotation_degrees = Vector3(12.0, 0.0, -34.0)

	# 4. Wrought-Iron Hook & Green-Tinted Alchemist's Lantern (`OmniLight3D`)
	_add_cyl(_bench_root, "LanternPost", 0.022, 0.028, 0.88, 8, Vector3(-0.62, 1.30, -0.26), iron_mat)
	_add_box(_bench_root, "LanternArm", Vector3(0.28, 0.03, 0.03), Vector3(-0.50, 1.72, -0.26), iron_mat)
	_add_cyl(_bench_root, "LanternCap", 0.03, 0.11, 0.08, 8, Vector3(-0.38, 1.66, -0.26), iron_mat)
	var lantern_glass := _add_cyl(_bench_root, "GreenLanternGlass", 0.085, 0.080, 0.18, 8, Vector3(-0.38, 1.54, -0.26), _mat_glow(Color("#4cf89c"), 3.2))
	lantern_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_cyl(_bench_root, "LanternBase", 0.10, 0.09, 0.04, 8, Vector3(-0.38, 1.44, -0.26), brass_mat)

	_bench_lantern_light = OmniLight3D.new()
	_bench_lantern_light.name = "AlchemyBenchGreenLanternLight"
	_bench_lantern_light.position = Vector3(-0.32, 1.56, 0.08)
	_bench_lantern_light.light_color = Color("#5cf2a2")
	_bench_lantern_light.light_energy = 2.65
	_bench_lantern_light.omni_range = 6.2
	_bench_lantern_light.shadow_enabled = false
	_bench_root.add_child(_bench_lantern_light)

	# Deterministic rising emerald alembic vapor motes
	_bench_vapor_motes.clear()
	var mote_mat := _mat_glow(Color("#6efcb6"), 2.4)
	for mi in 6:
		var mmi := _add_box(_bench_root, "AlembicVapor_%d" % mi, Vector3(0.024, 0.024, 0.024), Vector3(-0.08, 1.15, 0.06), mote_mat)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bench_vapor_motes.append({
			"node": mmi,
			"phase": float(mi) / 6.0,
			"angle": float(mi) * (TAU / 6.0),
			"speed": 0.42 + float(mi % 3) * 0.11,
		})

	if collision_enabled:
		var body := StaticBody3D.new()
		body.name = "AlchemyBenchCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.46, 1.10, 0.80)
		cs.shape = sh
		cs.position = Vector3(0.0, 0.55, 0.0)
		body.add_child(cs)
		_bench_root.add_child(body)


func _build_sanctified_font(world_pos: Vector3) -> void:
	_font_root = Node3D.new()
	_font_root.name = "SanctifiedRestorativeFont"
	_font_root.position = world_pos
	_world_root.add_child(_font_root)

	var limestone_dark := _mat_pbr(Color("#505862"), 0.86, 0.06)
	var limestone_pale := _mat_pbr(Color("#7a848e"), 0.80, 0.06)
	var bronze_rim_mat := _mat_pbr(Color("#d49e42"), 0.25, 0.90)
	var bronze_dark := _mat_pbr(Color("#9c6e2c"), 0.34, 0.84)

	# Grounded two-tier octagonal carved limestone base & fluted pedestal (flush at y = 0.0)
	_add_cyl(_font_root, "FontStepBase", 0.62, 0.68, 0.12, 8, Vector3(0.0, 0.06, 0.0), limestone_dark)
	_add_cyl(_font_root, "FontStepMid", 0.48, 0.54, 0.12, 8, Vector3(0.0, 0.18, 0.0), limestone_pale)
	_add_cyl(_font_root, "FontPedestalCollar", 0.34, 0.36, 0.05, 8, Vector3(0.0, 0.265, 0.0), bronze_dark)
	_add_cyl(_font_root, "FontColumn", 0.22, 0.27, 0.44, 12, Vector3(0.0, 0.51, 0.0), limestone_pale)

	# Broad carved limestone basin + hammered bronze basin rim
	_add_cyl(_font_root, "FontBasinLower", 0.48, 0.26, 0.18, 12, Vector3(0.0, 0.80, 0.0), limestone_pale)
	_add_cyl(_font_root, "FontBasinWall", 0.52, 0.48, 0.12, 16, Vector3(0.0, 0.94, 0.0), limestone_pale)

	var rim_torus := TorusMesh.new()
	rim_torus.inner_radius = 0.45
	rim_torus.outer_radius = 0.54
	var rim_mi := MeshInstance3D.new()
	rim_mi.name = "FontBronzeRim"
	rim_mi.mesh = rim_torus
	rim_mi.position = Vector3(0.0, 1.00, 0.0)
	rim_mi.material_override = bronze_rim_mat
	_font_root.add_child(rim_mi)

	# Four cardinal bronze relief studs on the rim
	for ci in 4:
		var ang := float(ci) * (TAU / 4.0)
		_add_box(_font_root, "FontBronzeStud_%d" % ci, Vector3(0.09, 0.07, 0.09), Vector3(cos(ang) * 0.50, 1.01, sin(ang) * 0.50), bronze_rim_mat)

	# Softly shimmering sapphire spring water surface
	_font_water_mat = StandardMaterial3D.new()
	_font_water_mat.albedo_color = Color("#38c6ff")
	_font_water_mat.emission_enabled = true
	_font_water_mat.emission = Color("#24a8ff")
	_font_water_mat.emission_energy_multiplier = 2.15
	_font_water_mat.roughness = 0.10
	_font_water_mat.metallic = 0.18
	_font_water_mesh = _add_cyl(_font_root, "SapphireSpringWater", 0.455, 0.445, 0.04, 16, Vector3(0.0, 0.975, 0.0), _font_water_mat)
	_font_water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Concentric glowing sapphire shimmer rings
	_font_ripple_rings.clear()
	for ri in 2:
		var rt := TorusMesh.new()
		rt.inner_radius = 0.14 + float(ri) * 0.14
		rt.outer_radius = rt.inner_radius + 0.014
		var rmi := MeshInstance3D.new()
		rmi.name = "FontWaterRipple_%d" % ri
		rmi.mesh = rt
		rmi.position = Vector3(0.0, 0.998, 0.0)
		rmi.material_override = _mat_glow(Color("#88ecff"), 2.4)
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_font_root.add_child(rmi)
		_font_ripple_rings.append(rmi)

	# Rising sapphire blessing motes above the water
	_font_droplets.clear()
	var drop_mat := _mat_glow(Color("#8cf0ff"), 2.5)
	for di in 6:
		var dmi := _add_box(_font_root, "FontShimmerMote_%d" % di, Vector3(0.022, 0.022, 0.022), Vector3(0.0, 1.06, 0.0), drop_mat)
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_font_droplets.append({
			"node": dmi,
			"phase": float(di) / 6.0,
			"angle": float(di) * (TAU / 6.0),
			"radius": 0.12 + float(di % 3) * 0.09,
		})

	# Cool-cyan reflection OmniLight3D
	_font_light = OmniLight3D.new()
	_font_light.name = "SanctifiedFontCyanLight"
	_font_light.position = Vector3(0.0, 1.34, 0.0)
	_font_light.light_color = Color("#54dcff")
	_font_light.light_energy = 2.75
	_font_light.omni_range = 6.6
	_font_light.shadow_enabled = false
	_font_root.add_child(_font_light)

	if collision_enabled:
		var body := StaticBody3D.new()
		body.name = "SanctifiedFontCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.56
		sh.height = 1.08
		cs.shape = sh
		cs.position = Vector3(0.0, 0.54, 0.0)
		body.add_child(cs)
		_font_root.add_child(body)


func _build_crypt_lectern(world_pos: Vector3) -> void:
	_lectern_root = Node3D.new()
	_lectern_root.name = "CarvedCryptLoreLectern"
	_lectern_root.position = world_pos
	_lectern_root.rotation.y = deg_to_rad(float((DEFAULT_STATION_SPECS["crypt_lectern"] as Dictionary)["facing_deg"]))
	_world_root.add_child(_lectern_root)

	var stone_dark := _mat_pbr(Color("#2a2f36"), 0.88, 0.08)
	var stone_mid := _mat_pbr(Color("#4c535d"), 0.82, 0.10)
	var iron_mat := _mat_pbr(Color("#1f232a"), 0.36, 0.88)
	var brass_mat := _mat_pbr(Color("#d8a642"), 0.25, 0.90)
	var leather_mat := _mat_pbr(Color("#4d221c"), 0.78, 0.06)
	var vellum_mat := _mat_pbr(Color("#efe2c2"), 0.72, 0.02)
	var gold_ink_mat := _mat_glow(Color("#ffcf66"), 1.65)
	var wax_mat := _mat_pbr(Color("#ebe0c8"), 0.65, 0.02)

	# Grounded stepped stone pedestal & iron-bound lectern shaft (flush at y = 0.0)
	_add_box(_lectern_root, "LecternPlinthBase", Vector3(0.76, 0.11, 0.68), Vector3(0.0, 0.055, 0.0), stone_dark)
	_add_box(_lectern_root, "LecternPlinthStep", Vector3(0.56, 0.12, 0.50), Vector3(0.0, 0.17, 0.0), stone_mid)
	_add_box(_lectern_root, "LecternShaft", Vector3(0.26, 0.78, 0.24), Vector3(0.0, 0.62, 0.0), stone_mid)
	for by: float in [0.38, 0.62, 0.86]:
		_add_box(_lectern_root, "LecternIronBand", Vector3(0.30, 0.045, 0.28), Vector3(0.0, by, 0.0), iron_mat)

	# Slanted stone-and-iron reading desk holding the Illuminated Vellum Codex
	var desk := Node3D.new()
	desk.name = "LecternSlantedDesk"
	desk.position = Vector3(0.0, 1.06, 0.02)
	desk.rotation.x = deg_to_rad(24.0)
	_lectern_root.add_child(desk)

	_add_box(desk, "DeskSlab", Vector3(0.78, 0.06, 0.52), Vector3.ZERO, stone_dark)
	_add_box(desk, "DeskIronLip", Vector3(0.80, 0.06, 0.045), Vector3(0.0, 0.035, 0.24), iron_mat)
	_add_box(desk, "DeskBrassCornerL", Vector3(0.08, 0.07, 0.08), Vector3(-0.36, 0.01, -0.22), brass_mat)
	_add_box(desk, "DeskBrassCornerR", Vector3(0.08, 0.07, 0.08), Vector3(0.36, 0.01, -0.22), brass_mat)

	# Open Illuminated Vellum Codex
	_add_box(desk, "CodexCover", Vector3(0.56, 0.03, 0.38), Vector3(0.0, 0.045, 0.0), leather_mat)
	_add_box(desk, "CodexPageLeft", Vector3(0.25, 0.036, 0.34), Vector3(-0.135, 0.066, 0.0), vellum_mat)
	_add_box(desk, "CodexPageRight", Vector3(0.25, 0.036, 0.34), Vector3(0.135, 0.066, 0.0), vellum_mat)
	_add_box(desk, "CodexSpine", Vector3(0.04, 0.04, 0.36), Vector3(0.0, 0.06, 0.0), brass_mat)
	_add_box(desk, "IlluminatedDropCap", Vector3(0.07, 0.008, 0.08), Vector3(-0.19, 0.088, -0.09), gold_ink_mat)
	_add_box(desk, "IlluminatedSealRight", Vector3(0.10, 0.008, 0.10), Vector3(0.14, 0.088, -0.06), gold_ink_mat)
	_add_box(desk, "CrimsonRibbon", Vector3(0.025, 0.008, 0.42), Vector3(0.04, 0.087, 0.06), _mat_pbr(Color("#b62c2c"), 0.72, 0.04))

	# Twin Tallow Tapers in brass sconces flanking the codex
	_lectern_taper_flames.clear()
	for sx: float in [-0.36, 0.36]:
		var side_tag := "L" if sx < 0.0 else "R"
		_add_cyl(_lectern_root, "TaperHolder_%s" % side_tag, 0.045, 0.055, 0.06, 10, Vector3(sx, 1.18, -0.14), brass_mat)
		_add_cyl(_lectern_root, "TallowTaper_%s" % side_tag, 0.022, 0.026, 0.24, 10, Vector3(sx, 1.32, -0.14), wax_mat)
		var flame := _add_cyl(_lectern_root, "TaperFlame_%s" % side_tag, 0.004, 0.020, 0.085, 6, Vector3(sx, 1.48, -0.14), _mat_glow(Color("#ffbe48"), 3.2))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lectern_taper_flames.append(flame)

	_lectern_light = OmniLight3D.new()
	_lectern_light.name = "CryptLecternCandleLight"
	_lectern_light.position = Vector3(0.0, 1.60, 0.10)
	_lectern_light.light_color = Color("#ffbe66")
	_lectern_light.light_energy = 2.35
	_lectern_light.omni_range = 5.4
	_lectern_light.shadow_enabled = false
	_lectern_root.add_child(_lectern_light)

	# Floating Golden-Emerald Crypt Scholar Halo (illuminates once 4/4 tablets deciphered!)
	var halo_t := TorusMesh.new()
	halo_t.inner_radius = 0.22
	halo_t.outer_radius = 0.258
	_lectern_scholar_halo = MeshInstance3D.new()
	_lectern_scholar_halo.name = "CryptScholarHalo"
	_lectern_scholar_halo.mesh = halo_t
	_lectern_scholar_halo.position = Vector3(0.0, 1.82, 0.0)
	_lectern_scholar_halo.rotation_degrees = Vector3(18.0, 0.0, 0.0)
	_lectern_scholar_halo.material_override = _mat_glow(Color("#ffd868"), 2.1)
	_lectern_scholar_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lectern_scholar_halo.visible = false
	_lectern_root.add_child(_lectern_scholar_halo)

	if collision_enabled:
		var body := StaticBody3D.new()
		body.name = "CryptLecternCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.44
		sh.height = 1.25
		cs.shape = sh
		cs.position = Vector3(0.0, 0.625, 0.0)
		body.add_child(cs)
		_lectern_root.add_child(body)


func _sync_all_3d_visuals() -> void:
	var prof: Dictionary = _slot_profiles.get(active_slot_id, {}) as Dictionary
	if is_instance_valid(_lectern_scholar_halo):
		_lectern_scholar_halo.visible = bool(prof.get("crypt_scholar_awarded", false))
	if _font_water_mat != null:
		var blessed := bool(prof.get("delvers_blessing_active", false)) or bool(prof.get("blade_anointed", false))
		_font_water_mat.emission = Color("#3cc8ff") if blessed else Color("#24a8ff")
		_font_water_mat.emission_energy_multiplier = 2.65 if blessed else 2.15


func step_visuals(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta
	var t := elapsed_s

	# 1. Alchemist's Alembic Bench green lantern breath & rising emerald vapor motes
	if is_instance_valid(_bench_lantern_light):
		_bench_lantern_light.light_energy = 2.65 * (1.0 + 0.08 * sin(t * 4.2) + 0.04 * cos(t * 8.6))
	for mrec: Dictionary in _bench_vapor_motes:
		var mn: MeshInstance3D = mrec["node"] as MeshInstance3D
		if is_instance_valid(mn):
			var cyc := fposmod(t * float(mrec["speed"]) + float(mrec["phase"]), 1.0)
			var ang := float(mrec["angle"]) + t * 0.7
			var rad := 0.05 + cyc * 0.09
			mn.position = Vector3(-0.08 + cos(ang) * rad, 1.08 + cyc * 0.46, 0.06 + sin(ang) * rad)
			var ms := 1.0 - cyc * 0.6
			mn.scale = Vector3(ms, ms, ms)

	# 2. Sanctified Font cool-cyan water shimmer ripples & blessing droplets
	if _font_pulse_timer > 0.0:
		_font_pulse_timer = maxf(0.0, _font_pulse_timer - delta)
	var pulse_boost := 1.0 + (_font_pulse_timer / 1.6) * 0.65
	if is_instance_valid(_font_light):
		_font_light.light_energy = (2.75 + 0.22 * sin(t * 3.1)) * pulse_boost
	for ri in _font_ripple_rings.size():
		var rmi := _font_ripple_rings[ri]
		if is_instance_valid(rmi):
			var s := 0.94 + 0.08 * sin(t * 2.4 + float(ri) * 1.9)
			rmi.scale = Vector3(s, 1.0, s)
	for drec: Dictionary in _font_droplets:
		var dn: MeshInstance3D = drec["node"] as MeshInstance3D
		if is_instance_valid(dn):
			var cyc := fposmod(t * 0.38 + float(drec["phase"]), 1.0)
			var ang := float(drec["angle"]) + t * 0.55
			var rad := float(drec["radius"])
			dn.position = Vector3(cos(ang) * rad, 1.02 + cyc * 0.44, sin(ang) * rad)
			var ds := 0.95 - cyc * 0.55
			dn.scale = Vector3(ds, ds, ds)

	# 3. Crypt Lore Lectern twin tallow tapers flicker & Crypt Scholar halo orbit
	if is_instance_valid(_lectern_light):
		_lectern_light.light_energy = 2.35 * (1.0 + 0.10 * sin(t * 8.1) + 0.05 * cos(t * 14.3))
	for fi in _lectern_taper_flames.size():
		var fl := _lectern_taper_flames[fi]
		if is_instance_valid(fl):
			var sy := 0.95 + 0.14 * sin(t * (9.5 + float(fi) * 2.2))
			fl.scale = Vector3(1.0, sy, 1.0)
	if is_instance_valid(_lectern_scholar_halo) and _lectern_scholar_halo.visible:
		_lectern_scholar_halo.rotation.y = t * 0.9
		_lectern_scholar_halo.position.y = 1.82 + 0.03 * sin(t * 2.8)


# ==============================================================================
# Upright Dark-Stone UiSkin Overlay (`"dark"`, Zero Clipping 720p & 1080p)
# ==============================================================================

func _build_overlay_ui() -> void:
	_dark_theme = UiSkin.build_theme("dark", 0.95, 1080)
	_font_title = UiSkin.load_font(UiSkin.FONT_TITLE_CINZEL)
	_font_label = UiSkin.tracked_font(UiSkin.FONT_LABEL_REGULAR, 2)
	_font_body = UiSkin.load_font(UiSkin.FONT_BODY_REGULAR)
	_font_body_bold = UiSkin.load_font(UiSkin.FONT_BODY_SEMIBOLD)
	if _font_title == null:
		_font_title = ThemeDB.fallback_font
	if _font_label == null:
		_font_label = ThemeDB.fallback_font
	if _font_body == null:
		_font_body = ThemeDB.fallback_font
	if _font_body_bold == null:
		_font_body_bold = ThemeDB.fallback_font

	_overlay_canvas = CanvasLayer.new()
	_overlay_canvas.name = "AlchemyAlcoveCanvas"
	_overlay_canvas.layer = 24
	add_child(_overlay_canvas)

	# 1. Diegetic Proximity Prompt Pill
	var prompt_host := Control.new()
	prompt_host.name = "AlcovePromptHost"
	prompt_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_host.rotation = 0.0
	_overlay_canvas.add_child(prompt_host)

	var prompt_anchor := CenterContainer.new()
	prompt_anchor.name = "AlcovePromptAnchor"
	prompt_anchor.anchor_left = 0.0
	prompt_anchor.anchor_right = 1.0
	prompt_anchor.anchor_top = 0.84
	prompt_anchor.anchor_bottom = 0.92
	prompt_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_anchor.rotation = 0.0
	prompt_host.add_child(prompt_anchor)

	_prompt_panel = _make_card_panel(Color(0.06, 0.11, 0.10, 0.93), Color("#62d8a8"), 18, 9, 2, 2)
	_prompt_panel.name = "AlcovePromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	prompt_anchor.add_child(_prompt_panel)

	_prompt_label = _make_label("", 14, Color("#f2e6c8"), _font_label)
	_prompt_label.name = "AlcovePromptLabel"
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(_prompt_label)

	# 2. Upright Docked Right-Hand Dark-Stone Panel (cleanly fits 1280x720 & 1920x1080!)
	_panel_root = Control.new()
	_panel_root.name = "AlcoveOverlayRoot"
	_panel_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel_root.rotation = 0.0
	_panel_root.visible = false
	_overlay_canvas.add_child(_panel_root)

	_main_panel = PanelContainer.new()
	_main_panel.name = "AlchemyAlcovePanel"
	_main_panel.theme = _dark_theme
	_main_panel.anchor_left = 0.48
	_main_panel.anchor_right = 0.985
	_main_panel.anchor_top = 0.135
	_main_panel.anchor_bottom = 0.805
	_main_panel.offset_left = 0.0
	_main_panel.offset_right = 0.0
	_main_panel.offset_top = 0.0
	_main_panel.offset_bottom = 0.0
	_main_panel.rotation = 0.0
	var outer_sb := StyleBoxFlat.new()
	outer_sb.bg_color = Color(0.062, 0.102, 0.104, 0.96)
	outer_sb.border_color = Color("#c89e48")
	outer_sb.set_border_width_all(2)
	outer_sb.set_corner_radius_all(2)
	outer_sb.content_margin_left = 18
	outer_sb.content_margin_right = 18
	outer_sb.content_margin_top = 14
	outer_sb.content_margin_bottom = 12
	_main_panel.add_theme_stylebox_override(&"panel", outer_sb)
	_panel_root.add_child(_main_panel)

	var main_vb := VBoxContainer.new()
	main_vb.name = "AlcoveMainColumn"
	main_vb.add_theme_constant_override(&"separation", 8)
	main_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vb.rotation = 0.0
	_main_panel.add_child(main_vb)

	# --- Header Row ---
	var hdr := HBoxContainer.new()
	hdr.name = "AlcoveHeaderRow"
	hdr.add_theme_constant_override(&"separation", 8)
	hdr.rotation = 0.0
	main_vb.add_child(hdr)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override(&"separation", 2)
	title_vb.rotation = 0.0
	hdr.add_child(title_vb)

	_lbl_panel_title = _make_label("SUNKEN VAULT ALCHEMIST'S ALCOVE", 17, Color("#f4e6c6"), _font_title)
	_lbl_panel_title.name = "AlcoveTitleLabel"
	_lbl_panel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_vb.add_child(_lbl_panel_title)

	_lbl_panel_subtitle = _make_label(ScreenWords.w("screen.alcove.subtitle_idle"), 10, Color("#98d8c8"), _font_label)
	_lbl_panel_subtitle.name = "AlcoveSubtitleLabel"
	_lbl_panel_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_vb.add_child(_lbl_panel_subtitle)

	_pill_panel_status = _make_status_pill("SANCTUARY", Color("#163628"), Color("#a8f8d0"), Color("#56d89e"))
	_pill_panel_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(_pill_panel_status)

	var close_btn := _make_action_button("CLOSE [ESC]", "BtnAlcoveClose", false)
	close_btn.pressed.connect(func() -> void: close_panel())
	hdr.add_child(close_btn)

	# --- 3-Landmark Station Switcher Tabs ---
	var tab_row := HBoxContainer.new()
	tab_row.name = "AlcoveStationTabs"
	tab_row.add_theme_constant_override(&"separation", 6)
	tab_row.rotation = 0.0
	main_vb.add_child(tab_row)

	_tab_buttons.clear()
	for st_id: String in STATION_ORDER:
		var short_nm := String((DEFAULT_STATION_SPECS[st_id] as Dictionary)["short_label"])
		var tb := _make_action_button(short_nm, "BtnAlcoveTab_" + st_id, st_id == "alchemy_bench")
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bound_id := st_id
		tb.pressed.connect(func() -> void: switch_station_tab(bound_id))
		tab_row.add_child(tb)
		_tab_buttons[st_id] = tb

	# --- Shared Sanctuary Telemetry Strip ---
	var strip_row := HBoxContainer.new()
	strip_row.name = "AlcoveTelemetryStrip"
	strip_row.add_theme_constant_override(&"separation", 6)
	strip_row.rotation = 0.0
	main_vb.add_child(strip_row)

	var sp1 := _make_card_panel(Color("#122120"), Color("#4ec890"), 8, 4, 2, 1)
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_strip_brews = _make_label("BREWS: 0 · OIL +0%", 10, Color("#a2f4cc"), _font_label)
	_lbl_strip_brews.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp1.add_child(_lbl_strip_brews)
	strip_row.add_child(sp1)

	var sp2 := _make_card_panel(Color("#122026"), Color("#4cb8e6"), 8, 4, 2, 1)
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_strip_vitals = _make_label("HP 100/100 · STAM 100", 10, Color("#96e8ff"), _font_label)
	_lbl_strip_vitals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp2.add_child(_lbl_strip_vitals)
	strip_row.add_child(sp2)

	var sp3 := _make_card_panel(Color("#1f1c16"), Color("#d4a442"), 8, 4, 2, 1)
	sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_strip_lore = _make_label("LORE TABLETS: 0 / 4", 10, Color("#ffe098"), _font_label)
	_lbl_strip_lore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp3.add_child(_lbl_strip_lore)
	strip_row.add_child(sp3)

	# --- Scrollable Content Body (zero clipping at 720p & 1080p) ---
	var scroller := ScrollContainer.new()
	scroller.name = "AlcoveBodyScroll"
	scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.rotation = 0.0
	main_vb.add_child(scroller)

	var body_host := VBoxContainer.new()
	body_host.name = "AlcoveBodyHost"
	body_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_host.add_theme_constant_override(&"separation", 8)
	body_host.rotation = 0.0
	scroller.add_child(body_host)

	body_host.add_child(_build_alchemy_view())
	body_host.add_child(_build_font_view())
	body_host.add_child(_build_lectern_view())

	# --- Shared Telemetry & Receipt Footer ---
	var footer_box := _make_card_panel(Color(0.046, 0.078, 0.082, 0.96), Color("#466e66"), 10, 6, 2, 1)
	footer_box.name = "AlcoveTelemetryFooter"
	footer_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.add_child(footer_box)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 2)
	fvb.rotation = 0.0
	footer_box.add_child(fvb)

	_lbl_footer_meta = _make_label(ScreenWords.w("screen.alcove.footer"), 10, Color("#98dac6"), _font_label)
	_lbl_footer_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(_lbl_footer_meta)

	_lbl_footer_receipt = _make_label("Sanctuary Alcove ready.", 12, Color("#e8e2d0"), _font_body)
	_lbl_footer_receipt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(_lbl_footer_receipt)


func _build_alchemy_view() -> VBoxContainer:
	_alchemy_view_box = VBoxContainer.new()
	_alchemy_view_box.name = "AlchemyBenchView"
	_alchemy_view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_alchemy_view_box.add_theme_constant_override(&"separation", 8)
	_alchemy_view_box.rotation = 0.0

	var info_card := _make_card_panel(Color(0.052, 0.094, 0.088, 0.96), Color("#4cc88e"), 12, 9, 2, 1)
	info_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 4)
	ivb.rotation = 0.0
	info_card.add_child(ivb)

	ivb.add_child(_make_label(ScreenWords.w("screen.alcove.bench"), 10, Color("#8cf4c2"), _font_label))
	_lbl_alchemy_mastery = _make_label("Mastery: 10.0% · Illustrated Herbal: 0 species · Forge Brews: 0", 13, Color("#f2ecde"), _font_body_bold)
	_lbl_alchemy_mastery.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(_lbl_alchemy_mastery)
	_lbl_alchemy_buffs = _make_label("Active Buffs: Sightline +0% · Venom-Ward: Inactive · Ironbark Poise: +0", 12, Color("#c2e2d4"), _font_body)
	_lbl_alchemy_buffs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(_lbl_alchemy_buffs)
	_lbl_alchemy_reagents = _make_label("Stocked Vault Reagents: Myrrh Resin, Luminous Mycelia, Bloodcap, Frostleaf, Bog-Willow", 12, Color("#a8c8be"), _font_body)
	_lbl_alchemy_reagents.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(_lbl_alchemy_reagents)
	_alchemy_view_box.add_child(info_card)

	var btn_vb := VBoxContainer.new()
	btn_vb.name = "AlchemyActionButtons"
	btn_vb.add_theme_constant_override(&"separation", 6)
	btn_vb.rotation = 0.0
	_alchemy_view_box.add_child(btn_vb)

	_btn_torch_oil = _make_action_button("DISTILL TORCH-OIL FLASK  (+2 OIL · +15% SIGHTLINE)", "BtnAlcoveTorchOil", true)
	_btn_torch_oil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_torch_oil.pressed.connect(func() -> void: action_alchemy_brew("torch_oil_flask", active_slot_id))
	btn_vb.add_child(_btn_torch_oil)

	_btn_venom_antidote = _make_action_button("BREW VENOM-WARD ANTIDOTE  (COUNTERS NEEDLE TRAP VENOM)", "BtnAlcoveVenomAntidote", true)
	_btn_venom_antidote.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_venom_antidote.pressed.connect(func() -> void: action_alchemy_brew("venom_ward_antidote", active_slot_id))
	btn_vb.add_child(_btn_venom_antidote)

	_btn_ironbark_tincture = _make_action_button("MIX IRONBARK TINCTURE  (+25 POISE FOR WARDEN DUEL)", "BtnAlcoveIronbarkTincture", true)
	_btn_ironbark_tincture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ironbark_tincture.pressed.connect(func() -> void: action_alchemy_brew("ironbark_tincture", active_slot_id))
	btn_vb.add_child(_btn_ironbark_tincture)

	var ledger_card := _make_card_panel(Color(0.050, 0.080, 0.084, 0.95), Color("#547e78"), 10, 8, 2, 1)
	ledger_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 3)
	lvb.rotation = 0.0
	ledger_card.add_child(lvb)
	lvb.add_child(_make_label(ScreenWords.w("screen.alcove.phials"), 10, Color("#98e8d4"), _font_label))
	_lbl_alchemy_ledger = _make_label("No phials distilled yet. Use the brass alembic above.", 12, Color("#dcd6c4"), _font_body)
	_lbl_alchemy_ledger.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvb.add_child(_lbl_alchemy_ledger)
	_alchemy_view_box.add_child(ledger_card)

	var triad_card := _make_card_panel(Color(0.056, 0.084, 0.094, 0.95), Color("#c89e48"), 10, 8, 2, 1)
	triad_card.name = "SanctuaryTriadCard"
	triad_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override(&"separation", 3)
	tvb.rotation = 0.0
	triad_card.add_child(tvb)
	tvb.add_child(_make_label("SUNKEN VAULT SANCTUARY TRIAD STATUS", 10, Color("#ffd882"), _font_label))
	_lbl_alchemy_triad_status = _make_label("Font & Crypt Lore status ready.", 12, Color("#dcd6c4"), _font_body)
	_lbl_alchemy_triad_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(_lbl_alchemy_triad_status)
	_alchemy_view_box.add_child(triad_card)

	return _alchemy_view_box


func _build_font_view() -> VBoxContainer:
	_font_view_box = VBoxContainer.new()
	_font_view_box.name = "SanctifiedFontView"
	_font_view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_font_view_box.add_theme_constant_override(&"separation", 8)
	_font_view_box.rotation = 0.0
	_font_view_box.visible = false

	var vit_card := _make_card_panel(Color(0.050, 0.088, 0.104, 0.96), Color("#4cbce6"), 12, 9, 2, 1)
	vit_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override(&"separation", 5)
	vvb.rotation = 0.0
	vit_card.add_child(vvb)

	vvb.add_child(_make_label("SANCTIFIED RESTORATIVE FONT · DELVER VITALS & LIVE WARDEN SYNC", 10, Color("#8aeaff"), _font_label))
	_lbl_font_vitals = _make_label("HP 100/100 · STAMINA 100/100 · POISE 60/60", 13, Color("#f4eee0"), _font_body_bold)
	_lbl_font_vitals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vvb.add_child(_lbl_font_vitals)
	_bar_font_hp = _make_vital_bar(Color("#38c484"), 100.0)
	vvb.add_child(_bar_font_hp)
	_bar_font_stam = _make_vital_bar(Color("#4cc4f4"), 100.0)
	vvb.add_child(_bar_font_stam)
	_lbl_font_sync_note = _make_label("Live sync ready: drinking restores HP & Stamina inside the Vault Warden duel.", 12, Color("#b6d6e2"), _font_body)
	_lbl_font_sync_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vvb.add_child(_lbl_font_sync_note)
	_font_view_box.add_child(vit_card)

	var btn_vb := VBoxContainer.new()
	btn_vb.add_theme_constant_override(&"separation", 6)
	btn_vb.rotation = 0.0
	_font_view_box.add_child(btn_vb)

	_btn_drink_spring = _make_action_button("DRINK FROM THE VAULT SPRING  (+45 HP · +55 STAMINA)", "BtnAlcoveDrinkSpring", true)
	_btn_drink_spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_drink_spring.pressed.connect(func() -> void: action_font_drink_spring(active_slot_id))
	btn_vb.add_child(_btn_drink_spring)

	_btn_anoint_blade = _make_action_button("ANOINT BLADE WITH CONSECRATED WATER  (+20% EDGE · 5 HITS)", "BtnAlcoveAnointBlade", false)
	_btn_anoint_blade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_anoint_blade.pressed.connect(func() -> void: action_font_anoint_blade(active_slot_id))
	btn_vb.add_child(_btn_anoint_blade)

	_btn_offer_coin = _make_action_button("OFFER SILVER COIN FOR DELVER'S BLESSING  (-25p)", "BtnAlcoveOfferCoin", false)
	_btn_offer_coin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_offer_coin.pressed.connect(func() -> void: action_font_offer_silver_coin(active_slot_id))
	btn_vb.add_child(_btn_offer_coin)

	var rite_grid := GridContainer.new()
	rite_grid.columns = 2
	rite_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rite_grid.add_theme_constant_override(&"h_separation", 8)
	rite_grid.rotation = 0.0
	_font_view_box.add_child(rite_grid)

	var b_card := _make_card_panel(Color(0.054, 0.084, 0.094, 0.95), Color("#509cb2"), 10, 8, 2, 1)
	b_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 3)
	bvb.rotation = 0.0
	b_card.add_child(bvb)
	bvb.add_child(_make_label("CONSECRATED BLADE", 10, Color("#8ce8ff"), _font_label))
	_lbl_font_blade_status = _make_label("Unanointed", 12, Color("#dcd6c6"), _font_body)
	_lbl_font_blade_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bvb.add_child(_lbl_font_blade_status)
	rite_grid.add_child(b_card)

	var o_card := _make_card_panel(Color(0.068, 0.082, 0.086, 0.95), Color("#c89e48"), 10, 8, 2, 1)
	o_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ovb := VBoxContainer.new()
	ovb.add_theme_constant_override(&"separation", 3)
	ovb.rotation = 0.0
	o_card.add_child(ovb)
	ovb.add_child(_make_label("DELVER'S BLESSING & PURSE", 10, Color("#ffd882"), _font_label))
	_lbl_font_blessing_status = _make_label("Purse: 250p · Offerings: 0", 12, Color("#dcd6c6"), _font_body)
	_lbl_font_blessing_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ovb.add_child(_lbl_font_blessing_status)
	rite_grid.add_child(o_card)

	return _font_view_box


func _build_lectern_view() -> VBoxContainer:
	_lectern_view_box = VBoxContainer.new()
	_lectern_view_box.name = "CryptLecternView"
	_lectern_view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lectern_view_box.add_theme_constant_override(&"separation", 8)
	_lectern_view_box.rotation = 0.0
	_lectern_view_box.visible = false

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override(&"separation", 8)
	hdr_row.rotation = 0.0
	_lectern_view_box.add_child(hdr_row)

	_lbl_lectern_progress = _make_label("CARVED CRYPT LORE TABLETS: 0 / 4 DECIPHERED", 11, Color("#ffe092"), _font_label)
	_lbl_lectern_progress.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_lectern_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_row.add_child(_lbl_lectern_progress)

	_pill_scholar_badge = _make_status_pill("IN PROGRESS", Color("#262218"), Color("#ebd69c"), Color("#9a7c3c"))
	hdr_row.add_child(_pill_scholar_badge)

	var tgrid := GridContainer.new()
	tgrid.name = "CryptTabletButtonsGrid"
	tgrid.columns = 2
	tgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tgrid.add_theme_constant_override(&"h_separation", 6)
	tgrid.add_theme_constant_override(&"v_separation", 6)
	tgrid.rotation = 0.0
	_lectern_view_box.add_child(tgrid)

	_tablet_buttons.clear()
	for ti in TABLET_ORDER.size():
		var tid := TABLET_ORDER[ti]
		var sp: Dictionary = TABLET_SPECS[tid]
		var b := _make_action_button("%s. %s" % [String(sp["numeral"]), String(sp["title"]).to_upper()], "BtnAlcoveTablet_%d" % ti, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bound_tid := tid
		b.pressed.connect(func() -> void: action_decipher_tablet(bound_tid, active_slot_id))
		tgrid.add_child(b)
		_tablet_buttons[tid] = b

	var read_card := _make_card_panel(Color(0.068, 0.074, 0.068, 0.97), Color("#d4a442"), 12, 10, 2, 1)
	read_card.name = "TabletReadingCard"
	read_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override(&"separation", 5)
	rvb.rotation = 0.0
	read_card.add_child(rvb)

	_lbl_tablet_title = _make_label("I. THE BUILDER'S MIRROR AXIOM", 15, Color("#f8eac8"), _font_title)
	_lbl_tablet_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(_lbl_tablet_title)

	_lbl_tablet_subtitle = _make_label("Reliquary Prism Geometry & Vault Sightlines", 11, Color("#b6d6c8"), _font_label)
	_lbl_tablet_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(_lbl_tablet_subtitle)

	_lbl_tablet_inscription = _make_label("Select a carved tablet above to decipher its illuminated inscription.", 13, Color("#ece4d0"), _font_body)
	_lbl_tablet_inscription.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(_lbl_tablet_inscription)

	_lbl_tablet_hint = _make_label("Tactical Vault Hint will appear upon deciphering.", 12, Color("#96f0c4"), _font_body_bold)
	_lbl_tablet_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvb.add_child(_lbl_tablet_hint)

	_lectern_view_box.add_child(read_card)
	return _lectern_view_box


func _refresh_overlay_ui() -> void:
	if not is_instance_valid(_main_panel):
		return
	var prof: Dictionary = _slot_profiles.get(active_slot_id, {}) as Dictionary
	var actor_nm := String(prof.get("actor_name", "Delver Slot %d" % active_slot_id))
	var vitals := _resolve_live_vitals(active_slot_id)
	var disc_list: Array = prof.get("discovered_tablets", []) as Array
	var total_brews := int(prof.get("torch_oil_flasks", 0)) + int(prof.get("venom_antidotes", 0)) + int(prof.get("ironbark_tinctures", 0))
	var sight_pct := int(prof.get("sightline_bonus_milli", 0)) / 10

	if is_instance_valid(_lbl_strip_brews):
		_lbl_strip_brews.text = "BREWS: %d · OIL +%d%%" % [total_brews, sight_pct]
	if is_instance_valid(_lbl_strip_vitals):
		_lbl_strip_vitals.text = "HP %d/%d · STAM %d" % [
			int(vitals["hp_milli"]) / 1000,
			int(vitals["max_hp_milli"]) / 1000,
			int(vitals["stamina_milli"]) / 1000,
		]
	if is_instance_valid(_lbl_strip_lore):
		_lbl_strip_lore.text = "LORE TABLETS: %d / %d" % [disc_list.size(), TABLET_ORDER.size()]

	for st_id: String in STATION_ORDER:
		var tb: Button = _tab_buttons.get(st_id, null) as Button
		if is_instance_valid(tb):
			_style_tab_button(tb, st_id == active_station_id)

	if is_instance_valid(_alchemy_view_box):
		_alchemy_view_box.visible = (active_station_id == "alchemy_bench")
	if is_instance_valid(_font_view_box):
		_font_view_box.visible = (active_station_id == "sanctified_font")
	if is_instance_valid(_lectern_view_box):
		_lectern_view_box.visible = (active_station_id == "crypt_lectern")

	var st_label := String((DEFAULT_STATION_SPECS[active_station_id] as Dictionary)["label"]).to_upper()
	if is_instance_valid(_lbl_panel_title):
		_lbl_panel_title.text = st_label
	if is_instance_valid(_lbl_panel_subtitle):
		_lbl_panel_subtitle.text = ScreenWords.w("screen.alcove.subtitle", {"name": PlayerWords.name_for(active_slot_id, actor_nm)})

	if active_station_id == "alchemy_bench":
		_update_status_pill(_pill_panel_status, "ALEMBIC LIVE", true, false)
		var h_st := herbalism_sim.get_slot_state(active_slot_id) if herbalism_sim != null else {}
		var f_st := alchemy_forge.get_slot_state(active_slot_id) if alchemy_forge != null else {}
		var mastery_pct := float(int(h_st.get("mastery_bps", 1000))) / 100.0
		var herbal_cnt := (h_st.get("herbal_catalog", {}) as Dictionary).size()
		var forge_cnt := int(f_st.get("brews_completed", 0))
		if is_instance_valid(_lbl_alchemy_mastery):
			_lbl_alchemy_mastery.text = "Herbalism Mastery: %.1f%% · Illustrated Herbal: %d species · M9 Forge Brews: %d" % [
				mastery_pct, herbal_cnt, forge_cnt
			]
		if is_instance_valid(_lbl_alchemy_buffs):
			_lbl_alchemy_buffs.text = "Torch-Oil: %d (%d chg, +%d%% sight) · Venom-Ward: %d chg · Ironbark Poise: +%d (%d beats)" % [
				int(prof.get("torch_oil_flasks", 0)),
				int(prof.get("oil_charges", 0)),
				sight_pct,
				int(prof.get("venom_ward_charges", 0)),
				int(prof.get("ironbark_poise_bonus_milli", 0)) / 1000,
				int(prof.get("ironbark_duel_beats_remaining", 0)),
			]
		if is_instance_valid(_lbl_alchemy_ledger):
			var minted: Array = prof.get("minted_alchemy_items", []) as Array
			if minted.is_empty():
				_lbl_alchemy_ledger.text = "No phials distilled yet. Use the brass alembic actions above."
			else:
				var lines: PackedStringArray = PackedStringArray()
				for m_v: Variant in minted:
					var md: Dictionary = m_v as Dictionary
					lines.append("• %s · %s · potency %d%% (%s)" % [
						String(md.get("label", "Phial")),
						String(md.get("item_id_hex", "0x0")),
						int(md.get("potency_milli", 0)) / 10,
						String(md.get("dominant_substance", "essence")),
					])
				_lbl_alchemy_ledger.text = "\n".join(lines)
		if is_instance_valid(_lbl_alchemy_triad_status):
			var tier_idx := clampi(int(prof.get("blessing_tier", 0)), 0, 3)
			var scholar_tag := "CRYPT SCHOLAR (+%dp)" % CRYPT_SCHOLAR_BONUS_PENCE if bool(prof.get("crypt_scholar_awarded", false)) else "%d/4 tablets read" % disc_list.size()
			var blade_tag := "Anointed (+20%% · %d hits)" % int(prof.get("anointed_strikes_remaining", 0)) if bool(prof.get("blade_anointed", false)) else "Unanointed"
			_lbl_alchemy_triad_status.text = "Sanctified Font: HP %d/%d · STAM %d/%d · Blade: %s\nDelver's Blessing: %s (%dp offered) · Crypt Lectern: %s" % [
				int(vitals["hp_milli"]) / 1000,
				int(vitals["max_hp_milli"]) / 1000,
				int(vitals["stamina_milli"]) / 1000,
				int(vitals["max_stamina_milli"]) / 1000,
				blade_tag,
				BLESSING_TIER_NAMES[tier_idx],
				int(prof.get("total_silver_offered_pence", 0)),
				scholar_tag,
			]

	elif active_station_id == "sanctified_font":
		var blessed := bool(prof.get("delvers_blessing_active", false))
		_update_status_pill(_pill_panel_status, "BLESSED T%d" % int(prof.get("blessing_tier", 0)) if blessed else "SPRING READY", blessed, false)
		var hp_i := int(vitals["hp_milli"]) / 1000
		var mhp_i := int(vitals["max_hp_milli"]) / 1000
		var st_i := int(vitals["stamina_milli"]) / 1000
		var mst_i := int(vitals["max_stamina_milli"]) / 1000
		var po_i := int(vitals["poise_milli"]) / 1000
		var mpo_i := int(vitals["max_poise_milli"]) / 1000
		if is_instance_valid(_lbl_font_vitals):
			_lbl_font_vitals.text = "HP %d/%d · STAMINA %d/%d · POISE %d/%d" % [hp_i, mhp_i, st_i, mst_i, po_i, mpo_i]
		if is_instance_valid(_bar_font_hp):
			_bar_font_hp.max_value = float(mhp_i)
			_bar_font_hp.value = float(hp_i)
		if is_instance_valid(_bar_font_stam):
			_bar_font_stam.max_value = float(mst_i)
			_bar_font_stam.value = float(st_i)
		if is_instance_valid(_lbl_font_sync_note):
			_lbl_font_sync_note.text = (
				ScreenWords.w("screen.alcove.spring_linked", {"count": int(prof.get("spring_drinks_count", 0))})
				if bool(vitals["linked_to_hazards_warden"]) else
				ScreenWords.w("screen.alcove.spring_alone", {"count": int(prof.get("spring_drinks_count", 0))})
			)
		if is_instance_valid(_lbl_font_blade_status):
			_lbl_font_blade_status.text = (
				"ANOINTED (+%d%% consecrated edge · %d strikes left)" % [
					int(prof.get("sanctified_edge_bonus_milli", 200)) / 10,
					int(prof.get("anointed_strikes_remaining", 0)),
				]
				if bool(prof.get("blade_anointed", false)) else
				"Unanointed — dip steel in the sapphire spring for +20% edge."
			)
		if is_instance_valid(_lbl_font_blessing_status):
			var tier_i := clampi(int(prof.get("blessing_tier", 0)), 0, 3)
			_lbl_font_blessing_status.text = "Blessing: %s\nPurse: %dp · Offered: %dp (%d coins)" % [
				BLESSING_TIER_NAMES[tier_i],
				int(prof.get("silver_purse_pence", 0)),
				int(prof.get("total_silver_offered_pence", 0)),
				int(prof.get("silver_offerings_count", 0)),
			]
		if is_instance_valid(_btn_offer_coin):
			_btn_offer_coin.disabled = int(prof.get("silver_purse_pence", 0)) < SILVER_OFFERING_PENCE

	else:
		var scholar_ok := bool(prof.get("crypt_scholar_awarded", false))
		_update_status_pill(_pill_panel_status, "CRYPT SCHOLAR" if scholar_ok else "CODEX %d/4" % disc_list.size(), scholar_ok, false)
		if is_instance_valid(_lbl_lectern_progress):
			_lbl_lectern_progress.text = "CARVED CRYPT LORE TABLETS: %d / %d DECIPHERED%s" % [
				disc_list.size(),
				TABLET_ORDER.size(),
				" · +%dp SCHOLAR VALOR" % CRYPT_SCHOLAR_BONUS_PENCE if scholar_ok else "",
			]
		_update_status_pill(_pill_scholar_badge, "✦ CRYPT SCHOLAR" if scholar_ok else "%d / 4 READ" % disc_list.size(), scholar_ok, false)

		for tid: String in TABLET_ORDER:
			var tb: Button = _tablet_buttons.get(tid, null) as Button
			if is_instance_valid(tb):
				var sp: Dictionary = TABLET_SPECS[tid]
				var is_read := disc_list.has(tid)
				tb.text = "%s%s. %s" % ["✓ " if is_read else "", String(sp["numeral"]), String(sp["title"]).to_upper()]
				_style_tab_button(tb, tid == active_tablet_id)

		var cur_sp: Dictionary = TABLET_SPECS.get(active_tablet_id, TABLET_SPECS[TABLET_ORDER[0]]) as Dictionary
		var cur_read := disc_list.has(active_tablet_id)
		if is_instance_valid(_lbl_tablet_title):
			_lbl_tablet_title.text = "%s. %s" % [String(cur_sp["numeral"]), String(cur_sp["title"]).to_upper()]
		if is_instance_valid(_lbl_tablet_subtitle):
			_lbl_tablet_subtitle.text = "%s · %s" % [
				String(cur_sp["subtitle"]).to_upper(),
				"DECIPHERED" if cur_read else "CLICK TABLET TO DECIPHER",
			]
		if is_instance_valid(_lbl_tablet_inscription):
			_lbl_tablet_inscription.text = String(cur_sp["inscription"]) if cur_read else "Weathered runes shimmer under tallow light — press the tablet button above to decipher its carved text."
		if is_instance_valid(_lbl_tablet_hint):
			_lbl_tablet_hint.text = String(cur_sp["tactical_hint"]) if cur_read else "Decipher all 4 tablets to earn the Crypt Scholar bonus (+%dp valor)." % CRYPT_SCHOLAR_BONUS_PENCE

	if is_instance_valid(_lbl_footer_meta):
		_lbl_footer_meta.text = ScreenWords.w("screen.alcove.footer")
	if is_instance_valid(_lbl_footer_receipt):
		_lbl_footer_receipt.text = String(prof.get("last_receipt_text", "Sanctuary Alcove ready."))
	if ModalCard.active():
		_present_card(prof, vitals, disc_list, sight_pct)


## The alcove's stations as the vault's interaction card (iron): what the place is, how you stand, and what you may do.
func _present_card(prof: Dictionary, vitals: Dictionary, read: Array, sight_pct: int) -> void:
	var facts: Array = []
	var choices: Array = []
	var title := ""
	var body := ""
	match active_station_id:
		"alchemy_bench":
			title = "The Still"
			body = "Brass, soot and a smell of resin. Somebody kept this place working long after the vault was shut."
			facts = [{"k": "Torch oil", "v": "%d flasks, light reaches %d%% further" % [int(prof.get("torch_oil_flasks", 0)), sight_pct]},
				{"k": "Antidote", "v": "%d doses" % int(prof.get("venom_ward_charges", 0))}, {"k": "Ironbark", "v": "%d blows of steadiness" % int(prof.get("ironbark_duel_beats_remaining", 0))}]
			choices = [{"id": "torch_oil_flask", "text": "Distil torch oil", "hint": "Your light will reach further in the dark"},
				{"id": "venom_ward_antidote", "text": "Brew an antidote", "hint": "Against the needle in the north floor"},
				{"id": "ironbark_tincture", "text": "Mix an ironbark tincture", "hint": "Steadies you against the Warden's blows"}]
		"sanctified_font":
			title = "The Spring"
			body = "Clear water, and cold enough to hurt. Coins lie on the bottom, some of them older than the kingdom."
			facts = [{"k": "Your health", "v": "%d of %d" % [int(vitals["hp_milli"]) / 1000, int(vitals["max_hp_milli"]) / 1000]},
				{"k": "Your blade", "v": "blessed for %d blows" % int(prof.get("anointed_strikes_remaining", 0)) if bool(prof.get("blade_anointed", false)) else "plain steel"},
				{"k": "Blessing", "v": BLESSING_TIER_NAMES[clampi(int(prof.get("blessing_tier", 0)), 0, 3)].get_slice(" (", 0)}]
			choices = [{"id": "drink", "text": "Drink", "hint": "It mends you"}, {"id": "anoint", "text": "Dip your blade", "hint": "The edge bites deeper for a while"},
				{"id": "offer", "text": "Give a silver coin", "hint": "The old custom, and the saints keep count",
					"enabled": int(prof.get("silver_purse_pence", 0)) >= SILVER_OFFERING_PENCE}]
		_:
			var sp: Dictionary = TABLET_SPECS.get(active_tablet_id, TABLET_SPECS[TABLET_ORDER[0]]) as Dictionary
			title = "The Carved Tablets"
			body = "%s\n\n%s" % [String(sp["title"]), String(sp["inscription"])] if read.has(active_tablet_id) \
				else "Four slabs of slate on a stone desk. The letters are worn, but a patient reader could have them."
			facts = [{"k": "You have read", "v": "%d of the four" % read.size()}]
			for tid: String in TABLET_ORDER:
				choices.append({"id": tid, "text": String((TABLET_SPECS[tid] as Dictionary)["title"]), "hint": "Read" if read.has(tid) else "Not read yet"})
	var last := String(prof.get("last_receipt_text", ""))
	if last.begins_with("Ready") or last.contains(" ready"):
		last = ""            # the system's own opening line, nothing that happened
	ModalCard.present(_panel_root, _main_panel, {"title": title, "subtitle": "The Sunken Vault", "body": body, "facts": facts, "choices": choices,
		"notice": {"title": "", "text": last} if last != "" else {}, "realm_material": "forge_iron"}, _on_card_choice, func() -> void: close_panel())  # theme-lint: ok (UI realm material id, ui_art.gd)


func _on_card_choice(id: String) -> void:
	match id:
		"drink": action_font_drink_spring(active_slot_id)
		"anoint": action_font_anoint_blade(active_slot_id)
		"offer": action_font_offer_silver_coin(active_slot_id)
		_:
			if RECIPE_SPECS.has(id):
				action_alchemy_brew(id, active_slot_id)
			elif TABLET_SPECS.has(id):
				action_decipher_tablet(id, active_slot_id)


# ==============================================================================
# Deterministic Mesh, Material & Upright Dark-Stone UI Helpers
# ==============================================================================

static func _horiz_dist(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return sqrt(dx * dx + dz * dz)


static func _mat_pbr(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _mat_glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col.lightened(0.18)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.22
	return m


static func _add_box(parent: Node3D, nm: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, nm: String, top_r: float, bot_r: float, h: float, segs: int, pos: Vector3, mat: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _make_card_panel(bg: Color, border: Color, pad_x: int, pad_y: int, radius: int, border_w: int) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.rotation = 0.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


static func _restyle_panel(pc: PanelContainer, bg: Color, border: Color) -> void:
	if not is_instance_valid(pc):
		return
	var sb := pc.get_theme_stylebox(&"panel") as StyleBoxFlat
	if sb != null:
		sb.bg_color = bg
		sb.border_color = border


func _make_label(text: String, px: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = text
	l.rotation = 0.0
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", px)
	l.add_theme_color_override(&"font_color", col)
	return l


func _make_status_pill(text: String, bg: Color, fg: Color, border: Color) -> PanelContainer:
	var pc := _make_card_panel(bg, border, 7, 3, 2, 1)
	var l := _make_label(text, 10, fg, _font_label)
	l.name = "PillLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


static func _update_status_pill(pill: PanelContainer, text: String, positive: bool, warning: bool = false) -> void:
	if not is_instance_valid(pill):
		return
	var bg := Color("#163628") if positive else (Color("#3b1c16") if warning else Color("#242420"))
	var border := Color("#54e89c") if positive else (Color("#cc643c") if warning else Color("#8a7440"))
	var fg := Color("#aefcd0") if positive else (Color("#ffbe94") if warning else Color("#ebd8a4"))
	_restyle_panel(pill, bg, border)
	var l := pill.get_node_or_null("PillLabel") as Label
	if l != null:
		l.text = text
		l.add_theme_color_override(&"font_color", fg)


func _make_vital_bar(fill_col: Color, max_v: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = max_v
	pb.value = max_v
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0.0, 11.0)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.rotation = 0.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#12191c")
	bg.border_color = Color("#3d4e50")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(2)
	pb.add_theme_stylebox_override(&"background", bg)
	pb.add_theme_stylebox_override(&"fill", fg)
	return pb


func _make_action_button(text: String, btn_name: String, primary: bool) -> Button:
	var b := Button.new()
	b.name = btn_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.rotation = 0.0
	if primary:
		b.theme_type_variation = &"PrimaryButton"
	b.add_theme_font_override(&"font", _font_label)
	b.add_theme_font_size_override(&"font_size", 10)
	_style_tab_button(b, primary)
	return b


static func _style_tab_button(b: Button, active: bool) -> void:
	if not is_instance_valid(b):
		return
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color("#1e4638") if active else Color("#182527")
	nsb.border_color = Color("#74ddb2") if active else Color("#6e827d")
	nsb.set_border_width_all(1)
	nsb.set_corner_radius_all(2)
	nsb.content_margin_left = 8
	nsb.content_margin_right = 8
	nsb.content_margin_top = 6
	nsb.content_margin_bottom = 6
	var hsb := nsb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color("#275c49") if active else Color("#233638")
	hsb.border_color = Color("#a4f8d2") if active else Color("#b8d2c6")
	var dsb := nsb.duplicate() as StyleBoxFlat
	dsb.bg_color = Color("#141a1c")
	dsb.border_color = Color("#3a4648")
	b.add_theme_stylebox_override(&"normal", nsb)
	b.add_theme_stylebox_override(&"hover", hsb)
	b.add_theme_stylebox_override(&"pressed", hsb)
	b.add_theme_stylebox_override(&"disabled", dsb)
	b.add_theme_color_override(&"font_color", Color("#f4f0e4"))
	b.add_theme_color_override(&"font_hover_color", Color("#ffffff"))
	b.add_theme_color_override(&"font_disabled_color", Color("#768280"))
