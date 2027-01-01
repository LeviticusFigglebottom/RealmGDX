extends RefCounted
## The menu's pictures, all taken in the real game (res://scenes/menu/tools/menu_pictures.gd; the list is pictures/pictures.json):
## a world card, a stage of a hero's life, an event of the watched history and the title ask here, and never draw their own.
## Nothing is ever left without one: what has no picture of its own (a mod's world, an event) gets the nearest in land and mood.

const DIR := "res://scenes/menu/pictures/"
const LIST := DIR + "pictures.json"
## Words a biome, a mod's home land or an event uses for a land -> the land families the pictures are sorted by.
const LANDS := {  # l10n: ok (ids of lands, never shown)
	"cold": ["pine", "upland", "taiga", "alpine", "cold", "glacier", "snow", "tundra", "frost"],
	"wood": ["forest", "wood", "jungle", "grove", "birch", "blossom"],
	"water": ["wet", "fen", "lake", "marsh", "river", "coast", "archipelago", "delta", "sea", "island", "oasis"],
	"dry": ["desert", "arid", "steppe", "dry", "badland", "savanna", "dune", "canyon", "salt"],
	"dark": ["dark", "blight", "necro", "ash", "war", "obsidian", "witch", "fungal"],
}
const MOODS := {  # l10n: ok (ids of events, never shown)
	"fire": ["FIRE", "BURNED", "SACK"],
	"war": ["WAR", "BATTLE", "CAPTURE", "RAID", "SIEGE"],
	"gloom": ["MUTINY", "PLOT", "CRISIS", "GALLOWS", "PLAGUE", "FAMINE", "DROUGHT"],
}

static var _rows: Array = []


static func rows() -> Array:
	if _rows.is_empty() and FileAccess.file_exists(LIST):
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
		if doc is Dictionary:
			_rows = ((doc as Dictionary)["pictures"] as Array).filter(func(r: Dictionary) -> bool: return ResourceLoader.exists(path_of(String(r["id"]))))
	return _rows


static func path_of(id: String, large := false) -> String:
	return "%s%s%s.jpg" % [DIR, id, "_large" if large else ""]


static func small(id: String) -> Texture2D:
	return load(path_of(id)) as Texture2D if id != "" and ResourceLoader.exists(path_of(id)) else null


## The large one of a world, to stand behind a whole screen; null when it has none of its own.
static func wide(world: String) -> Texture2D:
	var id := id_for("world:" + world)
	return load(path_of(id, true)) as Texture2D if id != "" and ResourceLoader.exists(path_of(id, true)) else null


## The picture that was taken for `what` ("world:old_empire", "life:raised.farmstead", "place:belorgard"), "" when none was.
static func id_for(what: String) -> String:
	for r: Dictionary in rows():
		if what in (r.get("shows", []) as Array):
			return String(r["id"])
	return ""


static func land_family(words: String) -> String:
	var low := words.to_lower()
	for f: String in ["dark", "cold", "wood", "water", "dry"]:
		if (LANDS[f] as Array).any(func(w: String) -> bool: return low.contains(w)):
			return f
	return "plain"


static func mood_of(tag: String, on_fire := false) -> String:
	if on_fire:
		return "fire"
	for m: String in MOODS:
		if tag.to_upper() in (MOODS[m] as Array):
			return m
	return "calm"


## The nearest picture to a land and a mood, the same one for the same `key`. A wrong mood misleads more than a wrong land.
static func nearest(land_words: String, tag := "", tier := 2, on_fire := false, key := "") -> String:
	var land := land_family(land_words)
	var mood := mood_of(tag, on_fire)
	var best: Array[String] = []
	var top := -1
	for r: Dictionary in rows():
		var m := String(r.get("mood", "calm"))
		var s := 6 if m == mood else (3 if mood != "calm" and m != "calm" else 0)
		s += 4 if String(r.get("family", "plain")) == land else 0
		s += 2 - mini(2, absi(int(r.get("tier", 0)) - tier))
		if s > top:
			top = s
			best.clear()
		if s == top:
			best.append(String(r["id"]))
	best.sort()
	return best[MenuFormat.pick_index(key if key != "" else land_words, best.size())] if not best.is_empty() else ""


## Of `what` its own picture, else the nearest.
static func of(what: String, land_words := "", tag := "", tier := 2, on_fire := false) -> Texture2D:
	var id := id_for(what)
	return small(id if id != "" else nearest(land_words, tag, tier, on_fire, what))


## The views the title can show, those of the world `last` (a New Journey's preset) first when a journey in it was played last.
static func title_views(last := "") -> Array[String]:
	var own: Array[String] = []
	var others: Array[String] = []
	for r: Dictionary in rows():
		if ResourceLoader.exists(path_of(String(r["id"]), true)):
			(own if last != "" and String(r["world"]) == last else others).append(String(r["id"]))
	return own + others
