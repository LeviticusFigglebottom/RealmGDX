extends SceneTree
## Cloud MQ, TW: a theme's words for the great lines (data/themes/<theme>/stories/, StoryEngine.themed; docs/cloud/mq/STORIES.md
## "Theme words"). Checked for every theme folder that ships stories/ (today the prehistoric one):
##   TW1  every overlay key names a real field of its base (a word field, an args word, a choice/effect/adapt entry)
##   TW2  every placeholder is valid: the base line with the theme's words over it passes StoryEngine.validate_line, and
##        a shared word keeps to the placeholders its base word has
##   TW3  full coverage: every word of every base line (title, summary, args, role labels, stage words, every choice,
##        clock, effect text, ending, adapt note) and of stories.json has the theme's word; figure lists keep their length
##   TW4  no fantasy-only word in the theme's text (theme.json forbidden_fantasy_terms and the list below; placeholders
##        such as {king} are ids, not words, and are skipped)
##   TW5  the engine serves it: under the theme the lines and words are the theme's, the structure is the base's to
##        the last field; back on the default theme the base words return
##   TW6  planted faults, each caught once: an unknown key, a structural key, a bad placeholder, a missing choice, a
##        fantasy word; and over_words never takes structure from a theme file
##   godot --headless --path game --script res://tests/stories/test_story_theme_words.gd   (exit = failures)

const EXTRA_FANTASY: Array[String] = ["fantasy", "coins", "crowns", "coppers", "penny", "pennies", "reeve", "bailiff", "guild",
	"guilds", "guildhall", "temple", "temples", "castle", "castles", "swords", "flagon", "tavern", "inn", "priest", "seal",
	"ink", "paper", "pen", "clerk", "ledger", "levy", "banner", "banners", "horse", "horses", "rider", "riders", "wine",
	"beer", "cart", "carts", "market", "mill", "realm", "queen", "prince", "princess", "throne", "knights", "steel",
	"armour", "noble", "nobles", "cottage", "lantern", "chimney", "parish", "chapel", "belfry"]
const SKIP_TOP: Array[String] = ["schema", "id", "_doc"]

var checks := 0
var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		fails += 1
	var d := str(detail)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + d.left(1600) + "]") if d != "" else ""])


static func _entry_key(item: Variant, i: int) -> String:
	if item is Dictionary:
		return String((item as Dictionary).get("id", (item as Dictionary).get("when", str(i))))
	return str(i)


## Every key in `top` that does not name a word of `base` (TW1). `free`: the shared words file, or under "args".
static func unknown_keys(base: Variant, top: Variant, path: String, key: String, free: bool, out: Array[String]) -> void:
	if top is Dictionary and base is Dictionary:
		for k: String in (top as Dictionary).keys():
			if key == "" and k in SKIP_TOP:
				continue
			if not (base as Dictionary).has(k):
				out.append("%s.%s: no such field in the base" % [path, k])
				continue
			unknown_keys(base[k], top[k], path + "." + k, k, free or k in StoryEngine.FREE_KEYS, out)
	elif top is Dictionary and base is Array:
		var m := {}
		for i in (base as Array).size():
			m[_entry_key(base[i], i)] = base[i]
		for k: String in (top as Dictionary).keys():
			if not m.has(k):
				out.append("%s[%s]: no such entry in the base" % [path, k])
			else:
				unknown_keys(m[k], top[k], "%s[%s]" % [path, k], key, free, out)
	elif top is String and base is String:
		if not free and not (key in StoryEngine.WORD_FIELDS):
			out.append("%s: %s is structure, not a word" % [path, key])
	elif top is Array and base is Array and free:
		if (top as Array).size() != (base as Array).size():
			out.append("%s: %d names for %d" % [path, (top as Array).size(), (base as Array).size()])
		for x: Variant in top:
			if not (x is String):
				out.append("%s: a name list holds a non-string" % path)
	else:
		out.append("%s: %s over %s" % [path, type_string(typeof(top)), type_string(typeof(base))])


