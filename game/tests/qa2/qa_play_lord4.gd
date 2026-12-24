extends SceneTree
## QA play 2, round 3 (AUDIT_2), the LORD on the repaired tree (lead fix-directive-save, W fix-ruler, Z fix-band-load
## merged). New Journey -> "Rule a Realm" by button clicks; then keys (W held + camera turned, E, Esc, F5/F9, O, K)
## and card clicks:
##   - the map table's prompt; the decrees page read whole (every decree, on/off, its price);
##   - Raise the taxes; F5; F9: saved? does the decree stand after the load?
##   - a second and third measure the same season (muster, walls); Declare war: the host, the treasury, the march;
##   - the plots page (a plot against himself?); the hall (known? a motion?); O (the treasury);
##   - the war band: hire, Bram, Maren, pay ahead; the band's `member_left` signal listened to (not a player act) over
##     three nights and F5/F9 after each; the court bench by day; to about +54 h.
##   godot --headless --path game --script res://tests/qa2/qa_play_lord4.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP
var samples: Array = []
var realm_log: Array = []
var left: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


# ------------------------------------------------------------------ reading the world (not player acts)

func _policy() -> Dictionary:
	var desk: DirectiveDesk = p.v.session.directive_desk()
	var fid := int(desk.realm_state(p.v.local_slot).get("faction", 0))
	return p.v.session.chronicle.call(&"get_realm_policy", fid) if fid != 0 else {}


func _in_force() -> Array:
	var out: Array = []
	var pol := _policy()
	var all: Array = pol.get("directives", []) if pol.get("directives") is Array else ([pol["directive"]] if pol.get("directive") is Dictionary else [])
	for d: Dictionary in all:
		out.append("%s(%s d)" % [String(d.get("kind_token", "")), str(d.get("days_left", "?"))])
	return out


func _band() -> Array:
	var wb := WarBandSave.band_of(p.v.session)
	return wb.living(p.v.local_slot) if wb != null else []


func _realm(label: String) -> void:
	var pol := _policy()
	var vwb := ValleyWarBand.of(p.v)
	var wb := WarBandSave.band_of(p.v.session)
	var r := {"label": label, "t": p.clock(), "purse": p.purse(), "in_force": _in_force(), "tax": pol.get("tax_rate", ""),
		"treasury": int(float(pol.get("treasury", 0.0))), "wars": pol.get("wars", ""), "army_troops": pol.get("army_troops", ""),
		"band": _band().map(func(m: Dictionary) -> String: return String(m.get("name", ""))),
		"paid_ahead": int(wb.call(&"paid_ahead", p.v.local_slot)) if wb != null and wb.has_method(&"paid_ahead") else -1,
		"owed": wb.owed(p.v.local_slot) if wb != null and wb.has_method(&"owed") else -1,
		"wage_log": str(vwb.wage_log.slice(-2)) if vwb != null else "",
		"battle": ValleyBattle.of(p.v).is_active() if ValleyBattle.of(p.v) != null else false,
		"siege": str(p.v.session.get_meta(ValleySiege.META)).left(160) if p.v.session.has_meta(ValleySiege.META) else "none",
		"left": left.duplicate()}
	realm_log.append(r)
	print("[lord4] REALM " + JSON.stringify(r))


# ------------------------------------------------------------------ the player's means

func _open_table(label: String) -> Dictionary:
	var cands := p.find(["war_council_table"])
	if cands.is_empty():
		p.log_row(label, "", "look for the map table", "NOT FOUND")
		return {}
	await p.go_to_point(cands[0])
	var said := p.hud_prompt()
	await p.press(&"interact")
	await p.frames(4)
	var c := p.read_card()
	p.log_row(label, said, "E", "opened '%s'" % String(c.get("title", "")), {"card": c})
	return c


func _print_choices(c: Dictionary) -> void:
	for ch: Dictionary in c.get("choices", []):
		print("      %s%s | %s | hint: %s" % ["" if bool(ch.on) else "(off) ", String(ch.id), String(ch.text), String(ch.hint).replace("\n", " / ").left(220)])


func _decree(id: String, label: String) -> Dictionary:
	var c := await _open_table(label)
	if c.is_empty():
		return {}
	for back: String in ["decrees_back", "plots_back"]:
		if (c.get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id) == back):
			await p.click_choice([back])
	await p.click_choice(["realm_decrees"])
	var page := p.read_card()
	var pol0 := _policy()
	var p0 := p.purse()
	var got := await p.click_choice([id])
	var after := p.read_card()
	var pol1 := _policy()
	p.log_row(label, "", "click " + (got if got != "" else ("(not on) " + id)),
		"tax %s->%s, treasury %d->%d, troops %s->%s, wars %s->%s, purse %+d; in force %s" % [str(pol0.get("tax_rate", "")), str(pol1.get("tax_rate", "")),
		int(float(pol0.get("treasury", 0.0))), int(float(pol1.get("treasury", 0.0))), str(pol0.get("army_troops", "")), str(pol1.get("army_troops", "")),
		str(pol0.get("wars", "")), str(pol1.get("wars", "")), p.purse() - p0, str(_in_force())], {"card": after})
	await p.close_all()
	return {"clicked": got, "page": page}


