extends Translation
## Names of our own world at the display layer (first-look, round six). The crafts' and trades' sims still write
## "Murano Wharf", "Baltic Strand-Right Crown", "Aosta Foothill Gate" or "Como Silk Staple" into their notices,
## panels, market rows and map labels; their records, saves and digests keep them. While this is installed, every
## Control that draws text shows the game's own names instead (PlayerWords.our_names, the table `names` in
## data/ui/codex_words.json), the way scenes/valley/town_name.gd shows the home town. Installed once for the whole
## run by `ensure()` (the title menu and the world HUD call it); it answers nothing for a line without such a name.

const PlayerWordsT := preload("res://ui/kit/player_words.gd")
const TownNameT := preload("res://scenes/valley/town_name.gd")

static var _held: Translation = null      # op_lint: static ok, the main thread's: a worker's ensure() is another script's
static var _quick: RegEx = null


static func ensure() -> void:
	if is_instance_valid(_held) and _held.locale == TranslationServer.get_locale():
		return
	if is_instance_valid(_held):
		TranslationServer.remove_translation(_held)
	_held = new()
	_held.locale = TranslationServer.get_locale()
	TranslationServer.add_translation(_held)


static func installed() -> bool:
	return _held != null


## One pass over the whole table is a regex search: most lines a HUD draws name nothing of our world.
static func _names_re() -> RegEx:
	if _quick == null:
		var alts := PackedStringArray()
		var raw: Variant = DataRoot.load_json("ui/codex_words.json")
		for n: Variant in ((raw as Dictionary).get("names", []) if raw is Dictionary else []) as Array:
			var w := String(n[0]).strip_edges()
			if w != "":
				alts.append(_escape(w))
				alts.append(_escape(w.to_upper()))
		_quick = RegEx.create_from_string("(?:" + "|".join(alts) + ")" if not alts.is_empty() else "(?!)")
	return _quick


static func _escape(s: String) -> String:
	var out := ""
	for c in s:
		out += ("\\" + c) if "\\^$.|?*+()[]{}/".contains(c) else c
	return out


func _get_message(src: StringName, _context: StringName) -> StringName:
	var s := String(src)
	if s.length() < 4 or _names_re().search(s) == null:
		return &""
	# The server takes the first translation that answers: the home town's name is put right here too.
	var town: Variant = TownNameT.held_recorded
	if town is String and String(town) != "" and s.contains(String(town)):
		s = s.replace(String(town), ValleyMap.HOME_NAME)
	return StringName(ThemeWording.over(PlayerWordsT.our_names(s)))

