class_name ThemeWording
extends Translation
## The active theme's names and nouns over the words the game draws (generic; no theme is named here).
##
## Some words reach the screen from records a theme cannot re-write: the Chronicle's names for towns and offices, the
## goods and places a simulation prints. The records, saves and digests keep them. While a theme that ships
## `words/terms.json` is active, every Control and Label3D that draws text shows the theme's word instead, the way
## scenes/valley/town_name.gd shows the home town under its own name. Only names and single nouns belong here: a
## sentence is a theme's own (ThemeData.word, `words/ui.json`, the theme's documents), so that what is said stays true
## and its grammar holds. `overlaid` keeps every different text that needed the overlay: the list of what is still
## owed (docs/cloud/t/REACH_THEME.md), counted by test_camp_e2e.
##
##   words/terms.json  {"names": [{"id", "from", "to"}], "nouns": [{"id", "from", "to"}]}
##       names match as written (and in capitals), nouns as whole words in any case, keeping the case they had.
##       `from` may be a list. `to` "" takes the word out.
##   words/ui.json     {"strings": {"<key of ui/strings/en_ui.json>": text}}: whole interface sentences of the theme.
##   people/names.json `settlements`: the names the theme gives the valley's settlements, in roster order (bind_places).
## The default theme holds none of this: nothing is installed and every text is drawn as it was.

const PlayerWordsT := preload("res://ui/kit/player_words.gd")
const TERMS := "words/terms.json"
const UI := "words/ui.json"
const CACHE_MAX := 4096

static var _held: Translation = null
static var _theme := ""
static var _re: RegEx = null
static var _to: Dictionary = {}          # text as matched (lower case for nouns) -> what the theme says
static var _exact: Dictionary = {}       # names as written -> what the theme says
static var _places: Dictionary = {}      # recorded settlement name -> the theme's
static var _ui: Dictionary = {}
static var _cache: Dictionary = {}
static var overlaid: Dictionary = {}     # source text -> the text drawn


## ThemeData.set_active's hook: installs or lifts the overlay for `theme_id`.
static func follow(theme_id: String) -> void:
	if theme_id == _theme:
		return
	forget()
	_theme = theme_id
	if theme_id == ThemeData.DEFAULT_ID:
		return
	_ui = (_doc(UI).get("strings", {}) as Dictionary)
	_read_terms(_doc(TERMS))
	_read_months()
	if _re != null:
		_held = new()
		_held.locale = TranslationServer.get_locale()
		TranslationServer.add_translation(_held)


## Lets everything go (a pack was turned on or off, the theme changed); `follow` reads it again.
static func forget() -> void:
	if _held != null:
		TranslationServer.remove_translation(_held)
	_held = null
	_theme = ""
	_re = null
	_to = {}
	_exact = {}
	_places = {}
	_ui = {}
	_cache = {}
	overlaid = {}


static func active() -> bool:
	return _held != null


static func _doc(sub: String) -> Dictionary:
	var v: Variant = DataRoot.load_json(ThemeData.rel(sub)) if DataPacks.file_exists(DataRoot.path(ThemeData.rel(sub))) else null
	return v if v is Dictionary else {}


static func _froms(row: Dictionary) -> Array:
	var f: Variant = row.get("from", "")
	return f if f is Array else [f]


static func _read_terms(doc: Dictionary) -> void:
	for row: Variant in doc.get("names", []):
		for f: Variant in _froms(row as Dictionary):
			if String(f) != "":
				_exact[String(f)] = String((row as Dictionary).get("to", ""))
				_exact[String(f).to_upper()] = String((row as Dictionary).get("to", "")).to_upper()
	for row: Variant in doc.get("nouns", []):
		for f: Variant in _froms(row as Dictionary):
			if String(f) != "":
				_to[String(f).to_lower()] = String((row as Dictionary).get("to", ""))
	_compile()


## The months of the default theme's year, which some pages still print, in this theme's own (chronicle/calendar.json).
static func _read_months() -> void:
	var was: Variant = DataRoot.load_json(ThemeData.rel("chronicle/calendar.json", ThemeData.DEFAULT_ID))
	var own: Array = _doc("chronicle/calendar.json").get("months", [])
	if was is Dictionary and _held == null and not own.is_empty():
		var old: Array = (was as Dictionary).get("months", [])
		for i in mini(old.size(), own.size()):
			_exact[String(old[i])] = String(own[i])
		_compile()


