extends SceneTree
## QA play 2, round 3 (AUDIT_2), the TRADER on the repaired tree (W fix-trade, X fix-forge merged). New Journey ->
## "A Merchant's Life" by button clicks; then keys (walk by W held + camera turned, E, Esc, F5/F9) and card clicks:
##   - the pack at the start; every stall counted open/shut at arrival (18:xx) and at 08:00, 12:00 and 15:00;
##   - at an open stall: sell cloth three times (does Belorgard's board fall?), buy a good of the stall's line, then
##     buy-and-sell the same good back five times (a runaway loop?);
##   - the wayfarers' waystone: what each trip says a good fetches there; travel; sell there at the told price; buy
##     there; back; sell at home;
##   - the forge's shift ("Work at the Smithy") pressed three times a day (once a day? hours?), the kitchen loop;
##   - nights at the Flagon to about +61 h; purse per game day.
## Locating a stall uses the presenter's stall fronts (a map, not a player act); getting there is by keys.
##   godot --headless --path game --script res://tests/qa2/qa_play_trader4.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var samples: Array = []
var stall_counts: Array = []
var trade_log: Array = []
var day_purse: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _dp() -> ValleyDeedsPresenter:
	return p.v.deeds_presenter


func _places() -> Object:
	var r: Object = _dp()._residents()
	var places: Variant = r.get(&"places") if r != null else null
	return places as Object


func _stall_count() -> int:
	var places := _places()
	return int(places.call(&"anchor_count", "market", "stall_front")) if places != null else 0


## Walk by keys to stall i's front, face its counter, E. {open, card, toast, prompt}.
func _visit_stall(i: int) -> Dictionary:
	var front := _dp().stall_front_at(i, 0.0)
	var places := _places()
	var counter := front
	if places != null and places.call(&"has_anchor", "market", "stall_vendor"):
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		counter = Vector3(vd.x, 0.0, vd.y)
	await p.run_to(front)
	LJ.face(p.v, counter)
	await p.frames(3)
	var prompt := p.hud_prompt()
	var t0 := int(p.v.hud.toasts_shown)
	await p.press(&"interact")
	await p.frames(4)
	var c := p.read_card()
	var toast := ""
	if int(p.v.hud.toasts_shown) > t0:
		var lbl: Label = p.v.hud.get(&"_status_toast_lbl")
		toast = lbl.text.get_slice("\n", 0) if lbl != null else ""
	var open := not c.is_empty() and String(c.get("title", "")).contains("Stall")
	return {"open": open, "card": c, "toast": toast, "prompt": prompt, "i": i}


func _count_open(label: String) -> Dictionary:
	var n := _stall_count()
	var open := 0
	var lines: Array = []
	var first := -1
	for i in n:
		var r := await _visit_stall(i)
		if bool(r.open):
			open += 1
			if first < 0:
				first = i
		lines.append("%d:%s" % [i, ("open '%s'" % String(r.card.title)) if bool(r.open) else ("shut: HUD '%s' toast '%s' card '%s'" % [String(r.prompt), String(r.toast), String(r.card.get("title", ""))])])
		await p.close_all()
	var row := {"label": label, "t": p.clock(), "open": open, "n": n, "first": first, "lines": lines}
	stall_counts.append(row)
	p.log_row("the stalls (%s)" % label, "", "E at each of %d stalls" % n, "open %d of %d: %s" % [open, n, "; ".join(lines).left(900)])
	return row


func _choice(c: Dictionary, prefix: String) -> Dictionary:
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id).begins_with(prefix):
			return ch
	return {}


func _num(text: String) -> int:
	var rx := RegEx.create_from_string("(\\d+)")
	var all := rx.search_all(text)
	return int(all[all.size() - 1].get_string(1)) if not all.is_empty() else -1


## At an open stall i: sell `good` n times, logging what the card said, what was paid and the board price.
func _sell_n(i: int, good: String, n: int, label: String) -> Array:
	var out: Array = []
	var sf: ValleySurfaces = p.v.session.surfaces
	var r := await _visit_stall(i)
	if not bool(r.open):
		p.log_row(label, String(r.prompt), "E", "stall %d not open: %s" % [i, String(r.toast)])
		await p.close_all()
		return out
	for k in n:
		var c := p.read_card()
		var row := _choice(c, "sell:" + good)
		if row.is_empty() or not bool(row.on):
			p.log_row(label, "", "sell %s" % good, "no enabled sell row (offered %s)" % str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.id))))
			break
		var p0 := p.purse()
		var b0 := sf.buy_price(StringName(good))
		var s0 := sf.sell_price(StringName(good))
		await p.click_choice(["sell:" + good])
		var e := {"what": "sell", "good": good, "card_said": String(row.text), "paid": p.purse() - p0, "board_buy": "%d->%d" % [b0, sf.buy_price(StringName(good))],
			"board_sell": "%d->%d" % [s0, sf.sell_price(StringName(good))], "town": String(p.v.session.settlement_name()), "t": p.clock()}
		out.append(e)
		trade_log.append(e)
		p.log_row(label, "", "click sell:%s" % good, JSON.stringify(e))
		if not p.card_open():
			r = await _visit_stall(i)
	await p.close_all()
	return out


