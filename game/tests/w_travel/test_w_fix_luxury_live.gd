extends SceneTree
## AUDIT_2 #3 (docs/cloud/qa/AUDIT_2.md; PLAY_2 R3-T5, R3-T10), cloud W: the luxury run is bounded. QA's trader bought
## luxury at 72-74 in Wilimere and sold it at 240 falling 7 a unit in Belorgard: +1034, +535, +333 a day for two trips,
## against about +75 a day of honest work; the waystone's "here" price was the board, not the stall.
## Played as QA played it (game/tests/qa/qa_play_common.gd): New Journey -> "A Merchant's Life" by clicks (seed 11), E
## and Esc by Input.parse_input_event, card rows clicked, time passed by trips and sleeping at the Flagon.
##   L1  START   the merchant boots with luxury in the pack.
##   L2  HERE    after selling at home, the waystone's "here" for a good is the stall's price now (with the glut).
##   L3  RISK    goods carried for sale show on the trip's line ("draw eyes") and raise its road risk.
##   L4  DEARTH  in Wilimere each luxury bought costs more than the one before.
##   L5  THIN    in Belorgard each luxury sold fetches at least 10% less than the one before (a thin market).
##   L6  BOUND   three days of the run (a trader who stops buying when the margin is gone) earn on average at most
##               twice an honest day (HONEST_DAY_CP). That its first day pays is no longer asked: the Chronicle's prices do
##               not all open at their ceiling now, and this route may stand the other way about (pr/NOTE_W_PRICES.md).
##   L9  WORTH   instead, a waystone that names a good worth carrying is right: bought here at the price it says and sold
##               there, the load brings more than it cost, and no more than twice an honest day.
##   L8  CLOCK   every trip takes the hours the waystone says, by the clock the player sees, and it named the hour of
##               arrival (and that the stalls are shut then, when they are). AUDIT_2 (trader): "3.5 h" took 2 h.
##   L7  SAVE    quick save and load keep Wilimere's dearth (the next unit's price).
## Since QA audit 2 #2 a player has trips only with the country on, where Wilimere has its own ground and stalls
## (test_w_fix_trade_live T7 trades there as he does). This run keeps to the two boards and the bound, which are the same
## ledgers either way, on the ground built anew (ValleyRoadTravel.rebuild_trips). The run between the country's own
## towns, at their own stalls, is test_w_country_run_live.
##   godot --headless --path game --script res://tests/w_travel/test_w_fix_luxury_live.gd
const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const HONEST_DAY_CP := 75     # QA audit 2 (PLAY_2 R3-T8): a forge shift and three stews, once the start stock is gone
const RAW := "Wilimere"

var p: QP
var _passed := 0
var _failed := 0
var _ws: Dictionary = {}     # town -> its waystone as the survey found it: the ground built anew sets it elsewhere
var _town := "Belorgard"
var _clock: Array = []        # each trip: what the waystone said, the visible minute before and after


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")      # the old ground, whatever a new journey gets: see the head
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: Variant = "") -> void:
	var d := str(detail)
	var line := "[%s] %s%s" % [gid, title, ("" if d == "" else " -- " + d.left(600))]
	if cond:
		_passed += 1
		print("  [PASS] " + line)
	else:
		_failed += 1
		print("  [FAIL] " + line)


## Wilimere as a player reads it: with the wide country off the roster's upland town goes by Halungard (ValleyMap.UPLAND_NAME).
static func _source() -> String:
	var up: PackedStringArray = ChronicleFormat.upland_town
	return String(up[1]) if up.size() == 2 and String(up[0]) == RAW else RAW


func _dp() -> ValleyDeedsPresenter:
	return p.v.deeds_presenter


func _sf() -> ValleySurfaces:
	return p.v.session.surfaces


func _stall_count() -> int:
	var r: Object = _dp()._residents()
	var places: Variant = r.get(&"places") if r != null else null
	return int((places as Object).call(&"anchor_count", "market", "stall_front")) if places != null else 0


func _visit_stall(i: int) -> Dictionary:
	var front := _dp().stall_front_at(i, 0.0)
	var r: Object = _dp()._residents()
	var places: Object = r.get(&"places") if r != null else null
	var counter := front
	if places != null and places.call(&"has_anchor", "market", "stall_vendor"):
		var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
		counter = Vector3(vd.x, 0.0, vd.y)
	await p.run_to(front)
	LJ.face(p.v, counter)
	await p.frames(2)
	await p.press(&"interact")
	await p.frames(3)
	return p.read_card()


func _row(c: Dictionary, id: String) -> Dictionary:
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id) == id:
			return ch
	return {}


