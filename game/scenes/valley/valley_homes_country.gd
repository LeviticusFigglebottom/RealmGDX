class_name ValleyHomesCountry
extends RefCounted
## Cloud X roles (docs/cloud/x/roles.md): the houses for sale in the towns of the country. Which houses stand empty is the
## settlement's own record (SettlementPeople.vacant_homes: one to three by the place's size; nobody lives there and no trade
## opens there); this gives each a row in ValleyHomes.houses of the same shape as Belorgard's three (site, bid, label, row, door, out,
## side, centre, lot, and `sid`, `town`), so that buying, sleeping, the chest, the lodger and the weeks are ValleyHomes' and
## PropertyDeeds' alone. A row's site is "s<settlement id>:<house id>"; the deed roll keeps it by its number, made of both.
## Only the houses of a town he comes near enter the deed roll. The price follows the town's size, its wealth and its
## troubles, day by day, until somebody owns the house.

const NEAR_M := 400.0
const DOORS_MS := 2000               # a house's doorway is asked again this often until its prefab has grown
const S_LABEL := RealmRng.STREAM_GEN_BACKGROUND


static func cfg() -> Dictionary:
	return ValleyHomes.cfg().get("country", {}) as Dictionary


static func site_of(sid: int, house_id: String) -> String:
	return "s%d:%s" % [sid, house_id]


## The number a country house has on the deed roll: from its settlement and its own id, above Belorgard's rows.
static func bid_of(sid: int, house_id: String) -> int:
	return ValleyHomes.num("building_id_base", 8000000000) + 1000000 + (RealmRng.hash_string(site_of(sid, house_id)) & 0x7FFFFFFF)


static func design_of(world: Object) -> RegionDesign:
	var r: Variant = world.get(&"region") if world != null else null
	return (r as Object).get(&"design") as RegionDesign if r is Object and is_instance_valid(r) else null


## The rows of every empty house of the country's towns: site -> row.
static func read(world: Object) -> Dictionary:
	var out := {}
	var design := design_of(world)
	if design == null:
		return out
	for rec: Dictionary in design.settlement_recs:
		var sid := int(rec.get("settlement_id", 0))
		if sid == 0:
			continue
		for house_id: String in SettlementPeople.vacant_homes(rec):
			for b: Dictionary in rec["buildings"]:
				if String(b["id"]) != house_id:
					continue
				var site := site_of(sid, house_id)
				var ent := RealmRng.hash_string(site) & 0x7FFFFFFF
				var family := SettlementPeople._name(String(rec.get("culture", "hearthfolk")), "family", design.seed_val, ent)
				var h := {"site": site, "bid": bid_of(sid, house_id), "label": ValleyHomes.word("country_label", {"family": family}), "sid": sid,
					"town": SettlementServices.place_name(rec), "tier": String(rec.get("tier", "hamlet")), "wealth": clampi(int(rec.get("wealth", 1)), 0, 3),
					"part": SettlementDoors.part_of(design, b), "rec": rec, "building": b, "centre": Vector3((b["pos"] as Vector2).x, float(b["y"]), (b["pos"] as Vector2).y)}
				var price := price_of(h, [])
				h["row"] = {"site": site, "price": price, "upkeep": upkeep_for(price), "min_standing": 0}
				h["lot"] = _lot(b)
				_door(h, null)
				out[site] = h
	return out


## The house's ground on the deed roll's own grid (voxels). At least the roll's smallest lot.
static func _lot(b: Dictionary) -> Array:
	var half: Vector2 = b["half"]
	var c: Vector2 = b["pos"]
	var hx := maxf(half.x, 3.1)
	var hz := maxf(half.y, 3.1)
	return [roundi((c.x - hx) / ValleyWorld.S), roundi((c.y - hz) / ValleyWorld.S), roundi((c.x + hx) / ValleyWorld.S), roundi((c.y + hz) / ValleyWorld.S)]


static func _door(h: Dictionary, kit: Object) -> void:
	var d := SettlementDoors.door_of(h["rec"], h["building"], h["part"], kit)
	var at: Vector3 = d["door"]
	h["door"] = Vector3(at.x, float(d.get("ground_y", at.y)), at.z)
	h["out"] = d["out_dir"]
	h["side"] = Vector3(-(h["out"] as Vector3).z, 0.0, (h["out"] as Vector3).x)
	h["raised"] = String(d.get("source", "")) == "prefab"
	h["inside"] = d if bool(h["raised"]) and not (d["room"] as Array).is_empty() else {}


## The doorways of `houses` as the grown houses have them (a house not grown yet keeps the plan's).
static func doors_again(houses: Dictionary, world: Object) -> void:
	var r: Variant = world.get(&"region")
	var kit: Variant = (r as Object).get(&"sites_kit") if r is Object and is_instance_valid(r) else null
	if not (kit is Object):
		return
	for site: String in houses:
		var h: Dictionary = houses[site]
		if h.has("sid") and not bool(h["raised"]):
			_door(h, kit)


## What a town asks: by its size and wealth, less in bad times (`crises`: TownSizes' ids), to the nearest ten.
static func price_of(h: Dictionary, crises: Array) -> int:
	var c := cfg()
	var by_tier: Dictionary = c.get("price", {})
	var pct := int((c.get("wealth_pct", [75, 100, 135, 180]) as Array)[int(h["wealth"])])
	var bad := 100
	for k: Variant in crises:
		bad = mini(bad, int((c.get("crisis_pct", {}) as Dictionary).get(String(k), 100)))
	return maxi(50, roundi(float(int(by_tier.get(String(h["tier"]), 200)) * pct * bad) / 100000.0) * 10)


static func upkeep_for(price: int) -> int:
	return maxi(4, roundi(float(price) * float(cfg().get("upkeep_pct", 6)) / 100.0))
