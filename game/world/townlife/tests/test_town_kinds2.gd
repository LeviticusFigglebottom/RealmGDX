extends SceneTree
## Cloud CT kinds batch 2 (faith, care, learning, leisure, homes): every kind loads and validates, has stock with
## prices at a few wealths, cultures and crises, sensible hours, acts that resolve, and games of chance that win
## sometimes, lose sometimes and leave the house ahead on average.
##   godot --headless --path game --script res://world/townlife/tests/test_town_kinds2.gd

const KINDS: Array[String] = ["temple", "hospital", "bathhouse", "gaming_house", "library", "academy", "guildhall",
	"theatre", "noble_house", "slum_lodging"]
## Hours each kind must be open at, and shut at (its usual day, no crisis).
const OPEN_AT := {"temple": [7.0, 12.0, 19.5], "hospital": [3.0, 12.0, 23.0], "bathhouse": [6.5, 10.0], "gaming_house": [19.0, 23.5, 1.5],
	"library": [9.0, 15.0], "academy": [8.0, 14.0], "guildhall": [9.0, 17.0], "theatre": [15.0, 21.0], "noble_house": [10.0, 16.0],
	"slum_lodging": [0.5, 12.0, 23.5]}
const SHUT_AT := {"temple": [2.0, 22.0], "hospital": [], "bathhouse": [15.0, 20.0, 3.0], "gaming_house": [10.0, 15.0, 4.0],
	"library": [6.0, 21.0], "academy": [5.0, 20.0], "guildhall": [6.0, 20.0], "theatre": [10.0, 23.5, 2.0], "noble_house": [7.0, 20.0],
	"slum_lodging": []}

var _fail := 0


func _ok(c: bool, what: String, extra: Variant = "") -> void:
	if c:
		print("PASS ", what)
	else:
		_fail += 1
		print("FAIL ", what, " ", extra)


func _biz(kid: String, wealth := 1, culture := "", family := "") -> Dictionary:
	return {"bid": "t1:" + kid, "kind": kid, "sid": "t1", "index": 0, "wealth": wealth, "culture": culture, "family": family}


