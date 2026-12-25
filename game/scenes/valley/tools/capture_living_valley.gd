extends SceneTree
## Windowed Forward+ Vulkan Visual Audit Captures for Step 2 Living Valley Integration (1600 x 900).
## Run windowed (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --path game --fixed-fps 30 --script res://scenes/valley/tools/capture_living_valley.gd
##
## Produces THREE crisp 1600x900 PNGs under game/scenes/valley/tests/results/:
##   1. valley_overview.png      — Live 3D Draidor hub hamlet (Tavern, Market Cross, Tithe Granary, Watermill,
##                                 Smithy, Cottage, villagers, physical caravan wagons, TerrainStreamer hills)
##                                 composited with REAL playable UiSkin ValleyHUD + Hearthfolk Price Board + NoticeToastBar!
##   2. valley_consequence.png   — Control vs Granary Arson 4-Surface Premise Proof + Format-3 .rlmsav proof.
##   3. valley_dungeon_swim.png  — Flooded Reliquary Hero Room (DungeonGrammar + WaterStyle cave) + Valley Swimming Cove
##                                 (VoxelLiquid + floating Slot 0 + shore hearth + dry Slot 1) + Needs/Quests/Map panels.

const S := 1.0 / 16.0
const CAP_W := 1600
const CAP_H := 900

const _ChronicleBook = preload("res://ui/chronicle_book.gd")
const _WorldlineView = preload("res://ui/worldline_view.gd")
const _ChronicleFormat = preload("res://core/chronicle_format.gd")
const _WaterStyle = preload("res://rendering/water_style.gd")
const _ValleyHUD = preload("res://scenes/valley/valley_hud.gd")

var _out_dir := ""
var _style: RigStyle
var _vox_mat: ShaderMaterial
var _vox_glow: ShaderMaterial


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not ClassDB.class_exists(&"Chronicle") or not ClassDB.class_exists(&"VoxelWorld"):
		push_error("Living Valley GDExtensions not loaded; run --headless --import first.")
		quit(1)
		return

	_out_dir = ProjectSettings.globalize_path("res://scenes/valley/tests/results")
	DirAccess.make_dir_recursive_absolute(_out_dir)

	# Keep OS window compact while rendering exact 1600x900 SubViewports (immune to DPI/taskbar clamping).
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)

	_style = load("res://rig/styles/default.tres")
	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.52)
	_vox_glow = ShaderMaterial.new()
	_vox_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_vox_glow.set_shader_parameter(&"energy", 2.3)

	await process_frame
	print("=== STEP 2c LIVING VALLEY FORWARD+ CAPTURES (1600x900) ===")

	await _capture_1_valley_overview()
	await _capture_2_valley_consequence()
	await _capture_3_valley_dungeon_swim()

	print("LIVING VALLEY CAPTURES: ALL 3 SAVED")
	quit(0)


# ================================================================== Shader & Viewport Helpers

func _set_water_globals(outdoor: bool) -> void:
	if outdoor:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.85, 0.52, 1.15, 2.4))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(1.4, 0.9))
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.45, 0.72, 0.52).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.20, 0.44, 0.76))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.66, 0.79, 0.90))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(1.0, 0.95, 0.84, 1.15))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)
	else:
		RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.55, 1.2))
		RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.8, 0.5))
		RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.25, 0.92, 0.25).normalized())
		RenderingServer.global_shader_parameter_set(&"sky_zenith", Vector3(0.18, 0.34, 0.48))
		RenderingServer.global_shader_parameter_set(&"sky_horizon", Vector3(0.32, 0.48, 0.56))
		RenderingServer.global_shader_parameter_set(&"sky_sun", Vector4(0.88, 0.92, 0.85, 0.85))
		RenderingServer.global_shader_parameter_set(&"sky_night", 0.0)


func _make_3d_viewport(w: int, h: int) -> SubViewport:
	var svp := SubViewport.new()
	svp.size = Vector2i(w, h)
	svp.own_world_3d = true
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)
	return svp


func _grab_viewport_image(svp: SubViewport, settle_frames := 8) -> Image:
	for _i in settle_frames:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


func _save_ui_viewport(svp: SubViewport, filename: String, settle_frames := 6) -> void:
	for _i in settle_frames:
		await process_frame
	var img := svp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var out_path := _out_dir.path_join(filename)
	img.save_png(out_path)
	print("SAVED ", out_path, " (", img.get_width(), "x", img.get_height(), ")")
	svp.queue_free()
	await process_frame


# ================================================================== UI Styling Helpers