## The first stall whose card has an enabled row `id`; its card is left open. {} if none.
func _stall_with(id: String) -> Dictionary:
	for i in _stall_count():
		var c := await _visit_stall(i)
		var r := _row(c, id)
		if not r.is_empty() and bool(r.get("on", false)):
			return c
		await p.close_all()
	return {}


func _waystone_card() -> Dictionary:
	if not _ws.has(_town):
		await p.close_all()
		await p.survey("waystone" + _town)
		var ws: Array = p.find(["waystone:admiralty_wayfarer_post"])
		if ws.is_empty():
			return {}
		_ws[_town] = ws[0]
	await p.close_all()
	return await _open_waystone(_ws[_town])


## E at the waystone, and its card. The bridge's warden (cloud U) may stop him before it opens: he gets his toll.
func _open_waystone(ws: Dictionary) -> Dictionary:
	var c := {}
	for _i in 3:
		# Where the stone stands now: on ground built anew it is set a few metres off, after the survey has looked.
		for r: Dictionary in ValleyWaystoneStones.find(p.v).placed.values():
			if String(r["mech"]) == ValleyRoadTravel.TRAVEL_WAYSTONE:
				ws = ws.merged({"at": r["pos"], "stand": r["use"]}, true)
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


func _trip_row(c: Dictionary, town: String) -> Dictionary:
	for ch: Dictionary in c.get("choices", []):
		if String(ch.id).begins_with("trip_") and String(ch.text).contains(town):
			return ch
	return {}


## Takes the trip named `town` from the waystone's card; settles whatever the road put in the way with a plain choice.
func _trip(town: String) -> Dictionary:
	var c := await _waystone_card()
	var row := _trip_row(c, town)
	if row.is_empty():
		return {"ok": false, "card": c}
	var said := String(row.get("text", "")) + " " + String(row.get("hint", ""))
	var t0 := ValleyOrientation.visible_minute(p.v)
	await p.click_choice([String(row.id)])
	_town = town
	await p.frames(4)
	_clock.append({"said": said, "from": t0, "to": ValleyOrientation.visible_minute(p.v)})
	await p.frames(56)
	var met := ""
	var rc := p.read_card()
	for want: String in ["pay", "flee", "refuse", "listen", "help", "ride", "escort"]:
		var r := _row(rc, want)
		if not r.is_empty() and bool(r.get("on", false)):
			met = "%s: %s" % [String(rc.get("title", "")), want]
			await p.click_choice([want])
			break
	await p.close_all()
	return {"ok": true, "row": row, "met": met}


func _lux() -> int:
	return _sf().goods_of(p.v.local_slot, &"luxury")


## Sells every luxury at a Belorgard stall. Returns the copper each unit fetched.
func _sell_all() -> Array:
	var got: Array = []
	if _lux() <= 0:
		return got
	var c := await _stall_with("sell:luxury")
	if c.is_empty():
		return got
	while _lux() > 0:
		var p0 := p.purse()
		if await p.click_choice(["sell:luxury"]) == "":
			break
		got.append(p.purse() - p0)
	await p.close_all()
	return got


