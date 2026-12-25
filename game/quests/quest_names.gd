extends RefCounted
## Stand-in names the quest planners draw (meeting houses, rivals, given names), read from the active theme's
## `data/themes/<theme>/quests/names.json` through ThemeData (docs/prod/theme/AUDIT.md finding 25).
## Order is the file's order: callers pick by seeded index, so fantasy output is unchanged.
## Preload it (`const _QuestNames = preload("res://quests/quest_names.gd")`); no RNG, no player state.

const _ThemeData = preload("res://themes/theme_data.gd")
const REL := "quests/names.json"

static func _doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _ThemeData.table(REL)


static func _list(key: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _doc().get(key, [])
	zzt = LoadTrace.zz(zzt, "quest_names.gd _list:16")
	return v if v is Array else []


## "The Hearth & Barrel"-style names of the place folk gather to drink and talk (QuestDirector).
static func meeting_house_names() -> Array:
	var zzt := Time.get_ticks_usec()
	return _list("meeting_house_names")


## The same without the article (M5BeatEngine).
static func meeting_house_names_bare() -> Array:
	var zzt := Time.get_ticks_usec()
	return _list("meeting_house_names_bare")


static func rival_names() -> Array:
	var zzt := Time.get_ticks_usec()
	return _list("rival_names")


static func male_given_names() -> Array:
	var zzt := Time.get_ticks_usec()
	return _list("male_given_names")


static func female_given_names() -> Array:
	var zzt := Time.get_ticks_usec()
	return _list("female_given_names")


static func clear_cache() -> void:
	var zzt := Time.get_ticks_usec()
	_ThemeData.clear_cache()
