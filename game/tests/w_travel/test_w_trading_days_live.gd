extends "res://tests/w_travel/test_w_country_run_live.gd"
## Cloud W (the lead, 25 December): ten trading days between the near country's places and home, by keys, New Journey as it stands. He
## has a horse, the journey's own purse, and what the road posts, the stalls' cards and the keepers' "What sells where" tell him, no more. Each
## morning he reads and asks, buys what he has heard of for the way that earns most with the next one in mind, rides there by the post,
## sells at the stalls, goes on if the day allows, and sups and sleeps at the inn, the cheapest there. His purse each evening is the table of
## docs/cloud/w/TRADING_DAYS.md.
##   TD1  ten evenings, each in a bed, his purse never empty
##   TD2  bed, board and the horse's feed are earned: the ten days end with more than they began
##   TD3  and it is no better than a good errand: at most ERRAND_CP clear a day, on the mean
##   TD4  he sees more than one place, and carries more than one kind of good
##   godot --headless --path game --script res://tests/w_travel/test_w_trading_days_live.gd -- [seed=1] [days=10] [shrewd=1] [preset=free_cities]
## `shrewd=1`: a trader who knows every town's prices and fills his purse's worth with whatever pays: the upper bound.
const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const ERRAND_CP := 75
const KEEP_CP := 20             # what he does not put into wares: bed and supper

var D: RefCounted = null
var tl: TownLife = null
var seed_v := 1
var days := 10
var shrewd := false
var preset := ""                # a people's start by its card in New Journey (free_cities ...); "" the first
var _trace := false
var _kinds := {}
var _spent_on_keep := 0
var _met := PackedStringArray()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	for a in OS.get_cmdline_user_args():
		match a.get_slice("=", 0):
			"seed": seed_v = int(a.get_slice("=", 1))
			"days": days = int(a.get_slice("=", 1))
			"trace": _trace = true
			"preset": preset = a.get_slice("=", 1)
			"shrewd": shrewd = a.get_slice("=", 1) == "1"
	_run.call_deferred()


## The stall's card put away: a country keeper's by its last row, Belorgard's by Esc.
func _shut() -> void:
	await super()
	await _esc_out(v)


func _purse() -> int:
	return v.session.purse.coin(v.local_slot)


func _here_name() -> String:
	return v.session.settlement_name(v.session.active_settlement_id)


func _hour() -> float:
	return posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0


## The stalls he can trade at where he is, in the country or on Belorgard's own market.
func _my_stalls() -> Array:
	if v.world.hamlet_index_at(v.player_actor.global_position) != 0:
		return _stalls() + SettlementServices.carts_of(SettlementServices.design_of(v), LandWorth.day_of(v.session), _hour()).slice(0, 1)
	var out: Array = []
	var res: Object = v.deeds_presenter._residents()
	var places: Object = res.get(&"places") if res != null else null
	if places != null:
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var vd: Vector2 = places.call(&"anchor", "market", "stall_vendor", i)
			out.append({"pos": v.deeds_presenter.stall_front_at(i, 0.0), "keeper": Vector3(vd.x, 0.0, vd.y)})
	return out


func _open_stall(pt: Dictionary) -> Array[String]:
	if not pt.has("keeper"):
		return await _open(pt)
	await _stand(v, pt["pos"], pt["keeper"])
	await _press_action(&"interact")
	await _frames(3)
	return _card_ids(v)


