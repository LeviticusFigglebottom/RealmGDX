extends SceneTree
## QA play 2, round 3 (AUDIT_2), the LORD, second pass: war first (no muster), a second war, the march, three nights. Same helpers as lord4.
## Round 3 the LORD on the repaired tree (lead fix-directive-save, W fix-ruler, Z fix-band-load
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
	print("[lord5] REALM " + JSON.stringify(r))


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
	p = QP.new(self, "lord5")
	var b: Dictionary = await p.boot("ruler")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	_realm("arrival")
	# war FIRST: does the declaration itself raise the host and charge the treasury?
	await _decree("decree_declare_war", "war first")
	_realm("after war 1")
	await _decree("decree_declare_war:2161727821137838", "a second war")
	_realm("after war 2")
	await p.visit(["side:warband_muster"], [["hire:yard_sword"]], "muster: hire")
	var c := await p.visit(["side:warband_muster"], [["march:"]], "muster: march with the host")
	await p.frames(120)
	var vis: Array = []
	p.visible_text(p.v.hud_orchestrator, vis)
	p.log_row("after the march", p.hud_prompt(), "look", "modal '%s' pos %s screen %s toasts %s" % [p.modal_state(), str(p.v.player_actor.global_position), " / ".join(vis.slice(0, 10)), str(p.new_toasts())])
	_realm("after march")
	await p.close_all()
	for i in 3:
		await p.sleep_flagon()
		_realm("night %d" % (i + 1))
		await p.visit(["deeds:board"], [], "notice board night %d" % (i + 1))
		await p.visit(["side:warband_muster"], [["march:"]], "muster night %d" % (i + 1))
		_realm("night %d after muster" % (i + 1))
	await p.finish({"realm": realm_log, "left": left})
	quit(0)
