extends SceneTree
## QA play 2, round 3 (AUDIT_2), the TRADER, second pass: an arbitrage loop (a morning trip to Wilimere, buy luxury
## there, back, sell at home), three days. Helpers as trader4. On the repaired tree (W fix-trade, X fix-forge merged). New Journey ->
## "A Merchant's Life" by button clicks; then keys (walk by W held + camera turned, E, Esc, F5/F9) and card clicks:
##   - the pack at the start; every stall counted open/shut at arrival (18:xx) and at 08:00, 12:00 and 15:00;
##   - at an open stall: sell cloth three times (does Belorgard's board fall?), buy a good of the stall's line, then
##     buy-and-sell the same good back five times (a runaway loop?);
##   - the wayfarers' waystone: what each trip says a good fetches there; travel; sell there at the told price; buy
##     there; back; sell at home;
##   - the forge's shift ("Work at the Smithy") pressed three times a day (once a day? hours?), the kitchen loop;
##   - nights at the Flagon to about +61 h; purse per game day.
## Locating a stall uses the presenter's stall fronts (a map, not a player act); getting there is by keys.
##   godot --headless --path game --script res://tests/qa2/qa_play_trader5.gd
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
	print("[trader5] DAY " + JSON.stringify(r))


## Takes the waystone trip whose words name `town` (by its card button). Returns the town reached.
func _trip_to(town: String) -> String:
	var c := await _waystone_read("waystone (to %s)" % town)
	var id := ""
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id).begins_with("trip_") and bool(ch.on) and String(ch.text).contains(town):
			id = String(ch.id)
	if id == "":
		await p.close_all()
		return ""
	var p0 := p.purse()
	await p.click_choice([id])
	await p.frames(60)
	for _k in 3:                       # whoever waits on the road opens a card: answered, not shut (audit 3)
		var met := p.read_card()
		if met.is_empty():
			break
		var ans := await p.click_choice(["pay", "listen", "leave", "ride", "help"])
		print("[trader5] ON THE ROAD %s | %s -> clicked %s, purse %d" % [str(met.get("title", "")), str(met.get("body", "")).left(260), ans, p.purse()])
		if ans == "":
			break
		await p.frames(20)
	await p.close_all()
	var here := String(p.v.session.settlement_name())
	p.log_row("trip", p.hud_prompt(), "click " + id, "in '%s', purse %+d" % [here, p.purse() - p0])
	return here


## Every open stall: read its card, buy `good` until the row is off or `cap` bought. Returns units bought.
func _buy_all(good: String, cap: int) -> int:
	var n := 0
	for i in _stall_count():
		var r := await _visit_stall(i)
		if not bool(r.open):
			await p.close_all()
			continue
		p.log_row("stall %d" % i, String(r.prompt), "E (read)", "card '%s'" % String(r.card.title), {"card": r.card})
		while n < cap:
			var row := _choice(p.read_card(), "buy:" + good)
			if row.is_empty() or not bool(row.on):
				break
			var p0 := p.purse()
			if await p.click_choice(["buy:" + good]) == "":
				break
			n += 1
			trade_log.append({"what": "buy", "good": good, "paid": p0 - p.purse(), "town": String(p.v.session.settlement_name()), "t": p.clock()})
			p.log_row("stall %d" % i, "", "buy:" + good, "paid %d (row said '%s')" % [p0 - p.purse(), String(row.text)])
			if not p.card_open():
				r = await _visit_stall(i)
		await p.close_all()
	return n


func _sell_all(good: String) -> int:
	var got := 0
	for i in _stall_count():
		if int(p.state().inv.get(good, 0)) <= 0:
			break
		var out := await _sell_n(i, good, int(p.state().inv.get(good, 0)), "sell %s at stall %d" % [good, i])
		for e: Dictionary in out:
			got += int(e.paid)
	return got


func _run() -> void:
	p = QP.new(self, "trader5")
	var b: Dictionary = await p.boot("trade")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	_sample_day("start")
	for day in 3:
		await p.sleep_flagon()
		_sample_day("morning %d" % (day + 1))
		var away := await _trip_to("Wilimere")
		await p.survey("away %d" % day)
		var p0 := p.purse()
		var bought := await _buy_all("luxury", 12)
		var spent := p0 - p.purse()
		var home := await _trip_to("Belorgard")
		await p.survey("home %d" % day)
		var got := await _sell_all("luxury")
		p.log_row("arbitrage day %d" % (day + 1), "", "luxury: bought %d in %s for %d, sold at home for %d" % [bought, away, spent, got], "net %+d; purse %d" % [got - spent, p.purse()])
		_sample_day("evening %d" % (day + 1))
	await p.finish({"trades": trade_log, "days": day_purse, "stalls": stall_counts})
	quit(0)


class ValueSurfacesHelper:
	static func goods() -> Array:
		return ValleySurfaces.BASE_PRICES.keys()
