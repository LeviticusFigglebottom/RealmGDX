extends SceneTree
## Cloud WE (docs/cloud/we/peoples_seasons.md): the four seasons of all ten peoples are there, are their own, and reach whoever plays.
##   PS1  each people has for each season what it eats, wears, fears and feasts, a dish and a garment, and a word for five skies
##   PS2  no two rows say the same: not another people's with a name changed, not another season's
##   PS3  asked by the game's own reader, on a sky of each season, one of them says that season's lines, each once a day, and no other's
##   PS4  the season's dish and garment are for sale in that people's houses in that season, and not in another, in a famine, or from a
##        trader from away; nothing else on the shelf moves
##   PS5  the feasts they speak of are the ones their calendar has in that season (data/cultures), by name; where it has none to hold a
##        fair on, the fair has a name of their own
##   PS6  nothing they will not eat is in the pot (data/crafting/cuisines.json `taboo`), and no hedge wife says thank you
##   PS7  a real talk in a settlement, of each of the ten: the weather's answer, then one line of theirs; a people without a row adds none
## A planted fault stands beside each. Run: godot --headless --path game --script res://tests/we/test_we_peoples_seasons.gd

const D := preload("res://world/region/region_design.gd")
const PEOPLES: Array[String] = ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "steppe_riders", "wellfolk", "canopy_kin", "hedgefolk", "forgefolk"]
const SKIES := {"rain": "rain", "storm": "storm", "fog": "fog", "blizzard": "snow", "heatwave": "heat"}
const ALIKE := 0.5                 # share of the words two rows have in common from which they are one row
const FLESH := {"fish.*": ["fish", "eel", "cod", "prawn", "shrimp", "stockfish", "herring"], "blood": ["blood"]}

var checks := 0
var fails := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null
	var players: Array = []
	var culture_id := &"hearthfolk"

	func ground_y_at(x: float, z: float) -> float:
		var reg := region as FakeRegion
		return reg.design.sample_height(x, z) if reg != null and reg.design != null else 0.0


class Viewer extends Node3D:
	var crouched := false
	var sprint := false
	var velocity := Vector3.ZERO
	var slot := 0
	var face_yaw := 0.0


class FakeSession extends RefCounted:
	var chronicle: Object = null
	var weather_sim: WeatherClimateSim = null
	var people := ""

	func settlement_culture(_sid := 0) -> String:
		return people


class FakeValley extends Node:
	var session: Object = null
	var ai_director: AiDirector = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if c else 1
	print("%s %s %s  [%s]" % ["PASS" if c else "FAIL", id, what, str(detail).left(700)])


func _sky(season: String, state := "clear") -> WeatherClimateSim:
	var ws := WeatherClimateSim.new(11, "temperate_meadow", 720, true)
	ws.apply_knobs({"time.start_season": season})
	ws.weather_state = state
	return ws


