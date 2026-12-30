class_name HouseholdBook
extends RefCounted
## Whom he has: the one he courts, husband or wife, children, for the page "Companions & Holdings", tab Household. The lane that keeps
## the family (N) hands it over by one static function `household(session, slot) -> Dictionary`; {} until he has courted somebody, and
## then the page does not say that there is such a thing. Only what he could know: a person's habit at this hour, not where they are.
##
##   {people: [{key, name, rel (suitor | spouse | child), age, habit {text, pos, hour}, since_tick, ended_tick (0: it lasts), ended,
##     ill {since_tick, text, sat_today, healer}, burial {tick, place, pos}}], wedding {tick, place, pos}, away_days}

const SOURCES: Array[String] = ["res://scenes/valley/n/valley_household.gd"]
const FN := &"household"
const RELS: Array[String] = ["spouse", "suitor", "child"]

var _scripts: Array[GDScript] = []


func _init(sources: Array[String] = SOURCES) -> void:
	for path: String in sources:
		if not ResourceLoader.exists(path):
			continue
		var s := load(path) as GDScript
		if s != null and HoldingsBook.has_static(s, FN):
			_scripts.append(s)


func read(session: Object, slot: int) -> Dictionary:
	if session == null:
		return {}
	for s: GDScript in _scripts:
		var h := ordered(s.call(FN, session, slot) as Dictionary)
		if not h.is_empty():
			return h
	return {}


## Those who are there first, husband or wife before the one he courts before the children, the eldest first; then those who were.
static func ordered(h: Dictionary) -> Dictionary:
	var people: Array[Dictionary] = []
	for p_v: Variant in h.get("people", []):
		var p := (p_v as Dictionary).duplicate(true)
		if String(p.get("name", "")) != "" and String(p.get("rel", "")) in RELS:
			people.append(p)
	if people.is_empty():
		return {}
	people.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return rank(a) < rank(b))
	return {"people": people, "wedding": h.get("wedding", {}), "away_days": int(h.get("away_days", 0))}


static func rank(p: Dictionary) -> int:
	return ((1 if int(p.get("ended_tick", 0)) > 0 else 0) << 56) + (RELS.find(String(p["rel"])) << 48) + int(p.get("since_tick", 0))


## An illness or a burial that waits for him.
static func presses(p: Dictionary) -> bool:
	return not (p.get("ill", {}) as Dictionary).is_empty() or not (p.get("burial", {}) as Dictionary).is_empty()