## Every word of `base` that `top` does not re-word (TW3); counts [have, want].
static func missing_words(base: Variant, top: Variant, path: String, key: String, free: bool, out: Array[String], n: Array) -> void:
	if base is Dictionary:
		for k: String in (base as Dictionary).keys():
			if k in ["_doc", "_src", "schema"]:
				continue
			var tv: Variant = (top as Dictionary).get(k) if top is Dictionary else null
			missing_words(base[k], tv, path + "." + k, k, free or k in StoryEngine.FREE_KEYS, out, n)
	elif base is Array:
		var a: Array = base
		if free and not a.is_empty() and a.all(func(x: Variant) -> bool: return x is String):
			n[1] += 1
			if top is Array and (top as Array).size() == a.size():
				n[0] += 1
			else:
				out.append(path)
			return
		var tm: Dictionary = top if top is Dictionary else {}
		for i in a.size():
			missing_words(a[i], tm.get(_entry_key(a[i], i)), "%s[%s]" % [path, _entry_key(a[i], i)], key, free, out, n)
	elif base is String and (free or key in StoryEngine.WORD_FIELDS):
		n[1] += 1
		if top is String and String(top).strip_edges() != "":
			n[0] += 1
		else:
			out.append(path)


## Every string in `v` (keys skipped), with its path.
static func texts(v: Variant, path: String, out: Dictionary) -> void:
	if v is Dictionary:
		for k: String in (v as Dictionary).keys():
			if not (k in SKIP_TOP):
				texts(v[k], path + "." + k, out)
	elif v is Array:
		for i in (v as Array).size():
			texts(v[i], "%s[%d]" % [path, i], out)
	elif v is String:
		out[path] = v


static func fantasy_rx(terms: Array) -> RegEx:
	var rx := RegEx.new()
	rx.compile("(?i)\\b(" + "|".join(terms.map(func(x: Variant) -> String: return String(x).replace(" ", "\\s+"))) + ")\\b")
	return rx


static func fantasy_hits(doc: Dictionary, rx: RegEx) -> Array[String]:
	var all := {}
	texts(doc, "", all)
	var ph := RegEx.new()
	ph.compile("\\{[^}]*\\}")
	var hits: Array[String] = []
	for p: String in all.keys():
		var m := rx.search(ph.sub(String(all[p]), "", true))
		if m != null:
			hits.append("%s: %s" % [p, m.get_string()])
	return hits


## A line with every word field emptied: what must stay the same under any theme (TW5).
static func structure(v: Variant, key: String = "", free: bool = false) -> Variant:
	if v is Dictionary:
		var d := {}
		for k: String in (v as Dictionary).keys():
			d[k] = structure(v[k], k, free or k in StoryEngine.FREE_KEYS)
		return d
	if v is Array:
		var a := []
		for x: Variant in v:
			a.append(structure(x, key, free))
		return a
	if v is String and (free or key in StoryEngine.WORD_FIELDS):
		return "~"
	return v


## Placeholders a shared word may use: the ones its base word uses (TW2 for stories.json).
static func word_placeholder_errors(base: Variant, top: Variant, path: String, out: Array[String]) -> void:
	if base is Dictionary and top is Dictionary:
		for k: String in (top as Dictionary).keys():
			if (base as Dictionary).has(k):
				word_placeholder_errors(base[k], top[k], path + "." + k, out)
	elif base is String and top is String:
		var have := StoryEngine._placeholders(String(base))
		for p: String in StoryEngine._placeholders(String(top)):
			if not (p in have):
				out.append("%s uses {%s}, the base word does not" % [path, p])


func _themes_with_stories() -> Array[String]:
	var out: Array[String] = []
	var da := DirAccess.open(DataRoot.path("themes"))
	if da != null:
		for t: String in da.get_directories():
			if DirAccess.dir_exists_absolute(DataRoot.path("themes/%s/stories" % t)):
				out.append(t)
	out.sort()
	return out


