extends SceneTree
## Cloud WE, the rules of the roads, the seasons and the ice without a world (docs/cloud/we/roads.md).
##   W  the way over a mountain: open, hard, round by a low town, shut; the knob at 0 opens it
##   C  what the Chronicle is told of each weather
##   S  the seasons move what goods are worth for buyer and seller alike, and the knob takes it away
##   I  the ice: none, thin, sound; it never bears a horse when it only bears a man
##   G  the guide's price and his luck are the same for the same day
##   N  the news calls each weather by its name
## Checks marked (fault) plant one. godot --headless --path game --script res://tests/we/test_we_roads_unit.gd

var checks := 0
var fails := 0


class FakeChronicle extends RefCounted:
	## Towns 1 and 2 have the mountain between them; 3 lies on low ground beside both.
	var high := {"1:2": true, "2:1": true}
	func road_over_mountain(a: int, b: int) -> bool:
		return high.has("%d:%d" % [a, b])


func _init() -> void:
	_run()
	print("test_we_roads_unit: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _ok(id: String, cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


func _run() -> void:
	var s := ValleySession.new()
	var ws := WeatherClimateSim.new(11, "temperate_meadow", 720, true)
	s.weather_sim = ws
	var ch := FakeChronicle.new()
	s.chronicle = ch
	s.valley_map = ValleyMap.new()
	var km := func(a: int, b: int) -> float: return 10.0 if a + b != 3 else 12.0
	_ok("W", ValleyWeRoads.way(s, 1, 2, km)["state"] == &"open", "no snow: the pass is open")
	ws.ground_pass_bps = 5000
	_ok("W", ValleyWeRoads.way(s, 1, 2, km)["state"] == &"hard" and ValleyWeRoads.way(s, 1, 3, km)["state"] == &"open", "some snow: hard over the mountain, open on low ground")
	ws.ground_pass_bps = 9000
	_ok("W", ValleyWeRoads.way(s, 1, 2, km)["state"] == &"shut", "deep snow and no way round: shut")
	s.valley_map.hamlets.append({"settlement_id": 3})
	var r := ValleyWeRoads.way(s, 1, 2, km)
	_ok("W", r["state"] == &"open" and int(r["round"]) == 3 and is_equal_approx(float(r["km"]), 20.0), "a low town beside both: round by it, 20 km for 12 (%s)" % str(r))
	ch.high["1:3"] = true
	_ok("W", ValleyWeRoads.way(s, 1, 2, km)["state"] == &"shut", "(fault) that town behind a mountain too: the way round is no longer found")
	ws.knob_consequences = 0.0
	_ok("W", ValleyWeRoads.way(s, 1, 2, km)["state"] == &"open", "the knob at 0: open")
	ws.knob_consequences = 1.0

	ws.set_weather_override("clear")
	ws.ground_pass_bps = 0
	ws.ground_soak_bps = 0
	ws.ground_snow_bps = 0
	ws.ground_ice_bps = 0
	var dry := ValleyWeRoads.road_weather(ws)
	_ok("C", bool(dry["known"]) and dry["why"] == "weather" and dry["cart_loss"] == 0.0 and dry["pass"] == 0, "a dry road holds nobody (%s)" % str(dry))
	ws.ground_soak_bps = 10000
	var mud := ValleyWeRoads.road_weather(ws)
	ws.ground_soak_bps = 0
	ws.ground_snow_bps = 10000
	ws.ground_pass_bps = 9000
	var snow := ValleyWeRoads.road_weather(ws)
	_ok("C", mud["why"] == "mud" and float(mud["cart_loss"]) > 0.15 and snow["why"] == "snow" and snow["pass"] == 2 and float(snow["host_loss"]) > 0.3, "mud and snow by name (%s, %s)" % [mud, snow])
	ws.set_weather_override("blizzard")
	_ok("C", ValleyWeRoads.road_weather(ws)["why"] == "storm" and float(ValleyWeRoads.road_weather(ws)["cart_loss"]) > float(snow["cart_loss"]), "a storm on top of it")
	ws.knob_consequences = 0.0
	_ok("C", not bool(ValleyWeRoads.road_weather(ws)["known"]), "the knob at 0: nothing is told, the season's own dice again")
	ws.knob_consequences = 1.0

	var moved := 0
	for se: String in ["spring", "summer", "autumn", "winter"]:
		ws.apply_knobs({"time.start_season": se})
		for g: StringName in ValleySurfaces.BASE_PRICES:
			var w := ValleyWeSeasons.worth(ws, String(g))
			if w != 1.0:
				moved += 1
			var base := int(ValleySurfaces.BASE_PRICES[g])
			var bp := roundi(10000.0 * w)
			var ask := maxi(1, base * bp / 10000)
			var pays := maxi(1, base * bp * ValleySurfaces.SELL_RATIO_BP / 100000000)
			if pays >= ask or w < 0.5 or w > 1.5:
				_ok("S", false, "%s in %s: asks %d, pays %d" % [g, se, ask, pays])
	_ok("S", moved >= 8, "the seasons move %d prices, and no stall pays what it asks" % moved)
	ws.apply_knobs({"time.start_season": "winter"})
	var winter := ValleyWeSeasons.worth(ws, "timber")
	var apple := ValleyWeSeasons.worth(ws, "apple")
	ws.apply_knobs({"time.start_season": "autumn"})
	_ok("S", winter > 1.15 and apple > 2.0 and ValleyWeSeasons.worth(ws, "apple") < 1.0, "firewood and fruit are dear in winter, apples cheap in autumn")
	ws.knob_consequences = 0.0
	_ok("S", ValleyWeSeasons.worth(ws, "apple") == 1.0, "(fault) with the knob at 0 the check above fails: %.2f" % ValleyWeSeasons.worth(ws, "apple"))
	ws.knob_consequences = 1.0
	for se2: String in ["spring", "summer", "autumn", "winter"]:
		var line := ValleyRoadTravel.word("season_" + se2)
		if line.begins_with("season_") or line.length() < 30:
			_ok("S", false, "no word for " + se2)

	var seen: Array[String] = []
	for v: int in [0, 1500, 3200, 7000]:
		ws.ground_ice_bps = v
		seen.append(ValleyWeIce.state(ws))
	_ok("I", seen == (["", "thin", "sound", "sound"] as Array[String]), "none, thin, sound (%s)" % str(seen))
	ws.ground_ice_bps = 3200
	_ok("I", WeatherActs.ice_bears(ws, &"man") and not WeatherActs.ice_bears(ws, &"horse") and not WeatherActs.ice_bears(ws, &"cart"), "it bears a man, not a horse, not a cart")

	var lost := 0
	for t in 1000:
		if ValleyRoadTravel.guide_loses(11, 0, t * 60):
			lost += 1
	_ok("G", lost > 90 and lost < 210 and ValleyRoadTravel.guide_loses(11, 0, 600) == ValleyRoadTravel.guide_loses(11, 0, 600), "the guide loses the way %d times in 1000" % lost)
	_ok("G", ValleyRoadTravel.guide_price({"distance_km": 10.0}) == 60, "his price: 60 for ten kilometres")

	var news := ValleyEconomyNews.new(null)
	var words: Array[String] = []
	for h: int in [ValleyEconomyNews.HAZARD_MUD, ValleyEconomyNews.HAZARD_SNOW, ValleyEconomyNews.HAZARD_STORM, ValleyEconomyNews.HAZARD_PASS_SHUT]:
		words.append(news.hazard_words(h, 0))
	_ok("N", words == (["mud on the road", "snow on the road", "a storm", "snow on the pass"] as Array[String]), str(words))
	s.valley_map = null
	s.chronicle = null