## Sells everything he carries for sale at the stalls that take it. Copper earned.
func _sell_all() -> int:
	var p0 := _purse()
	var slot := v.local_slot
	for pt: Dictionary in _my_stalls():
		var left: Array = _load.keys().filter(func(g: Variant) -> bool: return int(_load[g]) > 0 and sf.goods_of(slot, g) > 0)
		if left.is_empty():
			break
		var ids := await _open_stall(pt)
		if _trace and ids.is_empty():
			print("    to sell %s at %s %.1f h, %s: '%s' %s shut '%s'" % [str(left), _here_name(), _hour(), pt.get("id", "?"), v.interact_prompt(), str(ids), SettlementServices.of(v).shut_line(pt) if not pt.has("keeper") else ""])
		for g: StringName in left:
			while int(_load[g]) > 0 and sf.goods_of(slot, g) > 0:
				var c0 := _purse()
				if not _click(v, "sell:" + String(g)):
					break
				await _frames(2)
				if _purse() <= c0:
					break
				if _trace:
					print("      %s: %s sold for %d" % [_here_name(), g, _purse() - c0])
				_load[g] = int(_load[g]) - 1
		await _shut()
		await _frames(2)
	return _purse() - p0


var _load := {}                 # good -> pieces bought to sell


## Buys `good` until the margin to `there` is gone, or the purse is down to bed and supper. [pieces, copper].
func _buy(good: StringName, there: int, down: float) -> Array:
	var n := 0
	var p0 := _purse()
	for pt: Dictionary in _my_stalls():
		if not ("buy:" + String(good) in await _open_stall(pt)):
			await _shut()
			continue
		for k in 40:
			var ask := int(_ware("buy:" + String(good))[1])
			if ask < 0 or ask >= int(float(there) * maxf(0.0, 1.0 - down * float(n))) or _purse() - ask < KEEP_CP:
				break
			var c0 := _purse()
			if not _click(v, "buy:" + String(good)):
				break
			await _frames(2)
			if _purse() >= c0:
				break
			n += 1
		await _shut()
		break
	_load[good] = int(_load.get(good, 0)) + n
	if n > 0:
		_kinds[good] = true
	return [n, p0 - _purse()]


## What the post names for each town: [{idx, name, good, cost, there, hours, gain (of a small load)}], best first.
func _words() -> Array:
	var rx := RegEx.create_from_string("Worth carrying there: (.+), (\\d+) coppers? at the stalls here and (\\d+) coppers? there")
	var out: Array = []
	var post: Dictionary = await _post()
	await _esc_out(v)                                # Belorgard's waystone has a card of its own: put away, or the stalls' key goes to it
	for i: int in post:
		var m := rx.search(String(post[i]["said"]))
		if m == null:
			continue
		var cost := int(m.get_string(2))
		var there := int(m.get_string(3))
		var units := mini(8, (_purse() - KEEP_CP) / maxi(1, cost))
		var gain := 0
		for k in units:
			gain += maxi(0, int(there * (1.0 - 0.07 * k)) - int(cost * (1.0 + 0.03 * k)))
		out.append({"idx": i, "name": post[i]["name"], "good": StringName(_good_of(m.get_string(1))), "cost": cost, "there": there, "hours": post[i]["hours"], "gain": gain,
			"score": float(gain) / maxf(1.0, float(post[i]["hours"]))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	if _trace and _hour() < 12.0:
		for i: int in post:
			print("    post at %s, %.1f h: %s, %.1f h.%s" % [_here_name(), _hour(), post[i]["name"], post[i]["hours"], post[i]["said"]])
	return [out, post]


## How far one piece more moves the price at the hamlet `idx`, as whoever has traded there knows: [sold, bought].
func _steps(idx: int, g: StringName) -> Array:
	var m := ValleyLand.of(v).market_for(String(g), ValleySurfaces.BP, int(v.session.valley_map.hamlets[idx]["settlement_id"]))
	return [float(ValleyLand.step_of(m, "glut_step_bp", String(g), 300)) / 10000.0, float(ValleyLand.step_of(m, "dearth_step_bp", String(g), 300)) / 10000.0]


func _sid_of(idx: int) -> String:
	return TownLife.VALLEY_SID if idx == 0 else "s%d" % int(v.session.valley_map.hamlets[idx]["settlement_id"])


## What a load from town `a` to town `b` (hamlet indices) would clear with `coin` in hand: [copper, [[good, first price there], ...]].
## Only what a stall in `a` lays out, and of it what lies there. `only`: the goods he has heard of; empty for whoever knows all.
func _load_of(a: int, b: int, coin: int, only: Array) -> Array:
	var shelf := {}
	if a != 0:
		shelf = SettlementServices.shelves_of(v, int(v.session.valley_map.hamlets[a]["settlement_id"]), v.session.chronicle, v.session).get("goods", {})
	var rows: Array = []
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if (a != 0 and not shelf.has(String(g))) or (not only.is_empty() and not only.has(g)):
			continue
		var pa := TownBoard.prices(tl, v, _sid_of(a), g)
		var pb := TownBoard.prices(tl, v, _sid_of(b), g)
		var sum := 0
		var cost := 0
		var up := float(_steps(a, g)[1])
		var down := float(_steps(b, g)[0])
		for k in mini(24, int(pa[2])):
			var ask := int(int(pa[0]) * (1.0 + up * k))
			var give := int(int(pb[1]) * maxf(0.0, 1.0 - down * k))
			if give <= ask or cost + ask > coin:
				break
			cost += ask
			sum += give - ask
		if sum > 0:
			rows.append([sum, g, int(pb[1]), cost])
	rows.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) / float(x[3]) > float(y[0]) / float(y[3]))
	var all := 0
	var left := coin
	var out: Array = []
	for r: Array in rows:
		var part := minf(1.0, float(left) / float(r[3]))
		all += int(float(r[0]) * part)
		left -= int(float(r[3]) * part)
		out.append([r[1], r[2]])
		if left <= 0:
			break
	return [all, out]


