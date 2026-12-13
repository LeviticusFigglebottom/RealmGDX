class_name LivingValley
extends Node3D
## Playable Entry Scene for Step 2 Integration — "The Living Valley" ("The Village Remembers").
## 100% canonical game/ modules: DataRoot, GameSession, SaveGame Format-3 (.rlmsav), CommandOps,
## ValleySurfaces, SwimController, NeedsSim, DungeonGrammar, M4StructureBuilder, QuestDirector,
## PlayerQuestLog, ChronicleBook, WorldlineView, NoticeFeed, NoticeToastBar, UiSkin.
##
## CLI automation flags (passed after `--`):
##   --check-boot               Verify Chronicle, ChronicleView, VoxelWorld, MatterSim, TerrainStreamer, VoxelNav (exit 0/1).
##   --test-sweep               Live-player tour across hamlet green -> market board -> tavern -> granary -> road -> dungeon threshold.
##   --nodata / nodata          Negative control: force missing data/ folder (exit 2, 0 SCRIPT ERROR).
##   seed=<int>                 Chronicle world seed (default 1).
##   year=<int>                 Chronicle jump-in year (default 2).
##   seconds=<int>              Minimum sweep soak in sim seconds at 60 Hz (default 30, min 5); tour runs until all 7 waypoints visited.
##   deed=<name>                Optional deed before sweep: none | burn_granary | deliver_grain | kill_bandit_captain.
##   legacy=1                   Negative control: omit collision in sweep (must fail!).

const _DataRoot = preload("res://core/data_root.gd")
const _ProcessPriority = preload("res://core/process_priority.gd")
const _ValleyHUD = preload("res://scenes/valley/valley_hud.gd")
const _ValleyPauseMenu = preload("res://scenes/valley/valley_pause_menu.gd")
const SWEEP_HARD_CAP_SECONDS := 90

@export var valley_seed := 1
@export var jump_in_year := 2
@export var local_slot := 0
## Optional quick-save path override (tests / tools); empty = user://realm_valley_quicksave.rlmsav.
@export var quick_save_base := ""

var session: ValleySession
var world: ValleyWorld
var player_actor: RigActor
var player_ctrl: PlayerController
var hud: _ValleyHUD
var pause_menu: _ValleyPauseMenu

var _hamlet_idx := 0
var _in_dungeon := false
var _last_deed := "burn_granary"
var _ready_done := false
var _hud_accum := 0.0

var _check_boot := false
var _sweep_mode := false
var _sweep_seconds := 30
var _sweep_deed := "none"
var _control_nodata := false
var _control_legacy := false


func is_automated_mode() -> bool:
	return _check_boot or _sweep_mode


func current_camera_label() -> String:
	if player_ctrl != null and player_ctrl.view == &"tp":
		return "3rd Person"
	return "1st Person"


func _parse_cli_args(args: PackedStringArray) -> void:
	for raw: String in args:
		var a := raw.strip_edges()
		if a == "--check-boot" or a == "check-boot":
			_check_boot = true
		elif a == "--test-sweep" or a == "test-sweep":
			_sweep_mode = true
		elif a == "--nodata" or a == "nodata":
			_control_nodata = true
		elif a == "--legacy" or a == "legacy" or a == "legacy=1":
			_control_legacy = true
		elif a.begins_with("seed=") or a.begins_with("--seed="):
			valley_seed = int(a.get_slice("=", 1))
		elif a.begins_with("year=") or a.begins_with("--year="):
			jump_in_year = int(a.get_slice("=", 1))
		elif a.begins_with("seconds=") or a.begins_with("--seconds="):
			_sweep_seconds = maxi(5, int(a.get_slice("=", 1)))
		elif a.begins_with("deed=") or a.begins_with("--deed="):
			_sweep_deed = a.get_slice("=", 1).strip_edges().to_lower()