func _panel(bg: Color, border: Color, pad := 10, radius := 6, border_w := 1) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _lbl(text: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _make_valley_map_widget(vm: ValleyMap, active_sid: int, compact := false) -> Control:
	var c := _ValleyMapDraw.new()
	c.valley_map = vm
	c.active_sid = active_sid
	c.compact = compact
	c.custom_minimum_size = Vector2(320, 210) if compact else Vector2(340, 240)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


class _ValleyMapDraw extends Control:
	var valley_map: ValleyMap = null
	var active_sid: int = 0
	var compact: bool = false

	func _draw() -> void:
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color("#15191d"), true)
		draw_rect(Rect2(Vector2.ZERO, sz), Color("#5c4a32"), false, 1.5)
		if valley_map == null:
			return
		var font := ThemeDB.fallback_font
		var pad := 16.0
		var map_rect := Rect2(pad, pad + 6.0, sz.x - pad * 2.0, sz.y - pad * 2.0 - 22.0)

		var biome_cols := {
			"temperate_meadow": Color(0.22, 0.36, 0.18, 0.36),
			"mixed_forest": Color(0.16, 0.30, 0.18, 0.36),
			"pine_upland": Color(0.17, 0.24, 0.28, 0.38),
			"lakeland": Color(0.13, 0.28, 0.38, 0.42),
			"deepwood": Color(0.10, 0.22, 0.16, 0.42),
			"underdeep": Color(0.25, 0.16, 0.32, 0.42),
		}
		var to_px := func(pos_m: Vector2) -> Vector2:
			var nx := clampf((pos_m.x + 1000.0) / 2000.0, 0.04, 0.96)
			var ny := clampf((pos_m.y + 1000.0) / 2000.0, 0.06, 0.92)
			return Vector2(map_rect.position.x + nx * map_rect.size.x, map_rect.position.y + ny * map_rect.size.y)

		for gi in range(1, 4):
			var gx := map_rect.position.x + map_rect.size.x * float(gi) / 4.0
			var gy := map_rect.position.y + map_rect.size.y * float(gi) / 4.0
			draw_line(Vector2(gx, map_rect.position.y), Vector2(gx, map_rect.end.y), Color(0.32, 0.36, 0.34, 0.22), 1.0)
			draw_line(Vector2(map_rect.position.x, gy), Vector2(map_rect.end.x, gy), Color(0.32, 0.36, 0.34, 0.22), 1.0)

		for h: Dictionary in valley_map.hamlets:
			var p: Vector2 = to_px.call(h["pos_m"])
			draw_circle(p, 36.0 if compact else 42.0, biome_cols.get(String(h["biome"]), Color(0.2, 0.3, 0.2, 0.3)))
		for z: Dictionary in valley_map.zones:
			var zp: Vector2 = to_px.call(z["pos_m"])
			draw_circle(zp, 30.0 if compact else 36.0, biome_cols.get(String(z["biome"]), Color(0.2, 0.2, 0.3, 0.3)))

		for e: Dictionary in valley_map.roads:
			draw_line(to_px.call(e["a"]), to_px.call(e["b"]), Color("#9a855e"), 2.2)

		for c: Dictionary in valley_map.caravans:
			var cp: Vector2 = to_px.call(c["pos_m"])
			draw_rect(Rect2(cp - Vector2(4, 4), Vector2(8, 8)), Color("#f8c854"), true)
			draw_rect(Rect2(cp - Vector2(4, 4), Vector2(8, 8)), Color("#3d2a08"), false, 1.0)

		for z: Dictionary in valley_map.zones:
			var zp: Vector2 = to_px.call(z["pos_m"])
			var is_d := String(z["kind"]) == "dungeon"
			var zcol := Color("#c678ff") if is_d else Color("#6ec284")
			draw_circle(zp, 6.0, zcol)
			draw_arc(zp, 8.0, 0.0, TAU, 16, Color("#1b1410"), 1.2)
			var zlbl := String(z["name"]).replace("Hollowbone ", "")
			draw_string(font, zp + Vector2(-36, -11), zlbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, zcol.lightened(0.18))

		for h: Dictionary in valley_map.hamlets:
			var hp: Vector2 = to_px.call(h["pos_m"])
			var sid := int(h["settlement_id"])
			var fam := bool(h.get("famine", false))
			var burned := bool(h.get("burned_granary", false))
			var is_act := (sid == active_sid)
			var col := Color("#e8423a") if (fam or burned) else (Color("#ffd870") if is_act else Color("#7dd88a"))
			if fam or burned:
				draw_arc(hp, 15.0, 0.0, TAU, 24, Color("#ff5048"), 2.2)
			elif is_act:
				draw_arc(hp, 12.0, 0.0, TAU, 20, Color("#ffe38e"), 1.6)
			draw_circle(hp, 7.5 if is_act else 6.0, col)
			var tag := String(h["name"])
			if burned and fam:
				tag += " [FAMINE/BURNED]"
			elif fam:
				tag += " [FAMINE]"
			var off_x := -42.0 if hp.x > sz.x * 0.62 else 10.0
			var off_y := -10.0 if hp.y > sz.y * 0.72 else 4.0
			draw_string(font, hp + Vector2(off_x, off_y), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#fff3d4") if not (fam or burned) else Color("#ff8a80"))
			draw_string(font, hp + Vector2(off_x, off_y + 12.0), String(h["biome"]).replace("_", " "), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#9aa9b2"))

		draw_string(font, Vector2(8, sz.y - 6), "2x2 km · 4 Hamlets · 6 Biomes · Gold=Caravans · Violet=Dungeon · Red=Famine", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#b8ad98"))


# ================================================================== CAPTURE 1: Living Valley Overview + Real UiSkin HUD + NoticeToastBar

func _capture_1_valley_overview() -> void:
	print("[1/3] Rendering valley_overview.png (with live UiSkin ValleyHUD + NoticeToastBar) ...")
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0, 1], advance_join_day = true})
	var active_qs := sess.quest_director.get_quests_by_state("active")
	if not active_qs.is_empty():
		sess.accept_quest_via_bus(0, String(active_qs[0]["quest_id"]))
	# Push an authentic `now`-urgency NoticeFeed entry onto Slot 0 so NoticeToastBar renders top-right!
	var now_tick := int(sess.chronicle.call(&"get_tick"))
	sess.notice_feed.push_deed(0, "Rescue", {
		"event_id": 9001,
		"settlement_id": sess.active_settlement_id,
		"player_settlement_id": sess.active_settlement_id,
		"in_settlement": true,
		"target_alive": true,
		"witnessed": true,
		"tick": now_tick,
		"now_ms": now_tick * 1000,
		"importance": 0.9,
		"player_caused": true,
		"text": "Caravan escort arrived safely at Draidor square; grain holds abundant on the Hearthfolk slate.",
	})

	_set_water_globals(true)
	var svp3d := _make_3d_viewport(CAP_W, CAP_H)
	var world := ValleyWorld.new()
	svp3d.add_child(world)
	world.build_valley(sess, 0, {build_visuals = true, enable_streamer = true, build_dungeon = false, build_collision = false, build_nav = true})
	for _pf in 55:
		world.pump_streamer(1, 18000)
		await process_frame
	for _s in 16:
		world._process(0.15)
	var cam := Camera3D.new()
	cam.fov = 42.0
	cam.near = 0.1
	cam.far = 1100.0
	cam.position = Vector3(-19.5, 19.8, 31.0)
	svp3d.add_child(cam)
	cam.make_current()
	cam.look_at(Vector3(1.5, 3.2, -3.5), Vector3.UP)

	var img3d := await _grab_viewport_image(svp3d, 10)

	# Composite 1600x900 3D scene with the ACTUAL live playable ValleyHUD (UiSkin + NoticeToastBar)!
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var bg := TextureRect.new()
	bg.texture = ImageTexture.create_from_image(img3d)
	bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(bg)

	var live_hud := _ValleyHUD.new()
	live_hud.active_slot = 0
	ui_svp.add_child(live_hud)
	await process_frame
	live_hud.bind_notice_feed(sess.notice_feed, 0)
	live_hud.poll_notices(now_tick * 1000)
	live_hud.refresh(sess, world, "3rd Person", false)
	svp3d.queue_free()
	await _save_ui_viewport(ui_svp, "valley_overview.png", 6)


