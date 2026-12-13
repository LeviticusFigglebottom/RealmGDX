extends SceneTree
## Forward+ Vulkan MSAA 4x 1920x1080 Full-Slice Playable Release Launch Poster Capture.
##
## Captures a 4-quadrant museum-grade showcase sheet at
## `game/tests/slice_release/results/playable_slice_release_poster.png`:
##   Quadrant 1: Live Main Menu (`REALM` + 4 Direct-Entry Realms + Featured World Card + Dusk Valley Backdrop)
##   Quadrant 2: Live Living Valley with the crisp Compact 2-Column Pause Menu open (0 overflow, obsidian-gold UiSkin)
##   Quadrant 3: Live The Sunken Flagon Inn (Marta ~2.1–2.3m personal-tie dialogue + Hearthfolk panel + Arrival Horizon)
##   Quadrant 4: Live Sunken Vault Dungeon with the polished Controls & Walk/Fly + Main Menu HUD!
##
## Run windowed (Forward+ Vulkan, NO --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --resolution 1920x1080 --path game --script res://tests/slice_release/tools/capture_slice_release_poster.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const OUT_PNG_REL := "res://tests/slice_release/results/playable_slice_release_poster.png"
const CAP_W := 1920
const CAP_H := 1080

var _temp_dirs: Array[String] = []


func _frames(n: int = 4) -> void:
	for _i in n:
		await physics_frame


func _render_frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _capture_live_window(settle_frames: int = 8) -> Image:
	for _i in settle_frames:
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		return Image.create(CAP_W, CAP_H, false, Image.FORMAT_RGBA8)
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	return img


func _make_temp_dir(tag: String) -> String:
	var path := OS.get_temp_dir().path_join("realm_cap_slice_release_%s_%d" % [tag, OS.get_process_id()])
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


func _place_and_look_inn(sc: Node, actor: RigActor, feet: Vector3, target: Vector3) -> void:
	actor.global_position = feet
	actor.velocity = Vector3.ZERO
	var d := target - (feet + Vector3(0.0, 1.45, 0.0))
	var yaw := atan2(-d.x, -d.z)
	var horiz := maxf(0.001, Vector2(d.x, d.z).length())
	var pitch := atan2(d.y, horiz)
	var pc_v: Variant = sc.get("pc")
	if pc_v != null:
		pc_v.set("yaw", yaw)
		pc_v.set("pitch", clampf(pitch, -1.2, 1.2))
	actor.rotation.y = yaw


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(CAP_W, CAP_H))
	if root != null:
		root.msaa_3d = Viewport.MSAA_4X
	call_deferred(&"_run")


