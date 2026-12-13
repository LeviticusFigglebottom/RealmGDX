extends SceneTree
## Wave 9A Belorgard Hamlet Seasonal Fairground, Town Crier & Archery Butts —
## Forward+ Vulkan MSAA 4x 1920x1080 Showcase Capture.
##
## Renders a sunlit 1920x1080 Forward+ Vulkan MSAA 4x PNG (outside repo by default):
##   C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave9a_hamlet_fair_life_showcase.png
##
## Framing:
##   - Left / Center 3D Viewport: Sunlit Belorgard Hamlet village green showcasing the grounded
##     Archery Butts (straw boss, painted concentric bullseye rings, planted arrows, quiver rack,
##     yew bow stand & chalk score-slate), the pacing Town Crier in crimson-and-ochre tabard with
##     brass hand-bell beside the Proclamation Post & Harvest Charity Box, overhead colorful matte
##     cloth fairground bunting strung between oak poles, and the grounded Courtyard Goose &
##     Village Hound patrolling the green amidst Belorgard's timber cottages and upland pines.
##   - Right Docked Overlay: Upright Hearthfolk `UiSkin` Archery Butts Fairground Shoot overlay
##     with live `ArcheryMilitiaSim` ballistics, round score, Marksman Ribbon count, Shire Levy
##     readiness, verified `wpn_ranged_release` SFX receipt, and 4 interactive action buttons.
##
## Run windowed (Forward+ Vulkan GPU, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/wave9_hamlet_events/capture_wave9_hamlet_events_showcase.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const DEFAULT_OUT_PNG := "C:/Users/Aaron/AppData/Local/Temp/realm_ag/wave_post2/renders/wave9a_hamlet_fair_life_showcase.png"
const CAP_W := 1920
const CAP_H := 1080

var _temp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
		root.msaa_2d = Viewport.MSAA_4X
	call_deferred(&"_run")


func _frames(n: int = 4) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int = 4) -> void:
	for _i in n:
		await process_frame


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_cap_wave9a_hamlet_%s_%d" % [tag, OS.get_process_id()])
	if DirAccess.dir_exists_absolute(path):
		_rm_tree(path)
	DirAccess.make_dir_recursive_absolute(path)
	_temp_dirs.append(path)
	return path


