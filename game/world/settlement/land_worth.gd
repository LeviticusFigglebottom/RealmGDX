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
## the map's and the keepers' (ValleySession.price_board through `place_ratio`). Tunables: "land_worth" in
## data/world/settlement_rules.json.
##
## Cloud W (PR's month, docs/cloud/w/ROAD_POST.md): the home's own board stood outside of it, at the Chronicle's ceiling for months (iron
## and fine things at four times their worth, and a village an hour and a half off gave them away): who did what the road post said
## earned two and three honest days in one. A town is never much dearer for long than the way to the next place that has the thing:
## over `near_over` times what the cheapest land near it asks, the home's price keeps `near_history` of its say (`by_the_road`).

const LEAST := 0.25
const MOST := 4.0

## The planted fault (tests): true asks the history alone, as before.
static var planted_blind := false
static var planted_far := false         # tests: the home knows nothing of its neighbours, as before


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
	if good in wants(int(rec.get("settlement_id", 0))):
		w = maxf(w, float(c.get("want", 1.35)))
	w = clampf(w, lo, hi)
	return minf(w, float(c.get("own", 0.6))) if good in (rec.get("goods", []) as Array) else w


## Cloud W: what a place of the country sends for: every good another of its places lives by and it does not (no fine things). It is
## never cheap there (`want`), and it is bought by the cartload, as what a place lives by is sold (`load_step`, ValleyLand.market_for):
## that makes a round between them worth a day (docs/cloud/w/TRADING_DAYS.md). Known once the country lies (bind).
static func wants(sid: int) -> Array:
	return [] if planted_wantless else _wants.get(sid, [])


static var _wants := {}                 # settlement id -> goods
static var planted_wantless := false    # tests: nobody sends for anything, as before


static func _bind_wants(by: Dictionary) -> void:
	_wants = {}
	for sid: int in by:
		var out: Array = []
		for other: int in by:
			for g: Variant in ((by[other] as Dictionary).get("goods", []) as Array):
				if other != sid and ValleySurfaces.BASE_PRICES.has(StringName(str(g))) and String(g) != String(cfg().get("luxury", "")) \
						and not (g in ((by[sid] as Dictionary).get("goods", []) as Array)) and not out.has(String(g)):
					out.append(String(g))
		out.sort()
		_wants[sid] = out


## The share of the usual step by which one piece moves the price of `good` in the place `sid`: goods that come or go by the cart move it less.
static func load_share(knows: Object, sid: int, good: String) -> float:
	var by: Variant = knows.get(&"place_lands") if knows != null else null
	if not (by is Dictionary) or not (by as Dictionary).has(sid) or planted_wantless:
		return 1.0
	var lives: Array = ((by as Dictionary)[sid] as Dictionary).get("goods", [])
	if RoadDays.by_the_cart(sid, good, day_of(knows)):
		return float(RoadDays.doc().get("load_step", 0.5))
	return float(cfg().get("load_step", 0.5)) if good != String(cfg().get("luxury", "")) and (good in lives or good in wants(sid)) else 1.0


## The ratio a place's board shows: the Chronicle's, and its land's.
static func ratio(rec: Dictionary, good: String, chronicle_ratio: float) -> float:
	var c := cfg()
	if planted_blind or c.is_empty() or rec.is_empty():
		return clampf(chronicle_ratio, LEAST, MOST)
	var w := clampf(pow(clampf(chronicle_ratio, LEAST, MOST), float(c.get("history", 0.35))) * of_land(rec, good), LEAST, MOST)
	# Whatever the year was like: what a place lives by is cheap at its own door (a year's dearth had made fish the usual price with fishers).
	return minf(w, float(c.get("own_most", 0.85))) if good in (rec.get("goods", []) as Array) else w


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
	_bind_wants(by)
	_bind_near(by, session)
	RoadDays.bind(by, int(session.get(&"world_seed")) if session.get(&"world_seed") != null else 1)
	var vm: Variant = session.get(&"valley_map")
	if vm is Object and vm != null:
		(vm as Object).set(&"place_lands", by)


## `ratio` for whoever knows a place by its number: the Chronicle's own ratio for a place whose land is not known (the home, the far
## world, a journey without the country). `knows`: the session or its map.
static func place_ratio(knows: Object, sid: int, good: String, chronicle_ratio: float) -> float:
	var by: Variant = knows.get(&"place_lands") if knows != null else null
	var r := ratio((by as Dictionary).get(sid, {}) as Dictionary if by is Dictionary else {}, good, chronicle_ratio)
	if by is Dictionary and (by as Dictionary).has(sid):
		return RoadDays.price(sid, good, day_of(knows), r)
	return by_the_road(good, r) if by is Dictionary and not (by as Dictionary).is_empty() and sid == _home else r


static var _home := 0                   # the journey's home, when it is no place of the open country's own
static var _near := {}                  # good -> what the cheapest land near the home makes of its usual price


static func _bind_near(by: Dictionary, session: Object) -> void:
	_near = {}
	_home = 0
	var vm: Variant = session.get(&"valley_map")
	if by.is_empty() or not (vm is Object) or not (vm as Object).has_method(&"hub_settlement_id"):
		return
	_home = int((vm as Object).call(&"hub_settlement_id"))
	for g: StringName in ValleySurfaces.BASE_PRICES:
		for sid: int in by:
			_near[String(g)] = minf(float(_near.get(String(g), MOST)), of_land(by[sid], String(g)))


## The home's ratio `r` of a good as the road to its neighbours leaves it. Bread and stone in want are left alone (`near_not`): their want
## is stilled by the first measures already (ValleyLand.want_steps), and hunger must be seen.
static func by_the_road(good: String, r: float) -> float:
	var over := float(cfg().get("near_over", 0.0))
	if planted_far or over <= 0.0 or not _near.has(good) or good in (cfg().get("near_not", []) as Array):
		return r
	var top := float(_near[good]) * over
	return r if r <= top else clampf(top * pow(r / top, float(cfg().get("near_history", 0.25))), LEAST, MOST)


## The Chronicle's day for whoever knows one (the session, its map), -1 for nobody.
static func day_of(knows: Object) -> int:
	var ch: Variant = knows.get(&"chronicle") if knows != null else null
	return int((ch as Object).call(&"get_tick")) / 1440 if ch is Object and is_instance_valid(ch) and (ch as Object).has_method(&"get_tick") else -1
