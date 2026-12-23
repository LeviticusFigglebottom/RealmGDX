extends RefCounted
## Which land the home valley's basin wears. Belorgard is one hand-made place in every journey: its ground, ways, houses and use
## points never move. What grows on it, and in what colours, follows the world's climate (data/world/region_basin.json,
## `home_lands`: climate -> lands, the journey's seed draws one). "" is the temperate meadow it was made in: nothing is exchanged.
##
## Decided once, when a journey is begun (ValleySession.home_land), and kept in its save; a save without the word keeps "".

const BASIN_REL := "world/region_basin.json"
const KNOB := "world.climate"
const KEY := 90                         # this draw's key in the biome stream


## The land for a journey's rules (schema key -> value) and seed.
static func of(overrides: Dictionary, seed_v: int) -> String:
	return for_climate(String(overrides.get(KNOB, "temperate")), seed_v)


static func for_climate(climate: String, seed_v: int) -> String:
	var row := lands_of(climate)
	if row.is_empty():
		return ""
	return String(row[clampi(int(RealmRng.draw_f01(seed_v, 0, RealmRng.STREAM_WG_BIOMES, KEY) * float(row.size())), 0, row.size() - 1)])


static func lands_of(climate: String) -> Array:
	var basin: Variant = DataRoot.load_json(BASIN_REL)
	if not (basin is Dictionary):
		return []
	return ((basin as Dictionary).get("home_lands", {}) as Dictionary).get(climate, [])


## A saved word that is no land any more (a pack taken out) is the meadow.
static func known(id: String) -> String:
	var basin: Variant = DataRoot.load_json(BASIN_REL)
	if not (basin is Dictionary):
		return ""
	for row: Variant in ((basin as Dictionary).get("home_lands", {}) as Dictionary).values():
		if (row as Array).has(id):
			return id
	return ""
