class_name JourneyExperiences
extends RefCounted
## docs/VISION.md P2: the ways to begin a journey (data/config/experiences.json). An experience sets the road the
## opening takes ("guided": The Road In, ending with your own mare; "sandbox": set aside from the start), optionally
## the world preset, and optionally whose life the player takes over where they begin (a standing group:
## the highest-standing resident of that group, SpawnPicker.takeover_candidates order). Pure data and lookups; the
## New Journey menu applies it and the valley reads `road` from the journey (ValleyOrientation).

const DATA_REL := "config/experiences.json"

static var _cache: Dictionary = {}


static func data() -> Dictionary:
	if _cache.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_cache = v as Dictionary if v is Dictionary else {"experiences": [], "default": "", "takeover_groups": {}}
	return _cache


static func all() -> Array:
	return (data().get("experiences", []) as Array).duplicate(true)


## Tests only: every way is offered, whatever the country is. The merchant's own suites (his stalls, his forge, his one
## ledger) walk the valley without the country, which no player can begin as a merchant.
static var offer_all := false


## The ways New Journey offers: one that `needs_country` (a merchant lives by the roads to other towns) is left out while
## the country round Belorgard is off, and is back by itself when it is on. find() still knows it, for journeys begun so.
static func offered(country_on: bool) -> Array:
	return all().filter(func(e: Variant) -> bool:
		return e is Dictionary and (country_on or offer_all or not bool((e as Dictionary).get("needs_country", false))))


static func default_id() -> String:
	return String(data().get("default", ""))


static func find(id: String) -> Dictionary:
	for e: Variant in data().get("experiences", []):
		if e is Dictionary and String((e as Dictionary).get("id", "")) == id:
			return (e as Dictionary).duplicate(true)
	return {}


## The person an experience takes over among `candidates` (SpawnPicker.takeover_everyone: highest standing first): the first
## whose role is in the experience's group, in the group's own order. Where the group has `takeover_ages` it is somebody in the
## strength of their years: the list puts the oldest first, and a merchant's life began at seventy. 0 when it takes over nobody
## or nobody fits.
static func takeover_pick(exp: Dictionary, candidates: Array) -> int:
	var group := String(exp.get("takeover", ""))
	if group == "":
		return 0
	var roles: Array = (data().get("takeover_groups", {}) as Dictionary).get(group, [])
	var ages: Dictionary = {} if planted_oldest else (data().get("takeover_ages", {}) as Dictionary).get(group, {})
	for in_years: bool in ([true, false] if not ages.is_empty() else [false]):
		for role: Variant in roles:
			var best: Dictionary = {}
			for c: Variant in candidates:
				if not c is Dictionary or String((c as Dictionary).get("role", "")) != String(role):
					continue
				var age := int((c as Dictionary).get("age", 0))
				if in_years and (age < int(ages["least"]) or age > int(ages["most"])):
					continue
				if best.is_empty() or (not ages.is_empty() and absi(age - int(ages["best"])) < absi(int(best["age"]) - int(ages["best"]))):
					best = {"id": int((c as Dictionary).get("id", 0)), "age": age}
			if not best.is_empty():
				return int(best["id"])
	return 0


## Tests only: the first of the list whatever their years, as it was.
static var planted_oldest := false
