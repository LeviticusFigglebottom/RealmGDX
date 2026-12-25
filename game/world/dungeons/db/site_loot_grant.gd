class_name SiteLootGrant
extends RefCounted
## Cloud DB part 3 (docs/cloud/db/LOOT.md): the two ItemLedger commands of site dungeon loot. One ledger, one purse
## (docs/cloud/z/OWNERS.md): the things go into the ledger slot, coin into the slot's ledger coin, which the caller's
## ValleyPurse.reconcile then carries into the ValleySurfaces purse (the same road add_loot_hoard's coin takes), and
## goods into "<good>|fresh|common" stacks (the market's eight goods reach the purse's goods the same way).
##   add_site_find   {site_id, room_id, place, finds: [{cls, id, owner?, chart_site?, chart_name?}], cp, goods: [{id,
##                   count}]}: makes each meant thing from the catalogue (deterministic from the world seed, the site
##                   and the find) and adds it. Returns {ok, item_ids, names, cp, goods}.
##   return_keepsake {item_id, reward_cp}: the keepsake leaves the pack (to its owner) and the owner's thanks are added
##                   to the coin. Returns {ok, cp}.
## Every made thing carries craft_profile.db = {cls, id, ...} (a set piece its set and ward, a tool its tool, a book
## its book_teaches, a keepsake its owner key, a chart the site it shows).

const DB_KEY := "db"


static func register_ops() -> void:
	CommandOps.register(&"add_site_find", CommandOps.Route.SIM, ["site_id", "finds"])
	CommandOps.register(&"return_keepsake", CommandOps.Route.SIM, ["item_id"])


static func meta(it: ItemModel) -> Dictionary:
	if it == null:
		return {}
	var v: Variant = it.craft_profile.get(DB_KEY, {})
	return v if v is Dictionary else {}


