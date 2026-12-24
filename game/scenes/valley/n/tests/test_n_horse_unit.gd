extends SceneTree
## Lane N (docs/cloud/n/reach/horse_keep.md): what a horse costs to keep, and the seasons of the land's trades. Pure
## rules, no valley, instant.
##   GRASS    out on the grass she stays well for nothing; a winter's grass holds her more than a week
##   STALL    her stall is a few coppers a day on a slate that never grows past its bound
##   TOWN     in town his own grain feeds her first, else a stall boy, never with the last coppers
##   NEGLECT  unfed she grows lean, then hungry and slow (never under the bound), never dies, and goes home only a day or
##            more after a word that she will; one good week puts her right
##   SHOES    a set lasts a month of common riding, soft ground is kinder; worn, then cast, each once told
##   SAVE     the record goes through JSON; a save from before opens; a half copper and a wild belly are refused
##   SEASON   each place gives its season's share day by day, the year adds up to the old measure, and the best trade is
##            another one in spring, summer and autumn
##   SAYS     the buyer names what she has too much of, what she wants, the season and the next
##   PLANTED  a horse that runs off unannounced, one that bills without end, seasons that are all the same: all caught
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_horse_unit.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run()
	print("test_n_horse_unit: %d passed, %d failed" % [_passed, _failed])
	quit(_failed)


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


## `days` days by `fn` (ValleyHorseKeep.turn's shape) at one place: {rec, said: [[day, word]], coin, grain, homes: [day], faults}.
func _live(fn: Callable, days: int, at: String, winter: bool, grain: int, coin: int, rec: Dictionary = {}) -> Dictionary:
	if rec.is_empty():
		rec = ValleyHorseKeep.fresh(100)
	var out := {"rec": rec, "said": [], "coin": 0, "grain": 0, "homes": [], "faults": []}
	var warned := -1
	for d in range(101, 101 + days):
		var was := int(rec["belly"])
		var r: Dictionary = fn.call(rec, d, at, winter, grain, coin)
		grain -= int(r["grain"])
		coin -= int(r["coin"])
		out["coin"] = int(out["coin"]) + int(r["coin"])
		out["grain"] = int(out["grain"]) + int(r["grain"])
		if String(r["said"]) != "":
			(out["said"] as Array).append([d, String(r["said"])])
		if String(r["said"]) == "will_go":
			warned = d
		if bool(r["home"]):
			(out["homes"] as Array).append(d)
			if warned < 0 or d <= warned:
				(out["faults"] as Array).append("went home on day %d without a word before" % d)
			warned = -1
		if int(rec["belly"]) < 0 or was - int(rec["belly"]) > ValleyHorseKeep.num("loss_a_day"):
			(out["faults"] as Array).append("belly %d -> %d" % [was, int(rec["belly"])])
		if int(rec["owed"]) > ValleyHorseKeep.num("slate_max_cp"):
			(out["faults"] as Array).append("owes %d on day %d" % [int(rec["owed"]), d])
		if float(ValleyHorseKeep.effect(rec)["speed"]) < 0.75:
			(out["faults"] as Array).append("too slow")
	return out


static func _regen(kind: String, se: String, from: int, days: int) -> int:
	var n := 0
	for d in range(from, from + days):
		n += ValleyLand.regen_on(kind, se, d)
	return n


## Which place gives the most beyond its usual measure in each season.
static func _best(bp: Callable) -> Array[String]:
	var out: Array[String] = []
	for se: String in FarmingFishingSim.SEASONS:
		var top := ""
		for k: String in ["fishing", "quarry", "hunt"]:
			if top == "" or int(bp.call(k, se)) > int(bp.call(top, se)):
				top = k
		out.append(top)
	return out


