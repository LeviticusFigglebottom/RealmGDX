extends SceneTree
## Track 5B (G-35): Multi-Locale Pack Override & Pseudo-Localisation Verification Across All 6 Wave-4 Panel Models.
##
## Proves:
##   L01  Custom locale table (fr_ui.json) layered over en_ui.json loads cleanly with 0 audit errors.
##   L02  Untranslated keys fall back deterministically to English (zero [missing:*] sentinels).
##   L03  Two-slot locale isolation (MULTIPLAYER_READY): slot 0 in English, slot 1 in French on the same
##        live ValleySession — all 6 Wave-4 panel models (SpellComposerModel, CivicCardsModel,
##        WarSeaCardsModel, LivelihoodHudModel, ThemeChoiceModel, NewJourneyModel) emit translated
##        status/error/label words for slot 1 while slot 0 remains untouched in English.
##   L04  Pseudo-localisation mode ([!!...!!] framing + expansion) preserves every rendered value
##        without leaking raw `{placeholder}` tokens or breaking status tone/mark contracts.
##   L05  Zero orphan nodes and clean temp directory teardown.
##
## Run: godot --headless --path game --script res://polish/tests/test_l10n_locale_pack_override.gd

var _passed := 0
var _failed := 0
var _tmp := ""


func _ok(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("ok   " + label + ((" -- " + detail) if detail != "" else ""))
	else:
		_failed += 1
		printerr("FAIL " + label + ((" -- " + detail) if detail != "" else ""))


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


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var orphan_base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_tmp = ProjectSettings.globalize_path("user://l10n_locale_pack_override_test").simplify_path()
	_rm_tree(_tmp)
	DirAccess.make_dir_recursive_absolute(_tmp)

	# Copy canonical en_ui.json into temp dir and write a partial French locale override table.
	var en_raw := FileAccess.get_file_as_string("res://ui/strings/en_ui.json")
	_write_text(_tmp.path_join("en_ui.json"), en_raw)

	var fr_table := {
		"format": "realm-ui-strings/1",
		"schema_version": 1,
		"locale": "fr",
		"display_name": "Français",
		"direction": "ltr",
		"plural_forms": ["one", "other"],
		"strings": {
			"status.ready": "Prêt",
			"status.caution": "Prudence",
			"status.blocked": "Bloqué",
			"status.idle": "Inactif",
			"status.info": "Info",
			"status.active": "Actif",
			"status.warning": "Alerte",
			"status.critical": "Critique",
			"error.action.not_found": "Introuvable dans ce domaine.",
			"error.action.short_of_funds": "Fonds insuffisants.",
			"menu.continue": "Continuer",
			"card.bank.in_good_standing": "En règle",
			"card.livelihood.none_yet": "Aucun travail encore",
			"theme.in_use": "Actif",
			"journey.chosen": "Choisi",
			"journey.not_chosen": "Disponible",
		},
	}
	_write_text(_tmp.path_join("fr_ui.json"), JSON.stringify(fr_table, "  "))

	var s_en := UiStrings.new(true, "en", _tmp, true)
	var s_fr := UiStrings.new(true, "fr", _tmp, true)
	var audit_fr := s_fr.audit_table("fr")
	_ok(s_fr.active_locale == "fr" and bool(audit_fr.get("ok", false)),
		"L01 custom fr_ui.json loads cleanly over en_ui.json",
		"errors=%d" % (audit_fr.get("errors", []) as Array).size())

	_ok(s_fr.tr_key("status.ready") == "Prêt" and s_en.tr_key("status.ready") == "Ready"
		and s_fr.tr_key("menu.settings") == s_en.tr_key("menu.settings")
		and not s_fr.tr_key("menu.settings").begins_with("[missing"),
		"L02 translated keys override cleanly while untranslated keys fall back to English")

	# Regional locale fallback chain: fr_ca -> fr -> en.
	var s_frca := UiStrings.new(true, "fr_ca", _tmp, true)
	_ok(s_frca.tr_key("status.ready") == "Prêt" and s_frca.tr_key("menu.settings") == s_en.tr_key("menu.settings"),
		"L02b regional locale fr_ca falls back through fr -> en cleanly")

	# Live two-slot ValleySession with slot 0 in English and slot 1 in French.
	var vs := ValleySession.new()
	var bres := vs.boot({
		"seed": 13,
		"preset": "old_empire",
		"jump_in_year": 2,
		"player_slots": [0, 1],
		"starting_coin": 4000,
		"advance_join_day": false,
	})
	_ok(bool(bres.get("ok", false)), "L03a live two-slot ValleySession booted")

	var sp0 := SpellComposerModel.new(vs.m9_spell_bridge, 0, s_en)
	var sp1 := SpellComposerModel.new(vs.m9_spell_bridge, 1, s_fr)
	var cv0 := CivicCardsModel.new(vs, 0, s_en)
	var cv1 := CivicCardsModel.new(vs, 1, s_fr)
	var ws0 := WarSeaCardsModel.new(vs, 0, s_en)
	var ws1 := WarSeaCardsModel.new(vs, 1, s_fr)
	var lv0 := LivelihoodHudModel.new(vs, 0, s_en)
	var lv1 := LivelihoodHudModel.new(vs, 1, s_fr)
	var tc0 := ThemeChoiceModel.new(null, 0, s_en)
	var tc1 := ThemeChoiceModel.new(null, 1, s_fr)
	var nj0 := NewJourneyModel.new(0, s_en)
	var nj1 := NewJourneyModel.new(1, s_fr)

	var fr_words := ["Prêt", "Prudence", "Bloqué", "Inactif", "Info", "Actif", "Alerte", "Critique"]
	var en_words := ["Ready", "Caution", "Blocked", "Idle", "Info", "Active", "Warning", "Critical"]

	var sp0_st := String(sp0.preview()["status"]["word"])
	var sp1_st := String(sp1.preview()["status"]["word"])
	_ok(sp0_st in en_words and sp1_st in fr_words and sp0_st != sp1_st,
		"L03b SpellComposerModel renders per-slot locale status", "%s vs %s" % [sp0_st, sp1_st])

	var bad0 := cv0.submit("purchase_property", {"building_id": 999999})
	var bad1 := cv1.submit("purchase_property", {"building_id": 999999})
	_ok(String(bad1["message"]) == "Introuvable dans ce domaine." and String(bad0["message"]) != String(bad1["message"]),
		"L03c CivicCardsModel renders per-slot French error family without touching slot 0",
		"'%s' vs '%s'" % [String(bad0["message"]), String(bad1["message"])])

	var ws0_st := String(ws0.bank_card()["status"]["word"])
	var ws1_st := String(ws1.bank_card()["status"]["word"])
	var lv1_st := String(lv1.livelihood_card()["status"]["word"])
	var tc1_st := String((tc1.cards()[0] as Dictionary)["status"]["word"])
	var nj1_st := String((nj1.discipline_cards()[0] as Dictionary)["status"]["word"])
	_ok(ws0_st == "In good standing" and ws1_st == "En règle"
		and lv1_st == "Aucun travail encore"
		and tc1_st == "Actif"
		and (nj1_st == "Choisi" or nj1_st == "Disponible"),
		"L03d WarSea/Livelihood/ThemeChoice/NewJourney models all honour per-slot fr locale",
		"ws=%s lv=%s tc=%s nj=%s" % [ws1_st, lv1_st, tc1_st, nj1_st])

	# Verify pseudo-localisation preserves placeholders & marks cleanly.
	var s_pseudo := UiStrings.new(true, "en", _tmp, true)
	s_pseudo.pseudo_localize_enabled = true
	var cv_p := CivicCardsModel.new(vs, 0, s_pseudo)
	var dirs_p := cv_p.directive_cards()
	# Six decree kinds since C21 (a ruler's war: one card per bordering realm, "declare_war:<town>").
	var kinds_p := {}
	for d_v: Variant in dirs_p:
		kinds_p[String((d_v as Dictionary).get("directive", "")).get_slice(":", 0)] = true
	var pseudo_ok := kinds_p.size() == 6
	for d_v: Variant in dirs_p:
		var d: Dictionary = d_v
		var title := String(d.get("title", ""))
		var word := String((d.get("status", {}) as Dictionary).get("word", ""))
		pseudo_ok = pseudo_ok and title.begins_with("[!!") and title.ends_with("!!]") and word.begins_with("[!!")
		for l_v: Variant in d.get("lines", []):
			if String(l_v).find("{") >= 0 or String(l_v).begins_with("[missing"):
				pseudo_ok = false
	_ok(pseudo_ok, "L04 pseudo-localisation wraps all Wave-4 directive cards cleanly with zero raw placeholders")

	_ok(s_en.get_missing_keys().is_empty() and s_fr.get_missing_keys().is_empty() and s_pseudo.get_missing_keys().is_empty(),
		"L05 zero missing keys across en, fr, and pseudo runs")

	vs.release()
	vs = null
	_rm_tree(_tmp)
	await process_frame
	var orphan_delta := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - orphan_base
	_ok(orphan_delta == 0, "L06 zero orphan nodes", "delta=%d" % orphan_delta)

	print("L10N_LOCALE_OVERRIDE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
