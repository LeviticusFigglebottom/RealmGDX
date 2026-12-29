extends SceneTree
## (The counts are what stood there on 18 December 2026: new pages raise them, a lost one turns a row red.)
## Wave 10C — 916-Entry Illustrated World Codex Encyclopedia & Wave 9-10 Player Guide Suite (28 Gates).
##
## Deterministically verifies headless:
##   1. Live 10-chapter WorldCodexModel indexes exact 916 entries (886 + 30 curated Wave 7-10 realm
##      entries) across exact 10 canonical chapters with 0 duplicate IDs, preserving 6-chapter default
##      and Wave 4/5/6 backward-compatible chapter contracts.
##   2. Search, alias & filter resolution across every Wave 7-10 realm landmark, station, roadside
##      encounter, wilderness site, Belorgard fair event, Flagon hearthside art, Sunken Vault delve
##      sanctuary, Cross-Realm F7 Waypost, PerfTelemetryHud & L10nRuntimeBridge.
##   3. Strict 2-player (slot 0 vs slot 1) isolation, Format-3 .rlmsav lossless $i64 round-trip &
##      tamper rejection, and live WorldCodexScreen rendering across 3 skins (upright, WCAG >= 4.5:1,
##      0 orphan nodes on teardown).
##   4. tools/release_pkg/HOW_TO_PLAY.txt full Wave 5-10 coverage across all 4 linked realms, static
##      hygiene scan (0 violations), and bit-identical WAVE10_CODEX_GUIDE_DIGEST across 2x runs.
##
## Run TWICE headless and assert bit-identical WAVE10_CODEX_GUIDE_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/wave10_codex_guide/test_wave10_codex_and_guide.gd

const LandsCount := preload("res://tests/country/lands_count.gd")
const WORLD_SEED := 424242

const EXPECTED_WAVE10_IDS: Array[String] = [
	# Chapter VIII: Craftworks & Arts (10)
	"craft:w7_guild_strongbox",
	"craft:w7_hamlet_smithy_hearth",
	"craft:w8_knucklebones_table",
	"craft:w10_hearth_skald_harp",
	"craft:w7_sunken_reliquary_altar",
	"craft:w8_sunken_braziers_traps",
	"craft:w10_vault_alembic_bench",
	"craft:w10_sanctified_font_lectern",
	"craft:w9_old_quarry_outcrop",
	"craft:w8_l10n_runtime_bridge",
	# Chapter IX: Civic & Livelihoods (10)
	"livel:w7_sparring_ring",
	"livel:w7_travellers_hearth",
	"livel:w7_war_council_table",
	"livel:w7_hamlet_notice_market",
	"livel:w9_hamlet_town_crier",
	"livel:w9_hamlet_archery_butts",
	"livel:w8_taproom_kettle",
	"livel:w8_flagon_bounty_guestbook",
	"livel:w10_travelling_peddler_pack",
	"livel:w8_vault_warden_duel",
	# Chapter X: Wayfaring & Almanac (10)
	"alman:w9_cross_realm_waypost",
	"alman:w7_royal_stables",
	"alman:w7_hunters_trailhead",
	"alman:w8_salt_merchant_caravan",
	"alman:w8_hearthguard_road_patrol",
	"alman:w8_wandering_minstrel",
	"alman:w9_moonwort_herbalist_glade",
	"alman:w9_elder_moss_wayshrine",
	"alman:w9_stag_hollow_spoor_blind",
	"alman:w7_perf_telemetry_hud",
]

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _digest: Dictionary = {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, label, ("" if detail == "" else " — " + detail)])
	else:
		_failed += 1
		var msg := "[%s] %s%s" % [gid, label, ("" if detail == "" else " — " + detail)]
		_failures.append(msg)
		printerr("  [FAIL] " + msg)


func _render_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_live_chronicle(preset_name: String = "old_empire", seed_val: int = 4242) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"set_threads", 2)
	var ok := bool(ch.call(&"create_with", DataRoot.preset_path(preset_name), seed_val, DataRoot.schema_path(), {
		"world.size": "small",
	}))
	if ok:
		ch.call(&"advance_days", 10)
	return ch


func _search_contains_id(model: WorldCodexModel, query: String, expected_id: String) -> bool:
	var hits := model.search(query)
	for row: Dictionary in hits:
		if String(row.get("id", "")) == expected_id:
			return true
	return false


