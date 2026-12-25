extends SceneTree
## Playable Live Wiring Wave 4 — End-to-End Verification Suite (29 Gates).
##
## Run headless twice to confirm bit-identical DETERMINISTIC_DIGEST:
##   Godot --headless --path game --script res://tests/wave4/test_playable_wave4_wiring.gd

const LandsCount := preload("res://tests/country/lands_count.gd")
const LauncherScript := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0
var _failures: Array[String] = []
var _digest: Dictionary = {}


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		var msg := "%s%s" % [label, (" — " + detail) if detail != "" else ""]
		_failures.append(msg)
		print("  [FAIL] " + msg)


func _render_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _image_distinct_bucket_count(img: Image) -> int:
	if img == null or img.is_empty():
		return 0
	var seen := {}
	var step_x := maxi(1, img.get_width() / 32)
	var step_y := maxi(1, img.get_height() / 24)
	for y in range(0, img.get_height(), step_y):
		for x in range(0, img.get_width(), step_x):
			var c := img.get_pixel(x, y)
			var k := "%d,%d,%d" % [int(c.r * 16.0), int(c.g * 16.0), int(c.b * 16.0)]
			seen[k] = true
	return seen.size()


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== Playable Live Wiring Wave 4 Verification Suite ===")
	if DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	await _render_frames(2)
	var base_orphans := _orphan_count()
	var base_amb_fx := _ambience_fx_count()

	var tmp_root := OS.get_user_data_dir().path_join("wave4_wiring_test")
	var prefs_dir := tmp_root.path_join("prefs")
	var saves_dir := tmp_root.path_join("saves")
	DirAccess.make_dir_recursive_absolute(prefs_dir)
	DirAccess.make_dir_recursive_absolute(saves_dir)

	var launcher: RealmLauncher = LauncherScript.new()
	launcher.name = "RealmLauncher"
	launcher.prefs_dir = prefs_dir
	launcher.saves_root = saves_dir
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	root.add_child(launcher)
	await _render_frames(4)

	# --------------------------------------------------------------------------
	# G01: Live LivingValley Boot through RealmLauncher
	# --------------------------------------------------------------------------
	print("== 1. Live LivingValley Boot & Astronomy/Cartography HUD Pill")
	var launch_res := launcher.start_world_from_config({
		"scene": RealmLauncher.SCENE_VALLEY,
		"seed": 4242,
		"jump_in_year": 50,
		"enable_autosave": false,
	})
	await _render_frames(4)
	await _physics_frames(2)

	var valley: LivingValley = launcher.active_world as LivingValley
	var orch: WorldHudOrchestrator = valley.hud_orchestrator if valley != null else null
	var dc: DevConsole = orch.dev_console if orch != null else null
	_ok(
		bool(launch_res.get("ok", false)) and valley != null and orch != null and dc != null,
		"G01 LivingValley boots cleanly with WorldHudOrchestrator & DevConsole",
		"settlement=%s" % (valley.session.settlement_name() if valley != null and valley.session != null else "none")
	)

	# --------------------------------------------------------------------------
	# G02: Subtle Live Astronomy Moon/Weather & Cartography Coords HUD Pill
	# --------------------------------------------------------------------------
	# The quiet HUD: the sky line is off while walking and comes when it is asked for (`force_ambient_atlas_pill`).
	var pill := orch.atlas_status_pill
	var pill_quiet := pill != null and not pill.visible and not orch.show_atlas_pill
	orch.show_atlas_pill = true
	orch.refresh_atlas_pill()
	orch._sync_suppression()
	await _render_frames(1)
	var pill_rect := Rect2(pill.position, pill.size) if pill != null else Rect2()
	var cal_rect := Rect2(orch.calendar_hud.position, orch.calendar_hud.size) if orch.calendar_hud != null else Rect2()
	var pill_no_overlap := (not pill_rect.intersects(cal_rect)) and pill_rect.position.x > 505.0
	_ok(
		pill_quiet and pill != null and pill.visible and orch.show_atlas_pill and not orch.route_open_map_to_atlas
		and is_zero_approx(pill.rotation) and pill_no_overlap and orch.is_all_upright(),
		"G02 Live Astronomy/Cartography HUD Pill quiet until asked for, then visible, upright & zero-overlap with CalendarHud/StatusCard",
		"pill_rect=%s cal_rect=%s" % [str(pill_rect), str(cal_rect)]
	)

	# --------------------------------------------------------------------------
	# G03: `open_map` opens the one drawn map; the atlas is the builders' console's alone
	# --------------------------------------------------------------------------
	print("== 2. Fog-of-War AtlasCompassOverlay, Survey & Astronomy Compass Strip")
	var open_ev := InputEventAction.new()
	open_ev.action = &"open_map"
	open_ev.pressed = true
	var handled_open := orch.dispatch_input_event(open_ev)
	await _render_frames(2)
	var one_map := orch.screens_host.is_open() and orch.screens_host.map_screen.is_visible_in_tree() and not orch.is_atlas_open()
	one_map = one_map and orch.screens_host.map_screen.find_child("AtlasButton", true, false) == null
	orch.close_screens()
	dc.run_command("atlas open")
	await _render_frames(3)
	_ok(
		handled_open and one_map and not orch.screens_host.is_open() and orch.is_atlas_open() and orch.atlas_overlay != null and orch.atlas_overlay.visible
		and (not pill.visible) and orch.is_all_upright(),
		"G03 Canonical `open_map` opens the one drawn map, the console the AtlasCompassOverlay, which hides the HUD Pill",
		"open=%s upright=%s" % [str(orch.is_atlas_open()), str(orch.is_all_upright())]
	)

	# --------------------------------------------------------------------------
	# G04: Live CartographySim Fog-of-War Map Texture Rendered Inside Overlay
	# --------------------------------------------------------------------------
	var img_before := orch.atlas_overlay.get_map_image()
	var img_hash_before := CartographySim.image_sha256(img_before) if img_before != null else ""
	var distinct_colors := _image_distinct_bucket_count(img_before)
	var survey_before := orch.atlas_overlay.get_survey_summary()
	_ok(
		img_before != null and img_before.get_width() == AtlasCompassOverlay.MAP_IMG_W
		and img_before.get_height() == AtlasCompassOverlay.MAP_IMG_H
		and distinct_colors >= 8 and int(survey_before.get("charted_cells", 0)) > 0,
		"G04 Live illuminated Fog-of-War map texture rendered with terrain + fog contrast",
		"%dx%d buckets=%d charted=%d sha=%s" % [
			img_before.get_width() if img_before != null else 0,
			img_before.get_height() if img_before != null else 0,
			distinct_colors, int(survey_before.get("charted_cells", 0)), img_hash_before.substr(0, 10),
		]
	)

	# --------------------------------------------------------------------------
	# G05: `survey` Command Increases Revealed Fog-of-War Cells & Updates Map Texture
	# --------------------------------------------------------------------------
	var r_survey := dc.run_command("survey")
	var sd: Dictionary = r_survey.get("data", {}) as Dictionary
	var r_pin := dc.run_command("atlas pin treasure Sunken Cairn")
	await _render_frames(1)
	var img_after := orch.atlas_overlay.get_map_image()
	var img_hash_after := CartographySim.image_sha256(img_after) if img_after != null else ""
	_ok(
		bool(r_survey.get("ok", false)) and bool(r_pin.get("ok", false))
		and int(sd.get("revealed_after", 0)) > int(sd.get("revealed_before", 0))
		and int(sd.get("newly_charted", 0)) > 0
		and img_hash_after != "" and img_hash_after != img_hash_before,
		"G05 `survey` increases revealed Fog-of-War cells & `atlas pin` updates live rendered map",
		"before=%d after=%d (+%d) new_sha=%s" % [
			int(sd.get("revealed_before", 0)), int(sd.get("revealed_after", 0)),
			int(sd.get("newly_charted", 0)), img_hash_after.substr(0, 10),
		]
	)

	# --------------------------------------------------------------------------
	# G06: Live AstronomyOmensSim Moon/Tide/Omen Header Parity + Blood Moon Preview
	# --------------------------------------------------------------------------
	var sim_eph := orch.astronomy_sim.get_current_ephemeris()
	var ui_cel := orch.atlas_overlay.get_celestial_summary()
	var live_match := (
		String(ui_cel.get("lunar_phase", "")) == String(sim_eph.get("lunar_phase", ""))
		and String(ui_cel.get("tide_regime", "")) == String(sim_eph.get("tide_regime", ""))
		and int(ui_cel.get("tide_level_mm", -1)) == int(sim_eph.get("tide_level_mm", -2))
	)
	var r_bm := dc.run_command("sky blood_moon")
	var bm_cel := orch.atlas_overlay.get_celestial_summary()
	var r_ec := dc.run_command("sky eclipse")
	var ec_d: Dictionary = r_ec.get("data", {}) as Dictionary
	var r_clr := dc.run_command("sky clear")
	_ok(
		live_match and bool(r_bm.get("ok", false)) and bool(bm_cel.get("is_blood_moon", false))
		and String(bm_cel.get("primary_omen", "")) == "omen_blood_moon"
		and bool(r_ec.get("ok", false)) and bool(ec_d.get("is_solar_eclipse", false))
		and bool(r_clr.get("ok", false)),
		"G06 AstronomyOmensSim Moon/Tide/Omen strip matches live sim + Blood Moon/Eclipse preview works",
		"phase=%s tide=%s bm=%s ec=%s" % [
			String(sim_eph.get("lunar_phase", "")), String(sim_eph.get("tide_regime", "")),
			str(bm_cel.get("is_blood_moon", false)), str(ec_d.get("is_solar_eclipse", false)),
		]
	)

	# --------------------------------------------------------------------------
	# G07: Close AtlasCompassOverlay via Canonical `open_map` Action
	# --------------------------------------------------------------------------
	var handled_close := orch.dispatch_input_event(open_ev)
	await _render_frames(2)
	_ok(
		handled_close and (not orch.is_atlas_open()) and pill.visible,
		"G07 Canonical `open_map` closes AtlasCompassOverlay & restores Astronomy/Cartography HUD Pill"
	)

	# --------------------------------------------------------------------------
	# G08–G11: Expanded 7-Chapter WorldCodexModel (540+ Entries, 0 Dupes, 2P Isolation)
	# --------------------------------------------------------------------------
	print("== 3. Expanded 7-Chapter WorldCodexModel (540+ Entries) & WorldCodexScreen")
	var cm := orch.ensure_codex_model()
	var ch_order := cm.get_chapter_order()
	var ch_counts := cm.chapter_counts()
	var total_entries := cm.total_entry_count()
	var seen_ids := {}
	var dup_count := 0
	for cid: String in ch_order:
		for eid: String in cm.get_chapter_entry_ids(cid):
			if seen_ids.has(eid):
				dup_count += 1
			seen_ids[eid] = true
	_ok(
		total_entries >= 540 and ch_order.size() >= 7 and dup_count == 0
		and seen_ids.size() == total_entries and int(ch_counts.get(WorldCodexModel.CHAPTER_ARCHITECTURE, 0)) == 132
		and int(ch_counts.get(WorldCodexModel.CHAPTER_BIOMES, 0)) == LandsCount.many(),
		"G08 Live WorldCodexModel indexes >= 540 entries across >= 7 chapters with 0 duplicate IDs",
		"total=%d chapters=%d dupes=%d" % [total_entries, ch_order.size(), dup_count]
	)

	var stats := cm.get_stats()
	var by_kind: Dictionary = stats.get("institutions_by_kind", {}) as Dictionary
	var inst_count := int(ch_counts.get(WorldCodexModel.CHAPTER_INSTITUTIONS, 0))
	_ok(
		inst_count == 50
		and int(by_kind.get("guild", 0)) == 6
		and int(by_kind.get("college", 0)) == 4
		and int(by_kind.get("syndicate", 0)) == 3
		and int(by_kind.get("ore", 0)) == 7
		and int(by_kind.get("law", 0)) == 4
		and int(by_kind.get("road", 0)) == 8
		and int(by_kind.get("breed", 0)) == 6
		and int(by_kind.get("estate", 0)) == 3
		and int(by_kind.get("press", 0)) == 5
		and int(by_kind.get("merc", 0)) == 4,
		"G09 Chapter 7 (Institutions & Realms) indexes all 50 entries (6+4+3+7+4+8+6+3+5+4)",
		"by_kind=%s" % str(by_kind)
	)

	# 2P Slot-Scoped Discovery Isolation on Chapter 7 + Live WorldCodexScreen render
	cm.register_slot(0)
	cm.register_slot(1)
	var d0_a := cm.discover_entry(0, "inst:guild_smiths", "wave4_test", 1500)
	var d0_b := cm.discover_entry(0, "inst:ore_silver_galena", "wave4_test", 1501)
	var d1_a := cm.discover_entry(1, "inst:law_elective_witan", "wave4_test", 1502)
	var iso_ok := (
		bool(d0_a.get("ok", false)) and bool(d0_b.get("ok", false)) and bool(d1_a.get("ok", false))
		and cm.is_discovered(0, "inst:guild_smiths") and not cm.is_discovered(1, "inst:guild_smiths")
		and cm.is_discovered(0, "inst:ore_silver_galena") and not cm.is_discovered(1, "inst:ore_silver_galena")
		and cm.is_discovered(1, "inst:law_elective_witan") and not cm.is_discovered(0, "inst:law_elective_witan")
	)
	var open_cx := valley.action_open_codex(WorldCodexModel.CHAPTER_INSTITUTIONS, "hearthfolk")
	await _render_frames(2)
	var cx_upright := orch.codex_screen != null and bool(orch.codex_screen.audit_upright_controls().get("ok", false))
	var cx_vis_cnt := orch.codex_screen.get_visible_entry_ids().size() if orch.codex_screen != null else 0
	valley.action_close_codex()
	await _render_frames(1)
	_ok(
		iso_ok and bool(open_cx.get("ok", false)) and cx_upright and cx_vis_cnt == 50,
		"G10 Strict 2P slot isolation on Chapter 7 + WorldCodexScreen renders 50 Institutions upright",
		"slot0_disc=%d slot1_disc=%d vis=%d" % [
			cm.get_slot_discovered_ids(0).size(), cm.get_slot_discovered_ids(1).size(), cx_vis_cnt,
		]
	)

	var default_cm := WorldCodexModel.new(42, null, true)
	_ok(
		default_cm.get_chapter_order().size() == 6 and not default_cm.include_institutions,
		"G11 Default WorldCodexModel preserves 6-chapter MainMenu/GrandAudit contract",
		"default_total=%d" % default_cm.total_entry_count()
	)

	# --------------------------------------------------------------------------
	# G12–G25: All 13 Wave 4 Live DevConsole Commands Inside LivingValley
	# --------------------------------------------------------------------------
	print("== 4. All 13 Wave 4 Live DevConsole Subsystems")
	orch.set_dev_console_open(true)
	await _render_frames(1)

	var r_atlas := dc.run_command("atlas status")
	var at_d: Dictionary = r_atlas.get("data", {}) as Dictionary
	_ok(
		bool(r_atlas.get("ok", false)) and not (r_atlas.get("lines", []) as Array).is_empty()
		and int(at_d.get("revealed_cells", 0)) > 0 and int(at_d.get("faith_count", 0)) >= 1
		and String(at_d.get("cartography_state_hash", "")) != "",
		"G12 DevConsole `atlas status` reports both live Cartography/Astronomy & Post-M14 Atlas telemetry",
		"charted=%d cov_bps=%d" % [int(at_d.get("revealed_cells", 0)), int(at_d.get("coverage_bps", 0))]
	)

	var r_surv2 := dc.run_command("survey")
	var s2_d: Dictionary = r_surv2.get("data", {}) as Dictionary
	_ok(
		bool(r_surv2.get("ok", false)) and int(s2_d.get("revealed_after", 0)) >= int(s2_d.get("revealed_before", 0))
		and String(s2_d.get("state_hash", "")) != "",
		"G13 DevConsole `survey` expands Fog-of-War & returns deterministic Cartography hash",
		"charted=%d (+%d)" % [int(s2_d.get("revealed_after", 0)), int(s2_d.get("newly_charted", 0))]
	)

	var r_sky := dc.run_command("sky")
	var r_omen := dc.run_command("omen status")
	var sky_d: Dictionary = r_sky.get("data", {}) as Dictionary
	_ok(
		bool(r_sky.get("ok", false)) and bool(r_omen.get("ok", false))
		and String(sky_d.get("lunar_phase", "")) != "" and String(sky_d.get("tide_regime", "")) != ""
		and String(sky_d.get("state_hash", "")) != "",
		"G14 DevConsole `sky` & `omen` return live AstronomyOmensSim ephemeris, tides & constellations",
		"moon=%s tide=%s" % [String(sky_d.get("lunar_phase", "")), String(sky_d.get("tide_regime", ""))]
	)

	var r_guilds := dc.run_command("guilds")
	var gd: Dictionary = r_guilds.get("data", {}) as Dictionary
	_ok(
		bool(r_guilds.get("ok", false)) and int(gd.get("guild_count", 0)) == 6
		and String(gd.get("state_hash", "")) != "",
		"G15 DevConsole `guilds` reports all 6 live CraftGuildSim Chronicle charters & tariffs",
		"guilds=%d hash=%s" % [int(gd.get("guild_count", 0)), String(gd.get("state_hash", "")).substr(0, 10)]
	)

	var r_mercs := dc.run_command("mercs")
	var md: Dictionary = r_mercs.get("data", {}) as Dictionary
	_ok(
		bool(r_mercs.get("ok", false)) and int(md.get("company_count", 0)) >= 1
		and int(md.get("contract_count", 0)) >= 1 and String(md.get("state_hash", "")) != "",
		"G16 DevConsole `mercs` reports live MercenaryCompanySim companies, morale & war contracts",
		"companies=%d contracts=%d" % [int(md.get("company_count", 0)), int(md.get("contract_count", 0))]
	)

	var r_lib := dc.run_command("library")
	var ld: Dictionary = r_lib.get("data", {}) as Dictionary
	_ok(
		bool(r_lib.get("ok", false)) and int(ld.get("book_count", 0)) >= 2
		and int(ld.get("edition_count", 0)) >= 1 and int(ld.get("forbidden_count", 0)) >= 1
		and String(ld.get("state_hash", "")) != "",
		"G17 DevConsole `library` reports live LibraryPressSim printed treatises & Index of Forbidden Books",
		"books=%d editions=%d forbidden=%d" % [int(ld.get("book_count", 0)), int(ld.get("edition_count", 0)), int(ld.get("forbidden_count", 0))]
	)

	var r_auc := dc.run_command("auctions")
	var ad: Dictionary = r_auc.get("data", {}) as Dictionary
	_ok(
		bool(r_auc.get("ok", false)) and int(ad.get("lot_count", 0)) >= 1
		and int(ad.get("cartel_count", 0)) >= 1 and (ad.get("spot_quotes", {}) as Dictionary).size() == 6
		and String(ad.get("state_hash", "")) != "",
		"G18 DevConsole `auctions` reports live MarketAuctionSim 6 commodity spot quotes, cartels & lots",
		"lots=%d cartels=%d" % [int(ad.get("lot_count", 0)), int(ad.get("cartel_count", 0))]
	)

	var r_est := dc.run_command("estate weekly")
	var ed: Dictionary = r_est.get("data", {}) as Dictionary
	_ok(
		bool(r_est.get("ok", false)) and int(ed.get("estate_count", 0)) >= 1
		and int(ed.get("indoor_temp_dc", -999)) > int(ed.get("ambient_temp_dc", -999))
		and String(ed.get("state_hash", "")) != "",
		"G19 DevConsole `estate` reports live ManorEstateSim deed, lit hearth thermal & weekly surplus",
		"indoor=%.1fC ambient=%.1fC surplus=%+dcp" % [
			float(int(ed.get("indoor_temp_dc", 0))) / 10.0,
			float(int(ed.get("ambient_temp_dc", 0))) / 10.0,
			int(ed.get("net_surplus_cp", 0)),
		]
	)

	var r_stab := dc.run_command("stables")
	var stbd: Dictionary = r_stab.get("data", {}) as Dictionary
	_ok(
		bool(r_stab.get("ok", false)) and int(stbd.get("species_count", 0)) == 6
		and int(stbd.get("companion_count", 0)) >= 2 and String(stbd.get("state_hash", "")) != "",
		"G20 DevConsole `stables` reports live StablesFalconrySim 6 bloodlines & hawking/charge perks",
		"species=%d companions=%d" % [int(stbd.get("species_count", 0)), int(stbd.get("companion_count", 0))]
	)

	var r_uw := dc.run_command("underworld")
	var uwd: Dictionary = r_uw.get("data", {}) as Dictionary
	_ok(
		bool(r_uw.get("ok", false)) and int(uwd.get("syndicate_count", 0)) == 3
		and int(uwd.get("vault_count", 0)) >= 1 and String(uwd.get("state_hash", "")) != "",
		"G21 DevConsole `underworld` reports live UnderworldHeistSim 3 syndicates, heat & casing intel",
		"syndicates=%d vaults=%d" % [int(uwd.get("syndicate_count", 0)), int(uwd.get("vault_count", 0))]
	)

	var r_acad := dc.run_command("academy")
	var acd: Dictionary = r_acad.get("data", {}) as Dictionary
	_ok(
		bool(r_acad.get("ok", false)) and int(acd.get("college_count", 0)) == 4
		and int(acd.get("ley_node_count", 0)) >= 1 and String(acd.get("state_hash", "")) != "",
		"G22 DevConsole `academy` reports live ArcaneAcademySim 4 colleges, ley flux & dead-zone status",
		"colleges=%d leys=%d dead=%d" % [int(acd.get("college_count", 0)), int(acd.get("ley_node_count", 0)), int(acd.get("dead_zone_count", 0))]
	)

	var r_mine := dc.run_command("mining prospect silver_galena")
	var mnd: Dictionary = r_mine.get("data", {}) as Dictionary
	_ok(
		bool(r_mine.get("ok", false)) and int(mnd.get("strata_count", 0)) == 3
		and int(mnd.get("ore_count", 0)) == 7 and String(mnd.get("state_hash", "")) != "",
		"G23 DevConsole `mining` reports live MiningFoundrySim 3 strata x 7 ores & Silver Rush assay",
		"strata=%d ores=%d rush=%s" % [int(mnd.get("strata_count", 0)), int(mnd.get("ore_count", 0)), str(mnd.get("silver_rush_eligible", false))]
	)

	var r_dyn := dc.run_command("dynasties")
	var dyd: Dictionary = r_dyn.get("data", {}) as Dictionary
	_ok(
		bool(r_dyn.get("ok", false)) and int(dyd.get("house_count", 0)) >= 1
		and int(dyd.get("law_count", 0)) == 4 and String(dyd.get("state_hash", "")) != "",
		"G24 DevConsole `dynasties` reports live NobleDynastySim houses, arms & 4 succession laws",
		"realms=%d houses=%d laws=%d" % [int(dyd.get("realm_count", 0)), int(dyd.get("house_count", 0)), int(dyd.get("law_count", 0))]
	)

	var r_roads := dc.run_command("roads")
	var rdd: Dictionary = r_roads.get("data", {}) as Dictionary
	_ok(
		bool(r_roads.get("ok", false)) and int(rdd.get("archetype_count", 0)) == 8
		and int(rdd.get("biome_count", 0)) == LandsCount.many() and (rdd.get("weights", {}) as Dictionary).size() == 8
		and String(rdd.get("state_hash", "")) != "",
		"G25 DevConsole `roads` reports live RoadEncounterDirector 8 archetypes across 37 biomes",
		"archetypes=%d biomes=%d corridors=%d" % [int(rdd.get("archetype_count", 0)), int(rdd.get("biome_count", 0)), int(rdd.get("corridor_count", 0))]
	)
	orch.set_dev_console_open(false)
	await _render_frames(1)

	# --------------------------------------------------------------------------
	# G26: PhotoMode Hides HUD + Atlas + Astronomy Pill Cleanly & Restores on Exit
	# --------------------------------------------------------------------------
	print("== 5. PhotoMode Clean HUD Hiding, Pause/Overlay Mutual Exclusion & Zero-Orphan Teardown")
	valley.action_open_atlas()
	await _render_frames(1)
	var was_atlas := orch.is_atlas_open()
	var pm_on := valley.action_toggle_photo_mode(true)
	await _render_frames(2)
	var pm_clean := (
		bool(pm_on.get("ok", false)) and orch.is_photo_mode_open()
		and (not orch.is_atlas_open()) and (not orch.hud_root.visible)
		and (not pill.visible)
	)
	var pm_off := valley.action_toggle_photo_mode(false)
	await _render_frames(2)
	var pm_restored := bool(pm_off.get("ok", false)) and (not orch.is_photo_mode_open()) and orch.hud_root.visible and pill.visible
	_ok(
		was_atlas and pm_clean and pm_restored,
		"G26 PhotoMode closes Atlas, hides HUD & Astronomy Pill cleanly, and restores on exit"
	)

	# --------------------------------------------------------------------------
	# G27: Strict Mutual Exclusion (Atlas vs Codex vs NoticeBoard vs PauseMenu) + Esc Close
	# --------------------------------------------------------------------------
	valley.action_open_atlas()
	await _render_frames(1)
	var ex_a := orch.is_atlas_open() and (not orch.is_codex_open()) and (not orch.is_notice_board_open())
	valley.action_open_codex(WorldCodexModel.CHAPTER_INSTITUTIONS, "hearthfolk")
	await _render_frames(1)
	var ex_c := orch.is_codex_open() and (not orch.is_atlas_open()) and (not orch.is_notice_board_open())
	valley.action_open_notice_board()
	await _render_frames(1)
	var ex_n := orch.is_notice_board_open() and (not orch.is_codex_open()) and (not orch.is_atlas_open())
	valley.action_open_atlas()
	await _render_frames(1)
	var ex_a2 := orch.is_atlas_open() and (not orch.is_notice_board_open())
	# Pause menu opens -> Atlas must close!
	orch.set_pause_open(true)
	await _render_frames(1)
	var ex_p := (not orch.is_atlas_open()) and (not pill.visible)
	orch.set_pause_open(false)
	await _render_frames(1)
	# Re-open Atlas and close with canonical `menu_back` action
	valley.action_open_atlas()
	await _render_frames(1)
	var esc_ev := InputEventAction.new()
	esc_ev.action = &"menu_back"
	esc_ev.pressed = true
	var esc_handled := orch.dispatch_input_event(esc_ev)
	await _render_frames(1)
	_ok(
		ex_a and ex_c and ex_n and ex_a2 and ex_p and esc_handled and (not orch.is_atlas_open()),
		"G27 PauseMenu, Atlas, Codex & NoticeBoard stay strictly mutually exclusive + `menu_back` closes Atlas"
	)

	# Collect canonical deterministic digest before teardown
	_digest = {
		"codex_total": total_entries,
		"codex_chapters": ch_counts,
		"codex_inst_by_kind": by_kind,
		"fog_img_before_sha": img_hash_before,
		"fog_img_after_sha": img_hash_after,
		"cartography_hash": String(s2_d.get("state_hash", "")),
		"astronomy_hash": String(sky_d.get("state_hash", "")),
		"guilds_hash": String(gd.get("state_hash", "")),
		"mercs_hash": String(md.get("state_hash", "")),
		"library_hash": String(ld.get("state_hash", "")),
		"auctions_hash": String(ad.get("state_hash", "")),
		"estate_hash": String(ed.get("state_hash", "")),
		"stables_hash": String(stbd.get("state_hash", "")),
		"underworld_hash": String(uwd.get("state_hash", "")),
		"academy_hash": String(acd.get("state_hash", "")),
		"mining_hash": String(mnd.get("state_hash", "")),
		"dynasties_hash": String(dyd.get("state_hash", "")),
		"roads_hash": String(rdd.get("state_hash", "")),
	}

	# --------------------------------------------------------------------------
	# G28: Full LivingValley Teardown Leaves orphan_delta == 0 & Exact Audio Bus FX
	# --------------------------------------------------------------------------
	var ret_res := launcher.return_to_menu()
	await _render_frames(4)
	await _physics_frames(2)
	launcher.queue_free()
	await _render_frames(4)
	await _physics_frames(2)
	var orphan_delta := _orphan_count() - base_orphans
	var amb_after := _ambience_fx_count()
	_ok(
		bool(ret_res.get("ok", false)) and orphan_delta == 0 and amb_after == base_amb_fx,
		"G28 Full LivingValley + Launcher teardown leaves orphan_delta == 0 & exact Ambience bus FX",
		"orphan_delta=%d amb_fx=%d/%d" % [orphan_delta, amb_after, base_amb_fx]
	)

	# --------------------------------------------------------------------------
	# G29: Static Hygiene Scan Across Wave 4 Owned Scripts
	# --------------------------------------------------------------------------
	var scan_paths: Array[String] = [
		"res://ui/hud/atlas_compass_overlay.gd",
		"res://ui/codex/world_codex_model.gd",
		"res://ui/codex/world_codex_screen.gd",
		"res://ui/world_hud_orchestrator.gd",
		"res://scenes/valley/living_valley.gd",
		"res://scenes/valley/valley_pause_menu.gd",
	]
	var violations: Array[String] = []
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\bget_player\\s*\\(")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(randf|randi|randfn|randf_range|randi_range|RandomNumberGenerator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_bytes|store_var)\\b")
	var re_dict_io := RegEx.new()
	re_dict_io.compile("^\\s*func\\s+(to_dict|from_dict)\\s*\\(")

	for sp: String in scan_paths:
		var abs_p := ProjectSettings.globalize_path(sp)
		var txt := FileAccess.get_file_as_string(abs_p)
		var lines := txt.split("\n")
		for li in lines.size():
			var ln := lines[li]
			var stripped := ln.strip_edges()
			if stripped.begins_with("#"):
				continue
			if re_raw_key.search(ln) != null:
				violations.append("%s:%d raw_key" % [sp, li + 1])
			if re_singleton.search(ln) != null:
				violations.append("%s:%d player_singleton" % [sp, li + 1])
			if re_rng.search(ln) != null:
				violations.append("%s:%d raw_rng" % [sp, li + 1])
			if re_bin.search(ln) != null:
				violations.append("%s:%d unsafe_serialization" % [sp, li + 1])
			if re_dict_io.search(ln) != null:
				violations.append("%s:%d forbidden_to_from_dict" % [sp, li + 1])
	_ok(
		violations.is_empty(),
		"G29 Static hygiene scan across all Wave 4 scripts (0 raw keys, 0 singletons, 0 raw RNG, 0 unsafe IO)",
		"violations=%s" % (str(violations) if not violations.is_empty() else "0")
	)

	var digest_sha := RealmRng.hash_variant(_digest)
	print("DETERMINISTIC_DIGEST %s" % digest_sha)
	print("=== Wave 4 Summary: %d passed, %d failed (orphan_delta=%d) ===" % [_passed, _failed, orphan_delta])
	if _failed > 0:
		for f: String in _failures:
			print("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)
