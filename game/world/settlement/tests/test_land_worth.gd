extends SceneTree
## Cloud CT: LandWorth, pure. What a country place buys dear and sells cheap comes from its land.
##   LW1  for every biome and good: the more the ground yields, the cheaper; what a place lives by is cheap whatever the stores say,
##        up to twice the usual price in its Chronicle
##   LW2  the history is still felt: dearer in want than in plenty, in every biome; all inside the stalls' bounds
##   LW3  fine things are wanted by the size of the place: a city pays more than a hamlet on the same ground
##   LW4  the stalls (board_ratios) and the word from afar (place_ratio over a bound country) say one number; a place not of the country keeps
##        the Chronicle's own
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
	print("LAND WORTH: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