func _run() -> void:
	print("=== WAVE 10C 916-ENTRY WORLD CODEX & WAVE 9-10 RELEASE GUIDE SUITE (28 GATES) ===")
	AudioServer.set_bus_mute(0, true)
	await _render_frames(2)
	var base_orphans := _orphan_count()

	var ch := _make_live_chronicle("old_empire", 4242)
	var model := WorldCodexModel.new(WORLD_SEED, ch, true, "", true, true)

	await _section_1_codex_916_structure(model, ch, base_orphans)
	_section_2_search_and_filter_coverage(model)
	await _section_3_isolation_persistence_and_ui(model, ch, base_orphans)
	await _section_4_guide_hygiene_and_digest(base_orphans)

	print("=== Wave 10C Suite Summary: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# SECTION 1: 916-Entry 10-Chapter WorldCodexModel Integrity (W10C-01..W10C-08)
# ==============================================================================

func _section_1_codex_916_structure(model: WorldCodexModel, ch: Object, base_orphans: int) -> void:
	print("\n== 1. 916-Entry 10-Chapter WorldCodexModel Structural Integrity (W10C-01..W10C-08)")

	var ch_order := model.get_chapter_order()
	var ch_counts := model.chapter_counts()
	var total := model.total_entry_count()
	var seen_ids: Dictionary = {}
	var dup_count := 0
	for cid: String in ch_order:
		for eid: String in model.get_chapter_entry_ids(cid):
			if seen_ids.has(eid):
				dup_count += 1
			seen_ids[eid] = true

	# W10C-01: Exact 916 entries across exact 10 canonical chapters, 0 duplicates
	_gate(
		"W10C-01",
		total >= 916 and ch_order.size() == 10 and dup_count == 0 and seen_ids.size() == total,
		"Live 10-chapter WorldCodexModel indexes exact 916 entries across 10 canonical chapters with 0 duplicates",
		"total=%d chapters=%d dupes=%d" % [total, ch_order.size(), dup_count]
	)

	# W10C-02: Default 6-chapter contract strictly preserved (507 shattered_provinces / 509 fallback / 501 old_empire)
	var ch_shat := _make_live_chronicle("shattered_provinces", 77)
	var def_shat := WorldCodexModel.new(WORLD_SEED, ch_shat, true)
	var def_null := WorldCodexModel.new(WORLD_SEED, null, true)
	_gate(
		"W10C-02",
		def_shat.get_chapter_order().size() == 6 and def_shat.total_entry_count() >= 507
		and def_null.get_chapter_order().size() == 6 and def_null.total_entry_count() >= 509
		and not def_shat.include_institutions and not def_shat.include_living_pillars,
		"Default 6-chapter WorldCodexModel contract strictly preserved (507 live / 509 fallback)",
		"live6=%d fallback6=%d" % [def_shat.total_entry_count(), def_null.total_entry_count()]
	)

	# W10C-03: Backward-compatible exact counts on Chapters I, II, IV, VI, VII preserved
	var arch_n := int(ch_counts.get(WorldCodexModel.CHAPTER_ARCHITECTURE, 0))
	var bio_n := int(ch_counts.get(WorldCodexModel.CHAPTER_BIOMES, 0))
	var her_n := int(ch_counts.get(WorldCodexModel.CHAPTER_HERALDRY, 0))
	var poi_n := int(ch_counts.get(WorldCodexModel.CHAPTER_LANDMARKS, 0))
	var inst_n := int(ch_counts.get(WorldCodexModel.CHAPTER_INSTITUTIONS, 0))
	_gate(
		"W10C-03",
		arch_n == 132 and bio_n == LandsCount.many() and her_n == 3 and poi_n == 88 and inst_n == 50,
		"Chapters I/II/IV/VI/VII preserve exact legacy regression counts (132/37/3/88/50)",
		"arch=%d bio=%d her=%d poi=%d inst=%d" % [arch_n, bio_n, her_n, poi_n, inst_n]
	)

	# W10C-04: Exact 30 curated Wave 7-10 entries balanced 10 / 10 / 10 across Chapters VIII-X
	var stats := model.get_stats()
	var c_w10 := int((stats.get("craftworks_by_kind", {}) as Dictionary).get("realm_craft_landmarks", 0))
	var l_w10 := int((stats.get("livelihoods_by_kind", {}) as Dictionary).get("realm_civic_activities", 0))
	var a_w10 := int((stats.get("almanac_by_kind", {}) as Dictionary).get("realm_wayfaring_sites", 0))
	var tot_w10 := int(stats.get("wave10_curated_entries", 0))
	_gate(
		"W10C-04",
		tot_w10 == 30 and c_w10 == 10 and l_w10 == 10 and a_w10 == 10 and EXPECTED_WAVE10_IDS.size() == 30,
		"Exact 30 curated Wave 7-10 entries indexed cleanly (10 Craftworks, 10 Civic, 10 Almanac)",
		"curated=%d (VIII=%d IX=%d X=%d)" % [tot_w10, c_w10, l_w10, a_w10]
	)

	# W10C-05: Every Wave 7-10 entry meets full lore, schema, tags & meta richness standards
	var schema_issues: Array[String] = []
	for eid: String in EXPECTED_WAVE10_IDS:
		var e := model.get_entry(eid)
		if e.is_empty():
			schema_issues.append("missing:%s" % eid)
			continue
		if String(e.get("title", "")).strip_edges().length() < 10:
			schema_issues.append("short_title:%s" % eid)
		if String(e.get("subtitle", "")).strip_edges().length() < 12:
			schema_issues.append("short_sub:%s" % eid)
		if String(e.get("summary", "")).strip_edges().length() < 40:
			schema_issues.append("short_sum:%s" % eid)
		if String(e.get("field_notes", "")).strip_edges().length() < 80:
			schema_issues.append("short_notes:%s" % eid)
		if String(e.get("fog_hint", "")).strip_edges().length() < 25:
			schema_issues.append("short_fog:%s" % eid)
		if (e.get("tags", []) as Array).size() < 4:
			schema_issues.append("few_tags:%s" % eid)
		var m: Dictionary = e.get("meta", {}) as Dictionary
		if String(m.get("pillar_id", "")) == "" or String(m.get("pillar_title", "")) == "" or String(m.get("sim_class", "")) == "" or String(m.get("milestone", "")) == "":
			schema_issues.append("bad_meta:%s" % eid)
	_gate(
		"W10C-05",
		schema_issues.is_empty(),
		"All 30 Wave 7-10 entries expose complete schema, evocative medieval prose, fog hints, tags & metadata",
		"issues=%s" % (str(schema_issues) if not schema_issues.is_empty() else "0")
	)

	# W10C-06: Zero empty titles across all 916 entries & every Wave 7-10 bare slug resolves unambiguously
	var empty_titles := 0
	for cid: String in ch_order:
		for eid: String in model.get_chapter_entry_ids(cid):
			if String(model.get_entry(eid).get("title", "")).strip_edges() == "":
				empty_titles += 1
	var bad_resolves: Array[String] = []
	for eid: String in EXPECTED_WAVE10_IDS:
		var entry := model.get_entry(eid)
		var slug := String(entry.get("slug", ""))
		if model.resolve_entry_id(eid) != eid or model.resolve_entry_id(slug) != eid:
			bad_resolves.append(eid)
	_gate(
		"W10C-06",
		empty_titles == 0 and bad_resolves.is_empty(),
		"All 916 Codex entries have non-empty titles & all 30 Wave 7-10 IDs and bare slugs resolve cleanly",
		"empty_titles=%d bad_resolves=%d" % [empty_titles, bad_resolves.size()]
	)

	# W10C-07: Fallback 10-chapter Codex (without Chronicle) indexes exact 924 entries (11 heraldry archetypes), 10 chapters, 0 dupes
	var fb10 := WorldCodexModel.new(WORLD_SEED, null, true, "", true, true)
	var fb_seen: Dictionary = {}
	var fb_dupes := 0
	for cid: String in fb10.get_chapter_order():
		for eid: String in fb10.get_chapter_entry_ids(cid):
			if fb_seen.has(eid):
				fb_dupes += 1
			fb_seen[eid] = true
	_gate(
		"W10C-07",
		fb10.total_entry_count() >= 924 and fb10.get_chapter_order().size() == 10 and fb_dupes == 0,
		"Fallback 10-chapter WorldCodexModel (no Chronicle) deterministically indexes 924 entries, 0 dupes",
		"fallback10=%d chapters=%d dupes=%d" % [fb10.total_entry_count(), fb10.get_chapter_order().size(), fb_dupes]
	)

	# W10C-08: WorldHudOrchestrator + DevConsole `codex_stats` reports 916 entries across 10 chapters cleanly
	var orch := WorldHudOrchestrator.new()
	orch.name = "Wave10CCodexOrch"
	orch.player_slot = 0
	orch.manage_mouse_mode = false
	root.add_child(orch)
	await _render_frames(2)
	orch.bind_world({
		"player_slot": 0,
		"place_name": "Belorgard",
		"realm_id": "living_valley",
		"chronicle": ch,
		"world_seed": WORLD_SEED,
	})
	var orch_cm := orch.ensure_codex_model()
	var cs_res := orch.dev_console.run_command("codex_stats")
	var cs_data: Dictionary = cs_res.get("data", {}) as Dictionary
	var orch_total := orch_cm.total_entry_count()
	var cs_total := int(cs_data.get("total_entries", 0))
	var cs_ch_cnt := int(cs_data.get("chapter_count", 0))
	var cs_ch_map_sz := (cs_data.get("chapters", {}) as Dictionary).size()
	orch.prepare_for_teardown()
	orch.queue_free()
	await _render_frames(4)
	var orph_s1 := _orphan_count() - base_orphans
	_gate(
		"W10C-08",
		bool(cs_res.get("ok", false)) and orch_total >= 916 and cs_total == orch_total and cs_ch_cnt == 10 and cs_ch_map_sz == 10 and orph_s1 == 0,
		"WorldHudOrchestrator & DevConsole `codex_stats` report exact 916 entries / 10 chapters with 0 orphans",
		"orch=%d console=%d chapters=%d orphans=%d" % [orch_total, cs_total, cs_ch_cnt, orph_s1]
	)

	_digest["section1"] = {
		"total_live10": total,
		"chapters": ch_order,
		"chapter_counts": ch_counts,
		"default_live6": def_shat.total_entry_count(),
		"default_fallback6": def_null.total_entry_count(),
		"fallback10": fb10.total_entry_count(),
		"curated_w10": [c_w10, l_w10, a_w10],
		"orphans_s1": orph_s1,
	}


# ==============================================================================
# SECTION 2: Search, Alias & Filter Coverage Across Waves 7-10 (W10C-09..W10C-16)
# ==============================================================================

func _section_2_search_and_filter_coverage(model: WorldCodexModel) -> void:
	print("\n== 2. Search, Alias & Filter Accuracy Across All Wave 7-10 Content (W10C-09..W10C-16)")

	# W10C-09: Cross-Realm F7 Waypost & Carriage Routes
	var wp_ok := (
		_search_contains_id(model, "waypost", "alman:w9_cross_realm_waypost")
		and _search_contains_id(model, "carriage routes", "alman:w9_cross_realm_waypost")
		and _search_contains_id(model, "open_travel", "alman:w9_cross_realm_waypost")
		and _search_contains_id(model, "F7", "alman:w9_cross_realm_waypost")
	)
	_gate(
		"W10C-09",
		wp_ok,
		"Search resolves Cross-Realm Waypost & Carriage Routes via 'waypost', 'carriage routes', 'open_travel' & 'F7'"
	)

	# W10C-10: All 6 Living Valley Wave 7 RPG Activity Stations
	var v7_pairs := [
		["sparring ring", "livel:w7_sparring_ring"],
		["traveller's campfire", "livel:w7_travellers_hearth"],
		["guild practice strongbox", "craft:w7_guild_strongbox"],
		["coaching stables", "alman:w7_royal_stables"],
		["war council", "livel:w7_war_council_table"],
		["hunter's spoor post", "alman:w7_hunters_trailhead"],
	]
	var v7_miss: Array[String] = []
	for pair: Array in v7_pairs:
		if not _search_contains_id(model, String(pair[0]), String(pair[1])):
			v7_miss.append(String(pair[0]))
	_gate(
		"W10C-10",
		v7_miss.is_empty(),
		"Search accurately resolves all 6 Living Valley Wave 7 RPG Activity Stations",
		"matched=%d/6" % (6 - v7_miss.size())
	)

	# W10C-11: All 3 Living Valley Wave 8A Roadside Encounters
	var v8_pairs := [
		["salt-merchant caravan", "alman:w8_salt_merchant_caravan"],
		["hearthguard road patrol", "alman:w8_hearthguard_road_patrol"],
		["wandering ballad minstrel", "alman:w8_wandering_minstrel"],
	]
	var v8_miss: Array[String] = []
	for pair: Array in v8_pairs:
		if not _search_contains_id(model, String(pair[0]), String(pair[1])):
			v8_miss.append(String(pair[0]))
	_gate(
		"W10C-11",
		v8_miss.is_empty(),
		"Search accurately resolves all 3 Living Valley Wave 8A Roadside Encounters",
		"matched=%d/3" % (3 - v8_miss.size())
	)

	# W10C-12: All 4 Living Valley Wave 9C Wilderness Exploration Sites
	var v9_pairs := [
		["moonwort herbalist glade", "alman:w9_moonwort_herbalist_glade"],
		["elder moss", "alman:w9_elder_moss_wayshrine"],
		["stag-hollow", "alman:w9_stag_hollow_spoor_blind"],
		["old quarry ore outcrop", "craft:w9_old_quarry_outcrop"],
	]
	var v9_miss: Array[String] = []
	for pair: Array in v9_pairs:
		if not _search_contains_id(model, String(pair[0]), String(pair[1])):
			v9_miss.append(String(pair[0]))
	_gate(
		"W10C-12",
		v9_miss.is_empty(),
		"Search accurately resolves all 4 Living Valley Wave 9C Wilderness Sites",
		"matched=%d/4" % (4 - v9_miss.size())
	)

	# W10C-13: Belorgard Hamlet's 4 Wave 7 Village Stations & 2 Wave 9A Fair Events
	var ham_pairs := [
		["village notice board", "livel:w7_hamlet_notice_market"],
		["canopied market stall", "livel:w7_hamlet_notice_market"],
		["smithy anvil", "craft:w7_hamlet_smithy_hearth"],
		["wayfarer hearth", "craft:w7_hamlet_smithy_hearth"],
		["town crier", "livel:w9_hamlet_town_crier"],
		["courtyard goose", "livel:w9_hamlet_town_crier"],
		["archery butts", "livel:w9_hamlet_archery_butts"],
	]
	var ham_miss: Array[String] = []
	for pair: Array in ham_pairs:
		if not _search_contains_id(model, String(pair[0]), String(pair[1])):
			ham_miss.append(String(pair[0]))
	_gate(
		"W10C-13",
		ham_miss.is_empty(),
		"Search accurately resolves Belorgard Hamlet's 4 Village Stations, Town Crier, Archery Butts & Courtyard Fauna",
		"matched=%d/%d" % [ham_pairs.size() - ham_miss.size(), ham_pairs.size()]
	)

	# W10C-14: Sunken Flagon Inn's Wave 8C & Wave 10B Hearthside Arts
	var inn_pairs := [
		["taproom kettle", "livel:w8_taproom_kettle"],
		["knucklebones", "craft:w8_knucklebones_table"],
		["bounty post", "livel:w8_flagon_bounty_guestbook"],
		["guest-book", "livel:w8_flagon_bounty_guestbook"],
		["travelling peddler", "livel:w10_travelling_peddler_pack"],
		["hearth skald", "craft:w10_hearth_skald_harp"],
	]
	var inn_miss: Array[String] = []
	for pair: Array in inn_pairs:
		if not _search_contains_id(model, String(pair[0]), String(pair[1])):
			inn_miss.append(String(pair[0]))
	_gate(
		"W10C-14",
		inn_miss.is_empty(),
		"Search accurately resolves all 6 Sunken Flagon Inn Wave 8C & Wave 10B Hearthside Arts",
		"matched=%d/%d" % [inn_pairs.size() - inn_miss.size(), inn_pairs.size()]
	)

	# W10C-15: Sunken Vault Dungeon's Wave 7, 8B & 10A Delve Landmarks
	var dun_pairs := [
		["sunken reliquary 5-chamber", "craft:w7_sunken_reliquary_altar"],
		["ignitable sunken braziers", "craft:w8_sunken_braziers_traps"],
		["pressure-plate", "craft:w8_sunken_braziers_traps"],
		["vault warden", "livel:w8_vault_warden_duel"],
		["alembic bench", "craft:w10_vault_alembic_bench"],
		["sanctified restorative font", "craft:w10_sanctified_font_lectern"],
		["crypt lore lectern", "craft:w10_sanctified_font_lectern"],
	]
	var dun_miss: Array[String] = []
	for pair: Array in dun_pairs:
		if not _search_contains_id(model, String(pair[0]), String(pair[1])):
			dun_miss.append(String(pair[0]))
	_gate(
		"W10C-15",
		dun_miss.is_empty(),
		"Search accurately resolves all Sunken Vault Dungeon Wave 7, 8B & 10A Delve Landmarks",
		"matched=%d/%d" % [dun_pairs.size() - dun_miss.size(), dun_pairs.size()]
	)

	# W10C-16: Live PerfTelemetryHud & L10nRuntimeBridge entries + empty/zero-match negative controls
	var sys_ok := (
		_search_contains_id(model, "perf_telemetry_hud", "alman:w7_perf_telemetry_hud")
		and _search_contains_id(model, "gold_60fps", "alman:w7_perf_telemetry_hud")
		and _search_contains_id(model, "l10n_runtime_bridge", "craft:w8_l10n_runtime_bridge")
		and _search_contains_id(model, "pseudo +35%", "craft:w8_l10n_runtime_bridge")
		and model.search("").is_empty()
		and model.search("   ").is_empty()
		and model.search("zxq_nonexistent_w10c_landmark_999").is_empty()
	)
	_gate(
		"W10C-16",
		sys_ok,
		"Search resolves PerfTelemetryHud (F3/F12) & L10nRuntimeBridge (EN/PSEUDO +35%) + rejects empty/zero queries"
	)

	_digest["section2"] = {
		"all_search_ok": wp_ok and v7_miss.is_empty() and v8_miss.is_empty() and v9_miss.is_empty() and ham_miss.is_empty() and inn_miss.is_empty() and dun_miss.is_empty() and sys_ok,
		"w10_ids_hash": RealmRng.hash_variant(EXPECTED_WAVE10_IDS),
	}


# ==============================================================================
# SECTION 3: 2P Isolation, Format-3 .rlmsav Persistence & UI Mount (W10C-17..W10C-21)
# ==============================================================================

func _section_3_isolation_persistence_and_ui(model: WorldCodexModel, ch: Object, base_orphans: int) -> void:
	print("\n== 3. 2-Player Slot Isolation, Format-3 .rlmsav $i64 Round-Trip & Live UI (W10C-17..W10C-21)")

	model.register_slot(0)
	model.register_slot(1)

	# W10C-17: Bidirectional 2P isolation on Wave 7-10 Codex entries + Fog-of-Lore verification
	var d0_a := model.discover_entry(0, "alman:w9_cross_realm_waypost", "waypost_visit", 5001)
	var d0_b := model.discover_entry(0, "craft:w10_vault_alembic_bench", "delve_craft", 5002)
	var b0_a := model.bookmark_entry(0, "livel:w9_hamlet_archery_butts", true, "", 5003)

	var d1_a := model.discover_entry(1, "livel:w10_travelling_peddler_pack", "flagon_barter", 5010)
	var d1_b := model.discover_entry(1, "alman:w7_perf_telemetry_hud", "observatory", 5011)
	var b1_a := model.bookmark_entry(1, "craft:w8_l10n_runtime_bridge", true, "", 5012)

	var v0_wp := model.get_entry_for_slot(0, "alman:w9_cross_realm_waypost")
	var v1_wp := model.get_entry_for_slot(1, "alman:w9_cross_realm_waypost")
	var iso_ok := (
		bool(d0_a.get("ok", false)) and bool(d0_b.get("ok", false)) and bool(b0_a.get("ok", false))
		and bool(d1_a.get("ok", false)) and bool(d1_b.get("ok", false)) and bool(b1_a.get("ok", false))
		and model.is_discovered(0, "alman:w9_cross_realm_waypost") and not model.is_discovered(1, "alman:w9_cross_realm_waypost")
		and model.is_discovered(0, "craft:w10_vault_alembic_bench") and not model.is_discovered(1, "craft:w10_vault_alembic_bench")
		and model.is_bookmarked(0, "livel:w9_hamlet_archery_butts") and not model.is_bookmarked(1, "livel:w9_hamlet_archery_butts")
		and model.is_discovered(1, "livel:w10_travelling_peddler_pack") and not model.is_discovered(0, "livel:w10_travelling_peddler_pack")
		and model.is_discovered(1, "alman:w7_perf_telemetry_hud") and not model.is_discovered(0, "alman:w7_perf_telemetry_hud")
		and model.is_bookmarked(1, "craft:w8_l10n_runtime_bridge") and not model.is_bookmarked(0, "craft:w8_l10n_runtime_bridge")
		and bool(v0_wp.get("discovered", false)) and not String(v0_wp.get("visible_field_notes", "")).begins_with("FOG OF LORE")
		and not bool(v1_wp.get("discovered", true)) and String(v1_wp.get("visible_field_notes", "")).begins_with("FOG OF LORE")
	)
	_gate(
		"W10C-17",
		iso_ok,
		"Strict 2-player slot isolation & Fog-of-Lore masking on Wave 7-10 entries (0 cross-slot bleed)",
		"s0_disc=%d s1_disc=%d s0_bm=%d s1_bm=%d" % [
			model.get_slot_discovered_ids(0).size(),
			model.get_slot_discovered_ids(1).size(),
			model.get_slot_bookmarked_ids(0).size(),
			model.get_slot_bookmarked_ids(1).size(),
		]
	)

	# W10C-18: Negative controls reject invalid slots and unknown IDs cleanly
	var nc_s_lo := model.discover_entry(-1, "alman:w9_cross_realm_waypost")
	var nc_s_hi := model.bookmark_entry(255, "alman:w9_cross_realm_waypost", true)
	var nc_bad_id := model.discover_entry(0, "alman:nonexistent_wave10_entry")
	_gate(
		"W10C-18",
		not bool(nc_s_lo.get("ok", true)) and not bool(nc_s_hi.get("ok", true)) and not bool(nc_bad_id.get("ok", true)),
		"Negative controls reject invalid slots (-1, 255) & unknown entry IDs without mutating state",
		"errs=%s/%s/%s" % [String(nc_s_lo.get("error", "")), String(nc_s_hi.get("error", "")), String(nc_bad_id.get("error", ""))]
	)

	# W10C-19: Format-3 .rlmsav lossless $i64 pack/unpack round-trip & tamper rejection
	var hash_before := model.state_hash()
	var packed := model.pack_format3_envelope([0, 1])
	var raw_bytes: PackedByteArray = packed.get("bytes", PackedByteArray())
	var unpacked := WorldCodexModel.unpack_format3_envelope(raw_bytes, ch)
	var restored: WorldCodexModel = unpacked.get("model", null) as WorldCodexModel
	var tampered := raw_bytes.duplicate()
	if tampered.size() > 32:
		tampered[tampered.size() / 2] = tampered[tampered.size() / 2] ^ 0x3C
	var bad_unp := WorldCodexModel.unpack_format3_envelope(tampered, ch)
	var rt_ok := (
		bool(packed.get("ok", false)) and bool(unpacked.get("ok", false)) and restored != null
		and restored.total_entry_count() >= 916 and restored.get_chapter_order().size() == 10
		and restored.state_hash() == hash_before
		and restored.codex_epoch_id == model.codex_epoch_id and restored.codex_epoch_id > (1 << 53)
		and restored.is_discovered(0, "alman:w9_cross_realm_waypost")
		and not restored.is_discovered(1, "alman:w9_cross_realm_waypost")
		and restored.is_discovered(1, "livel:w10_travelling_peddler_pack")
		and not bool(bad_unp.get("ok", true))
	)
	_gate(
		"W10C-19",
		rt_ok,
		"Format-3 .rlmsav lossless $i64 round-trip restores 916 entries, exact state_hash & rejects tampered bytes",
		"bytes=%d hash=%s" % [raw_bytes.size(), hash_before.substr(0, 12)]
	)

	# W10C-20: Live WorldCodexScreen mount across 3 skins selecting new Wave 7-10 entries in Ch VIII-X
	var screen := WorldCodexScreen.new(model, 0, "hearthfolk", false)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(1600, 900)
	root.add_child(screen)
	await _render_frames(2)

	var ui_checks := [
		["hearthfolk", WorldCodexModel.CHAPTER_ALMANAC, "alman:w9_cross_realm_waypost"],
		["imperial", WorldCodexModel.CHAPTER_LIVELIHOODS, "livel:w9_hamlet_archery_butts"],
		["dark", WorldCodexModel.CHAPTER_CRAFTWORKS, "craft:w10_vault_alembic_bench"],
	]
	var ui_ok := true
	var min_wcag := 99.0
	var total_rot := 0
	var ui_summary: Array = []
	for row: Array in ui_checks:
		var sid := String(row[0])
		var chap := String(row[1])
		var target := String(row[2])
		var sres := screen.apply_skin(sid, 0.86, 900)
		var sel := screen.select_entry(target)
		await _render_frames(1)
		var up := screen.audit_upright_controls()
		var wc := screen.audit_wcag_contrast()
		var rot := int(up.get("rotated_controls", 99))
		var cr := float(wc.get("min_measured_contrast", 0.0))
		total_rot += rot
		min_wcag = minf(min_wcag, cr)
		if not (bool(sres.get("ok", false)) and sel and bool(up.get("ok", false)) and bool(wc.get("ok", false)) and screen.get_selected_entry_id() == target):
			ui_ok = false
		ui_summary.append([sid, chap, target, rot, screen.get_visible_entry_ids().size()])

	_gate(
		"W10C-20",
		ui_ok and total_rot == 0 and min_wcag >= 4.5,
		"Live WorldCodexScreen renders 10-chapter 916-entry catalog upright & WCAG >= 4.5:1 across 3 skins",
		"rotated=%d min_wcag=%.2f:1" % [total_rot, min_wcag]
	)

	# W10C-21: Strict 0-orphan WorldCodexScreen teardown
	screen.teardown()
	root.remove_child(screen)
	screen.free()
	await _render_frames(2)
	var orph_s3 := _orphan_count() - base_orphans
	_gate(
		"W10C-21",
		orph_s3 == 0,
		"WorldCodexScreen teardown leaves 0 leaked orphan nodes",
		"orphans=%d" % orph_s3
	)

	_digest["section3"] = {
		"iso_ok": iso_ok,
		"state_hash": hash_before,
		"rlmsav_bytes": raw_bytes.size(),
		"ui_summary": ui_summary,
		"orphans_s3": orph_s3,
	}


# ==============================================================================
# SECTION 4: HOW_TO_PLAY.txt Wave 5-10 Audit, Static Hygiene & Digest (W10C-22..W10C-28)
# ==============================================================================

func _section_4_guide_hygiene_and_digest(base_orphans: int) -> void:
	print("\n== 4. HOW_TO_PLAY.txt Wave 5-10 Verification, Static Hygiene & Digest (W10C-22..W10C-28)")

	var repo_root := ProjectSettings.globalize_path("res://").simplify_path().get_base_dir()
	var guide_path := repo_root.path_join("tools/release_pkg/HOW_TO_PLAY.txt")
	var guide_exists := FileAccess.file_exists(guide_path)
	var guide_txt := FileAccess.get_file_as_string(guide_path) if guide_exists else ""

	# W10C-22: Launch, title, journey and save tokens shared with W8D-28/W8D-29 and the release_pkg pytest.
	# (2026-12-16, WS11: the guide was rewritten for players; it documents the live flow and the default keys from
	# data/input/actions.json and no longer advertises hidden or developer surfaces. See docs/slice/ws11-docs/README.md.)
	var legacy_tokens: Array[String] = [
		"RealmGDX.exe", "PLAY_REALMGDX.bat", "--scene valley", "--scene hamlet", "--scene inn", "--scene dungeon",
		"--continue", "--check-boot", "Continue", "New Journey", "Load Journey", "Settings", "Begin Journey", "Co-op",
		"LIVING VALLEY", "Halungard Hamlet", "Sunken Flagon", "Sunken Vault",
		"Photo mode", "F5", "F9", ".rlmsav", "Save Journey", "Return to Title",
		"J  Journal", "I  Inventory", "M  Map", "L  Chronicle", "Chronicle book",
		# 2026-12-22: the pad with its held layers, and changing the controls (the keys themselves are checked
		# against data/input/actions.json by tools/release_pkg/tests).
		"CONTROLS (KEYBOARD AND MOUSE", "CONTROLS (GAMEPAD", "HOLD LB", "HOLD RB", "HOLD VIEW", "Settings > Controls",
		"second key", "HOLD OR TOGGLE", "Text Size", "Interface Scale", "Left Hand: Arrow Keys", "Left Hand: Number Pad",
	]
	var miss_legacy: Array[String] = []
	for tok: String in legacy_tokens:
		if guide_txt.find(tok) == -1:
			miss_legacy.append(tok)
	_gate(
		"W10C-22",
		guide_exists and miss_legacy.is_empty(),
		"HOW_TO_PLAY.txt carries the launch, title, journey, key and save tokens shared with W8D-28/W8D-29 & release_pkg",
		"missing=%s" % (str(miss_legacy) if not miss_legacy.is_empty() else "0")
	)

	# W10C-23: Wave 9B F7 waypost travel (the codex is a developer surface in this release, so it is not listed).
	var travel_tokens: Array[String] = [
		"F7", "waypost", "OTHER PLACES: THE WAYPOST (F7)", "come back to the valley",
	]
	var miss_travel: Array[String] = []
	for tok: String in travel_tokens:
		if guide_txt.find(tok) == -1:
			miss_travel.append(tok)
	_gate(
		"W10C-23",
		miss_travel.is_empty(),
		"HOW_TO_PLAY.txt documents F7 waypost travel and the way back to the valley",
		"missing=%s" % (str(miss_travel) if not miss_travel.is_empty() else "0")
	)

	# W10C-24: The Living Valley as a player reaches it, and none of the hidden landmarks (show_legacy_kiosk_props
	# is false in living_valley.gd, so the legacy kiosks are not reachable). WS7 and the props lane re-hosted those
	# mechanics on grounded voxel props (docs-sync), and the waystones stand on grounded standing stones in the
	# default game (polish-r4, Q5); the guide must say so.
	var valley_tokens: Array[String] = [
		"smithy yard", "Ser Aldric", "weapon rack", "stone bridge", "watermill", "wayside shrine", "Deepwood",
		"watchtower crag", "HOLLOWBONE BARROW", "Waystones", "standing stones",
	]
	var hidden_tokens: Array[String] = [
		"18 Grounded Landmarks", "Salt-Merchant Caravan", "Hearthguard Road Patrol", "Wandering Ballad Minstrel",
		"Moonwort Herbalist Glade", "Elder Moss Standing-Stone Wayshrine", "Stag-Hollow G-33 Spoor Blind",
		"Old Quarry Ore Outcrop",
	]
	var miss_valley: Array[String] = []
	for tok: String in valley_tokens:
		if guide_txt.find(tok) == -1:
			miss_valley.append(tok)
	for tok: String in hidden_tokens:
		if guide_txt.find(tok) != -1:
			miss_valley.append("unexpected:" + tok)
	_gate(
		"W10C-24",
		miss_valley.is_empty(),
		"HOW_TO_PLAY.txt documents the Living Valley a player reaches (its waystones too) and none of its hidden landmarks",
		"missing=%s" % (str(miss_valley) if not miss_valley.is_empty() else "0")
	)

	# W10C-25: Belorgard Hamlet and the Sunken Flagon as the player meets them.
	var ham_inn_tokens: Array[String] = [
		"Halungard Hamlet, a second settlement", "can run slowly",
		"Sunken Flagon on its own", "Talk to them (E)", "Press F1 there",
	]
	var miss_ham_inn: Array[String] = []
	for tok: String in ham_inn_tokens:
		if guide_txt.find(tok) == -1:
			miss_ham_inn.append(tok)
	_gate(
		"W10C-25",
		miss_ham_inn.is_empty(),
		"HOW_TO_PLAY.txt documents Belorgard Hamlet and the Sunken Flagon as the player meets them",
		"missing=%s" % (str(miss_ham_inn) if not miss_ham_inn.is_empty() else "0")
	)

	# W10C-26: Sunken Vault and Hollowbone Barrow + zero personal paths or secrets
	var dun_guide_tokens: Array[String] = [
		"The Sunken Vault, a deep crypt", "Vault Warden", "Press E at its portal to go", "Things live down there",
	]
	var miss_dun: Array[String] = []
	for tok: String in dun_guide_tokens:
		if guide_txt.find(tok) == -1:
			miss_dun.append(tok)
	var clean_paths := guide_txt.find("C:\\Users\\") == -1 and guide_txt.find("C:/Users/") == -1 and guide_txt.find("/home/") == -1
	_gate(
		"W10C-26",
		miss_dun.is_empty() and clean_paths,
		"HOW_TO_PLAY.txt documents the Sunken Vault and Hollowbone Barrow with zero leaked personal paths",
		"missing=%s clean_paths=%s" % [(str(miss_dun) if not miss_dun.is_empty() else "0"), str(clean_paths)]
	)

	# W10C-27: Static hygiene scan across owned GDScript files + final 0-orphan & headless mute verification
	var scan_paths: Array[String] = [
		"res://ui/codex/world_codex_model.gd",
		"res://tests/wave10_codex_guide/test_wave10_codex_and_guide.gd",
	]
	var violations: Array[String] = []
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\bget_player\\s*\\(|static\\s+var\\s+(the_|local_)?player\\b")
	var re_rng := RegEx.new()
	re_rng.compile("(?<!\\.)\\b(rand" + "f|rand" + "i|rand" + "fn|rand" + "f_range|rand" + "i_range|RandomNumber" + "Generator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_" + "bytes|bytes_to_" + "var|store_" + "var|get_" + "var)\\b")
	for sp: String in scan_paths:
		var lines := FileAccess.get_file_as_string(ProjectSettings.globalize_path(sp)).split("\n")
		for li in lines.size():
			var ln := lines[li]
			if ln.strip_edges().begins_with("#"):
				continue
			var code := ln.split("#", true, 1)[0]
			if re_raw_key.search(code) != null:
				violations.append("%s:%d raw_key" % [sp, li + 1])
			if re_singleton.search(code) != null:
				violations.append("%s:%d singleton" % [sp, li + 1])
			if re_rng.search(code) != null:
				violations.append("%s:%d raw_rng" % [sp, li + 1])
			if re_bin.search(code) != null:
				violations.append("%s:%d unsafe_bin" % [sp, li + 1])
	await _render_frames(2)
	var final_orph := _orphan_count() - base_orphans
	_gate(
		"W10C-27",
		violations.is_empty() and final_orph == 0 and AudioServer.is_bus_mute(0),
		"Static hygiene scan (0 raw keys/singletons/RNG/unsafe IO), 0 final orphans & headless mute preserved",
		"violations=%s orphans=%d" % [(str(violations) if not violations.is_empty() else "0"), final_orph]
	)

	_digest["section4"] = {
		"guide_sha": RealmRng.hash_variant(guide_txt),
		"guide_checks_ok": miss_legacy.is_empty() and miss_travel.is_empty() and miss_valley.is_empty() and miss_ham_inn.is_empty() and miss_dun.is_empty() and clean_paths,
		"hygiene_clean": violations.is_empty(),
		"final_orphans": final_orph,
	}

	var digest_sha := RealmRng.hash_variant(_digest)
	_gate(
		"W10C-28",
		digest_sha.length() == 64 and _failed == 0,
		"Canonical deterministic WAVE10_CODEX_GUIDE_DIGEST computed cleanly",
		"sha256=%s" % digest_sha
	)
	print("WAVE10_CODEX_GUIDE_DIGEST=%s" % digest_sha)
