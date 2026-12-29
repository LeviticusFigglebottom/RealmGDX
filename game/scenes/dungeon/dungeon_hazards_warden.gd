class_name DungeonHazardsWarden
extends Node3D
## Wave 8B Live Interactive Sunken Vault Hazards, Braziers & Crypt Warden Module
## mounted inside `SunkenVaultDungeon` (`game/scenes/dungeon/dungeon.gd`), well clear of
## the Wave 7 Reliquary Altar at `(283, 196)`.
##
## Three interconnected subterranean gameplay pillars:
##   1. 4 Ignitable Sunken Braziers (`brazier_0`..`brazier_3`):
##        - Grounded wrought-iron fire-bowls on stepped ashlar stone plinths along the nave.
##        - Start cold & unlit; pressing `[E]` (`interact` / `shove` in fly mode) within 4.0 m
##          ignites the brazier with live warm orange `OmniLight3D` flicker, glowing ember core,
##          rising stylized ember cubes, verified `"matter_ignite"` audio cue, and updates vault
##          illumination (`lit_braziers / 4`) + tactical sightline bonus (`+15%` per lit brazier).
##   2. 3 Disarmable Pressure-Plate Vault Traps (`trap_0`..`trap_2`):
##        - Grounded carved stone floor plates with brass dart-slit trims on navigable flagstones.
##        - Backed live by `LockpickTrapStealthSim` (detection, multi-step disarm catches, salvage,
##          hazard receipts, verified 146-SFX cues, and per-slot isolated captions).
##        - Stepping directly onto an armed plate (`check_step_hazards(world_pos, slot_id)`) fires
##          a deterministic spring-dart telegraph + hazard strike receipt (with cooldown); pressing
##          `[E]` nearby opens an upright Dark-Stone Trap Disarm Overlay (`UiSkin` `"dark"`) with
##          Inspect Mechanism, Careful Tension Disarm, and Salvage Bronze Dart Parts.
##   3. The Vault Warden — Interactive Crypt Sentinel Duel (`vault_warden`):
##        - Grounded imposing 3D armoured stone-and-iron Crypt Sentinel standing guard on a stepped
##          basalt plinth (tower shield, towering halberd, glowing blue-amber visor).
##        - Backed live by `CombatFeelDirector` (per-slot isolated player vs Warden sparring slots,
##          telegraphed G-33 shape-glyph intent, Quick Slash, Heavy Overhead, Timed Parry, Sidestep
##          Dodge, Yield/Retreat, hit-stop/VFX/audio receipts, Warden's Iron Seal victory award,
##          and Reset Sparring Challenge for replay).
##
## Strict Architectural Guarantees:
##   - ZERO player singletons (all state keyed strictly by `slot_id: int`).
##   - ZERO raw keys (`KEY_*` / `MOUSE_BUTTON_*`) — canonical `InputMap` actions only.
##   - ZERO raw RNG — deterministic `DeterministicRng` (`RealmRng`) only.
##   - Lossless JSON-safe `$i64` `export_state_dict()` / `import_state_dict()` & 0-orphan teardown.

const ModalCard := preload("res://ui/kit/modal_card.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const DeterministicRng := preload("res://core/rng.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const GlowShadowsT := preload("res://scenes/dungeon/dungeon_glow_shadows.gd")

signal panel_opened(mode: String, target_id: String, slot_id: int)
signal panel_closed(slot_id: int)
signal brazier_ignited(brazier_id: String, slot_id: int, lit_count: int)
signal trap_triggered(trap_id: String, slot_id: int, receipt: Dictionary)
signal trap_disarmed(trap_id: String, slot_id: int, receipt: Dictionary)
signal warden_exchange_resolved(slot_id: int, receipt: Dictionary)
signal warden_defeated(slot_id: int, reward_record: Dictionary)

## Where there is a hero with a sword (VaultFight), the duel is fought: begin(slot) -> {ok}. The card then holds only the
## words before it. Unset (a panel shown without a hero), the card's own duel stands in.
var live_duel := Callable()
var live_words := Callable()             # (slot) -> {title, body, choices, prompt}: what he says on the card
var live_choice := Callable()            # (choice id, slot): any answer on it but "live" and "leave"
var plates_asleep := false             # he has bidden the plates in the floor be still: nobody fights him on a live trap
var live_posed := false                # the fight draws the statue now

const SCHEMA_FORMAT := "realm_dungeon_hazards_warden/1"
const SCHEMA_VERSION := 1
const DEFAULT_SEED := 8842884288428842
const MAX_SLOT_ID := 15
const WARDEN_COMBAT_SLOT_OFFSET := 100

const BRAZIER_INTERACT_REACH_M := 4.0
const TRAP_INTERACT_REACH_M := 3.2
const WARDEN_INTERACT_REACH_M := 3.6
const TRAP_STEP_RADIUS_M := 0.68
const TRAP_STEP_COOLDOWN_S := 2.5
const SIGHTLINE_BONUS_PER_BRAZIER_MILLI := 150
const BRONZE_SALVAGE_PENCE := 140
const IRON_SEAL_VALOR_PENCE := 450

const BRAZIER_ORDER: Array[String] = [
	"brazier_0",
	"brazier_1",
	"brazier_2",
	"brazier_3",
]

const TRAP_ORDER: Array[String] = [
	"trap_0",
	"trap_1",
	"trap_2",
]

## Default HALL voxel XZ coordinates (all verified on solid flagstones inside HALL 160..400 x 100..300,
## strictly >= 4.1 m away from Reliquary Altar (283, 196) and clear of pillars, doors & test spots).
const DEFAULT_BRAZIER_SPECS := {
	"brazier_0": {
		"label": "dungeon.hazards_warden.west_north_nave_brazier",
		"voxel_xz": Vector2i(210, 162),
	},
	"brazier_1": {
		"label": "dungeon.hazards_warden.west_south_nave_brazier",
		"voxel_xz": Vector2i(196, 252),
	},
	"brazier_2": {
		"label": "dungeon.hazards_warden.east_north_nave_brazier",
		"voxel_xz": Vector2i(362, 162),
	},
	"brazier_3": {
		"label": "dungeon.hazards_warden.east_south_nave_brazier",
		"voxel_xz": Vector2i(336, 276),
	},
}

const DEFAULT_TRAP_SPECS := {
	"trap_0": {
		"label": "dungeon.hazards_warden.west_nave_bronze_dart_plate",
		"trap_type": "tripwire_crossbow",
		"voxel_xz": Vector2i(228, 248),
	},
	"trap_1": {
		"label": "dungeon.hazards_warden.north_nave_venom_needle_plate",
		"trap_type": "poison_needle_catch",
		"voxel_xz": Vector2i(332, 152),
	},
	"trap_2": {
		"label": "dungeon.hazards_warden.east_nave_spring_latch_plate",
		"trap_type": "pressure_portcullis",
		"voxel_xz": Vector2i(364, 206),
	},
}

const DEFAULT_WARDEN_VOXEL_XZ := Vector2i(212, 222)
const WARDEN_ARC_ROTATION: Array[String] = [  # l10n: ok (the arcs of a blow, ids)
	"HIGH",
	"LEFT",
	"RIGHT",
	"THRUST",
	"UNBLOCKABLE_HEAVY",
]

var hazards_seed: int = DEFAULT_SEED
var active_slot_id: int = 0
var elapsed_s: float = 0.0
var is_panel_open: bool = false
var active_panel_mode: String = "none"       # "none" | "trap" | "warden"
var active_trap_id: String = "trap_0"
var collision_enabled: bool = true

var stealth_sim: LockpickTrapStealthSim = null
var combat_director: CombatFeelDirector = null

var _is_setup: bool = false
var _torn_down: bool = false
var _owns_sound_bank: bool = false
var _sound_bank: SoundBank = null
var _dungeon_audio: DungeonAudio = null
var _slot_caption_strips: Dictionary = {}    # int slot_id -> CaptionStrip
var _owned_caption_strips: Array[CaptionStrip] = []

# Authoritative world anchor positions (grounded on solid voxel floor cells)
var _brazier_positions: Dictionary = {}      # String brazier_id -> Vector3
var _brazier_voxels: Dictionary = {}         # String brazier_id -> Vector2i
var _trap_positions: Dictionary = {}         # String trap_id -> Vector3
var _trap_voxels: Dictionary = {}            # String trap_id -> Vector2i
var _warden_position: Vector3 = Vector3.ZERO
var _warden_voxel: Vector2i = DEFAULT_WARDEN_VOXEL_XZ

# Authoritative gameplay state
var _braziers: Dictionary = {}               # String brazier_id -> Dictionary
var _traps: Dictionary = {}                  # String trap_id -> Dictionary
var _slot_profiles: Dictionary = {}          # int slot_id -> Dictionary
var _warden_duels: Dictionary = {}           # int slot_id -> Dictionary
var _audio_receipts: Array[Dictionary] = []

# 3D scene handles
var _world_root: Node3D = null
var _brazier_nodes: Dictionary = {}          # String -> Dictionary{root, light, ember_mat, flames, motes}
var _trap_nodes: Dictionary = {}             # String -> Dictionary{root, plate, status_mat, dart_nodes, flash_light}
var _warden_root: Node3D = null
var _warden_body_pivot: Node3D = null
var _warden_visor_mat: StandardMaterial3D = null
var _warden_visor_light: OmniLight3D = null
var _warden_weapon_arm: Node3D = null
var _warden_shield_arm: Node3D = null
var _warden_shield: Node3D             # held, so the baker leaves it a part of its own: it falls from his arm
var _warden_seal_ring: MeshInstance3D = null

# Upright Dark-Stone UiSkin Overlay handles (`CanvasLayer`)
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

# Shared Header & Tactical Strip labels
var _lbl_panel_title: Label = null
var _lbl_panel_subtitle: Label = null
var _pill_panel_status: PanelContainer = null
var _lbl_brazier_strip: Label = null
var _lbl_sightline_strip: Label = null
var _lbl_salvage_strip: Label = null

# Trap Disarm View handles
var _trap_view_box: VBoxContainer = null
var _lbl_trap_name: Label = null
var _lbl_trap_meta: Label = null
var _lbl_trap_detail: Label = null
var _pill_trap_glyph: PanelContainer = null
var _btn_trap_inspect: Button = null
var _btn_trap_disarm: Button = null
var _btn_trap_salvage: Button = null

# Vault Warden Duel View handles
var _warden_view_box: VBoxContainer = null
var _lbl_player_vitals: Label = null
var _lbl_player_status: Label = null
var _bar_player_hp: ProgressBar = null
var _bar_player_stam: ProgressBar = null
var _lbl_warden_vitals: Label = null
var _lbl_warden_status: Label = null
var _bar_warden_hp: ProgressBar = null
var _bar_warden_poise: ProgressBar = null
var _intent_banner_panel: PanelContainer = null
var _lbl_intent_title: Label = null
var _lbl_intent_detail: Label = null
var _lbl_seal_banner: Label = null
var _lbl_duel_log_body: Label = null
var _lbl_vault_overview_body: Label = null
var _btn_duel_quick: Button = null
var _btn_duel_heavy: Button = null
var _btn_duel_parry: Button = null
var _btn_duel_dodge: Button = null
var _btn_duel_yield: Button = null
var _btn_duel_reset: Button = null

# Shared Telemetry Footer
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
	p_collision_enabled: bool = true
) -> Dictionary:
	if _is_setup:
		prepare_for_teardown()

	_torn_down = false
	hazards_seed = p_seed
	elapsed_s = 0.0
	active_slot_id = 0
	is_panel_open = false
	active_panel_mode = "none"
	active_trap_id = "trap_0"
	collision_enabled = p_collision_enabled
	_audio_receipts.clear()
	_slot_profiles.clear()
	_warden_duels.clear()
	_braziers.clear()
	_traps.clear()

	_parse_placements(placements)

	stealth_sim = LockpickTrapStealthSim.new(hazards_seed + 101, 140)
	combat_director = CombatFeelDirector.new(hazards_seed + 202)

	_dungeon_audio = p_dungeon_audio
	_setup_audio_bank(p_sound_bank)

	# Initialize 4 Sunken Braziers (all start cold & unlit)
	for bid: String in BRAZIER_ORDER:
		var spec: Dictionary = ScreenWords.said(DEFAULT_BRAZIER_SPECS[bid])
		var wpos: Vector3 = _brazier_positions[bid]
		_braziers[bid] = {
			"brazier_id": bid,
			"label": String(spec["label"]),
			"lit": false,
			"lit_by_slot": -1,
			"ignite_count": 0,
		}
		stealth_sim.add_torch_light(
			bid,
			int(roundf(wpos.x * 1000.0)),
			int(roundf(wpos.z * 1000.0)),
			6500,
			880,
			false
		)

	# Initialize 3 Disarmable Pressure-Plate Vault Traps backed live by LockpickTrapStealthSim
	for tid: String in TRAP_ORDER:
		var tspec: Dictionary = ScreenWords.said(DEFAULT_TRAP_SPECS[tid])
		var tpos: Vector3 = _trap_positions[tid]
		var ttype := String(tspec["trap_type"])
		stealth_sim.add_trap(
			tid,
			ttype,
			int(roundf(tpos.x * 1000.0)),
			int(roundf(tpos.z * 1000.0))
		)
		_traps[tid] = {
			"trap_id": tid,
			"label": String(tspec["label"]),
			"trap_type": ttype,
			"state": "armed",             # "armed" | "triggered" | "disarmed"
			"inspected_by_slots": [],
			"disarmed_by_slot": -1,
			"parts_salvaged": false,
			"parts_salvaged_by_slot": -1,
			"times_triggered": 0,
			"cooldown_remaining_s": 0.0,
			"flash_timer_s": 0.0,
			"last_hazard_receipt": {},
		}

	_build_3d_world_props()
	_build_overlay_ui()
	register_slot(0, {"actor_name": ScreenWords.w("dungeon.hazards_warden.delver_slot_0")})
	ensure_slot_caption_strip(0)

	_sync_all_3d_visuals()
	_refresh_overlay_ui()
	step_visuals(0.05)

	_is_setup = true
	return {
		"ok": true,
		"braziers": BRAZIER_ORDER.size(),
		"traps": TRAP_ORDER.size(),
		"warden_position": _warden_position,
		"stealth_catalog": stealth_sim.catalog_count(),
		"combat_catalog": combat_director.catalog_count(),
	}


func _parse_placements(placements: Dictionary) -> void:
	_brazier_positions.clear()
	_brazier_voxels.clear()
	_trap_positions.clear()
	_trap_voxels.clear()

	var b_map: Dictionary = placements.get("braziers", {}) as Dictionary
	var b_vox: Dictionary = placements.get("brazier_voxels", {}) as Dictionary
	for bid: String in BRAZIER_ORDER:
		_brazier_positions[bid] = b_map.get(bid, Vector3.ZERO) as Vector3
		var dv: Vector2i = (ScreenWords.said(DEFAULT_BRAZIER_SPECS[bid]) as Dictionary)["voxel_xz"] as Vector2i
		_brazier_voxels[bid] = b_vox.get(bid, dv) as Vector2i

	var t_map: Dictionary = placements.get("traps", {}) as Dictionary
	var t_vox: Dictionary = placements.get("trap_voxels", {}) as Dictionary
	for tid: String in TRAP_ORDER:
		_trap_positions[tid] = t_map.get(tid, Vector3.ZERO) as Vector3
		var tv: Vector2i = (ScreenWords.said(DEFAULT_TRAP_SPECS[tid]) as Dictionary)["voxel_xz"] as Vector2i
		_trap_voxels[tid] = t_vox.get(tid, tv) as Vector2i

	_warden_position = placements.get("warden", Vector3.ZERO) as Vector3
	_warden_voxel = placements.get("warden_voxel", DEFAULT_WARDEN_VOXEL_XZ) as Vector2i


func _setup_audio_bank(external_bank: SoundBank) -> void:
	var was_master_muted := AudioServer.is_bus_mute(0)
	if external_bank != null and is_instance_valid(external_bank):
		_sound_bank = external_bank
		_owns_sound_bank = false
	else:
		var bank := SoundBank.new()
		bank.name = "HazardsWardenSoundBank"
		bank.pool_3d_size = 6
		bank.pool_ui_size = 4
		add_child(bank)
		bank.setup()
		_sound_bank = bank
		_owns_sound_bank = true
	if was_master_muted:
		AudioServer.set_bus_mute(0, true)
	if stealth_sim != null and is_instance_valid(_sound_bank):
		stealth_sim.attach_sound_bank(_sound_bank)
	if combat_director != null and is_instance_valid(_sound_bank):
		combat_director.attach_sound_bank(_sound_bank)


func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_is_setup = false
	is_panel_open = false
	active_panel_mode = "none"
	set_process(false)

	if stealth_sim != null:
		stealth_sim.detach_audio()
	if combat_director != null:
		combat_director.detach_audio()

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
	_dungeon_audio = null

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
	_brazier_nodes.clear()
	_trap_nodes.clear()
	_warden_root = null
	_warden_body_pivot = null
	_warden_visor_mat = null
	_warden_visor_light = null
	_warden_weapon_arm = null
	_warden_shield_arm = null
	_warden_seal_ring = null

	_lbl_panel_title = null
	_lbl_panel_subtitle = null
	_pill_panel_status = null
	_lbl_brazier_strip = null
	_lbl_sightline_strip = null
	_lbl_salvage_strip = null
	_trap_view_box = null
	_lbl_trap_name = null
	_lbl_trap_meta = null
	_lbl_trap_detail = null
	_pill_trap_glyph = null
	_btn_trap_inspect = null
	_btn_trap_disarm = null
	_btn_trap_salvage = null
	_warden_view_box = null
	_lbl_player_vitals = null
	_lbl_player_status = null
	_bar_player_hp = null
	_bar_player_stam = null
	_lbl_warden_vitals = null
	_lbl_warden_status = null
	_bar_warden_hp = null
	_bar_warden_poise = null
	_intent_banner_panel = null
	_lbl_intent_title = null
	_lbl_intent_detail = null
	_lbl_seal_banner = null
	_lbl_duel_log_body = null
	_lbl_vault_overview_body = null
	_btn_duel_quick = null
	_btn_duel_heavy = null
	_btn_duel_parry = null
	_btn_duel_dodge = null
	_btn_duel_yield = null
	_btn_duel_reset = null
	_lbl_footer_meta = null
	_lbl_footer_receipt = null


