extends RefCounted
## Which land the home valley's basin wears. Belorgard is one hand-made place in every journey: its ground, ways, houses and use
## points never move. What grows on it, and in what colours, follows the world's climate (data/world/region_basin.json,
## `home_lands`: climate -> lands, the journey's seed draws one). "" is the temperate meadow it was made in: nothing is exchanged.
##
## A chosen world may name a land of its own (the word `home_land` at the top of data/config/presets/<id>.json: one of `known_lands`),
## so that no two worlds open alike in the temperate climate; a climate the player chose himself goes before it.
##
## Decided once, when a journey is begun (ValleySession.home_land), and kept in its save; a save without the word keeps "".

const BASIN_REL := "world/region_basin.json"
const KNOB := "world.climate"
const KEY := 90                         # this draw's key in the biome stream


## The land a journey is begun in: `own` the rules the player changed himself, `rules` all of them (JourneyKnobs.world_rules).
static func begin(preset: String, own: Dictionary, rules: Dictionary, seed_v: int) -> String:
	if not own.has(KNOB):
		var word := of_preset(preset)
		if word != "":
			return known(word)
	return of(rules, seed_v)


## The word the chosen world says, "" when it says none.
static func of_preset(preset: String) -> String:
	if preset == "" or not preset.is_valid_filename():
		return ""
	var doc: Variant = DataRoot.load_json("config/presets/%s.json" % preset)
	return String((doc as Dictionary).get("home_land", "")) if doc is Dictionary else ""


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


## What else of the basin follows its land (`home_wear`), {} where nothing does.
static func wear(land: String) -> Dictionary:
	var basin: Variant = DataRoot.load_json(BASIN_REL) if land != "" else null
	var row: Variant = ((basin as Dictionary).get("home_wear", {}) as Dictionary).get(land, {}) if basin is Dictionary else {}
	return row if row is Dictionary else {}


## Every land the basin can wear.
static func known_lands() -> Array:
	var basin: Variant = DataRoot.load_json(BASIN_REL)
	if not (basin is Dictionary):
		return []
	var out: Array = ((basin as Dictionary).get("preset_lands", []) as Array).duplicate()
	for row: Variant in ((basin as Dictionary).get("home_lands", {}) as Dictionary).values():
		for id: Variant in row as Array:
			if not out.has(id):
				out.append(id)
	return out


## A saved word that is no land any more (a pack taken out) is the meadow.
static func known(id: String) -> String:
	return id if known_lands().has(id) else ""
