extends RefCounted
## The words that belong to the default theme's town, read from the default theme's data (not a hand list): the names of
## its people and their trades' titles, its houses and landmarks, its building types, its coin, its peoples, their gods and feasts, and
## the words the second theme's own manifest forbids. A name the second theme also uses in its own data is not one.
## Not a test: preload it.

## The words for coin: never the second theme's.
const COIN: Array[String] = ["coin", "coins", "copper", "coppers", "silver", "purse", "money", "crowns", "penny", "pennies", "pence", "shilling", "shillings", "coinage", "wages"]

var terms: Array[String] = []
var _re: RegEx = null


func _init(theme_id: String) -> void:
	var out := {}
	var cast: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://people/data/valley_cast.json"))
	for p: Dictionary in (cast as Dictionary).get("people", []):
		out[String(p.get("name", ""))] = true
		for w: String in String(p.get("name", "")).split(" ", false):
			if w.length() > 3 and w not in ["Sister", "Captain", "Clerk", "Broker", "Factor", "Matron", "Mistress", "Sergeant"]:
				out[w] = true
	for p: Variant in (cast as Dictionary).get("places", []):
		if p is Dictionary:
			out[String((p as Dictionary).get("name", ""))] = true
	var res: Dictionary = DataRoot.load_core_json("ai/belorgard_residents.json")
	for r: Dictionary in res.get("residents", []):
		if String(r.get("speaker", "")) != "":
			out[String(r["speaker"])] = true
		for n: Variant in r.get("name_pool", []):
			if String(n).contains(" "):
				out[String(n)] = true
	for n: String in ValleyLandscapeBuilder.SITE_NAMES.values():
		out[n.replace("_", " ")] = true
	out[ValleyMap.HOME_NAME] = true
	var dd := "themes/%s/" % ThemeData.DEFAULT_ID
	var types: Variant = DataRoot.load_core_json(dd + "structures/types.json")
	if types is Dictionary:
		for k: Variant in ((types as Dictionary).get("types", {}) as Dictionary):
			var row: Variant = types["types"][k]
			if row is Dictionary:
				out[String((row as Dictionary).get("name", ""))] = true
	var lex: Variant = DataRoot.load_core_json(dd + "dialogue/lexicon.json")
	if lex is Dictionary:
		var cur: Dictionary = (lex as Dictionary).get("currency", {})
		for k: String in ["major", "minor", "slang"]:
			for w: Variant in cur.get(k, []):
				out[String(w)] = true
	var cal: Variant = DataRoot.load_core_json(dd + "chronicle/calendar.json")
	for m: Variant in ((cal as Dictionary).get("months", []) if cal is Dictionary else []):
		out[String(m)] = true
	# Its peoples, their gods and feasts, and the small days of its towns.
	for f: String in DirAccess.get_files_at(DataRoot.path(dd + "cultures")):
		var cu: Variant = DataRoot.load_core_json(dd + "cultures/" + f) if f.ends_with(".json") else null
		if not (cu is Dictionary):
			continue
		var called: Array = [((cu as Dictionary).get("display", {}) as Dictionary).get("name", "")]
		for group: String in ["holidays", "deities"]:
			for row: Variant in ((cu as Dictionary).get(group, {}) as Dictionary).values() if (cu as Dictionary).get(group) is Dictionary else []:
				if row is Dictionary:
					called.append_array([(row as Dictionary).get("name", ""), (row as Dictionary).get("lean_name", "")])
		if f == "_observances.json":
			called.append_array((cu as Dictionary).get("saints_pool", []))
			for kind: Variant in ((cu as Dictionary).get("names", {}) as Dictionary).values():
				called.append_array((kind as Dictionary).values())
		for w: Variant in called:
			var bare := String(w).trim_prefix("the ").trim_prefix("The ")
			if bare != "" and not bare.contains("{"):
				out[bare] = true
	var line: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://quests/data/orientation.json"))
	if line is Dictionary:
		for st: Variant in (line as Dictionary).get("steps", []):
			if st is Dictionary and String((st as Dictionary).get("title", "")) != "":
				out[String(st["title"])] = true
	# The words for coin are never the second theme's, whatever its own files say.
	var never := COIN        # whatever its own files say
	for w: String in never:
		out[w] = true
	var own: Dictionary = DataRoot.load_core_json("themes/%s/theme.json" % theme_id)
	for w: Variant in own.get("forbidden_fantasy_terms", []):
		out[String(w)] = true
	# What the second theme says itself is not the default's.
	var said := ""
	for f: String in _files(DataRoot.path("themes/%s" % theme_id)):
		if not f.ends_with("theme.json") and not f.ends_with("terms.json") and not f.contains("/overrides/") and not f.contains("/cultures/") and not f.ends_with("names.json"):
			said += FileAccess.get_file_as_string(f).to_lower()
	var alts := PackedStringArray()
	for w: Variant in out:
		var t := String(w).strip_edges()
		if t.length() < 3 or t == "shine" or (not never.has(t) and RegEx.create_from_string("\\b" + _esc(t.to_lower()) + "\\b").search(said) != null):
			continue
		terms.append(t)
		alts.append(_esc(t))
	alts.sort()
	_re = RegEx.create_from_string("(?i)\\b(?:%s)\\b" % "|".join(alts))


static func _files(dir: String) -> Array:
	var out: Array = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(dir.path_join(f))
	for s: String in DirAccess.get_directories_at(dir):
		out.append_array(_files(dir.path_join(s)))
	return out


static func _esc(s: String) -> String:
	var o := ""
	for c: String in s:
		o += ("\\" + c) if "\\^$.|?*+()[]{}/".contains(c) else c
	return o


## The default theme's words in `text`.
func found_in(text: String) -> Array:
	var out: Array = []
	for m: RegExMatch in _re.search_all(text):
		if not out.has(m.get_string()):
			out.append(m.get_string())
	return out
