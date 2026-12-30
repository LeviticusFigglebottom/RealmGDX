extends SceneTree
## Dedicated Headless Verification Suite — Live Playtest Visual & UX Polish Fixes (Batch B).
##
## ARCH counts the mesh surfaces that are drawn above ground, 120 at most. Until 30 December it said 133 on the owner's build
## of 25 December: 37 of them were the barrow's wall pieces, whose holder the game hides while nobody is below
## (ValleyWorld._draw_levels), and the count asked each piece for its own flag alone. ARCH-P: with that holder wrongly left
## visible the same count is over the limit.
##
## Run TWICE headless and assert 0 failures, 0 leaked orphans, and bit-identical SHA-256 digest:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/test_live_play_fixes_b.gd

const MainMenuT := preload("res://scenes/menu/main_menu.gd")
const ValleyPauseMenuT := preload("res://scenes/valley/valley_pause_menu.gd")
const OnboardingT := preload("res://ui/screens/onboarding_overlay.gd")
const ChronicleViewerT := preload("res://ui/screens/chronicle_viewer_screen.gd")
const AtmosphereRigT := preload("res://world/weather/atmosphere_rig.gd")
const PropMatsT := preload("res://world/foliage/organic_prop_materials.gd")

var _passed: int = 0
var _failed: int = 0
var _digest_records: Array[Dictionary] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, msg: String, token: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, msg])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, msg])
		print("  [FAIL][%s] %s" % [tag, msg])
	_digest_records.append({"tag": tag, "ok": cond, "token": token})


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


static func _collect_visible_texts(node: Node, out: Array[String]) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is Label:
		var t := (node as Label).text.strip_edges()
		if t != "":
			out.append(t)
	elif node is Button:
		var t := (node as Button).text.strip_edges()
		if t != "":
			out.append(t)
	elif node is RichTextLabel:
		var t := (node as RichTextLabel).text.strip_edges()
		if t != "":
			out.append(t)
	for ch: Node in node.get_children():
		_collect_visible_texts(ch, out)


static func _is_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _is_upright(ch):
			return false
	return true


