extends SceneTree
## W fix (AUDIT1_ORDERS item 6, "a ruler cannot rule"), live from New Journey as the QA player did it: Title -> New
## Journey -> "Rule a Realm" -> Begin Journey by button clicks; then only keys through Input.parse_input_event (E, Esc,
## F5, F9, O), the cards' buttons, the QA driver's straight-line walk to a use point and nights at the Flagon.
##   R1  Several measures in a season, each with its price: after Raise the taxes the decree page still offers the
##       other kinds; Muster the levies is enacted beside it (two decrees in force); the raise is refused only as
##       "already holds (N days left)"; every decree names its price; Lower the taxes undoes the raise.
##   R2  The ruler is known at their own hall (the realm's ledger rank Councillor; a motion opens the motions card, not
##       a refusal) and the Treasury & Council page (O) names the realm treasury they command.
##   R3  The plots page offers no plot against the ruler's own seat and no claimant for it.
##   R4  The war band (a hired sword and two companions) is kept: a quick load with no quick save on disk does not
##       empty it, a night does not either; the muster card pays the band's wages ahead from the purse; F5 then F9
##       brings back the band and every decree in force.
##   R6  A declared war calls the realm's host up at once (the treasury pays), the muster card offers the march with
##       it, and at war the ruler may still muster the levies and seek peace.
##   R7  Those the levy took are missed: a shut stall names its keepers who march; the forge says its smith is away and
##       buys from half a purse.
##   R5  The map table's prompt says what it is for, and the card opens on its own page, not the page last left.
##   godot --headless --path game --script res://tests/w_ruler/test_w_fix_ruler_live.gd

