class_name DelveSettings
extends RefCounted
## Named delve settings (docs/cloud/db/DIFFICULTY.md): knob `dungeon.delve_setting` -> one profile of the five axes
## (wits, numbers, damage, tells, supplies) from data/dungeons/db/delve_settings.json. Never health: the lint refuses a
## setting that names a health key, or one that differs from the default on fewer than all five axes.
##
## Untouched journeys (the knob absent) read the default setting, which leaves the dwellers' wits, numbers, damage and
## tells exactly as they were (DungeonBestiary and SiteDungeonOccupants unchanged) and adds the supplies, the reading
## at the mouth and the defeat story. Core code: the player's names live in the theme (delve_text.json).

const KNOB := "dungeon.delve_setting"
const DATA_REL := "dungeons/db/delve_settings.json"
const TEXT_SUB := "dungeons/delve_text.json"

static var _doc: Dictionary = {}
static var _text: Dictionary = {}
static var _text_theme := ""
static var _mutex := Mutex.new()


## The settings document (cached; a level is prepared on a worker, so the cache is locked).
static func doc() -> Dictionary:
	_mutex.lock()
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json(DATA_REL)
		_doc = v if v is Dictionary else {}
	var out := _doc
	_mutex.unlock()
	return out


## The theme's words for the settings (names, the reading, the defeat stories).
static func text() -> Dictionary:
	_mutex.lock()
	if _text.is_empty() or _text_theme != ThemeData.active_id():
		var v: Variant = ThemeData.load_json(TEXT_SUB)
		_text = v if v is Dictionary else {}
		_text_theme = ThemeData.active_id()
	var out := _text
	_mutex.unlock()
	return out


static func ids(d: Dictionary = {}) -> Array:
	var D := d if not d.is_empty() else doc()
	return (D.get("order", []) as Array).duplicate()


static func default_id(d: Dictionary = {}) -> String:
	var D := d if not d.is_empty() else doc()
	return String(D.get("default", "wayfarer"))


## The journey's setting id: the knob when it names a known setting, else the default.
static func id_of(ov: Dictionary, d: Dictionary = {}) -> String:
	var D := d if not d.is_empty() else doc()
	var want := String(ov.get(KNOB, "")).strip_edges().to_lower()
	return want if (D.get("settings", {}) as Dictionary).has(want) else default_id(D)


## The profile of setting `id`, with its id and party rules: {id, wits, numbers, damage, tells, supplies, danger_k,
## party, is_default}. An unknown id gives the default's.
static func profile(id: String, d: Dictionary = {}) -> Dictionary:
	var D := d if not d.is_empty() else doc()
	var all: Dictionary = D.get("settings", {})
	var sid := id if all.has(id) else default_id(D)
	var p: Dictionary = (all.get(sid, {}) as Dictionary).duplicate(true)
	p["id"] = sid
	p["is_default"] = sid == default_id(D)
	p["party"] = (D.get("party", {}) as Dictionary).duplicate(true)
	return p


## The profile a journey's overrides choose.
static func for_overrides(ov: Dictionary) -> Dictionary:
	return profile(id_of(ov))


## A loaded journey has no overrides (GameSession keeps them only for the session that began it), so the setting is
## kept in the journey record the valley saves (TRVL valley_state `journey.delve_setting`), written only when the
## journey chose one: an untouched journey's save is unchanged.
const JOURNEY_KEY := "delve_setting"


static func stamp_journey(journey: Dictionary, ov: Dictionary) -> void:
	if ov.has(KNOB) and (doc().get("settings", {}) as Dictionary).has(String(ov[KNOB])):
		journey[JOURNEY_KEY] = String(ov[KNOB])


## The setting of a session: its overrides' when it has them, else what its journey record kept, else the default.
static func id_of_session(ov: Dictionary, journey: Variant) -> String:
	if ov.has(KNOB):
		return id_of(ov)
	if journey is Dictionary and (journey as Dictionary).has(JOURNEY_KEY):
		return id_of({KNOB: (journey as Dictionary)[JOURNEY_KEY]})
	return default_id()


