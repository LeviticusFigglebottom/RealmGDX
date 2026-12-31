class_name TalkMenu
extends RefCounted
## The last pass over a talk's finished menu (cloud U, the lead's round of 31 December: "talk menus are crowded"). Twenty-odd lanes
## put rows into it, each with a good reason; together they were a list of fifteen. No lane's row changes: this only says which stand on
## the first page.
##
## It is done where the rows are drawn (DialoguePanel): whoever reads a response's `menu` still finds every row in it.
##
##   shape(menu) -> pages              {front, rest, press, bye}, rows each; {} for a page that is no everyday menu
##   page(pages, door) -> rows         what stands behind MORE, PRESS or BACK
##   people_rows(...)                  whom one may ask about: by name whom he knows of, by trade whom he does not
##
## First page: what this person has for him (every row that is not a commonplace), then news, then a door to the rest, then goodbye; at
## most FRONT rows between. Charm, bribe and threaten stand behind a door of their own, in words that say what one does; only where
## there is something to win (a witness to his crime: the row names it) does such a row stand in front. A page that is no everyday menu (an arrest, a
## price named, a scene) has no goodbye with topics beside it and is left as it is.

const Words := preload("res://ui/kit/screen_words.gd")

const Draws := preload("res://people/people_rng.gd")

const FRONT := 5
const REST := 6
const MORE := "menu:more"
const PRESS := "menu:press"
const BACK := "menu:back"
const BYE := "farewell"
## What anybody can be asked, in the order it is offered; the first ones fill the page when nothing else does.
const COMMON: Array[String] = ["topic:work", "topic:why", "topic:rumours", "topic:town", "topic:your_deeds", "topic:people", "topic:self",
	"topic:prices", "topic:reasons", "topic:road", "topic:ruler", "topic:smalltalk"]
const NEWS := "topic:rumours"
## Questions other lanes let anybody ask, on any day: they stand behind the door, after what one asks a stranger. By the beginning of the id.
const STANDING: Array[String] = ["weather:", "below:", "teach:", "tutor:", "school:", "rumours:", "horse:word", "friends:", "family:court",
	"raised:", "hamlet:life", "maud:", "matters:claim", "saved_for:"]
## Trades of which a place has one or two, so that "Who is the smith here?" is a question.
const TRADES: Array[String] = ["blacksmith", "smith", "tavernkeep", "innkeeper", "weaver", "priest", "matron", "baker", "stablemaster", "clerk",
	"thatcher", "broker", "bard"]

static var planted_off := false      # tests: the menu as it was


static func _id(row: Dictionary) -> String:
	return String(row.get("id", ""))


static func shape(menu: Array) -> Dictionary:
	if planted_off:
		return {}
	var bye: Array = []
	var own: Array = []
	var common := {}
	var press: Array = []
	var standing: Array = []
	for r: Dictionary in menu:
		var id := _id(r)
		if id == BYE:
			bye.append(r)
		elif id.begins_with("attitude:") and not bool(r.get("stake", false)):
			press.append(r)
		elif id in COMMON:
			common[id] = r
		elif STANDING.any(func(p: String) -> bool: return id.begins_with(p)):
			standing.append(r)
		else:
			own.append(r)
	if not common.has(NEWS):
		return {}                        # not the everyday menu: an enemy's, an arrest, a page of one matter
	var front: Array = own.slice(0, FRONT - 1)
	var rest: Array = own.slice(FRONT - 1)
	for id: String in COMMON:
		if common.has(id):
			var due := id in [NEWS, "topic:work", "topic:why"]      # news always; the others fill a page that is nearly empty
			if front.size() < (FRONT if due else 3):
				front.append(common[id])
			else:
				rest.append(common[id])
	rest.append_array(standing)
	if rest.size() == 1 and press.is_empty():
		front.append(rest.pop_back())    # a door with one thing behind it is no shorter than the thing
	if not rest.is_empty() or not press.is_empty():
		front.append({"id": MORE, "label": Words.w("dialogue.menu.more")})
	return {"front": front + bye, "rest": rest, "press": press, "bye": bye}


static func owns(choice: String) -> bool:
	return choice.begins_with("menu:")


## MORE is the first page of the rest, "menu:more:<n>" the n-th after it: nine rows at most each, so that every one has its number and none
## has to be scrolled to. Goodbye stands on the first page only: the way back is one press, and Escape leaves from anywhere.
static func page(pages: Dictionary, door: String) -> Array:
	var back: Array = [{"id": BACK, "label": Words.w("dialogue.menu.back")}]
	if door.begins_with(MORE):
		var rest: Array = pages["rest"]
		var from := door.trim_prefix(MORE).trim_prefix(":").to_int() * REST
		var on := from + REST < rest.size()
		var doors: Array = [{"id": "%s:%d" % [MORE, from / REST + 1], "label": Words.w("dialogue.menu.further")}] if on else []
		if from == 0 and not (pages["press"] as Array).is_empty():
			doors.push_front({"id": PRESS, "label": Words.w("dialogue.menu.press")})
		return rest.slice(from, from + REST) + doors + back
	return (pages["press"] as Array) + back if door == PRESS else pages["front"]


## Whether this player knows of `subj`: he has talked with them, somebody has spoken of them by name, or he has always lived here.
static func knows_of(store: Object, mem: Object, player: int, subj: int) -> bool:
	return planted_off or (mem.get(&"last_talk") as Dictionary).has(subj) or (mem.get(&"heard_of") as Dictionary).has(subj) or not KnownHere.of(store, player).is_empty()


## The word for a trade a place has one of, "" when their trade tells nobody apart.
static func trade_word(store: Object, grammar: Object, subj: int) -> String:
	var job := String((store.get(&"extra") as Dictionary).get(subj, {}).get("job", ""))
	if not job in TRADES:
		return ""
	var role := String(store.call(&"token", int((store.get(&"persons") as Dictionary)[subj].role)))
	return String(grammar.call(&"lex_render", "job.%s/%s" % [job, role], "noun", Draws.Local.new(subj)))


## Rows for `who`, in order: by name whom he knows of, "Who is the smith here?" for a stranger with a trade, nothing for any other stranger.
static func people_rows(store: Object, grammar: Object, mem: Object, player: int, who: Array, most := 5) -> Array:
	var out: Array = []
	var asked := {}
	for id: int in who:
		if out.size() >= most:
			break
		if knows_of(store, mem, player, id):
			out.append({"id": "people:%d" % id, "label": Words.w("dialogue.people.ask_name", {"name": store.call(&"display_name", id)})})
			continue
		var trade := trade_word(store, grammar, id)
		if trade != "" and not asked.has(trade):
			asked[trade] = true
			out.append({"id": "people:%d" % id, "label": Words.w("dialogue.people.ask_trade", {"trade": trade})})
	return out


## Everybody named in these lines is somebody he has heard of from now on.
static func note_names(store: Object, mem: Object, lines: Array) -> void:
	var said := {}
	for l: Dictionary in lines:
		for w: String in String(l.get("text", "")).replace("'", " ").replace("\u2019", " ").split(" ", false):
			said[w.trim_suffix("*").rstrip(".,;:!?\"").lstrip("*\"(")] = true
	if said.is_empty():
		return
	var heard: Dictionary = mem.get(&"heard_of")
	for id: int in (store.get(&"persons") as Dictionary):
		if not heard.has(id) and said.has(String(store.call(&"first_name", id))) and not store.call(&"is_player", id):
			heard[id] = true
