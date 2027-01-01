extends SceneTree
## Comprehensive headless verification suite for Step 6d Table-Ready UI String Table Scaffold (G-35).
##
## Covers:
##   1. Full `res://ui/strings/en_ui.json` audit (`audit_table("en")`: 0 errors, 0 warnings,
##      0 duplicate keys, 0 placeholder errors, 0 empty entries, all 22 categories covered)
##   2. Exhaustive key lookup across all 22 categories (Menu, New Game, Save, Pause, Settings,
##      HUD, Calendar, Onboarding, Notice, all 10 Player Screens, Dialogue, Empty, Error)
##   3. Strict single-pass `{placeholder}` interpolation, `{{`/`}}` escapes, anti-expansion safety,
##      and `lint_params()` missing/extra parameter diagnostics
##   4. Pluralization (`tr_plural`: `one`/`other`/`zero`, negative counts, caller dict immutability,
##      exhaustive verification of every plural key in `en_ui.json`)
##   5. Deterministic locale fallback chain (`fr_ca` -> `fr` -> `en` -> `fallback` ->
##      `[missing:<key>]` in dev_mode -> bare `<key>` in release mode)
##   6. M14 QA pseudo-localization (`pseudo_localize` `[!!...!!]` deterministic accented expansion,
##      `{placeholder}` & BBCode preservation, non-destructive toggle)
##   7. Corrupt/missing locale graceful fallback & path-traversal rejection (zero stderr/crashes)
##   8. `audit_table()` negative controls (raw-JSON duplicate keys, unbalanced/invalid placeholders,
##      empty entries, UTF-8 BOM, schema errors, non-`en` parity, `used_keys` unused detection)
##   9. Multi-instance isolation (multiplayer-ready, zero cross-instance bleed)
##  10. Static hygiene scan (0 player singletons, 0 static mutable vars, 0 raw RNG, 0 var_to_bytes/store_var)
##  11. Bit-identical deterministic SHA-256 master digest across runs + clean temp-dir teardown.

const StringsT := preload("res://ui/strings/ui_strings.gd")
const RngLib := preload("res://core/rng.gd")

var _passed := 0
var _failed := 0
var _determinism_samples: Dictionary = {}


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [label, (": " + detail) if detail != "" else ""])


func _initialize() -> void:
	var scratch_dir := ProjectSettings.globalize_path("user://step6d_ui_strings_tmp")
	_clear_dir(scratch_dir)
	DirAccess.make_dir_recursive_absolute(scratch_dir)

	var ui := StringsT.new(true, "en", StringsT.DEFAULT_BASE_DIR, true)

	_test_en_catalog_audit(ui)
	_test_all_categories_and_exhaustive_lookup(ui)
	_test_placeholder_interpolation_and_lint(ui)
	_test_pluralization(ui, scratch_dir)
	_test_locale_fallback_chain(scratch_dir)
	_test_pseudo_localization(ui)
	_test_corrupt_and_missing_locales(scratch_dir)
	_test_audit_negative_controls(scratch_dir)
	_test_multi_instance_isolation(scratch_dir)
	_test_static_hygiene()
	_test_other_games_names()

	_clear_dir(scratch_dir)
	_check(not DirAccess.dir_exists_absolute(scratch_dir), "teardown.scratch_dir_removed")

	var master_digest := RngLib.hash_variant(_determinism_samples)
	print("UI_STRINGS_CATALOG: locale=en keys=%d categories=%d digest=%s" % [
		ui.key_count(),
		StringsT.REQUIRED_CATEGORIES.size(),
		String(_determinism_samples.get("en_audit_digest", "")),
	])
	print("UI_STRINGS_TESTS: passed=%d failed=%d master_digest=%s" % [_passed, _failed, master_digest])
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


func _write_text_file(abs_path: String, text: String) -> void:
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	assert(f != null, "failed to open temp file %s" % abs_path)
	f.store_string(text)
	f.close()


