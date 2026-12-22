extends SceneTree
## Cloud CT kinds batch 3 (law, order, government and works): the catalogue validates, and for each kind the stock
## mean, prices, hours (by hour and under a crisis) and every act's outcome behave. Headless, no world.

const KINDS: Array[String] = ["courthouse", "gaol", "barracks", "guard_tower", "gatehouse", "town_hall", "warehouse", "wharf", "shipyard"]
const FAMILIES: Array[String] = ["", "anglo", "norse", "latin", "fey", "mixed"]
const SEED := 20261222

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("PASS ", what)
	else:
		_fails += 1
		print("FAIL ", what)


func _biz(kid: String, wealth := 1, family := "", culture := "") -> Dictionary:
	return {"bid": "t9:" + kid, "kind": kid, "sid": "t9", "index": 0, "wealth": wealth, "family": family, "culture": culture}


func _initialize() -> void:
	var finds := TownCatalog.validate()
	_ok(finds.is_empty(), "validate: %d findings %s" % [finds.size(), str(finds)])
	var band: Array = TownCatalog.top().get("price_band", [0.5, 2.5]) as Array
	var crises: Array = TownCatalog.top().get("crisis_order", []) as Array
	for kid in KINDS:
		var k := TownCatalog.kind(kid)
		_ok(not k.is_empty(), "%s: loaded" % kid)
		if k.is_empty():
			continue
		# stock and prices across wealth, family and crisis
		var stock_ok := true
		var price_ok := true
		for w in 4:
			for fam in FAMILIES:
				for cr_v: Variant in ([[]] + crises.map(func(c: Variant) -> Array: return [c])):
					var cr: Array = cr_v
					var b := _biz(kid, w, fam)
					var mean := TownModel.stock_mean(SEED, b, cr)
					var rows := TownModel.rows_of(b, cr)
					if mean.size() != rows.size():
						stock_ok = false
					for id: String in mean.keys():
						if int(mean[id]) < 0:
							stock_ok = false
					for r: Dictionary in rows:
						var p := TownModel.price_of(b, r, cr)
						var base := int(r["price"])
						if p < 1 or float(p) < floorf(base * float(band[0])) - 1.0 or float(p) > ceilf(base * float(band[1])) + 1.0:
							price_ok = false
							print("  price out of band: %s %s %d (base %d)" % [kid, r["id"], p, base])
						if TownModel.price_of(b, r, cr, 40, ["haggled"]) > p:
							price_ok = false
		_ok(stock_ok, "%s: stock_mean has a row per sold row, none negative (4 wealths x 6 families x crises)" % kid)
		_ok(price_ok, "%s: price_of inside the band; a friend's haggle never costs more" % kid)
		_ok(TownModel.stock_mean(SEED, _biz(kid, 3), []).size() >= TownModel.stock_mean(SEED, _biz(kid, 0), []).size(), "%s: a rich town sells at least as many rows as a poor one" % kid)
		_ok(TownModel.till_mean(_biz(kid, 3)) > TownModel.till_mean(_biz(kid, 0)), "%s: a rich till holds more than a poor one" % kid)
		# words
		for c: String in crises:
			var g := TownModel.greeting(_biz(kid), [c], 3)
			_ok(g != "" and g == String(((k["words"] as Dictionary)["crisis"] as Dictionary).get(c, "")), "%s: crisis %s greeting" % [kid, c])
		_ok(TownModel.greeting(_biz(kid, 1, "norse"), [], 0) != "", "%s: a norse greeting" % kid)
		# acts
		var lst := TownModel.acts_for(_biz(kid), {"open": true, "friend": 60, "rank": 3, "day": 1, "done": {}})
		var roles: Dictionary = {}
		for e: Dictionary in lst:
			roles[String(e["role"])] = int(roles.get(String(e["role"]), 0)) + 1
		_ok(int(roles.get("acts", 0)) >= 2 and roles.has("thief") and roles.has("lord") and roles.has("friend"), "%s: acts_for offers %s" % [kid, str(roles)])
		_ok(TownModel.acts_for(_biz(kid), {"open": true, "friend": 0, "rank": 0, "day": 1, "done": {}}).size() == lst.size() - 2, "%s: lord and friend acts hidden from a stranger" % kid)
		for e: Dictionary in lst:
			var a: Dictionary = e["act"]
			var wins := 0
			var loses := 0
			var good := true
			for serial in 40:
				var r := TownModel.resolve(_biz(kid), a, {"seed": SEED, "slot": 0, "serial": serial, "friend": 10, "busy": 0.5})
				if not bool(r.get("ok", false)) or (r["effects"] as Array).is_empty() or String(r.get("text", "")) == "":
					good = false
				if int(a.get("cost", 0)) > 0 and int(((r["effects"] as Array)[0] as Dictionary).get("coin", 0)) != -int(a["cost"]):
					good = false
				if r["won"] == true:
					wins += 1
				elif r["won"] == false:
					loses += 1
			var chance := a.get("chance", null) is Dictionary
			_ok(good and (not chance or (wins > 0 and loses > 0)), "%s: resolve %s (%s) %s" % [kid, a["id"], e["role"], ("won %d lost %d of 40" % [wins, loses]) if chance else "sure"])
	# hours
	_ok(TownModel.is_open(_biz("gaol"), 3.0) and TownModel.is_open(_biz("gaol"), 15.0), "gaol: manned day and night")
	_ok(TownModel.is_open(_biz("guard_tower"), 2.0) and TownModel.is_open(_biz("guard_tower"), 23.5), "guard_tower: always watched")
	_ok(TownModel.is_open(_biz("town_hall"), 10.0) and not TownModel.is_open(_biz("town_hall"), 8.0) and not TownModel.is_open(_biz("town_hall"), 17.5), "town_hall: 9 to 17")
	_ok(TownModel.is_open(_biz("courthouse"), 11.0) and not TownModel.is_open(_biz("courthouse"), 20.0), "courthouse: shut in the evening")
	_ok(TownModel.is_open(_biz("gatehouse"), 12.0) and not TownModel.is_open(_biz("gatehouse"), 23.0), "gatehouse: portcullis down at night")
	_ok(not TownModel.is_open(_biz("gatehouse"), 12.0, ["siege"]) and not TownModel.is_open(_biz("gatehouse"), 3.0, ["siege"]), "gatehouse: shut all day under siege")
	_ok(TownModel.is_open(_biz("barracks"), 3.0, ["siege"]) and not TownModel.is_open(_biz("barracks"), 3.0), "barracks: manned all night under siege only")
	_ok(not TownModel.is_open(_biz("warehouse"), 18.0, ["unrest"]) and TownModel.is_open(_biz("warehouse"), 18.0), "warehouse: curfew under unrest")
	_ok(TownModel.is_open(_biz("wharf"), 5.5) and not TownModel.is_open(_biz("wharf"), 4.0), "wharf: opens with the boats at dawn")
	_ok(TownModel.is_open(_biz("shipyard"), 7.0) and not TownModel.is_open(_biz("shipyard"), 19.0), "shipyard: day hours")
	# crisis moves prices
	var gate := _biz("gatehouse")
	var tok := TownModel.row_of(gate, "toll_token")
	_ok(TownModel.price_of(gate, tok, ["siege"]) > TownModel.price_of(gate, tok), "gatehouse: toll dearer under siege")
	_ok(TownModel.row_of(_biz("warehouse"), "bulk_grain", ["famine"]).is_empty(), "warehouse: grain bay locked in famine")
	# planning: a walled trading town with every host building
	var types := ["courthouse", "gaol", "barracks", "watchtower", "gatehouse", "moot_hall", "warehouse", "wharf", "shipyard"]
	for _f in 30:   # a city's street frontage: the kinds with no building of their own share it
		types.append("shop_house")
	var bs: Array = []
	for i in types.size():
		bs.append({"id": "b%d" % i, "type": types[i], "pos": Vector3(i, 0, 0), "district": ""})
	var town := {"sid": "t9", "entity": 77, "name": "Saltmere", "tier": "city", "wealth": 2, "culture": "", "family": "anglo",
		"trades": ["trade"], "facts": {"walls": true, "water": true, "coast": true}, "buildings": bs, "places": []}
	var planned: Dictionary = {}
	for b: Dictionary in TownModel.plan_town(SEED, town):
		planned[String(b["kind"])] = b
	for kid in ["gaol", "barracks", "gatehouse", "town_hall", "warehouse", "wharf"]:
		if not TownModel.may_have(SEED, town, kid):   # rare in this one town (rarity), not a placement fault
			_ok(not planned.has(kid), "plan_town: %s is rare and absent here, as may_have says" % kid)
			continue
		_ok(planned.has(kid) and String(planned[kid].get("why", "")).contains("Saltmere"), "plan_town: %s placed in a trading city, with why" % kid)
	var village := town.duplicate(true)
	village["tier"] = "village"
	var vk: Array = []
	for b: Dictionary in TownModel.plan_town(SEED, village):
		vk.append(String(b["kind"]))
	_ok(not vk.has("gatehouse") and not vk.has("courthouse") and not vk.has("barracks"), "plan_town: a village has no gatehouse, court or barracks (%s)" % str(vk))
	var inland := town.duplicate(true)
	inland["trades"] = ["grain"]
	inland["facts"] = {}   # no water near: the facts, not the trade, keep the wharf away
	var ik: Array = []
	for b: Dictionary in TownModel.plan_town(SEED, inland):
		ik.append(String(b["kind"]))
	_ok(not ik.has("wharf") and not ik.has("shipyard"), "plan_town: an inland grain town has no wharf or shipyard")
	print("test_town_kinds3: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)
