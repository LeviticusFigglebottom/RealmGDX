extends RefCounted
## How the game names a player to that player (prod-ui). The simulations join each player under an internal handle
## ("Slot_0", "Player Slot 0", "Sir Slot_0"); that handle is data and stays as it is. Every page that shows a name
## passes it through `name_for` / `humanize`, which give the hero's own name (from the journey's background or the
## creator), or a player-worded fallback when the journey has none.
## Keyed by player_slot (no player singletons); preload it, no class_name.

const FALLBACK := "Traveller"

static var _names: Dictionary = {}   # player_slot -> hero name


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
	return n if n != "" else FALLBACK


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


static var _re: RegEx = null


static func _handle_re() -> RegEx:
	if _re == null:
		_re = RegEx.new()
		_re.compile("(?i)\\b(sir\\s+)?(?:player[ _]?)?slot[ _]?(\\d+)\\b")
	return _re
