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
	if held != null and String(held.get("recorded")) == recorded_name:
		return held
	if held != null:
		TranslationServer.remove_translation(held)
		held_recorded = ""
	if recorded_name.strip_edges() == "" or recorded_name == ValleyMap.HOME_NAME:
		return null
	var t := new()
	t.recorded = recorded_name
	t.locale = TranslationServer.get_locale()
	TranslationServer.add_translation(t)
	held_recorded = recorded_name
	return t


func _get_message(src: StringName, _context: StringName) -> StringName:
	var s := String(src)
	if not s.contains(recorded):
		return &""
	# The server takes the first translation that answers: names of our own world are put right here too.
	return StringName(ThemeWording.over(PlayerWordsT.our_names(s.replace(recorded, ValleyMap.HOME_NAME))))
