class_name HomePlace
extends RefCounted
## The player's home as a record (docs/cloud/HOME_ANYWHERE.md, step 2): which place it is, and where in it the things are a beginning
## needs. The one question for whoever asks for "home", answered by the hand-made basin or by the country's plan; the same on every run.
##   HomePlace.of(session, design) -> {kind: "basin"|"town", settlement_id, id, name, tier, people, pos, radius,
##     places: {role: {type, building_id, pos, door, dir}}, mouth: {site, pos, way_m}}
## A role is absent where the place has none. Who works there is the cast's (SettlementPeople.cast, by building_id), or in the basin
## the hand-written residents'.

const ValleyNames := preload("res://people/valley_names.gd")
## role -> the kinds of business that fill it, the first found first.
const KINDS := {"inn": ["inn", "tavern"], "shop": ["general_shop", "market_hall"], "smith": ["smith", "armourer"], "healer": ["apothecary", "hospital"],
	"temple": ["temple"], "hall": ["town_hall", "courthouse"], "stable": ["stable"], "watch": ["barracks", "guard_tower"]}
## role -> the landmarks of the basin.
const BASIN := {"inn": "tavern", "smith": "smithy", "temple": "wayside_shrine", "yard": "training_yard", "square": "market_cross", "shop": "granary", "stable": "farmland_barn"}


const KEY := "home_place"              # of the save and of what goes from scene to scene


## The record. Without a country (or before it is laid) the basin's.
static func of(session: Object, design: RegionDesign) -> Dictionary:
	var rec := record(session, design)
	return town(rec, design) if not rec.is_empty() else basin(session, design)


## The plan's record of the home town (RegionDesign.settlement_recs); {} when home is the basin.
static func record(session: Object, design: RegionDesign) -> Dictionary:
	return SettlementPlanner.start_record(design, id_of(session)) if design != null else {}


## The hamlet of the plan that is home, "" the basin: ValleySession.home_place.
static func id_of(session: Object) -> String:
	var v: Variant = session.get(&"home_place") if session != null and is_instance_valid(session) else null
	return String(v) if v is String else ""


## The Chronicle's settlement that is home, also while no country is laid. AwayTown.home_of is the basin's, whoever lives there:
## the hand-made places and people ask that one.
static func sid(x: Object) -> int:
	var s := AwayTown.session_of(x)
	var vm: ValleyMap = s.get(&"valley_map") as ValleyMap if s != null else null
	var want := id_of(s)
	for h: Dictionary in (vm.plan_hamlets if vm != null and want != "" else []):
		if String(h.get("id", "")) == want:
			return int(h.get("settlement_id", 0))
	return AwayTown.home_of(x)


## Is he in his own town now? (AwayTown.is_away says something else: whether another town stands on the basin's ground.)
static func at_home(x: Object) -> bool:
	return AwayTown.sid_of(x) == sid(x)


## What the New Journey page asked for (the setting start.place), as the word a journey keeps.
static func asked(overrides: Dictionary) -> String:
	var want := String(overrides.get("start.place", "")).trim_prefix("settlement_")
	return "" if want == "hub" else want


## Settled once, when the country of a new journey is planned: "any" becomes the place the seed names, and a place this country has not
## is the basin. Every later reading of the same save finds the plan's own word.
static func settle(session: Object, plan: Dictionary) -> String:
	var want := id_of(session)
	if want == "":
		return ""
	var open: Array = plan.get("hamlets", []).filter(func(h: Dictionary) -> bool: return not bool(h.get("hub", false)) and (not h.has("of") or String(h["id"]) == want))
	if want == "any" and not open.is_empty():
		var i := mini(int(RealmRng.draw_f01(int(plan.get("seed", 0)), int(SettlementPlanner.rules().get("entity_base", 4300)) + 99, SettlementPlanner.S_PROFILE, 7) * open.size()), open.size() - 1)
		want = String(open[i]["id"])
	elif not open.any(func(h: Dictionary) -> bool: return String(h["id"]) == want):
		want = ""
	session.set(&"home_place", want)
	return want