## The goods he has heard of for the way from `a` to `b`: the post's word where he stands, and the keepers' "What sells where" (TownBoard;
## test_town_near_places asks it by keys) of the places he has been in: what is worth carrying off and what worth bringing.
func _heard(a: int, b: int) -> Array:
	var out: Array = []
	for t: Array in _told:
		if t[0] == a and t[1] == b and not out.has(t[2]):
			out.append(t[2])
	return out


var _told: Array = []           # [from, to, good]


func _ask_here(rows: Array) -> void:
	var here := v.world.hamlet_index_at(v.player_actor.global_position)
	for r: Dictionary in rows:
		_told.append([here, int(r["idx"]), r["good"]])
	for g: String in LandWorth.wants(int(v.session.valley_map.hamlets[here]["settlement_id"])):      # "They send for iron here": from any place that lives by it
		for k in v.session.valley_map.hamlets.size():
			if k != here and g in ((v.session.place_lands.get(int(v.session.valley_map.hamlets[k]["settlement_id"]), {}) as Dictionary).get("goods", []) as Array):
				_told.append([k, here, StringName(g)])
	if TownRoad.word_of(v, _sid_of(here)) != "":      # the long carts' next place, and what they buy and bring
		var visit := RoadDays.next(LandWorth.day_of(v.session))
		for k2 in v.session.valley_map.hamlets.size():
			for k3 in v.session.valley_map.hamlets.size():
				if k3 != k2 and int(v.session.valley_map.hamlets[k3]["settlement_id"]) == int(visit["sid"]):
					for g2: String in visit["buys"]:
						_told.append([k2, k3, StringName(g2)])
					for g3: String in visit["brings"]:
						_told.append([k3, k2, StringName(g3)])
	var tr := TownBoard.trade_of(tl, v, _sid_of(here))
	for w: String in ["carry", "bring"]:
		var t: Dictionary = tr.get(w, {})
		for i in v.session.valley_map.hamlets.size():
			if not t.is_empty() and _sid_of(i) == String(t["sid"]):
				_told.append([here, i, StringName(t["id"])] if w == "carry" else [i, here, StringName(t["id"])])