## The player's name for a setting ("Old blood"), else the id in words.
static func name_of(id: String) -> String:
	var row: Dictionary = (text().get("settings", {}) as Dictionary).get(id, {})
	return String(row.get("name", id.replace("_", " ").capitalize()))


static func pitch_of(id: String) -> String:
	return String(((text().get("settings", {}) as Dictionary).get(id, {}) as Dictionary).get("pitch", ""))


## Fills {name} style slots of `s` from `ctx`.
static func fill(s: String, ctx: Dictionary) -> String:
	var out := s
	for k: Variant in ctx.keys():
		out = out.replace("{%s}" % String(k), str(ctx[k]))
	return out


# ------------------------------------------------------------------ lint

## Every fault of a settings document (empty = sound). Planted faults: game/world/dungeons/db/tests.
##   order/default name settings that exist; every setting has all five axes; no axis anywhere names a health key;
##   every bounded number is inside its bounds; every setting but the default differs from the default on every
##   axis (never only health, never only one lever); the settings in `order` climb (harder blows, more bodies,
##   quicker tells, fewer supplies); supplies name things the item catalogue has and stay a find, not a shower.
##   (Tells are kept fair at run time: DelveWits floors every wind-up at the combat telegraph floor.)
static func lint(d: Dictionary, known_things: Array = []) -> Array[String]:
	var errs: Array[String] = []
	var all: Dictionary = d.get("settings", {})
	var axes: Array = d.get("axes", ["wits", "numbers", "damage", "tells", "supplies"])
	var forbidden: Array = d.get("forbidden_keys", ["hp", "max_hp", "health"])
	var bounds: Dictionary = d.get("bounds", {})
	var def := String(d.get("default", ""))
	if not all.has(def):
		errs.append("default:%s is not a setting" % def)
	for id: Variant in d.get("order", []):
		if not all.has(String(id)):
			errs.append("order:%s is not a setting" % String(id))
	if (d.get("order", []) as Array).size() != all.size():
		errs.append("order: lists %d of %d settings" % [(d.get("order", []) as Array).size(), all.size()])
	for id: Variant in all.keys():
		var s: Dictionary = all[id]
		for k: Variant in s.keys():
			if String(k) in forbidden:
				errs.append("%s: names health (%s): a setting changes wits, numbers, damage, tells and supplies, never health" % [id, k])
		for ax: String in axes:
			if not (s.get(ax) is Dictionary):
				errs.append("%s: no %s" % [id, ax])
				continue
			for k: Variant in (s[ax] as Dictionary).keys():
				if String(k) in forbidden:
					errs.append("%s.%s: names health (%s)" % [id, ax, k])
		for path: Array in [["wits", "wake_mult"], ["wits", "leash_mult"], ["wits", "call_m"], ["wits", "flee_morale"],
				["wits", "gap_mult"], ["wits", "extra_tokens"], ["numbers", "pack_mult"], ["numbers", "wanderers"],
				["numbers", "escort_add"], ["damage", "mult", "damage_mult"], ["tells", "windup_mult"]]:
			var bk := String(path[2]) if path.size() > 2 else String(path[1])
			var v: Variant = (s.get(String(path[0]), {}) as Dictionary).get(String(path[1]), null)
			if v == null:
				errs.append("%s.%s.%s missing" % [id, path[0], path[1]])
				continue
			var b: Array = bounds.get(bk, [])
			if b.size() == 2 and (float(v) < float(b[0]) or float(v) > float(b[1])):
				errs.append("%s.%s.%s = %s outside %s" % [id, path[0], path[1], str(v), str(b)])
		var fl := String((s.get("wits", {}) as Dictionary).get("flank", ""))
		if not (fl in ["never", "data", "always"]):
			errs.append("%s.wits.flank '%s' is not never|data|always" % [id, fl])
		var sup: Dictionary = s.get("supplies", {})
		var n_items := 0
		for part: String in ["per_level", "deepest"]:
			for row: Variant in sup.get(part, []):
				if not (row is Array) or (row as Array).size() != 2:
					errs.append("%s.supplies.%s: a row is not [thing, count]" % [id, part])
					continue
				n_items += int(row[1])
				if not known_things.is_empty() and not known_things.has(String(row[0])):
					errs.append("%s.supplies.%s: '%s' is not a thing the catalogue has" % [id, part, row[0]])
		var sb: Array = bounds.get("supply_items", [0, 6])
		if n_items > int(sb[1]):
			errs.append("%s.supplies: %d things a level is a shower, not a find (at most %d)" % [id, n_items, int(sb[1])])
	if all.has(def):
		var base: Dictionary = all[def]
		for id: Variant in all.keys():
			if String(id) == def:
				continue
			for ax: String in axes:
				if JSON.stringify(base.get(ax, {}), "", true) == JSON.stringify((all[id] as Dictionary).get(ax, {}), "", true):
					errs.append("%s: %s is the same as %s's; a named setting changes every axis" % [id, ax, def])
	# the settings climb in order on damage and numbers, and fall on tells and supplies: a ladder, not a jumble
	var order: Array = d.get("order", [])
	for i in range(1, order.size()):
		var a: Dictionary = all.get(String(order[i - 1]), {})
		var b2: Dictionary = all.get(String(order[i]), {})
		if a.is_empty() or b2.is_empty():
			continue
		if float((b2.get("damage", {}) as Dictionary).get("mult", 1.0)) < float((a.get("damage", {}) as Dictionary).get("mult", 1.0)):
			errs.append("%s hits softer than %s before it" % [order[i], order[i - 1]])
		if float((b2.get("numbers", {}) as Dictionary).get("pack_mult", 1.0)) < float((a.get("numbers", {}) as Dictionary).get("pack_mult", 1.0)):
			errs.append("%s fields fewer than %s before it" % [order[i], order[i - 1]])
		if float((b2.get("tells", {}) as Dictionary).get("windup_mult", 1.0)) > float((a.get("tells", {}) as Dictionary).get("windup_mult", 1.0)):
			errs.append("%s tells slower than %s before it" % [order[i], order[i - 1]])
		if supply_count(b2, 3) > supply_count(a, 3):
			errs.append("%s leaves more supplies than %s before it" % [order[i], order[i - 1]])
	return errs


