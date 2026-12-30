class_name JourneyWords
extends RefCounted
## The plain words of New Journey's settings (data/config/journey_words.json, docs/cloud/t/KNOBS.md): for every setting
## the page offers one line on what a player will see of it in his journey, and where it is met: walking ("valley"), in
## the realm's history alone ("chronicle"), or only with the wide country ("country"). And the eight settings that stand
## on New Journey's first page. tools/config_reach checks that no offered setting lacks its line and that none read by the
## history alone claims the valley. Stateless apart from the cached file.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DATA_REL := "config/journey_words.json"

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d if d is Dictionary else {}
	return _doc


## Drops the cached file (tests that plant a fault in it, data packs).
static func reload() -> void:
	_doc = {}


## What a player will see of rule `key` ("" for one without a line).
static func line(key: String) -> String:
	var r: Variant = (doc().get("rules", {}) as Dictionary).get(key, {})
	return ScreenWords.row("new_game.rule.%s.line" % key.to_lower(), String((r as Dictionary).get("line", ""))) if r is Dictionary else ""


## What the page calls rule `key` ("" for one named elsewhere, or not at all).
static func rule_name(key: String) -> String:
	var r: Variant = (doc().get("rules", {}) as Dictionary).get(key, {})
	return ScreenWords.row("new_game.rule.%s.name" % key.to_lower(), String((r as Dictionary).get("name", ""))) if r is Dictionary else ""


## The heading a group of rules stands under: {name, line}, {} for one without.
static func subject(group: String) -> Dictionary:
	var v: Variant = (doc().get("subjects", {}) as Dictionary).get(group, {})
	return v if v is Dictionary else {}


## Where the rule is met, in words for the page ("" for one met walking: its line says how).
static func where(key: String) -> String:
	var r: Variant = (doc().get("rules", {}) as Dictionary).get(key, {})
	var seen := String((r as Dictionary).get("seen", "")) if r is Dictionary else ""
	return ScreenWords.row("new_game.where." + seen, String((doc().get("where", {}) as Dictionary).get(seen, "")))


## The whole line beside a rule: where it is met, when that is not the valley, then what it does.
static func page_line(key: String) -> String:
	var l := line(key)
	var w := where(key)
	return l if w == "" or l == "" else "%s %s" % [w, l]


## The settings of the first page, in order: [{key, name, choices: [{value, text}]}]; the line beside
## each is its own (`line`).
static func first_page() -> Array:
	var v: Variant = doc().get("first_page", [])
	return v if v is Array else []


## The words over the first page: its title, and the line under it.
static func first_title() -> String:
	return ScreenWords.row("new_game.first.title", String(doc().get("first_page_title", "")))


static func first_under() -> String:
	return ScreenWords.row("new_game.first.under", String(doc().get("first_page_under", "")))


static func first_name(r: Dictionary) -> String:
	return ScreenWords.row("new_game.first.%s.name" % String(r["key"]).to_lower(), String(r["name"]))


static func first_choice(r: Dictionary, i: int) -> String:
	return ScreenWords.row("new_game.first.%s.choice%d" % [String(r["key"]).to_lower(), i], String((r["choices"][i] as Dictionary)["text"]))


static func first_keys() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in first_page():
		out.append(String(r["key"]))
	return out