## One leg: read, ask, buy, go, sell; the way is chosen with the next one in mind. False when the day is too short or nothing is to be had.
func _leg(log: PackedStringArray) -> bool:
	var w: Array = await _words()
	var post: Dictionary = w[1]
	_ask_here(w[0])
	var here := v.world.hamlet_index_at(v.player_actor.global_position)
	var coin := _purse() - KEEP_CP
	var pick := {}
	for i: int in post:
		var h := float(post[i]["hours"])
		if _hour() + h > 17.4 or String(post[i]["said"]).contains(ValleyRoadTravel.word("trip_siege_word").strip_edges()):      # he reads what the post says
			continue
		var only := _heard(here, i)
		var now: Array = _load_of(here, i, coin, [] if shrewd else only) if shrewd or not only.is_empty() else [0, []]
		var then := 0.0
		for k in v.session.valley_map.hamlets.size():
			if k == i or String((post.get(k, {}) as Dictionary).get("said", "")).contains(ValleyRoadTravel.word("trip_siege_word").strip_edges()) or (_hour() + h * 2.0 > 17.4 and k == here):
				continue
			var only2 := _heard(i, k)
			if shrewd or not only2.is_empty():
				then = maxf(then, float(_load_of(i, k, coin + int(now[0]), [] if shrewd else only2)[0]))
		var score := (float(now[0]) + then) / (h * (2.0 if then > 0.0 else 1.0))
		if score > 0.0 and (pick.is_empty() or score > float(pick["score"])):
			pick = {"score": score, "idx": i, "load": now[1], "name": post[i]["name"]}
	if pick.is_empty():
		if _trace:
			print("    no way from %s at %.1f h: post %s, prompt '%s', held %s, party %s, hp %s" % [_here_name(), _hour(), str(post).left(300), v.interact_prompt(), v.world.is_held(v.player_actor), str(ValleyRoadTravel.of(v).party_of(v.local_slot)).left(200), str(v.session.surfaces.player_state(v.local_slot).get("hp"))])
		return false
	var got := PackedStringArray()
	var from := _here_name()
	if _trace:
		print("    PICK %s to %s, day %d %.1f h: %s" % [from, pick["name"], LandWorth.day_of(v.session), _hour(), str(pick["load"])])
		for x0: Array in (pick["load"] as Array):
			print("      says %s here %s there %s steps %s glut there %d" % [x0[0], str(TownBoard.prices(tl, v, _sid_of(here), x0[0])), str(TownBoard.prices(tl, v, _sid_of(int(pick["idx"])), x0[0])), str(_steps(int(pick["idx"]), x0[0])), ValleyLand.of(v).glut_bp_of_town(int(v.session.valley_map.hamlets[int(pick["idx"])]["settlement_id"]), x0[0])])
	for x: Array in (pick["load"] as Array):
		var b := await _buy(x[0], int(x[1]), float(_steps(int(pick["idx"]), x[0])[0]))
		if int(b[0]) > 0:
			got.append("%d %s for %d" % [b[0], ValleySurfaces.display_name(x[0]).to_lower(), b[1]])
	var h0 := _hour()
	var ok := await _trip_via_waystone(v, int(pick["idx"]))
	if not bool(ok.get("ok", false)):
		print("    no trip: %s, prompt '%s'" % [str(ok).left(300), v.interact_prompt()])
	var enc := String((ok.get("trip", {}) as Dictionary).get("stage", "")) if bool(ok.get("ok", false)) else ""
	await _settle_road(v, ValleyRoadTravel.find(v), v.local_slot)
	if enc != "":
		_met.append(enc)
	await _frames(20)
	var arrived := _hour()
	if _trace:
		for x1: Array in (pick["load"] as Array):
			print("      on arrival, day %d %.1f h: %s is %s, steps %s, glut %d" % [LandWorth.day_of(v.session), arrived, x1[0], str(TownBoard.prices(tl, v, _sid_of(int(pick["idx"])), x1[0])), str(_steps(int(pick["idx"]), x1[0])), ValleyLand.of(v).glut_bp_of_town(int(v.session.valley_map.hamlets[int(pick["idx"])]["settlement_id"]), x1[0])])
	var sold: int = await _sell_all() if arrived < 17.9 else 0
	log.append("%s to %s, %.1f to %.1f h: %s%s" % [from, pick["name"], h0, arrived, "%s, sold for %d" % [", ".join(got), sold] if not got.is_empty() else "empty", ("; met " + enc) if enc != "" else ""])
	return bool(ok.get("ok", false))