func _run() -> void:
	p = QP.new(self, "lord4")
	var b: Dictionary = await p.boot("ruler")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	p.log_row("arrival", p.hud_prompt(), "(arrive)", "purse %d, who %s" % [p.purse(), String(b.who)])
	samples.append(p.sample("start"))
	await p.survey("arrival")
	_realm("arrival")
	var vwb := ValleyWarBand.of(p.v)
	if vwb != null and vwb.band() != null:
		vwb.band().member_left.connect(func(slot: int, m: Dictionary, why: String) -> void:
			left.append({"t": p.clock(), "who": String(m.get("name", "")), "why": why})
			print("[lord4] MEMBER_LEFT %s %s why=%s" % [p.clock(), String(m.get("name", "")), why]))
	# --- the first look: panels, the table, the decrees page read whole
	await p.open_panel(&"open_council")
	await p.open_panel(&"open_character")
	var t0 := await _open_table("map table (look)")
	_print_choices(t0)
	await p.click_choice(["realm_decrees"])
	var page := p.read_card()
	p.log_row("map table", "", "click realm_decrees", "the decrees page", {"card": page})
	_print_choices(page)
	await p.close_all()
	# --- item 1: a decree, then F5 / F9
	await _decree("decree_raise_taxes", "decree: raise the taxes")
	_realm("after tax")
	var force_before := _in_force()
	var tax_before := str(_policy().get("tax_rate", ""))
	var d := await p.quick_save_load()
	_realm("after F5/F9")
	p.log_row("item 1", "", "decree stands after F5/F9?", "in force %s -> %s; tax %s -> %s; toasts %s" % [str(force_before), str(_in_force()), tax_before, str(_policy().get("tax_rate", "")), str(p.toast_lines.slice(-3))])
	# --- several measures in a season
	await _decree("decree_muster", "decree: muster the levies")
	_realm("after muster")
	await _decree("decree_build_wall", "decree: raise the walls")
	_realm("after walls")
	var war := await _decree("decree_declare_war", "decree: declare war")
	_realm("after war")
	var after_war := await _open_table("map table after war")
	await p.click_choice(["realm_decrees"])
	var wpage := p.read_card()
	p.log_row("map table", "", "click realm_decrees (at war)", "page", {"card": wpage})
	_print_choices(wpage)
	await p.close_all()
	# --- plots
	var tp := await _open_table("map table: plots")
	await p.click_choice(["realm_plots"])
	var plots := p.read_card()
	p.log_row("map table", "", "click realm_plots", "plots page", {"card": plots})
	_print_choices(plots)
	await p.close_all()
	# --- the hall and the treasury
	await p.visit(["faction_hall"], [["motion"]], "the hall: motion")
	await p.visit(["faction_hall"], [["rank", "join"]], "the hall: rank")
	await p.open_panel(&"open_council")
	# --- the war band
	await p.visit(["side:warband_muster"], [["hire:yard_sword"]], "muster: hire a sword")
	await p.visit(["comp:ask:comp_bram"], [["join"]], "Bram")
	await p.visit(["comp:ask:comp_maren"], [["join"]], "Maren")
	await p.visit(["side:warband_muster"], [["pay_ahead"], ["march:"]], "muster: pay ahead, march")
	_realm("band hired")
	await p.visit(["lord:court_bench"], [["hear", "case"], ["fine", "pardon", "acquit"]], "court bench (evening)")
	await p.visit(["deeds:board"], [], "notice board")
	samples.append(p.sample("1h"))
	await p.quick_save_load()
	_realm("after F5/F9 with the band")
	# --- nights
	var guard := 0
	while p.tick() - p.start_tick < 54 * 60 and guard < 5:
		guard += 1
		await p.sleep_flagon()
		_realm("morning %d" % guard)
		if guard == 1:
			await p.visit(["lord:court_bench"], [["hear", "case"], ["fine"]], "court bench (day)")
			await p.visit(["lord:court_bench"], [["hear", "case"], ["stocks", "gaol", "acquit"]], "court bench (day, 2nd)")
		await p.visit(["side:warband_muster"], [["pay_ahead", "pay"], ["march:"]], "muster morning %d" % guard)
		var tm := await _open_table("map table morning %d" % guard)
		for back: String in ["decrees_back", "plots_back"]:
			if (tm.get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id) == back):
				await p.click_choice([back])
		await p.click_choice(["realm_decrees"])
		var mp := p.read_card()
		p.log_row("map table", "", "decrees morning %d" % guard, "page", {"card": mp})
		await p.close_all()
		await p.quick_save_load()
		_realm("morning %d after F5/F9" % guard)
		if p.tick() - p.start_tick >= 1800 and not samples.any(func(x: Dictionary) -> bool: return String(x.label) == "30h"):
			samples.append(p.sample("30h"))
	await p.visit(["deeds:board"], [], "notice board (end)")
	await p.open_panel(&"open_council")
	_realm("end")
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "realm": realm_log, "left": left})
	quit(0)
