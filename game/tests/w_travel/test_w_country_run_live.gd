extends "res://tests/w_travel/test_w_far_haggle_live.gd"
## Cloud W: trade between the country's own towns, from New Journey by the road posts and the stalls' cards (lead: trade between
## towns; T, INBOX_W 25 December 02:00). The old run (test_w_fix_luxury_live) keeps to Belorgard's two boards on the old ground.
##   CR1  he travels out, and the road post there names something worth carrying to another town
##   CR2  it names what a stall there sells, at the price on that stall's card
##   CR3  each piece bought costs no less than the one before, and more in the end (his dearth)
##   CR4  the town it named pays what the post said for the first piece, and less for the last
##   CR5  the load brings more than it cost, and no more than twice an honest day (DAY_CP)
##   CR6  every trip takes the hours the post says
##   CR7  quick save and load keep the glut he left there
##   CR8  planted: the home counter's price taken for the stalls' here is not what the card asks, or names what nobody sells
##   godot --headless --path game --script res://tests/w_travel/test_w_country_run_live.gd
const DAY_CP := 75            # as test_w_fix_luxury_live
const MOST := 5

var _late: Array = []
var _trips := 0


## The trips on the road post's card: hamlet index -> its button's text and hint.
func _post() -> Dictionary:
	var rec := _wayfarer_use(v)
	if rec.is_empty():
		return {}
	await _stand(v, rec["use"], rec["pos"])
	await _press_action(&"interact")
	await _answer_the_official(v, rec)
	var out := {}
	for d: Dictionary in ValleyRoadTravel.find(v).destinations(v.local_slot):
		var id := "trip_%d" % int(d["idx"])
		if _card_button(v, id) != null:
			out[int(d["idx"])] = {"name": String(d["name"]), "said": ValleyRoadTravel.find(v).price_word(v.local_slot, int(d["settlement_id"])), "hours": float((d["plan"] as Dictionary).get("travel_hours", 0.0))}
	ValleyRoadTravel.find(v).close_card()
	await _frames(3)
	return out


func _go(i: int, hours: float) -> bool:
	var t0 := ValleyOrientation.visible_minute(v)
	var went := await _trip_via_waystone(v, i)
	var took := ValleyOrientation.visible_minute(v) - t0
	await _settle_road(v, ValleyRoadTravel.find(v), v.local_slot)
	_trips += 1
	if bool(went.get("ok", false)) and hours > 0.0 and absf(float(took) - hours * 60.0) > 12.0:
		_late.append([i, took, hours * 60.0])
	return bool(went.get("ok", false))


## Opens the first stall of the town whose card has the row `id`; false if none.
func _stall_for(id: String) -> bool:
	for pt: Dictionary in _stalls():
		if id in await _open(pt):
			return true
		await _shut()
	return false


## By day: the stalls are kept.
func _by_day() -> void:
	var now := posmod(ValleyOrientation.visible_minute(v), 1440)
	if now < 9 * 60 or now > 14 * 60:
		ValleyOrientation.pass_minutes(v, posmod(9 * 60 + 30 - now, 1440))
		await _frames(60)


func _good_of(label: String) -> String:
	for g: StringName in ValleySurfaces.BASE_PRICES:
		if ValleySurfaces.display_name(g).to_lower() == label:
			return String(g)
	return ""


