class_name ItemSources
extends RefCounted
## Items lane: where things come from. What a smith or a market stall has on its boards this week, what a fallen fighter
## has in his hand and his pack, what a rusted blade out of a barrow really is. All drawn by RealmRng from the world seed,
## the place and the week (or the dead man's id), so every player sees the same rack. Data: items/data/sources.json.

const DATA := "res://items/data/sources.json"
const SALT := 0x50CE
const DAYS := 7                       # a stall's boards change once a week

static var _doc := {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		var v: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
		if v is Dictionary:
			_doc = v
		else:
			push_error("ItemSources: %s is missing or not JSON" % DATA)
	return _doc


## Not to be had anywhere yet (sources.json `held_back`).
static func held_back(id: String) -> bool:
	return id in (doc().get("held_back", []) as Array)


static func _draw(seed_val: int, who: int, a: int, b: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(seed_val, who & 0x7FFFFFFFFFFFFFFF, RealmRng.STREAM_CNT_LOOT, SALT + a, b, lo, hi)


# ------------------------------------------------------------------------------------------- shops

static func size_of(population: int) -> String:
	for k: String in ["hamlet", "town"]:
		if population <= int(((doc()["size"] as Dictionary)[k] as Dictionary)["max_pop"]):
			return k
	return "city"


## Whose boards a stall with these goods has: worked metal is a smith's.
static func keeper_for(goods: Array) -> String:
	return "smith" if "iron" in goods or "tools_weapons" in goods else "market"


## What `keeper` ("smith" | "market") of a place shows this week: [{base, opts}]. Bigger places show more, and rarer.
## `lore`: how common books that teach are (magic.lore_density; 0 = none).
static func shop_plan(keeper: String, place: int, week: int, seed_val: int, population: int, biome := "", culture := "", lore := 1.0) -> Array:
	var k: Dictionary = (doc()["keepers"] as Dictionary).get(keeper, {})
	var size: Dictionary = (doc()["size"] as Dictionary)[size_of(population)]
	var country := StartGear._country_weights(biome, culture)
	var out: Array = []
	var kinds := (k.get("count", {}) as Dictionary).keys()
	kinds.sort()
	for ki in kinds.size():
		var kind := String(kinds[ki])
		var pool := {}
		for id: String in (k[kind] as Dictionary):
			var row: Array = k[kind][id]
			if int(row[1]) <= int(size["tier"]):
				var w := float(row[0]) * float(country.get(id, 1.0)) * (lore if teaches(id) else 1.0)
				if w > 0.0:
					pool[id] = w
		var n := maxi(1, roundi(float(k["count"][kind]) * float(size["mult"])))
		for i in n:
			if pool.is_empty():
				break
			var ids := pool.keys()
			ids.sort()
			var total := 0
			for id: String in ids:
				total += maxi(1, int(float(pool[id]) * 10.0))
			var r := _draw(seed_val, place, 100 + ki * 40 + week * 997, i, 0, total - 1)
			for id: String in ids:
				r -= maxi(1, int(float(pool[id]) * 10.0))
				if r < 0:
					out.append({"base": id, "opts": {}, "salt": ki * 40 + i, "shown": true})      # (the boards were drawn with the lore in mind)
					if kind in ["food", "things"] and not teaches(id):     # one of a book, not a stack
						for extra in _draw(seed_val, place, 700 + ki * 40 + week * 997, i, 1, 3):
							out.append({"base": id, "opts": {}, "salt": ki * 40 + i})
					else:
						pool.erase(id)          # one of each on the boards
					break
		# What is held back hangs there as something else he sells: every other thing keeps its place, by which a sale is remembered.
		for e: Dictionary in out:
			if held_back(String(e["base"])):
				var rest := (k[kind] as Dictionary).keys().filter(func(id: String) -> bool:
					return not held_back(id) and int(k[kind][id][1]) <= int(size["tier"]) and not out.any(func(o: Dictionary) -> bool: return String(o["base"]) == id))
				rest.sort()
				e["base"] = String(rest[int(e["salt"]) % rest.size()]) if not rest.is_empty() else "wpn.short.knife"
	# One book that teaches a skill lies beside the rest in some weeks: a draw of its own, so the boards are the same without it.
	var f: Dictionary = k.get("finds", {})
	if not f.is_empty():
		var book := _find(seed_val, place, 900 + week * 997, f["of"], int(f["pct"][size_of(population)]))
		if book != "":
			out.append({"base": book, "opts": {}, "salt": 900})
	for id: String in k.get("always", []):
		if not out.any(func(o: Dictionary) -> bool: return String(o["base"]) == id):
			out.append({"base": id, "opts": {}, "salt": 950 + (k["always"] as Array).find(id)})
	return out


## One of `pool` in `pct` draws of a hundred, else "".
static func _find(seed_val: int, who: int, a: int, pool: Array, pct: int) -> String:
	return String(pool[_draw(seed_val, who, a, 1, 0, pool.size() - 1)]) if _draw(seed_val, who, a, 0, 0, 99) < pct else ""


# ------------------------------------------------------------------------------------------- the fallen

## The weapon a fighter of this way of fighting carries: always the same for the same fighter.
static func foe_weapon(archetype: String, foe: int, seed_val: int) -> String:
	var row: Array = (doc()["foes"] as Dictionary).get(archetype, [])
	if row.is_empty():
		return String(WeaponLoadoutController.ARCHETYPE_DEFAULT_WEAPON_ID.get(archetype, ""))
	return String(row[_draw(seed_val, foe, 1, 0, 0, row.size() - 1)])


## What a shooter carries beside his weapon.
static func shots_for(weapon_id: String) -> String:
	return "bolt_case" if weapon_id == "wpn.ranged.crossbow" else "arrow_quiver"


## All that is on a fallen fighter: what he fought with, his shield, and what his pack and body hold.
static func foe_plan(archetype: String, tier: String, shield_kind: String, foe: int, seed_val: int, kind := "bandit", shots := -1) -> Array:
	var out: Array = []
	var wid := foe_weapon(archetype, foe, seed_val)
	if wid != "":
		out.append({"base": wid, "opts": {"tier": tier, "worn": float(_draw(seed_val, foe, 2, 0, 5, 60)) / 100.0, "focus": archetype == "spell_staff"}, "salt": 0})
	if archetype == "recurve_bow":
		out.append({"base": shots_for(wid), "opts": {"left": shots if shots >= 0 else _draw(seed_val, foe, 6, 0, 3, 11)}, "salt": 1})      # what he had not shot yet
	if shield_kind != "":
		out.append({"base": String(WeaponLoadoutController.SHIELD_KIND_DEFAULT_ID.get(shield_kind, "shd.round")), "opts": {"worn": float(_draw(seed_val, foe, 3, 0, 10, 60)) / 100.0}, "salt": 2})
	var rows: Array = (doc()["on_a_body"] as Dictionary).get(kind, [])
	for i in rows.size():
		if _draw(seed_val, foe, 4, i, 0, 99) < int(rows[i][1]) and String(rows[i][0]) != wid:
			out.append({"base": String(rows[i][0]), "opts": {"worn": float(_draw(seed_val, foe, 5, i, 0, 50)) / 100.0}, "salt": 10 + i})
	return out


## A dungeon chest of depth `tier`: {plan, coin_cp, wealth}. The same chest in the same world always holds the same.
static func chest_plan(tier: int, who: int, seed_val: int) -> Dictionary:
	var c: Dictionary = doc()["chests"]
	var row: Dictionary = c[str(clampi(tier, 1, 3))]
	var plan: Array = []
	var k := 0
	for kind: String in ["arms", "plate", "things"]:
		for i in int(row[kind]):
			var pool: Array = c[kind]
			var id := String(pool[_draw(seed_val, who, 20 + k, i, 0, pool.size() - 1)])
			plan.append({"base": id, "opts": {"focus": id == "wpn.blunt.staff", "worn": float(_draw(seed_val, who, 30 + k, i, 0, 35)) / 100.0}, "salt": k * 10 + i})
		k += 1
	var f: Dictionary = c.get("finds", {})
	if not f.is_empty() and tier >= int(f["from_tier"]):
		var book := _find(seed_val, who, 60, f["of"], int(f["pct"]))
		if book != "":
			plan.append({"base": book, "opts": {}, "salt": 60})
	return {"plan": plan, "coin_cp": _draw(seed_val, who, 40, 0, int(row["coin"][0]), int(row["coin"][1])), "wealth": String(row["wealth"])}


## A book that teaches magic. (One that teaches a skill, `book` in its row, is a find of its own: `finds`.)
static func teaches(id: String) -> bool:
	var r := GearCatalog.thing_row(id)
	return String(r.get("use", "")) == "read" and not r.has("book")


## Whether a book that teaches lies where the data would put one, where such books are rarer than usual (ctx "lore").
static func _lore_has(ctx: Dictionary, salt: int) -> bool:
	return _draw(int(ctx.get("seed", 1)), int(ctx.get("person", 0)), 50, salt, 0, 99) < int(float(ctx.get("lore", 1.0)) * 100.0)


static func make_all(plan: Array, data: CraftingData, ctx: Dictionary) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	for i in plan.size():
		var e: Dictionary = plan[i]
		var c := ctx.duplicate()
		c["salt"] = int(e.get("salt", i))
		var id := String(e["base"])
		if teaches(id) and not bool(e.get("shown", false)) and not _lore_has(ctx, int(c["salt"])):
			id = "books"                  # a book like any other
		var it := GearMaker.make(data, id, c, e["opts"])
		if it != null:
			out.append(it)
	return out


# ------------------------------------------------------------------------------------------- old things

## A lair's "old weapon" or "a dead man's things" is a real weapon or a real pair of boots: this makes it one, with the
## find's own story kept. Anything else comes back as it was.
static func real_thing(it: ItemModel, data: CraftingData, hoard: String, ctx: Dictionary) -> ItemModel:
	var h: Dictionary = doc()["hoards"]
	var pool: Array = []
	match it.base_id:
		"wight_blade":
			pool = h["_barrow"]
		"old_weapon":
			pool = h["_tomb"] if hoard in ["crypt_hoard", "tomb_hoard", "temple_hoard"] else h["old_weapon"]
		"victim_belongings":
			pool = h["victim_belongings"]
		"grave_goods":
			if not hoard in ["barrow_hoard", "crypt_hoard", "tomb_hoard"]:
				return it
			pool = h.get("grave_goods", [""])
		_:
			return it
	var who := RealmRng.hash_string("%d|%s" % [it.craft_key, hoard]) & 0x7FFFFFFFFFFF
	var c := ctx.duplicate()
	c["person"] = who
	c["wealth"] = "rich" if pool == h["_tomb"] or pool == h["_barrow"] else "middling"
	var what := String(pool[_draw(int(ctx.get("seed", 1)), who, 6, 0, 0, pool.size() - 1)])
	if what == "" or (teaches(what) and not _lore_has(c, 0)):
		return it
	var made := GearMaker.make(data, what, c, {"worn": float(_draw(int(ctx.get("seed", 1)), who, 7, 0, 20, 65)) / 100.0})
	if made == null:
		return it
	if it.base_id == "wight_blade":
		made.display_name = "cold " + made.display_name
	made.owner_of_record = it.owner_of_record
	made.holder_id = it.holder_id
	for ev: Dictionary in it.history:
		made.history.append(ev.duplicate())
	return made