## At stall i: buy `good` then sell it back, n rounds (a runaway loop?).
func _buy_sell_loop(i: int, good: String, n: int) -> int:
	var sf: ValleySurfaces = p.v.session.surfaces
	var p0 := p.purse()
	for k in n:
		var r := await _visit_stall(i)
		if not bool(r.open):
			p.log_row("loop", String(r.prompt), "E", "stall %d not open: %s" % [i, String(r.toast)])
			await p.close_all()
			break
		var pb := p.purse()
		var bp := sf.buy_price(StringName(good))
		var got := await p.click_choice(["buy:" + good])
		if not p.card_open():
			r = await _visit_stall(i)
		var pm := p.purse()
		var sold := await p.click_choice(["sell:" + good])
		var e := {"what": "loop", "k": k, "good": good, "bought": got != "", "buy_paid": pb - pm, "board_buy_was": bp, "sold": sold != "",
			"sell_got": p.purse() - pm, "net": p.purse() - pb, "t": p.clock()}
		trade_log.append(e)
		p.log_row("buy-sell loop", "", "buy then sell %s at stall %d" % [good, i], JSON.stringify(e))
		await p.close_all()
	p.log_row("buy-sell loop", "", "%d rounds of %s" % [n, good], "purse %d -> %d (%+d)" % [p0, p.purse(), p.purse() - p0])
	return p.purse() - p0


## The forge's shift: walk to the smithy by keys, step round until the HUD says "Work at the Smithy", E `n` times.
func _forge_shift(n: int, label: String) -> void:
	var sp: Vector3 = p.v.world.smithy_pos
	await p.run_to(sp + Vector3(0, 0, 4.5))
	var said := p.hud_prompt()
	if not said.containsn("Work at the Smithy"):
		said = await p.find_prompt(sp, 4.5, "Work at the Smithy")
	if said == "":
		p.log_row(label, p.hud_prompt(), "look for 'Work at the Smithy'", "NOT FOUND on a 4.5 m ring round the smithy")
		return
	for k in n:
		await p.e_probe("%s press %d" % [label, k + 1])
		await p.close_all()


func _waystone_read(label: String) -> Dictionary:
	var ws: Array = p.find(["waystone:admiralty_wayfarer_post"])
	if ws.is_empty():
		p.log_row(label, "", "look for the waystone", "NOT FOUND")
		return {}
	await p.go_to_point(ws[0])
	var said := p.hud_prompt()
	await p.press(&"interact")
	await p.frames(4)
	var c := p.read_card()
	p.log_row(label, said, "E", "opened '%s'" % String(c.get("title", "")), {"card": c})
	for ch: Dictionary in c.get("choices", []):
		print("      trip: %s | %s | hint: %s" % [String(ch.id), String(ch.text), String(ch.hint).replace("\n", " / ")])
	return c


func _sample_day(label: String) -> void:
	var st := p.state()
	var r := {"label": label, "t": p.clock(), "purse": st.purse, "inv": st.inv, "prices": st.prices}
	day_purse.append(r)
	print("[trader4] DAY " + JSON.stringify(r))


