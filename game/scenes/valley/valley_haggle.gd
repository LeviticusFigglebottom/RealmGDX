class_name ValleyHaggle
extends RefCounted
## Haggling at a market stall (cloud W; spec A61, V133: talk moves a price). The rules are data/dialogue/attitudes.json
## `haggle` (offer bands, patience, the lowest a keeper takes), written long ago and read by nothing in the walked town.
## One talk a day with each keeper, either his prices down or his payments up; what is struck holds at his stall until the
## day is out (ValleySurfaces `deals`, saved with the slot). No die is thrown: his temper, what he thinks of the player,
## the player's trade and the day decide, so a keeper can be known. Tunables: data/travel/road_travel_live.json `haggle`.

const BP := 10000
const E := preload("res://people/people_enums.gd")

static var _rules: Dictionary = {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var raw: Variant = DataRoot.load_json("dialogue/attitudes.json")
		_rules = (raw as Dictionary).get("haggle", {}) if raw is Dictionary else {}
	return _rules


static func cfg() -> Dictionary:
	return ValleyRoadTravel.cfg("haggle")


## Where a talk with this keeper begins: {ask, floor, patience}. ask and floor are shares (bp) of the board's price: what
## he asks now, and the lowest he will ever take. `opinion` is his of the player (-1000..1000), `trade` the player's level.
static func opening(traits: Array, opinion: int, trade: int, day_seed: int) -> Dictionary:
	var c := cfg()
	var op := float(opinion) / 10.0
	var give := 0.1 + E.pole(traits, &"generous") / 100.0 * 0.15 + op / 100.0 * 0.1 + minf(float(trade), 100.0) / 100.0 * 0.15
	var mood := float(posmod(day_seed, 7) - 3) / 100.0
	var low := clampi(int(round((1.0 - give - mood) * BP)), int(c.get("floor_min_bp", 8000)), int(c.get("floor_max_bp", 9600)))
	var pat := roundi(1.0 + maxf(E.pole(traits, &"calm"), 0) / 35.0 + maxf(op, 0.0) / 50.0 - maxf(E.pole(traits, &"hot"), 0) / 50.0)
	return {"ask": BP, "floor": low, "patience": maxi(1, pat), "done": false}


## The band `offer` (bp of the board's price) falls in: insult, lowball, close, fair.
static func band_of(offer: int) -> Dictionary:
	for b: Dictionary in rules().get("offer_bands", []):
		if float(offer) / BP <= float(b.get("ratio_max", 99.0)):
			return b
	return {}


## One offer. Changes `t` and returns {end: "" | "deal" | "walkout", symbol, opinion (the keeper's, -1000..1000)}.
static func offer(t: Dictionary, bp: int) -> Dictionary:
	if bp >= int(t.floor) or bp >= int(t.ask):
		t["ask"] = mini(int(t.ask), bp)
		t["done"] = true
		return {"end": "deal", "symbol": "haggle.accept", "opinion": 0}
	var b := band_of(bp)
	var id := String(b.get("id", "close"))
	var op := 0
	match id:
		"insult":
			t["patience"] = int(t.patience) - 2
			op = -30
		"close":        # he comes half the way once, never under his lowest; to be pressed again tries his patience
			t["patience"] = int(t.patience) - int(bool(t.get("met", false)))
			t["met"] = true
			@warning_ignore("integer_division")
			t["ask"] = maxi(int(t.floor), (int(t.ask) + bp) / 2)
		_:
			t["patience"] = int(t.patience) - 1
	if int(t.patience) <= 0:
		t["ask"] = int(cfg().get("sour_bp", 10500))      # he has had enough: today he asks a little more of this one
		t["done"] = true
		return {"end": "walkout", "symbol": String((rules().get("end_states", {}) as Dictionary).get("walkout", "haggle.walkout")), "opinion": op}
	return {"end": "", "symbol": String(b.get("symbol", "haggle.counter")), "opinion": op}
