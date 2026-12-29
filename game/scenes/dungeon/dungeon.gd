extends Node3D
## Dungeon scene (Sunken Flagon & parameterized layouts): torchlight and braziers in dusty
## air, glowing fungus in the damp corners, daylight shafts through roof cracks, verified
## backface_collision = true physics, and canonical FallNet + safe-spawn safety guards.
##
## All geometry, floor-Y (FY), gallery-Y (GALLERY_Y), sun/chapel light angles & intensities,
## and atmosphere knobs are lifted into `DungeonSceneConfig` (docs/BACKLOG.md lines 9, 12, 16).
## All player inputs route strictly through `InputBinder` / `InputMap` (`data/input/actions.json`)
## with ZERO raw key/mouse tokens, ZERO player singletons, ZERO raw RNG, and ZERO var_to_bytes.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DungeonFallNetT := preload("res://actors/player/fall_net.gd")
const S := 1.0 / 16.0
const CHUNK := 64
const OFF := Vector3(-DungeonBuilder.NX / 2.0, 0.0, -DungeonBuilder.NZ / 2.0)
const EYE := 24.0 * S          # default eye height of a 26-voxel figure (lifted into DungeonSceneConfig)
const EYE_CROUCH := 12.0 * S
const JUMP := 3.6              # default jump m/s (lifted into DungeonSceneConfig)
const CACHE := "user://dungeon_cache_v2.bin"
const _Shipped := preload("res://core/shipped_cache.gd")
## WS9: voxel meshes draw in tiles of this many voxels (16 m) while collision keeps the config's chunk_size (4 m).
## 4 m tiles made ~110 mesh instances, each drawn once per pass and once per shadow split or omni face it falls in.
const VISUAL_CHUNK := 512
var visual_chunk_voxels: int = VISUAL_CHUNK   # <= the config's chunk_size: the old one-mesh-per-chunk path
## WS9b: side (voxels) of the squares the solid voxels' shadow casters are merged over (world/shadow_proxy.gd).
var shadow_area_voxels: int = VISUAL_CHUNK
var _flame_field: MultiMeshInstance3D = null  # WS9b: rendering/voxel_flame_field.gd
var light_caster_sets: Node3D = null         # WS9b: world/light_caster_sets.gd (the tiled path makes it)
const ShadowProxyT := preload("res://world/shadow_proxy.gd")
const LightCasterSetsT := preload("res://world/light_caster_sets.gd")
const VoxelFlameFieldT := preload("res://rendering/voxel_flame_field.gd")
const PlayerHudT := preload("res://ui/hud/scene_player_hud.gd")
const ScenePauseMenuT := preload("res://ui/hud/scene_pause_menu.gd")
const _DevGate := preload("res://core/dev_gate.gd")
const DEV_SHORTCUT_ARG := "--dev-shortcuts"
const HERO_VOICE_PATH := "res://people/creator/hero_voice.gd"
const PLACE_TITLE := "dungeon.hazards_warden.the_sunken_vault"
const PLACE_LINE := "dungeon.dungeon.beneath_the_drowned_stair"
const PAUSE_LINE := "dungeon.dungeon.your_journey_is_kept_from_the"
const LEAVE_WORDS := "dungeon.dungeon.nothing_is_saved_down_here"

## Lane scenes: the launcher returns to the title on this (it connects any world's `return_to_menu_requested`).
signal return_to_menu_requested

const _DUNGEON_CANONICAL_ACTIONS: Array[StringName] = [
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"crouch",
	&"sprint",
	&"jump",
	&"interact",
	&"block",
	&"shove",
	&"swap_weapon",
	&"pause",
	&"menu_back",
	&"debug_freecam_toggle",
	&"debug_time_step_back",
	&"debug_time_step_forward",
	&"stance_guard",
	&"stance_flow",
	&"stance_press",
	&"spell_slot_1",
	&"spell_slot_2",
	&"spell_slot_3",
]

const _DUNGEON_QUICK_VIEW_ACTIONS: Array = [
	[&"stance_guard", &"hall"],
	[&"stance_flow", &"entrance"],
	[&"stance_press", &"shaft"],
	[&"spell_slot_1", &"gallery"],
	[&"spell_slot_2", &"chapel"],
	[&"spell_slot_3", &"stairs"],
]

var scene_config: DungeonSceneConfig = null
var use_disk_cache := true
var builder := DungeonBuilder.new()
var lights := LightPool.new()
var environment: Environment
var sun: SpotLight3D
var chapel_sun: SpotLight3D
var dungeon_fall_net: RefCounted = null
var dungeon_collision_shape_count := 0
var dungeon_backface_shape_count := 0
var local_slot: int = 0
var reliquary_bridge: DungeonReliquaryBridge = null
var vault_fight: VaultFight = null              # lane scenes: the skeletons (mount_vault_fight)
var hazards_warden: DungeonHazardsWarden = null
var alcove_sanctuary: DungeonAlchemyAlcove = null
var mount_vault_hud := true                    # WS8: the shared WorldHudOrchestrator (DungeonWorldHud)
var vault_hud: WorldHudOrchestrator = null
var vault_hud_ctx: Dictionary = {}
var _vault_hud_paused_walk := false

var _mat_voxel: ShaderMaterial
var _mat_glow: ShaderMaterial
var _cam: Camera3D
var _views := {}
var _look := false
var _yaw := 0.0
var _pitch := 0.0
var _walker: CharacterBody3D
var _walking := false
var _doors: Array[DungeonDoor] = []
var _audio: DungeonAudio
var _stride := 0.0
var _was_floor := true
var _fall := 0.0
var _silt: Array = []
var _capsule: CapsuleShape3D
var _capsule_node: CollisionShape3D
var _crouched := false
var _eye := EYE
var _cam_y := 0.0
var _dungeon_solid_tab := PackedByteArray()
var _dungeon_edge_walls: StaticBody3D = null
var _dungeon_tracked_bodies: Dictionary = {}
var _dungeon_view_order: Array[StringName] = []
var _dungeon_view_idx := 0
var _reliquary_paused_walk := false
var _hazards_paused_walk := false
var _alcove_paused_walk := false
var _teardown_done := false
## Lane scenes: a player came here on a journey (a real window, not a test or capture script). The vault then starts
## on foot at the entrance with the player's HUD, the gilt pause arch and F1 help; the free-fly camera, the F12 walk
## toggle and the quick-view keys are developer tools (`--dev-shortcuts`).
var vault_player_mode := false
var vault_player_hud: PlayerHudT = null
## The launcher's travel config; with `vault_road` (VaultJourney.pack_for) his own purse and pack came down with him.
var session_config := {}
var vault_journey: VaultJourney = null
var vault_pause: ValleyPauseMenu = null
var vault_prefs: ClientPrefsStore = null
var vault_binder: InputBinder = null
## A player's session: the player's own created hero (CreatorJourney), with the creator's weapons and voice, under
## a PlayerController. The developer walker stays as an invisible proxy at the hero's feet (prompts, hazards).
## 1: a player's session whatever the command line says, 0: never, -1: from the command line (_player_session).
var player_session_override := -1
var vault_hero: RigActor = null
var vault_hero_pc: PlayerController = null
var vault_gear: PlayerGear = null
var vault_loadout: WeaponLoadoutController = null
var _vault_modal_blocked := false
var _vault_host: Object = null
var _vault_dev_shortcuts := false
var _vault_prompt_accum := 0.0


func apply_scene_config(cfg: DungeonSceneConfig) -> void:
	scene_config = cfg


func _ensure_scene_config() -> DungeonSceneConfig:
	if scene_config == null:
		scene_config = DungeonSceneConfig.reference_default()
	return scene_config


func _ready() -> void:
	_ensure_scene_config()
	_ensure_dungeon_actions()
	var t0 := Time.get_ticks_msec()
	_generate()
	var t1 := Time.get_ticks_msec()
	builder.volume.bake_sky()
	var t2 := Time.get_ticks_msec()
	_make_materials()
	_build_meshes()
	_build_dungeon_edge_walls()
	_setup_dungeon_fall_net()
	print("Dungeon: generated in %d ms, sky baked in %d ms, meshed in %d ms (col=%d backface=%d)" % [
		t1 - t0, t2 - t1, Time.get_ticks_msec() - t2, dungeon_collision_shape_count, dungeon_backface_shape_count])
	_build_environment()
	_build_audio()
	_build_lights()
	_build_dust()
	vault_player_mode = _player_session()
	if not vault_player_mode:
		_build_figures()   # scenes lane: the frozen villagers placed for scale are a developer's yardstick
	_build_trader()
	_build_doors()
	_build_steam()
	_build_camera()
	_build_walker()
	_build_life()
	_build_patrons()
	_build_sound_sources()
	_build_reliquary_bridge()
	_hazards_build_warden()
	_alcove_build_sanctuary()
	if mount_vault_hud:
		_mount_vault_hud()
	_vault_dev_shortcuts = _DevGate.dev_tools_enabled() and (OS.get_cmdline_user_args().has(DEV_SHORTCUT_ARG) or OS.get_cmdline_args().has(DEV_SHORTCUT_ARG))
	if vault_player_mode:
		_mount_player_hud()
		if session_config.get("vault_road") is Dictionary:
			vault_journey = VaultJourney.mount(self, session_config["vault_road"], vault_hud_ctx.get("ledger") as ItemLedger, local_slot)


## A player's session: a real window, the game's own main loop (no `--script` test or capture), no view argument;
## or `--player-session` after `--`.
## The name the vault's puzzles and traps write on the strip: in a player's session the created hero's own name
## ("Delver Slot 0" read as a developer's label there); elsewhere (tests, tools) the old label, as their checks expect.
func _delver_name() -> String:
	if _player_session():
		var cr: Variant = HeroLook.creator_for_slot(local_slot).get("name", "")
		if cr is String and String(cr).strip_edges() != "":
			return String(cr).strip_edges()
	return ScreenWords.w("dungeon.dungeon.delver_slot", {"local_slot": local_slot})


func _player_session() -> bool:
	if player_session_override >= 0:
		return player_session_override == 1   # set before the vault enters the tree (tests)
	if OS.get_cmdline_user_args().has("--player-session"):
		return true            # capture tools and tests that drive the player's path through the launcher
	if DisplayServer.get_name() == "headless":
		return false
	var cmd := OS.get_cmdline_args()
	if "--script" in cmd or "-s" in cmd:
		return false
	for a in OS.get_cmdline_user_args():
		if _views.has(StringName(a)):
			return false
	return true


func has_player_hud() -> bool:
	return vault_player_hud != null and is_instance_valid(vault_player_hud)


## Lane scenes: the player's HUD, the pause arch and the slot's prefs and keys; the journey starts on foot at the
## entrance tunnel.
func _mount_player_hud() -> void:
	vault_prefs = ClientPrefsStore.new(true)
	vault_binder = InputBinder.new(true)
	vault_prefs.load_slot(local_slot)
	vault_binder.load_slot(local_slot)
	vault_binder.sync_from_client_prefs(local_slot, vault_prefs)
	vault_binder.apply_slot_to_input_map(local_slot)
	PlayerController._ensure_actions()
	vault_player_hud = PlayerHudT.new()
	vault_player_hud.setup(&"vault", self, local_slot, {"vitals": true, "place": ScreenWords.w(PLACE_TITLE), "place_sub": ScreenWords.w(PLACE_LINE)})
	add_child(vault_player_hud)
	for m: Object in [reliquary_bridge, hazards_warden, alcove_sanctuary]:
		if m != null and is_instance_valid(m) and "host_prompt" in m:
			m.set(&"host_prompt", true)
	var host := ScenePauseMenuT.Host.new()
	host.hud_orchestrator = vault_hud
	host.input_binder = vault_binder
	host.prefs_store = vault_prefs
	host.local_slot = local_slot
	host.on_block = func(on: bool) -> void:
		if vault_player_hud != null and is_instance_valid(vault_player_hud):
			vault_player_hud.set_blocked(on)
		if vault_hero_pc != null and is_instance_valid(vault_hero_pc):
			vault_hero_pc.input_enabled = not on
	host.on_resume = func(recapture: bool) -> void:
		if recapture and _walking and DisplayServer.get_name() != "headless":
			MouseCaptureOwner.gameplay(self, true)
	host.on_return = func() -> void: return_to_menu_requested.emit()
	host.on_back_taken = _panel_takes_back
	host.leave_words = ScreenWords.w(LEAVE_WORDS)
	vault_pause = ScenePauseMenuT.new().setup(host, ScreenWords.w(PLACE_TITLE), ScreenWords.w(PAUSE_LINE), true)
	add_child(vault_pause)
	_vault_host = host
	set_view(&"entrance")
	_mount_hero.call_deferred()


## The altar, the traps, the Warden and the alcove shut on the back key before the pause menu opens.
func _panel_takes_back() -> bool:
	return is_reliquary_open() or is_hazards_panel_open() or is_alchemy_alcove_open()


