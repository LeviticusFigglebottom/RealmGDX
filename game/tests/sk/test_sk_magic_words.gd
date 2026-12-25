extends SceneTree
## Cloud SK magic: every theme that brings its own magic words brings all of them. A theme's file is read whole (DataPacks
## falls back a file at a time, not a key), so a key missing from it would be an empty line on a card.
##   MG1  each theme's magic/walked.json has the default theme's keys, no more and no fewer, and no empty word
##   MG2  each word keeps the same {places} to fill and the same [@keys]
##   MG3  planted: a key taken out, and a {place} taken out, are both seen
## Run: godot --headless --path game --script res://tests/sk/test_sk_magic_words.gd

const REL := "magic/walked.json"
const PLAIN := ["theme", "doc"]

var fails := 0


func _initialize() -> void:
	var home: Dictionary = flat(_read("fantasy"))
	var others: Array = Array(DirAccess.get_directories_at(DataRoot.path("themes"))).filter(func(t: String) -> bool:
		return t != "fantasy" and FileAccess.file_exists(DataRoot.path("themes/%s/%s" % [t, REL])))
	var keys: Array = []
	var marks: Array = []
	for t: String in others:
		var w := flat(_read(t))
		keys.append_array(_keys_off(home, w).map(func(k: String) -> String: return t + ": " + k))
		marks.append_array(_marks_off(home, w).map(func(k: String) -> String: return t + ": " + k))
	_gate("MG1", home.size() > 90 and not others.is_empty() and keys.is_empty(), "every theme has every magic word", "%d words, themes %s, off %s" % [home.size(), others, keys])
	_gate("MG2", marks.is_empty(), "every word keeps its places and its keys", str(marks))
	var short := home.duplicate()
	short.erase("learned")
	var bare := home.duplicate()
	bare["learned"] = "You know it now."
	_gate("MG3", _keys_off(home, short) == ["learned"] and _marks_off(home, bare) == ["learned"], "planted: a lost key and a lost place are seen")
	print("sk_magic_words: 3 checks, %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _read(theme: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("themes/%s/%s" % [theme, REL])))


## {"a.b.c": text} of every word in the file (a list counts as one word: a theme may have more or fewer cries).
static func flat(d: Dictionary, at := "") -> Dictionary:
	var out := {}
	for k: String in d:
		if d[k] is Dictionary:
			out.merge(flat(d[k], at + k + "."))
		elif not (at == "" and k in PLAIN):
			out[at + k] = "" if d[k] is Array and (d[k] as Array).is_empty() else str(d[k])
	return out


static func _keys_off(home: Dictionary, w: Dictionary) -> Array:
	return home.keys().filter(func(k: String) -> bool: return not w.has(k) or String(w[k]) == "") + w.keys().filter(func(k: String) -> bool: return not home.has(k))


static func _marks_off(home: Dictionary, w: Dictionary) -> Array:
	var re := RegEx.create_from_string("\\{[a-z_]+\\}|\\[@[a-z_]+\\]")
	var of := func(s: String) -> Array:
		var got := {}
		for m: RegExMatch in re.search_all(s):
			got[m.get_string()] = true
		var ks := got.keys()
		ks.sort()
		return ks
	return home.keys().filter(func(k: String) -> bool: return w.has(k) and of.call(String(home[k])) != of.call(String(w[k])))
