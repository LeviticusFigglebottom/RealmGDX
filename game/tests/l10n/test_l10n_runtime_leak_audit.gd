extends SceneTree
## B9 localisation completeness, runtime half: no string-table key leaks to the player in a live session, including
## keys built at run time from ids (the "directive.kind.declare_war:<id>" class of bug that l10n_lint cannot see).
##
##   R1  a live 2-slot ValleySession (fantasy) and the same in the second theme (prehistoric): every Realm Ledger page
##       of both slots opens, and no visible control and no shown model field holds "[missing:" or a bare key
##   R2  the dynamic ids are exercised: the realm-decree cards include per-target decrees ("<kind>:<id>"), and the
##       ledger's page and chapter titles are built from ids
##   R3  UiStrings recorded zero missing keys over the whole walk (dev mode on)
##   R4  planted faults: a label with a "[missing:" sentinel, a bare key as the release fallback, a model card whose
##       words came from a key built with an id, and a shown model field holding a bare key are each caught; plain
##       words, file names and numbers are not
## Headless: godot --headless --path game --script res://tests/l10n/test_l10n_runtime_leak_audit.gd   (exit = failures)

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const HostT := preload("res://ui/ledger/realm_ledger_host.gd")
const Audit := preload("res://polish/l10n_leak_audit.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  PASS: %s" % msg)
	else:
		_failed += 1
		print("  FAIL: %s" % msg)


func _run() -> void:
	print("=== test_l10n_runtime_leak_audit ===")
	var strings := UiStrings.new(true, "en", UiStrings.DEFAULT_BASE_DIR, true)
	var audit := Audit.new(strings)
	_ok(audit.namespaces.size() >= 5, "the audit knows the string table's key namespaces (%d)" % audit.namespaces.size())
	_planted(strings, audit)
	strings.clear_diagnostics()
	for theme: String in ["fantasy", "prehistoric"]:
		await _walk(theme, strings, audit)
	var missing := strings.get_missing_keys()
	_ok(missing.is_empty(), "R3 UiStrings recorded no missing key over the walk (%s)" % str(missing))
	print("L10N_RUNTIME_LEAK_AUDIT_SUMMARY: passed=%d failed=%d accessed_keys=%d" % [_passed, _failed, strings.get_accessed_keys().size()])
	quit(_failed)


func _planted(strings: UiStrings, audit: Object) -> void:
	var box := VBoxContainer.new()
	var a := Label.new()
	a.text = strings.tr_key("directive.kind.declare_war:17")       # dev mode: the sentinel
	box.add_child(a)
	var b := Button.new()
	b.text = "directive.kind.declare_war:17"                       # release fallback: the bare key
	box.add_child(b)
	var ok_lbl := Label.new()
	ok_lbl.text = "Declare war on Ashford. save_1.rlmsav 3.5 e.g. 12.04"
	box.add_child(ok_lbl)
	root.add_child(box)
	var f: Array = audit.scan_tree(box, "planted")
	var kinds := {}
	for x: Dictionary in f:
		kinds[String(x["kind"])] = int(kinds.get(String(x["kind"]), 0)) + 1
	_ok(int(kinds.get("missing", 0)) == 1 and int(kinds.get("raw_key", 0)) == 1 and f.size() == 2,
		"R4 planted: the sentinel and the bare key are caught, plain words are not (%s)" % Audit.summary(f))
	box.queue_free()
	# A model card built from a key with an id in it (the declare_war bug, before its fix).
	var m := UiPanelModel.new(0, strings)
	var bad := m.card("directive.declare_war:17", m.t("directive.kind.%s" % "declare_war:17"), [], m.status("ready"), true)
	var fv: Array = audit.scan_view([bad], "planted_card")
	_ok(fv.size() == 1 and String((fv[0] as Dictionary)["kind"]) == "missing",
		"R4 planted: a card titled from an id-built key is caught (%s)" % Audit.summary(fv))
	var fr: Array = audit.scan_view({"lines": ["ledger.page.nowhere.title"], "id": "panel.civic.x"}, "planted_view")
	_ok(fr.size() == 1, "R4 planted: a bare key in a shown field is caught, an id field is not (%s)" % Audit.summary(fr))
	_ok(strings.get_missing_keys().has("directive.kind.declare_war:17"), "R4 planted: UiStrings records the id-built key as missing")


func _walk(theme: String, strings: UiStrings, audit: Object) -> void:
	var session := ValleySessionT.new()
	var boot := session.boot({"seed": 14042, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0, 1],
		"starting_coin": 800, "advance_join_day": false, "theme_id": theme})
	_ok(bool(boot.get("ok", false)), "R1 [%s] boot a live 2-slot valley session" % theme)
	if not bool(boot.get("ok", false)):
		session.release()
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.size_2d_override = Vector2i(1600, 900)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	var dynamic_cards := 0
	var pages := 0
	for slot: int in [0, 1]:
		var host: RealmLedgerHost = HostT.new()
		host.player_slot = slot
		host.manage_mouse_mode = false
		host.input_enabled = false
		vp.add_child(host)
		host.bind({"session": session, "strings": strings})
		await process_frame
		var findings: Array = []
		for pid: StringName in Specs.page_ids():
			host.open(pid)
			await process_frame
			var page := host.get_page(pid)
			if page == null:
				findings.append({"kind": "no_page", "where": String(pid), "text": ""})
				continue
			pages += 1
			findings.append_array(audit.scan_tree(host, "%s/s%d/%s" % [theme, slot, pid]))
			var cards: Array = page.all_cards()
			findings.append_array(audit.scan_view(cards, "%s/s%d/%s.cards" % [theme, slot, pid]))
			for c_v: Variant in cards:
				if c_v is Dictionary and String((c_v as Dictionary).get("id", "")).find(":") > 0:
					dynamic_cards += 1
		_ok(findings.is_empty(), "R1 [%s] slot %d: %d ledger pages, no key leaks (%s)" % [theme, slot, Specs.page_ids().size(), Audit.summary(findings)])
		host.close()
		host.queue_free()
		await process_frame
	_ok(pages == 2 * Specs.page_ids().size(), "R2 [%s] every ledger page built for both slots (%d)" % [theme, pages])
	_ok(dynamic_cards > 0, "R2 [%s] cards with run-time ids were shown and read (%d)" % [theme, dynamic_cards])
	vp.queue_free()
	session.release()
	await process_frame
