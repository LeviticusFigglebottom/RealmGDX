extends "res://scenes/valley/n/tests/test_n_wish_house_e2e.gd"
## Lane N, the wishes of the second month (docs/cloud/n/reach/wishes.md), in a village of the country: an estate with its house and household, a share
## in a cart, a wood with a hand in it, a workshop with its hand: each bought, entered, worked and lost by keys. From New Journey; he is set
## down before a door (code), the purse is filled (code), the days go by (code). E, the cards' buttons, F5 and F9 are his.
##   WI1 DEED    at the house that keeps the village's papers: a stead bought; an empty house comes with it, and he walks into it
##   WI2 HOUSE   at that house's own deed the books: somebody taken into service; a week on, the reeve's count is there and is answered
##   WI3 KEPT    F5 and F9: the estate, its house and household are his still
##   WI4 LOST    books in the red for four weeks (the debt is set by code): told, and then the deed is gone and the door shut; another is sold back
##   WI5 CART    goods loaded with the village's carter; out and home again, the coin counted out; F5 and F9 with it on the road
##   WI6 RIDE    he goes with the cart to the other town, and is paid there
##   WI7 WOOD    nobody sells it to a man without a roof there; with one he buys it, takes on a hand, finds what was felled, shoulders it, has the rest sold and empties the till;
##               the hand is met at the stack; F5 and F9; left alone it is let to somebody else
##   WI8 SHOP    a frontage rented in the village, a hand taken on, a week's till, sold up; where none stands empty the card says so and offers none
## Planted: N_WISH_PLANT=paper (an estate without a house): WI1 red. =never_lost (debts have no end): WI4 red. =forgets, =anyone (the wood): WI7 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_wishes_e2e.gd [-- seed=1 only=deed,cart,ride,wood,shop]

const SV := "service:"
var only := "deed,cart,ride,wood,shop"
var slot := 0
var sid := 0


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	var plant := OS.get_environment("N_WISH_PLANT")
	ValleyManor.planted = plant
	CountryPines.planted = plant
	await super._run()


func rich(n: int) -> void:
	v.session.surfaces.credit_coin(slot, n)
	v.session.purse.reconcile(slot)


func words() -> String:
	var out := PackedStringArray()
	for kind: String in ["Label", "RichTextLabel"]:
		for n: Node in v.hud_orchestrator.interaction_card.find_children("*", kind, true, false):
			out.append(String(n.get(&"text")))
	return " | ".join(out)


func ids() -> Array:
	return Array(LJ.card_ids(v))


## E at the door of the house that has `duty` in his village; true when its card stands open.
func visit(duty: String) -> bool:
	for h: float in [10.0, 11.0, 14.0, 16.0, 9.0]:
		await shut()
		await hour_to(h)
		var b := TownDuties.house_of(tl, v, "s%d" % sid, duty)
		if b.is_empty():
			print("NOTE no house for %s" % duty)
			return false
		var bp: Vector3 = b["pos"]
		LJ.stand(v, bp + Vector3(0.0, 0.0, 1.6), bp)
		await D.frames(60)
		for off: Vector3 in [Vector3(0, 0, 0.9), Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, -0.9), Vector3(1.5, 0, 1.5)]:
			await shut()
			await D.run_to(bp + off, bp, 0.3)
			await D.frames(12)
			await D.press(&"interact")
			await D.frames(8)
			if ids().has(SV + duty):
				return true
		print("NOTE %s at %s, %.0f h: '%s' %s" % [duty, b["name"], h, v.interact_prompt(), str(ids())])
	return false


func go_by(n: int) -> void:
	await shut()
	for _d in n:
		ValleyOrientation.pass_minutes(v, 1440)
		await D.frames(20)
	await shut()


func homes() -> ValleyHomes:
	return ValleyHomes.of(v.session)


func manor() -> ValleyManor:
	return ValleyManor.of(v.session)