func _initialize() -> void:
	var found := TownCatalog.validate()
	_ok(found.is_empty(), "TownCatalog.validate() has no findings", found)
	var seed := 4242
	for kid: String in KINDS:
		var k := TownCatalog.kind(kid)
		_ok(not k.is_empty(), "%s: loads" % kid)
		if k.is_empty():
			continue
		_ok((k.get("wealth", []) as Array).size() == 4, "%s: four wealth rows" % kid)
		_ok((k.get("culture", {}) as Dictionary).size() >= 2, "%s: at least two culture variants" % kid)
		for c: String in (k.get("crisis", {}) as Dictionary).keys():
			_ok(String((((k.get("words", {}) as Dictionary).get("crisis", {})) as Dictionary).get(c, "")) != "", "%s: crisis %s has a greeting" % [kid, c])
		_ok(((k.get("words", {}) as Dictionary).get("names", []) as Array).size() >= 4, "%s: four or more name forms" % kid)
		_ok(k.get("thief", null) is Dictionary and k.get("lord", null) is Dictionary and k.get("friend", null) is Dictionary, "%s: thief, lord and friend acts" % kid)
		_ok(int((k["lord"] as Dictionary).get("rank_min", 0)) >= 3, "%s: lord act needs rank 3" % kid)
		_ok(int((k["friend"] as Dictionary).get("min_friend", 0)) >= 50, "%s: friend act needs friendship 50" % kid)
		var tl: Array = ((k["thief"] as Dictionary).get("chance", {}) as Dictionary).get("lose", []) as Array
		var has_law := false
		var has_fr := false
		for e: Dictionary in tl:
			has_law = has_law or e.has("law")
			has_fr = has_fr or (e.has("friend") and int(e["friend"]) < 0)
		_ok(has_law and has_fr, "%s: a caught thief meets the law and loses friendship" % kid)
		# stock and prices at every wealth, two cultures, and each crisis
		for w in 4:
			var b := _biz(kid, w)
			var mean := TownModel.stock_mean(seed, b)
			var rows := TownModel.rows_of(b)
			_ok(not rows.is_empty() and mean.size() == rows.size(), "%s: wealth %d sells %d rows" % [kid, w, rows.size()], mean)
			var bad := ""
			for r: Dictionary in rows:
				var p := TownModel.price_of(b, r)
				var lo := int(floor(float(int(r["price"])) * 0.5))
				var hi := int(ceil(float(int(r["price"])) * 2.5))
				if p < maxi(1, lo) or p > hi or int(mean.get(String(r["id"]), 0)) < 0:
					bad += "%s=%d " % [String(r["id"]), p]
			_ok(bad == "", "%s: wealth %d prices inside the band" % [kid, w], bad)
		for cu: String in (k.get("culture", {}) as Dictionary).keys():
			var bc := _biz(kid, 1, cu, cu)
			_ok(not TownModel.rows_of(bc).is_empty() and TownModel.greeting(bc, [], 3) != "", "%s: culture %s has stock and a greeting" % [kid, cu])
		for c: String in (k.get("crisis", {}) as Dictionary).keys():
			var bk := _biz(kid, 1)
			var rows_c := TownModel.rows_of(bk, [c])
			_ok(TownModel.greeting(bk, [c], 1) == String((((k.get("words", {}) as Dictionary).get("crisis", {})) as Dictionary).get(c, "")), "%s: %s greeting" % [kid, c])
			var p_ok := true
			for r: Dictionary in rows_c:
				p_ok = p_ok and TownModel.price_of(bk, r, [c]) >= 1
			_ok(p_ok, "%s: %s prices" % [kid, c])
		# hours
		var bh := _biz(kid)
		for h: float in (OPEN_AT[kid] as Array):
			_ok(TownModel.is_open(bh, h), "%s: open at %.1f" % [kid, h])
		for h: float in (SHUT_AT[kid] as Array):
			_ok(not TownModel.is_open(bh, h), "%s: shut at %.1f" % [kid, h])
		# acts: each resolves with a few serials, and offers itself
		var acts: Array = (k.get("acts", []) as Array).duplicate()
		for role: String in ["thief", "lord", "friend"]:
			acts.append(k[role])
		for a: Dictionary in acts:
			var all_ok := true
			for s in 4:
				var res := TownModel.resolve(bh, a, {"seed": seed, "slot": 0, "serial": s, "friend": 0, "busy": 0.5})
				all_ok = all_ok and bool(res.get("ok", false)) and String(res.get("text", "")) != "" and (res.get("effects", []) as Array).size() > 0 \
					or (bool(res.get("ok", false)) and a.has("chance") and res.get("won") == false and int(a.get("cost", 0)) > 0)
			_ok(all_ok, "%s: act %s resolves" % [kid, String(a.get("id", ""))])
		var listed := TownModel.acts_for(bh, {"open": true, "friend": 60, "rank": 3, "day": 1, "done": {}, "money": 1000, "crises": TownCatalog.top().get("crisis_order", []) as Array})
		_ok(listed.size() == acts.size(), "%s: acts_for offers all %d acts to a friendly lord" % [kid, acts.size()], listed.size())
	_check_games(seed)
	_check_special()
	print("RESULT ", "FAIL" if _fail > 0 else "PASS", " (%d failed)" % _fail)
	quit(1 if _fail > 0 else 0)


## The gaming house's games and the slum's knucklebones: over many serials each wins sometimes and loses sometimes,
## and the house comes out ahead (net coin to the player < 0).
func _check_games(seed: int) -> void:
	var games := [["gaming_house", "hazard", 50], ["gaming_house", "three_crowns", 50], ["gaming_house", "long_pot", 200],
		["slum_lodging", "knucklebones", 50]]
	for g: Array in games:
		var b := _biz(String(g[0]))
		var a: Dictionary = TownModel.act_by_id(b, String(g[1])).get("act", {})
		_ok(not a.is_empty(), "%s: game %s exists" % [g[0], g[1]])
		if a.is_empty():
			continue
		var wins := 0
		var n := int(g[2])
		for s in n:
			var res := TownModel.resolve(b, a, {"seed": seed, "slot": 0, "serial": s, "friend": 80, "busy": 1.0})
			if res.get("won") == true:
				wins += 1
		_ok(wins > 0 and wins < n, "%s: %s wins sometimes and loses sometimes over %d serials (%d won)" % [g[0], g[1], n, wins])
		# on average: many players, many nights (the luck of 50 throws can favour a player; 4000 cannot)
		var net := 0
		var total := 4000
		for s in total:
			var res := TownModel.resolve(b, a, {"seed": seed, "slot": s % 8, "serial": s / 8, "friend": 80, "busy": 1.0})
			for e: Dictionary in (res.get("effects", []) as Array):
				net += int(e.get("coin", 0))
		# expected value from the odds: the house edge is in the data, not luck
		var c: Dictionary = a["chance"]
		var pay := 0
		for e: Dictionary in (c["win"] as Array):
			pay += int(e.get("coin", 0))
		var ev := float(c["p"]) * float(pay) - float(int(a.get("cost", 0)))
		_ok(ev < 0.0, "%s: %s has a house edge (EV %.2f copper a game)" % [g[0], g[1], ev])
		_ok(net < 0, "%s: %s leaves the house ahead over %d games (player net %d)" % [g[0], g[1], total, net])


