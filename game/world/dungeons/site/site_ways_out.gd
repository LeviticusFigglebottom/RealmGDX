class_name SiteWaysOut
extends RefCounted
## How one gets out of a place once its lord is down (the lead, 31 December 2026). Every place had the same answer: a rope in the lord's
## room that ends at the way in. In a journey of country number FROM on, a place whose lord is down is left as it asks for:
##   none    from the lord to the way in it is at most ENOUGH_S at a run: he walks, and there is no rope
##   barred  the same, and the short walk goes through a door that only opened from the deep side: he passed its bar on his way in
##   bar     farther than that, in a house somebody built (judge.json `barred`): behind the lord a door with a beam across it and a stair up. In the
##           first hall he passed the same door from without, shut, and saw nothing of what lies behind it
##   quick   farther than that, elsewhere: the kind's own rope or lift, as before (SiteJudge)
## What he walks is measured in metres through the rooms, never counted in rooms. Marks the record `ways_out` (the planner copies it to
## the plan); a place laid out by hand keeps its author's way.
##   choose(rows, country)   which places are asked
##   settle(plan)            after SiteJudge.apply: takes the rope away where nobody needs it
##   back_s(plan, quick)     seconds at a run from the lord's room to the way in, INF when there is no way
##   check(plan)             faults of what is said in mission.way_out

const FROM := 5                          # RegionSwitch: a journey begun with 3 or 4 keeps every rope that hung there
const ENOUGH_S := 30.0
const RUN_MPS := 4.0                     # (RigActor.SPRINT is 5; he turns corners, opens doors and looks where he goes)
const LINK_S := 4.0                      # a stair, a shaft or a ladder between two levels
const S := 0.0625

static var planted_rope := false         # (test: every place has its rope, as before)


static func choose(rows: Array, country: int) -> void:
	if country < FROM or planted_rope:
		return
	for r: Array in rows:
		if not bool((r[0] as Dictionary).get("first", false)):
			(r[0] as Dictionary)["ways_out"] = true


static func settle(plan: Dictionary) -> void:
	if not bool(plan.get("ways_out", false)) or not plan.has("mission"):
		return
	var w := walk_back(plan)
	var mission: Dictionary = plan.mission
	if float(w.s) > ENOUGH_S:
		if String(plan.get("kind", "")) in ((SiteJudge.data().get("barred", {}) as Dictionary).get("kinds", []) as Array) and not (mission.get("way_out", {}) as Dictionary).is_empty():
			for lk: Dictionary in plan.links:
				if bool(lk.get("shortcut", false)):
					lk["kind"] = "barred"
			for m: Dictionary in mission.get("mechanics", []):
				if String(m.get("id", "")) == "m_shortcut":
					m["kind"] = "barred"
			(mission.shortcut as Dictionary)["kind"] = "barred"
			mission.way_out.merge({type = "bar", kind = "barred"}, true)
		return
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	var entry := String(plan.levels[0].entry)
	plan["links"] = (plan.links as Array).filter(func(lk: Dictionary) -> bool: return not bool(lk.get("shortcut", false)))
	mission["mechanics"] = (mission.get("mechanics", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) != "m_shortcut")
	var door: Dictionary = w.door
	mission["shortcut"] = {}
	mission["way_out"] = {type = "none", link = "", kind = "", from_room = boss, to_room = entry}
	if not door.is_empty():
		var shallow := String(door.b) if String(door.get("from", door.a)) == String(door.a) else String(door.a)
		mission["shortcut"] = {kind = "oneway", edge = String(door.id), level = SiteMission._lvl(shallow), from_room = String(door.get("from", door.a)), to_room = shallow}
		mission["way_out"] = {type = "barred", link = "", edge = String(door.id), kind = "oneway", from_room = boss, to_room = entry}


static func back_s(plan: Dictionary, quick := false) -> float:
	return float(walk_back(plan, quick).s)


