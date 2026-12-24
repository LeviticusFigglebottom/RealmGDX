extends SceneTree
## Audit 1 item 5 (docs/cloud/AUDIT1_ORDERS.md, cloud W): the merchant has something to trade. QA's trader
## (docs/cloud/qa/play/PLAY_2.md section 1) started "A Merchant's Life" with an empty pack, met stalls that sold only
## grain and were unmanned at 15:00, and moved the purse by 0 in six buy/sell rounds; the board never moved.
## Played as QA played it (game/tests/qa/qa_play_common.gd): Title -> New Journey -> "A Merchant's Life" -> Begin
## Journey by button clicks (seed 11 typed), the interact key and Esc through Input.parse_input_event, card choices
## clicked, the body walked along the ground (LifeJourney's stand-walk, as every driver does), time passed only by
## sleeping at the Flagon and standing still.
##   T1  START     the merchant's pack holds goods to trade (cloth, iron, luxury).
##   T2  CARD      a manned stall's card offers its own line of goods (a buy row beyond grain) and buys what the
##                 pack holds (a sell row per good, at the market's sell price).
##   T3  SELL      selling cloth at the stall pays the card's price into the purse, and each unit sold lowers
##                 Belorgard's board price for cloth (the next buyer and seller see it).
##   T4  BUY       buying a good of the stall's line takes its price from the purse and puts it in the pack.
##   T5  HOURS     by day the stalls are kept: at about 08:00, 12:00 and 15:00 most stall fronts open a card.
##   T6  LEARN     the wayfarers' waystone tells, for a destination, what a good in the pack fetches there and here.
##   T7  AWAY      after the trip, a stall there pays the price the waystone told (the glut of home stays home),
##                 so buying in one town and selling in another earns or loses by a price you could have learnt.
##   (Played with the wide country on, REALM_REGION=1: without it there is no other town to trade with, and the
##   waystone offers no trip: QA audit 2 #2, test_z_audit2 ZB1. T7's stalls are that town's own.)
##   T8  SAVE      quick save and load keep the pack and the glutted board.
##   godot --headless --path game --script res://tests/w_travel/test_w_fix_trade_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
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


func _dp() -> ValleyDeedsPresenter:
	return p.v.deeds_presenter


func _places() -> Object:
	var r: Object = _dp()._residents()
	var places: Variant = r.get(&"places") if r != null else null
	return places as Object


func _stall_count() -> int:
	var places := _places()
	if places == null:
		return 0
	return int((places as Object).call(&"anchor_count", "market", "stall_front"))


## Walks to stall i's front, faces its counter and presses E. {open, card, toast, prompt}.
func _visit_stall(i: int) -> Dictionary:
	var front := _dp().stall_front_at(i, 0.0)
	var places := _places()
	var counter := front
	if places != null and places.call(&"has_anchor", "market", "stall_vendor"):
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		counter = Vector3(vd.x, 0.0, vd.y)
	await p.run_to(front)
	LJ.face(p.v, counter)
	await p.frames(2)
	var prompt := p.v.interact_prompt()
	var t0 := int(p.v.hud.toasts_shown)
	await p.press(&"interact")
	await p.frames(3)
	var c := p.read_card()
	var toast := ""
	if int(p.v.hud.toasts_shown) > t0:
		var lbl: Label = p.v.hud.get(&"_status_toast_lbl")
		toast = lbl.text.get_slice("\n", 0) if lbl != null else ""
	var open := not c.is_empty() and String(c.get("title", "")).contains("Stall")
	if not open:
		toast += " | modal '%s' target '%s' card '%s' keeper %s" % [p.modal_state(), String(p.v.interact_target().get("id", "")), String(c.get("title", "")), _claimer()]
	return {"open": open, "card": c, "toast": toast, "prompt": prompt, "i": i}


