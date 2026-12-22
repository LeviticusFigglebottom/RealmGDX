extends SceneTree
## Wave 11B: Comprehensive All-31-Model Multi-Theme, G-35 Locale-Override & G-34 CVD Accessibility Gate.
##
## Proves across ALL 31/31 UiPanelModel classes:
##   S1  Live "fantasy" theme 2-slot matrix (slot 0 + slot 1):
##       - 31/31 non-empty snapshots/cards, zero missing UiStrings keys, zero lint issues
##       - Zero raw untranslated key leaks (`panel.*`, `error.*`, `status.*`, `[missing:*]`, etc.)
##         in player-visible string fields
##       - 100% G-34 CVD Accessibility Contract on every `"status"` Dictionary (`tone`, `mark`, `word`)
##       - Zero startup mount leak on all 6 lazy M12 hubs (`mounted_ids().size() == 0` across all 66 sims)
##   S2  Live "prehistoric" second-theme 2-slot matrix (M10 theme-boundary proof):
##       - Live 2-slot ValleySession (`theme_id: "prehistoric"`, `seed: 14099`, `jump_in_year: 2`)
##       - `session.theme_id == "prehistoric"` and `ThemeData.active_id() == "prehistoric"`
##       - All 31/31 models return non-empty views with 0 script errors, 0 missing UiStrings keys,
##         0 raw key leaks, 100% valid CVD `{tone, mark, word}` statuses, and 0 M12 mount leaks
##       - `ThemeChoiceModel` reflects `"prehistoric"` cleanly alongside `"fantasy"` (and switches cleanly)
##   S3  Live G-35 custom locale-pack override proof across multiple model families:
##       - Temporary `user://` locale pack overriding real keys across all 4 model batches
##         (all 6 M12 hubs + RPG/world-depth + production-slice + Wave-4/6 models)
##       - Verified via `UiStrings.audit_table()` (0 errors), per-slot isolation (slot 0 EN vs slot 1 FR),
##         regional fallback (`fr_ca -> fr -> en`), and zero missing keys across all 31 models
##       - Temporary `user://` directory cleaned up completely
##   S4  Strict 2-slot state isolation & zero leaked orphan nodes after releasing both sessions.
##
## Run:
##   godot --headless --path game --script res://ui/models/tests/test_all_31_models_multi_theme_and_l10n.gd

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const UiStringsT := preload("res://ui/strings/ui_strings.gd")

# Wave-4 6 panel models (#1..#6)
const SpellComposerModelT := preload("res://ui/models/spell_composer_model.gd")
const CivicCardsModelT := preload("res://ui/models/civic_cards_model.gd")
const WarSeaCardsModelT := preload("res://ui/models/war_sea_cards_model.gd")
const LivelihoodHudModelT := preload("res://ui/models/livelihood_hud_model.gd")
const ThemeChoiceModelT := preload("res://ui/models/theme_choice_model.gd")
const NewJourneyModelT := preload("res://ui/models/new_journey_model.gd")

# Batch-1 6 production-slice panel models (#7..#12)
const WorldSetupModelT := preload("res://ui/models/world_setup_model.gd")
const WarBandModelT := preload("res://ui/models/war_band_model.gd")
const CompanionPartyModelT := preload("res://ui/models/companion_party_model.gd")
const AtlasTravelModelT := preload("res://ui/models/atlas_travel_model.gd")
const SiteDungeonModelT := preload("res://ui/models/site_dungeon_model.gd")
const LawCrimeModelT := preload("res://ui/models/law_crime_model.gd")

# Batch-2 5 core RPG & world-depth panel models (#13..#17)
const CharacterInventoryModelT := preload("res://ui/models/character_inventory_model.gd")
const JournalChronicleModelT := preload("res://ui/models/journal_chronicle_model.gd")
const MarketTradeModelT := preload("res://ui/models/market_trade_model.gd")
const CampGatherModelT := preload("res://ui/models/camp_gather_model.gd")
const ElectionCampaignModelT := preload("res://ui/models/election_campaign_model.gd")

# Batch-3 8 Wave-6 extended depth, codex, court/faith, settings/mods & tactical panel models (#18..#25)
const CraftingWorkshopModelT := preload("res://ui/models/crafting_workshop_model.gd")
const HomesteadFamilyModelT := preload("res://ui/models/homestead_family_model.gd")
const StealthHeistModelT := preload("res://ui/models/stealth_heist_model.gd")
const DepthRealmModelT := preload("res://ui/models/depth_realm_model.gd")
const WorldCodexPanelModelT := preload("res://ui/models/world_codex_panel_model.gd")
const CourtPoliticsFaithModelT := preload("res://ui/models/court_politics_faith_model.gd")
const SettingsModsSaveModelT := preload("res://ui/models/settings_mods_save_model.gd")
const TacticalCombatModelT := preload("res://ui/models/tactical_combat_model.gd")

# Batch-4 6 lazy M12 domain hub panel models (#26..#31) covering all 66 standalone M12 sims
const InstitutionsRealmModelT := preload("res://ui/models/institutions_realm_model.gd")
const RealmEnterpriseModelT := preload("res://ui/models/realm_enterprise_model.gd")
const RealmCivicMartialModelT := preload("res://ui/models/realm_civic_martial_model.gd")
const RealmArtisansModelT := preload("res://ui/models/realm_artisans_model.gd")
const RealmAgrarianModelT := preload("res://ui/models/realm_agrarian_model.gd")
const RealmCourtSpectacleModelT := preload("res://ui/models/realm_court_spectacle_model.gd")

const PREHISTORIC_STUB_DIR := "themes/prehistoric"   # the shipped theme folder data/themes/prehistoric (DataRoot-relative)

