extends SceneTree
## B5 / M10: the second theme from Title to the walked world, by the player's own commands (docs/cloud/t/REACH_THEME.md).
##   J1  New Journey's "Setting" row lists the data theme (discovered from data/themes/<id>/theme.json, no theme named
##       in code); pressing its button chooses it; Begin opens the walked valley under it (session, GameSession and
##       ThemeData agree)
##   J2  its words: the Chronicle's tag labels and the board's quests carry the theme's text (quests/text_kinds.json
##       over_default layer, chronicle/tags.json), not the default theme's
##   J3  its buildings: the theme's world_sites stand in the valley, at least three of them the theme's own building
##       types (types the default theme does not have), each built with voxels, on clear ground and apart
##   J4  its world operation: the barter ring was built by `post_ring`, an op the theme declares as data
##       (structures/ops.json), registered as data-defined and run with voxels written
##   J5  barter: walking up to the ring the interact key offers the keeper's words; pressing it opens the card; the
##       card's first open button trades goods for goods at the live Chronicle's worth: whole goods move, no currency
##       is exchanged, the purse and the Chronicle are untouched
##   J6  its quest: at the bone lodge the interact key opens the keeper's card; its button takes the clan's work into
##       the journal, titled in the theme's words (its own work, quests/work.json)
##   J7  a quick save keeps the theme and the bartered goods; a fresh session loading it gets both back
##   J8  the default theme ships no world_sites, exchange rule, town words or cast: nothing of this applies to it
##   J9  the valley's market under the theme's barter rule: the stall card's button buys with goods, a sale pays goods;
##       the coin purse does not move
##   J10 its people: the valley cast renamed by the theme's people/names.json, kin named by its name rules
##   J11 its words: the dialogue grammar layered over the default's (greetings are the theme's); the default town's
##       board, which the theme's town.json does not list, is not offered where it stands (planted: with the list off it is)
##   godot --headless --path game --script res://themes/tests/test_b5_second_theme_journey.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LAUNCHER_SCENE := "res://scenes/launcher.tscn"

var _tmp_root := ""


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _walk_to(v: LivingValley, s: Dictionary) -> void:
	# Stands the player a step outside the keeper's spot, facing it (test placement; the key and buttons are the player's).
	var c: Vector3 = (v.get_node(ThemeSites.NODE_NAME) as ThemeSites).spot_of(s)
	var away := Vector3(c.x - s.pos.x, 0.0, c.z - s.pos.z)
	away = away.normalized() if away.length() > 0.5 else Vector3(0.0, 0.0, 1.0)
	var at := c + away * 1.2
	at.y = v.world.ground_y_at(at.x, at.z) + 0.1
	v.player_actor.global_position = at
	v.player_actor.face_yaw = atan2(-away.x, -away.z)
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(2)


