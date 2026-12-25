class_name DungeonReliquaryBridge
extends Node3D
## Live 3D Sunken Reliquary Puzzle Altar & Dark-Stone UiSkin Interactive Vault Panel
## bridging `DungeonPuzzleEngine` directly into the playable Sunken Vault (`dungeon.tscn`).
##
## Features:
##   1. Grounded 3D Sunken Reliquary Puzzle Altar placed cleanly in the Sunken Vault main hall:
##        - Stepped carved ashlar stone plinth with wrought-iron corner clamps & clean collider
##        - Glowing concentric 3-ring Rune Dial turret (rotates live with Mechanism 1)
##        - Iron-chain counterweight balance arch (lifts live with Mechanism 2)
##        - Miniature spoked brass sluice valve wheel, glowing teal water trough, floating raft,
##          and oil-fire grate transitioning to rising MatterSim steam wisps (Mechanism 3)
##        - Warm amber sacred lantern, angled bronze mirror prism & golden beam (Mechanism 4)
##        - 4 engraved floor apron Acoustic Bell Flagstone inlays lighting sequentially (Mechanism 5)
##        - Centerpiece iron-bound Reliquary Coffer with crimson wax seal & Gilded Chalice inside,
##          which visibly swings open and illuminates emerald-gold once all 5 seals unlock!
##   2. Live `DungeonPuzzleEngine` Dark-Stone `UiSkin` Interactive Overlay (`CanvasLayer`):
##        - Upright dark-stone `UiSkin.build_theme("dark", ...)` panel (`rotation == 0.0`, WCAG >= 4.5:1)
##        - Interactive controls for all 5 mechanisms + G-33 deaf/colour-blind visual glyph sequence
##        - Master Reliquary Vault 4-relic Chronicle treasure ledger (its things go into the pack: VaultJourney) on 5/5 unlock
##   3. Verified 146-SFX Audio (`SoundBank` preserving headless mute) & strictly per-slot isolated
##      `CaptionStrip` lines (ZERO player singletons, ZERO raw keys, ZERO raw RNG, ZERO FileAccess writes).
##   4. Lossless `$i64` `export_state_dict()` / `import_state_dict()` round-trip & 0-orphan teardown.

signal panel_opened(slot_id: int)
signal panel_closed(slot_id: int)
signal mechanism_updated(mechanism_id: String, result: Dictionary)
signal vault_unsealed(chronicle_record: Dictionary)

const ModalCard := preload("res://ui/kit/modal_card.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWords := preload("res://ui/kit/player_words.gd")
const PropBakerT := preload("res://world/prop_baker.gd")
const GlowShadowsT := preload("res://scenes/dungeon/dungeon_glow_shadows.gd")
const SCHEMA_FORMAT := "realm_dungeon_reliquary_bridge/1"
const SCHEMA_VERSION := 1
const DEFAULT_SEED := 7731773177317731
const DEFAULT_VAULT_NAME := "dungeon.reliquary_bridge.sunken_reliquary_of_saint"
const DEFAULT_INTERACT_REACH_M := 3.4

var bridge_seed: int = DEFAULT_SEED
var vault_name: String = ScreenWords.w(DEFAULT_VAULT_NAME)
var altar_world_position: Vector3 = Vector3.ZERO
var interact_reach_m: float = DEFAULT_INTERACT_REACH_M
var active_slot_id: int = 0
var is_panel_open: bool = false
var elapsed_s: float = 0.0

var puzzle_engine: DungeonPuzzleEngine = null

var _is_setup: bool = false
var _torn_down: bool = false
var _owns_sound_bank: bool = false
var _sound_bank: SoundBank = null
var _dungeon_audio: DungeonAudio = null
var _slot_caption_strips: Dictionary = {}      # slot_id (int) -> CaptionStrip
var _owned_caption_strips: Array[CaptionStrip] = []

# 3D Altar visual node handles
var _altar_root: Node3D = null
var _rune_ring_nodes: Array[Node3D] = []
var _rune_glow_mats: Array[StandardMaterial3D] = []
var _counterweight_bar: Node3D = null
var _counterweight_weights: Array[Node3D] = []
var _sluice_wheel_node: Node3D = null
var _sluice_water_mesh: MeshInstance3D = null
var _sluice_raft_node: Node3D = null
var _fire_grate_ember_mat: StandardMaterial3D = null
var _steam_wisps: Array[Dictionary] = []
var _mirror_prism_node: Node3D = null
var _mirror_beam_node: Node3D = null
var _lantern_flame_node: Node3D = null
var _coffer_lid_pivot: Node3D = null
var _wax_seal_node: MeshInstance3D = null
var _chalice_node: Node3D = null
var _beacon_halo_ring: MeshInstance3D = null
var _seal_gem_mats: Array[StandardMaterial3D] = []
var _flagstone_inlay_mats: Array[StandardMaterial3D] = []
var _lantern_light: OmniLight3D = null
var _rune_light: OmniLight3D = null
var _beacon_light: OmniLight3D = null

# Dark-Stone UiSkin Overlay & Proximity Prompt UI handles
var _overlay_canvas: CanvasLayer = null
var _prompt_panel: PanelContainer = null
var _prompt_label: Label = null
var _panel_root: Control = null
var _main_panel: PanelContainer = null
var _dark_theme: Theme = null

# Dynamic UI readouts
var _lbl_vault_progress: Label = null
var _pill_vault_status: PanelContainer = null
var _lbl_slot_badge: Label = null
var _lbl_rune_status: Label = null
var _lbl_rune_frieze: Label = null
var _pill_rune_badge: PanelContainer = null
var _lbl_port_status: Label = null
var _lbl_port_detail: Label = null
var _pill_port_badge: PanelContainer = null
var _lbl_sluice_status: Label = null
var _lbl_sluice_detail: Label = null
var _pill_sluice_badge: PanelContainer = null
var _lbl_mirror_status: Label = null
var _lbl_mirror_detail: Label = null
var _pill_mirror_badge: PanelContainer = null
var _lbl_acoustic_status: Label = null
var _lbl_acoustic_cue: Label = null
var _pill_acoustic_badge: PanelContainer = null
var _acoustic_glyph_pills: Array[PanelContainer] = []
var _acoustic_glyph_labels: Array[Label] = []
var _vault_ledger_box: PanelContainer = null
var _lbl_vault_ledger_title: Label = null
var _lbl_vault_ledger_body: Label = null
var _relic_cards_grid: GridContainer = null
var _lbl_audio_footer: Label = null
var _lbl_caption_line: Label = null
var _seal_dot_panels: Array[PanelContainer] = []
var _seal_dot_labels: Array[Label] = []

var _font_title: Font = null
var _font_label: Font = null
var _font_body: Font = null
var _font_body_bold: Font = null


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
	p_altar_pos: Vector3,
	p_seed: int = DEFAULT_SEED,
	p_vault_name: String = ScreenWords.w(DEFAULT_VAULT_NAME),
	p_sound_bank: SoundBank = null,
	p_dungeon_audio: DungeonAudio = null
) -> Dictionary:
	if _is_setup:
		prepare_for_teardown()

	_torn_down = false
	bridge_seed = p_seed
	vault_name = p_vault_name if p_vault_name.strip_edges() != "" else ScreenWords.w(DEFAULT_VAULT_NAME)
	altar_world_position = p_altar_pos
	position = p_altar_pos
	elapsed_s = 0.0
	is_panel_open = false

	puzzle_engine = DungeonPuzzleEngine.new(bridge_seed, vault_name)
	puzzle_engine.register_slot(0, 5001, {"actor_name": ScreenWords.w("dungeon.hazards_warden.delver_slot_0"), "weight_milli_kg": DungeonPuzzleEngine.DEFAULT_ACTOR_WEIGHT_MILLI_KG})

	_dungeon_audio = p_dungeon_audio
	_setup_audio_bank(p_sound_bank)
	_build_3d_altar()
	_build_overlay_ui()
	ensure_slot_caption_strip(0)
	_sync_3d_altar_from_engine()
	_refresh_overlay_ui()
	step_visuals(0.05)

	_is_setup = true
	return {
		"ok": true,
		"altar_position": altar_world_position,
		"chamber_id": puzzle_engine.chamber_id,
		"catalog_count": puzzle_engine.catalog_count(),
		"locks_required": int(puzzle_engine.get_master_vault_state().get("locks_required_count", 5)),
	}


func _setup_audio_bank(external_bank: SoundBank) -> void:
	var was_master_muted := AudioServer.is_bus_mute(0)
	if external_bank != null and is_instance_valid(external_bank):
		_sound_bank = external_bank
		_owns_sound_bank = false
	else:
		var bank := SoundBank.new()
		bank.name = "ReliquarySoundBank"
		bank.pool_3d_size = 6
		bank.pool_ui_size = 4
		add_child(bank)
		bank.setup()
		_sound_bank = bank
		_owns_sound_bank = true
	# Strictly preserve headless Master bus mute state!
	if was_master_muted:
		AudioServer.set_bus_mute(0, true)
	if puzzle_engine != null and is_instance_valid(_sound_bank):
		puzzle_engine.attach_sound_bank(_sound_bank)


func prepare_for_teardown() -> void:
	if _torn_down:
		return
	_torn_down = true
	_is_setup = false
	is_panel_open = false
	set_process(false)

	if puzzle_engine != null:
		puzzle_engine.detach_audio()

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
	_prompt_panel = null
	_prompt_label = null
	_panel_root = null
	_main_panel = null
	_dark_theme = null

	if is_instance_valid(_altar_root):
		if _altar_root.get_parent() == self:
			remove_child(_altar_root)
		_altar_root.free()
	_altar_root = null

	_rune_ring_nodes.clear()
	_rune_glow_mats.clear()
	_counterweight_bar = null
	_counterweight_weights.clear()
	_sluice_wheel_node = null
	_sluice_water_mesh = null
	_sluice_raft_node = null
	_fire_grate_ember_mat = null
	_steam_wisps.clear()
	_mirror_prism_node = null
	_mirror_beam_node = null
	_lantern_flame_node = null
	_coffer_lid_pivot = null
	_wax_seal_node = null
	_chalice_node = null
	_beacon_halo_ring = null
	_seal_gem_mats.clear()
	_flagstone_inlay_mats.clear()
	_lantern_light = null
	_rune_light = null
	_beacon_light = null
	_acoustic_glyph_pills.clear()
	_acoustic_glyph_labels.clear()
	_seal_dot_panels.clear()
	_seal_dot_labels.clear()
	_vault_ledger_box = null
	_lbl_vault_progress = null
	_pill_vault_status = null
	_lbl_slot_badge = null
	_lbl_rune_status = null
	_lbl_rune_frieze = null
	_pill_rune_badge = null
	_lbl_port_status = null
	_lbl_port_detail = null
	_pill_port_badge = null
	_lbl_sluice_status = null
	_lbl_sluice_detail = null
	_pill_sluice_badge = null
	_lbl_mirror_status = null
	_lbl_mirror_detail = null
	_pill_mirror_badge = null
	_lbl_acoustic_status = null
	_lbl_acoustic_cue = null
	_pill_acoustic_badge = null
	_lbl_vault_ledger_title = null
	_lbl_vault_ledger_body = null
	_relic_cards_grid = null
	_lbl_audio_footer = null
	_lbl_caption_line = null


# ==============================================================================
# Multi-Slot PlayerSlots & Per-Slot CaptionStrip Management
# ==============================================================================

func register_slot(slot_id: int, person_id: int = 0, opts: Dictionary = {}) -> Dictionary:
	if puzzle_engine == null:
		return {"ok": false, "error": "engine_not_ready"}
	var sid := clampi(slot_id, 0, DungeonPuzzleEngine.MAX_SLOT_ID)
	var rec := puzzle_engine.register_slot(sid, person_id, opts)
	_refresh_overlay_ui()
	return rec


func sync_player_slots(pslots: PlayerSlots, opts: Dictionary = {}) -> Array[int]:
	if puzzle_engine == null:
		return []
	var ids := puzzle_engine.sync_player_slots(pslots, opts)
	_refresh_overlay_ui()
	return ids


func ensure_slot_caption_strip(slot_id: int, parent_override: Node = null) -> CaptionStrip:
	var sid := clampi(slot_id, 0, DungeonPuzzleEngine.MAX_SLOT_ID)
	if _slot_caption_strips.has(sid) and is_instance_valid(_slot_caption_strips[sid]):
		return _slot_caption_strips[sid] as CaptionStrip

	var strip := CaptionStrip.new()
	strip.name = "ReliquaryCaptionStrip_Slot%d" % sid
	strip.player_slot = sid
	strip.dark_override = true
	strip.max_visible_captions = 3
	strip.caption_duration_s = 6.0
	strip.rotation = 0.0
	var host: Node = parent_override if is_instance_valid(parent_override) else _overlay_canvas
	if host != null and is_instance_valid(host):
		host.add_child(strip)
	else:
		add_child(strip)
	strip.set_dark_override(true, false)
	# Keep non-active secondary slot strips suppressed visually while still tracking per-slot captions cleanly!
	strip.set_suppressed(sid != active_slot_id)
	_slot_caption_strips[sid] = strip
	_owned_caption_strips.append(strip)
	if puzzle_engine != null:
		puzzle_engine.attach_caption_strip(sid, strip)
	return strip


func attach_external_caption_strip(slot_id: int, strip: CaptionStrip) -> void:
	var sid := clampi(slot_id, 0, DungeonPuzzleEngine.MAX_SLOT_ID)
	if strip == null:
		_slot_caption_strips.erase(sid)
		if puzzle_engine != null:
			puzzle_engine.attach_caption_strip(sid, null)
		return
	_slot_caption_strips[sid] = strip
	if puzzle_engine != null:
		puzzle_engine.attach_caption_strip(sid, strip)


func get_slot_caption_strip(slot_id: int) -> CaptionStrip:
	var sid := clampi(slot_id, 0, DungeonPuzzleEngine.MAX_SLOT_ID)
	if _slot_caption_strips.has(sid) and is_instance_valid(_slot_caption_strips[sid]):
		return _slot_caption_strips[sid] as CaptionStrip
	return null


# ==============================================================================
# Proximity & Panel Open / Close API
# ==============================================================================