## The player's hero at the entrance: their created body (CreatorJourney.slot_desc_or, the slot the launcher
## registered), the creator's loadout in hand, their voice; driven by a PlayerController with its own 1st/3rd
## person cameras. The walker no longer collides; it follows the hero so the vault's prompts and traps still
## measure from where the player stands.
func _mount_hero() -> void:
	if vault_hero != null:
		return
	if not _walking:
		_toggle_walk()
	var at := _walker.global_position
	var yaw := wrapf(_yaw + PI, -PI, PI)        # the camera looks down -Z; a RigActor faces +Z
	vault_hero = RigWorld.spawn_actor(self, at + Vector3(0, 0.05, 0), yaw, _mat_voxel, _mat_glow,
		CreatorJourney.slot_desc_or(local_slot, RigParts.villager(RigWorld.look(local_slot))), &"blade", 1000 + local_slot)
	vault_hero.name = "VaultHero_%d" % local_slot
	vault_hero.slot = local_slot
	vault_hero.face_yaw = yaw
	vault_hero.step_over = true
	if _capsule_node != null:
		_capsule_node.disabled = true
	register_fall_net_body(vault_hero, vault_hero.global_position)
	notify_body_teleported(vault_hero, vault_hero.global_position)
	if ResourceLoader.exists(HERO_VOICE_PATH):     # P5's HeroVoice (when the creator lane has merged)
		(load(HERO_VOICE_PATH) as Script).call(&"mount", vault_hero, local_slot)
	vault_hero_pc = PlayerController.new()
	vault_hero_pc.cameras = DisplayServer.get_name() != "headless"
	vault_hero_pc.host_owns_weapon_swap = true
	add_child(vault_hero_pc)
	vault_hero_pc.attach(vault_hero, null, local_slot, {"prefs_store": vault_prefs, "input_binder": vault_binder})
	if vault_hero_pc.cam != null:
		vault_hero_pc.cam.make_current()
	vault_gear = SceneGear.for_slot(local_slot)
	vault_loadout = SceneGear.loadout(vault_gear)
	_vault_equip_active()
	if _vault_host != null:
		_vault_host.set(&"player_ctrl", vault_hero_pc)
	if vault_pause != null:
		move_child(vault_pause, -1)
	# The bones in the hall are part of the place (dungeons lane): his swing has reached them since DungeonFight.
	if vault_player_mode:
		_mount_fight_once_lit()


## The active loadout slot into the hero's hands (and the first-person view model), as the valley does.
func _vault_equip_active() -> void:
	if vault_loadout == null or vault_hero == null:
		return
	SceneGear.arm(vault_hero, vault_hero_pc, vault_loadout)


func action_cycle_vault_weapon(delta: int = 1) -> Dictionary:
	if vault_hero == null or vault_hero.fsm.is_busy() or vault_gear == null or vault_loadout == null:
		return {}
	if vault_gear.cycle(delta) != 0:
		vault_gear.sync_loadout(vault_loadout)
		_vault_equip_active()
	return vault_loadout.get_active_loadout()


## The walker proxy and the dungeon's own camera ride the hero: prompts, doors and step traps measure from the
## hero's eyes, looking where the player looks.
func _vault_follow_hero() -> void:
	if vault_hero == null or not is_instance_valid(vault_hero):
		return
	_walker.global_position = vault_hero.global_position
	_walker.velocity = Vector3.ZERO
	var look_b := vault_hero_pc.cam.global_basis if (vault_hero_pc != null and vault_hero_pc.cam != null) else vault_hero.global_basis.rotated(Vector3.UP, PI)
	_cam.global_transform = Transform3D(look_b, vault_hero.global_position + Vector3(0, _eye, 0))


## Lane scenes: what the interact key would do here, in the player's words, for the player's HUD.
func _vault_prompt_words() -> String:
	var w0 := _warden_words()
	if w0 != "":
		return w0
	if foe_on_him() and _vault_use_kind() == &"":      # (the words of the last thing in reach stood on through a whole fight)
		return ""
	var m: Object = {&"alcove": alcove_sanctuary, &"altar": reliquary_bridge, &"hazard": hazards_warden}.get(_vault_use_kind())
	if m != null:
		return String(m.get(&"prompt_words"))
	var d := _door_in_reach()
	if d != null:
		if d.locked and not d.is_open:
			return ScreenWords.w("dungeon.dungeon.the_door_is_locked")
		return ScreenWords.w("dungeon.dungeon.close_the_door") if d.is_open else ScreenWords.w("dungeon.dungeon.open_the_door")
	return ""


func _update_player_hud(delta: float, blocked: bool) -> void:
	if vault_player_hud == null or not is_instance_valid(vault_player_hud):
		return
	vault_player_hud.update_actor(vault_hero, delta)
	if vault_loadout != null:
		vault_player_hud.set_loadout(vault_loadout, false)
	var paused := vault_pause != null and vault_pause.visible
	vault_player_hud.set_blocked(blocked or paused or not _walking)
	_vault_prompt_accum += delta
	if blocked or _vault_prompt_accum < 1.0 / 15.0:
		return
	_vault_prompt_accum = 0.0
	var w := _vault_prompt_words() if _walking else ""
	var settled := SettledLine.of(vault_hero) if _walking else []
	vault_player_hud.set_prompt([settled] if not settled.is_empty() else ([[&"interact", w]] if w != "" else []))


## WS8: the shared HUD and orchestrator, mounted as the hamlet and the inn mount it.
func _mount_vault_hud() -> void:
	var automated := DisplayServer.get_name() == "headless" or "--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args()
	vault_hud_ctx = DungeonWorldHud.mount(self, local_slot, 0x5A170000 + local_slot, automated)
	vault_hud = vault_hud_ctx.get("hud", null) as WorldHudOrchestrator
	if vault_hud != null:
		vault_hud.modal_state_changed.connect(_on_vault_hud_modal_state_changed)


## Any hub screen or console open: the walker stops and lets go of the mouse; it walks on when they close.
func _on_vault_hud_modal_state_changed(sl: int, _state: Dictionary) -> void:
	if sl != local_slot or vault_hud == null:
		return
	if vault_hud.is_any_modal_open():
		if _walking:
			_vault_hud_paused_walk = true
			_walking = false
			if is_instance_valid(_walker):
				_walker.velocity = Vector3.ZERO
		_look = false
	elif _vault_hud_paused_walk:
		_vault_hud_paused_walk = false
		_walking = true


func _exit_tree() -> void:
	if not _teardown_done:
		prepare_for_teardown()


func prepare_for_teardown() -> void:
	if _teardown_done:
		return
	_teardown_done = true
	_reliquary_paused_walk = false
	_vault_hud_paused_walk = false
	if is_instance_valid(vault_hud):
		var mcb := Callable(self, &"_on_vault_hud_modal_state_changed")
		if vault_hud.modal_state_changed.is_connected(mcb):
			vault_hud.modal_state_changed.disconnect(mcb)
		vault_hud.close_screens()
		vault_hud.set_dev_console_open(false)
	vault_hud_ctx.clear()
	_hazards_paused_walk = false
	_alcove_paused_walk = false
	if is_instance_valid(alcove_sanctuary):
		var acb := Callable(self, &"_alcove_on_panel_closed")
		if alcove_sanctuary.panel_closed.is_connected(acb):
			alcove_sanctuary.panel_closed.disconnect(acb)
		alcove_sanctuary.prepare_for_teardown()
		if alcove_sanctuary.get_parent() == self:
			remove_child(alcove_sanctuary)
		alcove_sanctuary.free()
	alcove_sanctuary = null
	if is_instance_valid(hazards_warden):
		var hcb := Callable(self, &"_hazards_on_panel_closed")
		if hazards_warden.panel_closed.is_connected(hcb):
			hazards_warden.panel_closed.disconnect(hcb)
		hazards_warden.prepare_for_teardown()
		if hazards_warden.get_parent() == self:
			remove_child(hazards_warden)
		hazards_warden.free()
	hazards_warden = null
	if is_instance_valid(reliquary_bridge):
		var cb := Callable(self, &"_on_reliquary_panel_closed")
		if reliquary_bridge.panel_closed.is_connected(cb):
			reliquary_bridge.panel_closed.disconnect(cb)
		reliquary_bridge.prepare_for_teardown()
		if reliquary_bridge.get_parent() == self:
			remove_child(reliquary_bridge)
		reliquary_bridge.free()
	reliquary_bridge = null
	if is_instance_valid(_audio):
		_audio.set_process(false)
		for ach: Node in _audio.get_children():
			if ach is AudioStreamPlayer:
				(ach as AudioStreamPlayer).stop()
				(ach as AudioStreamPlayer).stream = null
			elif ach is AudioStreamPlayer3D:
				(ach as AudioStreamPlayer3D).stop()
				(ach as AudioStreamPlayer3D).stream = null
	_dungeon_tracked_bodies.clear()
	dungeon_fall_net = null
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(self, false)


func _ground_altar_voxel_y(xz: Vector2i) -> float:
	var cfg := _ensure_scene_config()
	for y in range(cfg.floor_y + 2, maxi(0, cfg.floor_y - 6) - 1, -1):
		if dungeon_solid_v(Vector3i(xz.x, y, xz.y)):
			return float(y + 1)
	return float(cfg.floor_y)


func _build_reliquary_bridge() -> void:
	var altar_xz := Vector2i(283, 196)
	var floor_top_y := _ground_altar_voxel_y(altar_xz)
	var altar_pos := vpos(Vector3(float(altar_xz.x) + 0.5, floor_top_y, float(altar_xz.y) + 0.5))
	reliquary_bridge = DungeonReliquaryBridge.new()
	reliquary_bridge.name = "DungeonReliquaryBridge"
	add_child(reliquary_bridge)
	reliquary_bridge.setup(altar_pos, DungeonReliquaryBridge.DEFAULT_SEED, ScreenWords.w(DungeonReliquaryBridge.DEFAULT_VAULT_NAME), null, _audio)
	reliquary_bridge.register_slot(local_slot, 5001 + local_slot, {
		"actor_name": _delver_name(),
		"weight_milli_kg": DungeonPuzzleEngine.DEFAULT_ACTOR_WEIGHT_MILLI_KG,
	})
	reliquary_bridge.panel_closed.connect(_on_reliquary_panel_closed)


## The bones keep clear of every fire, so they are laid once the lamps have come up (a few frames): laid before, they
## would lie by a different rule than the same vault's do later.
func _mount_fight_once_lit() -> void:
	for _i in 4:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	mount_vault_fight(DisplayServer.get_name() != "headless")


## Lane scenes: the vault's skeletons (VaultFight), mounted with the hero in a player's session; the frame
## tools and tests call this themselves. Returns VaultFight.setup's summary.
func mount_vault_fight(build_visuals: bool = true) -> Dictionary:
	if vault_fight != null and is_instance_valid(vault_fight):
		return vault_fight.summary
	vault_fight = VaultFight.new()
	add_child(vault_fight)
	return vault_fight.setup(self, DungeonReliquaryBridge.DEFAULT_SEED, build_visuals)


## The altar, the traps, the Warden, the alcove: they shut on the back key before the menu opens.
func is_reliquary_open() -> bool:
	return is_instance_valid(reliquary_bridge) and reliquary_bridge.is_panel_opened()


func get_reliquary_altar_position() -> Vector3:
	if is_instance_valid(reliquary_bridge):
		return reliquary_bridge.altar_world_position
	return Vector3.ZERO


func action_open_reliquary(slot_id: int = -1) -> Dictionary:
	if not is_instance_valid(reliquary_bridge):
		return {"ok": false, "error": "reliquary_not_mounted"}
	var sid := slot_id if slot_id >= 0 else local_slot
	if _walking:
		_reliquary_paused_walk = true
		_walking = false
		if is_instance_valid(_walker):
			_walker.velocity = Vector3.ZERO
	else:
		_reliquary_paused_walk = false
	_look = false
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"dungeon_panel", true)
	return reliquary_bridge.open_puzzle_panel(sid)


func action_close_reliquary() -> Dictionary:
	if not is_instance_valid(reliquary_bridge):
		return {"ok": true, "open": false}
	return reliquary_bridge.close_puzzle_panel()


func _on_reliquary_panel_closed(_slot_id: int) -> void:
	if _reliquary_paused_walk:
		_reliquary_paused_walk = false
		_walking = true
		if is_instance_valid(_walker):
			_walker.velocity = Vector3.ZERO
			_cam_y = _walker.global_position.y + _eye
		if DisplayServer.get_name() != "headless":
			MouseCaptureOwner.hold(self, &"dungeon_panel", false)


## What the interact key uses where the player stands: &"alcove", &"altar", &"hazard", &"door", or &"" (nothing). The
## prompts and the key both read it, so the key does what the words say: the nearest of alcove, altar and hazard, the
## altar before a hazard it is level with, and a door only when none of them is in reach.
func _vault_use_kind() -> StringName:
	var pos := _walker.global_position if (_walking and is_instance_valid(_walker)) else (_cam.global_position if is_instance_valid(_cam) else Vector3.ZERO)
	if foe_on_him():                        # in a fight E is the way out and nothing else
		return &"door" if _door_in_reach() != null else &""
	if _alcove_is_closest_interactable(pos):
		return &"alcove"
	var hazard_m := INF
	if is_instance_valid(hazards_warden):
		var hit := hazards_warden.find_nearest_interactable(pos)
		if String(hit.get("kind", "none")) != "none":
			hazard_m = float(hit["dist_m"])
	if is_instance_valid(reliquary_bridge) and reliquary_bridge.is_position_near_altar(pos) and hazard_m >= reliquary_bridge.distance_to_altar(pos):
		return &"altar"
	if hazard_m < INF:
		return &"hazard"
	return &"door" if _door_in_reach() != null else &""


func _use_vault_key() -> void:
	if _warden_words() != "":
		vault_fight.warden.take_seal(local_slot)
		return
	match _vault_use_kind():
		&"alcove": _alcove_try_interact()
		&"altar": action_open_reliquary(local_slot)
		&"hazard": _hazards_try_interact()
		&"door": _use_door()


