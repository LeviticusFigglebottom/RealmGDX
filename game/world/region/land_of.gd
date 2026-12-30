extends RefCounted
## The land of this place: the one question every word, sum and picture asks that names a land or a climate to the player (the
## start page, the map, the atlas, weather, talk, fields, fishing, meetings on the road). Three things know a land, in this order:
##   1. the ground the player walks: the home basin's own land (ValleySession.home_land), the country's land at a place of its plan;
##   2. where there is no ground, the Chronicle's class of land seen in the world's climate (data/world/land_words.json);
##   3. nothing: "" means not known yet, and the caller says nothing about the land.
## tools/land_lint keeps other code from naming one by itself.
##
## A journey from before the basin wore a land (`lands_told` false in its session) keeps the words it had.

const MEADOW := "temperate_meadow"
const WORDS_REL := "world/land_words.json"
const KNOB := "world.climate"


## The land of the town the player is at.
static func here(session: Object) -> String:
	return of_settlement(session, int(session.get(&"active_settlement_id")))


## The home basin's land.
static func home(session: Object) -> String:
	var worn := String(session.get(&"home_land"))
	return worn if worn != "" else MEADOW


## The land of a settlement of the Chronicle; "" when it has none that is known.
static func of_settlement(session: Object, settlement_id: int) -> String:
	var map: Object = session.get(&"valley_map")
	var row: Dictionary = map.call(&"hamlet_by_settlement", settlement_id) if is_instance_valid(map) else {}
	if not bool(session.get(&"lands_told")):
		return String(session.call(&"surface_biome", String(row.get("biome", MEADOW))))
	if not row.is_empty():
		if int(row.get("index", 0)) == 0:
			return home(session)
		var laid := String(row.get("biome", ""))           # a hamlet of the country's plan stands where it says; without a country
		return laid if row.has("plan_id") else of_word(laid, climate_of(session))      # its word is a class like the Chronicle's
	if not is_instance_valid(map) or settlement_id == 0:      # before the map is laid there is only home
		return home(session)
	var ch: Object = session.get(&"chronicle")
	if not is_instance_valid(ch) or not ch.has_method(&"get_site_descriptor"):
		return ""
	var site: Dictionary = ch.call(&"get_site_descriptor", settlement_id)
	return of_word(String(site.get("biome", "")), climate_of(session)) if not site.is_empty() else ""


static func climate_of(session: Object) -> String:
	var gs: Object = session.get(&"game_session")
	var rules: Variant = gs.get(&"config_overrides") if is_instance_valid(gs) else null
	return String((rules as Dictionary).get(KNOB, "temperate")) if rules is Dictionary else "temperate"


## The Chronicle's word for a class of land, in a climate. A word that is no class (a world of the other generator, which
## knows its climate itself) is right as it stands.
static func of_word(word: String, climate: String) -> String:
	if word == "" or word == "?" or word == "water":
		return ""
	return String(((words().get("by_climate", {}) as Dictionary).get(climate, {}) as Dictionary).get(word, word))


## The class number of the Chronicle's map (its raster), in a climate.
static func of_class(n: int, climate: String) -> String:
	return of_word(class_word(n), climate)


static func class_word(n: int) -> String:
	var order: Array = words().get("order", [])
	return String(order[n]) if n > 0 and n < order.size() else ""


## What the calls to other systems need of a journey: {climate, land_of: settlement id -> land}; {} for one from before.
static func told(session: Object) -> Dictionary:
	if not is_instance_valid(session) or not bool(session.get(&"lands_told")):
		return {}
	return {"climate": climate_of(session), "land_of": func(sid: int) -> String: return of_settlement(session, sid)}


## The land whose road tables serve one that has none of its own.
static func meets_like(land: String) -> String:
	return String((words().get("meets_like", {}) as Dictionary).get(land, land))


## [lowest, highest] metres a class of land lies at on the atlas.
static func heights(n: int) -> Array:
	return (words().get("height_m", {}) as Dictionary).get(class_word(n), [40, 660])


## Its name in the player's words; "" stays "".
static func name_of(land: String) -> String:
	if land == "":
		return ""
	var doc: Variant = DataRoot.shared_json("biomes/%s.json" % land) if land.is_valid_filename() else null
	return String((doc as Dictionary).get("name", land.replace("_", " ").capitalize())) if doc is Dictionary else land.replace("_", " ").capitalize()


## What the country's own data says of a land: its family, and the quirks its people have sayings about.
static func said_of(land: String) -> Dictionary:
	var doc: Variant = DataRoot.shared_json("biomes/%s.json" % land) if land != "" and land.is_valid_filename() else null
	if not (doc is Dictionary):
		return {"family": "", "quirks": []}
	var quirks: Array = []
	for q: Variant in (doc as Dictionary).get("quirks", []):
		if q is Dictionary:
			quirks.append(String((q as Dictionary).get("id", "")))
	return {"family": String((doc as Dictionary).get("family", "")), "quirks": quirks}


static func words() -> Dictionary:
	var doc: Variant = DataRoot.shared_json(WORDS_REL)      # (asked 14000 times as the map of a new journey is drawn)
	return doc if doc is Dictionary else {}