## In at the door of his house `h`, by the key (set down along the way to it: code).
func go_in(h: Dictionary) -> bool:
	await shut()
	if v.player_actor.global_position.distance_to(h["door"]) > 25.0:
		LJ.stand(v, (h["door"] as Vector3) + (h["out"] as Vector3) * 3.0, h["door"])
		await D.frames(60)
	var f := await frame(String(h["site"]))
	if f.is_empty():
		return false
	await D.run_to((f["door"] as Vector3) + (h["out"] as Vector3) * 0.9, f["door"], 0.3)
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(30)
	return inside(f)


## E at the deed beside the door of `h`: the card's rows.
func at_deed(h: Dictionary) -> Array:
	await shut()
	var f := await frame(String(h["site"]))
	if f.is_empty():
		return []
	var by := ValleyHomesLife.deed_point(f)
	LJ.stand(v, by + (f["out"] as Vector3) * 2.5, by)
	await D.frames(60)
	await D.run_to(by + (f["out"] as Vector3) * 0.9, by, 0.3)
	await D.frames(20)
	await D.press(&"interact")
	await D.frames(8)
	return ids()


func _play() -> void:
	slot = v.local_slot
	sid = int(rec["settlement_id"])
	print("NOTE he is in %s, a %s" % [rec["name"], rec["tier"]])
	rich(3000)                                        # STAGED: none of the prices is earned here
	if only.contains("deed"):
		await _deed()
	if only.contains("cart"):
		await _cart()
	if only.contains("wood"):
		await _wood()
	if only.contains("shop"):
		await _shop()
	if only.contains("ride"):
		await _ride()
	ValleyManor.planted = ""
	CountryPines.planted = ""


func _deed() -> void:
	var there := await visit("deeds")
	await D.click(SV + "deeds")
	await D.frames(6)
	var rows := ids()
	var bought: bool = await D.click("manor_buy_rustic_cottage")
	await D.frames(20)
	var eid := manor().estate_here(slot)
	var h := manor().seat_of(eid) if eid != 0 else {}
	var entered := not h.is_empty() and homes().owner_of(int(h["bid"])) == slot and await go_in(h)
	_ok("WI1", there and bought and eid != 0 and entered, "a stead bought at the village's papers, and the house that goes with it entered", str([there, rows, eid != 0, h.get("label", "no house"), entered]))
	if h.is_empty() or eid == 0:
		return
	var deed_rows := await at_deed(h)
	await D.click("home_estate")
	await D.frames(6)
	var hired: bool = await D.click("manor_hire_steward")
	await D.frames(6)
	var served := manor().sim.has_active_retainer(eid, "steward")
	var dues := false
	for _d in 9:
		await go_by(1)
		if not ValleyManorDues.waiting(manor(), slot).is_empty():
			dues = true
			break
	# The count waits two days for him and then settles itself (ValleyManorDues): how long it has left is told, and he does not come on its last hours.
	var due := func() -> int: return int(((manor().meta[eid] as Dictionary).get("dues", {}) as Dictionary).get("until", 0)) - manor().now_tick()
	var found := int(due.call())
	if found > 1440 + 120:
		await hour_to(11.0)
	await at_deed(h)
	await D.click("home_estate")
	await D.frames(6)
	var left := int(due.call())
	var before := int((manor().sim.estates[eid] as Dictionary)["treasury_cp"])
	var row := "desk_dues:forgive" if ids().has("desk_dues:forgive") else "desk_dues:chest"
	var count := str((manor().meta[eid] as Dictionary).get("dues", {}))
	var answered_it: bool = await D.click(row)
	await D.frames(6)
	var after := int((manor().sim.estates[eid] as Dictionary)["treasury_cp"])
	_ok("WI2", hired and served and dues and answered_it and after > before, "somebody in service, and the week's count answered at his own table", str([deed_rows, served, dues, row, before, after, "found with %d minutes left, answered with %d; the count %s; the desk: %s; then %s, estate %s of %s" % [found, left, count, TownDesk.of(v).last_result, (manor().meta[eid] as Dictionary).get("dues", {}), eid, manor().estates_of(slot)]]))
	await shut()
	await reload()
	var eid2 := manor().estate_here(slot)
	h = manor().seat_of(eid2) if eid2 != 0 else {}
	_ok("WI3", eid2 == eid and not h.is_empty() and homes().owner_of(int(h["bid"])) == slot and manor().sim.has_active_retainer(eid2, "steward") and await go_in(h), "after F5 and F9 all of it is his", str([eid2 == eid, h.get("label", "")]))
	var bid := int(h["bid"])
	var told := ""
	var row_ok := false
	for _w in 5:
		if manor().estate_here(slot) == 0:
			break
		var er := holding("estate:%d" % eid)
		if int(er.get("owed", 0)) > 0:
			row_ok = String(er["urgent"]).contains("owes the exchequer") and int(er["lost_in_days"]) >= 0 and er["cure_pos"] is Vector3 and int((er["week"] as Dictionary).get("tick", 0)) > 0 and not (er["hands"] as Array).is_empty()
		manor().sim.estates[eid]["treasury_cp"] = -400          # STAGED: a bad year
		await go_by(7)
		told = str(v.session.notice_feed.to_dict(slot))
	var warned := told.contains("owes the exchequer")
	var gone := manor().estate_here(slot) == 0 and homes().owner_of(bid) != slot and told.contains("has taken")
	# and one he sells of his own will
	await visit("deeds")
	await D.click(SV + "deeds")
	await D.frames(6)
	await D.click("manor_buy_rustic_cottage")
	await D.frames(12)
	var again := manor().estate_here(slot) != 0
	var had := purse()
	await D.click("manor_sell")
	await D.frames(12)
	_ok("WI4", row_ok and warned and gone and again and manor().estate_here(slot) == 0 and purse() > had, "in the red for four weeks he is warned and loses it; another he sells back", str([row_ok, warned, gone, again, purse() - had]))
	await shut()


