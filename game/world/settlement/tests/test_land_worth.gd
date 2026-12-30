extends SceneTree
## Cloud CT: LandWorth, pure. What a country place buys dear and sells cheap comes from its land.
##   LW1  for every biome and good: the more the ground yields, the cheaper; what a place lives by is cheap whatever the stores say,
##        up to twice the usual price in its Chronicle
##   LW2  the history is still felt: dearer in want than in plenty, in every biome; all inside the stalls' bounds
##   LW3  fine things are wanted by the size of the place: a city pays more than a hamlet on the same ground
##   LW4  the stalls (board_ratios) and the word from afar (place_ratio over a bound country) say one number; a place not of the country keeps
##        the Chronicle's own
##   LW5  (cloud W) a place sends for what the others live by, never cheaply, and nothing else for that reason; such goods and its own go by the
##        cartload: sixteen pieces move the price as eight did, and buying and selling them on the spot gains nothing from any glut or dearth
##   LW5p planted: nobody sends for anything: the same place asks less than the usual, and the steps are the common ones
##   LW6  (cloud W) the home is no dearer than the road to its neighbours allows: at the Chronicle's ceiling a good near land gives cheaply
##        stays under twice its worth, still dearer in want than in plenty; cheap goods, bread and stone, a far town and a home without a
##        country stay as the Chronicle has them
##   LW6p planted: the home knows nothing of its neighbours: four times
##   planted: by the history alone a timber town with empty stores asks four times the price for timber
##   godot --headless --path game --script res://world/settlement/tests/test_land_worth.gd

const GOODS := {"grain": "grain", "fish": "meat_fish", "timber": "timber", "stone": "stone", "iron": "iron", "cloth": "cloth", "trade": "luxury"}

var _n := 0
var _fails := 0


class Board extends RefCounted:
	var ratio := 1.0

	func view() -> Object:
		return self

	func prices(_sid: int) -> Dictionary:
		return {"goods": ValleySurfaces.BASE_PRICES.keys().map(func(g: StringName) -> Dictionary: return {"theme_id": String(g), "index_ratio": ratio})}


class Knows extends RefCounted:
	var place_lands: Dictionary = {}


class Hub extends RefCounted:
	var place_lands: Dictionary = {}

	func hub_settlement_id() -> int:
		return 50


class Journey extends RefCounted:
	var place_lands: Dictionary = {}
	var world_seed := 1
	var valley_map := Hub.new()


