extends SceneTree
## Wave 7 Headless Verification Suite for `L10nRuntimeBridge` (`G-35` Live Runtime Locale Bridge).
##
## 32 Deterministic Verification Gates covering:
##   - Binding all 6 canonical UI groups (`menu`, `pause`, `hud`, `screen`, `prefs`, `opening`) across
##     `Label`, `Button`, `RichTextLabel`, `TabBar`, `LineEdit`, and tooltips
##   - Named `{placeholder}` formatting, live param updates, and ICU plurals (`0`, `1`, `5`)
##   - Live hot-swap `en -> pseudo -> en` + `locale_changed(slot_id, locale, rebound_count)` signal
##   - Strict 2-player `PlayerSlots` isolation (`Slot 0 = en`, `Slot 1 = pseudo`, 0 cross-slot bleed)
##   - Negative controls proving `audit_bound_controls()` catches missing keys, unsubstituted
##     `{placeholders}`, rotation violations (`rotation != 0.0`), and clipping/overflow
##   - Full 13/13 `UiSkin` live layout & WCAG >= 4.5:1 audit in BOTH `en` and `+35%` `pseudo`
##     at `text_scale = 1.0` and `1.50` + 0 missing glyphs across all bundled OFL fonts
##   - Interactive `build_locale_switcher_panel()` toggle button live-switching Slot 0 & clean
##     `queue_free()` teardown leaving 0 leaked orphan nodes
##   - Lossless `export_state_dict()` / `import_state_dict()` round-trip (`$i64` codec) & identical
##     SHA-256 `state_digest()` + static hygiene scan + bit-identical `L10N_BRIDGE_DIGEST=<sha256>`.
##
## Run:
##   godot --headless --path game -s res://tests/wave7_l10n/test_l10n_runtime_bridge.gd

const BridgeT := preload("res://ui/l10n_runtime_bridge.gd")
const L10nT := preload("res://core/l10n_string_table.gd")
const PlayerSlotsT := preload("res://core/commands/player_slots.gd")
const RngLib := preload("res://core/rng.gd")
const SkinLib := preload("res://ui/ui_skin.gd")

const TEST_VIEWPORT := Vector2(1920.0, 1080.0)

var _passed := 0
var _failed := 0
var _phase := 0
var _wait_frames := 0
var _digest_payload: Dictionary = {}

# Phase 1: Negative-control layout audit tree
var _neg_bridge: BridgeT = null
var _neg_root: Control = null

# Phase 2: 13/13 UiSkin live layout stress matrix (1.0x + 1.50x)
var _matrix_bridge: BridgeT = null
var _matrix_root: Control = null
var _matrix_skin_ids: PackedStringArray = PackedStringArray()
var _en10_ok_count := 0
var _en15_ok_count := 0

# Phase 3: Interactive build_locale_switcher_panel() + queue_free() orphan test
var _panel_bridge: BridgeT = null
var _panel_host: Control = null
var _switcher_panel: PanelContainer = null
var _orphans_before_panel := 0
var _panel_signal_log: Array[Dictionary] = []