func _run() -> void:
	_whole()
	_own()
	_asked()
	_sold()
	_feasts()
	_pot()
	_talk()
	print("test_we_peoples_seasons: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------------ PS1

## What is not there in the peoples' table `ps`.
func _missing(ps: Dictionary) -> Array:
	var out: Array = []
	for cid: String in PEOPLES:
		var p: Dictionary = ps.get(cid, {})
		for se: String in WePeopleSeasons.SEASONS:
			var r: Dictionary = p.get(se, {})
			for k: String in WePeopleSeasons.SAID:
				if String(r.get(k, "")).length() < 30:
					out.append([cid, se, k])
			for k: String in ["dish", "wear"]:
				if not r.get(k, null) is Dictionary or not TownCatalog._check_stock(k, r[k]).is_empty():
					out.append([cid, se, k])
		for st: String in SKIES:
			if String((p.get("weather", {}) as Dictionary).get(SKIES[st], "")).length() < 30:
				out.append([cid, "weather", st])
	return out


func _whole() -> void:
	var ps: Dictionary = WePeopleSeasons.doc().get("peoples", {})
	var miss := _missing(ps)
	_ok("PS1", ps.size() == 10 and miss.is_empty(), "ten peoples, four seasons, five skies: all written", miss)
	var lame := ps.duplicate(true)
	lame["forgefolk"]["winter"]["fears"] = ""
	(lame["canopy_kin"]["autumn"] as Dictionary).erase("dish")
	lame["wellfolk"]["spring"]["wear"]["price"] = 0
	(lame["steppe_riders"]["weather"] as Dictionary).erase("fog")
	lame.erase("hedgefolk")
	_ok("PLANTED", _missing(lame).size() == 4 + 29, "a line, a dish, a price, a sky and a whole people taken out are all missed", _missing(lame).size())


# ------------------------------------------------------------------ PS2

static func _words(t: String) -> Dictionary:
	var out := {}
	for w: String in t.to_lower().replace(",", " ").replace(".", " ").replace("?", " ").replace(";", " ").replace(":", " ").replace("!", " ").split(" ", false):
		out[w] = true
	return out


static func _alike(a: Dictionary, b: Dictionary) -> float:
	var both := 0
	for w: String in a:
		both += int(b.has(w))
	return float(both) / float(maxi(1, a.size() + b.size() - both))


## Every row of `ps` as [whose, its words], by kind.
func _rows(ps: Dictionary) -> Dictionary:
	var out := {}
	for cid: String in PEOPLES:
		for se: String in ps[cid]:
			for k: String in ps[cid][se]:
				var v: Variant = ps[cid][se][k]
				var kind := se if se == "weather" else k
				(out.get_or_add(kind, []) as Array).append(["%s %s %s" % [cid, se, k], _words(String((v as Dictionary)["words"]) if v is Dictionary else (String(v).trim_prefix("the ").trim_suffix(" Fair") if k == "fair" else String(v)))])
	return out


func _twins(ps: Dictionary) -> Array:
	var out: Array = []
	var by := _rows(ps)
	for kind: String in by:
		var l: Array = by[kind]
		for i in l.size():
			for j in range(i + 1, l.size()):
				var a := _alike(l[i][1], l[j][1])
				if a >= ALIKE:
					out.append([l[i][0], l[j][0], snappedf(a, 0.01)])
	return out


func _own() -> void:
	var ps: Dictionary = WePeopleSeasons.doc()["peoples"]
	var tw := _twins(ps)
	_ok("PS2", tw.is_empty(), "each row is a people's own and a season's own", tw.slice(0, 4))
	var ids := {}
	var twice: Array = []
	for kid: String in TownCatalog.kind_ids():
		var k := TownCatalog.kind(kid)
		var rows: Array = (k.get("stock", []) as Array).duplicate()
		for c: Variant in (k.get("culture", {}) as Dictionary).values() + (k.get("wealth", []) as Array):
			rows.append_array((c as Dictionary).get("add", []) as Array)
		for r: Dictionary in rows:
			ids[String(r["id"])] = true
	for cid: String in PEOPLES:
		for se: String in WePeopleSeasons.SEASONS:
			for what: String in ["dish", "wear"]:
				var id := String(ps[cid][se][what]["id"])
				if ids.has(id):
					twice.append(id)
				ids[id] = true
	_ok("PS2", twice.is_empty(), "no ware bears another's name on the shelf", twice)
	var copied := ps.duplicate(true)
	copied["hedgefolk"]["winter"]["eats"] = String(ps["fjordfolk"]["winter"]["eats"]).replace("Stockfish", "Mushrooms")
	copied["wellfolk"]["spring"]["fears"] = String(ps["wellfolk"]["winter"]["fears"])
	_ok("PLANTED", _twins(copied).size() == 2, "another people's line with a word changed, and a season's said again, are caught", _twins(copied))


# ------------------------------------------------------------------ PS3

## All that one of `cid` says of it in a day on the sky `ws`, asked until nothing is left.
func _hear(cid: String, ws: WeatherClimateSim) -> Array:
	var lm := LineMemory.new()
	var out: Array = []
	for i in 12:
		var t := WePeopleSeasons.line(ws, cid, 40 + i, lm, 0)
		if t == "":
			break
		out.append(t)
	return out


func _asked() -> void:
	var bad: Array = []
	var other := 0
	for cid: String in PEOPLES:
		for i in 4:
			var se := WePeopleSeasons.SEASONS[i]
			var ws := _sky(se)
			var said := _hear(cid, ws)
			var want: Array = WePeopleSeasons.said(cid, se).values()
			var coming := String(WeWeatherLife.coming_said(ws, WePeopleSeasons.AHEAD_H).get("state", ws.weather_state))
			var of_sky := WePeopleSeasons.of_weather(cid, coming)
			if of_sky != "":
				want.append(of_sky)
				if said.is_empty() or said[0] != of_sky:
					bad.append([cid, se, "the sky first", coming])
			var a := said.duplicate()
			a.sort()
			want.sort()
			if ws.season.to_lower() != se or a != want:
				bad.append([cid, se, said.size(), want.size()])
			var b := _hear(cid, _sky(WePeopleSeasons.SEASONS[(i + 1) % 4]))
			b.sort()
			other += int(b != want)
	_ok("PS3", bad.is_empty(), "asked under each season's sky they say that season's lines, each once", bad.slice(0, 4))
	_ok("PLANTED", other == 40, "under the next season's sky none of it fits", other)
	var skies := 0
	for cid: String in PEOPLES:
		for st: String in SKIES:
			skies += int(WePeopleSeasons.of_weather(cid, st) == String(WePeopleSeasons.row(cid, "weather")[SKIES[st]]))
	_ok("PS3", skies == 50 and WePeopleSeasons.of_weather("wellfolk", "sandstorm") != "" and WePeopleSeasons.of_weather("wellfolk", "overcast") == "", "each sky has its row, and a plain one none", skies)
	_ok("PS3", WePeopleSeasons.line(_sky("winter"), "goblin_warren", 1, null, 0) == "", "a people without a row says nothing of it")


# ------------------------------------------------------------------ PS4

func _biz(kid: String, cid: String, season: String) -> Dictionary:
	var b := TownModel._make(11, {"sid": "s7", "entity": 7, "name": "Here", "culture": cid, "family": TownSizes.family_of(cid), "wealth": 1}, kid, 0, "b1", Vector3.ZERO)
	var s := FakeSession.new()
	s.people = cid
	if season != "":
		s.weather_sim = _sky(season)
		WePeopleSeasons.tell(s, b)
	return b


func _ids(b: Dictionary, crises: Array = []) -> Array:
	return TownModel.rows_of(b, crises).map(func(r: Dictionary) -> String: return String(r["id"]))


func _sold() -> void:
	var bad: Array = []
	var untold := 0
	for cid: String in PEOPLES:
		for what: String in ["dish", "wear"]:
			for kid: String in (WePeopleSeasons.doc()[what + "_at"] as Array):
				var bare := _biz(kid, cid, "")
				var mean := TownModel.stock_mean(11, bare)
				for se: String in WePeopleSeasons.SEASONS:
					var b := _biz(kid, cid, se)
					var id := String(WePeopleSeasons.row(cid, se)[what]["id"])
					var more := TownModel.stock_mean(11, b)
					if not more.erase(id) or more != mean:
						bad.append([cid, kid, se, "on the shelf, and nothing else moved"])
					for o: String in WePeopleSeasons.SEASONS:
						if o != se and String(WePeopleSeasons.row(cid, o)[what]["id"]) in _ids(b):
							bad.append([cid, kid, se, o])
					if id in _ids(b, ["siege"]) or (what == "dish" and id in _ids(b, ["famine"])):
						bad.append([cid, kid, se, "in a siege"])
					untold += int(id in _ids(bare))
					var away := b.duplicate()
					away["visiting"] = true
					if id in _ids(away):
						bad.append([cid, kid, se, "from away"])
	_ok("PS4", bad.is_empty(), "the season's dish and garment are sold in their season, and only then", bad.slice(0, 4))
	_ok("PLANTED", untold == 0, "in a house nobody tells the season there is none of it")
	# The shelf through a turn of the season, as TownLife keeps it: summer's goes, autumn's comes.
	var sh := _biz("cookshop", "wellfolk", "summer")
	var st := TownModel.fresh_state(11, sh, 90)
	var was := String(WePeopleSeasons.row("wellfolk", "summer")["dish"]["id"])
	var now := String(WePeopleSeasons.row("wellfolk", "autumn")["dish"]["id"])
	var had := int((st["stock"] as Dictionary).get(was, 0))
	var s := FakeSession.new()
	s.weather_sim = _sky("autumn")
	WePeopleSeasons.tell(s, sh)
	TownModel.restock(11, sh, st, 100)
	_ok("PS4", had > 0 and int(st["stock"][was]) == 0 and int(st["stock"].get(now, 0)) > 0, "the season turns: the old dish is off the shelf and the new one on it", [had, st["stock"]])
	# Belorgard's record names no people: the session's is asked.
	var bel := _biz("tavern", "", "")
	s.people = "fenfolk"
	WePeopleSeasons.tell(s, bel)
	_ok("PS4", String(WePeopleSeasons.row("fenfolk", "autumn")["dish"]["id"]) in _ids(bel) and String(bel["culture"]) == "", "a town whose record names no people has the session's", bel.get("season_of"))


# ------------------------------------------------------------------ PS5

static func _bare(n: String) -> String:
	return n.trim_prefix("the ")


## The holidays of the peoples' own files that `ps` does not name in their season, and those it names in another.
func _unkept(ps: Dictionary) -> Array:
	var out: Array = []
	for cid: String in PEOPLES:
		var names: Dictionary = TownRhythm._culture_words(cid)["holidays"]
		for h: Dictionary in (TownRhythm._culture(cid)["holidays"] as Array):
			var at := String((h["anchor"] as Dictionary).get("season", ""))
			for se: String in WePeopleSeasons.SEASONS:
				var spoken := String(ps[cid][se]["feasts"]).contains(_bare(String(names[String(h["id"])]["name"])))
				if at != "" and spoken != (se == at):
					out.append([cid, String(h["id"]), se, spoken])
	return out


func _feasts() -> void:
	var ps: Dictionary = WePeopleSeasons.doc()["peoples"]
	var bad := _unkept(ps)
	_ok("PS5", bad.is_empty(), "they speak of the holidays their calendar has, in their season and no other", bad.slice(0, 4))
	var turned := ps.duplicate(true)
	turned["forgefolk"]["winter"]["feasts"] = ps["forgefolk"]["summer"]["feasts"]
	_ok("PLANTED", _unkept(turned).size() == 2, "a feast spoken of half a year off is caught", _unkept(turned))
	var shared: Array = TownFair.doc()["seasons"]
	var town := {"sid": "s7", "entity": 7}
	var nameless: Array = []
	var own := 0
	var said_wrong: Array = []
	for cid: String in PEOPLES:
		for f: Dictionary in TownFair.fairs_of_year(11, town, cid, 400):
			var si := int(f["season"])
			if String(f["name"]) in shared and cid != "hearthfolk":
				nameless.append([cid, si])
			if WePeopleSeasons.fair(cid, si) != "":
				own += int(String(f["name"]) == WePeopleSeasons.fair(cid, si))
				if String(f["name"]) != WePeopleSeasons.fair(cid, si):
					said_wrong.append([cid, f["name"]])
	_ok("PS5", nameless.is_empty() and said_wrong.is_empty() and own >= 15, "every fair of theirs has a feast's name or one of their own", [own, nameless, said_wrong])
	_ok("PLANTED", String(shared[3]) == TownFair.season_name("goblin_warren", 3) and TownFair.season_name("canopy_kin", 3) != String(shared[3]), "a people without a word of its own has the one all share")


# ------------------------------------------------------------------ PS6

func _unclean(ps: Dictionary) -> Array:
	var out: Array = []
	var cu: Dictionary = DataRoot.load_json("crafting/cuisines.json")["cultures"]
	for cid: String in PEOPLES:
		for se: String in WePeopleSeasons.SEASONS:
			var pot := _words(String(ps[cid][se]["dish"]["words"]) + " " + String(ps[cid][se]["eats"]))
			for no: Variant in (cu[cid]["taboo"] as Array):
				for w: String in (FLESH.get(String(no), [String(no)]) as Array):
					if pot.has(w):
						out.append([cid, se, w])
	for se: String in ps["hedgefolk"]:
		for k: String in ps["hedgefolk"][se]:
			if str(ps["hedgefolk"][se][k]).to_lower().contains("thank"):
				out.append(["hedgefolk", se, k])
	return out


func _pot() -> void:
	var ps: Dictionary = WePeopleSeasons.doc()["peoples"]
	_ok("PS6", _unclean(ps).is_empty(), "nothing they will not eat is in the pot, and no hedge wife says thank you", _unclean(ps))
	var foul := ps.duplicate(true)
	foul["steppe_riders"]["summer"]["dish"]["words"] = "a smoked eel"
	foul["hedgefolk"]["weather"]["rain"] = "Thank you for the rain."
	_ok("PLANTED", _unclean(foul).size() == 2, "an eel in a rider's bowl and a thank-you in the hedge are caught", _unclean(foul))


# ------------------------------------------------------------------ PS7

func _talk() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var design := RegionDesign.new()
	design.setup(bel, 1, D.make_plan(1, [], 0, {}), true)
	var at: Vector2 = design.settlement_recs[0]["pos"]
	var reg := FakeRegion.new()
	reg.design = design
	var w := FakeWorld.new()
	w.region = reg
	root.add_child(w)
	var eye := Viewer.new()
	w.add_child(eye)
	w.players = [eye]
	eye.position = Vector3(at.x + 3.0, design.sample_height(at.x + 3.0, at.y), at.y + 3.0)
	var vale := FakeValley.new()
	var ses := FakeSession.new()
	vale.session = ses
	ses.weather_sim = _sky("spring")
	root.add_child(vale)
	var d := AiDirector.new()
	root.add_child(d)
	d.setup(vale, w, {"world_seed": 1, "visuals": true, "threaded_rigs": false, "fixed_minute": 660.0,
		"ai_residents": false, "ai_traffic": false, "ai_wildlife": false, "ai_yard": false, "ai_settlement_animals": false})
	for _i in 40:
		d.tick(0.05)
	vale.ai_director = d
	var sc := d.settlements
	var rec: Dictionary = (sc.live_towns()[0] as SettlementCrowd.Town).rec
	var real := String(rec["culture"])
	var talk := SettlementTalk.new()
	talk.crowd_override = sc
	talk.host = vale
	root.add_child(talk)
	talk.mount(0, null, null, real)
	var grown: Array = sc.drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool: return a.age != WeWeatherLife.CHILD)
	talk.talk_to_key((grown[0] as SettlementCrowd.Agent).key)
	var bad: Array = []
	var of_others := 0
	var heard: Array = []
	for i in PEOPLES.size():
		var cid := PEOPLES[i]
		rec["culture"] = cid
		for se: String in WePeopleSeasons.SEASONS:
			ses.weather_sim = _sky(se)
			var lines: Array = talk.choose(WeWeatherLife.ASK_ID).get("lines", [])
			var t := String((lines[1] as Dictionary)["text"]) if lines.size() == 2 else ""
			if not t in WePeopleSeasons.said(cid, se).values() + WePeopleSeasons.row(cid, "weather").values():
				bad.append([cid, se, lines])
			of_others += int(t in WePeopleSeasons.said(PEOPLES[(i + 1) % 10], se).values())
			if se == "winter":
				heard.append(t)
	_ok("PS7", bad.is_empty() and grown.size() > 0, "asked in a settlement, each of the ten adds a line of their own to the weather's", bad.slice(0, 2) if not bad.is_empty() else heard.slice(5))
	_ok("PLANTED", of_others == 0, "none of them has the next people's", of_others)
	rec["culture"] = "goblin_warren"
	_ok("PS7", (talk.choose(WeWeatherLife.ASK_ID).get("lines", []) as Array).size() == 1, "a people without a row gives the weather's answer alone")
	rec["culture"] = real
	talk.close()