func _hazards_build_warden() -> void:
	var cfg := _ensure_scene_config()
	var braziers_w := {}
	var braziers_v := {}
	for bid: String in DungeonHazardsWarden.BRAZIER_ORDER:
		var xz: Vector2i = (DungeonHazardsWarden.DEFAULT_BRAZIER_SPECS[bid] as Dictionary)["voxel_xz"] as Vector2i
		var fy_top := _ground_altar_voxel_y(xz)
		braziers_w[bid] = vpos(Vector3(float(xz.x) + 0.5, fy_top, float(xz.y) + 0.5))
		braziers_v[bid] = xz
	var traps_w := {}
	var traps_v := {}
	for tid: String in DungeonHazardsWarden.TRAP_ORDER:
		var xz: Vector2i = (DungeonHazardsWarden.DEFAULT_TRAP_SPECS[tid] as Dictionary)["voxel_xz"] as Vector2i
		var fy_top := _ground_altar_voxel_y(xz)
		traps_w[tid] = vpos(Vector3(float(xz.x) + 0.5, fy_top, float(xz.y) + 0.5))
		traps_v[tid] = xz
	var w_xz := DungeonHazardsWarden.DEFAULT_WARDEN_VOXEL_XZ
	var w_fy_top := _ground_altar_voxel_y(w_xz)
	var w_pos := vpos(Vector3(float(w_xz.x) + 0.5, w_fy_top, float(w_xz.y) + 0.5))

	hazards_warden = DungeonHazardsWarden.new()
	hazards_warden.name = "DungeonHazardsWarden"
	add_child(hazards_warden)
	hazards_warden.setup({
		"braziers": braziers_w,
		"brazier_voxels": braziers_v,
		"traps": traps_w,
		"trap_voxels": traps_v,
		"warden": w_pos,
		"warden_voxel": w_xz,
	}, DungeonHazardsWarden.DEFAULT_SEED, null, _audio, cfg.collision_enabled)
	hazards_warden.register_slot(local_slot, {"actor_name": _delver_name()})
	hazards_warden.panel_closed.connect(_hazards_on_panel_closed)


func is_hazards_panel_open() -> bool:
	return is_instance_valid(hazards_warden) and hazards_warden.is_panel_open


func get_hazards_warden_summary() -> Dictionary:
	if not is_instance_valid(hazards_warden):
		return {}
	return hazards_warden.get_summary()


func action_ignite_brazier(brazier_id: String, slot_id: int = -1) -> Dictionary:
	if not is_instance_valid(hazards_warden):
		return {"ok": false, "error": "hazards_not_mounted"}
	var sid := slot_id if slot_id >= 0 else local_slot
	return hazards_warden.ignite_brazier(brazier_id, sid)


func _hazards_pause_walk_for_panel() -> void:
	if is_reliquary_open():
		action_close_reliquary()
	if _walking:
		_hazards_paused_walk = true
		_walking = false
		if is_instance_valid(_walker):
			_walker.velocity = Vector3.ZERO
	elif not is_hazards_panel_open():
		_hazards_paused_walk = false
	_look = false
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"dungeon_panel", true)


func action_open_trap_disarm(trap_id: String, slot_id: int = -1) -> Dictionary:
	if not is_instance_valid(hazards_warden):
		return {"ok": false, "error": "hazards_not_mounted"}
	var sid := slot_id if slot_id >= 0 else local_slot
	_hazards_pause_walk_for_panel()
	return hazards_warden.open_trap_disarm_panel(trap_id, sid)


func action_open_warden_duel(slot_id: int = -1) -> Dictionary:
	if not is_instance_valid(hazards_warden):
		return {"ok": false, "error": "hazards_not_mounted"}
	var sid := slot_id if slot_id >= 0 else local_slot
	_hazards_pause_walk_for_panel()
	return hazards_warden.open_warden_duel_panel(sid)


func action_close_hazards_panel() -> Dictionary:
	if not is_instance_valid(hazards_warden):
		return {"ok": true, "open": false}
	return hazards_warden.close_panel()


func _hazards_on_panel_closed(_slot_id: int) -> void:
	if _hazards_paused_walk:
		_hazards_paused_walk = false
		_walking = true
		if is_instance_valid(_walker):
			_walker.velocity = Vector3.ZERO
			_cam_y = _walker.global_position.y + _eye
		if DisplayServer.get_name() != "headless":
			MouseCaptureOwner.hold(self, &"dungeon_panel", false)


func _hazards_try_interact() -> bool:
	if not is_instance_valid(hazards_warden):
		return false
	var probe_pos := _walker.global_position if (_walking and is_instance_valid(_walker)) else (_cam.global_position if is_instance_valid(_cam) else Vector3.ZERO)
	var hit := hazards_warden.find_nearest_interactable(probe_pos)
	var kind := String(hit.get("kind", "none"))
	if kind == "brazier":
		action_ignite_brazier(String(hit["id"]), local_slot)
		return true
	if kind == "trap":
		action_open_trap_disarm(String(hit["id"]), local_slot)
		return true
	if kind == "warden":
		action_open_warden_duel(local_slot)
		return true
	return false


func _alcove_build_sanctuary() -> void:
	var cfg := _ensure_scene_config()
	var stations_w := {}
	var stations_v := {}
	for st_id: String in DungeonAlchemyAlcove.STATION_ORDER:
		var xz: Vector2i = (DungeonAlchemyAlcove.DEFAULT_STATION_SPECS[st_id] as Dictionary)["voxel_xz"] as Vector2i
		var fy_top := _ground_altar_voxel_y(xz)
		stations_w[st_id] = vpos(Vector3(float(xz.x) + 0.5, fy_top, float(xz.y) + 0.5))
		stations_v[st_id] = xz

	alcove_sanctuary = DungeonAlchemyAlcove.new()
	alcove_sanctuary.name = "DungeonAlchemyAlcove"
	add_child(alcove_sanctuary)
	alcove_sanctuary.setup({
		"stations": stations_w,
		"station_voxels": stations_v,
	}, DungeonAlchemyAlcove.DEFAULT_SEED, null, _audio, hazards_warden, cfg.collision_enabled)
	alcove_sanctuary.register_slot(local_slot, {"actor_name": _delver_name()})
	alcove_sanctuary.panel_closed.connect(_alcove_on_panel_closed)


func is_alchemy_alcove_open() -> bool:
	return is_instance_valid(alcove_sanctuary) and alcove_sanctuary.is_panel_open


func get_alchemy_alcove_summary() -> Dictionary:
	if not is_instance_valid(alcove_sanctuary):
		return {}
	return alcove_sanctuary.get_summary()


func _alcove_pause_walk_for_panel() -> void:
	if is_reliquary_open():
		action_close_reliquary()
	if is_hazards_panel_open():
		action_close_hazards_panel()
	if _walking:
		_alcove_paused_walk = true
		_walking = false
		if is_instance_valid(_walker):
			_walker.velocity = Vector3.ZERO
	elif not is_alchemy_alcove_open():
		_alcove_paused_walk = false
	_look = false
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.hold(self, &"dungeon_panel", true)


func action_open_alchemy_alcove(station_id: String = "alchemy_bench", slot_id: int = -1) -> Dictionary:
	if not is_instance_valid(alcove_sanctuary):
		return {"ok": false, "error": "alchemy_alcove_not_mounted"}
	var sid := slot_id if slot_id >= 0 else local_slot
	_alcove_pause_walk_for_panel()
	return alcove_sanctuary.open_station_panel(station_id, sid)


func action_close_alchemy_alcove() -> Dictionary:
	if not is_instance_valid(alcove_sanctuary):
		return {"ok": true, "open": false}
	return alcove_sanctuary.close_panel()


func _alcove_on_panel_closed(_slot_id: int) -> void:
	if _alcove_paused_walk:
		_alcove_paused_walk = false
		_walking = true
		if is_instance_valid(_walker):
			_walker.velocity = Vector3.ZERO
			_cam_y = _walker.global_position.y + _eye
		if DisplayServer.get_name() != "headless":
			MouseCaptureOwner.hold(self, &"dungeon_panel", false)


func _alcove_try_interact() -> bool:
	if not is_instance_valid(alcove_sanctuary):
		return false
	var probe_pos := _walker.global_position if (_walking and is_instance_valid(_walker)) else (_cam.global_position if is_instance_valid(_cam) else Vector3.ZERO)
	var hit := alcove_sanctuary.find_nearest_station(probe_pos)
	var st_id := String(hit.get("station_id", "none"))
	if st_id != "none":
		action_open_alchemy_alcove(st_id, local_slot)
		return true
	return false


func _alcove_is_closest_interactable(probe_pos: Vector3) -> bool:
	if not is_instance_valid(alcove_sanctuary):
		return false
	var a_hit := alcove_sanctuary.find_nearest_station(probe_pos)
	if String(a_hit.get("station_id", "none")) == "none":
		return false
	var a_dist := float(a_hit.get("dist_m", 999.0))
	if is_instance_valid(reliquary_bridge) and reliquary_bridge.is_position_near_altar(probe_pos):
		if reliquary_bridge.distance_to_altar(probe_pos) <= a_dist:
			return false
	if is_instance_valid(hazards_warden):
		var h_hit := hazards_warden.find_nearest_interactable(probe_pos)
		if String(h_hit.get("kind", "none")) != "none" and float(h_hit.get("dist_m", 999.0)) <= a_dist:
			return false
	return true


## The generated dungeon is cached on disk under a deterministic JSON header (ZERO var_to_bytes/store_var)
## fingerprinted by generator scripts + DungeonSceneConfig: editing a builder or config regenerates cleanly.
func _generate() -> void:
	var cfg := _ensure_scene_config()
	_dungeon_solid_tab.clear()
	# P1 perf: RealmLauncher may have started this very generate on a worker thread at the start of the New Journey
	# or Continue load (prefetch_generate); a cold build is about 7 s.
	if use_disk_cache and not _gen_pre.is_empty() and String(_gen_pre["key"]) == _generator_key_for(cfg) + "|" + cfg.config_fingerprint():
		var pre := _gen_pre
		_gen_pre = {}
		LoadTrace.wait_task(int(pre["task"]))
		builder = (pre["out"] as Array)[0]
		return
	builder = _generate_builder(cfg, use_disk_cache)


## P1 perf: the generate step for `cfg` started on a worker thread; _generate takes it when its key matches. Pure:
## the dungeon builder only fills its own volume (no RNG, no nodes); the cache file is read, or written once.
static var _gen_pre := {}


static func prefetch_generate(cfg: DungeonSceneConfig) -> void:
	if not _gen_pre.is_empty():
		WorkerThreadPool.wait_for_task_completion(int(_gen_pre["task"]))
		_gen_pre = {}
	var key := _generator_key_for(cfg) + "|" + cfg.config_fingerprint()   # file reads: here, not on the worker
	var out: Array = [null]
	var task := WorkerThreadPool.add_task(func() -> void:
		out[0] = _generate_builder(cfg, true, key), false, ScreenWords.w("dungeon.dungeon.dungeon_prefetch_generate"))
	_gen_pre = {"key": key, "task": task, "out": out}


static func _generate_builder(cfg: DungeonSceneConfig, use_cache: bool, known_key := "") -> DungeonBuilder:
	var b := _built_or_read(cfg, use_cache, known_key)
	if eased:
		DungeonChapel.ease_ways(b)        # (after the cache: its file stays as it is)
	return b


static var eased := true                  # (a test plants false: the ways to the crypt as they were)


static func _built_or_read(cfg: DungeonSceneConfig, use_cache: bool, known_key: String) -> DungeonBuilder:
	var plan := cfg.build_dungeon_plan()
	var builder := DungeonBuilder.new(plan)
	var key := known_key if known_key != "" else _generator_key_for(cfg) + "|" + cfg.config_fingerprint()
	var ship_id := _ship_identity(cfg)
	if use_cache:
		var hit := not _Shipped.baking() and _read_volume(CACHE, key, builder, plan)
		if not hit:
			# P1 perf: the copy shipped in the package for the default inn (keyed by content, not scripts).
			var shipped := _Shipped.find("dungeon", ship_id)
			hit = shipped != "" and _read_volume(shipped, "", builder, plan)
		if hit:
			print("Dungeon: loaded from cache")
			return builder
	builder.build()
	if not use_cache:
		return builder
	var data := builder.volume.get_data()
	var packed := data.compress(FileAccess.COMPRESSION_ZSTD)
	var anchors: Variant = _encode_anchors(builder.anchors)
	_write_volume(CACHE, key, data.size(), packed, anchors)
	if _Shipped.bake_dir() != "":
		# The shipped copy's header holds its identity, not the script key, so an unrelated edit leaves it equal.
		DirAccess.make_dir_recursive_absolute(_Shipped.bake_dir())
		_write_volume(_Shipped.bake_dir().path_join(_Shipped.file_name("dungeon", ship_id)), ship_id, data.size(), packed,
			anchors)
	return builder


static func _write_volume(path: String, key: String, raw_size: int, packed: PackedByteArray, anchors: Variant) -> void:
	var hdr_buf := RealmRng.canonical_json({"key": key, "size": raw_size, "anchors": anchors}).to_utf8_buffer()
	var w := FileAccess.open(path, FileAccess.WRITE)
	if is_instance_valid(w):
		w.store_32(hdr_buf.size())
		w.store_buffer(hdr_buf)
		w.store_64(packed.size())
		w.store_buffer(packed)
		w.close()


## What the inn's volume is made of, without the scripts that make it: the shipped copy's key.
static func _ship_identity(cfg: DungeonSceneConfig) -> String:
	return "%d,%d,%d|%s" % [cfg.volume_size.x, cfg.volume_size.y, cfg.volume_size.z, cfg.config_fingerprint()]


## Reads a cached volume into the builder. want_key "" takes any header (a shipped file, named by its identity).
static func _read_volume(path: String, want_key: String, builder: DungeonBuilder, plan: DungeonPlan) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if not is_instance_valid(f) or f.get_length() <= 16:
		return false
	var hdr_len := int(f.get_32())
	if hdr_len <= 0 or hdr_len >= 4 * 1024 * 1024:
		return false
	var parsed := RealmRng.parse_json_safe(f.get_buffer(hdr_len).get_string_from_utf8())
	if not bool(parsed.get("ok", false)) or not (parsed.get("value") is Dictionary):
		return false
	var head: Dictionary = parsed["value"]
	if want_key != "" and String(head.get("key", "")) != want_key:
		return false
	var comp_len := int(f.get_64())
	var raw := f.get_buffer(comp_len)
	var raw_sz := int(head.get("size", 0))
	if raw_sz <= 0 or raw.is_empty():
		return false
	builder.volume.create(plan.size)
	builder.pal.apply_to(builder.volume)
	builder.volume.set_data(raw.decompress(raw_sz, FileAccess.COMPRESSION_ZSTD))
	builder.anchors = _decode_anchors(head.get("anchors", {}))
	return true


