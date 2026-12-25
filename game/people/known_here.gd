class_name KnownHere
extends RefCounted
## Cloud PR (V15): a journey in the life of someone who already lives in the town (New Journey's take-over) is known
## there: by name, by standing, and never as a stranger. The mark sits on the player's own Person in a people store
## (`extra[player].known_here`), so it is per player, goes with the store, and is made again from the journey whenever the
## store is (a load, the way back from the inn): nothing new is saved, and older saves are known at home as well.
##
##   KnownHere.taken_over(journey) -> bool                 the journey ({adopt_person, background}) lives a resident's life
##   KnownHere.apply(store, player, journey, here) -> op   marks them and tells everyone here who they are; the shape of
##                                                         Opening.apply's result with no stranger's tie in it
##   KnownHere.of(store, player) -> {station, style}       {} for a newcomer
##   KnownHere.greeting(store, player) -> String           the grammar symbol of a neighbour's first words to them
##
## Stations: "rule", "servant", "beggar", "home" (everyone else). Words: dialogue/greeting.json `greet.known*`,
## `address.known*`; what a lord is called: towns/anyone.json `styles`. No draws.

const FAMILIAR := 170        # seen most days for years
const HOME := "home"


static func taken_over(journey: Variant) -> bool:
	if not (journey is Dictionary):
		return false
	var bg: Variant = (journey as Dictionary).get("background", {})
	return bg is Dictionary and int((bg as Dictionary).get("adopt_person", (journey as Dictionary).get("adopt_person", 0))) > 0 \
		and String((bg as Dictionary).get("archetype", "")) == "adopt_notable"


## The station of a take-over's background. A journey begun before stations were kept says its role in its title.
static func station_of(bg: Dictionary) -> String:
	var st := String(bg.get("station", ""))
	if st != "":
		return st
	var role := String(bg.get("role", String(bg.get("title", "")).get_slice(" of ", 0))).to_lower().replace(" ", "_")
	return "rule" if role in TownFolk.roles_of_rule() else ("beggar" if role == "beggar" else HOME)


## `here`: the settlement the store's people live in (0 = the journey's own town).
static func apply(store: Object, player: int, journey: Dictionary, here := 0) -> Dictionary:
	var bg: Dictionary = journey.get("background", {})
	var op := {"background": "resident", "name": String(bg.get("title", "")), "tie": {}, "hook": ""}
	if here != 0 and int(bg.get("settlement_id", here)) != here:
		return op                         # another town: they are a traveller there like any other
	var station := station_of(bg)
	var nm := String(bg.get("character_name", ""))
	var sex := String(bg.get("sex", TownFolk.sex_by_name(nm, "m")))
	(store.extra[player] as Dictionary)["known_here"] = {"station": station, "style": String((TownFolk.doc().get("styles", {}) as Dictionary).get(sex, ""))}
	var ids: Array = store.persons.keys()
	ids.sort()
	for id: int in ids:
		if not store.is_player(id) and (store.rel(id, player) as Dictionary).is_empty():
			store.set_rel(id, player, 0, FAMILIAR, 0)
	return op


static func of(store: Object, player: int) -> Dictionary:
	var ex: Variant = store.get(&"extra") if store != null else null
	if not (ex is Dictionary):
		return {}
	var v: Variant = ((ex as Dictionary).get(player, {}) as Dictionary).get("known_here", {})
	return v as Dictionary if v is Dictionary else {}


static func greeting(store: Object, player: int) -> String:
	var k := of(store, player)
	if k.is_empty():
		return ""
	return "greet.known" if String(k["station"]) == HOME else "greet.known.%s" % String(k["station"])