## ItemLedger.submit_command's handler for add_site_find (`st`: the slot's state).
static func add_site_find(led: ItemLedger, player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var finds_v: Variant = args.get("finds", [])
	var goods_v: Variant = args.get("goods", [])
	var cp := int(args.get("cp", 0))
	if not (finds_v is Array) or not (goods_v is Array) or cp < 0:
		return {"ok": false, "error": "add_site_find: finds and goods must be arrays and cp not negative"}
	var cat := SiteLootCatalog.get_default()
	var site_id := String(args.get("site_id", ""))
	var place := String(args.get("place", site_id))
	var ids: Array[int] = []
	var names: Array[String] = []
	var made: Array[ItemModel] = []
	for f_v: Variant in finds_v:
		if not (f_v is Dictionary):
			return {"ok": false, "error": "add_site_find: a find is not a Dictionary"}
		var it := make(led, cat, f_v, site_id, place, int(st.get("person_id", 0)), String(st.get("name", "")))
		if it == null:
			return {"ok": false, "error": "add_site_find: cannot make %s" % str(f_v)}
		made.append(it)
	for it: ItemModel in made:
		var r := led.add_item(player_slot, it)
		if not bool(r.get("ok", false)):
			return r
		ids.append(int(r.item_id))
		names.append(it.display_name)
	st["coin"] = int(st.get("coin", 0)) + cp   # theme-lint: ok (ItemLedger slot key, mirrored by ValleyPurse)
	var comms: Dictionary = st["commodities"]
	var got_goods: Array = []
	for g_v: Variant in goods_v:
		var g: Dictionary = g_v if g_v is Dictionary else {}
		var gid := String(g.get("id", ""))
		var n := int(g.get("count", 0))
		if gid == "" or n <= 0:
			continue
		var key := "%s|fresh|common" % gid
		if comms.get(key) is Dictionary:
			(comms[key] as Dictionary)["count"] = int((comms[key] as Dictionary)["count"]) + n
		else:
			comms[key] = {"id": gid, "count": n, "freshness_state": "fresh", "quality_band": "common", "unit_kg": 0.5}
		got_goods.append({"id": gid, "count": n})
	return {"ok": true, "item_ids": ids, "names": names, "cp": cp, "goods": got_goods, "site_id": site_id}


## ItemLedger.submit_command's handler for return_keepsake.
static func return_keepsake(led: ItemLedger, player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var it := led.get_item(player_slot, iid)
	if it == null or String(meta(it).get("cls", "")) != "keepsake":
		return {"ok": false, "error": "return_keepsake: no such keepsake in the pack"}
	var cp := clampi(int(args.get("reward_cp", 0)), 0, SiteLootCatalog.get_default().cap("keepsake_reward_max", 200))
	led.remove_item(player_slot, iid)
	st["coin"] = int(st.get("coin", 0)) + cp   # theme-lint: ok (ItemLedger slot key, mirrored by ValleyPurse)
	return {"ok": true, "cp": cp, "item_id": iid, "name": it.display_name}


## Makes the ItemModel of one find. Deterministic: the world seed, the site and the find's id.
static func make(led: ItemLedger, cat: SiteLootCatalog, f: Dictionary, site_id: String, place: String, holder: int, holder_name: String) -> ItemModel:
	var cls := String(f.get("cls", ""))
	var id := String(f.get("id", ""))
	var row := cat.find_row(cls, id)
	if row.is_empty():
		return null
	var who := RealmRng.hash_string("dbfind:%s:%s" % [site_id, id]) & 0x7FFFFFFFFFFF
	var wl: Dictionary = cat.section("wealth")
	var ctx := {"seed": led.world_seed, "person": who, "biome": "temperate_meadow", "place": place,
		"wealth": String(wl.get(cls, wl.get("_default", "middling"))), "salt": 0, "culture": "hearthfolk",
		"year": led.current_year, "tick": led.current_tick}
	var base := String(row.get("base", (cat.section("bases") as Dictionary).get(cls, "")))
	var name := String(row.get("name", id))
	if cls == "chart":
		name = name.replace("{site}", String(f.get("chart_name", "")))
	elif cls == "trophy":
		name = name.replace("{boss}", String(f.get("boss_name", "")))
	var told := {}                         # the thing with a true line: {killing, name, line}
	if cls == "history":
		told = SiteHistory.words(row, f.get("killing", {}))
		told["killing"] = f.get("killing", {})
		name = String(told.name)
	var it: ItemModel = null
	if base == "curio" or base == "":
		it = ItemModel.create_loot_unique(0, id, {"doc": String(row.get("past", "")), "value": float(row.get("value", 1.0)),
			"tags": [cls], "uses": []}, {"world_seed": led.world_seed, "display_name": name,
			"maker_name": String(row.get("maker", "")), "origin_settlement": place, "year": maxi(1, led.current_year - int(row.get("made_ago", 0))),
			"tick": led.current_tick, "holder_id": holder, "looter_name": holder_name, "found_place": place})
	else:
		var opts := {"name": name, "focus": bool(row.get("focus", false))}
		if String(row.get("tier", "")) != "":
			opts["tier"] = String(row["tier"])   # a material tier (iron, steel, ...): the find's power, LOOT_TEN.md
		it = GearMaker.make(led.data, base, ctx, opts)
		if it == null:
			return null
		it.display_name = name
		if String(row.get("maker", "")) != "":
			it.maker_name = String(row.get("maker", ""))
		if int(row.get("made_ago", 0)) > 0:
			it.crafted_year = maxi(1, led.current_year - int(row.get("made_ago", 0)))
		it.craft_profile["value"] = float(row.get("value", 1.0))
	it.custom_name = name if cls in ["unique", "set", "history"] else ""
	it.holder_id = holder
	it.owner_of_record = holder if cls != "keepsake" else 0
	var past := String(row.get("past", ""))
	if cls == "lore":
		past = String(row.get("text", past))
	if cls == "history":
		_true_line(it, led, told, holder, holder_name, place)
	elif not (base == "curio" or base == ""):
		it.record_event("looted", led.current_tick, led.current_year, holder, holder_name, place, past if past != "" else name)
	if cls == "unique":
		it.promote("unique_find", led.current_tick, led.current_year, holder, holder_name, place)
	var m := {"cls": cls, "id": id, "site": site_id}
	if cls in ["unique", "trophy"]:      # a relic made for one dungeon, or a lord's own thing, works as a tool, feeds, quiets some dwellers, or spares its bearer a harm
		for k: String in ["tool", "feeds", "quiet", "spares"]:
			if row.has(k):
				m[k] = row[k]
	match cls:
		"set":
			m["set"] = String(row.get("set", ""))
			m["ward"] = String(row.get("ward", "all"))
		"tool":
			m["tool"] = String(row.get("tool", ""))
		"lore":
			m["book_teaches"] = String(row.get("book_teaches", ""))  # theme-lint: ok (the bosses part's hook field)
		"keepsake":
			m["owner"] = String(f.get("owner", ""))
		"chart":
			m["chart_site"] = String(f.get("chart_site", ""))
		"history":
			var k: Dictionary = told.killing
			if not k.is_empty():             # who, whom, when, and the event of the log it stands in
				m["event"] = RealmRng.to_hex64(int(k.event))
				m["how"] = String(k.how)
				m["killer"] = String(k.killer)
				m["victim"] = String(k.victim)
				m["year"] = str(int(k.year))
				m["place"] = String(k.place)
	it.craft_profile[DB_KEY] = m
	return it


## The two entries of a thing with a true line: where it was found, and last (the card shows the last ones) what it did,
## under the year it did it. It is no older than its deed, and nobody knows who made it.
static func _true_line(it: ItemModel, led: ItemLedger, told: Dictionary, holder: int, holder_name: String, place: String) -> void:
	var k: Dictionary = told.killing
	it.maker_name = ""
	if not k.is_empty():
		it.crafted_year = int(k.year)
		it.promote("in the event log", led.current_tick, led.current_year, holder, holder_name, place)
	it.record_event("looted", led.current_tick, led.current_year, holder, holder_name, place, "Found in %s." % place)
	if k.is_empty():
		it.record_event("history", led.current_tick, led.current_year, 0, "", place, String(told.line))
		return
	it.record_event("history", int(k.year) * SiteHistory.TICKS_PER_YEAR, int(k.year), 0, String(k.killer), String(k.place), String(told.line))
