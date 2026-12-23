class_name SiteDungeonLint
extends RefCounted
## Graph and geometry gates of a site dungeon plan (PLAN_FORMAT "Invariants"): solvable from the entrance with keys
## found before their locks (no softlock), every room reached, the boss only behind every spine lock, secret rooms
## only through their hidden door, the shortcut from deep to shallow, rooms and corridors inside their level volume
## and clear of each other, stairs at rise 4 per going 6, counts by tier. Pure data.

const PASSABLE := ["open", "door", "bridge", "crawl", "collapse", "flooded", "secret", "lever_gate"]

## A den's count is that of its way; the find and the way round lie in side rooms beside it, two at the most (INBOX_DB 2026-12-23, content).
const DEN_SIDE := 2



static func lint(plan: Dictionary, RU: Dictionary = {}) -> Dictionary:
	var v: Array[String] = []
	if (plan.get("levels", []) as Array).is_empty():
		return {ok = false, violations = ["NO_LEVELS"]}
	var entrance := String(plan.levels[0].entry)
	var boss := String(plan.mission.get("boss", {}).get("room", ""))
	var all_ids: Array = []
	for L: Dictionary in plan.levels:
		all_ids.append_array((L.rooms as Dictionary).keys())
	if boss == "":
		v.append("NO_BOSS")
	# 1. solvable, every room reached
	var full := solve(plan, entrance, {})
	for id: String in all_ids:
		if not (full.reached as Dictionary).has(id):
			v.append("UNREACHED:%s" % id)
	# 2. no key behind its own lock; the boss only behind every spine lock
	var spine: Array = plan.mission.get("spine", [])
	for lock: Dictionary in plan.mission.get("locks", []):
		var withheld := solve(plan, entrance, {String(lock.id): true})
		if not (withheld.reached as Dictionary).has(String(lock.key_room)):
			v.append("KEY_BEHIND_OWN_LOCK:%s" % lock.id)
		var e := _edge(plan, String(lock.edge))
		if spine.has(String(e.get("a", ""))) and spine.has(String(e.get("b", ""))):
			if (withheld.reached as Dictionary).has(boss):
				v.append("BOSS_SKIPS_LOCK:%s" % lock.id)
		if String(lock.key_room) == "":
			v.append("LOCK_WITHOUT_KEY:%s" % lock.id)
		elif not e.is_empty():                       # no way round it, but one that asks for something else: a hidden door found
			var round_it: Dictionary = solve(plan, entrance, {String(lock.id): true}, "", false).reached
			if round_it.has(String(e.a)) and round_it.has(String(e.b)):
				v.append("LOCK_GONE_ROUND:%s" % lock.id)
	# 3. secret rooms only through their secret edge
	for s: Dictionary in plan.mission.get("secrets", []):
		var rid := String(s.room)
		if rid == "":
			continue
		var no_secret := solve(plan, entrance, {}, String(s.edge))
		if (no_secret.reached as Dictionary).has(rid):
			v.append("SECRET_ROOM_OPEN:%s" % rid)
	# 4. shortcut from deep to shallow
	var sc: Dictionary = plan.mission.get("shortcut", {})
	if sc.is_empty():
		v.append("NO_SHORTCUT")
	else:
		var d: Dictionary = full.steps
		if int(d.get(String(sc.from_room), 0)) <= int(d.get(String(sc.to_room), 0)):
			v.append("SHORTCUT_NOT_DEEP:%s>%s" % [sc.from_room, sc.to_room])
	# 5. geometry per level
	var geo: Dictionary = RU.get("geometry", {})
	var rock := int(geo.get("min_rock", 10)) / 2
	for L: Dictionary in plan.levels:
		var size: Vector3i = L.size
		var ids: Array = (L.rooms as Dictionary).keys()
		ids.sort()
		for i in ids.size():
			var a: Dictionary = L.rooms[ids[i]]
			var lo: Vector3i = a.lo
			var hi: Vector3i = a.hi
			if lo.x < rock or lo.z < rock or hi.x > size.x - rock or hi.z > size.z - rock or lo.y < 8 or hi.y > size.y - 4:
				v.append("ROOM_OUT_OF_BOUNDS:%s" % a.id)
			for j in range(i + 1, ids.size()):
				var b: Dictionary = L.rooms[ids[j]]
				if _overlap(lo, hi, b.lo, b.hi, rock):
					v.append("ROOMS_OVERLAP:%s:%s" % [a.id, b.id])
		for e: Dictionary in L.edges:
			var pts: Array = e.path
			if pts.size() < 2:
				v.append("EDGE_NO_PATH:%s" % e.id)
				continue
			for k in range(1, pts.size()):
				var p0: Vector3i = pts[k - 1]
				var p1: Vector3i = pts[k]
				if p0.x != p1.x and p0.z != p1.z:
					v.append("EDGE_DIAGONAL:%s" % e.id)
				if p0.y != p1.y:
					var run := absi(p1.x - p0.x) + absi(p1.z - p0.z)
					if run * 4 < absi(p1.y - p0.y) * 6:
						v.append("STAIR_TOO_STEEP:%s" % e.id)
				# the corridor box must not cut through any room but its own two
				var half := int(e.w) / 2
				var blo := Vector3i(mini(p0.x, p1.x) - half, mini(p0.y, p1.y), mini(p0.z, p1.z) - half)
				var bhi := Vector3i(maxi(p0.x, p1.x) + half, maxi(p0.y, p1.y) + int(e.h), maxi(p0.z, p1.z) + half)
				if p0.x == p1.x:
					blo.z = mini(p0.z, p1.z)
					bhi.z = maxi(p0.z, p1.z)
				else:
					blo.x = mini(p0.x, p1.x)
					bhi.x = maxi(p0.x, p1.x)
				if blo.x < 2 or blo.z < 2 or bhi.x > size.x - 2 or bhi.z > size.z - 2:
					v.append("EDGE_OUT_OF_BOUNDS:%s" % e.id)
				for rid: String in ids:
					if rid == String(e.a) or rid == String(e.b):
						continue
					var r: Dictionary = L.rooms[rid]
					if _overlap(blo, bhi, r.lo, r.hi, 2):
						v.append("EDGE_CUTS_ROOM:%s:%s" % [e.id, rid])
			if int(e.w) < (DungeonSpace.CRAWL_W if String(e.kind) == "crawl" or int(e.w) == DungeonSpace.CRAWL_W else (DungeonSpace.MAIN_W if bool(e.get("main", false)) else DungeonSpace.SIDE_W)) or int(e.h) < 32:
				v.append("EDGE_TOO_SMALL:%s:%dx%d" % [e.id, int(e.w), int(e.h)])
		# corridors of different edges keep (w_a + w_b) / 2 + min_rock apart but where both end at one room's wall
		var rects := {}
		for rid: String in ids:
			var r: Dictionary = L.rooms[rid]
			rects[rid] = Rect2i((r.lo as Vector3i).x, (r.lo as Vector3i).z, (r.hi as Vector3i).x - (r.lo as Vector3i).x, (r.hi as Vector3i).z - (r.lo as Vector3i).z)
		var es: Array = L.edges
		for i in es.size():
			var e1: Dictionary = es[i]
			for j in range(i + 1, es.size()):
				var e2: Dictionary = es[j]
				if SiteLayouts.corridors_clash(e1.path, int(e1.w), String(e1.a), String(e1.b), e2.path, int(e2.w), String(e2.a), String(e2.b), rects, int(geo.get("min_rock", 10))):
					v.append("CORRIDORS_TOO_CLOSE:%s:%s" % [e1.id, e2.id])
	# 6. counts by tier
	var tiers: Dictionary = RU.get("tiers", {})
	var tr: Dictionary = tiers.get(str(int(plan.tier)), {})
	if String(plan.get("size", "")) == SiteSize.DEN:
		tr = SiteSize.rules(RU, SiteSize.DEN, int(plan.tier))     # cloud DB: a den's own counts
	if not tr.is_empty():
		var nrooms := all_ids.size()
		var scale := 1.0
		var want_lo := int(tr.rooms[0])
		if nrooms < mini(5, want_lo):
			v.append("TOO_FEW_ROOMS:%d" % nrooms)
		if String(plan.get("size", "")) == SiteSize.DEN and (nrooms > (SitePreset.DEN_ROOMS if String(plan.get("preset", "")) != "" else int(tr.rooms[1]) + DEN_SIDE) or (plan.levels as Array).size() != 1):
			v.append("DEN_TOO_BIG:%d rooms, %d levels" % [nrooms, (plan.levels as Array).size()])
	return {ok = v.is_empty(), violations = v, reached = (full.reached as Dictionary).size(), rooms = all_ids.size()}


