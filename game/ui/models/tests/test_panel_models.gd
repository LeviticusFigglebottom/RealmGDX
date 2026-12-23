extends SceneTree
## Track 3b: the headless panel models for the Wave 4 screens on a live two-slot ValleySession.
##   M9  SpellComposerModel   7x7 board, card (cost, size, reagent, law badge), book, runes/wards, per-slot isolation
##   M7  CivicCardsModel      property for sale and owned, council, realm decrees, crafting card, purchase over the bus
##   M8  WarSeaCardsModel     walls and siege, bank, sea, shipyard
##   M11 LivelihoodHudModel   needs bars (full / wet_cold / off), illness cards, livelihood card
##   M10 ThemeChoiceModel     pack cards, choose and apply; NewJourneyModel discipline cards and first-evening beats
## Every word comes from the G-35 table: the run ends with no missing key, and every raw backend error is shown in
## the player's words (never the raw text).
##
## Run: godot --headless --path game --script res://ui/models/tests/test_panel_models.gd

var checks := 0
var fails := 0


class FakePlan extends RefCounted:
	var sites: Array = []


class FakeLand extends RefCounted:
	var site_plan := FakePlan.new()
	func ground_y_at(_x: float, _z: float) -> float:
		return 1.0


class FakeTown extends RefCounted:
	var landscape := FakeLand.new()
	var off := Vector3(-384.0, 0.0, -384.0)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + msg)


func _status_ok(st: Variant) -> bool:
	if not (st is Dictionary):
		return false
	var d: Dictionary = st
	return String(d.get("tone", "")) != "" and String(d.get("mark", "")) != "" and String(d.get("word", "")) != "" \
		and not String(d.get("word", "")).begins_with("[missing")


func _cards_ok(cards: Array) -> bool:
	for c_v: Variant in cards:
		var c: Dictionary = c_v
		if String(c.get("title", "")) == "" or not _status_ok(c.get("status")):
			return false
		for l_v: Variant in c.get("lines", []):
			if String(l_v).begins_with("[missing") or String(l_v).find("{") >= 0:
				return false
	return true


