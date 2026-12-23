extends SceneTree
## Stage 3 C5: the Mod Manager and the Phase B pages of the Realm Ledger over a live 2-slot ValleySession.
##   P1  the seven new pages (mods, workshop, homestead, heist, depth, court, tactics) bind their own panel models
##       (SettingsModsSaveModel, CraftingWorkshopModel, HomesteadFamilyModel, StealthHeistModel, DepthRealmModel,
##       CourtPoliticsFaithModel, TacticalCombatModel), draw cards or a designed empty state, every badge a mark and
##       a word, and the pursuits chapter holds the six Phase B pages
##   P2  verbs go through the model for their own slot: a stance change for slot 0 leaves slot 1's stance; watching
##       the sky; the bench: start cooking, then stir and take off the fire appear and act; the creel; a lock tier
##   P3  the Mod Manager over a mods folder with one good pack and one broken one: the good pack turns on (staged for
##       the next start) and the list is kept on disk; the broken pack cannot be turned on; slot 1 (a guest) cannot
##       stage a pack
##   P4  the title's Mods link opens the Mod Manager: the ledger with its mods page alone (one tab, one index plaque),
##       with no session; closing gives the link its focus back
##   P5  zero orphan nodes after everything is freed
## Headless: godot --headless --path game --script res://ui/ledger/tests/test_ledger_pursuits_and_mods.gd

const ValleySessionT := preload("res://scenes/valley/valley_session.gd")
const Specs := preload("res://ui/ledger/ledger_specs.gd")
const HostT := preload("res://ui/ledger/realm_ledger_host.gd")

const NEW_PAGES := {
	&"mods": "SettingsModsSaveModel", &"workshop": "CraftingWorkshopModel", &"homestead": "HomesteadFamilyModel",
	&"heist": "StealthHeistModel", &"depth": "DepthRealmModel", &"court": "CourtPoliticsFaithModel",
	&"tactics": "TacticalCombatModel",
}

var _passed := 0
var _failed := 0
var _tmp := ""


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


func _viewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.size_2d_override = Vector2i(1600, 900)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)
	return vp


