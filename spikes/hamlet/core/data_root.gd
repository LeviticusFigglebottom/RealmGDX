extends RefCounted
## Where the design data (data/config, data/cultures, data/biomes, data/combat, ...) is read from.
## Delegates to HamletDataRoot so CombatData, MatterRegistry, PeopleData, SiteSource, CottageGrammar,
## and CultureDress all share one portable resolution order (REALM_DATA_DIR -> <exe>/data -> ../../data -> res://data).
## Used by CombatData, MatterRegistry and PeopleData (preload this file; it has no class_name).

const HamletData := preload("res://core/hamlet_data_root.gd")


static func reset(override_dir := "") -> void:
	HamletData.reset(override_dir)


static func dir() -> String:
	return HamletData.dir()


static func missing_error() -> String:
	return HamletData.missing_error()