static func _rm_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _resolve_out_path() -> String:
	for raw: String in OS.get_cmdline_user_args():
		var a := raw.strip_edges()
		if a.begins_with("out=") or a.begins_with("--out="):
			var p := a.substr(a.find("=") + 1).strip_edges()
			if p != "":
				return p
	return DEFAULT_OUT_PNG


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_wave9_hamlet_events_showcase: failed to load launcher.tscn")
		quit(1)
		return

	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(4)

	var res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_HAMLET,
		"seed": 1,
		"preset": "old_empire",
		"slot": 0,
		"build_visual_meshes": true,
	})
	if not bool(res.get("ok", false)):
		printerr("capture_wave9_hamlet_events_showcase: failed to launch Belorgard Hamlet: %s" % str(res))
		quit(1)
		return

	await _frames(10)
	await _render_frames(10)

	var hamlet: HamletDemo = launcher.active_world as HamletDemo
	if hamlet == null or hamlet.hamlet_events == null:
		printerr("capture_wave9_hamlet_events_showcase: HamletDemo or hamlet_events missing")
		quit(1)
		return

	# Crisp sunny afternoon light & lively Market Green villagers
	hamlet.live_clock = false
	hamlet.set_day_time(0.36)
	if hamlet.player_ctrl != null:
		hamlet.player_ctrl.input_enabled = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	# Suppress onboarding/toast clutter for clean museum-grade showcase
	if hamlet.world_hud != null:
		if hamlet.world_hud.onboarding_overlay != null:
			hamlet.world_hud.onboarding_overlay.set_suppressed_reason(&"showcase_capture", true)
		if hamlet.world_hud.notice_toast_bar != null:
			hamlet.world_hud.notice_toast_bar.set_suppressed(true)
	if hamlet.caption_strip != null:
		hamlet.caption_strip.clear_captions()
		hamlet.caption_strip.set_suppressed(true)
		hamlet.caption_strip.visible = false

	var events := hamlet.hamlet_events

	# Step deterministic locomotion so Crier is mid-proclamation ringing bell & fauna are clearly spaced
	for _s in 48:
		events.tick_events(0.05)

	# Run authentic Town Crier & Archery Butts interactions (1 finished ribbon round + 2 arrows in round 2!)
	events.perform_event_action(0, "village_crier", "hear_proclamation")
	events.perform_event_action(0, "village_crier", "donate_charity")
	events.perform_event_action(0, "archery_butts", "enter_fair_shoot")
	events.perform_event_action(0, "archery_butts", "loose_steady_arrow")
	events.perform_event_action(0, "archery_butts", "loose_snap_arrow")
	events.perform_event_action(0, "archery_butts", "loose_steady_arrow")
	events.perform_event_action(0, "archery_butts", "claim_ribbon_purse")
	# Start Round 2 and loose 2 arrows so fresh golden-fletched arrows stick in the straw boss!
	hamlet.action_open_hamlet_event("archery_butts", 0)
	events.perform_event_action(0, "archery_butts", "enter_fair_shoot")
	events.perform_event_action(0, "archery_butts", "loose_steady_arrow")
	events.perform_event_action(0, "archery_butts", "loose_snap_arrow")

	var pos_map := hamlet.get_hamlet_event_positions()
	var p_butts: Vector3 = pos_map["archery_butts"] as Vector3
	var p_crier: Vector3 = pos_map["village_crier"] as Vector3
	var p_goose: Vector3 = pos_map["courtyard_goose"] as Vector3
	var p_hound: Vector3 = pos_map["village_hound"] as Vector3
	var butts_rec := events.get_event("archery_butts")
	var butts_yaw := float(butts_rec.get("yaw", 0.0))
	var butts_fwd := Vector3(sin(butts_yaw), 0.0, cos(butts_yaw)).normalized()

	# Place player cleanly off-camera behind the shooting line so nothing occludes the fairground vista!
	if hamlet.player_actor != null:
		var shooter_pos := p_butts + butts_fwd * 4.5 + Vector3(0.0, 0.0, -2.5)
		var sy := hamlet.world.ground_y(shooter_pos)
		if is_finite(sy):
			shooter_pos.y = sy
		hamlet.player_actor.global_position = shooter_pos
		hamlet.player_actor.rotation.y = atan2(p_butts.x - shooter_pos.x, p_butts.z - shooter_pos.z)

	# Elevated West-Southwest fairground vista: high enough to look cleanly OVER the village stalls
	# and West of the South pine tree, framing ALL FOUR living fairground landmarks (Archery Butts
	# bullseye & arrows, pacing Town Crier & Charity Box, Courtyard Goose, Village Hound) plus
	# colorful overhead bunting 100% unobstructed to the left of the right-docked Hearthfolk Overlay!
	var fair_pts: Array[Vector3] = [p_butts, p_crier, p_goose, p_hound]
	var fair_mid := Vector3.ZERO
	for fp: Vector3 in fair_pts:
		fair_mid += fp
	fair_mid /= float(fair_pts.size())
	var max_span := 2.5
	for fp: Vector3 in fair_pts:
		max_span = maxf(max_span, Vector2(fp.x - fair_mid.x, fp.z - fair_mid.z).length())

	var view_dir := (butts_fwd + Vector3(-0.30, 0.0, 0.72)).normalized()
	var dist_cam := clampf(max_span * 1.85 + 4.3, 9.0, 12.0)
	var cam_pos := fair_mid + view_dir * dist_cam + Vector3(0.0, 5.75, 0.0)
	var look_target := fair_mid + Vector3(0.15, 0.45, 0.25)
	var cam_fwd := (look_target - cam_pos).normalized()
	var cam_right := cam_fwd.cross(Vector3.UP).normalized()
	look_target += cam_right * (dist_cam * 0.26)

	var showcase_cam := Camera3D.new()
	showcase_cam.name = "Wave9FairShowcaseCamera"
	showcase_cam.fov = 55.0
	showcase_cam.near = 0.1
	showcase_cam.far = 300.0
	hamlet.world.add_child(showcase_cam)
	showcase_cam.global_position = cam_pos
	showcase_cam.look_at(look_target, Vector3.UP)
	showcase_cam.current = true

	# Warm golden-afternoon directional sun for crisp architectural & bunting shadows
	for ch in hamlet.world.get_children():
		if ch.name == "Atmosphere":
			for sub in ch.get_children():
				if sub is DirectionalLight3D:
					var sun := sub as DirectionalLight3D
					sun.rotation_degrees = Vector3(-34.0, 36.0, 0.0)
					sun.light_color = Color(1.0, 0.94, 0.82)
					sun.light_energy = 1.50

	await _render_frames(12)
	RenderingServer.force_draw(false)
	await _render_frames(4)

	var modal_rect := events.get_modal_panel().get_global_rect() if events.get_modal_panel() != null else Rect2()
	print("MODAL_RECT=%s" % str(modal_rect))
	var probes := {
		"archery_butts": p_butts + Vector3(0.0, 1.35, 0.0),
		"village_crier": p_crier + Vector3(0.0, 1.25, 0.0),
		"courtyard_goose": p_goose + Vector3(0.0, 0.45, 0.0),
		"village_hound": p_hound + Vector3(0.0, 0.50, 0.0),
	}
	for k: String in probes.keys():
		var wp: Vector3 = probes[k]
		var behind := showcase_cam.is_position_behind(wp)
		var proj := showcase_cam.unproject_position(wp)
		print("FAIR_SCREEN %s pos=%s proj=(%.1f, %.1f) behind=%s left_of_modal=%s" % [
			k, str(wp), proj.x, proj.y, str(behind),
			str((not behind) and proj.x >= 40.0 and proj.x <= modal_rect.position.x - 16.0 and proj.y >= 40.0 and proj.y <= CAP_H - 40.0),
		])

	var out_path := _resolve_out_path().simplify_path()
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var img: Image = root.get_texture().get_image()
	var err := img.save_png(out_path) if img != null else ERR_CANT_CREATE
	print("WAVE9A_HAMLET_SHOWCASE %s path=%s size=%dx%d" % [
		"OK" if err == OK else "FAIL",
		out_path,
		img.get_width() if img != null else 0,
		img.get_height() if img != null else 0,
	])

	showcase_cam.queue_free()
	launcher.return_to_menu()
	await _render_frames(6)
	launcher.queue_free()
	await _render_frames(6)
	_cleanup_temp_dirs()
	quit(0 if err == OK else 1)
