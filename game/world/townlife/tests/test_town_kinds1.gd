extends SceneTree
## Cloud CT kinds batch 1 (trade and craft): every kind in KINDS loads, validates and runs through TownModel with sane
## numbers, at every wealth, in several cultures and in every crisis. No world, no session.
##   VALID    TownCatalog.validate() has no finding for these kinds
##   STOCK    stock_mean and price_of at every wealth x culture x crisis: rows on sale, prices inside the price band
##   LOOP     no row that hands a market good costs less than the keeper would pay back for it (no buy-sell loop)
##   HOURS    open at a mid-hour, shut outside (unless always open), a crisis's hours honoured
##   ACTS     acts_for offers the fun acts, the thief, the lord at rank 3 and the friend at friendship 60; resolve rolls
##            both outcomes over serials; no repeatable paid game pays more than it costs on average
##   WORDS    a greeting for each crisis and the plain day, names that fill
##   PLAN     plan_town: a hamlet keeps at most 3 kinds; across many towns no kind of this batch is in every one
##   BREW     the alchemist's bench act names the brew part, its station and recipe are StationCraft's; TownBrew refuses
##            cleanly with no session
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_kinds1.gd

const KINDS: Array[String] = ["inn", "tavern", "smith", "cookshop", "bakery", "apothecary", "alchemist", "armourer",
	"bowyer", "tailor", "brewery", "pawnbroker", "market_hall", "stable"]
const BASE := {"grain": 12, "meat_fish": 16, "timber": 12, "stone": 16, "iron": 28, "tools_weapons": 48, "cloth": 24, "luxury": 80}

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s %s" % [gate, label, detail])


func _biz(kid: String, wealth: int, culture: String, family: String) -> Dictionary:
	return {"bid": "t1:%s" % kid, "kind": kid, "sid": "t1", "index": 0, "name": kid, "keeper": "K", "wealth": wealth,
		"culture": culture, "family": family}