const PLAYER_VISIBLE_FIELDS: PackedStringArray = [
	"title",
	"subtitle",
	"body",
	"label",
	"summary",
	"word",
	"empty_title",
	"empty_body",
	"heading",
	"reason",
	"eyebrow",
	"hint",
	"message",
]

const RAW_KEY_PREFIXES: PackedStringArray = [
	"panel.",
	"error.",
	"status.",
	"screen.",
	"card.",
	"char.",
	"market.",
	"camp.",
	"gather.",
	"election.",
	"journal.",
	"warband.",
	"companion.",
	"law.",
	"workshop.",
	"homestead.",
	"heist.",
	"depth.",
	"codex.",
	"court.",
	"settings.",
	"settings_panel.",
	"tactical.",
	"setup.",
	"spell.",
	"theme.",
	"journey.",
	"onboarding.",
	"hud.",
	"atlas.",
	"dungeon.",
	"directive.",
]

const M12_HUB_SPECS: Array[Dictionary] = [
	{"prop": &"institutions_hub", "label": "institutions_hub", "expected_total": 12},
	{"prop": &"enterprise_hub", "label": "enterprise_hub", "expected_total": 12},
	{"prop": &"civic_martial_hub", "label": "civic_martial_hub", "expected_total": 12},
	{"prop": &"artisans_hub", "label": "artisans_hub", "expected_total": 12},
	{"prop": &"agrarian_hub", "label": "agrarian_hub", "expected_total": 9},
	{"prop": &"court_spectacle_hub", "label": "court_spectacle_hub", "expected_total": 9},
]

var _passed := 0
var _failed := 0
var _tmp_l10n_dir := ""


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  PASS: %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  FAIL: %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _rm_tree(path: String) -> void:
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
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _is_raw_key_leak(text: String) -> bool:
	var trimmed := text.strip_edges()
	if trimmed == "":
		return false
	if trimmed.find("[missing:") >= 0:
		return true
	if trimmed.find(" ") >= 0 or trimmed.find("\t") >= 0 or trimmed.find("\n") >= 0:
		return false
	for prefix: String in RAW_KEY_PREFIXES:
		if trimmed.begins_with(prefix):
			return true
	return false


func _audit_node(val: Variant, path: String, report: Dictionary) -> void:
	if val is Dictionary:
		report["node_count"] = int(report["node_count"]) + 1
		var d: Dictionary = val
		for k_v: Variant in d.keys():
			var k := String(k_v)
			var child: Variant = d[k_v]
			var child_path := "%s.%s" % [path, k]
			if k == "status" and child is Dictionary:
				report["status_count"] = int(report["status_count"]) + 1
				var sd: Dictionary = child
				var tone := String(sd.get("tone", "")).strip_edges()
				var mark := String(sd.get("mark", "")).strip_edges()
				var word := String(sd.get("word", "")).strip_edges()
				if tone == "" or mark == "" or word == "":
					(report["invalid_statuses"] as Array).append(
						"%s (tone='%s' mark='%s' word='%s')" % [child_path, tone, mark, word]
					)
			if child is String and PLAYER_VISIBLE_FIELDS.has(k):
				var sv := String(child)
				if _is_raw_key_leak(sv):
					(report["leaked_keys"] as Array).append("%s='%s'" % [child_path, sv])
			elif k == "lines" and child is Array:
				var lines_arr: Array = child
				for li in lines_arr.size():
					if lines_arr[li] is String:
						var lsv := String(lines_arr[li])
						if _is_raw_key_leak(lsv):
							(report["leaked_keys"] as Array).append("%s[%d]='%s'" % [child_path, li, lsv])
			if child is Dictionary or child is Array:
				_audit_node(child, child_path, report)
	elif val is Array:
		report["node_count"] = int(report["node_count"]) + 1
		var arr: Array = val
		for i in arr.size():
			var elem: Variant = arr[i]
			if elem is Dictionary or elem is Array:
				_audit_node(elem, "%s[%d]" % [path, i], report)


func _is_non_empty_view(view: Variant) -> bool:
	if view is Dictionary:
		return not (view as Dictionary).is_empty()
	if view is Array:
		return not (view as Array).is_empty()
	return false