func _run() -> void:
	p = QP.new(self, "wlux")
	var b: Dictionary = await p.boot("trade")
	_gate("BOOT", bool(b.get("ok", false)), "New Journey -> A Merchant's Life by button clicks", b)
	if not bool(b.get("ok", false)):
		_finish()
		return
	ValleyRoadTravel.of(p.v).rebuild_trips = true      # the other town on this ground: see the head
	await p.frames(30)
	_gate("L1", _lux() >= 2, "START: the merchant's pack holds luxury", "luxury %d, purse %d" % [_lux(), p.purse()])
	await p.sleep_flagon()

	# Day 0 morning: the start stock of luxury goes at home when the stalls open (it is not the run's profit).
	var end := Time.get_ticks_msec() + 240000
	while float(posmod(p.fine_tick(), 1440)) / 60.0 < 8.05 and Time.get_ticks_msec() < end:
		await p.frames(30)
	var start_sold := await _sell_all()
	# One iron too, so the board's iron is glutted and the waystone's "here" must show it (L2).
	var ic := await _stall_with("sell:iron")
	if not ic.is_empty():
		await p.click_choice(["sell:iron"])
	await p.close_all()
	print("  start luxury sold at home: %s at %s" % [str(start_sold), p.clock()])

	# L2/L3 at the waystone: the line to Wilimere with the pack's goods.
	var wc := await _waystone_card()
	var row := _trip_row(wc, _source())
	var hint := String(row.get("hint", ""))
	var rx := RegEx.create_from_string("Word from there: (.+) fetches (\\d+) coppers? a unit \\(here (\\d+) coppers?\\)")
	var mm := rx.search(hint)
	var here_ok := false
	var here_detail := hint
	if mm != null:
		for g: StringName in ValleySurfaces.BASE_PRICES:
			if ValleySurfaces.display_name(g).to_lower() == mm.get_string(1).to_lower():
				here_ok = int(mm.get_string(3)) == _sf().sell_price_for(p.v.local_slot, g)
				here_detail = "%s: here %s, stall %d | %s" % [String(g), mm.get_string(3), _sf().sell_price_for(p.v.local_slot, g), hint]
	_gate("L2", here_ok, "HERE: the waystone's 'here' is the stall's price now", here_detail)
	var plan: Dictionary = {}
	for d: Dictionary in ValleyRoadTravel.find(p.v).destinations(p.v.local_slot):
		if String(d["name"]) == _source():

			plan = d["plan"]
	var rxr := RegEx.create_from_string("road risk (\\d+)%")
	var rr := rxr.search(hint)
	_gate("L3", hint.contains("draw eyes") and float(plan.get("cargo_danger", 0.0)) > 0.0 and rr != null and int(rr.get_string(1)) == int(round(float(plan.get("encounter_chance", 0.0)) * 100.0)),
		"RISK: the pack's goods show on the trip's line and add to its road risk", "cargo %d cp, +%.2f danger, %s | %s" % [int(plan.get("cargo_cp", 0)), float(plan.get("cargo_danger", 0.0)), str(plan.get("encounter_chance")), hint])
	await p.close_all()

	# The run starts with the dawn, as QA's trader started it: who sets out at eight comes after the luxury stall's
	# keeper has left it (a trip takes the hours it says now, L8).
	await p.sleep_flagon()

	# Three days of the run.
	var nets: Array = []
	var buys_d1: Array = []
	var sells_d1: Array = []
	for day in 3:
		var purse0 := p.purse()
		var told := 0
		var go := await _trip(_source())
		print("  day %d: to %s at %s, road '%s'" % [day + 1, _source(), p.clock(), String(go.get("met", ""))])
		# What Belorgard pays, as Wilimere's waystone tells it (the trader's knowledge).
		var bc := await _waystone_card()
		var brow := _trip_row(bc, "Belorgard")
		var bm := rx.search(String(brow.get("hint", "")))
		if bm != null and bm.get_string(1).to_lower() == ValleySurfaces.display_name(&"luxury").to_lower():
			told = int(bm.get_string(2))
		else:
			told = _sf().sell_price(&"luxury") * 3   # no word: a guess from the old gap
		await p.close_all()
		var bought: Array = []
		var c := await _stall_with("buy:luxury")
		for _w in 4:                          # its keeper is about the square at midday: the trader waits an hour
			if not c.is_empty():
				break
			await p.press(&"rest_wait")
			await p.frames(2)
			await p.click_choice(["wait_hour"])
			await p.close_all()
			c = await _stall_with("buy:luxury")
		if not c.is_empty():
			for k in 6:
				var price := _sf().buy_price(&"luxury")
				if price >= int(float(told) * (1.0 - 0.12 * float(k))) - 10:
					break
				var p0 := p.purse()
				if await p.click_choice(["buy:luxury"]) == "":
					break
				bought.append(p0 - p.purse())
		await p.close_all()
		if day == 0:
			buys_d1 = bought
			var next0 := _sf().buy_price(&"luxury")
			await p.press(&"quick_save")
			await p.frames(4)
			await p.press(&"quick_load")
			await p.frames(12)
			_gate("L7", _sf().buy_price(&"luxury") == next0 and next0 > int(bought[0] if not bought.is_empty() else 0),
				"SAVE: quick save and load keep Wilimere's dearth", "next unit %d before, %d after" % [next0, _sf().buy_price(&"luxury")])
		var back := await _trip("Belorgard")
		print("  day %d: bought %s (told %d), home at %s, road '%s'" % [day + 1, str(bought), told, p.clock(), String(back.get("met", ""))])
		var sold := await _sell_all()
		if day == 0:
			sells_d1 = sold
		nets.append(p.purse() - purse0)
		print("  day %d: sold %s, net %d" % [day + 1, str(sold), p.purse() - purse0])
		await p.sleep_flagon()
	var rising := buys_d1.size() >= 2
	for i in range(1, buys_d1.size()):
		rising = rising and int(buys_d1[i]) > int(buys_d1[i - 1])
	_gate("L4", rising, "DEARTH: each luxury bought in %s costs more than the one before" % _source(), str(buys_d1))
	if sells_d1.size() < 2:
		sells_d1 = start_sold + sells_d1
	var thin := sells_d1.size() >= 2
	for i in range(1, sells_d1.size()):
		thin = thin and int(sells_d1[i]) <= int(float(sells_d1[i - 1]) * 0.9)
	_gate("L5", thin, "THIN: each luxury sold at home fetches at least 10% less than the one before", str(sells_d1))
	var mean := 0.0
	for n: Variant in nets:
		mean += float(n) / float(maxi(nets.size(), 1))
	_gate("L6", nets.size() == 3 and mean <= 2.0 * HONEST_DAY_CP,
		"BOUND: three days of the run earn on average at most twice an honest day (%d)" % (2 * HONEST_DAY_CP), "nets %s, mean %.0f" % [str(nets), mean])
	await _worth()
	var rh := RegEx.create_from_string("([0-9.]+) h\\)")
	var ra := RegEx.create_from_string("be there about (\\d\\d):(\\d\\d)")
	var bad: Array = []
	for t: Dictionary in _clock:
		var mh := rh.search(String(t.said))
		var ma := ra.search(String(t.said))
		var took := int(t.to) - int(t.from)
		var arr := (int(ma.get_string(1)) * 60 + int(ma.get_string(2))) if ma != null else -999
		var off := absi(posmod(int(t.to) - arr + 720, 1440) - 720)
		var shut_ok := String(t.said).contains("stalls are shut") == not ValleyDeedsPresenter.stalls_kept_at(arr)
		if mh == null or absf(float(took) - float(mh.get_string(1)) * 60.0) > 10.0 or off > 10 or not shut_ok:
			bad.append({"took": took, "arr": arr, "off": off, "said": String(t.said).left(160)})
	_gate("L8", _clock.size() >= 6 and bad.is_empty(), "CLOCK: every trip takes the hours the waystone says and ends at the hour it names",
		"%d trips; bad %s; first '%s'" % [_clock.size(), str(bad), String((_clock[0] as Dictionary).said) if not _clock.is_empty() else ""])
	_finish()