func _cart() -> void:
	v.session.surfaces.credit_goods(slot, &"cloth", 4)        # STAGED: his goods
	v.session.purse.reconcile(slot)
	var there := await visit("carter")
	await D.click(SV + "carter")
	await D.frames(6)
	var rows := ids()
	var sh := ValleyShare.of(v)
	var put := ""
	for id: String in rows:
		if id.begins_with("share:village:put:") and put == "":
			put = id
	var loaded: bool = put != "" and await D.click(put)
	await D.frames(6)
	var l := sh.load_on(slot, "village").duplicate(true)
	var out := false
	await shut()
	for _h in 120:                                         # by the hour: the next town may be half a morning off
		ValleyOrientation.pass_minutes(v, 60)
		await D.frames(20)
		if String(sh.load_on(slot, "village").get("stage", "")) == "out":
			out = true
			break
	await reload()
	sh = ValleyShare.of(v)
	var kept := String(sh.load_on(slot, "village").get("stage", "")) in ["out", "back"] and int(sh.load_on(slot, "village").get("from", 0)) == sid
	var on_road := holding("cart:village")
	kept = kept and int(on_road.get("till", 0)) == -1 and String(on_road["where_text"]).contains("On the road") and String(on_road["goods_text"]).contains("4") and on_road["pos"] is Vector3
	for _d in 8:
		if String(sh.load_on(slot, "village").get("stage", "home")) == "home":
			break
		await go_by(1)
	var had := purse()
	await visit("carter")
	await D.click(SV + "carter")
	await D.frames(6)
	var said := words()
	var got: bool = await D.click("share:village:collect")
	await D.frames(6)
	_ok("WI5", there and loaded and out and kept and got and sh.load_on(slot, "village").is_empty() and purse() >= had and int(l.get("from", 0)) == sid, "goods on the village's cart: out, kept over F5 and F9, home, paid",
		str([rows, v.session.settlement_name(int(l.get("to", 0))), out, kept, purse() - had, said.left(260)]))
	await shut()