func _run() -> void:
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var strings := UiStrings.new(true, "en", UiStrings.DEFAULT_BASE_DIR, true)

	# ---------------------------------------------------------------- base: statuses and error families
	var marks := {}
	for id: String in UiPanelModel.STATUS:
		marks[String(UiPanelModel.STATUS[id]["mark"])] = id
	_ok(marks.size() == UiPanelModel.STATUS.size(), "every status has a mark of its own shape (%d statuses)" % marks.size())
	_ok(UiPanelModel.error_family("insufficient_coin") == "short_of_funds" and UiPanelModel.error_family("rank_too_low") == "rank_too_low"
		and UiPanelModel.error_family("inactive_player_slot") == "not_ready" and UiPanelModel.error_family("unknown_vessel_id") == "not_found"
		and UiPanelModel.error_family("vessel_not_owned_by_slot") == "not_yours" and UiPanelModel.error_family("zzz") == "generic",
		"raw backend errors sort into player-facing families")

	var vs := ValleySession.new()
	var bres := vs.boot({
		"seed": 11, "preset": "old_empire", "jump_in_year": 2, "player_slots": [0, 1], "starting_coin": 6000,
		"advance_join_day": false,
	})
	_ok(bool(bres.get("ok", false)), "ValleySession booted with slots 0 and 1")

	# ---------------------------------------------------------------- M9 spell composer
	var sp0 := SpellComposerModel.new(vs.m9_spell_bridge, 0, strings)
	var sp1 := SpellComposerModel.new(vs.m9_spell_bridge, 1, strings)
	var g := sp0.grid()
	var cells_ok := g.size() == 7
	var made := 0
	for row_v: Variant in g:
		cells_ok = cells_ok and (row_v as Array).size() == 7
		for cell_v: Variant in row_v:
			var cell: Dictionary = cell_v
			cells_ok = cells_ok and _status_ok(cell["status"])
			if bool(cell["ok"]):
				made += 1
				cells_ok = cells_ok and int(cell["will_cost"]) > 0 and int(cell["cells"]) > 0
	_ok(cells_ok and made >= 40, "7x7 board: every cell has a cost, a size and a colour-blind-safe status (%d of 49 makeable)" % made)
	_ok(bool(g[0][1]["selected"]) and not bool(g[1][1]["selected"]), "the board marks the chosen school and form (heat, bolt)")
	vs.m9_spell_bridge.set_law_regime("free")
	var pv := sp0.preview()
	_ok(bool(pv["enabled"]) and int(pv["will_cost"]) > 0 and bool(pv["law"]["legal_here"]) and _cards_ok([pv]),
		"card: heat bolt costs %d will, lawful under free law ('%s')" % [int(pv["will_cost"]), str(pv["lines"])])
	var reags := sp0.reagent_options()
	_ok(not reags.is_empty() and sp0.set_reagent(String(reags[0]["tag"])) and String(sp0.preview()["reagent"]["name"]) != "",
		"reagents that fit the school are offered by name and bind into the card (%d)" % reags.size())
	sp0.set_reagent("")
	vs.m9_spell_bridge.set_law_regime("banned")
	var pv_b := sp0.preview()
	_ok(not bool(pv_b["law"]["legal_here"]) and String(pv_b["status"]["id"]) == "blocked" and String(pv_b["reason"]) != "",
		"under banned law the card is marked unlawful: '%s'" % String(pv_b["reason"]))
	vs.m9_spell_bridge.set_law_regime("licensed")
	sp0.set_school("heat")
	sp0.set_form("wave")
	var pv_l := sp0.preview()
	var needs_lic := bool(pv_l["enabled"]) and bool(pv_l["law"]["needs_licence"])
	vs.m9_spell_bridge.set_slot_licensed(0, true)
	var pv_l2 := sp0.preview()
	_ok(needs_lic and bool(pv_l2["law"]["legal_here"]) and not bool(sp1._dry("heat", "wave", [], "").is_empty())
		and not bool(sp1.law_badge(sp1._dry("heat", "wave", [], ""))["legal_here"]),
		"licensed law: a destructive wave needs a licence; slot 0's licence does not cover slot 1")
	vs.m9_spell_bridge.set_law_regime("free")
	sp0.toggle_modifier("no_such_flourish")
	var pv_e := sp0.preview()
	_ok(not bool(pv_e["enabled"]) and String(pv_e["reason"]) == strings.tr_key("error.spell.unknown_modifier"),
		"an unknown flourish shows the player's words, not the raw code: '%s'" % String(pv_e["reason"]))
	sp0.toggle_modifier("no_such_flourish")
	sp0.set_form("bolt")
	var cm := sp0.commit()
	sp0.set_school("cold")
	var cm2 := sp0.commit()
	_ok(bool(cm["ok"]) and bool(cm2["ok"]) and sp0.book().size() == 2 and sp1.book().is_empty(),
		"two recipes into slot 0's book; slot 1's book stays empty ('%s')" % String(cm["message"]))
	_ok(sp0.select_entry(0) and bool(sp0.book()[0]["selected"]) and not bool(sp0.book()[1]["selected"]), "book selection moves")
	vs.m9_spell_bridge._runes[901] = {"rune_id": 901, "caster_slot": 1, "armed": true, "triggered": false, "armed_ticks_remaining": 50,
		"recipe": {"substance": "heat"}}
	vs.m9_spell_bridge._wards[902] = {"ward_id": 902, "caster_slot": 0, "substance": "earth", "hp": 30.0, "max_hp": 120.0, "remaining_ticks": 90}
	var a0 := sp0.active_summary()
	var a1 := sp1.active_summary()
	_ok((a0["runes"] as Array).is_empty() and (a0["wards"] as Array).size() == 1 and String(a0["wards"][0]["status"]["id"]) == "warning"
		and (a1["runes"] as Array).size() == 1 and (a1["wards"] as Array).is_empty(),
		"runes and wards are listed for their caster only: '%s' / '%s'" % [String(a0["text"]), String(a1["text"])])
	vs.m9_spell_bridge._runes.erase(901)
	vs.m9_spell_bridge._wards.erase(902)
	var h1_before := RealmRng.hash_variant(sp1.snapshot())
	sp0.grid()
	sp0.commit()
	_ok(RealmRng.hash_variant(sp1.snapshot()) == h1_before, "slot 0 working the composer leaves slot 1's panel bit-identical")

	# ---------------------------------------------------------------- M7 civic cards
	var cv0 := CivicCardsModel.new(vs, 0, strings)
	var cv1 := CivicCardsModel.new(vs, 1, strings)
	# Without the walked town no house has a door, so none is offered; the roll does name dwellings for sale (LIFE_GAPS 7).
	var on_roll := vs.progression.property_deeds.properties.values().filter(func(d: Dictionary) -> bool: return bool(d["available_for_sale"]))
	_ok(not on_roll.is_empty() and (cv0.property_cards()["for_sale"] as Array).is_empty(), "%d dwellings on the roll stand nowhere: none is offered" % on_roll.size())
	var town := FakeTown.new()
	town.landscape.site_plan.sites = [{"id": "cottage_e", "type": "cottage", "pos": Vector2(32.75, -11.75), "rot": 3, "half": Vector2(3.1, 3.5)}]
	ValleyHomes.of(vs).ensure_houses(town)
	var props := cv0.property_cards()
	var sale: Array = props["for_sale"]
	_ok(sale.size() == 1 and String(sale[0]["title"]) == "Eastgate Cottage" and _cards_ok(sale), "%d deed for sale, the house with a door, priced against slot 0's purse" % sale.size())
	var target := {}
	for c_v: Variant in sale:
		var c: Dictionary = c_v
		if bool(c["enabled"]) and (target.is_empty() or int(c["price"]["cost"]) < int(target["price"]["cost"])):
			target = c
	for _k in 6:
		var setl := int(vs.progression.property_deeds.get_property(int(target.get("building_id", 0))).get("settlement_id", vs.active_settlement_id))
		var fk := vs.progression.faction_ledger.factions.keys()
		fk.sort()
		vs.progression.dispatch_deed(0, String(fk[0]), "defend_town", setl, 4.0)
	var buy := cv0.submit("purchase_property", {"building_id": int(target.get("building_id", 0))})
	_ok(bool(buy["ok"]) and int(buy["funds_delta"]) == -int(target["price"]["cost"]) and String(buy["message"]).find("{") < 0,
		"slot 0 bought '%s' over the bus: %d -> %d ('%s')" % [String(target.get("title", "")), int(buy["funds_before"]), int(buy["funds_after"]), String(buy["message"])])
	var owned0: Array = cv0.property_cards()["owned"]
	var owned1: Array = cv1.property_cards()["owned"]
	_ok(owned0.size() == 1 and owned1.is_empty() and _cards_ok(owned0) and cv1.coin() == 6000,
		"the deed shows on slot 0's cards only; slot 1's purse untouched")
	var bad := cv0.submit("purchase_property", {"building_id": 987654})
	_ok(not bool(bad["ok"]) and String(bad["message"]) != "" and String(bad["message"]) != String(bad["error"].get("detail", ""))
		and int(bad["funds_delta"]) == 0, "a refused purchase reads '%s' (raw '%s'), nothing spent" % [String(bad["message"]), String(bad["error"].get("detail", ""))])
	var council := cv0.council_cards()
	_ok(not council.is_empty() and _cards_ok(council), "%d council cards with rank and standing" % council.size())
	var dirs := cv0.directive_cards()
	# The five standing decrees, then one war per bordering realm (or one refused "Declare war" row).
	var standing := dirs.filter(func(d: Dictionary) -> bool: return DirectiveDesk.kind_of(String(d["directive"])) != DirectiveDesk.WAR_ID)
	var wars := dirs.filter(func(d: Dictionary) -> bool: return DirectiveDesk.kind_of(String(d["directive"])) == DirectiveDesk.WAR_ID)
	var dir_ok := standing.size() == 5 and not wars.is_empty() and _cards_ok(dirs)
	for w: Dictionary in wars:
		if String(w["directive"]) == DirectiveDesk.WAR_ID:
			continue
		var realm := ""
		for o: Dictionary in vs.directive_desk().options(0):
			if String(o["id"]) == String(w["directive"]):
				realm = String(o.get("realm_name", ""))
		dir_ok = dir_ok and realm != "" and String(w["title"]) == "Declare war on %s" % realm
	# Every decree kind and every refusal the desk can give has its own words.
	var no_words: Array = []
	for k: Dictionary in DirectiveDesk.KINDS:
		for key: String in ["directive.kind.%s" % k["id"], "directive.hint.%s" % k["id"]]:
			if not strings.has_key(key):
				no_words.append(key)
	for why: String in DirectiveDesk.REASONS:
		if not strings.has_key("directive.reason.%s" % why):
			no_words.append("directive.reason.%s" % why)
	_ok(no_words.is_empty(), "every decree kind and refusal has its words (%s)" % str(no_words))
	for d_v: Variant in dirs:
		var d: Dictionary = d_v
		dir_ok = dir_ok and (bool(d["enabled"]) or (String(d["reason"]) != "" and not String(d["reason"]).begins_with("[missing")))
	_ok(dir_ok, "5 realm decrees and %d wars, each naming its realm; each refusal in the player's words ('%s')" % [wars.size(), String(dirs[0]["reason"])])
	var cc := cv0.craft_card("forge_item", {"inputs": [{"material": "ferrous.bog", "share": 1.0}], "process": {"station": "st.forge"}})
	var cc_empty := cv0.craft_card("cook_dish", {"inputs": []})
	_ok(bool(cc["enabled"]) and not bool(cc_empty["enabled"]) and _cards_ok([cc, cc_empty]), "craft cards: ready with inputs, held without")

	# ---------------------------------------------------------------- M8 war and sea
	var ws0 := WarSeaCardsModel.new(vs, 0, strings)
	var ws1 := WarSeaCardsModel.new(vs, 1, strings)
	var snap8 := ws0.snapshot()
	_ok(_cards_ok([snap8["siege"], snap8["bank"], snap8["voyage"]]) and _cards_ok(snap8["vessels"]),
		"siege, bank, sea and yard cards: '%s' / '%s'" % [str(snap8["siege"]["lines"]), str(snap8["bank"]["lines"])])
	var civic: M8EconomySiege = vs.hub_m8.civic
	var sid := int(snap8["siege"]["settlement_id"])
	if civic.fortifications.has(sid) and bool((civic.fortifications[sid] as Dictionary).get("has_walls", false)):
		civic.start_siege(sid, 99, "trebuchet")
		var sc := ws0.siege_card(sid)
		_ok(bool(sc["under_siege"]) and String(sc["status"]["id"]) in ["warning", "critical"] and _cards_ok([sc]),
			"a siege marks the card '%s' (%s)" % [String(sc["status"]["word"]), str(sc["lines"])])
		civic.lift_siege(sid)
	else:
		var sc2 := ws0.siege_card(sid)
		_ok(String(sc2["status"]["id"]) in ["idle", "ready"], "an unwalled place reads '%s'" % String(sc2["status"]["word"]))
	_ok(RealmRng.hash_variant(ws1.bank_card()) == RealmRng.hash_variant(ws1.bank_card()) and int(ws1.bank_card()["bounty"]) == 0,
		"slot 1's bank card is its own and stable")

	# ---------------------------------------------------------------- M11 needs and livelihood
	var lv0 := LivelihoodHudModel.new(vs, 0, strings)
	var lv1 := LivelihoodHudModel.new(vs, 1, strings)
	var liv: LivelihoodsSession = vs.livelihoods
	liv.needs_disease.set_mode(FullNeedsDiseaseSim.MODE_FULL)
	liv.needs_disease.ensure_slot(0)
	liv.needs_disease.ensure_slot(1)
	liv.needs_disease.tick_hours(0, 30.0, {})
	var hud0 := lv0.needs_hud()
	var hud1 := lv1.needs_hud()
	var worse := false
	for i in (hud0["bars"] as Array).size():
		if float(hud0["bars"][i]["fill"]) < float(hud1["bars"][i]["fill"]):
			worse = true
	var bars_ok := (hud0["bars"] as Array).size() == 6
	for b_v: Variant in hud0["bars"]:
		bars_ok = bars_ok and _status_ok((b_v as Dictionary)["status"]) and float((b_v as Dictionary)["fill"]) >= 0.0
	_ok(bars_ok and worse and String(hud0["text"]) != "", "needs = full: 6 bars; 30 hours wear slot 0 only ('%s' vs '%s')" % [String(hud0["text"]), String(hud1["text"])])
	liv.needs_disease.set_mode(FullNeedsDiseaseSim.MODE_WET_COLD)
	var hw := lv0.needs_hud()
	liv.needs_disease.set_mode(FullNeedsDiseaseSim.MODE_OFF)
	var ho := lv0.needs_hud()
	liv.needs_disease.set_mode(FullNeedsDiseaseSim.MODE_FULL)
	_ok((hw["bars"] as Array).size() == 2 and (ho["bars"] as Array).is_empty(), "needs = wet_cold shows warmth and dryness; off shows nothing")
	var ex := liv.needs_disease.expose_slot(0, "swamp_ague", 1.0, 0, 1)
	var ill0 := lv0.illness_cards()
	_ok(bool(ex.get("ok", true)) and ill0.size() == 1 and lv1.illness_cards().is_empty() and _cards_ok(ill0),
		"an illness card for slot 0 only: '%s' (%s)" % [String(ill0[0]["title"]) if not ill0.is_empty() else "", String(ill0[0]["status"]["word"]) if not ill0.is_empty() else ""])
	var lc := lv0.livelihood_card()
	_ok(_cards_ok([lc]) and (lc["lines"] as Array).size() == 5, "livelihood card: %s" % str(lc["lines"]))
	var eat := lv0.submit("eat", {"item": "bread", "nutrition": 60.0})
	_ok(bool(eat["ok"]) and String(eat["message"]) != "" and float(lv0.needs_hud()["bars"][0]["fill"]) > float(hud0["bars"][0]["fill"]),
		"eating over the bus raises slot 0's Fed bar ('%s')" % String(eat["message"]))

	# ---------------------------------------------------------------- M10 theme and new journey
	var tc := ThemeChoiceModel.new(null, 0, strings)
	var tcards := tc.cards()
	var other := ""
	for c_v: Variant in tcards:
		var c: Dictionary = c_v
		if not bool(c["active"]) and bool(c["enabled"]) and other == "":
			other = String(c["pack_id"])
	_ok(tcards.size() >= 2 and _cards_ok(tcards) and other != "", "%d theme packs offered: %s" % [tcards.size(), str(tc.registry.list_pack_ids())])
	var was := tc.registry.get_active_theme_id()
	_ok(tc.choose(other) and tc.registry.get_active_theme_id() == was and not tc.choose("no_such_pack"), "choosing marks a pending pack only")
	var pend_ok := false
	for c_v: Variant in tc.cards():
		if String((c_v as Dictionary)["pack_id"]) == other:
			pend_ok = String((c_v as Dictionary)["status"]["id"]) == "caution"
	var ap := tc.apply()
	_ok(pend_ok and bool(ap["ok"]) and tc.registry.get_active_theme_id() == other, "apply switches the registry: '%s'" % String(ap["message"]))

	var nj0 := NewJourneyModel.new(0, strings, {"move": "W A S D"})
	var nj1 := NewJourneyModel.new(1, strings)
	var dcards := nj0.discipline_cards()
	var other_d := String(dcards[dcards.size() - 1]["discipline"])
	_ok(dcards.size() >= 3 and _cards_ok(dcards) and nj0.choose(other_d) and not nj0.choose("no_such_discipline")
		and nj1.discipline == CreatorRules.DEFAULT_DISCIPLINE, "%d disciplines; slot 0 chose %s, slot 1 kept the default" % [dcards.size(), other_d])
	var tut := nj0.tutorial_card()
	_ok(String(tut.get("hint", "")).find("W A S D") >= 0 and _cards_ok([tut]) and String(tut["progress"]) != "",
		"first beat with this slot's keys: '%s'" % String(tut.get("hint", "")))
	var steps := 0
	for a: String in ["jump", "move", "talk", "open_journal", "open_map", "craft"]:
		if nj0.record_action(a):
			steps += 1
	_ok(steps == 5 and nj0.is_done() and nj0.tutorial_card().is_empty() and nj1.step == 0, "five actions walk slot 0 through the five beats; slot 1 untouched")
	var nj2 := NewJourneyModel.new(0, strings)
	_ok(nj2.from_dict(nj0.to_dict()) and nj2.to_dict() == nj0.to_dict() and not nj2.from_dict({"format": "x"}), "journey state round-trips")

	# ---------------------------------------------------------------- strings
	var missing := strings.get_missing_keys()
	_ok(missing.is_empty(), "no missing string keys across every model (%s)" % str(missing))
	var audit := strings.audit_table("en")
	_ok((audit.get("errors", []) as Array).is_empty(), "the string table audits clean with the new keys (%d errors)" % (audit.get("errors", []) as Array).size())

	vs.release()
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(final_orphans - baseline_orphans == 0, "zero orphan nodes (delta=%d)" % (final_orphans - baseline_orphans))
	print("PANEL MODELS: %d checks, %d failed" % [checks, fails])
	quit(fails)
