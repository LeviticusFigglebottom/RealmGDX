class_name SettlementPlaces
extends RefCounted
## Where a quest, contract, caravan or rumour points, as a real spot in the paged country (docs/slice/b1/SETTLEMENTS.md
## step 5). Chronicle ids in, world positions out:
##   where(design, settlement_id, person_id, notables, hour) -> {ok, pos: Vector2, y, kind, building, resident, label}
##     the person's home door, or their place at that hour (work, centre, inn) when they are a resident of an outlying
##     settlement; else the settlement's centre; else {} when the settlement is not one of the region's.
##   entrance_of(design, plan_site_id) -> the dungeon entrance's mouth ({} if none).
## Pure: the cast is rebuilt from the record and seed (SettlementPeople.cast), so nothing is stored or saved.


static func record_of(design: RegionDesign, settlement_id: int) -> Dictionary:
	if design == null or settlement_id == 0:
		return {}
	for rec: Dictionary in design.settlement_recs:
		if int(rec["settlement_id"]) == settlement_id and not rec.has("of"):      # the village, not a hamlet of its parish
			return rec
	return {}


static func _building(rec: Dictionary, id: String) -> Dictionary:
	for b: Dictionary in rec["buildings"]:
		if String(b["id"]) == id:
			return b
	return {}


## `hour` < 0: the person's home. Notables are the Chronicle's (get_notables), filtered here by residence.
static func where(design: RegionDesign, settlement_id: int, person_id := 0, notables: Array = [], hour := -1.0) -> Dictionary:
	var rec := record_of(design, settlement_id)
	if rec.is_empty():
		return {}
	var c: Vector2 = rec["pos"]
	var out := {"ok": true, "pos": c, "y": float(rec["ground_y"]), "kind": "centre", "building": "", "resident": "",
		"label": String(rec["name"]), "settlement": String(rec["id"])}
	if person_id == 0:
		return out
	var mine: Array = notables.filter(func(n: Variant) -> bool: return n is Dictionary and int((n as Dictionary).get("residence", 0)) == settlement_id)
	var cast := SettlementPeople.cast(rec, design.seed_val, mine)
	for r: Dictionary in cast["residents"]:
		if int(r.get("person", 0)) != person_id:
			continue
		out["resident"] = String(r["id"])
		out["label"] = String(r["name"])
		var kind := "home"
		var place := String(r["home"])
		if hour >= 0.0:
			for slot: Array in r["schedule"]:
				if float(slot[0]) <= hour:
					kind = String(slot[1])
					place = String(slot[2])
		var b := _building(rec, place)
		if not b.is_empty():
			out["pos"] = b["door"]
			out["y"] = float(b["y"])
			out["building"] = String(b["id"])
		out["kind"] = kind
		return out
	return out


static func entrance_of(design: RegionDesign, plan_site_id: String) -> Dictionary:
	if design == null:
		return {}
	for e: Dictionary in design.entrances:
		if String(e["plan_site"]) == plan_site_id:
			return {"ok": true, "pos": e["mouth"], "y": float(e["y"]), "kind": "entrance", "id": String(e["id"]), "poi": String(e["poi"])}
	return {}
