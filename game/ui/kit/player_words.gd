extends RefCounted
## How the game names a player to that player (prod-ui). The simulations join each player under an internal handle
## ("Slot_0", "Player Slot 0", "Sir Slot_0"); that handle is data and stays as it is. Every page that shows a name
## passes it through `name_for` / `humanize`, which give the hero's own name (from the journey's background or the
## creator), or a player-worded fallback when the journey has none.
## Keyed by player_slot (no player singletons); preload it, no class_name.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const FALLBACK := "words.traveller"

static var _names: Dictionary = {}   # player_slot -> hero name
static var _world_names: Array = []  # [[a name of our own world, what the game's world says], ...]


## The journey names this slot's hero (living_valley, on binding the HUD). An empty name forgets it.
static func set_hero_name(slot: int, hero_name: String) -> void:
	var n := hero_name.strip_edges()
	if n == "":
		_names.erase(slot)
	else:
		_names[slot] = n


static func hero_name(slot: int) -> String:
	return String(_names.get(slot, ""))


## True for an internal handle ("Slot_0", "Slot 0", "Player Slot 0", "player_slot_0").
static func is_internal(raw: String) -> bool:
	var r := raw.strip_edges()
	var m := _handle_re().search(r)
	return m != null and m.get_string() == r


## The name to show for `slot`: `raw` when it is a real name, else the hero's name, else "Traveller".
static func name_for(slot: int, raw: String = "") -> String:
	var r := raw.strip_edges()
	if r != "" and not is_internal(r):
		return r
	var n := hero_name(slot)
	return n if n != "" else ScreenWords.w(FALLBACK)


## Replaces every internal handle inside a line of text with the player's name ("By Slot_0 · Belorgard" ->
## "By Wynn Ashby · Belorgard").
static func humanize(text: String, slot: int) -> String:
	var re := _handle_re()
	var out := text
	var m := re.search(out)
	var guard := 0
	while m != null and guard < 16:
		var who := name_for(slot)
		var hs := m.get_string(2)
		if hs != "":
			who = name_for(int(hs))
		out = out.substr(0, m.get_start()) + who + out.substr(m.get_end())
		m = re.search(out, m.get_start() + who.length())
		guard += 1
	return out


## The crafts' and trades' records still carry names of our own world (a glassmakers' island, a northern sea, an
## alpine town); the game's world has its own. `names` in data/ui/codex_words.json lists each with what is said
## instead. Every page that shows such a line (the codex, the notices, the journal) passes it through here; the
## records themselves stay as they are. A name in capitals is answered in capitals.
static func our_names(text: String) -> String:
	if _world_names.is_empty():
		var raw: Variant = DataRoot.load_json("ui/codex_words.json")
		var list: Variant = (raw as Dictionary).get("names", []) if raw is Dictionary else []
		for n: Variant in (list as Array):
			_world_names.append([String(n[0]), String(n[1])])
			if String(n[0]).to_upper() != String(n[0]):
				_world_names.append([String(n[0]).to_upper(), String(n[1]).to_upper()])
		if _world_names.is_empty():
			_world_names.append(["", ""])
	for n: Array in _world_names:
		if n[0] != "" and text.contains(n[0]):
			text = text.replace(n[0], n[1])
	if text.contains("Traveller "):  # "Traveller 0": the handle a simulation joins a player under when it is told no name
		for m: RegExMatch in _joined_re().search_all(text):
			text = text.replace(m.get_string(), name_for(int(m.get_string(1))))
	return VoiceWords.say(text)      # and every sum in the money's one name


## A Chronicle date ("Y5 M07 D17") as people say it: "17 Ciderfall, Year 5". Anything else is given back as it came.
static func date_words(raw: String) -> String:
	var re := RegEx.create_from_string("^\\s*[yY]\\s*(\\d+)\\s*[mM]\\s*(\\d+)(?:\\s*[dD]\\s*(\\d+))?")
	var m := re.search(raw)
	if m == null:
		return raw
	var month := String(ChronicleFormat.month_names()[clampi(int(m.get_string(2)) - 1, 0, 11)])
	return ScreenWords.w("words.year", {"m": ("%d " % int(m.get_string(3))) if m.get_string(3) != "" else "", "month": month, "m2": int(m.get_string(1))})


## Every Chronicle date inside a line, said as people say it ("Y5 M06 — The war ends" -> "Ciderfall, Year 5 — The war ends").
static func dated(line: String) -> String:
	if _date_re == null:
		_date_re = RegEx.create_from_string("\\b[yY] ?(\\d+) [mM](\\d{2})(?: [dD](\\d{2}))?\\b")
	var out := ""
	var at := 0
	for m: RegExMatch in _date_re.search_all(line):
		out += line.substr(at, m.get_start() - at) + date_words(m.get_string())
		at = m.get_end()
	out += line.substr(at)
	return out


## A day the realm counts from its founding, as people name it: "17 Ciderfall"; `with_year` adds ", Year 82" (a day more than some
## weeks off, or in a year past). The raw count reads "day 28807" in a world with a long history.
static func day_words(day: int, with_year := false) -> String:
	var w := date_words(ChronicleFormat.format_tick_short(maxi(0, day) * 1440))
	return w if with_year else w.get_slice(",", 0)


static var _date_re: RegEx = null
static var _re: RegEx = null
static var _joined: RegEx = null


static func _joined_re() -> RegEx:
	if _joined == null:
		_joined = RegEx.create_from_string("\\bTraveller (\\d+)\\b")
	return _joined


static func _handle_re() -> RegEx:
	if _re == null:
		_re = RegEx.new()
		_re.compile("(?i)\\b(sir\\s+)?(?:player[ _]?)?slot[ _]?(\\d+)\\b")
	return _re