func _check_startup_prereqs() -> String:
	if _control_nodata:
		_DataRoot.reset(OS.get_executable_path().get_base_dir().path_join("__missing_valley_data__"))
	var data_err := _DataRoot.missing_error()
	if data_err != "":
		return data_err
	for cname: String in ["Chronicle", "ChronicleView", "VoxelWorld", "MatterSim", "TerrainStreamer", "VoxelNav", "VoxelVolume", "VoxelLiquid"]:
		if not ClassDB.class_exists(cname):
			return "REALM Living Valley: native GDExtension class '%s' failed to load (check bin/*.dll)." % cname
	return ""


func _fail_fast(msg: String, exit_code := 2) -> void:
	printerr(msg)
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	get_tree().quit(exit_code)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_parse_cli_args(args)

	var prereq_err := _check_startup_prereqs()
	if prereq_err != "":
		_fail_fast(prereq_err, 2)
		return

	if _check_boot:
		_run_boot_check()
		return

	_ProcessPriority.raise(args)
	if _sweep_mode:
		AudioServer.set_bus_mute(0, true)

	session = ValleySession.new()
	var boot_res := session.boot({
		preset = "old_empire",
		seed = valley_seed,
		jump_in_year = jump_in_year,
		player_slots = [local_slot],
	})
	if not bool(boot_res.get("ok", false)):
		_fail_fast("REALM Living Valley: session boot failed: " + String(boot_res.get("error", "")), 1)
		return

	if _sweep_mode and _sweep_deed != "none" and _sweep_deed != "":
		session.perform_deed(local_slot, _sweep_deed, {advance_days = 3})

	world = ValleyWorld.new()
	add_child(world)
	world.build_valley(session, _hamlet_idx, {
		build_visuals = DisplayServer.get_name() != "headless",
		enable_streamer = not _sweep_mode or DisplayServer.get_name() != "headless",
		legacy_no_collision = _control_legacy,
		build_dungeon = true,
	})

	_spawn_local_player()

	if DisplayServer.get_name() != "headless":
		hud = _ValleyHUD.new()
		hud.active_slot = local_slot
		add_child(hud)
		hud.bind_notice_feed(session.notice_feed, local_slot)
		pause_menu = _ValleyPauseMenu.new()
		pause_menu.scene = self
		add_child(pause_menu)
		hud.refresh(session, world, current_camera_label(), _in_dungeon)

	_ready_done = true
	if _sweep_mode:
		_run_test_sweep.call_deferred()
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _run_boot_check() -> void:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	var v: Object = ch.call(&"view") if ch != null else null
	var vw := VoxelWorld.new()
	var ms := MatterSim.new()
	var ts := TerrainStreamer.new()
	var nav := VoxelNav.new()
	var vol := VoxelVolume.new()
	var liq := VoxelLiquid.new()
	var ok := ch != null and v != null and vw != null and ms != null and ts != null and nav != null and vol != null and liq != null
	print("VALLEY_BOOT_CHECK %s data=%s chronicle=%s view=%s voxel_world=%s matter=%s streamer=%s nav=%s" % [
		"PASS" if ok else "FAIL", _DataRoot.dir(),
		"ok" if ch != null else "missing",
		"ok" if v != null else "missing",
		"ok" if vw != null else "missing",
		"ok" if ms != null else "missing",
		"ok" if ts != null else "missing",
		"ok" if nav != null else "missing",
	])
	get_tree().quit(0 if ok else 1)


func _spawn_local_player() -> void:
	if player_ctrl != null and is_instance_valid(player_ctrl):
		player_ctrl.queue_free()
	if player_actor != null and is_instance_valid(player_actor):
		if world != null:
			world.remove_player_body(player_actor)
		player_actor.queue_free()
	var sp: Vector3i = world.anchors.spawn_road
	var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y) + 0.35, float(sp.z) + 0.5))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	var glow := StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo = true
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	player_actor = RigWorld.spawn_actor(world, spawn_w, PI, mat, glow, RigParts.villager(), &"", 1001 + local_slot)
	player_actor.slot = local_slot
	world.add_player_body(player_actor)

	player_ctrl = PlayerController.new()
	player_ctrl.cameras = DisplayServer.get_name() != "headless"
	add_child(player_ctrl)
	player_ctrl.attach(player_actor, null, local_slot)