func _instantiate_all_31(
	session: Object,
	slot: int,
	strings: UiStrings,
	is_host: bool = true,
	include_standalone: bool = true
) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []

	var m_spell := SpellComposerModelT.new(session.m9_spell_bridge, slot, strings)
	entries.append({"name": "SpellComposerModel", "session_bound": true, "model": m_spell, "view": m_spell.snapshot()})

	var m_civic := CivicCardsModelT.new(session, slot, strings)
	entries.append({"name": "CivicCardsModel", "session_bound": true, "model": m_civic, "view": m_civic.snapshot()})

	var m_warsea := WarSeaCardsModelT.new(session, slot, strings)
	entries.append({"name": "WarSeaCardsModel", "session_bound": true, "model": m_warsea, "view": m_warsea.snapshot()})

	var m_live := LivelihoodHudModelT.new(session, slot, strings)
	entries.append({"name": "LivelihoodHudModel", "session_bound": true, "model": m_live, "view": m_live.snapshot()})

	if include_standalone:
		var m_theme := ThemeChoiceModelT.new(null, slot, strings)
		entries.append({"name": "ThemeChoiceModel", "session_bound": false, "model": m_theme, "view": m_theme.cards()})

		var m_journey := NewJourneyModelT.new(slot, strings)
		entries.append({
			"name": "NewJourneyModel",
			"session_bound": false,
			"model": m_journey,
			"view": {
				"discipline_cards": m_journey.discipline_cards(),
				"tutorial_card": m_journey.tutorial_card(),
			},
		})

		var m_setup := WorldSetupModelT.new(slot, strings)
		entries.append({"name": "WorldSetupModel", "session_bound": false, "model": m_setup, "view": m_setup.snapshot()})

	var m_band := WarBandModelT.new(session, slot, strings)
	entries.append({"name": "WarBandModel", "session_bound": true, "model": m_band, "view": m_band.snapshot()})

	var m_comp := CompanionPartyModelT.new(session, slot, strings)
	entries.append({"name": "CompanionPartyModel", "session_bound": true, "model": m_comp, "view": m_comp.snapshot()})

	var m_atlas := AtlasTravelModelT.new(session, slot, strings)
	entries.append({"name": "AtlasTravelModel", "session_bound": true, "model": m_atlas, "view": m_atlas.snapshot()})

	var m_dung := SiteDungeonModelT.new(session, slot, strings)
	entries.append({"name": "SiteDungeonModel", "session_bound": true, "model": m_dung, "view": m_dung.snapshot()})

	var m_law := LawCrimeModelT.new(session, slot, strings)
	entries.append({"name": "LawCrimeModel", "session_bound": true, "model": m_law, "view": m_law.snapshot()})

	var m_char := CharacterInventoryModelT.new(session, slot, strings)
	entries.append({"name": "CharacterInventoryModel", "session_bound": true, "model": m_char, "view": m_char.snapshot()})

	var m_jour := JournalChronicleModelT.new(session, slot, strings)
	entries.append({"name": "JournalChronicleModel", "session_bound": true, "model": m_jour, "view": m_jour.snapshot()})

	var m_mkt := MarketTradeModelT.new(session, slot, strings)
	entries.append({"name": "MarketTradeModel", "session_bound": true, "model": m_mkt, "view": m_mkt.snapshot()})

	var m_camp := CampGatherModelT.new(session, slot, strings)
	entries.append({"name": "CampGatherModel", "session_bound": true, "model": m_camp, "view": m_camp.snapshot()})

	var m_elec := ElectionCampaignModelT.new(session, slot, strings)
	entries.append({"name": "ElectionCampaignModel", "session_bound": true, "model": m_elec, "view": m_elec.snapshot()})

	var m_craft := CraftingWorkshopModelT.new(session, slot, strings)
	entries.append({"name": "CraftingWorkshopModel", "session_bound": true, "model": m_craft, "view": m_craft.snapshot()})

	var m_home := HomesteadFamilyModelT.new(session, slot, strings)
	entries.append({"name": "HomesteadFamilyModel", "session_bound": true, "model": m_home, "view": m_home.snapshot()})

	var m_stlh := StealthHeistModelT.new(session, slot, strings)
	entries.append({"name": "StealthHeistModel", "session_bound": true, "model": m_stlh, "view": m_stlh.snapshot()})

	var m_depth := DepthRealmModelT.new(session, slot, strings)
	entries.append({"name": "DepthRealmModel", "session_bound": true, "model": m_depth, "view": m_depth.snapshot()})

	var m_codex := WorldCodexPanelModelT.new(session, slot, strings)
	entries.append({"name": "WorldCodexPanelModel", "session_bound": true, "model": m_codex, "view": m_codex.snapshot()})

	var m_court := CourtPoliticsFaithModelT.new(session, slot, strings)
	entries.append({"name": "CourtPoliticsFaithModel", "session_bound": true, "model": m_court, "view": m_court.snapshot()})

	var m_sets := SettingsModsSaveModelT.new(session, slot, strings, is_host)
	entries.append({"name": "SettingsModsSaveModel", "session_bound": true, "model": m_sets, "view": m_sets.snapshot()})

	var m_tact := TacticalCombatModelT.new(session, slot, strings)
	entries.append({"name": "TacticalCombatModel", "session_bound": true, "model": m_tact, "view": m_tact.snapshot()})

	var m_inst := InstitutionsRealmModelT.new(session, slot, strings)
	entries.append({"name": "InstitutionsRealmModel", "session_bound": true, "model": m_inst, "view": m_inst.snapshot()})

	var m_ent := RealmEnterpriseModelT.new(session, slot, strings)
	entries.append({"name": "RealmEnterpriseModel", "session_bound": true, "model": m_ent, "view": m_ent.snapshot()})

	var m_cm := RealmCivicMartialModelT.new(session, slot, strings)
	entries.append({"name": "RealmCivicMartialModel", "session_bound": true, "model": m_cm, "view": m_cm.snapshot()})

	var m_art := RealmArtisansModelT.new(session, slot, strings)
	entries.append({"name": "RealmArtisansModel", "session_bound": true, "model": m_art, "view": m_art.snapshot()})

	var m_agr := RealmAgrarianModelT.new(session, slot, strings)
	entries.append({"name": "RealmAgrarianModel", "session_bound": true, "model": m_agr, "view": m_agr.snapshot()})

	var m_cs := RealmCourtSpectacleModelT.new(session, slot, strings)
	entries.append({"name": "RealmCourtSpectacleModel", "session_bound": true, "model": m_cs, "view": m_cs.snapshot()})

	return entries