## {s: seconds at a run, door: the barred door the way goes through that saves him the most ({} none)}.
static func walk_back(plan: Dictionary, quick := false) -> Dictionary:
	var boss := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var entry := String(plan.levels[0].entry)
	var d := _dist(plan, boss, quick)
	if not d.has(entry):
		return {s = INF, door = {}}
	var door := {}
	var x := entry
	while x != boss:
		var step: Dictionary = d[x]
		if String((step.edge as Dictionary).get("kind", "")) == "oneway":
			door = step.edge                 # (the last one on the way from the deep: the one he passed first)
			break
		x = String(step.from)
	return {s = float((d[entry] as Dictionary).s), door = door}


## The way back, room by room from the lord's: [[room, the link taken there ("" when it is a door)], ...].
static func way(plan: Dictionary) -> Array:
	var boss := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var d := _dist(plan, boss, false)
	var out: Array = []
	var x := String(plan.levels[0].entry)
	while d.has(x) and x != boss:
		var step: Dictionary = d[x]
		out.push_front([String(step.from), String((step.edge as Dictionary).id) if (step.edge as Dictionary).has("from_level") else ""])
		x = String(step.from)
	return out


static func _dist(plan: Dictionary, start: String, quick: bool) -> Dictionary:
	var adj := {}
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			if String(e.kind) == "walled":
				continue
			var t := _edge_m(L, e) / RUN_MPS
			var f := String(e.get("from", e.a))
			if String(e.kind) != "oneway" or f == String(e.a):
				(adj.get_or_add(String(e.a), []) as Array).append([String(e.b), t, e])
			if String(e.kind) != "oneway" or f == String(e.b):
				(adj.get_or_add(String(e.b), []) as Array).append([String(e.a), t, e])
	for lk: Dictionary in plan.links:
		if String(lk.from_room) == "" or String(lk.to_room) == "" or (bool(lk.get("shortcut", false)) and not quick):
			continue
		(adj.get_or_add(String(lk.from_room), []) as Array).append([String(lk.to_room), LINK_S, lk])
		if not bool(lk.get("oneway", false)):
			(adj.get_or_add(String(lk.to_room), []) as Array).append([String(lk.from_room), LINK_S, lk])
	var d := {start: {s = 0.0, from = "", edge = {}}}
	var open := {start: 0.0}
	while not open.is_empty():
		var x := ""
		for k: String in open:
			if x == "" or float(open[k]) < float(open[x]):
				x = k
		open.erase(x)
		for a: Array in adj.get(x, []):
			var s: float = float((d[x] as Dictionary).s) + float(a[1])
			if not d.has(a[0]) or s < float((d[a[0]] as Dictionary).s):
				d[a[0]] = {s = s, from = x, edge = a[2]}
				open[a[0]] = s
	return d


## Metres from the middle of one room to the middle of the other, square corners, and the climb.
static func _edge_m(L: Dictionary, e: Dictionary) -> float:
	var a: Dictionary = L.rooms[e.a]
	var b: Dictionary = L.rooms[e.b]
	var ca := Vector3(a.lo + a.hi) * 0.5
	var cb := Vector3(b.lo + b.hi) * 0.5
	return (absf(ca.x - cb.x) + absf(ca.z - cb.z) + absf(float(a.floor_y) - float(b.floor_y))) * S


static func check(plan: Dictionary) -> Array:
	var v: Array = []
	var mission: Dictionary = plan.get("mission", {})
	var wo: Dictionary = mission.get("way_out", {})
	var type := String(wo.get("type", ""))
	var s := back_s(plan)
	if type not in ["none", "barred"]:
		if bool(plan.get("ways_out", false)) and s <= ENOUGH_S:
			v.append("ROPE_FOR_NOTHING:%d s" % roundi(s))
		return v
	if s > ENOUGH_S:
		v.append("LONG_WALK_BACK:%d s" % roundi(s))
	for lk: Dictionary in plan.links:
		if bool(lk.get("shortcut", false)):
			v.append("ROPE_LEFT:%s" % lk.id)
	if type == "barred":
		var sc: Dictionary = mission.get("shortcut", {})
		var sol: Dictionary = SiteDungeonLint.solve(plan, String(plan.levels[0].entry), {}).steps
		if int(sol.get(String(sc.get("from_room", "")), 0)) <= int(sol.get(String(sc.get("to_room", "")), 0)):
			v.append("BAR_NOT_PASSED_FIRST:%s" % sc.get("edge", ""))
	return v
