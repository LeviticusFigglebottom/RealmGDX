class_name StartGear
extends RefCounted
## Items lane (owner, 2026-12-21): what a player owns on the first morning, and only from who they are. A character made
## in the creator has their discipline's arms and clothes and their life's keepsakes; a ready-made character the same; a
## person taken over has their own things, by role, wealth and country (data/combat/loadouts.json), and many of those
## people own no weapon at all; a made-up life has the things its card names. A traveller nobody has described has the
## clothes they walk in, a knife for their bread, and the bread. There is no default weapon.
##
## `plan(...)` returns [{base, opts}] and touches nothing; `grant` makes them real in the slot's ItemLedger, once. Draws
## come from RealmRng by world seed and person id, so the same person always owns the same things.

const DATA := "res://items/data/start_gear.json"
const SALT := 0x57A7

static var _doc := {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		var v: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		if v is Dictionary:
			_doc = v
		else:
			push_error("StartGear: %s is missing or not JSON" % DATA)
	return _doc


static func _entry(row: Variant, extra := {}) -> Dictionary:
	var a: Array = row
	var o: Dictionary = (a[1] as Dictionary).duplicate(true) if a.size() > 1 else {}
	o.merge(extra, true)
	return {"base": String(a[0]), "opts": o}


# ------------------------------------------------------------------------------------------- plans

## What this start is: "creator" | "takeover" | "background" | "wayfarer".
static func kind_of(creator: Dictionary, background: Dictionary) -> String:
	if bool(background.get("takeover", false)) or creator.get("taken_over") is Dictionary:
		return "takeover"
	if creator.get("derived") is Dictionary or creator.get("discipline") is String:
		return "creator"
	if background.get("starting_gear") is Array and not (background["starting_gear"] as Array).is_empty():
		return "background"
	return "wayfarer"


## A made or ready-made character: the discipline's arms, its clothes, the life's kit.
static func plan_creator(creator: Dictionary) -> Array:
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else CreatorRules.resolve(creator)
	var out: Array = []
	for r_v: Variant in der.get("loadout", []):
		var r: Array = r_v
		var arch := String(r[0])
		var opts := {"tier": String(r[1]) if r.size() > 1 else "iron", "quick": true}
		if arch == "spell_staff":
			opts["focus"] = true
		out.append({"base": String(WeaponLoadoutController.ARCHETYPE_DEFAULT_WEAPON_ID.get(arch, "")), "opts": opts})
		if r.size() > 2 and String(r[2]) != "":
			out.append({"base": String(WeaponLoadoutController.SHIELD_KIND_DEFAULT_ID.get(String(r[2]), "shd.round")), "opts": {"wear": true}})
	var dress := String(der.get("dress", HeroLook.dress_for(creator)))
	var worn_as: Dictionary = doc().get("kit_is", {})
	for row: Variant in (doc()["dress"] as Dictionary).get(dress, doc()["dress"]["plain"]):
		out.append(_entry(row))
	for k_v: Variant in der.get("kit", []):
		var k := String(k_v)
		if not worn_as.has(k):
			out.append({"base": "kit." + k, "opts": {"creator_kit": k, "quick": GearCatalog.thing_row(k).has("use") and not bool(GearCatalog.thing_row(k).get("keeps", false))}})
	return out


static func wealth_of(role: String) -> String:
	return String(_role_row(role).get("wealth", "middling"))


static func coin_of(role: String) -> int:
	return int(_role_row(role).get("coin", 30))


static func _role_row(role: String) -> Dictionary:
	var rows: Dictionary = doc()["roles"]
	return rows.get(role, rows["_default"])


## A person of the place: their clothes and tools, and a weapon only if someone of their role would own one.
static func plan_takeover(role: String, seed_val: int, person: int, biome := "", culture := "") -> Array:
	var out: Array = []
	for row: Variant in _role_row(role).get("gear", []):
		out.append(_entry(row))
	for w: Dictionary in weapons_for(role, seed_val, person, biome, culture):
		out.append(w)
	return out


## The arms a person of `role` carries (possibly none): main, then off hand, then a bow or sling.
static func weapons_for(role: String, seed_val: int, person: int, biome := "", culture := "") -> Array:
	var rules: Dictionary = doc()["role_weapon"]
	var rule: Dictionary = rules.get(role, rules["_default"])
	var out: Array = []
	if RealmRng.draw_int_range(seed_val, person, RealmRng.STREAM_CNT_LOOT, SALT, 0, 0, 99) >= int(rule.get("pct", 0)):
		return out
	if rule.has("only"):
		out.append({"base": String(rule["only"]), "opts": {"quick": true}})
		return out
	var rows: Dictionary = CombatData.combat("loadouts").get("roles", {})
	var row: Dictionary = rows.get(String(rule.get("as", role)), rows.get("default", {}))
	var mult := _country_weights(biome, culture)
	var main := _pick(row.get("main", {}), mult, seed_val, person, 1)
	var hands := 1
	if main.begins_with("wpn."):
		out.append({"base": main, "opts": {"quick": true}})
		hands = int(WeaponMeshFactory.ARCHETYPE_HANDS.get(WeaponMeshFactory.map_weapon_id_to_archetype(main), 1))
	elif main == "kit.shovel":
		out.append({"base": "spade", "opts": {}})
	elif main == "kit.torch":
		out.append({"base": "torch", "opts": {"quick": true}})
	elif main == "kit.hammer":
		out.append({"base": "wpn.blunt.club", "opts": {"quick": true, "name": "work hammer", "tier": "iron"}})
	var off := _pick(row.get("off", {}), mult, seed_val, person, 2)
	if off.begins_with("shd.") and hands == 1:
		out.append({"base": off, "opts": {"wear": true}})
	elif off.begins_with("wpn."):
		out.append({"base": off, "opts": {"quick": true}})
	var far := _pick(row.get("ranged", {}), mult, seed_val, person, 3)
	if far.begins_with("wpn."):
		out.append({"base": far, "opts": {"quick": true, "arrows": far != "wpn.ranged.sling"}})
	return out.filter(func(e: Dictionary) -> bool: return not ItemSources.held_back(String(e["base"])))


static func _country_weights(biome: String, culture: String) -> Dictionary:
	var tags: Dictionary = CombatData.combat("loadouts").get("culture_biome_tags", {})
	var out := {}
	var b := (biome + " " + culture).to_lower()
	for pair: Array in [["steppe", "steppe"], ["savanna", "steppe"], ["tundra", "northern"], ["taiga", "northern"], ["fjord", "northern"], ["jungle", "jungle"],
			["canopy", "jungle"], ["volcanic", "volcanic"], ["desert", "desert"], ["well", "desert"], ["coast", "coastal"], ["fen", "coastal"], ["highland", "highland"], ["moor", "highland"], ["clan", "highland"]]:
		if b.contains(String(pair[0])):
			for k: Variant in (tags.get(String(pair[1]), {}) as Dictionary):
				out[String(k)] = float(out.get(String(k), 1.0)) * float((tags[String(pair[1])] as Dictionary)[k])
	return out


static func _pick(pool_v: Variant, mult: Dictionary, seed_val: int, person: int, key: int) -> String:
	var pool: Dictionary = pool_v if pool_v is Dictionary else {}
	if pool.is_empty():
		return "none"
	var keys := pool.keys()
	keys.sort()
	var total := 0
	var weights: Array[int] = []
	for k: Variant in keys:
		var w := maxi(1, int(round(float(pool[k]) * float(mult.get(String(k), 1.0)) * 10.0)))
		weights.append(w)
		total += w
	var r := RealmRng.draw_int_range(seed_val, person, RealmRng.STREAM_CNT_LOOT, SALT, key, 0, total - 1)
	for i in keys.size():
		r -= weights[i]
		if r < 0:
			return String(keys[i])
	return String(keys[-1])


## The things a made-up life's card names, in its own words, over plain clothes where the card names none.
static func plan_background(gear: Array) -> Array:
	var names: Dictionary = doc()["names"]
	var out: Array = []
	var filled := {}
	for g_v: Variant in gear:
		var words := String(g_v).strip_edges()
		var low := words.to_lower()
		var best := ""
		if names.has(low):
			best = low
		else:
			for k: Variant in names:
				if String(k) != "_doc" and low.contains(String(k)) and String(k).length() > best.length():
					best = String(k)
		var e := _entry(names[best]) if best != "" else {"base": "trinket", "opts": {}}
		if best != low and not (e["opts"] as Dictionary).has("name"):
			(e["opts"] as Dictionary)["name"] = words
		(e["opts"] as Dictionary)["said"] = words
		out.append(e)
		filled[_wear_slot(String(e["base"]))] = true
	for row: Variant in doc()["dress"]["plain"]:
		if not filled.has(_wear_slot(String((row as Array)[0]))):
			out.append(_entry(row))
	return out


static func plan_wayfarer() -> Array:
	var out: Array = []
	for row: Variant in doc()["wayfarer"]:
		out.append(_entry(row))
	return out


static func _wear_slot(base: String) -> String:
	if base.begins_with("clo."):
		return String(GearCatalog.wear_row(base).get("wear", base))
	if base.begins_with("arm."):
		var r := GearCatalog.armour_row(base)
		return "%s:%s" % [String(r.get("slot", "")), String(r.get("layer", ""))]
	return base


## The plan for a slot about to start. `who`: {creator, background, person, role, seed, biome, culture}.
static func plan(who: Dictionary) -> Array:
	var creator: Dictionary = who.get("creator", {})
	var bg: Dictionary = who.get("background", {})
	match kind_of(creator, bg):
		"takeover":
			if bg.get("things") is Array and not (bg["things"] as Array).is_empty():
				return (bg["things"] as Array).duplicate(true)
			var role := String(who.get("role", ""))
			if role == "" and creator.get("taken_over") is Dictionary:
				role = String((creator["taken_over"] as Dictionary).get("role", ""))
			return plan_takeover(role, int(who.get("seed", 1)), int(who.get("person", 0)), String(who.get("biome", "")), String(who.get("culture", "")))
		"creator":
			return plan_creator(creator)
		"background":
			return plan_background(bg["starting_gear"])
	return plan_wayfarer()


## The plan in a player's words, for the page that offers a life ("longsword", "fine cloak", "2 heels of bread").
static func words(p: Array) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in p:
		var o: Dictionary = e["opts"]
		var base := String(e["base"])
		var n := String(o.get("name", ""))
		if n == "":
			if base.begins_with("wpn.") or base.begins_with("shd."):
				n = GearMaker._noun(base)
			elif base.begins_with("arm."):
				n = GearMaker._armour_noun(base)
			elif base.begins_with("clo."):
				n = String(GearCatalog.wear_row(base).get("name", base)).to_lower()
			else:
				n = String(GearCatalog.thing_row(base).get("name", base)).to_lower()
		if not (n in out):
			out.append(n)
	return out


# ------------------------------------------------------------------------------------------- grant

## Makes `p` real in the slot's ledger: every item, what is worn put on, the quick bar filled with what is meant for it,
## the first weapon in hand. Does nothing for a slot that already owns anything. {ok, items: [id], weapons}
static func grant(session: Object, slot: int, p: Array, ctx: Dictionary) -> Dictionary:
	var m9: Object = session.get("m9_world") if session != null else null
	var led: ItemLedger = m9.get("item_ledger") as ItemLedger if m9 != null else null
	if led == null or not led.is_slot_active(slot):
		return {"ok": false, "error": "no ledger for slot %d" % slot, "items": []}
	if not led.list_items(slot).is_empty():
		return {"ok": true, "skipped": true, "items": []}
	return grant_into(led, slot, p, ctx)


## `grant` into a bare ledger (a scene with no session).
static func grant_into(led: ItemLedger, slot: int, p: Array, ctx: Dictionary) -> Dictionary:
	var gear := PlayerGear.new(led, slot)
	var ids: Array[int] = []
	var weapons := 0
	for sp: Variant in ctx.get("spells", []):      # first, on the cells the keys' words name: his bread takes what is left
		gear.quick_spell(String(sp))
	for i in p.size():
		var e: Dictionary = p[i]
		var o: Dictionary = e["opts"]
		var c := ctx.duplicate()
		c["salt"] = i
		var it: ItemModel = null
		if String(o.get("creator_kit", "")) != "":
			var row := CreatorRules.kit_item(String(o["creator_kit"]))
			if not row.is_empty():
				it = CreatorRules.make_kit_item(String(o["creator_kit"]), row, i, slot, int(ctx.get("person", 0)), int(ctx.get("seed", 1)), int(ctx.get("year", 100)), int(ctx.get("tick", 0)), String(ctx.get("place", "")))
		if it == null:
			it = GearMaker.make(led.data, String(e["base"]), c, o)
		if it == null:
			push_warning("StartGear: nothing makes '%s'" % String(e["base"]))
			continue
		var r := led.add_item(slot, it)
		if not bool(r.get("ok", false)):
			continue
		var iid := int(r["item_id"])
		ids.append(iid)
		if bool(o.get("wear", false)):
			gear.equip(iid)
		if bool(o.get("quick", false)):
			gear.quick_add(iid)
		if GearCatalog.kind(it) == &"weapon":
			weapons += 1
			if weapons == 1:
				gear.equip(iid)
		if bool(o.get("arrows", false)):
			var q := GearMaker.make(led.data, ItemSources.shots_for(String(e["base"])), c)
			if q != null:
				ids.append(int(led.add_item(slot, q)["item_id"]))
	return {"ok": true, "items": ids, "weapons": weapons}
