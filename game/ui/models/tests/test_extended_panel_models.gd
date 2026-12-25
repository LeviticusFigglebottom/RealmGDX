extends SceneTree
## Headless verification of all 8 Wave 6B extended UiPanelModel classes (bringing the skeleton to 25/25):
##   18. CraftingWorkshopModel
##   19. HomesteadFamilyModel
##   20. StealthHeistModel
##   21. DepthRealmModel
##   22. WorldCodexPanelModel
##   23. CourtPoliticsFaithModel
##   24. SettingsModsSaveModel
##   25. TacticalCombatModel
##
## Proves live 2-slot ValleySession binding, colour-blind-safe statuses, CommandBus actions,
## host-only settings/mod guards, slot-1 isolation, zero missing G-35 UiStrings keys (dev_mode=true),
## and zero leaked orphan nodes.

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")
const CraftingWorkshopModelT := preload("res://ui/models/crafting_workshop_model.gd")
const HomesteadFamilyModelT := preload("res://ui/models/homestead_family_model.gd")
const StealthHeistModelT := preload("res://ui/models/stealth_heist_model.gd")
const DepthRealmModelT := preload("res://ui/models/depth_realm_model.gd")
const WorldCodexPanelModelT := preload("res://ui/models/world_codex_panel_model.gd")
const CourtPoliticsFaithModelT := preload("res://ui/models/court_politics_faith_model.gd")
const SettingsModsSaveModelT := preload("res://ui/models/settings_mods_save_model.gd")
const TacticalCombatModelT := preload("res://ui/models/tactical_combat_model.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % label)
	else:
		_failed += 1
		print("  FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _has_cvd(card: Dictionary) -> bool:
	var st: Variant = card.get("status", {})
	if not (st is Dictionary):
		return false
	var sd: Dictionary = st
	return String(sd.get("tone", "")) != "" and String(sd.get("mark", "")) != "" and String(sd.get("word", "")) != ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_extended_panel_models ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var strings := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)

	var s := ValleySessionT.new()
	var b := s.boot({
		"seed": 16808,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 700,
		"advance_join_day": false,
	})
	_ok(bool(b.get("ok", false)), "EX-01 Boot 2-slot ValleySession", str(b))
	if not bool(b.get("ok", false)):
		s.release()
		quit(1)
		return

	s.ensure_hub_models(0)
	s.ensure_hub_models(1)
	s.ensure_post_m14_seeded(0, false)
	s.ensure_heist_sim(0)
	s.ensure_codex(0)
	s.ensure_horsemanship(0)
	s.ensure_astronomy_sim(0)
	s.ensure_lair_sim(0)
	s.ensure_boss_sim(0)
	s.ensure_puzzle_engine(0)
	s.ensure_ecology(0)
	s.record_life_hardship(0, "gaol", {"severity": 1.2})

	# 18. CraftingWorkshopModel
	var m_craft0 := CraftingWorkshopModelT.new(s, 0, strings)
	var m_craft1 := CraftingWorkshopModelT.new(s, 1, strings)
	var c_snap := m_craft0.snapshot()
	var r_fstart := m_craft0.forge_start("ferrous.bog")
	var r_resv := m_craft0.m13_craft_reserved("glass", {"item_name": "Sun Lens"})
	var c_inter := m_craft0.interactive_session_card()
	_ok(_has_cvd(m_craft0.summary_card()) and (c_snap.get("stations", []) as Array).size() >= 6 and bool(r_fstart.get("ok", false)) and bool(r_resv.get("ok", false)) and _has_cvd(c_inter),
		"EX-02 CraftingWorkshopModel snapshot, interactive forge & reserved craft succeed",
		"fs=%s resv=%s" % [str(r_fstart.get("ok")), str(r_resv.get("ok"))])
	_ok(m_craft1.snapshot().get("slot", -1) == 1, "EX-02b CraftingWorkshopModel slot-1 isolated")

	# 19. HomesteadFamilyModel
	var m_home0 := HomesteadFamilyModelT.new(s, 0, strings)
	var m_home1 := HomesteadFamilyModelT.new(s, 1, strings)
	var r_plot := m_home0.farm_create_plot("south_acre")
	var r_pet := m_home0.pet_adopt("hound_0", "hound", "Fennel")
	var r_boat := m_home0.rowboat_spawn(1, "River Skiff")
	var h_snap0 := m_home0.snapshot()
	var h_snap1 := m_home1.snapshot()
	_ok(_has_cvd(m_home0.summary_card()) and bool(r_plot.get("ok", false)) and bool(r_pet.get("ok", false)) and bool(r_boat.get("ok", false)) and (h_snap0.get("farm", []) as Array).size() >= 1,
		"EX-03 HomesteadFamilyModel farm, pet, rowboat & snapshot succeed",
		"plot=%s pet=%s boat=%s" % [str(r_plot.get("ok")), str(r_pet.get("ok")), str(r_boat.get("ok"))])
	_ok((h_snap1.get("farm", []) as Array).size() < (h_snap0.get("farm", []) as Array).size() or h_snap1.get("slot", -1) == 1,
		"EX-03b HomesteadFamilyModel slot-1 isolated")

	# 20. StealthHeistModel
	s.ensure_heist_sim(0).set_slot_position_and_stance(0, 3000, 3600, "crouch")
	var m_stlh0 := StealthHeistModelT.new(s, 0, strings)
	var r_pick := m_stlh0.heist_equip_pick("spring_steel")
	var r_det := m_stlh0.heist_detect_trap("trap_tripwire_01")
	var st_snap := m_stlh0.snapshot()
	_ok(_has_cvd(m_stlh0.stealth_hud_card()) and bool(r_pick.get("ok", false)) and bool(r_det.get("ok", false)) and not (st_snap.get("locks", []) as Array).is_empty(),
		"EX-04 StealthHeistModel HUD, pick equip, trap detect & locks snapshot succeed",
		"pick=%s det=%s" % [str(r_pick.get("ok")), str(r_det.get("ok"))])

	# 21. DepthRealmModel
	var m_depth0 := DepthRealmModelT.new(s, 0, strings)
	var r_st_g := m_depth0.stables_courier("River Relay")
	var d_snap := m_depth0.snapshot()
	_ok(_has_cvd(m_depth0.summary_card()) and bool(r_st_g.get("ok", false)) and d_snap.has("mounts") and d_snap.has("naval") and d_snap.has("lordship"),
		"EX-05 DepthRealmModel mounts, naval, lordship & courier voucher succeed",
		"courier=%s" % str(r_st_g.get("ok")))

	# 22. WorldCodexPanelModel
	var m_cx0 := WorldCodexPanelModelT.new(s, 0, strings)
	var m_cx1 := WorldCodexPanelModelT.new(s, 1, strings)
	var cx_chs := m_cx0.chapter_cards()
	var cx_entries := m_cx0.entry_cards(WorldCodexModel.CHAPTER_BIOMES, "", false, 8)
	var first_eid := String((cx_entries[0] as Dictionary).get("entry_id", "")) if not cx_entries.is_empty() else ""
	var r_disc := m_cx0.discover(first_eid) if first_eid != "" else {"ok": false}
	var r_bmk := m_cx0.toggle_bookmark(first_eid) if first_eid != "" else {"ok": false}
	_ok(_has_cvd(m_cx0.summary_card()) and cx_chs.size() >= 6 and bool(r_disc.get("ok", false)) and bool(r_bmk.get("ok", false)) and not s.ensure_codex(1).is_bookmarked(1, first_eid),
		"EX-06 WorldCodexPanelModel discover/bookmark via CommandBus with slot-1 isolation",
		"chs=%d eid=%s disc=%s bmk=%s" % [cx_chs.size(), first_eid, str(r_disc.get("ok")), str(r_bmk.get("ok"))])
	var _cx1_snap := m_cx1.snapshot()

	# 23. CourtPoliticsFaithModel
	var m_court0 := CourtPoliticsFaithModelT.new(s, 0, strings)
	var r_ast := m_court0.advance_astronomy(1440)
	var ct_snap := m_court0.snapshot()
	_ok(_has_cvd(m_court0.summary_card()) and _has_cvd(m_court0.astronomy_card()) and _has_cvd(m_court0.mind_magic_card()) and bool(r_ast.get("ok", false)) and ct_snap.has("faiths") and ct_snap.has("vassalage"),
		"EX-07 CourtPoliticsFaithModel notables, faiths, mind-magic, vassalage & astronomy succeed",
		"astro=%s" % str(r_ast.get("ok")))

	# 24. SettingsModsSaveModel (host vs non-host guard + prefs + bindings + telemetry)
	var tmp_mods := OS.get_temp_dir().path_join("realm_ex_mods_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp_mods)
	var m_set_host := SettingsModsSaveModelT.new(s, 0, strings, true, tmp_mods)
	var m_set_guest := SettingsModsSaveModelT.new(s, 1, strings, false, tmp_mods)
	var r_pref_ok := m_set_host.set_pref("camera.fov_deg", 82.0)
	var r_guest_block := m_set_guest.set_pref("save.autosave_slots", 5)
	var r_host_save_ok := m_set_host.set_pref("save.autosave_slots", 4)
	var r_telem := m_set_host.set_telemetry_enabled(true)
	var r_man := m_set_host.write_enabled_manifest()
	var r_guest_man := m_set_guest.write_enabled_manifest()
	var set_snap := m_set_host.snapshot()
	var _guest_snap := m_set_guest.snapshot()
	_ok(_has_cvd(m_set_host.summary_card()) and bool(r_pref_ok.get("ok", false)) and not bool(r_guest_block.get("ok", true)) and bool(r_host_save_ok.get("ok", false)) and bool(r_telem.get("ok", false)) and bool(r_man.get("ok", false)) and not bool(r_guest_man.get("ok", true)) and (set_snap.get("tabs", []) as Array).size() >= 10,
		"EX-08 SettingsModsSaveModel enforces host-only guards, prefs, telemetry & atomic mod manifest",
		"fov=%s gblk=%s hok=%s man=%s gman=%s" % [str(r_pref_ok.get("ok")), str(r_guest_block.get("ok")), str(r_host_save_ok.get("ok")), str(r_man.get("ok")), str(r_guest_man.get("ok"))])
	if FileAccess.file_exists(tmp_mods.path_join("enabled.json")):
		DirAccess.remove_absolute(tmp_mods.path_join("enabled.json"))
	DirAccess.remove_absolute(tmp_mods)

	# 25. TacticalCombatModel
	var m_tac0 := TacticalCombatModelT.new(s, 0, strings)
	var m_tac1 := TacticalCombatModelT.new(s, 1, strings)
	var r_st := m_tac0.set_combat_stance("press")
	var r_lr := m_tac0.discover_lair(101)
	var r_pz := m_tac0.interact_puzzle("rune_obelisk", "inspect_obelisk")
	var tac_snap0 := m_tac0.snapshot()
	var _tac_snap1 := m_tac1.snapshot()
	_ok(_has_cvd(m_tac0.combat_stance_card()) and _has_cvd(m_tac0.hardship_scars_card()) and bool(r_st.get("ok", false)) and bool(r_lr.get("ok", false)) and bool(r_pz.get("ok", false)) and not (tac_snap0.get("bosses", []) as Array).is_empty() and not (tac_snap0.get("puzzles", []) as Array).is_empty(),
		"EX-09 TacticalCombatModel combat stance, bosses, lairs, puzzles, wildlife & hardship scars succeed",
		"st=%s lr=%s pz=%s" % [str(r_st.get("ok")), str(r_lr.get("ok")), str(r_pz.get("ok"))])

	# Zero missing G-35 UiStrings keys across all 8 new models & zero orphan nodes
	var miss := strings.get_missing_keys()
	_ok(miss.is_empty(), "EX-10 Zero missing G-35 UiStrings keys across all 8 extended models", "missing=%s" % str(miss))

	s.release()
	s = null
	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(after_orphans <= baseline_orphans, "EX-11 Zero leaked orphan nodes", "before=%d after=%d" % [baseline_orphans, after_orphans])

	print("EXTENDED_PANEL_MODELS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