# ==============================================================================
# Multi-Slot Registration & Per-Slot CaptionStrip Isolation (Zero Singletons)
# ==============================================================================

func register_slot(slot_id: int, opts: Dictionary = {}) -> Dictionary:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	var actor_name := String(opts.get("actor_name", ScreenWords.w("dungeon.hazards_warden.delver_slot", {"sid": sid}))).strip_edges()
	if actor_name == "":
		actor_name = ScreenWords.w("dungeon.hazards_warden.delver_slot", {"sid": sid})

	# A slot registered again with a name given (the vault, once its hero is known) takes that name.
	if _slot_profiles.has(sid) and opts.has("actor_name") and actor_name != "":
		(_slot_profiles[sid] as Dictionary)["actor_name"] = actor_name
	if not _slot_profiles.has(sid):
		_slot_profiles[sid] = {
			"slot_id": sid,
			"actor_name": actor_name,
			"braziers_lit_count": 0,
			"traps_disarmed_count": 0,
			"traps_triggered_count": 0,
			"bronze_dart_parts": 0,
			"salvage_pence": 0,
			"iron_seal_awarded": false,
			"warden_victories": 0,
			"last_receipt_text": ScreenWords.w("dungeon.hazards_warden.ready_in_the_sunken_vault_nave"),
		}
	elif opts.has("actor_name"):
		(_slot_profiles[sid] as Dictionary)["actor_name"] = actor_name
	# (a bare re-registration, register_slot(sid), keeps the name it has; it used to put "Delver Slot N" back)
	actor_name = String((_slot_profiles[sid] as Dictionary)["actor_name"])
	if stealth_sim != null and opts.has("actor_name"):
		stealth_sim.set_display_name(sid, actor_name)

	if stealth_sim != null and stealth_sim.get_slot_state(sid).is_empty():
		var wpos := _warden_position
		stealth_sim.register_slot(sid, {
			"display_name": actor_name,
			"pos_x_mm": int(roundf(wpos.x * 1000.0)),
			"pos_z_mm": int(roundf(wpos.z * 1000.0)),
			"trap_disarm_skill_milli": int(opts.get("trap_disarm_skill_milli", 700)),
			"perception_milli": int(opts.get("perception_milli", 740)),
			"gore_level": String(opts.get("gore_level", "reduced")),
			"colour_blind_cues": String(opts.get("colour_blind_cues", "high_contrast_symbols")),
		})

	if combat_director != null:
		var w_slot := _warden_combat_slot(sid)
		if not combat_director.has_slot(sid):
			combat_director.register_slot(sid, {
				"display_name": actor_name,
				"weapon_family": "blade",
				"armour_material": "mail",
				"shield_material": "plate",
				"body_plan": "humanoid",
				"max_hp_milli": 100000,
				"max_stamina_milli": 100000,
				"max_poise_milli": 60000,
				"pos_x_mm": int(roundf((_warden_position.x + 1.4) * 1000.0)),
				"pos_z_mm": int(roundf((_warden_position.z + 1.4) * 1000.0)),
				"colour_blind_cues": String(opts.get("colour_blind_cues", "high_contrast_symbols")),
				"gore_level": String(opts.get("gore_level", "reduced")),
			})
		if not combat_director.has_slot(w_slot):
			combat_director.register_slot(w_slot, {
				"display_name": ScreenWords.w("dungeon.hazards_warden.vault_warden"),
				"weapon_family": "polearm",
				"armour_material": "stone",
				"shield_material": "plate",
				"body_plan": "construct",
				"max_hp_milli": 120000,
				"max_stamina_milli": 120000,
				"max_poise_milli": 55000,
				"pos_x_mm": int(roundf(_warden_position.x * 1000.0)),
				"pos_z_mm": int(roundf(_warden_position.z * 1000.0)),
				"colour_blind_cues": "high_contrast_symbols",
				"gore_level": "off",
			})

	if not _warden_duels.has(sid):
		_warden_duels[sid] = {
			"slot_id": sid,
			"warden_combat_slot": _warden_combat_slot(sid),
			"status": "active",               # "active" | "victory" | "defeat" | "retreated"
			"turn_index": 0,
			"next_warden_arc": "HIGH",
			"perfect_parries": 0,
			"dodges_landed": 0,
			"ripostes_landed": 0,
			"last_action": "none",
			"last_outcome": ScreenWords.w("dungeon.hazards_warden.ready"),
			"last_hitstop_ticks": 0,
			"last_audio_cue": "",
			"last_summary": ScreenWords.w("dungeon.hazards_warden.vault_warden_lowers_his_halberd"),
			"exchange_log": [],
		}
		_prime_warden_telegraph(sid)

	if _is_setup:
		_refresh_overlay_ui()
	return {"ok": true, "slot_id": sid, "actor_name": actor_name}


static func _warden_combat_slot(slot_id: int) -> int:
	return WARDEN_COMBAT_SLOT_OFFSET + clampi(slot_id, 0, MAX_SLOT_ID)


func ensure_slot_caption_strip(slot_id: int, parent_override: Node = null) -> CaptionStrip:
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if _slot_caption_strips.has(sid) and is_instance_valid(_slot_caption_strips[sid]):
		return _slot_caption_strips[sid] as CaptionStrip

	var strip := CaptionStrip.new()
	strip.name = "HazardsCaptionStrip_Slot%d" % sid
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
	if stealth_sim != null:
		stealth_sim.attach_caption_strip(sid, strip)
	if combat_director != null:
		combat_director.attach_caption_strip(sid, strip)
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


# ==============================================================================
# Pillar 1: 4 Ignitable Sunken Braziers (`brazier_0`..`brazier_3`)
# ==============================================================================

func get_lit_brazier_count() -> int:
	var n := 0
	for bid: String in BRAZIER_ORDER:
		if bool((_braziers.get(bid, {}) as Dictionary).get("lit", false)):
			n += 1
	return n


func get_sightline_bonus_milli() -> int:
	return get_lit_brazier_count() * SIGHTLINE_BONUS_PER_BRAZIER_MILLI


func is_brazier_lit(brazier_id: String) -> bool:
	return bool((_braziers.get(brazier_id, {}) as Dictionary).get("lit", false))


func get_brazier_position(brazier_id: String) -> Vector3:
	return _brazier_positions.get(brazier_id, Vector3.ZERO) as Vector3


func get_brazier_light_energy(brazier_id: String) -> float:
	if not _brazier_nodes.has(brazier_id):
		return 0.0
	var bn: Dictionary = _brazier_nodes[brazier_id]
	var lt: OmniLight3D = bn.get("light", null) as OmniLight3D
	if lt != null and is_instance_valid(lt):
		return lt.light_energy
	return 0.0


func get_brazier_state(brazier_id: String) -> Dictionary:
	if not _braziers.has(brazier_id):
		return {}
	var rec: Dictionary = (_braziers[brazier_id] as Dictionary).duplicate(true)
	rec["world_position"] = _brazier_positions.get(brazier_id, Vector3.ZERO)
	rec["voxel_xz"] = _brazier_voxels.get(brazier_id, Vector2i.ZERO)
	rec["light_energy"] = snappedf(get_brazier_light_energy(brazier_id), 0.001)
	return rec


func ignite_brazier(brazier_id: String, slot_id: int = 0) -> Dictionary:
	if not _braziers.has(brazier_id):
		return {"ok": false, "error": "unknown_brazier", "brazier_id": brazier_id}
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var b: Dictionary = _braziers[brazier_id]
	if bool(b["lit"]):
		return {
			"ok": true,
			"brazier_id": brazier_id,
			"lit": true,
			"already_lit": true,
			"lit_braziers": get_lit_brazier_count(),
			"total_braziers": BRAZIER_ORDER.size(),
			"sightline_bonus_milli": get_sightline_bonus_milli(),
			"light_energy": get_brazier_light_energy(brazier_id),
		}

	b["lit"] = true
	b["lit_by_slot"] = sid
	b["ignite_count"] = int(b["ignite_count"]) + 1

	var prof: Dictionary = _slot_profiles[sid]
	prof["braziers_lit_count"] = int(prof["braziers_lit_count"]) + 1

	var wpos: Vector3 = _brazier_positions[brazier_id]
	if stealth_sim != null:
		stealth_sim.add_torch_light(
			brazier_id,
			int(roundf(wpos.x * 1000.0)),
			int(roundf(wpos.z * 1000.0)),
			6500,
			880,
			true
		)

	var lit_now := get_lit_brazier_count()
	var cap_txt := ScreenWords.w("dungeon.hazards_warden.the_brazier_takes", {"lit_now": (ScreenWords.w("dungeon.hazards_warden.all_four_burn_and_the_hall_lies") if lit_now >= BRAZIER_ORDER.size() else ScreenWords.w("dungeon.hazards_warden.the_dark_draws_back_of_burn", {"lit_now": int(lit_now), "brazier_order": BRAZIER_ORDER.size()}))})
	prof["last_receipt_text"] = cap_txt

	var au := _play_3d_cue(&"matter_ignite", wpos + Vector3(0.0, 1.0, 0.0), sid, cap_txt, ScreenWords.w("dungeon.hazards_warden.vault_brazier"))
	_sync_brazier_visual(brazier_id)
	_refresh_overlay_ui()
	brazier_ignited.emit(brazier_id, sid, lit_now)
	return {
		"ok": true,
		"brazier_id": brazier_id,
		"lit": true,
		"already_lit": false,
		"lit_braziers": lit_now,
		"total_braziers": BRAZIER_ORDER.size(),
		"sightline_bonus_milli": get_sightline_bonus_milli(),
		"light_energy": get_brazier_light_energy(brazier_id),
		"audio_cue": String(au.get("cue_id", "matter_ignite")),
		"caption": cap_txt,
	}


# ==============================================================================
# Pillar 2: 3 Disarmable Pressure-Plate Vault Traps (`trap_0`..`trap_2`)
# ==============================================================================

func get_trap_position(trap_id: String) -> Vector3:
	return _trap_positions.get(trap_id, Vector3.ZERO) as Vector3


func get_trap_state(trap_id: String) -> Dictionary:
	if not _traps.has(trap_id):
		return {}
	var rec: Dictionary = (_traps[trap_id] as Dictionary).duplicate(true)
	rec["world_position"] = _trap_positions.get(trap_id, Vector3.ZERO)
	rec["voxel_xz"] = _trap_voxels.get(trap_id, Vector2i.ZERO)
	if stealth_sim != null:
		var sim_t := stealth_sim.get_trap_state(trap_id)
		rec["sim_state"] = String(sim_t.get("state", rec["state"]))
		rec["steps_required"] = int(sim_t.get("steps_required", 2))
		rec["steps_done_by_slot"] = (sim_t.get("steps_done_by_slot", {}) as Dictionary).duplicate(true)
	return rec


func check_step_hazards(world_pos: Vector3, slot_id: int = 0) -> Dictionary:
	if not _is_setup or _torn_down:
		return {"ok": true, "triggered": false, "reason": "not_ready"}
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)

	if plates_asleep:
		return {"ok": true, "triggered": false, "reason": "asleep"}
	for tid: String in TRAP_ORDER:
		var tpos: Vector3 = _trap_positions[tid]
		var dx := world_pos.x - tpos.x
		var dz := world_pos.z - tpos.z
		var dist_xz := sqrt(dx * dx + dz * dz)
		var dy := absf(world_pos.y - tpos.y)
		if dist_xz > TRAP_STEP_RADIUS_M or dy > 1.3:
			continue

		var tr: Dictionary = _traps[tid]
		var st := String(tr["state"])
		if st == "disarmed":
			return {"ok": true, "triggered": false, "trap_id": tid, "reason": "disarmed"}
		if float(tr["cooldown_remaining_s"]) > 0.0:
			return {
				"ok": true,
				"triggered": false,
				"trap_id": tid,
				"reason": "cooldown",
				"cooldown_remaining_s": snappedf(float(tr["cooldown_remaining_s"]), 0.01),
			}

		# Armed pressure plate stepped on -> fire deterministic spring-dart telegraph + LockpickTrapStealthSim strike!
		stealth_sim.set_slot_position_and_stance(
			sid,
			int(roundf(world_pos.x * 1000.0)),
			int(roundf(world_pos.z * 1000.0)),
			"walk",
			"cobblestone"
		)
		var was_muted := AudioServer.is_bus_mute(0)
		var sim_res := stealth_sim.trigger_trap(sid, tid, "pressure_plate_step")
		if was_muted:
			AudioServer.set_bus_mute(0, true)

		tr["state"] = "triggered"
		tr["times_triggered"] = int(tr["times_triggered"]) + 1
		tr["cooldown_remaining_s"] = TRAP_STEP_COOLDOWN_S
		tr["flash_timer_s"] = 0.75

		var receipt := {
			"ok": true,
			"triggered": true,
			"trap_id": tid,
			"trap_label": String(tr["label"]),
			"trap_type": String(tr["trap_type"]),
			"slot_id": sid,
			"telegraph": "SPRING_DART_SNAP",
			"damage_milli": int(sim_res.get("damage_milli", 22000)),
			"cooldown_s": TRAP_STEP_COOLDOWN_S,
			"trigger_cue": String(sim_res.get("trigger_cue", "wpn_ranged_release")),
			"matter_hazard": (sim_res.get("matter_hazard", {}) as Dictionary).duplicate(true),
			"caption_text": String(sim_res.get("caption_text", ScreenWords.w("dungeon.hazards_warden.pressure_plate_snaps_loose"))),
			"times_triggered": int(tr["times_triggered"]),
		}
		tr["last_hazard_receipt"] = receipt.duplicate(true)

		var prof: Dictionary = _slot_profiles[sid]
		prof["traps_triggered_count"] = int(prof["traps_triggered_count"]) + 1
		prof["last_receipt_text"] = String(receipt["caption_text"])

		_record_audio_receipt(sid, String(receipt["trigger_cue"]), "trap_step_strike")
		_sync_trap_visual(tid)
		_refresh_overlay_ui()
		trap_triggered.emit(tid, sid, receipt)
		return receipt

	return {"ok": true, "triggered": false, "reason": "clear"}


func action_trap_inspect(trap_id: String, slot_id: int = -1) -> Dictionary:
	var tid := trap_id if _traps.has(trap_id) else active_trap_id
	if not _traps.has(tid):
		return {"ok": false, "error": "unknown_trap"}
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var tr: Dictionary = _traps[tid]
	var tpos: Vector3 = _trap_positions[tid]

	# If spring plate cooled down or was waiting on re-cock while inspected, ensure sim state matches
	if String(tr["state"]) == "triggered" and float(tr["cooldown_remaining_s"]) <= 0.0:
		_rearm_trap_in_sim(tid)

	stealth_sim.set_slot_position_and_stance(
		sid,
		int(roundf((tpos.x + 0.8) * 1000.0)),
		int(roundf((tpos.z + 0.8) * 1000.0)),
		"crouch_creep",
		"cobblestone"
	)
	var was_muted := AudioServer.is_bus_mute(0)
	var det := stealth_sim.detect_trap(sid, tid)
	if was_muted:
		AudioServer.set_bus_mute(0, true)

	var inspected: Array = tr["inspected_by_slots"]
	if not inspected.has(sid):
		inspected.append(sid)
		inspected.sort()

	var sim_t := stealth_sim.get_trap_state(tid)
	var sp: Dictionary = LockpickTrapStealthSim.TRAP_SPECS[String(tr["trap_type"])]
	var bonus_pct := get_sightline_bonus_milli() / 10
	var prof: Dictionary = _slot_profiles[sid]
	prof["last_receipt_text"] = ScreenWords.w("dungeon.hazards_warden.you_kneel_to_the_plate_and_find")
	_record_audio_receipt(sid, "ui_notice_chime", "trap_inspect")
	_refresh_overlay_ui()
	return {
		"ok": true,
		"trap_id": tid,
		"trap_type": String(tr["trap_type"]),
		"state": String(tr["state"]),
		"detected": bool(det.get("detected", false)) or String(tr["state"]) != "armed",
		"effective_range_mm": int(det.get("effective_range_mm", 0)),
		"steps_required": int(sim_t.get("steps_required", int(sp["steps_required"]))),
		"disarm_dc_milli": int(sp["disarm_dc_milli"]),
		"sightline_bonus_milli": get_sightline_bonus_milli(),
	}


func action_trap_disarm_step(trap_id: String, slot_id: int = -1, opts: Dictionary = {}) -> Dictionary:
	var tid := trap_id if _traps.has(trap_id) else active_trap_id
	if not _traps.has(tid):
		return {"ok": false, "error": "unknown_trap"}
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var tr: Dictionary = _traps[tid]
	if String(tr["state"]) == "disarmed":
		return {"ok": true, "outcome": "ALREADY_DISARMED", "trap_id": tid, "state": "disarmed"}

	# Re-cock spring plate in stealth_sim if player approaches a previously tripped plate to disarm it
	if String(tr["state"]) == "triggered":
		_rearm_trap_in_sim(tid)

	var tool_bonus := int(opts.get("tool_bonus_milli", 160 + get_lit_brazier_count() * 40))
	var call_opts := opts.duplicate(true)
	call_opts["tool_bonus_milli"] = tool_bonus

	var was_muted := AudioServer.is_bus_mute(0)
	var res := stealth_sim.attempt_trap_disarm_step(sid, tid, call_opts)
	if was_muted:
		AudioServer.set_bus_mute(0, true)

	var prof: Dictionary = _slot_profiles[sid]
	var outcome := String(res.get("outcome", ""))
	if outcome == "DISARMED_SALVAGED":
		tr["state"] = "disarmed"
		tr["disarmed_by_slot"] = sid
		tr["cooldown_remaining_s"] = 0.0
		prof["traps_disarmed_count"] = int(prof["traps_disarmed_count"]) + 1
		prof["last_receipt_text"] = ScreenWords.w("dungeon.hazards_warden.the_plate_settles_dead_you_keep")
		_record_audio_receipt(sid, "ui_panel_open", "trap_disarmed")
		_sync_trap_visual(tid)
		_refresh_overlay_ui()
		trap_disarmed.emit(tid, sid, res)
	elif outcome == "DISARM_STEP":
		prof["last_receipt_text"] = ScreenWords.w("dungeon.hazards_warden.a_catch_lets_go_under_your")
		_record_audio_receipt(sid, "ui_click", "trap_disarm_step")
		_refresh_overlay_ui()
	elif outcome == "TRAP_TRIGGERED":
		tr["state"] = "triggered"
		tr["times_triggered"] = int(tr["times_triggered"]) + 1
		tr["cooldown_remaining_s"] = TRAP_STEP_COOLDOWN_S
		tr["flash_timer_s"] = 0.75
		prof["traps_triggered_count"] = int(prof["traps_triggered_count"]) + 1
		prof["last_receipt_text"] = ScreenWords.w("dungeon.hazards_warden.your_hand_slips_and_the_spring")
		_record_audio_receipt(sid, String(res.get("trigger_cue", "wpn_ranged_release")), "trap_misfire")
		_sync_trap_visual(tid)
		_refresh_overlay_ui()
	return res


