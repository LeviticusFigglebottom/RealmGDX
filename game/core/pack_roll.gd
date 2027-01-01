class_name PackRoll
extends RefCounted
## The mods a journey was played with. The save keeps their names and what kinds of things each brought (TRVL `packs_played`,
## written only for a journey a mod was on in), so that whoever opens it without one is told which it is and what went with it.
## The words and the kinds are data (data/packs/registries.json `brings`); no mod and no kind is named here.

const MAX_KEPT := 64


## `kept` (what the save says) with the mods that are on now: {pack id: {name, brings: [kind ids]}}.
static func with_now(kept: Dictionary) -> Dictionary:
	var out := kept.duplicate(true)
	for row: Dictionary in DataPacks.pack_layers():
		if out.has(row["id"]) or out.size() < MAX_KEPT:
			out[row["id"]] = {"name": String(row["title"]), "brings": _brings(row["files"] as Dictionary)}
	return out


static func _rule() -> Dictionary:
	var doc: Variant = DataRoot.load_core_json(DataPackSpec.SPEC_REL)
	var rule: Variant = (doc as Dictionary).get("brings") if doc is Dictionary else null
	return rule if rule is Dictionary else {}


static func _brings(files: Dictionary) -> Array:
	var out: Array = []
	for row: Dictionary in _rule().get("kinds", []):
		if files.keys().any(func(f: Variant) -> bool: return DataPackSpec.match_path(String(row["match"]), String(f))):
			out.append(String(row["id"]))
	return out


## What a player is told of the mods in `kept` that are not on now, a line each; "" when none is missing.
static func off_words(kept: Dictionary) -> String:
	var on := DataPacks.pack_layers().map(func(r: Dictionary) -> String: return String(r["id"]))
	var rule := _rule()
	var lines := PackedStringArray()
	for id: Variant in kept:
		if on.has(String(id)) or not (kept[id] is Dictionary):
			continue
		var brought: Array = (kept[id] as Dictionary).get("brings", [])
		var what := PackedStringArray()
		for row: Dictionary in rule.get("kinds", []):
			if brought.has(String(row["id"])):
				what.append(String(row["what"]))
		lines.append(String(rule.get("off" if not what.is_empty() else "off_bare", "")).replace("{mod}", String((kept[id] as Dictionary).get("name", id))).replace("{kinds}", ", ".join(what)))
	return "\n".join(lines)


## What is wrong with a saved roll, "" when it can be used.
static func fault(kept: Variant) -> String:
	if not (kept is Dictionary):
		return "must be a Dictionary"
	for id: Variant in kept:
		var row: Variant = (kept as Dictionary)[id]
		if not (id is String) or not (row is Dictionary) or not ((row as Dictionary).get("name") is String) or not ((row as Dictionary).get("brings") is Array):
			return "has a mod without a name or without what it brought"
	return ""