func _far() -> void:
	var s := v.session
	var slot := v.local_slot
	_set_purse(v, 3000)
	await _by_day()
	var rx := RegEx.create_from_string("Worth carrying there: (.+), (\\d+) coppers? at the stalls here and (\\d+) coppers? there")
	var pick := {}
	var been: Array = []
	for _hop in 6:                                     # from town to town until a post names something for a third one
		var post: Dictionary = await _post()
		var at := v.world.hamlet_index_at(v.player_actor.global_position)
		been.append(at)
		if at > 0:
			for i: int in post:
				var m := rx.search(String(post[i]["said"]))
				if i != 0 and m != null and (pick.is_empty() or int(m.get_string(3)) - int(m.get_string(2)) > int(pick["there"]) - int(pick["here"])):
					pick = {"to": i, "good": _good_of(m.get_string(1)), "here": int(m.get_string(2)), "there": int(m.get_string(3)), "hours": post[i]["hours"], "name": post[i]["name"]}
			print("  at %s: %s" % [s.settlement_name(), str(pick) if not pick.is_empty() else "nothing worth carrying to %s" % str(post.keys())])
		if not pick.is_empty():
			break
		var next := post.keys().filter(func(i: int) -> bool: return i != 0 and not (i in been))
		if next.is_empty() or not await _go(int(next[0]), float(post[next[0]]["hours"])):
			break
		await _by_day()
	_gate("CR1", not pick.is_empty(), "a road post of the country names something worth carrying to another town of it", str(pick) + " by way of " + str(been))
	if pick.is_empty():
		return
	var good := StringName(String(pick["good"]))
	var id := "buy:" + String(good)
	var found := await _stall_for(id)
	var w := _ware(id)
	_gate("CR2", found and int(w[1]) == int(pick["here"]), "a stall here sells it at the price the post named", "%s: the card asks %d, the post said %d" % [good, w[1], pick["here"]])
	# planted: the price at the home counter, as the post had it before.
	var old := {}
	for g: StringName in ValleySurfaces.BASE_PRICES:
		old[g] = sf.buy_price_for(slot, g)
	var shelf := SettlementServices.shelves_of(v, s.active_settlement_id, s.chronicle, s)
	var wrong := old.keys().filter(func(g: StringName) -> bool: return not (shelf["goods"] as Dictionary).has(String(g)) or int(old[g]) != sf.buy_price_for(slot, g, shelf["market"]))
	_gate("CR8", not wrong.is_empty(), "planted: with the home counter for the stalls here the post would name a wrong price, or what nobody sells", str(wrong))
	var paid: Array = []
	for k in MOST:
		if int(_ware(id)[1]) >= int(float(pick["there"]) * (1.0 - 0.12 * float(k))):
			break                                        # a trader stops when the margin is gone
		var p0 := s.purse.coin(slot)
		if not _click(v, id):
			break
		await _frames(3)
		if s.purse.coin(slot) == p0:
			break
		paid.append(p0 - s.purse.coin(slot))
	await _shut()
	var rises := range(1, paid.size()).all(func(k: int) -> bool: return int(paid[k]) >= int(paid[k - 1]))
	_gate("CR3", not paid.is_empty() and rises and sf.buy_price_for(slot, good, shelf["market"]) > int(paid[0]), "each piece he buys makes the next dearer", str(paid))
	var had := sf.goods_of(slot, good)
	var there := await _go(int(pick["to"]), float(pick["hours"]))
	await _by_day()
	var sell := "sell:" + String(good)
	var opened := there and await _stall_for(sell)
	var got: Array = []
	for k in mini(paid.size(), sf.goods_of(slot, good)):
		var p1 := s.purse.coin(slot)
		if not _click(v, sell):
			break
		await _frames(3)
		got.append(s.purse.coin(slot) - p1)
	await _shut()
	var sum := func(a: Array) -> int: return a.reduce(func(x: int, y: int) -> int: return x + y, 0)
	_gate("CR4", opened and not got.is_empty() and absi(int(got[0]) - int(pick["there"])) <= maxi(1, int(pick["there"]) / 10) and int(got[-1]) <= int(got[0]),
		"%s pays what the post said" % String(pick["name"]), "said %d, paid %s, he had %d" % [pick["there"], str(got), had])
	var gain: int = sum.call(got) - sum.call(paid)
	_gate("CR5", gain > 0 and gain <= 2 * DAY_CP, "the load brings more than it cost, within twice an honest day", "%d for %d: %+d" % [sum.call(got), sum.call(paid), gain])
	_gate("CR6", _trips >= 2 and _late.is_empty(), "every trip takes the hours the post says", "%d trips; %s" % [_trips, str(_late)])
	var far_mid := StringName(SettlementServices.shelves_of(v, s.active_settlement_id, s.chronicle, s).get("market", &""))
	var next0 := sf.sell_price_for(slot, good, far_mid)
	await _press_action(&"quick_save")
	await _frames(6)
	await _press_action(&"quick_load")
	await _frames(30)
	sf = v.session.surfaces
	_gate("CR7", far_mid != &"" and sf.sell_price_for(slot, good, far_mid) == next0 and next0 < int(got[0] if not got.is_empty() else 0), "quick save and load keep the glut he left", "the next piece %d before, %d after" % [next0, sf.sell_price_for(slot, good, far_mid)])
