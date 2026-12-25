extends "res://tests/w_travel/test_w_country_run_live.gd"
## Cloud W (the lead, 25 December): ten trading days between the near country's places and home, by keys, New Journey as it stands. He
## has a horse, the journey's own purse and what the road posts and the stalls' cards tell him, no more. Each morning he
## reads the post, buys the good it names for the town where a small load earns most, rides there by the post, sells at
## the stalls, buys again if the day allows, and sleeps and sups at an inn. His purse each evening is the table of
## docs/cloud/w/TRADING_DAYS.md.
##   TD1  ten evenings, each in a bed, his purse never empty
##   TD2  bed, board and the horse's feed are earned: the ten days end with more than they began
##   TD3  and it is no better than a good errand: at most ERRAND_CP clear a day, on the mean
##   TD4  he sees more than one place, and carries more than one kind of good
##   godot --headless --path game --script res://tests/w_travel/test_w_trading_days_live.gd -- [seed=1] [days=10] [shrewd=1]
## `shrewd=1`: a trader who knows every town's prices and fills his purse's worth with whatever pays: the upper bound.
const TD := preload("res://tests/townlife/town_drive.gd")
const ERRAND_CP := 75
const KEEP_CP := 20             # what he does not put into wares: bed and supper

var D: RefCounted = null
var tl: TownLife = null
var seed_v := 1
var days := 10
var shrewd := false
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
			"shrewd": shrewd = a.get_slice("=", 1) == "1"
	_run.call_deferred()


func _purse() -> int:
	return v.session.purse.coin(v.local_slot)


func _here_name() -> String:
	return v.session.settlement_name(v.session.active_settlement_id)


func _hour() -> float:
	return posmod(ValleyOrientation.visible_minute(v), 1440) / 60.0


## The stalls he can trade at where he is, in the country or on Belorgard's own market.
func _my_stalls() -> Array:
	if v.world.hamlet_index_at(v.player_actor.global_position) != 0:
		return _stalls()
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
		await _open_stall(pt)
		for g: StringName in left:
			while int(_load[g]) > 0 and sf.goods_of(slot, g) > 0:
				var c0 := _purse()
				if not _click(v, "sell:" + String(g)):
					break
				await _frames(2)
				if _purse() <= c0:
					break
				_load[g] = int(_load[g]) - 1
		await _shut()
		await _frames(2)
	return _purse() - p0


var _seen := {}                 # hamlet index -> been there
var _rode_empty := false
var _load := {}                 # good -> pieces bought to sell


## Buys `good` until the margin to `there` is gone, or the purse is down to bed and supper. [pieces, copper].
func _buy(good: StringName, there: int) -> Array:
	var n := 0
	var p0 := _purse()
	for pt: Dictionary in _my_stalls():
		if not ("buy:" + String(good) in await _open_stall(pt)):
			await _shut()
			continue
		for k in 40:
			var ask := int(_ware("buy:" + String(good))[1])
			if ask < 0 or ask >= int(float(there) * maxf(0.0, 1.0 - 0.07 * float(n))) or _purse() - ask < KEEP_CP:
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


## shrewd: every good that pays in the town `idx`, the best margin first: [[good, there], ...].
func _pays_in(idx: int) -> Array:
	var sid := int(v.session.valley_map.hamlets[idx]["settlement_id"])
	var out: Array = []
	var home := TownLife.VALLEY_SID
	var here_s := home if v.session.active_settlement_id == AwayTown.home_of(v) else "s%d" % v.session.active_settlement_id
	var there_s := home if idx == 0 else "s%d" % sid
	for g: StringName in ValleySurfaces.BASE_PRICES:
		var a := TownBoard.prices(tl, v, here_s, g)
		var b := TownBoard.prices(tl, v, there_s, g)
		if int(b[1]) > int(a[0]) and int(a[2]) > 0:
			out.append([float(b[1]) / maxf(1.0, float(a[0])), g, int(b[1]), int(b[1]) - int(a[0])])
	out.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	return out