func _audit_matrix(tag: String, entries_s0: Array[Dictionary], entries_s1: Array[Dictionary], strings: UiStrings) -> Dictionary:
	var empty_models: Array[String] = []
	var slot_mismatch: Array[String] = []
	var report := {
		"node_count": 0,
		"status_count": 0,
		"invalid_statuses": [] as Array[String],
		"leaked_keys": [] as Array[String],
	}

	for e: Dictionary in entries_s0:
		var mname := String(e["name"])
		var view: Variant = e["view"]
		if not _is_non_empty_view(view):
			empty_models.append("%s[slot0]" % mname)
		_audit_node(view, "%s.s0.%s" % [tag, mname], report)

	for e: Dictionary in entries_s1:
		var mname := String(e["name"])
		var view: Variant = e["view"]
		if not _is_non_empty_view(view):
			empty_models.append("%s[slot1]" % mname)
		if view is Dictionary and (view as Dictionary).has("slot"):
			if int((view as Dictionary)["slot"]) != 1:
				slot_mismatch.append("%s(slot=%s)" % [mname, str((view as Dictionary)["slot"])])
		_audit_node(view, "%s.s1.%s" % [tag, mname], report)

	_ok(entries_s0.size() == 31 and entries_s1.size() == 28 and empty_models.is_empty(),
		"%s All 31/31 slot-0 and 28/28 slot-1 session-bound models return non-empty views" % tag,
		"s0=%d s1=%d empty=%s" % [entries_s0.size(), entries_s1.size(), str(empty_models)])

	_ok(slot_mismatch.is_empty(),
		"%s All 28 slot-1 session-bound snapshots stamp slot=1 cleanly" % tag,
		"mismatches=%s" % str(slot_mismatch))

	var missing := strings.get_missing_keys()
	_ok(missing.is_empty(),
		"%s Zero missing UiStrings G-35 keys across all 31 models" % tag,
		"missing=%s accessed=%d" % [str(missing), strings.get_accessed_keys().size()])

	var lint_issues := strings.get_lint_issues()
	_ok(lint_issues.is_empty(),
		"%s Zero UiStrings placeholder parameter lint issues" % tag,
		"issues=%s" % str(lint_issues.slice(0, 6)))

	var leaked: Array = report["leaked_keys"]
	_ok(leaked.is_empty(),
		"%s Zero raw untranslated key leaks in player-visible fields" % tag,
		"leaked=%s" % str(leaked.slice(0, 8)))

	var inv_st: Array = report["invalid_statuses"]
	var st_count := int(report["status_count"])
	_ok(st_count >= 100 and inv_st.is_empty(),
		"%s 100%% G-34 CVD Accessibility Contract on every status Dictionary" % tag,
		"verified_statuses=%d nodes_walked=%d invalid=%s" % [st_count, int(report["node_count"]), str(inv_st.slice(0, 6))])

	return report


func _verify_zero_m12_startup_mounts(tag: String, session: Object, entries_s0: Array[Dictionary]) -> void:
	var mounted_leaks: Array[String] = []
	var summary_leaks: Array[String] = []
	var total_sims_verified := 0

	for spec: Dictionary in M12_HUB_SPECS:
		var prop: StringName = spec["prop"]
		var hlabel := String(spec["label"])
		var expected_total := int(spec["expected_total"])
		total_sims_verified += expected_total
		var hub: Variant = session.get(prop)
		if hub != null and (hub as Object).has_method(&"mounted_ids"):
			var mids: Array = (hub as Object).call(&"mounted_ids") as Array
			if mids.size() != 0:
				mounted_leaks.append("%s=%s" % [hlabel, str(mids)])

	var m12_names: PackedStringArray = [
		"InstitutionsRealmModel",
		"RealmEnterpriseModel",
		"RealmCivicMartialModel",
		"RealmArtisansModel",
		"RealmAgrarianModel",
		"RealmCourtSpectacleModel",
	]
	var checked_models := 0
	for e: Dictionary in entries_s0:
		var mname := String(e["name"])
		if not m12_names.has(mname):
			continue
		checked_models += 1
		var snap: Dictionary = e["view"]
		var snap_mids: Array = snap.get("mounted_ids", []) as Array
		var sum_card: Dictionary = snap.get("summary", {}) if snap.get("summary") is Dictionary else {}
		var sum_mc := int(sum_card.get("mounted_count", 0))
		if snap_mids.size() != 0 or sum_mc != 0:
			summary_leaks.append("%s(mounted_ids=%d,summary_mounted=%d)" % [mname, snap_mids.size(), sum_mc])

	_ok(checked_models == 6 and total_sims_verified == 66 and mounted_leaks.is_empty() and summary_leaks.is_empty(),
		"%s Zero startup mount leak across all 6 lazy M12 hubs (0/%d sub-sims mounted)" % [tag, total_sims_verified],
		"hub_leaks=%s model_leaks=%s" % [str(mounted_leaks), str(summary_leaks)])