func _process(dt: float) -> void:
	if not _ready_done or session == null or world == null:
		return
	if player_actor != null and is_instance_valid(player_actor):
		var sst: Dictionary = session.swim.state_of(local_slot)
		var hearth_w := world.world_pos(Vector3(ValleyWorld.SWIM_HEARTH_VOX))
		var near_h := (not _in_dungeon) and player_actor.global_position.distance_to(hearth_w) < 4.5
		session.needs.tick_slot(local_slot, dt, {
			in_water = bool(sst.get("in_water", false)),
			submersion = float(sst.get("submersion", 0.0)),
			ambient_temp_c = 8.0 if _in_dungeon else 10.0,
			near_hearth = near_h,
			hearth_strength = 1.5 if near_h else 0.0,
		})
	world.pump_streamer(1, 2000)
	_hud_accum += dt
	if _hud_accum >= 0.25 and hud != null:
		_hud_accum = 0.0
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func toggle_camera_view() -> void:
	if player_ctrl != null:
		player_ctrl.toggle_view()
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func _set_overlay_mouse(open_state: bool) -> void:
	if player_ctrl != null:
		player_ctrl.input_enabled = not open_state
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open_state else Input.MOUSE_MODE_CAPTURED


func action_toggle_book() -> void:
	if hud != null:
		_set_overlay_mouse(hud.toggle_chronicle_book(session))


func action_toggle_worldline() -> void:
	if hud != null:
		_set_overlay_mouse(hud.toggle_worldline(session, _last_deed))


func action_toggle_map() -> void:
	if hud != null:
		_set_overlay_mouse(hud.toggle_local_map(session))


func action_perform_deed(deed_kind: String) -> void:
	_last_deed = deed_kind
	var res := session.perform_deed(local_slot, deed_kind, {advance_days = 3})
	if bool(res.get("ok", false)):
		world.apply_deed_voxel_update(deed_kind)
		if hud != null:
			hud.poll_notices(int(session.chronicle.call(&"get_tick")) * 1000)
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			hud.show_toast("Deed Applied: %s — Prices, Chronicle, Map & Voxels updated!" % deed_kind.replace("_", " ").capitalize())
	elif hud != null:
		hud.show_toast("Deed skipped: " + String(res.get("error", "")))


func action_toggle_dungeon() -> void:
	if player_actor == null or world == null:
		return
	_in_dungeon = not _in_dungeon
	if _in_dungeon:
		world.teleport_player(player_actor, world.dungeon_entrance_world())
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			hud.show_toast("Entered Hollowbone Barrow (Flooded Reliquary Dungeon)")
	else:
		var p := world.world_pos(Vector3(world.anchors.dungeon_portal))
		world.teleport_player(player_actor, p + Vector3(-1.5, 0.3, 0.0))
		if hud != null:
			hud.refresh(session, world, current_camera_label(), _in_dungeon)
			hud.show_toast("Returned to %s Valley Hamlet" % session.settlement_name())


func action_cycle_hamlet() -> void:
	_hamlet_idx = (_hamlet_idx + 1) % session.valley_map.hamlets.size()
	var h: Dictionary = session.valley_map.hamlets[_hamlet_idx]
	session.active_settlement_id = int(h["settlement_id"])
	var arrival_items := session.arrive_at_settlement(local_slot, session.active_settlement_id)
	session.sync_all()
	_rebuild_world_for_hamlet(_hamlet_idx)
	if hud != null:
		if not arrival_items.is_empty():
			hud.show_arrival_digest(arrival_items, String(h["name"]), String(h.get("culture", "hearthfolk")))
		hud.show_toast("Travelled to %s (%s)" % [String(h["name"]), String(h["biome"])])


func _rebuild_world_for_hamlet(idx: int) -> void:
	_hamlet_idx = idx
	_in_dungeon = false
	world.build_valley(session, _hamlet_idx, {
		build_visuals = DisplayServer.get_name() != "headless",
		enable_streamer = true,
		build_dungeon = true,
	})
	_spawn_local_player()
	if hud != null:
		hud.refresh(session, world, current_camera_label(), _in_dungeon)


