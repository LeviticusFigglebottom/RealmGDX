extends Translation
## The Chronicle writes the home town under its own recorded name, in quests, rumours, notices, annals and makers'
## marks alike. While one of these is held, every Control that draws text shows that name as ValleyMap.HOME_NAME; the
## texts themselves, the saves and the digests keep the record. The valley holds one for its home town, and the New
## Journey page one for the town it offers first.

const PlayerWordsT := preload("res://ui/kit/player_words.gd")

var recorded := ""
static var held_recorded := ""      # the recorded name now shown as the home town ("" none): ui/kit/our_world_names.gd reads it


## Lets go of `held` (or null) and returns the one for `recorded_name`; null when there is nothing to tell differently.
static func swap(held: Translation, recorded_name: String) -> Translation:
	var zzt := Time.get_ticks_usec()
	if held != null and String(held.get("recorded")) == recorded_name:
		return held
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:17")
	if held != null:
		TranslationServer.remove_translation(held)
		held_recorded = ""
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:20")
	if recorded_name.strip_edges() == "" or recorded_name == ValleyMap.HOME_NAME:
		return null
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:22")
	var t := new()
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:23")
	t.recorded = recorded_name
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:24")
	t.locale = TranslationServer.get_locale()
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:25")
	TranslationServer.add_translation(t)
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:26")
	held_recorded = recorded_name
	zzt = LoadTrace.zz(zzt, "town_name.gd swap:27")
	return t


func _get_message(src: StringName, _context: StringName) -> StringName:
	var zzt := Time.get_ticks_usec()
	var s := String(src)
	zzt = LoadTrace.zz(zzt, "town_name.gd _get_message:32")
	if not s.contains(recorded):
		return &""
	# The server takes the first translation that answers: names of our own world are put right here too.
	zzt = LoadTrace.zz(zzt, "town_name.gd _get_message:35")
	return StringName(ThemeWording.over(PlayerWordsT.our_names(s.replace(recorded, ValleyMap.HOME_NAME))))