static func _encode_anchors(val: Variant) -> Variant:
	if val is Vector3i:
		var v: Vector3i = val
		return {"__t": "v3i", "v": [v.x, v.y, v.z]}
	if val is Vector3:
		var v3: Vector3 = val
		return {"__t": "v3", "v": [v3.x, v3.y, v3.z]}
	if val is Vector2i:
		var v2i: Vector2i = val
		return {"__t": "v2i", "v": [v2i.x, v2i.y]}
	if val is Vector2:
		var v2: Vector2 = val
		return {"__t": "v2", "v": [v2.x, v2.y]}
	if val is Color:
		var c: Color = val
		return {"__t": "col", "v": [c.r, c.g, c.b, c.a]}
	if val is StringName:
		return {"__t": "sn", "v": String(val)}
	if val is Array:
		var out: Array = []
		for item in (val as Array):
			out.append(_encode_anchors(item))
		return out
	if val is Dictionary:
		var d: Dictionary = val
		var out := {}
		var keys := d.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		for k in keys:
			out[str(k)] = _encode_anchors(d[k])
		return out
	return val


static func _decode_anchors(val: Variant) -> Variant:
	if val is Array:
		var out: Array = []
		for item in (val as Array):
			out.append(_decode_anchors(item))
		return out
	if val is Dictionary:
		var d: Dictionary = val
		if d.has("__t") and d.has("v") and d.size() == 2:
			var tag := String(d["__t"])
			var v: Variant = d["v"]
			if tag == "v3i" and v is Array and (v as Array).size() >= 3:
				return Vector3i(int(v[0]), int(v[1]), int(v[2]))
			if tag == "v3" and v is Array and (v as Array).size() >= 3:
				return Vector3(float(v[0]), float(v[1]), float(v[2]))
			if tag == "v2i" and v is Array and (v as Array).size() >= 2:
				return Vector2i(int(v[0]), int(v[1]))
			if tag == "v2" and v is Array and (v as Array).size() >= 2:
				return Vector2(float(v[0]), float(v[1]))
			if tag == "col" and v is Array and (v as Array).size() >= 4:
				return Color(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
			if tag == "sn":
				return StringName(String(v))
		var out := {}
		for k in d:
			out[String(k)] = _decode_anchors(d[k])
		return out
	return val


func _generator_key() -> String:
	return _generator_key_for(_ensure_scene_config())


static func _generator_key_for(cfg: DungeonSceneConfig) -> String:
	# P1 perf: the scripts do not change while the game runs; their text is read once (about 100 ms of file reads).
	var size_key := "%d,%d,%d|" % [cfg.volume_size.x, cfg.volume_size.y, cfg.volume_size.z]
	_gen_key_lock.lock()              # the prefetch asks on a worker
	if not _gen_key_memo.has(size_key):
		_gen_key_memo[size_key] = _generator_key_read(cfg)
	var k := String(_gen_key_memo[size_key])
	_gen_key_lock.unlock()
	return k


static var _gen_key_memo := {}
static var _gen_key_lock := Mutex.new()


static func _generator_key_read(cfg: DungeonSceneConfig) -> String:
	var text := "%d,%d,%d|" % [cfg.volume_size.x, cfg.volume_size.y, cfg.volume_size.z]
	for dir: String in ["res://world/", "res://scenes/dungeon/"]:
		var files := Array(DirAccess.get_files_at(dir))
		files.sort()
		for f: String in files:
			if f.ends_with(".gd"):
				text += FileAccess.get_file_as_string(dir + f)
	return text.md5_text()


func vpos(v: Vector3) -> Vector3:
	var cfg := _ensure_scene_config()
	return (v + cfg.voxel_offset) * cfg.voxel_scale


# ---------- world ----------

func _make_materials() -> void:
	var cfg := _ensure_scene_config()
	_mat_voxel = ShaderMaterial.new()
	_mat_voxel.shader = load("res://shaders/voxel.gdshader")
	_mat_voxel.set_shader_parameter(&"conditions", cfg.voxel_conditions)
	_mat_voxel.set_shader_parameter(&"sky_floor", cfg.voxel_sky_floor)
	_mat_glow = ShaderMaterial.new()
	_mat_glow.shader = VAULT_GLOW_SHADER       # voxel_glow's look, with the interior cut (0 unless a view is in)
	_mat_glow.set_shader_parameter(&"energy", cfg.voxel_glow_energy)


func _build_meshes() -> void:
	while not build_meshes_step():
		pass


## P1 perf: the world meshes as a resumable job. Each call does part of it and returns true when it is done; with
## mesh_slice_us > 0 a call stops after that many microseconds and never waits for workers (InnEvening's staged
## build calls it once a frame). With mesh_slice_us == 0 (the default) it waits and runs to the end in one call.
var mesh_slice_us := 0
var _mb := {}


func build_meshes_step() -> bool:
	var cfg := _ensure_scene_config()
	if _mb.is_empty():
		var root := Node3D.new()
		root.name = "Voxels"
		add_child(root)
		dungeon_collision_shape_count = 0
		dungeon_backface_shape_count = 0
		_mb = {"root": root, "phase": 0, "i": 0}
		if visual_chunk_voxels <= cfg.chunk_size:
			_build_meshes_chunked(cfg, root)
			_mb = {}
			return true
		start_visual_tiles()
		_mb["meshes"] = _tiles_pre["meshes"]
		_mb["grp"] = _tiles_pre["grp"]
		_mb["cgrp"] = _tiles_pre["cgrp"]
		_mb["faces"] = _tiles_pre["faces"]
		_mb["cols"] = _tiles_pre["cols"]
		_tiles_pre = {}
	var done := _build_meshes_tiled(cfg, _mb["root"] as Node3D)
	if done:
		_mb = {}
	return done


func _build_meshes_chunked(cfg: DungeonSceneConfig, root: Node3D) -> void:
	# All chunks mesh in parallel in the engine; collision comes back already merged into large
	# rectangles, so the physics shapes are small and quick to build.
	for c: Dictionary in builder.volume.build_chunks(cfg.chunk_size, cfg.voxel_scale, cfg.voxel_offset, cfg.collision_enabled):
		var mesh: ArrayMesh = c.mesh
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_glow if mesh.surface_get_name(i) == "glow" else _mat_voxel)
		if cfg.collision_enabled:
			var faces: PackedVector3Array = c.get("faces", PackedVector3Array())
			if not faces.is_empty():
				mi.add_child(_dungeon_chunk_body(faces, cfg))
		root.add_child(mi)


## P1 perf: the visual tiles' meshing and the collision columns' faces, started on worker threads as soon as the
## volume is final (InnEvening calls this right after carving its region out of it, so the work runs under its
## materials and MatterSim region); _build_meshes_tiled takes them. Nothing may write the volume in between.
var _tiles_pre := {}


## True when the tiles started by start_visual_tiles are meshed (or none were started): _build_meshes will not wait.
func visual_tiles_ready() -> bool:
	return _tiles_pre.is_empty() or WorkerThreadPool.is_group_task_completed(int(_tiles_pre["grp"]))


func start_visual_tiles() -> void:
	var cfg := _ensure_scene_config()
	if visual_chunk_voxels <= cfg.chunk_size or not _tiles_pre.is_empty():
		return
	var vol := builder.volume
	var sc := cfg.voxel_scale
	var off := cfg.voxel_offset
	var tiles := _xz_tiles(vol.get_size(), visual_chunk_voxels)
	var meshes: Array = []
	meshes.resize(tiles.size())
	# P1 perf (round eight): same-looking solid faces merged (VoxelVolume.build_mesh_merged: the same picture, the
	# Flagon's tiles were 13.5 M vertices and a 150-200 ms GPU upload behind play)
	var merged := vol.has_method(&"build_mesh_merged") and OS.get_environment("REALM_NO_MERGED_MESH") == ""
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		meshes[i] = vol.build_mesh_merged(tiles[i].position, tiles[i].end, sc, off) if merged \
			else vol.build_mesh(tiles[i].position, tiles[i].end, sc, off),
		tiles.size(), -1, true, ScreenWords.w("dungeon.dungeon.dungeon_visual_tiles"))
	# The collision chunks' greedy face soup is also what the solid voxels cast (WS9b, world/shadow_proxy.gd), so
	# it is built even without collision.
	var cols := _xz_tiles(vol.get_size(), cfg.chunk_size)
	var faces: Array = []
	faces.resize(cols.size())
	var cgrp := WorkerThreadPool.add_group_task(func(i: int) -> void:
		faces[i] = vol.build_collision(cols[i].position, cols[i].end, sc, off),
		cols.size(), -1, true, ScreenWords.w("dungeon.dungeon.dungeon_collision"))
	_tiles_pre = {"grp": grp, "meshes": meshes, "cgrp": cgrp, "faces": faces, "cols": cols}


## WS9: the same voxels, meshed in visual_chunk_voxels tiles (one MeshInstance3D per tile, the same materials)
## and collided in the config's chunk_size columns exactly as build_chunks makes them (the same faces, the same
## shape count). Both run on worker threads in the engine. P1 perf: resumable (see build_meshes_step); phases:
## 0 tiles meshed, 1 tiles added, 2 collision faces made, 3 shadow soups, 4 light caster sets, 5 collision bodies.
func _build_meshes_tiled(cfg: DungeonSceneConfig, root: Node3D) -> bool:
	var vol := builder.volume
	var sz := vol.get_size()
	var sc := cfg.voxel_scale
	var off := cfg.voxel_offset
	var staged := mesh_slice_us > 0
	var t_end := Time.get_ticks_usec() + mesh_slice_us
	var over := func() -> bool: return staged and Time.get_ticks_usec() >= t_end
	var lt := Time.get_ticks_usec()
	var cols: Array[Rect2i] = []
	cols.assign(_mb["cols"])
	var faces: Array = _mb["faces"]
	if int(_mb["phase"]) == 0:
		if staged and not WorkerThreadPool.is_group_task_completed(int(_mb["grp"])):
			return false
		LoadTrace.wait_group(int(_mb["grp"]))
		LoadTrace.add("dungeon.tiles_wait", lt)
		_mb["phase"] = 1
		_mb["i"] = 0
	if int(_mb["phase"]) == 1:
		lt = Time.get_ticks_usec()
		var meshes: Array = _mb["meshes"]
		while int(_mb["i"]) < meshes.size():
			if over.call():
				LoadTrace.add("dungeon.tiles_add", lt)
				return false
			var m: ArrayMesh = meshes[int(_mb["i"])]
			_mb["i"] = int(_mb["i"]) + 1
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _mat_glow if m.surface_get_name(i) == "glow" else _mat_voxel)
			ShadowProxyT.visual_only(mi)
			root.add_child(mi)
			var twin := ShadowProxyT.sway_twin(m, _mat_voxel)
			if twin != null:
				twin.layers = LightCasterSetsT.AREA_LAYER   # the pooled omnis cast their own sway (light_caster_sets.gd)
				root.add_child(twin)
		LoadTrace.add("dungeon.tiles_add", lt)
		_mb["phase"] = 2
	if int(_mb["phase"]) == 2:
		lt = Time.get_ticks_usec()
		if staged and not WorkerThreadPool.is_group_task_completed(int(_mb["cgrp"])):
			return false
		LoadTrace.wait_group(int(_mb["cgrp"]))
		LoadTrace.add("dungeon.collision_wait", lt)
		_mb["phase"] = 3
		_mb["i"] = 0
		_mb["soup_keys"] = _soup_groups(sz, cols, faces)
		if over.call():
			return false
	if int(_mb["phase"]) == 3:
		lt = Time.get_ticks_usec()
		var groups: Array = _mb["soup_keys"]
		while int(_mb["i"]) < groups.size():
			if over.call():
				LoadTrace.add("dungeon.shadow_soups", lt)
				return false
			var g: Array = groups[int(_mb["i"])]
			_mb["i"] = int(_mb["i"]) + 1
			var m := ShadowProxyT.soup_mesh(ShadowProxyT.merge_faces(g[1]))
			if m != null:
				var mi := ShadowProxyT.soup_instance(m, "ShadowSoup_%d" % int(g[0]))
				mi.layers = LightCasterSetsT.AREA_LAYER   # suns and spots cast it; the pooled omnis cast their own
				root.add_child(mi)
		LoadTrace.add("dungeon.shadow_soups", lt)
		_mb["phase"] = 4
		if over.call():
			return false
	if int(_mb["phase"]) == 4:
		lt = Time.get_ticks_usec()
		_build_light_caster_sets(root, sz, cols, faces, sc, off)
		LoadTrace.add("dungeon.caster_sets", lt)
		_mb["phase"] = 5
		_mb["i"] = 0
		if not cfg.collision_enabled:
			return true
		if over.call():
			return false
	lt = Time.get_ticks_usec()
	while int(_mb["i"]) < faces.size():
		if over.call():
			LoadTrace.add("dungeon.bodies", lt)
			return false
		var f: PackedVector3Array = faces[int(_mb["i"])]
		_mb["i"] = int(_mb["i"]) + 1
		if not f.is_empty():
			root.add_child(_dungeon_chunk_body(f, cfg))
	LoadTrace.add("dungeon.bodies", lt)
	return true


## WS9b: one shadow-only caster per shadow_area_voxels square, from the collision chunks inside it (their face soups
## concatenated): the solid voxels' shadows in one position-only draw per light face instead of two or three per
## visual tile. Returns [[square key, [faces...]], ...] in key order; the soups are made from them one by one.
func _soup_groups(sz: Vector3i, cols: Array[Rect2i], faces: Array) -> Array:
	var step := maxi(shadow_area_voxels, 1)
	var gx := ceili(float(sz.x) / step)
	var per := {}
	for i in cols.size():
		var k := (cols[i].position.x / step) + (cols[i].position.y / step) * gx
		if not per.has(k):
			per[k] = []
		(per[k] as Array).append(faces[i])
	var keys: Array = per.keys()
	keys.sort()
	var out: Array = []
	for k: int in keys:
		out.append([k, per[k]])
	return out


