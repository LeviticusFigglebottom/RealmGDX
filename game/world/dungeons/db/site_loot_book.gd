class_name SiteLootBook
extends RefCounted
## Cloud DB part 3 (docs/cloud/db/LOOT.md): what the world remembers of site dungeon loot, kept in the site dungeons'
## save (SiteDungeonSave `loot_world` / `loot_slots`, chunk DUNG "site_dungeons", written only when not empty so an
## older save stays byte-equal; docs/SAVES.md).
##   world (section 255): taken {unique or keepsake id: site id}: once found, gone from the world, never repeated;
##                        boss {site id: player slot}: the boss hoard of that site was granted (once per site).
##   per slot:            promises {keepsake id: {owner, name, item, state, day, site}}: a keepsake somebody wants
##                        back (state open | returned | kept | sold); charted [site ids] the slot's charts show;
##                        rings [site ids] where the key ring's one lock was spent.
## Whole numbers and strings only; sorted arrays; a bad row is dropped on load, never trusted.

const STATES: Array[String] = ["open", "returned", "kept", "sold"]


static func world(save: SiteDungeonSave) -> Dictionary:
	if save.loot_world.is_empty():
		save.loot_world = {"taken": {}, "boss": {}}
	return save.loot_world


static func slot(save: SiteDungeonSave, player_slot: int) -> Dictionary:
	if not save.loot_slots.has(player_slot):
		save.loot_slots[player_slot] = {"promises": {}, "charted": [], "rings": []}
	return save.loot_slots[player_slot]


static func is_taken(save: SiteDungeonSave, id: String) -> bool:
	return (save.loot_world.get("taken", {}) as Dictionary).has(id)


static func take(save: SiteDungeonSave, id: String, site_id: String) -> void:
	(world(save).taken as Dictionary)[id] = site_id


static func boss_taken(save: SiteDungeonSave, site_id: String) -> bool:
	return (save.loot_world.get("boss", {}) as Dictionary).has(site_id)


static func mark_boss(save: SiteDungeonSave, site_id: String, player_slot: int) -> void:
	(world(save).boss as Dictionary)[site_id] = player_slot


static func promises(save: SiteDungeonSave, player_slot: int) -> Dictionary:
	return (save.loot_slots.get(player_slot, {}) as Dictionary).get("promises", {})


static func add_to_list(save: SiteDungeonSave, player_slot: int, key: String, site_id: String) -> bool:
	var a: Array = slot(save, player_slot)[key]
	if a.has(site_id):
		return false
	a.append(site_id)
	a.sort()
	return true


static func in_list(save: SiteDungeonSave, player_slot: int, key: String, site_id: String) -> bool:
	return ((save.loot_slots.get(player_slot, {}) as Dictionary).get(key, []) as Array).has(site_id)


# ------------------------------------------------------------------ save shape

## The world section as written (sorted, strings and whole numbers), {} when nothing was ever found.
static func canon_world(w: Dictionary) -> Dictionary:
	var taken: Dictionary = w.get("taken", {})
	var boss: Dictionary = w.get("boss", {})
	if taken.is_empty() and boss.is_empty():
		return {}
	var t := {}
	var ks := taken.keys()
	ks.sort()
	for k: Variant in ks:
		t[String(k)] = String(taken[k])
	var b := {}
	var bk := boss.keys()
	bk.sort()
	for k: Variant in bk:
		b[String(k)] = int(boss[k])
	return {"taken": t, "boss": b}


static func clean_world(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	var out := {"taken": {}, "boss": {}}
	if d.get("taken") is Dictionary:
		for k: Variant in (d.taken as Dictionary).keys():
			if (k is String) and (d.taken[k] is String):
				out.taken[String(k)] = String(d.taken[k])
	if d.get("boss") is Dictionary:
		for k: Variant in (d.boss as Dictionary).keys():
			var sv: Variant = d.boss[k]
			if (k is String) and (sv is int or sv is float):
				out.boss[String(k)] = int(sv)
	return canon_world(out)


static func canon_slot(s: Dictionary) -> Dictionary:
	var pr: Dictionary = s.get("promises", {})
	var ch: Array = s.get("charted", [])
	var rg: Array = s.get("rings", [])
	if pr.is_empty() and ch.is_empty() and rg.is_empty():
		return {}
	var p := {}
	var ks := pr.keys()
	ks.sort()
	for k: Variant in ks:
		var r: Dictionary = pr[k]
		p[String(k)] = {"owner": String(r.get("owner", "")), "name": String(r.get("name", "")), "item": String(r.get("item", "")),
			"state": String(r.get("state", "open")), "day": int(r.get("day", 0)), "site": String(r.get("site", ""))}
	var c := ch.duplicate()
	c.sort()
	var g := rg.duplicate()
	g.sort()
	return {"promises": p, "charted": c, "rings": g}


static func clean_slot(v: Variant) -> Dictionary:
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	var out := {"promises": {}, "charted": [], "rings": []}
	if d.get("promises") is Dictionary:
		for k: Variant in (d.promises as Dictionary).keys():
			var r: Variant = d.promises[k]
			if (k is String) and r is Dictionary and STATES.has(String((r as Dictionary).get("state", ""))):
				out.promises[String(k)] = (r as Dictionary).duplicate()
	for key: String in ["charted", "rings"]:
		if d.get(key) is Array:
			for s: Variant in d[key]:
				if s is String and not (out[key] as Array).has(s):
					(out[key] as Array).append(String(s))
	return canon_slot(out)
