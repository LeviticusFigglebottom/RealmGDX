class_name VoiceWords
extends RefCounted
## The game's one way to say money and counts (docs/cloud/x/VOICE.md).
##
## Money has one word in each theme, read from the theme's lexicon (`currency.major`: singular, plural), so code never
## spells it: VoiceWords.money(12) -> "12 coppers", money(1) -> "1 copper", money(0) -> "no coppers". Counts are
## spelled out with the right plural instead of "(s)": VoiceWords.count(3, "day") -> "3 days".

const _FALLBACK := ["unit", "units"]

static var _unit: Array = []
static var _for_theme := "-"


static func _units() -> Array:
	var tid := DataPacks.active_theme()
	if _unit.is_empty() or tid != _for_theme:
		_for_theme = tid
		var pair: Variant = []
		var manifest: Variant = DataPacks.theme_json("theme.json")   # a barter theme names its unit good here
		var cur: Dictionary = (manifest.get("currency", {}) as Dictionary) if manifest is Dictionary else {}
		if cur.has("unit_singular") and cur.has("unit_plural"):
			pair = [String(cur.unit_singular), String(cur.unit_plural)]
		else:
			var lex: Variant = DataPacks.theme_json("dialogue/lexicon.json")
			pair = (lex.get("currency", {}) as Dictionary).get("major", []) if lex is Dictionary else []
		_unit = pair if pair is Array and (pair as Array).size() >= 2 else _FALLBACK
	return _unit


## The money word alone: unit(1) "copper", unit(5) "coppers".
static func unit(n: int = 2) -> String:
	var u := _units()
	return String(u[0]) if absi(n) == 1 else String(u[1])


## A sum of money in words: "12 coppers", "1 copper", "no coppers".
static func money(n: int) -> String:
	if n == 0:
		return "no %s" % unit(2)
	return "%d %s" % [n, unit(n)]


## A count with its noun: count(1, "day") "1 day", count(3, "day") "3 days", count(2, "loaf", "loaves") "2 loaves".
static func count(n: int, one: String, many: String = "") -> String:
	return "%d %s" % [n, one if absi(n) == 1 else (many if many != "" else one + "s")]


static var _fill_rx: RegEx = null


## A data template filled with `args` as String.format does, plus counted words: "{price|money}" says the sum
## (money), "{days|day}" a count with its noun (count), "{n|man|men}" with an irregular plural. Used by the word
## tables the valley reads (manor, court, road, council...), so a template never builds a plural with "(s)".
static func fill(template: String, args: Dictionary = {}) -> String:
	var out := template
	if out.contains("|"):
		if _fill_rx == null:
			_fill_rx = RegEx.create_from_string("\\{(\\w+)\\|([^|{}]+)(?:\\|([^|{}]+))?\\}")
		for m: RegExMatch in _fill_rx.search_all(template):
			var key := m.get_string(1)
			if not args.has(key):
				continue
			var v: Variant = args[key]
			if not (v is int or v is float or String(v).is_valid_int()):
				out = out.replace(m.get_string(), "{%s}" % key)   # not a number: said as given
				continue
			var n := int(v)
			var noun := m.get_string(2)
			out = out.replace(m.get_string(), money(n) if noun == "money" else count(n, noun, m.get_string(3)))
	return out.format(args)