## The pooled omni lights cast per-light soups of the chunks within their range (world/light_caster_sets.gd).
func _build_light_caster_sets(root: Node3D, sz: Vector3i, cols: Array[Rect2i], faces: Array, sc: float, off: Vector3) -> void:
	var boxes: Array[AABB] = []
	for c: Rect2i in cols:
		boxes.append(AABB((Vector3(c.position.x, 0, c.position.y) + off) * sc, Vector3(c.size.x, sz.y, c.size.y) * sc))
	light_caster_sets = LightCasterSetsT.new().setup(lights, boxes, faces, self)
	light_caster_sets.call(&"set_sway_source", builder.volume, sc, off, _mat_voxel)
	root.add_child(light_caster_sets)


## XZ rectangles of `step` voxels covering the volume, row by row (build_chunks' order).
static func _xz_tiles(sz: Vector3i, step: int) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for z in range(0, sz.z, step):
		for x in range(0, sz.x, step):
			out.append(Rect2i(x, z, mini(step, sz.x - x), mini(step, sz.z - z)))
	return out


func _dungeon_chunk_body(faces: PackedVector3Array, cfg: DungeonSceneConfig) -> StaticBody3D:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = cfg.backface_collision  # greedy faces wind CCW about the outward normal = Godot's back side
	var body := StaticBody3D.new()   # walk-mode & RigActor collision
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	dungeon_collision_shape_count += 1
	if shape.backface_collision:
		dungeon_backface_shape_count += 1
	return body


# ---------- FallNet, edge walls & safe-spawn probing (docs/BACKLOG.md lines 12 & 16) ----------

func dungeon_kill_y() -> float:
	var cfg := _ensure_scene_config()
	return -cfg.kill_plane_margin_m


func dungeon_world_box() -> AABB:
	var cfg := _ensure_scene_config()
	var sz := builder.volume.get_size()
	if sz == Vector3i.ZERO:
		sz = cfg.volume_size
	var ky := dungeon_kill_y()
	return AABB(
		vpos(Vector3.ZERO) + Vector3(0.0, ky - 1.0, 0.0),
		Vector3(sz.x, 0.0, sz.z) * cfg.voxel_scale + Vector3(0.0, sz.y * cfg.voxel_scale - ky + 1.0, 0.0)
	)


func dungeon_solid_v(c: Vector3i) -> bool:
	var sz := builder.volume.get_size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= sz.x or c.y >= sz.y or c.z >= sz.z:
		return false
	var id := builder.volume.get_voxel(c.x, c.y, c.z)
	if id == 0:
		return false
	if _dungeon_solid_tab.is_empty():
		_dungeon_solid_tab.resize(256)
		_dungeon_solid_tab.fill(1)
		var e: Array = builder.pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			_dungeon_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _dungeon_solid_tab[id] == 1


## Why a body's feet at `pos` are out of the dungeon ("" = safely inside walkable geometry).
func dungeon_out_of_world(pos: Vector3) -> String:
	var cfg := _ensure_scene_config()
	var sz := builder.volume.get_size()
	if sz == Vector3i.ZERO:
		return ""
	if pos.y < dungeon_kill_y():
		return ScreenWords.w("dungeon.dungeon.below_dungeon_kill_plane_y", {"y": "%.2f" % [pos.y], "dungeon_kill_y": "%.2f" % [dungeon_kill_y()]})
	var v := (pos / cfg.voxel_scale) - cfg.voxel_offset
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
		return ScreenWords.w("dungeon.dungeon.outside_the_dungeon_bounds")
	var inside := 0
	for y in range(fy + 1, fy + 5):
		if dungeon_solid_v(Vector3i(x, y, z)):
			inside += 1
	if inside >= 4:
		return ScreenWords.w("dungeon.dungeon.sunk_0_25_m_into_solid_dungeon")
	for y in range(mini(fy, sz.y - 1), -1, -1):
		if dungeon_solid_v(Vector3i(x, y, z)):
			return ""
	return ScreenWords.w("dungeon.dungeon.no_solid_floor_beneath_body")


func dungeon_has_floor(pos: Vector3) -> bool:
	var cfg := _ensure_scene_config()
	var v := (pos / cfg.voxel_scale) - cfg.voxel_offset
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	for y in range(fy, fy - 5, -1):
		if dungeon_solid_v(Vector3i(x, y, z)):
			return true
	return false


## Canonical safe-spawn probe (docs/BACKLOG.md Fall-through item 3):
## Downward ray at target (with spiral fallback) for an upward face (normal.y >= 0.7),
## then lifts 0..8 voxels until a standing RigActor capsule query is clear of layer-1 world collision.
func dungeon_safe_spawn(target_world: Vector3, max_spiral_vox: int = 24) -> Dictionary:
	var cfg := _ensure_scene_config()
	var space := get_world_3d().direct_space_state if get_world_3d() != null else null
	if space == null:
		return {"ok": false, "position": target_world, "lifted_vox": 0, "spiral_r": 0, "normal": Vector3.UP}
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = cap
	sq.collision_mask = 1
	var offsets: Array[Vector2i] = [Vector2i.ZERO]
	for r in range(4, max_spiral_vox + 1, 4):
		offsets.append(Vector2i(r, 0))
		offsets.append(Vector2i(-r, 0))
		offsets.append(Vector2i(0, r))
		offsets.append(Vector2i(0, -r))
		offsets.append(Vector2i(r, r))
		offsets.append(Vector2i(-r, r))
		offsets.append(Vector2i(r, -r))
		offsets.append(Vector2i(-r, -r))
	for off: Vector2i in offsets:
		var probe_xz := target_world + Vector3(float(off.x) * cfg.voxel_scale, 0.0, float(off.y) * cfg.voxel_scale)
		var ray_from := probe_xz + Vector3(0.0, 2.0, 0.0)
		var ray_to := probe_xz + Vector3(0.0, -16.0, 0.0)
		var rq := PhysicsRayQueryParameters3D.create(ray_from, ray_to, 1)
		var hit := space.intersect_ray(rq)
		if hit.is_empty():
			continue
		var nrm: Vector3 = hit.get("normal", Vector3.ZERO)
		if nrm.y < 0.7:
			continue
		var base_pos: Vector3 = hit["position"]
		for lift in range(0, 9):
			var feet := base_pos + Vector3(0.0, float(lift) * cfg.voxel_scale + 0.01, 0.0)
			sq.transform = Transform3D(Basis.IDENTITY, feet + Vector3(0.0, RigActor.HEIGHT * 0.5, 0.0))
			if space.intersect_shape(sq, 1).is_empty() and dungeon_out_of_world(feet) == "":
				return {
					"ok": true,
					"position": feet,
					"lifted_vox": lift,
					"spiral_r": maxi(absi(off.x), absi(off.y)),
					"normal": nrm,
				}
	return {"ok": false, "position": target_world, "lifted_vox": 0, "spiral_r": max_spiral_vox, "normal": Vector3.ZERO}