static func basin(session: Object, design: RegionDesign) -> Dictionary:
	var places := {}
	var marks: Dictionary = design.bel.landmarks if design != null and design.bel != null else {}
	for role: String in BASIN:
		if marks.has(BASIN[role]):
			var at: Vector3 = marks[BASIN[role]]
			var p := Vector2(at.x, at.z)
			places[role] = {"type": BASIN[role], "building_id": "", "pos": p, "door": p, "dir": Vector2.ZERO}
	return {"kind": "basin", "settlement_id": int(session.get("active_settlement_id")) if session != null else 0, "id": "", "name": String(ValleyNames.canon()["places"]["belorgard"]),
		"tier": "village", "people": "", "pos": Vector2.ZERO, "radius": 60.0, "places": places, "mouth": mouth(design, Vector2.ZERO)}


static func town(rec: Dictionary, design: RegionDesign) -> Dictionary:
	var c: Vector2 = rec["pos"]
	var by := {}
	for b: Dictionary in rec["buildings"]:
		by[String(b["id"])] = b
	var places := {}
	var shops := TownModel.plan_town(design.seed_val, _asked(rec, design.seed_val))
	for role: String in KINDS:
		for kind: String in KINDS[role]:
			for z: Dictionary in shops:
				if not places.has(role) and String(z["kind"]) == kind and by.has(String(z["building_id"])):
					places[role] = _house(by[String(z["building_id"])])
	if not places.has("inn"):                     # a hamlet: somebody has a bed to let
		for b2: Dictionary in rec["buildings"]:
			if String(b2["role"]) == "inn" and not places.has("inn"):
				places["inn"] = _house(b2)
	for p: Dictionary in rec.get("centre_pieces", []):
		if String(p["type"]) == "notice_board" and not places.has("board"):
			places["board"] = {"type": p["type"], "building_id": "", "pos": p["pos"], "door": p["pos"], "dir": p.get("dir", Vector2.ZERO)}
	var yard: Dictionary = rec.get("yard", {})
	if not yard.is_empty():
		places["yard"] = {"type": yard["type"], "building_id": "", "pos": yard["pos"], "door": yard["pos"], "dir": yard["dir"], "free_m": yard["free_m"]}
	var near := INF
	for w: Dictionary in rec.get("walls", []):     # the gate he comes in by
		if bool(w["gate"]) and String(w["side"]) == "gate" and (w["pos"] as Vector2).distance_to(rec["arrival"]) < near:
			near = (w["pos"] as Vector2).distance_to(rec["arrival"])
			places["gate"] = {"type": w["type"], "building_id": "", "pos": w["pos"], "door": w["pos"], "dir": w["dir"]}
	var sq: Variant = rec.get("square")
	var mid: Vector2 = (sq as Rect2).get_center() if sq is Rect2 and (sq as Rect2).has_area() else c
	places["square"] = {"type": "square", "building_id": "", "pos": mid, "door": mid, "dir": Vector2.ZERO}
	return {"kind": "town", "settlement_id": int(rec["settlement_id"]), "id": String(rec["id"]), "name": String(rec["name"]), "tier": String(rec.get("tier", "hamlet")),
		"people": String(rec["culture"]), "pos": c, "radius": float(rec["radius"]), "places": places, "mouth": mouth(design, c)}


## The dungeon he can begin with: in a country whose dungeons grow harder by the way from home (number 5, SiteDungeonRoster.tell_ways)
## the first on that way, in any other the nearest.
static func mouth(design: RegionDesign, from: Vector2) -> Dictionary:
	var best := {}
	var least := INF
	var deep: Dictionary = DungeonRoster.load_kinds().get("poi_origin", {})
	for s: Dictionary in (design.plan.get("sites", []) if design != null else []):
		if not s.get("pos") is Vector2 or not deep.has(String(s.get("poi", ""))):
			continue
		var m := float(s.get("way_m", (s["pos"] as Vector2).distance_to(from)))
		if m < least:
			least = m
			best = {"site": String(s["id"]), "pos": s["pos"], "way_m": m}
	return best


static func _house(b: Dictionary) -> Dictionary:
	var door: Vector2 = b["door"]
	return {"type": String(b["type"]), "building_id": String(b["id"]), "pos": b["pos"], "door": door, "dir": (door - (b["pos"] as Vector2)).normalized()}


## The town as TownLife.region_towns hands it to its planner.
static func _asked(rec: Dictionary, s: int) -> Dictionary:
	var t := TownSizes.from_record(rec)
	t["own_people"] = true
	var empty: Array = SettlementPeople.vacant_homes(rec)
	t["buildings"] = (t["buildings"] as Array).filter(func(b: Dictionary) -> bool: return not empty.has(String(b["id"])))
	t["people"] = TownSizes.people_of(SettlementPeople.cast(rec, s))
	return t
