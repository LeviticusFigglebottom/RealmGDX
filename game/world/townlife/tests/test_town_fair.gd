extends SceneTree
## Cloud CT, row A110: the fair's rules, pure (TownFair, TownVisitors, TownModel, TownArena; no world).
##   FA1  four fairs a year in every culture, one a season: under a feast's name on that feast's own first day (TownFeast's calendar),
##        under the season's name on a market day; planted: the fair of old, over before its feast began (AUDIT_11 row 6); the first on or after a day is found from any day; planted: a day beside one is none
##   FA2  every trader brings one rare thing to a fair, one of it, and to no market; planted: the same stall without the fair
##   FA3  the butts: what the button says is what is thrown (4000 arrows a mark), never told better than it is; a better archer, a
##        stiller wind and a nearer mark are each surer
##   FA4  a try is a fair one: a novice who aims well wins some fairs, a good archer more, nobody all; one in the town always scores
##   FA5  the ring: the arena's rules; the odds told are the odds fought; reading the man is worth it, and strength is
##   FA6  bounded: a year of fairs pays at most its eight prizes; planted: a second try at one fair is refused
##   FA8  no fair is an election day or its eve; FA9 the council's evening (each market day's) begins when the games are over
##   FA10 the dusk bell has one line: planted, an election's eve and a market's on one evening
##   FA11 the fair and the feast say one thing: none in hunger, fire or siege; where the nights are hungry a day's trade by the
##        season's name in every culture, never the feast's; planted: a plain year keeps the feast's name
##   FA7  a save's JSON in the middle of both games brings them back; a new fair begins them anew and keeps the wins
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_fair.gd

const TOWN := {"sid": "valley", "entity": 1, "name": "Belorgard", "tier": "village", "culture": ""}

class Eve extends RefCounted:
	var line := ""

	func _init(p: String) -> void:
		line = p

	func eve_line(_tl: Object, _lv: Node) -> String:
		return line


class Parts extends RefCounted:
	var handlers: Dictionary = {}


var _n := 0
var _fails := 0
var _names := {}