## Kind-specific promises: the slum's cheap bed sometimes robs you; the hospital's plague raises cure prices; the
## temple's famine fills the bread; the theatre shuts in plague; the gaming house runs past midnight.
func _check_special() -> void:
	var sl := _biz("slum_lodging")
	var a: Dictionary = TownModel.act_by_id(sl, "cheap_bed").get("act", {})
	var robbed := 0
	var slept := 0
	for s in 60:
		var res := TownModel.resolve(sl, a, {"seed": 7, "slot": 0, "serial": s, "friend": 0, "busy": 0.0})
		for e: Dictionary in (res.get("effects", []) as Array):
			if e.has("sleep"):
				slept += 1
			if e.has("coin") and int(e["coin"]) < -5:
				robbed += 1
	_ok(slept == 60 and robbed > 0 and robbed < 60, "slum_lodging: a cheap bed always sleeps, sometimes robs (%d of 60)" % robbed)
	var h := _biz("hospital")
	var row := TownModel.row_of(h, "silverleaf_draught")
	_ok(TownModel.price_of(h, row, ["plague"]) > TownModel.price_of(h, row), "hospital: plague raises the price of a cure (%d -> %d)" % [TownModel.price_of(h, row), TownModel.price_of(h, row, ["plague"])])
	var t := _biz("temple")
	var m0 := TownModel.stock_mean(1, t)
	var m1 := TownModel.stock_mean(1, t, ["famine"])
	_ok(int(m1.get("dole_loaf", 0)) > int(m0.get("dole_loaf", 0)), "temple: famine fills the bread dole (%d -> %d)" % [int(m0.get("dole_loaf", 0)), int(m1.get("dole_loaf", 0))])
	_ok(TownModel.is_open(t, 3.0, ["plague"]), "temple: open all night in a plague")
	_ok(not TownModel.is_open(_biz("theatre"), 19.0, ["plague"]), "theatre: shut in a plague")
	var nh := _biz("noble_house")
	_ok("luxury" in (TownCatalog.kind("noble_house").get("buys", []) as Array), "noble_house: buys luxury")
	_ok(TownCatalog.tier_index(String(TownCatalog.kind("temple").get("tier_min", ""))) == TownCatalog.tier_index("village"), "temple: a village may have a chapel")
	var town := {"sid": "s9", "entity": 99, "name": "Testford", "tier": "village", "wealth": 1, "culture": "", "family": "", "trades": [], "facts": {},
		"buildings": [{"id": "b1", "type": "chapel", "pos": Vector3.ZERO, "district": ""}], "places": []}
	var kinds_here: Array = []
	for s in 12:
		for bz: Dictionary in TownModel.plan_town(s, town):
			if String(bz["kind"]) != "temple" or String(bz["building_id"]) == "b1":
				kinds_here.append(String(bz["kind"]))
	_ok(kinds_here.count("temple") == 12, "temple: a village's chapel is its temple, in every seed (a duty, town_life.json; %d of 12)" % kinds_here.count("temple"))
	var city := town.duplicate(true)
	city["tier"] = "city"
	city["wealth"] = 3
	city["trades"] = ["cloth"]
	var bs: Array = []
	var types := ["chapel", "pilgrim_hospice", "bathhouse", "gaming_house", "library", "academy", "guildhall", "theatre", "noble_mansion", "tenement"]
	for i in types.size():
		bs.append({"id": "c%d" % i, "type": types[i], "pos": Vector3(i, 0, 0), "district": ""})
	city["buildings"] = bs
	var seen: Dictionary = {}
	var names: Dictionary = {}
	for s in 10:
		city["entity"] = 100 + s
		city["sid"] = "c%d" % s
		for bz: Dictionary in TownModel.plan_town(s, city):
			seen[String(bz["kind"])] = int(seen.get(String(bz["kind"]), 0)) + 1
			names[String(bz["name"])] = true
	var all_seen := true
	for kid: String in KINDS:
		all_seen = all_seen and int(seen.get(kid, 0)) > 0
	_ok(all_seen, "every kind turns up in some of ten rich cities", seen)
	_ok(names.size() >= 40, "ten cities' places have different names (%d names)" % names.size())
	_ok(nh.size() > 0, "noble_house: record")