func action_trap_salvage(trap_id: String, slot_id: int = -1) -> Dictionary:
	var tid := trap_id if _traps.has(trap_id) else active_trap_id
	if not _traps.has(tid):
		return {"ok": false, "error": "unknown_trap"}
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var tr: Dictionary = _traps[tid]
	if String(tr["state"]) != "disarmed":
		return {"ok": false, "error": "trap_must_be_disarmed_first", "trap_id": tid, "state": String(tr["state"])}
	if bool(tr["parts_salvaged"]):
		return {
			"ok": true,
			"already_salvaged": true,
			"trap_id": tid,
			"bronze_dart_parts": int((_slot_profiles[sid] as Dictionary)["bronze_dart_parts"]),
			"salvage_pence": int((_slot_profiles[sid] as Dictionary)["salvage_pence"]),
		}

	tr["parts_salvaged"] = true
	tr["parts_salvaged_by_slot"] = sid
	var prof: Dictionary = _slot_profiles[sid]
	prof["bronze_dart_parts"] = int(prof["bronze_dart_parts"]) + 2
	prof["salvage_pence"] = int(prof["salvage_pence"]) + BRONZE_SALVAGE_PENCE
	var cap_txt := ScreenWords.w("dungeon.hazards_warden.you_take_the_bronze_out_of_the", {"money": VoiceWords.money(BRONZE_SALVAGE_PENCE)})
	prof["last_receipt_text"] = cap_txt
	_play_ui_cue(&"ui_coin_clink", sid, cap_txt, ScreenWords.w("dungeon.hazards_warden.trap_salvage"))
	_refresh_overlay_ui()
	return {
		"ok": true,
		"already_salvaged": false,
		"trap_id": tid,
		"parts_added": 2,
		"pence_added": BRONZE_SALVAGE_PENCE,
		"bronze_dart_parts": int(prof["bronze_dart_parts"]),
		"salvage_pence": int(prof["salvage_pence"]),
	}


func _rearm_trap_in_sim(trap_id: String) -> void:
	if not _traps.has(trap_id) or stealth_sim == null:
		return
	var tr: Dictionary = _traps[trap_id]
	if String(tr["state"]) == "disarmed":
		return
	var tpos: Vector3 = _trap_positions[trap_id]
	stealth_sim.add_trap(
		trap_id,
		String(tr["trap_type"]),
		int(roundf(tpos.x * 1000.0)),
		int(roundf(tpos.z * 1000.0))
	)
	tr["state"] = "armed"
	tr["cooldown_remaining_s"] = 0.0
	_sync_trap_visual(trap_id)


# ==============================================================================
# Pillar 3: The Vault Warden — Interactive Crypt Sentinel Duel (`vault_warden`)
# ==============================================================================

func get_warden_position() -> Vector3:
	return _warden_position


func get_warden_duel_state(slot_id: int = -1) -> Dictionary:
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _warden_duels.has(sid):
		register_slot(sid)
	var duel: Dictionary = (_warden_duels[sid] as Dictionary).duplicate(true)
	var w_slot := _warden_combat_slot(sid)
	var p_st := combat_director.get_slot_state(sid) if combat_director != null else {}
	var w_st := combat_director.get_slot_state(w_slot) if combat_director != null else {}
	var tel := combat_director.get_telegraph_hud_descriptor(w_slot, sid) if combat_director != null else {}
	var prof: Dictionary = _slot_profiles.get(sid, {})
	duel["player_hp_milli"] = int(p_st.get("hp_milli", 100000))
	duel["player_max_hp_milli"] = int(p_st.get("max_hp_milli", 100000))
	duel["player_stamina_milli"] = int(p_st.get("stamina_milli", 100000))
	duel["player_max_stamina_milli"] = int(p_st.get("max_stamina_milli", 100000))
	duel["player_riposte_ready"] = int(p_st.get("riposte_window_ticks", 0)) > 0 or bool(w_st.get("exposed_riposte", false))
	duel["warden_hp_milli"] = int(w_st.get("hp_milli", 120000))
	duel["warden_max_hp_milli"] = int(w_st.get("max_hp_milli", 120000))
	duel["warden_poise_milli"] = int(w_st.get("poise_milli", 55000))
	duel["warden_max_poise_milli"] = int(w_st.get("max_poise_milli", 55000))
	duel["warden_staggered"] = int(w_st.get("stagger_ticks", 0)) > 0 or bool(w_st.get("exposed_riposte", false))
	duel["telegraph"] = tel
	duel["iron_seal_awarded"] = bool(prof.get("iron_seal_awarded", false))
	duel["warden_victories"] = int(prof.get("warden_victories", 0))
	duel["lit_braziers"] = get_lit_brazier_count()
	return duel


## A stroke of his, as the hero sees it.
static func _stroke_words(arc: String) -> String:
	return String({"HIGH": ScreenWords.w("dungeon.hazards_warden.the_overhead_blow"), "LEFT": ScreenWords.w("dungeon.hazards_warden.the_cut_from_the_left"), "RIGHT": ScreenWords.w("dungeon.hazards_warden.the_cut_from_the_right"), "THRUST": ScreenWords.w("dungeon.hazards_warden.the_thrust"),
		"UNBLOCKABLE_HEAVY": ScreenWords.w("dungeon.hazards_warden.the_great_sweep")}.get(arc, ScreenWords.w("dungeon.hazards_warden.the_blow")))


## The fight with the sword has ended (VaultWardenFight): "victory", "defeat" or "retreated". A victory gives the seal
## by the same record the card's duel gave it by, so saves read the same.
func record_live_duel(sid: int, status: String, turns: int) -> void:
	if not _warden_duels.has(sid):
		register_slot(sid)
	var duel: Dictionary = _warden_duels[sid]
	duel["status"] = status
	duel["turn_index"] = turns
	var prof: Dictionary = _slot_profiles[sid]
	if status == "victory":
		prof["iron_seal_awarded"] = true
		prof["warden_victories"] = int(prof["warden_victories"]) + 1
		prof["last_receipt_text"] = ScreenWords.w("dungeon.hazards_warden.the_warden_goes_down_on_one")
		duel["last_summary"] = prof["last_receipt_text"]
		warden_defeated.emit(sid, {"seal_id": "wardens_iron_seal", "label": ScreenWords.w("dungeon.hazards_warden.wardens_iron_seal"), "slot_id": sid,
			"valor_pence": IRON_SEAL_VALOR_PENCE, "turns": turns, "perfect_parries": int(duel.get("perfect_parries", 0)), "lit_braziers": get_lit_brazier_count()})
	_sync_warden_visual(sid)


func set_plates_asleep(on: bool) -> void:
	if plates_asleep == on:
		return
	plates_asleep = on
	for tid: String in TRAP_ORDER:
		_sync_trap_visual(tid)


func _choose_next_warden_arc(slot_id: int, turn_idx: int) -> String:
	# Deterministic varied telegraph pattern: always starts with parryable HIGH, includes UNBLOCKABLE_HEAVY
	# on cadence so Timed Parry AND Sidestep Dodge are both meaningfully exercised!
	if turn_idx == 0:
		return "HIGH"
	if turn_idx % 4 == 2:
		return "UNBLOCKABLE_HEAVY"
	var pick := DeterministicRng.draw_int_range(
		hazards_seed,
		slot_id + 700,
		DeterministicRng.STREAM_POL_BATTLE,
		turn_idx,
		0,
		0,
		WARDEN_ARC_ROTATION.size() - 2
	)
	return WARDEN_ARC_ROTATION[clampi(pick, 0, WARDEN_ARC_ROTATION.size() - 2)]


func _prime_warden_telegraph(slot_id: int) -> Dictionary:
	if combat_director == null or not _warden_duels.has(slot_id):
		return {}
	var duel: Dictionary = _warden_duels[slot_id]
	if String(duel["status"]) != "active":
		return {}
	var w_slot := _warden_combat_slot(slot_id)
	var w_st := combat_director.get_slot_state(w_slot)
	if int(w_st.get("hp_milli", 0)) <= 0:
		return {}
	# Step off stagger only when priming a fresh exchange if not actively exposed for player's riposte
	if int(w_st.get("stagger_ticks", 0)) > 0 or int(w_st.get("guard_break_ticks", 0)) > 0:
		return combat_director.get_telegraph_hud_descriptor(w_slot, slot_id)

	var arc := _choose_next_warden_arc(slot_id, int(duel["turn_index"]))
	duel["next_warden_arc"] = arc
	var was_muted := AudioServer.is_bus_mute(0)
	# Ensure Warden has sufficient stamina to telegraph cleanly
	var w_now := combat_director.get_slot_state(w_slot)
	if int(w_now.get("stamina_milli", 0)) < 35000:
		combat_director.step_slot(w_slot, 80)
	var res := combat_director.begin_telegraph(w_slot, arc, {"target_slot_id": slot_id})
	if was_muted:
		AudioServer.set_bus_mute(0, true)
	return res


func action_warden_duel_move(move_kind: String, slot_id: int = -1) -> Dictionary:
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _warden_duels.has(sid):
		register_slot(sid)
	var duel: Dictionary = _warden_duels[sid]
	var prof: Dictionary = _slot_profiles[sid]
	var w_slot := _warden_combat_slot(sid)

	if move_kind == "reset_sparring":
		return action_warden_reset_sparring(sid)

	if move_kind == "yield_retreat":
		duel["status"] = "retreated"
		duel["last_action"] = "yield_retreat"
		duel["last_outcome"] = ScreenWords.w("dungeon.hazards_warden.retreated")
		duel["last_summary"] = ScreenWords.w("dungeon.hazards_warden.you_step_back_the_warden")
		prof["last_receipt_text"] = String(duel["last_summary"])
		_play_ui_cue(&"ui_panel_close", sid, String(duel["last_summary"]), ScreenWords.w("dungeon.hazards_warden.vault_warden"))
		_sync_warden_visual(sid)
		_refresh_overlay_ui()
		var out_y := {"ok": true, "action": "yield_retreat", "status": "retreated", "duel": get_warden_duel_state(sid)}
		close_panel()
		return out_y

	if String(duel["status"]) != "active":
		return {
			"ok": false,
			"error": "duel_not_active",
			"status": String(duel["status"]),
			"duel": get_warden_duel_state(sid),
		}

	var was_muted := AudioServer.is_bus_mute(0)
	var p_st := combat_director.get_slot_state(sid)
	var w_st := combat_director.get_slot_state(w_slot)

	# Clear any leftover hitstop & player attack recovery before resolving the new beat cleanly
	if int(p_st.get("hitstop_ticks", 0)) > 0 or int(w_st.get("hitstop_ticks", 0)) > 0:
		combat_director.step_ticks(maxi(int(p_st.get("hitstop_ticks", 0)), int(w_st.get("hitstop_ticks", 0))) + 1)
	for _pr in 40:
		var ps_chk := combat_director.get_slot_state(sid)
		var ptel: Dictionary = ps_chk.get("telegraph", {}) as Dictionary
		var pphase := String(ptel.get("phase", "idle"))
		if (not bool(ptel.get("active", false)) or pphase == "idle") and int(ps_chk.get("stagger_ticks", 0)) == 0 and int(ps_chk.get("guard_break_ticks", 0)) == 0:
			break
		combat_director.step_slot(sid, 1)

	# Tactical Sightline Focus bonus from lit braziers: steady stamina recovery between exchanges
	var regen_ticks := 24 + get_lit_brazier_count() * 6
	if int(combat_director.get_slot_state(sid).get("stamina_milli", 0)) < 50000:
		combat_director.step_slot(sid, regen_ticks)

	duel["turn_index"] = int(duel["turn_index"]) + 1
	duel["last_action"] = move_kind

	var primary_receipt: Dictionary = {}
	var counter_receipt: Dictionary = {}
	var outcome := ScreenWords.w("dungeon.hazards_warden.exchange")
	var hitstop := 0
	var cue_name := "wpn_swing_blade"
	var summary := ""

	match move_kind:
		"timed_parry":
			var w_tel := combat_director.get_telegraph_hud_descriptor(w_slot, sid)
			if not bool(w_tel.get("active", false)):
				_prime_warden_telegraph(sid)
				w_tel = combat_director.get_telegraph_hud_descriptor(w_slot, sid)
			var w_arc := String(w_tel.get("arc", "HIGH"))
			var guard_arc := w_arc if w_arc in CombatFeelDirector.GUARD_ARCS else "HIGH"
			combat_director.raise_guard(sid, guard_arc, true)
			primary_receipt = combat_director.resolve_clash(w_slot, sid, {"auto_advance_to_active": true})
			outcome = String(primary_receipt.get("outcome", "PARTIAL_BLOCK"))
			hitstop = int(primary_receipt.get("hitstop_ticks", 0))
			var aevs: Array = primary_receipt.get("audio_events", [])
			if not aevs.is_empty():
				cue_name = String(((aevs[0] as Dictionary).get("audio", {}) as Dictionary).get("cue_id", "combat_parry"))
			if outcome == "PERFECT_PARRY":
				duel["perfect_parries"] = int(duel["perfect_parries"]) + 1
				summary = ScreenWords.w("dungeon.hazards_warden.you_turn_aside_he_reels_wide", {"stroke_words": _stroke_words(w_arc)})
			elif outcome == "GUARD_BREAK":
				summary = ScreenWords.w("dungeon.hazards_warden.breaks_your_guard_no_blade", {"stroke_words": (_stroke_words(w_arc).left(1).to_upper() + _stroke_words(w_arc).substr(1))})
			else:
				summary = ScreenWords.w("dungeon.hazards_warden.you_catch_on_your_guard_and", {"stroke_words": _stroke_words(w_arc)})

		"sidestep_dodge":
			var w_tel := combat_director.get_telegraph_hud_descriptor(w_slot, sid)
			var w_arc := String(w_tel.get("arc", duel.get("next_warden_arc", "HIGH")))
			# Advance Warden's active telegraph completely past the evading delver back to idle
			for _st in 80:
				if not bool(combat_director.get_telegraph_hud_descriptor(w_slot, sid).get("active", false)):
					break
				combat_director.step_slot(w_slot, 1)
			combat_director.step_slot(sid, 12)
			duel["dodges_landed"] = int(duel["dodges_landed"]) + 1
			outcome = "SIDESTEP_DODGE"
			hitstop = 2
			cue_name = "step_stone_2"
			summary = ScreenWords.w("dungeon.hazards_warden.you_are_not_there_when_comes", {"stroke_words": _stroke_words(w_arc)})
			_play_3d_cue(&"step_stone_2", _warden_position, sid, summary, ScreenWords.w("dungeon.hazards_warden.delver_footwork"))
			primary_receipt = {
				"ok": true,
				"outcome": outcome,
				"evaded_arc": w_arc,
				"hitstop_ticks": hitstop,
				"hp_damage_milli": 0,
			}

		"quick_slash", "heavy_overhead":
			var is_heavy := (move_kind == "heavy_overhead")
			var wpn := "heavy" if is_heavy else "blade"
			var atk_arc := "HIGH" if is_heavy else "RIGHT"
			combat_director.set_slot_equipment(sid, wpn, "mail", "humanoid", "plate")
			# Clear player's own stagger if recovering cleanly from earlier guard break
			var p_chk := combat_director.get_slot_state(sid)
			if int(p_chk.get("stagger_ticks", 0)) > 0 or int(p_chk.get("guard_break_ticks", 0)) > 0:
				combat_director.step_slot(sid, maxi(int(p_chk.get("stagger_ticks", 0)), int(p_chk.get("guard_break_ticks", 0))) + 1)
			var w_chk := combat_director.get_slot_state(w_slot)
			var warden_exposed := bool(w_chk.get("exposed_riposte", false)) or int(w_chk.get("stagger_ticks", 0)) > 0
			var use_crit := is_heavy and (warden_exposed or get_lit_brazier_count() >= 2)

			var b_res := combat_director.begin_telegraph(sid, atk_arc, {
				"target_slot_id": w_slot,
				"is_crit": use_crit,
			})
			if not bool(b_res.get("ok", false)):
				combat_director.step_slot(sid, 60)
				b_res = combat_director.begin_telegraph(sid, atk_arc, {"target_slot_id": w_slot, "is_crit": use_crit})

			primary_receipt = combat_director.resolve_clash(sid, w_slot, {
				"auto_advance_to_active": true,
				"is_crit": use_crit,
			})
			outcome = String(primary_receipt.get("outcome", "DIRECT_HIT"))
			hitstop = int(primary_receipt.get("hitstop_ticks", 0))
			var dmg_hp := int(primary_receipt.get("hp_damage_milli", 0)) / 1000
			var poise_broken := bool(primary_receipt.get("poise_broken", false))
			if outcome == "RIPOSTE_STRIKE":
				duel["ripostes_landed"] = int(duel["ripostes_landed"]) + 1
			var aevs2: Array = primary_receipt.get("audio_events", [])
			if not aevs2.is_empty():
				cue_name = String(((aevs2[0] as Dictionary).get("audio", {}) as Dictionary).get("cue_id", "hit_plate"))

			var w_after := combat_director.get_slot_state(w_slot)
			summary = (ScreenWords.w("dungeon.hazards_warden.your_heavy_blow") if is_heavy else ScreenWords.w("dungeon.hazards_warden.your_cut")) + (ScreenWords.w("dungeon.hazards_warden.goes_home_where_he_is_open") if outcome == "RIPOSTE_STRIKE" else (" lands." if dmg_hp > 0 else ScreenWords.w("dungeon.hazards_warden.rings_on_his_plate_and_does_no"))) \
				+ (ScreenWords.w("dungeon.hazards_warden.he_staggers") if poise_broken else "")

			# If player just cashed in a riposte/stagger punish and Warden survived, let Warden recover into next beat
			if int(w_after.get("hp_milli", 0)) > 0 and warden_exposed:
				for _rec in 60:
					var ws_r := combat_director.get_slot_state(w_slot)
					if int(ws_r.get("hitstop_ticks", 0)) == 0 and int(ws_r.get("stagger_ticks", 0)) == 0 and int(ws_r.get("guard_break_ticks", 0)) == 0:
						break
					combat_director.step_slot(w_slot, 1)
			# If Warden survived, wasn't staggered/exposed, and had an active telegraph, Warden counters cleanly!
			elif int(w_after.get("hp_milli", 0)) > 0 and not poise_broken and not warden_exposed:
				var wt_now := combat_director.get_telegraph_hud_descriptor(w_slot, sid)
				if bool(wt_now.get("active", false)):
					combat_director.step_ticks(hitstop + 1)
					counter_receipt = combat_director.resolve_clash(w_slot, sid, {"auto_advance_to_active": true})
					var c_dmg := int(counter_receipt.get("hp_damage_milli", 0)) / 1000
					if c_dmg > 0:
						summary += ScreenWords.w("dungeon.hazards_warden.he_answers_at_once_and_it_hurts")
				# Advance Warden out of recovery so the next exchange telegraphs cleanly
				for _rec2 in 60:
					if not bool(combat_director.get_telegraph_hud_descriptor(w_slot, sid).get("active", false)):
						break
					combat_director.step_slot(w_slot, 1)
		_:
			if was_muted:
				AudioServer.set_bus_mute(0, true)
			return {"ok": false, "error": "unknown_duel_move", "move": move_kind}

	# Check victory / defeat conditions
	var w_end := combat_director.get_slot_state(w_slot)
	var p_end := combat_director.get_slot_state(sid)
	var reward_record: Dictionary = {}

	if int(w_end.get("hp_milli", 0)) <= 0:
		duel["status"] = "victory"
		prof["iron_seal_awarded"] = true
		prof["warden_victories"] = int(prof["warden_victories"]) + 1
		reward_record = {
			"seal_id": "wardens_iron_seal",
			"label": ScreenWords.w("dungeon.hazards_warden.wardens_iron_seal"),
			"slot_id": sid,
			"valor_pence": IRON_SEAL_VALOR_PENCE,
			"turns": int(duel["turn_index"]),
			"perfect_parries": int(duel["perfect_parries"]),
			"lit_braziers": get_lit_brazier_count(),
		}
		summary = ScreenWords.w("dungeon.hazards_warden.the_warden_goes_down_on_one")
		_play_ui_cue(&"ui_level_unlock", sid, summary, ScreenWords.w("dungeon.hazards_warden.vault_warden"))
	elif int(p_end.get("hp_milli", 0)) <= 0:
		duel["status"] = "defeat"
		summary = ScreenWords.w("dungeon.hazards_warden.he_puts_you_on_your_back_on_the")
	else:
		# Prime next telegraphed Warden intent if Warden isn't currently staggered/exposed
		var w_tel_end := combat_director.get_telegraph_hud_descriptor(w_slot, sid)
		if not bool(w_tel_end.get("active", false)) and int(w_end.get("stagger_ticks", 0)) == 0:
			_prime_warden_telegraph(sid)

	duel["last_outcome"] = outcome
	duel["last_hitstop_ticks"] = hitstop
	duel["last_audio_cue"] = cue_name
	duel["last_summary"] = summary
	var elog: Array = duel.get("exchange_log", []) as Array
	elog.append(ScreenWords.w("dungeon.hazards_warden.beat_hit_stop_t", {"turn_index": int(duel["turn_index"]), "move_kind": move_kind.replace("_", " ").to_upper(), "outcome": outcome, "hitstop": int(hitstop), "cue_name": cue_name}))
	while elog.size() > 4:
		elog.pop_front()
	duel["exchange_log"] = elog
	prof["last_receipt_text"] = summary

	_record_audio_receipt(sid, cue_name, "warden_duel:" + move_kind)
	if was_muted:
		AudioServer.set_bus_mute(0, true)

	_sync_warden_visual(sid)
	_refresh_overlay_ui()

	var final_receipt := {
		"ok": true,
		"slot_id": sid,
		"action": move_kind,
		"outcome": outcome,
		"hitstop_ticks": hitstop,
		"audio_cue": cue_name,
		"primary_receipt": primary_receipt,
		"counter_receipt": counter_receipt,
		"reward_record": reward_record,
		"duel": get_warden_duel_state(sid),
	}
	warden_exchange_resolved.emit(sid, final_receipt)
	if not reward_record.is_empty():
		warden_defeated.emit(sid, reward_record)
	return final_receipt