func _text_of(id: String) -> String:
	var c: Control = v.hud_orchestrator.interaction_card
	var b: Button = c.call(&"choice_button", id) as Button
	return b.text if b != null else ""


## [row id, its price] of the cheapest thing for `use` on the open page of `b`; ["", 0] when there is none.
func _least(b: Dictionary, use: String) -> Array:
	var out := ["", 0]
	for id: String in Array(D.card_ids()):
		if id.begins_with("buy:") and (TownModel.row_of(b, id.substr(4)).get("use", {}) as Dictionary).has(use):
			var rx := RegEx.create_from_string("(\\d+) copper").search(_text_of(id))
			var asks := int(rx.get_string(1)) if rx != null else 999
			if out[0] == "" or asks < int(out[1]):
				out = [id, asks]
	return out


## Supper and a bed where he is, by the inn's own card. Copper paid, -1 when he found no bed.
func _night() -> int:
	var p0 := _purse()
	var day := TownLife.today(v)
	var home := v.world.hamlet_index_at(v.player_actor.global_position) == 0
	var sid := TownLife.VALLEY_SID if home else "s%d" % v.session.active_settlement_id
	var b := TownBoard.house_for(TownBoard._houses(tl, v, sid), TownBoard._row("bed"))
	if b.is_empty():
		return -1
	for _try in 3:
		var eve := 20.5 if not bool(tl.rhythm_at(v, sid).get("curfew", false)) else 18.5      # under a curfew the inns bar the door at dusk: he is there before
		if _hour() < eve - 0.5 and _hour() > 5.0:
			ValleyOrientation.pass_minutes(v, posmod(roundi(eve * 60.0) - ValleyOrientation.visible_minute(v), 1440))     # he waits for the evening (the wait's own rule)
			await _frames(20)
		if TownLife.asked_at_its_bar(v, b):      # the Flagon's new hall lets its bed at the bar, as a player asks for it (GT6, 1 January)
			await LJ._stand_at_the_bar(self, v, 2)
		else:
			await D.go_to(b)
		await D.press(&"interact")
		await D.frames(3)
		if not tl.card_open() and "sleep" in _card_ids(v):      # the inn's other key, a step aside: its own card for the night
			_click(v, "sleep")
			await D.frames(20)
			if TownLife.today(v) != day:
				return p0 - _purse()
		if tl.card_open():
			break
		await D.press(&"ui_cancel")
		await D.frames(30)
	if not tl.card_open():
		print("    no card at %s: '%s'" % [b.get("name", "?"), v.interact_prompt()])
		return -1
	if _trace:
		print("    card of %s (%s) at %.1f h, shut: '%s': %s" % [b["name"], b.get("kind", "?"), _hour(), tl.shut_why(v, b), str(D.card_ids())])
	await D.click("buy")                             # the cheapest supper, then the cheapest bed
	var food := _least(b, "eat")
	if food[0] != "":
		await D.click(food[0])
	await D.click("back")
	await D.click("beds")
	if _trace:
		print("    its beds: %s" % str(D.card_ids()))
	var bed := _least(b, "sleep")
	if _trace:
		print("    %s: supper %s %d, bed %s %d" % [b["name"], food[0], food[1], bed[0], bed[1]])
	if bed[0] == "" or not await D.click(bed[0]):
		await D.click("back")
		for id2: String in Array(D.card_ids()):
			if id2.begins_with("service:bed") and await D.click(id2):
				await D.click("service:bed:favour")
				break
	await D.frames(20)
	if tl.card_open():
		await D.click("back")
		await D.click("leave")
	if tl.card_open():
		await D.press(&"ui_cancel")
	if TownLife.today(v) == day and _hour() > 12.0:
		return -1
	return p0 - _purse()


