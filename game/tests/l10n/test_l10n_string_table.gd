extends SceneTree
## Comprehensive Headless Verification Suite for Gap G-35:
## Localisation String-Table Architecture, Canonical English UI String Table & Pseudo-Locale Stress Audit.
##
## 28 Verification Gates covering:
##   - DataRoot loading of `data/l10n/{schema,ui_en,ui_pseudo}.json` (>= 200 keys across all 6 groups)
##   - 100% coverage of all 12 RPG screens (`screen.*`) and all 45 `client_prefs.json` settings (`prefs.*`)
##   - 100% key, plural-form, and `{placeholder}` parity between `ui_en.json` and `ui_pseudo.json`
##   - Exact deterministic match of `generate_pseudo_string()` against every entry in `ui_pseudo.json`
##   - Single-pass named placeholder interpolation & ICU-style pluralization (`1 day` vs `5 days`, `0/1/42 copper`)
##   - Graceful secondary-locale fallback to `en` + diagnostic recording & safe `[MISSING:key]` marker
##   - Corrupt JSON, UTF-8 BOM, path-traversal resilience, and parity auditor negative controls
##   - 2P Co-op `PlayerSlots` per-slot locale isolation (`Slot 0 = en`, `Slot 1 = pseudo`, zero bleed!)
##   - Live `UiSkin` Control layout stress test in `en` vs `+35%` `pseudo` (at 1.0x and 1.5x text scale)
##     proving zero text clipping, zero minimum-size overflow, and 0 leaked orphan nodes
##   - Lossless `export_state_dict()` / `import_state_dict()` round-trip + static hygiene + font glyph check
##   - Bit-identical SHA-256 `L10N_DIGEST=<hex>` across consecutive headless runs.
##
## Run:
##   godot --headless --path game -s res://tests/l10n/test_l10n_string_table.gd