## One leg: read, buy, go, sell. False when nothing pays or the day is too short for the road.
func _leg(log: PackedStringArray) -> bool:
	var w: Array = await _words()
	var rows: Array = w[0]
	if shrewd:
		for r: Dictionary in rows:
			var most := 0.0
			for x: Array in _pays_in(int(r["idx"])):
				most += float(x[3])
			r["score"] = most / maxf(1.0, float(r["hours"]))
		rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	for r: Dictionary in rows:
		if _hour() + float(r["hours"]) > 17.4 or int(r["gain"]) <= 0:
			continue
		var from := _here_name()
		var got := PackedStringArray()
		var loads: Array = _pays_in(int(r["idx"])) if shrewd else [[0.0, r["good"], r["there"], 0]]
		for x: Array in loads:
			var b := await _buy(x[1], int(x[2]))
			if int(b[0]) > 0:
				got.append("%d %s for %d" % [b[0], ValleySurfaces.display_name(x[1]).to_lower(), b[1]])
		if got.is_empty():
			continue
		var h0 := _hour()
		var ok := await _trip_via_waystone(v, int(r["idx"]))
		var enc := String((ok.get("trip", {}) as Dictionary).get("stage", "")) if bool(ok.get("ok", false)) else ""
		await _settle_road(v, ValleyRoadTravel.find(v), v.local_slot)
		if enc != "":
			_met.append(enc)
		await _frames(20)
		var arrived := _hour()
		var p1 := _purse()
		var sold: int = await _sell_all() if arrived < 17.9 else 0
		log.append("%s to %s, %.1f to %.1f h: %s, sold for %d (said %d)%s" % [from, r["name"], h0, arrived, ", ".join(got), sold, int(r["there"]), ("; met " + enc) if enc != "" else ""])
		return bool(ok.get("ok", false)) and p1 >= 0
	# Nothing is worth carrying from here: once a day he rides on with an empty cart, to the nearest place he has not seen, else the nearest.
	var post: Dictionary = w[1]
	var to := -1
	for i: int in post:
		if _hour() + float(post[i]["hours"]) <= 17.4 and (to < 0 or [_seen.has(i), post[i]["hours"]] < [_seen.has(to), post[to]["hours"]]):
			to = i
	if to < 0 or _rode_empty:
		return false
	_rode_empty = true
	var from2 := _here_name()
	var h1 := _hour()
	var went := await _trip_via_waystone(v, to)
	await _settle_road(v, ValleyRoadTravel.find(v), v.local_slot)
	await _frames(20)
	log.append("%s to %s, %.1f to %.1f h, empty" % [from2, post[to]["name"], h1, _hour()])
	return bool(went.get("ok", false))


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
		if _hour() < 20.0 and _hour() > 5.0:
			ValleyOrientation.pass_minutes(v, posmod(roundi(20.5 * 60.0) - ValleyOrientation.visible_minute(v), 1440))     # he waits for the evening (the wait's own rule)
			await _frames(20)
		await D.go_to(b)
		await D.press(&"interact")
		await D.frames(3)
		if tl.card_open():
			break
		await D.press(&"ui_cancel")
		await D.frames(30)
	if not tl.card_open():
		print("    no card at %s: '%s'" % [b.get("name", "?"), v.interact_prompt()])
		return -1
	await D.click("buy")
	var bed := ""
	for id: String in Array(D.card_ids()):           # supper first, then the cheapest bed he may have
		if id.begins_with("buy:"):
			var use: Dictionary = TownModel.row_of(b, id.substr(4)).get("use", {})
			if use.has("sleep"):
				bed = id if bed == "" else bed
			elif use.has("eat") and _purse() - p0 == 0:
				await D.click(id)
	if bed == "" or not await D.click(bed):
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
	D = TD.new(self, "w_trading_%d" % seed_v)
	var j: Dictionary = await D.boot("", seed_v)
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
		_rode_empty = false
		for _l in 3:
			_seen[v.world.hamlet_index_at(v.player_actor.global_position)] = true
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
