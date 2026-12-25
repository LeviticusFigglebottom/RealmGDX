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
	var zzt := Time.get_ticks_usec()
	if not (journey is Dictionary):
		return false
	zzt = LoadTrace.zz(zzt, "known_here.gd taken_over:24")
	var bg: Variant = (journey as Dictionary).get("background", {})
	zzt = LoadTrace.zz(zzt, "known_here.gd taken_over:25")
	return bg is Dictionary and int((bg as Dictionary).get("adopt_person", (journey as Dictionary).get("adopt_person", 0))) > 0 \
		and String((bg as Dictionary).get("archetype", "")) == "adopt_notable"


## The station of a take-over's background. A journey begun before stations were kept says its role in its title.
static func station_of(bg: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var st := String(bg.get("station", ""))
	zzt = LoadTrace.zz(zzt, "known_here.gd station_of:32")
	if st != "":
		return st
	zzt = LoadTrace.zz(zzt, "known_here.gd station_of:34")
	var role := String(bg.get("role", String(bg.get("title", "")).get_slice(" of ", 0))).to_lower().replace(" ", "_")
	zzt = LoadTrace.zz(zzt, "known_here.gd station_of:35")
	return "rule" if role in TownFolk.roles_of_rule() else ("beggar" if role == "beggar" else HOME)


## `here`: the settlement the store's people live in (0 = the journey's own town).
static func apply(store: Object, player: int, journey: Dictionary, here := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bg: Dictionary = journey.get("background", {})
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:41")
	var op := {"background": "resident", "name": String(bg.get("title", "")), "tie": {}, "hook": ""}
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:42")
	if here != 0 and int(bg.get("settlement_id", here)) != here:
		return op                         # another town: they are a traveller there like any other
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:44")
	var station := station_of(bg)
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:45")
	var nm := String(bg.get("character_name", ""))
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:46")
	var sex := String(bg.get("sex", TownFolk.sex_by_name(nm, "m")))
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:47")
	(store.extra[player] as Dictionary)["known_here"] = {"station": station, "style": String((TownFolk.doc().get("styles", {}) as Dictionary).get(sex, ""))}
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:48")
	var ids: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:49")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:50")
	for id: int in ids:
		if not store.is_player(id) and (store.rel(id, player) as Dictionary).is_empty():
			store.set_rel(id, player, 0, FAMILIAR, 0)
	zzt = LoadTrace.zz(zzt, "known_here.gd apply:53")
	return op


static func of(store: Object, player: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ex: Variant = store.get(&"extra") if store != null else null
	zzt = LoadTrace.zz(zzt, "known_here.gd of:58")
	if not (ex is Dictionary):
		return {}
	zzt = LoadTrace.zz(zzt, "known_here.gd of:60")
	var v: Variant = ((ex as Dictionary).get(player, {}) as Dictionary).get("known_here", {})
	zzt = LoadTrace.zz(zzt, "known_here.gd of:61")
	return v as Dictionary if v is Dictionary else {}


static func greeting(store: Object, player: int) -> String:
	var zzt := Time.get_ticks_usec()
	var k := of(store, player)
	zzt = LoadTrace.zz(zzt, "known_here.gd greeting:66")
	if k.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "known_here.gd greeting:68")
	return "greet.known" if String(k["station"]) == HOME else "greet.known.%s" % String(k["station"])