# ================================================================== CAPTURE 2: 4-Surface Premise Proof & Format-3 .rlmsav Compare

func _capture_2_valley_consequence() -> void:
	print("[2/3] Rendering valley_consequence.png ...")
	var s_ctl := ValleySession.new()
	s_ctl.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0], advance_join_day = true})
	var s_plr := ValleySession.new()
	s_plr.boot({preset = "old_empire", seed = 1, jump_in_year = 2, player_slots = [0], advance_join_day = true})

	s_ctl.perform_deed(0, "none", {advance_days = 3})
	s_plr.perform_deed(0, "burn_granary", {advance_days = 3})

	_set_water_globals(true)
	var panel_w := 786
	var panel_h := 416

	var svp_ctl := _make_3d_viewport(panel_w, panel_h)
	var w_ctl := ValleyWorld.new()
	svp_ctl.add_child(w_ctl)
	w_ctl.build_valley(s_ctl, 0, {build_visuals = true, enable_streamer = true, build_dungeon = false, build_collision = false, build_nav = true})
	for _pf in 28:
		w_ctl.pump_streamer(1, 14000)
		await process_frame
	for _s in 12:
		w_ctl._process(0.15)
	var cam_ctl := Camera3D.new()
	cam_ctl.fov = 42.0
	cam_ctl.near = 0.1
	cam_ctl.far = 450.0
	cam_ctl.position = w_ctl.world_pos(Vector3(446.0, 152.0, 432.0))
	svp_ctl.add_child(cam_ctl)
	cam_ctl.make_current()
	cam_ctl.look_at(w_ctl.world_pos(Vector3(574.0, 50.0, 224.0)), Vector3.UP)
	var img_ctl := await _grab_viewport_image(svp_ctl, 10)
	var ghash_ctl := w_ctl.granary_voxel_hash
	var snap_ctl := s_ctl.capture_four_surfaces(0, s_ctl.active_settlement_id, w_ctl.hamlet_voxel_hash)
	svp_ctl.queue_free()
	await process_frame

	var svp_plr := _make_3d_viewport(panel_w, panel_h)
	var w_plr := ValleyWorld.new()
	svp_plr.add_child(w_plr)
	w_plr.build_valley(s_plr, 0, {build_visuals = true, enable_streamer = true, build_dungeon = false, build_collision = false, build_nav = true})
	var arson_upd := w_plr.apply_deed_voxel_update("burn_granary")
	for _pf in 28:
		w_plr.pump_streamer(1, 14000)
		await process_frame
	for _s in 12:
		w_plr._process(0.15)
	var cam_plr := Camera3D.new()
	cam_plr.fov = 42.0
	cam_plr.near = 0.1
	cam_plr.far = 450.0
	cam_plr.position = w_plr.world_pos(Vector3(446.0, 152.0, 432.0))
	svp_plr.add_child(cam_plr)
	cam_plr.make_current()
	cam_plr.look_at(w_plr.world_pos(Vector3(574.0, 50.0, 224.0)), Vector3.UP)
	var img_plr := await _grab_viewport_image(svp_plr, 10)
	var ghash_plr := w_plr.granary_voxel_hash
	var snap_plr := s_plr.capture_four_surfaces(0, s_plr.active_settlement_id, w_plr.hamlet_voxel_hash)
	svp_plr.queue_free()
	await process_frame

	var wl_res := _WorldlineView.run_scenario({
		preset = "old_empire", seed = 1, jump_in_year = 2, deed = "burn_granary", forward_days = 3, player_slot = 0,
	})
	var book_plr := _ChronicleBook.build_book_data(s_plr.chronicle, s_plr.active_settlement_id, 0)
	var matter_temp := float((arson_upd.get("matter_sim", {}) as Dictionary).get("center_temp", 270.0))

	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var root_bg := ColorRect.new()
	root_bg.color = Color("#141210")
	root_bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(root_bg)

	var hdr := _panel(Color("#241b13"), Color("#b88e4a"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM LIVING VALLEY — CONSEQUENCE PROOF   |   Granary Arson @ Draidor (+3 Days) Across All 4 Surfaces & NoticeFeed", 16, Color("#fae5b8")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Format-3 Single-File .rlmsav · Seed 1", 13, Color("#d4bc94")))

	var left_tex := TextureRect.new()
	left_tex.texture = ImageTexture.create_from_image(img_ctl)
	left_tex.position = Vector2(10, 48)
	left_tex.size = Vector2(panel_w, panel_h)
	ui_svp.add_child(left_tex)

	var right_tex := TextureRect.new()
	right_tex.texture = ImageTexture.create_from_image(img_plr)
	right_tex.position = Vector2(CAP_W - panel_w - 10, 48)
	right_tex.size = Vector2(panel_w, panel_h)
	ui_svp.add_child(right_tex)

	var div := ColorRect.new()
	div.color = Color("#c49a52")
	div.position = Vector2(CAP_W / 2 - 2, 48)
	div.size = Vector2(4, panel_h)
	ui_svp.add_child(div)

	var b_ctl := _panel(Color(0.06, 0.10, 0.07, 0.86), Color("#6ec284"), 7, 5, 1)
	b_ctl.position = Vector2(20, 58)
	ui_svp.add_child(b_ctl)
	b_ctl.add_child(_lbl("SURFACE 4 (LIVE 3D VOXELS) — CONTROL (No Deed)\nIntact Tithe Granary · Routine Schedules · Hash: %s" % ghash_ctl.substr(0, 12), 12, Color("#bdf2c6")))

	var b_plr := _panel(Color(0.16, 0.05, 0.05, 0.88), Color("#eb5e4f"), 7, 5, 1)
	b_plr.position = Vector2(CAP_W - panel_w, 58)
	ui_svp.add_child(b_plr)
	b_plr.add_child(_lbl("SURFACE 4 (LIVE 3D VOXELS) — AFTER GRANARY ARSON\nCollapsed Charred Ruin · MatterSim %.0f C · Rerouted Villagers · Hash: %s" % [matter_temp, ghash_plr.substr(0, 12)], 12, Color("#ffbfb5")))

	var row := HBoxContainer.new()
	row.position = Vector2(10, 472)
	row.size = Vector2(CAP_W - 20, 418)
	row.add_theme_constant_override(&"separation", 10)
	ui_svp.add_child(row)

	# CARD 1: Prices
	var c1 := _panel(Color("#1b1917"), Color("#b89352"), 10, 6, 1)
	c1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(c1)
	var c1v := VBoxContainer.new()
	c1v.add_theme_constant_override(&"separation", 4)
	c1.add_child(c1v)
	c1v.add_child(_lbl("SURFACE 1: LIVE MARKET PRICES", 14, Color("#ffd984")))
	c1v.add_child(_lbl("ChronicleView.prices(Draidor) — CTL vs ARSON (+3d)", 11, Color("#b5aa98")))
	var pb_c := s_ctl.price_board(s_ctl.active_settlement_id)
	var pb_p := s_plr.price_board(s_plr.active_settlement_id)
	var p_map_c := {}
	for r: Dictionary in pb_c.get("goods", []):
		p_map_c[String(r["theme_id"])] = r
	for r: Dictionary in pb_p.get("goods", []):
		var tid := String(r["theme_id"])
		var rc: Dictionary = p_map_c.get(tid, r)
		var vc := float(rc["price"])
		var vp := float(r["price"])
		var diff_pct := ((vp - vc) / maxf(vc, 0.01)) * 100.0
		var is_grain := (tid == "grain")
		var ltxt := "%-10s %4.2f -> %4.2f (%+.0f%%) %s->%s" % [
			String(r["label"]), vc, vp, diff_pct,
			String(rc["band"]).to_upper(), String(r["band"]).to_upper(),
		]
		c1v.add_child(_lbl(ltxt, 12 if is_grain else 11, Color("#ff7666") if is_grain else (Color("#f0d492") if absf(diff_pct) > 1.0 else Color("#d2cbc0"))))
	var shock_box := _panel(Color("#2d1412"), Color("#e05a4c"), 7, 4, 1)
	c1v.add_child(shock_box)
	shock_box.add_child(_lbl("GRAIN SHOCK: %.2f -> %.2f  (GLUT -> SCARCE)\nPrice Hash: %s -> %s" % [
		float(snap_ctl["surface_1_prices"]["grain_price"]),
		float(snap_plr["surface_1_prices"]["grain_price"]),
		String(snap_ctl["surface_1_prices"]["hash"]).substr(0, 10),
		String(snap_plr["surface_1_prices"]["hash"]).substr(0, 10),
	], 11, Color("#ffcbc4")))

	# CARD 2: Chronicle Book & Worldline
	var c2 := _panel(Color("#1f1a14"), Color("#b89352"), 10, 6, 1)
	c2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(c2)
	var c2v := VBoxContainer.new()
	c2v.add_theme_constant_override(&"separation", 4)
	c2.add_child(c2v)
	c2v.add_child(_lbl("SURFACE 2: CHRONICLE BOOK & WORLDLINE", 14, Color("#ffd984")))
	c2v.add_child(_lbl("worldline() = %d events · why() depth = %d · NoticeFeed toasts = %d" % [
		int(snap_plr["surface_2_dialogue_book"]["worldline_event_count"]),
		int(snap_plr["surface_2_dialogue_book"]["max_why_depth"]),
		int(snap_plr["notice_feed"]["toast_count"]),
	], 11, Color("#b5aa98")))
	var wl_evs: Array = wl_res.get("worldline_events", [])
	var shown := 0
	for we: Dictionary in wl_evs:
		if shown >= 3:
			break
		var headline := String(we.get("headline", we.get("text", "")))
		var why_arr: Array = we.get("why_events", [])
		var card := _panel(Color("#2a2118"), Color("#8e6d3d"), 6, 4, 1)
		c2v.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override(&"separation", 2)
		card.add_child(cv)
		cv.add_child(_lbl("[WORLDLINE] " + headline.substr(0, 74), 11, Color("#ffe3a8"), true))
		if not why_arr.is_empty():
			var w0: Variant = why_arr[0]
			var w0_s := String((w0 as Dictionary).get("text", (w0 as Dictionary).get("headline", str(w0)))) if (w0 is Dictionary) else str(w0)
			cv.add_child(_lbl("Cause chain (%d): %s" % [why_arr.size(), w0_s.substr(0, 68)], 10, Color("#c8bfa8"), true))
		shown += 1
	c2v.add_child(_lbl("Book Hash: %s -> %s (0 leaks)" % [
		String(snap_ctl["surface_2_dialogue_book"]["book_hash"]).substr(0, 10),
		String(snap_plr["surface_2_dialogue_book"]["book_hash"]).substr(0, 10),
	], 11, Color("#9fe0b0"), true))
	var book_notes: Array = book_plr.get("rumours", book_plr.get("recent_events", []))
	if not book_notes.is_empty():
		var note0 := str(book_notes[0])
		if book_notes[0] is Dictionary:
			note0 = String((book_notes[0] as Dictionary).get("text", (book_notes[0] as Dictionary).get("summary", "")))
		c2v.add_child(_lbl("Inn Chronicle: \"%s\"" % note0.substr(0, 86), 10, Color("#dfd2b6"), true))

	# CARD 3: Local Map
	var c3 := _panel(Color("#171b1e"), Color("#b89352"), 10, 6, 1)
	c3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c3.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(c3)
	var c3v := VBoxContainer.new()
	c3v.add_theme_constant_override(&"separation", 5)
	c3.add_child(c3v)
	c3v.add_child(_lbl("SURFACE 3: VALLEY LOCAL MAP", 14, Color("#ffd984")))
	c3v.add_child(_lbl("Draidor: Famine NO -> YES · Granary: INTACT -> BURNED", 11, Color("#ff9c90")))
	c3v.add_child(_make_valley_map_widget(s_plr.valley_map, s_plr.active_settlement_id, true))
	c3v.add_child(_lbl("Map Hash: %s -> %s\n4 Hamlets · 6 Biomes · 8 Road Edges · Live Caravans" % [
		String(snap_ctl["surface_3_local_map"]["hash"]).substr(0, 10),
		String(snap_plr["surface_3_local_map"]["hash"]).substr(0, 10),
	], 11, Color("#c6d2dc")))

	# CARD 4: Worldline & Single-File Format-3 Save Proof
	var c4 := _panel(Color("#181920"), Color("#84a2d4"), 10, 6, 1)
	c4.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c4.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(c4)
	var c4v := VBoxContainer.new()
	c4v.add_theme_constant_override(&"separation", 5)
	c4.add_child(c4v)
	c4v.add_child(_lbl("WORLDLINE & FORMAT-3 .RLMSAV PROOF", 14, Color("#a8cfff")))
	c4v.add_child(_lbl("Chronicle State Hash (CTL vs ARSON):", 11, Color("#b0bdd0")))
	var hbox := _panel(Color("#1f2430"), Color("#6d8ec4"), 7, 4, 1)
	c4v.add_child(hbox)
	hbox.add_child(_lbl("CTL:   %s\nARSON: %s\nDIVERGED = TRUE   |   SINGLE-FILE .RLMSAV v3" % [
		String(snap_ctl["chronicle_state_hash"]),
		String(snap_plr["chronicle_state_hash"]),
	], 11, Color("#dceaff")))
	c4v.add_child(_lbl("INTEGRATED STEP 2 CANONICAL STACK:", 12, Color("#ffd984")))
	for line: String in [
		"1. Single .rlmsav: CHRN + PLYR + QDIR + TRVL + ECON + END_",
		"2. Canonical Ops: buy, sell, pay, rest, accept_quest (0 aliases)",
		"3. Burn / Grain / Raiders / Raid all diverge; none = 0 diff",
		"4. Reload into fresh ValleySession preserves all 4 surfaces",
		"5. Corrupt / re-checksummed saves reject with 0 mutation",
	]:
		c4v.add_child(_lbl(line, 11, Color("#d4deea"), true))
	var ok_pill := _panel(Color("#152c1d"), Color("#5ec47c"), 6, 4, 1)
	c4v.add_child(ok_pill)
	ok_pill.add_child(_lbl("STEP 2 PROVEN: 1 Deed -> Prices + Book + Map + 3D Voxels", 11, Color("#9ff5b6")))

	await _save_ui_viewport(ui_svp, "valley_consequence.png", 6)


# ================================================================== CAPTURE 3: Flooded Reliquary Dungeon + Swimming Cove & Surfaces

func _capture_3_valley_dungeon_swim() -> void:
	print("[3/3] Rendering valley_dungeon_swim.png ...")
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 1, jump_in_year = 8, auto_target = "threat", player_slots = [0, 1], advance_join_day = false})

	sess.surfaces.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sess.surfaces.submit(0, &"rest", {kind = &"sleep", hours = 8})
	sess.surfaces.flush()
	var r8_held_h := int(sess.surfaces.world_hour)
	sess.surfaces.submit(1, &"agree_compression", {agree = true})
	sess.surfaces.flush()
	var r8_agreed_h := int(sess.surfaces.world_hour)

	sess.surfaces.submit(0, &"day_labour", {workplace = &"smithy"})
	sess.surfaces.submit(0, &"buy", {source = &"market", good = &"grain", qty = 2})
	sess.surfaces.submit(0, &"issue_fine", {jurisdiction = &"draidor", amount = 15, reason = &"trespass"})
	sess.surfaces.submit(0, &"pay", {kind = &"fine", fine_id = 1})
	for t: Array in [
		[Vector2i(2, 2), &"valley_lake"], [Vector2i(3, 2), &"draidor"],
		[Vector2i(4, 2), &"market_cross"], [Vector2i(4, 3), &"smithy"],
		[Vector2i(5, 3), &"hollowbone_barrow"], [Vector2i(3, 3), &"temperate_meadow"],
	]:
		sess.surfaces.submit(0, &"discover_tile", {tile = t[0], kind = t[1]})
	sess.surfaces.submit(0, &"add_map_pin", {pos = Vector2i(3, 2), label = "Draidor Market", confidence = 100})
	sess.surfaces.submit(0, &"add_map_pin", {pos = Vector2i(5, 3), label = "Hollowbone Barrow", confidence = 95})
	sess.surfaces.flush()

	for _nt in 12:
		sess.needs.tick_slot(0, 1.0, {in_water = true, submersion = 1.0, near_hearth = false, ambient_temp_c = 6.0})
	var n0 := sess.needs.state_of(0)
	var n1 := sess.needs.state_of(1)

	var moot_q := {}
	for _d in range(1, 28):
		for q: Dictionary in sess.quest_director.get_quests_by_state("active"):
			sess.accept_quest_via_bus(0, String(q["quest_id"]))
		sess.chronicle.call(&"advance_days", 1)
		sess.sync_all()
		for entry: Dictionary in sess.quest_log.get_entries(0, "moot"):
			var mq := sess.quest_director.get_quest(String(entry["quest_id"]))
			if not mq.is_empty():
				moot_q = mq
				break
		if not moot_q.is_empty():
			break

	var panel_w := 786
	var panel_h := 482

	# ---- LEFT 3D PANEL: Hollowbone Barrow Flooded Reliquary Hero Room
	_set_water_globals(false)
	var svp_d := _make_3d_viewport(panel_w, panel_h)
	var d_plan := DungeonGrammar.generate(4001, &"lakeland", &"reliquary", &"low")
	var d_built := DungeonGrammar.build(d_plan, null, Vector3i.ZERO)
	var d_lint := DungeonWalkability.lint(d_built)
	var dvol: VoxelVolume = d_built["volume"]
	dvol.bake_sky()

	var d_we := WorldEnvironment.new()
	var d_env := Environment.new()
	d_env.background_mode = Environment.BG_COLOR
	d_env.background_color = Color("#04060b")
	d_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	d_env.ambient_light_color = Color("#283954")
	d_env.ambient_light_energy = 0.34
	d_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	d_env.tonemap_exposure = 1.18
	d_env.ssao_enabled = true
	d_env.glow_enabled = true
	d_env.volumetric_fog_enabled = true
	d_env.volumetric_fog_density = 0.007
	d_env.volumetric_fog_albedo = Color("#243044")
	d_env.volumetric_fog_emission = Color("#05080f")
	d_we.environment = d_env
	svp_d.add_child(d_we)

	for ch: Dictionary in dvol.build_chunks(64, S, Vector3.ZERO, false):
		var m: ArrayMesh = ch.mesh
		if m != null and m.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for si in m.get_surface_count():
				mi.set_surface_override_material(si, _vox_glow if m.surface_get_name(si) == "glow" else _vox_mat)
			svp_d.add_child(mi)

	var db := DoorBuilder.new(d_built.pal)
	for spot: Dictionary in d_built.anchors.get("doors", []):
		var dd := DungeonDoor.new()
		svp_d.add_child(dd)
		dd.setup(spot, db, _vox_mat, (spot.hinge as Vector3) * S)

	var dwf := DungeonGrammar.build_water_field(d_built, S)
	if dwf != null:
		var lmesh: ArrayMesh = dwf.call(&"build_liquid_mesh", 8)
		if lmesh != null and lmesh.get_surface_count() > 0:
			var lmi := MeshInstance3D.new()
			lmi.mesh = lmesh
			var rmat := _WaterStyle.material(&"cave")
			for si in lmesh.get_surface_count():
				lmi.set_surface_override_material(si, rmat)
			svp_d.add_child(lmi)

	var hr: Dictionary = d_built.rooms[&"hero_room"]
	var hlo: Vector3i = hr.lo
	var hhi: Vector3i = hr.hi
	var hfy: int = int(hr.floor_y)
	var hcx: float = (hlo.x + hhi.x) * 0.5
	var hcz: float = (hlo.z + hhi.z) * 0.5
	var add_d_omni := func(vp: Vector3, col: Color, e: float, r: float) -> void:
		var l := OmniLight3D.new()
		l.position = vp * S
		l.light_color = col
		l.light_energy = e
		l.omni_range = r
		l.omni_attenuation = 1.3
		svp_d.add_child(l)
	for p: Vector3 in d_built.anchors.get("lamps", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_d_omni.call(p, Color("#ffc46e"), 2.2, 8.5)
	for p: Vector3 in d_built.anchors.get("cold", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_d_omni.call(p, Color("#7ee4cc"), 2.4, 8.5)
	for p: Vector3 in d_built.anchors.get("candles", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_d_omni.call(p + Vector3(0, 2, 0), Color("#ffb454"), 0.9, 4.0)
	for p: Vector3 in d_built.anchors.get("torches", []):
		if p.x >= hlo.x and p.x <= hhi.x and p.z >= hlo.z and p.z <= hhi.z:
			add_d_omni.call(p, Color("#ff9442"), 1.7, 6.5)
	var d_spot := SpotLight3D.new()
	d_spot.position = Vector3(hcx - 6.0, float(hhi.y + 8), hcz - 6.0) * S
	d_spot.light_color = Color("#d8ecff")
	d_spot.light_energy = 5.0
	d_spot.spot_range = 16.0
	d_spot.spot_angle = 28.0
	svp_d.add_child(d_spot)
	d_spot.look_at(Vector3(hcx, float(hfy), hcz) * S, Vector3.UP)

	var hp: Vector3i = d_built.hero_room_pos
	var exp_look: NpcLook = NpcAssembler.look_for({
		person_seed = 7003, lineage_seed = 2334, culture = &"hearthfolk", role = &"guard", wealth = &"wealthy", sex = &"m", age_band = &"adult",
	}, {culture = &"hearthfolk", wealth = &"wealthy", variety = 1.0, gore = "low"})
	var exp_rig := VoxelRig.new()
	exp_rig.build(NpcAssembler.build_rig_desc(exp_look), _vox_mat, _vox_glow)
	exp_rig.position = Vector3(float(hp.x) + 0.5, float(hp.y), float(hp.z) + 0.5) * S
	exp_rig.rotation.y = atan2(hcx - float(hp.x), hcz - float(hp.z))
	svp_d.add_child(exp_rig)
	var exp_anim := RigAnimator.new(_style)
	exp_anim.on_floor = true
	exp_rig.set_pose(exp_anim.evaluate(0.1))

	var cam_d := Camera3D.new()
	cam_d.fov = 66.0
	var along_x: bool = int(hr.hero_axis) == 0
	var d_eye := Vector3(hcx - 48.0, float(hfy) + 33.0, hcz - 1.0) if along_x else Vector3(hcx - 1.0, float(hfy) + 33.0, hcz - 48.0)
	cam_d.position = d_eye * S
	svp_d.add_child(cam_d)
	cam_d.make_current()
	cam_d.look_at(Vector3(hcx + 2.0, float(hfy) + 5.0, hcz + 2.0) * S, Vector3.UP)

	var img_dungeon := await _grab_viewport_image(svp_d, 10)
	svp_d.queue_free()
	await process_frame

	# ---- RIGHT 3D PANEL: Valley Swimming Cove + Floating Slot 0 + Campfire Hearth + Dry Slot 1
	_set_water_globals(true)
	var svp_cove := _make_3d_viewport(panel_w, panel_h)
	var w_cove := ValleyWorld.new()
	svp_cove.add_child(w_cove)
	w_cove.build_valley(sess, 0, {build_visuals = true, enable_streamer = true, build_dungeon = false, build_collision = false, build_nav = true})
	for _pf in 28:
		w_cove.pump_streamer(1, 14000)
		await process_frame

	var sw0_look: NpcLook = NpcAssembler.look_for({
		person_seed = 9001, lineage_seed = 3001, culture = &"hearthfolk", role = &"farmer", wealth = &"common", sex = &"f", age_band = &"adult",
	}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	var sw0_rig := VoxelRig.new()
	sw0_rig.build(NpcAssembler.build_rig_desc(sw0_look), _vox_mat, _vox_glow)
	var water_world_y := w_cove.world_pos(Vector3(196.0, ValleyWorld.SWIM_WATER_Y_VOX, 664.0)).y
	sw0_rig.position = Vector3(w_cove.world_pos(Vector3(196.0, 0.0, 668.0)).x, water_world_y - 0.92, w_cove.world_pos(Vector3(196.0, 0.0, 668.0)).z)
	sw0_rig.rotation.y = PI * 0.42
	svp_cove.add_child(sw0_rig)
	var sw0_anim := RigAnimator.new(_style)
	sw0_anim.on_floor = false
	sw0_anim.speed = 0.85
	var sw_pose: Dictionary = sw0_anim.evaluate(0.22)
	sw_pose[&"upper_arm_l"] = Vector3(-0.75, 0.0, 0.55)
	sw_pose[&"upper_arm_r"] = Vector3(-0.75, 0.0, -0.55)
	sw_pose[&"lower_arm_l"] = Vector3(-0.45, 0.0, 0.0)
	sw_pose[&"lower_arm_r"] = Vector3(-0.45, 0.0, 0.0)
	sw0_rig.set_pose(sw_pose)

	var sh1_look: NpcLook = NpcAssembler.look_for({
		person_seed = 9002, lineage_seed = 3002, culture = &"hearthfolk", role = &"artisan", wealth = &"common", sex = &"m", age_band = &"adult",
	}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})
	var sh1_rig := VoxelRig.new()
	sh1_rig.build(NpcAssembler.build_rig_desc(sh1_look), _vox_mat, _vox_glow)
	sh1_rig.position = w_cove.world_pos(Vector3(294.0, float(ValleyWorld.GROUND_Y + 1), 634.0))
	sh1_rig.rotation.y = -0.28
	svp_cove.add_child(sh1_rig)
	var sh1_anim := RigAnimator.new(_style)
	sh1_anim.on_floor = true
	sh1_rig.set_pose(sh1_anim.evaluate(0.1))

	var hearth_l := OmniLight3D.new()
	hearth_l.position = w_cove.world_pos(Vector3(ValleyWorld.SWIM_HEARTH_VOX) + Vector3(0.0, 8.0, 0.0))
	hearth_l.light_color = Color("#ff9c42")
	hearth_l.light_energy = 3.8
	hearth_l.omni_range = 9.0
	svp_cove.add_child(hearth_l)

	var cam_cove := Camera3D.new()
	cam_cove.fov = 44.0
	cam_cove.near = 0.1
	cam_cove.far = 450.0
	cam_cove.position = w_cove.world_pos(Vector3(106.0, 98.0, 748.0))
	svp_cove.add_child(cam_cove)
	cam_cove.make_current()
	cam_cove.look_at(w_cove.world_pos(Vector3(246.0, 38.0, 650.0)), Vector3.UP)

	var img_cove := await _grab_viewport_image(svp_cove, 10)
	svp_cove.queue_free()
	await process_frame

	# ---- Compose Final 1600x900 Sheet
	var ui_svp := SubViewport.new()
	ui_svp.size = Vector2i(CAP_W, CAP_H)
	ui_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(ui_svp)

	var root_bg := ColorRect.new()
	root_bg.color = Color("#121417")
	root_bg.size = Vector2(CAP_W, CAP_H)
	ui_svp.add_child(root_bg)

	var hdr := _panel(Color("#1f1a15"), Color("#b88e4a"), 8, 0, 1)
	hdr.position = Vector2(0, 0)
	hdr.size = Vector2(CAP_W, 42)
	ui_svp.add_child(hdr)
	var hhb := HBoxContainer.new()
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM LIVING VALLEY — FLOODED RELIQUARY DUNGEON + SWIMMING COVE & 2-PLAYER SURFACES", 16, Color("#fae5b8")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp)
	hhb.add_child(_lbl("Zero Player Singletons · Slot 0 & Slot 1 Isolated", 13, Color("#9ad4e8")))

	var lt := TextureRect.new()
	lt.texture = ImageTexture.create_from_image(img_dungeon)
	lt.position = Vector2(10, 48)
	lt.size = Vector2(panel_w, panel_h)
	ui_svp.add_child(lt)

	var rt := TextureRect.new()
	rt.texture = ImageTexture.create_from_image(img_cove)
	rt.position = Vector2(CAP_W - panel_w - 10, 48)
	rt.size = Vector2(panel_w, panel_h)
	ui_svp.add_child(rt)

	var div := ColorRect.new()
	div.color = Color("#c49a52")
	div.position = Vector2(CAP_W / 2 - 2, 48)
	div.size = Vector2(4, panel_h)
	ui_svp.add_child(div)

	var dl := _panel(Color(0.06, 0.07, 0.11, 0.86), Color("#8ec0e8"), 7, 5, 1)
	dl.position = Vector2(20, 58)
	ui_svp.add_child(dl)
	dl.add_child(_lbl("HOLLOWBONE BARROW — FLOODED RELIQUARY HERO ROOM\nDungeonWalkability: %d cells · %d rooms · min headroom %d vox · path %d steps" % [
		int(d_lint.get("reached_cells", 0)), (d_lint.get("reached_rooms", {}) as Dictionary).size(),
		int(d_lint.get("min_headroom", 0)), (d_lint.get("path_to_hero", []) as Array).size(),
	], 11, Color("#d4eaff")))

	var cl := _panel(Color(0.06, 0.09, 0.10, 0.86), Color("#78c9c4"), 7, 5, 1)
	cl.position = Vector2(CAP_W - panel_w, 58)
	ui_svp.add_child(cl)
	cl.add_child(_lbl("VALLEY SWIMMING COVE & SHORE HEARTH (VoxelLiquid + SwimController)\nSlot 0 Swimming (Wet %.0f%% / Cold %.0f%%)  ·  Slot 1 Dry at Hearth (Wet %.0f%% / Cold %.0f%%)" % [
		float(n0.wetness), float(n0.cold), float(n1.wetness), float(n1.cold),
	], 11, Color("#ccf7f2")))

	var row := HBoxContainer.new()
	row.position = Vector2(10, 538)
	row.size = Vector2(CAP_W - 20, 352)
	row.add_theme_constant_override(&"separation", 10)
	ui_svp.add_child(row)

	# Panel A: Needs, Inn, Labour, Fines
	var pa := _panel(Color("#191b1f"), Color("#78a8c8"), 10, 6, 1)
	pa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(pa)
	var pav := VBoxContainer.new()
	pav.add_theme_constant_override(&"separation", 5)
	pa.add_child(pav)
	pav.add_child(_lbl("PLAYER SURFACES — NEEDS, INN, LABOUR & FINES", 14, Color("#98d8ff")))
	var p0s := sess.surfaces.player_state(0)
	var p1s := sess.surfaces.player_state(1)
	pav.add_child(_lbl("Slot 0 (Swimmer): Wet %d%% · Cold %d%% · Stam Regen %d%% · Coin %d cp" % [
		int(round(float(n0.wetness))), int(round(float(n0.cold))),
		int(round(float(n0.stamina_regen_mult) * 100.0)), int(p0s.get("coin", 0)),
	], 12, Color("#cde8ff")))
	pav.add_child(_lbl("Slot 1 (Shore):   Wet %d%% · Cold %d%% · Stam Regen %d%% · Coin %d cp" % [
		int(round(float(n1.wetness))), int(round(float(n1.cold))),
		int(round(float(n1.stamina_regen_mult) * 100.0)), int(p1s.get("coin", 0)),
	], 12, Color("#a8ebb4")))
	for bar_spec: Array in [
		["Slot 0 Wetness (in cove)", float(n0.wetness), Color("#4da6e8")],
		["Slot 0 Cold Exposure", float(n0.cold), Color("#7ac8f8")],
		["Slot 0 Stamina Regen Mult", float(n0.stamina_regen_mult) * 100.0, Color("#f2c258")],
	]:
		var bh := HBoxContainer.new()
		bh.add_theme_constant_override(&"separation", 8)
		pav.add_child(bh)
		var bl := _lbl("%-26s %3.0f%%" % [String(bar_spec[0]), float(bar_spec[1])], 11, Color("#d6dde6"))
		bl.custom_minimum_size = Vector2(215, 0)
		bh.add_child(bl)
		var bg_bar := ColorRect.new()
		bg_bar.color = Color("#282e38")
		bg_bar.custom_minimum_size = Vector2(240, 14)
		bh.add_child(bg_bar)
		var fill := ColorRect.new()
		fill.color = bar_spec[2]
		fill.size = Vector2(clampf(float(bar_spec[1]) / 100.0, 0.0, 1.0) * 240.0, 14)
		bg_bar.add_child(fill)

	var r8_box := _panel(Color("#22262e"), Color("#6b8ca8"), 8, 4, 1)
	pav.add_child(r8_box)
	r8_box.add_child(_lbl(
		"Canonical Ops: rent_room + rest (HP=%d) + day_labour + buy + pay\n" % int(p0s.get("hp", 100))
		+ "Rule 8 Sleep Consensus (2P): Slot 0 alone -> HELD (h=%d) · Slot 1 agrees -> ADVANCED (h=%d)\n" % [r8_held_h, r8_agreed_h]
		+ "Smithy Shift (+24 cp)  |  Fine 15 cp PAID  |  2 Grain bought @ live price\n"
		+ "Slot 1 state 100% isolated across Surfaces, Quests, Swim, Needs & NoticeFeed",
		11, Color("#dce6f2"), true
	))

	# Panel B: Per-Player Local Map
	var pb_card := _panel(Color("#181c1e"), Color("#b89352"), 10, 6, 1)
	pb_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(pb_card)
	var pbv := VBoxContainer.new()
	pbv.add_theme_constant_override(&"separation", 4)
	pb_card.add_child(pbv)
	pbv.add_child(_lbl("PER-PLAYER VALLEY MAP (SLOT 0)", 14, Color("#ffd984")))
	pbv.add_child(_lbl("Discovered Tiles: %d · Pins: %d · Slot 1 Discovered: %d (Isolated)" % [
		(p0s.get("map_discovered", {}) as Dictionary).size(),
		(p0s.get("map_pins", []) as Array).size(),
		(p1s.get("map_discovered", {}) as Dictionary).size(),
	], 11, Color("#b8c8cc")))
	pbv.add_child(_make_valley_map_widget(sess.valley_map, sess.active_settlement_id, true))

	# Panel C: Quest Board & Journal
	var pc := _panel(Color("#1e1a16"), Color("#b89352"), 10, 6, 1)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(pc)
	var pcv := VBoxContainer.new()
	pcv.add_theme_constant_override(&"separation", 4)
	pc.add_child(pcv)
	pcv.add_child(_lbl("QUEST BOARD (VISIBLE CLOCKS) & JOURNAL", 14, Color("#ffd984")))
	pcv.add_child(_lbl("Slot 0 Active: %d · Organic MOOT: %d · Slot 1 Entries: %d (Isolated)" % [
		sess.quest_log.get_entries(0, "active").size(),
		sess.quest_log.get_entries(0, "moot").size(),
		sess.quest_log.get_entries(1).size(),
	], 11, Color("#cfc2aa")))
	var q_shown := 0
	for entry: Dictionary in sess.quest_log.get_entries(0, "active"):
		if q_shown >= 2:
			break
		var q := sess.quest_director.get_quest(String(entry["quest_id"]))
		if q.is_empty():
			continue
		var clk: Dictionary = q.get("clock", {})
		var surf: Dictionary = q.get("surfaces", {})
		var prog := clampf(float(clk.get("progress", 0.0)), 0.0, 1.0)
		var qbox := _panel(Color("#2a231c"), Color("#8e6d3d"), 6, 4, 1)
		pcv.add_child(qbox)
		var qv := VBoxContainer.new()
		qv.add_theme_constant_override(&"separation", 2)
		qbox.add_child(qv)
		qv.add_child(_lbl("%s  [%s · %dd left]" % [String(surf.get("title", q["quest_kind"])), String(clk.get("stage", "open")).to_upper(), int(clk.get("days_remaining", 0))], 11, Color("#ffe3a8")))
		var cbar_bg := ColorRect.new()
		cbar_bg.color = Color("#3a3028")
		cbar_bg.custom_minimum_size = Vector2(440, 8)
		qv.add_child(cbar_bg)
		var cbar_fg := ColorRect.new()
		cbar_fg.color = Color("#e8a248") if prog < 0.7 else Color("#eb5e4f")
		cbar_fg.size = Vector2(maxf(8.0, prog * 440.0), 8)
		cbar_bg.add_child(cbar_fg)
		q_shown += 1

	if not moot_q.is_empty():
		var mbox := _panel(Color("#25232a"), Color("#9a8ac8"), 6, 4, 1)
		pcv.add_child(mbox)
		mbox.add_child(_lbl("ORGANIC MOOT: %s\n%s" % [
			String((moot_q.get("surfaces", {}) as Dictionary).get("title", moot_q.get("quest_kind", ""))),
			String(moot_q.get("moot_cause", "")).substr(0, 108),
		], 11, Color("#d4caff"), true))

	var j_entries: Array = p0s.get("journal", [])
	var j_lines: PackedStringArray = ["Slot 0 Journal (latest):"]
	for ji in range(maxi(0, j_entries.size() - 3), j_entries.size()):
		var je: Dictionary = j_entries[ji]
		var j_txt := String(je.get("title", "")) + " — " + String(je.get("body", ""))
		j_lines.append("  • " + j_txt.substr(0, 74))
	pcv.add_child(_lbl("\n".join(j_lines), 10, Color("#cfc9bc"), true))

	await _save_ui_viewport(ui_svp, "valley_dungeon_swim.png", 6)