func _build_dungeon_edge_walls() -> void:
	var cfg := _ensure_scene_config()
	if not cfg.collision_enabled:
		return
	var sz := builder.volume.get_size()
	if sz == Vector3i.ZERO:
		return
	var body := StaticBody3D.new()
	body.name = "DungeonEdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var x0 := cfg.voxel_offset.x * cfg.voxel_scale
	var x1 := (float(sz.x) + cfg.voxel_offset.x) * cfg.voxel_scale
	var z0 := cfg.voxel_offset.z * cfg.voxel_scale
	var z1 := (float(sz.z) + cfg.voxel_offset.z) * cfg.voxel_scale
	var y0 := dungeon_kill_y() - 16.0
	var y1 := float(sz.y) * cfg.voxel_scale + 20.0
	var cy := (y0 + y1) * 0.5
	var hy := y1 - y0
	for bx: Array in [
			[Vector3(x0 - 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3(x1 + 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3((x0 + x1) * 0.5, cy, z0 - 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)],
			[Vector3((x0 + x1) * 0.5, cy, z1 + 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	add_child(body)
	_dungeon_edge_walls = body


func _setup_dungeon_fall_net() -> void:
	dungeon_fall_net = DungeonFallNetT.new("DungeonScene")
	dungeon_fall_net.kill_y = dungeon_kill_y()
	dungeon_fall_net.bounds = dungeon_world_box()
	dungeon_fall_net.probe = dungeon_out_of_world
	dungeon_fall_net.spot_ok = dungeon_has_floor


func register_fall_net_body(body: CharacterBody3D, safe_pos: Vector3, actor_key: int = -1) -> void:
	if body == null or dungeon_fall_net == null:
		return
	var key := actor_key if actor_key >= 0 else body.get_instance_id()
	_dungeon_tracked_bodies[key] = body
	dungeon_fall_net.track(body, safe_pos, actor_key)


func unregister_fall_net_body(body: CharacterBody3D) -> void:
	if body == null:
		return
	for k in _dungeon_tracked_bodies.keys():
		if _dungeon_tracked_bodies[k] == body:
			_dungeon_tracked_bodies.erase(k)


func notify_body_teleported(body: CharacterBody3D, at: Vector3) -> void:
	if body != null and dungeon_fall_net != null:
		dungeon_fall_net.teleported(body, at)


func _physics_process(_delta: float) -> void:
	if dungeon_fall_net == null:
		return
	for k in _dungeon_tracked_bodies.keys():
		var b: Variant = _dungeon_tracked_bodies[k]
		if is_instance_valid(b) and b is CharacterBody3D:
			dungeon_fall_net.check(b as CharacterBody3D)
		else:
			_dungeon_tracked_bodies.erase(k)
	if _walking and is_instance_valid(_walker) and not (_walker in _dungeon_tracked_bodies.values()):
		dungeon_fall_net.check(_walker)


# ---------- air and light ----------

## Underground there is no sky: a dim cool fill stands in for light bounced about the stone, the
## air is dusty (volumetric fog) so every flame wears a halo, and daylight cracks throw angled beams.
func _build_environment() -> void:
	var cfg := _ensure_scene_config()
	environment = Environment.new()
	cfg.apply_to_environment(environment)
	var we := WorldEnvironment.new()
	we.environment = environment
	add_child(we)

	# Daylight through the hall roof crack: a local spot light aimed down the shaft along cfg.sun_light_dir.
	var dir := cfg.resolved_sun_dir()
	var shaft_anc: Vector3i = builder.anchors.get("shaft", Vector3i(cfg.shaft_target.x, cfg.floor_y, cfg.shaft_target.y))
	if shaft_anc == Vector3i.ZERO:
		shaft_anc = Vector3i(cfg.shaft_target.x, cfg.floor_y, cfg.shaft_target.y)
	var land := vpos(Vector3(shaft_anc) + Vector3(0.5, 0.0, 0.5))
	sun = SpotLight3D.new()
	sun.name = "Daylight"
	sun.light_color = cfg.sun_color
	sun.light_energy = cfg.sun_energy
	sun.light_volumetric_fog_energy = cfg.sun_volumetric_fog_energy
	sun.spot_range = cfg.sun_spot_range
	sun.spot_angle = cfg.sun_spot_angle
	sun.spot_angle_attenuation = cfg.sun_spot_angle_attenuation
	sun.spot_attenuation = cfg.sun_spot_attenuation
	sun.shadow_enabled = cfg.sun_shadow_enabled
	sun.shadow_bias = cfg.sun_shadow_bias
	sun.shadow_normal_bias = cfg.sun_shadow_normal_bias
	sun.position = land - dir * cfg.sun_distance
	sun.basis = Basis.looking_at(dir, Vector3.FORWARD)
	add_child(sun)

	# Chapel altar daylight shaft: parameterized independently by cfg.chapel_light_dir & cfg.chapel_light_energy.
	if cfg.chapel_light_enabled:
		var cdir := cfg.resolved_chapel_light_dir()
		var cland := vpos(Vector3(cfg.chapel_altar_voxel.x + 0.5, cfg.floor_y, cfg.chapel_altar_voxel.y + 0.5))
		chapel_sun = SpotLight3D.new()
		chapel_sun.name = "ChapelDaylight"
		chapel_sun.light_color = cfg.chapel_light_color
		chapel_sun.light_energy = cfg.chapel_light_energy
		chapel_sun.light_volumetric_fog_energy = cfg.chapel_light_fog_energy
		chapel_sun.spot_range = cfg.chapel_light_spot_range
		chapel_sun.spot_angle = cfg.chapel_light_spot_angle
		chapel_sun.spot_angle_attenuation = 0.65
		chapel_sun.spot_attenuation = 0.0
		chapel_sun.shadow_enabled = cfg.sun_shadow_enabled
		chapel_sun.shadow_bias = cfg.sun_shadow_bias
		chapel_sun.shadow_normal_bias = cfg.sun_shadow_normal_bias
		chapel_sun.position = cland - cdir * cfg.chapel_light_distance
		chapel_sun.basis = Basis.looking_at(cdir, Vector3.FORWARD)
		add_child(chapel_sun)

	# What you see looking up the shaft: a patch of bright sky.
	var sky_anc: Vector3 = builder.anchors.get("sky", Vector3.ZERO)
	if sky_anc != Vector3.ZERO:
		var sky := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = cfg.sky_patch_size
		q.flip_faces = true
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cfg.sky_patch_color
		q.material = m
		sky.mesh = q
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sky.position = vpos(sky_anc) + Vector3(0.0, 0.05, 0.0)
		add_child(sky)


func _build_lights() -> void:
	var cfg := _ensure_scene_config()
	lights.shadow_slots = cfg.light_pool_shadow_slots
	lights.pool_size = cfg.light_pool_size
	lights.night = cfg.light_pool_night
	add_child(lights)
	for p: Vector3 in builder.anchors.get("torches", []):
		lights.add(LightPool.Kind.TORCH, vpos(p + Vector3(0, 1.5, 0)), cfg.torch_energy_scale)
		_flame(p, 0.6, 13)
	for p: Vector3 in builder.anchors.get("braziers", []):
		lights.add(LightPool.Kind.FIRE, vpos(p + Vector3(0, 6, 0)), cfg.brazier_energy_scale)
		_flame(p, 1.7, 33)
		_embers(vpos(p))
	for p: Vector3 in builder.anchors.get("fungus", []):
		lights.add(LightPool.Kind.FUNGUS, vpos(p))
	for p: Vector3 in builder.anchors.get("hearth", []):
		lights.add(LightPool.Kind.FIRE, vpos(p + Vector3(0, 6, 4)), cfg.hearth_energy_scale)
		_flame(p, 1.5, 33)
		_embers(vpos(p))
	for p: Vector3 in builder.anchors.get("lamps", []):
		lights.add(LightPool.Kind.LAMP, vpos(p), cfg.lamp_energy_scale)
	for p: Vector3 in builder.anchors.get("cold", []):
		lights.add(LightPool.Kind.COLD, vpos(p), cfg.cold_energy_scale)
	for g: Dictionary in builder.anchors.get("stained", []):
		lights.add(LightPool.Kind.STAINED, vpos(g.pos), 1.0, g.tint)
	var candles: Array = builder.anchors.get("candles", [])
	for i in candles.size():
		var p: Vector3 = candles[i]
		_flame(p, 0.22, 4)
		lights.add(LightPool.Kind.LAMP, vpos(p + Vector3(0, 1, 0)), cfg.candle_energy_scale)


func _flame(p: Vector3, size: float, cubes: int) -> void:
	var cfg := _ensure_scene_config()
	var f := VoxelFlame.new()
	f.size = size
	f.cubes = cubes
	f.voxel = cfg.voxel_scale
	f.position = vpos(p)
	if _flame_field == null:                     # WS9b: all flames in one MultiMesh (rendering/voxel_flame_field.gd)
		_flame_field = VoxelFlameFieldT.new()
		add_child(_flame_field)
	f.field = _flame_field
	add_child(f)


func _embers(at: Vector3) -> void:
	var cfg := _ensure_scene_config()
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 2.2
	p.preprocess = 2.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25
	pm.direction = Vector3.UP
	pm.spread = 25.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 1.0
	pm.gravity = Vector3(0, 0.1, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(3.0, 1.4, 0.4, 1.0))
	ramp.set_color(1, Color(1.5, 0.3, 0.05, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * cfg.voxel_scale * 0.6
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cube.material = m
	p.draw_pass_1 = cube
	p.position = at + Vector3(0, 0.3, 0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


## Dust hanging in the hall: single lit voxels drifting slowly; they glitter in the daylight beam
## and in the torchlight, and vanish in the dark between.
func _build_dust() -> void:
	var cfg := _ensure_scene_config()
	if not cfg.dust_enabled:
		return
	var hall: Dictionary = builder.plan.rooms.get(&"HALL", cfg.hall_bounds())
	var p := GPUParticles3D.new()
	p.amount = cfg.dust_amount
	p.lifetime = 14.0
	p.preprocess = 14.0
	var lo := vpos(Vector3(hall.lo))
	var hi := vpos(Vector3(hall.hi))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = (hi - lo) * 0.5
	pm.direction = Vector3(0.3, -0.2, 0.1)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.01
	pm.initial_velocity_max = 0.05
	pm.gravity = Vector3(0, -0.004, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.15
	pm.turbulence_noise_scale = 4.0
	var dc := cfg.dust_color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(dc.r, dc.g, dc.b, 0.0))
	ramp.add_point(0.2, dc)
	ramp.add_point(0.8, dc)
	ramp.set_color(ramp.get_point_count() - 1, Color(dc.r, dc.g, dc.b, 0.0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * cfg.voxel_scale * 0.35
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	cube.material = m
	p.draw_pass_1 = cube
	p.position = (lo + hi) * 0.5
	p.visibility_aabb = AABB(-(hi - lo) * 0.5, hi - lo)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# ---------- scale ----------

## Villager figures (the overworld's Barony-proportioned person) placed about the rooms using DungeonSceneConfig FY/GALLERY_Y.
func _build_figures() -> void:
	var cfg := _ensure_scene_config()
	var vol := VillagerBuilder.new(builder.pal).build()
	var size := vol.get_size()
	var mesh := vol.build_mesh(Vector2i(0, 0), Vector2i(size.x, size.z), cfg.voxel_scale, Vector3(-size.x / 2.0, 0, -size.z / 2.0))
	var fy := cfg.floor_y
	var gy := cfg.gallery_y
	var spots: Array = [
		[Vector3(250, fy, 252), 2.6], [Vector3(186, fy, 214), 3.4],      # hall floor, foot of the stair
		[Vector3(300, gy, 120), 0.0],                                     # on the gallery
		[Vector3(90, fy, 258), -1.6], [Vector3(276, fy, 322), 3.1],       # entrance tunnel, cave-in
	]
	for idx in spots.size():
		var spot: Array = spots[idx]
		var mi := MeshInstance3D.new()
		mi.name = "ScaleFigure_%d" % idx
		mi.mesh = mesh
		for i in mesh.get_surface_count():
			mi.set_surface_override_material(i, _mat_voxel)
		mi.position = vpos(spot[0])
		mi.rotation.y = spot[1]
		add_child(mi)


## The bespoke NPCs: the shopkeeper on his crate, the innkeeper behind the bar.
func _build_trader() -> void:
	if not (builder.anchors.get("trader", {}) as Dictionary).is_empty():
		var t := TraderBuilder.new(builder.pal)
		t.build()
		var tp := t.parts()
		tp.cues = [[&"trader_hum", 12.0, 26.0]]
		_place_npc(tp, builder.anchors.trader)
	if not (builder.anchors.get("innkeeper", {}) as Dictionary).is_empty():
		var k := InnkeeperBuilder.new(builder.pal)
		k.build()
		_place_npc(k.parts(), builder.anchors.innkeeper)
	if not (builder.anchors.get("prisoner", {}) as Dictionary).is_empty():
		var pr := PrisonerBuilder.new(builder.pal)
		pr.build()
		var pp := pr.parts()
		pp.voice = &"prisoner_mutter"
		pp.cues = [[&"bars_rattle", 18.0, 40.0], [&"cough", 12.0, 30.0]]
		_place_npc(pp, builder.anchors.prisoner)
	if not (builder.anchors.get("priest", {}) as Dictionary).is_empty():
		var gp := GoblinPriestBuilder.new(builder.pal)
		gp.build()
		var gpp := gp.parts()
		gpp.voice = &"goblin_prayer"
		gpp.cues = [[&"page_turn", 7.0, 15.0], [&"goblin_grumble", 14.0, 30.0]]
		_place_npc(gpp, builder.anchors.priest)


## Every door in the dungeon swings: `interact` opens or shuts the one you're facing within reach.
func _build_doors() -> void:
	var cfg := _ensure_scene_config()
	var db := DoorBuilder.new(builder.pal)
	for spot: Dictionary in builder.anchors.get("doors", []):
		var door := DungeonDoor.new()
		door.setup(spot, db, _mat_voxel, vpos(spot.hinge), cfg)
		add_child(door)
		door.swung.connect(func(open: bool, locked: bool) -> void:
			if _audio != null:
				_audio.play(&"door_locked" if locked else (&"door_open" if open else &"door_close"), door.handle_position(), -2.0))
		_doors.append(door)


func _use_door() -> void:
	var best := _door_in_reach()
	if best:
		best.toggle()


## The door the interact key would swing: the one the eye faces best within reach (null: none).
func _door_in_reach() -> DungeonDoor:
	var cfg := _ensure_scene_config()
	var eye := _cam.global_position
	var fwd := -_cam.global_basis.z
	var best: DungeonDoor = null
	var best_score := 0.0
	for door in _doors:
		var to := door.handle_position() - eye
		var dist := to.length()
		if dist > cfg.door_reach_m:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.15
		if facing > 0.35 and score > best_score:
			best_score = score
			best = door
	return best


## Steam curling off the bath water.
func _build_steam() -> void:
	var cfg := _ensure_scene_config()
	for at: Vector3 in builder.anchors.get("steam", []):
		var p := GPUParticles3D.new()
		p.amount = 28
		p.lifetime = 5.0
		p.preprocess = 5.0
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(0.6, 0.02, 0.35)
		pm.direction = Vector3.UP
		pm.spread = 12.0
		pm.initial_velocity_min = 0.05
		pm.initial_velocity_max = 0.1
		pm.gravity = Vector3(0, 0.02, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.25
		pm.turbulence_noise_scale = 1.5
		var grow := Curve.new()
		grow.max_value = 5.0
		grow.add_point(Vector2(0, 1.0))
		grow.add_point(Vector2(1, 5.0))
		var gt := CurveTexture.new()
		gt.curve = grow
		pm.scale_curve = gt
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.95, 0.93, 0.9, 0.0))
		ramp.add_point(0.2, Color(0.95, 0.93, 0.9, 0.16))
		ramp.set_color(ramp.get_point_count() - 1, Color(0.9, 0.9, 0.9, 0.0))
		var rt := GradientTexture1D.new()
		rt.gradient = ramp
		pm.color_ramp = rt
		p.process_material = pm
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * cfg.voxel_scale
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		cube.material = m
		p.draw_pass_1 = cube
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.position = vpos(at)
		add_child(p)


## The living dungeon: water in the channels and puddles, drips, and every small creature.
func _build_life() -> void:
	apply_sky_globals()
	_life_water()
	_life_drips()
	_life_critters()


## P1 perf: _build_life in three parts (InnEvening's staged build runs them on separate frames).
func _life_water() -> void:
	var cfg := _ensure_scene_config()
	var water := WaterBodies.new()
	water.name = "Water"
	add_child(water)
	water.setup(builder.anchors.get("water", []), cfg.voxel_scale, cfg.voxel_offset)


func _life_drips() -> void:
	var cfg := _ensure_scene_config()
	var drips := Drips.new()
	drips.name = "Drips"
	add_child(drips)
	drips.setup(builder.anchors.get("drips", []), cfg.voxel_scale, cfg.voxel_offset, player_position)
	drips.landed.connect(func(at: Vector3) -> void:
		if _audio != null:
			_audio.play(&"drip", at, -6.0, 14.0, 0.0))


func _life_critters() -> void:
	var cfg := _ensure_scene_config()
	var critters := Critters.new()
	critters.name = "Critters"
	add_child(critters)
	critters.setup(CritterWorld.new(builder.volume, cfg.voxel_scale, cfg.voxel_offset, _mat_voxel, player_position), builder.anchors)
	# Scenes lane: rats, bugs and spiders cast no shadow. A hand-sized creature's shadow under the vault's lamps is
	# a smudge no one sees, and each one was a draw in every cube face of every shadowed lamp near it (about 30
	# in the hall). Again a moment later for any the critters add once they wake.
	_critter_shadows_off(critters)
	get_tree().create_timer(2.0).timeout.connect(func() -> void: _critter_shadows_off(critters))
	critters.noise.connect(func(kind: StringName, at: Vector3) -> void:
		if _audio != null:
			_audio.play(kind, at, SMALL_SOUNDS.get(kind, -6.0), 10.0, 0.25))


## Underground there is no sky for water to mirror: rays that leave the screen find darkness. Global shader
## parameters: set when the world is built and again whenever a kept (parked) world comes back.
func apply_sky_globals() -> void:
	var cfg := _ensure_scene_config()
	RenderingServer.global_shader_parameter_set(&"sky_zenith", cfg.sky_zenith_shader)
	RenderingServer.global_shader_parameter_set(&"sky_horizon", cfg.sky_horizon_shader)
	RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0, 0, 0, 0))


func _critter_shadows_off(critters: Node) -> void:
	if critters == null or not is_instance_valid(critters):
		return
	for g: Node in critters.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------- sound ----------

## How loud the critters' noises play (dB): little things are quiet, a roost taking off is not.
const SMALL_SOUNDS := {&"bugs_scatter": -10.0, &"bug_crawl": -16.0, &"spider_scuttle": -12.0, &"moth_flutter": -12.0,
		&"moth_tap": -10.0, &"rat_sniff": -12.0, &"rat_skitter": -6.0, &"rat_squeak": -6.0, &"bats_takeoff": 0.0, &"bat_flap": -6.0}


## Music and ambience by area: the first box the listener is in wins, so small rooms come first.
func _build_audio() -> void:
	var cfg := _ensure_scene_config()
	var U := DungeonUndercroft
	var C := DungeonChapel
	var P := DungeonPrison
	var B := DungeonBuilder
	var everything := {lo = Vector3i.ZERO, hi = cfg.volume_size}
	var hall_box: Dictionary = builder.plan.rooms.get(&"HALL", cfg.hall_bounds())
	var high_box: Dictionary = builder.plan.rooms.get(&"HIGH", B.HIGH)
	var areas: Array = [
		[[U.CELLAR, U.HATCH], &"amb_cellar", &"inn_theme"],
		[[C.CRYPT, C.POOL, C.STAIRWELL, C.COLLAPSE], &"amb_crypt", &"chapel_theme"],
		[[C.CHANNEL_N, C.CHANNEL_W, U.DRAIN_A, U.DRAIN_B, U.SERVICE, B.FLOOR_HOLE], &"amb_drains", &"dungeon_theme"],
		[[C.NAVE, C.CELL], &"amb_chapel", &"chapel_theme"],
		[[{lo = DungeonInn.LO, hi = DungeonInn.HI}, U.PASSAGE], &"amb_inn", &"inn_theme"],
		[[{lo = DungeonShop.LO, hi = DungeonShop.HI}], &"amb_shop", &"shop_theme"],
		[[{lo = DungeonShop.PASSAGE_LO, hi = DungeonShop.PASSAGE_HI}], &"amb_tunnel", &"shop_theme"],
		[[P.GUARD, P.UPPER, P.CORR, P.BAY, P.INTERRO, B.APPROACH, B.CRAWL], &"amb_gaol", &"dungeon_theme"],
		[[hall_box, high_box], &"amb_hall", &"dungeon_theme"],
		[[everything], &"amb_tunnel", &"dungeon_theme"]]
	var zones: Array = []
	for a: Array in areas:
		for box: Dictionary in a[0]:
			zones.append({lo = vpos(Vector3(box.lo)) - Vector3(0.1, 0.1, 0.1), hi = vpos(Vector3(box.hi)) + Vector3(0.1, 0.1, 0.1), amb = a[1], music = a[2]})
	_audio = DungeonAudio.new()
	_audio.name = "Audio"
	add_child(_audio)
	_audio.setup(zones, player_position)
	ScoreStage.mount(self, absi(int(cfg.get(&"seed"))) if cfg.get(&"seed") != null else 7)   # cloud AU: one music, and in the inn only from who plays
	_silt = builder.pal.groups.get(&"silt", [])


## The things that sound all the time: fires, water, seeps, flies, rats in the walls.
func _build_sound_sources() -> void:
	for p: Vector3 in builder.anchors.get("torches", []):
		_audio.loop(&"fire_torch", vpos(p + Vector3(0, 2, 0)), -10.0, 6.0)
	for p: Vector3 in builder.anchors.get("braziers", []):
		_audio.loop(&"fire_brazier", vpos(p + Vector3(0, 6, 0)), -4.0, 12.0)
	for p: Vector3 in builder.anchors.get("hearth", []):
		_audio.loop(&"fire_hearth", vpos(p + Vector3(0, 6, 4)), -4.0, 12.0)
	for p: Vector3 in builder.anchors.get("seeps", []):
		_audio.loop(&"water_seep", vpos(p), -10.0, 5.0)
	for p in builder.anchors.get("flies", []):
		_audio.loop(&"flies_buzz", vpos(Vector3(p) + Vector3(0, 6, 0)), -12.0, 5.0)
	var rats: Array = builder.anchors.get("rats", [])
	for i in range(0, rats.size(), 3):
		_audio.loop(&"rat_nest", vpos(rats[i].pos), -16.0, 5.0)
	# Water: one source per patch of 24 voxels that holds a fair bit of it; running in the drains.
	var cells := {}
	for c: Vector3i in builder.anchors.get("water", []):
		var k := Vector3i(c.x / 24, c.y / 8, c.z / 24)
		if not cells.has(k):
			cells[k] = [Vector3.ZERO, 0]
		cells[k][0] += Vector3(c)
		cells[k][1] += 1
	var drains := [DungeonChapel.CHANNEL_N, DungeonChapel.CHANNEL_W, DungeonUndercroft.DRAIN_A, DungeonUndercroft.DRAIN_B]
	for k: Vector3i in cells:
		var n: int = cells[k][1]
		if n < 40:
			continue
		var at: Vector3 = cells[k][0] / n
		var running := false
		for d: Dictionary in drains:
			if at.x >= d.lo.x and at.x <= d.hi.x and at.z >= d.lo.z and at.z <= d.hi.z and at.y <= d.hi.y:
				running = true
		_audio.loop(&"water_stream" if running else &"water_lap", vpos(at + Vector3(0, 1, 0)), -8.0, 9.0)


## Footsteps from what is underfoot: a stride's length of walking on the floor is one step.
func _footsteps(delta: float) -> void:
	var on_floor := _walker.is_on_floor()
	var surface := _underfoot()
	if on_floor and not _was_floor and _fall < -2.5:
		_audio.land(surface)
		_stride = 0.0
	_was_floor = on_floor
	_fall = _walker.velocity.y
	if not on_floor:
		return
	var speed := Vector2(_walker.velocity.x, _walker.velocity.z).length()
	if speed < 0.2:
		_stride = 0.45            # the next step comes soon after setting off
		return
	_stride += speed * delta
	var length := 0.5 if _crouched else (0.85 if speed > 4.0 else 0.62)
	if _stride >= length:
		_stride = 0.0
		_audio.step(surface, -12.0 if _crouched else (1.5 if speed > 4.0 else -2.0))


func _underfoot() -> StringName:
	var cfg := _ensure_scene_config()
	var v := Vector3i(((_walker.global_position / cfg.voxel_scale) - cfg.voxel_offset + Vector3(0, -0.5, 0)).floor())
	var id := builder.volume.get_voxel(v.x, v.y, v.z)
	if id == 0:
		id = builder.volume.get_voxel(v.x, v.y - 1, v.z)
	if id in _silt:
		return &"water"
	match builder.pal.surface_of(id):
		VoxelPalette.Surface.WOOD, VoxelPalette.Surface.CLOTH:
			return &"wood"
		VoxelPalette.Surface.SOIL, VoxelPalette.Surface.MUD, VoxelPalette.Surface.GRASS, VoxelPalette.Surface.LEAF:
			return &"dirt"
	return &"stone"


## Where the camera listener sits (the free camera, or the walker's head).
func player_position() -> Vector3:
	return _cam.global_position


## The inn's patrons (DungeonInn._patrons).
func _build_patrons() -> void:
	for spot: Dictionary in builder.anchors.get("patrons", []):
		var pb := PatronBuilder.new(spot.recipe)
		pb.build()
		_place_npc(pb.parts(), spot)
	for spot: Dictionary in builder.anchors.get("skeletons", []):
		var sk := SkeletonBuilder.new(spot.pose)
		sk.build()
		_place_npc(sk.parts(), spot)


func _place_npc(parts: Dictionary, spot: Dictionary) -> void:
	if spot.is_empty() or not spot.has("pos"):
		return
	var npc := VoxelNpc.new()
	npc.setup(parts, _mat_voxel, _mat_glow)
	npc.position = vpos(spot.pos)
	npc.rotation.y = spot.yaw
	add_child(npc)
	if _audio != null:
		npc.noise.connect(_audio.play)
		if npc.voice != &"":
			_audio.loop(npc.voice, npc.position + Vector3(0, 1.1, 0), -4.0, 9.0)


func _build_walker() -> void:
	var cfg := _ensure_scene_config()
	_eye = cfg.eye_height_m()
	_walker = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = cfg.walker_radius_vox * cfg.voxel_scale
	cap.height = cfg.walker_height_vox * cfg.voxel_scale
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	_capsule = cap
	_capsule_node = cs
	_walker.add_child(cs)
	_walker.floor_snap_length = 7.0 * cfg.voxel_scale        # follows stair treads down
	_walker.floor_max_angle = deg_to_rad(50.0)
	add_child(_walker)


func _toggle_walk() -> void:
	var cfg := _ensure_scene_config()
	_walking = not _walking
	if _walking:
		var probe := dungeon_safe_spawn(_cam.global_position)
		if bool(probe["ok"]):
			_walker.global_position = probe["position"] as Vector3
		else:
			var q := PhysicsRayQueryParameters3D.create(_cam.global_position, _cam.global_position + Vector3.DOWN * 20.0, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			_walker.global_position = hit.position if hit else _cam.global_position - Vector3(0, cfg.eye_height_m(), 0)
		_walker.velocity = Vector3.ZERO
		_cam_y = _walker.global_position.y + _eye
		register_fall_net_body(_walker, _walker.global_position)
		notify_body_teleported(_walker, _walker.global_position)
		MouseCaptureOwner.gameplay(self, true)
	else:
		MouseCaptureOwner.gameplay(self, false)


func _walk(delta: float) -> void:
	var cfg := _ensure_scene_config()
	var dir := Vector3(
		Input.get_axis(&"move_left", &"move_right"), 0.0,
		Input.get_axis(&"move_forward", &"move_back"))
	dir = (Basis(Vector3.UP, _yaw) * dir).normalized()
	_crouch(Input.is_action_pressed(&"crouch"))
	var speed := cfg.crouch_speed if _crouched else (cfg.sprint_speed if Input.is_action_pressed(&"sprint") else cfg.walk_speed)
	_walker.velocity.x = dir.x * speed
	_walker.velocity.z = dir.z * speed
	if _walker.is_on_floor():
		if Input.is_action_pressed(&"jump") and not _crouched:
			_walker.velocity.y = cfg.jump_speed
	else:
		_walker.velocity.y = maxf(_walker.velocity.y - 9.8 * delta, -RigActor.MAX_FALL)
	# Step up onto stair treads and kerbs (up to 7 voxels) instead of stopping dead.
	var before := _walker.global_position
	_walker.move_and_slide()
	if _walker.is_on_wall() and dir != Vector3.ZERO:
		var reach := 7 if _walker.is_on_floor() else 22    # in the air: mantle up onto a ledge
		for h in range(4 if _walker.is_on_floor() else 8, reach + 1, 3 if _walker.is_on_floor() else 2):
			var up := Vector3(0, h * cfg.voxel_scale, 0)
			if _walker.test_move(Transform3D(Basis(), before), up):
				break
			if not _walker.test_move(Transform3D(Basis(), before + up), dir * maxf(speed * delta, 4.0 * cfg.voxel_scale)):
				_walker.global_position = before + up + dir * speed * delta
				if not _walker.is_on_floor():
					_walker.velocity.y = 0.0
				break
	# The eye glides over steps and mantles instead of snapping.
	var target := _walker.global_position.y + _eye
	_cam_y = target if absf(_cam_y - target) > 1.0 else lerpf(_cam_y, target, 1.0 - exp(-18.0 * delta))
	_cam.global_position = Vector3(_walker.global_position.x, _cam_y, _walker.global_position.z)
	_footsteps(delta)


## Crouch: the capsule halves and the eye drops; standing back up waits for headroom.
func _crouch(want: bool) -> void:
	var cfg := _ensure_scene_config()
	if want and not _crouched:
		_crouched = true
		_capsule.height = cfg.walker_crouch_height_vox * cfg.voxel_scale
		_capsule_node.position.y = _capsule.height * 0.5
	elif not want and _crouched:
		var delta_h := (cfg.walker_height_vox - cfg.walker_crouch_height_vox) * cfg.voxel_scale
		if _walker.test_move(_walker.global_transform, Vector3(0, delta_h, 0)):
			return
		_crouched = false
		_capsule.height = cfg.walker_height_vox * cfg.voxel_scale
		_capsule_node.position.y = _capsule.height * 0.5
	_eye = cfg.eye_crouch_m() if _crouched else cfg.eye_height_m()


# ---------- camera ----------

func _build_camera() -> void:
	var cfg := _ensure_scene_config()
	var fy := cfg.floor_y
	var gy := cfg.gallery_y
	var sh: Vector3i = builder.anchors.get("shaft", Vector3i(cfg.shaft_target.x, fy, cfg.shaft_target.y))
	if sh == Vector3i.ZERO:
		sh = Vector3i(cfg.shaft_target.x, fy, cfg.shaft_target.y)
	_views = {
		&"hall": [Vector3(392, fy + 56, 292), Vector3(250, fy + 30, 160)],
		&"reliquary": [Vector3(334, fy + 34, 248), Vector3(286, fy + 16, 188)],
		&"entrance": [Vector3(24, fy + 30, 264), Vector3(160, fy + 26, 264)],
		&"shaft": [Vector3(278, fy + 18, 290), Vector3(sh.x, fy + 110, sh.z)],
		&"gallery": [Vector3(388, gy + 26, 112), Vector3(260, fy + 12, 240)],
		&"cavein": [Vector3(276, fy + 34, 302), Vector3(276, fy + 18, 362)],
		&"tunnel": [Vector3(150, fy + 34, 266), Vector3(20, fy + 24, 262)],
		&"stairs": [Vector3(232, fy + 40, 250), Vector3(176, fy + 50, 150)],
		&"shopsign": [Vector3(352, fy + 40, 300), Vector3(398, fy + 48, 236)],
		&"room1": [Vector3(192, fy + 86, 579), Vector3(150, fy + 66, 640)],
		&"room2": [Vector3(213, fy + 96, 580), Vector3(246, fy + 64, 640)],
		&"room3": [Vector3(340, fy + 94, 580), Vector3(300, fy + 64, 640)],
		&"prison": [Vector3(514, fy + 30, 400), Vector3(514, fy + 18, 560)],
		&"prisoner": [Vector3(520, fy + 26, 550), Vector3(480, fy + 22, 558)],
		&"cellar": [Vector3(342, 38, 410), Vector3(326, 14, 470)],
		&"highroute": [Vector3(392, fy + 100, 118), Vector3(330, fy + 84, 250)],
		&"drain": [Vector3(516, 30, 420), Vector3(516, 16, 560)],
		&"interrogation": [Vector3(476, fy + 40, 610), Vector3(530, fy + 8, 650)],
		&"crawl": [Vector3(290, fy + 40, 312), Vector3(293, fy + 8, 340)],
		&"servants": [Vector3(372, 130, 676), Vector3(372, 88, 612)],
		&"shopdoor": [Vector3(372, fy + 34, 252), Vector3(430, fy + 14, 270)],
		&"approach": [Vector3(366, fy + 34, 262), Vector3(365, fy + 20, 300)],
		&"highstair": [Vector3(448, fy + 118, 334), Vector3(448, fy + 66, 396)],
		&"b2east": [Vector3(360, fy + 30, 352), Vector3(392, fy + 8, 378)],
		&"burrow": [Vector3(391, fy + 12, 384), Vector3(389, fy + 8, 430)],
		&"caveburrow": [Vector3(292, fy + 26, 302), Vector3(294, fy + 6, 322)],
		&"interro2": [Vector3(514, fy + 40, 608), Vector3(514, fy + 4, 640)],
		&"highmouth": [Vector3(340, fy + 104, 250), Vector3(400, fy + 108, 276)],
		&"gwindow": [Vector3(250, fy + 96, 128), Vector3(242, fy + 84, 92)],
		&"priest": [Vector3(341, fy + 29, 41), Vector3(355, fy + 26, 37.5)],
		&"apsewide": [Vector3(300, fy + 30, 53), Vector3(380, fy + 50, 53)],
		&"ratcell": [Vector3(566, 70, 466), Vector3(592, 48, 466)],
		&"bugcrypt": [Vector3(250, 22, 40), Vector3(262, 8, 30)],
		&"roost": [Vector3(262, 150, 70), Vector3(232, 186, 44)],
		&"drip": [Vector3(282, 22, 54), Vector3(295, 10, 40)],
		&"bones": [Vector3(282, 26, 52), Vector3(276, 14, 34)],
		&"tavern": [Vector3(300, 84, 400), Vector3(220, 52, 470)],
		&"dice": [Vector3(282, 74, 418), Vector3(262, 60, 430)],
		&"hearthside": [Vector3(196, 74, 470), Vector3(158, 60, 458)],
		&"cellar2": [Vector3(314, 30, 524), Vector3(340, 12, 450)],
		&"hatchtop": [Vector3(327, fy + 30, 526), Vector3(327, fy - 6, 486)],
		&"servants2": [Vector3(372, 100, 618), Vector3(372, 50, 562)],
		&"chapel": [Vector3(208, fy + 44, 53), Vector3(370, fy + 22, 53)],
		&"altar": [Vector3(328, fy + 36, 66), Vector3(376, fy + 26, 53)],
		&"chapelside": [Vector3(275, fy + 30, 138), Vector3(275, fy + 14, 92)],
		&"triforium": [Vector3(300, fy + 22, 46), Vector3(262, fy + 74, 82)],
		&"crypt": [Vector3(352, 34, 53), Vector3(212, 14, 53)],
		&"anchorite": [Vector3(334, fy + 128, 9), Vector3(356, fy + 110, 22)],
		&"channel": [Vector3(300, 30, 200), Vector3(300, 12, 100)],
		&"guard": [Vector3(414, fy + 38, 342), Vector3(540, fy + 6, 372)],
		&"inn": [Vector3(300, fy + 66, 410), Vector3(200, fy + 30, 520)],
		&"bar": [Vector3(270, fy + 28, 470), Vector3(324, fy + 26, 460)],
		&"innhearth": [Vector3(196, fy + 32, 448), Vector3(124, fy + 22, 470)],
		&"balcony": [Vector3(196, fy + 84, 552), Vector3(250, fy + 72, 572)],
		&"shop": [Vector3(452, fy + 50, 290), Vector3(590, fy + 22, 214)],
		&"counter": [Vector3(522, fy + 30, 232), Vector3(557, fy + 30, 226)],
		&"hearth": [Vector3(530, fy + 34, 236), Vector3(484, fy + 16, 160)],
		&"hoard": [Vector3(536, fy + 40, 176), Vector3(596, fy + 20, 270)],
	}
	_dungeon_view_order.clear()
	for k: StringName in _views.keys():
		_dungeon_view_order.append(k)
	_dungeon_view_order.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))

	_cam = Camera3D.new()
	_cam.fov = cfg.camera_fov
	_cam.near = cfg.camera_near
	add_child(_cam)
	_cam.make_current()
	var view := &"hall"
	for a in OS.get_cmdline_user_args():
		if _views.has(StringName(a)):
			view = StringName(a)
	set_view(view)


func set_view(view: StringName) -> void:
	if not _views.has(view):
		return
	var v: Array = _views[view]
	var from := vpos(v[0])
	var to := vpos(v[1])
	var d := (to - from).normalized()
	_yaw = atan2(-d.x, -d.z)
	_pitch = asin(clampf(d.y, -1.0, 1.0))
	_cam.position = from
	var idx := _dungeon_view_order.find(view)
	if idx >= 0:
		_dungeon_view_idx = idx
	_apply_look()


func cycle_view(step: int) -> void:
	if _dungeon_view_order.is_empty():
		return
	_dungeon_view_idx = posmod(_dungeon_view_idx + step, _dungeon_view_order.size())
	set_view(_dungeon_view_order[_dungeon_view_idx])


func _apply_look() -> void:
	_cam.basis = Basis.from_euler(Vector3(_pitch, _yaw, 0.0))


## Registers ONLY canonical actions from data/input/actions.json via InputBinder (ZERO raw key tokens!).
static func _ensure_dungeon_actions() -> void:
	var missing_canonical := false
	for act: StringName in _DUNGEON_CANONICAL_ACTIONS:
		if not InputMap.has_action(act):
			missing_canonical = true
			break
	if not missing_canonical:
		return
	var ib := InputBinder.new(true)
	for act: StringName in _DUNGEON_CANONICAL_ACTIONS:
		if InputMap.has_action(act):
			continue
		var def := ib.get_action_def(String(act))
		if def.is_empty():
			continue
		InputMap.add_action(act, InputBinder.DEFAULT_DEADZONE)
		for kt_v in (def.get("default_keys", []) as Array):
			var ev := InputBinder.key_token_to_event(String(kt_v))
			if ev != null:
				InputMap.action_add_event(act, ev)
		var gp_ev := InputBinder.gamepad_token_to_event(def.get("gamepad", null))
		if gp_ev != null:
			InputMap.action_add_event(act, gp_ev)


func _unhandled_input(event: InputEvent) -> void:
	if event == null:
		return
	if is_reliquary_open():
		if (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
				or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
				or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel")):
			action_close_reliquary()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
		return
	if is_hazards_panel_open():
		if (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
				or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
				or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel")):
			action_close_hazards_panel()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
		return
	if is_alchemy_alcove_open():
		if (InputMap.has_action(&"menu_back") and event.is_action_pressed(&"menu_back")) \
				or (InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) \
				or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel")):
			action_close_alchemy_alcove()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and (_look or _walking) and vault_hero == null:
		_yaw -= event.relative.x * 0.004
		_pitch = clampf(_pitch - event.relative.y * 0.004, -1.5, 1.5)
		_apply_look()
		return
	if not _walking and InputMap.has_action(&"block"):
		if event.is_action_pressed(&"block"):
			_look = true
			return
		if event.is_action_released(&"block"):
			_look = false
			return
	if _walking and InputMap.has_action(&"interact") and event.is_action_pressed(&"interact"):
		_use_vault_key()
	elif _walking and vault_hero != null and InputMap.has_action(&"swap_weapon") and event.is_action_pressed(&"swap_weapon"):
		action_cycle_vault_weapon(1)
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
	elif not _walking and InputMap.has_action(&"shove") and event.is_action_pressed(&"shove"):
		_use_vault_key()
	elif vault_player_mode and InputMap.has_action(&"toggle_help") and event.is_action_pressed(&"toggle_help"):
		vault_player_hud.toggle_help()
	elif vault_player_mode and not _vault_dev_shortcuts:
		return       # the free-fly camera, F12 and the quick views are developer tools in a player's session
	elif InputMap.has_action(&"debug_freecam_toggle") and event.is_action_pressed(&"debug_freecam_toggle"):
		_toggle_walk()
	elif _walking and not vault_player_mode and ((InputMap.has_action(&"pause") and event.is_action_pressed(&"pause")) or (InputMap.has_action(&"ui_cancel") and event.is_action_pressed(&"ui_cancel"))):
		_toggle_walk()
	elif InputMap.has_action(&"debug_time_step_forward") and event.is_action_pressed(&"debug_time_step_forward"):
		if _walking:
			_toggle_walk()
		cycle_view(1)
	elif InputMap.has_action(&"debug_time_step_back") and event.is_action_pressed(&"debug_time_step_back"):
		if _walking:
			_toggle_walk()
		cycle_view(-1)
	else:
		for entry: Array in _DUNGEON_QUICK_VIEW_ACTIONS:
			var act_name: StringName = entry[0]
			if InputMap.has_action(act_name) and event.is_action_pressed(act_name):
				if _walking:
					_toggle_walk()
				set_view(entry[1] as StringName)
				return


## InteriorView on the vault's own voxels (scenes lane, round eight; combat-feel mounts the view). The vault keeps its
## own material; while a view is set its cut (the view's `cut`, hero and foe) drives the voxel shader's CanopyFade test
## (shaders/canopy_cut.gdshaderinc, the same sum and grain as world/interior_cut.gdshader, at the interior's 0.45-0.75 m
## radius), so walls and posts between the lens and the fight drop out. With no view, canopy_cut stays 0: the shader
## and every parameter are as before, so the vault looks exactly as it did.
const INTERIOR_CUT_RADIUS := Vector2(0.45, 0.75)
const VAULT_GLOW_SHADER := preload("res://scenes/dungeon/vault_glow_cut.gdshader")
var _iview: InteriorView = null


## Combat-feel's mount calls this with its view on the way in, and with null on the way out.
func use_interior_view(v: InteriorView) -> void:
	_iview = v
	if v != null:
		v.material()                 # (the view writes its hero and foe into its material: make sure there is one)
	_sync_interior_cut()


## The view in force: the one given to use_interior_view, else the one combat-feel's mount set on the hero's
## controller (PlayerController.interior, vault_fight.gd `_mount_feel`), so the mount needs no call into this file.
func interior_view_in_use() -> InteriorView:
	if _iview != null:
		return _iview
	if vault_hero_pc != null and is_instance_valid(vault_hero_pc):
		return vault_hero_pc.interior
	return null


func _sync_interior_cut() -> void:
	if _mat_voxel == null:
		return
	var v := interior_view_in_use()
	var cut := 0.0
	if v != null:
		v.material()                 # (the view writes its hero and foe only into a material it has made)
		cut = v.cut
	var mats: Array[ShaderMaterial] = [_mat_voxel]
	if _mat_glow != null and _mat_glow.shader == VAULT_GLOW_SHADER:
		mats.append(_mat_glow)
	if cut <= 0.0:
		for m: ShaderMaterial in mats:
			var now: Variant = m.get_shader_parameter(&"canopy_cut")
			if now != null and float(now) != 0.0:
				m.set_shader_parameter(&"canopy_cut", 0.0)
		return
	var vm := v.material()
	var hero_v: Variant = vm.get_shader_parameter(&"hero")
	var foe_v: Variant = vm.get_shader_parameter(&"foe")
	var hero: Vector3 = hero_v if hero_v is Vector3 else Vector3.ZERO
	var foe: Vector3 = foe_v if foe_v is Vector3 else hero + Vector3(0, 1, 0)
	for m: ShaderMaterial in mats:
		m.set_shader_parameter(&"canopy_cut", cut)
		m.set_shader_parameter(&"canopy_hero", hero + Vector3(0.0, 1.0, 0.0))
		m.set_shader_parameter(&"canopy_foes", PackedVector4Array([Vector4(foe.x, foe.y, foe.z, 1.0), Vector4(), Vector4(), Vector4()]))
		m.set_shader_parameter(&"canopy_radius", INTERIOR_CUT_RADIUS)
		# Nothing at or below the hero's feet is cut (the interior's 0.15 m): measured from the voxels' own origin.
		m.set_shader_parameter(&"canopy_trunk_m", hero.y - global_position.y + 0.15)


## A foe is awake and close, or the Warden is at him (however far off, and until he has stood up from his knee), or he lies
## struck down: nothing in the vault offers itself for use, and E uses nothing.
func foe_on_him() -> bool:
	if vault_fight == null or not is_instance_valid(vault_fight):
		return false
	if vault_hero != null and is_instance_valid(vault_hero) and vault_hero.is_down():
		return true
	return vault_fight.foe_near(VaultFight.ENGAGED_M) or (vault_fight.warden != null and vault_fight.warden.holds_the_hall())


## What the kneeling Warden offers him, when he stands before it ("" otherwise).
func _warden_words() -> String:
	if vault_fight == null or not is_instance_valid(vault_fight) or vault_fight.warden == null:
		return ""
	return vault_fight.warden.offer_words(local_slot)


func _process(delta: float) -> void:
	_sync_interior_cut()
	var hud_blocked := is_reliquary_open() or is_hazards_panel_open() or is_alchemy_alcove_open() \
		or (vault_hud != null and is_instance_valid(vault_hud) and vault_hud.is_any_modal_open())
	var pause_open := vault_pause != null and is_instance_valid(vault_pause) and vault_pause.visible
	var any_vault_modal := hud_blocked or pause_open
	if vault_hero_pc != null and is_instance_valid(vault_hero_pc):
		if any_vault_modal:
			_vault_modal_blocked = true
			vault_hero_pc.input_enabled = false
		elif _vault_modal_blocked:
			_vault_modal_blocked = false
			vault_hero_pc.input_enabled = true
	_update_player_hud(delta, hud_blocked)
	if is_reliquary_open() or is_hazards_panel_open() or is_alchemy_alcove_open():
		return
	if vault_hud != null and is_instance_valid(vault_hud) and vault_hud.is_any_modal_open():
		return
	var prompt_pos := _walker.global_position if (_walking and is_instance_valid(_walker)) else (_cam.global_position if is_instance_valid(_cam) else Vector3.ZERO)
	var use := _vault_use_kind()          # one of them speaks: the one the key would use
	if is_instance_valid(reliquary_bridge):
		reliquary_bridge.update_proximity_prompt(prompt_pos, _walking, use != &"altar")
	if is_instance_valid(hazards_warden):
		hazards_warden.update_proximity_prompt(prompt_pos, _walking, use != &"hazard")
	if is_instance_valid(alcove_sanctuary):
		alcove_sanctuary.update_proximity_prompt(prompt_pos, _walking, use != &"alcove")
	if _walking:
		if vault_hero != null:
			_vault_follow_hero()
		else:
			_walk(delta)
		if is_instance_valid(hazards_warden) and is_instance_valid(_walker):
			hazards_warden.check_step_hazards(_walker.global_position, local_slot)
		return
	var move := Vector3(
		Input.get_axis(&"move_left", &"move_right"),
		Input.get_axis(&"swap_weapon", &"interact"),
		Input.get_axis(&"move_forward", &"move_back"))
	if move != Vector3.ZERO:
		var speed := 6.0 if Input.is_action_pressed(&"sprint") else 2.0
		_cam.position += _cam.basis * move.normalized() * speed * delta