func _write_bytes_file(abs_path: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	assert(f != null, "failed to open temp file %s" % abs_path)
	f.store_buffer(data)
	f.close()


# ---- 1. Full English Catalog Audit ----
func _test_en_catalog_audit(ui: StringsT) -> void:
	var report := ui.get_last_load_report()
	_check(bool(report["ok"]), "en.load.ok")
	_check(bool(report["exact_match"]), "en.load.exact_match")
	_check(String(report["active_locale"]) == "en", "en.load.active_locale")
	_check(not bool(report["fell_back_to_en"]), "en.load.no_fallback")
	_check((report["errors"] as Array).is_empty(), "en.load.zero_errors", str(report["errors"]))
	_check((report["warnings"] as Array).is_empty(), "en.load.zero_warnings", str(report["warnings"]))

	var meta := ui.get_locale_meta()
	_check(String(meta.get("format", "")) == StringsT.FORMAT_ID, "en.meta.format")
	_check(int(meta.get("schema_version", 0)) == StringsT.SCHEMA_VERSION, "en.meta.schema_version")
	_check(String(meta.get("locale", "")) == "en", "en.meta.locale")
	_check(String(meta.get("direction", "")) == "ltr", "en.meta.direction")

	var avail := ui.list_available_locales()
	_check(avail.has("en"), "en.list_available_locales")

	var audit := ui.audit_table("en")
	_check(bool(audit["ok"]), "en.audit.ok", str(audit["errors"]))
	_check(int(audit["error_count"]) == 0, "en.audit.zero_errors", str(audit["errors"]))
	_check(int(audit["warning_count"]) == 0, "en.audit.zero_warnings", str(audit["warnings"]))
	_check((audit["schema_errors"] as Array).is_empty(), "en.audit.zero_schema_errors")
	_check((audit["duplicate_keys"] as Array).is_empty(), "en.audit.zero_duplicate_keys")
	_check((audit["placeholder_errors"] as Array).is_empty(), "en.audit.zero_placeholder_errors")
	_check((audit["empty_entries"] as Array).is_empty(), "en.audit.zero_empty_entries")
	_check((audit["missing_categories"] as Array).is_empty(), "en.audit.all_22_categories_present", str(audit["missing_categories"]))
	_check(int(audit["key_count"]) >= 350, "en.audit.key_count_substantial", "got %d" % int(audit["key_count"]))
	_check(int(audit["plural_count"]) >= 18, "en.audit.plural_count_substantial", "got %d" % int(audit["plural_count"]))
	_check(String(audit["digest"]).length() == 64, "en.audit.sha256_digest")

	# Verify no legacy printf-style `%s` or `%d` tokens leaked into the table
	var printf_re := RegEx.new()
	printf_re.compile(r"%[sdifux]")
	var printf_hits := 0
	for k: String in ui.all_keys():
		var sample := ui.tr_plural(k, 2) if ui.is_plural_key(k) else ui.tr_key(k)
		if printf_re.search(sample) != null:
			printf_hits += 1
			printerr("PRINTF TOKEN IN %s: %s" % [k, sample])
	_check(printf_hits == 0, "en.audit.zero_printf_tokens", "hits=%d" % printf_hits)

	# Clear access tracking before category & runtime checks
	ui.clear_diagnostics()
	_determinism_samples["en_audit_digest"] = String(audit["digest"])
	_determinism_samples["en_key_count"] = int(audit["key_count"])
	_determinism_samples["en_plural_count"] = int(audit["plural_count"])


# ---- 2. Every Category Lookup & Exhaustive Resolution ----
func _test_all_categories_and_exhaustive_lookup(ui: StringsT) -> void:
	# Canonical representative lookup for each of the 22 required categories
	var sample_checks := {
		"menu.": ["menu.continue", "Continue"],
		"new_game.": ["new_game.world_seed", "World seed"],
		"save.": ["save.autosave_tag", "AUTOSAVE"],
		"pause.": ["pause.resume", "Resume"],
		"settings.": ["settings.title", "Settings"],
		"hud.": ["hud.health", "HEALTH"],
		"calendar.": ["calendar.phase_dawn", "Dawn"],
		"onboarding.": ["onboarding.beat_arrival_title", "A Warm Door Before the Holiday"],
		"notice.": ["notice.digest_eyebrow", "News since you left"],
		"screen.journal.": ["screen.journal.title", "Things Owed"],
		"screen.inventory.": ["screen.inventory.title", "Satchel and Belt"],
		"screen.map.": ["screen.map.title_world", "Cartographer's Chart"],
		"screen.market.": ["screen.market.title", "Market & Price Board"],
		"screen.crafting.": ["screen.crafting.title", "Forge and Anvil"],
		"screen.chronicle.": ["screen.chronicle.ch_annals", "I. Annals of the Realm"],
		"screen.character.": ["screen.character.title", "Arms & Standing"],
		"screen.companions.": ["screen.companions.title", "Companions & Holdings"],
		"screen.council.": ["screen.council.title", "Treasury & Council"],
		"screen.crime.": ["screen.crime.title", "Warrants & Shadow Ledger"],
		"dialogue.": ["dialogue.a_dark_place", "A dark place"],
		"empty.": ["empty.inventory_pack", "Your satchel holds nothing but lint and road dust."],
		"error.": ["error.action.already_done", "That's already in hand."],
	}

	_check(sample_checks.size() == StringsT.REQUIRED_CATEGORIES.size(), "categories.sample_map_complete")

	for cat: String in StringsT.REQUIRED_CATEGORIES:
		var keys_in_cat := ui.keys_with_prefix(cat)
		# 4, not 5: the twenty dead keys of each old page went (L-292), and `save.` keeps the four tags the shelf shows.
		_check(keys_in_cat.size() >= 4, "categories.count.%s" % cat, "count=%d" % keys_in_cat.size())
		var spec: Array = sample_checks[cat]
		var got := ui.tr_key(String(spec[0]))
		_check(got == String(spec[1]), "categories.lookup.%s" % cat, "got='%s' expected='%s'" % [got, String(spec[1])])

	# Exhaustively verify every single key in en_ui.json resolves non-empty without `[missing:` sentinel
	var bad_resolutions := 0
	for k: String in ui.all_keys():
		var out := ui.tr_plural(k, 1) if ui.is_plural_key(k) else ui.tr_key(k)
		if out.strip_edges() == "" or out.begins_with("[missing:"):
			bad_resolutions += 1
			printerr("BAD RESOLUTION FOR %s: %s" % [k, out])
	_check(bad_resolutions == 0, "categories.all_keys_resolve_cleanly", "bad=%d" % bad_resolutions)
	_check(ui.get_unaccessed_keys().is_empty(), "diagnostics.all_keys_accessed_after_sweep")
	_check(ui.get_accessed_keys().size() == ui.key_count(), "diagnostics.accessed_count_matches")


# ---- 3. Placeholder Interpolation & Missing-Param Lint ----
func _test_placeholder_interpolation_and_lint(ui: StringsT) -> void:
	ui.clear_diagnostics()

	var load_txt := ui.tr_key("screen.inventory.load_label", {"load_kg": "12.5", "cap_kg": "40.0"})
	_check(load_txt == "Load 12.5 / 40.0 kg", "interp.inventory_load", load_txt)

	var date_txt := ui.tr_key("new_game.day_of_year", {"day": 14, "mname": "Firstthaw", "yr": 214})
	_check(date_txt == "Day 14 of Firstthaw, Year 214", "interp.calendar_date_full", date_txt)

	var fare_txt := ui.tr_key("menu.it_answers_to_under", {"realm_name": "the Vale", "ruler": "Queen Ada"})
	_check(fare_txt == "It answers to the Vale, under Queen Ada.", "interp.two_names", fare_txt)

	var prompt_txt := ui.tr_key("new_game.of_shown", {"matched_count": 3, "reg": 40})
	_check(prompt_txt == "3 of 40 shown", "interp.hud_prompt", prompt_txt)

	# Strict single-pass substitution: value containing another placeholder token MUST NOT re-expand!
	var no_inject := StringsT.format_template("{a} / {b}", {"a": "{b}", "b": "INJECTED"})
	_check(no_inject == "{b} / INJECTED", "interp.single_pass_no_secondary_expansion", no_inject)

	# Escaped literal braces `{{` and `}}`
	var esc_txt := StringsT.format_template("Use {{name}} -> {name}", {"name": "Alden"})
	_check(esc_txt == "Use {name} -> Alden", "interp.escaped_braces", esc_txt)
	var esc_insp := StringsT.inspect_placeholders("Literal {{brace}} and {ok_id}")
	_check(bool(esc_insp["ok"]) and (esc_insp["placeholders"] as PackedStringArray) == PackedStringArray(["ok_id"]), "interp.inspect_escaped_braces")

	# Missing-param lint helper: full params OK, missing params flagged, extra params reported
	var lint_ok := ui.lint_params("new_game.day_of_year", {"day": 1, "mname": "Blossom", "yr": 200})
	_check(bool(lint_ok["ok"]) and (lint_ok["missing"] as PackedStringArray).is_empty() and (lint_ok["extra"] as PackedStringArray).is_empty(), "lint.params_exact_ok")

	var lint_miss := ui.lint_params("new_game.day_of_year", {"day": 1, "unused_extra": 99})
	_check(not bool(lint_miss["ok"]), "lint.params_missing_flagged")
	_check((lint_miss["missing"] as PackedStringArray) == PackedStringArray(["mname", "yr"]), "lint.params_missing_list", str(lint_miss["missing"]))
	_check((lint_miss["extra"] as PackedStringArray) == PackedStringArray(["unused_extra"]), "lint.params_extra_list", str(lint_miss["extra"]))

	var lint_unk := ui.lint_params("no.such.key", {"x": 1})
	_check(not bool(lint_unk["ok"]) and not bool(lint_unk["key_found"]), "lint.params_unknown_key")

	# Runtime missing-param behavior: keeps `{cap_kg}` visible and records lint diagnostic in dev_mode
	ui.clear_diagnostics()
	var partial := ui.tr_key("screen.inventory.load_label", {"load_kg": "7.0"})
	_check(partial == "Load 7.0 / {cap_kg} kg", "interp.missing_param_visible", partial)
	var issues := ui.get_lint_issues()
	_check(issues.size() == 1 and String(issues[0]["key"]) == "screen.inventory.load_label", "interp.missing_param_logged", str(issues))

	_determinism_samples["interp_load"] = load_txt
	_determinism_samples["interp_date"] = date_txt
	_determinism_samples["interp_fare"] = fare_txt


# ---- 4. Pluralization ----
func _test_pluralization(ui: StringsT, scratch_dir: String) -> void:
	# Verify `one` vs `other` across 0, 1, 2, 17, -1, -5
	_check(ui.tr_plural("calendar.days_remaining", 1) == "1 day left", "plural.days_1")
	_check(ui.tr_plural("calendar.days_remaining", 0) == "0 days left", "plural.days_0")
	_check(ui.tr_plural("calendar.days_remaining", 2) == "2 days left", "plural.days_2")
	_check(ui.tr_plural("calendar.days_remaining", 17) == "17 days left", "plural.days_17")
	_check(ui.tr_plural("calendar.days_remaining", -1) == "-1 day left", "plural.days_neg1")
	_check(ui.tr_plural("calendar.days_remaining", -5) == "-5 days left", "plural.days_neg5")

	_check(ui.tr_plural("screen.inventory.item_count", 1) == "1 item", "plural.item_1")
	_check(ui.tr_plural("screen.inventory.item_count", 4) == "4 items", "plural.item_4")
	_check(ui.tr_plural("card.livelihood.businesses", 1) == "1 business", "plural.business_1")
	_check(ui.tr_plural("card.livelihood.businesses", 12) == "12 businesses", "plural.business_12")
	_check(ui.tr_plural("card.illness.remedies", 1) == "1 known remedy", "plural.remedy_1")
	_check(ui.tr_plural("card.illness.remedies", 3) == "3 known remedies", "plural.remedy_3")

	# Verify caller's params dictionary is NEVER mutated by tr_plural()
	var caller_params := {"extra": "kept"}
	var p_out := ui.tr_plural("screen.crafting.folds_count", 3, caller_params)
	_check(p_out == "3 folds", "plural.folds_3", p_out)
	_check(not caller_params.has("count") and caller_params.size() == 1, "plural.caller_params_unmutated")

	# Calling tr_key() on a plural entry resolves gracefully without leaking raw Dictionary text
	var via_tr_1 := ui.tr_key("calendar.days_remaining", {"count": 1})
	var via_tr_5 := ui.tr_key("calendar.days_remaining", {"count": 5})
	_check(via_tr_1 == "1 day left" and via_tr_5 == "5 days left", "plural.tr_key_graceful_delegate")

	# Exhaustively verify every plural key in en_ui.json has distinct one/other forms and interpolates cleanly
	var placeholder := RegEx.create_from_string("\\{(\\w+)\\}")
	var plural_checked := 0
	var plural_bad := 0
	for k: String in ui.all_keys():
		if not ui.is_plural_key(k):
			continue
		plural_checked += 1
		var names := {}                     # what else the line names ({realm}, {name}) is the caller's to give
		for m: RegExMatch in placeholder.search_all(ui.tr_plural(k, 1) + ui.tr_plural(k, 2)):
			if m.get_string(1) != "count":
				names[m.get_string(1)] = "X"
		var s1 := ui.tr_plural(k, 1, names)
		var s2 := ui.tr_plural(k, 2, names)
		# A line may say the same of one and of many when it asks for nothing at all.
		var alike: bool = ui.lint_params(k, {"count": 1}, "one")["expected"] == PackedStringArray()
		if (s1 == s2 and not alike) or s1.find("{") >= 0 or s2.find("{") >= 0:
			plural_bad += 1
			printerr("PLURAL CHECK FAIL %s: one='%s' other='%s'" % [k, s1, s2])
	_check(plural_checked >= 18 and plural_bad == 0, "plural.all_en_plurals_distinct_and_clean", "checked=%d bad=%d" % [plural_checked, plural_bad])

	# Optional `zero` plural form in a custom locale
	var zero_dir := scratch_dir.path_join("zero_plural")
	DirAccess.make_dir_recursive_absolute(zero_dir)
	_write_text_file(zero_dir.path_join("en_ui.json"), JSON.stringify({
		"format": StringsT.FORMAT_ID,
		"schema_version": StringsT.SCHEMA_VERSION,
		"locale": "en",
		"display_name": "English",
		"direction": "ltr",
		"strings": {
			"screen.crime.bounty_count": {
				"zero": "No active warrants",
				"one": "{count} active warrant",
				"other": "{count} active warrants",
			},
		},
	}, "  "))
	var z_ui := StringsT.new(true, "en", zero_dir, true)
	_check(z_ui.tr_plural("screen.crime.bounty_count", 0) == "No active warrants", "plural.optional_zero_form")
	_check(z_ui.tr_plural("screen.crime.bounty_count", 1) == "1 active warrant", "plural.optional_zero_one")
	_check(z_ui.tr_plural("screen.crime.bounty_count", 4) == "4 active warrants", "plural.optional_zero_other")

	_determinism_samples["plural_days_1"] = ui.tr_plural("calendar.days_remaining", 1)
	_determinism_samples["plural_days_5"] = ui.tr_plural("calendar.days_remaining", 5)


# ---- 5. Locale Fallback Chain ----
func _test_locale_fallback_chain(scratch_dir: String) -> void:
	var loc_dir := scratch_dir.path_join("locales")
	DirAccess.make_dir_recursive_absolute(loc_dir)

	# Copy canonical en_ui.json into scratch loc_dir so fallback chain is 100% isolated
	var en_src := FileAccess.get_file_as_string(StringsT.locale_file_path("en", StringsT.DEFAULT_BASE_DIR))
	_write_text_file(loc_dir.path_join("en_ui.json"), en_src)

	# Partial French table overriding a subset of scalar + plural keys
	_write_text_file(loc_dir.path_join("fr_ui.json"), JSON.stringify({
		"format": StringsT.FORMAT_ID,
		"schema_version": StringsT.SCHEMA_VERSION,
		"locale": "fr",
		"display_name": "Français",
		"direction": "ltr",
		"strings": {
			"menu.continue": "Continuer",
			"menu.settings": "Paramètres",
			"screen.inventory.load_label": "Charge {load_kg} / {cap_kg} kg",
			"calendar.days_remaining": {
				"one": "{count} jour restant",
				"other": "{count} jours restants",
			},
		},
	}, "  "))

	# Regional Quebec French table overriding only one key -> falls back fr_ca -> fr -> en!
	_write_text_file(loc_dir.path_join("fr_ca_ui.json"), JSON.stringify({
		"format": StringsT.FORMAT_ID,
		"schema_version": StringsT.SCHEMA_VERSION,
		"locale": "fr_ca",
		"display_name": "Français (Canada)",
		"direction": "ltr",
		"strings": {
			"menu.continue": "Poursuivre",
		},
	}, "  "))

	# Test fr -> en fallback
	var fr := StringsT.new(true, "fr", loc_dir, true)
	var fr_rep := fr.get_last_load_report()
	_check(bool(fr_rep["ok"]) and bool(fr_rep["exact_match"]) and fr.active_locale == "fr", "fallback.fr_loaded")
	_check(fr.tr_key("menu.continue") == "Continuer", "fallback.fr_override_scalar")
	_check(fr.tr_key("screen.inventory.load_label", {"load_kg": "8.0", "cap_kg": "40.0"}) == "Charge 8.0 / 40.0 kg", "fallback.fr_override_interp")
	_check(fr.tr_plural("calendar.days_remaining", 1) == "1 jour restant", "fallback.fr_override_plural_1")
	_check(fr.tr_plural("calendar.days_remaining", 3) == "3 jours restants", "fallback.fr_override_plural_3")
	_check(fr.tr_key("menu.new_journey") == "New Journey", "fallback.fr_falls_back_to_en")

	# Test regional 3-tier chain fr-CA -> fr -> en!
	var frca := StringsT.new(true, "fr-CA", loc_dir, true)
	var frca_rep := frca.get_last_load_report()
	_check(bool(frca_rep["ok"]) and bool(frca_rep["exact_match"]) and frca.active_locale == "fr_ca", "fallback.fr_ca_loaded")
	_check((frca_rep["layer_locales"] as PackedStringArray) == PackedStringArray(["fr_ca", "fr", "en"]), "fallback.fr_ca_3_layers", str(frca_rep["layer_locales"]))
	_check(frca.tr_key("menu.continue") == "Poursuivre", "fallback.fr_ca_layer0")
	_check(frca.tr_key("menu.settings") == "Paramètres", "fallback.fr_ca_layer1_fr")
	_check(frca.tr_key("menu.new_journey") == "New Journey", "fallback.fr_ca_layer2_en")

	# Missing key sentinel in dev_mode, explicit fallback override, and release-mode key echo
	_check(fr.tr_key("missing.unknown.key") == "[missing:missing.unknown.key]", "fallback.dev_missing_sentinel")
	_check(fr.tr_key("missing.unknown.key", {"n": 7}, "Default #{n}") == "Default #7", "fallback.explicit_fallback_formatted")
	_check(fr.get_missing_keys().has("missing.unknown.key"), "fallback.missing_key_recorded")

	fr.set_dev_mode(false)
	_check(fr.tr_key("missing.release.key") == "missing.release.key", "fallback.release_mode_bare_key")
	_check(fr.tr_key("missing.release.key", {}, "Safe Label") == "Safe Label", "fallback.release_mode_explicit_fallback")

	_determinism_samples["fr_ca_chain"] = [
		frca.tr_key("menu.continue"),
		frca.tr_key("menu.settings"),
		frca.tr_key("menu.new_journey"),
	]


# ---- 6. Pseudo-Localization QA Mode ----
func _test_pseudo_localization(ui: StringsT) -> void:
	_check(StringsT.pseudo_localize("") == "", "pseudo.empty_stays_empty")

	var plain := "Settings"
	var p1 := StringsT.pseudo_localize(plain)
	var p2 := StringsT.pseudo_localize(plain)
	_check(p1 == p2, "pseudo.deterministic", "%s vs %s" % [p1, p2])
	_check(p1.begins_with("[!!") and p1.ends_with("!!]"), "pseudo.brackets", p1)
	_check(p1 != plain and p1.find("Settings") == -1, "pseudo.accented_mutated", p1)
	_check(float(p1.length()) >= float(plain.length()) * 1.30, "pseudo.expands_length_30pct", "%d vs %d" % [p1.length(), plain.length()])

	# Preserves {placeholders}, escaped braces, and BBCode tags verbatim!
	var tpl := "[b]Load[/b] {load_kg} / {cap_kg} kg"
	var ptpl := StringsT.pseudo_localize(tpl)
	_check(ptpl.find("[b]") >= 0 and ptpl.find("[/b]") >= 0, "pseudo.preserves_bbcode", ptpl)
	_check(ptpl.find("{load_kg}") >= 0 and ptpl.find("{cap_kg}") >= 0, "pseudo.preserves_placeholders", ptpl)
	_check(ptpl.begins_with("[!!") and ptpl.ends_with("!!]"), "pseudo.template_brackets", ptpl)

	# Toggle pseudo_localize_enabled on instance without altering underlying real English table!
	var real_before := ui.tr_key("screen.inventory.load_label", {"load_kg": "12.5", "cap_kg": "40.0"})
	ui.set_pseudo_localize(true)
	var pseudo_rendered := ui.tr_key("screen.inventory.load_label", {"load_kg": "12.5", "cap_kg": "40.0"})
	var pseudo_plural := ui.tr_plural("calendar.days_remaining", 3)
	var missing_in_pseudo := ui.tr_key("not.a.real.key")
	ui.set_pseudo_localize(false)
	var real_after := ui.tr_key("screen.inventory.load_label", {"load_kg": "12.5", "cap_kg": "40.0"})

	_check(pseudo_rendered.begins_with("[!!") and pseudo_rendered.ends_with("!!]"), "pseudo.mode_tr_key_framed", pseudo_rendered)
	_check(pseudo_rendered.find("12.5") >= 0 and pseudo_rendered.find("40.0") >= 0, "pseudo.mode_values_substituted", pseudo_rendered)
	_check(pseudo_plural.begins_with("[!!") and pseudo_plural.find("3") >= 0, "pseudo.mode_tr_plural_framed", pseudo_plural)
	_check(missing_in_pseudo == "[missing:not.a.real.key]", "pseudo.mode_keeps_missing_sentinel_clean", missing_in_pseudo)
	_check(real_before == real_after and real_after == "Load 12.5 / 40.0 kg", "pseudo.does_not_alter_real_english")

	_determinism_samples["pseudo_settings"] = p1
	_determinism_samples["pseudo_load"] = pseudo_rendered
	_determinism_samples["pseudo_plural"] = pseudo_plural


# ---- 7. Corrupt / Missing Locale Graceful Fallback ----
func _test_corrupt_and_missing_locales(scratch_dir: String) -> void:
	var deg_dir := scratch_dir.path_join("degraded")
	DirAccess.make_dir_recursive_absolute(deg_dir)
	var en_src := FileAccess.get_file_as_string(StringsT.locale_file_path("en", StringsT.DEFAULT_BASE_DIR))
	_write_text_file(deg_dir.path_join("en_ui.json"), en_src)

	# Write corrupt JSON for locale `xx` and wrong schema for locale `yy`
	_write_text_file(deg_dir.path_join("xx_ui.json"), "{not valid json at all :::")
	_write_text_file(deg_dir.path_join("yy_ui.json"), JSON.stringify({"format": "wrong", "schema_version": 99, "strings": {}}))

	# 7a. Missing locale `zz` -> graceful fallback to `en`
	var u_miss := StringsT.new(true, "zz", deg_dir, true)
	var r_miss := u_miss.get_last_load_report()
	_check(bool(r_miss["ok"]) and not bool(r_miss["exact_match"]) and bool(r_miss["fell_back_to_en"]), "degraded.missing_locale_fallback_en")
	_check(u_miss.active_locale == "en" and u_miss.tr_key("menu.continue") == "Continue", "degraded.missing_locale_serves_en")

	# 7b. Corrupt JSON locale `xx` -> graceful fallback to `en` (zero crashes, zero stderr)
	var u_corrupt := StringsT.new(true, "xx", deg_dir, true)
	var r_corrupt := u_corrupt.get_last_load_report()
	_check(bool(r_corrupt["ok"]) and not bool(r_corrupt["exact_match"]) and bool(r_corrupt["fell_back_to_en"]), "degraded.corrupt_locale_fallback_en")
	_check(u_corrupt.tr_key("screen.journal.title") == "Things Owed", "degraded.corrupt_locale_serves_en")

	# 7c. Wrong schema locale `yy` -> graceful fallback to `en`
	var u_badschema := StringsT.new(true, "yy", deg_dir, true)
	var r_badschema := u_badschema.get_last_load_report()
	_check(bool(r_badschema["ok"]) and bool(r_badschema["fell_back_to_en"]), "degraded.bad_schema_fallback_en")

	# 7d. Path traversal attempt -> safely sanitized to `en`
	_check(StringsT.normalize_locale("../etc/passwd") == "", "degraded.path_traversal_rejected")
	_check(StringsT.normalize_locale("en\\..\\secret") == "", "degraded.backslash_traversal_rejected")
	var u_trav := StringsT.new(true, "../evil", deg_dir, true)
	_check(u_trav.active_locale == "en" and not (u_trav.get_last_load_report()["warnings"] as Array).is_empty(), "degraded.path_traversal_falls_back_en")

	# 7e. Completely empty / corrupt directory (no valid en_ui.json) -> ok=false, zero crash, safe sentinel
	var empty_dir := scratch_dir.path_join("empty_locales")
	DirAccess.make_dir_recursive_absolute(empty_dir)
	var u_empty := StringsT.new(true, "en", empty_dir, true)
	var r_empty := u_empty.get_last_load_report()
	_check(not bool(r_empty["ok"]) and u_empty.key_count() == 0, "degraded.empty_dir_graceful_fail")
	_check(u_empty.tr_key("menu.continue") == "[missing:menu.continue]", "degraded.empty_dir_returns_sentinel")
	_check(u_empty.tr_key("menu.continue", {}, "Fallback Play") == "Fallback Play", "degraded.empty_dir_returns_fallback")


# ---- 8. Audit Table Negative Controls ----
func _test_audit_negative_controls(scratch_dir: String) -> void:
	var aud_dir := scratch_dir.path_join("audit_cases")
	DirAccess.make_dir_recursive_absolute(aud_dir)
	var auditor := StringsT.new(false, "en", aud_dir, true)

	# 8a. Duplicate JSON keys (inside strings & inside plural dict)
	var dup_json := """{
  "format": "realm-ui-strings/1",
  "schema_version": 1,
  "locale": "en",
  "display_name": "English",
  "direction": "ltr",
  "strings": {
    "menu.continue": "Continue",
    "menu.continue": "Continue Duplicate",
    "calendar.days_remaining": {
      "one": "{count} day",
      "one": "{count} day dup",
      "other": "{count} days"
    }
  }
}"""
	_write_text_file(aud_dir.path_join("en_ui.json"), dup_json)
	var a_dup := auditor.audit_table("en", aud_dir)
	_check(not bool(a_dup["ok"]), "audit.neg.duplicate_keys_fails")
	_check((a_dup["duplicate_keys"] as Array).size() == 2, "audit.neg.duplicate_keys_count_2", str(a_dup["duplicate_keys"]))
	_check((a_dup["duplicate_keys"] as Array).has("strings.menu.continue"), "audit.neg.duplicate_scalar_path")
	_check((a_dup["duplicate_keys"] as Array).has("strings.calendar.days_remaining.one"), "audit.neg.duplicate_plural_path")

	# 8b. Unbalanced/invalid placeholders + empty entries
	var bad_ph_json := JSON.stringify({
		"format": StringsT.FORMAT_ID,
		"schema_version": StringsT.SCHEMA_VERSION,
		"locale": "en",
		"display_name": "English",
		"direction": "ltr",
		"strings": {
			"menu.empty_one": "   ",
			"menu.unclosed": "Hello {name",
			"menu.unmatched": "Hello name}",
			"menu.empty_ph": "Value {}",
			"menu.bad_ident": "Bad {123abc}",
			"menu.nested": "Nested {a {b}}",
			"calendar.bad_plural": {
				"one": "",
				"other": "{count} days",
			},
		},
	}, "  ")
	_write_text_file(aud_dir.path_join("en_ui.json"), bad_ph_json)
	var a_ph := auditor.audit_table("en", aud_dir)
	_check(not bool(a_ph["ok"]), "audit.neg.placeholders_and_empty_fails")
	_check((a_ph["empty_entries"] as Array).size() == 2, "audit.neg.empty_entries_caught", str(a_ph["empty_entries"]))
	_check((a_ph["placeholder_errors"] as Array).size() >= 5, "audit.neg.placeholder_errors_caught", str(a_ph["placeholder_errors"]))

	# 8c. UTF-8 BOM rejection
	var clean_en_json := JSON.stringify({
		"format": StringsT.FORMAT_ID,
		"schema_version": StringsT.SCHEMA_VERSION,
		"locale": "en",
		"display_name": "English",
		"direction": "ltr",
		"strings": {
			"menu.continue": "Continue",
			"menu.greeting": "Hail, {name}",
			"menu.unused_entry": "Never Referenced",
		},
	}, "  ")
	var bom_bytes := PackedByteArray([0xEF, 0xBB, 0xBF])
	bom_bytes.append_array(clean_en_json.to_utf8_buffer())
	_write_bytes_file(aud_dir.path_join("en_ui.json"), bom_bytes)
	var a_bom := auditor.audit_table("en", aud_dir)
	_check(not bool(a_bom["ok"]) and not (a_bom["schema_errors"] as Array).is_empty(), "audit.neg.utf8_bom_rejected")

	# 8d. Clean en_ui.json + used_keys audit (catches unused entries and missing referenced keys)
	_write_text_file(aud_dir.path_join("en_ui.json"), clean_en_json)
	var a_used := auditor.audit_table("en", aud_dir, PackedStringArray(["menu.continue", "menu.greeting", "menu.not_defined"]))
	_check(bool(a_used["ok"]), "audit.used_keys.schema_valid")
	_check((a_used["unused_keys"] as Array) == ["menu.unused_entry"], "audit.used_keys.detects_unused", str(a_used["unused_keys"]))
	_check((a_used["missing_referenced_keys"] as Array) == ["menu.not_defined"], "audit.used_keys.detects_missing_ref", str(a_used["missing_referenced_keys"]))

	# 8e. Non-en parity audit: unknown placeholder -> error; stale extra key & missing key -> warnings
	_write_text_file(aud_dir.path_join("de_ui.json"), JSON.stringify({
		"format": StringsT.FORMAT_ID,
		"schema_version": StringsT.SCHEMA_VERSION,
		"locale": "de",
		"display_name": "Deutsch",
		"direction": "ltr",
		"strings": {
			"menu.greeting": "Sei gegrüßt, {name} ({bogus_param})",
			"menu.stale_old_key": "Veraltet",
		},
	}, "  "))
	var a_de := auditor.audit_table("de", aud_dir)
	_check(not bool(a_de["ok"]), "audit.parity.unknown_placeholder_fails")
	_check(not (a_de["placeholder_errors"] as Array).is_empty(), "audit.parity.unknown_placeholder_reported")
	_check((a_de["extra_vs_en"] as Array) == ["menu.stale_old_key"], "audit.parity.extra_vs_en_reported", str(a_de["extra_vs_en"]))
	_check((a_de["missing_from_en"] as Array).has("menu.continue"), "audit.parity.missing_from_en_reported", str(a_de["missing_from_en"]))


# ---- 9. Multi-Instance Isolation (Multiplayer-Ready) ----
func _test_multi_instance_isolation(scratch_dir: String) -> void:
	var loc_dir := scratch_dir.path_join("locales")
	var slot0_ui := StringsT.new(true, "en", loc_dir, true)
	var slot1_ui := StringsT.new(true, "fr", loc_dir, false)

	slot1_ui.set_pseudo_localize(true)
	_check(slot0_ui.active_locale == "en" and slot1_ui.active_locale == "fr", "isolation.locales_independent")
	_check(slot0_ui.tr_key("menu.continue") == "Continue", "isolation.slot0_unaffected_by_slot1_pseudo")
	_check(slot1_ui.tr_key("menu.continue").begins_with("[!!"), "isolation.slot1_pseudo_active")
	_check(slot0_ui.tr_key("only.slot0.miss") == "[missing:only.slot0.miss]", "isolation.slot0_dev_mode")
	_check(slot1_ui.tr_key("only.slot1.miss") == "only.slot1.miss", "isolation.slot1_release_mode")
	_check(not slot0_ui.get_missing_keys().has("only.slot1.miss"), "isolation.slot0_missing_log_isolated")
	_check(not slot1_ui.get_missing_keys().has("only.slot0.miss"), "isolation.slot1_missing_log_isolated")


# ---- 10. Static Hygiene Scan (0 Singletons, 0 Raw RNG, 0 var_to_bytes/store_var) ----
func _test_static_hygiene() -> void:
	var target := "res://ui/strings/ui_strings.gd"
	var src := FileAccess.get_file_as_string(target)
	_check(src.length() > 0, "static.source_readable")

	var rng_re := RegEx.new()
	rng_re.compile(r"\b(randf|randi|randfn|randf_range|randi_range|pick_random|randomize|RandomNumberGenerator)\b")

	var ser_re := RegEx.new()
	ser_re.compile(r"\b(var_to_bytes|var_to_bytes_with_objects|bytes_to_var|bytes_to_var_with_objects|store_var|get_var)\b")

	var static_var_re := RegEx.new()
	static_var_re.compile(r"^\s*static\s+var\b")

	var singleton_patterns := [
		r"static var (the_)?player\b",
		r"static var (local_)?(player|controller)s?\s*[:=]",
		r"static var player_\w+",
		r"/root/(Player|player)",
		r"get_first_node_in_group",
		r"add_to_group\(&?\"player\"\)",
		r"Engine\.(register|get)_singleton",
		r"\b(is_local_player|local_player)\b",
	]
	var s_regs: Array[RegEx] = []
	for pat: String in singleton_patterns:
		var r := RegEx.new()
		r.compile(pat)
		s_regs.append(r)

	var rng_hits := 0
	var ser_hits := 0
	var sing_hits := 0
	var static_var_hits := 0
	for line: String in src.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed.begins_with("#"):
			continue
		if rng_re.search(trimmed) != null:
			rng_hits += 1
			printerr("STATIC RNG HIT: %s" % trimmed)
		if ser_re.search(trimmed) != null:
			ser_hits += 1
			printerr("STATIC SER HIT: %s" % trimmed)
		if static_var_re.search(trimmed) != null:
			static_var_hits += 1
			printerr("STATIC VAR HIT: %s" % trimmed)
		for sr: RegEx in s_regs:
			if sr.search(trimmed) != null:
				sing_hits += 1
				printerr("STATIC SINGLETON HIT: %s" % trimmed)

	_check(rng_hits == 0, "static.zero_raw_rng", "hits=%d" % rng_hits)
	_check(ser_hits == 0, "static.zero_var_to_bytes_or_store_var", "hits=%d" % ser_hits)
	_check(sing_hits == 0, "static.zero_player_singleton", "hits=%d" % sing_hits)
	_check(static_var_hits == 0, "static.zero_static_mutable_var", "hits=%d" % static_var_hits)


const OTHER_GAMES := ["daggerfall", "morrowind", "skyrim", "minecraft", "mount & blade", "baldur", "souls-like"]
## The one id that holds such a name: saves and mods file a world under it, so it stays; its card says "The Wide Country".
const FILED_UNDER := "daggerfall_classic"


## Another game's name is never read here: not in the string table, not in any text of data/, not where a world or a save
## is named by what it is filed under.
func _test_other_games_names() -> void:
	var bad: Array[String] = []
	_names_in_dir(ProjectSettings.globalize_path("res://ui/strings"), bad)
	_names_in_dir(DataRoot.dir(), bad)
	_check(bad.is_empty(), "names.no_other_game", str(bad.slice(0, 6)))
	var planted: Array[String] = []
	_names_in({"doc": "A Skyrim-like one", "label": FILED_UNDER, "id": FILED_UNDER}, "planted", planted)
	_check(planted.size() == 2, "names.planted", str(planted))
	for pid: String in M6SchemaConfig.CANONICAL_PRESET_ORDER:
		var said := JourneyRules.world_name(pid) + JourneyRules.place_line("Tolmerton (%s)" % pid)
		_check(said.ends_with("Tolmerton") and said.length() > 12 and not said.contains("_") and not _named(said), "names.world", said)
	_check(JourneyRules.world_name(FILED_UNDER) == "The Wide Country", "names.wide_country", JourneyRules.world_name(FILED_UNDER))


func _named(text: String) -> bool:
	var low := text.to_lower()
	return OTHER_GAMES.any(func(g: String) -> bool: return low.contains(g))


func _names_in(v: Variant, at: String, bad: Array[String]) -> void:
	if v is Dictionary:
		for k: Variant in v:
			var key := String(k)
			var what: Variant = v[k]
			if what is String and key in ["label", "pitch", "name"] and _named(what):
				bad.append("%s.%s" % [at, key])
			elif what is String and _named((what as String).replace(FILED_UNDER, "")):
				bad.append("%s.%s" % [at, key])
			elif not (what is String):
				_names_in(what, "%s.%s" % [at, key], bad)
	elif v is Array:
		for what: Variant in v:
			if what is String and _named((what as String).replace(FILED_UNDER, "")):
				bad.append(at)
			elif not (what is String):
				_names_in(what, at, bad)


func _names_in_dir(dir: String, bad: Array[String]) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			_names_in(JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(f))), f, bad)
	for d: String in DirAccess.get_directories_at(dir):
		if d != "tests":
			_names_in_dir(dir.path_join(d), bad)