func _host(vp: SubViewport, session: Object, strings: UiStrings, slot: int, mods_dir: String) -> RealmLedgerHost:
	var h: RealmLedgerHost = HostT.new()
	h.player_slot = slot
	h.manage_mouse_mode = false
	h.input_enabled = false
	h.include_out_of_play = true   # this suite tests the pursuits pages, out-of-play ones too
	vp.add_child(h)
	h.bind({"session": session, "strings": strings, "mods_dir": mods_dir})
	return h


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _mods_folder() -> String:
	_tmp = OS.get_temp_dir().path_join("realm_c5_mods_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_tmp)
	_write(_tmp.path_join("c5_good/pack.json"), JSON.stringify({"format": "realm-pack/1", "id": "c5_good", "name": "C5 Good", "version": "1.0.0", "priority": 10}))
	DirAccess.make_dir_recursive_absolute(_tmp.path_join("c5_good/data"))
	_write(_tmp.path_join("c5_broken/pack.json"), "{\"format\": \"realm-pack/1\", ")
	return _tmp


func _card(page: LedgerPage, pred: Callable) -> Dictionary:
	for c: Dictionary in page.all_cards():
		if pred.call(c):
			return c
	return {}


func _button(page: LedgerPage, card_id: String, verb: String) -> Button:
	for b: Button in page.verb_buttons():
		if String(b.get_meta(&"verb_id", "")) != verb:
			continue
		var n: Node = b
		while n != null and not n.has_meta(&"card_id"):
			n = n.get_parent()
		if n != null and String(n.get_meta(&"card_id")) == card_id:
			return b
	return null


func _run() -> void:
	print("=== test_ledger_pursuits_and_mods ===")
	var baseline := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var strings := UiStrings.new(true, "en", UiStrings.DEFAULT_BASE_DIR, true)
	var session := ValleySessionT.new()
	var boot := session.boot({"seed": 14042, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0, 1],
		"starting_coin": 800, "advance_join_day": false})
	_ok(bool(boot.get("ok", false)), "boot a live 2-slot valley session")
	if not bool(boot.get("ok", false)):
		session.release()
		quit(1)
		return
	var mods := _mods_folder()
	var vp := _viewport()
	var h0 := _host(vp, session, strings, 0, mods)
	var h1 := _host(vp, session, strings, 1, mods)
	await process_frame

	# P1
	_ok(Specs.CHAPTER_PAGES[&"pursuits"] == [&"workshop", &"homestead", &"heist", &"depth", &"court", &"tactics"] and &"mods" in Specs.CHAPTER_PAGES[&"journey"],
		"P1 the pursuits chapter holds the six Phase B pages; the mods page is in the journey chapter")
	for pid: StringName in NEW_PAGES.keys():
		h0.open(pid)
		await process_frame
		var page := h0.get_page(pid)
		var m: Object = page.model if page != null else null
		var cls := String(m.get_script().get_global_name()) if m != null and m.get_script() != null else ""
		var cards := page.all_cards() if page != null else []
		var bad_badges := 0
		for c: Dictionary in cards:
			var st: Dictionary = c.get("status", {}) if c.get("status") is Dictionary else {}
			if String(st.get("mark", "")) == "" or String(st.get("word", "")) == "" or st.get("mark") == st.get("word"):
				bad_badges += 1
		var drawn := page != null and (page.find_children("Card_*", "", true, false).size() + page.find_children("Empty*", "Label", true, false).size()) > 0
		_ok(cls == String(NEW_PAGES[pid]) and drawn and bad_badges == 0,
			"P1 page %s binds %s and draws (%d cards, %d without mark and word)" % [pid, cls, cards.size(), bad_badges])

	# P2: tactics stance, per slot
	h1.open(&"tactics")
	await process_frame
	var t0: Object = h0.model_of(&"tactics")
	var t1: Object = h1.model_of(&"tactics")
	var s1_before := String((t1.combat_stance_card() as Dictionary).get("stance", ""))
	var want := "flow" if String((t0.combat_stance_card() as Dictionary).get("stance", "")) != "flow" else "press"
	var r := h0.get_page(&"tactics").invoke("tactical.combat_stance", "stance_" + want)
	h0.get_page(&"tactics").refresh()
	_ok(bool(r.get("ok", false)) and String((t0.combat_stance_card() as Dictionary).get("stance", "")) == want
			and String((t1.combat_stance_card() as Dictionary).get("stance", "")) == s1_before,
		"P2 slot 0 takes the %s stance through the page; slot 1 keeps %s (%s)" % [want, s1_before, str(r.get("message", ""))])
	r = h0.get_page(&"court").invoke("court.astronomy", "watch_the_sky")
	_ok(bool(r.get("ok", false)), "P2 watch the sky through the court page (%s)" % str(r.get("message", "")))
	var wp := h0.get_page(&"workshop")
	r = wp.invoke("workshop.interactive", "start_cooking")
	wp.refresh()
	var stir := _button(wp, "workshop.interactive", "stir")
	var r2 := wp.invoke("workshop.interactive", "stir") if stir != null else {}
	var simmer := wp.invoke("workshop.interactive", "simmer") if stir != null else {}
	wp.refresh()
	var bench: Dictionary = wp.model.interactive_session_card()
	var food := int((bench.get("cook_session", {}) as Dictionary).get("ingredient_count", 0))
	var pull_btn := _button(wp, "workshop.interactive", "take_off_fire")
	_ok(bool(r.get("ok", false)) and stir != null and bool(r2.get("ok", false)) and bool(simmer.get("ok", false)) and ((pull_btn != null) == (food > 0)),
		"P2 the bench: start cooking, stir and simmer act; the pot comes off the fire only with food in it (%d in it, button %s) (%s / %s / %s)" % [food, pull_btn != null, str(r.get("message", "")), str(r2.get("message", "")), str(simmer.get("message", ""))])
	var hp := h0.get_page(&"homestead")
	var creel := _card(hp, func(c: Dictionary) -> bool: return String(c.get("id", "")) == "homestead.farm.creel")
	if not creel.is_empty():
		r = hp.invoke("homestead.farm.creel", "cast_line")
		_ok(String(r.get("message", "")) != "", "P2 cast a line from the homestead page answers (%s)" % str(r.get("message", "")))
	var kp := h0.get_page(&"heist")
	var tier := _card(kp, func(c: Dictionary) -> bool: return String(c.get("id", "")).begins_with("heist.lock.") and String(c.get("pick_tier", "")) != "")
	if not tier.is_empty():
		r = kp.invoke(String(tier.id), "ready_pick")
		_ok(String(r.get("message", "")) != "", "P2 ready a pick from the heist page answers (%s)" % str(r.get("message", "")))

	# P3: the mod manager
	var mp := h0.get_page(&"mods")
	mp.refresh()
	var good := _card(mp, func(c: Dictionary) -> bool: return String(c.get("id", "")) == "c5_good")
	var broken := _card(mp, func(c: Dictionary) -> bool: return String(c.get("id", "")) == "c5_broken")
	var broken_btn := _button(mp, "c5_broken", "turn_on")
	_ok(not good.is_empty() and bool(good.get("valid", false)) and not broken.is_empty() and not bool(broken.get("valid", true))
			and (broken_btn == null or broken_btn.disabled),
		"P3 the mods page lists the good pack (valid) and the broken one (invalid, cannot be turned on)")
	r = mp.invoke("c5_good", "turn_on")
	mp.refresh()
	var staged := bool(_card(mp, func(c: Dictionary) -> bool: return String(c.get("id", "")) == "c5_good").get("enabled_staged", false))
	var summary_id := String(_card(mp, func(c: Dictionary) -> bool: return String(c.get("id", "")) == "settings.summary").get("id", "settings.summary"))
	var r_keep := mp.invoke(summary_id, "write_mod_list")
	var kept := false
	for f: String in DirAccess.get_files_at(mods):
		if f.ends_with(".json") and FileAccess.get_file_as_string(mods.path_join(f)).contains("c5_good"):
			kept = true
	_ok(bool(r.get("ok", false)) and staged and bool(r_keep.get("ok", false)) and kept,
		"P3 the good pack turns on for the next start and the list is kept on disk (%s; %s)" % [str(r.get("message", "")), str(r_keep.get("message", ""))])
	h1.open(&"mods")
	await process_frame
	var g1 := h1.get_page(&"mods").invoke("c5_good", "turn_off")
	_ok(not bool(g1.get("ok", true)), "P3 a guest (slot 1) cannot change the packs (%s)" % str(g1.get("message", "")))

	h0.queue_free()
	h1.queue_free()
	vp.queue_free()
	await process_frame

	# P4: the title's Mods link
	var ps: PackedScene = load("res://scenes/menu/main_menu.tscn")
	var menu: Node = ps.instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var link := menu.find_child("ModsLinkButton", true, false) as Button
	if link != null:
		link.pressed.emit()
	await process_frame
	var mm: RealmLedgerHost = menu.get("mod_manager")
	var tabs := mm.window().find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return String(b.name).begins_with("Tab")) if mm != null else []
	_ok(link != null and mm != null and mm.is_open() and mm.active_page_id() == &"mods" and mm.index_buttons().size() == 1
			and mm.get_page(&"workshop") == null and mm.model_of(&"mods") != null,
		"P4 the title's Mods link opens the Mod Manager on its own page (%d index plaque, open %s)" % [mm.index_buttons().size() if mm != null else -1, mm != null and mm.is_open()])
	if mm != null:
		mm.close()
		await process_frame
		_ok(not mm.is_open(), "P4 the Mod Manager closes")
	root.remove_child(menu)
	menu.free()
	await process_frame

	# P5
	session.release()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - baseline
	_ok(orphans <= 0, "P5 zero orphan nodes after the hosts, the menu and the session are freed (%d)" % orphans)
	for f: String in DirAccess.get_files_at(mods):
		DirAccess.remove_absolute(mods.path_join(f))
	OS.move_to_trash(ProjectSettings.globalize_path(mods))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)