func _ride() -> void:
	v.session.surfaces.credit_goods(slot, &"cloth", 4)
	v.session.purse.reconcile(slot)
	var sh := ValleyShare.of(v)
	for _d in 6:                                             # to the morning it leaves
		var o := sh.village_offer(sid)
		if not o.is_empty() and int(o["leaves"]) / 1440 == sh.now() / 1440 and TownLife.hour_of(v) < 10.5:
			break
		await go_by(1)
		await hour_to(8.0)
	var there := await visit("carter")
	await D.click(SV + "carter")
	await D.frames(6)
	for id: String in ids():
		if id.begins_with("share:village:put:"):
			await D.click(id)
			break
	await D.frames(6)
	var to := int(sh.load_on(slot, "village").get("to", 0))
	var had := purse()
	var rode: bool = await D.click("share:village:ride")
	await D.frames(240)
	for _i in 6000:
		if not v.world.is_held(v.player_actor):
			break
		await physics_frame
	var arrived := int(ValleyRoadTravel.of(v).last_trip.get("to_id", 0))
	_ok("WI6", there and rode and to != 0 and arrived == to and purse() > had and sh.load_on(slot, "village").is_empty(), "he goes with the cart and is paid there", str([rode, v.session.settlement_name(to), arrived == to, purse() - had, sh.last_line.left(200)]))
	await shut()


func pines() -> CountryPines:
	return ValleyLife.of(v).provider("pines") as CountryPines


func at_wood(hand := false) -> bool:
	await shut()
	var at := pines().spot(v, rec) + (CountryPines.HAND_AT if hand else Vector3.ZERO)
	if v.player_actor.global_position.distance_to(at) > 30.0:
		LJ.stand(v, at + Vector3(0.0, 0.0, 6.0), at)
		await D.frames(60)
		for _i in 6000:
			if not v.world.is_held(v.player_actor):
				break
			await physics_frame
	await D.run_to(at + Vector3(0.4 if hand else 0.0, 0.0, 1.2), at, 0.3)
	await D.frames(20)
	print("NOTE at the wood: '%s'" % v.interact_prompt())
	await D.press(&"interact")
	await D.frames(8)
	return pines().card_open()


func _wood() -> void:
	var land := ValleyLand.of(v)
	await hour_to(9.0)
	var at := pines().spot(v, rec)
	var there := at.is_finite() and await at_wood()
	var refused := there and not ids().has("buy")
	var rows := TownDuties.homes_of(v, sid)
	if rows.is_empty():
		_ok("WI7", false, "an empty house is there to be had")
		return
	homes().buy(slot, int((rows[0] as Dictionary)["bid"]))                # (by keys: test_n_wish_house_e2e)
	await at_wood()
	var bought: bool = await D.click("buy")
	await D.frames(6)
	var hire := ""
	for id: String in ids():
		if id.begins_with("hire:") and hire == "":
			hire = id
	var hired: bool = hire != "" and await D.click(hire)
	await D.frames(6)
	await go_by(4)
	await reload()
	land = ValleyLand.of(v)
	await hour_to(10.0)
	var mine := CountryPines.rec_of(land, slot)
	var stack := ValleyUpland.count(mine.get("stack", {}))
	await at_wood(true)
	var hand_card := words()
	var met := ids().any(func(i: String) -> bool: return i.begins_with("treat:"))
	await at_wood()
	var t0 := v.session.surfaces.goods_of(slot, &"timber")
	await D.click("take")
	await D.frames(6)
	var carried := v.session.surfaces.goods_of(slot, &"timber") - t0
	var sold: bool = await D.click("order:sell")
	await go_by(5)
	await hour_to(10.0)
	await at_wood()
	var had := purse()
	await D.click("take_till")
	await D.frames(6)
	var earned := purse() - had
	_ok("WI7", refused and bought and hired and stack > 0 and met and carried > 0 and sold and earned > 0, "the wood by the village: a roof first, then bought, a hand, timber felled, kept over F5 and F9, carried and sold",
		str([at, refused, bought, hire, stack, met, hand_card.left(120), carried, earned]))
	mine = CountryPines.rec_of(land, slot)
	var wr := holding("wood:")
	_ok("WI7", int(wr.get("till", 0)) >= 0 and (wr["hands"] as Array).size() == 1 and wr["pos"] is Vector3 and String(wr["sid"]) == "s%d" % sid, "the page of what he owns has the wood and its hand", str(wr).left(200))
	mine["hand"] = {}                                      # STAGED: he let the hand go
	mine["away"] = ValleyUpland.rule("let_days") - 2
	await go_by(4)
	await at_wood()
	_ok("WI7", int(CountryPines.rec_of(land, slot).get("lost", 0)) == 1 and ids().has("buy"), "left alone it is let to somebody else; he may buy again", str([CountryPines.rec_of(land, slot).get("lost", 0), ids()]))
	await shut()


