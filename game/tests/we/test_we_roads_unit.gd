extends SceneTree
## Cloud WE, the rules of the roads, the seasons and the ice without a world (docs/cloud/we/roads.md).
##   W  the way over a mountain: open, hard, round by a low town, shut; the knob at 0 opens it
##   C  what the Chronicle is told of each weather
##   S  the seasons move what goods are worth for buyer and seller alike, and the knob takes it away
##   H  no hoard: over every good, every pair of seasons and every measure a day (stores without end, nothing spoils), laying
##      in at the cheapest and selling at the dearest stays under honest work (166 a day, twice is the bound); laid by for
##      a season a thing never sells for more than it cost
##   I  the ice: none, thin, sound; it never bears a horse when it only bears a man
##   G  the guide's price and his luck are the same for the same day
##   M  whose feet the word of mud and snow is for: his, the horse's, nobody's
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
	_ok("C", bool(dry["known"]) and dry["why"] == "weather" and dry["haul_loss"] == 0.0 and dry["pass"] == 0, "a dry road holds nobody (%s)" % str(dry))
	ws.ground_soak_bps = 10000
	var mud := ValleyWeRoads.road_weather(ws)
	ws.ground_soak_bps = 0
	ws.ground_snow_bps = 10000
	ws.ground_pass_bps = 9000
	var snow := ValleyWeRoads.road_weather(ws)
	_ok("C", mud["why"] == "mud" and float(mud["haul_loss"]) > 0.15 and snow["why"] == "snow" and snow["pass"] == 2 and float(snow["host_loss"]) > 0.3, "mud and snow by name (%s, %s)" % [mud, snow])
	ws.set_weather_override("blizzard")
	_ok("C", ValleyWeRoads.road_weather(ws)["why"] == "storm" and float(ValleyWeRoads.road_weather(ws)["haul_loss"]) > float(snow["haul_loss"]), "a storm on top of it")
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
	_hoards(ws)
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
	_ok("I", WeatherActs.ice_bears(ws, &"man") and not WeatherActs.ice_bears(ws, &"mount") and not WeatherActs.ice_bears(ws, &"haul"), "it bears a man, not a horse, not a cart")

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
	_ok("D", ValleyWeRoads.drought_word(true, false, false) == "drought_here" and ValleyWeRoads.drought_word(false, false, false) == "drought_over"
		and ValleyWeRoads.drought_word(true, true, false) == "drought_here" and ValleyWeRoads.drought_word(false, true, false) == "", "a drought that comes or breaks where he is, is told")
	_ok("D", ValleyWeRoads.drought_word(false, false, true) == "" and ValleyWeRoads.drought_word(true, false, true) == "", "he who walks into another town's country breaks none and begins none")
	var horse := HorseBody.new()
	var pin := Node.new()
	_ok("M", ValleyWeRoads.goes_by(horse, 0.0, false) == WeatherActs.MOUNT and ValleyWeRoads.goes_by(null, 2.0, false) == WeatherActs.FOOT, "in the saddle the mud is hers, on foot his own")
	_ok("M", ValleyWeRoads.goes_by(pin, 0.0, false) == &"" and ValleyWeRoads.goes_by(null, 2.0, true) == &"" and ValleyWeRoads.goes_by(null, 0.0, false) == &"", "held after a load, swimming or standing he hears no word of the ground")
	_ok("M", (WeatherActs.MOUNT if pin != null else WeatherActs.FOOT) == WeatherActs.MOUNT, "(fault) whatever carries him taken for a horse, as it was: the row above fails")
	horse.free()
	pin.free()
	_ok("N", words == (["mud on the road", "snow on the road", "a storm", "snow on the pass"] as Array[String]), str(words))
	s.valley_map = null
	s.chronicle = null


const HONEST_DAY := 166.0
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]