static func _compile() -> void:
	var names: Array = _exact.keys() + _places.keys()
	var nouns: Array = _to.keys()
	var longer := func(a: String, b: String) -> bool: return a.length() > b.length() if a.length() != b.length() else a < b
	names.sort_custom(longer)
	nouns.sort_custom(longer)
	var parts := PackedStringArray()
	if not names.is_empty():
		parts.append("(?<![A-Za-z])(?:%s)(?![a-z])" % "|".join(PackedStringArray(names.map(_escape))))
	if not nouns.is_empty():
		parts.append("(?i:\\b(?:%s)\\b)" % "|".join(PackedStringArray(nouns.map(_escape))))
	_re = RegEx.create_from_string("|".join(parts)) if not parts.is_empty() else null
	_cache = {}


static func _escape(s: String) -> String:
	var out := ""
	for ch: String in s:
		out += ("\\" + ch) if "\\^$.|?*+()[]{}/".contains(ch) else ch
	return out


## The names the theme gives the settlements the player can hear of (LivingValley, once the session is up).
static func bind_places(session: Object) -> void:
	if _held == null or session == null or session.get(&"valley_map") == null:
		return
	var want: Array = (_doc("people/names.json").get("settlements", []) as Array)
	if want.is_empty():
		return
	_places = {}
	_bind_hero(session)
	var i := 0
	var hub := int((session.get(&"valley_map") as Object).call(&"hub_settlement_id"))
	var ch: Variant = session.get(&"chronicle")
	var all: Array = (ch as Object).call(&"get_settlements") if ch is Object else []
	for st: Dictionary in all:
		var nm := String(st.get("name", ""))
		if nm == "" or int(st.get("id", 0)) == hub or _exact.has(nm):
			continue
		# More towns than names: the later ones share, told apart by which side of the ridge they are on.
		_places[nm] = String(want[i % want.size()])
		i += 1
	_compile()


## A hero the game named itself (New Journey's own pools of names) gets a name of this theme's people; a name the
## player wrote stays his.
static func _bind_hero(session: Object) -> void:
	var j: Variant = session.get(&"journey")
	var nm := ""
	for k: Array in [["creator", "name"], ["background", "character_name"]]:
		if nm == "" and j is Dictionary and (j as Dictionary).get(k[0]) is Dictionary:
			nm = String(((j as Dictionary)[k[0]] as Dictionary).get(k[1], "")).strip_edges()
	for style: Variant in M6SpawnPicker.CULTURE_NAMES_BY_STYLE:
		var pool: Dictionary = M6SpawnPicker.CULTURE_NAMES_BY_STYLE[style]
		var first := nm.get_slice(" ", 0)
		if not (first in (pool["given"] as Array)) or not (nm.trim_prefix(first).strip_edges() in (pool["bynames"] as Array)):
			continue
		var seed := int(session.get(&"world_seed"))
		var given := HamletPeople.generate("", "given_m" if (pool["given"] as Array).find(first) % 2 == 0 else "given_f", seed, 1)
		_places[nm] = "%s %s" % [given, HamletPeople.generate("", "family", seed, 1)]
		_places[first] = given
		return


## `s` in the theme's words; `s` itself when the theme says nothing about it.
static func over(s: String) -> String:
	if _re == null or s.length() < 2:
		return s
	if _cache.has(s):
		return String(_cache[s])
	var out := ""
	var at := 0
	for m: RegExMatch in _re.search_all(s):
		var w := m.get_string()
		out += s.substr(at, m.get_start() - at) + _word_for(w)
		at = m.get_end()
	out = s if at == 0 else out + s.substr(at)
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	_cache[s] = out
	if out != s:
		overlaid[s] = out
	return out


static func _word_for(w: String) -> String:
	if _exact.has(w):
		return String(_exact[w])
	if _places.has(w):
		return String(_places[w])
	var t := String(_to.get(w.to_lower(), w))
	if w.length() > 1 and w == w.to_upper():
		return t.to_upper()
	if w.left(1) != w.left(1).to_lower():
		return t.left(1).to_upper() + t.substr(1)
	return t


## The theme's own sentence for an interface string key ("" when it has none): UiStrings asks first.
static func ui(key: String) -> String:
	return String(_ui.get(key, "")) if not _ui.is_empty() else ""


func _get_message(src: StringName, _context: StringName) -> StringName:
	var s := String(src)
	# The server takes the first translation that answers: the home town's name and the names of our own world are put
	# right here too (town_name.gd and our_world_names.gd pass theirs through `over` in turn).
	var t := s
	var town: Variant = (load("res://scenes/valley/town_name.gd") as GDScript).get(&"held_recorded")
	if town is String and String(town) != "" and t.contains(String(town)):
		t = t.replace(String(town), ValleyMap.HOME_NAME)
	t = over(PlayerWordsT.our_names(t))
	return StringName(t) if t != s else &""
