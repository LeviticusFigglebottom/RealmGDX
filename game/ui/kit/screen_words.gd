extends RefCounted
## Player-facing words for the screens that predate the G-35 panel models (the M7 screens, the atlas compass, the
## co-op lobby, the hamlet and dungeon station panels): every header, badge and footer they show reads from the
## string table (game/ui/strings/en_ui.json, keys `screen.*`) instead of printing internal handles such as
## "SLOT %d" or simulation class names. Players are named by seat ("Player 1"), never by slot index.
## Stateless; preload it, no class_name; no player singletons.


static func w(key: String, params: Dictionary = {}) -> String:
	return UiPanelModel.shared_strings().tr_key(key, params)


## The words with their action markers ("[@interact]") still in them, for a prompt, a toast or any line whose drawer sets
## the key in itself. `w` names the key of this very moment.
static func raw(key: String, params: Dictionary = {}) -> String:
	return UiPanelModel.shared_strings().tr_marked(key, params)


static func wp(key: String, count: int, params: Dictionary = {}) -> String:
	return UiPanelModel.shared_strings().tr_plural(key, count, params)


## "Player 1" for slot 0: the seat a player sees, counted from one.
static func seat(slot: int) -> String:
	return w("screen.common.player_seat", {"n": maxi(0, slot) + 1})


## Sets `args` into words already looked up, in their order: the first at {a}, the second at {b} ... For lines whose
## words are chosen in one place and filled in another. A theme's or a file's own line may still say %s / %d.
static func put(words: String, args: Array) -> String:
	if not words.contains("{a}"):
		return words % args if words.contains("%") else words
	var params := {}
	for i in args.size():
		params[String.chr(97 + i)] = args[i]
	return UiStrings.format_template(words, params)


## A table of a screen (rows and dictionaries that hold keys of the string table beside ids and numbers) with every key
## said in words: a copy, of the same shape and types. Anything that is no key stays as it is.
static func said(table: Variant) -> Variant:
	if table is String:
		return raw(table) if (table as String).contains(".") and UiPanelModel.shared_strings().has_key(table) else table
	if table is Array:
		var rows: Array = (table as Array).duplicate()
		for i in rows.size():
			rows[i] = said(rows[i])
		return rows
	if table is PackedStringArray:
		var row := PackedStringArray()
		for s: String in table:
			row.append(said(s))
		return row
	if table is Dictionary:
		var out: Dictionary = (table as Dictionary).duplicate()
		for k: Variant in table:
			out[k] = said((table as Dictionary)[k])
		return out
	return table


## The words of a row of a data file, looked up by the row's id (`controls.action.jump`), as `controls.tip.*` always were. The
## table speaks only for the very sentence it holds in English: another theme's or a pack's own words for the same id stay theirs.
## `params` fills what stands in braces, in the table's words as in its own.
static func row(key: String, own: String, params: Dictionary = {}) -> String:
	if own != "" and UiPanelModel.shared_strings().english_of(key) == own:
		return w(key, params)
	return own if params.is_empty() else own.format(params)


## The word of a thing out of a data file ("straw-tempered", "plain tunic", "the Hearthfolk"): the table's row `words.thing.<its English>`
## (tools/l10n_lint/data_rows.py writes them), or of what it is made of and the thing, each by its row ("steel" + "knife"). In
## English, or when no row knows it (a smith's name for his own blade), it stays as it was written.
static func noun(own: String) -> String:
	var said := _thing(own)
	var at := own.rfind(" ")
	while said == "" and at > 0:
		var stuff := _thing(own.left(at))
		var thing := _thing(own.substr(at + 1))
		if stuff != "" and thing != "":
			said = w("words.made_of", {"stuff": stuff, "thing": thing})
		at = own.rfind(" ", at - 1)
	if said == "" or said.to_lower() == own.to_lower():
		return own
	return said.left(1).to_upper() + said.substr(1) if own.left(1) != own.left(1).to_lower() else said


static func _thing(own: String) -> String:
	var key := "words.thing.%s" % slug(own)
	return w(key) if UiPanelModel.shared_strings().english_of(key) != "" else ""


static func slug(own: String) -> String:
	var out := ""
	for c: String in own.to_lower():
		if c >= "a" and c <= "z" or c >= "0" and c <= "9":
			out += c
		elif out != "" and not out.ends_with("_"):
			out += "_"
	return out.trim_suffix("_")


## The words of a list of ids: the key `<prefix>.<id in lower case, spaces as _>` of each.
static func choices(prefix: String, ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in ids:
		out.append(w("%s.%s" % [prefix, String(id).to_lower().replace(" ", "_")]))
	return out
