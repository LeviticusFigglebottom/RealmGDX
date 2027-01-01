class_name ValleyHoldings
extends RefCounted
## Lane N: what he owns, for the page of it (INTERFACE's letter of 30 December; docs/cloud/n/reach/wishes.md): his houses, estates, wood and loads
## on a cart, and the hands who work for him outside a shop. Shops and stalls are cloud W's rows of the same shape. Only reads: no node is
## made, no lot drawn, nothing written. Words: data/ai/valley_holdings.json.
##
## holdings(session, slot) -> rows {id, kind (house | estate | wood | cart | hands), name, town, sid ("valley" | "s<id>"), pos, till (-1: none),
##   week ({} or {tick, takings, goods, wages, rent, tax, robbed, net}), hands [{name, wage, trait}], owed, lost_in_days (-1), urgent, cure_pos};
##   a house also {building_id, hearth, lives_here, shut}; who has waited too long for his wage {late_hand, late_owed, late_days}, a cart {where_text, back_tick, goods_text}. pos and cure_pos are null where no place is known.
##
## He is told nothing here that he could not know: a wood's till only on the day he stood there; a cart that men have stopped is due when it
## was due, and what they took is told when it is home.

const DAY := 1440
const WEEK := 7

static var _doc: Dictionary = {}      # op_lint: static ok, the page's thread
## Planted faults for the tests: "omniscient" (the road's news before the cart is home), "bare" (a danger without its cure).
static var planted := ""


static func word(key: String, args := {}) -> String:
	if _doc.is_empty():
		_doc = DataRoot.load_json("ai/valley_holdings.json")
	return VoiceWords.fill(String(_doc.get(key, "")), args)


static func _sub(group: String, key: String) -> String:
	word("doc")
	return String((_doc.get(group, {}) as Dictionary).get(key, ""))


static func _by(days: int) -> String:
	return VoiceWords.fill(_sub("by", str(days) if days < 2 else "n"), {"n": days})


static func holdings(session: Object, slot: int) -> Array[Dictionary]:
	var s := session as ValleySession
	var out: Array[Dictionary] = []
	if s == null or s.chronicle == null:
		return out
	var land := _land(s)
	_houses(s, slot, land, out)
	_estates(s, slot, land, out)
	_woods(s, slot, land, out)
	_carts(s, slot, land, out)
	_strip(s, slot, land, out)
	return out


# ------------------------------------------------------------------ what is asked