func _run() -> void:
	var themes := _themes_with_stories()
	_gate("TW0", not themes.is_empty(), "a theme ships story words", themes)
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	StoryEngine.forget()
	var ids := StoryEngine.line_ids()
	var base_words: Dictionary = DataRoot.load_json(StoryEngine.WORDS_PATH)
	for theme: String in themes:
		var pre_v: Variant = DataRoot.load_json("themes/%s/theme.json" % theme)
		var pre: Dictionary = pre_v if pre_v is Dictionary else {}
		var terms: Array = (pre.get("forbidden_fantasy_terms", []) as Array).duplicate()
		terms.append_array(EXTRA_FANTASY)
		var rx := fantasy_rx(terms)
		var unknown: Array[String] = []
		var bad_ph: Array[String] = []
		var missing: Array[String] = []
		var fantasy: Array[String] = []
		var report: Array[String] = []
		for lid: String in ids:
			var base: Dictionary = DataRoot.load_json(StoryEngine.LINES_DIR.path_join(lid + ".json"))
			var top: Variant = DataRoot.load_json(ThemeData.rel(StoryEngine.LINES_DIR.path_join(lid + ".json"), theme))
			if not (top is Dictionary) or String((top as Dictionary).get("id", "")) != lid:
				missing.append("%s: no theme file with id %s" % [lid, lid])
				continue
			unknown_keys(base, top, lid, "", false, unknown)
			for e: String in StoryEngine.validate_line(StoryEngine.over_words(base, top, "", false)):
				bad_ph.append(e)
			var n := [0, 0]
			missing_words(base, top, lid, "", false, missing, n)
			report.append("%s %d/%d" % [lid, n[0], n[1]])
			fantasy.append_array(fantasy_hits(top, rx).map(func(h: String) -> String: return lid + h))
		var wtop: Variant = DataRoot.load_json(ThemeData.rel(StoryEngine.WORDS_PATH, theme))
		if wtop is Dictionary:
			var wb: Dictionary = base_words.duplicate(true)
			for a: Dictionary in (wb.get("anchors", {}) as Dictionary).values():
				for k: String in ["at", "face", "_src"]:
					a.erase(k)
			unknown_keys(wb, wtop, "stories", "", true, unknown)
			word_placeholder_errors(base_words, wtop, "stories", bad_ph)
			var n := [0, 0]
			missing_words(wb, wtop, "stories", "", true, missing, n)
			report.append("stories.json %d/%d" % [n[0], n[1]])
			fantasy.append_array(fantasy_hits(wtop, rx).map(func(h: String) -> String: return "stories" + h))
		else:
			missing.append("no stories.json")
		print("  %s coverage: %s" % [theme, "; ".join(report)])
		_gate("TW1", unknown.is_empty(), "%s: every key names a real word of its base" % theme, unknown)
		_gate("TW2", bad_ph.is_empty(), "%s: every placeholder is valid (the themed lines validate)" % theme, bad_ph)
		_gate("TW3", missing.is_empty(), "%s: every word of every line and of stories.json is re-worded" % theme, missing)
		_gate("TW4", fantasy.is_empty(), "%s: no fantasy-only word (%d terms)" % [theme, terms.size()], fantasy)
		_tw5(theme, ids)
	_tw6(themes[0] if not themes.is_empty() else "", ids)
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	StoryEngine.forget()
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(fails)


