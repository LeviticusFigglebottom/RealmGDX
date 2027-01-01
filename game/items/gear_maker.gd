class_name GearMaker
extends RefCounted
## Items lane: makes the ItemModels people own, sell and drop, for any id GearCatalog knows. Weapons and metal armour go
## through the forge derivation (CraftProfile), so a bought sword has the same kind of numbers, name and maker as a made
## one; cloth, wood shields, tools and food are plain records. Seeded by the ids it is given (RealmRng), never by the
## clock, so the same person always owns the same knife. The caller puts the item in a ledger (ItemLedger.add_item).

const MAKERS: Array[String] = ["Jelle ter Aaldijk", "Bram Ironhand", "Sigrid Coal-Browed", "Odo Hammerward", "Maren Salt-Smither",
	"Torsten Hammer-Born", "Wilmot Reed", "Agnes Tallow", "Hob Carter", "Ysolde Marl"]
## wealth -> [smith's skill offset, chance in 100 of better metal]
const WEALTH := {"poor": [-18.0, 0], "middling": [0.0, 15], "rich": [16.0, 60], "noble": [26.0, 85]}
const WOODEN: Array[String] = ["wpn.blunt.club", "wpn.blunt.staff", "wpn.ranged.shortbow", "wpn.ranged.longbow", "wpn.ranged.crossbow"]


## `ctx`: {seed, person, year, tick, place, biome, wealth, culture, salt}. `opts`: {tier, cut, focus, name, worn (0..1 used up), plain (no forge)}.
static func make(data: CraftingData, base_id: String, ctx: Dictionary, opts: Dictionary = {}) -> ItemModel:
	var it: ItemModel = null
	if base_id.begins_with("wpn.") or base_id.begins_with("arm."):
		it = _forged(data, base_id, ctx, opts)
	elif base_id.begins_with("shd."):
		it = _plain(base_id, "armour", String(_noun(base_id)), float(WeaponLoadoutController.get_shield_entry(base_id).get("mass_kg", 3.0)), ctx, 300)
	elif base_id.begins_with("clo."):
		var w := GearCatalog.wear_row(base_id)
		if w.is_empty():
			return null
		it = _plain(base_id, "armour", String(w["name"]), float(w["weight_kg"]), ctx, 120)
	else:
		var t := GearCatalog.thing_row(base_id)
		if t.is_empty():
			return null
		it = _plain("kit." + base_id.trim_prefix("kit."), String(t.get("kind", "tool")), String(t["name"]), float(t["weight_kg"]), ctx, 100)
	if it == null:
		return null
	if opts.has("tier"):
		it.craft_spec["tier"] = String(opts["tier"])
	if opts.has("model"):
		it.craft_spec[GearCatalog.MODEL_KEY] = String(opts["model"])
	if bool(opts.get("focus", false)):
		it.craft_spec[GearCatalog.FOCUS_KEY] = true
		it.display_name = "spell staff"
	if String(opts.get("cut", "")) != "":
		var cut: Dictionary = (GearCatalog.doc().get("cuts", {}) as Dictionary).get(String(opts["cut"]), {})
		it.craft_spec[GearCatalog.CUT_KEY] = String(opts["cut"])
		it.display_name = String(cut.get("name", it.display_name))
	if String(opts.get("name", "")) != "":
		it.display_name = String(opts["name"])
	var used := clampf(float(opts.get("worn", 0.0)), 0.0, 0.95)
	if used > 0.0:
		var mx := int(it.condition["max_durability_hits"])
		it.condition["durability_hits"] = maxi(1, int(round(float(mx) * (1.0 - used))))
		it.condition["state"] = "damaged" if used >= 0.7 else ("worn" if used >= 0.4 else "sound")
	return it


static func _noun(base_id: String) -> String:
	var n: Dictionary = (CombatData.file("themes/fantasy/combat/weapons.json").get("nouns", {}) as Dictionary).get(base_id, {})
	return String(n.get("name", base_id.get_slice(".", base_id.get_slice_count(".") - 1).replace("_", " ")))


static func _armour_noun(base_id: String) -> String:
	var n: Dictionary = (CombatData.file("themes/fantasy/combat/armour.json").get("pieces", {}) as Dictionary).get(base_id, {})
	return String(n.get("name", base_id.trim_prefix("arm.").replace("_", " ")))