const L10nT := preload("res://core/l10n_string_table.gd")
const DataRoot := preload("res://core/data_root.gd")
const RngLib := preload("res://core/rng.gd")
const PlayerSlotsT := preload("res://core/commands/player_slots.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

var _passed := 0
var _failed := 0
var _frame := 0
var _phase := 0

var _digest_payload: Dictionary = {}
var _l10n: L10nT = null
var _scratch_dir := ""
var _orphans_before_ui := 0
var _ui_test_root: Control = null
var _ui_en_panel: PanelContainer = null
var _ui_ps_panel: PanelContainer = null
var _ui_en_buttons: Array[Button] = []
var _ui_ps_buttons: Array[Button] = []
var _ui_en_labels: Array[Label] = []
var _ui_ps_labels: Array[Label] = []
var _ui_scaled_scroll: ScrollContainer = null
var _ui_scaled_panel: PanelContainer = null
var _ui_scaled_labels: Array[Label] = []


func _gate(id: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS [%s]%s" % [id, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [id, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	_scratch_dir = ProjectSettings.globalize_path("user://l10n_g35_test_tmp")
	_clear_dir(_scratch_dir)
	DirAccess.make_dir_recursive_absolute(_scratch_dir)

	_l10n = L10nT.new(true)
	_run_sync_gates()
	_phase = 0


func _process(_dt: float) -> bool:
	_frame += 1
	if _phase == 0 and _frame == 1:
		_mount_uiskin_stress_tree()
		_phase = 1
	elif _phase == 1 and _frame >= 4:
		_verify_uiskin_stress_tree()
		_finish_and_quit()
		_phase = 2
	return false


func _run_sync_gates() -> void:
	# G01: schema.json loads cleanly via DataRoot
	var schema := _l10n.load_schema()
	var req_groups_schema: Array = schema.get("required_groups", [])
	_gate(
		"G01_schema_load_and_dataroot",
		String(schema.get("format", "")) == "realm-l10n-schema/1"
		and int(schema.get("schema_version", 0)) == 1
		and req_groups_schema.size() == 6
		and _l10n.resolve_l10n_dir() == DataRoot.path("l10n"),
		"format=%s groups=%d dir=%s" % [String(schema.get("format", "")), req_groups_schema.size(), _l10n.resolve_l10n_dir()]
	)

	# G02: ui_en.json loads cleanly via DataRoot with >= 200 keys
	var en_rep := _l10n.load_locale("en", true)
	var en_count := _l10n.key_count("en")
	var en_meta := _l10n.get_locale_meta("en")
	_gate(
		"G02_en_table_load_200_plus_keys",
		bool(en_rep["ok"]) and en_count >= 200 and (en_rep["errors"] as Array).is_empty() and String(en_meta.get("direction", "")) == "ltr",
		"keys=%d locale=%s" % [en_count, String(en_meta.get("locale", ""))]
	)

	# G03: All 6 required groups populated
	var gcounts := _l10n.get_group_counts("en")
	var g_ok := (
		int(gcounts.get("menu", 0)) >= 30
		and int(gcounts.get("pause", 0)) >= 15
		and int(gcounts.get("hud", 0)) >= 80
		and int(gcounts.get("screen", 0)) >= 150
		and int(gcounts.get("prefs", 0)) >= 42
		and int(gcounts.get("opening", 0)) >= 20
	)
	_gate(
		"G03_all_six_groups_populated",
		g_ok,
		"menu=%d pause=%d hud=%d screen=%d prefs=%d opening=%d" % [
			int(gcounts.get("menu", 0)), int(gcounts.get("pause", 0)), int(gcounts.get("hud", 0)),
			int(gcounts.get("screen", 0)), int(gcounts.get("prefs", 0)), int(gcounts.get("opening", 0)),
		]
	)

	# G04: All 12 player screens under screen.* covered
	var expected_screens: PackedStringArray = [
		"inventory", "journal", "atlas", "market", "crafting", "character",
		"banking", "council", "companions", "estates", "chronicle", "codex",
	]
	var missing_screens: Array[String] = []
	for scr: String in expected_screens:
		if _l10n.keys_with_prefix("screen.%s." % scr, "en").size() < 8:
			missing_screens.append(scr)
	_gate(
		"G04_all_12_rpg_screens_covered",
		missing_screens.is_empty(),
		"screens=%d/12 missing=%s" % [expected_screens.size() - missing_screens.size(), str(missing_screens)]
	)

	# G05: All 45 client_prefs.json setting labels + 7 group headings covered under prefs.*
	var prefs_v: Variant = DataRoot.load_json("config/client_prefs.json")
	var missing_prefs: Array[String] = []
	var prefs_checked := 0
	var groups_checked := 0
	if prefs_v is Dictionary:
		var pd: Dictionary = prefs_v
		for g_v: Variant in pd.get("groups", []):
			if g_v is Dictionary:
				groups_checked += 1
				var gk := "prefs.group.%s" % String((g_v as Dictionary).get("id", ""))
				if not _l10n.has_key(gk, "en"):
					missing_prefs.append(gk)
		for p_v: Variant in pd.get("prefs", []):
			if p_v is Dictionary:
				prefs_checked += 1
				var pk := "prefs.%s" % String((p_v as Dictionary).get("key", ""))
				if not _l10n.has_key(pk, "en"):
					missing_prefs.append(pk)
	_gate(
		"G05_all_44_client_prefs_covered",
		prefs_checked == 45 and groups_checked == 7 and missing_prefs.is_empty(),
		"prefs=%d/45 groups=%d/7 missing=%s" % [prefs_checked, groups_checked, str(missing_prefs)]
	)

	# G06: ui_pseudo.json loads cleanly with identical key count
	var ps_rep := _l10n.load_locale("pseudo", true)
	var ps_count := _l10n.key_count("pseudo")
	_gate(
		"G06_pseudo_table_loads_cleanly",
		bool(ps_rep["ok"]) and ps_count == en_count and (ps_rep["errors"] as Array).is_empty(),
		"pseudo_keys=%d en_keys=%d" % [ps_count, en_count]
	)

	# G07: 100% key, plural-form & {placeholder} parity between ui_en.json and ui_pseudo.json
	var parity := _l10n.audit_locale_parity("en", "pseudo")
	_gate(
		"G07_parity_en_vs_pseudo_100pct",
		bool(parity["ok"])
		and float(parity["parity_pct"]) == 100.0
		and (parity["missing_keys"] as Array).is_empty()
		and (parity["extra_keys"] as Array).is_empty()
		and (parity["placeholder_mismatches"] as Array).is_empty()
		and (parity["plural_form_mismatches"] as Array).is_empty()
		and (parity["syntax_errors"] as Array).is_empty(),
		"parity=%.1f%% missing=%d extra=%d ph_drift=%d" % [
			float(parity["parity_pct"]),
			(parity["missing_keys"] as Array).size(),
			(parity["extra_keys"] as Array).size(),
			(parity["placeholder_mismatches"] as Array).size(),
		]
	)

	# G08: Pseudo-locale expansion >= +35% and wrapped in [!! ... !!] brackets
	var exp_stats: Dictionary = parity["expansion_stats"]
	var bracket_fails := 0
	for k: String in _l10n.all_keys("pseudo"):
		var rendered := _l10n.tr_plural(k, 2, {}, "pseudo") if _l10n.is_plural_key(k, "pseudo") else _l10n.tr_key(k, {}, "pseudo")
		if not (rendered.begins_with("[!!") and rendered.ends_with("!!]")):
			bracket_fails += 1
	_gate(
		"G08_pseudo_expansion_ge_35pct",
		bool(exp_stats["all_ge_135"]) and float(exp_stats["min_ratio"]) >= 1.35 and bracket_fails == 0,
		"checked=%d min=%.2fx avg=%.2fx bracket_fails=%d" % [
			int(exp_stats["checked_strings"]),
			float(exp_stats["min_ratio"]),
			float(exp_stats["avg_ratio"]),
			bracket_fails,
		]
	)

	# G09: Deterministic match between L10nStringTable.generate_pseudo_string() and ui_pseudo.json
	var en_raw_doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_l10n.locale_file_path("en"))) as Dictionary
	var ps_raw_doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_l10n.locale_file_path("pseudo"))) as Dictionary
	var en_s: Dictionary = en_raw_doc["strings"]
	var ps_s: Dictionary = ps_raw_doc["strings"]
	var gen_mismatches := 0
	var total_forms := 0
	for k: String in _l10n.all_keys("en"):
		var ev: Variant = en_s[k]
		var pv: Variant = ps_s[k]
		if ev is String:
			total_forms += 1
			if L10nT.generate_pseudo_string(String(ev)) != String(pv):
				gen_mismatches += 1
		elif ev is Dictionary:
			for fk: Variant in (ev as Dictionary).keys():
				total_forms += 1
				var fks := String(fk)
				if L10nT.generate_pseudo_string(String((ev as Dictionary)[fks])) != String((pv as Dictionary)[fks]):
					gen_mismatches += 1
	_gate(
		"G09_pseudo_generator_matches_file_100pct",
		gen_mismatches == 0 and total_forms >= 375,
		"verified=%d forms mismatches=%d" % [total_forms, gen_mismatches]
	)

	# G10: generate_pseudo_string preserves {placeholders}, {{escapes}}, and BBCode verbatim
	var complex_src := "[b]Hail[/b] {player} in {settlement} ({{raw}}): {copper} copper, {days} days!"
	var p1 := L10nT.generate_pseudo_string(complex_src)
	var p2 := L10nT.generate_pseudo_string(complex_src)
	var p1_fmt := L10nT.format_template(p1, {"player": "Alden", "settlement": "Brackenford", "copper": 42, "days": 5})
	_gate(
		"G10_pseudo_preserves_placeholders_and_bbcode",
		p1 == p2
		and p1.begins_with("[!!") and p1.ends_with("!!]")
		and p1.contains("{player}") and p1.contains("{settlement}") and p1.contains("{copper}") and p1.contains("{days}")
		and p1.contains("{{") and p1.contains("}}")
		and p1_fmt.contains("{råw}") and p1_fmt.contains("Alden") and p1_fmt.contains("Brackenford")
		and p1.contains("[b]") and p1.contains("[/b]")
		and float(p1.length()) >= float(complex_src.length()) * 1.35,
		"len=%d->%d" % [complex_src.length(), p1.length()]
	)

	# G11: Named placeholder interpolation ({player}, {settlement}, {copper}, {days}, {count})
	var welcome_en := _l10n.tr_key("opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"}, "en")
	var welcome_ps := _l10n.tr_key("opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"}, "pseudo")
	var clock_en := _l10n.tr_key("screen.journal.clock_summary", {"settlement": "Harrow Ford", "days": 5}, "en")
	var purse_en := _l10n.tr_key("screen.inventory.coin_purse", {"copper": 42}, "en")
	var prompt_en := _l10n.tr_key("hud.prompt.interact", {"key": "E", "verb": "Speak with", "target": "Marta"}, "en")
	_gate(
		"G11_named_placeholder_interpolation",
		welcome_en == "Welcome to Brackenford, Alden. The hearth still burns warm."
		and welcome_ps.begins_with("[!!") and welcome_ps.contains("Brackenford") and welcome_ps.contains("Alden") and not welcome_ps.contains("{")
		and clock_en == "Harrow Ford · 5 days remaining"
		and purse_en == "Purse: 42 copper"
		and prompt_en == "[E] Speak with Marta",
		"en='%s'" % welcome_en
	)

	# G12: Single-pass interpolation (immune to secondary expansion) + {{ }} literal braces
	var anti_inj := L10nT.format_template("{a} -> {b}", {"a": "{b}", "b": "SHOULD_NOT_EXPAND"})
	var esc_braces := L10nT.format_template("Use {{player}} for {player}", {"player": "Mira"})
	_gate(
		"G12_single_pass_anti_injection_and_escapes",
		anti_inj == "{b} -> SHOULD_NOT_EXPAND" and esc_braces == "Use {player} for Mira",
		"anti_inj='%s' esc='%s'" % [anti_inj, esc_braces]
	)

	# G13: Pluralization — 1 day vs 5 days (and pseudo parity)
	var d0 := _l10n.tr_plural("hud.calendar.days_remaining", 0, {}, "en")
	var d1 := _l10n.tr_plural("hud.calendar.days_remaining", 1, {}, "en")
	var d5 := _l10n.tr_plural("hud.calendar.days_remaining", 5, {}, "en")
	var dn1 := _l10n.tr_plural("hud.calendar.days_remaining", -1, {}, "en")
	var d1_ps := _l10n.tr_plural("hud.calendar.days_remaining", 1, {}, "pseudo")
	var d5_ps := _l10n.tr_plural("hud.calendar.days_remaining", 5, {}, "pseudo")
	_gate(
		"G13_plural_days_one_vs_five",
		d0 == "0 days" and d1 == "1 day" and d5 == "5 days" and dn1 == "-1 day"
		and d1_ps.begins_with("[!!") and d1_ps.contains("1") and not d1_ps.contains("{")
		and d5_ps.begins_with("[!!") and d5_ps.contains("5") and d1_ps != d5_ps,
		"0='%s' 1='%s' 5='%s'" % [d0, d1, d5]
	)

	# G14: Pluralization — 0 copper vs 1 copper vs 42 copper + item_count + caller dict immutability
	var c0 := _l10n.tr_plural("screen.inventory.copper_amount", 0, {}, "en")
	var c1 := _l10n.tr_plural("screen.inventory.copper_amount", 1, {}, "en")
	var c42 := _l10n.tr_plural("screen.inventory.copper_amount", 42, {}, "en")
	var caller_p := {"settlement": "Brackenford"}
	var it0 := _l10n.tr_plural("screen.inventory.item_count", 0, caller_p, "en")
	var it1 := _l10n.tr_plural("screen.inventory.item_count", 1, caller_p, "en")
	var it42 := _l10n.tr_plural("screen.inventory.item_count", 42, caller_p, "en")
	_gate(
		"G14_plural_copper_zero_one_42",
		c0 == "0 copper" and c1 == "1 copper" and c42 == "42 copper"
		and it0 == "0 items" and it1 == "1 item" and it42 == "42 items"
		and not caller_p.has("count") and caller_p.size() == 1,
		"copper=(%s|%s|%s) items=(%s|%s|%s)" % [c0, c1, c42, it0, it1, it42]
	)

	# G15: All plural entries resolve cleanly at counts 0, 1, 5 in both en and pseudo
	var plural_count := 0
	var plural_errors := 0
	for k: String in _l10n.all_keys("en"):
		if not _l10n.is_plural_key(k, "en"):
			continue
		plural_count += 1
		for cnt: int in [0, 1, 5]:
			var s_en := _l10n.tr_plural(k, cnt, {}, "en")
			var s_ps := _l10n.tr_plural(k, cnt, {}, "pseudo")
			if s_en == "" or s_en.contains("{") or s_ps == "" or s_ps.contains("{") or not s_ps.begins_with("[!!"):
				plural_errors += 1
	_gate(
		"G15_plural_all_entries_clean",
		plural_count >= 15 and plural_errors == 0,
		"plurals=%d errors=%d" % [plural_count, plural_errors]
	)

	# G16: Graceful secondary-locale fallback to en + diagnostic recording
	_l10n.clear_diagnostics()
	_l10n.register_memory_locale("fr", {
		"menu.new_game": "Nouvelle Partie",
		"hud.calendar.days_remaining": {
			"one": "{count} jour",
			"other": "{count} jours",
		},
	}, {"display_name": "Français"})
	var fr_hit := _l10n.tr_key("menu.new_game", {}, "fr")
	var fr_plural := _l10n.tr_plural("hud.calendar.days_remaining", 5, {}, "fr")
	var fr_fallback := _l10n.tr_key("menu.settings", {}, "fr")
	var fb_hits := _l10n.get_fallback_hits()
	_gate(
		"G16_missing_key_secondary_fallback_to_en",
		fr_hit == "Nouvelle Partie"
		and fr_plural == "5 jours"
		and fr_fallback == "Settings"
		and fb_hits.size() == 1
		and String(fb_hits[0]["locale"]) == "fr"
		and String(fb_hits[0]["fallback_locale"]) == "en"
		and String(fb_hits[0]["key"]) == "menu.settings",
		"fr_hit='%s' fallback='%s' hits=%d" % [fr_hit, fr_fallback, fb_hits.size()]
	)

	# G17: Regional 3-tier fallback chain (fr_ca -> fr -> en)
	_l10n.register_memory_locale("fr_ca", {
		"pause.resume": "Reprendre",
	}, {"display_name": "Français (Canada)"})
	var r_l0 := _l10n.tr_key("pause.resume", {}, "fr-CA")
	var r_l1 := _l10n.tr_key("menu.new_game", {}, "fr-CA")
	var r_l2 := _l10n.tr_key("pause.photo_mode", {}, "fr-CA")
	_gate(
		"G17_regional_fallback_chain",
		r_l0 == "Reprendre" and r_l1 == "Nouvelle Partie" and r_l2 == "Photo Mode",
		"fr_ca='%s' fr='%s' en='%s'" % [r_l0, r_l1, r_l2]
	)

	# G18: Unknown key returns safe [MISSING:key] marker and records diagnostic
	_l10n.clear_diagnostics()
	var unk := _l10n.tr_key("no.such.translation_key", {}, "en")
	var unk_pl := _l10n.tr_plural("no.such.plural_key", 3, {}, "pseudo")
	var miss_list := _l10n.get_missing_keys()
	_gate(
		"G18_unknown_key_safe_marker",
		unk == "[MISSING:no.such.translation_key]"
		and unk_pl == "[MISSING:no.such.plural_key]"
		and miss_list.has("no.such.translation_key")
		and miss_list.has("no.such.plural_key"),
		"unk='%s' recorded=%d" % [unk, miss_list.size()]
	)

	# G19: Corrupt JSON, UTF-8 BOM, missing file, and path-traversal resilience (0 crashes)
	var bad_dir := _scratch_dir.path_join("bad_l10n")
	DirAccess.make_dir_recursive_absolute(bad_dir)
	var en_raw_txt := FileAccess.get_file_as_string(_l10n.locale_file_path("en"))
	_write_text(bad_dir.path_join("ui_en.json"), en_raw_txt)
	_write_text(bad_dir.path_join("ui_corrupt.json"), "{not valid json :::")
	var bom_bytes := PackedByteArray([0xEF, 0xBB, 0xBF])
	bom_bytes.append_array(en_raw_txt.replace("\"locale\": \"en\"", "\"locale\": \"bomtest\"").to_utf8_buffer())
	_write_bytes(bad_dir.path_join("ui_bomtest.json"), bom_bytes)

	var deg := L10nT.new(true, bad_dir)
	var lr_corrupt := deg.load_locale("corrupt")
	var lr_bom := deg.load_locale("bomtest")
	var lr_trav := deg.load_locale("../etc/passwd")
	var fb_corrupt := deg.tr_key("menu.new_game", {}, "corrupt")
	var fb_trav := deg.tr_key("menu.new_game", {}, "../evil")
	_gate(
		"G19_corrupt_bom_and_traversal_resilience",
		not bool(lr_corrupt["ok"])
		and not bool(lr_bom["ok"])
		and not bool(lr_trav["ok"])
		and fb_corrupt == "New Game"
		and fb_trav == "New Game"
		and L10nT.normalize_locale("../etc/passwd") == "",
		"corrupt_fb='%s' trav_fb='%s'" % [fb_corrupt, fb_trav]
	)

	# G20: Parity audit negative controls catch missing keys, extra keys, type & placeholder drift
	var neg := L10nT.new(false)
	neg.register_memory_locale("en", {
		"menu.hello": "Hello {player} in {settlement}",
		"menu.only_en": "Only English",
		"hud.days": {"one": "{count} day", "other": "{count} days"},
	})
	neg.register_memory_locale("xx", {
		"menu.hello": "Hallo {player} ({bogus})",
		"menu.extra_stale": "Stale",
		"hud.days": "Wrong scalar type",
	})
	var neg_rep := neg.audit_locale_parity("en", "xx")
	_gate(
		"G20_parity_audit_negative_controls",
		not bool(neg_rep["ok"])
		and (neg_rep["missing_keys"] as Array) == ["menu.only_en"]
		and (neg_rep["extra_keys"] as Array) == ["menu.extra_stale"]
		and (neg_rep["type_mismatches"] as Array) == ["hud.days"]
		and (neg_rep["placeholder_mismatches"] as Array).size() == 1,
		"missing=%s extra=%s type=%s ph=%d" % [
			str(neg_rep["missing_keys"]), str(neg_rep["extra_keys"]),
			str(neg_rep["type_mismatches"]), (neg_rep["placeholder_mismatches"] as Array).size(),
		]
	)

	# G21: 2P Co-op PlayerSlots per-slot locale isolation (Slot 0 = en, Slot 1 = pseudo, 0 bleed!)
	var slots := PlayerSlotsT.new()
	var s0 := slots.join(101, 0, 0)
	var s1 := slots.join(202, 5, 1)
	var coop := L10nT.new(true)
	var synced := coop.sync_with_player_slots(slots)
	var set0 := coop.set_slot_locale(s0, "en")
	var set1 := coop.set_slot_locale(s1, "pseudo")
	var p1_title := coop.tr_slot(s0, "screen.inventory.title")
	var p2_title := coop.tr_slot(s1, "screen.inventory.title")
	var p1_days := coop.tr_slot_plural(s0, "hud.calendar.days_remaining", 5)
	var p2_days := coop.tr_slot_plural(s1, "hud.calendar.days_remaining", 5)
	var p1_welcome := coop.tr_slot(s0, "opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"})
	var p2_welcome := coop.tr_slot(s1, "opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Bryn"})
	_gate(
		"G21_coop_2p_player_slots_isolation",
		synced == PackedInt32Array([0, 1])
		and bool(set0["ok"]) and bool(set1["ok"])
		and coop.get_slot_locale(s0) == "en" and coop.get_slot_locale(s1) == "pseudo"
		and p1_title == "Inventory & Equipment"
		and p2_title.begins_with("[!!") and p2_title.ends_with("!!]") and p2_title != p1_title
		and p1_days == "5 days"
		and p2_days.begins_with("[!!") and p2_days.contains("5")
		and p1_welcome == "Welcome to Brackenford, Alden. The hearth still burns warm."
		and p2_welcome.begins_with("[!!") and p2_welcome.contains("Bryn") and not p2_welcome.contains("Alden"),
		"slot0='%s' slot1='%s'" % [p1_title, p2_title]
	)

	# G22: Per-slot live switch & diagnostic isolation (0 cross-slot bleed)
	coop.register_memory_locale("fr", {"pause.resume": "Reprendre"})
	coop.set_slot_locale(s1, "fr")
	var s1_fr := coop.tr_slot(s1, "pause.resume")
	var s0_en_still := coop.tr_slot(s0, "pause.resume")
	var _s1_miss := coop.tr_slot(s1, "only.slot1.missing")
	var s0_misses := coop.get_missing_keys(s0)
	var s1_misses := coop.get_missing_keys(s1)
	_gate(
		"G22_coop_slot_live_switch_and_missing_isolation",
		s1_fr == "Reprendre" and s0_en_still == "Resume"
		and coop.get_slot_locale(s0) == "en" and coop.get_slot_locale(s1) == "fr"
		and s0_misses.is_empty() and s1_misses == PackedStringArray(["only.slot1.missing"]),
		"slot0_misses=%d slot1_misses=%s" % [s0_misses.size(), str(s1_misses)]
	)

	# G25: Lossless export_state_dict() / import_state_dict() round-trip via canonical JSON
	var rt_src := L10nT.new(true)
	rt_src.set_slot_locale(0, "en")
	rt_src.set_slot_locale(1, "pseudo")
	rt_src.tr_slot(1, "rt.missing.probe")
	var exported := rt_src.export_state_dict()
	var json_str := RngLib.canonical_json(exported)
	var parsed_back := RngLib.parse_json_safe(json_str)
	var rt_dst := L10nT.new(true)
	var imp_res := rt_dst.import_state_dict(parsed_back["value"])
	var digest_a := rt_src.compute_state_digest()
	var digest_b := rt_dst.compute_state_digest()
	_gate(
		"G25_lossless_export_import_roundtrip",
		bool(parsed_back["ok"]) and bool(imp_res["ok"])
		and digest_a.length() == 64 and digest_a == digest_b
		and rt_dst.get_slot_locale(0) == "en"
		and rt_dst.get_slot_locale(1) == "pseudo"
		and rt_dst.get_missing_keys(1) == PackedStringArray(["rt.missing.probe"])
		and rt_dst.tr_slot(0, "menu.new_game") == "New Game"
		and rt_dst.tr_slot(1, "menu.new_game") == rt_src.tr_slot(1, "menu.new_game"),
		"digest=%s" % digest_a.substr(0, 16)
	)

	# G26: Static hygiene scan on game/core/l10n_string_table.gd
	var core_src := FileAccess.get_file_as_string("res://core/l10n_string_table.gd")
	var forbidden := [
		["KEY_", RegEx.create_from_string(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")],
		["raw_rng", RegEx.create_from_string(r"\b(randf|randi|randfn|randf_range|randi_range|pick_random|randomize|RandomNumberGenerator)\b")],
		["binary_ser", RegEx.create_from_string(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\b")],
		["save_audit_fn", RegEx.create_from_string(r"^\s*(static\s+)?func\s+(save|load|to_dict|from_dict|save_state|load_state|save_json|load_json|snapshot|encode|decode)\s*\(")],
		["static_var", RegEx.create_from_string(r"^\s*static\s+var\b")],
		["player_singleton", RegEx.create_from_string(r"(/root/(Player|player)|get_first_node_in_group|Engine\.(register|get)_singleton|\bis_local_player\b)")],
	]
	var hygiene_hits: Array[String] = []
	for line: String in core_src.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed.begins_with("#"):
			continue
		for item: Array in forbidden:
			if (item[1] as RegEx).search(trimmed) != null:
				hygiene_hits.append("%s: %s" % [String(item[0]), trimmed])
	_gate(
		"G26_static_hygiene_zero_forbidden_patterns",
		core_src.length() > 1000 and hygiene_hits.is_empty(),
		"hits=%d" % hygiene_hits.size()
	)

	# G27: Bundled OFL font glyph coverage for EVERY Unicode character in ui_pseudo.json
	var font_paths := [
		SkinLib.FONT_BODY_REGULAR,
		SkinLib.FONT_LABEL_REGULAR,
		SkinLib.FONT_TITLE_CINZEL,
		"res://fonts/IMFellEnglishSC-Regular.ttf",
	]
	var missing_glyphs: Array[String] = []
	var seen_chars: Dictionary = {}
	for k: String in _l10n.all_keys("pseudo"):
		var raw_v: Variant = ps_s[k]
		var samples: Array[String] = []
		if raw_v is String:
			samples.append(String(raw_v))
		elif raw_v is Dictionary:
			for fk: Variant in (raw_v as Dictionary).keys():
				samples.append(String((raw_v as Dictionary)[fk]))
		for sv: String in samples:
			for ci in sv.length():
				seen_chars[sv.unicode_at(ci)] = true
	for fp: String in font_paths:
		var ff := SkinLib.load_font(fp)
		if ff == null:
			missing_glyphs.append("NULL_FONT:%s" % fp)
			continue
		for cp_v: Variant in seen_chars.keys():
			var cp := int(cp_v)
			if cp <= 32:
				continue
			if not ff.has_char(cp):
				missing_glyphs.append("%s:U+%04X" % [fp.get_file(), cp])
	_gate(
		"G27_font_glyph_coverage_all_pseudo_chars",
		missing_glyphs.is_empty() and seen_chars.size() >= 60,
		"checked_codepoints=%d fonts=%d missing=%s" % [seen_chars.size(), font_paths.size(), str(missing_glyphs)]
	)

	# Populate deterministic digest inputs
	_digest_payload = {
		"en_strings": en_s,
		"pseudo_strings": ps_s,
		"en_key_count": en_count,
		"group_counts": gcounts,
		"parity_ok": bool(parity["ok"]),
		"parity_pct": float(parity["parity_pct"]),
		"samples": {
			"welcome_en": welcome_en,
			"welcome_ps": welcome_ps,
			"days_1": d1,
			"days_5": d5,
			"days_5_ps": d5_ps,
			"copper_0": c0,
			"copper_1": c1,
			"copper_42": c42,
			"coop_s0": p1_title,
			"coop_s1": p2_title,
			"rt_state_digest": digest_a,
		},
	}


func _mount_uiskin_stress_tree() -> void:
	_orphans_before_ui = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	_ui_test_root = Control.new()
	_ui_test_root.name = "L10nUiSkinStressRoot"
	_ui_test_root.position = Vector2.ZERO
	_ui_test_root.size = Vector2(1600.0, 900.0)
	root.add_child(_ui_test_root)

	var hbox := HBoxContainer.new()
	hbox.position = Vector2(20.0, 20.0)
	hbox.size = Vector2(1560.0, 560.0)
	hbox.add_theme_constant_override("separation", 20)
	_ui_test_root.add_child(hbox)

	var built_en := _build_stress_panel("en", "neutral", 1.0)
	_ui_en_panel = built_en["panel"]
	_ui_en_buttons = built_en["buttons"]
	_ui_en_labels = built_en["labels"]
	hbox.add_child(_ui_en_panel)

	var built_ps := _build_stress_panel("pseudo", "hearthfolk", 1.0)
	_ui_ps_panel = built_ps["panel"]
	_ui_ps_buttons = built_ps["buttons"]
	_ui_ps_labels = built_ps["labels"]
	hbox.add_child(_ui_ps_panel)

	# G24: 1.5x accessibility text scale inside ScrollContainer with +35% expanded pseudo strings
	_ui_scaled_scroll = ScrollContainer.new()
	_ui_scaled_scroll.position = Vector2(20.0, 600.0)
	_ui_scaled_scroll.size = Vector2(1560.0, 280.0)
	_ui_scaled_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_ui_scaled_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_ui_test_root.add_child(_ui_scaled_scroll)

	var built_15 := _build_stress_panel("pseudo", "imperial", 1.5)
	_ui_scaled_panel = built_15["panel"]
	_ui_scaled_labels = built_15["labels"]
	_ui_scaled_panel.custom_minimum_size = Vector2(1500.0, 0.0)
	_ui_scaled_scroll.add_child(_ui_scaled_panel)


func _build_stress_panel(locale: String, skin_id: String, text_scale: float) -> Dictionary:
	var panel := PanelContainer.new()
	panel.theme = SkinLib.build_theme(skin_id, text_scale, 900)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var labels: Array[Label] = []
	var buttons: Array[Button] = []

	var hdr := Label.new()
	hdr.theme_type_variation = "SectionLabel"
	hdr.text = _l10n.tr_key("pause.eyebrow", {}, locale)
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(hdr)
	labels.append(hdr)

	var title := Label.new()
	title.theme_type_variation = "TitleLabel"
	title.text = _l10n.tr_key("screen.market.title", {}, locale)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(title)
	labels.append(title)

	for pair: Array in [
		["opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"}],
		["pause.mp_live_notice", {}],
		["screen.inventory.err_bulky", {}],
		["prefs.accessibility.caption_speaker_names", {}],
		["screen.journal.clock_summary", {"settlement": "Brackenford", "days": 5}],
	]:
		var lbl := Label.new()
		lbl.text = _l10n.tr_key(String(pair[0]), pair[1] as Dictionary, locale)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_child(lbl)
		labels.append(lbl)

	var btn_grid := GridContainer.new()
	btn_grid.columns = 2
	btn_grid.add_theme_constant_override("h_separation", 10)
	btn_grid.add_theme_constant_override("v_separation", 8)
	btn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(btn_grid)

	for bkey: String in ["pause.resume", "pause.save_game", "pause.settings", "pause.world_codex", "screen.market.btn_trade", "screen.journal.btn_why"]:
		var btn := Button.new()
		btn.text = _l10n.tr_key(bkey, {}, locale)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_grid.add_child(btn)
		buttons.append(btn)

	return {"panel": panel, "buttons": buttons, "labels": labels}


func _verify_uiskin_stress_tree() -> void:
	# G23: UiSkin layout expansion stress test (en vs +35% pseudo, zero clipping, upright text, 0 orphans)
	var clip_errors: Array[String] = []
	var expanded_btns := 0

	for i in _ui_en_buttons.size():
		var b_en := _ui_en_buttons[i]
		var b_ps := _ui_ps_buttons[i]
		var min_en := b_en.get_combined_minimum_size()
		var min_ps := b_ps.get_combined_minimum_size()
		if b_en.size.x + 0.5 < min_en.x or b_en.size.y + 0.5 < min_en.y:
			clip_errors.append("en_btn[%d] size=%s < min=%s" % [i, str(b_en.size), str(min_en)])
		if b_ps.size.x + 0.5 < min_ps.x or b_ps.size.y + 0.5 < min_ps.y:
			clip_errors.append("ps_btn[%d] size=%s < min=%s" % [i, str(b_ps.size), str(min_ps)])
		if min_ps.x > min_en.x:
			expanded_btns += 1

	for i in _ui_en_labels.size():
		var l_en := _ui_en_labels[i]
		var l_ps := _ui_ps_labels[i]
		if l_en.rotation != 0.0 or l_ps.rotation != 0.0:
			clip_errors.append("rotated_label[%d]" % i)
		if l_en.size.y + 0.5 < l_en.get_combined_minimum_size().y:
			clip_errors.append("en_lbl[%d] h=%.1f < min=%.1f" % [i, l_en.size.y, l_en.get_combined_minimum_size().y])
		if l_ps.size.y + 0.5 < l_ps.get_combined_minimum_size().y:
			clip_errors.append("ps_lbl[%d] h=%.1f < min=%.1f" % [i, l_ps.size.y, l_ps.get_combined_minimum_size().y])

	var en_p_min := _ui_en_panel.get_combined_minimum_size()
	var ps_p_min := _ui_ps_panel.get_combined_minimum_size()
	if _ui_en_panel.size.x + 0.5 < en_p_min.x or _ui_en_panel.size.y + 0.5 < en_p_min.y:
		clip_errors.append("en_panel size=%s < min=%s" % [str(_ui_en_panel.size), str(en_p_min)])
	if _ui_ps_panel.size.x + 0.5 < ps_p_min.x or _ui_ps_panel.size.y + 0.5 < ps_p_min.y:
		clip_errors.append("ps_panel size=%s < min=%s" % [str(_ui_ps_panel.size), str(ps_p_min)])

	# G24: 1.5x text scale in ScrollContainer (panel grows cleanly inside scroll container, zero label clipping)
	var scale15_errors: Array[String] = []
	var s15_min := _ui_scaled_panel.get_combined_minimum_size()
	if _ui_scaled_panel.size.x + 0.5 < s15_min.x or _ui_scaled_panel.size.y + 0.5 < s15_min.y:
		scale15_errors.append("scaled_panel size=%s < min=%s" % [str(_ui_scaled_panel.size), str(s15_min)])
	for idx in _ui_scaled_labels.size():
		var sl := _ui_scaled_labels[idx]
		if sl.size.y + 0.5 < sl.get_combined_minimum_size().y:
			scale15_errors.append("scaled_lbl[%d] h=%.1f < min=%.1f" % [idx, sl.size.y, sl.get_combined_minimum_size().y])

	# Synchronously remove & free entire UI test tree and verify 0 leaked orphan nodes!
	root.remove_child(_ui_test_root)
	_ui_test_root.free()
	_ui_test_root = null
	_ui_en_panel = null
	_ui_ps_panel = null
	_ui_en_buttons.clear()
	_ui_ps_buttons.clear()
	_ui_en_labels.clear()
	_ui_ps_labels.clear()
	_ui_scaled_scroll = null
	_ui_scaled_panel = null
	_ui_scaled_labels.clear()

	var orphans_after_ui := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := orphans_after_ui - _orphans_before_ui

	_gate(
		"G23_uiskin_layout_expansion_stress_no_clipping",
		clip_errors.is_empty() and expanded_btns == 6 and orphans_after_ui == 0 and orphan_delta == 0,
		"expanded_btns=%d/6 orphans=%d (delta=%d) errors=%s" % [expanded_btns, orphans_after_ui, orphan_delta, str(clip_errors)]
	)
	_gate(
		"G24_uiskin_15x_text_scale_pseudo_no_clip",
		scale15_errors.is_empty() and orphans_after_ui == 0 and orphan_delta == 0,
		"orphans=%d (delta=%d) errors=%s" % [orphans_after_ui, orphan_delta, str(scale15_errors)]
	)


func _finish_and_quit() -> void:
	_clear_dir(_scratch_dir)
	var digest := RngLib.hash_variant(_digest_payload)
	_gate(
		"G28_deterministic_master_digest",
		digest.length() == 64 and not DirAccess.dir_exists_absolute(_scratch_dir),
		"sha256=%s" % digest
	)

	print("L10N_SUMMARY: passed=%d failed=%d keys=%d" % [_passed, _failed, _l10n.key_count("en")])
	print("L10N_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


func _clear_dir(abs_dir: String) -> void:
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	for fn: String in DirAccess.get_files_at(abs_dir):
		DirAccess.remove_absolute(abs_dir.path_join(fn))
	for sub: String in DirAccess.get_directories_at(abs_dir):
		_clear_dir(abs_dir.path_join(sub))
		DirAccess.remove_absolute(abs_dir.path_join(sub))
	DirAccess.remove_absolute(abs_dir)


func _write_text(abs_path: String, text: String) -> void:
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	assert(f != null, "failed to write %s" % abs_path)
	f.store_string(text)
	f.close()


func _write_bytes(abs_path: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	assert(f != null, "failed to write %s" % abs_path)
	f.store_buffer(data)
	f.close()
