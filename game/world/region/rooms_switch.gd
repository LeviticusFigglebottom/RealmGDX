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
## The environment's REALM_ROOMS wins over all of it, for tools and tests: "0" the first rooms, "1" the first pass.

const OLD := 0                     # as every published game had them; the first evening is in a room behind the Flagon's door
const FIRST_PASS := 1              # the taproom of 29 December, and the first evening in the town's own hall
## Raised by one whenever new journeys get other rooms; what a lower number means is never changed again.
const NEW_JOURNEYS := FIRST_PASS
const KEY := "rooms_rev"
## The kinds of building whose rooms any number changes. Only these carry the number in their keys: the others are the same house.
const KINDS: Array[String] = ["tavern_hall", "alchemist", "almshouse", "anatomy_theatre", "argentaria", "bakery", "bandit_hideout", "bank_house", "barracks",      # theme-lint: ok (keys: kinds of building)
	"basilica", "boss_hall", "brewery", "burrow_store", "caravanserai", "cathedral", "chapel", "charcoal_camp",      # theme-lint: ok (keys: kinds of building)
	"chief_blackhouse", "chief_mead_hall", "clan_hall", "clan_stable", "clan_store", "council_hall", "courthouse", "cult_lodge",      # theme-lint: ok (keys: kinds of building)
	"fishery", "fortified_manor", "gaming_house", "gaol", "goldsmith", "guildhall", "hillfort", "hold_house",      # theme-lint: ok (keys: kinds of building)
	"hold_store", "horse_lines", "manor_house", "mine_head", "monastery", "money_court", "moot_hall", "motte_and_bailey",      # theme-lint: ok (keys: kinds of building)
	"necropolis_quarter", "palace", "polder_hall", "river_fort", "sawmill", "smithy", "stone_keep", "tavern",      # theme-lint: ok (keys: kinds of building)
	"temple", "toll_house", "townhouse_row", "trading_post", "village_hall", "water_court", "watermill", "wayside_inn",      # theme-lint: ok (keys: kinds of building)
	"weaver", "windmill"]      # theme-lint: ok (keys: kinds of building)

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
	return now() if kind in KINDS else OLD


## `site`'s number in a prefab's key and its file's name; "" for the first rooms, whose keys are as they always were.
static func tag(site: Dictionary) -> String:
	var n := int(site.get("rooms", OLD))
	return "|rooms%d" % n if n != OLD else ""


## This journey is the one being played now.
static func play(rev: int) -> void:
	_now = rev


## No journey any more: the title asks for the next one.
static func leave() -> void:
	_now = new_journeys


static func _told(rev: int) -> int:
	var said := OS.get_environment("REALM_ROOMS")
	return int(said) if said.is_valid_int() else rev
