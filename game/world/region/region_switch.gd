class_name RegionSwitch
extends RefCounted
## THE switch of the open country (world/region): whether a journey has the country round Belorgard, and which one.
##
## `NEW_JOURNEYS` is what a journey begun today gets. It is decided once, when the journey begins, kept with the save
## (`TRVL.country_rev`, docs/SAVES.md) and only read afterwards: a save without the number was played in the old valley, on its
## houses' ground, and stays there for good. The one other case is a journey begun by the developer's switch before the number was
## kept: it has the country's record (RegionLay) and so keeps its country.
##
## The environment's REALM_REGION wins over all of it, for tools and tests: "1" the country (its own number's, at least the near one), "0" the old valley, in every
## journey and in the menu. Unset, as every player has it, the journey's own number holds.
## REALM_COUNTRY=wide asks for the wide country in every journey BEGUN under it (tools, tests, a ride on the PC); a journey already
## begun keeps its own number, whatever the variable says. =quarters asks for QUARTERED, =towns for TOWNED and =near for the last
## near one (GROUNDED) in the same way.

const NONE := -1                   # the old valley, with nothing beyond its rim
const NEAR := 0                    # the near country as the owner first played it (0e1889845): three dungeon mouths, the first finder of wild places
const WIDE := 1                    # the wide one, with a real town and a real, far city: wide_country.json laid over it
const MOUTHS := 2                  # the near one with twelve mouths, each with a body of its kind, and the finder that tries again
const GROUNDED := 3                # ... and each wild place has ground of its own (WildCountry.design_rows, PlaceGround)
const QUARTERED := 4               # the wide one with all of number 3, its places made of quarters (Quarter)
const TOWNED := 5                  # ... and its towns and cities too: each people's own walls and hall (Quarter.towns)
## Raised by one whenever new journeys get another kind of country; what a lower number means is never changed again
## (RegionPlanInputs.build).
## The lead, 29 December 2026: the wide one with places made of quarters, once it has been ridden on a real card.
const NEW_JOURNEYS := TOWNED
const KEY := "country_rev"
const UNSAID := -2                 # a save that does not carry the number

## The journey being played, NEW_JOURNEYS while none is (the title, New Journey). Read by lists that know no session (DataRoot).
static var _now := NEW_JOURNEYS


## What a journey begun this moment gets.
static func for_new() -> int:
	return _told({"near": GROUNDED, "wide": WIDE, "quarters": QUARTERED, "towns": TOWNED}.get(OS.get_environment("REALM_COUNTRY"), NEW_JOURNEYS))


## The wide country's number?
static func wide(rev: int) -> bool:
	return rev == WIDE or rev >= QUARTERED


## A journey of the first country: planned and searched for places as the game of 24 December did it, whatever the rules have learnt.
static func first(rev: int) -> bool:
	return rev <= NEAR


## What `rev`, a journey's own number, comes to today.
static func of(rev: int) -> bool:
	return _told(rev) >= NEAR


## Whether the journey being played (at the title: the one about to be begun) has the country.
static func on() -> bool:
	return of(_now)


## Post and rail by its line, whole runs only (PostRail), came with number 3. A journey begun before it keeps every fence as it stood:
## the old pieces on their cells, the old runs along Belorgard's trails and yards, and with them the plants that grew clear of those.
static func rails() -> bool:
	return _told(_now) >= GROUNDED


## This journey is the one being played now. Lists read under the other answer are read anew.
static func play(rev: int) -> void:
	var was := on()
	_now = rev
	if on() != was:
		(load("res://core/data_root.gd") as GDScript).call(&"forget_shared")


## The number of the journey being played (at the title: of the one about to be begun).
static func number() -> int:
	return _now


## No journey any more: the title asks for the next one.
static func leave() -> void:
	play(NEW_JOURNEYS)


## The number of a save that was read: its own, else the country's if that journey ever laid one, else the old valley.
static func of_save(said: int, laid: bool) -> int:
	return said if said != UNSAID else (NEAR if laid else NONE)


static func _told(rev: int) -> int:
	match OS.get_environment("REALM_REGION"):
		"1":
			return maxi(rev, NEAR)
		"0":
			return NONE
	return rev