func _go() -> void:
	var u = U.new("b5_second_theme_journey")
	_tmp_root = OS.get_user_data_dir().path_join("b5_second_theme_journey")
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_tmp_root.path_join("prefs"))
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if id != ThemeData.DEFAULT_ID and ThemeData.normalize(id) == id:
			var specs_doc: Variant = DataRoot.load_json("themes/%s/structures/world_sites.json" % id)
			if specs_doc is Dictionary:
				theme_id = id
				break
	u.check(theme_id != "", "a data theme with its own world sites ships (data/themes/<id>/)", ThemeRegistry.data_theme_ids())
	var theme_types: Dictionary = (((DataRoot.load_json(ThemeRegistry.data_manifest_rel(theme_id)) as Dictionary).get("structures", {}) as Dictionary).get("types", {}) as Dictionary)
	var default_types: Variant = DataRoot.load_json("themes/%s/structures/types.json" % ThemeData.DEFAULT_ID)

	# J1: Title -> New Journey -> the Setting row -> Begin
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = _tmp_root.path_join("saves")
	launcher.prefs_dir = _tmp_root.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.start_new_game_flow(1)
	menu.set_wizard_step(MainMenu.STEP_REALM)
	await _frames(2)
	var btn := menu.find_child("ThemeSelectButton_%s" % theme_id, true, false) as Button
	u.check(btn != null and menu.registered_theme_ids().has(theme_id) and menu.registered_theme_ids()[0] == ThemeData.DEFAULT_ID,
		"J1: New Journey's Setting row offers the data theme '%s' (default first)" % theme_id, menu.registered_theme_ids())
	# Only a setting with a world of its own is offered; one without is registered (its saves load) and has no button.
	var worldless := menu.registered_theme_ids().filter(func(id: String) -> bool: return not ThemeRegistry.has_world(id))
	u.check(menu.offered_theme_ids().has(theme_id) and worldless.all(func(id: String) -> bool: return menu.find_child("ThemeSelectButton_%s" % id, true, false) == null),
		"J1: a registered setting without a world is not offered", [menu.registered_theme_ids(), worldless])
	var planted: Dictionary = menu.theme_registry.get_pack(theme_id).duplicate(true)
	planted["id"] = "t_nowhere"
	planted.erase("registry_sha256")
	var put := menu.theme_registry.register_pack(planted)
	menu._rebuild_wizard_step_body()
	u.check(bool(put.get("ok", false)) and menu.registered_theme_ids().has("t_nowhere") and menu.find_child("ThemeSelectButton_t_nowhere", true, false) == null
		and menu.find_child("ThemeSelectButton_%s" % theme_id, true, false) != null, "J1 planted: a theme put in without a world gets no button", put)
	menu.theme_registry.unregister_pack("t_nowhere")
	var kept: Dictionary = menu.theme_registry.get_pack(theme_id).duplicate(true)
	menu.theme_registry.unregister_pack(theme_id)
	menu._rebuild_wizard_step_body()
	u.check(menu.offered_theme_ids().size() == 1 and menu.find_child("SettingRow", true, false) == null, "J1: with one setting left the row is not shown", menu.offered_theme_ids())
	menu.theme_registry.register_pack(kept)
	menu._rebuild_wizard_step_body()
	btn = menu.find_child("ThemeSelectButton_%s" % theme_id, true, false) as Button
	if btn != null:
		btn.pressed.emit()
	u.check(menu.active_theme_id == theme_id and menu.schema_config.theme_id == theme_id and btn != null and btn.button_pressed,
		"J1: pressing its button chooses it", [menu.active_theme_id, menu.schema_config.theme_id])
	menu.select_preset("old_empire")
	menu.set_world_seed(9)
	menu.select_experience("")
	var launch: Dictionary = menu.launch_new_world()
	await _frames(6)
	for _i in 20:
		await physics_frame
	var v := launcher.active_world as LivingValley
	u.check(bool(launch.get("ok", false)) and v != null and v.session != null, "J1: Begin opens the walked valley", launch.get("error", ""))
	if v == null or v.session == null:
		quit(u.finish())
		return
	u.check(v.active_theme_id == theme_id and v.session.theme_id == theme_id and v.session.game_session.theme_id == theme_id
		and ThemeData.active_id() == theme_id, "J1: valley, session, GameSession and ThemeData are all '%s'" % theme_id)

	# J2: its words
	var tag := String(ChronicleFormat.parse_event_line("CROWN Hedda takes the staff of Belmere").get("tag_label", ""))
	var tag_doc: Variant = DataRoot.load_json("themes/%s/chronicle/tags.json" % theme_id)
	var want_tag := String(((tag_doc as Dictionary).get("labels", {}) as Dictionary).get("CROWN", "")) if tag_doc is Dictionary else ""
	u.check(tag != "" and tag == want_tag, "J2: the Chronicle's tag labels are the theme's (%s)" % tag, want_tag)
	var kinds: Dictionary = (DataRoot.load_json("themes/%s/quests/text_kinds.json" % theme_id) as Dictionary).get("quest_kinds", {})
	var theme_titles: Array = []
	for k: String in kinds:
		for t: Variant in (kinds[k] as Dictionary).get("title", []):
			theme_titles.append(String(t).get_slice("#", 0).strip_edges())
	var notices: Array = v.session.quest_board.notices(0)
	var themed := 0
	for n: Dictionary in notices:
		for pre: String in theme_titles:
			if pre != "" and String(n.title).begins_with(pre):
				themed += 1
				break
	u.check(not notices.is_empty() and themed > 0, "J2: the board's work is titled in the theme's words (%d of %d)" % [themed, notices.size()],
		notices.map(func(n: Dictionary) -> String: return String(n.title)))

	# J3: its buildings
	var ts := v.get_node_or_null(ThemeSites.NODE_NAME) as ThemeSites
	u.check(ts != null and bool(ts.build_report.get("ok", false)), "J3: the theme's places were built in the valley", ts.build_report if ts != null else {})
	if ts == null:
		quit(u.finish())
		return
	var own_types := {}
	var all_built := true
	# A place of the town plan itself (`stands_at`) was built with the town; the others are the theme's world_sites.
	# Of places that take turns on one ground (`when`) only those that stand now are looked at.
	var raised := ts.sites.filter(func(s: Dictionary) -> bool: return not (s.spec as Dictionary).has("stands_at"))
	var standing := raised.filter(func(s: Dictionary) -> bool: return bool(s.on))
	for s: Dictionary in raised:
		var tid := String(s.type)
		all_built = all_built and int(s.build.voxels_written) > 0 and theme_types.has(tid)
		var in_default := default_types is Dictionary and str((default_types as Dictionary).get("types", {})).contains("\"%s\"" % tid)
		if theme_types.has(tid) and not in_default:
			own_types[tid] = true
	var apart := true
	for i in standing.size():
		for j in range(i + 1, standing.size()):
			var a: Dictionary = standing[i]
			var b: Dictionary = standing[j]
			if Rect2(Vector2(a.pos.x, a.pos.z) - a.half, a.half * 2.0).intersects(Rect2(Vector2(b.pos.x, b.pos.z) - b.half, b.half * 2.0)):
				apart = false
	u.check(all_built and own_types.size() >= 3 and apart, "J3: %d places stand apart, built with voxels; %d are the theme's own building types %s" % [standing.size(), own_types.size(), str(own_types.keys())])
	var clear := true
	var land: ValleyLandscapeBuilder = v.world.landscape
	for s: Dictionary in standing:
		clear = clear and land._is_building_clear(s.pos.x, s.pos.z) and land._query_road_info(s.pos.x, s.pos.z).x > 0.0
	u.check(clear, "J3: every place is on clear ground, off the roads")

	# J4: its world operation
	var ring := ts.site("barter_ring")
	var post_rep := {}
	for rep: Dictionary in ring.get("build", {}).get("op_reports", []):
		if String(rep.get("op_id", "")) == "post_ring":
			post_rep = rep
	var ops_doc: Dictionary = DataRoot.load_json("themes/%s/structures/ops.json" % theme_id)
	u.check(not ring.is_empty() and (ring.ops_run as Array).has("post_ring") and bool(post_rep.get("data_defined", false))
		and int(post_rep.get("voxels_written", 0)) > 0 and (ops_doc.get("ops", {}) as Dictionary).has("post_ring"),
		"J4: the barter ring was built by the theme's data-defined op post_ring (%d voxels)" % int(post_rep.get("voxels_written", 0)))

	# J5: barter
	var ledger := ThemeSitesLedger.of(v.session)
	var carried0 := {}
	for row: Dictionary in (ledger.pack().get("goods", {}) as Dictionary).get("items", []):
		carried0[String(row.id)] = ledger.carried(0, String(row.id))
	var coin0 := int(v.session.surfaces.coin_of(0)) if v.session.surfaces != null else -1
	var hash0 := String(v.session.chronicle.call(&"state_hash"))
	await _walk_to(v, ring)
	var tgt := v.interact_target()
	var prompt := v.interact_prompt()
	u.check(String(tgt.get("kind", "")) == "theme_site" and String(tgt.get("ref", "")) == "barter_ring" and prompt.contains(String(ring.keeper)),
		"J5: at the ring the interact key offers: %s" % prompt, tgt)
	v.action_context_interact()
	await _frames(2)
	var card := ts.card()
	var b0: Button = null
	for i in 14:
		var b := card.choice_button_at(i) if card != null else null
		if b0 == null and b != null and not b.disabled and String(b.get_meta(&"choice_id", "")).begins_with("barter:"):
			b0 = b
	u.check(card != null and card.is_open() and b0 != null, "J5: the interact key opens the barter card with its trades")
	if b0 != null:
		b0.pressed.emit()
	await _frames(2)
	var res := ts.last_result
	var gid := String((res.get("given", {}) as Dictionary).get("id", ""))
	var rid := String((res.get("received", {}) as Dictionary).get("id", ""))
	var gave := float(carried0.get(gid, 0.0)) - ledger.carried(0, gid)
	var got_n := ledger.carried(0, rid) - float(carried0.get(rid, 0.0))
	var give1 := ledger.carried(0, "mammoth_hide")
	var coin1 := int(v.session.surfaces.coin_of(0)) if v.session.surfaces != null else -1
	u.check(bool(res.get("ok", false)) and gid != "" and rid != "" and gid != rid and gave >= 1.0 and got_n >= 1.0
		and is_equal_approx(gave, roundf(gave)) and is_equal_approx(got_n, roundf(got_n))
		and is_equal_approx(gave, float(res.given.qty)) and is_equal_approx(got_n, float(res.received.qty)) and float(res.get("currency_exchanged", -1.0)) == 0.0,
		"J5: the trade moved whole goods for whole goods (%.0f %s for %.0f %s), no currency" % [gave, gid, got_n, rid], res)
	u.check(coin0 == coin1 and String(v.session.chronicle.call(&"state_hash")) == hash0, "J5: the purse and the Chronicle are untouched by barter", [coin0, coin1])

	# J6: its quest
	card.dismiss()
	await _frames(1)
	var lodge := ts.site("bone_lodge")
	await _walk_to(v, lodge)
	var p2 := v.interact_prompt()
	v.action_context_interact()
	await _frames(2)
	var w0 := card.choice_button_at(0) if card.is_open() else null
	var before: int = v.session.quest_log.get_entries(0, "").size()
	if w0 != null:
		w0.pressed.emit()
	await _frames(2)
	var entries: Array = v.session.quest_log.get_entries(0, "")
	var got: Dictionary = entries.back() if entries.size() > before else {}
	var themed_title: bool = String(got.get("title", "")) != "" and (ThemeData.table("quests/work.json").get("works", []) as Array).any(func(w: Dictionary) -> bool: return String(w.title) == String(got.title))
	u.check(p2.contains(String(lodge.keeper)) and w0 != null and bool(ts.last_result.get("ok", false)) and not got.is_empty() and themed_title,
		"J6: at the lodge the keeper's button takes the clan's work into the journal: %s" % String(got.get("title", "")), ts.last_result)
	card.dismiss()

	# J9: the valley's own market follows the theme's exchange rule (ValleySurfaces.exchange): the stall card's button
	# buys with goods, a sale is paid in the theme's numeraire good; no coin moves on either side
	var sf: ValleySurfaces = v.session.surfaces
	var dp := v._deeds_presenter()
	var store: Object = v.session.deeds.ensure()
	var keeper: int = store.person_by_key(&"dain_copper")
	var pay_first: String = String((ThemeSitesLedger.exchange_rule().get("pays_with", [""]) as Array)[0])
	var coin_m0 := sf.coin_of(0)
	var grain0 := sf.goods_of(0, &"grain")
	var pay0 := ledger.carried(0, pay_first)
	dp.open_stall(keeper)
	await _frames(2)
	var sb := dp._card.choice_button_at(0) if dp._card != null else null
	var had_button := sb != null            # (the card is made anew after a trade, and this button with it)
	if sb != null:
		sb.pressed.emit()
	await _frames(2)
	u.check(sf.exchange != null and had_button and sf.goods_of(0, &"grain") == grain0 + 1 and sf.coin_of(0) == coin_m0
		and ledger.carried(0, pay_first) < pay0 and not sf.last_exchange.is_empty(),
		"J9: the stall card's button buys a measure with %.2f %s; the purse stays %d" % [pay0 - ledger.carried(0, pay_first), pay_first, sf.coin_of(0)], sf.last_exchange)
	if dp._card != null:
		dp._card.dismiss()
	var num_id := String(ThemeRegistry.resolve_good_by_role(ledger.pack(), String((ledger.pack().get("currency", {}) as Dictionary).get("numeraire_role", "food"))).get("id", ""))
	var num0 := ledger.carried(0, num_id)
	sf.submit(0, &"sell", {source = &"market", good = &"grain", qty = 1})
	sf.flush()
	u.check(sf.goods_of(0, &"grain") == grain0 and sf.coin_of(0) == coin_m0 and ledger.carried(0, num_id) > num0,
		"J9: selling the measure back is paid in %s (%.2f), not coin" % [num_id, ledger.carried(0, num_id) - num0])

	# J10: its people: the valley's cast carries the theme's names (people/names.json `cast`)
	var names_doc: Dictionary = DataRoot.load_json("themes/%s/people/names.json" % theme_id)
	var want_name := String((((names_doc.get("cast", {}) as Dictionary).get("people", {}) as Dictionary).get("marta_quillfeather", {}) as Dictionary).get("name", ""))
	var got_name: String = store.display_name(store.person_by_key(&"marta_quillfeather"))
	u.check(want_name != "" and got_name == want_name, "J10: the hearth-keeper is %s, by the theme's people" % got_name)
	var kin := HamletPeople.generate("hearthfolk", "given_f", 77, 3)
	var roots: Array = ((((names_doc.get("names", {}) as Dictionary).get("rules", {}) as Dictionary).get("f_root", []) as Array)).map(func(r: Array) -> String: return String(r[0]))
	roots.append_array((((names_doc.get("names", {}) as Dictionary).get("rules", {}) as Dictionary).get("f_short", []) as Array).map(func(r: Array) -> String: return String(r[0])))
	u.check(roots.any(func(r: String) -> bool: return kin.begins_with(r)), "J10: kin are named by the theme's name rules (%s)" % kin)

	# J11: its words: the dialogue grammar is the theme's, layered over the default's; the town's prompts are re-worded
	var gr: Object = v.session.deeds.dialogue.grammar
	var greet_doc: Dictionary = DataRoot.load_json("themes/%s/dialogue/greeting.json" % theme_id)
	var line: String = gr.realise("greet.generic", {}, 11)
	u.check(String(gr.get(&"theme_id")) == theme_id and ((greet_doc.symbols as Dictionary)["greet.generic"] as Array).has(line)
		and gr.has_symbol("bark.fire.alarm"), "J11: the people's greeting is the theme's (\"%s\"); symbols it does not word are the default's" % line)
	u.check(ThemeData.word("talk.farewell", "") == String(((DataRoot.load_json("themes/%s/words/town.json" % theme_id) as Dictionary).get("words", {}) as Dictionary).get("talk.farewell", "?")),
		"J11: the town's words are the theme's: %s" % ThemeData.word("talk.farewell", ""))
	v.player_actor.global_position = Vector3(ValleyDeeds.NOTICE_BOARD_POS.x, v.world.ground_y_at(ValleyDeeds.NOTICE_BOARD_POS.x, ValleyDeeds.NOTICE_BOARD_POS.z + 1.0) + 0.1, ValleyDeeds.NOTICE_BOARD_POS.z + 1.0)
	v.player_actor.face_yaw = PI
	v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _frames(2)
	var board := func() -> bool: return v.interact_candidates().any(func(c: Dictionary) -> bool: return String(c.get("kind", "")) == "deeds_board")
	u.check(not board.call(), "J11: where the default town has its board, this one offers none", v.interact_candidates())
	var list: Variant = ThemeTown.doc()["offers"]
	ThemeTown.doc().erase("offers")
	u.check(board.call(), "J11 planted: without the theme's list of offers the board is back", v.interact_candidates())
	ThemeTown.doc()["offers"] = list

	# J7: save and load
	var qs: Dictionary = v.action_quick_save(true)
	var path := v.quick_save_path()
	var carried_obs := ledger.carried(0, "obsidian")
	ThemeData.set_active("")
	var vs2 := ValleySession.new()
	var lr: Dictionary = vs2.load_valley(path)
	var l2 := ThemeSitesLedger.of(vs2)
	u.check(bool(qs.get("ok", false)) and bool(lr.get("ok", false)) and vs2.theme_id == theme_id and ThemeData.active_id() == theme_id
		and l2 != null and is_equal_approx(l2.carried(0, "obsidian"), carried_obs) and is_equal_approx(l2.carried(0, "mammoth_hide"), give1),
		"J7: a quick save keeps the theme and the bartered goods (obsidian %.2f)" % carried_obs, [qs.get("error", ""), lr.get("error", "")])
	vs2.release()
	vs2 = null

	# J8: the default theme builds none of it
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	u.check(ThemeSites.site_specs().is_empty() and ThemeSitesLedger.exchange_rule().is_empty() and not ThemeSitesLedger.is_barter()
		and ThemeData.word("prompt.board", "x") == "x" and ValleyPeople.themed_cast({"people": [{"key": "marta_quillfeather", "name": "n"}]}).people[0].name == "n",
		"J8: the default theme ships no world sites, no exchange rule (its market pays coin), no town words, no cast renames")
	ThemeData.set_active(theme_id)

	launcher.return_to_menu()
	await _frames(3)
	root.remove_child(launcher)
	launcher.free()
	ThemeData.set_active("")
	await _frames(2)
	quit(u.finish())
