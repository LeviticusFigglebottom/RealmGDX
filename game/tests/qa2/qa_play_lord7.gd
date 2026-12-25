extends SceneTree
## QA repro (clocks on the march; the inn during the battle; leaving the line): the LORD on a tree with U's war. New Journey -> "Rule a Realm" -> a crown's
## card (QA_CROWN: great | middling | beset), by button clicks; then keys and card clicks: a second war refused?, the
## pledge, F5/F9 in mid-war, the night at the Flagon, the march at 08:00, the battle, the terms, the peace.
## With QA_STAY=1 he never marches and says "fight on" each time. Campaign cards open by themselves: each is logged.
##   godot --headless --path game --script res://tests/qa2/qa_play_lord7.gd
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
	print("[lord7] REALM " + JSON.stringify(r))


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



var cards_seen: Array = []


## Answers any card that opened by itself; returns its title ("" when none).
func _answer(want: Array) -> String:
	if not p.card_open():
		return ""
	var c := p.read_card()
	var t := String(c.title)
	cards_seen.append("%s %s" % [p.clock(), t])
	p.log_row("(a card opens by itself)", "", "read", "'%s'" % t, {"card": c})
	_print_choices(c)
	var got := await p.click_choice(want)
	p.log_row("(that card)", "", "click " + (got if got != "" else "none of " + str(want)), "", {"card": p.read_card()})
	if got == "":
		await p.close_all()
	return t


func _news() -> void:
	var wc := ValleyWarCampaign.of(p.v)
	if wc != null:
		for l: Dictionary in wc.log_lines.slice(_told):
			print("[lord7] WAR NEWS %s | %s | %s" % [p.clock(), String(l.kind), String(l.text)])
		_told = wc.log_lines.size()


var _told := 0


## One hour in the common room, by the Flagon's words and its card; any campaign card is answered.
func _hour_at_inn(want: Array) -> void:
	var e := FlagonDoor.of(p.v).entry()
	for d: float in [2.0, 2.6, 1.5]:
		await p.run_to((e["door"] as Vector3) + (e["out_dir"] as Vector3) * d)
		QP.LJ.face(p.v, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * (d + 4.0))
		await p.frames(3)
		if p.card_open() or p.hud_prompt().containsn("Rest at the Tavern"):
			break
	if await _answer(want) != "":
		return
	var t0 := p.tick()
	await p.press(&"interact")
	await p.frames(6)
	var got := await p.click_choice(["wait_hour"])
	await p.frames(20)
	print("[lord7] an hour at the inn: '%s' clock %+d" % [got, p.tick() - t0])
	if ValleyRest.of(p.v).card_open():
		await p.close_all()
	await p.frames(10)
	_news()


## Both clocks and the battle, in one line.
func _clk(label: String) -> void:
	var t := p.tick()
	var sky := int(p.v.atmosphere_rig.get_hour() * 60.0)
	var vb := ValleyBattle.of(p.v)
	var lbl: Label = p.v.hud.get(&"_status_toast_lbl")
	print("[lord7] CLOCKS %-34s chronicle %02d:%02d sky %02d:%02d (sky %+d min) battle %s pos (%.0f,%.0f) hp %s HUD '%s' toast '%s'" % [label, posmod(t, 1440) / 60, posmod(t, 60),
		sky / 60, posmod(sky, 60), sky - posmod(t, 1440), str(vb.is_active()), p.v.player_actor.global_position.x, p.v.player_actor.global_position.z, str(p.v.player_actor.hp), p.hud_prompt(),
		lbl.text.get_slice("\n", 0) if lbl != null else ""])


func _run() -> void:
	p = QP.new(self, "lord7")
	var b: Dictionary = await p.boot("ruler", 11, "great")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	await _decree("decree_declare_war", "war")
	await p.visit(["side:warband_muster"], [["march:"]], "muster: pledge")
	for i in 3:
		await _hour_at_inn(["stand"])
	await _answer(["stand"])
	await p.sleep_flagon()
	_clk("morning")
	await _hour_at_inn([])                         # 08:00: the march card opens; leave it to the next lines
	_clk("the hour after")
	await _answer(["march_now"])
	var vb := ValleyBattle.of(p.v)
	for i in 40:
		_clk("march +%d frames" % (i * 5))
		if vb.is_active():
			break
		await p.frames(5)
	await p.frames(30)
	_clk("the battle has opened")
	if OS.get_environment("QA_PART") == "hold":     # stand in the line, fight nobody, see it through
		var t_end := Time.get_ticks_msec() + 200000
		var n := 0
		while vb.is_active() and Time.get_ticks_msec() < t_end:
			if n % 150 == 0:
				_clk("battle %d" % n)
			n += 1
			await p.frames(1)
		_clk("battle over")
	else:                                          # the inn, in the middle of it
		await p.press(&"rest_wait")
		await p.frames(6)
		_clk("N in the battle: card '%s'" % String(p.read_card().get("title", "")))
		await p.close_all()
		var e := FlagonDoor.of(p.v).entry()
		await p.run_to((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 2.0)
		QP.LJ.face(p.v, (e["door"] as Vector3) + (e["out_dir"] as Vector3) * 6.0)
		await p.frames(4)
		_clk("walked to the Flagon")
		await p.press(&"interact")
		await p.frames(6)
		p.log_row("E at the Flagon in the battle", "", "E", "", {"card": p.read_card()})
		var got := await p.click_choice(["wait_hour"])
		await p.frames(20)
		_clk("clicked '%s'" % got)
	await p.frames(500)
	_clk("500 frames on")
	_news()
	await _answer(["terms_take_tribute", "terms_"])
	_clk("after the terms")
	quit(0)
