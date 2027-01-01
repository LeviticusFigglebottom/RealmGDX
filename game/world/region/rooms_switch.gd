class_name RoomsSwitch
extends RefCounted
## Which rooms a journey's houses have: the furniture of the halls and houses, and with it the Flagon of the first evening.
##
## A ladder of its own beside the country's (RegionSwitch): rooms can be let out before the next country is, and the other way round.
## `NEW_JOURNEYS` is what a journey begun today gets. It is decided once, when the journey begins, kept with the save
## (`TRVL.rooms_rev`, docs/SAVES.md) and only read afterwards: a save without the number has the rooms it was played in, to the voxel.
##
## Builders ask at(). A craft worker is told by its site instead (`site["rooms"]`, for_site()): the number is then in the prefab's key
## and in its file's name, and a house still growing when another journey is opened grows as it was asked for.
##
## The environment's REALM_ROOMS wins over all of it, for tools and tests: "0" the first rooms, "1" the first pass, "2" with the upper floor,
## "4" with the peoples' houses lived in.

const OLD := 0                     # as every published game had them; the first evening is in a room behind the Flagon's door
const FIRST_PASS := 1              # the taproom of 29 December, and the first evening in the town's own hall
const UPPER_FLOOR := 2             # and over it a landing, a passage and four rooms in place of the bare loft (FlagonUpper)
# 3 is taken: AT_TABLE (claude/prod-rooms-shell), who sits at a table sits at it. Merging, keep all, in their order.
const LIVED_IN := 4                # and the peoples' own houses are furnished by what they are for (HouseFill, towns/house_fill.json)
const FINE_PIECES := 5              # and every house's furniture, whoever lives there, is drawn finer than its voxels (FineRooms); what it is and where it stands is 4's
## Raised by one whenever new journeys get other rooms; what a lower number means is never changed again.
const NEW_JOURNEYS := FINE_PIECES
const KEY := "rooms_rev"
## The kinds of building whose rooms any number changes. Only these carry the number in their keys: the others are the same house.
const KINDS: Array[String] = ["tavern_hall"]      # theme-lint: ok (a key: the kind of building or piece)

## And of the walked town's houses those whose trade is one of these (HouseLook works them finely, from the upper floor's number on).
const TRADES: Array[String] = ["bakery"]      # theme-lint: ok (a trade id of town_life.json)

## What a journey begun this moment gets. Tests of the old rooms set it to OLD before they begin one.
static var new_journeys := NEW_JOURNEYS
## The journey being played, the next one's while none is (the title, New Journey).
static var _now := NEW_JOURNEYS


static func for_new() -> int:
	return _told(new_journeys)


## The number of the journey being played.
static func now() -> int:
	return _told(_now)


## Whether the journey being played has the rooms of `rev`, or later ones. No session is asked; workers may.
static func at(rev := FIRST_PASS) -> bool:
	return now() >= rev


## What a building of `kind` carries as site["rooms"] in the journey being played (0: nothing to carry).
static func for_site(kind: String) -> int:
	if kind in KINDS:
		return now()
	return LIVED_IN if at(LIVED_IN) and HouseFill.takes(kind) else OLD      # its own number, not the journey's: a later one changes nothing in it


## The same of a house by its home (HomeDwellers).
static func for_home(home: Dictionary) -> int:
	return UPPER_FLOOR if now() >= UPPER_FLOOR and String(home.get("trade", "")) in TRADES else OLD


## Tells the site of a building what its rooms are in the journey being played: their number, where the building has one, and whether its furniture is
## drawn finely (`site["fine"]`, every kind of building; a house for sale is bare and has none to draw).
static func tell(site: Dictionary, kind: String) -> void:
	if for_site(kind) != OLD:
		site["rooms"] = for_site(kind)
	if at(FINE_PIECES) and not kind in KINDS:
		site["fine"] = 1


## `site`'s number in a prefab's key and its file's name; "" for the first rooms, whose keys are as they always were.
static func tag(site: Dictionary) -> String:
	var n := int(site.get("rooms", OLD))
	var fine := "|fine" if int(site.get("fine", 0)) > 0 else ""
	return ("|rooms%d%s" % [n, "|u:" + String(site["use"]) if site.has("use") else ""] if n != OLD else "") + fine      # (what the house is used as: HouseFill.tell)


## The number a loaded save goes on with. The first pass was a preview: such a journey gets the upper floor once, as it is opened, and
## who or what was left in its loft is set on the landing (ValleyWorld.settled). The first rooms stay for good.
static func of_save(rev: int) -> int:
	return UPPER_FLOOR if rev == FIRST_PASS else rev


## This journey is the one being played now.
static func play(rev: int) -> void:
	_now = rev


## No journey any more: the title asks for the next one.
static func leave() -> void:
	_now = new_journeys


static func _told(rev: int) -> int:
	var said := OS.get_environment("REALM_ROOMS")
	return int(said) if said.is_valid_int() else rev