## How many things a setting leaves in a place of `levels` levels.
static func supply_count(s: Dictionary, levels: int) -> int:
	var sup: Dictionary = s.get("supplies", {})
	var n := 0
	for row: Variant in sup.get("per_level", []):
		n += int((row as Array)[1]) * levels
	for row: Variant in sup.get("deepest", []):
		n += int((row as Array)[1])
	return n


## Every id the theme text is missing for the settings of `d` (names, pitch, defeat outcomes).
static func lint_text(d: Dictionary, t: Dictionary) -> Array[String]:
	var miss: Array[String] = []
	for id: Variant in (d.get("settings", {}) as Dictionary).keys():
		var row: Dictionary = (t.get("settings", {}) as Dictionary).get(String(id), {})
		if String(row.get("name", "")) == "" or String(row.get("pitch", "")) == "":
			miss.append("settings:%s" % id)
	var bands := (d.get("danger", {}) as Dictionary).get("bands", []) as Array
	for key: String in ["danger_bands", "danger_bands_party", "danger_signs", "danger_plain"]:
		if (t.get(key, []) as Array).size() != bands.size() + 1:
			miss.append("%s: %d lines for %d bands" % [key, (t.get(key, []) as Array).size(), bands.size() + 1])
	if (t.get("size_bands", []) as Array).size() != ((d.get("danger", {}) as Dictionary).get("size_bands", []) as Array).size():
		miss.append("size_bands")
	for o: Variant in ((d.get("defeat", {}) as Dictionary).get("wake", {}) as Dictionary).keys():
		var row2: Dictionary = (t.get("defeat", {}) as Dictionary).get(String(o), {})
		for part: String in ["wake", "journal", "rumour"]:
			if String(row2.get(part, "")) == "":
				miss.append("defeat:%s.%s" % [o, part])
	return miss