func _tw5(theme: String, ids: Array[String]) -> void:
	var base_title := {}
	var base_struct := {}
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	for lid: String in ids:
		base_title[lid] = String(StoryEngine.line(lid).get("title", ""))
		base_struct[lid] = JSON.stringify(structure(StoryEngine.line(lid)), "", true)
	var base_costs := StoryEngine.word("costs", {"cost": 5})
	ThemeData.set_active(theme)
	var bad: Array[String] = []
	for lid: String in ids:
		var top: Dictionary = DataRoot.load_json(ThemeData.rel(StoryEngine.LINES_DIR.path_join(lid + ".json")))
		var def := StoryEngine.line(lid)
		if String(def.get("title", "")) != String(top.get("title", "")):
			bad.append("%s title %s" % [lid, String(def.get("title", ""))])
		if JSON.stringify(structure(def), "", true) != base_struct[lid]:
			bad.append("%s structure moved" % lid)
	var wtop: Dictionary = DataRoot.load_json(ThemeData.rel(StoryEngine.WORDS_PATH))
	var costs := StoryEngine.word("costs", {"cost": 5})
	if costs != String(wtop.get("costs", "")).format({"cost": 5}):
		bad.append("costs %s" % costs)
	var anc: Dictionary = StoryEngine.anchors().get("flagon", {})
	if String(anc.get("name", "")) != String((wtop["anchors"]["flagon"] as Dictionary).get("name", "")) or (anc.get("at", []) as Array).size() != 2:
		bad.append("anchor flagon %s" % str(anc))
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	for lid: String in ids:
		if String(StoryEngine.line(lid).get("title", "")) != base_title[lid]:
			bad.append("%s did not return to the base title" % lid)
	if StoryEngine.word("costs", {"cost": 5}) != base_costs:
		bad.append("words did not return to the base")
	_gate("TW5", bad.is_empty(), "%s: the engine serves the theme's words over the base structure, and returns" % theme, bad)


func _tw6(theme: String, ids: Array[String]) -> void:
	if theme == "" or not ("war" in ids):
		_gate("TW6", false, "no theme or no war line to plant faults in")
		return
	var base: Dictionary = DataRoot.load_json(StoryEngine.LINES_DIR.path_join("war.json"))
	var top0: Dictionary = DataRoot.load_json(ThemeData.rel(StoryEngine.LINES_DIR.path_join("war.json"), theme))
	var planted_terms: Array = EXTRA_FANTASY.duplicate()
	planted_terms.append_array(["copper", "coin"])
	var rx := fantasy_rx(planted_terms)
	# an unknown key, and a structural one
	var t1: Dictionary = top0.duplicate(true)
	t1["stages"]["muster"]["choices"]["nosuch"] = {"text": "x"}
	var u1: Array[String] = []
	unknown_keys(base, t1, "war", "", false, u1)
	_gate("TW6a", u1.size() == 1 and u1[0].contains("nosuch"), "planted: a choice the base does not have is caught", u1)
	var t2: Dictionary = top0.duplicate(true)
	t2["stages"]["muster"]["choices"]["sign"]["next"] = "end:refused"
	var u2: Array[String] = []
	unknown_keys(base, t2, "war", "", false, u2)
	_gate("TW6b", u2.size() == 1 and u2[0].contains("structure"), "planted: a structural key (next) in the theme file is caught", u2)
	var merged: Dictionary = StoryEngine.over_words(base, t2, "", false)
	var nxt := String(((merged["stages"]["muster"]["choices"] as Array)[0] as Dictionary).get("next", ""))
	_gate("TW6c", nxt == "camp", "over_words never takes structure from the theme file (next stays %s)" % nxt)
	# a bad placeholder
	var t3: Dictionary = top0.duplicate(true)
	t3["stages"]["camp"]["body"] = "{nobody} waits by the fire."
	var e3 := StoryEngine.validate_line(StoryEngine.over_words(base, t3, "", false))
	_gate("TW6d", e3.size() == 1 and e3[0].contains("{nobody}"), "planted: a placeholder that is not a role is caught", e3)
	# a missing choice
	var t4: Dictionary = top0.duplicate(true)
	(t4["stages"]["eve"]["choices"] as Dictionary).erase("hire")
	var m4: Array[String] = []
	missing_words(base, t4, "war", "", false, m4, [0, 0])
	_gate("TW6e", m4.size() == 3 and m4[0].contains("hire"), "planted: a choice left in the base words is caught (text, hint, result)", m4)
	# a fantasy word
	var t5: Dictionary = top0.duplicate(true)
	t5["endings"]["deserter"]["text"] = "You are free, with a copper in your boot."
	var h5 := fantasy_hits(t5, rx)
	_gate("TW6f", h5.size() == 1 and h5[0].contains("copper"), "planted: 'copper' in a theme line is caught; {king}-style ids are not", h5)