## The altar as he left it on an earlier visit: the seals broken, the coffer open and empty.
func show_as_emptied() -> void:
	puzzle_engine.open_emptied()
	_sync_3d_altar_from_engine()
	_refresh_overlay_ui()


func distance_to_altar(world_pos: Vector3) -> float:
	var altar_anchor := global_position if is_inside_tree() else altar_world_position
	var delta := world_pos - altar_anchor
	return Vector2(delta.x, delta.z).length()


func is_position_near_altar(world_pos: Vector3, reach_override: float = -1.0) -> bool:
	var reach := reach_override if reach_override > 0.0 else interact_reach_m
	var altar_anchor := global_position if is_inside_tree() else altar_world_position
	var dy := absf(world_pos.y - altar_anchor.y)
	return distance_to_altar(world_pos) <= reach and dy <= 3.2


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
	var near := is_position_near_altar(viewer_pos)
	_prompt_panel.visible = near and not host_prompt
	if near and puzzle_engine != null:
		var v := puzzle_engine.get_master_vault_state()
		var engaged := int(v.get("locks_engaged_count", 0))
		var req := int(v.get("locks_required_count", 5))
		var key_hint := preload("res://ui/kit/ui_keycap.gd").action_text(&"interact" if walking_mode else &"shove")
		var status_s := (ScreenWords.w("dungeon.reliquary_bridge.empty") if bool(v.get("emptied", false)) else ScreenWords.w("dungeon.reliquary_bridge.open")) if bool(v.get("vault_unlocked", false)) else (ScreenWords.w("dungeon.reliquary_bridge.seals", {"engaged": engaged, "req": req}))
		_prompt_label.text = ScreenWords.w("dungeon.reliquary_bridge.look_at_the_reliquary_altar", {"key_hint": key_hint})
		prompt_words = ScreenWords.w("dungeon.reliquary_bridge.study_the_reliquary_altar_the") if bool(v.get("vault_unlocked", false)) \
			else ScreenWords.w("dungeon.reliquary_bridge.study_the_reliquary_altar_of", {"engaged": engaged, "req": req})
	return near


func is_panel_opened() -> bool:
	return is_panel_open


func open_puzzle_panel(slot_id: int = 0) -> Dictionary:
	if puzzle_engine == null or _torn_down:
		return {"ok": false, "error": "bridge_not_ready"}
	var sid := clampi(slot_id, 0, DungeonPuzzleEngine.MAX_SLOT_ID)
	active_slot_id = sid
	puzzle_engine.register_slot(sid)
	ensure_slot_caption_strip(sid)
	for k: Variant in _slot_caption_strips.keys():
		var k_sid := int(k)
		var st: CaptionStrip = _slot_caption_strips[k_sid]
		if is_instance_valid(st):
			st.set_suppressed(k_sid != active_slot_id)

	is_panel_open = true
	if is_instance_valid(_panel_root):
		_panel_root.visible = true
	if is_instance_valid(_prompt_panel):
		_prompt_panel.visible = false
	_play_ui_cue(&"ui_panel_open", sid)
	_refresh_overlay_ui()
	panel_opened.emit(sid)
	return {
		"ok": true,
		"open": true,
		"slot_id": sid,
		"progress": get_puzzle_progress(),
	}


func close_puzzle_panel() -> Dictionary:
	if not is_panel_open:
		return {"ok": true, "open": false, "slot_id": active_slot_id}
	is_panel_open = false
	if is_instance_valid(_panel_root):
		_panel_root.visible = false
	_play_ui_cue(&"ui_panel_close", active_slot_id)
	panel_closed.emit(active_slot_id)
	return {
		"ok": true,
		"open": false,
		"slot_id": active_slot_id,
	}


func handle_canonical_action(action: StringName, _slot_id: int = -1) -> bool:
	if is_panel_open and (action == &"menu_back" or action == &"pause" or action == &"ui_cancel"):
		close_puzzle_panel()
		return true
	return false


func _play_ui_cue(cue: StringName, slot_id: int) -> void:
	if is_instance_valid(_sound_bank):
		var was_muted := AudioServer.is_bus_mute(0)
		_sound_bank.play_ui(cue, bridge_seed, slot_id, SoundBank.BUS_SFX, -3.0, 1.0, "")
		if was_muted:
			AudioServer.set_bus_mute(0, true)


# ==============================================================================
# Live Mechanism Action Wrappers (Multi-Slot Native -> Engine -> 3D Altar -> UI)
# ==============================================================================

func _finalize_mechanism_action(mech_id: String, res: Dictionary, was_unlocked_before: bool) -> Dictionary:
	_sync_3d_altar_from_engine()
	_refresh_overlay_ui()
	mechanism_updated.emit(mech_id, res)
	var v := puzzle_engine.get_master_vault_state()
	if bool(v.get("vault_unlocked", false)) and not was_unlocked_before:
		vault_unsealed.emit((v.get("chronicle_record", {}) as Dictionary).duplicate(true))
	return res