func action_warden_reset_sparring(slot_id: int = -1) -> Dictionary:
	var sid := clampi(slot_id if slot_id >= 0 else active_slot_id, 0, MAX_SLOT_ID)
	if not _slot_profiles.has(sid):
		register_slot(sid)
	var prof: Dictionary = _slot_profiles[sid]
	var w_slot := _warden_combat_slot(sid)

	if combat_director != null:
		combat_director.unregister_slot(sid)
		combat_director.unregister_slot(w_slot)
		combat_director.register_slot(sid, {
			"display_name": String(prof.get("actor_name", ScreenWords.w("dungeon.hazards_warden.delver_slot", {"sid": sid}))),
			"weapon_family": "blade",
			"armour_material": "mail",
			"shield_material": "plate",
			"body_plan": "humanoid",
			"max_hp_milli": 100000,
			"max_stamina_milli": 100000,
			"max_poise_milli": 60000,
			"pos_x_mm": int(roundf((_warden_position.x + 1.4) * 1000.0)),
			"pos_z_mm": int(roundf((_warden_position.z + 1.4) * 1000.0)),
			"colour_blind_cues": "high_contrast_symbols",
			"gore_level": "reduced",
		})
		combat_director.register_slot(w_slot, {
			"display_name": ScreenWords.w("dungeon.hazards_warden.vault_warden"),
			"weapon_family": "polearm",
			"armour_material": "stone",
			"shield_material": "plate",
			"body_plan": "construct",
			"max_hp_milli": 120000,
			"max_stamina_milli": 120000,
			"max_poise_milli": 55000,
			"pos_x_mm": int(roundf(_warden_position.x * 1000.0)),
			"pos_z_mm": int(roundf(_warden_position.z * 1000.0)),
			"colour_blind_cues": "high_contrast_symbols",
			"gore_level": "off",
		})
		var strip := get_slot_caption_strip(sid)
		if strip != null:
			combat_director.attach_caption_strip(sid, strip)

	_warden_duels[sid] = {
		"slot_id": sid,
		"warden_combat_slot": w_slot,
		"status": "active",
		"turn_index": 0,
		"next_warden_arc": "HIGH",
		"perfect_parries": 0,
		"dodges_landed": 0,
		"ripostes_landed": 0,
		"last_action": "reset_sparring",
		"last_outcome": "SPARRING_RESET",
		"last_hitstop_ticks": 0,
		"last_audio_cue": "clang_metal",
		"last_summary": ScreenWords.w("dungeon.hazards_warden.the_warden_raises_his_halberd"),
		"exchange_log": [],
	}
	_prime_warden_telegraph(sid)
	prof["last_receipt_text"] = String((_warden_duels[sid] as Dictionary)["last_summary"])
	_play_ui_cue(&"clang_metal", sid, String(prof["last_receipt_text"]), ScreenWords.w("dungeon.hazards_warden.vault_warden"))
	_sync_warden_visual(sid)
	_refresh_overlay_ui()
	return {"ok": true, "slot_id": sid, "duel": get_warden_duel_state(sid)}


# ==============================================================================
# Proximity Detection, Diegetic Prompt & Overlay Open / Close API
# ==============================================================================

func find_nearest_interactable(world_pos: Vector3) -> Dictionary:
	var best := {"kind": "none", "id": "", "dist_m": 999.0}

	# 1. Vault Warden Sentinel
	var dw := _horiz_dist(world_pos, _warden_position)
	if dw <= WARDEN_INTERACT_REACH_M and absf(world_pos.y - _warden_position.y) <= 3.2 and dw < float(best["dist_m"]):
		best = {"kind": "warden", "id": "vault_warden", "dist_m": dw}

	# 2. Disarmable Pressure-Plate Traps
	for tid: String in TRAP_ORDER:
		var tpos: Vector3 = _trap_positions[tid]
		var dt := _horiz_dist(world_pos, tpos)
		if dt <= TRAP_INTERACT_REACH_M and absf(world_pos.y - tpos.y) <= 3.0 and dt < float(best["dist_m"]):
			best = {"kind": "trap", "id": tid, "dist_m": dt}

	# 3. Ignitable Sunken Braziers (4.0 m reach!)
	for bid: String in BRAZIER_ORDER:
		var bpos: Vector3 = _brazier_positions[bid]
		var db := _horiz_dist(world_pos, bpos)
		if db <= BRAZIER_INTERACT_REACH_M and absf(world_pos.y - bpos.y) <= 3.2 and db < float(best["dist_m"]):
			best = {"kind": "brazier", "id": bid, "dist_m": db}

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
	var hit := find_nearest_interactable(viewer_pos)
	var kind := String(hit["kind"])
	if kind == "none":
		_prompt_panel.visible = false
		return false
	var key_hint := preload("res://ui/kit/ui_keycap.gd").action_text(&"interact" if walking_mode else &"shove")
	if kind == "brazier":
		var bid := String(hit["id"])
		var b: Dictionary = _braziers[bid]
		prompt_words = ScreenWords.put(ScreenWords.w("dungeon.hazards_warden.look_at_the_s_d_of_4_lit") if bool(b["lit"]) else ScreenWords.w("dungeon.hazards_warden.light_the_s_d_of_4_lit"), [
			String(b["label"]).to_lower(), get_lit_brazier_count()])
	elif kind == "trap":
		var tid := String(hit["id"])
		var tr: Dictionary = _traps[tid]
		var tst := String(tr["state"])
		prompt_words = ScreenWords.put(ScreenWords.w("dungeon.hazards_warden.look_at_the_s_made_safe") if tst == "disarmed" else ScreenWords.w("dungeon.hazards_warden.disarm_the_s"), [String(tr["label"]).to_lower()])
	else:
		var duel := get_warden_duel_state(active_slot_id)
		prompt_words = String((live_words.call(active_slot_id) as Dictionary).get("prompt", "")) if live_words.is_valid() else ScreenWords.w("dungeon.hazards_warden.face_the_vault_warden_again") if bool(duel.get("iron_seal_awarded", false)) else ScreenWords.w("dungeon.hazards_warden.challenge_the_vault_warden")
	_prompt_label.text = "[%s] %s" % [key_hint, prompt_words]
	_prompt_panel.visible = not host_prompt
	return true


func open_trap_disarm_panel(trap_id: String, slot_id: int = 0) -> Dictionary:
	if not _is_setup or _torn_down or not _traps.has(trap_id):
		return {"ok": false, "error": "invalid_trap_or_not_ready", "trap_id": trap_id}
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	_activate_slot_ui(sid)
	active_trap_id = trap_id
	active_panel_mode = "trap"
	is_panel_open = true
	if is_instance_valid(_panel_root):
		_panel_root.visible = true
	if is_instance_valid(_prompt_panel):
		_prompt_panel.visible = false
	_play_ui_cue(&"ui_panel_open", sid, ScreenWords.w("dungeon.hazards_warden.you_kneel_by_the_to_work_it", {"label": String((_traps[trap_id] as Dictionary)["label"])}), ScreenWords.w("dungeon.hazards_warden.vault_trap"))
	_refresh_overlay_ui()
	panel_opened.emit("trap", trap_id, sid)
	return {
		"ok": true,
		"open": true,
		"mode": "trap",
		"trap_id": trap_id,
		"slot_id": sid,
		"trap_state": get_trap_state(trap_id),
	}


func open_warden_duel_panel(slot_id: int = 0) -> Dictionary:
	if not _is_setup or _torn_down:
		return {"ok": false, "error": "hazards_not_ready"}
	var sid := clampi(slot_id, 0, MAX_SLOT_ID)
	_activate_slot_ui(sid)
	# If player had previously retreated, resume cleanly on re-opening
	var duel: Dictionary = _warden_duels[sid]
	if String(duel["status"]) == "retreated":
		duel["status"] = "active"
		_prime_warden_telegraph(sid)
	active_panel_mode = "warden"
	is_panel_open = true
	if is_instance_valid(_panel_root):
		_panel_root.visible = true
	if is_instance_valid(_prompt_panel):
		_prompt_panel.visible = false
	_play_ui_cue(&"ui_panel_open", sid, ScreenWords.w("dungeon.hazards_warden.the_warden_lifts_his_halberd"), ScreenWords.w("dungeon.hazards_warden.vault_warden"))
	_sync_warden_visual(sid)
	_refresh_overlay_ui()
	panel_opened.emit("warden", "vault_warden", sid)
	return {
		"ok": true,
		"open": true,
		"mode": "warden",
		"slot_id": sid,
		"duel": get_warden_duel_state(sid),
	}


func close_panel() -> Dictionary:
	if not is_panel_open:
		return {"ok": true, "open": false, "mode": "none", "slot_id": active_slot_id}
	is_panel_open = false
	active_panel_mode = "none"
	if is_instance_valid(_panel_root):
		_panel_root.visible = false
	_play_ui_cue(&"ui_panel_close", active_slot_id, "", "")
	panel_closed.emit(active_slot_id)
	return {"ok": true, "open": false, "mode": "none", "slot_id": active_slot_id}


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


# ==============================================================================
# Read-Only Summary, Layout Hygiene & Lossless `$i64` Persistence
# ==============================================================================

func get_summary() -> Dictionary:
	var disarmed_n := 0
	for tid: String in TRAP_ORDER:
		if String((_traps.get(tid, {}) as Dictionary).get("state", "")) == "disarmed":
			disarmed_n += 1
	return {
		"lit_braziers": get_lit_brazier_count(),
		"total_braziers": BRAZIER_ORDER.size(),
		"sightline_bonus_milli": get_sightline_bonus_milli(),
		"traps_disarmed": disarmed_n,
		"total_traps": TRAP_ORDER.size(),
		"is_panel_open": is_panel_open,
		"active_panel_mode": active_panel_mode,
		"active_trap_id": active_trap_id,
		"active_slot_id": active_slot_id,
		"warden_position": _warden_position,
		"warden_duel": get_warden_duel_state(active_slot_id),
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
	var braziers_out: Dictionary = {}
	for bid: String in BRAZIER_ORDER:
		braziers_out[bid] = (_braziers.get(bid, {}) as Dictionary).duplicate(true)

	var traps_out: Dictionary = {}
	for tid: String in TRAP_ORDER:
		var tcopy: Dictionary = (_traps.get(tid, {}) as Dictionary).duplicate(true)
		tcopy["cooldown_remaining_ms"] = int(roundf(float(tcopy.get("cooldown_remaining_s", 0.0)) * 1000.0))
		tcopy.erase("cooldown_remaining_s")
		tcopy.erase("flash_timer_s")
		traps_out[tid] = tcopy

	var profiles_out: Dictionary = {}
	var pkeys: Array = _slot_profiles.keys()
	pkeys.sort()
	for pk: Variant in pkeys:
		profiles_out[str(int(pk))] = (_slot_profiles[pk] as Dictionary).duplicate(true)

	var duels_out: Dictionary = {}
	var dkeys: Array = _warden_duels.keys()
	dkeys.sort()
	for dk: Variant in dkeys:
		duels_out[str(int(dk))] = (_warden_duels[dk] as Dictionary).duplicate(true)

	var meta_raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"hazards_seed": hazards_seed,
		"active_slot_id": active_slot_id,
		"active_trap_id": active_trap_id,
		"braziers": braziers_out,
		"traps": traps_out,
		"slot_profiles": profiles_out,
		"warden_duels": duels_out,
	}
	var encoded: Dictionary = DeterministicRng.encode_json_safe(meta_raw, true) as Dictionary
	encoded["stealth_sim_state"] = stealth_sim.export_state_dict() if stealth_sim != null else {}
	encoded["combat_director_state"] = combat_director.export_state_dict() if combat_director != null else {}
	return encoded


func import_state_dict(state: Dictionary) -> bool:
	var res := import_state_dict_checked(state)
	return bool(res.get("ok", false))


func import_state_dict_checked(state: Dictionary) -> Dictionary:
	if not (state is Dictionary):
		return {"ok": false, "error": "state_not_dict"}
	if not state.has("stealth_sim_state") or not (state["stealth_sim_state"] is Dictionary):
		return {"ok": false, "error": "missing_stealth_sim_state"}
	if not state.has("combat_director_state") or not (state["combat_director_state"] is Dictionary):
		return {"ok": false, "error": "missing_combat_director_state"}

	var meta_copy := state.duplicate(false)
	var st_raw: Dictionary = (state["stealth_sim_state"] as Dictionary).duplicate(true)
	var cb_raw: Dictionary = (state["combat_director_state"] as Dictionary).duplicate(true)
	meta_copy.erase("stealth_sim_state")
	meta_copy.erase("combat_director_state")

	var dec := DeterministicRng.decode_json_safe_checked(meta_copy)
	if not bool(dec.get("ok", false)) or not (dec.get("value") is Dictionary):
		return {"ok": false, "error": "meta_decode_failed:" + String(dec.get("error", ""))}
	var meta: Dictionary = dec["value"]
	if String(meta.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}

	hazards_seed = int(meta.get("hazards_seed", DEFAULT_SEED))
	active_slot_id = clampi(int(meta.get("active_slot_id", 0)), 0, MAX_SLOT_ID)
	active_trap_id = String(meta.get("active_trap_id", "trap_0"))
	if not (active_trap_id in TRAP_ORDER):
		active_trap_id = "trap_0"

	if stealth_sim == null:
		stealth_sim = LockpickTrapStealthSim.new(hazards_seed + 101, 140)
	var st_res := stealth_sim.import_state_dict_checked(st_raw)
	if not bool(st_res.get("ok", false)):
		return st_res

	if combat_director == null:
		combat_director = CombatFeelDirector.new(hazards_seed + 202)
	var cb_res := combat_director.import_state_dict_checked(cb_raw)
	if not bool(cb_res.get("ok", false)):
		return cb_res

	var b_in: Dictionary = meta.get("braziers", {}) as Dictionary
	for bid: String in BRAZIER_ORDER:
		if b_in.has(bid) and b_in[bid] is Dictionary:
			_braziers[bid] = (b_in[bid] as Dictionary).duplicate(true)

	var t_in: Dictionary = meta.get("traps", {}) as Dictionary
	for tid: String in TRAP_ORDER:
		if t_in.has(tid) and t_in[tid] is Dictionary:
			var td := (t_in[tid] as Dictionary).duplicate(true)
			td["cooldown_remaining_s"] = float(int(td.get("cooldown_remaining_ms", 0))) / 1000.0
			td.erase("cooldown_remaining_ms")
			td["flash_timer_s"] = 0.0
			_traps[tid] = td

	_slot_profiles.clear()
	var p_in: Dictionary = meta.get("slot_profiles", {}) as Dictionary
	for pk: Variant in p_in.keys():
		if String(pk).is_valid_int() and p_in[pk] is Dictionary:
			_slot_profiles[String(pk).to_int()] = (p_in[pk] as Dictionary).duplicate(true)

	_warden_duels.clear()
	var d_in: Dictionary = meta.get("warden_duels", {}) as Dictionary
	for dk: Variant in d_in.keys():
		if String(dk).is_valid_int() and d_in[dk] is Dictionary:
			_warden_duels[String(dk).to_int()] = (d_in[dk] as Dictionary).duplicate(true)

	if _is_setup:
		_sync_all_3d_visuals()
		_refresh_overlay_ui()
	return {"ok": true, "hazards_seed": hazards_seed, "lit_braziers": get_lit_brazier_count()}


