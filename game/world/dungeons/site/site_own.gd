class_name SiteOwn
extends RefCounted
## The one thing a dungeon has and no other of its kind in the same land: `mission.own` {id, room, level}, dealt from the
## theme's list for the kind (dungeons/own.json `kinds.<kind>`: rows {id, at, ..}; what stands there and what it does is the
## row's own, read by whoever builds it). A plan by itself draws one by its seed (SiteDungeonPlanner); a land deals them out in
## the order of its sites, so that two of a kind have two different ones while the list lasts (SiteDungeonRoster). Pure.

const TABLE := "dungeons/own.json"


static func rows(kind: String) -> Array:
	return (ThemeData.table(TABLE).get("kinds", {}) as Dictionary).get(kind, [])


static func row(plan: Dictionary) -> Dictionary:
	var id := String((plan.mission.get("own", {}) as Dictionary).get("id", ""))
	for r: Dictionary in rows(String(plan.kind)):
		if String(r.id) == id:
			return r
	return {}


## The `nth` of the kind's things in the order `key` shuffles them to; nothing when the theme has none or the plan no room for it.
static func give(plan: Dictionary, key: int, nth := 0) -> void:
	var list := rows(String(plan.kind)).duplicate()
	if list.is_empty() or (plan.get("levels", []) as Array).is_empty() or String(plan.get("preset", "")) != "":
		return
	var by := {}
	for r: Dictionary in list:
		by[String(r.id)] = RealmRng.hash_string("%s|%d" % [String(r.id), key])
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(by[a.id]) < int(by[b.id]) or (int(by[a.id]) == int(by[b.id]) and String(a.id) < String(b.id)))
	for i in list.size():
		var r2: Dictionary = list[posmod(nth + i, list.size())]
		var rid := _room(plan, String(r2.get("at", "any")))
		if rid != "" and SiteOwnThings.fits(plan, rid, r2):      # cloud DB: what it does has something there to be done to
			plan.mission["own"] = {id = String(r2.id), room = rid, level = SiteMission._lvl(rid)}
			return


## Where it stands. Never in the room of the moment: that one has its own hour.
static func _room(plan: Dictionary, at: String) -> String:
	var m: Dictionary = plan.mission
	var boss := String((m.get("boss", {}) as Dictionary).get("room", ""))
	var mo := String((m.get("moment", {}) as Dictionary).get("room", ""))
	if at == "boss":
		return boss
	if at == "entrance":
		return String((plan.levels[0] as Dictionary).entry)
	for sp: Dictionary in m.get("set_pieces", []):
		if String(sp.room) != mo:
			return String(sp.room)
	if at == "set_piece":
		return ""
	var best := ""
	var most := 0
	for id: String in SiteMission._room_ids(plan):
		var r := SiteMission.room(plan, id)
		if id != mo and id != boss and String(r.role) in ["room", "side", "hall", "junction", "reward"] and SiteMission._area(r) > most:
			most = SiteMission._area(r)
			best = id
	return best


## Deals to a new plan of a land what none of its kind has yet. `dealt` (the land's): kind -> [the key of its order, how many].
static func deal(plan: Dictionary, dealt: Dictionary) -> void:
	if (plan.get("levels", []) as Array).is_empty() or String(plan.get("preset", "")) != "":
		return
	var d: Array = dealt.get(String(plan.kind), [int(plan.seed), 0])
	if int(d[1]) > 0:
		give(plan, int(d[0]), int(d[1]))
		plan.digest = SiteDungeonPlanner.digest(plan)
	dealt[String(plan.kind)] = [d[0], int(d[1]) + 1]