func _run() -> void:
	print("test_n_horse_unit: a horse and the seasons")
	var turn := Callable(ValleyHorseKeep, &"turn")
	var g := _live(turn, 60, "grass", false, 5, 500)
	_ok("GRASS", "sixty days on the grass cost nothing and she is well", int(g["rec"]["belly"]) == 100 and int(g["coin"]) + int(g["grain"]) + int(g["rec"]["owed"]) == 0 and (g["said"] as Array).is_empty())
	var w := _live(turn, 8, "grass", true, 0, 0)
	_ok("GRASS", "a week of winter grass and she is still in flesh", ValleyHorseKeep.belly_word(w["rec"]) == "" and int(w["rec"]["belly"]) < 100, str(w["rec"]["belly"]))
	var st := _live(turn, 10, "stall", false, 5, 0)
	_ok("STALL", "ten days in her stall: a few coppers on the slate, none taken, no grain", int(st["rec"]["owed"]) == 20 and int(st["coin"]) == 0 and int(st["grain"]) == 0 and int(st["rec"]["belly"]) == 100, str(st["rec"]))
	var lg := _live(turn, 200, "stall", false, 0, 0)
	_ok("STALL", "a slate never settled stops at its bound, and she stays put", (lg["faults"] as Array).is_empty() and int(lg["rec"]["owed"]) == ValleyHorseKeep.num("slate_max_cp") and (lg["homes"] as Array).is_empty(), str(lg["faults"]))
	var t1 := _live(turn, 9, "bare", false, 3, 500)
	_ok("TOWN", "nine days in town eat three measures of his grain and no copper", int(t1["grain"]) == 3 and int(t1["coin"]) == 0 and int(t1["rec"]["belly"]) == 100, str(t1))
	var t2 := _live(turn, 10, "bare", false, 0, 500)
	_ok("TOWN", "without grain a stall boy feeds her for two coppers a day", int(t2["coin"]) == 20 and int(t2["rec"]["belly"]) == 100)
	var t3 := _live(turn, 4, "bare", false, 0, 23)
	_ok("TOWN", "never with the last coppers", int(t3["coin"]) == 2 and int(t3["rec"]["belly"]) < 100, "took %d of 23" % int(t3["coin"]))
	var n := _live(turn, 60, "bare", false, 0, 0)
	var words: Array = (n["said"] as Array).map(func(x: Array) -> String: return x[1])
	_ok("NEGLECT", "lean, hungry, a word that she will go, then home; never dead, never without the word", (n["faults"] as Array).is_empty() and words.slice(0, 4) == ["lean", "hungry", "will_go", "went_home"] and int((n["said"] as Array)[0][0]) >= 104,
		"%s %s" % [str((n["said"] as Array).slice(0, 4)), str(n["faults"])])
	var back := _live(turn, 5, "stall", false, 0, 0, (n["rec"] as Dictionary).duplicate())
	_ok("NEGLECT", "five days in her stall put her right", ValleyHorseKeep.belly_word(back["rec"]) == "" and float(ValleyHorseKeep.effect(back["rec"])["speed"]) == 1.0)
	var worst := ValleyHorseKeep.effect({"belly": 0, "shoes": 0})
	_ok("NEGLECT", "hungry and unshod she still goes at three quarters or more", float(worst["speed"]) >= 0.75 and float(worst["speed"]) < 0.8, str(worst))

	var rec := ValleyHorseKeep.fresh(1)
	var carry := {}
	var told: Array[String] = []
	for i in 52500:                       # 0.4 m a frame: 21 km
		if ValleyHorseKeep.wear(rec, 0.4, true, carry):
			told.append("%d m: %s" % [int(i * 0.4), ValleyHorseKeep.shoe_word(rec)])
	_ok("SHOES", "twenty kilometres of road wear a set out: loose, then cast, each said once", told.size() == 2 and told[0].ends_with("worn") and told[1].ends_with("gone") and int(rec["shoes"]) == 0, str(told))
	var soft := ValleyHorseKeep.fresh(1)
	ValleyHorseKeep.wear(soft, 1000.0, false, {})
	_ok("SHOES", "soft ground wears half", int(soft["shoes"]) == ValleyHorseKeep.num("shoes_m") - 500)

	var h := ValleyMountSave.make_horse("bramble", "stabled", Vector3.ZERO, 0.0, 90.0)
	var old: Variant = JSON.parse_string(JSON.stringify(ValleyMountSave.make_slot([h])))
	_ok("SAVE", "a save from before her keep opens", ValleyMountSave.validate(old) == "")
	h["keep"] = (n["rec"] as Dictionary).duplicate()
	var js: Variant = JSON.parse_string(JSON.stringify(ValleyMountSave.make_slot([h])))
	_ok("SAVE", "her keep comes back as it was", ValleyMountSave.validate(js) == "" and ValleyHorseKeep.read(js["horses"][0]["keep"]) == n["rec"])
	js["horses"][0]["keep"]["owed"] = 1.5
	_ok("PLANTED", "half a copper on the slate is refused", ValleyMountSave.validate(js) != "")
	js["horses"][0]["keep"]["owed"] = 1
	js["horses"][0]["keep"]["belly"] = 400
	_ok("PLANTED", "a belly out of bounds is refused", ValleyMountSave.validate(js) != "")

	var bp := Callable(ValleyLand, &"season_bp")
	var sums: Array[String] = []
	for k: String in ["fishing", "quarry", "hunt"]:
		var year := 0
		for se: String in FarmingFishingSim.SEASONS:
			year += ValleyLand.season_bp(k, se)
			var got := _regen(k, se, 7300, 90)
			var want := 90.0 * float(ValleyLand.cfg(k)["regen_per_day"]) * float(ValleyLand.season_bp(k, se)) / 10000.0
			if absf(got - want) > 1.0:
				sums.append("%s %s: %d for %.1f" % [k, se, got, want])
			if ValleyLand.season_bp(k, se) < 5000 or ValleyLand.season_bp(k, se) > 15000:
				sums.append("%s %s out of bounds" % [k, se])
		if year != 40000:
			sums.append("%s: the year gives %d" % [k, year])
	_ok("SEASON", "each season gives its share and the year the old measure", sums.is_empty(), str(sums))
	var best := _best(bp)
	_ok("SEASON", "no trade is the best all year", best == ["fishing", "quarry", "hunt", "hunt"], str(best))
	_ok("PLANTED", "seasons that are all the same are caught", _best(func(_k: String, _s: String) -> int: return 10000) != best)

	var glut := func(gd: String) -> int: return 3000 if gd == "meat_fish" else 0
	var price := func(gd: String) -> int: return {"stone": 40, "grain": 12}.get(gd, 5)
	var said := ValleyLand.buyer_says("autumn", glut, price, 12)
	var sw: Dictionary = ValleyLand.cfg("seasons")["words"]
	_ok("SAYS", "too much meat, stone wanted, autumn, winter in twelve days", said.contains("Of Meat & Fish") and said.contains("Bring me Stone") and said.contains("40") and said.contains("deer are fat") and said.contains("Winter is 12 days") and not said.contains("\" \""), said)
	_ok("SAYS", "far from the turn she names no day, and every season has its words", not ValleyLand.buyer_says("spring", glut, price, 60).contains("off.") and (sw["now"] as Dictionary).size() == 4 and (sw["next"] as Dictionary).size() == 4)

	var free := func(_gd: String) -> int: return 0
	var even := func(_gd: String) -> int: return 40
	_ok("SAYS", "at even prices she asks for stone in summer and for game in winter", ValleyLand.buyer_says("summer", free, even, -1).contains("Bring me Stone") and ValleyLand.buyer_says("winter", free, even, -1).contains("Bring me Meat"))
	# PLANTED: the faults the lead named.
	var bolts := func(r: Dictionary, d: int, at: String, wi: bool, gr: int, co: int) -> Dictionary:
		r["told"] = 1
		return ValleyHorseKeep.turn(r, d, at, wi, gr, co)
	_ok("PLANTED", "a horse that goes without a word is caught", not (_live(bolts, 60, "bare", false, 0, 0)["faults"] as Array).is_empty())
	var bills := func(r: Dictionary, d: int, at: String, wi: bool, gr: int, co: int) -> Dictionary:
		var o := ValleyHorseKeep.turn(r, d, at, wi, gr, co)
		r["owed"] = int(r["owed"]) + 1
		return o
	_ok("PLANTED", "a slate without end is caught", not (_live(bills, 60, "stall", false, 0, 0)["faults"] as Array).is_empty())