func state_digest() -> String:
	return DeterministicRng.hash_variant(export_state_dict())


# ==============================================================================
# Audio & Caption Helpers (Preserving Headless Master Bus Mute)
# ==============================================================================

func _play_ui_cue(cue: StringName, slot_id: int, caption_text: String, speaker: String) -> Dictionary:
	var was_muted := AudioServer.is_bus_mute(0)
	var played := false
	if is_instance_valid(_sound_bank):
		var receipt := _sound_bank.play_ui(cue, hazards_seed, slot_id, SoundBank.BUS_SFX, -3.0, 1.0, caption_text)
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
		var receipt := _sound_bank.play_3d(cue, pos, SoundBank.BUS_SFX, hazards_seed, slot_id, 1.0, 0.0, 24.0, caption_text)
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
	var verified := combat_director != null and combat_director.has_catalog_cue(cue_id)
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
# 3D World Props Construction & Live Deterministic Visual Synchronization
# ==============================================================================

func _build_3d_world_props() -> void:
	_world_root = Node3D.new()
	_world_root.name = "SunkenVaultHazardsWardenRoot"
	add_child(_world_root)

	_brazier_nodes.clear()
	_trap_nodes.clear()

	for bid: String in BRAZIER_ORDER:
		_build_single_brazier(bid, _brazier_positions[bid] as Vector3)

	for tid: String in TRAP_ORDER:
		_build_single_trap(tid, _trap_positions[tid] as Vector3)

	_build_vault_warden(_warden_position)
	PropBakerT.bake_owned(_world_root, self, true, true, 0.15)   # WS9: one mesh per moving part; WS9b: + per held material; tiny parts cast none
	GlowShadowsT.off(_world_root)   # scenes lane: glowing parts cast no shadow


