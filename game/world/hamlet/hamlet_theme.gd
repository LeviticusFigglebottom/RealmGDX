extends RefCounted
## The active theme's hamlet vocabulary for the hamlet planners: which building type ids are a smith's, a
## merchant's, a farm, a workplace; the cottage and spouse role draws; roles that rank up, sit on benches or
## tend the shrine; given-name hints. Read from data/themes/<theme>/structures/hamlet_roles.json through
## ThemeData (docs/prod/theme/AUDIT.md finding 19), so a theme with a `pit_dwelling` or a `knapper_hut` tells the
## planners what those buildings are without a code edit. Lists keep the file's order (seeded picks index them).
## Pure: no RNG, no player state. Preload it (`const _HamletTheme = preload("res://world/hamlet/hamlet_theme.gd")`).

const _ThemeData = preload("res://themes/theme_data.gd")
const REL := "structures/hamlet_roles.json"


static func _section(key: String) -> Dictionary:
	var v: Variant = _ThemeData.table(REL).get(key, {})
	return v if v is Dictionary else {}


## Building type ids (Strings) in `group` (smith, merchant, farm, workplace, workplace_first, notable_home_fallback).
static func building_group(group: String) -> Array:
	var v: Variant = _section("building_groups").get(group, [])
	return v if v is Array else []


static func building_in(group: String, btype: String) -> bool:
	return building_group(group).has(btype)


## Resident roles (StringNames) in `group` (cottage, spouse, rank_up, bench, shrine_keeper).
static func resident_roles(group: String) -> Array:
	var out: Array = []
	var v: Variant = _section("resident_roles").get(group, [])
	if v is Array:
		for r: Variant in v:
			out.append(StringName(String(r)))
	return out


static func role_in(group: String, role: StringName) -> bool:
	return resident_roles(group).has(role)


## Lower-case given-name starts read as female.
static func female_name_hints() -> Array:
	var v: Variant = _ThemeData.table(REL).get("female_name_hints", [])
	return v if v is Array else []


## Work-site kinds a resident of `role` goes to, in order ("barn", "stall", "farm", "craft", "yard"); `fallback`
## when the theme does not list the role.
static func work_order(role: StringName, fallback: Array) -> Array:
	var v: Variant = _section("work_order").get(String(role), null)
	return v if v is Array else fallback


## The building type id of the house of rest the settlement planner gives a settlement ("" when the theme names
## none: then no settlement gets one by rule). structures/hamlet_roles.json "settlement_types" "lodging" (finding 50).
static func settlement_lodging_type() -> String:
	return String(_section("settlement_types").get("lodging", ""))


## A list of building type ids from "settlement_types": homes (a trade that lists none), rich_homes (added to a
## wealthy settlement's homes), poor_drop (removed from a poor one's). A fresh copy, in the file's order.
static func settlement_types(key: String) -> Array:
	var v: Variant = _section("settlement_types").get(key, [])
	return (v as Array).duplicate() if v is Array else []