## Walks the plan as a player would: open passable edges, pick up every key in a reached room, open its lock, take
## links (one-way links and one-way doors only from their `from` side). `withheld` locks never open; `closed_edge`
## is treated as rock; not `hidden`: he finds no hidden door. Returns {reached {id: true}, steps {id: n}}.
static func solve(plan: Dictionary, entrance: String, withheld: Dictionary, closed_edge := "", hidden := true) -> Dictionary:
	var key_of := {}
	for lock: Dictionary in plan.mission.get("locks", []):
		key_of[String(lock.id)] = String(lock.key_room)
	var edges: Array = []
	for L: Dictionary in plan.levels:
		edges.append_array(L.edges)
	var reached := {entrance: true}
	var steps := {entrance: 0}
	var changed := true
	while changed:
		changed = false
		var held := {}
		for lid: String in key_of.keys():
			if not withheld.has(lid) and reached.has(key_of[lid]):
				held[lid] = true
		for e: Dictionary in edges:
			if String(e.id) == closed_edge:
				continue
			var kind := String(e.kind)
			var lock := String(e.lock)
			if lock != "" and not held.has(lock):
				continue
			if kind == "oneway":
				var from := String(e.get("from", e.a))
				var to := String(e.b) if from == String(e.a) else String(e.a)
				if reached.has(from) and not reached.has(to):
					reached[to] = true
					steps[to] = int(steps[from]) + 1
					changed = true
				continue
			if not (kind in PASSABLE) or kind == "secret" and not hidden:
				continue
			for pair: Array in [[e.a, e.b], [e.b, e.a]]:
				if reached.has(pair[0]) and not reached.has(pair[1]):
					reached[pair[1]] = true
					steps[pair[1]] = int(steps[pair[0]]) + 1
					changed = true
		for k: Dictionary in plan.links:
			if String(k.from_room) == "" or String(k.to_room) == "":
				continue
			var pairs: Array = [[k.from_room, k.to_room]]
			if not bool(k.get("oneway", false)):
				pairs.append([k.to_room, k.from_room])
			for pair: Array in pairs:
				if reached.has(pair[0]) and not reached.has(pair[1]):
					reached[pair[1]] = true
					steps[pair[1]] = int(steps[pair[0]]) + 1
					changed = true
	return {reached = reached, steps = steps}


static func _edge(plan: Dictionary, eid: String) -> Dictionary:
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			if String(e.id) == eid:
				return e
	return {}


static func _overlap(a_lo: Vector3i, a_hi: Vector3i, b_lo: Vector3i, b_hi: Vector3i, pad: int) -> bool:
	return a_lo.x < b_hi.x + pad and b_lo.x < a_hi.x + pad and a_lo.z < b_hi.z + pad and b_lo.z < a_hi.z + pad \
		and a_lo.y < b_hi.y and b_lo.y < a_hi.y