func _build_single_brazier(brazier_id: String, world_pos: Vector3) -> void:
	var root_n := Node3D.new()
	root_n.name = "SunkenBrazier_%s" % brazier_id
	root_n.position = world_pos
	_world_root.add_child(root_n)

	var ashlar_dark := _mat_pbr(Color("#2d3239"), 0.88, 0.08)
	var ashlar_mid := _mat_pbr(Color("#49505a"), 0.84, 0.08)
	var iron_mat := _mat_pbr(Color("#20242b"), 0.40, 0.88)
	var brass_mat := _mat_pbr(Color("#d4a442"), 0.28, 0.88)

	# Stepped ashlar stone plinth grounded flush at y = 0
	_add_box(root_n, "PlinthBase", Vector3(0.74, 0.12, 0.74), Vector3(0.0, 0.06, 0.0), ashlar_dark)
	_add_box(root_n, "PlinthStep", Vector3(0.56, 0.14, 0.56), Vector3(0.0, 0.19, 0.0), ashlar_mid)
	for sx: float in [-0.25, 0.25]:
		for sz: float in [-0.25, 0.25]:
			_add_box(root_n, "IronClamp", Vector3(0.08, 0.07, 0.08), Vector3(sx, 0.23, sz), iron_mat)

	# Tripod wrought-iron legs + hammered fire-bowl
	for li in 3:
		var ang := float(li) * (TAU / 3.0) + 0.35
		var leg := _add_cyl(root_n, "TripodLeg_%d" % li, 0.032, 0.042, 0.62, 6, Vector3(cos(ang) * 0.19, 0.54, sin(ang) * 0.19), iron_mat)
		leg.rotation = Vector3(-sin(ang) * 0.16, 0.0, cos(ang) * 0.16)

	_add_cyl(root_n, "BowlStem", 0.11, 0.15, 0.14, 10, Vector3(0.0, 0.76, 0.0), iron_mat)
	_add_cyl(root_n, "FireBowlLower", 0.30, 0.14, 0.18, 12, Vector3(0.0, 0.89, 0.0), iron_mat)
	_add_cyl(root_n, "FireBowlRim", 0.34, 0.30, 0.08, 12, Vector3(0.0, 1.00, 0.0), iron_mat)
	_add_cyl(root_n, "BrassCollar", 0.355, 0.355, 0.035, 16, Vector3(0.0, 0.99, 0.0), brass_mat)

	# Cold charcoal -> glowing molten ember bed
	var ember_mat := _mat_pbr(Color("#1d1e22"), 0.92, 0.04)
	# WS9b: the bed and coals lie in the bowl under their own fire: they cast no shadow (each was a draw call in
	# every face of the brazier's light).
	_add_cyl(root_n, "EmberBed", 0.27, 0.24, 0.06, 10, Vector3(0.0, 1.015, 0.0), ember_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ci in 6:
		var a := float(ci) * (TAU / 6.0)
		_add_box(root_n, "Coal_%d" % ci, Vector3(0.09, 0.05, 0.08), Vector3(cos(a) * 0.12, 1.05, sin(a) * 0.12), ember_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Stylized sculpted multi-tongue flames (hidden while unlit!)
	var flames: Array[MeshInstance3D] = []
	var flame_specs := [
		{"pos": Vector3(0.0, 1.24, 0.0), "r": 0.16, "h": 0.38, "col": Color("#ff9828"), "e": 2.8},
		{"pos": Vector3(-0.07, 1.19, 0.05), "r": 0.10, "h": 0.28, "col": Color("#ff5e1a"), "e": 2.4},
		{"pos": Vector3(0.06, 1.21, -0.05), "r": 0.09, "h": 0.26, "col": Color("#ffd868"), "e": 3.0},
	]
	for fi in flame_specs.size():
		var fs: Dictionary = flame_specs[fi]
		var fmi := _add_cyl(root_n, "FlameTongue_%d" % fi, 0.015, float(fs["r"]), float(fs["h"]), 6, fs["pos"] as Vector3, _mat_glow(fs["col"] as Color, float(fs["e"])))
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fmi.visible = false
		flames.append(fmi)

	# Deterministic rising glowing ember motes (hidden while unlit!)
	var motes: Array[Dictionary] = []
	var mote_mat := _mat_glow(Color("#ffba48"), 2.6)
	for mi in 6:
		var mmi := _add_box(root_n, "EmberMote_%d" % mi, Vector3(0.028, 0.028, 0.028), Vector3(0.0, 1.15, 0.0), mote_mat)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visible = false
		motes.append({
			"node": mmi,
			"phase": float(mi) / 6.0,
			"angle": float(mi) * (TAU / 6.0),
			"speed": 0.55 + float(mi % 3) * 0.14,
		})

	# Warm orange OmniLight3D (energy 0 while unlit; never shadow-casting so LightPool slots stay free!)
	var light := OmniLight3D.new()
	light.name = "BrazierLight_%s" % brazier_id
	light.position = Vector3(0.0, 1.42, 0.0)
	light.light_color = Color("#ff9c42")
	light.light_energy = 0.0
	light.omni_range = 7.4
	light.shadow_enabled = false
	root_n.add_child(light)
	# Banked embers (round twelve): an unlit brazier still glows dull red in its bowl, so a passage whose brazier is
	# not lit yet reads as dim, not black (the play-through walked into a pitch-black north-west passage). Its own light,
	# not the brazier's: lighting the brazier is still the change from dim to bright, and the brazier's light stays 0.
	var embers := OmniLight3D.new()
	embers.name = "BrazierEmbers_%s" % brazier_id
	embers.position = Vector3(0.0, 1.05, 0.0)
	embers.light_color = Color("#c2481e")
	embers.light_energy = 0.55
	embers.omni_range = 5.0
	embers.shadow_enabled = false
	root_n.add_child(embers)

	if collision_enabled:
		var body := StaticBody3D.new()
		body.name = "BrazierCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.34
		sh.height = 1.05
		cs.shape = sh
		cs.position = Vector3(0.0, 0.525, 0.0)
		body.add_child(cs)
		root_n.add_child(body)

	_brazier_nodes[brazier_id] = {
		"root": root_n,
		"light": light,
		"ember_mat": ember_mat,
		"flames": flames,
		"motes": motes,
	}


func _build_single_trap(trap_id: String, world_pos: Vector3) -> void:
	var root_n := Node3D.new()
	root_n.name = "VaultPressureTrap_%s" % trap_id
	root_n.position = world_pos
	_world_root.add_child(root_n)

	var frame_mat := _mat_pbr(Color("#272b32"), 0.86, 0.14)
	var plate_mat := _mat_pbr(Color("#545963"), 0.80, 0.12)
	var brass_mat := _mat_pbr(Color("#e0b248"), 0.25, 0.90)
	var bronze_mat := _mat_pbr(Color("#b68432"), 0.34, 0.85)
	var status_mat := _mat_glow(Color("#e85a38"), 1.35)

	# Outer bevelled carved stone bezel & gleaming brass trim rails flush on the floor (walkable, no tall blocker!)
	_add_box(root_n, "TrapBezel", Vector3(1.02, 0.030, 1.02), Vector3(0.0, 0.015, 0.0), frame_mat)
	_add_box(root_n, "BrassTrimN", Vector3(0.98, 0.018, 0.055), Vector3(0.0, 0.032, -0.46), brass_mat)
	_add_box(root_n, "BrassTrimS", Vector3(0.98, 0.018, 0.055), Vector3(0.0, 0.032, 0.46), brass_mat)
	_add_box(root_n, "BrassTrimW", Vector3(0.055, 0.018, 0.92), Vector3(-0.46, 0.032, 0.0), brass_mat)
	_add_box(root_n, "BrassTrimE", Vector3(0.055, 0.018, 0.92), Vector3(0.46, 0.032, 0.0), brass_mat)

	for sx: float in [-0.45, 0.45]:
		for sz: float in [-0.45, 0.45]:
			_add_cyl(root_n, "CornerRivet", 0.032, 0.038, 0.034, 8, Vector3(sx, 0.036, sz), bronze_mat)

	# Central pressure slab (raised while armed; depresses flush when disarmed!)
	var plate_pivot := Node3D.new()
	plate_pivot.name = "PressureSlabPivot"
	plate_pivot.position = Vector3(0.0, 0.038, 0.0)
	root_n.add_child(plate_pivot)
	_add_box(plate_pivot, "CarvedSlab", Vector3(0.76, 0.034, 0.76), Vector3.ZERO, plate_mat)
	_add_box(plate_pivot, "RuneCrossH", Vector3(0.56, 0.012, 0.06), Vector3(0.0, 0.019, 0.0), status_mat)
	_add_box(plate_pivot, "RuneCrossV", Vector3(0.06, 0.012, 0.56), Vector3(0.0, 0.019, 0.0), status_mat)
	_add_cyl(plate_pivot, "CenterBoss", 0.085, 0.105, 0.022, 8, Vector3(0.0, 0.022, 0.0), brass_mat)

	# Four bronze dart-slit nozzles around bezel (dart tips retract when disarmed!)
	var dart_nodes: Array[Node3D] = []
	var dart_dirs := [
		Vector3(0.0, 0.0, -0.43),
		Vector3(0.0, 0.0, 0.43),
		Vector3(-0.43, 0.0, 0.0),
		Vector3(0.43, 0.0, 0.0),
	]
	for di in dart_dirs.size():
		var dpos: Vector3 = dart_dirs[di]
		_add_box(root_n, "DartNozzle_%d" % di, Vector3(0.14, 0.044, 0.09) if absf(dpos.z) > 0.1 else Vector3(0.09, 0.044, 0.14), dpos + Vector3(0.0, 0.036, 0.0), bronze_mat)
		var dart_tip := _add_cyl(root_n, "DartTip_%d" % di, 0.008, 0.024, 0.085, 6, dpos + Vector3(0.0, 0.072, 0.0), _mat_glow(Color("#ffd672"), 1.2))
		dart_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dart_nodes.append(dart_tip)

	var flash_lt := OmniLight3D.new()
	flash_lt.name = "TrapStatusLight_%s" % trap_id
	flash_lt.position = Vector3(0.0, 0.24, 0.0)
	flash_lt.light_color = Color("#ff6e3a")
	flash_lt.light_energy = 0.65
	flash_lt.omni_range = 2.4
	flash_lt.shadow_enabled = false
	root_n.add_child(flash_lt)

	_trap_nodes[trap_id] = {
		"root": root_n,
		"plate": plate_pivot,
		"status_mat": status_mat,
		"dart_nodes": dart_nodes,
		"flash_light": flash_lt,
	}


func _build_vault_warden(world_pos: Vector3) -> void:
	_warden_root = Node3D.new()
	_warden_root.name = "VaultWardenSentinel"
	_warden_root.position = world_pos
	# Face South-East toward arriving delvers and main hall center!
	_warden_root.rotation.y = deg_to_rad(38.0)
	_world_root.add_child(_warden_root)

	var basalt_dark := _mat_pbr(Color("#242930"), 0.88, 0.10)
	var stone_plate := _mat_pbr(Color("#4f5762"), 0.66, 0.36)
	var iron_dark := _mat_pbr(Color("#1f232a"), 0.36, 0.88)
	var steel_bright := _mat_pbr(Color("#9aa6b4"), 0.24, 0.92)
	var bronze_trim := _mat_pbr(Color("#d4a23e"), 0.28, 0.88)
	var cloak_mat := _mat_pbr(Color("#1a242c"), 0.92, 0.04)
	_warden_visor_mat = _mat_glow(Color("#5ad4ff"), 2.6)

	# 1. Stepped Basalt Guard Plinth (grounded flush at y = 0, top surface at y = 0.26 m)
	_add_box(_warden_root, "WardenPlinthBase", Vector3(1.22, 0.14, 1.22), Vector3(0.0, 0.07, 0.0), basalt_dark)
	_add_box(_warden_root, "WardenPlinthTrim", Vector3(1.12, 0.03, 1.12), Vector3(0.0, 0.155, 0.0), bronze_trim)
	_add_box(_warden_root, "WardenPlinthTop", Vector3(0.96, 0.11, 0.96), Vector3(0.0, 0.215, 0.0), stone_plate)

	if collision_enabled:
		var body := StaticBody3D.new()
		body.name = "VaultWardenCollider"
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.56
		sh.height = 2.2
		cs.shape = sh
		cs.position = Vector3(0.0, 1.1, 0.0)
		body.add_child(cs)
		_warden_root.add_child(body)

	# 2. Articulated Armoured Stone-and-Iron Crypt Sentinel Figure (standing atop plinth y = 0.26)
	_warden_body_pivot = Node3D.new()
	_warden_body_pivot.name = "WardenBodyPivot"
	_warden_body_pivot.position = Vector3(0.0, 0.26, 0.0)
	_warden_root.add_child(_warden_body_pivot)

	# Armoured greaves & sabatons
	for sx: float in [-0.19, 0.19]:
		_add_box(_warden_body_pivot, "Sabaton", Vector3(0.18, 0.11, 0.28), Vector3(sx, 0.055, 0.04), iron_dark)  # l10n: ok (the name of a node)
		_add_box(_warden_body_pivot, "Greave", Vector3(0.17, 0.48, 0.19), Vector3(sx, 0.34, 0.0), stone_plate)  # l10n: ok (the name of a node)
		_add_box(_warden_body_pivot, "KneeGuard", Vector3(0.19, 0.14, 0.22), Vector3(sx, 0.56, 0.03), bronze_trim)
		_add_box(_warden_body_pivot, "ThighCuiss", Vector3(0.19, 0.34, 0.21), Vector3(sx, 0.78, 0.0), iron_dark)

	# Belt, waist tassets & rear vault mantle
	_add_box(_warden_body_pivot, "WaistBelt", Vector3(0.60, 0.12, 0.36), Vector3(0.0, 0.98, 0.0), bronze_trim)
	_add_box(_warden_body_pivot, "FrontTabard", Vector3(0.28, 0.52, 0.05), Vector3(0.0, 0.68, 0.18), cloak_mat)
	_add_box(_warden_body_pivot, "TabardTrim", Vector3(0.08, 0.44, 0.06), Vector3(0.0, 0.68, 0.19), bronze_trim)
	_add_box(_warden_body_pivot, "BackCloak", Vector3(0.64, 1.18, 0.07), Vector3(0.0, 0.86, -0.22), cloak_mat)

	# Heavy carved stone-and-iron cuirass + gorget + layered pauldrons
	_add_box(_warden_body_pivot, "CuirassCore", Vector3(0.64, 0.60, 0.38), Vector3(0.0, 1.34, 0.0), stone_plate)
	_add_box(_warden_body_pivot, "ChestPlateTrim", Vector3(0.46, 0.34, 0.42), Vector3(0.0, 1.38, 0.02), iron_dark)
	_add_box(_warden_body_pivot, "ChestVaultCrossV", Vector3(0.07, 0.32, 0.04), Vector3(0.0, 1.38, 0.23), bronze_trim)
	_add_box(_warden_body_pivot, "ChestVaultCrossH", Vector3(0.28, 0.07, 0.04), Vector3(0.0, 1.44, 0.23), bronze_trim)
	_add_cyl(_warden_body_pivot, ScreenWords.w("dungeon.hazards_warden.gorget"), 0.19, 0.24, 0.12, 10, Vector3(0.0, 1.66, 0.0), iron_dark)

	for sx: float in [-0.42, 0.42]:
		var pauldron := _add_box(_warden_body_pivot, "Pauldron", Vector3(0.28, 0.26, 0.36), Vector3(sx, 1.56, 0.0), stone_plate)  # l10n: ok (the name of a node)
		pauldron.rotation.z = -0.22 if sx > 0.0 else 0.22
		var ridge := _add_box(_warden_body_pivot, "PauldronTrim", Vector3(0.30, 0.06, 0.38), Vector3(sx, 1.66, 0.0), bronze_trim)
		ridge.rotation.z = -0.22 if sx > 0.0 else 0.22

	# Great Helm with Crown Crest & Glowing Blue-Amber Visor Slit
	_add_box(_warden_body_pivot, "GreatHelm", Vector3(0.32, 0.36, 0.34), Vector3(0.0, 1.88, 0.01), iron_dark)
	_add_box(_warden_body_pivot, "HelmCrownCrest", Vector3(0.08, 0.14, 0.38), Vector3(0.0, 2.09, 0.0), bronze_trim)
	_add_box(_warden_body_pivot, "HelmBrow", Vector3(0.34, 0.06, 0.36), Vector3(0.0, 1.97, 0.02), bronze_trim)
	var visor := _add_box(_warden_body_pivot, "GlowingVisorSlit", Vector3(0.24, 0.065, 0.04), Vector3(0.0, 1.89, 0.175), _warden_visor_mat)
	visor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_warden_visor_light = OmniLight3D.new()
	_warden_visor_light.name = "WardenVisorLight"
	_warden_visor_light.position = Vector3(0.0, 1.92, 0.34)
	_warden_visor_light.light_color = Color("#5ad4ff")
	_warden_visor_light.light_energy = 1.65
	_warden_visor_light.omni_range = 3.8
	_warden_visor_light.shadow_enabled = false
	_warden_body_pivot.add_child(_warden_visor_light)

	# Left Arm + Riveted Iron-and-Bronze Tower Shield
	_warden_shield_arm = Node3D.new()
	_warden_shield_arm.name = "WardenShieldArm"
	_warden_shield_arm.position = Vector3(-0.46, 1.44, 0.04)
	_warden_body_pivot.add_child(_warden_shield_arm)
	_add_box(_warden_shield_arm, "ArmL", Vector3(0.16, 0.44, 0.16), Vector3(0.0, -0.22, 0.08), iron_dark)
	var shield_p := Node3D.new()
	shield_p.name = "TowerShield"
	_warden_shield = shield_p
	shield_p.position = Vector3(-0.12, -0.34, 0.24)
	shield_p.rotation.y = deg_to_rad(-22.0)
	_warden_shield_arm.add_child(shield_p)
	_add_box(shield_p, "ShieldBody", Vector3(0.56, 1.04, 0.08), Vector3.ZERO, iron_dark)
	_add_box(shield_p, "ShieldRimTop", Vector3(0.60, 0.07, 0.10), Vector3(0.0, 0.50, 0.0), bronze_trim)
	_add_box(shield_p, "ShieldRimBot", Vector3(0.46, 0.07, 0.10), Vector3(0.0, -0.50, 0.0), bronze_trim)
	_add_box(shield_p, "ShieldEmblemV", Vector3(0.08, 0.78, 0.04), Vector3(0.0, 0.0, 0.05), bronze_trim)
	_add_box(shield_p, "ShieldEmblemH", Vector3(0.38, 0.08, 0.04), Vector3(0.0, 0.14, 0.05), bronze_trim)
	_add_cyl(shield_p, "ShieldBoss", 0.08, 0.11, 0.06, 8, Vector3(0.0, 0.14, 0.07), steel_bright).rotation_degrees = Vector3(90.0, 0.0, 0.0)

	# Right Arm + Towering Crypt Halberd
	_warden_weapon_arm = Node3D.new()
	_warden_weapon_arm.name = "WardenWeaponArm"
	_warden_weapon_arm.position = Vector3(0.46, 1.44, 0.04)
	_warden_body_pivot.add_child(_warden_weapon_arm)
	_add_box(_warden_weapon_arm, "ArmR", Vector3(0.16, 0.44, 0.16), Vector3(0.0, -0.22, 0.10), iron_dark)

	var halberd := Node3D.new()
	halberd.name = "CryptHalberd"
	halberd.position = Vector3(0.06, -0.32, 0.24)
	halberd.rotation.x = deg_to_rad(10.0)
	_warden_weapon_arm.add_child(halberd)
	_add_cyl(halberd, "HalberdHaft", 0.026, 0.030, 2.38, 8, Vector3(0.0, 0.22, 0.0), _mat_pbr(Color("#3b2819"), 0.80, 0.08))
	_add_cyl(halberd, "HalberdCollar", 0.044, 0.044, 0.16, 8, Vector3(0.0, 1.18, 0.0), bronze_trim)
	_add_box(halberd, "HalberdAxeBlade", Vector3(0.035, 0.42, 0.34), Vector3(0.0, 1.24, 0.18), steel_bright)
	_add_box(halberd, "HalberdFluke", Vector3(0.030, 0.12, 0.22), Vector3(0.0, 1.28, -0.12), steel_bright)
	_add_cyl(halberd, "HalberdSpearTip", 0.008, 0.048, 0.36, 6, Vector3(0.0, 1.58, 0.0), steel_bright)

	# Floating Iron Seal Halo above Warden once defeated / seal awarded
	var seal_mesh := TorusMesh.new()
	seal_mesh.inner_radius = 0.24
	seal_mesh.outer_radius = 0.275
	_warden_seal_ring = MeshInstance3D.new()
	_warden_seal_ring.name = "WardenIronSealHalo"
	_warden_seal_ring.mesh = seal_mesh
	_warden_seal_ring.position = Vector3(0.0, 3.12, 0.0)      # clear of his crest: he is 2.6 m and stands on the plinth
	_warden_seal_ring.material_override = _mat_glow(Color("#4ae8a4"), 1.6)
	_warden_seal_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warden_seal_ring.visible = false
	_warden_root.add_child(_warden_seal_ring)


func _sync_all_3d_visuals() -> void:
	for bid: String in BRAZIER_ORDER:
		_sync_brazier_visual(bid)
	for tid: String in TRAP_ORDER:
		_sync_trap_visual(tid)
	_sync_warden_visual(active_slot_id)


func _sync_brazier_visual(brazier_id: String) -> void:
	if not _brazier_nodes.has(brazier_id) or not _braziers.has(brazier_id):
		return
	var lit := bool((_braziers[brazier_id] as Dictionary).get("lit", false))
	var bn: Dictionary = _brazier_nodes[brazier_id]
	var lt: OmniLight3D = bn["light"] as OmniLight3D
	var em: StandardMaterial3D = bn["ember_mat"] as StandardMaterial3D
	if em != null:
		if lit:
			em.albedo_color = Color("#ff8828")
			em.emission_enabled = true
			em.emission = Color("#ff6214")
			em.emission_energy_multiplier = 2.5
		else:
			em.albedo_color = Color("#1d1e22")
			em.emission_enabled = false
			em.emission_energy_multiplier = 0.0
	for fl: MeshInstance3D in (bn["flames"] as Array):
		if is_instance_valid(fl):
			fl.visible = lit
	for mrec: Dictionary in (bn["motes"] as Array):
		var mn: MeshInstance3D = mrec["node"] as MeshInstance3D
		if is_instance_valid(mn):
			mn.visible = lit
	if is_instance_valid(lt):
		lt.light_energy = 2.85 if lit else 0.0


func _sync_trap_visual(trap_id: String) -> void:
	if not _trap_nodes.has(trap_id) or not _traps.has(trap_id):
		return
	var st := String((_traps[trap_id] as Dictionary).get("state", "armed"))
	var asleep := plates_asleep and st != "disarmed"
	if asleep:
		st = "disarmed"                     # down flush and its darts drawn in, but without the light of one made safe
	var tn: Dictionary = _trap_nodes[trap_id]
	var plate: Node3D = tn["plate"] as Node3D
	var smat: StandardMaterial3D = tn["status_mat"] as StandardMaterial3D
	var flt: OmniLight3D = tn["flash_light"] as OmniLight3D

	if is_instance_valid(plate):
		plate.position.y = 0.014 if st == "disarmed" else (0.018 if st == "triggered" else 0.038)
	if smat != null:
		if st == "disarmed":
			smat.albedo_color = Color("#72f0b4")
			smat.emission = Color("#34d88c")
			smat.emission_energy_multiplier = 0.0 if asleep else 1.15
		elif st == "triggered":
			smat.albedo_color = Color("#ffe086")
			smat.emission = Color("#ff9828")
			smat.emission_energy_multiplier = 2.6
		else:
			smat.albedo_color = Color("#ff9068")
			smat.emission = Color("#e85232")
			smat.emission_energy_multiplier = 1.45
	for dn: Node3D in (tn["dart_nodes"] as Array):
		if is_instance_valid(dn):
			dn.visible = (st != "disarmed")
	if is_instance_valid(flt):
		if st == "disarmed":
			flt.light_color = Color("#4ae89e")
			flt.light_energy = 0.0 if asleep else 0.45
		elif st == "triggered":
			flt.light_color = Color("#ffaa38")
			flt.light_energy = 2.2
		else:
			flt.light_color = Color("#ff683a")
			flt.light_energy = 0.75


func _sync_warden_visual(slot_id: int) -> void:
	if not is_instance_valid(_warden_root):
		return
	var duel := get_warden_duel_state(slot_id)
	var status := String(duel.get("status", "active"))
	var tel: Dictionary = duel.get("telegraph", {}) as Dictionary
	var arc := String(tel.get("arc", duel.get("next_warden_arc", "HIGH")))
	var staggered := bool(duel.get("warden_staggered", false))
	var seal_ok := bool(duel.get("iron_seal_awarded", false))

	if _warden_visor_mat != null and is_instance_valid(_warden_visor_light):
		if status == "victory":
			_warden_visor_mat.emission = Color("#46e8a4")
			_warden_visor_mat.albedo_color = Color("#88fcd0")
			_warden_visor_light.light_color = Color("#46e8a4")
			_warden_visor_light.light_energy = 1.4
		elif arc == "UNBLOCKABLE_HEAVY":
			_warden_visor_mat.emission = Color("#ff9e2c")
			_warden_visor_mat.albedo_color = Color("#ffe088")
			_warden_visor_light.light_color = Color("#ff9e2c")
			_warden_visor_light.light_energy = 2.4
		elif staggered:
			_warden_visor_mat.emission = Color("#72d4ff")
			_warden_visor_mat.albedo_color = Color("#b8ebff")
			_warden_visor_light.light_color = Color("#72d4ff")
			_warden_visor_light.light_energy = 1.9
		else:
			# Iconic cool blue-amber guardian glow
			_warden_visor_mat.emission = Color("#58c6ff")
			_warden_visor_mat.albedo_color = Color("#a8e4ff")
			_warden_visor_light.light_color = Color("#66ccff")
			_warden_visor_light.light_energy = 1.75

	if is_instance_valid(_warden_weapon_arm) and not live_posed:
		if status == "victory":
			_warden_weapon_arm.rotation_degrees = Vector3(24.0, 0.0, -8.0)
		elif staggered:
			_warden_weapon_arm.rotation_degrees = Vector3(-18.0, 14.0, 26.0)
		elif arc == "UNBLOCKABLE_HEAVY":
			_warden_weapon_arm.rotation_degrees = Vector3(-52.0, 0.0, -12.0)
		elif arc == "HIGH":
			_warden_weapon_arm.rotation_degrees = Vector3(-34.0, 0.0, -6.0)
		elif arc == "LEFT":
			_warden_weapon_arm.rotation_degrees = Vector3(-12.0, -28.0, 18.0)
		elif arc == "RIGHT":
			_warden_weapon_arm.rotation_degrees = Vector3(-12.0, 24.0, -24.0)
		else:
			_warden_weapon_arm.rotation_degrees = Vector3(18.0, 0.0, 0.0)

	if is_instance_valid(_warden_shield_arm) and not live_posed:
		if status == "victory":
			_warden_shield_arm.rotation_degrees = Vector3(14.0, 16.0, 10.0)
		elif staggered:
			_warden_shield_arm.rotation_degrees = Vector3(-8.0, -26.0, -18.0)
		else:
			_warden_shield_arm.rotation_degrees = Vector3(0.0, 0.0, 0.0)

	if is_instance_valid(_warden_seal_ring):
		_warden_seal_ring.visible = seal_ok and not live_posed


func step_visuals(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta
	var t := elapsed_s

	# 1. Deterministic warm orange brazier flame & ember flicker (ZERO raw RNG!)
	for bi in BRAZIER_ORDER.size():
		var bid := BRAZIER_ORDER[bi]
		if not bool((_braziers.get(bid, {}) as Dictionary).get("lit", false)):
			continue
		var bn: Dictionary = _brazier_nodes.get(bid, {})
		if bn.is_empty():
			continue
		var ph := float(bi) * 1.37
		var flk := 1.0 + 0.11 * sin(t * 7.4 + ph) + 0.06 * cos(t * 13.7 + ph * 1.7)
		var lt: OmniLight3D = bn["light"] as OmniLight3D
		if is_instance_valid(lt):
			lt.light_energy = 2.85 * flk
		var flames: Array = bn["flames"]
		for fi in flames.size():
			var fl: MeshInstance3D = flames[fi] as MeshInstance3D
			if is_instance_valid(fl):
				var sy := 0.96 + 0.16 * sin(t * (9.2 + float(fi) * 2.1) + ph)
				var sx := 0.94 + 0.08 * cos(t * (6.8 + float(fi) * 1.4) + ph)
				fl.scale = Vector3(sx, sy, sx)
		for mrec: Dictionary in (bn["motes"] as Array):
			var mn: MeshInstance3D = mrec["node"] as MeshInstance3D
			if is_instance_valid(mn):
				var cyc := fposmod(t * float(mrec["speed"]) + float(mrec["phase"]), 1.0)
				var ang := float(mrec["angle"]) + t * 0.9
				var rad := 0.10 + cyc * 0.12
				mn.position = Vector3(cos(ang) * rad, 1.12 + cyc * 0.62, sin(ang) * rad)
				var ms := 1.0 - cyc * 0.65
				mn.scale = Vector3(ms, ms, ms)

	# 2. Trap step cooldown ticking & auto spring re-cock + dart-flash decay
	for tid: String in TRAP_ORDER:
		var tr: Dictionary = _traps[tid]
		var cd := float(tr["cooldown_remaining_s"])
		if cd > 0.0:
			cd = maxf(0.0, cd - delta)
			tr["cooldown_remaining_s"] = cd
			if cd <= 0.0 and String(tr["state"]) == "triggered":
				_rearm_trap_in_sim(tid)
				_refresh_overlay_ui()
		var flt_s := float(tr["flash_timer_s"])
		if flt_s > 0.0:
			tr["flash_timer_s"] = maxf(0.0, flt_s - delta)
			var tn: Dictionary = _trap_nodes.get(tid, {})
			var fl: OmniLight3D = tn.get("flash_light", null) as OmniLight3D
			if is_instance_valid(fl):
				fl.light_energy = 0.75 + 2.2 * (float(tr["flash_timer_s"]) / 0.75)

	# 3. Vault Warden subtle breathing sway & floating Iron Seal halo
	if is_instance_valid(_warden_body_pivot) and not live_posed:
		_warden_body_pivot.position.y = 0.26 + 0.012 * sin(t * 2.2)
	if is_instance_valid(_warden_seal_ring) and _warden_seal_ring.visible:
		_warden_seal_ring.rotation.y = t * 0.85
		_warden_seal_ring.position.y = 3.12 + 0.03 * sin(t * 2.9)


# ==============================================================================
# Upright Dark-Stone UiSkin Overlays (Trap Disarm & Vault Warden Duel)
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
	_overlay_canvas.name = "HazardsWardenCanvas"
	_overlay_canvas.layer = 24
	add_child(_overlay_canvas)

	# 1. Diegetic Proximity Prompt Pill
	var prompt_host := Control.new()
	prompt_host.name = "HazardsPromptHost"
	prompt_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_host.rotation = 0.0
	_overlay_canvas.add_child(prompt_host)

	var prompt_anchor := CenterContainer.new()
	prompt_anchor.name = "HazardsPromptAnchor"
	prompt_anchor.anchor_left = 0.0
	prompt_anchor.anchor_right = 1.0
	prompt_anchor.anchor_top = 0.84
	prompt_anchor.anchor_bottom = 0.92
	prompt_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_anchor.rotation = 0.0
	prompt_host.add_child(prompt_anchor)

	_prompt_panel = _make_card_panel(Color(0.06, 0.10, 0.10, 0.93), Color("#d4a848"), 18, 9, 2, 2)
	_prompt_panel.name = "HazardsPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	prompt_anchor.add_child(_prompt_panel)

	_prompt_label = _make_label("", 14, Color("#f2e4c4"), _font_label)
	_prompt_label.name = "HazardsPromptLabel"
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(_prompt_label)

	# 2. Upright Docked Right-Hand Dark-Stone Panel (fits cleanly at BOTH 1280x720 and 1920x1080!)
	_panel_root = Control.new()
	_panel_root.name = "HazardsOverlayRoot"
	_panel_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel_root.rotation = 0.0
	_panel_root.visible = false
	_overlay_canvas.add_child(_panel_root)

	_main_panel = PanelContainer.new()
	_main_panel.name = "HazardsWardenPanel"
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
	outer_sb.bg_color = Color(0.068, 0.106, 0.106, 0.96)
	outer_sb.border_color = Color("#c89e48")
	outer_sb.set_border_width_all(2)
	outer_sb.set_corner_radius_all(2)
	outer_sb.content_margin_left = 20
	outer_sb.content_margin_right = 20
	outer_sb.content_margin_top = 16
	outer_sb.content_margin_bottom = 14
	_main_panel.add_theme_stylebox_override(&"panel", outer_sb)
	_panel_root.add_child(_main_panel)

	var main_vb := VBoxContainer.new()
	main_vb.name = "HazardsMainColumn"
	main_vb.add_theme_constant_override(&"separation", 9)
	main_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vb.rotation = 0.0
	_main_panel.add_child(main_vb)

	# --- Shared Header Row ---
	var hdr := HBoxContainer.new()
	hdr.name = "HazardsHeaderRow"
	hdr.add_theme_constant_override(&"separation", 8)
	hdr.rotation = 0.0
	main_vb.add_child(hdr)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override(&"separation", 2)
	title_vb.rotation = 0.0
	hdr.add_child(title_vb)

	_lbl_panel_title = _make_label(ScreenWords.w("dungeon.hazards_warden.vault_warden_crypt_sentinel"), 18, Color("#f4e6c6"), _font_title)
	_lbl_panel_title.name = "HazardsTitleLabel"
	_lbl_panel_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_vb.add_child(_lbl_panel_title)

	_lbl_panel_subtitle = _make_label(ScreenWords.w("screen.warden.subtitle_idle"), 10, Color("#a8ccc0"), _font_label)
	_lbl_panel_subtitle.name = "HazardsSubtitleLabel"
	_lbl_panel_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_vb.add_child(_lbl_panel_subtitle)

	_pill_panel_status = _make_status_pill(ScreenWords.w("dungeon.hazards_warden.active"), Color("#1d2b2a"), Color("#f2dc9b"), Color("#c89d46"))
	_pill_panel_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(_pill_panel_status)

	var close_btn := _make_action_button(ScreenWords.w("dungeon.hazards_warden.close"), "BtnHazardsClose", true)
	close_btn.pressed.connect(func() -> void: close_panel())
	hdr.add_child(close_btn)

	# --- Shared Vault Illumination & Salvage Strip ---
	var strip_row := HBoxContainer.new()
	strip_row.name = "VaultTacticalStrip"
	strip_row.add_theme_constant_override(&"separation", 6)
	strip_row.rotation = 0.0
	main_vb.add_child(strip_row)

	var sp_b := _make_card_panel(Color("#141f20"), Color("#b68438"), 8, 4, 2, 1)
	sp_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_brazier_strip = _make_label(ScreenWords.w("dungeon.hazards_warden.braziers_0_4_lit"), 10, Color("#ffd890"), _font_label)
	_lbl_brazier_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp_b.add_child(_lbl_brazier_strip)
	strip_row.add_child(sp_b)

	var sp_s := _make_card_panel(Color("#141f20"), Color("#4c8e9e"), 8, 4, 2, 1)
	sp_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_sightline_strip = _make_label(ScreenWords.w("dungeon.hazards_warden.sightline_0"), 10, Color("#96e8f8"), _font_label)
	_lbl_sightline_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp_s.add_child(_lbl_sightline_strip)
	strip_row.add_child(sp_s)

	var sp_v := _make_card_panel(Color("#141f20"), Color("#54a87e"), 8, 4, 2, 1)
	sp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_salvage_strip = _make_label(ScreenWords.w("dungeon.hazards_warden.salvage_0_parts_0p"), 10, Color("#a8f2cc"), _font_label)
	_lbl_salvage_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sp_v.add_child(_lbl_salvage_strip)
	strip_row.add_child(sp_v)

	# --- Scrollable Content Body (zero clipping at 1280x720 and 1920x1080!) ---
	var scroller := ScrollContainer.new()
	scroller.name = "HazardsBodyScroll"
	scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.rotation = 0.0
	main_vb.add_child(scroller)

	var body_host := VBoxContainer.new()
	body_host.name = "HazardsBodyHost"
	body_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_host.add_theme_constant_override(&"separation", 8)
	body_host.rotation = 0.0
	scroller.add_child(body_host)

	body_host.add_child(_build_trap_disarm_view())
	body_host.add_child(_build_warden_duel_view())

	# --- Shared Telemetry & Receipt Footer ---
	var footer_box := _make_card_panel(Color(0.048, 0.078, 0.080, 0.95), Color("#466a64"), 10, 7, 2, 1)
	footer_box.name = "HazardsTelemetryFooter"
	footer_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.add_child(footer_box)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 3)
	fvb.rotation = 0.0
	footer_box.add_child(fvb)

	_lbl_footer_meta = _make_label(ScreenWords.w("screen.warden.footer"), 10, Color("#9ad8c4"), _font_label)
	_lbl_footer_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(_lbl_footer_meta)

	_lbl_footer_receipt = _make_label(ScreenWords.w("dungeon.hazards_warden.awaiting_interaction"), 13, Color("#e4decb"), _font_body)
	_lbl_footer_receipt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(_lbl_footer_receipt)


func _build_trap_disarm_view() -> VBoxContainer:
	_trap_view_box = VBoxContainer.new()
	_trap_view_box.name = "TrapDisarmView"
	_trap_view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trap_view_box.add_theme_constant_override(&"separation", 8)
	_trap_view_box.rotation = 0.0
	_trap_view_box.visible = false

	var card := _make_card_panel(Color(0.056, 0.084, 0.090, 0.95), Color("#d49e3c"), 12, 10, 2, 1)
	card.name = "TrapMechanismCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_trap_view_box.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	vb.rotation = 0.0
	card.add_child(vb)

	var th := HBoxContainer.new()
	th.rotation = 0.0
	vb.add_child(th)
	_lbl_trap_name = _make_label(ScreenWords.w("dungeon.hazards_warden.bronze_dart_pressure_plate"), 15, Color("#f4e6c6"), _font_body_bold)
	_lbl_trap_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_trap_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	th.add_child(_lbl_trap_name)
	_pill_trap_glyph = _make_status_pill(ScreenWords.w("dungeon.hazards_warden.warn_tri_armed"), Color("#3b1c16"), Color("#ffbe94"), Color("#cc643c"))
	th.add_child(_pill_trap_glyph)

	_lbl_trap_meta = _make_label(ScreenWords.w("dungeon.hazards_warden.mechanism_tripwire_crossbow"), 13, Color("#b8d4cc"), _font_body)
	_lbl_trap_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_trap_meta)

	_lbl_trap_detail = _make_label(ScreenWords.w("dungeon.hazards_warden.inspect_the_brass_dart_slit"), 13, Color("#dcd6c4"), _font_body)
	_lbl_trap_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_trap_detail)

	var btn_grid := GridContainer.new()
	btn_grid.name = "TrapActionButtonsGrid"
	btn_grid.columns = 2
	btn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_grid.add_theme_constant_override(&"h_separation", 8)
	btn_grid.add_theme_constant_override(&"v_separation", 8)
	btn_grid.rotation = 0.0
	_trap_view_box.add_child(btn_grid)

	_btn_trap_inspect = _make_action_button(ScreenWords.w("dungeon.hazards_warden.inspect_mechanism"), "BtnTrapInspect", false)
	_btn_trap_inspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_trap_inspect.pressed.connect(func() -> void: action_trap_inspect(active_trap_id, active_slot_id))
	btn_grid.add_child(_btn_trap_inspect)

	_btn_trap_disarm = _make_action_button(ScreenWords.w("dungeon.hazards_warden.careful_tension_disarm"), "BtnTrapDisarm", true)
	_btn_trap_disarm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_trap_disarm.pressed.connect(func() -> void: action_trap_disarm_step(active_trap_id, active_slot_id))
	btn_grid.add_child(_btn_trap_disarm)

	_btn_trap_salvage = _make_action_button(ScreenWords.w("dungeon.hazards_warden.salvage_bronze_dart_parts"), "BtnTrapSalvage", false)
	_btn_trap_salvage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_trap_salvage.pressed.connect(func() -> void: action_trap_salvage(active_trap_id, active_slot_id))
	_trap_view_box.add_child(_btn_trap_salvage)

	return _trap_view_box