static func _roll(ctx: Dictionary, key: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(int(ctx.get("seed", 1)), int(ctx.get("person", 0)) & 0x7FFFFFFFFFFFFFFF, RealmRng.STREAM_CNT_LOOT, 7000 + int(ctx.get("salt", 0)), key, lo, hi)


static func _forged(data: CraftingData, base_id: String, ctx: Dictionary, opts: Dictionary) -> ItemModel:
	if bool(opts.get("plain", false)):      # made without a forge (a theme of stone and bone): no smith, no metal
		var pr := WeaponLoadoutController.get_weapon_entry(base_id) if base_id.begins_with("wpn.") else GearCatalog.armour_row(base_id)
		return _plain(base_id, "weapon" if base_id.begins_with("wpn.") else "armour", _noun(base_id) if base_id.begins_with("wpn.") else _armour_noun(base_id), float(pr.get("mass_kg", 1.0)), ctx, int(pr.get("durability", 160)))
	var known: bool = data.armour_pieces.has(base_id) if base_id.begins_with("arm.") else data.weapons.has(base_id)
	if not known:
		var row := WeaponLoadoutController.get_weapon_entry(base_id)
		return _plain(base_id, "weapon", _noun(base_id), float(row.get("mass_kg", 1.0)), ctx, int(row.get("durability", 200))) if not row.is_empty() else null
	var biome := String(ctx.get("biome", "temperate_meadow"))
	var brow: Dictionary = data.biome_profiles.get(biome, data.biome_profiles.get("temperate_meadow", {}))
	var wealth: Array = WEALTH.get(String(ctx.get("wealth", "middling")), WEALTH["middling"])
	var good := _roll(ctx, 1, 0, 99) < int(wealth[1])
	var inputs := _inputs(base_id, brow, good, String(opts.get("tier", "")))
	var wood: bool = String((inputs[0] as Dictionary)["material"]).split(".")[0] in ["wood", "hide", "fibre", "fur"]
	var spec := {
		"base": base_id, "inputs": inputs,
		"process": {
			"hs": String(brow.get("heat_source", "hs.charcoal")), "bellows": true,
			"quench": "q.air" if wood else String(brow.get("quench", "q.water")),
			"temper": "t.none" if wood else String(brow.get("temper", "t.straw")),
			"folds": 0 if wood else int(brow.get("folds", 2)),
			"skill": clampf(float(brow.get("typical_smith_skill", 40.0)) + float(wealth[0]), 15.0, 92.0),
			"tool_q": 0.5, "station": String(brow.get("station", "st.forge")),
		},
		"culture": String(ctx.get("culture", brow.get("culture", "hearthfolk"))),
		"world_seed": int(ctx.get("seed", 1)), "crafter_id": int(ctx.get("person", 0)), "craft_serial": 1 + int(ctx.get("salt", 0)),
	}
	var prof := CraftProfile.derive_forge(data, spec)
	if not bool(prof.get("ok", false)):
		push_warning("GearMaker: %s: %s" % [base_id, "; ".join(PackedStringArray(prof.get("errors", [])))])
		var r := WeaponLoadoutController.get_weapon_entry(base_id) if base_id.begins_with("wpn.") else GearCatalog.armour_row(base_id)
		return _plain(base_id, "weapon" if base_id.begins_with("wpn.") else "armour", _noun(base_id) if base_id.begins_with("wpn.") else _armour_noun(base_id), float(r.get("mass_kg", 1.0)), ctx, 250)
	var year := int(ctx.get("year", 100))
	var it := ItemModel.create_forged(data, 0, spec, prof, {
		"maker_id": 0, "maker_name": "%s of %s" % [MAKERS[_roll(ctx, 2, 0, MAKERS.size() - 1)], String(ctx.get("place", "the road"))],
		"origin_settlement": String(ctx.get("place", "")), "origin_biome": biome,
		"year": maxi(1, year - _roll(ctx, 3, 0, 9)), "tick": int(ctx.get("tick", 0)),
		"owner_of_record": int(ctx.get("person", 0)), "holder_id": int(ctx.get("person", 0)),
	})
	var noun := _noun(base_id) if base_id.begins_with("wpn.") else _armour_noun(base_id)
	it.display_name = "%s %s" % [data.material_noun(String(prof.get("dominant_material", "")), String(spec["culture"])), noun]
	return it


## What a piece is really made of: hafted wood stays wood, padded cloth stays cloth, the rest is the country's own iron,
## or steel for those who can pay.
static func _inputs(base_id: String, brow: Dictionary, good: bool, tier: String) -> Array:
	if base_id in WOODEN or base_id == "wpn.ranged.sling":
		return [{"material": "hide.tanned" if base_id == "wpn.ranged.sling" else ("wood.yew" if base_id.contains("bow") else ("wood.oak" if base_id.ends_with("club") else "wood.ash")), "share": 1.0}]
	if base_id.begins_with("arm."):
		var con := String((GearCatalog.armour_row(base_id).get("constructions", ["con.plate"]) as Array)[0])
		if con in ["con.padded"]:
			return [{"material": "fibre.linen", "share": 1.0}]
		if con in ["con.leather", "con.hardened"]:
			return [{"material": "hide.tanned", "share": 1.0}]
	match tier:
		"steel", "masterwork_gilt":
			return [{"material": "ferrous.steel", "share": 1.0}]
		"iron":
			return [{"material": "ferrous.bloom", "share": 1.0}]
		"bronze":
			return [{"material": "cuprous.bronze", "share": 1.0}]
		"silvered":
			return [{"material": "ferrous.steel", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}]
	if good:
		return [{"material": "ferrous.steel", "share": 1.0}]
	var out: Array = []
	for pair: Variant in brow.get("inputs", [["ferrous.bloom", 1.0]]):
		out.append({"material": String((pair as Array)[0]), "share": float((pair as Array)[1])})
	return out


static func _plain(base_id: String, template: String, noun: String, kg: float, ctx: Dictionary, hits: int) -> ItemModel:
	var it := ItemModel.new()
	it.base_id = base_id
	it.template_kind = template
	it.craft_key = CraftProfile.hash64_variant({"b": base_id, "p": int(ctx.get("person", 0)), "s": int(ctx.get("seed", 1)), "n": int(ctx.get("salt", 0))})
	it.look_seed = it.craft_key & 0x7FFFFFFF
	it.display_name = noun
	it.maker_name = "unknown"
	it.origin_settlement = String(ctx.get("place", ""))
	it.origin_biome = String(ctx.get("biome", ""))
	it.crafted_year = maxi(1, int(ctx.get("year", 100)))
	it.crafted_tick = int(ctx.get("tick", 0))
	it.owner_of_record = int(ctx.get("person", 0))
	it.holder_id = it.owner_of_record
	it.last_referenced_tick = it.crafted_tick
	it.weight_kg = maxf(0.02, kg)
	it.volume_l = maxf(0.05, kg * 1.3)
	it.bulky = base_id in ["shd.tower", "shd.door", "wpn.polearm.lucerne"] or float(WeaponLoadoutController.get_weapon_entry(base_id).get("reach_m", 0.0)) > 1.2
	it.condition = {
		"durability_hits": hits, "max_durability_hits": hits, "state": "sound", "corrosion_steps": 0,
		"corrosion_material": "", "dents": 0, "soak": 0, "burned": false, "freshness": 255,
	}
	var band := "crude" if String(ctx.get("wealth", "")) == "poor" else ("fine" if String(ctx.get("wealth", "")) in ["rich", "noble"] else "common")
	it.craft_profile = {"ok": true, "domain": "goods", "craft_key": it.craft_key, "stats": {"band": band, "durability_hits": hits}}
	return it


## The making context of the place a session is in now, for `person`.
static func context(session: Object, person: int, wealth := "middling", salt := 0) -> Dictionary:
	var ch: Object = session.get("chronicle") if session != null else null
	var biome := "temperate_meadow"
	var place := ""
	if session != null and session.has_method(&"active_hamlet_biome"):
		biome = String(session.call(&"active_hamlet_biome"))
		place = String(session.call(&"recorded_name", int(session.get("active_settlement_id"))))
	return {
		"seed": int(session.get("world_seed")) if session != null else 1, "person": person, "biome": biome, "place": place,
		"wealth": wealth, "salt": salt, "culture": String(session.call(&"settlement_culture")) if session != null and session.has_method(&"settlement_culture") else "hearthfolk",
		"year": int(ch.call(&"get_year")) if ch != null and ch.has_method(&"get_year") else 100,
		"tick": int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0,
		"lore": SpellCraft.lore_of(session),
	}
