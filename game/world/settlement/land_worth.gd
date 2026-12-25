class_name LandWorth
extends RefCounted
## Cloud CT: what a place of the country buys dear and sells cheap comes from its land (docs/cloud/ct/NEAR_PLACES.md). Pure.
##
## The Chronicle says how each good stands there against the usual price (index_ratio), by its stores: a store a history left full or
## empty sits at the bounds for years, so a timber town asked four times the price for timber and a fen gave iron away. Here that ratio
## keeps a part of its say (`history`: hunger, war and a player's own trade are still felt), and the land has the rest: the more of a
## good its ground yields (data/biomes/<id>.json settlement.economy), the cheaper; what the place lives by, cheapest of all. Fine
## things are bought by the size of the place and not by its ground (`luxury_by_tier`).
##
## One rule for whoever asks: the stalls and the counters (SettlementServices.board_ratios) and the word from afar, the waystone's,
## the map's and the keepers' (ValleySession.price_board through `place_ratio`). Belorgard's own board is not touched. Tunables:
## "land_worth" in data/world/settlement_rules.json.

const LEAST := 0.25
const MOST := 4.0

## The planted fault (tests): true asks the history alone, as before.
static var planted_blind := false


static func cfg() -> Dictionary:
	return SettlementPlanner.rules().get("land_worth", {})


## What `rec`'s land makes of a good's usual price: under 1 cheap there, over 1 dear.
static func of_land(rec: Dictionary, good: String) -> float:
	var c := cfg()
	if c.is_empty():
		return 1.0
	var lo := float(c.get("least", 0.55))
	var hi := float(c.get("most", 1.7))
	var eco := maxf(0.05, SettlementPlanner._economy(SettlementPlanner.biome_settlement(String(rec.get("biome", ""))), good))
	var w := pow(eco, -float(c.get("land", 0.6)))
	var by_tier: Dictionary = c.get("luxury_by_tier", {})
	if good == String(c.get("luxury", "")):
		w *= float(by_tier.get(String(rec.get("tier", "hamlet")), 1.0))
	w = clampf(w, lo, hi)
	return minf(w, float(c.get("own", 0.6))) if good in (rec.get("goods", []) as Array) else w


## The ratio a place's board shows: the Chronicle's, and its land's.
static func ratio(rec: Dictionary, good: String, chronicle_ratio: float) -> float:
	var c := cfg()
	if planted_blind or c.is_empty() or rec.is_empty():
		return clampf(chronicle_ratio, LEAST, MOST)
	return clampf(pow(clampf(chronicle_ratio, LEAST, MOST), float(c.get("history", 0.35))) * of_land(rec, good), LEAST, MOST)


## The Chronicle's word for a ratio (classify_price_band, chronicle/src/m4_views.cpp).
static func band(r: float) -> String:
	return "glut" if r <= 0.6 else ("cheap" if r <= 0.85 else ("fair" if r <= 1.2 else ("dear" if r < 1.8 else "scarce")))


## The places of the open country a session knows by their land: {settlement id: record}; asked again whenever the country is laid anew.
static func bind(session: Object, design: RegionDesign) -> void:
	var by := {}
	if design != null:
		for r: Dictionary in design.settlement_recs:
			if int(r.get("settlement_id", 0)) != 0:
				by[int(r["settlement_id"])] = r
	session.set(&"place_lands", by)
	var vm: Variant = session.get(&"valley_map")
	if vm is Object and vm != null:
		(vm as Object).set(&"place_lands", by)


## `ratio` for whoever knows a place by its number: the Chronicle's own ratio for a place whose land is not known (the home, the far
## world, a journey without the country). `knows`: the session or its map.
static func place_ratio(knows: Object, sid: int, good: String, chronicle_ratio: float) -> float:
	var by: Variant = knows.get(&"place_lands") if knows != null else null
	return ratio((by as Dictionary).get(sid, {}) as Dictionary if by is Dictionary else {}, good, chronicle_ratio)
