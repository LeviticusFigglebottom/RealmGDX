extends SceneTree
## Cloud W: SavedFor, the things one saves for (docs/cloud/w/WORTH_WANTING.md), without a world.
##   SV1  the data holds: niches, houses, items, tack, what it does and every word are known elsewhere; no id twice
##   SV2  each of the sixteen niches has a thing of its own, and a gift for lane MQ
##   SV3  prices lie between two and twelve honest days; a share pays its price back in no less than sixty
##   SV4  sixty made-up countries: three to five things in each, none twice, each only where its niche and its house are
##   SV5  the same places in another order get the same; what a place had before stays its own
##   SV6  no keeper anywhere gives as much for a thing as it cost, in the dearest season and market
##   SV7  what the card says is so: the blade and the bow strike harder than the rack's best of their kind, the coat is the warmest thing
##        there is, the cloak the warmest cloak, and what a thing does is a thing ValleyPlaces knows
##   SVp1 planted "alike": a thing twice in a country is seen by SV4's rule.  SVp2 planted: a price below what a keeper pays is seen by SV6's
##   godot --headless --path game --script res://world/townlife/tests/test_saved_for.gd

var _n := 0
var _fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var things := SavedFor.things()
	var gifts: Array = SavedFor.doc()["gifts"]
	_data(things, gifts)
	var niches: Array = (TownNiches.doc()["niches"] as Array).map(func(n: Dictionary) -> String: return n["id"])
	var bare := niches.filter(func(n: String) -> bool: return not things.any(func(t: Dictionary) -> bool: return (t["niches"] as Array).has(n)) or SavedFor.gifts_of(n).is_empty())
	_ok("SV2", bare.is_empty() and niches.size() >= 16, "each niche has a thing of its own and a gift", str(bare))
	var day := int(SavedFor.rule("honest_day"))
	var odd := things.filter(func(t: Dictionary) -> bool:
		var sh: Dictionary = (t["gives"] as Dictionary).get("share", {})
		return int(t["price"]) < int(SavedFor.rule("least_day")) * day or int(t["price"]) > int(SavedFor.rule("most_day")) * day or (not sh.is_empty() and int(t["price"]) < 60 * int(sh["cp"])))
	_ok("SV3", odd.is_empty(), "prices between two and twelve honest days, a share back in sixty at the least", str(odd.map(func(t: Dictionary) -> String: return t["id"])))
	var bad := _countries()
	_ok("SV4", bad.is_empty(), "three to five in a country, none twice, each where it belongs", str(bad.slice(0, 5)))
	SavedFor.planted = "alike"
	var seen := _countries()
	SavedFor.planted = ""
	_ok("SVp1", seen.any(func(s: String) -> bool: return s.contains("twice")), "planted: nobody asks his neighbour, and a thing twice is seen", "%d" % seen.size())
	_same()
	_worth(things)
	print("SAVED FOR: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)


func _data(things: Array, gifts: Array) -> void:
	var wrong: Array = []
	var ids := {}
	for t: Dictionary in things + gifts:
		if ids.has(t["id"]):
			wrong.append("%s twice" % t["id"])
		ids[t["id"]] = true
		for n: String in t["niches"]:
			if TownNiches.niche(n).is_empty():
				wrong.append("%s: niche %s" % [t["id"], n])
		for f: String in t.get("felt", []):
			if not ValleyPlaces.FELT.has(f):
				wrong.append("%s: does %s" % [t["id"], f])
	for t: Dictionary in things:
		for k: String in t["houses"]:
			if TownCatalog.kind(k).is_empty():
				wrong.append("%s: house %s" % [t["id"], k])
		var g: Dictionary = t["gives"]
		if g.has("tack") and not bool(MountGear.item(String(g["tack"])).get("made_away", false)):
			wrong.append("%s: tack" % t["id"])
		if g.has("item") and _made(t) == null:
			wrong.append("%s: item" % t["id"])
		if g.size() != 1 or not (g.has("tack") or g.has("item") or g.has("share") or g.has("bed")):
			wrong.append("%s: gives" % t["id"])
		for w: String in ["hangs", "body", "does", "owner", "name", "a"]:
			var said := TownModel.fill(String(t.get(w, "")), {"town": "T", "keeper": "K", "house": "H", "price": 1, "money": "c", "a": "a", "name": "n"})
			if said == "" or said.contains("{"):
				wrong.append("%s: %s" % [t["id"], w])
	for g2: Dictionary in gifts:
		if _made(g2) == null or int(g2["worth"]) <= 0 or int(g2["worth"]) >= 2 * int(SavedFor.rule("honest_day")):
			wrong.append("gift %s" % g2["id"])
	_ok("SV1", wrong.is_empty(), "the data holds together", str(wrong))


## The item of a row as SavedFor.make makes it, without a session.
func _made(t: Dictionary) -> ItemModel:
	var g: Dictionary = (t.get("gives", {}) as Dictionary).get("item", t)
	var it := GearMaker.make(_data_of(), String(g["base"]), {"seed": 5, "person": 9, "wealth": "noble", "biome": "temperate_meadow", "place": "T", "salt": 40 + absi(hash(t["id"])) % 50}, g.get("opts", {}))
	if it != null and g.has("band"):
		var st: Dictionary = it.craft_profile.get("stats", {})
		st["band"] = g["band"]
		it.craft_profile["stats"] = st
	return it


var _cd: CraftingData = null

func _data_of() -> CraftingData:
	if _cd == null:
		_cd = CraftingData.new()
	return _cd


func _country(sd: int) -> Array:
	var ids: Array = (TownNiches.doc()["niches"] as Array).map(func(n: Dictionary) -> String: return n["id"])
	var out: Array = []
	for k in 3:
		var tier: String = ["hamlet", "village", "town", "city"][(sd / 3 + k * 5) % 4]
		var n1 := (sd * 5 + k * 7) % ids.size()
		out.append({"sid": "s%d" % (100 + sd * 7 + k * 3), "tier": tier, "pos": Vector2(700.0 * k, 300.0 * (sd % 3)),
			"niches": [ids[n1]] + ([ids[(n1 + 3) % ids.size()]] if tier in SavedFor.BIG else []), "kinds": ["general_shop", "inn"] + (["smith", "tavern"] if tier != "hamlet" else [])})
	return out


func _countries() -> Array:
	var bad: Array = []
	for sd in 60:
		var places := _country(sd)
		var got := SavedFor.of_country(places)
		var all: Array = []
		for p: Dictionary in places:
			for id: String in got[p["sid"]]:
				if all.has(id):
					bad.append("%d: %s twice" % [sd, id])
				all.append(id)
				var t := SavedFor.thing(id)
				if SavedFor.house_in(p["kinds"], t) == "" or not (t["niches"] as Array).any(func(n: String) -> bool: return (p["niches"] as Array).has(n)):
					bad.append("%d: %s where it does not belong" % [sd, id])
		var could := {}
		for p: Dictionary in places:
			for t2: Dictionary in SavedFor.things():
				if (t2["niches"] as Array).any(func(n: String) -> bool: return (p["niches"] as Array).has(n)):
					could[t2["id"]] = true
		if all.size() < mini(3, could.size()) or all.size() > 5:
			bad.append("%d: %d things of %d" % [sd, all.size(), could.size()])
	return bad


func _same() -> void:
	var a := _country(11)
	var b := a.duplicate()
	b.reverse()
	var one := SavedFor.of_country(a)
	var first := String(a[0]["sid"])
	var kept := SavedFor.of_country(a, {first: ["bed"]})
	_ok("SV5", one == SavedFor.of_country(b) and kept[first][0] == "bed", "another order, the same things; and what a place had stays its own", "%s | %s" % [str(one), str(kept)])


## The most any keeper ever gives for the thing: ItemTrade's own rates in the dearest market, and the highest his season's rule allows.
static func _most(it: ItemModel) -> int:
	return ceili(float(GearCatalog.price_cp(it)) * ItemTrade.SHOP_PAYS * ItemTrade.PAYS_INDEX_MAX)


func _worth(things: Array) -> void:
	var rows: Array = things.filter(func(t: Dictionary) -> bool: return (t["gives"] as Dictionary).has("item"))
	var gain := rows.filter(func(t: Dictionary) -> bool: return _most(_made(t)) >= int(t["price"]))
	_ok("SV6", gain.is_empty(), "nobody buys one from him for what it cost", ", ".join(rows.map(func(t: Dictionary) -> String: return "%s %d for %d" % [t["id"], _most(_made(t)), t["price"]])))
	var cheap: Dictionary = SavedFor.thing("steel").merged({"price": _most(_made(SavedFor.thing("steel"))) - 1}, true)
	_ok("SVp2", _most(_made(cheap)) >= int(cheap["price"]), "planted: a price under what a keeper pays is seen")
	var why: Array = []
	for id: String in ["steel", "bow"]:
		var it := _made(SavedFor.thing(id))
		var hits := float(GearCatalog.moveset(it)["base_damage"])
		for tier: String in ["", "iron", "steel"]:
			for salt in 6:
				var rack := GearMaker.make(_data_of(), it.base_id, {"seed": 7, "person": salt, "wealth": "rich", "place": "R", "salt": salt}, {"tier": tier} if tier != "" else {})
				if GearCatalog.band(rack) != "masterwork" and float(GearCatalog.moveset(rack)["base_damage"]) >= hits:
					why.append("%s %.1f, a rack's %.1f" % [id, hits, GearCatalog.moveset(rack)["base_damage"]])
	var warm := {}
	for b: String in GearCatalog.doc()["wear"]:
		warm[b] = int(GearCatalog.wear_row(b)["warmth"])
	if warm.values().max() != warm["clo.coat_wolf"] or warm.values().count(warm["clo.coat_wolf"]) != 1:
		why.append("the coat is not the warmest")
	if warm.keys().any(func(b: String) -> bool: return b.begins_with("clo.cloak") and b != "clo.cloak_fold" and int(warm[b]) >= int(warm["clo.cloak_fold"])):
		why.append("the cloak is not the warmest")
	_ok("SV7", why.is_empty(), "what the card says of it is so", str(why))