## L9: the trader carries what the waystone calls worth carrying, to the town where it gains most.
func _worth() -> void:
	var rx := RegEx.create_from_string("Worth carrying there: (.+), (\\d+) coppers? at the stalls here and (\\d+) coppers? there")
	var end := Time.get_ticks_msec() + 240000
	while float(posmod(p.fine_tick(), 1440)) / 60.0 < 8.05 and Time.get_ticks_msec() < end:
		await p.frames(30)
	var c := await _waystone_card()
	var best := {}
	for ch: Dictionary in c.get("choices", []):
		var m := rx.search(String(ch.get("hint", ""))) if String(ch.id).begins_with("trip_") else null
		if m != null:
			print("  worth: %s" % m.get_string(0))
			if best.is_empty() or int(m.get_string(3)) - int(m.get_string(2)) > int(best.there) - int(best.here):
				best = {"label": m.get_string(1), "here": int(m.get_string(2)), "there": int(m.get_string(3)), "row": String(ch.text)}
	await p.close_all()
	if best.is_empty():
		_gate("L9", false, "WORTH: some town is worth a load from here")
		return
	var good := ""
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if ValleySurfaces.display_name(g).to_lower() == String(best.label):
			good = String(g)
	var town := ""
	for d: Dictionary in ValleyRoadTravel.find(p.v).destinations(p.v.local_slot):
		if String(best.row).contains(String(d["name"])):
			town = String(d["name"])
	var asked := _sf().buy_price_for(p.v.local_slot, StringName(good))
	var had := _sf().goods_of(p.v.local_slot, StringName(good))
	var cost := 0
	await _stall_with("buy:" + good)
	for k in 6:
		if _sf().buy_price_for(p.v.local_slot, StringName(good)) >= int(float(best.there) * (1.0 - 0.12 * float(k))):
			break
		var p0 := p.purse()
		if await p.click_choice(["buy:" + good]) == "":
			break
		cost += p0 - p.purse()
	await p.close_all()
	var carried := _sf().goods_of(p.v.local_slot, StringName(good)) - had
	await _trip(town)
	var got := 0
	var first := 0
	await _stall_with("sell:" + good)
	for k in carried:
		var p1 := p.purse()
		if await p.click_choice(["sell:" + good]) == "":
			break
		first = p.purse() - p1 if k == 0 else first
		got += p.purse() - p1
	await p.close_all()
	_gate("L9", asked == int(best.here) and carried > 0 and got > cost and got - cost <= 2 * HONEST_DAY_CP,
		"WORTH: what the waystone calls worth carrying costs what it says and pays there, within twice an honest day",
		"%s to %s: said %d (the stall %d) and %d; %d bought for %d, sold for %d, the first at %d" % [good, town, int(best.here), asked, int(best.there), carried, cost, got, first])


func _finish() -> void:
	print("W FIX LUXURY: %d passed, %d failed" % [_passed, _failed])
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	await process_frame
	quit(1 if _failed > 0 else 0)