static func _rm_dir(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while item != "":
		if item != "." and item != "..":
			var full := path.path_join(item)
			if d.current_is_dir():
				_rm_dir(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _settle(frames: int = 3) -> void:
	for _i in frames:
		await process_frame


func _run() -> void:
	print("\n==========================================================================")
	print("LIVE PLAYTEST FIXES B -- BORDERLESS MENUS, ONBOARDING, FLAGS, FOG & ARCH")
	print("==========================================================================")

	await _settle(2)
	var base_orphans := _orphans()

	await _test_main_menu_borderless()
	await _test_pause_menu_borderless()
	await _test_onboarding_compact()
	await _test_chronicle_natural_filter_labels()
	_test_flagstone_cobble_shader()
	await _test_atmosphere_rig_fog_and_sun()
	await _test_valley_architecture_and_draw_calls()

	PropMatsT.clear_cache()
	await _settle(4)
	var final_orphans := _orphans()
	var orphan_delta := final_orphans - base_orphans
	_ok("ORPHANS", orphan_delta == 0,
		"0 orphan nodes leaked across entire Live Play Fixes B suite (baseline=%d after=%d delta=%d)" % [
			base_orphans, final_orphans, orphan_delta
		],
		"orph=%d" % orphan_delta)

	var digest := RealmRng.hash_variant(_digest_records)
	print("==========================================================================")
	print("LIVE_PLAY_FIXES_B_DIGEST=%s" % digest)
	print("LIVE_PLAY_FIXES_B_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------------------
# 1. MainMenu Borderless Cinematic Title Screen & Clean New Journey Flow
# ------------------------------------------------------------------------------

func _test_main_menu_borderless() -> void:
	print("\n-- 1. MainMenu Borderless Title, Vignette, Hidden RealmToolsButton & Clean New Journey --")
	var tmp := OS.get_user_data_dir().path_join("livefix_b_menu_tmp")
	_rm_dir(tmp)
	DirAccess.make_dir_recursive_absolute(tmp.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(tmp.path_join("prefs"))

	var menu: MainMenu = MainMenuT.new()
	menu.saves_root = tmp.path_join("saves")
	menu.prefs_dir = tmp.path_join("prefs")
	menu.enable_backdrop = true
	menu.auto_quit_on_exit = false
	root.add_child(menu)
	await _settle(2)

	var nav_panel := menu.find_child("NavPanel", true, false) as PanelContainer
	var nav_sb := nav_panel.get_theme_stylebox(&"panel", &"PanelContainer") if nav_panel != null else null
	var vignette := menu.find_child("TitleCinematicVignette", true, false) as TextureRect
	var eyebrow := menu.find_child("TitleEyebrowLabel", true, false) as Label
	var tools_btn := menu.find_child("RealmToolsButton", true, false) as Button
	var new_btn := menu.find_child("NewGameButton", true, false) as Button
	var new_norm_sb := new_btn.get_theme_stylebox(&"normal", &"Button") if new_btn != null else null

	var vis_btns := 0
	if nav_panel != null:
		for ch: Node in nav_panel.find_children("*", "Button", true, false):
			if (ch as Button).visible:
				vis_btns += 1

	var borderless_ok := (
		nav_panel != null
		and (nav_sb is StyleBoxEmpty)
		and nav_sb.content_margin_left >= 26.0
		and vignette != null and vignette.visible and (vignette.texture is GradientTexture2D)
		and eyebrow != null and (not eyebrow.visible)
		# UI overhaul S01: the title actions are gilt plaques from the kit (never a flat box), text at 18 du or more.
		and new_btn != null and new_norm_sb != null and not (new_norm_sb is StyleBoxEmpty) and not (new_norm_sb is StyleBoxFlat)
		and new_btn.get_theme_font_size(&"font_size") >= 18
		and _is_upright(menu)
	)
	_ok("MENU", borderless_ok,
		"MainMenu NavPanel uses borderless StyleBoxEmpty over feathered GradientTexture2D vignette with kit plaque buttons (>= 18 du text)",
		"nav_empty=%s|vig=%s|eyebrow_vis=%s" % [str(nav_sb is StyleBoxEmpty), str(vignette != null and vignette.visible), str(eyebrow != null and eyebrow.visible)])

	var tools_hidden_ok := tools_btn != null and (not tools_btn.visible) and vis_btns <= 5 and vis_btns == 4
	# Confirm programmatic toggle_realm_tools() API still works for tests
	menu.toggle_realm_tools()
	var api_open := menu.is_realm_tools_open()
	menu.toggle_realm_tools()
	var api_closed := not menu.is_realm_tools_open()
	_ok("MENU", tools_hidden_ok and api_open and api_closed,
		"RealmToolsButton hidden on live Title Screen (visible=false), <=5 primary actions (%d), toggle API intact" % vis_btns,
		"tools_vis=%s|btns=%d" % [str(tools_btn != null and tools_btn.visible), vis_btns])

	# Verify New Journey screen has ZERO formal dev jargon ("Check Forecast", "LIVE THEME PREVIEW", "HASH ", "Schema v2")
	menu.start_new_game_flow(1)
	await _settle(2)
	var nj_texts: Array[String] = []
	_collect_visible_texts(menu, nj_texts)
	menu.set_wizard_step(0)
	await _settle(2)
	_collect_visible_texts(menu, nj_texts)
	var bad_nj: Array[String] = []
	for s: String in nj_texts:
		for tok: String in ["Check Forecast", "LIVE THEME PREVIEW", "HASH ", "Schema v2", "276 knobs"]:
			if s.find(tok) >= 0:
				bad_nj.append(tok)
	_ok("MENU", bad_nj.is_empty(),
		"New Journey flow scrubbed of dev-tool jargon (bad_hits=%s)" % str(bad_nj),
		"nj_bad=%d" % bad_nj.size())

	menu.show_screen(MainMenu.SCREEN_TITLE)
	root.remove_child(menu)
	menu.free()
	_rm_dir(tmp)
	await _settle(2)


# ------------------------------------------------------------------------------
# 2. ValleyPauseMenu Gilt Arch Column (kit art, no flat boxes, no "PAUSED" banner)
# ------------------------------------------------------------------------------

func _test_pause_menu_borderless() -> void:
	print("\n-- 2. ValleyPauseMenu Gilt Arch Column (kit art) & Zero 'PAUSED' Banner --")
	var pm: ValleyPauseMenu = ValleyPauseMenuT.new()
	root.add_child(pm)
	pm.visible = true
	await _settle(2)

	var panel := pm.find_child("PauseRoot", true, false) as PanelContainer
	var panel_sb := panel.get_theme_stylebox(&"panel", &"PanelContainer") if panel != null else null
	var eyebrow := pm.find_child("PauseEyebrow", true, false) as Label
	var res_btn := pm.find_child("ResumeButton", true, false) as Button
	var res_sb := res_btn.get_theme_stylebox(&"normal") if res_btn != null else null
	var dim := pm.find_child("PauseDim", true, false) as ColorRect
	var panel_rect := pm.get_panel_rect()

	var texts: Array[String] = []
	_collect_visible_texts(pm, texts)
	var has_paused_spam := false
	for t: String in texts:
		if t.to_upper() == "PAUSED":
			has_paused_spam = true

	# UI overhaul S05: the column is the kit's gilt arch (drawn nine-slice art, never a StyleBoxFlat/Empty box),
	# docked at the left safe edge (400 du wide, 32 du in) over a 50% dim; Resume is the lacquered primary plaque.
	var art_panel := panel_sb != null and not (panel_sb is StyleBoxFlat) and not (panel_sb is StyleBoxEmpty)
	var art_resume := res_sb != null and not (res_sb is StyleBoxFlat) and not (res_sb is StyleBoxEmpty)
	var ok_pm := (
		panel != null
		and art_panel
		and dim != null and is_equal_approx(dim.color.a, 0.5)
		and is_equal_approx(panel_rect.size.x, 400.0) and panel_rect.position.x >= 32.0 and panel_rect.size.y <= 836.0
		and eyebrow != null and eyebrow.text.to_upper() != "PAUSED"
		and (not has_paused_spam)
		and res_btn != null and art_resume and res_btn.theme_type_variation == &"PrimaryButton"
		and pm.fits_viewport(Vector2(1280, 720))
		and _is_upright(pm)
	)
	_ok("PAUSE", ok_pm,
		"ValleyPauseMenu is a gilt arch column (kit art) docked left over a 50% dim with zero 'PAUSED' banner & fits 720p",
		"art_panel=%s|art_resume=%s|rect=%s|paused_spam=%s" % [str(art_panel), str(art_resume), str(panel_rect), str(has_paused_spam)])

	root.remove_child(pm)
	pm.free()
	await _settle(2)


# ------------------------------------------------------------------------------
# 3. OnboardingOverlay Compact Sizing (<= 220 px, Zero "SLOT 0" Dev Text)
# ------------------------------------------------------------------------------

func _test_onboarding_compact() -> void:
	print("\n-- 3. OnboardingOverlay Compact Height (<= 220 px) & Zero 'SLOT 0' Dev Text --")
	var stage := Control.new()
	stage.size = Vector2(1600.0, 900.0)
	root.add_child(stage)

	var ov: OnboardingOverlay = OnboardingT.new()
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.viewport_h_override = 900
	stage.add_child(ov)
	ov.bind_slot(0, null, null, "Marta at the Sunken Flagon still keeps your father's ledger behind the bar.")
	await _settle(2)

	var card := ov.get_node_or_null("OnboardingAnchor/OnboardingCard") as PanelContainer
	var card_sb := card.get_theme_stylebox(&"panel", &"PanelContainer") if card != null else null
	var max_h := 0.0
	var max_min_h := 0.0
	var slot_text_hits := 0
	var anchors_ok := true

	for beat_i in OnboardingOverlay.beat_count():
		await _settle(1)
		if card != null:
			max_h = maxf(max_h, card.size.y)
			max_min_h = maxf(max_min_h, card.get_combined_minimum_size().y)
			if not is_zero_approx(card.anchor_top) or not is_zero_approx(card.anchor_bottom) or card.size_flags_vertical != Control.SIZE_SHRINK_BEGIN:
				anchors_ok = false
		var texts: Array[String] = []
		_collect_visible_texts(ov, texts)
		for t: String in texts:
			if t.to_upper().find("SLOT ") >= 0:
				slot_text_hits += 1
		if beat_i < OnboardingOverlay.beat_count() - 1:
			ov.advance_step(0)

	var ok_ov := (
		card != null
		and card_sb != null and not (card_sb is StyleBoxFlat)   # overhaul: the hud_iron wash art, never a bordered flat panel
		and anchors_ok
		and max_h > 80.0 and max_h <= 220.0
		and max_min_h <= 220.0
		and slot_text_hits == 0
		and _is_upright(ov)
	)
	_ok("ONBOARD", ok_ov,
		"OnboardingCard stays compact across all 5 beats (max_h=%.1fpx, max_min_h=%.1fpx <= 220px), hud_iron wash card (no flat bordered panel), 0 'SLOT' text" % [
			max_h, max_min_h
		],
		"h=%.0f|minh=%.0f|slot_hits=%d" % [max_h, max_min_h, slot_text_hits])

	root.remove_child(stage)
	stage.free()
	await _settle(2)


# ------------------------------------------------------------------------------
# 4. ChronicleViewerScreen Natural RPG Filter Labels
# ------------------------------------------------------------------------------

func _test_chronicle_natural_filter_labels() -> void:
	print("\n-- 4. ChronicleViewerScreen Natural RPG Filter Labels (Zero 'FILTER:' Chrome) --")
	var scr: ChronicleViewerScreen = ChronicleViewerT.new()
	root.add_child(scr)
	await _settle(2)

	var fbtn := scr.find_child("FilterCycleBtn", true, false) as Button
	var lbl_all := fbtn.text if fbtn != null else ""
	var m1 := scr.cycle_filter_mode()
	var lbl_wl := fbtn.text if fbtn != null else ""
	var m2 := scr.cycle_filter_mode()
	var lbl_loc := fbtn.text if fbtn != null else ""
	var m3 := scr.cycle_filter_mode()
	var lbl_back := fbtn.text if fbtn != null else ""

	var ok_chr := (
		fbtn != null
		and lbl_all == "All Entries"
		and m1 == &"worldline" and lbl_wl == "World Events"
		and m2 == &"local" and lbl_loc == "Local Tales"
		and m3 == &"all" and lbl_back == "All Entries"
		and lbl_all.find("FILTER:") < 0
	)
	_ok("CHRONICLE", ok_chr,
		"ChronicleViewerScreen filter button cycles natural RPG labels ('%s' -> '%s' -> '%s')" % [lbl_all, lbl_wl, lbl_loc],
		"%s|%s|%s" % [lbl_all, lbl_wl, lbl_loc])

	root.remove_child(scr)
	scr.free()
	await _settle(2)


# ------------------------------------------------------------------------------
# 5. Flagstone Cobblestone Shader (Zero Polka-Dot Circular Domes)
# ------------------------------------------------------------------------------

func _test_flagstone_cobble_shader() -> void:
	print("\n-- 5. terrain_splat_organic.gdshader Flagstone Cobblestone Verification --")
	var sh := ResourceLoader.load("res://shaders/terrain_splat_organic.gdshader") as Shader
	var code := sh.code if sh != null else ""
	var uniforms := sh.get_shader_uniform_list() if sh != null else []
	var has_flagstone_math := code.find("rect_sdf") >= 0 and code.find("half_w") >= 0 and code.find("half_h") >= 0
	var has_polka_dot := code.find("1.0 - r2 * 0.88") >= 0 or code.find("dot(d, d)") >= 0
	var ok_sh := sh != null and uniforms.size() >= 15 and has_flagstone_math and (not has_polka_dot)
	_ok("SHADER", ok_sh,
		"terrain_splat_organic.gdshader compiles cleanly (%d uniforms) with beveled rectangular flagstone math and zero circular polka-dots" % uniforms.size(),
		"u=%d|flag=%s|polka=%s" % [uniforms.size(), str(has_flagstone_math), str(has_polka_dot)])


# ------------------------------------------------------------------------------
# 6. AtmosphereRig Crisp Daylight Fog & Contrast Calibration
# ------------------------------------------------------------------------------

func _test_atmosphere_rig_fog_and_sun() -> void:
	print("\n-- 6. AtmosphereRig Clear/Overcast/Fog Calibration (Zero Milky Foreground Washout) --")
	var rig: AtmosphereRig = AtmosphereRigT.new()
	root.add_child(rig)
	var wsim := WeatherClimateSim.new(12345, "temperate_meadow", 720, true)

	wsim.set_weather_override("clear", "Summer", 14, 70, 220, 220, 0, 800, 1500)
	var clear_tel := rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	var clear_fog := rig.world_env.environment.fog_density
	var clear_aerial := rig.world_env.environment.fog_aerial_perspective
	var clear_sun := float(clear_tel["sun_energy"])

	wsim.set_weather_override("overcast", "Spring", 13, 100, 210, 160, 0, 420, 7800)
	var over_tel := rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	var over_fog := rig.world_env.environment.fog_density

	wsim.set_weather_override("fog", "Spring", 11, 50, 200, 130, 0, 140, 8200)
	var fog_tel := rig.apply_snapshot(wsim.get_snapshot(), {"apply_shader_globals": false})
	var mist_fog := rig.world_env.environment.fog_density

	var ok_atmo := (
		clear_fog <= 0.0008 and clear_fog >= 0.0003
		and clear_aerial >= 0.40
		and clear_sun >= 2.0
		and over_fog <= 0.0018 and over_fog >= 0.0008
		and mist_fog <= 0.0070 and mist_fog > over_fog
		and String(clear_tel["weather_state"]) == "clear"
		and String(over_tel["weather_state"]) == "overcast"
		and String(fog_tel["weather_state"]) == "fog"
	)
	_ok("ATMO", ok_atmo,
		"AtmosphereRig calibrated crisp fog (clear=%.5f aerial=%.2f sun=%.2f, overcast=%.5f, spring_fog=%.5f)" % [
			clear_fog, clear_aerial, clear_sun, over_fog, mist_fog
		],
		"cf=%.5f|of=%.5f|mf=%.5f" % [clear_fog, over_fog, mist_fog])

	rig.teardown()
	root.remove_child(rig)
	rig.free()
	await _settle(2)


# ------------------------------------------------------------------------------
# 7. Enriched Half-Timber Belorgard Architecture, Grounding & Draw-Call Budget
# ------------------------------------------------------------------------------

## [the surfaces of all meshes under `at` that are drawn, the MultiMeshes with something in them].
static func _surfaces_drawn(at: Node) -> Array[int]:
	var out: Array[int] = [0, 0]
	var stack: Array[Node] = [at]
	while not stack.is_empty():
		var cur := stack.pop_back() as Node
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.is_visible_in_tree() and mi.mesh != null:
				out[0] += mi.mesh.get_surface_count()
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.is_visible_in_tree() and mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
				out[1] += 1
		for ch in cur.get_children():
			stack.append(ch)
	return out


func _test_valley_architecture_and_draw_calls() -> void:
	print("\n-- 7. Enriched Belorgard Half-Timber Architecture, Voxel Scene Budget & 0 Floating --")
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	var vw := ValleyWorld.new()
	vw.name = "LiveFixesBValleyWorld"
	root.add_child(vw)
	vw.build_valley(sess, 0, {
		build_visuals = true,
		enable_streamer = false,
		build_dungeon = true,
		build_collision = true,
		build_nav = true,
		foliage_density = 0.72,
	})
	await _settle(3)

	var dc := vw.get_draw_call_estimate()
	var floating := 0
	var bldgs := vw.landscape.building_records
	for rec: Dictionary in bldgs:
		var fmin := float(rec.get("footprint_min_y", 999.0))
		var tmin := float(rec.get("terrain_min_y", 0.0))
		if fmin > tmin - 0.5 or not bool(rec.get("grounded", false)):
			floating += 1

	# The world track (6eb8c239) replaced the batched half-timber kit (ValleyArch_dark_beam / _dressed_ashlar /
	# ValleyEmissive_window_glow) with voxel craft: one craft chunk per 64 m and one for the town. Hold the same
	# scene budget test_overhaul_p4_valley_world P4-06 holds (mesh surfaces vs MultiMesh nodes), not the old 180 total.
	var drawn := _surfaces_drawn(vw)
	var mesh_surfaces: int = drawn[0]
	var multimeshes: int = drawn[1]
	var ok_arch := (
		mesh_surfaces <= 120
		and multimeshes <= 560
		and bldgs.size() >= 14
		and floating == 0
	)
	_ok("ARCH", ok_arch,
		"Belorgard architecture: voxel scene budget (<= 120 mesh surfaces, <= 560 MultiMeshes), >= 14 structures, 0 floating (dc=%d, mesh_surfaces=%d, multimeshes=%d, structures=%d, floating=%d)" % [
			dc, mesh_surfaces, multimeshes, bldgs.size(), floating
		],
		"ms=%d|mm=%d|b=%d|f=%d" % [mesh_surfaces, multimeshes, bldgs.size(), floating])
	var walls := vw.get_node_or_null(^"ValleySmallDungeon/DungeonVisuals") as Node3D
	var over := 0
	if walls != null:
		vw.set_process(false)                      # (it would hide them again)
		walls.visible = true
		over = _surfaces_drawn(vw)[0]
	_ok("ARCH-P", over > 120, "PLANTED FAULT: the barrow's walls left visible above ground are over the limit (mesh_surfaces=%d)" % over, "p=%d" % over)

	vw.queue_free()
	await _settle(4)