func _run() -> void:
	p = QP.new(self, "trader4")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	var st0 := p.state()
	p.log_row("arrival", p.hud_prompt(), "(arrive)", "purse %d, pack %s, who %s" % [p.purse(), str(st0.inv), String(b.who)])
	samples.append(p.sample("start"))
	_sample_day("start")
	await p.survey("arrival")
	# --- first hour: a merchant looks round
	await p.open_panel(&"open_character")
	await p.open_panel(&"open_journal")
	await p.visit(["deeds:board"], [], "notice board")
	var c18 := await _count_open("arrival %02d:%02d" % [int(p.hour()), int(fmod(p.hour(), 1.0) * 60)])
	if int(c18.first) >= 0:
		await _sell_n(int(c18.first), "cloth", 2, "evening sale")
	await _waystone_read("waystone (read prices)")
	await p.close_all()
	await _forge_shift(3, "forge shift (evening)")
	await p.visit(["rehost:prop:flagon_kitchen"], [["buy"], ["make", "cook"], ["sell"]], "kitchen loop 1")
	await p.visit(["rehost:prop:flagon_kitchen"], [["buy"], ["make", "cook"], ["sell"]], "kitchen loop 2")
	await p.visit(["rumours:sign", "rumour"], [], "rumours")
	samples.append(p.sample("1h"))
	# --- the night
	await p.sleep_flagon()
	_sample_day("morning d2")
	await p.wait_until_hour(8.0, 300.0)
	var c8 := await _count_open("08:00")
	var at := int(c8.first)
	if at >= 0:
		var r := await _visit_stall(at)
		p.log_row("stall %d" % at, String(r.prompt), "E (read)", "card '%s'" % String(r.card.get("title", "")), {"card": r.card})
		await p.close_all()
		await _sell_n(at, "cloth", 3, "sell cloth at home")
		# what does this stall sell beyond grain?
		var line := ""
		for ch: Dictionary in r.card.get("choices", []):
			if String(ch.id).begins_with("buy:") and bool(ch.on):
				line = String(ch.id).trim_prefix("buy:")
				break
		if line != "":
			await _buy_sell_loop(at, line, 5)
	await _forge_shift(2, "forge shift (morning d2)")
	await p.wait_until_hour(12.0, 420.0)
	await _count_open("12:00")
	await p.wait_until_hour(15.0, 300.0)
	var c15 := await _count_open("15:00")
	await p.quick_save_load()
	# --- learn and travel
	var wc := await _waystone_read("waystone (choose a trip)")
	var rx := RegEx.create_from_string("Word from there: (.+) fetches (\\d+) cp a unit \\(here (\\d+)\\)")
	var best := {}
	for ch: Dictionary in wc.get("choices", []):
		if not String(ch.id).begins_with("trip_") or not bool(ch.on):
			continue
		var mm := rx.search(String(ch.hint))
		if mm == null:
			continue
		var gain := int(mm.get_string(2)) - int(mm.get_string(3))
		if best.is_empty() or gain > int(best.gain):
			best = {"id": String(ch.id), "text": String(ch.text), "good": mm.get_string(1), "there": int(mm.get_string(2)), "here": int(mm.get_string(3)), "gain": gain}
	p.log_row("waystone", "", "choose", "best told: %s" % str(best))
	var home := String(p.v.session.settlement_name())
	var p_trip := p.purse()
	if not best.is_empty():
		await p.click_choice([String(best.id)])
		await p.frames(60)
		await p.close_all()
		var town := String(p.v.session.settlement_name())
		p.log_row("after the trip", p.hud_prompt(), "arrive", "in '%s' (was '%s'), purse %d->%d, at %s" % [town, home, p_trip, p.purse(), str(p.v.player_actor.global_position)])
		_sample_day("arrived away")
		await p.survey("away")
		var ca := await _count_open("away")
		if int(ca.first) >= 0:
			var gid := ""
			for g: StringName in ValueSurfacesHelper.goods():
				if ValleySurfaces.display_name(g).to_lower() == String(best.good).to_lower():
					gid = String(g)
			if gid != "":
				await _sell_n(int(ca.first), gid, 3, "sell %s away" % gid)
			await _sell_n(int(ca.first), "cloth", 2, "sell cloth away")
			var r2 := await _visit_stall(int(ca.first))
			p.log_row("away stall", String(r2.prompt), "E (read)", "card '%s'" % String(r2.card.get("title", "")), {"card": r2.card})
			await p.close_all()
		var back := await _waystone_read("waystone away (home?)")
		var home_trip := ""
		for ch: Dictionary in back.get("choices", []):
			if String(ch.id).begins_with("trip_") and bool(ch.on) and String(ch.text).contains(home):
				home_trip = String(ch.id)
		if home_trip == "":
			for ch: Dictionary in back.get("choices", []):
				if String(ch.id).begins_with("trip_") and bool(ch.on):
					home_trip = String(ch.id)
					break
		if home_trip != "":
			await p.click_choice([home_trip])
			await p.frames(60)
		await p.close_all()
		p.log_row("trip back", p.hud_prompt(), "arrive", "in '%s'" % String(p.v.session.settlement_name()))
	_sample_day("back")
	# --- to +61 h: nights, a trade day each day
	var guard := 0
	while p.tick() - p.start_tick < 61 * 60 and guard < 4:
		guard += 1
		await p.sleep_flagon()
		_sample_day("morning %d" % guard)
		if p.tick() - p.start_tick >= 1800 and not samples.any(func(x: Dictionary) -> bool: return String(x.label) == "30h"):
			samples.append(p.sample("30h"))
		await p.wait_until_hour(8.0, 200.0)
		var cm := await _count_open("morning %d" % guard)
		if int(cm.first) >= 0:
			for g: String in ["cloth", "iron", "luxury"]:
				await _sell_n(int(cm.first), g, 2, "morning %d sell %s" % [guard, g])
		await _forge_shift(2, "forge shift (morning %d)" % guard)
		await p.visit(["rehost:prop:flagon_kitchen"], [["buy"], ["make", "cook"], ["sell"]], "kitchen morning %d" % guard)
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "stalls": stall_counts, "trades": trade_log, "days": day_purse})
	quit(0)


class ValueSurfacesHelper:
	static func goods() -> Array:
		return ValleySurfaces.BASE_PRICES.keys()