func _build_warden_duel_view() -> VBoxContainer:
	_warden_view_box = VBoxContainer.new()
	_warden_view_box.name = "WardenDuelView"
	_warden_view_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warden_view_box.add_theme_constant_override(&"separation", 8)
	_warden_view_box.rotation = 0.0
	_warden_view_box.visible = false

	# 1. Two-Column Combatant Vitals Grid (Delver vs Vault Warden)
	var vgrid := GridContainer.new()
	vgrid.name = "DuelVitalsGrid"
	vgrid.columns = 2
	vgrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vgrid.add_theme_constant_override(&"h_separation", 8)
	vgrid.add_theme_constant_override(&"v_separation", 6)
	vgrid.rotation = 0.0
	_warden_view_box.add_child(vgrid)

	# Left Card: Delver (Player Slot)
	var p_card := _make_card_panel(Color(0.055, 0.085, 0.092, 0.95), Color("#4c8e9e"), 10, 8, 2, 1)
	p_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override(&"separation", 5)
	pvb.rotation = 0.0
	p_card.add_child(pvb)
	pvb.add_child(_make_label(ScreenWords.w("dungeon.hazards_warden.delver_blade_mail"), 11, Color("#8ceaf8"), _font_label))
	_lbl_player_vitals = _make_label(ScreenWords.w("dungeon.hazards_warden.hp_100_100_stam_100_100"), 13, Color("#f2ece0"), _font_body_bold)
	_lbl_player_vitals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb.add_child(_lbl_player_vitals)
	_bar_player_hp = _make_vital_bar(Color("#38b878"), 100.0)
	pvb.add_child(_bar_player_hp)
	_bar_player_stam = _make_vital_bar(Color("#d8a842"), 100.0)
	pvb.add_child(_bar_player_stam)
	_lbl_player_status = _make_label(ScreenWords.w("dungeon.hazards_warden.guard_ready"), 12, Color("#b8d2cc"), _font_body)
	_lbl_player_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pvb.add_child(_lbl_player_status)
	vgrid.add_child(p_card)

	# Right Card: Vault Warden Crypt Sentinel
	var w_card := _make_card_panel(Color(0.068, 0.078, 0.092, 0.95), Color("#d49e3c"), 10, 8, 2, 1)
	w_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override(&"separation", 5)
	wvb.rotation = 0.0
	w_card.add_child(wvb)
	wvb.add_child(_make_label(ScreenWords.w("dungeon.hazards_warden.vault_warden_halberd_stone"), 11, Color("#ffd882"), _font_label))
	_lbl_warden_vitals = _make_label(ScreenWords.w("dungeon.hazards_warden.hp_120_120_poise_55_55"), 13, Color("#f2ece0"), _font_body_bold)
	_lbl_warden_vitals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wvb.add_child(_lbl_warden_vitals)
	_bar_warden_hp = _make_vital_bar(Color("#d45642"), 120.0)
	wvb.add_child(_bar_warden_hp)
	_bar_warden_poise = _make_vital_bar(Color("#62b8f0"), 55.0)
	wvb.add_child(_bar_warden_poise)
	_lbl_warden_status = _make_label(ScreenWords.w("dungeon.hazards_warden.posture_guarded"), 12, Color("#d4c8b2"), _font_body)
	_lbl_warden_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wvb.add_child(_lbl_warden_status)
	vgrid.add_child(w_card)

	# 2. Telegraphed Warden Intent Banner (G-33 Colour-Blind Shape Glyph!)
	_intent_banner_panel = _make_card_panel(Color(0.095, 0.082, 0.070, 0.96), Color("#e6aa42"), 12, 8, 2, 2)
	_intent_banner_panel.name = "WardenTelegraphBanner"
	_intent_banner_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warden_view_box.add_child(_intent_banner_panel)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override(&"separation", 3)
	ivb.rotation = 0.0
	_intent_banner_panel.add_child(ivb)

	_lbl_intent_title = _make_label(ScreenWords.w("dungeon.hazards_warden.warden_intent_up_tri_high"), 13, Color("#ffe292"), _font_label)
	_lbl_intent_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(_lbl_intent_title)

	_lbl_intent_detail = _make_label(ScreenWords.w("dungeon.hazards_warden.use_timed_parry_to_stagger"), 13, Color("#e8e0ce"), _font_body)
	_lbl_intent_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ivb.add_child(_lbl_intent_detail)

	# 3. Five Live CombatFeel Action Buttons + Reset Sparring Challenge
	var act_grid := GridContainer.new()
	act_grid.name = "DuelActionsGrid"
	act_grid.columns = 2
	act_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_grid.add_theme_constant_override(&"h_separation", 8)
	act_grid.add_theme_constant_override(&"v_separation", 7)
	act_grid.rotation = 0.0
	_warden_view_box.add_child(act_grid)

	_btn_duel_quick = _make_action_button(ScreenWords.w("dungeon.hazards_warden.quick_slash"), "BtnDuelQuickSlash", false)
	_btn_duel_quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_duel_quick.pressed.connect(func() -> void: action_warden_duel_move("quick_slash", active_slot_id))
	act_grid.add_child(_btn_duel_quick)

	_btn_duel_heavy = _make_action_button(ScreenWords.w("dungeon.hazards_warden.heavy_overhead"), "BtnDuelHeavyOverhead", true)
	_btn_duel_heavy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_duel_heavy.pressed.connect(func() -> void: action_warden_duel_move("heavy_overhead", active_slot_id))
	act_grid.add_child(_btn_duel_heavy)

	_btn_duel_parry = _make_action_button(ScreenWords.w("dungeon.hazards_warden.timed_parry"), "BtnDuelTimedParry", true)
	_btn_duel_parry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_duel_parry.pressed.connect(func() -> void: action_warden_duel_move("timed_parry", active_slot_id))
	act_grid.add_child(_btn_duel_parry)

	_btn_duel_dodge = _make_action_button(ScreenWords.w("dungeon.hazards_warden.sidestep_dodge"), "BtnDuelSidestepDodge", false)
	_btn_duel_dodge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_duel_dodge.pressed.connect(func() -> void: action_warden_duel_move("sidestep_dodge", active_slot_id))
	act_grid.add_child(_btn_duel_dodge)

	_btn_duel_yield = _make_action_button(ScreenWords.w("dungeon.hazards_warden.yield_retreat"), "BtnDuelYield", false)
	_btn_duel_yield.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_duel_yield.pressed.connect(func() -> void: action_warden_duel_move("yield_retreat", active_slot_id))
	act_grid.add_child(_btn_duel_yield)

	_btn_duel_reset = _make_action_button(ScreenWords.w("dungeon.hazards_warden.reset_sparring_challenge"), "BtnDuelReset", false)
	_btn_duel_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_duel_reset.pressed.connect(func() -> void: action_warden_reset_sparring(active_slot_id))
	act_grid.add_child(_btn_duel_reset)

	# 4. Warden's Iron Seal Trophy Strip
	var seal_box := _make_card_panel(Color(0.070, 0.112, 0.098, 0.96), Color("#8c7c48"), 10, 7, 2, 1)
	seal_box.name = "WardenSealBox"
	seal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_warden_view_box.add_child(seal_box)

	_lbl_seal_banner = _make_label(ScreenWords.w("dungeon.hazards_warden.trophy_defeat_the_vault_warden"), 13, Color("#e8dcba"), _font_body_bold)
	_lbl_seal_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	seal_box.add_child(_lbl_seal_banner)

	# 5. Live CombatFeel Exchange Log & Sunken Vault Gauntlet Ledger (fills panel cleanly with high-signal info!)
	var log_grid := GridContainer.new()
	log_grid.name = "DuelLogAndVaultGrid"
	log_grid.columns = 2
	log_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_grid.add_theme_constant_override(&"h_separation", 8)
	log_grid.add_theme_constant_override(&"v_separation", 6)
	log_grid.rotation = 0.0
	_warden_view_box.add_child(log_grid)

	var log_card := _make_card_panel(Color(0.052, 0.080, 0.086, 0.95), Color("#4c8e9e"), 10, 8, 2, 1)
	log_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 4)
	lvb.rotation = 0.0
	log_card.add_child(lvb)
	lvb.add_child(_make_label(ScreenWords.w("dungeon.hazards_warden.combatfeel_exchange_log"), 10, Color("#8ceaf8"), _font_label))
	_lbl_duel_log_body = _make_label(ScreenWords.w("dungeon.hazards_warden.awaiting_first_exchange"), 12, Color("#dcd6c6"), _font_body)
	_lbl_duel_log_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvb.add_child(_lbl_duel_log_body)
	log_grid.add_child(log_card)

	var v_card := _make_card_panel(Color(0.052, 0.080, 0.086, 0.95), Color("#b68438"), 10, 8, 2, 1)
	v_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vvb := VBoxContainer.new()
	vvb.add_theme_constant_override(&"separation", 4)
	vvb.rotation = 0.0
	v_card.add_child(vvb)
	vvb.add_child(_make_label(ScreenWords.w("dungeon.hazards_warden.vault_gauntlet_status"), 10, Color("#ffd882"), _font_label))
	_lbl_vault_overview_body = _make_label(ScreenWords.w("dungeon.hazards_warden.braziers_0_4_lit_traps_0_3"), 12, Color("#dcd6c6"), _font_body)
	_lbl_vault_overview_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vvb.add_child(_lbl_vault_overview_body)
	log_grid.add_child(v_card)

	return _warden_view_box


