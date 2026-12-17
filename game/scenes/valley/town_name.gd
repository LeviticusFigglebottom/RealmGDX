extends Translation
## The Chronicle writes the home town under its own recorded name, in quests, rumours, notices, annals and makers'
## marks alike. While one of these is held, every Control that draws text shows that name as ValleyMap.HOME_NAME; the
## texts themselves, the saves and the digests keep the record. The valley holds one for its home town, and the New
## Journey page one for the town it offers first.

var recorded := ""


## Lets go of `held` (or null) and returns the one for `recorded_name`; null when there is nothing to tell differently.
static func swap(held: Translation, recorded_name: String) -> Translation:
	if held != null and String(held.get("recorded")) == recorded_name:
		return held
	if held != null:
		TranslationServer.remove_translation(held)
	if recorded_name.strip_edges() == "" or recorded_name == ValleyMap.HOME_NAME:
		return null
	var t := new()
	t.recorded = recorded_name
	t.locale = TranslationServer.get_locale()
	TranslationServer.add_translation(t)
	return t


func _get_message(src: StringName, _context: StringName) -> StringName:
	var s := String(src)
	return StringName(s.replace(recorded, ValleyMap.HOME_NAME)) if s.contains(recorded) else &""