func _run() -> void:
	D = TD.new(self, "w_trading_%s%d" % [preset, seed_v])
	var j: Dictionary = await D.boot("", seed_v, {"preset": preset} if preset != "" else {})
	v = D.v
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("TD0", false, "New Journey lays the near country", str(j))
		quit(1)
		return
	v.world.arrival_timeout_s = 300.0
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	var orient := ValleyOrientation.of(v)
	if orient != null:
		orient.choose("skip")
	sf = v.session.surfaces
	var m := ValleyMounts.of(v)                     # the harness gives him the horse; the rest is his
	m.grant_horse(0, "bramble", "earned")
	await _frames(40)
	ValleyOrientation.pass_minutes(v, posmod(8 * 60 - ValleyOrientation.visible_minute(v), 1440))
	await _frames(40)
	var began := _purse()
	var least := began
	var beds := 0
	var places := {}
	print("SEED %d | purse %d | %s" % [seed_v, began, ", ".join(v.session.valley_map.hamlets.map(func(h: Dictionary) -> String: return String(h["name"])))])
	if _trace:
		var sc := (v.session_config as Dictionary).duplicate()
		sc.erase("chronicle")
		print("CONFIG ", str(sc).left(3000))
		print("START preset %s year %s home %d rules %s" % [v.session.preset_name, v.session.chronicle.call(&"get_date"), v.session.active_settlement_id, str(v.session.own_rules)])
		for sid: int in [v.session.active_settlement_id] + v.session.place_lands.keys():
			print("    ", v.session.settlement_name(sid), " ", " ".join((v.session.price_board(sid)["goods"] as Array).map(func(g: Dictionary) -> String: return "%s %.2f" % [String(g["theme_id"]).left(4), g["index_ratio"]])))
	for d in days:
		var p0 := _purse()
		var log := PackedStringArray()
		if _hour() < 7.8:
			ValleyOrientation.pass_minutes(v, roundi((8.0 - _hour()) * 60.0))
			await _frames(20)
		if not _load.values().all(func(n: int) -> bool: return n <= 0):
			var late: int = await _sell_all()
			if late > 0:
				log.append("sold the rest for %d" % late)
		for _l in 3:
			if not await _leg(log):
				break
		places[_here_name()] = true
		var paid := await _night()
		beds += int(paid >= 0)
		_spent_on_keep += maxi(0, paid)
		least = mini(least, _purse())
		var stock := 0
		for g: StringName in _load:
			stock += int(_load[g])
		print("| %d | %s | %s | %s | %d | %+d | %d |" % [d + 1, _here_name(), "; ".join(log) if not log.is_empty() else "nothing pays", str(paid) if paid >= 0 else "no bed", _purse(), _purse() - p0, stock])
	var clear := float(_purse() - began) / float(days)
	print("SEED %d | began %d, ended %d, %.1f a day clear, bed and board %d, met on the road %s" % [seed_v, began, _purse(), clear, _spent_on_keep, str(_met)])
	_gate("TD1", beds == days and least > 0, "every evening a bed, and never an empty purse", "%d beds, least %d" % [beds, least])
	_gate("TD2", _purse() > began, "the round feeds a man and his horse", "%+.1f a day after bed, board and feed" % clear)
	_gate("TD3", clear <= ERRAND_CP, "and is no better than a good errand (%d)" % ERRAND_CP, "%.1f" % clear)
	_gate("TD4", places.size() >= 2 and _kinds.size() >= 2, "more than one place, more than one good", "%s; %s" % [str(places.keys()), str(_kinds.keys())])
	print("TRADING DAYS: %d passed, %d failed" % [_passed, _failed])
	await D.finish()
	quit(1 if _failed > 0 else 0)