const QP := preload("res://tests/qa/qa_play_common.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	var line := "[%s] %s%s" % [gid, title, ("" if d == "" else " -- " + d.left(500))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		printerr("  [FAIL] " + line)


# ------------------------------------------------------------------ reading the world (not player acts)

func _desk() -> DirectiveDesk:
	return p.v.session.directive_desk()


func _policy() -> Dictionary:
	var fid := int(_desk().realm_state(p.v.local_slot).get("faction", 0))
	return p.v.session.chronicle.call(&"get_realm_policy", fid) if fid != 0 else {}


func _in_force() -> Array[String]:
	var out: Array[String] = []
	var pol := _policy()
	var all: Array = pol.get("directives", []) if pol.get("directives") is Array else ([pol["directive"]] if pol.get("directive") is Dictionary else [])
	for d: Dictionary in all:
		out.append(String(d.get("kind_token", "")))
	return out


func _band() -> Array:
	var wb := WarBandSave.band_of(p.v.session)
	return wb.living(p.v.local_slot) if wb != null else []


func _band_names() -> String:
	return str(_band().map(func(m: Dictionary) -> String: return String(m.get("name", ""))))


## Wages the band holds paid ahead (0 on a tree without them: the planted-fault run).
func _ahead(wb: WarBand) -> int:
	return int(wb.call(&"paid_ahead", p.v.local_slot)) if wb != null and wb.has_method(&"paid_ahead") else 0


func _choice(card: Dictionary, id: String) -> Dictionary:
	for c: Dictionary in card.get("choices", []):
		if String(c.id) == id:
			return c
	return {}


# ------------------------------------------------------------------ the player's means (the QA driver's)

## Walks to the map table and presses E. Returns the card it opened ({} when none).
func _open_table() -> Dictionary:
	var cands := p.find(["war_council_table"])
	if cands.is_empty():
		return {}
	await p.go_to_point(cands[0])
	await p.press(&"interact")
	await p.frames(4)
	return p.read_card()


## Clicks the card's choice `id` (a Button.pressed emit, the click). Returns the card after it.
func _click(id: String) -> Dictionary:
	var got := await p.click_choice([id])
	if got != id:
		return {"clicked": false, "offered": str((p.read_card().get("choices", []) as Array).map(func(c: Dictionary) -> String: return ("" if bool(c.on) else "(off)") + String(c.id)))}
	return p.read_card()


func _decree(id: String) -> Dictionary:
	await _open_table()
	await _click("realm_decrees")
	var before := _policy()
	var after_card := await _click("decree_" + id)
	await p.close_all()
	return {"before": before, "after": _policy(), "card": after_card}


## The card's price names `paid`, the sum that left the treasury.
static func price_said(hint: String, paid: int) -> bool:
	return paid > 0 and hint.contains("Price: %d from the treasury" % paid)


func _run() -> void:
	p = QP.new(self, "w_fix_ruler")
	var b: Dictionary = await p.boot("ruler")
	if not bool(b.get("ok", false)):
		printerr("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	print("  boot: %s, purse %d, journey %s" % [String(b.get("who", "")), p.purse(), String(b.get("journey", ""))])
	await p.survey("arrival")

	# ---------------------------------------------------------------- R5a: the table's prompt
	var tbl := p.find(["war_council_table"])
	var prompt := String((tbl[0] as Dictionary).prompt) if not tbl.is_empty() else ""
	_gate("R5", prompt.to_lower().contains("decree"), "the map table's prompt says what it is for", prompt)

	# ---------------------------------------------------------------- R1: several measures, each with its price
	var r_tax := await _decree("raise_taxes")
	var tax0 := float((r_tax.before as Dictionary).get("tax_rate", 0.0))
	var tax1 := float((r_tax.after as Dictionary).get("tax_rate", 0.0))
	print("  raise taxes: tax %.4f -> %.4f, in force %s" % [tax0, tax1, str(_in_force())])
	await _open_table()
	var page := await _click("realm_decrees")
	var on_ids: Array = (page.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return bool(c.on) and String(c.id).begins_with("decree_")).map(func(c: Dictionary) -> String: return String(c.id))
	_gate("R1", tax1 > tax0 and _in_force().has("raise_taxes") and on_ids.has("decree_muster") and on_ids.has("decree_lower_taxes") and on_ids.size() >= 3,
		"after Raise the taxes the decree page still offers the other measures", "tax %.4f -> %.4f; enabled %s" % [tax0, tax1, str(on_ids)])
	var raise_row := _choice(page, "decree_raise_taxes")
	var priced := (page.get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return String(c.id).begins_with("decree_") and bool(c.on))
	_gate("R1", not raise_row.is_empty() and not bool(raise_row.on) and String(raise_row.hint).contains("days left")
		and not priced.is_empty() and priced.all(func(c: Dictionary) -> bool: return String(c.hint).contains("Price:")),
		"the raise holds for its days and every open decree names its price", "raise: %s; first price: %s" % [str(raise_row), String((priced[0] as Dictionary).hint) if not priced.is_empty() else ""])
	await p.close_all()

	# ---------------------------------------------------------------- R6: a declared war raises the host; muster and peace stay open
	await _open_table()
	var war_page := await _click("realm_decrees")
	var pre_war := _policy()
	var war_id := await p.click_choice(["decree_declare_war"])
	await p.close_all()
	var at_war := _policy()
	await _open_table()
	var wpage := await _click("realm_decrees")
	await p.close_all()
	_gate("R6", war_id != "" and int(at_war.get("wars", 0)) > int(pre_war.get("wars", 0)) and int(at_war.get("army_troops", 0)) > 0
		and float(at_war.get("treasury", 0.0)) < float(pre_war.get("treasury", 0.0)),
		"a declared war calls the realm's host up at once, paid from the treasury", "%s: wars %d -> %d, host %d -> %d, treasury %d -> %d" % [war_id,
		int(pre_war.get("wars", 0)), int(at_war.get("wars", 0)), int(pre_war.get("army_troops", 0)), int(at_war.get("army_troops", 0)),
		int(float(pre_war.get("treasury", 0.0))), int(float(at_war.get("treasury", 0.0)))])
	# AUDIT_2 #9: the card's price is the sum the Chronicle takes ("Price: 366 from the treasury to raise 183 men; ...").
	var war_paid := int(float(pre_war.get("treasury", 0.0))) - int(float(at_war.get("treasury", 0.0)))
	var war_hint := String(_choice(war_page, war_id).get("hint", ""))
	_gate("R7", price_said(war_hint, war_paid) and war_hint.contains("%d men" % int(at_war.get("army_troops", 0))) and not price_said(war_hint, war_paid + 1)
		and not price_said("Price: their realm answers in arms.", war_paid), "the war decree's card says the sum it takes (planted: another sum, and words alone, fail)", "%s; paid %d" % [war_hint, war_paid])
	_gate("R6", bool(_choice(wpage, "decree_muster").get("on", false)) and bool(_choice(wpage, "decree_make_peace").get("on", false)),
		"at war the ruler may still muster the levies and seek peace", "muster %s; peace %s" % [str(_choice(wpage, "decree_muster")), str(_choice(wpage, "decree_make_peace"))])
	var r_wall := await _decree("build_wall")
	var wall_hint := String(_choice(wpage, "decree_build_wall").get("hint", ""))
	var wall_paid := int(float((r_wall.before as Dictionary).get("treasury", 0.0))) - int(float((r_wall.after as Dictionary).get("treasury", 0.0)))
	_gate("R7", price_said(wall_hint, wall_paid), "the walls' card says the sum the masons take", "%s; paid %d" % [wall_hint, wall_paid])
	var r_mu := await _decree("muster")
	var in_force := _in_force()
	_gate("R1", in_force.has("raise_taxes") and in_force.has("muster") and int((r_mu.after as Dictionary).get("army_troops", 0)) > 0,
		"Muster the levies is enacted beside the tax: two decrees in force, the host under arms", "in force %s, troops %d" % [str(in_force), int((r_mu.after as Dictionary).get("army_troops", 0))])
	var r_lo := await _decree("lower_taxes")
	var tax2 := float((r_lo.after as Dictionary).get("tax_rate", 0.0))
	_gate("R1", tax2 < tax1 and not _in_force().has("raise_taxes") and _in_force().has("lower_taxes") and _in_force().has("muster"),
		"Lower the taxes undoes the raise (the muster still holds)", "tax %.4f -> %.4f, in force %s" % [tax1, tax2, str(_in_force())])

	# ---------------------------------------------------------------- R5b: the card opens on its own page
	var first := await _open_table()
	for back: String in ["decrees_back", "plots_back"]:     # a card left on another page: back to the table's own
		if not _choice(first, back).is_empty():
			first = await _click(back)
	await _click("realm_plots")
	var plots := p.read_card()
	await p.close_all()
	var again := await _open_table()
	_gate("R5", not _choice(again, "realm_decrees").is_empty() and _choice(again, "plots_back").is_empty(),
		"the map table opens on its own page after leaving it on the plots page", str((again.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c.id))))
	await p.close_all()

	# ---------------------------------------------------------------- R3: no plot against the ruler's own seat
	var me := String(b.get("who", "")).get_slice(" (", 0)
	var plot_texts: Array = (plots.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c.text))
	_gate("R3", not _choice(plots, "plots_back").is_empty() and not plot_texts.is_empty() and not plot_texts.any(func(t: String) -> bool: return t.contains(me) or t.contains("for the seat")),
		"the plots page offers no plot against %s and no claimant for their seat" % me, str(plot_texts))

	# ---------------------------------------------------------------- R2: known at the hall; the treasury
	var hall := await p.visit(["faction_hall"], [["motion"]], "the hall")
	var hall_card: Dictionary = hall.get("card", {})
	var hall_text := String(hall_card.get("body", "")) + " " + str(hall_card.get("choices", []))
	var motions := p.timeline.filter(func(r: Dictionary) -> bool: return String(r.get("place", "")) == "faction_hall" and String(r.get("action", "")).begins_with("click"))
	var motion_card: Dictionary = (motions.back() as Dictionary).get("card", {}) if not motions.is_empty() else {}
	var rank := -1
	var fl := p.v.session.progression.faction_ledger
	for k: String in fl.factions.keys():
		if int((fl.factions[k] as Dictionary).get("chronicle_faction_id", 0)) == int(_policy().get("faction", 0)):
			rank = int(fl.get_faction_rep(p.v.local_slot, k).get("rank_index", -1))
	_gate("R2", rank == FactionLedger.RANK_LADDER.size() - 1 and not hall_text.contains("Outsider") and (motion_card.get("choices", []) as Array).any(func(c: Dictionary) -> bool: return String(c.id).begins_with("motion:")),
		"the ruler is known at their own hall: Councillor, and a motion may be put", "rank %d; hall '%s'; after Motion: %s" % [rank, hall_text.left(200), str((motion_card.get("choices", []) as Array).map(func(c: Dictionary) -> String: return String(c.id)))])
	var council := await p.open_panel(&"open_council")
	var realm_name := String(_policy().get("name", ""))
	_gate("R2", council.any(func(t: String) -> bool: return t.contains("You command the treasury of") and t.contains(realm_name)),
		"the Treasury & Council page names the realm treasury the ruler commands", str(council.slice(0, 8)))

	# ---------------------------------------------------------------- R4: the war band is kept and paid
	var hire := await p.visit(["side:warband_muster"], [["hire:yard_sword"]], "muster: hire")
	var march: Array = ((hire.get("card", {}) as Dictionary).get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return String(c.id).begins_with("march:") and bool(c.on))
	_gate("R6", not march.is_empty(), "the muster card offers to march with the realm's host", str(march))
	# Lane X (QA audit 1 item 7): a companion is earned; Bram asks for a lesson at the drill ring first.
	await p.visit(["skills:drill_master"], [["lesson_"]], "a lesson at the drill ring")
	await p.visit(["comp:ask:comp_bram"], [["join"]], "Bram")
	await p.visit(["comp:ask:comp_maren"], [["join"]], "Maren")
	var n0 := _band().size()
	await p.press(&"quick_load")                  # F9 with no quick save on disk
	await p.frames(10)
	var t9 := p.new_toasts()
	_gate("R4", n0 == 3 and _band().size() == 3, "a quick load with no quick save on disk keeps the war band", "band %d -> %d %s; toasts %s" % [n0, _band().size(), _band_names(), str(t9)])
	await p.sleep_flagon()
	_gate("R4", _band().size() == 3, "a night at the Flagon keeps the war band", "%s at %s" % [_band_names(), p.clock()])
	# ---------------------------------------------------------------- R7: those the levy took are missed (QA R3-L8)
	var rw: RealmWatch = p.v.session.realm_watch
	var gone: Array = rw.absent_keys.keys().filter(func(k: String) -> bool: return String(rw.absent_keys[k]) == "levy")
	# The keepers by the residents' own keys, not by the function under test ("maelis_coin" -> "Maelis").
	var keepers := gone.filter(func(k: String) -> bool: return k in ["maelis_coin", "vela_loom", "dain_copper", "tessa_road", "harl_tenpenny"])
	var stall := p.v._deeds_presenter().stall_line_now(600)
	var stall_ok := stall.contains("with the levy") == (not keepers.is_empty()) \
		and keepers.all(func(k: String) -> bool: return stall.contains(k.get_slice("_", 0).capitalize()))
	var sc := StationCraft.of(p.v.session)
	var forge_purse := sc.buyer_purse(p.v.session, "forge")
	var facts := str(ValleyCraftStations.of(p.v).facts("forge"))
	var smith_gone := gone.has("orin_forge")
	rw.absent_keys["orin_forge"] = "levy"
	var half := sc.buyer_purse(p.v.session, "forge")
	rw.absent_keys.erase("orin_forge")
	var full := sc.buyer_purse(p.v.session, "forge")
	if smith_gone:
		rw.absent_keys["orin_forge"] = "levy"
	_gate("R7", not gone.is_empty() and stall_ok, "a shut stall names the keepers who march with the levy", "gone %s; %s" % [str(gone), stall])
	_gate("R7", absi(half * 2 - full) <= 1 and full > 0 and forge_purse == (half if smith_gone else full) and facts.contains("Away with the levy") == smith_gone,
		"the forge says when the smith marches, and its buyer has half a purse meanwhile", "smith gone %s; purse %d (whole %d); %s" % [str(smith_gone), forge_purse, full, facts.left(200)])
	var purse0 := p.purse()
	var paid := await p.visit(["side:warband_muster"], [["pay_ahead"]], "muster: wages")
	var wb := WarBandSave.band_of(p.v.session)
	var ahead := _ahead(wb)
	var pay_row := _choice(paid.get("card", {}) as Dictionary, "pay_ahead")
	_gate("R4", not pay_row.is_empty() and ahead > 0 and p.purse() == purse0 - ahead,
		"the muster card pays the band's wages ahead from the purse", "row %s; ahead %d; purse %d -> %d" % [str(pay_row), ahead, purse0, p.purse()])

	# ---------------------------------------------------------------- R4: saved and loaded (F5, F9)
	var force0 := _in_force()
	await p.press(&"quick_save")
	await p.frames(6)
	var t5 := p.new_toasts()
	await p.press(&"quick_load")
	await p.frames(20)
	var t9b := p.new_toasts()
	var wb2 := WarBandSave.band_of(p.v.session)
	_gate("R4", _band().size() == 3 and _in_force() == force0 and _ahead(wb2) == ahead,
		"F5 then F9: the band, its wages paid ahead and every decree in force come back", "band %s; in force %s -> %s; toasts %s %s" % [_band_names(), str(force0), str(_in_force()), str(t5), str(t9b)])

	await p.finish({})
	print("W_FIX_RULER_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
