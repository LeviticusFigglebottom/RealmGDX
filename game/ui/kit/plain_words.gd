extends RefCounted
## The last hand over a line before a player reads it on a card: the simulations' shorthand is put into words
## ("Dur 64%" -> "64% sound", "UNLIT" -> "unlit", the ledger's "cp" -> the money's name), and what there is none of is left out
## ("0 Parries · 0 Ripostes"). Meaning is never added; a line that says nothing comes back empty.
## Stateless, English UI text only (a translated table brings its own words); no player singletons.

const ScreenWords := preload("res://ui/kit/screen_words.gd")

const SWAPS := [
	["\\b(\\d[\\d,]*) ?cp\\b", "$1 {money}"], ["\\bcp\\b", "{money}"],
	["\\bStam\\b", "Stamina"], ["\\bDur (\\d+)%", "$1% sound"],
	["\\s*\\[[^\\]]{1,24}\\]", ""], [" & ", " and "], ["\\+0(?:\\.0)?(?:%|°C)? [A-Z]\\w+", ""],
]

static var _res: Array = []


static func line(text: String) -> String:
	if _res.is_empty():
		for sw: Array in SWAPS:
			_res.append([RegEx.create_from_string(String(sw[0])), String(sw[1]).replace("{money}", ScreenWords.w("screen.words.money"))])
	var t := text
	for r: Array in _res:
		t = (r[0] as RegEx).sub(t, String(r[1]), true)
	var words := t.split(" ")
	for i in words.size():
		var w := words[i]
		if w.length() >= 4 and w == w.to_upper() and w != w.to_lower() and not w.contains("·"):
			words[i] = w.to_lower()
	return " ".join(words).strip_edges()


## A fact's value: each part of "a · b · c" in plain words, the empty parts and the noughts left out.
static func fact(text: String) -> String:
	var kept := PackedStringArray()
	for part: String in text.split(" · ", false):
		var p := line(part)
		if p == "" or p == "0" or p.begins_with("0 ") or p.ends_with(": 0") or p.ends_with(" 0") or p.ends_with(" x0"):
			continue
		kept.append(p)
	return ", ".join(kept)