static func _now(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


## The valley's land, if one stands: found by the hook of its save, so that nothing is made by asking.
static func _land(s: ValleySession) -> ValleyLand:
	var a: Variant = s.get_meta(&"n_land_save") if s.has_meta(&"n_land_save") else null
	var cb: Callable = (a as Object).get(&"capture_slot") if a is Object else Callable()
	return cb.get_object() as ValleyLand if cb.is_valid() and cb.get_object() is ValleyLand else null


static func _share(land: ValleyLand) -> ValleyShare:
	return land.host.get_node_or_null(ValleyShare.NODE_NAME) as ValleyShare if land != null and is_instance_valid(land.host) else null


static func _host(land: ValleyLand) -> Node:
	return land.host if land != null and is_instance_valid(land.host) else null


static func _life(land: ValleyLand) -> ValleyLife:
	return _host(land).get_meta(ValleyLife.META) as ValleyLife if _host(land) != null and _host(land).has_meta(ValleyLife.META) else null


static func _home_id(s: ValleySession) -> int:
	return ValleyHomes.of(s).hub_settlement_id() if ValleyHomes.of(s) != null else 0


static func _sid(s: ValleySession, id: int) -> String:
	return TownLife.VALLEY_SID if id == 0 or id == _home_id(s) else "s%d" % id


## The door of the house that does `duty` in town `id`, null when it cannot be named.
static func _duty_pos(s: ValleySession, land: ValleyLand, id: int, duty: String) -> Variant:
	var lv := _host(land)
	var life := _life(land)
	var tl := life.provider("townlife") as TownLife if life != null else null
	if tl == null:
		return null
	var b := TownDuties.house_of(tl, lv, _sid(s, id), duty)
	return b["pos"] if not b.is_empty() and b["pos"] is Vector3 else null


static func _place(land: ValleyLand, id: String) -> Variant:
	var p: Variant = (land.places.get(id, {}) as Dictionary).get("pos") if land != null else null
	return p if p is Vector3 else null


static func _row(id: String, kind: String, called: String, town: String, sid: String, pos: Variant) -> Dictionary:
	return {"id": id, "kind": kind, "name": called, "town": town, "sid": sid, "pos": pos, "till": -1, "week": {}, "hands": [], "owed": 0,
		"lost_in_days": -1, "urgent": "", "cure_pos": null}


static func _danger(r: Dictionary, days: int, text: String, at: Variant) -> void:
	r["lost_in_days"] = maxi(0, days)
	r["urgent"] = text if planted != "bare" else String(r["name"])
	r["cure_pos"] = at


static func _week(tick: int, takings: int, wages: int, rent: int, tax: int, robbed: int) -> Dictionary:
	return {"tick": tick, "takings": takings, "goods": 0, "wages": wages, "rent": rent, "tax": tax, "robbed": robbed, "net": takings - wages - rent - tax - robbed}


# ------------------------------------------------------------------ the rows

static func _houses(s: ValleySession, slot: int, land: ValleyLand, out: Array[Dictionary]) -> void:
	var h := ValleyHomes.of(s)
	if h == null or h.deeds_book() == null or not h.deeds_book().has_slot(slot):
		return
	var family := _family_at(s, slot, land)
	for bid: int in h.homes_of(slot):
		var hs := h.house_by_bid(bid)
		if hs.is_empty():
			continue
		var d := h.deed(bid)
		var st: Dictionary = ((h._slots.get(slot, {}) as Dictionary).get("homes", {}) as Dictionary).get(bid, {})
		var at: Variant = hs.get("door")
		var r := _row("house:%d" % bid, "house", String(hs["label"]), h.town_name(bid), _sid(s, int(hs.get("sid", 0))), at)
		r["building_id"] = bid
		r["hearth"] = bool(d.get("hearth_home", false))
		r["lives_here"] = family[1] if String(family[0]) == ValleyWeave.town_lot(String(hs["site"])) else []
		r["till"] = int(h.stash_of(slot, bid).get(ValleyHomes.MONEY_KEY, 0))
		r["owed"] = int(d.get("tax_arrears_cp", 0))
		var last: Dictionary = st.get("last", {})
		if not last.is_empty():
			r["week"] = _week(int(last["day"]) * DAY, int(last["rent"]), 0, 0, int(last["paid"]), 0)
		var say := {"name": r["name"], "owed": r["owed"]}
		r["shut"] = bool(st.get("seized", false))
		if bool(r["shut"]):
			_danger(r, 0, word("house_shut", say), at)
		elif int(st.get("weeks_late", 0)) > 0 and int(r["owed"]) > 0:
			var left := (ValleyHomes.grace_weeks_for(LoreSk.book(s), slot) - int(st["weeks_late"])) * WEEK - posmod(h.today() - int((h._slots[slot] as Dictionary)["day0"]), WEEK)
			say["by"] = _by(maxi(0, left))
			_danger(r, left, word("house_late", say), at)
		out.append(r)
	var hm := _host(land).get_node_or_null(ValleyHomestead.NODE_NAME) as ValleyHomestead if _host(land) != null else null
	if hm == null or not hm.phase(slot) in ["building", "home"]:
		return
	var site: Dictionary = hm.sites.get(hm.site_of(slot), {}) if hm.here(slot) else {}
	var biz := hm.business(slot)
	var p := _row("house:homestead", "house", word("plot"), s.settlement_name(_home_id(s)), TownLife.VALLEY_SID, site.get("door"))
	p["building_id"] = 0
	p["hearth"] = false
	p["lives_here"] = family[1] if String(family[0]) == ValleyWeave._homestead_lot(slot) else []
	p["till"] = int(biz["treasury_cp"]) if biz.has("treasury_cp") else -1
	out.append(p)


## [the lot his family lives at, their names]; ["", []] without one.
static func _family_at(_s: ValleySession, slot: int, land: ValleyLand) -> Array:
	var vf := _host(land).get_node_or_null(ValleyFamily.NODE_NAME) as ValleyFamily if _host(land) != null else null
	var st := vf.state(slot) if vf != null else {}
	var sp: Dictionary = st.get("spouse", {})
	if sp.is_empty():
		return ["", []]
	return [vf.spouse_home(slot), [String(sp.get("name", ""))] + (st.get("children", []) as Array).map(func(c: Dictionary) -> String: return String(c.get("given_name", "")))]


static func _estates(s: ValleySession, slot: int, land: ValleyLand, out: Array[Dictionary]) -> void:
	var m := ValleyManor.of(s)
	if m == null or m.sim == null:
		return
	for eid: int in m.estates_of(slot):
		var est: Dictionary = m.sim.estates[eid]
		var me: Dictionary = m.meta.get(eid, {})
		var id := int(est["chronicle_settlement_id"])
		var seat := m.seat_of(eid)
		var at: Variant = seat.get("door")
		var town := s.settlement_name(id)
		var r := _row("estate:%d" % eid, "estate", String(est["name"]), town, _sid(s, id), at)
		r["till"] = maxi(0, int(est["treasury_cp"]))
		r["owed"] = m.debt_of(eid)
		for rid: Variant in est["retainer_ids"]:
			var rr := m.sim.get_retainer(int(rid))
			if bool(rr.get("active", false)):
				(r["hands"] as Array).append({"name": String(rr["name"]), "wage": int(rr["weekly_wage_cp"]), "trait": _sub("roles", String(rr["role"]))})
		var last: Dictionary = me.get("last", {})
		if last.has("tick"):                       # (a sheet from before 30 December does not say when it was)
			r["week"] = _week(int(last["tick"]), int(last["rent_cp"]) + int(last["produce_cp"]), int(last["wages_cp"]), 0, int(last["tax_cp"]) + int(last["upkeep_cp"]), int(last.get("robbed_cp", 0)))
		if int(me.get("short", 0)) > 0 and int(r["owed"]) > 0:
			var left := (int((ValleyManor.live_cfg().get("lose", {}) as Dictionary).get("weeks", 4)) - int(me["short"])) * WEEK - int(me.get("days", 0))
			var home := _sid(s, id) == TownLife.VALLEY_SID
			var where := word("at_house", {"house": String(seat["label"])}) if not seat.is_empty() else word("at_stone" if home else "at_papers", {"town": town})
			_danger(r, left, word("estate_debt", {"name": r["name"], "owed": r["owed"], "where": where, "by": _by(maxi(0, left))}), at if at != null else (null if home else _duty_pos(s, land, id, "deeds")))
		out.append(r)


static func _woods(s: ValleySession, slot: int, land: ValleyLand, out: Array[Dictionary]) -> void:
	if land == null or land.upland == null:
		return
	var mine: Dictionary = land.slots.get(slot, {})
	for key: String in [CountryPines.KEY, "upland"]:
		var rec: Dictionary = mine.get(key, {})
		if int(rec.get("bought", 0)) != 1:
			continue
		var id := int(rec["sid"]) if key == CountryPines.KEY else land.upland.town()
		var town := s.settlement_name(id)
		var at: Variant = null
		var life := _life(land)
		if key == CountryPines.KEY and life != null and life.provider(CountryPines.PROVIDER) != null:
			var p := (life.provider(CountryPines.PROVIDER) as CountryPines).spot(_host(land), ValleyTownHouse.record(_host(land), id))
			at = p if p.is_finite() else null
		var r := _row("wood:%d" % id, "wood", word("wood", {"town": town}), town, _sid(s, id), at)
		r["till"] = int(rec["till"]) if int(rec["away"]) == 0 or planted == "omniscient" else -1
		var h: Dictionary = rec["hand"]
		if not h.is_empty():
			(r["hands"] as Array).append(_hand(String(h["name"]), h, h["traits"]))
			r["owed"] = ValleyHands.owed(h)
		var left := ValleyUpland.rule("let_days") - int(rec["away"])
		if h.is_empty() and int(rec["away"]) >= ValleyUpland.rule("let_warn_days"):
			_danger(r, left, word("wood_left", {"town": town, "by": _by(maxi(0, left))}), at)
		elif not h.is_empty() and int(h["since"]) - 7 >= int(ValleyHands.rule("late_after_days")):
			_late(r, String(h["name"]), h, word("at_stack"), at)
			r["lost_in_days"] = -1                  # it is the hand he loses, not the wood
		elif int(rec["seal"]) == 1 and (rec["mail"] as Array).is_empty():
			r["urgent"] = word("wood_seal", {"town": town, "sum": ValleyUpland.rule("seal_cp")})
			r["cure_pos"] = at
		out.append(r)


static func _hand(called: String, h: Dictionary, traits: Array) -> Dictionary:
	return {"name": called, "wage": int(h["wage"]), "trait": _sub("traits", ValleyUpland.nature(traits))}


## A wage overdue: he says so, and goes on the day of leave_late_days.
static func _late(r: Dictionary, called: String, h: Dictionary, where: String, at: Variant) -> void:
	var left := int(ValleyHands.rule("leave_late_days")) + 7 - int(h["since"])
	r.merge({"late_hand": called, "late_owed": ValleyHands.owed(h), "late_days": maxi(0, left)}, true)
	_danger(r, left, word("hand_late", {"who": called, "owed": ValleyHands.owed(h), "where": where, "by": _by(maxi(0, left))}), at)


static func _carts(s: ValleySession, slot: int, land: ValleyLand, out: Array[Dictionary]) -> void:
	var sh := _share(land)
	for l: Dictionary in (sh.slots.get(slot, {}) as Dictionary).get("loads", []) if sh != null else []:
		var cart := String(l["cart"])
		var id := int(l.get("from", 0))
		var town := s.settlement_name(id if id != 0 else _home_id(s))
		var at: Variant = _place(land, "carter") if id == 0 else _duty_pos(s, land, id, "carter")
		var r := _row("cart:%s" % cart, "cart", word("cart_" + cart, {"town": town}), town, _sid(s, id), at)
		var stage := String(l["stage"])
		if stage == "home":
			r["till"] = int(l["paid"])
		var late := int(ValleyShare.cfg("road").get("late_min", 0)) if String(l["why"]) == "men" and stage in ["out", "back"] and planted != "omniscient" else 0
		r["back_tick"] = int(l["home"]) - late
		r["where_text"] = word("cart_" + ("road" if stage in ["out", "back"] else stage), {"to": s.settlement_name(int(l["to"]))})
		var goods: Dictionary = (l["goods"] as Dictionary).duplicate()
		if stage in ["out", "back"] and planted != "omniscient":        # what he put on it, whatever has become of it
			for part: String in ["taken", "sold"]:
				for g: Variant in l[part]:
					goods[g] = int(goods.get(g, 0)) + int(l[part][g])
		r["goods_text"] = ValleyShare.goods_words(goods)
		out.append(r)


## (from the data: the town's store would enter him by being asked)
static func _name(h: Dictionary) -> String:
	return String(ValleyHands.person_row(String(h["key"])).get("name", ""))


## The hands of his strip and pen at Belorgard; the one at his counter with them.
static func _strip(s: ValleySession, slot: int, land: ValleyLand, out: Array[Dictionary]) -> void:
	var list: Array = ((land.slots.get(slot, {}) as Dictionary).get("hands", {}) as Dictionary).get("list", []) if land != null and land.hands != null else []
	if list.is_empty():
		return
	var at: Variant = _place(land, ValleyHands.PLACE)
	var r := _row("hands:valley", "hands", word("strip"), s.settlement_name(_home_id(s)), TownLife.VALLEY_SID, _place(land, "field"))
	var worst := {}
	for h: Dictionary in list:
		(r["hands"] as Array).append(_hand(_name(h), h, ValleyHands.person_row(String(h["key"])).get("traits", [0, 0, 0, 0, 0, 0, 0, 0])))
		r["owed"] = int(r["owed"]) + ValleyHands.owed(h)
		if int(h["since"]) - 7 >= int(ValleyHands.rule("late_after_days")) and (worst.is_empty() or int(h["since"]) > int(worst["since"])):
			worst = h
	if not worst.is_empty():
		_late(r, _name(worst), worst, word("at_bench"), at)
		r["lost_in_days"] = -1
	out.append(r)