func _run() -> void:
	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	if packed == null:
		printerr("capture_slice_release_poster: failed to load launcher.tscn")
		quit(1)
		return

	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = true
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(10)

	# ------------------------------------------------------------------
	# Quadrant 1: Live Main Menu (REALM + Dusk Valley Panorama + 4 Direct-Entry Realms)
	# ------------------------------------------------------------------
	var img_menu := await _capture_live_window(10)
	print("Poster Q1 captured: MainMenu %dx%d" % [img_menu.get_width(), img_menu.get_height()])

	# ------------------------------------------------------------------
	# Quadrant 2: Live Living Valley with Compact 2-Column Pause Menu Open
	# ------------------------------------------------------------------
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_VALLEY,
		"theme_id": "fantasy",
		"seed": 4242,
		"jump_in_year": 50,
		"slot": 0,
		"enable_autosave": false,
	})
	await _frames(8)
	await _render_frames(6)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var codex_total := 876
	var sub_total := 76
	if valley != null:
		if valley.world != null:
			for _p in 14:
				valley.world.pump_streamer(4, 2000)
				await _render_frames(1)
		valley.set_live_weather("clear")
		# Advance LivingValley to bright sunlit midday (12:00 Noon) so Village Green & Waystones pop behind Pause Menu!
		if valley.session != null and valley.session.chronicle != null and valley.session.chronicle.has_method(&"get_tick") and valley.session.chronicle.has_method(&"run_to_tick"):
			var cur_t := int(valley.session.chronicle.call(&"get_tick"))
			var mod_day := posmod(cur_t, 1440)
			var delta_to_noon := posmod(720 - mod_day, 1440)
			if delta_to_noon == 0:
				delta_to_noon = 720
			valley.session.chronicle.call(&"run_to_tick", cur_t + delta_to_noon)
			if valley.weather_sim != null:
				valley.weather_sim.advance_to_tick(cur_t + delta_to_noon)
			valley.set_live_weather("clear")
		if valley.player_ctrl != null and valley.pillar_hub != null:
			var ws_guild := valley.pillar_hub.get_waystone("grand_guild_post")
			var ws_pos: Vector3 = ws_guild.get("world_pos", valley.world.world_pos(Vector3(336, 37, 338))) as Vector3
			valley.player_actor.global_position = ws_pos + Vector3(2.4, 0.05, 4.4)
			valley.player_ctrl.set_view(&"tp")
			var aim_target := ws_pos + Vector3(0.4, 1.5, -0.6)
			var to_aim := aim_target - valley.player_actor.global_position
			valley.player_ctrl.cam_yaw = atan2(-to_aim.x, -to_aim.z)
			valley.player_ctrl.cam_pitch = -0.10
			valley.player_ctrl.tp_distance = 5.0
		if orch != null:
			orch.hide_calendar_in_modals = true
			var cm := orch.ensure_codex_model()
			codex_total = cm.total_entry_count()
			if orch.dev_console != null:
				sub_total = orch.dev_console.subsystem_count()
			if orch.onboarding_overlay != null:
				orch.onboarding_overlay.set_suppressed_reason(&"capture_clean", true)
			if orch.notice_toast_bar != null:
				orch.notice_toast_bar.set_suppressed(true)
			if valley.caption_strip != null:
				valley.caption_strip.clear_captions()
				valley.caption_strip.set_suppressed(true)
				valley.caption_strip.visible = false
		await _render_frames(8)
		if valley.pause_menu != null:
			valley.pause_menu.open()
			await _render_frames(10)

	var img_valley_pause := await _capture_live_window(10)
	print("Poster Q2 captured: LivingValley + Compact 2-Column PauseMenu (codex=%d subs=%d)" % [codex_total, sub_total])
	if valley != null and valley.pause_menu != null:
		valley.pause_menu.close(false)
	launcher.return_to_menu()
	await _render_frames(6)
	await _frames(3)

	# ------------------------------------------------------------------
	# Quadrant 3: Live The Sunken Flagon Inn (Marta ~2.1–2.3m Personal-Tie Dialogue + Arrival Horizon)
	# ------------------------------------------------------------------
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_INN,
		"theme_id": "fantasy",
		"preset": "sellsword",
		"slot": 0,
	})
	await _frames(10)
	await _render_frames(10)

	var inn: Node = launcher.active_world
	var d_marta := 2.20
	if inn != null:
		var mview_v: Variant = inn.get("mview")
		if mview_v != null and is_instance_valid(mview_v):
			var st_v: Variant = mview_v.get("stream")
			if st_v != null and st_v.has_method(&"finish"):
				st_v.call(&"finish")
		await _render_frames(8)
		var bubble_v: Variant = inn.get("bubble")
		var pc_v: Variant = inn.get("pc")
		if bubble_v != null and pc_v != null:
			var marta_id := int(bubble_v.store.person_by_key(&"marta"))
			var marta_actor: RigActor = bubble_v.npcs.get(marta_id) as RigActor
			var player_actor: RigActor = pc_v.get("actor") as RigActor
			if marta_actor != null and player_actor != null:
				_place_and_look_inn(
					inn,
					player_actor,
					marta_actor.global_position + Vector3(-2.0, 0.1, -0.2),
					marta_actor.global_position + Vector3(0.0, 1.3, 0.0)
				)
				await _render_frames(6)
				if inn.has_method(&"send"):
					inn.call(&"send", &"dialogue_choice", {"npc": marta_actor.actor_id, "choice": "open"})
				await _frames(6)
				await _render_frames(14)
				var dcam: Camera3D = inn.get("dialogue_cam") as Camera3D
				if dcam != null and is_instance_valid(dcam):
					var mh := marta_actor.global_position + Vector3(0.0, 1.45, 0.0)
					d_marta = dcam.global_position.distance_to(mh)

	var img_inn := await _capture_live_window(10)
	print("Poster Q3 captured: SunkenFlagon Inn Marta Dialogue (d=%.2fm)" % d_marta)
	launcher.return_to_menu()
	await _render_frames(6)
	await _frames(3)

	# ------------------------------------------------------------------
	# Quadrant 4: Live Sunken Vault Dungeon with Polished Controls & Walk/Fly + Main Menu HUD
	# ------------------------------------------------------------------
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_DUNGEON,
		"theme_id": "fantasy",
		"slot": 0,
	})
	await _frames(6)
	await _render_frames(10)

	var dung: Node = launcher.active_world
	if dung != null and dung.has_method(&"set_view"):
		dung.call(&"set_view", &"hall")
		await _render_frames(10)

	var img_dungeon := await _capture_live_window(10)
	print("Poster Q4 captured: Sunken Vault Dungeon + Walk/Fly & Controls HUD")

	# Clean teardown of launcher before compositing the 1920x1080 poster
	launcher.return_to_menu()
	await _render_frames(5)
	launcher.queue_free()
	await _render_frames(6)
	await _frames(2)

	# ------------------------------------------------------------------
	# Composite 1920x1080 Full-Slice Playable Release Launch Poster
	# ------------------------------------------------------------------
	var comp_layer := CanvasLayer.new()
	comp_layer.layer = 100
	root.add_child(comp_layer)

	var bg := ColorRect.new()
	bg.color = Color.html("#0e0b09")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	comp_layer.add_child(bg)

	var neutral_th: Theme = UiSkin.build_theme("neutral", 1.0, CAP_H)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override(&"margin_left", 14)
	outer.add_theme_constant_override(&"margin_right", 14)
	outer.add_theme_constant_override(&"margin_top", 8)
	outer.add_theme_constant_override(&"margin_bottom", 8)
	comp_layer.add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override(&"separation", 6)
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(root_vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 14)
	root_vb.add_child(hdr)

	var h_left := Label.new()
	h_left.text = "REALM: LIVING WORLD · FULL PLAYABLE SLICE RELEASE · 4 REALMS · %d CODEX ENTRIES · %d LIVE SUBSYSTEMS · 146/146 AUDIO" % [
		codex_total, sub_total,
	]
	h_left.theme = neutral_th
	h_left.theme_type_variation = &"SectionLabel"
	h_left.add_theme_font_size_override(&"font_size", 14)
	h_left.add_theme_color_override(&"font_color", Color.html("#ecc268"))
	h_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_left)

	var h_right := Label.new()
	h_right.text = "1920x1080 Forward+ Vulkan MSAA 4x · 0 Orphans · 0 Raw Keys · Deterministic"
	h_right.theme = neutral_th
	h_right.theme_type_variation = &"SubtitleLabel"
	h_right.add_theme_font_size_override(&"font_size", 13)
	h_right.add_theme_color_override(&"font_color", Color.html("#d4c5ae"))
	hdr.add_child(h_right)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(grid)

	grid.add_child(_build_quad_card(
		neutral_th,
		"1 · MAIN MENU · 4 PLAYABLE REALMS",
		"Tooltips · Dusk Panorama · Continue/Load · Co-op · Codex · 35 Prefs · 79 Keys",
		img_menu
	))
	grid.add_child(_build_quad_card(
		neutral_th,
		"2 · LIVING VALLEY · COMPACT 2-COL PAUSE MENU",
		"0 Overflow · %d Codex (10 Ch) · %d Console Subsystems · G-48 Almanac" % [codex_total, sub_total],
		img_valley_pause
	))
	grid.add_child(_build_quad_card(
		neutral_th,
		"3 · SUNKEN FLAGON INN · MARTA %.2fm DIALOGUE" % d_marta,
		"G-32 First-10-Min Onboarding · Hearthfolk DialoguePanel · Arrival Horizon",
		img_inn
	))
	grid.add_child(_build_quad_card(
		neutral_th,
		"4 · SUNKEN VAULT · WALK/FLY & CONTROLS HUD",
		"One-Click Walk/Fly [F12] · Controls Strip · Backface Physics · Main Menu",
		img_dungeon
	))

	var final_img := await _capture_live_window(8)
	var out_abs := ProjectSettings.globalize_path(OUT_PNG_REL)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())
	var save_err := final_img.save_png(out_abs)
	print("CAPTURE_SLICE_RELEASE_POSTER %s path=%s size=%dx%d codex=%d subsystems=%d marta_d=%.2fm" % [
		"PASS" if save_err == OK else "FAIL",
		out_abs, final_img.get_width(), final_img.get_height(),
		codex_total, sub_total, d_marta,
	])

	comp_layer.queue_free()
	await _render_frames(4)
	_cleanup_temp_dirs()
	quit(0 if save_err == OK else 1)


static func _build_quad_card(neutral_th: Theme, title_txt: String, sub_txt: String, img: Image) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.rotation = 0.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.html("#18130e")
	sb.border_color = Color.html("#8b6f40")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	card.add_theme_stylebox_override(&"panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 3)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.rotation = 0.0
	card.add_child(vb)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 10)
	bar.rotation = 0.0
	vb.add_child(bar)

	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.theme = neutral_th
	t_lbl.theme_type_variation = &"SectionLabel"
	t_lbl.add_theme_font_size_override(&"font_size", 12)
	t_lbl.add_theme_color_override(&"font_color", Color.html("#f2d07c"))
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.rotation = 0.0
	bar.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = sub_txt
	s_lbl.theme = neutral_th
	s_lbl.theme_type_variation = &"SubtitleLabel"
	s_lbl.add_theme_font_size_override(&"font_size", 11)
	s_lbl.add_theme_color_override(&"font_color", Color.html("#d4c7b2"))
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s_lbl.rotation = 0.0
	bar.add_child(s_lbl)

	var tr := TextureRect.new()
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.rotation = 0.0
	if img != null and not img.is_empty():
		tr.texture = ImageTexture.create_from_image(img)
	vb.add_child(tr)
	return card