func _find_entry_view(entries: Array[Dictionary], model_name: String) -> Variant:
	for e: Dictionary in entries:
		if String(e["name"]) == model_name:
			return e["view"]
	return {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("=== test_all_31_models_multi_theme_and_l10n ===")
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# Clean initial ThemeData state
	ThemeData.set_pack_root("prehistoric", "")
	ThemeData.set_active("")
	StructureRegistry.clear_cache()

	# ==================================================================
	# SUITE 1: Live "fantasy" Theme Full 31/31 Matrix (2-Slot Session)
	# ==================================================================
	var strings_fan := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var session_fan := ValleySessionT.new()
	var boot_fan := session_fan.boot({
		"seed": 14042,
		"preset": "old_empire",
		"jump_in_year": 2,
		"theme_id": "fantasy",
		"player_slots": [0, 1],
		"starting_coin": 800,
		"advance_join_day": false,
	})
	_ok(bool(boot_fan.get("ok", false))
		and session_fan.theme_id == "fantasy"
		and session_fan.game_session.theme_id == "fantasy"
		and ThemeData.active_id() == "fantasy",
		"S1-01 Boot live 2-slot 'fantasy' ValleySession synchronized with ThemeData",
		"theme=%s active_id=%s" % [session_fan.theme_id, ThemeData.active_id()])
	if not bool(boot_fan.get("ok", false)):
		session_fan.release()
		quit(1)
		return

	var fan_s0 := _instantiate_all_31(session_fan, 0, strings_fan, true, true)
	var fan_s1 := _instantiate_all_31(session_fan, 1, strings_fan, false, false)
	_audit_matrix("S1[fantasy]", fan_s0, fan_s1, strings_fan)
	_verify_zero_m12_startup_mounts("S1[fantasy]", session_fan, fan_s0)

	# ==================================================================
	# SUITE 2: Live "prehistoric" Second-Theme Full 31/31 Matrix (M10)
	# ==================================================================
	ThemeData.set_pack_root("prehistoric", PREHISTORIC_STUB_DIR)
	StructureRegistry.clear_cache()

	var strings_pre := UiStringsT.new(true, "en", UiStringsT.DEFAULT_BASE_DIR, true)
	var session_pre := ValleySessionT.new()
	var boot_pre := session_pre.boot({
		"seed": 14099,
		"preset": "old_empire",
		"jump_in_year": 2,
		"theme_id": "prehistoric",
		"player_slots": [0, 1],
		"starting_coin": 800,
		"advance_join_day": false,
	})
	_ok(bool(boot_pre.get("ok", false))
		and session_pre.theme_id == "prehistoric"
		and session_pre.game_session.theme_id == "prehistoric"
		and ThemeData.active_id() == "prehistoric",
		"S2-01 Boot live 2-slot 'prehistoric' ValleySession (seed=14099, yr=2) synchronized with ThemeData",
		"theme=%s active_id=%s" % [session_pre.theme_id, ThemeData.active_id()])
	if not bool(boot_pre.get("ok", false)):
		session_pre.release()
		session_fan.release()
		ThemeData.set_pack_root("prehistoric", "")
		ThemeData.set_active("")
		quit(1)
		return

	# Verify live prehistoric tables actually resolved (not just silent fallback)
	StructureRegistry.clear_cache()
	var ev_pre := ChronicleFormat.parse_event_line("CROWN Hedda takes the staff of Belmere")
	var prize_pre := String(QuestDirector._prose("bindings").get("prize", ""))
	_ok(String(ev_pre.get("tag_label", "")) == "Chief's Staff" and prize_pre == "red ochre",
		"S2-02 Prehistoric theme tables resolve live under ThemeData pack root",
		"crown='%s' prize='%s'" % [String(ev_pre.get("tag_label", "")), prize_pre])

	var pre_s0 := _instantiate_all_31(session_pre, 0, strings_pre, true, true)
	var pre_s1 := _instantiate_all_31(session_pre, 1, strings_pre, false, false)
	_audit_matrix("S2[prehistoric]", pre_s0, pre_s1, strings_pre)
	_verify_zero_m12_startup_mounts("S2[prehistoric]", session_pre, pre_s0)

	# Verify ThemeChoiceModel reflects "prehistoric" cleanly alongside "fantasy"
	var m_theme_check := ThemeChoiceModelT.new(null, 0, strings_pre)
	var init_cards := m_theme_check.cards()
	var fan_card := {}
	var pre_card := {}
	for cv: Variant in init_cards:
		if cv is Dictionary:
			var pid := String((cv as Dictionary).get("pack_id", ""))
			if pid == "fantasy":
				fan_card = cv
			elif pid == "prehistoric":
				pre_card = cv
	var has_both := (not fan_card.is_empty()) and (not pre_card.is_empty())
	var pre_exchange := String(pre_card.get("exchange", ""))
	var fan_exchange := String(fan_card.get("exchange", ""))
	var choose_ok := m_theme_check.choose("prehistoric")
	var pending_cards := m_theme_check.cards()
	var pre_pending_tone := ""
	for cv: Variant in pending_cards:
		if cv is Dictionary and String((cv as Dictionary).get("pack_id", "")) == "prehistoric":
			pre_pending_tone = String(((cv as Dictionary).get("status", {}) as Dictionary).get("id", ""))
	var apply_res := m_theme_check.apply()
	var after_cards := m_theme_check.cards()
	var pre_after_active := false
	var fan_after_ready := false
	for cv: Variant in after_cards:
		if cv is Dictionary:
			var cd: Dictionary = cv
			var pid := String(cd.get("pack_id", ""))
			if pid == "prehistoric":
				pre_after_active = bool(cd.get("active", false)) and bool(cd.get("selected", false)) and bool(cd.get("enabled", false))
			elif pid == "fantasy":
				fan_after_ready = (not bool(cd.get("active", true))) and bool(cd.get("enabled", false))
	_ok(has_both and fan_exchange == "coin" and pre_exchange == "barter"
		and choose_ok and pre_pending_tone == "caution"
		and bool(apply_res.get("ok", false)) and String(apply_res.get("theme", "")) == "prehistoric"
		and pre_after_active and fan_after_ready,
		"S2-03 ThemeChoiceModel reflects 'prehistoric' (barter) cleanly alongside 'fantasy' (coin) and applies switch",
		"cards=%d fan_ex=%s pre_ex=%s pending=%s applied=%s" % [
			init_cards.size(), fan_exchange, pre_exchange, pre_pending_tone, String(apply_res.get("theme", ""))
		])

	# ==================================================================
	# SUITE 3: Live G-35 Custom Locale-Pack Override Proof Across Models
	# ==================================================================
	_tmp_l10n_dir = ProjectSettings.globalize_path("user://test_all_31_l10n_override_pack").simplify_path()
	_rm_tree(_tmp_l10n_dir)
	DirAccess.make_dir_recursive_absolute(_tmp_l10n_dir)

	var en_raw := FileAccess.get_file_as_string("res://ui/strings/en_ui.json")
	_write_text(_tmp_l10n_dir.path_join("en_ui.json"), en_raw)

	var fr_overrides := {
		# Batch-4: all 6 M12 hub models (#26..#31)
		"panel.institutions.title": "L10N_INSTITUTIONS_DU_ROYAUME",
		"panel.enterprise.title": "L10N_ENTREPRISES_DU_ROYAUME",
		"panel.civic_martial.title": "L10N_REGISTRE_CIVIQUE_MARTIAL",
		"panel.artisans.title": "L10N_ARTISANS_DU_ROYAUME",
		"panel.agrarian.title": "L10N_TRAVAUX_AGRAIRES",
		"panel.court_spectacle.title": "L10N_COUR_ET_SPECTACLES",
		# Batch-2: core RPG & world-depth models (#13..#17)
		"char.title": "L10N_PERSONNAGE_ET_BESACE",
		"char.load.light": "L10N_CHARGE_LEGERE",
		"market.place_title": "L10N_MARCHE_DE_{place}",
		"market.title": "L10N_MARCHE_ET_NEGOCE",
		"camp.title": "L10N_CAMPEMENT_SAUVAGE",
		"gather.title": "L10N_CUEILLETTE_SAUVAGE",
		"election.ledger.title": "L10N_CAMPAGNES_ELECTORALES",
		"journal.chronicle.place_title": "L10N_CHRONIQUE_DE_{place}",
		"journal.chronicle.title": "L10N_CHRONIQUE_LOCALE",
		# Batch-1 & Batch-3 models
		"atlas.here": "L10N_VOUS_ETES_ICI",
		"dungeon.stage.untaken": "L10N_RUMEUR_INEXPLOREE",
		"warband.title": "L10N_BANDE_DE_GUERRE",
		"companion.title": "L10N_COMPAGNONS_D_ARMES",
		"law.title": "L10N_LOI_ET_RENOMMEE",
		"setup.watch.title": "L10N_CHRONIQUE_VIVANTE",
		"workshop.title": "L10N_ATELIER_D_ARTISANAT",
		"homestead.title": "L10N_FOYER_ET_DOMAINE",
		"heist.hud.title": "L10N_FURTIVITE_ET_EFFRACTION",
		"depth.title": "L10N_MONTURES_FLOTTE_SEIGNEURIE",
		"codex.title": "L10N_CODEX_DU_MONDE",
		"court.title": "L10N_COUR_POLITIQUE_ET_FOI",
		"settings.title": "L10N_PARAMETRES_DU_JEU",
		"tactical.combat.title": "L10N_POSTURE_DE_COMBAT",
		# Wave-4 models + shared status & error family
		"directive.kind.raise_taxes": "L10N_HAUSSER_LES_IMPOTS",
		"card.livelihood.title": "L10N_VOTRE_SUBSISTANCE",
		"card.bank.title": "L10N_COMPTOIR_DE_CHANGE",
		"theme.in_use": "L10N_THEME_ACTIF",
		"journey.chosen": "L10N_VOIE_CHOISIE",
		"status.ready": "L10N_STATUT_PRET",
		"status.caution": "L10N_STATUT_PRUDENCE",
		"status.blocked": "L10N_STATUT_BLOQUE",
		"status.idle": "L10N_STATUT_INACTIF",
		"status.info": "L10N_STATUT_INFO",
		"status.active": "L10N_STATUT_ACTIF",
		"status.warning": "L10N_STATUT_ALERTE",
		"status.critical": "L10N_STATUT_CRITIQUE",
		"error.action.not_found": "L10N_INTROUVABLE_ICI",
	}
	var fr_doc := {
		"format": "realm-ui-strings/1",
		"schema_version": 1,
		"locale": "fr",
		"display_name": "Français (Test Override)",
		"direction": "ltr",
		"plural_forms": ["one", "other"],
		"strings": fr_overrides,
	}
	_write_text(_tmp_l10n_dir.path_join("fr_ui.json"), JSON.stringify(fr_doc, "  "))

	var s_en := UiStringsT.new(true, "en", _tmp_l10n_dir, true)
	var s_fr := UiStringsT.new(true, "fr", _tmp_l10n_dir, true)
	var s_frca := UiStringsT.new(true, "fr_ca", _tmp_l10n_dir, true)
	var audit_fr := s_fr.audit_table("fr")
	_ok(s_fr.active_locale == "fr" and bool(audit_fr.get("ok", false)) and int(audit_fr.get("error_count", -1)) == 0,
		"S3-01 Custom user:// locale override pack (fr_ui.json) passes UiStrings.audit_table() with 0 errors",
		"overrides=%d errors=%d" % [fr_overrides.size(), int(audit_fr.get("error_count", -1))])
	_ok(s_frca.tr_key("panel.institutions.title") == "L10N_INSTITUTIONS_DU_ROYAUME"
		and s_frca.tr_key("menu.settings") == s_en.tr_key("menu.settings"),
		"S3-02 Regional locale fallback chain (fr_ca -> fr -> en) resolves overrides and English fallbacks cleanly")

	# Instantiate ALL 31 models with s_fr on slot 1 while comparing against s_en on slot 0 (same live session!)
	var en_s0 := _instantiate_all_31(session_fan, 0, s_en, true, true)
	var fr_s1 := _instantiate_all_31(session_fan, 1, s_fr, false, true)

	var l10n_checks: Array[Dictionary] = [
		{"model": "InstitutionsRealmModel", "path": ["summary", "title"], "expect": "L10N_INSTITUTIONS_DU_ROYAUME"},
		{"model": "RealmEnterpriseModel", "path": ["summary", "title"], "expect": "L10N_ENTREPRISES_DU_ROYAUME"},
		{"model": "RealmCivicMartialModel", "path": ["summary", "title"], "expect": "L10N_REGISTRE_CIVIQUE_MARTIAL"},
		{"model": "RealmArtisansModel", "path": ["summary", "title"], "expect": "L10N_ARTISANS_DU_ROYAUME"},
		{"model": "RealmAgrarianModel", "path": ["summary", "title"], "expect": "L10N_TRAVAUX_AGRAIRES"},
		{"model": "RealmCourtSpectacleModel", "path": ["summary", "title"], "expect": "L10N_COUR_ET_SPECTACLES"},
		{"model": "CharacterInventoryModel", "path": ["summary", "status", "word"], "expect": "L10N_CHARGE_LEGERE"},
		{"model": "CampGatherModel", "path": ["camp", "title"], "expect": "L10N_CAMPEMENT_SAUVAGE"},
		{"model": "CampGatherModel", "path": ["gather", "title"], "expect": "L10N_CUEILLETTE_SAUVAGE"},
		{"model": "ElectionCampaignModel", "path": ["ledger", "title"], "expect": "L10N_CAMPAGNES_ELECTORALES"},
		{"model": "WarBandModel", "path": ["summary", "title"], "expect": "L10N_BANDE_DE_GUERRE"},
		{"model": "CompanionPartyModel", "path": ["summary", "title"], "expect": "L10N_COMPAGNONS_D_ARMES"},
		{"model": "LawCrimeModel", "path": ["standing", "title"], "expect": "L10N_LOI_ET_RENOMMEE"},
		{"model": "WorldSetupModel", "path": ["watch", "card", "title"], "expect": "L10N_CHRONIQUE_VIVANTE"},
		{"model": "CraftingWorkshopModel", "path": ["summary", "title"], "expect": "L10N_ATELIER_D_ARTISANAT"},
		{"model": "HomesteadFamilyModel", "path": ["summary", "title"], "expect": "L10N_FOYER_ET_DOMAINE"},
		{"model": "StealthHeistModel", "path": ["stealth_hud", "title"], "expect": "L10N_FURTIVITE_ET_EFFRACTION"},
		{"model": "DepthRealmModel", "path": ["summary", "title"], "expect": "L10N_MONTURES_FLOTTE_SEIGNEURIE"},
		{"model": "WorldCodexPanelModel", "path": ["summary", "title"], "expect": "L10N_CODEX_DU_MONDE"},
		{"model": "CourtPoliticsFaithModel", "path": ["summary", "title"], "expect": "L10N_COUR_POLITIQUE_ET_FOI"},
		{"model": "SettingsModsSaveModel", "path": ["summary", "title"], "expect": "L10N_PARAMETRES_DU_JEU"},
		{"model": "TacticalCombatModel", "path": ["combat_stance", "title"], "expect": "L10N_POSTURE_DE_COMBAT"},
		{"model": "LivelihoodHudModel", "path": ["livelihood", "title"], "expect": "L10N_VOTRE_SUBSISTANCE"},
		{"model": "WarSeaCardsModel", "path": ["bank", "title"], "expect": "L10N_COMPTOIR_DE_CHANGE"},
	]

	var override_failures: Array[String] = []
	for chk: Dictionary in l10n_checks:
		var mname := String(chk["model"])
		var path_arr: Array = chk["path"]
		var expect := String(chk["expect"])
		var fr_val: Variant = _find_entry_view(fr_s1, mname)
		var en_val: Variant = _find_entry_view(en_s0, mname)
		for seg_v: Variant in path_arr:
			var seg := String(seg_v)
			fr_val = (fr_val as Dictionary).get(seg, "") if fr_val is Dictionary else ""
			en_val = (en_val as Dictionary).get(seg, "") if en_val is Dictionary else ""
		var fr_str := String(fr_val)
		var en_str := String(en_val)
		if fr_str != expect or en_str == expect or en_str == "":
			override_failures.append("%s(fr='%s' expect='%s' en='%s')" % [mname, fr_str, expect, en_str])

	# Interpolated title overrides ({place}): MarketTradeModel & JournalChronicleModel
	var mkt_fr := String(((_find_entry_view(fr_s1, "MarketTradeModel") as Dictionary).get("summary", {}) as Dictionary).get("title", ""))
	var mkt_en := String(((_find_entry_view(en_s0, "MarketTradeModel") as Dictionary).get("summary", {}) as Dictionary).get("title", ""))
	var mkt_ok := (mkt_fr.begins_with("L10N_MARCHE_DE_") or mkt_fr == "L10N_MARCHE_ET_NEGOCE") and mkt_fr != mkt_en and mkt_fr.find("{place}") < 0

	var jour_fr := String((((_find_entry_view(fr_s1, "JournalChronicleModel") as Dictionary).get("chronicle", {}) as Dictionary).get("card", {}) as Dictionary).get("title", ""))
	var jour_en := String((((_find_entry_view(en_s0, "JournalChronicleModel") as Dictionary).get("chronicle", {}) as Dictionary).get("card", {}) as Dictionary).get("title", ""))
	var jour_ok := (jour_fr.begins_with("L10N_CHRONIQUE_DE_") or jour_fr == "L10N_CHRONIQUE_LOCALE") and jour_fr != jour_en and jour_fr.find("{place}") < 0

	# Status-word & card overrides on Wave-4 + Batch-1 remaining models (completing 31/31 coverage)
	var tc_fr_cards: Array = _find_entry_view(fr_s1, "ThemeChoiceModel") as Array
	var tc_fr_has_override := false
	for cv: Variant in tc_fr_cards:
		if cv is Dictionary and String(((cv as Dictionary).get("status", {}) as Dictionary).get("word", "")) == "L10N_THEME_ACTIF":
			tc_fr_has_override = true
	var nj_fr_cards: Array = (_find_entry_view(fr_s1, "NewJourneyModel") as Dictionary).get("discipline_cards", []) as Array
	var nj_fr_has_override := false
	for cv: Variant in nj_fr_cards:
		if cv is Dictionary and String(((cv as Dictionary).get("status", {}) as Dictionary).get("word", "")) == "L10N_VOIE_CHOISIE":
			nj_fr_has_override = true
	var sp_fr_word := String((((_find_entry_view(fr_s1, "SpellComposerModel") as Dictionary).get("preview", {}) as Dictionary).get("status", {}) as Dictionary).get("word", ""))
	var sp_en_word := String((((_find_entry_view(en_s0, "SpellComposerModel") as Dictionary).get("preview", {}) as Dictionary).get("status", {}) as Dictionary).get("word", ""))
	var sp_ok := sp_fr_word.begins_with("L10N_STATUT_") and sp_fr_word != sp_en_word
	var civic_fr_dirs: Array = (_find_entry_view(fr_s1, "CivicCardsModel") as Dictionary).get("directives", []) as Array
	var civic_ok := false
	for dv: Variant in civic_fr_dirs:
		if dv is Dictionary and String((dv as Dictionary).get("title", "")) == "L10N_HAUSSER_LES_IMPOTS":
			civic_ok = true
	var atlas_fr_setls: Array = (_find_entry_view(fr_s1, "AtlasTravelModel") as Dictionary).get("settlements", []) as Array
	var atlas_ok := false
	for sv: Variant in atlas_fr_setls:
		if sv is Dictionary and bool((sv as Dictionary).get("here", false)):
			atlas_ok = String(((sv as Dictionary).get("status", {}) as Dictionary).get("word", "")) == "L10N_VOUS_ETES_ICI"
	var dung_fr_sites: Array = (_find_entry_view(fr_s1, "SiteDungeonModel") as Dictionary).get("sites", []) as Array
	var dung_ok := false
	for sv: Variant in dung_fr_sites:
		if sv is Dictionary and String(((sv as Dictionary).get("status", {}) as Dictionary).get("word", "")) == "L10N_RUMEUR_INEXPLOREE":
			dung_ok = true
	var char_unbound_fr := CharacterInventoryModelT.new(null, 1, s_fr)
	var char_title_ok := String(char_unbound_fr.summary_card().get("title", "")) == "L10N_PERSONNAGE_ET_BESACE"

	_ok(override_failures.is_empty() and mkt_ok and jour_ok and tc_fr_has_override and nj_fr_has_override
		and sp_ok and civic_ok and atlas_ok and dung_ok and char_title_ok,
		"S3-03 Custom locale overrides flow directly into ALL 31/31 model snapshots on slot 1 while slot 0 stays English",
		"models=31/31 failures=%s mkt='%s' jour='%s' sp='%s' civic=%s atlas=%s dung=%s char_fallback=%s" % [
			str(override_failures.slice(0, 5)), mkt_fr, jour_fr, sp_fr_word, str(civic_ok), str(atlas_ok), str(dung_ok), str(char_title_ok)
		])

	# Verify zero missing keys and zero raw key leaks across ALL 31 models under s_fr
	var fr_report := {
		"node_count": 0,
		"status_count": 0,
		"invalid_statuses": [] as Array[String],
		"leaked_keys": [] as Array[String],
	}
	for e: Dictionary in fr_s1:
		_audit_node(e["view"], "S3.fr.%s" % String(e["name"]), fr_report)
	_ok(s_fr.get_missing_keys().is_empty()
		and (fr_report["leaked_keys"] as Array).is_empty()
		and (fr_report["invalid_statuses"] as Array).is_empty(),
		"S3-04 All 31 models under custom fr locale pack have 0 missing keys, 0 key leaks, and 100% valid CVD statuses",
		"statuses=%d missing=%s leaked=%s" % [
			int(fr_report["status_count"]), str(s_fr.get_missing_keys()), str(fr_report["leaked_keys"])
		])

	# Clean up temporary user:// override directory
	_rm_tree(_tmp_l10n_dir)
	_ok(not DirAccess.dir_exists_absolute(_tmp_l10n_dir),
		"S3-05 Temporary user:// locale override pack directory removed cleanly")

	# ==================================================================
	# SUITE 4: Strict 2-Slot Isolation & Zero Leaked Orphans
	# ==================================================================
	var char_s0 := CharacterInventoryModelT.new(session_fan, 0, s_en)
	var char_s1 := CharacterInventoryModelT.new(session_fan, 1, s_en)
	var r_train := char_s0.train_weapon("blade", 35)
	var xp0 := 0.0
	var xp1 := 0.0
	for sc: Variant in char_s0.skill_cards():
		if sc is Dictionary and String((sc as Dictionary).get("family", "")) == "blade":
			xp0 = float((sc as Dictionary).get("xp", 0.0))
	for sc1: Variant in char_s1.skill_cards():
		if sc1 is Dictionary and String((sc1 as Dictionary).get("family", "")) == "blade":
			xp1 = float((sc1 as Dictionary).get("xp", 0.0))
	_ok(bool(r_train.get("ok", false)) and xp0 > 0.0 and is_equal_approx(xp1, 0.0),
		"S4-01 Strict 2-slot state isolation: slot-0 weapon training leaves slot 1 untouched",
		"xp0=%.1f xp1=%.1f" % [xp0, xp1])

	# Release both live sessions and restore ThemeData defaults cleanly
	fan_s0.clear()
	fan_s1.clear()
	pre_s0.clear()
	pre_s1.clear()
	en_s0.clear()
	fr_s1.clear()
	char_s0 = null
	char_s1 = null
	m_theme_check = null
	session_pre.release()
	session_fan.release()
	session_pre = null
	session_fan = null
	ThemeData.set_pack_root("prehistoric", "")
	ThemeData.set_active("")
	StructureRegistry.clear_cache()

	await process_frame
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := final_orphans - baseline_orphans
	_ok(orphan_delta == 0,
		"S4-02 Zero leaked orphan nodes after releasing both fantasy & prehistoric 2-slot sessions",
		"baseline=%d final=%d delta=%d" % [baseline_orphans, final_orphans, orphan_delta])

	print("ALL_31_MULTI_THEME_L10N_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
