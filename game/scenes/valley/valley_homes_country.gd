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
	var zzt := Time.get_ticks_usec()
	return ValleyHomes.cfg().get("country", {}) as Dictionary


static func site_of(sid: int, house_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "s%d:%s" % [sid, house_id]


## The number a country house has on the deed roll: from its settlement and its own id, above Belorgard's rows.
static func bid_of(sid: int, house_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return ValleyHomes.num("building_id_base", 8000000000) + 1000000 + (RealmRng.hash_string(site_of(sid, house_id)) & 0x7FFFFFFF)


static func design_of(world: Object) -> RegionDesign:
	var zzt := Time.get_ticks_usec()
	var r: Variant = world.get(&"region") if world != null else null
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd design_of:31")
	return (r as Object).get(&"design") as RegionDesign if r is Object and is_instance_valid(r) else null


## The rows of every empty house of the country's towns: site -> row.
static func read(world: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd read:37")
	var design := design_of(world)
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd read:38")
	if design == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd read:40")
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
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd read:59")
	return out


## The house's ground on the deed roll's own grid (voxels). At least the roll's smallest lot.
static func _lot(b: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var half: Vector2 = b["half"]
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _lot:65")
	var c: Vector2 = b["pos"]
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _lot:66")
	var hx := maxf(half.x, 3.1)
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _lot:67")
	var hz := maxf(half.y, 3.1)
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _lot:68")
	return [roundi((c.x - hx) / ValleyWorld.S), roundi((c.y - hz) / ValleyWorld.S), roundi((c.x + hx) / ValleyWorld.S), roundi((c.y + hz) / ValleyWorld.S)]


static func _door(h: Dictionary, kit: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var d := SettlementDoors.door_of(h["rec"], h["building"], h["part"], kit)
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _door:73")
	var at: Vector3 = d["door"]
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _door:74")
	h["door"] = Vector3(at.x, float(d.get("ground_y", at.y)), at.z)
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _door:75")
	h["out"] = d["out_dir"]
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _door:76")
	h["side"] = Vector3(-(h["out"] as Vector3).z, 0.0, (h["out"] as Vector3).x)
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd _door:77")
	h["raised"] = String(d.get("source", "")) == "prefab"


## The doorways of `houses` as the grown houses have them (a house not grown yet keeps the plan's).
static func doors_again(houses: Dictionary, world: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Variant = world.get(&"region")
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd doors_again:83")
	var kit: Variant = (r as Object).get(&"sites_kit") if r is Object and is_instance_valid(r) else null
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd doors_again:84")
	if not (kit is Object):
		return
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd doors_again:86")
	for site: String in houses:
		var h: Dictionary = houses[site]
		if h.has("sid") and not bool(h["raised"]):
			_door(h, kit)


## What a town asks: by its size and wealth, less in bad times (`crises`: TownSizes' ids), to the nearest ten.
static func price_of(h: Dictionary, crises: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd price_of:95")
	var by_tier: Dictionary = c.get("price", {})
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd price_of:96")
	var pct := int((c.get("wealth_pct", [75, 100, 135, 180]) as Array)[int(h["wealth"])])
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd price_of:97")
	var bad := 100
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd price_of:98")
	for k: Variant in crises:
		bad = mini(bad, int((c.get("crisis_pct", {}) as Dictionary).get(String(k), 100)))
	zzt = LoadTrace.zz(zzt, "valley_homes_country.gd price_of:100")
	return maxi(50, roundi(float(int(by_tier.get(String(h["tier"]), 200)) * pct * bad) / 100000.0) * 10)


static func upkeep_for(price: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(4, roundi(float(price) * float(cfg().get("upkeep_pct", 6)) / 100.0))