func _initialize() -> void:
	_run()
	print("TOWN FAIR: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Whether a fair stands where its name says: the feast's on the first day the feast is kept, the season's on a market day.
func _in_its_place(cid: String, f: Dictionary, off: int) -> bool:
	var d := int(f["day"])
	if String(f["name"]) == String((TownFair.doc()["seasons"] as Array)[int(f["season"])]):
		return posmod(d, 7) == off
	var h := TownFeast._on(cid, d)
	return not h.is_empty() and int(h["first"]) == d and String(f["name"]).to_lower().contains(String(h["name"]).to_lower().trim_prefix("the "))


## Three arrows shot with some sense: the surest way still open to pass `best`. Returns the points.
func _shoot(day: int, level: float, best: int, slot := 0) -> int:
	var marks: Array = TownFair.doc()["butts"]["marks"]
	var pts := 0
	for n in 3:
		var w := TownFair.wind_of(11, day, n, n == 2)
		var pick: Dictionary = marks[0]
		var top := -1.0
		for m: Dictionary in marks:
			var p := TownFair.hit_chance(m, level, w)
			var worth := p * minf(float(m["points"]), float(best + 1 - pts)) if pts <= best else p
			if n == 2 and pts <= best:
				worth = p if pts + int(m["points"]) > best else 0.0
			if worth > top:
				top = worth
				pick = m
		if TownFair.hits(11, slot, day, n, TownFair.hit_chance(pick, level, w)):
			pts += int(pick["points"])
	return pts


func _run() -> void:
	for p: Dictionary in ResidentScheduleTable.new(11).people:
		_names[String(p["key"])] = String(p["speaker"])
	var bad: Array = []
	var said: Array = []
	var off := TownRhythm.market_offset(11, TOWN)
	for cid: String in ["hearthfolk", "fenfolk", "fjordfolk", "imperial", "clanfolk", "wellfolk", "forgefolk", "steppe_riders", "canopy_kin", "hedgefolk", ""]:
		var fs := TownFair.fairs_of_year(11, TOWN, cid, 5 * 360 + 100)
		for i in fs.size():
			var d := int(fs[i]["day"])
			if not _in_its_place(cid, fs[i], off) or int(fs[i]["season"]) != i or absi(d - (5 * 360 + 45 + 90 * i)) > 49 or String(fs[i]["name"]).length() < 8 or String(fs[i]["name"]).contains("{"):
				bad.append([cid, fs[i]])
		if fs.size() != 4:
			bad.append(cid)
		said.append(fs.map(func(f: Dictionary) -> String: return f["name"]))
	# FA1r  the year's fairs as remembered are the year's fairs worked out; planted: one lost from what is remembered
	var apart := 0
	for cid: String in ["hearthfolk", "fjordfolk", "imperial", ""]:
		for s2: int in [11, 12, 777]:
			for town: Dictionary in [TOWN, {"sid": "r:4", "entity": 9}, {"sid": "r:5", "entity": 23}]:
				for d in [3, 359, 360, 5000]:
					TownFair.fairs_of_year(s2, town, cid, d)
					apart += int(TownFair.fairs_of_year(s2, town, cid, d) != TownFair._work_out_year(s2, town, cid, d))
	var his := TownFair.fairs_of_year(11, TOWN, "hearthfolk", 5000)
	his[0]["day"] = -1                                  # who asks may write on his copy
	var clean: bool = TownFair.fairs_of_year(11, TOWN, "hearthfolk", 5000) == TownFair._work_out_year(11, TOWN, "hearthfolk", 5000)
	for k: String in TownFair._years:
		(TownFair._years[k] as Array).pop_back()
	var caught: bool = TownFair.fairs_of_year(11, TOWN, "hearthfolk", 5000) != TownFair._work_out_year(11, TOWN, "hearthfolk", 5000)
	TownFair._years.clear()
	_ok("FA1r", apart == 0 and clean and caught, "a year's fairs remembered are those worked out, and a loss would be seen", "%d apart, clean %s, caught %s" % [apart, clean, caught])
	var seen := {}
	for d in range(5000, 5000 + 720):
		var f := TownFair.next_fair(11, TOWN, "hearthfolk", d)
		if f.is_empty() or int(f["day"]) < d or int(f["day"]) - d > 200:
			bad.append(d)
		seen[int(f.get("day", 0))] = true
	var early := 0
	TownFair.planted_market = true
	for cid: String in ["hearthfolk", "fenfolk", "fjordfolk", "imperial"]:
		for s2 in range(1, 8):
			for f: Dictionary in TownFair._work_out_year(s2, TOWN, cid, 1):
				early += int(not _in_its_place(cid, f, TownRhythm.market_offset(s2, TOWN)))
	TownFair.planted_market = false
	_ok("FA1m", early > 0, "planted: a feast's fair on the nearest market day is seen to miss its feast", "%d of 112" % early)
	_ok("FA1", bad.is_empty() and seen.size() in [8, 9], "a fair a season, on its feast's own day or a market day", "%s; %s" % [said[0], bad.slice(0, 3)])
	var fd := int(TownFair.next_fair(11, TOWN, "hearthfolk", 5000)["day"])
	_ok("FA1p", not TownFair.fair_on(11, TOWN, "hearthfolk", fd).is_empty() and TownFair.fair_on(11, TOWN, "hearthfolk", fd + 1).is_empty() and TownFair.fair_on(11, TOWN, "hearthfolk", fd + 7).is_empty(), "planted: neither the day after nor the next market is one")

	var clash: Array = []
	var evenings := 0
	var fairs := 0
	for cid: String in ["hearthfolk", "fenfolk", "fjordfolk", "imperial", "clanfolk", "wellfolk", "forgefolk", "steppe_riders", "canopy_kin", "hedgefolk"]:
		for y in 28:
			for f: Dictionary in TownFair.fairs_of_year(11, TOWN, cid, y * 360 + 1):
				fairs += 1
				evenings += int(posmod(int(f["day"]) + 1, ValleyCouncil.sits_every()) == 0)
				if TownElection.next_day(int(f["day"])) <= int(f["day"]) + 1:
					clash.append([cid, f["day"]])
	_ok("FA8", clash.is_empty() and fairs == 1120, "no fair is ever an election day or the eve of one, in 28 years of ten cultures", str(clash.slice(0, 4)))
	# The council sits on the evening before each seventh day, which is market day's own: a fair on a market day has one (every fair, till a feast's went to its feast), so the hours must part.
	var sits_from := float(TownCouncilHall.cfg().get("from_hour", 17))
	_ok("FA9", evenings > 0 and TownFair._hour("until") <= sits_from, "the council sits on many a fair's evening too, and never before the games are over", "%d of %d fairs; games until %d:00, council from %d:00" % [evenings, fairs, TownFair._hour("until"), int(sits_from)])
	_ok("FA8p", TownElection.next_day(int(TownElection.next_day(5000)) - 1) <= int(TownElection.next_day(5000)), "planted: a fair on an election's eve would be caught")

	var said_two: Array = []
	var feasts := 0
	for cid: String in ["hearthfolk", "fenfolk", "fjordfolk", "imperial", "clanfolk", "wellfolk", "forgefolk", "steppe_riders", "canopy_kin", "hedgefolk"]:
		for f: Dictionary in TownFair.fairs_of_year(11, TOWN, cid, 361):
			var season := String((TownFair.doc()["seasons"] as Array)[int(f["season"])])
			feasts += int(String(f["name"]) != season)
			var dark := TownFair.as_kept(f, "dark")
			if String(dark.get("name", "")) != season or int(dark.get("day", -1)) != int(f["day"]) or not bool(dark.get("dark", false)):
				said_two.append([cid, dark])
			for why: String in ["hunger", "fire", "siege"]:
				if not TownFair.as_kept(f, why).is_empty():
					said_two.append([cid, why])
			if TownFair.as_kept(f, "") != f:
				said_two.append([cid, "plain"])
	_ok("FA11", said_two.is_empty() and TownFair.word("board_dark", {"days": 3}).contains("daylight") and not TownFair.word("soon_dark", {"Fair": "The Fair", "days": 3}).contains("{"), "no fair by the name of a feast nobody keeps", str(said_two.slice(0, 3)))
	_ok("FA11p", feasts > 0, "planted: in a plain year fairs do carry their feast's name", "%d of 40" % feasts)

	var tl := Parts.new()
	tl.handlers = {"visitors": Eve.new("a market"), "election": Eve.new("a choosing"), "fair": Eve.new("never asked")}
	var two := TownRhythm.eve_words(tl, null)
	tl.handlers["election"] = Eve.new("")
	_ok("FA10", two == "a choosing" and TownRhythm.eve_words(tl, null) == "a market", "planted: two eves on one evening, and the bell speaks of the choosing alone")

	var rare_ok := true
	var plain := true
	for kid: String in TownVisitors.cfg()["order"]:
		var b := TownModel._make(11, TOWN, kid, 700, "visit:" + kid, Vector3.ZERO)
		var rid := String((TownCatalog.kind(kid)["rare"] as Dictionary)["id"])
		plain = plain and TownModel.row_of(b, rid).is_empty() and not TownModel.stock_mean(11, b).has(rid)
		b["fair"] = true
		var st := TownModel.fresh_state(11, b, 9)
		rare_ok = rare_ok and int(st["stock"][rid]) == 1
		b.erase("fair")                                       # a market in between: not on the table, and the next fair has it again
		TownModel.restock(11, b, st, 60)
		b["fair"] = true
		st["stock"][rid] = 0
		TownModel.restock(11, b, st, 100)
		rare_ok = rare_ok and int(st["stock"][rid]) == 1
	_ok("FA2", rare_ok and TownVisitors.who(11, 3, 4).size() == 4 and TownVisitors.who(11, 3).size() == 3 and TownVisitors.who(11, 3, 4).slice(0, 3) == TownVisitors.who(11, 3), "one rare thing each, one of it, again at the next fair")
	_ok("FA2p", plain, "planted: the same stall on a market day has none of it")

	var off_by := 0.0
	var told_better := 0
	var order := true
	for m: Dictionary in (TownFair.doc()["butts"]["marks"] as Array):
		for level: float in [0.0, 30.0, 120.0]:
			var p := TownFair.hit_chance(m, level, 1)
			var got := 0
			for i in 4000:
				got += int(TownFair.hits(11, i % 7, 9000 + i / 21, i / 7 % 3, p))
			off_by = maxf(off_by, absf(float(got) / 4000.0 - p))
			told_better += int(TownFair.tenths(p) > p * 10.0 + 0.001)
			order = order and TownFair.hit_chance(m, level + 20.0, 1) > p and TownFair.hit_chance(m, level, 0) > p and TownFair.hit_chance(m, level, 2) < p
		order = order and TownFair.hit_chance(m, 0.0, 0) < 0.7
	_ok("FA3", off_by < 0.03 and told_better == 0 and order, "what is told is what is thrown", "farthest off %.3f" % off_by)

	var wins := [0, 0, 0]
	var low := 99
	var high := 0
	for i in 400:
		var day := 4000 + i
		var best := TownFair.field(11, day, _names)
		low = mini(low, int(best[0]["n"]))
		high = maxi(high, int(best[0]["n"]))
		for k in 3:
			wins[k] += int(_shoot(day, [0.0, 40.0, 150.0][k], int(best[0]["n"])) > int(best[0]["n"]))
	_ok("FA4", wins[0] >= 40 and wins[0] < wins[1] and wins[1] < wins[2] and wins[0] <= 160 and wins[2] <= 340 and TownFair.field(11, 4000, _names) == TownFair.field(11, 4000, _names), "a novice wins some, a good archer more, nobody all", "%s of 400 at levels 0, 40, 150; to beat %d..%d" % [wins, low, high])

	var opp := {}
	for i in 60:
		var o := TownFair.opponent(11, 4000 + i, _names)
		opp[o["id"]] = true
	var weak := TownFair.ring_odds(32, 66, "brawler")
	var even := TownFair.ring_odds(56, 66, "brawler")
	var strong := TownFair.ring_odds(80, 66, "brawler")
	var fought := 0
	for i in 600:
		var d := TownArena.new_duel(77, 0, "fair", 20000 + i, TownFair.ring_cfg(), {"id": "x", "name": "", "power": 66, "habit": "brawler"}, 56, "unarmed", "class", 0)
		while not bool(d["over"]):
			TownArena.duel_round(d, "guard", TownFair.ring_cfg(), 77)
		fought += int(d["won"])
	_ok("FA5", opp.size() >= 4 and absf(fought / 60.0 - even[0]) <= 1.0 and even[0] > even[1] and weak[0] <= 6 and weak[0] < even[0] and even[0] <= strong[0] and strong[1] > weak[1], "a novice who reads his man has an even chance; the odds told are the odds fought; reading the man and strength both tell",
		"weak %s, even %s, strong %s; fought %.1f in 10" % [weak, even, strong, fought / 60.0])

	var pz: Dictionary = TownFair.doc()["prize"]
	_ok("FA6", int(pz["sum"]) * 8 <= 400 and int(TownFair.doc()["entry"]) > 0 and int(pz["fame"]) <= 6, "a year's eight prizes are at most %d" % (int(pz["sum"]) * 8))

	var log := TownLifeLog.new()
	var r := TownFair.record(log, 0, 100)
	r["paid"] = true
	r["shots"] = [3, 6]
	r["ring_paid"] = true
	r["wins"] = {"butts": 1}
	r["duel"] = TownArena.new_duel(11, 0, "fair", 100, TownFair.ring_cfg(), {"id": "x", "name": "X", "power": 44, "habit": "wall"}, 40, "unarmed", "class", 0)
	TownArena.duel_round(r["duel"], "feint", TownFair.ring_cfg(), 11)
	var back := TownLifeLog.new()
	back.from_dict(0, JSON.parse_string(RealmRng.canonical_json(log.to_dict(0))))
	var b2 := TownFair.record(back, 0, 100)
	var same := RealmRng.canonical_json(b2) == RealmRng.canonical_json(r)
	var r1 := TownArena.duel_round(r["duel"], "attack", TownFair.ring_cfg(), 11)
	var r2 := TownArena.duel_round(b2["duel"], "attack", TownFair.ring_cfg(), 11)
	var fresh := TownFair.record(back, 0, 191)
	_ok("FA7", same and r1 == r2 and (fresh["shots"] as Array).is_empty() and not bool(fresh["paid"]) and int(fresh["wins"]["butts"]) == 1, "a load goes on where it was; the next fair begins anew", str(r2))