func _refresh_overlay_ui() -> void:
	if not is_instance_valid(_main_panel):
		return
	var prof: Dictionary = _slot_profiles.get(active_slot_id, {})
	var actor_nm := String(prof.get("actor_name", ScreenWords.w("dungeon.hazards_warden.delver_slot_2", {"active_slot_id": active_slot_id})))
	var lit_n := get_lit_brazier_count()
	var sight_pct := get_sightline_bonus_milli() / 10
	var parts_n := int(prof.get("bronze_dart_parts", 0))
	var pence_n := int(prof.get("salvage_pence", 0))

	if is_instance_valid(_lbl_brazier_strip):
		_lbl_brazier_strip.text = ScreenWords.w("dungeon.hazards_warden.braziers_lit", {"lit_n": int(lit_n), "brazier_order": BRAZIER_ORDER.size()})
	if is_instance_valid(_lbl_sightline_strip):
		_lbl_sightline_strip.text = ScreenWords.w("dungeon.hazards_warden.sightline", {"sight_pct": int(sight_pct)})
	if is_instance_valid(_lbl_salvage_strip):
		_lbl_salvage_strip.text = ScreenWords.w("dungeon.hazards_warden.salvage_parts_p", {"parts_n": parts_n, "pence_n": pence_n})

	var is_trap := (active_panel_mode == "trap")
	if is_instance_valid(_trap_view_box):
		_trap_view_box.visible = is_trap
	if is_instance_valid(_warden_view_box):
		_warden_view_box.visible = not is_trap

	if is_trap:
		var tr := get_trap_state(active_trap_id)
		var st := String(tr.get("state", "armed"))
		var sp: Dictionary = LockpickTrapStealthSim.TRAP_SPECS.get(String(tr.get("trap_type", "tripwire_crossbow")), {})
		var steps_map: Dictionary = tr.get("steps_done_by_slot", {}) as Dictionary
		var steps_done := int(steps_map.get(active_slot_id, 0))
		var steps_req := int(tr.get("steps_required", 2))
		var salvaged := bool(tr.get("parts_salvaged", false))

		if is_instance_valid(_lbl_panel_title):
			_lbl_panel_title.text = ScreenWords.w("dungeon.hazards_warden.sunken_vault_trap_disarm")
		if is_instance_valid(_lbl_panel_subtitle):
			_lbl_panel_subtitle.text = ScreenWords.w("screen.warden.subtitle_trap", {"name": PlayerWords.name_for(active_slot_id, actor_nm)})
		_update_status_pill(_pill_panel_status, st.to_upper(), st == "disarmed", st != "disarmed")

		if is_instance_valid(_lbl_trap_name):
			_lbl_trap_name.text = String(tr.get("label", active_trap_id)).to_upper()
		_update_status_pill(
			_pill_trap_glyph,
			ScreenWords.w("screen.warden.trap_disarmed") if st == "disarmed" else ScreenWords.w("screen.warden.trap_state", {"state": st.capitalize()}),
			st == "disarmed",
			st != "disarmed"
		)
		if is_instance_valid(_lbl_trap_meta):
			var dc_m := int(sp.get("disarm_dc_milli", 420))
			_lbl_trap_meta.text = ScreenWords.w("screen.warden.trap_meta", {
				"trap": String(sp.get("label", ScreenWords.w("screen.warden.trap_default"))),
				"done": steps_req if st == "disarmed" else steps_done,
				"req": steps_req,
				"difficulty": ScreenWords.w("screen.warden.difficulty_easy" if dc_m < 350 else ("screen.warden.difficulty_fair" if dc_m < 550 else "screen.warden.difficulty_hard")),
				"fired": int(tr.get("times_triggered", 0)),
			})
		if is_instance_valid(_lbl_trap_detail):
			if st == "disarmed":
				_lbl_trap_detail.text = ScreenWords.w("dungeon.hazards_warden.pressure_plate_recessed", {"salvaged": (
					ScreenWords.w("dungeon.hazards_warden.bronze_dart_parts_salvaged") if salvaged else ScreenWords.w("dungeon.hazards_warden.ready_to_salvage_2_bronze_dart")
				)})
			else:
				_lbl_trap_detail.text = ScreenWords.w("screen.warden.trap_detail", {"pct": sight_pct})
		if is_instance_valid(_btn_trap_disarm):
			_btn_trap_disarm.disabled = (st == "disarmed")
		if is_instance_valid(_btn_trap_salvage):
			_btn_trap_salvage.disabled = (st != "disarmed" or salvaged)
	else:
		var duel := get_warden_duel_state(active_slot_id)
		var status := String(duel.get("status", "active"))
		var p_hp := int(duel.get("player_hp_milli", 100000)) / 1000
		var p_mhp := maxi(1, int(duel.get("player_max_hp_milli", 100000)) / 1000)
		var p_st := int(duel.get("player_stamina_milli", 100000)) / 1000
		var p_mst := maxi(1, int(duel.get("player_max_stamina_milli", 100000)) / 1000)
		var w_hp := int(duel.get("warden_hp_milli", 120000)) / 1000
		var w_mhp := maxi(1, int(duel.get("warden_max_hp_milli", 120000)) / 1000)
		var w_po := int(duel.get("warden_poise_milli", 55000)) / 1000
		var w_mpo := maxi(1, int(duel.get("warden_max_poise_milli", 55000)) / 1000)
		var riposte_ready := bool(duel.get("player_riposte_ready", false))
		var w_stag := bool(duel.get("warden_staggered", false))
		var seal_ok := bool(duel.get("iron_seal_awarded", false))
		var tel: Dictionary = duel.get("telegraph", {}) as Dictionary

		if is_instance_valid(_lbl_panel_title):
			_lbl_panel_title.text = ScreenWords.w("dungeon.hazards_warden.vault_warden_crypt_sentinel")
		if is_instance_valid(_lbl_panel_subtitle):
			_lbl_panel_subtitle.text = ScreenWords.w("screen.warden.subtitle_duel", {
				"name": PlayerWords.name_for(active_slot_id, actor_nm), "beat": int(duel.get("turn_index", 0)),
			})
		_update_status_pill(
			_pill_panel_status,
			ScreenWords.w("dungeon.hazards_warden.victory_seal") if status == "victory" else status.to_upper(),
			status == "victory",
			status == "defeat"
		)

		if is_instance_valid(_lbl_player_vitals):
			_lbl_player_vitals.text = ScreenWords.w("dungeon.hazards_warden.hp_stam", {"p_hp": p_hp, "p_mhp": p_mhp, "p_st": p_st, "p_mst": p_mst})
		if is_instance_valid(_bar_player_hp):
			_bar_player_hp.max_value = float(p_mhp)
			_bar_player_hp.value = float(p_hp)
		if is_instance_valid(_bar_player_stam):
			_bar_player_stam.max_value = float(p_mst)
			_bar_player_stam.value = float(p_st)
		if is_instance_valid(_lbl_player_status):
			_lbl_player_status.text = ScreenWords.w("dungeon.hazards_warden.riposte_window_open") if riposte_ready else (ScreenWords.w("dungeon.hazards_warden.parries_dodges", {"perfect_parries": int(duel.get("perfect_parries", 0)), "dodges_landed": int(duel.get("dodges_landed", 0))}))

		if is_instance_valid(_lbl_warden_vitals):
			_lbl_warden_vitals.text = ScreenWords.w("dungeon.hazards_warden.hp_poise", {"w_hp": w_hp, "w_mhp": w_mhp, "w_po": w_po, "w_mpo": w_mpo})
		if is_instance_valid(_bar_warden_hp):
			_bar_warden_hp.max_value = float(w_mhp)
			_bar_warden_hp.value = float(w_hp)
		if is_instance_valid(_bar_warden_poise):
			_bar_warden_poise.max_value = float(w_mpo)
			_bar_warden_poise.value = float(w_po)
		if is_instance_valid(_lbl_warden_status):
			_lbl_warden_status.text = ScreenWords.w("dungeon.hazards_warden.defeated_saluting") if status == "victory" else (ScreenWords.w("dungeon.hazards_warden.staggered_exposed") if w_stag else ScreenWords.w("dungeon.hazards_warden.posture_guarded"))

		if is_instance_valid(_lbl_intent_title) and is_instance_valid(_lbl_intent_detail):
			if status == "victory":
				_restyle_panel(_intent_banner_panel, Color(0.075, 0.160, 0.122, 0.97), Color("#54e89c"))
				_lbl_intent_title.text = ScreenWords.w("dungeon.hazards_warden.vault_warden_defeated_wardens")
				_lbl_intent_detail.text = ScreenWords.w("dungeon.hazards_warden.honourable_victory_recorded_in", {"turn_index": int(duel.get("turn_index", 0)), "perfect_parries": int(duel.get("perfect_parries", 0))})
			elif w_stag:
				_restyle_panel(_intent_banner_panel, Color(0.085, 0.145, 0.128, 0.97), Color("#62f0b8"))
				_lbl_intent_title.text = ScreenWords.w("dungeon.hazards_warden.warden_staggered_riposte_strike")
				_lbl_intent_detail.text = ScreenWords.w("dungeon.hazards_warden.strike_now_with_quick_slash_or")
			else:
				var arc := String(tel.get("arc", duel.get("next_warden_arc", "HIGH")))
				var sym := String(tel.get("symbol", ScreenWords.w("dungeon.hazards_warden.up_tri")))
				var lbl := String(tel.get("label", ScreenWords.w("dungeon.hazards_warden.high_overhead")))
				var unblk := bool(tel.get("is_unblockable", arc == "UNBLOCKABLE_HEAVY"))
				_restyle_panel(
					_intent_banner_panel,
					Color(0.165, 0.082, 0.072, 0.97) if unblk else Color(0.095, 0.090, 0.072, 0.96),
					Color("#eb6246") if unblk else Color("#e6aa42")
				)
				_lbl_intent_title.text = ScreenWords.w("dungeon.hazards_warden.telegraph", {"sym": sym, "lbl": lbl, "unblk": ScreenWords.w("dungeon.hazards_warden.unblockable_dodge") if unblk else ScreenWords.w("dungeon.hazards_warden.parryable")})
				_lbl_intent_detail.text = ScreenWords.w("dungeon.hazards_warden.sidestep_dodge_to_evade_this") if unblk else ScreenWords.w("dungeon.hazards_warden.use_timed_parry_to_deflect")

		var can_fight := (status == "active")
		for b: Button in [_btn_duel_quick, _btn_duel_heavy, _btn_duel_parry, _btn_duel_dodge, _btn_duel_yield]:
			if is_instance_valid(b):
				b.disabled = not can_fight

		if is_instance_valid(_lbl_seal_banner):
			_lbl_seal_banner.text = (
				ScreenWords.w("dungeon.hazards_warden.earned_wardens_iron_seal", {"warden_victories": int(duel.get("warden_victories", 1)), "iron_seal_valor_penc": int(IRON_SEAL_VALOR_PENCE)})
				if seal_ok else
				ScreenWords.w("dungeon.hazards_warden.trophy_defeat_the_vault_warden_2", {"iron_seal_valor_penc": int(IRON_SEAL_VALOR_PENCE)})
			)
		if is_instance_valid(_lbl_duel_log_body):
			var elog_v: Array = duel.get("exchange_log", []) as Array
			if elog_v.is_empty():
				_lbl_duel_log_body.text = ScreenWords.w("dungeon.hazards_warden.no_exchanges_yet_read_the_g_33")
			else:
				var lines: PackedStringArray = PackedStringArray()
				for entry: Variant in elog_v:
					lines.append("• " + String(entry))
				_lbl_duel_log_body.text = "\n".join(lines)
		if is_instance_valid(_lbl_vault_overview_body):
			var vlines: PackedStringArray = PackedStringArray()
			vlines.append(ScreenWords.w("dungeon.hazards_warden.braziers_lit_sightline", {"lit_n": int(lit_n), "brazier_order": BRAZIER_ORDER.size(), "sight_pct": int(sight_pct)}))
			for tid: String in TRAP_ORDER:
				var td: Dictionary = _traps.get(tid, {}) as Dictionary
				var st_tag := String(td.get("state", "armed")).to_upper()
				vlines.append("%s: %s" % [String(td.get("label", tid)).replace(ScreenWords.w("dungeon.hazards_warden.plate"), ""), st_tag])
			_lbl_vault_overview_body.text = "\n".join(vlines)

	if is_instance_valid(_lbl_footer_meta):
		_lbl_footer_meta.text = ScreenWords.w("screen.warden.footer")
	if is_instance_valid(_lbl_footer_receipt):
		_lbl_footer_receipt.text = String(prof.get("last_receipt_text", ScreenWords.w("dungeon.hazards_warden.ready_in_the_sunken_vault")))
	if ModalCard.active():
		_present_card(prof)


## A trap, or the Warden's duel, as the vault's interaction card (iron).
func _present_card(prof: Dictionary) -> void:
	var spec := {"subtitle": ScreenWords.w("dungeon.hazards_warden.the_sunken_vault"), "realm_material": "forge_iron"}  # theme-lint: ok (UI realm material id, ui_art.gd)
	var last := String(prof.get("last_receipt_text", ""))
	if last.begins_with("Ready") or last.contains(" ready"):
		last = ""            # the system's own opening line, nothing that happened
	if active_panel_mode == "trap":
		var tr := get_trap_state(active_trap_id)
		var safe := String(tr.get("state", "armed")) == "disarmed"
		var taken := bool(tr.get("parts_salvaged", false))
		spec["title"] = String(tr.get("label", ScreenWords.w("dungeon.hazards_warden.a_trap"))).replace(ScreenWords.w("dungeon.hazards_warden.plate"), "")
		spec["body"] = ScreenWords.w("dungeon.hazards_warden.the_plate_lies_still_whatever") if safe else ScreenWords.w("dungeon.hazards_warden.one_stone_sits_a_finger_lower")
		spec["facts"] = [{"k": ScreenWords.w("dungeon.hazards_warden.the_trap"), "v": ScreenWords.w("dungeon.hazards_warden.made_safe") if safe else ScreenWords.w("dungeon.hazards_warden.of_steps_undone", {"steps_done_by_slot": int((tr.get("steps_done_by_slot", {}) as Dictionary).get(active_slot_id, 0)), "steps_required": int(tr.get("steps_required", 2))})},
			{"k": ScreenWords.w("dungeon.hazards_warden.it_has_fired"), "v": VoiceWords.count(int(tr.get("times_triggered", 0)), "time")}]
		spec["choices"] = [{"id": "look", "text": ScreenWords.w("dungeon.hazards_warden.look_it_over"), "hint": ScreenWords.w("dungeon.hazards_warden.find_the_catch_before_you_touch")}, {"id": "undo", "text": ScreenWords.w("dungeon.hazards_warden.work_at_the_catch"), "hint": ScreenWords.w("dungeon.hazards_warden.slowly"), "enabled": not safe},
			{"id": "salvage", "text": ScreenWords.w("dungeon.hazards_warden.take_the_workings"), "hint": ScreenWords.w("dungeon.hazards_warden.good_bronze_once_it_is_safe"), "enabled": safe and not taken}]
	elif live_duel.is_valid():
		spec.merge(live_words.call(active_slot_id) as Dictionary, true)
		last = ""
	else:
		var duel := get_warden_duel_state(active_slot_id)
		var status := String(duel.get("status", "active"))
		var tel: Dictionary = duel.get("telegraph", {}) as Dictionary
		var heavy := bool(tel.get("is_unblockable", false))
		spec["title"] = ScreenWords.w("dungeon.hazards_warden.the_vault_warden")
		if status == "victory":
			spec["body"] = ScreenWords.w("dungeon.hazards_warden.the_warden_grounds_his_halberd")
		elif status == "defeat":
			spec["body"] = ScreenWords.w("dungeon.hazards_warden.you_are_on_one_knee_the_warden")
		elif bool(duel.get("warden_staggered", false)):
			spec["body"] = ScreenWords.w("dungeon.hazards_warden.he_is_off_his_feet_strike_now")
		elif heavy:
			spec["body"] = ScreenWords.w("dungeon.hazards_warden.he_draws_the_halberd_back_for_a")
		else:
			spec["body"] = ScreenWords.w("dungeon.hazards_warden.he_readies_a_it_can_be_parried", {"label": String(tel.get("label", ScreenWords.w("dungeon.hazards_warden.high_blow"))).to_lower()})
		spec["facts"] = [{"k": ScreenWords.w("dungeon.hazards_warden.you"), "v": ScreenWords.w("dungeon.hazards_warden.health_of_breath", {"player_hp_milli": int(int(duel.get("player_hp_milli", 0)) / 1000), "player_max_hp_milli": int(int(duel.get("player_max_hp_milli", 0)) / 1000), "player_stamina_milli": int(int(duel.get("player_stamina_milli", 0)) / 1000)})},
			{"k": ScreenWords.w("dungeon.hazards_warden.the_warden"), "v": ScreenWords.w("dungeon.hazards_warden.health_of_balance", {"warden_hp_milli": int(int(duel.get("warden_hp_milli", 0)) / 1000), "warden_max_hp_milli": int(int(duel.get("warden_max_hp_milli", 0)) / 1000), "warden_poise_milli": int(int(duel.get("warden_poise_milli", 0)) / 1000)})}]
		if status == "active":
			spec["choices"] = [{"id": "timed_parry", "text": ScreenWords.w("dungeon.hazards_warden.parry"), "hint": ScreenWords.w("dungeon.hazards_warden.turn_the_blow_and_he_loses_his")}, {"id": "sidestep_dodge", "text": ScreenWords.w("dungeon.hazards_warden.step_aside"), "hint": ScreenWords.w("dungeon.hazards_warden.the_answer_to_the_great_sweep")},
				{"id": "quick_slash", "text": ScreenWords.w("dungeon.hazards_warden.a_quick_cut"), "hint": ScreenWords.w("dungeon.hazards_warden.little_risk_little_harm")}, {"id": "heavy_overhead", "text": ScreenWords.w("dungeon.hazards_warden.a_heavy_blow"), "hint": ScreenWords.w("dungeon.hazards_warden.slow_best_when_he_is_reeling")},
				{"id": "yield_retreat", "text": ScreenWords.w("dungeon.hazards_warden.yield"), "hint": ScreenWords.w("dungeon.hazards_warden.there_is_no_shame_in_it_down")}]
		else:
			spec["choices"] = [{"id": "again", "text": ScreenWords.w("dungeon.hazards_warden.face_him_again"), "hint": ScreenWords.w("dungeon.hazards_warden.he_never_refuses")}]
	spec["notice"] = {"title": "", "text": last} if last != "" else {}
	ModalCard.present(_panel_root, _main_panel, spec, _on_card_choice, func() -> void: close_panel())


func _on_card_choice(id: String) -> void:
	match id:
		"look": action_trap_inspect(active_trap_id, active_slot_id)
		"undo": action_trap_disarm_step(active_trap_id, active_slot_id)
		"salvage": action_trap_salvage(active_trap_id, active_slot_id)
		"again": action_warden_reset_sparring(active_slot_id)
		"leave": close_panel()
		"live":
			var sid := active_slot_id
			close_panel()
			live_duel.call(sid)
		_:
			if live_choice.is_valid() and active_panel_mode == "warden":
				live_choice.call(id, active_slot_id)
				if is_panel_open:
					_refresh_overlay_ui()
			else:
				action_warden_duel_move(id, active_slot_id)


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
	m.roughness = 0.24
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
	var bg := Color("#163624") if positive else (Color("#3b1c16") if warning else Color("#242420"))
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
	b.add_theme_font_size_override(&"font_size", 11)
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color("#1e4638") if primary else Color("#182527")
	nsb.border_color = Color("#74ddb2") if primary else Color("#6e827d")
	nsb.set_border_width_all(1)
	nsb.set_corner_radius_all(2)
	nsb.content_margin_left = 10
	nsb.content_margin_right = 10
	nsb.content_margin_top = 7
	nsb.content_margin_bottom = 7
	var hsb := nsb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color("#275c49") if primary else Color("#233638")
	hsb.border_color = Color("#a4f8d2") if primary else Color("#b8d2c6")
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
	return b


## The Warden's swing in words: "HIGH" -> "high", "UNBLOCKABLE_HEAVY" -> "great sweeping".
static func _arc_word(arc: String) -> String:
	return {"UNBLOCKABLE_HEAVY": ScreenWords.w("dungeon.hazards_warden.great_sweeping"), "THRUST": "thrusting"}.get(arc, arc.to_lower().replace("_", " "))