func own() -> Dictionary:
	return TownOwn.normalize(TownLifeLog.of(v.session).part(slot, "own"))


func _shop() -> void:
	rich(1200)
	var host_b := {}
	var found := false
	for b: Dictionary in tl.businesses(v):
		if String(b["sid"]) != "s%d" % sid or found:
			continue
		await shut()
		await hour_to(11.0)
		var bp: Vector3 = b["pos"]
		LJ.stand(v, bp + Vector3(0.0, 0.0, 1.2), bp)
		await D.frames(40)
		await D.press(&"interact")
		await D.frames(8)
		for id: String in ids():
			if id.begins_with("own:found:") and not found:
				found = true
				host_b = b
				await D.click(id)
				await D.frames(6)
	print("NOTE the frontage's card at %s: %s" % [host_b.get("name", "nobody"), str(ids())])
	for id: String in ids():
		if id.begins_with("own:open:"):
			var why := LJ.hint_of(v, id)
			if await D.click(id):                            # (the first trade the town still lets him open; one that is shut says why)
				break
			print("NOTE shut: %s, '%s'" % [id, why])
	await D.frames(8)
	print("NOTE then: %s" % words().left(300))
	if found and not ids().any(func(i: String) -> bool: return i.begins_with("own:")):    # no house of the village stands empty for a trade: the card says so and offers none
		var none := words()
		await _page("back")
		_ok("WI8", none.contains("No free frontage") and none.contains(String(rec["name"])) and (own()["owned"] as Dictionary).is_empty(),
			"no frontage stands empty in this village: the card says so and offers no trade", none.left(200))
		await shut()
		return
	var mine: Array = (own()["owned"] as Dictionary).keys()
	var bid := String(mine[0]) if not mine.is_empty() else ""
	var hire := ""
	if not ids().any(func(i: String) -> bool: return i.begins_with("own:")):
		await visit_biz(bid)
	for _p in 3:
		for id: String in ids():
			if id.begins_with("own:hire") and hire == "":
				hire = id
		if hire != "" or not await _page("own:staff"):
			break
	var hired: bool = hire != "" and await D.click(hire)
	await D.frames(6)
	var staff: Array = ((own()["owned"] as Dictionary).get(bid, {}) as Dictionary).get("staff", [])
	await go_by(8)
	await reload()
	var e: Dictionary = (own()["owned"] as Dictionary).get(bid, {})
	await go_by(22)
	await hour_to(11.0)
	await visit_biz(bid)
	print("NOTE his stall: %s till %s" % [str(ids()), str(e.get("till", 0))])
	await _page("own:manage")
	await _page("own:leave")
	await _page("own:sell_up")
	await _page("own:leave_yes")
	_ok("WI8", found and bid != "" and hired and not staff.is_empty() and not e.is_empty() and not (own()["owned"] as Dictionary).has(bid), "a stall of his own in the village, somebody who keeps it, sold up again",
		str([host_b.get("name", ""), bid, hire, staff.size(), e.get("till", 0), (own()["owned"] as Dictionary).keys()]))
	await shut()


func _page(begins: String) -> bool:
	for id: String in ids():
		if id.begins_with(begins):
			var ok: bool = await D.click(id)
			await D.frames(6)
			return ok
	return false


func visit_biz(bid: String) -> void:
	for b: Dictionary in tl.businesses(v):
		if String(b["bid"]) == bid and b["pos"] is Vector3:
			await shut()
			var bp: Vector3 = b["pos"]
			LJ.stand(v, bp + Vector3(0.0, 0.0, 1.4), bp)
			await D.frames(40)
			await D.press(&"interact")
			await D.frames(8)
			return