class Country extends RegionDesign:
	pass


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	var biomes: Array = []
	for f: String in DirAccess.get_files_at(DataRoot.biomes_dir()):
		if f.ends_with(".json") and not f.begins_with("_"):
			biomes.append(f.get_basename())
	var dear_home: Array = []
	var flat: Array = []
	var out_of: Array = []
	for b: String in biomes:
		var rec := {"biome": b, "tier": "village", "goods": [], "settlement_id": 7}
		for g: StringName in ValleySurfaces.BASE_PRICES:
			var want := LandWorth.ratio(rec, String(g), 4.0)
			var fair := LandWorth.ratio(rec, String(g), 1.0)
			var full := LandWorth.ratio(rec, String(g), 0.25)
			if not (want > fair and fair > full):
				flat.append([b, g, want, fair, full])
			if want > 4.0 or full < 0.25:
				out_of.append([b, g])
		for t: String in GOODS:
			var own := rec.duplicate()
			own["goods"] = [GOODS[t]]
			if LandWorth.ratio(own, GOODS[t], 2.0) > 0.85:
				dear_home.append([b, t, LandWorth.ratio(own, GOODS[t], 2.0)])
	var wood := LandWorth.of_land({"biome": "taiga", "goods": []}, "timber")
	var bare := LandWorth.of_land({"biome": "steppe", "goods": []}, "timber")
	_ok("LW1", biomes.size() > 30 and dear_home.is_empty() and wood < 0.7 and bare > 1.4, "the ground makes it cheap or dear, and its own trade cheap, in %d lands" % biomes.size(), "timber in the taiga %.2f, on the steppe %.2f; %s" % [wood, bare, str(dear_home.slice(0, 3))])
	_ok("LW2", flat.is_empty() and out_of.is_empty(), "want is dearer than plenty everywhere, within the stalls' bounds", str(flat.slice(0, 3)))
	var ham := LandWorth.of_land({"biome": "birch_hills", "tier": "hamlet", "goods": []}, "luxury")
	var city := LandWorth.of_land({"biome": "birch_hills", "tier": "city", "goods": []}, "luxury")
	_ok("LW3", city > ham * 1.5, "silk is wanted where people are", "hamlet %.2f, city %.2f" % [ham, city])
	var ch := Board.new()
	var k := Knows.new()
	var place := {"biome": "deepwood", "tier": "village", "goods": ["timber"], "settlement_id": 7}
	k.place_lands = {7: place}
	var differ: Array = []
	for r: float in [0.25, 0.8, 1.0, 2.5, 4.0]:
		ch.ratio = r
		var board := SettlementServices.board_ratios(place, ch)
		for g: StringName in ValleySurfaces.BASE_PRICES:
			if not is_equal_approx(float(board[String(g)]), LandWorth.place_ratio(k, 7, String(g), r)) or not is_equal_approx(LandWorth.place_ratio(k, 8, String(g), r), r):
				differ.append([g, r])
	_ok("LW4", differ.is_empty(), "the stalls and the word from afar say one number, and a far town keeps its own", str(differ))
	var good := LandWorth.ratio(place, "timber", 4.0)
	LandWorth.planted_blind = true
	var blind := LandWorth.ratio(place, "timber", 4.0)
	LandWorth.planted_blind = false
	_ok("LWp", blind == 4.0 and good < 1.0, "planted: by the history alone the timber town asks four times the price for timber", "%.2f, with its land %.2f" % [blind, good])
	_loads()
	_home()
	print("LAND WORTH: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _home() -> void:
	var d := Country.new()
	d.settlement_recs = [{"biome": "mixed_forest", "tier": "village", "goods": ["iron"], "settlement_id": 1}, {"biome": "karst", "tier": "village", "goods": ["meat_fish", "luxury"], "settlement_id": 2}]
	var j := Journey.new()
	LandWorth.bind(j, d)
	var at := func(sid: int, g: String, r: float) -> float: return LandWorth.place_ratio(j, sid, g, r)
	var odd: Array = []
	for g: String in ["iron", "meat_fish", "luxury"]:
		if not (float(at.call(50, g, 4.0)) < 2.0 and float(at.call(50, g, 4.0)) > float(at.call(50, g, 2.0)) and float(at.call(50, g, 2.0)) > 0.8 and float(at.call(50, g, 0.5)) == 0.5):
			odd.append([g, at.call(50, g, 4.0), at.call(50, g, 2.0), at.call(50, g, 0.5)])
	var left := float(at.call(50, "grain", 4.0)) == 4.0 and float(at.call(50, "stone", 4.0)) == 4.0 and float(at.call(99, "iron", 4.0)) == 4.0
	LandWorth.planted_far = true
	var far := float(at.call(50, "iron", 4.0))
	LandWorth.planted_far = false
	var near := float(at.call(50, "iron", 4.0))
	LandWorth.bind(j, null)
	_ok("LW6", odd.is_empty() and left and float(at.call(50, "iron", 4.0)) == 4.0, "the home is as dear as the road allows, and bread as dear as hunger makes it", "iron at the ceiling %.2f; %s" % [near, str(odd)])
	_ok("LW6p", far == 4.0, "planted: the home knows nothing of its neighbours", "%.2f" % far)


func _loads() -> void:
	var s := Knows.new()
	var by := {1: {"biome": "mixed_forest", "tier": "village", "goods": ["grain"], "settlement_id": 1}, 2: {"biome": "karst", "tier": "village", "goods": ["meat_fish", "luxury"], "settlement_id": 2},
		3: {"biome": "mixed_forest", "tier": "village", "goods": ["timber", "ale"], "settlement_id": 3}}
	s.place_lands = by
	LandWorth._bind_wants(by)
	var fish := LandWorth.of_land(by[1], "meat_fish")
	var right := LandWorth.wants(1) == ["meat_fish", "timber"] and LandWorth.wants(3) == ["grain", "meat_fish"] and LandWorth.wants(9).is_empty()
	var steps := LandWorth.load_share(s, 1, "meat_fish") == 0.5 and LandWorth.load_share(s, 1, "grain") == 0.5 and LandWorth.load_share(s, 1, "iron") == 1.0 \
		and LandWorth.load_share(s, 2, "luxury") == 1.0 and LandWorth.load_share(s, 9, "grain") == 1.0
	var m := ValleyLand.cfg("market")
	var gains: Array = []
	for g: String in ["grain", "meat_fish", "timber", "iron", "stone", "cloth"]:
		var lm := ValleyLand.load_steps(m, g, 0.5)
		var full := ValleyLand.path_of(m, g, ValleySurfaces.BP, 0, 8, false, 4.0)
		var load := ValleyLand.path_of(lm, g, ValleySurfaces.BP, 0, 16, false, 4.0)
		if absi(full[8] - load[16]) > 20:
			gains.append([g, "steps", full[8], load[16]])
		for start: int in [-3000, -500, 0, 700, 4000]:
			var up := ValleyLand.path_of(lm, g, ValleySurfaces.BP, start, 12, true, 4.0)      # he buys twelve: each at the price before it is gone
			var at := start
			for _i in 12:
				at = ValleyLand.glut_step(lm, g, at, true)
			var down := ValleyLand.path_of(lm, g, ValleySurfaces.BP, at, 12, false, 4.0)     # and sells them again: each at the price it leaves
			var paid := 0
			var got := 0
			for i in 12:
				paid += up[i]
				got += down[i + 1]
			if got > paid:
				gains.append([g, start, paid, got])
	_ok("LW5", right and steps and fish >= 1.35 and gains.is_empty(), "a place sends for what the others live by, and takes it by the cartload; no gain on the spot", "fish in the grain town %.2f; %s" % [fish, str(gains.slice(0, 3))])
	LandWorth.planted_wantless = true
	_ok("LW5p", LandWorth.of_land(by[1], "meat_fish") < 1.0 and LandWorth.load_share(s, 1, "meat_fish") == 1.0, "planted: where nobody sends for anything, fish is cheap in a grain town", "%.2f" % LandWorth.of_land(by[1], "meat_fish"))
	LandWorth.planted_wantless = false
	LandWorth._bind_wants({})