## The best a hoard of `good` brings a day over the half year it takes: ninety days of buying `n` in the season worth `lo`,
## ninety of selling in the one worth `hi`, by the market's own rules: a unit bought or sold moves its price, half of that
## is gone by morning, and the market's purse holds 2000 and gets 160 a day (`purse` false: it never runs dry, and no sale presses the price).
## `sell_bp` is what the stall pays of its price. {day, n}
static func hoard(good: StringName, lo: float, hi: float, sell_bp: int, purse := true) -> Dictionary:
	var m := ValleyLand.cfg("market")
	var g := String(good)
	var base := int(ValleySurfaces.BASE_PRICES[good])
	var best := {"day": 0.0, "n": 0}
	var down := ValleyLand.step_of(m, "glut_step_bp", g, 300)
	if not purse:      # the planted fault: stalls that never tire of one good, either (cloud W's steeper timber caught it alone)
		down = 0
	for n: int in [1, 2, 3, 4, 6, 8, 12, 16, 24, 40]:
		var coin := 0
		var glut := 0
		for _d in 90:
			for _i in n:
				coin -= maxi(1, base * ValleyLand.glutted_bp(roundi(10000.0 * lo), glut, 4.0) / 10000)
				glut = ValleyLand.glut_step(m, g, glut, true)
			glut = ValleyLand.glut_after_day(glut, float(m.get("decay_per_day", 0.5)))
		glut = 0
		var till := int(m.get("purse_mean_cp", 2000))
		for _d in 90:
			for _i in n:
				var got := maxi(1, base * ValleyLand.glutted_bp(roundi(10000.0 * hi), glut, 4.0) * sell_bp / 100000000)
				if purse and got > till:
					break
				till -= got
				coin += got
				if down > 0:
					glut = ValleyLand.glut_step(m, g, glut, false)
			glut = ValleyLand.glut_after_day(glut, float(m.get("decay_per_day", 0.5)))
			till = ValleyLand.purse_after_day(till, int(m.get("purse_mean_cp", 2000)), int(m.get("purse_step_cp", 160)))
		if float(coin) / 180.0 > float(best["day"]):
			best = {"day": float(coin) / 180.0, "n": n}
	return best


func _hoards(ws: WeatherClimateSim) -> void:
	# 9000: the best trade perk there is (sell_price_for never pays more than nine tenths of the asking price).
	for sell_bp: int in [ValleySurfaces.SELL_RATIO_BP, 9000]:
		var top := 0.0
		var what := "nothing"
		for g: StringName in ValleySurfaces.BASE_PRICES:
			var lo := INF
			var hi := 0.0
			for se: String in SEASONS:
				ws.apply_knobs({"time.start_season": se})
				lo = minf(lo, ValleyWeSeasons.worth(ws, String(g)))
				hi = maxf(hi, ValleyWeSeasons.worth(ws, String(g)))
			var h := hoard(g, lo, hi, sell_bp)
			if float(h["day"]) > top:
				top = float(h["day"])
				what = "%s, %d a day" % [g, int(h["n"])]
		_ok("H", top < HONEST_DAY * 0.5, "the best hoard at %d%%: %.1f coppers a day (%s)" % [sell_bp / 100, top, what])
	var bad := hoard(&"timber", 0.8, 3.0, 9000, false)
	_ok("H", float(bad["day"]) > HONEST_DAY * 0.5, "(fault) firewood at three times its price a purse without a bottom and stalls that never tire are caught: %.0f a day" % float(bad["day"]))
	# Things (ItemTrade): the keeper's own rates; no glut and no purse there, so laying by must not pay at all.
	var worst := 0.0
	var raw := 0.0
	for id: String in ["apple", "salted_provisions", "smoked_venison", "warm_clothes"]:
		var low := ValleyWeSeasons.lowest(ws, id) * ItemTrade.SHOP_ASKS
		for se: String in SEASONS:
			ws.apply_knobs({"time.start_season": se})
			worst = maxf(worst, ValleyWeSeasons.worth_paid(ws, id, ItemTrade.SHOP_ASKS, ItemTrade.SHOP_PAYS) * ItemTrade.SHOP_PAYS / low)
			raw = maxf(raw, ValleyWeSeasons.worth(ws, id) * ItemTrade.SHOP_PAYS / low)
	_ok("H", worst <= 0.901, "a thing laid by sells for %.2f of what it cost at best" % worst)
	_ok("H", raw > 1.5, "(fault) paid by the asking price's season it was %.2f times: caught" % raw)
	ws.apply_knobs({"time.start_season": "autumn"})