func hamlet_index_for(settlement_id: int) -> int:
	for i in session.valley_map.hamlets.size():
		if int(session.valley_map.hamlets[i]["settlement_id"]) == settlement_id:
			return i
	return -1


func action_context_interact() -> void:
	if player_actor == null or world == null:
		return
	var pos := player_actor.global_position
	var tavern_w := world.world_pos(Vector3(world.anchors.tavern_door))
	var smithy_w := world.world_pos(Vector3(world.anchors.smithy_yard))
	var portal_w := world.world_pos(Vector3(world.anchors.dungeon_portal))
	if pos.distance_to(portal_w) < 6.0 or _in_dungeon:
		action_toggle_dungeon()
	elif pos.distance_to(tavern_w) < 8.0:
		session.surfaces.submit(local_slot, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
		session.surfaces.submit(local_slot, &"rest", {kind = &"sleep", hours = 8})
		session.surfaces.flush()
		if hud != null:
			hud.show_toast("Rented Tavern Room & Rested 8h — Warm, Dry & Restored!")
	elif pos.distance_to(smithy_w) < 8.0:
		session.surfaces.submit(local_slot, &"day_labour", {workplace = &"smithy"})
		session.surfaces.flush()
		if hud != null:
			hud.show_toast("Worked a Smithy Shift (+24 cp, tools_weapons supplied to market)")
	else:
		session.surfaces.submit(local_slot, &"buy", {source = &"market", good = &"grain", qty = 1})
		session.surfaces.flush()
		if hud != null:
			hud.show_toast("Bought 1 Grain at live Chronicle price (%d cp)" % session.surfaces.buy_price(&"grain"))


func quick_save_path() -> String:
	if quick_save_base != "":
		return ValleySession.normalize_save_path(quick_save_base)
	return ProjectSettings.globalize_path("user://realm_valley_quicksave.rlmsav")


func action_quick_save(quiet := false) -> Dictionary:
	var res := session.save_valley(quick_save_path(), session.last_voxel_state_summary, {save_kind = SaveGame.SAVE_KIND_QUICK})
	if not bool(res.get("ok", false)) and not quiet:
		push_warning("REALM Living Valley: quick save failed: " + String(res.get("error", "")))
	if hud != null:
		hud.show_toast("Quick Saved (.rlmsav v%d, hash %s)" % [
			int(res.get("format_version", 3)),
			String(res.get("chronicle_state_hash", "")).substr(0, 12),
		] if bool(res.get("ok", false)) else "Save failed: " + String(res.get("error", "")))
	return res


func action_quick_load(quiet := false) -> Dictionary:
	var res := session.load_valley(quick_save_path())
	if bool(res.get("ok", false)):
		var idx := hamlet_index_for(session.active_settlement_id)
		if idx < 0:
			idx = clampi(_hamlet_idx, 0, session.valley_map.hamlets.size() - 1)
			session.active_settlement_id = int(session.valley_map.hamlets[idx]["settlement_id"])
		session.slot_locations[local_slot] = session.active_settlement_id
		if hud != null:
			hud.bind_notice_feed(session.notice_feed, local_slot)
		_rebuild_world_for_hamlet(idx)
		if hud != null:
			hud.show_toast("Loaded (.rlmsav v%d, hash %s)" % [
				int(res.get("format_version", 3)),
				String(res.get("chronicle_state_hash", "")).substr(0, 12),
			])
	else:
		if not quiet:
			push_warning("REALM Living Valley: quick load failed: " + String(res.get("error", "")))
		if hud != null:
			hud.show_toast("Load failed: " + String(res.get("error", "")))
	return res


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_done or is_automated_mode() or not (event is InputEventKey):
		return
	if pause_menu != null and pause_menu.visible:
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	match ke.keycode:
		KEY_B: action_toggle_book()
		KEY_W:
			if hud != null and hud.is_any_overlay_open():
				return
			if ke.ctrl_pressed or ke.shift_pressed:
				action_toggle_worldline()
			else:
				return
		KEY_F8: action_toggle_worldline()
		KEY_M: action_toggle_map()
		KEY_E: action_context_interact()
		KEY_F1: action_perform_deed("burn_granary")
		KEY_F2: action_perform_deed("deliver_grain")
		KEY_F3: action_perform_deed("kill_bandit_captain")
		KEY_F4: action_toggle_dungeon()
		KEY_F5: action_cycle_hamlet()
		KEY_F6: action_quick_save()
		KEY_F9: action_quick_load()
		KEY_H:
			if hud != null:
				hud.show_hints = not hud.show_hints
				hud.refresh(session, world, current_camera_label(), _in_dungeon)
		_:
			return
	get_viewport().set_input_as_handled()


# ================================================================== Automated `--test-sweep` Tour

func _run_test_sweep() -> void:
	for _s in 6:
		await get_tree().physics_frame

	var waypoints: Array[Dictionary] = [
		{name = "green_centre", pos = world.world_pos(Vector3(world.anchors.green_centre))},
		{name = "market_board", pos = world.world_pos(Vector3(world.anchors.market_board))},
		{name = "tavern_door", pos = world.world_pos(Vector3(world.anchors.tavern_door))},
		{name = "granary_yard", pos = world.world_pos(Vector3(world.anchors.granary_yard))},
		{name = "caravan_road", pos = world.world_pos(Vector3(484.0, float(ValleyWorld.GROUND_Y + 1), 384.0))},
		{name = "east_lane_south", pos = world.world_pos(Vector3(484.0, float(ValleyWorld.GROUND_Y + 1), 664.0))},
		{name = "dungeon_portal", pos = world.world_pos(Vector3(world.anchors.dungeon_portal))},
	]

	var total_frames := _sweep_seconds * 60
	var hard_cap_frames := maxi(total_frames, SWEEP_HARD_CAP_SECONDS * 60)
	var falls := 0
	var uncovered := 0
	var nan_pos := 0
	var wp_i := 0
	var visited: Array[String] = []
	var space := world.get_world_3d().direct_space_state
	var dist_m := 0.0
	var prev_pos := player_actor.global_position

	var f := 0
	while f < total_frames or (wp_i < waypoints.size() and f < hard_cap_frames):
		f += 1
		var pos := player_actor.global_position
		if not pos.is_finite():
			nan_pos += 1
		else:
			var step_d := Vector2(pos.x - prev_pos.x, pos.z - prev_pos.z).length()
			if step_d < 4.0:
				dist_m += step_d
			prev_pos = pos
			if world.out_of_world(pos) != "" or pos.y < world.kill_y:
				falls += 1
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(pos.x, pos.y + 1.5, pos.z), Vector3(pos.x, world.kill_y - 4.0, pos.z), 1))
			if hit.is_empty():
				uncovered += 1

		if wp_i < waypoints.size() and pos.is_finite():
			var tgt: Vector3 = waypoints[wp_i]["pos"]
			var to := Vector2(tgt.x - pos.x, tgt.z - pos.z)
			if to.length() < 1.35:
				visited.append(String(waypoints[wp_i]["name"]))
				wp_i += 1
			else:
				var dir := to.normalized()
				var yaw := atan2(dir.x, dir.y)
				player_actor.command(&"move", {dir = Vector3(dir.x, 0.0, dir.y), speed = 5.4, sprint = true, yaw = yaw})
		else:
			player_actor.command(&"move", {dir = Vector3.ZERO, speed = 0.0, sprint = false, yaw = player_actor.face_yaw})
		await get_tree().physics_frame

	var pass_ok := falls == 0 and world.respawns == 0 and uncovered == 0 and nan_pos == 0 and visited.size() == waypoints.size()
	print("VALLEY_SWEEP %s deed=%s visited=%d/%d dist_m=%.1f falls=%d respawns=%d uncovered=%d nan=%d frames=%d hash=%s" % [
		"PASS" if pass_ok else "FAIL", _sweep_deed, visited.size(), waypoints.size(), dist_m,
		falls, world.respawns, uncovered, nan_pos, f, String(session.chronicle.call(&"state_hash")).substr(0, 12),
	])
	get_tree().quit(0 if pass_ok else 1)