## Who keeps stall i by the schedule, and what they are doing now (a note for the log, not a player act).
func _claimer() -> String:
	var r: Object = _dp()._residents()
	if r == null:
		return "?"
	var out: Array = []
	for a: Variant in r.get(&"agents"):
		var k := String(a.person.get("key", "")) if a.get("person") is Dictionary else ""
		if k in ["maelis_coin", "vela_loom", "dain_copper", "tessa_road", "harl_tenpenny"]:
			out.append("%s:%s/%s/%s@(%.1f,%.1f)" % [k.get_slice("_", 0), String(a.activity), String(a.phase), String(a.get("slot_key")).get_slice(":", 2), a.pos.x, a.pos.z])
	return "(%s)" % ", ".join(out)


## The country's town he has come to: each of its stalls in turn, walked to, E pressed. The first with a card that has
## `want` on it: {card, at} ({} when none).
func _town_stall(want: String) -> Dictionary:
	var v := p.v
	for _i in 1800:                                  # held until the ground there is live
		if not v.world.is_held(v.player_actor):
			break
		await p.frames(1)
	await p.frames(30)
	var sid := int(v.session.active_settlement_id)
	for pt: Dictionary in SettlementServices.points_of(SettlementServices.design_of(v), SettlementServices.kit_of(v)):
		if String(pt["kind"]) != "stall" or int((pt["rec"] as Dictionary).get("settlement_id", 0)) != sid:
			continue
		var at: Vector3 = pt["pos"]
		for k in 8:
			var ang := TAU * float(k) / 8.0
			LJ.stand(v, at + Vector3(sin(ang), 0.0, cos(ang)) * 1.6, at)      # set down there: a straight run from the road's end meets houses, and the price is what is asked
			LJ.face(v, at)
			for _h in 1800:                          # held until the ground there is live: no key acts till then
				if not v.world.is_held(v.player_actor):
					break
				await p.frames(1)
			await p.frames(6)
			if not p.v.interact_prompt().contains("Trade"):
				continue
			await p.press(&"interact")
			await p.frames(4)
			var c := p.read_card()
			print("  [there] %s at %s: %s" % [String(c.get("title", "")), str(at), str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return String(x.id)))])
			if not _choice(c, want).is_empty():
				return {"card": c, "at": at}
			await p.close_all()
			break
	return {}


func _choice(c: Dictionary, prefix: String) -> Dictionary:
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id).begins_with(prefix):
			return ch
	return {}


func _count_open(label: String) -> Dictionary:
	var n := _stall_count()
	var open := 0
	var lines: Array = []
	var first_open := -1
	for i in n:
		var r := await _visit_stall(i)
		if bool(r.open):
			open += 1
			if first_open < 0:
				first_open = i
		lines.append("%d:%s" % [i, ("open " + String(r.card.title)) if bool(r.open) else ("shut '" + String(r.toast).get_slice(' | ', 1) + "' prompt '" + String(r.prompt) + "'")])
		await p.close_all()
	print("  [%s] %s stalls open %d of %d: %s" % [label, p.clock(), open, n, str(lines)])
	return {"open": open, "n": n, "first": first_open, "lines": lines}


## The good a card names (its display name, lower case), "" when none.
static func _good_named(label: String) -> String:
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if ValleySurfaces.display_name(g).to_lower() == label.strip_edges().to_lower():
			return String(g)
	return ""


func _hour() -> float:
	return float(posmod(p.fine_tick(), 1440)) / 60.0


## Stands still (the walked clock runs on frames) until the hour of day is at least `h` (at most `cap_s` real s).
func _wait_until(h: float, cap_s: float) -> void:
	var end := Time.get_ticks_msec() + int(cap_s * 1000.0)
	while _hour() < h and Time.get_ticks_msec() < end:
		await p.frames(30)