func action_inspect_rune_obelisk(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.inspect_rune_obelisk(slot_id)
	return _finalize_mechanism_action("rune_dial_obelisk", res, was_u)


func action_turn_rune_ring(slot_id: int, ring_index: int, delta_steps: int = 1) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.turn_rune_ring(slot_id, ring_index, delta_steps)
	return _finalize_mechanism_action("rune_dial_obelisk", res, was_u)


func action_align_rune_obelisk(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var deltas := puzzle_engine.compute_rune_obelisk_solution_deltas()
	var last_res := {"ok": true, "solved": bool(puzzle_engine.get_mechanism_state("rune_dial_obelisk").get("solved", false))}
	for r_i in 3:
		if deltas[r_i] > 0:
			last_res = puzzle_engine.turn_rune_ring(slot_id, r_i, deltas[r_i])
	return _finalize_mechanism_action("rune_dial_obelisk", last_res, was_u)


func action_place_counterweight_crate(slot_id: int, plate_id: String, crate_kind: String = "ashlar_crate") -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.place_counterweight_crate(slot_id, plate_id, crate_kind)
	return _finalize_mechanism_action("counterweight_portcullis", res, was_u)


func action_remove_counterweight_crate(slot_id: int, plate_id: String) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.remove_counterweight_crate(slot_id, plate_id)
	return _finalize_mechanism_action("counterweight_portcullis", res, was_u)


func action_step_portcullis_plate(slot_id: int, plate_id: String) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.step_on_portcullis_plate(slot_id, plate_id)
	return _finalize_mechanism_action("counterweight_portcullis", res, was_u)


func action_step_off_portcullis_plate(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.step_off_portcullis_plate(slot_id)
	return _finalize_mechanism_action("counterweight_portcullis", res, was_u)


func action_reset_portcullis_jam(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.reset_portcullis_jam(slot_id)
	return _finalize_mechanism_action("counterweight_portcullis", res, was_u)


func action_clear_portcullis_plates(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.clear_portcullis_plates(slot_id)
	return _finalize_mechanism_action("counterweight_portcullis", res, was_u)


func action_turn_sluice_valve(slot_id: int, valve_id: String, transfer_mm: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.turn_sluice_valve(slot_id, valve_id, transfer_mm)
	return _finalize_mechanism_action("floodgate_sluice_cistern", res, was_u)


func action_board_timber_raft(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.board_timber_raft(slot_id)
	return _finalize_mechanism_action("floodgate_sluice_cistern", res, was_u)


func action_balance_sluice_sequence(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var fl := puzzle_engine.get_mechanism_state("floodgate_sluice_cistern")
	var h: Dictionary = fl.get("heights_mm", {})
	var last_res: Dictionary = {"ok": true, "solved": bool(fl.get("solved", false))}
	if not bool(fl.get("fire_quenched", false)):
		var need_grate := maxi(0, 600 - int(h.get("cistern_grate", 0)))
		if need_grate > 0:
			last_res = puzzle_engine.turn_sluice_valve(slot_id, "valve_upper_to_grate", need_grate)
	fl = puzzle_engine.get_mechanism_state("floodgate_sluice_cistern")
	h = fl.get("heights_mm", {})
	var need_canal := maxi(0, 1500 - int(h.get("cistern_canal", 0)))
	if need_canal > 0:
		last_res = puzzle_engine.turn_sluice_valve(slot_id, "valve_upper_to_canal", need_canal)
	puzzle_engine.board_timber_raft(slot_id)
	return _finalize_mechanism_action("floodgate_sluice_cistern", last_res, was_u)


func action_ignite_brazier(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.ignite_brazier(slot_id)
	return _finalize_mechanism_action("brazier_mirror_relay", res, was_u)


func action_rotate_mirror(slot_id: int, mirror_id: String, step_delta: int = 1) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.rotate_mirror(slot_id, mirror_id, step_delta)
	return _finalize_mechanism_action("brazier_mirror_relay", res, was_u)


func action_set_mirror_angle_step(slot_id: int, mirror_id: String, angle_step: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.set_mirror_angle_step(slot_id, mirror_id, angle_step)
	return _finalize_mechanism_action("brazier_mirror_relay", res, was_u)


func action_align_mirror_relay(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var bm := puzzle_engine.get_mechanism_state("brazier_mirror_relay")
	if not bool(bm.get("brazier_lit", false)):
		puzzle_engine.ignite_brazier(slot_id)
	puzzle_engine.set_mirror_angle_step(slot_id, "mirror_1", 7)
	puzzle_engine.set_mirror_angle_step(slot_id, "mirror_2", 1)
	var last_res := puzzle_engine.set_mirror_angle_step(slot_id, "mirror_3", 3)
	return _finalize_mechanism_action("brazier_mirror_relay", last_res, was_u)


func action_inspect_acoustic_frieze(slot_id: int) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.inspect_acoustic_frieze(slot_id)
	return _finalize_mechanism_action("acoustic_bell_flagstones", res, was_u)


func action_step_flagstone(slot_id: int, stone_id: String) -> Dictionary:
	var was_u := bool(puzzle_engine.get_master_vault_state().get("vault_unlocked", false))
	var res := puzzle_engine.step_flagstone(slot_id, stone_id)
	return _finalize_mechanism_action("acoustic_bell_flagstones", res, was_u)


# ==============================================================================
# Read-Only Inspection & Telemetry
# ==============================================================================

func get_puzzle_progress() -> Dictionary:
	if puzzle_engine == null:
		return {"locks_engaged": 0, "locks_required": 5, "vault_unlocked": false}
	var v := puzzle_engine.get_master_vault_state()
	var chron: Dictionary = v.get("chronicle_record", {})
	var mechs := puzzle_engine.get_all_mechanisms()
	var solved_map: Dictionary = {}
	for mid: String in DungeonPuzzleEngine.MECHANISM_IDS:
		solved_map[mid] = bool((mechs.get(mid, {}) as Dictionary).get("solved", false))
	return {
		"vault_name": String(v.get("vault_name", vault_name)),
		"locks_engaged": int(v.get("locks_engaged_count", 0)),
		"locks_required": int(v.get("locks_required_count", 5)),
		"vault_unlocked": bool(v.get("vault_unlocked", false)),
		"total_treasure_pence": int(chron.get("total_treasure_pence", 0)),
		"relic_count": (chron.get("relics", []) as Array).size(),
		"chronicle_record": chron.duplicate(true),
		"mechanisms_solved": solved_map,
	}


func get_altar_visual_state() -> Dictionary:
	var ring_angles: Array[float] = []
	for rn: Node3D in _rune_ring_nodes:
		ring_angles.append(snappedf(rn.rotation.y, 0.001) if is_instance_valid(rn) else 0.0)
	var lid_deg := snappedf(rad_to_deg(_coffer_lid_pivot.rotation.x), 0.1) if is_instance_valid(_coffer_lid_pivot) else 0.0
	var v := puzzle_engine.get_master_vault_state() if puzzle_engine != null else {}
	var fl := puzzle_engine.get_mechanism_state("floodgate_sluice_cistern") if puzzle_engine != null else {}
	var bm := puzzle_engine.get_mechanism_state("brazier_mirror_relay") if puzzle_engine != null else {}
	return {
		"world_position": global_position if is_inside_tree() else altar_world_position,
		"coffer_open": bool(v.get("vault_unlocked", false)),
		"coffer_lid_deg": lid_deg,
		"wax_seal_visible": is_instance_valid(_wax_seal_node) and _wax_seal_node.visible,
		"emerald_beacon_active": is_instance_valid(_beacon_light) and _beacon_light.light_energy > 0.5,
		"steam_active": bool(fl.get("fire_quenched", false)),
		"beam_active": is_instance_valid(_mirror_beam_node) and _mirror_beam_node.visible,
		"brazier_lit": bool(bm.get("brazier_lit", false)),
		"ring_angles_rad": ring_angles,
		"gems_lit": int(v.get("locks_engaged_count", 0)),
	}


func get_audio_telemetry() -> Dictionary:
	if puzzle_engine == null:
		return {"catalog_count": 0, "emitted_count": 0, "all_verified": true}
	var log := puzzle_engine.get_audio_log()
	var all_ok := true
	var cues: Array[String] = []
	for rec: Dictionary in log:
		var cid := String(rec.get("cue_id", ""))
		cues.append(cid)
		if not bool(rec.get("verified_in_catalog", false)):
			all_ok = false
	return {
		"catalog_count": puzzle_engine.catalog_count(),
		"emitted_count": log.size(),
		"all_verified": all_ok,
		"live_sound_bank_attached": is_instance_valid(_sound_bank),
		"master_bus_muted": AudioServer.is_bus_mute(0),
		"cues": cues,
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


# ==============================================================================
# Lossless `$i64` Export / Import & Canonical SHA-256 Digest
# ==============================================================================

func export_state_dict() -> Dictionary:
	var meta_raw := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"bridge_seed": bridge_seed,
		"chamber_id": puzzle_engine.chamber_id if puzzle_engine != null else 0,
		"vault_name": vault_name,
		"active_slot_id": active_slot_id,
		"altar_world_position": [
			snappedf(altar_world_position.x, 0.001),
			snappedf(altar_world_position.y, 0.001),
			snappedf(altar_world_position.z, 0.001),
		],
	}
	var encoded: Dictionary = RealmRng.encode_json_safe(meta_raw, true) as Dictionary
	encoded["puzzle_state"] = puzzle_engine.export_state_dict() if puzzle_engine != null else {}
	return encoded


func import_state_dict(d: Dictionary) -> void:
	import_state_dict_checked(d)


func import_state_dict_checked(d: Dictionary) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "bridge_state_not_dict"}
	if not d.has("puzzle_state") or not (d["puzzle_state"] is Dictionary):
		return {"ok": false, "error": "missing_puzzle_state"}
	var meta_copy := d.duplicate(false)
	var ps_raw: Dictionary = (d["puzzle_state"] as Dictionary).duplicate(true)
	meta_copy.erase("puzzle_state")

	var dec := RealmRng.decode_json_safe_checked(meta_copy)
	if not bool(dec["ok"]) or not (dec["value"] is Dictionary):
		return {"ok": false, "error": "bridge_meta_decode_failed:" + String(dec.get("error", ""))}
	var meta: Dictionary = dec["value"]
	if String(meta.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_bridge_schema_format"}

	bridge_seed = int(meta.get("bridge_seed", DEFAULT_SEED))
	vault_name = String(meta.get("vault_name", ScreenWords.w(DEFAULT_VAULT_NAME)))
	active_slot_id = clampi(int(meta.get("active_slot_id", 0)), 0, DungeonPuzzleEngine.MAX_SLOT_ID)
	var pos_arr: Variant = meta.get("altar_world_position", null)
	if pos_arr is Array and (pos_arr as Array).size() >= 3:
		altar_world_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		position = altar_world_position

	if puzzle_engine == null:
		puzzle_engine = DungeonPuzzleEngine.new(bridge_seed, vault_name)
	var ps_res := puzzle_engine.import_state_dict_checked(ps_raw)
	if not bool(ps_res.get("ok", false)):
		return ps_res

	if _is_setup:
		_sync_3d_altar_from_engine()
		_refresh_overlay_ui()
	return {"ok": true, "bridge_seed": bridge_seed, "chamber_id": puzzle_engine.chamber_id}


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())


# ==============================================================================
# 3D Sunken Reliquary Puzzle Altar Construction & Live Synchronization
# ==============================================================================

func _build_3d_altar() -> void:
	_altar_root = Node3D.new()
	_altar_root.name = "SunkenReliquaryAltar"
	# Face South-East toward the default main hall camera and arriving explorers
	_altar_root.rotation.y = deg_to_rad(36.0)
	add_child(_altar_root)

	var ashlar_mat := _mat_pbr(Color("#4c535d"), 0.86, 0.08)
	var ashlar_dark := _mat_pbr(Color("#2d323a"), 0.90, 0.06)
	var ashlar_moss := _mat_pbr(Color("#3a4f3f"), 0.92, 0.04)
	var trim_mat := _mat_pbr(Color("#726f66"), 0.80, 0.10)
	var iron_mat := _mat_pbr(Color("#252930"), 0.42, 0.86)
	var oak_mat := _mat_pbr(Color("#47301e"), 0.82, 0.06)
	var bronze_mat := _mat_pbr(Color("#c99636"), 0.30, 0.86)
	var brass_mat := _mat_pbr(Color("#e4b848"), 0.26, 0.90)
	var wax_mat := _mat_pbr(Color("#a82426"), 0.48, 0.05)

	# 1. Stepped Carved Ashlar Stone Plinth + Wrought-Iron Corner Clamps + Clean Collision Body
	_add_box(_altar_root, "PlinthBase", Vector3(1.48, 0.16, 1.24), Vector3(0.0, 0.08, 0.0), ashlar_dark)
	_add_box(_altar_root, "PlinthMossTrim", Vector3(1.36, 0.05, 1.12), Vector3(0.0, 0.185, 0.0), ashlar_moss)
	_add_box(_altar_root, "PlinthMidStep", Vector3(1.22, 0.14, 1.00), Vector3(0.0, 0.28, 0.0), ashlar_mat)
	_add_box(_altar_root, "AltarCore", Vector3(1.06, 0.56, 0.86), Vector3(0.0, 0.63, 0.0), ashlar_mat)
	_add_box(_altar_root, "AltarCapstone", Vector3(1.18, 0.08, 0.98), Vector3(0.0, 0.95, 0.0), trim_mat)

	# Carved stone pilasters & iron corner clamps
	for sx: float in [-0.50, 0.50]:
		for sz: float in [-0.40, 0.40]:
			_add_box(_altar_root, "CornerPilaster", Vector3(0.11, 0.58, 0.11), Vector3(sx, 0.64, sz), trim_mat)
			_add_box(_altar_root, "IronClampTop", Vector3(0.13, 0.05, 0.13), Vector3(sx, 0.88, sz), iron_mat)
			_add_box(_altar_root, "IronClampBot", Vector3(0.13, 0.05, 0.13), Vector3(sx, 0.40, sz), iron_mat)

	# Solid layer-1 plinth collision (compact so aisles remain wide and walkable!)
	var body := StaticBody3D.new()
	body.name = "AltarPlinthCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.34, 1.10, 1.10)
	cs.shape = sh
	cs.position = Vector3(0.0, 0.55, 0.0)
	body.add_child(cs)
	_altar_root.add_child(body)

	# 2. Five Front Frieze Seal Indicator Gems (Mechanisms 1..5 -> emerald-gold as each solves)
	_seal_gem_mats.clear()
	for i in 5:
		var gx := -0.36 + float(i) * 0.18
		_add_box(_altar_root, "GemSocket_%d" % i, Vector3(0.098, 0.098, 0.042), Vector3(gx, 0.72, 0.44), bronze_mat)
		_add_box(_altar_root, "GemInset_%d" % i, Vector3(0.076, 0.076, 0.046), Vector3(gx, 0.72, 0.444), iron_mat)
		var gmat := _mat_glow(Color("#3a5458"), 0.40)
		_seal_gem_mats.append(gmat)
		_add_box(_altar_root, "SealGem_%d" % i, Vector3(0.056, 0.056, 0.052), Vector3(gx, 0.72, 0.456), gmat)

	# 3. Concentric Glowing Rune Dial Rings Turret (Back-Left of Capstone — Mechanism 1)
	_rune_ring_nodes.clear()
	_rune_glow_mats.clear()
	var dial_base := Node3D.new()
	dial_base.name = "ConcentricRuneDialTurret"
	dial_base.position = Vector3(-0.36, 0.99, -0.22)
	_altar_root.add_child(dial_base)
	_add_cyl(dial_base, "DialPedestal", 0.20, 0.22, 0.08, 12, Vector3(0.0, 0.04, 0.0), ashlar_dark)

	var r_radii := [0.17, 0.135, 0.10]
	var r_heights := [0.16, 0.15, 0.14]
	var y_cur := 0.08
	for ri in 3:
		var rnode := Node3D.new()
		rnode.name = "RuneRing_%d" % ri
		rnode.position = Vector3(0.0, y_cur + r_heights[ri] * 0.5, 0.0)
		dial_base.add_child(rnode)
		_rune_ring_nodes.append(rnode)

		_add_cyl(rnode, ScreenWords.w("dungeon.reliquary_bridge.drum"), r_radii[ri], r_radii[ri] * 1.03, r_heights[ri], 12, Vector3.ZERO, ashlar_dark)
		_add_cyl(rnode, "BronzeCollar", r_radii[ri] * 1.08, r_radii[ri] * 1.08, 0.025, 16, Vector3(0.0, -r_heights[ri] * 0.5 + 0.015, 0.0), bronze_mat)

		var rmat := _mat_glow(Color("#46e4f2"), 1.75)
		_rune_glow_mats.append(rmat)
		for si in 6:
			var ang := float(si) * (TAU / 6.0)
			var gbar := BoxMesh.new()
			gbar.size = Vector3(0.052, 0.022 if si % 2 == 0 else 0.042, 0.014)
			var gmi := MeshInstance3D.new()
			gmi.mesh = gbar
			gmi.position = Vector3(sin(ang) * (r_radii[ri] + 0.008), 0.0, cos(ang) * (r_radii[ri] + 0.008))
			gmi.rotation.y = ang
			gmi.material_override = rmat
			rnode.add_child(gmi)
		y_cur += r_heights[ri] + 0.016

	# Crystal finial atop concentric rune dial turret
	var finial := _add_cyl(dial_base, "DialFinial", 0.012, 0.095, 0.16, 6, Vector3(0.0, y_cur + 0.08, 0.0), _mat_glow(Color("#32b8d8"), 1.35))
	finial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4. Counterweight Pulley & Iron-Chain Balance Arch (Back-Right of Capstone — Mechanism 2)
	var cw_root := Node3D.new()
	cw_root.name = "CounterweightPulleyArch"
	cw_root.position = Vector3(0.36, 0.99, -0.22)
	_altar_root.add_child(cw_root)
	_add_cyl(cw_root, "PostL", 0.024, 0.028, 0.52, 8, Vector3(-0.14, 0.26, 0.0), iron_mat)
	_add_cyl(cw_root, "PostR", 0.024, 0.028, 0.52, 8, Vector3(0.14, 0.26, 0.0), iron_mat)
	_add_box(cw_root, "CrossBeam", Vector3(0.34, 0.045, 0.06), Vector3(0.0, 0.52, 0.0), bronze_mat)

	_counterweight_bar = Node3D.new()
	_counterweight_bar.name = "CounterweightGrateMini"
	_counterweight_bar.position = Vector3(0.0, 0.08, 0.0)
	cw_root.add_child(_counterweight_bar)
	for bi in range(-2, 3):
		_add_cyl(_counterweight_bar, "MiniBar_%d" % bi, 0.009, 0.009, 0.22, 6, Vector3(float(bi) * 0.048, 0.11, 0.0), iron_mat)
	_add_box(_counterweight_bar, "MiniRail", Vector3(0.23, 0.024, 0.024), Vector3(0.0, 0.20, 0.0), bronze_mat)
	_counterweight_weights.clear()
	for side_x: float in [-0.17, 0.17]:
		var wt := _add_box(cw_root, "BallastBlock", Vector3(0.06, 0.08, 0.06), Vector3(side_x, 0.34, 0.0), trim_mat)
		_counterweight_weights.append(wt)

	# 5. Miniature Brass Sluice Valve Wheel, Teal Trough & Quenching Fire Grate (Left-Front — Mechanism 3)
	var sl_root := Node3D.new()
	sl_root.name = "MiniSluiceAssembly"
	sl_root.position = Vector3(-0.56, 0.58, 0.28)
	sl_root.rotation.y = deg_to_rad(-24.0)
	_altar_root.add_child(sl_root)
	_add_box(sl_root, "SluiceBracket", Vector3(0.14, 0.22, 0.26), Vector3(0.03, 0.0, 0.0), ashlar_dark)

	_sluice_wheel_node = Node3D.new()
	_sluice_wheel_node.name = "BrassSluiceValveWheel"
	_sluice_wheel_node.position = Vector3(-0.08, 0.02, 0.0)
	sl_root.add_child(_sluice_wheel_node)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.115
	rim.outer_radius = 0.155
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	rim_mi.material_override = brass_mat
	_sluice_wheel_node.add_child(rim_mi)
	for spi in 4:
		var spk := CylinderMesh.new()
		spk.top_radius = 0.012
		spk.bottom_radius = 0.012
		spk.height = 0.27
		var spk_mi := MeshInstance3D.new()
		spk_mi.mesh = spk
		spk_mi.rotation_degrees = Vector3(float(spi) * 45.0, 0.0, 0.0)
		spk_mi.material_override = brass_mat
		_sluice_wheel_node.add_child(spk_mi)
	_add_cyl(_sluice_wheel_node, "ValveAxle", 0.026, 0.026, 0.16, 8, Vector3(0.06, 0.0, 0.0), iron_mat).rotation_degrees = Vector3(0.0, 0.0, 90.0)

	# Glowing teal sluice trough & miniature oak raft + fire-grate ember bowl on left-front capstone
	_add_box(_altar_root, "CanalRim", Vector3(0.30, 0.06, 0.24), Vector3(-0.36, 1.01, 0.24), ashlar_dark)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.09, 0.68, 0.76, 0.84)
	wmat.emission_enabled = true
	wmat.emission = Color("#1ecad6")
	wmat.emission_energy_multiplier = 1.1
	wmat.roughness = 0.15
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sluice_water_mesh = _add_box(_altar_root, "MiniCanalWater", Vector3(0.24, 0.03, 0.18), Vector3(-0.36, 1.02, 0.24), wmat)
	_sluice_raft_node = _add_box(_altar_root, "MiniTimberRaft", Vector3(0.11, 0.024, 0.09), Vector3(-0.40, 1.045, 0.24), oak_mat)

	_fire_grate_ember_mat = _mat_glow(Color("#ff6a1c"), 2.2)
	_add_box(_altar_root, "MiniFireGrateCore", Vector3(0.09, 0.028, 0.12), Vector3(-0.26, 1.03, 0.24), _fire_grate_ember_mat)
	_steam_wisps.clear()
	var steam_mat := StandardMaterial3D.new()
	steam_mat.albedo_color = Color(0.86, 0.94, 0.98, 0.42)
	steam_mat.emission_enabled = true
	steam_mat.emission = Color("#a8d8e6")
	steam_mat.emission_energy_multiplier = 0.55
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for wi in 8:
		var sm := SphereMesh.new()
		sm.radius = 0.042
		sm.height = 0.072
		sm.radial_segments = 8
		sm.rings = 5
		var wmi := MeshInstance3D.new()
		wmi.name = "MatterSimSteam_%d" % wi
		wmi.mesh = sm
		wmi.material_override = steam_mat
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wmi.visible = false
		_altar_root.add_child(wmi)
		_steam_wisps.append({
			"node": wmi,
			"base": Vector3(-0.26, 1.08, 0.24),
			"phase": float(wi) / 8.0,
			"speed": 0.42 + float(wi % 3) * 0.11,
		})

	# 6. Warm Amber Lantern & Angled Bronze Mirror Prism (Right-Front of Capstone — Mechanism 4)
	var lan_pos := Vector3(0.42, 0.99, 0.28)
	_add_cyl(_altar_root, "LanternBase", 0.08, 0.10, 0.08, 8, lan_pos + Vector3(0.0, 0.04, 0.0), bronze_mat)
	_add_cyl(_altar_root, "LanternBowl", 0.095, 0.065, 0.07, 8, lan_pos + Vector3(0.0, 0.11, 0.0), iron_mat)
	_lantern_flame_node = _add_cyl(_altar_root, "LanternFlameCore", 0.015, 0.055, 0.13, 6, lan_pos + Vector3(0.0, 0.18, 0.0), _mat_glow(Color("#ffaa32"), 2.35))
	_lantern_flame_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var prism_pos := Vector3(0.32, 0.99, 0.06)
	_add_cyl(_altar_root, "MirrorPedestal", 0.045, 0.06, 0.24, 8, prism_pos + Vector3(0.0, 0.12, 0.0), ashlar_dark)
	_mirror_prism_node = Node3D.new()
	_mirror_prism_node.name = "AngledBronzeMirrorPrism"
	_mirror_prism_node.position = prism_pos + Vector3(0.0, 0.28, 0.0)
	_altar_root.add_child(_mirror_prism_node)
	_add_box(_mirror_prism_node, "MirrorFrame", Vector3(0.16, 0.20, 0.03), Vector3.ZERO, bronze_mat)
	_add_box(_mirror_prism_node, "MirrorFace", Vector3(0.12, 0.16, 0.012), Vector3(0.0, 0.0, 0.016), _mat_glow(Color("#ffd878"), 1.35))

	# Golden light-beam connecting lantern -> prism -> central reliquary wax clasp
	_mirror_beam_node = Node3D.new()
	_mirror_beam_node.name = "MirrorGoldenBeam"
	_mirror_beam_node.visible = false
	_altar_root.add_child(_mirror_beam_node)
	var bmat := _mat_glow(Color("#ffe276"), 2.6)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(1.0, 0.88, 0.44, 0.78)
	_add_beam_segment(_mirror_beam_node, lan_pos + Vector3(0.0, 0.18, 0.0), prism_pos + Vector3(0.0, 0.28, 0.0), 0.016, bmat)
	_add_beam_segment(_mirror_beam_node, prism_pos + Vector3(0.0, 0.28, 0.0), Vector3(0.0, 1.15, 0.13), 0.018, bmat)

	# 7. Centerpiece Sealed Iron-Bound Reliquary Coffer + Meltable Crimson Wax Seal + Gilded Chalice
	var cof_root := Node3D.new()
	cof_root.name = "IronBoundReliquaryCoffer"
	cof_root.position = Vector3(0.0, 0.99, 0.02)
	_altar_root.add_child(cof_root)

	_add_box(cof_root, "CofferBody", Vector3(0.42, 0.20, 0.28), Vector3(0.0, 0.10, 0.0), oak_mat)
	_add_box(cof_root, "CofferBandL", Vector3(0.04, 0.21, 0.295), Vector3(-0.15, 0.10, 0.0), iron_mat)
	_add_box(cof_root, "CofferBandR", Vector3(0.04, 0.21, 0.295), Vector3(0.15, 0.10, 0.0), iron_mat)
	_add_box(cof_root, "CofferGoldTrim", Vector3(0.435, 0.032, 0.295), Vector3(0.0, 0.185, 0.0), bronze_mat)
	_add_box(cof_root, "CofferLockPlate", Vector3(0.09, 0.09, 0.03), Vector3(0.0, 0.15, 0.145), brass_mat)

	_wax_seal_node = _add_cyl(cof_root, "CrimsonWaxSeal", 0.036, 0.036, 0.022, 12, Vector3(0.0, 0.15, 0.165), wax_mat)
	_wax_seal_node.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	# Hinged Coffer Lid (pivots along rear top edge z = -0.14, swings open on 5/5 unlock!)
	_coffer_lid_pivot = Node3D.new()
	_coffer_lid_pivot.name = "CofferLidPivot"
	_coffer_lid_pivot.position = Vector3(0.0, 0.20, -0.14)
	cof_root.add_child(_coffer_lid_pivot)
	_add_box(_coffer_lid_pivot, "LidPlank", Vector3(0.43, 0.075, 0.29), Vector3(0.0, 0.038, 0.14), oak_mat)
	_add_box(_coffer_lid_pivot, "LidBandL", Vector3(0.042, 0.082, 0.30), Vector3(-0.15, 0.04, 0.14), iron_mat)
	_add_box(_coffer_lid_pivot, "LidBandR", Vector3(0.042, 0.082, 0.30), Vector3(0.15, 0.04, 0.14), iron_mat)
	_add_box(_coffer_lid_pivot, "LidCrest", Vector3(0.14, 0.032, 0.14), Vector3(0.0, 0.086, 0.14), brass_mat)

	# Illuminated Gilded Chalice of Saint Aldric resting inside the coffer!
	_chalice_node = Node3D.new()
	_chalice_node.name = "SaintAldricChalice"
	_chalice_node.position = Vector3(0.0, 0.16, 0.0)
	_chalice_node.visible = false
	cof_root.add_child(_chalice_node)
	var relic_gold := _mat_glow(Color("#eab838"), 1.35)
	relic_gold.metallic = 0.85
	relic_gold.roughness = 0.24
	_add_cyl(_chalice_node, "ChaliceFoot", 0.055, 0.068, 0.03, 10, Vector3(0.0, 0.015, 0.0), relic_gold)
	_add_cyl(_chalice_node, "ChaliceStem", 0.022, 0.022, 0.09, 8, Vector3(0.0, 0.075, 0.0), relic_gold)
	_add_cyl(_chalice_node, "ChaliceCup", 0.072, 0.042, 0.095, 12, Vector3(0.0, 0.155, 0.0), relic_gold)

	# Emerald-Gold Sanctuary Halo floating over unlocked coffer
	var halo := TorusMesh.new()
	halo.inner_radius = 0.21
	halo.outer_radius = 0.238
	_beacon_halo_ring = MeshInstance3D.new()
	_beacon_halo_ring.name = "EmeraldGoldVaultHalo"
	_beacon_halo_ring.mesh = halo
	_beacon_halo_ring.position = Vector3(0.0, 1.38, 0.02)
	_beacon_halo_ring.material_override = _mat_glow(Color("#32d88a"), 1.45)
	_beacon_halo_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beacon_halo_ring.visible = false
	_altar_root.add_child(_beacon_halo_ring)

	# 8. Four Engraved Floor-Apron Acoustic Bell Flagstones (Mechanism 5 — G-33 Visual Inlays)
	_flagstone_inlay_mats.clear()
	for fi in 4:
		var fx := -0.45 + float(fi) * 0.30
		_add_box(_altar_root, "AcousticSlab_%d" % fi, Vector3(0.24, 0.028, 0.24), Vector3(fx, 0.014, 0.80), ashlar_dark)
		var fmat := _mat_glow(Color("#46586e"), 0.50)
		_flagstone_inlay_mats.append(fmat)
		_add_box(_altar_root, "AcousticGlyph_%d" % fi, Vector3(0.14, 0.014, 0.14), Vector3(fx, 0.030, 0.80), fmat)

	# 9. Non-Shadow-Casting Local Accent Lights (never contend with LightPool shadow slots!)
	_lantern_light = OmniLight3D.new()
	_lantern_light.name = "AltarLanternLight"
	_lantern_light.position = lan_pos + Vector3(0.0, 0.26, 0.08)
	_lantern_light.light_color = Color("#ffac52")
	_lantern_light.light_energy = 2.0
	_lantern_light.omni_range = 4.6
	_lantern_light.shadow_enabled = false
	_altar_root.add_child(_lantern_light)

	_rune_light = OmniLight3D.new()
	_rune_light.name = "AltarRuneLight"
	_rune_light.position = Vector3(-0.36, 1.50, -0.22)
	_rune_light.light_color = Color("#4ae2f5")
	_rune_light.light_energy = 1.45
	_rune_light.omni_range = 4.0
	_rune_light.shadow_enabled = false
	_altar_root.add_child(_rune_light)

	_beacon_light = OmniLight3D.new()
	_beacon_light.name = "AltarVaultBeaconLight"
	_beacon_light.position = Vector3(0.0, 1.44, 0.08)
	_beacon_light.light_color = Color("#62f6ad")
	_beacon_light.light_energy = 0.0
	_beacon_light.omni_range = 6.2
	_beacon_light.shadow_enabled = false
	_altar_root.add_child(_beacon_light)
	PropBakerT.bake_owned(_altar_root, self, true, true, 0.15)   # WS9: one mesh per moving part; WS9b: + per held material; tiny parts cast none
	GlowShadowsT.off(_altar_root)   # scenes lane: glowing parts cast no shadow


func _sync_3d_altar_from_engine() -> void:
	if puzzle_engine == null or not is_instance_valid(_altar_root):
		return

	# 1. Rune Dial Obelisk rings
	var ob := puzzle_engine.get_mechanism_state("rune_dial_obelisk")
	var rings: Array = ob.get("rings", [0, 0, 0])
	var ob_solved := bool(ob.get("solved", false))
	for i in mini(3, _rune_ring_nodes.size()):
		if is_instance_valid(_rune_ring_nodes[i]):
			_rune_ring_nodes[i].rotation.y = float(int(rings[i])) * (TAU / 6.0)
		if i < _rune_glow_mats.size() and _rune_glow_mats[i] != null:
			_rune_glow_mats[i].emission = Color("#ffd966") if ob_solved else Color("#46e4f2")
			_rune_glow_mats[i].albedo_color = Color("#ffe794") if ob_solved else Color("#7ef0ff")
			_rune_glow_mats[i].emission_energy_multiplier = 2.1 if ob_solved else 1.65
	if is_instance_valid(_rune_light):
		_rune_light.light_color = Color("#ffe074") if ob_solved else Color("#4ae2f5")

	# 2. Counterweight Portcullis mini-arch lift
	var pc := puzzle_engine.get_mechanism_state("counterweight_portcullis")
	var lift_frac := clampf(float(int(pc.get("lift_pct_milli", 0))) / 1000.0, 0.0, 1.0)
	if is_instance_valid(_counterweight_bar):
		_counterweight_bar.position.y = 0.06 + lift_frac * 0.24
	for wt: Node3D in _counterweight_weights:
		if is_instance_valid(wt):
			wt.position.y = 0.42 - lift_frac * 0.22

	# 3. Floodgate Sluice valve rotation, canal level, raft height & MatterSim quench steam
	var fl := puzzle_engine.get_mechanism_state("floodgate_sluice_cistern")
	var vturns := int(fl.get("valve_turns", 0))
	if is_instance_valid(_sluice_wheel_node):
		_sluice_wheel_node.rotation.x = float(vturns) * (PI / 3.0)
	var canal_mm := int((fl.get("heights_mm", {}) as Dictionary).get("cistern_canal", 300))
	var water_frac := clampf(float(canal_mm) / 2600.0, 0.05, 1.0)
	if is_instance_valid(_sluice_water_mesh):
		_sluice_water_mesh.position.y = 1.005 + water_frac * 0.045
	if is_instance_valid(_sluice_raft_node):
		_sluice_raft_node.position.y = 1.028 + water_frac * 0.045
	var quenched := bool(fl.get("fire_quenched", false))
	if _fire_grate_ember_mat != null:
		_fire_grate_ember_mat.emission = Color("#5cd8e0") if quenched else Color("#ff6a1c")
		_fire_grate_ember_mat.albedo_color = Color("#86eef5") if quenched else Color("#ff9842")
		_fire_grate_ember_mat.emission_energy_multiplier = 1.25 if quenched else 2.2
	for st: Dictionary in _steam_wisps:
		var sn: MeshInstance3D = st["node"]
		if is_instance_valid(sn):
			sn.visible = quenched

	# 4. Brazier-Mirror Relay prism angle, lantern flame & golden beam
	var bm := puzzle_engine.get_mechanism_state("brazier_mirror_relay")
	var lit := bool(bm.get("brazier_lit", false))
	var melted := bool(bm.get("wax_seal_melted", false))
	var mirrors: Array = bm.get("mirrors", [])
	if is_instance_valid(_mirror_prism_node) and not mirrors.is_empty():
		var m0: Dictionary = mirrors[0]
		_mirror_prism_node.rotation.y = deg_to_rad(float(int(m0.get("angle_deg", 45))))
	if is_instance_valid(_mirror_beam_node):
		_mirror_beam_node.visible = lit and (melted or (bm.get("beam_segments", []) as Array).size() >= 2)
	if is_instance_valid(_wax_seal_node):
		_wax_seal_node.visible = not melted

	# 5. Acoustic Bell Flagstone floor inlays
	var ac := puzzle_engine.get_mechanism_state("acoustic_bell_flagstones")
	var lit_stones: Array = ac.get("lit_stones", [])
	var ac_solved := bool(ac.get("solved", false))
	for fi in mini(4, _flagstone_inlay_mats.size()):
		var fid := DungeonPuzzleEngine.FLAGSTONE_IDS[fi]
		var is_lit := ac_solved or (fid in lit_stones)
		var fm: StandardMaterial3D = _flagstone_inlay_mats[fi]
		if fm != null:
			fm.emission = Color("#34d88e") if ac_solved else (Color("#e8b848") if is_lit else Color("#3c4d60"))
			fm.albedo_color = Color("#74f0b8") if ac_solved else (Color("#ffd874") if is_lit else Color("#5e7084"))
			fm.emission_energy_multiplier = 1.40 if is_lit else 0.45

	# 6. Five Front Frieze Seal Gems + Hinged Iron-Bound Reliquary Coffer + Emerald-Gold Beacon
	var mechs := puzzle_engine.get_all_mechanisms()
	for i in mini(5, _seal_gem_mats.size()):
		var mid := DungeonPuzzleEngine.MECHANISM_IDS[i]
		var m_solved := bool((mechs.get(mid, {}) as Dictionary).get("solved", false))
		var gm: StandardMaterial3D = _seal_gem_mats[i]
		if gm != null:
			gm.emission = Color("#2ce08a") if m_solved else Color("#5a4430")
			gm.albedo_color = Color("#6cf2b4") if m_solved else Color("#78624c")
			gm.emission_energy_multiplier = 1.40 if m_solved else 0.45

	var vault := puzzle_engine.get_master_vault_state()
	var unlocked := bool(vault.get("vault_unlocked", false))
	if is_instance_valid(_coffer_lid_pivot):
		_coffer_lid_pivot.rotation.x = deg_to_rad(-68.0) if unlocked else 0.0
	if is_instance_valid(_chalice_node):
		_chalice_node.visible = unlocked
	if is_instance_valid(_beacon_halo_ring):
		_beacon_halo_ring.visible = unlocked
	if is_instance_valid(_beacon_light):
		_beacon_light.light_energy = 2.85 if unlocked else 0.0


func step_visuals(delta: float) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	elapsed_s += delta
	var t := elapsed_s

	var bm := puzzle_engine.get_mechanism_state("brazier_mirror_relay") if puzzle_engine != null else {}
	var fl := puzzle_engine.get_mechanism_state("floodgate_sluice_cistern") if puzzle_engine != null else {}
	var vault := puzzle_engine.get_master_vault_state() if puzzle_engine != null else {}
	var lit := bool(bm.get("brazier_lit", false))
	var quenched := bool(fl.get("fire_quenched", false))
	var unlocked := bool(vault.get("vault_unlocked", false))

	# Deterministic warm amber lantern flicker (ZERO raw RNG!)
	if is_instance_valid(_lantern_light):
		var flk := 1.0 + 0.08 * sin(t * 7.2) + 0.05 * cos(t * 13.1)
		_lantern_light.light_energy = (2.85 if lit else 1.85) * flk
	if is_instance_valid(_lantern_flame_node):
		var sc_y := (1.15 if lit else 0.78) + 0.12 * sin(t * 9.4)
		_lantern_flame_node.scale = Vector3(1.0, sc_y, 1.0)

	# Concentric rune dial turret soft pulse
	if is_instance_valid(_rune_light):
		_rune_light.light_energy = 1.45 + 0.22 * sin(t * 3.2)

	# Rising MatterSim steam wisps above quenched oil-fire grate
	for st: Dictionary in _steam_wisps:
		var sn: MeshInstance3D = st["node"]
		if not is_instance_valid(sn):
			continue
		sn.visible = quenched
		if quenched:
			var cyc := fposmod(t * float(st["speed"]) + float(st["phase"]), 1.0)
			var bpos: Vector3 = st["base"]
			sn.position = Vector3(
				bpos.x + sin(t * 2.1 + float(st["phase"]) * TAU) * 0.035,
				bpos.y + cyc * 0.36,
				bpos.z + cos(t * 1.7 + float(st["phase"]) * TAU) * 0.030
			)
			var sc := 0.55 + cyc * 1.15
			sn.scale = Vector3(sc, sc * 0.85, sc)

	# Unlocked Reliquary emerald-gold sanctuary beacon & floating halo rotation
	if unlocked:
		if is_instance_valid(_beacon_light):
			_beacon_light.light_energy = 2.80 + 0.35 * sin(t * 3.6)
		if is_instance_valid(_beacon_halo_ring):
			_beacon_halo_ring.position.y = 1.40 + 0.03 * sin(t * 2.8)
			_beacon_halo_ring.rotation.y = t * 0.75
			_beacon_halo_ring.rotation.x = deg_to_rad(14.0) * sin(t * 1.9)
		if is_instance_valid(_chalice_node):
			_chalice_node.rotation.y = t * 0.45


# ==============================================================================
# Dark-Stone UiSkin Interactive Overlay (`CanvasLayer`)
# ==============================================================================

func _build_overlay_ui() -> void:
	_dark_theme = UiSkin.build_theme("dark", 0.94, 1080)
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
	_overlay_canvas.name = "ReliquaryPuzzleCanvas"
	_overlay_canvas.layer = 24
	add_child(_overlay_canvas)

	# 1. Diegetic Proximity Prompt Pill (shown near altar while panel is closed)
	var prompt_host := Control.new()
	prompt_host.name = "ReliquaryPromptHost"
	prompt_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_host.rotation = 0.0
	_overlay_canvas.add_child(prompt_host)

	var prompt_anchor := CenterContainer.new()
	prompt_anchor.name = "ReliquaryPromptAnchor"
	prompt_anchor.anchor_left = 0.0
	prompt_anchor.anchor_right = 1.0
	prompt_anchor.anchor_top = 0.84
	prompt_anchor.anchor_bottom = 0.92
	prompt_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_anchor.rotation = 0.0
	prompt_host.add_child(prompt_anchor)

	_prompt_panel = _make_card_panel(Color(0.06, 0.10, 0.10, 0.92), Color("#d4a848"), 18, 9, 2, 2)
	_prompt_panel.name = "ReliquaryPromptPanel"
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	prompt_anchor.add_child(_prompt_panel)

	_prompt_label = _make_label("", 14, Color("#f2e4c4"), _font_label)
	_prompt_label.name = "ReliquaryPromptLabel"
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_child(_prompt_label)

	# 2. Upright Dark-Stone UiSkin Interactive Vault Mechanism Panel (docked right so 3D Altar shines on left!)
	_panel_root = Control.new()
	_panel_root.name = "ReliquaryPanelRoot"
	_panel_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel_root.rotation = 0.0
	_panel_root.visible = false
	_overlay_canvas.add_child(_panel_root)

	_main_panel = PanelContainer.new()
	_main_panel.name = "ReliquaryVaultPanel"
	_main_panel.theme = _dark_theme
	_main_panel.anchor_left = 0.435
	_main_panel.anchor_right = 0.988
	_main_panel.anchor_top = 0.138
	_main_panel.anchor_bottom = 0.892
	_main_panel.offset_left = 0.0
	_main_panel.offset_right = 0.0
	_main_panel.offset_top = 0.0
	_main_panel.offset_bottom = 0.0
	_main_panel.rotation = 0.0
	var outer_sb := StyleBoxFlat.new()
	outer_sb.bg_color = Color(0.070, 0.110, 0.108, 0.955)
	outer_sb.border_color = Color("#c89e48")
	outer_sb.set_border_width_all(2)
	outer_sb.set_corner_radius_all(2)
	outer_sb.content_margin_left = 26
	outer_sb.content_margin_right = 26
	outer_sb.content_margin_top = 18
	outer_sb.content_margin_bottom = 16
	_main_panel.add_theme_stylebox_override(&"panel", outer_sb)
	_panel_root.add_child(_main_panel)

	var main_vb := VBoxContainer.new()
	main_vb.name = "ReliquaryMainColumn"
	main_vb.add_theme_constant_override(&"separation", 10)
	main_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vb.rotation = 0.0
	_main_panel.add_child(main_vb)

	# --- Header Row ---
	var hdr := HBoxContainer.new()
	hdr.name = "ReliquaryHeaderRow"
	hdr.add_theme_constant_override(&"separation", 10)
	hdr.rotation = 0.0
	main_vb.add_child(hdr)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override(&"separation", 2)
	title_vb.rotation = 0.0
	hdr.add_child(title_vb)

	var title_lbl := _make_label(ScreenWords.w("dungeon.reliquary_bridge.sunken_reliquary_vault"), 20, Color("#f2e4c4"), _font_title)
	title_lbl.name = "ReliquaryTitleLabel"
	title_vb.add_child(title_lbl)

	_lbl_slot_badge = _make_label(ScreenWords.w("screen.reliquary.badge_idle"), 11, Color("#a8ccc0"), _font_label)
	_lbl_slot_badge.name = "ReliquarySubtitleLabel"
	title_vb.add_child(_lbl_slot_badge)

	_pill_vault_status = _make_card_panel(Color("#1d2b2a"), Color("#c89d46"), 10, 5, 2, 1)
	_pill_vault_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lbl_vault_progress = _make_label(ScreenWords.w("dungeon.reliquary_bridge.n_0_5_seals"), 12, Color("#f2dc9b"), _font_label)
	_lbl_vault_progress.name = "VaultProgressLabel"
	_pill_vault_status.add_child(_lbl_vault_progress)
	hdr.add_child(_pill_vault_status)

	var close_btn := _make_action_button(ScreenWords.w("dungeon.hazards_warden.close"), "CloseReliquaryButton", true)
	close_btn.pressed.connect(func() -> void: close_puzzle_panel())
	hdr.add_child(close_btn)

	# 5-Seal Progress Strip
	var seal_row := HBoxContainer.new()
	seal_row.name = "SealProgressStrip"
	seal_row.add_theme_constant_override(&"separation", 6)
	seal_row.rotation = 0.0
	main_vb.add_child(seal_row)
	_seal_dot_panels.clear()
	_seal_dot_labels.clear()
	var seal_names := [ScreenWords.w("dungeon.reliquary_bridge.i_rune_dial"), ScreenWords.w("dungeon.reliquary_bridge.ii_portcullis"), ScreenWords.w("dungeon.reliquary_bridge.iii_sluice"), ScreenWords.w("dungeon.reliquary_bridge.iv_mirrors"), ScreenWords.w("dungeon.reliquary_bridge.v_bells")]
	for si in 5:
		var sp := _make_card_panel(Color("#131d1e"), Color("#4f6160"), 6, 3, 2, 1)
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sl := _make_label(seal_names[si], 10, Color("#b6c8c2"), _font_label)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sp.add_child(sl)
		seal_row.add_child(sp)
		_seal_dot_panels.append(sp)
		_seal_dot_labels.append(sl)

	# Scroll container for responsive safety (zero scrollbar needed at 1920x1080, clean scrolling at 720p!)
	var scroller := ScrollContainer.new()
	scroller.name = "ChambersScroll"
	scroller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.rotation = 0.0
	main_vb.add_child(scroller)

	var body_vb := VBoxContainer.new()
	body_vb.name = "ChambersBodyColumn"
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override(&"separation", 8)
	body_vb.rotation = 0.0
	scroller.add_child(body_vb)

	# --- 2x2 Grid for Chambers 1..4 ---
	var grid := GridContainer.new()
	grid.name = "ChambersGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 8)
	grid.rotation = 0.0
	body_vb.add_child(grid)

	grid.add_child(_build_chamber1_rune_card())
	grid.add_child(_build_chamber2_portcullis_card())
	grid.add_child(_build_chamber3_sluice_card())
	grid.add_child(_build_chamber4_mirror_card())

	# --- Full-Width Chamber 5: Acoustic Bell Flagstones (G-33 Visual Glyph Sequence) ---
	body_vb.add_child(_build_chamber5_acoustic_card())

	# --- Master Reliquary Vault & 4-Relic Chronicle Treasure Ledger ---
	_vault_ledger_box = _make_card_panel(Color(0.10, 0.13, 0.11, 0.96), Color("#b58c3c"), 14, 10, 2, 2)
	_vault_ledger_box.name = "MasterVaultLedgerBox"
	_vault_ledger_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_child(_vault_ledger_box)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 7)
	lvb.rotation = 0.0
	_vault_ledger_box.add_child(lvb)

	_lbl_vault_ledger_title = _make_label(ScreenWords.w("dungeon.reliquary_bridge.master_reliquary_seal_0_5_locks"), 13, Color("#f2d688"), _font_label)
	_lbl_vault_ledger_title.name = "VaultLedgerTitle"
	lvb.add_child(_lbl_vault_ledger_title)

	_lbl_vault_ledger_body = _make_label(ScreenWords.w("dungeon.reliquary_bridge.engage_all_five_subterranean"), 15, Color("#e4decb"), _font_body)
	_lbl_vault_ledger_body.name = "VaultLedgerBody"
	_lbl_vault_ledger_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lvb.add_child(_lbl_vault_ledger_body)

	_relic_cards_grid = GridContainer.new()
	_relic_cards_grid.name = "RelicTreasureCardsGrid"
	_relic_cards_grid.columns = 2
	_relic_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_cards_grid.add_theme_constant_override(&"h_separation", 8)
	_relic_cards_grid.add_theme_constant_override(&"v_separation", 6)
	_relic_cards_grid.rotation = 0.0
	_relic_cards_grid.visible = false
	lvb.add_child(_relic_cards_grid)

	# --- Verified 146-SFX Audio & Per-Slot CaptionStrip Telemetry Box ---
	var footer_box := _make_card_panel(Color(0.050, 0.078, 0.080, 0.94), Color("#466a64"), 12, 8, 2, 1)
	footer_box.name = "ReliquaryTelemetryFooterBox"
	footer_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_vb.add_child(footer_box)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override(&"separation", 3)
	fvb.rotation = 0.0
	footer_box.add_child(fvb)

	_lbl_audio_footer = _make_label(ScreenWords.w("screen.reliquary.footer"), 11, Color("#9ad8c4"), _font_label)
	_lbl_audio_footer.name = "ReliquaryAudioFooter"
	fvb.add_child(_lbl_audio_footer)

	_lbl_caption_line = _make_label(ScreenWords.w("dungeon.reliquary_bridge.awaiting_chamber_mechanism"), 14, Color("#ded8c8"), _font_body)
	_lbl_caption_line.name = "ReliquaryCaptionReadout"
	_lbl_caption_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fvb.add_child(_lbl_caption_line)


func _build_chamber1_rune_card() -> PanelContainer:
	var card := _make_card_panel(Color(0.055, 0.082, 0.088, 0.94), Color("#4c8e9e"), 10, 8, 2, 1)
	card.name = "Chamber1RuneCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	vb.rotation = 0.0
	card.add_child(vb)

	var th := HBoxContainer.new()
	th.rotation = 0.0
	vb.add_child(th)
	th.add_child(_make_label(ScreenWords.w("dungeon.reliquary_bridge.n_1_rune_dial_obelisk"), 12, Color("#8aeaf8"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.rotation = 0.0
	th.add_child(sp)
	_pill_rune_badge = _make_status_pill(ScreenWords.w("dungeon.reliquary_bridge.locked"), Color("#25221b"), Color("#e8d49c"), Color("#866d36"))
	th.add_child(_pill_rune_badge)

	_lbl_rune_status = _make_label(ScreenWords.w("dungeon.reliquary_bridge.rings"), 14, Color("#ece6d6"), _font_body_bold)
	_lbl_rune_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_rune_status)

	_lbl_rune_frieze = _make_label(ScreenWords.w("dungeon.reliquary_bridge.target"), 13, Color("#b8d2cc"), _font_body)
	_lbl_rune_frieze.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_rune_frieze)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override(&"separation", 5)
	row1.rotation = 0.0
	vb.add_child(row1)
	var b_ins := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.frieze"), "BtnRuneInspect", false)
	b_ins.pressed.connect(func() -> void: action_inspect_rune_obelisk(active_slot_id))
	row1.add_child(b_ins)
	var b_o := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.outer_1"), "BtnRuneOuter", false)
	b_o.pressed.connect(func() -> void: action_turn_rune_ring(active_slot_id, 0, 1))
	row1.add_child(b_o)
	var b_m := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.mid_1"), "BtnRuneMiddle", false)
	b_m.pressed.connect(func() -> void: action_turn_rune_ring(active_slot_id, 1, 1))
	row1.add_child(b_m)
	var b_i := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.inner_1"), "BtnRuneInner", false)
	b_i.pressed.connect(func() -> void: action_turn_rune_ring(active_slot_id, 2, 1))
	row1.add_child(b_i)
	var b_al := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.align_seal"), "BtnRuneAlign", true)
	b_al.pressed.connect(func() -> void: action_align_rune_obelisk(active_slot_id))
	row1.add_child(b_al)
	return card


func _build_chamber2_portcullis_card() -> PanelContainer:
	var card := _make_card_panel(Color(0.055, 0.082, 0.088, 0.94), Color("#b48a3e"), 10, 8, 2, 1)
	card.name = "Chamber2PortcullisCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	vb.rotation = 0.0
	card.add_child(vb)

	var th := HBoxContainer.new()
	th.rotation = 0.0
	vb.add_child(th)
	th.add_child(_make_label(ScreenWords.w("dungeon.reliquary_bridge.n_2_counterweight_portcullis"), 12, Color("#f2d282"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.rotation = 0.0
	th.add_child(sp)
	_pill_port_badge = _make_status_pill(ScreenWords.w("dungeon.reliquary_bridge.n_0_lift"), Color("#25221b"), Color("#e8d49c"), Color("#866d36"))
	th.add_child(_pill_port_badge)

	_lbl_port_status = _make_label(ScreenWords.w("dungeon.reliquary_bridge.load_0_0_150_0_kg"), 14, Color("#ece6d6"), _font_body_bold)
	_lbl_port_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_port_status)

	_lbl_port_detail = _make_label(ScreenWords.w("dungeon.reliquary_bridge.target_145_155_kg_overload_175"), 13, Color("#b8d2cc"), _font_body)
	_lbl_port_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_port_detail)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override(&"separation", 5)
	row1.rotation = 0.0
	vb.add_child(row1)
	var b_cr := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.n_30kg_crate"), "BtnPortCrate", false)
	b_cr.pressed.connect(func() -> void: action_place_counterweight_crate(active_slot_id, "plate_a", "ashlar_crate"))
	row1.add_child(b_cr)
	var b_br := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.n_15kg_ingot"), "BtnPortIngot", false)
	b_br.pressed.connect(func() -> void: action_place_counterweight_crate(active_slot_id, "plate_b", "bronze_ballast"))
	row1.add_child(b_br)
	var b_pa := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.plate_a"), "BtnPortcullisPlateA", false)
	b_pa.pressed.connect(func() -> void: action_step_portcullis_plate(active_slot_id, "plate_a"))
	row1.add_child(b_pa)
	var b_pb := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.co_op_plate_b"), "BtnPortcullisPlateB", true)
	b_pb.pressed.connect(func() -> void:
		var partner := 1 if active_slot_id == 0 else 0
		register_slot(partner, 5002, {"actor_name": ScreenWords.w("dungeon.reliquary_bridge.partner_slot", {"partner": int(partner)}), "weight_milli_kg": DungeonPuzzleEngine.DEFAULT_ACTOR_WEIGHT_MILLI_KG})
		action_step_portcullis_plate(partner, "plate_b")
	)
	row1.add_child(b_pb)
	var b_cl := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.clear"), "BtnPortClear", false)
	b_cl.pressed.connect(func() -> void: action_clear_portcullis_plates(active_slot_id))
	row1.add_child(b_cl)
	return card


func _build_chamber3_sluice_card() -> PanelContainer:
	var card := _make_card_panel(Color(0.055, 0.082, 0.088, 0.94), Color("#3ba8b8"), 10, 8, 2, 1)
	card.name = "Chamber3SluiceCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	vb.rotation = 0.0
	card.add_child(vb)

	var th := HBoxContainer.new()
	th.rotation = 0.0
	vb.add_child(th)
	th.add_child(_make_label(ScreenWords.w("dungeon.reliquary_bridge.n_3_floodgate_sluice_fire_grate"), 12, Color("#76eef8"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.rotation = 0.0
	th.add_child(sp)
	_pill_sluice_badge = _make_status_pill(ScreenWords.w("dungeon.reliquary_bridge.white_hot"), Color("#3a1b16"), Color("#ffb48a"), Color("#b85838"))
	th.add_child(_pill_sluice_badge)

	_lbl_sluice_status = _make_label(ScreenWords.w("dungeon.reliquary_bridge.upper_2400_canal_300_grate_0_mm"), 14, Color("#ece6d6"), _font_body_bold)
	_lbl_sluice_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_sluice_status)

	_lbl_sluice_detail = _make_label(ScreenWords.w("dungeon.reliquary_bridge.float_raft_1400mm_quench_grate"), 13, Color("#b8d2cc"), _font_body)
	_lbl_sluice_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_sluice_detail)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override(&"separation", 5)
	row1.rotation = 0.0
	vb.add_child(row1)
	var b_uc := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.upper_canal"), "BtnSluiceUpperToCanal", false)
	b_uc.pressed.connect(func() -> void: action_turn_sluice_valve(active_slot_id, "valve_upper_to_canal", 600))
	row1.add_child(b_uc)
	var b_cg := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.canal_grate"), "BtnSluiceCanalToGrate", false)
	b_cg.pressed.connect(func() -> void: action_turn_sluice_valve(active_slot_id, "valve_canal_to_grate", 600))
	row1.add_child(b_cg)
	var b_rf := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.board_raft"), "BtnSluiceBoardRaft", false)
	b_rf.pressed.connect(func() -> void: action_board_timber_raft(active_slot_id))
	row1.add_child(b_rf)
	var b_bal := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.balance_sluice"), "BtnSluiceBalance", true)
	b_bal.pressed.connect(func() -> void: action_balance_sluice_sequence(active_slot_id))
	row1.add_child(b_bal)
	return card


func _build_chamber4_mirror_card() -> PanelContainer:
	var card := _make_card_panel(Color(0.055, 0.082, 0.088, 0.94), Color("#d49e3c"), 10, 8, 2, 1)
	card.name = "Chamber4MirrorCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 5)
	vb.rotation = 0.0
	card.add_child(vb)

	var th := HBoxContainer.new()
	th.rotation = 0.0
	vb.add_child(th)
	th.add_child(_make_label(ScreenWords.w("dungeon.reliquary_bridge.n_4_brazier_mirror_relay_45"), 12, Color("#ffe086"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.rotation = 0.0
	th.add_child(sp)
	_pill_mirror_badge = _make_status_pill(ScreenWords.w("dungeon.reliquary_bridge.unlit"), Color("#25221b"), Color("#e8d49c"), Color("#866d36"))
	th.add_child(_pill_mirror_badge)

	_lbl_mirror_status = _make_label(ScreenWords.w("dungeon.reliquary_bridge.brazier_unlit_mirrors_45_315"), 14, Color("#ece6d6"), _font_body_bold)
	_lbl_mirror_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_mirror_status)

	_lbl_mirror_detail = _make_label(ScreenWords.w("dungeon.reliquary_bridge.ignite_oil_brazier_aim_bronze"), 13, Color("#b8d2cc"), _font_body)
	_lbl_mirror_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_lbl_mirror_detail)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override(&"separation", 5)
	row1.rotation = 0.0
	vb.add_child(row1)
	var b_ig := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.ignite"), "BtnMirrorIgnite", false)
	b_ig.pressed.connect(func() -> void: action_ignite_brazier(active_slot_id))
	row1.add_child(b_ig)
	var b_m1 := _make_action_button("M1 +45°", "BtnMirror1", false)
	b_m1.pressed.connect(func() -> void: action_rotate_mirror(active_slot_id, "mirror_1", 1))
	row1.add_child(b_m1)
	var b_m2 := _make_action_button("M2 +45°", "BtnMirror2", false)
	b_m2.pressed.connect(func() -> void: action_rotate_mirror(active_slot_id, "mirror_2", 1))
	row1.add_child(b_m2)
	var b_m3 := _make_action_button("M3 +45°", "BtnMirror3", false)
	b_m3.pressed.connect(func() -> void: action_rotate_mirror(active_slot_id, "mirror_3", 1))
	row1.add_child(b_m3)
	var b_al := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.melt_seal"), "BtnMirrorAlign", true)
	b_al.pressed.connect(func() -> void: action_align_mirror_relay(active_slot_id))
	row1.add_child(b_al)
	return card


func _build_chamber5_acoustic_card() -> PanelContainer:
	var card := _make_card_panel(Color(0.058, 0.078, 0.095, 0.95), Color("#8a7ce0"), 12, 8, 2, 1)
	card.name = "Chamber5AcousticCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 6)
	vb.rotation = 0.0
	card.add_child(vb)

	var th := HBoxContainer.new()
	th.rotation = 0.0
	vb.add_child(th)
	th.add_child(_make_label(ScreenWords.w("dungeon.reliquary_bridge.n_5_the_bell_flagstones_each_with"), 12, Color("#d4caff"), _font_label))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.rotation = 0.0
	th.add_child(sp)
	_pill_acoustic_badge = _make_status_pill(ScreenWords.w("dungeon.reliquary_bridge.n_0_4_glyphs"), Color("#1e1a34"), Color("#d8ceff"), Color("#7868c4"))
	th.add_child(_pill_acoustic_badge)

	# 4 Visual Glyph Sequence Cards (100% visually solvable with muted audio!)
	var glyph_row := HBoxContainer.new()
	glyph_row.name = "G33VisualSequenceRow"
	glyph_row.add_theme_constant_override(&"separation", 8)
	glyph_row.rotation = 0.0
	vb.add_child(glyph_row)
	_acoustic_glyph_pills.clear()
	_acoustic_glyph_labels.clear()
	for i in 4:
		var gp := _make_card_panel(Color("#151926"), Color("#5d5488"), 8, 5, 2, 1)
		gp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var gl := _make_label("%d. --" % (i + 1), 13, Color("#eae4f8"), _font_body_bold)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gp.add_child(gl)
		glyph_row.add_child(gp)
		_acoustic_glyph_pills.append(gp)
		_acoustic_glyph_labels.append(gl)

	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override(&"separation", 10)
	info_row.rotation = 0.0
	vb.add_child(info_row)
	_lbl_acoustic_status = _make_label(ScreenWords.w("dungeon.reliquary_bridge.step_on_the_four_marked"), 13, Color("#d8d2e8"), _font_body)
	_lbl_acoustic_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_row.add_child(_lbl_acoustic_status)
	_lbl_acoustic_cue = _make_label(ScreenWords.w("dungeon.reliquary_bridge.cue_read_frieze"), 13, Color("#a2e6ff"), _font_body_bold)
	info_row.add_child(_lbl_acoustic_cue)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override(&"separation", 6)
	btn_row.rotation = 0.0
	vb.add_child(btn_row)
	var b_fr := _make_action_button(ScreenWords.w("dungeon.reliquary_bridge.read_frieze"), "BtnAcousticFrieze", false)
	b_fr.pressed.connect(func() -> void: action_inspect_acoustic_frieze(active_slot_id))
	btn_row.add_child(b_fr)

	for st_id: String in DungeonPuzzleEngine.FLAGSTONE_IDS:
		var sp_d: Dictionary = DungeonPuzzleEngine.FLAGSTONE_SPECS[st_id]
		var lbl_txt := "%s %s (%s)" % [String(sp_d["glyph"]), st_id.replace("_", " "), ScreenWords.w(sp_d["note"])]
		var sb := _make_action_button(lbl_txt, "BtnStone_%s" % st_id, false)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var captured_id := st_id
		sb.pressed.connect(func() -> void: action_step_flagstone(active_slot_id, captured_id))
		btn_row.add_child(sb)
	return card


func _refresh_overlay_ui() -> void:
	if puzzle_engine == null or not is_instance_valid(_main_panel):
		return

	var v := puzzle_engine.get_master_vault_state()
	var engaged := int(v.get("locks_engaged_count", 0))
	var req := int(v.get("locks_required_count", 5))
	var unlocked := bool(v.get("vault_unlocked", false))

	var slot_st := puzzle_engine.get_slot_state(active_slot_id)
	var actor_nm := String(slot_st.get("actor_name", ScreenWords.w("dungeon.hazards_warden.delver_slot_2", {"active_slot_id": active_slot_id})))
	if is_instance_valid(_lbl_slot_badge):
		_lbl_slot_badge.text = ScreenWords.w("screen.reliquary.badge", {"vault": vault_name, "name": PlayerWords.name_for(active_slot_id, actor_nm)})
	if is_instance_valid(_lbl_vault_progress):
		_lbl_vault_progress.text = ScreenWords.w("dungeon.reliquary_bridge.n_5_5_unsealed") if unlocked else (ScreenWords.w("dungeon.reliquary_bridge.seals_2", {"engaged": engaged, "req": req}))
	if is_instance_valid(_pill_vault_status):
		_restyle_panel(
			_pill_vault_status,
			Color("#163826") if unlocked else Color("#1d2b2a"),
			Color("#5cf2a4") if unlocked else Color("#c89d46")
		)

	# Seal strip indicators
	var mechs := puzzle_engine.get_all_mechanisms()
	var seal_titles := [ScreenWords.w("dungeon.reliquary_bridge.i_rune_dial"), ScreenWords.w("dungeon.reliquary_bridge.ii_portcullis"), ScreenWords.w("dungeon.reliquary_bridge.iii_sluice"), ScreenWords.w("dungeon.reliquary_bridge.iv_mirrors"), ScreenWords.w("dungeon.reliquary_bridge.v_bells")]
	for i in mini(5, _seal_dot_panels.size()):
		var mid := DungeonPuzzleEngine.MECHANISM_IDS[i]
		var solved := bool((mechs.get(mid, {}) as Dictionary).get("solved", false))
		_restyle_panel(_seal_dot_panels[i], Color("#153624") if solved else Color("#131d1e"), Color("#56e89e") if solved else Color("#4f6160"))
		_seal_dot_labels[i].text = ("✓ " if solved else "○ ") + seal_titles[i]
		_seal_dot_labels[i].add_theme_color_override(&"font_color", Color("#b4fcd4") if solved else Color("#b6c8c2"))

	# Chamber 1: Rune Dial Obelisk
	var ob: Dictionary = mechs.get("rune_dial_obelisk", {})
	var cur_r: Array = ob.get("rings", [0, 0, 0])
	var tgt_r: Array = ob.get("target_rings", [0, 0, 0])
	var ob_solved := bool(ob.get("solved", false))
	if is_instance_valid(_lbl_rune_status):
		_lbl_rune_status.text = ScreenWords.w("dungeon.reliquary_bridge.current", {"fmt_rune": _fmt_rune(int(cur_r[0])), "fmt_rune2": _fmt_rune(int(cur_r[1])), "fmt_rune3": _fmt_rune(int(cur_r[2]))})
	if is_instance_valid(_lbl_rune_frieze):
		_lbl_rune_frieze.text = ScreenWords.w("dungeon.reliquary_bridge.frieze_target_turns", {"fmt_rune": _fmt_rune(int(tgt_r[0])), "fmt_rune2": _fmt_rune(int(tgt_r[1])), "fmt_rune3": _fmt_rune(int(tgt_r[2])), "turns_count": int(ob.get("turns_count", 0))})
	_update_status_pill(_pill_rune_badge, ScreenWords.w("dungeon.reliquary_bridge.aligned") if ob_solved else ScreenWords.w("dungeon.reliquary_bridge.locked"), ob_solved)

	# Chamber 2: Counterweight Portcullis
	var pc: Dictionary = mechs.get("counterweight_portcullis", {})
	var pc_solved := bool(pc.get("solved", false))
	var pc_jam := bool(pc.get("jammed", false))
	var load_mkg := int(pc.get("total_load_milli_kg", 0))
	var lift_pct := int(pc.get("lift_pct_milli", 0)) / 10
	if is_instance_valid(_lbl_port_status):
		var coop_s := ScreenWords.w("dungeon.reliquary_bridge.co_op_sync") if bool(pc.get("coop_synchronized", false)) else ""
		_lbl_port_status.text = ScreenWords.w("dungeon.reliquary_bridge.load_150_0_kg_lift", {"format_milli_kg": DungeonPuzzleEngine.format_milli_kg(load_mkg), "lift_pct": lift_pct, "coop_s": coop_s})
	if is_instance_valid(_lbl_port_detail):
		var plates: Dictionary = pc.get("plates", {})
		var pa_kg := DungeonPuzzleEngine.format_milli_kg(int((plates.get("plate_a", {}) as Dictionary).get("load_milli_kg", 0)))
		var pb_kg := DungeonPuzzleEngine.format_milli_kg(int((plates.get("plate_b", {}) as Dictionary).get("load_milli_kg", 0)))
		_lbl_port_detail.text = ScreenWords.w("dungeon.reliquary_bridge.plate_a_plate_b", {"pa_kg": pa_kg, "pb_kg": pb_kg, "pc_jam": ScreenWords.w("dungeon.reliquary_bridge.overload_jam") if pc_jam else ""})
	_update_status_pill(_pill_port_badge, ScreenWords.w("dungeon.reliquary_bridge.jammed") if pc_jam else (ScreenWords.w("dungeon.reliquary_bridge.n_100_latched") if pc_solved else (ScreenWords.w("dungeon.reliquary_bridge.lift", {"lift_pct": lift_pct}))), pc_solved, pc_jam)

	# Chamber 3: Floodgate Sluice & Fire Grate
	var fl: Dictionary = mechs.get("floodgate_sluice_cistern", {})
	var fl_solved := bool(fl.get("solved", false))
	var fh: Dictionary = fl.get("heights_mm", {})
	var quenched := bool(fl.get("fire_quenched", false))
	var raft_ok := bool(fl.get("upper_ledge_reachable", false))
	if is_instance_valid(_lbl_sluice_status):
		_lbl_sluice_status.text = ScreenWords.w("dungeon.reliquary_bridge.upper_canal_grate_mm_total", {"cistern_upper": int(fh.get("cistern_upper", 0)), "cistern_canal": int(fh.get("cistern_canal", 0)), "cistern_grate": int(fh.get("cistern_grate", 0)), "total_conserved_mm": int(fl.get("total_conserved_mm", 2700))})
	if is_instance_valid(_lbl_sluice_detail):
		var heat_s := ScreenWords.w("dungeon.reliquary_bridge.the_grate_is_drowned") if quenched else ScreenWords.w("dungeon.reliquary_bridge.the_grate_burns_white_hot")
		var raft_s := ScreenWords.w("dungeon.reliquary_bridge.the_raft_reaches_the_ledge") if raft_ok else ScreenWords.w("dungeon.reliquary_bridge.the_raft_is_too_low")
		_lbl_sluice_detail.text = "%s · %s" % [heat_s, raft_s]
	_update_status_pill(_pill_sluice_badge, ScreenWords.w("dungeon.reliquary_bridge.quenched") if fl_solved else (ScreenWords.w("dungeon.reliquary_bridge.steam") if quenched else ScreenWords.w("dungeon.reliquary_bridge.white_hot")), fl_solved, not quenched)

	# Chamber 4: Brazier-Mirror Relay
	var bm: Dictionary = mechs.get("brazier_mirror_relay", {})
	var bm_solved := bool(bm.get("solved", false))
	var lit := bool(bm.get("brazier_lit", false))
	var mirrors: Array = bm.get("mirrors", [])
	var m_ang := [0, 0, 0]
	for mi in mini(3, mirrors.size()):
		m_ang[mi] = int((mirrors[mi] as Dictionary).get("angle_deg", 0))
	if is_instance_valid(_lbl_mirror_status):
		_lbl_mirror_status.text = ScreenWords.w("dungeon.reliquary_bridge.brazier_m1_m2_m3", {"lit": "LIT" if lit else ScreenWords.w("dungeon.reliquary_bridge.unlit"), "m_ang": int(m_ang[0]), "m_ang2": int(m_ang[1]), "m_ang3": int(m_ang[2])})
	if is_instance_valid(_lbl_mirror_detail):
		var hit_t := String(bm.get("beam_hit_type", "unlit")).to_upper()
		var seg_n := (bm.get("beam_segments", []) as Array).size()
		_lbl_mirror_detail.text = ScreenWords.w("dungeon.reliquary_bridge.beam_segs_wax_seal", {"seg_n": int(seg_n), "hit_t": hit_t, "wax_seal_melted": ScreenWords.w("dungeon.reliquary_bridge.melted") if bool(bm.get("wax_seal_melted", false)) else ScreenWords.w("dungeon.reliquary_bridge.intact")})
	_update_status_pill(_pill_mirror_badge, ScreenWords.w("dungeon.reliquary_bridge.wax_melted") if bm_solved else ("LIT" if lit else ScreenWords.w("dungeon.reliquary_bridge.unlit")), bm_solved)

	# Chamber 5: Acoustic Bell Flagstones (G-33 Visual Glyph Sequence)
	var ac: Dictionary = mechs.get("acoustic_bell_flagstones", {})
	var ac_solved := bool(ac.get("solved", false))
	var seq: Array = ac.get("target_sequence", [])
	var prog := int(ac.get("progress_index", 0))
	for i in mini(4, seq.size()):
		var st_id := String(seq[i])
		var sp_d: Dictionary = DungeonPuzzleEngine.FLAGSTONE_SPECS.get(st_id, {})
		var lit_step := ac_solved or (i < prog)
		if i < _acoustic_glyph_labels.size():
			_acoustic_glyph_labels[i].text = "%d. %s %s (%s)\n%s" % [
				i + 1, String(sp_d.get("glyph", "?")), st_id.replace("_", " "),
				String(sp_d.get("note", "")), String(sp_d.get("pulse_pattern", ""))
			]
			_acoustic_glyph_labels[i].add_theme_color_override(&"font_color", Color("#b4fcd4") if lit_step else Color("#ebe4fa"))
		if i < _acoustic_glyph_pills.size():
			_restyle_panel(_acoustic_glyph_pills[i], Color("#153624") if lit_step else Color("#151926"), Color("#56e89e") if lit_step else Color("#6e60a6"))
	if is_instance_valid(_lbl_acoustic_cue):
		var last_c := String(ac.get("last_visual_cue", ""))
		_lbl_acoustic_cue.text = last_c if last_c != "" else ScreenWords.w("dungeon.reliquary_bridge.the_marks_show_the_order")
	_update_status_pill(_pill_acoustic_badge, ScreenWords.w("dungeon.reliquary_bridge.n_4_4_harmonic") if ac_solved else (ScreenWords.w("dungeon.reliquary_bridge.n_4_lit", {"prog": prog})), ac_solved)

	# Master Reliquary Vault Chronicle Treasure Ledger
	if unlocked:
		var chron: Dictionary = v.get("chronicle_record", {})
		var relics: Array = chron.get("relics", [])
		var total_p := int(chron.get("total_treasure_pence", 0))
		_restyle_panel(_vault_ledger_box, Color(0.075, 0.155, 0.120, 0.97), Color("#54e89c"))
		_lbl_vault_ledger_title.text = ScreenWords.w("dungeon.reliquary_bridge.the_reliquary_is_open_worth", {"count": VoiceWords.count(relics.size(), "relic"), "money": VoiceWords.money(total_p)})
		_lbl_vault_ledger_title.add_theme_color_override(&"font_color", Color("#9efcd0"))
		_lbl_vault_ledger_body.text = String(chron.get("chronicle_summary", ScreenWords.w("dungeon.reliquary_bridge.all_five_ancient_seals_yielded")))
		if is_instance_valid(_relic_cards_grid):
			_relic_cards_grid.visible = true
			if _relic_cards_grid.get_child_count() != relics.size():
				for ch: Node in _relic_cards_grid.get_children():
					_relic_cards_grid.remove_child(ch)
					ch.free()
				for r_v: Variant in relics:
					if not (r_v is Dictionary):
						continue
					var rd: Dictionary = r_v
					var rcard := _make_card_panel(Color(0.055, 0.095, 0.088, 0.95), Color("#b49042"), 10, 6, 2, 1)
					rcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					var rhb := HBoxContainer.new()
					rhb.add_theme_constant_override(&"separation", 8)
					rhb.rotation = 0.0
					rcard.add_child(rhb)
					var rname := _make_label(String(rd.get("label", "")), 14, Color("#f4ecd6"), _font_body_bold)
					rname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					rhb.add_child(rname)
					var rtag := _make_status_pill(
						"%s · %s" % [String(rd.get("rarity", "relic")).capitalize(), VoiceWords.money(int(rd.get("value_pence", 0)))],
						Color("#242014"), Color("#ffe086"), Color("#a88434")
					)
					rtag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
					rhb.add_child(rtag)
					_relic_cards_grid.add_child(rcard)
	else:
		_restyle_panel(_vault_ledger_box, Color(0.095, 0.125, 0.115, 0.95), Color("#b58c3c"))
		_lbl_vault_ledger_title.text = ScreenWords.w("dungeon.reliquary_bridge.the_reliquary_seal_of_locks_set", {"engaged": engaged, "req": req})
		_lbl_vault_ledger_title.add_theme_color_override(&"font_color", Color("#f2d688"))
		_lbl_vault_ledger_body.text = ScreenWords.w("dungeon.reliquary_bridge.work_the_five_mechanisms_above")
		if is_instance_valid(_relic_cards_grid):
			_relic_cards_grid.visible = false

	# Audio & CaptionStrip Footer
	var au := get_audio_telemetry()
	var caps := puzzle_engine.get_caption_log(active_slot_id)
	_lbl_audio_footer.text = ScreenWords.w("screen.reliquary.footer")
	if is_instance_valid(_lbl_caption_line):
		if not caps.is_empty():
			var c: Dictionary = caps[caps.size() - 1]
			_lbl_caption_line.text = "[%s] %s: %s" % [
				String(c.get("cue_id", "")), String(c.get("speaker", ScreenWords.w("dungeon.reliquary_bridge.vault"))), String(c.get("caption_text", ""))
			]
		else:
			_lbl_caption_line.text = ScreenWords.w("dungeon.reliquary_bridge.awaiting_chamber_mechanism")
	if ModalCard.active():
		_present_card(v, mechs)


var _card_mech := ""      # the mechanism whose choices the card shows; "" = the five seals


## The altar as the vault's interaction card (iron): first the five seals, then one mechanism at a time with only its
## own levers, instead of all twenty-five on one board.
func _present_card(v: Dictionary, mechs: Dictionary) -> void:
	var spec := {"title": ScreenWords.w("dungeon.reliquary_bridge.the_reliquary_altar"), "subtitle": ScreenWords.w("dungeon.hazards_warden.the_sunken_vault"), "realm_material": "forge_iron", "facts": [], "choices": []}  # theme-lint: ok (UI realm material id, ui_art.gd)
	var solved := func(id: String) -> bool: return bool((mechs.get(id, {}) as Dictionary).get("solved", false))
	var m: Dictionary = mechs.get(_card_mech, {}) as Dictionary
	match _card_mech:
		"rune_dial_obelisk":
			var cur: Array = m.get("rings", [0, 0, 0])
			var tgt: Array = m.get("target_rings", [0, 0, 0])
			spec["title"] = ScreenWords.w("dungeon.reliquary_bridge.the_rune_dial")
			spec["body"] = ScreenWords.w("dungeon.reliquary_bridge.three_stone_rings_one_inside")
			spec["facts"] = [{"k": ScreenWords.w("dungeon.reliquary_bridge.the_rings"), "v": ", ".join(cur.map(func(r: Variant) -> String: return _fmt_rune(int(r)).to_lower()))},
				{"k": ScreenWords.w("dungeon.reliquary_bridge.the_frieze"), "v": ", ".join(tgt.map(func(r: Variant) -> String: return _fmt_rune(int(r)).to_lower()))}]
			spec["choices"] = [["ring:0", ScreenWords.w("dungeon.reliquary_bridge.turn_the_outer_ring"), ""], ["ring:1", ScreenWords.w("dungeon.reliquary_bridge.turn_the_middle_ring"), ""], ["ring:2", ScreenWords.w("dungeon.reliquary_bridge.turn_the_inner_ring"), ""], ["frieze", ScreenWords.w("dungeon.reliquary_bridge.study_the_frieze"), ScreenWords.w("dungeon.reliquary_bridge.it_shows_how_the_rings_should")], ["align", ScreenWords.w("dungeon.reliquary_bridge.set_the_seal"), ScreenWords.w("dungeon.reliquary_bridge.when_all_three_agree")]]
		"counterweight_portcullis":
			var pl: Dictionary = m.get("plates", {})
			spec["title"] = ScreenWords.w("dungeon.reliquary_bridge.the_portcullis")
			spec["body"] = ScreenWords.w("dungeon.reliquary_bridge.two_plates_and_a_chain_it_wants")
			spec["facts"] = [{"k": ScreenWords.w("dungeon.reliquary_bridge.on_the_plates"), "v": ScreenWords.w("dungeon.reliquary_bridge.and", {"load_milli_kg": DungeonPuzzleEngine.format_milli_kg(int((pl.get("plate_a", {}) as Dictionary).get("load_milli_kg", 0))), "load_milli_kg2": DungeonPuzzleEngine.format_milli_kg(int((pl.get("plate_b", {}) as Dictionary).get("load_milli_kg", 0)))})},
				{"k": ScreenWords.w("dungeon.reliquary_bridge.the_gate"), "v": "jammed" if bool(m.get("jammed", false)) else ScreenWords.w("dungeon.reliquary_bridge.raised", {"lift_pct_milli": int((int(m.get("lift_pct_milli", 0)) / 10))})}]
			spec["choices"] = [["crate", ScreenWords.w("dungeon.reliquary_bridge.set_a_stone_crate_on_the_first"), "30 kg"], ["ingot", ScreenWords.w("dungeon.reliquary_bridge.set_a_bronze_ingot_on_the"), "15 kg"], ["stand_a", ScreenWords.w("dungeon.reliquary_bridge.stand_on_the_first_plate"), ""], ["stand_b", ScreenWords.w("dungeon.reliquary_bridge.stand_on_the_second_plate"), ""], ["clear", ScreenWords.w("dungeon.reliquary_bridge.clear_the_plates"), ""]]
		"floodgate_sluice_cistern":
			var h: Dictionary = m.get("heights_mm", {})
			spec["title"] = ScreenWords.w("dungeon.reliquary_bridge.the_sluice")
			spec["body"] = ScreenWords.w("dungeon.reliquary_bridge.three_cisterns_two_valves_and_a")
			spec["facts"] = [{"k": ScreenWords.w("dungeon.reliquary_bridge.the_water"), "v": ScreenWords.w("dungeon.reliquary_bridge.cm_above_cm_in_the_canal_cm_at", {"cistern_upper": int(int(h.get("cistern_upper", 0)) / 10), "cistern_canal": int(int(h.get("cistern_canal", 0)) / 10), "cistern_grate": int(int(h.get("cistern_grate", 0)) / 10)})},
				{"k": ScreenWords.w("dungeon.reliquary_bridge.the_grate"), "v": "drowned" if bool(m.get("fire_quenched", false)) else "burning"}, {"k": ScreenWords.w("dungeon.reliquary_bridge.the_raft"), "v": ScreenWords.w("dungeon.reliquary_bridge.level_with_the_ledge") if bool(m.get("upper_ledge_reachable", false)) else ScreenWords.w("dungeon.reliquary_bridge.too_low_to_be_of_use")}]
			spec["choices"] = [["valve_a", ScreenWords.w("dungeon.reliquary_bridge.open_the_upper_valve"), ScreenWords.w("dungeon.reliquary_bridge.water_runs_down_to_the_canal")], ["valve_b", ScreenWords.w("dungeon.reliquary_bridge.open_the_lower_valve"), ScreenWords.w("dungeon.reliquary_bridge.water_runs_on_to_the_grate")], ["raft", ScreenWords.w("dungeon.reliquary_bridge.step_onto_the_raft"), ""], ["balance", ScreenWords.w("dungeon.reliquary_bridge.balance_the_sluice"), ""]]
		"brazier_mirror_relay":
			var deg: Array = (m.get("mirrors", []) as Array).map(func(x: Variant) -> String: return "%d°" % int((x as Dictionary).get("angle_deg", 0)))
			spec["title"] = ScreenWords.w("dungeon.reliquary_bridge.the_mirrors")
			spec["body"] = ScreenWords.w("dungeon.reliquary_bridge.bronze_mirrors_on_stone_posts")
			spec["facts"] = [{"k": ScreenWords.w("dungeon.reliquary_bridge.the_brazier"), "v": "lit" if bool(m.get("brazier_lit", false)) else "cold"}, {"k": ScreenWords.w("dungeon.reliquary_bridge.the_mirrors_2"), "v": ", ".join(deg)}, {"k": ScreenWords.w("dungeon.reliquary_bridge.the_wax"), "v": "melted" if bool(m.get("wax_seal_melted", false)) else "whole"}]
			spec["choices"] = [["light", ScreenWords.w("dungeon.reliquary_bridge.light_the_brazier"), ""], ["mirror_1", ScreenWords.w("dungeon.reliquary_bridge.turn_the_first_mirror"), ""], ["mirror_2", ScreenWords.w("dungeon.reliquary_bridge.turn_the_second_mirror"), ""], ["mirror_3", ScreenWords.w("dungeon.reliquary_bridge.turn_the_third_mirror"), ""], ["melt", ScreenWords.w("dungeon.reliquary_bridge.hold_the_light_on_the_wax"), ""]]
		"acoustic_bell_flagstones":
			spec["title"] = ScreenWords.w("dungeon.reliquary_bridge.the_bell_stones")
			spec["body"] = ScreenWords.w("dungeon.reliquary_bridge.each_stone_sounds_a_note_and")
			var order := PackedStringArray()
			for st: Variant in m.get("target_sequence", []):
				order.append(String((DungeonPuzzleEngine.FLAGSTONE_SPECS.get(String(st), {}) as Dictionary).get("glyph", "?")))
			spec["facts"] = [{"k": ScreenWords.w("dungeon.reliquary_bridge.the_order"), "v": "   ".join(order)}, {"k": ScreenWords.w("dungeon.reliquary_bridge.you_have_rung"), "v": ScreenWords.w("dungeon.reliquary_bridge.in_their_turn", {"progress_index": int(m.get("progress_index", 0))})}]
			spec["choices"] = [["bells", ScreenWords.w("dungeon.reliquary_bridge.study_the_frieze"), ""]]
			for st_id: String in DungeonPuzzleEngine.FLAGSTONE_SPECS.keys():
				var fs: Dictionary = DungeonPuzzleEngine.FLAGSTONE_SPECS[st_id]
				(spec["choices"] as Array).append(["stone:" + st_id, "%s  %s" % [String(fs.get("glyph", "")), st_id.replace("_", " ").capitalize()], ""])
		_:
			var open_now := bool(v.get("vault_unlocked", false))
			var got: Array = (v.get("chronicle_record", {}) as Dictionary).get("relics", [])
			spec["body"] = (ScreenWords.w("dungeon.reliquary_bridge.the_coffer_stands_open_what_the") if not got.is_empty() \
				else ScreenWords.w("dungeon.reliquary_bridge.the_coffer_stands_open_and")) if open_now \
				else ScreenWords.w("dungeon.reliquary_bridge.an_iron_bound_coffer_behind")
			spec["facts"] = [{"k": ScreenWords.w("dungeon.reliquary_bridge.the_seals"), "v": ScreenWords.w("dungeon.reliquary_bridge.all_five_broken") if open_now else ScreenWords.w("dungeon.reliquary_bridge.of_5_broken", {"locks_engaged_count": int(v.get("locks_engaged_count", 0))})}]
			for r_v: Variant in got:
				(spec["facts"] as Array).append({"k": ScreenWords.w("dungeon.reliquary_bridge.in_your_pack"), "v": ScreenWords.w("dungeon.reliquary_bridge.worth_copper", {"name": String(GearCatalog.thing_row(String((r_v as Dictionary)["item_id"])).get("name", (r_v as Dictionary)["label"])), "value_pence": int((r_v as Dictionary)["value_pence"])})})
			for row: Array in [["rune_dial_obelisk", ScreenWords.w("dungeon.reliquary_bridge.the_rune_dial_2")], ["counterweight_portcullis", ScreenWords.w("dungeon.reliquary_bridge.the_portcullis_2")], ["floodgate_sluice_cistern", ScreenWords.w("dungeon.reliquary_bridge.the_sluice_2")], ["brazier_mirror_relay", ScreenWords.w("dungeon.reliquary_bridge.the_mirrors_2")], ["acoustic_bell_flagstones", ScreenWords.w("dungeon.reliquary_bridge.the_bell_stones_2")]]:
				(spec["choices"] as Array).append(["go:" + String(row[0]), row[1], ScreenWords.w("dungeon.reliquary_bridge.its_seal_is_broken") if solved.call(row[0]) else ScreenWords.w("dungeon.reliquary_bridge.its_seal_holds")])
	if _card_mech != "":
		(spec["choices"] as Array).append(["go:", ScreenWords.w("dungeon.reliquary_bridge.back_to_the_altar"), ""])
	spec["choices"] = (spec["choices"] as Array).map(func(c: Array) -> Dictionary: return {"id": c[0], "text": c[1], "hint": c[2]})
	var caps := puzzle_engine.get_caption_log(active_slot_id)
	if not caps.is_empty():
		spec["notice"] = {"title": "", "text": String((caps[caps.size() - 1] as Dictionary).get("caption_text", ""))}
	ModalCard.present(_panel_root, _main_panel, spec, _on_card_choice, func() -> void:
		_card_mech = ""
		close_puzzle_panel())


func _on_card_choice(id: String) -> void:
	var sid := active_slot_id
	if id.begins_with("go:"):
		_card_mech = id.substr(3)
		_refresh_overlay_ui()
		return
	if id.begins_with("ring:"):
		action_turn_rune_ring(sid, int(id.substr(5)), 1)
	elif id.begins_with("stone:"):
		action_step_flagstone(sid, id.substr(6))
	elif id.begins_with("mirror_"):
		action_rotate_mirror(sid, id, 1)
	else:
		match id:
			"frieze": action_inspect_rune_obelisk(sid)
			"align": action_align_rune_obelisk(sid)
			"crate": action_place_counterweight_crate(sid, "plate_a", "ashlar_crate")
			"ingot": action_place_counterweight_crate(sid, "plate_b", "bronze_ballast")
			"stand_a": action_step_portcullis_plate(sid, "plate_a")
			"stand_b": action_step_portcullis_plate(sid, "plate_b")
			"clear": action_clear_portcullis_plates(sid)
			"valve_a": action_turn_sluice_valve(sid, "valve_upper_to_canal", 600)
			"valve_b": action_turn_sluice_valve(sid, "valve_canal_to_grate", 600)
			"raft": action_board_timber_raft(sid)
			"balance": action_balance_sluice_sequence(sid)
			"light": action_ignite_brazier(sid)
			"melt": action_align_mirror_relay(sid)
			"bells": action_inspect_acoustic_frieze(sid)
	_refresh_overlay_ui()


# ==============================================================================
# Deterministic Mesh, Material & Upright Dark-Stone UI Helpers
# ==============================================================================

static func _fmt_rune(idx: int) -> String:
	var sym := DungeonPuzzleEngine.RUNE_SYMBOLS[posmod(idx, DungeonPuzzleEngine.RUNE_SYMBOLS.size())]
	var sp: Dictionary = DungeonPuzzleEngine.RUNE_SPECS[sym]
	return "%s %s" % [String(sp["glyph"]), sym]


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
	m.roughness = 0.25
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


static func _add_beam_segment(parent: Node3D, p0: Vector3, p1: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var diff := p1 - p0
	var length := maxf(0.02, diff.length())
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid := (p0 + p1) * 0.5
	var up_dir := diff.normalized()
	var ref_v := Vector3.FORWARD if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_ax := ref_v.cross(up_dir).normalized()
	var z_ax := up_dir.cross(x_ax).normalized()
	mi.transform = Transform3D(Basis(x_ax, up_dir, z_ax), mid)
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
	var pc := _make_card_panel(bg, border, 7, 2, 2, 1)
	var l := _make_label(text, 10, fg, _font_label)
	l.name = "PillLabel"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


static func _update_status_pill(pill: PanelContainer, text: String, solved: bool, warning: bool = false) -> void:
	if not is_instance_valid(pill):
		return
	var bg := Color("#163624") if solved else (Color("#3b1c16") if warning else Color("#242420"))
	var border := Color("#54e89c") if solved else (Color("#cc643c") if warning else Color("#8a7440"))
	var fg := Color("#aefcd0") if solved else (Color("#ffbe94") if warning else Color("#ebd8a4"))
	_restyle_panel(pill, bg, border)
	var l := pill.get_node_or_null("PillLabel") as Label
	if l != null:
		l.text = text
		l.add_theme_color_override(&"font_color", fg)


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
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color("#1e4638") if primary else Color("#182527")
	nsb.border_color = Color("#74ddb2") if primary else Color("#6e827d")
	nsb.set_border_width_all(1)
	nsb.set_corner_radius_all(2)
	nsb.content_margin_left = 7
	nsb.content_margin_right = 7
	nsb.content_margin_top = 4
	nsb.content_margin_bottom = 4
	var hsb := nsb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color("#275c49") if primary else Color("#233638")
	hsb.border_color = Color("#a4f8d2") if primary else Color("#b8d2c6")
	b.add_theme_stylebox_override(&"normal", nsb)
	b.add_theme_stylebox_override(&"hover", hsb)
	b.add_theme_stylebox_override(&"pressed", hsb)
	b.add_theme_color_override(&"font_color", Color("#f4f0e4"))
	b.add_theme_color_override(&"font_hover_color", Color("#ffffff"))
	return b