func _run() -> void:
	TownCatalog.data(true)
	var finds := TownCatalog.validate()
	var mine: Array[String] = []
	for f: String in finds:
		for k: String in KINDS:
			if f.contains(" %s:" % k):
				mine.append(f)
	_ok("VALID", "no findings for batch 1", mine.is_empty(), str(mine))
	var crises: Array = TownCatalog.top().get("crisis_order", []) as Array
	for kid: String in KINDS:
		var k := TownCatalog.kind(kid)
		_ok("VALID", "%s loads" % kid, not k.is_empty())
		if k.is_empty():
			continue
		_stock(kid, k, crises)
		_hours(kid, k, crises)
		_acts(kid, k)
		_words(kid, k, crises)
	_plan()
	_brew()
	print("town kinds 1: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _stock(kid: String, k: Dictionary, crises: Array) -> void:
	var cultures: Array = [["", ""]]
	for c: String in (k.get("culture", {}) as Dictionary).keys():
		cultures.append([c, ""])
		cultures.append(["", c])
	var bad: Array[String] = []
	var loops: Array[String] = []
	var n := 0
	for w in 4:
		for cu: Array in cultures:
			for cr: Variant in [null] + crises:
				var cl: Array = [] if cr == null else [cr]
				var b := _biz(kid, w, String(cu[0]), String(cu[1]))
				var mean := TownModel.stock_mean(7, b, cl)
				var rows := TownModel.rows_of(b, cl)
				if rows.is_empty() or mean.is_empty():
					bad.append("w%d %s %s: nothing on sale" % [w, cu, cl])
				for r: Dictionary in rows:
					n += 1
					for fr: int in [0, 60]:
						for bf: Array in [[], ["haggled"]]:
							var p := TownModel.price_of(b, r, cl, fr, bf)
							if p < 1 or float(p) > float(int(r["price"])) * 2.5 + 1.0 or float(p) < float(int(r["price"])) * 0.5 - 1.0:
								bad.append("%s price %d" % [r["id"], p])
							var g: Variant = (r.get("use", {}) as Dictionary).get("good", null)
							if g is Array and int(g[1]) > 0:
								var back := float(int(g[1]) * int(BASE[String(g[0])])) * 0.75 * 0.95
								if float(p) <= back:
									loops.append("%s w%d %s %s: %d <= %.1f" % [r["id"], w, cu, cl, p, back])
					if int(mean.get(String(r["id"]), -1)) < 0:
						bad.append("%s has no mean" % r["id"])
	_ok("STOCK", "%s rows and prices sane (%d checks)" % [kid, n], bad.is_empty(), str(bad.slice(0, 4)))
	_ok("LOOP", "%s no buy-sell loop" % kid, loops.is_empty(), str(loops.slice(0, 4)))
	var tm := TownModel.till_mean(_biz(kid, 3, "", ""))
	_ok("STOCK", "%s till grows with wealth" % kid, tm > TownModel.till_mean(_biz(kid, 0, "", "")) and tm > 0, str(tm))


func _hours(kid: String, k: Dictionary, crises: Array) -> void:
	var b := _biz(kid, 1, "", "")
	var h: Dictionary = k["hours"]
	var o := float(h["open"])
	var c := float(h["close"])
	var always := o == c or (o <= 0.0 and c >= 24.0)
	var mid := fposmod(o + fposmod(c - o, 24.0) * 0.5, 24.0) if not always else 12.0
	_ok("HOURS", "%s open at %.1f" % [kid, mid], TownModel.is_open(b, mid))
	if not always:
		_ok("HOURS", "%s shut just before opening" % kid, not TownModel.is_open(b, fposmod(o - 0.5, 24.0)))
	for cr: String in crises:
		var ch: Variant = ((k.get("crisis", {}) as Dictionary).get(cr, {}) as Dictionary).get("hours", null)
		if ch is Dictionary:
			var hh := TownModel.hours_of(b, [cr])
			_ok("HOURS", "%s %s hours honoured" % [kid, cr], int(hh["open"]) == int(ch["open"]) and int(hh["close"]) == int(ch["close"]))


func _acts(kid: String, k: Dictionary) -> void:
	var b := _biz(kid, 1, "", "")
	var listed := TownModel.acts_for(b, {"open": true, "friend": 60, "rank": 3, "day": 4, "done": {}, "money": 1000})
	var roles := {}
	for e: Dictionary in listed:
		roles[String(e["role"])] = int(roles.get(String(e["role"]), 0)) + 1
	_ok("ACTS", "%s offers acts, thief, lord, friend" % kid, int(roles.get("acts", 0)) >= 2 and roles.has("thief") and roles.has("lord") and roles.has("friend"), str(roles))
	var low := TownModel.acts_for(b, {"open": true, "friend": 0, "rank": 0, "day": 4, "done": {}, "money": 1000})
	var gated := true
	for e: Dictionary in low:
		if String(e["role"]) in ["lord", "friend"]:
			gated = false
	_ok("ACTS", "%s lord and friend gated" % kid, gated)
	var lord: Dictionary = k.get("lord", {}) as Dictionary
	_ok("ACTS", "%s lord rank_min 3" % kid, int(lord.get("rank_min", 0)) >= 3)
	var fr: Dictionary = k.get("friend", {}) as Dictionary
	_ok("ACTS", "%s friend min_friend ~50" % kid, int(fr.get("min_friend", 0)) >= 40)
	var thief: Dictionary = k.get("thief", {}) as Dictionary
	var lose_law := false
	var lose_friend := false
	for e: Dictionary in ((thief.get("chance", {}) as Dictionary).get("lose", []) as Array):
		lose_law = lose_law or e.has("law")
		lose_friend = lose_friend or (e.has("friend") and int(e["friend"]) < 0)
	_ok("ACTS", "%s thief caught: law and friendship lost" % kid, lose_law and lose_friend)
	var all: Array = (k["acts"] as Array).duplicate()
	all.append(thief)
	for a: Dictionary in all:
		if not (a.get("chance", null) is Dictionary):
			continue
		var wins := 0
		var coin := 0
		for s in 200:
			var r := TownModel.resolve(b, a, {"seed": 11, "slot": 0, "serial": s, "friend": 0, "busy": 0.0})
			if bool(r["won"]):
				wins += 1
			for e: Dictionary in (r["effects"] as Array):
				if e.has("coin"):
					coin += int(e["coin"])
		_ok("ACTS", "%s %s rolls both ways" % [kid, a["id"]], wins > 0 and wins < 200, "%d/200" % wins)
		if int(a.get("cost", 0)) > 0 and not bool(a.get("once_per_day", false)):
			_ok("ACTS", "%s %s repeatable game loses on average" % [kid, a["id"]], coin < 0, "net %d over 200" % coin)


func _words(kid: String, k: Dictionary, crises: Array) -> void:
	var b := _biz(kid, 1, "", "")
	_ok("WORDS", "%s plain greeting" % kid, TownModel.greeting(b, [], 3) != "")
	for cr: String in crises:
		if (k.get("crisis", {}) as Dictionary).has(cr):
			_ok("WORDS", "%s %s greeting" % [kid, cr], TownModel.greeting(b, [cr], 3) == String(((k["words"] as Dictionary)["crisis"] as Dictionary).get(cr, "?")))
	var forms: Array = (k["words"] as Dictionary).get("names", []) as Array
	var filled := true
	for f: String in forms:
		var t := TownModel.fill(f, {"owner": "Ashby", "town": "Belorgard"})
		filled = filled and not t.contains("{")
	_ok("WORDS", "%s %d name forms fill" % [kid, forms.size()], forms.size() >= 4 and filled)
	_ok("WORDS", "%s culture variants" % kid, (k.get("culture", {}) as Dictionary).size() >= 2)


func _town(ent: int, tier: String, wealth: int) -> Dictionary:
	var bs: Array = []
	var types: Array = ["tavern", "smithy", "shop_house", "townhouse", "merchant_house", "townhouse_row", "smithy_house",
		"trading_post", "longhouse", "cottage", "croft", "market_cross", "inn", "bakery", "apothecary", "alchemist", "armourer",
		"bowyer", "brewery", "market_hall", "posting_house", "weaver", "shambles"]
	var districts: Array = ["market", "craft", "noble", "temple", "slum", "docks", "garrison", "works"]
	for i in 60:
		bs.append({"id": "b%d" % i, "type": String(types[i % types.size()]), "pos": Vector3(i, 0, 0), "district": String(districts[i % districts.size()])})
	return {"sid": "s%d" % ent, "entity": ent, "name": "T%d" % ent, "tier": tier, "wealth": wealth, "culture": "", "family": "",
		"trades": ["grain", "iron", "cloth", "trade", "timber"], "facts": {}, "crises": [], "buildings": bs, "places": []}


func _plan() -> void:
	var counts := {}
	var hamlet_ok := true
	var towns := 0
	for ent in range(1, 61):
		var hp := TownModel.plan_town(5, _town(ent, "hamlet", 1))
		if hp.size() > 3:
			hamlet_ok = false
		for tier: String in ["town", "city"]:
			towns += 1
			for bz: Dictionary in TownModel.plan_town(5, _town(ent, tier, 2)):
				counts[String(bz["kind"])] = int(counts.get(String(bz["kind"]), 0)) + 1
	_ok("PLAN", "a hamlet keeps at most 3 kinds", hamlet_ok)
	var everywhere: Array[String] = []
	for kid: String in KINDS:
		if int(counts.get(kid, 0)) >= towns:
			everywhere.append(kid)
	var due: Array = []                    # what no town may lack (town_life.json duties)
	for row: Array in (TownCatalog.top()["duties"] as Dictionary)["town"]:
		due.append_array(row)
	_ok("PLAN", "no kind of batch 1 in every town but what is a duty", everywhere.all(func(k: String) -> bool: return k in due), str(everywhere))
	var seen := 0
	for kid: String in KINDS:
		if int(counts.get(kid, 0)) > 0:
			seen += 1
	_ok("PLAN", "most of batch 1 appear somewhere", seen >= 12, "%d/%d %s" % [seen, KINDS.size(), counts])


func _brew() -> void:
	var e := TownModel.act_by_id(_biz("alchemist", 2, "", ""), "rent_bench")
	var a: Dictionary = e.get("act", {}) as Dictionary
	_ok("BREW", "alchemist bench act uses the brew part", String(a.get("handler", "")) == "brew")
	var bw: Dictionary = a.get("brew", {}) as Dictionary
	_ok("BREW", "station and recipe exist in StationCraft", StationCraft.STATION_SPECS.has(String(bw.get("station", "")))
		and not StationCraft.recipe_of(String(bw.get("station", "")), String(bw.get("recipe", ""))).is_empty()
		and not StationCraft.material_of(String(bw.get("station", "")), String(bw.get("material", ""))).is_empty())
	var tb := TownBrew.new()
	var lv := Node.new()
	var r: Dictionary = tb.handle(null, lv, _biz("alchemist", 2, "", ""), a, {"money": 100})
	lv.free()
	_ok("BREW", "refuses cleanly with no session", not bool(r.get("ok", true)) and (r.get("effects", [1]) as Array).is_empty(), str(r))
	_ok("BREW", "band words", TownBrew.band_word(bw.get("bands", []) as Array, 0.9) == String((bw.get("bands", ["", "", "", ""]) as Array)[3])
		and TownBrew.band_word(bw.get("bands", []) as Array, 0.1) == String((bw.get("bands", [""]) as Array)[0]))