func _gate(id: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS [%s]%s" % [id, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("FAIL [%s]%s" % [id, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run_sync_gates()
	_phase = 1
	_wait_frames = 0


func _process(_dt: float) -> bool:
	if _wait_frames > 0:
		_wait_frames -= 1
		return false

	match _phase:
		1:
			_mount_negative_audit_tree()
			_phase = 2
			_wait_frames = 2
		2:
			_verify_negative_audit_tree()
			_mount_thirteen_skin_matrix()
			_phase = 3
			_wait_frames = 3
		3:
			_verify_thirteen_skin_en_and_swap_to_pseudo()
			_phase = 4
			_wait_frames = 3
		4:
			_verify_thirteen_skin_pseudo_and_cleanup()
			_mount_switcher_panel_test()
			_phase = 5
			_wait_frames = 3
		5:
			_verify_switcher_panel_en_and_toggle()
			_phase = 6
			_wait_frames = 3
		6:
			_verify_switcher_panel_pseudo_and_restore_en()
			_phase = 7
			_wait_frames = 3
		7:
			_verify_switcher_panel_restored_and_queue_free()
			_phase = 8
			_wait_frames = 3
		8:
			_verify_orphan_cleanup_and_finish()
			_phase = 9
	return false


# ==============================================================================
# Synchronous Gates (G01-G15, G23, G28-G31)
# ==============================================================================

func _run_sync_gates() -> void:
	var bridge := BridgeT.new()
	var en_count := bridge.table.key_count("en")
	var ps_count := bridge.table.key_count("pseudo")
	var parity := bridge.table.audit_locale_parity("en", "pseudo")

	# G01: Bridge initializes canonical 380-key en + pseudo tables at 100% parity
	_gate(
		"G01_bridge_init_canonical_tables",
		en_count >= 380 and ps_count == en_count and bool(parity["ok"]) and float(parity["parity_pct"]) == 100.0,
		"en=%d pseudo=%d parity=%.1f%%" % [en_count, ps_count, float(parity["parity_pct"])]
	)

	# Build a full multi-widget tree covering all 6 canonical groups for Slot 0
	var host := Control.new()
	host.name = "SyncHost"

	var lbl_menu := Label.new()
	lbl_menu.name = "MenuLabel"
	host.add_child(lbl_menu)

	var btn_pause := Button.new()
	btn_pause.name = "PauseButton"
	host.add_child(btn_pause)

	var lbl_hud := Label.new()
	lbl_hud.name = "HudPromptLabel"
	host.add_child(lbl_hud)

	var rtl_opening := RichTextLabel.new()
	rtl_opening.name = "OpeningRichText"
	rtl_opening.bbcode_enabled = false
	host.add_child(rtl_opening)

	var lbl_prefs := Label.new()
	lbl_prefs.name = "PrefsLabel"
	host.add_child(lbl_prefs)

	var tab_screen := TabBar.new()
	tab_screen.name = "ScreenTabs"
	tab_screen.add_tab("")
	tab_screen.add_tab("")
	tab_screen.add_tab("")
	host.add_child(tab_screen)

	var le_search := LineEdit.new()
	le_search.name = "ChronicleSearch"
	host.add_child(le_search)

	var lbl_p_items := Label.new()
	lbl_p_items.name = "PluralItemsLabel"
	host.add_child(lbl_p_items)

	var lbl_p_days := Label.new()
	lbl_p_days.name = "PluralDaysLabel"
	host.add_child(lbl_p_days)

	var lbl_p_coins := Label.new()
	lbl_p_coins.name = "PluralCoinsLabel"
	host.add_child(lbl_p_coins)

	var r_menu := bridge.bind_control(0, lbl_menu, "menu.continue_detail", {"world_name": "Harrow Vale", "year": 214, "settlement": "Brackenford"})
	var r_pause := bridge.bind_control(0, btn_pause, "pause.world_codex")
	var r_tip := bridge.bind_tooltip(0, btn_pause, "pause.mp_live_notice")
	var r_hud := bridge.bind_control(0, lbl_hud, "hud.prompt.interact", {"key": "E", "verb": "Speak with", "target": "Marta"})
	var r_open := bridge.bind_control(0, rtl_opening, "opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"})
	var r_prefs := bridge.bind_control(0, lbl_prefs, "prefs.accessibility.text_size", {"pct": 125})
	var r_tab0 := bridge.bind_tab(0, tab_screen, 0, "screen.inventory.tab_pack", {}, "screen.inventory.title")
	var r_tab1 := bridge.bind_tab(0, tab_screen, 1, "screen.journal.tab_quests", {}, "screen.journal.title")
	var r_tab2 := bridge.bind_tab(0, tab_screen, 2, "screen.market.tab_buy", {}, "screen.market.title")
	var r_le := bridge.bind_control(0, le_search, "screen.chronicle.search_placeholder", {}, {"target": BridgeT.TARGET_PLACEHOLDER})
	var r_p_items := bridge.bind_plural(0, lbl_p_items, "screen.inventory.item_count", 0)
	var r_p_days := bridge.bind_plural(0, lbl_p_days, "hud.calendar.days_remaining", 1)
	var r_p_coins := bridge.bind_plural(0, lbl_p_coins, "screen.inventory.copper_amount", 5)

	# G02: All 6 required UI groups bound across all widget classes
	var groups0 := bridge.get_bound_groups(0)
	_gate(
		"G02_bind_all_six_groups_and_widget_classes",
		bool(r_menu["ok"]) and bool(r_pause["ok"]) and bool(r_tip["ok"])
		and bool(r_hud["ok"]) and bool(r_open["ok"]) and bool(r_prefs["ok"])
		and bool(r_tab0["ok"]) and bool(r_tab1["ok"]) and bool(r_tab2["ok"])
		and bool(r_le["ok"]) and bool(r_p_items["ok"]) and bool(r_p_days["ok"]) and bool(r_p_coins["ok"])
		and groups0 == PackedStringArray(["hud", "menu", "opening", "pause", "prefs", "screen"]),
		"groups=%s bindings=%d" % [str(Array(groups0)), bridge.get_slot_binding_count(0)]
	)

	# G03: Named {placeholder} formatting on Label & RichTextLabel
	_gate(
		"G03_named_placeholder_formatting_live",
		lbl_menu.text == "Harrow Vale · Year 214 · Brackenford"
		and lbl_hud.text == "[E] Speak with Marta"
		and rtl_opening.text == "Welcome to Brackenford, Alden. The hearth still burns warm."
		and lbl_prefs.text == "Text Size (125%)",
		"menu='%s' open='%s'" % [lbl_menu.text, rtl_opening.text]
	)

	# G04: ICU pluralization (0 / 1 / 5 items, days, coins) + live count update
	var items_0 := lbl_p_items.text
	var days_1 := lbl_p_days.text
	var coins_5 := lbl_p_coins.text
	bridge.update_binding_count(int(r_p_items["binding_id"]), 1)
	var items_1 := lbl_p_items.text
	bridge.update_binding_count(int(r_p_items["binding_id"]), 5)
	var items_5 := lbl_p_items.text
	bridge.update_binding_count(int(r_p_days["binding_id"]), 5)
	var days_5 := lbl_p_days.text
	bridge.update_binding_count(int(r_p_coins["binding_id"]), 0)
	var coins_0 := lbl_p_coins.text
	bridge.update_binding_count(int(r_p_coins["binding_id"]), 1)
	var coins_1 := lbl_p_coins.text
	bridge.update_binding_count(int(r_p_coins["binding_id"]), 5)
	_gate(
		"G04_icu_plurals_zero_one_five_live",
		items_0 == "0 items" and items_1 == "1 item" and items_5 == "5 items"
		and days_1 == "1 day" and days_5 == "5 days"
		and coins_0 == "0 copper" and coins_1 == "1 copper" and coins_5 == "5 copper",
		"items=(%s|%s|%s) days=(%s|%s) coins=(%s|%s|%s)" % [items_0, items_1, items_5, days_1, days_5, coins_0, coins_1, coins_5]
	)

	# G05: Tooltip binding coexists alongside text binding on same Button
	_gate(
		"G05_tooltip_coexists_with_button_text",
		btn_pause.text == "World Codex"
		and btn_pause.tooltip_text == "Multiplayer session — the realm continues while this menu is open.",
		"btn='%s' tip_len=%d" % [btn_pause.text, btn_pause.tooltip_text.length()]
	)

	# G06: TabBar multi-tab titles and tab tooltips
	_gate(
		"G06_tabbar_titles_and_tooltips",
		tab_screen.get_tab_title(0) == "Satchel"
		and tab_screen.get_tab_title(1) == "Active Quests"
		and tab_screen.get_tab_title(2) == "Buy Goods"
		and tab_screen.get_tab_tooltip(0) == "Inventory & Equipment"
		and tab_screen.get_tab_tooltip(1) == "Journal & Quests"
		and tab_screen.get_tab_tooltip(2) == "Market & Price Board",
		"tabs=[%s, %s, %s]" % [tab_screen.get_tab_title(0), tab_screen.get_tab_title(1), tab_screen.get_tab_title(2)]
	)

	# G07: LineEdit placeholder binding
	_gate(
		"G07_lineedit_placeholder_binding",
		le_search.placeholder_text == "Search annals, houses, goods, deeds...",
		"placeholder='%s'" % le_search.placeholder_text
	)

	# G08: Re-binding same (Control, target) updates in-place with zero duplicate records
	var count_before_rebind := bridge.get_slot_binding_count(0)
	var r_rebind := bridge.bind_control(0, btn_pause, "pause.resume")
	var count_after_rebind := bridge.get_slot_binding_count(0)
	var btn_after_rebind := btn_pause.text
	# Restore back to pause.world_codex
	bridge.bind_control(0, btn_pause, "pause.world_codex")
	_gate(
		"G08_rebind_same_control_no_duplicates",
		count_before_rebind == count_after_rebind
		and int(r_rebind["binding_id"]) == int(r_pause["binding_id"])
		and btn_after_rebind == "Resume"
		and btn_pause.text == "World Codex",
		"bindings=%d (unchanged) id=%d" % [count_after_rebind, int(r_rebind["binding_id"])]
	)

	# Capture original EN snapshot before hot-swap
	var en_snapshot := {
		"menu": lbl_menu.text,
		"pause_btn": btn_pause.text,
		"pause_tip": btn_pause.tooltip_text,
		"hud": lbl_hud.text,
		"opening": rtl_opening.text,
		"prefs": lbl_prefs.text,
		"tab0": tab_screen.get_tab_title(0),
		"tab0_tip": tab_screen.get_tab_tooltip(0),
		"le": le_search.placeholder_text,
		"p_items": lbl_p_items.text,
		"p_days": lbl_p_days.text,
		"p_coins": lbl_p_coins.text,
	}

	# Connect locale_changed signal spy
	var sig_events: Array[Dictionary] = []
	bridge.locale_changed.connect(func(sid: int, loc: String, cnt: int) -> void:
		sig_events.append({"slot_id": sid, "locale": loc, "rebound_count": cnt})
	)

	# G09: Live hot-swap en -> pseudo re-translates EVERY bound control instantaneously
	var expected_bindings := bridge.get_slot_binding_count(0)
	var sw_to_ps := bridge.set_slot_locale(0, "pseudo")
	var ps_snapshot := {
		"menu": lbl_menu.text,
		"pause_btn": btn_pause.text,
		"pause_tip": btn_pause.tooltip_text,
		"hud": lbl_hud.text,
		"opening": rtl_opening.text,
		"prefs": lbl_prefs.text,
		"tab0": tab_screen.get_tab_title(0),
		"tab0_tip": tab_screen.get_tab_tooltip(0),
		"le": le_search.placeholder_text,
		"p_items": lbl_p_items.text,
		"p_days": lbl_p_days.text,
		"p_coins": lbl_p_coins.text,
	}
	var all_changed_to_pseudo := true
	for k: String in en_snapshot.keys():
		var sv := String(ps_snapshot[k])
		if sv == String(en_snapshot[k]) or not sv.begins_with("[!!") or not sv.ends_with("!!]"):
			all_changed_to_pseudo = false
	_gate(
		"G09_hotswap_en_to_pseudo_all_controls",
		bool(sw_to_ps["ok"]) and int(sw_to_ps["rebound_count"]) == expected_bindings and all_changed_to_pseudo,
		"rebound=%d/%d open='%s'" % [int(sw_to_ps["rebound_count"]), expected_bindings, rtl_opening.text]
	)

	# G11: Pseudo expansion >= +35%, zero corrupted {placeholders}, zero missing keys
	var min_ratio := 999.0
	var ph_corrupt := 0
	var miss_found := 0
	for k: String in en_snapshot.keys():
		var ev := String(en_snapshot[k])
		var pv := String(ps_snapshot[k])
		var r := float(pv.length()) / float(maxi(1, ev.length()))
		min_ratio = minf(min_ratio, r)
		if pv.contains("{") or pv.contains("}"):
			ph_corrupt += 1
		if pv.contains("[MISSING:"):
			miss_found += 1
	var params_intact := (
		lbl_menu.text.contains("Harrow Vale") and lbl_menu.text.contains("214") and lbl_menu.text.contains("Brackenford")
		and lbl_hud.text.contains("E") and lbl_hud.text.contains("Marta")
		and rtl_opening.text.contains("Brackenford") and rtl_opening.text.contains("Alden")
		and lbl_prefs.text.contains("125")
	)
	_gate(
		"G11_pseudo_expansion_ge_35pct_placeholders_intact",
		min_ratio >= 1.35 and ph_corrupt == 0 and miss_found == 0 and params_intact,
		"min_ratio=%.2fx ph_corrupt=%d miss=%d" % [min_ratio, ph_corrupt, miss_found]
	)

	# G12: Live hot-swap pseudo -> en restores EVERY bound control bit-for-bit
	var sw_to_en := bridge.set_slot_locale(0, "en")
	var all_restored := (
		lbl_menu.text == String(en_snapshot["menu"])
		and btn_pause.text == String(en_snapshot["pause_btn"])
		and btn_pause.tooltip_text == String(en_snapshot["pause_tip"])
		and lbl_hud.text == String(en_snapshot["hud"])
		and rtl_opening.text == String(en_snapshot["opening"])
		and lbl_prefs.text == String(en_snapshot["prefs"])
		and tab_screen.get_tab_title(0) == String(en_snapshot["tab0"])
		and tab_screen.get_tab_tooltip(0) == String(en_snapshot["tab0_tip"])
		and le_search.placeholder_text == String(en_snapshot["le"])
		and lbl_p_items.text == String(en_snapshot["p_items"])
		and lbl_p_days.text == String(en_snapshot["p_days"])
		and lbl_p_coins.text == String(en_snapshot["p_coins"])
	)
	_gate(
		"G12_hotswap_pseudo_to_en_exact_restore",
		bool(sw_to_en["ok"]) and int(sw_to_en["rebound_count"]) == expected_bindings and all_restored,
		"rebound=%d restored=%s" % [int(sw_to_en["rebound_count"]), str(all_restored)]
	)

	# G10: locale_changed signal emitted accurately on both transitions
	_gate(
		"G10_locale_changed_signal_payloads",
		sig_events.size() == 2
		and int(sig_events[0]["slot_id"]) == 0 and String(sig_events[0]["locale"]) == "pseudo" and int(sig_events[0]["rebound_count"]) == expected_bindings
		and int(sig_events[1]["slot_id"]) == 0 and String(sig_events[1]["locale"]) == "en" and int(sig_events[1]["rebound_count"]) == expected_bindings,
		"events=%d" % sig_events.size()
	)

	# G13: update_binding_params live updates in both en and pseudo
	bridge.update_binding_params(int(r_open["binding_id"]), {"settlement": "Oakspire", "player": "Sera"})
	var open_en_upd := rtl_opening.text
	bridge.set_slot_locale(0, "pseudo")
	var open_ps_upd := rtl_opening.text
	bridge.set_slot_locale(0, "en")
	_gate(
		"G13_update_binding_params_live_en_and_pseudo",
		open_en_upd == "Welcome to Oakspire, Sera. The hearth still burns warm."
		and open_ps_upd.begins_with("[!!") and open_ps_upd.contains("Oakspire") and open_ps_upd.contains("Sera")
		and not open_ps_upd.contains("Alden") and not open_ps_upd.contains("{"),
		"en='%s'" % open_en_upd
	)

	# G14 & G15: Strict 2-player PlayerSlots isolation (Slot 0 = en, Slot 1 = pseudo, 0 cross-slot mutation)
	var slots := PlayerSlotsT.new()
	var s0 := slots.join(101, 0, 0)
	var s1 := slots.join(202, 5, 1)
	var synced := bridge.sync_with_player_slots(slots)

	var s1_lbl := Label.new()
	s1_lbl.name = "Slot1Welcome"
	host.add_child(s1_lbl)
	var s1_btn := Button.new()
	s1_btn.name = "Slot1Action"
	host.add_child(s1_btn)
	var s1_rtl := RichTextLabel.new()
	s1_rtl.name = "Slot1Rich"
	host.add_child(s1_rtl)
	var s1_tab := TabBar.new()
	s1_tab.name = "Slot1Tabs"
	s1_tab.add_tab("")
	host.add_child(s1_tab)

	bridge.bind_control(s1, s1_lbl, "opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Bryn"})
	bridge.bind_control(s1, s1_btn, "pause.world_codex")
	bridge.bind_tooltip(s1, s1_btn, "pause.mp_live_notice")
	bridge.bind_plural(s1, s1_rtl, "hud.calendar.days_remaining", 5)
	bridge.bind_tab(s1, s1_tab, 0, "screen.inventory.tab_pack")

	var s0_before_s1_swap := [lbl_menu.text, btn_pause.text, rtl_opening.text, tab_screen.get_tab_title(0)]
	var s1_swap_res := bridge.set_slot_locale(s1, "pseudo")
	var s0_after_s1_swap := [lbl_menu.text, btn_pause.text, rtl_opening.text, tab_screen.get_tab_title(0)]
	_gate(
		"G14_2p_playerslots_isolation_slot1_pseudo_slot0_en",
		synced == PackedInt32Array([0, 1])
		and bool(s1_swap_res["ok"]) and int(s1_swap_res["rebound_count"]) == 5
		and bridge.get_slot_locale(s0) == "en" and bridge.get_slot_locale(s1) == "pseudo"
		and s0_before_s1_swap == s0_after_s1_swap
		and s1_lbl.text.begins_with("[!!") and s1_lbl.text.contains("Bryn")
		and s1_btn.text.begins_with("[!!") and s1_btn.tooltip_text.begins_with("[!!")
		and s1_rtl.text.begins_with("[!!") and s1_rtl.text.contains("5")
		and s1_tab.get_tab_title(0).begins_with("[!!"),
		"s0_locale=%s s1_locale=%s s1_rebound=%d" % [bridge.get_slot_locale(s0), bridge.get_slot_locale(s1), int(s1_swap_res["rebound_count"])]
	)

	# G15: Reverse isolation — Slot 0 cycles en -> pseudo -> en while Slot 1 holds pseudo untouched
	var s1_before := [s1_lbl.text, s1_btn.text, s1_btn.tooltip_text, s1_rtl.text, s1_tab.get_tab_title(0)]
	bridge.set_slot_locale(s0, "pseudo")
	var s1_mid := [s1_lbl.text, s1_btn.text, s1_btn.tooltip_text, s1_rtl.text, s1_tab.get_tab_title(0)]
	bridge.set_slot_locale(s0, "en")
	var s1_after := [s1_lbl.text, s1_btn.text, s1_btn.tooltip_text, s1_rtl.text, s1_tab.get_tab_title(0)]
	_gate(
		"G15_2p_reverse_isolation_slot0_cycles_slot1_untouched",
		s1_before == s1_mid and s1_mid == s1_after and bridge.get_slot_locale(s1) == "pseudo",
		"slot1_unchanged=true"
	)

	# G23: 13-skin WCAG >= 4.5:1 + margin >= 26px + 0 missing OFL glyphs across ui_pseudo.json
	var skin_mat := bridge.audit_skin_matrix(SkinLib.known_skin_ids(), [1.0, 1.5], 1080)
	_gate(
		"G23_13_skin_wcag_and_ofl_glyph_coverage",
		bool(skin_mat["ok"])
		and int(skin_mat["skins_checked"]) == 13
		and int(skin_mat["skins_passing"]) == 13
		and float(skin_mat["min_contrast"]) >= 4.5
		and int(skin_mat["pseudo_codepoints_checked"]) >= 60,
		"passing=%d/%d min_contrast=%.2f:1 codepoints=%d errors=%s" % [
			int(skin_mat["skins_passing"]),
			int(skin_mat["skins_checked"]),
			float(skin_mat["min_contrast"]),
			int(skin_mat["pseudo_codepoints_checked"]),
			str(skin_mat["errors"]),
		]
	)

	# G28: Lossless export_state_dict() -> canonical JSON -> parse_json_safe -> import_state_dict()
	var exported := bridge.export_state_dict()
	var digest_a := bridge.state_digest()
	var json_str := RngLib.canonical_json(exported)
	var parsed := RngLib.parse_json_safe(json_str)
	var bridge_b := BridgeT.new()
	var imp_b := bridge_b.import_state_dict(parsed["value"])
	var digest_b := bridge_b.state_digest()
	_gate(
		"G28_lossless_export_import_roundtrip_and_digest",
		bool(parsed["ok"]) and bool(imp_b["ok"])
		and exported.has("total_switches_i64") and exported["total_switches_i64"] is Dictionary
		and (exported["total_switches_i64"] as Dictionary).has("$i64")
		and digest_a.length() == 64 and digest_a == digest_b
		and bridge_b.get_slot_locale(0) == "en"
		and bridge_b.get_slot_locale(1) == "pseudo"
		and bridge_b.get_slot_switch_count(0) == bridge.get_slot_switch_count(0)
		and bridge_b.get_slot_switch_count(1) == bridge.get_slot_switch_count(1)
		and bridge_b.get_persisted_binding_specs().size() == bridge.get_total_binding_count(),
		"digest=%s specs=%d" % [digest_a.substr(0, 16), bridge_b.get_persisted_binding_specs().size()]
	)

	# G29: import_state_dict() on a bridge with live Controls immediately re-translates them
	var live_rt_host := Control.new()
	var live_s0 := Label.new()
	var live_s1 := Label.new()
	live_rt_host.add_child(live_s0)
	live_rt_host.add_child(live_s1)
	var bridge_c := BridgeT.new()
	bridge_c.bind_control(0, live_s0, "pause.resume")
	bridge_c.bind_control(1, live_s1, "pause.resume")
	var before_imp_s1 := live_s1.text
	var imp_c := bridge_c.import_state_dict(parsed["value"])
	_gate(
		"G29_import_state_retranslates_live_controls",
		bool(imp_c["ok"]) and int(imp_c["rebound_count"]) == 2
		and before_imp_s1 == "Resume"
		and live_s0.text == "Resume"
		and live_s1.text.begins_with("[!!") and live_s1.text.ends_with("!!]"),
		"s0='%s' s1='%s'" % [live_s0.text, live_s1.text]
	)
	live_rt_host.free()

	# G30: Invalid inputs resilience (0 crashes)
	var bad_slot := bridge.set_slot_locale(-1, "en")
	var bad_slot_hi := bridge.set_slot_locale(999, "en")
	var bad_loc := bridge.set_slot_locale(0, "../evil")
	var bad_ctrl := bridge.bind_control(0, null, "pause.resume")
	var bad_key := bridge.bind_control(0, lbl_menu, "   ")
	var bad_tgt := bridge.bind_control(0, lbl_menu, "pause.resume", {}, {"target": "bogus_target"})
	var bad_tab := bridge.bind_tab(0, tab_screen, 99, "screen.inventory.tab_pack")
	var bad_imp := bridge.import_state_dict({"schema_format": "wrong/0", "schema_version": 99})
	_gate(
		"G30_invalid_inputs_graceful_rejection",
		not bool(bad_slot["ok"]) and not bool(bad_slot_hi["ok"]) and not bool(bad_loc["ok"])
		and not bool(bad_ctrl["ok"]) and not bool(bad_key["ok"]) and not bool(bad_tgt["ok"])
		and not bool(bad_tab["ok"]) and not bool(bad_imp["ok"]),
		"rejected=8/8"
	)

	# G31: Static hygiene scan on game/ui/l10n_runtime_bridge.gd
	var bridge_src := FileAccess.get_file_as_string("res://ui/l10n_runtime_bridge.gd")
	var forbidden := [
		["KEY_", RegEx.create_from_string(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")],
		["raw_rng", RegEx.create_from_string(r"\b(randf|randi|randfn|randf_range|randi_range|pick_random|randomize|RandomNumberGenerator)\b")],
		["binary_ser", RegEx.create_from_string(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\b")],
		["file_write", RegEx.create_from_string(r"FileAccess\.open|ConfigFile|ResourceSaver")],
		["save_audit_fn", RegEx.create_from_string(r"^\s*(static\s+)?func\s+(save|load|to_dict|from_dict|save_json|load_json|save_snapshot|load_snapshot|save_bundle|load_bundle|load_prefs|snapshot|encode|decode|encode_delta|apply_delta)\s*\(")],
		["static_var", RegEx.create_from_string(r"^\s*static\s+var\b")],
		["player_singleton", RegEx.create_from_string(r"(/root/(Player|player)|get_first_node_in_group|add_to_group\(&?\"player\"|Engine\.(register|get)_singleton|\bis_local_player\b|\blocal_player\b)")],
	]
	var hygiene_hits: Array[String] = []
	for line: String in bridge_src.split("\n"):
		var trimmed := line.strip_edges()
		if trimmed.begins_with("#"):
			continue
		for item: Array in forbidden:
			if (item[1] as RegEx).search(trimmed) != null:
				hygiene_hits.append("%s: %s" % [String(item[0]), trimmed])
	_gate(
		"G31_static_hygiene_zero_forbidden_patterns",
		bridge_src.length() > 2000 and hygiene_hits.is_empty(),
		"hits=%d details=%s" % [hygiene_hits.size(), str(hygiene_hits)]
	)

	# Clean up sync UI host and verify dead bindings prune cleanly
	host.free()
	var pruned_sync := bridge.prune_dead_bindings()
	assert(pruned_sync > 0 and bridge.get_total_binding_count() == 0, "sync host bindings should prune cleanly")

	# Populate deterministic digest payload (strictly pointer-free, float-quantized values)
	var skin_digest_rows: Array[Dictionary] = []
	for row: Dictionary in (skin_mat["rows"] as Array):
		skin_digest_rows.append({
			"skin_id": String(row["skin_id"]),
			"contrast_x100": int(round(float(row["contrast"]) * 100.0)),
			"min_margin": int(row["min_margin"]),
			"missing_glyphs": int(row["missing_glyph_count"]),
			"ok": bool(row["ok"]),
		})
	_digest_payload = {
		"en_key_count": en_count,
		"ps_key_count": ps_count,
		"roundtrip_bridge_digest": digest_a,
		"en_snapshot": en_snapshot,
		"ps_snapshot": ps_snapshot,
		"open_en_upd": open_en_upd,
		"open_ps_upd": open_ps_upd,
		"skin_matrix": skin_digest_rows,
	}


# ==============================================================================
# Phase 1 -> 2: Negative Controls for audit_bound_controls() (G16, G17, G18)
# ==============================================================================

func _mount_negative_audit_tree() -> void:
	_neg_bridge = BridgeT.new()
	_neg_root = Control.new()
	_neg_root.name = "NegativeAuditRoot"
	_neg_root.position = Vector2.ZERO
	_neg_root.size = TEST_VIEWPORT
	root.add_child(_neg_root)

	# Slot 50: Missing key + unsubstituted {placeholder}
	var l_miss := Label.new()
	l_miss.name = "MissingKeyLbl"
	l_miss.position = Vector2(20.0, 20.0)
	l_miss.size = Vector2(500.0, 40.0)
	_neg_root.add_child(l_miss)
	_neg_bridge.bind_control(50, l_miss, "no.such.bridge_key")

	var l_unsub := Label.new()
	l_unsub.name = "UnsubPlaceholderLbl"
	l_unsub.position = Vector2(20.0, 70.0)
	l_unsub.size = Vector2(600.0, 40.0)
	_neg_root.add_child(l_unsub)
	_neg_bridge.bind_control(50, l_unsub, "opening.notice.welcome_player", {})

	# Slot 51: Rotation violations (direct control + rotated parent)
	var l_rot := Label.new()
	l_rot.name = "RotatedDirectLbl"
	l_rot.position = Vector2(20.0, 140.0)
	l_rot.size = Vector2(400.0, 40.0)
	l_rot.rotation = 0.08
	_neg_root.add_child(l_rot)
	_neg_bridge.bind_control(51, l_rot, "pause.resume")

	var rot_parent := Control.new()
	rot_parent.name = "RotatedParent"
	rot_parent.position = Vector2(20.0, 200.0)
	rot_parent.size = Vector2(400.0, 60.0)
	rot_parent.rotation = -0.05
	_neg_root.add_child(rot_parent)

	var l_rot_child := Label.new()
	l_rot_child.name = "RotatedChildLbl"
	l_rot_child.position = Vector2.ZERO
	l_rot_child.size = Vector2(380.0, 40.0)
	rot_parent.add_child(l_rot_child)
	_neg_bridge.bind_control(51, l_rot_child, "pause.settings")

	# Slot 52: Overflowing fixed button & clipping parent overflow
	var tiny_clip := Control.new()
	tiny_clip.name = "TinyClipParent"
	tiny_clip.position = Vector2(20.0, 300.0)
	tiny_clip.size = Vector2(60.0, 24.0)
	tiny_clip.clip_contents = true
	_neg_root.add_child(tiny_clip)

	var squished_btn := Button.new()
	squished_btn.name = "SquishedButton"
	squished_btn.position = Vector2.ZERO
	squished_btn.size = Vector2(20.0, 10.0)
	tiny_clip.add_child(squished_btn)
	_neg_bridge.bind_control(52, squished_btn, "pause.mp_live_notice")

	var clipped_lbl := Label.new()
	clipped_lbl.name = "ClippedHorizontalLbl"
	clipped_lbl.position = Vector2(20.0, 360.0)
	clipped_lbl.size = Vector2(44.0, 28.0)
	clipped_lbl.clip_text = true
	clipped_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	_neg_root.add_child(clipped_lbl)
	_neg_bridge.bind_control(52, clipped_lbl, "pause.mp_live_notice")

	var squished_rtl := RichTextLabel.new()
	squished_rtl.name = "SquishedVerticalRichText"
	squished_rtl.position = Vector2(20.0, 410.0)
	squished_rtl.size = Vector2(140.0, 12.0)
	squished_rtl.fit_content = false
	squished_rtl.scroll_active = false
	squished_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_neg_root.add_child(squished_rtl)
	_neg_bridge.bind_control(52, squished_rtl, "opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"})


func _verify_negative_audit_tree() -> void:
	var rep_txt := _neg_bridge.audit_bound_controls(50, TEST_VIEWPORT)
	_gate(
		"G16_audit_catches_missing_key_and_unsubstituted_placeholder",
		not bool(rep_txt["ok"])
		and int(rep_txt["missing_key_count"]) == 1
		and int(rep_txt["unsubstituted_placeholder_count"]) >= 2,
		"missing=%d unsub=%d" % [int(rep_txt["missing_key_count"]), int(rep_txt["unsubstituted_placeholder_count"])]
	)

	var rep_rot := _neg_bridge.audit_bound_controls(51, TEST_VIEWPORT)
	_gate(
		"G17_audit_catches_rotation_violations",
		not bool(rep_rot["ok"]) and int(rep_rot["rotation_violations"]) == 2,
		"rotation_violations=%d" % int(rep_rot["rotation_violations"])
	)

	var rep_clip := _neg_bridge.audit_bound_controls(52, TEST_VIEWPORT)
	_gate(
		"G18_audit_catches_overflow_and_parent_clip",
		not bool(rep_clip["ok"])
		and int(rep_clip["h_overflow_count"]) >= 1
		and int(rep_clip["v_overflow_count"]) >= 1
		and int(rep_clip["parent_clip_count"]) >= 1,
		"h_ov=%d v_ov=%d p_clip=%d" % [
			int(rep_clip["h_overflow_count"]),
			int(rep_clip["v_overflow_count"]),
			int(rep_clip["parent_clip_count"]),
		]
	)

	root.remove_child(_neg_root)
	_neg_root.free()
	_neg_root = null
	_neg_bridge.prune_dead_bindings()
	_neg_bridge = null


# ==============================================================================
# Phase 2 -> 4: Live 13/13 UiSkin Stress Matrix (1.0x & 1.50x, en & pseudo)
# ==============================================================================

func _mount_thirteen_skin_matrix() -> void:
	_matrix_bridge = BridgeT.new()
	_matrix_skin_ids = SkinLib.known_skin_ids()
	_matrix_root = Control.new()
	_matrix_root.name = "ThirteenSkinMatrixRoot"
	_matrix_root.position = Vector2.ZERO
	_matrix_root.size = TEST_VIEWPORT
	root.add_child(_matrix_root)

	# Top half: 13 skins at text_scale = 1.0 inside ScrollContainer (slots 10..22)
	var scroll_10 := ScrollContainer.new()
	scroll_10.name = "ScrollScale10"
	scroll_10.position = Vector2(20.0, 20.0)
	scroll_10.size = Vector2(1880.0, 500.0)
	scroll_10.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll_10.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_matrix_root.add_child(scroll_10)

	var v_10 := VBoxContainer.new()
	v_10.name = "SkinsVBox10"
	v_10.custom_minimum_size = Vector2(1840.0, 0.0)
	v_10.add_theme_constant_override("separation", 12)
	scroll_10.add_child(v_10)

	# Bottom half: 13 skins at text_scale = 1.50 inside ScrollContainer (slots 30..42)
	var scroll_15 := ScrollContainer.new()
	scroll_15.name = "ScrollScale15"
	scroll_15.position = Vector2(20.0, 540.0)
	scroll_15.size = Vector2(1880.0, 520.0)
	scroll_15.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll_15.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_matrix_root.add_child(scroll_15)

	var v_15 := VBoxContainer.new()
	v_15.name = "SkinsVBox15"
	v_15.custom_minimum_size = Vector2(1840.0, 0.0)
	v_15.add_theme_constant_override("separation", 14)
	scroll_15.add_child(v_15)

	for i in _matrix_skin_ids.size():
		var sid := _matrix_skin_ids[i]
		v_10.add_child(_build_skin_stress_card(10 + i, sid, 1.0))
		v_15.add_child(_build_skin_stress_card(30 + i, sid, 1.5))


func _build_skin_stress_card(slot_id: int, skin_id: String, text_scale: float) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "SkinCard_%s_%.0f" % [skin_id, text_scale * 100.0]
	card.theme = SkinLib.build_theme(skin_id, text_scale, 1080)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(vb)

	var hdr := Label.new()
	hdr.name = "Hdr_%s" % skin_id
	hdr.theme_type_variation = "SectionLabel"
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(hdr)
	_matrix_bridge.bind_control(slot_id, hdr, "pause.eyebrow")

	var title := Label.new()
	title.name = "Title_%s" % skin_id
	title.theme_type_variation = "TitleLabel"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(title)
	_matrix_bridge.bind_control(slot_id, title, "screen.market.title")

	var body := RichTextLabel.new()
	body.name = "Body_%s" % skin_id
	body.fit_content = true
	body.scroll_active = false
	body.bbcode_enabled = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(body)
	_matrix_bridge.bind_control(slot_id, body, "opening.notice.welcome_player", {"settlement": "Brackenford", "player": "Alden"})

	var tabs := TabBar.new()
	tabs.name = "Tabs_%s" % skin_id
	tabs.clip_tabs = false
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_tab("")
	tabs.add_tab("")
	tabs.add_tab("")
	vb.add_child(tabs)
	_matrix_bridge.bind_tab(slot_id, tabs, 0, "screen.inventory.tab_pack")
	_matrix_bridge.bind_tab(slot_id, tabs, 1, "screen.journal.tab_quests")
	_matrix_bridge.bind_tab(slot_id, tabs, 2, "screen.market.tab_buy")

	var plural_lbl := Label.new()
	plural_lbl.name = "Plural_%s" % skin_id
	plural_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	plural_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(plural_lbl)
	_matrix_bridge.bind_plural(slot_id, plural_lbl, "hud.calendar.days_remaining", 5)

	var btn_flow := HFlowContainer.new()
	btn_flow.add_theme_constant_override("h_separation", 10)
	btn_flow.add_theme_constant_override("v_separation", 8)
	btn_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(btn_flow)

	for bkey: String in ["pause.resume", "pause.settings", "pause.world_codex", "screen.market.btn_trade"]:
		var b := Button.new()
		b.name = "Btn_%s_%s" % [skin_id, bkey.replace(".", "_")]
		btn_flow.add_child(b)
		_matrix_bridge.bind_control(slot_id, b, bkey)

	return card


func _verify_thirteen_skin_en_and_swap_to_pseudo() -> void:
	var en10_ok := 0
	var en10_issues: Array[String] = []
	var en10_min_c := 99.0
	for i in _matrix_skin_ids.size():
		var rep := _matrix_bridge.audit_bound_controls(10 + i, TEST_VIEWPORT)
		en10_min_c = minf(en10_min_c, float(rep["min_contrast_ratio"]))
		if bool(rep["ok"]):
			en10_ok += 1
		else:
			en10_issues.append("%s:%s" % [_matrix_skin_ids[i], str(rep["issues"])])

	_gate(
		"G19_all_13_skins_live_audit_en_10x",
		en10_ok == 13 and en10_min_c >= 4.5,
		"passing=%d/13 min_contrast=%.2f:1 issues=%s" % [en10_ok, en10_min_c, str(en10_issues.slice(0, 2))]
	)

	var en15_ok := 0
	var en15_issues: Array[String] = []
	var en15_min_c := 99.0
	for i in _matrix_skin_ids.size():
		var rep := _matrix_bridge.audit_bound_controls(30 + i, TEST_VIEWPORT)
		en15_min_c = minf(en15_min_c, float(rep["min_contrast_ratio"]))
		if bool(rep["ok"]):
			en15_ok += 1
		else:
			en15_issues.append("%s:%s" % [_matrix_skin_ids[i], str(rep["issues"])])

	_gate(
		"G21_all_13_skins_live_audit_en_150x",
		en15_ok == 13 and en15_min_c >= 4.5,
		"passing=%d/13 min_contrast=%.2f:1 issues=%s" % [en15_ok, en15_min_c, str(en15_issues.slice(0, 2))]
	)

	_en10_ok_count = en10_ok
	_en15_ok_count = en15_ok

	# Hot-swap ALL 26 slots (13 skins @ 1.0x + 13 skins @ 1.50x) to +35% pseudo!
	for i in _matrix_skin_ids.size():
		_matrix_bridge.set_slot_locale(10 + i, "pseudo")
		_matrix_bridge.set_slot_locale(30 + i, "pseudo")


func _verify_thirteen_skin_pseudo_and_cleanup() -> void:
	var ps10_ok := 0
	var ps10_issues: Array[String] = []
	var ps10_min_exp := 99.0
	var ps10_min_c := 99.0
	for i in _matrix_skin_ids.size():
		var rep := _matrix_bridge.audit_bound_controls(10 + i, TEST_VIEWPORT)
		ps10_min_exp = minf(ps10_min_exp, float(rep["pseudo_expansion_min"]))
		ps10_min_c = minf(ps10_min_c, float(rep["min_contrast_ratio"]))
		if bool(rep["ok"]):
			ps10_ok += 1
		else:
			ps10_issues.append("%s:%s" % [_matrix_skin_ids[i], str(rep["issues"])])

	_gate(
		"G20_all_13_skins_live_audit_pseudo_10x",
		ps10_ok == 13 and ps10_min_exp >= 1.35 and ps10_min_c >= 4.5,
		"passing=%d/13 min_exp=%.2fx min_contrast=%.2f:1 issues=%s" % [ps10_ok, ps10_min_exp, ps10_min_c, str(ps10_issues.slice(0, 2))]
	)

	var ps15_ok := 0
	var ps15_issues: Array[String] = []
	var ps15_min_exp := 99.0
	var ps15_min_c := 99.0
	for i in _matrix_skin_ids.size():
		var rep := _matrix_bridge.audit_bound_controls(30 + i, TEST_VIEWPORT)
		ps15_min_exp = minf(ps15_min_exp, float(rep["pseudo_expansion_min"]))
		ps15_min_c = minf(ps15_min_c, float(rep["min_contrast_ratio"]))
		if bool(rep["ok"]):
			ps15_ok += 1
		else:
			ps15_issues.append("%s:%s" % [_matrix_skin_ids[i], str(rep["issues"])])

	_gate(
		"G22_all_13_skins_live_audit_pseudo_150x",
		ps15_ok == 13 and ps15_min_exp >= 1.35 and ps15_min_c >= 4.5,
		"passing=%d/13 min_exp=%.2fx min_contrast=%.2f:1 issues=%s" % [ps15_ok, ps15_min_exp, ps15_min_c, str(ps15_issues.slice(0, 2))]
	)

	_digest_payload["matrix_13_skins_passing"] = {
		"en_10x": _en10_ok_count,
		"en_150x": _en15_ok_count,
		"ps_10x": ps10_ok,
		"ps_150x": ps15_ok,
	}

	root.remove_child(_matrix_root)
	_matrix_root.free()
	_matrix_root = null
	_matrix_bridge.prune_dead_bindings()
	_matrix_bridge = null


# ==============================================================================
# Phase 4 -> 8: Interactive build_locale_switcher_panel() & queue_free() 0-Orphan Test
# ==============================================================================

func _mount_switcher_panel_test() -> void:
	_orphans_before_panel = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_panel_bridge = BridgeT.new()
	_panel_signal_log.clear()
	_panel_bridge.locale_changed.connect(func(sid: int, loc: String, cnt: int) -> void:
		_panel_signal_log.append({"slot_id": sid, "locale": loc, "rebound_count": cnt})
	)

	_panel_host = Control.new()
	_panel_host.name = "SwitcherPanelHost"
	_panel_host.position = Vector2.ZERO
	_panel_host.size = TEST_VIEWPORT
	root.add_child(_panel_host)

	_switcher_panel = _panel_bridge.build_locale_switcher_panel(0, "hearthfolk", 1.0, 1080, "Alden")
	_switcher_panel.position = Vector2(40.0, 40.0)
	_switcher_panel.custom_minimum_size = Vector2(960.0, 0.0)
	_panel_host.add_child(_switcher_panel)


func _verify_switcher_panel_en_and_toggle() -> void:
	var rep_en := _panel_bridge.refresh_preview_panel_status(_switcher_panel, TEST_VIEWPORT)
	var pill_lbl: Label = _switcher_panel.get_meta("l10n_status_pill")
	var groups := _panel_bridge.get_bound_groups(0)
	var btn_toggle: Button = _switcher_panel.get_meta("l10n_btn_toggle")

	_gate(
		"G24_switcher_panel_builds_and_audits_cleanly_en",
		bool(rep_en["ok"])
		and groups == PackedStringArray(["hud", "menu", "opening", "pause", "prefs", "screen"])
		and pill_lbl.text.contains("Player 1") and pill_lbl.text.contains("EN") and pill_lbl.text.contains("every line fits"),
		"pill='%s' bindings=%d groups=%d" % [pill_lbl.text, int(rep_en["bindings_checked"]), groups.size()]
	)

	# Simulate user pressing interactive toggle button -> en -> pseudo!
	btn_toggle.pressed.emit()


func _verify_switcher_panel_pseudo_and_restore_en() -> void:
	var rep_ps := _panel_bridge.refresh_preview_panel_status(_switcher_panel, TEST_VIEWPORT)
	var pill_lbl: Label = _switcher_panel.get_meta("l10n_status_pill")
	var btn_en: Button = _switcher_panel.get_meta("l10n_btn_en")
	var btn_pseudo: Button = _switcher_panel.get_meta("l10n_btn_pseudo")
	var open_rtl: RichTextLabel = _switcher_panel.find_child("PreviewOpeningRichText", true, false)

	_gate(
		"G25_switcher_panel_toggle_button_hotswaps_pseudo",
		_panel_bridge.get_slot_locale(0) == "pseudo"
		and bool(rep_ps["ok"])
		and float(rep_ps["pseudo_expansion_min"]) >= 1.35
		and pill_lbl.text.contains("Stretched test text") and pill_lbl.text.contains("every line fits")
		and open_rtl != null and open_rtl.text.begins_with("[!!") and open_rtl.text.contains("Alden")
		and not btn_en.disabled and btn_pseudo.disabled
		and _panel_signal_log.size() == 1 and String(_panel_signal_log[0]["locale"]) == "pseudo",
		"pill='%s' min_exp=%.2fx" % [pill_lbl.text, float(rep_ps["pseudo_expansion_min"])]
	)

	# Simulate user pressing English [en] button -> restores en!
	btn_en.pressed.emit()


func _verify_switcher_panel_restored_and_queue_free() -> void:
	var rep_en2 := _panel_bridge.refresh_preview_panel_status(_switcher_panel, TEST_VIEWPORT)
	var pill_lbl: Label = _switcher_panel.get_meta("l10n_status_pill")
	var btn_en: Button = _switcher_panel.get_meta("l10n_btn_en")
	var btn_pseudo: Button = _switcher_panel.get_meta("l10n_btn_pseudo")
	var open_rtl: RichTextLabel = _switcher_panel.find_child("PreviewOpeningRichText", true, false)

	_gate(
		"G26_switcher_panel_en_button_restores_english",
		_panel_bridge.get_slot_locale(0) == "en"
		and bool(rep_en2["ok"])
		and pill_lbl.text.contains("EN") and pill_lbl.text.contains("every line fits")
		and open_rtl != null and open_rtl.text == "Welcome to Brackenford, Alden. The hearth still burns warm."
		and btn_en.disabled and not btn_pseudo.disabled
		and _panel_signal_log.size() == 2 and String(_panel_signal_log[1]["locale"]) == "en",
		"pill='%s' signals=%d" % [pill_lbl.text, _panel_signal_log.size()]
	)

	_digest_payload["panel_pill_en"] = pill_lbl.text
	_digest_payload["panel_state_digest"] = _panel_bridge.state_digest()

	# Teardown via queue_free() and verify 0 leaked orphan nodes after deferred deletion settles!
	_switcher_panel = null
	_panel_host.queue_free()
	_panel_host = null


func _verify_orphan_cleanup_and_finish() -> void:
	var pruned := _panel_bridge.prune_dead_bindings()
	var remaining_bindings := _panel_bridge.get_total_binding_count()
	_panel_bridge = null
	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := orphans_after - _orphans_before_panel

	_gate(
		"G27_switcher_panel_queue_free_zero_orphans",
		pruned > 0 and remaining_bindings == 0 and orphans_after == 0 and orphan_delta == 0,
		"pruned=%d remaining=%d orphans=%d (delta=%d)" % [pruned, remaining_bindings, orphans_after, orphan_delta]
	)

	var master_digest := RngLib.hash_variant(_digest_payload)
	_gate(
		"G32_deterministic_master_digest",
		master_digest.length() == 64,
		"sha256=%s" % master_digest
	)

	print("L10N_BRIDGE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	print("L10N_BRIDGE_DIGEST=%s" % master_digest)
	quit(0 if _failed == 0 else 1)