func _run() -> void:
	p = QP.new(self, "wtrade")
	var b: Dictionary = await p.boot("trade")
	_gate("BOOT", bool(b.get("ok", false)) and String(b.get("experience_id", "")) == "trade", "New Journey -> A Merchant's Life by button clicks", b)
	if not bool(b.get("ok", false)):
		_finish()
		return
	await p.frames(30)
	var st := p.state()
	var inv: Dictionary = st.inv
	_gate("T1", int(inv.get("cloth", 0)) >= 6 and int(inv.get("iron", 0)) >= 4 and int(inv.get("luxury", 0)) >= 2,
		"START: the merchant's pack holds goods to trade", "inv %s purse %d at %s" % [str(inv), int(st.purse), p.clock()])

	# The first night (QA arrived at 18:00: the stalls close): sleep at the Flagon to the morning.
	var slept := await p.sleep_flagon()
	print("  slept %d min, now %s" % [slept, p.clock()])
	await _wait_until(8.0, 240.0)
	var m8 := await _count_open("08:00")

	# T2-T4 at the first open stall.
	var at := int(m8.first)
	var r := {}
	if at >= 0:
		r = await _visit_stall(at)
	var c: Dictionary = r.get("card", {})
	var sell_cloth := _choice(c, "sell:cloth")
	var buy_other := {}
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id).begins_with("buy:") and not String(ch.id).ends_with("grain") and bool(ch.on):
			buy_other = ch
			break
	_gate("T2", not sell_cloth.is_empty() and not _choice(c, "sell:iron").is_empty() and not _choice(c, "sell:luxury").is_empty() and not buy_other.is_empty(),
		"CARD: the stall offers its own goods and buys what the pack holds", "%s: %s" % [String(c.get("title", "")), str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return String(x.id) + "=" + String(x.text)))])
	var sf: ValleySurfaces = p.v.session.surfaces
	var pays: Array = []
	var prices: Array = [sf.buy_price(&"cloth")]
	var cards_said: Array = []
	for k in 3:
		var cc := p.read_card()
		var row := _choice(cc, "sell:cloth")
		cards_said.append(String(row.get("text", "")))
		var p0 := p.purse()
		var said := await p.click_choice(["sell:cloth"])
		pays.append(p.purse() - p0)
		prices.append(sf.buy_price(&"cloth"))
		if said == "":
			break
	var falls := prices.size() == 4 and int(prices[3]) < int(prices[0]) and int(prices[1]) <= int(prices[0]) and int(prices[2]) <= int(prices[1])
	var told_paid := pays.size() == 3 and int(pays[0]) > 0 and String(cards_said[0]).contains(str(int(pays[0])))
	_gate("T3", falls and told_paid and int(p.state().inv.get("cloth", 0)) == int(inv.get("cloth", 0)) - 3,
		"SELL: three cloth sold at the card's price, and Belorgard's board price of cloth falls with each", "paid %s, card said %s, board cloth %s" % [str(pays), str(cards_said), str(prices)])
	var bid := String(buy_other.get("id", ""))
	var bg := bid.trim_prefix("buy:")
	var g0 := int(p.state().inv.get(bg, 0))
	var pb0 := p.purse()
	var bprice := sf.buy_price_for(p.v.local_slot, StringName(bg)) if bg != "" else 0
	if bid != "":
		await p.click_choice([bid])
	_gate("T4", bid != "" and int(p.state().inv.get(bg, 0)) == g0 + 1 and pb0 - p.purse() == bprice,
		"BUY: a good of the stall's own line from the purse into the pack", "%s: %d -> %d, purse %d -> %d (price %d)" % [bg, g0, int(p.state().inv.get(bg, 0)), pb0, p.purse(), bprice])
	await p.close_all()

	# T5: the stalls by day.
	await _wait_until(12.0, 420.0)
	var m12 := await _count_open("12:00")
	await _wait_until(15.0, 300.0)
	var m15 := await _count_open("15:00")
	# Keepers the lord has called up are gone from the town, and their stalls say so (AUDIT_2 R3-L8): most of the others.
	var gone := (p.v.session.get(&"realm_watch") as RealmWatch).levied_keepers().size() if p.v.session.get(&"realm_watch") is RealmWatch else 0
	var need := maxi(1, int(ceil(float(int(m8.n) - gone) * 0.6)))
	# At noon one of them may be off his stall: he eats, or meets a cart (ValleyDeedsPresenter.stalls_kept_at says so).
	# So may one at eight, still on her way there (next6, seed 11: three of the five march with the levy, and of the two left
	# one was walking to her stall at 08:12, the other met a cart at noon). Never nobody, and in the afternoon all of them.
	_gate("T5", int(m8.n) > 0 and int(m8.open) >= maxi(1, need - 1) and int(m12.open) >= maxi(1, need - 1) and int(m15.open) >= need,
		"HOURS: by day most stalls are kept (at least %d of %d at 08:00, 12:00 and 15:00)" % [need, int(m8.n)], "open %d / %d / %d" % [int(m8.open), int(m12.open), int(m15.open)])

	# T6: the waystone tells a price.
	await p.survey("waystone")
	var ws: Array = p.find(["waystone:admiralty_wayfarer_post"])
	var told := {}
	var trip_id := ""
	if not ws.is_empty():
		var wc := await _open_waystone(ws[0])
		var rx := RegEx.create_from_string("Word from there: (.+) fetches (\\d+) coppers? a unit \\(here (\\d+) coppers?\\)")
		for ch: Dictionary in wc.get("choices", []):
			if String(ch.id).begins_with("trip_") and bool(ch.on):
				var mm := rx.search(String(ch.hint))
				var gid := _good_named(mm.get_string(1)) if mm != null else ""
				if gid != "" and int(p.state().inv.get(gid, 0)) > 0:
					told = {"good": mm.get_string(1), "id": gid, "there": int(mm.get_string(2)), "here": int(mm.get_string(3)), "text": String(ch.text), "hint": String(ch.hint)}
					trip_id = String(ch.id)
					break
		_gate("T6", not told.is_empty(), "LEARN: the waystone tells what a good in the pack fetches at a destination and here", str(told) if not told.is_empty() else str(wc.get("choices", [])))
		if trip_id != "":
			await p.click_choice([trip_id])
			await p.frames(60)
			await p.close_all()
			_gate("T7", p.v.world.region != null and p.v.world.hamlet_index_at(p.v.player_actor.global_position) == p.v._hamlet_idx and p.v._hamlet_idx != 0,
				"AWAY: the trip ends at %s, not on Belorgard's square" % p.v.session.settlement_name(), str(p.v.player_actor.global_position))
	else:
		_gate("T6", false, "LEARN: the wayfarers' waystone was not found by the survey")

	# T7: sell there at the price learnt.
	if not told.is_empty():
		var gid := String(told.id)
		var sold_there := -1
		var there_card := ""
		var rr := await _town_stall("sell:" + gid)
		if not rr.is_empty():
			there_card = String(_choice(rr.card, "sell:" + gid).get("text", ""))
			var p0 := p.purse()
			if await p.click_choice(["sell:" + gid]) != "":
				sold_there = p.purse() - p0
			await p.close_all()
		_gate("T7", sold_there == int(told.there),
			"AWAY: a stall in %s pays the %d the waystone told for %s (home's glut stays home)" % [String(p.v.session.settlement_name()), int(told.there), String(told.good)],
			"paid %d, card '%s', told %s" % [sold_there, there_card, str(told)])
	else:
		_gate("T7", false, "AWAY: nothing learnt to check")

	# T8: save and load keep the pack and the board.
	var a := p.state()
	await p.press(&"quick_save")
	await p.frames(4)
	await p.press(&"quick_load")
	await p.frames(12)
	var bb := p.state()
	_gate("T8", str(a.inv) == str(bb.inv) and int(a.purse) == int(bb.purse) and str(a.prices) == str(bb.prices),
		"SAVE: quick save and load keep the pack, the purse and the board", "before %s %s | after %s %s" % [str(a.inv), str(a.prices), str(bb.inv), str(bb.prices)])
	_finish()


func _finish() -> void:
	print("W FIX TRADE: %d passed, %d failed" % [_passed, _failed])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)


## E at the waystone, and its card. The bridge's warden (cloud U) may stop him before it opens: he gets his toll.
func _open_waystone(ws: Dictionary) -> Dictionary:
	var c := {}
	for _i in 3:
		await p.go_to_point(ws)
		await p.press(&"interact")
		await p.frames(4)
		c = p.read_card()
		var ids := (c.get("choices", []) as Array).map(func(ch: Dictionary) -> String: return String(ch.id))
		if not ("pay" in ids and "refuse" in ids):
			return c
		await p.click_choice(["pay"])
		await p.frames(4)
		await p.close_all()
	return c
