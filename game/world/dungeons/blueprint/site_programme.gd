class_name SiteProgramme
extends RefCounted
## Gives every room of a site dungeon plan a purpose from its kind's programme (cloud S, docs/cloud/s/BLUEPRINTS.md
## section 3): required purposes first, each in the room of its plan role that best fits its zone; then every other
## room the purpose that scores best on zone, the near / far pairs against its neighbours already given (graph
## distance on the level), the purpose's count range, and the plan's own purpose when the programme has it. A
## room whose kind has no programme keeps the plan's purpose. Deterministic from the plan seed on its own fork key;
## reads the plan and never changes it (the plan digest is untouched).

const K_PROGRAMME := 0x5110
## Plan roles a layout style makes that a kind's purposes may not name (a lattice's nave is a "hall"): the purposes
## of these programme roles may take them, at a lower score.
const ROLE_FALLBACK := {
	"hall": ["room", "set_piece"], "junction": ["side", "room"], "side": ["room", "junction"], "set_piece": ["room", "hall"],
	"key": ["room", "side"], "lever": ["room", "side"], "reward": ["room", "side", "secret"], "secret": ["side", "reward"],
	"stair_up": ["entrance", "junction"], "stair_down": ["junction", "side"], "entrance": ["stair_up", "room"],
	"boss": ["set_piece", "hall"], "room": ["side", "hall"],
}


## 0 when `spec` takes `role`, 1 when it takes a fallback of it, -1 when neither.
static func role_fit(spec: Dictionary, role: String) -> int:
	var rs: Array = spec.get("roles", [])
	if rs.has(role):
		return 0
	for r: Variant in ROLE_FALLBACK.get(role, []):
		if rs.has(r):
			return 1
	return -1


## {room_id: {purpose, zone, use}} for every room of every level. `use` is what the current occupants made of it
## (programme `reuse` by the plan's faction), or the purpose itself.
static func assign(plan: Dictionary, lib: Dictionary) -> Dictionary:
	var out := {}
	var R := SiteRng.new(int(plan.get("seed", 1)), K_PROGRAMME)
	var levels: Array = plan.get("levels", [])
	var counts := {}
	for li in levels.size():
		var L: Dictionary = levels[li]
		var lk := _level_kind(plan, li)
		var prog: Dictionary = (lib.get("programmes", {}) as Dictionary).get(lk, {})
		var rooms: Dictionary = L.get("rooms", {})
		var ids := rooms.keys()
		ids.sort()
		var adj := _adjacency(L)
		var max_depth := 0
		for id: Variant in ids:
			max_depth = maxi(max_depth, int((rooms[id] as Dictionary).get("depth", 0)))
		var zone_of := {}
		for id: Variant in ids:
			zone_of[id] = _zone(rooms[id], li, levels.size(), max_depth)
		if prog.is_empty():
			for id: Variant in ids:
				var pp := String((rooms[id] as Dictionary).get("purpose", ""))
				out[id] = {purpose = pp, zone = zone_of[id], use = pp, kind = lk}
			continue
		var PR: Array = prog.get("rooms", [])
		var given := {}
		var kc: Dictionary = counts.get(lk, {})
		counts[lk] = kc
		# required purposes: once per dungeon (on the level whose zones fit them best: entry on the first level,
		# deep on the last)
		# exact roles first for every required purpose, then fallback roles; a fallback never takes the boss room
		# or the entrance (their own purposes need them)
		for id: Variant in ids:                              # (the great room the place was dealt: SiteDeal)
			if (rooms[id] as Dictionary).has("great_of"):
				given[id] = String((rooms[id] as Dictionary).purpose)
				kc[given[id]] = int(kc.get(given[id], 0)) + 1
		if String(plan.get("preset", "")) != "":             # laid out by hand: every room is what its author made it
			for id: Variant in ids:
				given[id] = String((rooms[id] as Dictionary).get("purpose", ""))
				kc[given[id]] = int(kc.get(given[id], 0)) + 1
		for pass_i in 2:
			for spec: Dictionary in PR:
				if not bool(spec.get("required", false)) or int(kc.get(String(spec.purpose), 0)) >= 1:
					continue
				var zone := String(spec.get("zone", "any"))
				if zone == "entry" and li != 0:
					continue
				if zone == "deep" and li != levels.size() - 1:
					continue
				var best := ""
				var best_s := -1e9
				for id: Variant in ids:
					if given.has(id):
						continue
					var room: Dictionary = rooms[id]
					var rf := role_fit(spec, String(room.get("role", "")))
					if rf < 0 or rf > pass_i or (rf > 0 and String(room.get("role", "")) in ["boss", "entrance"]):
						continue
					var s := _zone_score(zone, String(zone_of[id])) * 2.0 + (1.0 if String(room.get("purpose", "")) == String(spec.purpose) else 0.0) - 3.0 * rf
					if s > best_s:
						best_s = s
						best = String(id)
				if best != "":
					given[best] = String(spec.purpose)
					kc[String(spec.purpose)] = int(kc.get(String(spec.purpose), 0)) + 1
		# every other room, in a seeded order so the same layout does not always fill west to east
		var order := R.fork(li + 1).shuffled(ids)
		for id: Variant in order:
			if given.has(id):
				continue
			var room: Dictionary = rooms[id]
			var role := String(room.get("role", ""))
			var best := ""
			var best_s := -1e9
			var RJ := R.fork(1000 + li).fork(RealmRng.hash_string(String(id)) & 0x7fffffff)
			for spec: Dictionary in PR:
				var rf := role_fit(spec, role)
				if rf < 0:
					continue
				var p := String(spec.purpose)
				var cnt: Array = spec.get("count", [0, 99])
				var have := int(kc.get(p, 0))
				var s := _zone_score(String(spec.get("zone", "any")), String(zone_of[id])) * 2.0
				if have >= int(cnt[1]):
					s -= 6.0
				elif have < int(cnt[0]):
					s += 1.5
				if String(room.get("purpose", "")) == p:
					s += 0.75
				s += _pair_score(prog, p, String(id), given, adj) - 3.0 * rf
				s += RJ.f() * 0.9
				if s > best_s:
					best_s = s
					best = p
			if best == "":
				best = String(room.get("purpose", ""))
			given[id] = best
			kc[best] = int(kc.get(best, 0)) + 1
		var reuse: Dictionary = (prog.get("reuse", {}) as Dictionary).get(String(plan.get("faction", "")), {})
		for id: Variant in ids:
			var p := String(given[id])
			out[id] = {purpose = p, zone = zone_of[id], use = String(reuse.get(p, p)), kind = String((rooms[id] as Dictionary).get("great_of", lk))}
	return out


## The kind whose programme a level follows: a breach level follows the breaching hand's kind.
static func _level_kind(plan: Dictionary, li: int) -> String:
	for e: Variant in plan.get("era_layers", []):
		if e is Dictionary and String((e as Dictionary).get("era", "")) == "breach" and int((e as Dictionary).get("level", -1)) == li:
			var k := String((e as Dictionary).get("kind", ""))
			if k != "":
				return k
	return String(plan.get("kind", ""))


static func _zone(room: Dictionary, li: int, nlev: int, max_depth: int) -> String:
	var role := String(room.get("role", ""))
	var dep := int(room.get("depth", 0))
	if role == "boss":
		return "deep"
	if li == 0 and (dep <= 1 or role == "entrance"):
		return "entry"
	if li == nlev - 1 and max_depth > 0 and float(dep) >= float(max_depth) * 0.6:
		return "deep"
	return "mid"


static func _zone_score(want: String, have: String) -> float:
	if want == "any":
		return 0.5
	if want == have:
		return 1.0
	if (want == "entry" and have == "deep") or (want == "deep" and have == "entry"):
		return -1.5
	return -0.25


static func _adjacency(L: Dictionary) -> Dictionary:
	var adj := {}
	for e_v: Variant in L.get("edges", []):
		var e: Dictionary = e_v
		var a := String(e.get("a", ""))
		var b := String(e.get("b", ""))
		if not adj.has(a):
			adj[a] = []
		if not adj.has(b):
			adj[b] = []
		(adj[a] as Array).append(b)
		(adj[b] as Array).append(a)
	return adj


## Graph distance from `from` to every room within `limit` steps.
static func near_rooms(adj: Dictionary, from: String, limit: int) -> Dictionary:
	var dist := {from: 0}
	var frontier: Array = [from]
	for step in limit:
		var nxt: Array = []
		for r: Variant in frontier:
			for n: Variant in adj.get(r, []):
				if not dist.has(n):
					dist[n] = step + 1
					nxt.append(n)
		frontier = nxt
	return dist


static func _pair_score(prog: Dictionary, p: String, id: String, given: Dictionary, adj: Dictionary) -> float:
	var s := 0.0
	var dist := near_rooms(adj, id, 2)
	for pair: Variant in prog.get("near", []):
		var other := ""
		if String(pair[0]) == p:
			other = String(pair[1])
		elif String(pair[1]) == p:
			other = String(pair[0])
		if other == "":
			continue
		for r: Variant in dist:
			if String(r) != id and String(given.get(r, "")) == other:
				s += 1.2
				break
	for pair: Variant in prog.get("far", []):
		var other := ""
		if String(pair[0]) == p:
			other = String(pair[1])
		elif String(pair[1]) == p:
			other = String(pair[0])
		if other == "":
			continue
		for r: Variant in dist:
			if String(r) != id and String(given.get(r, "")) == other:
				s -= 5.0
				break
	return s


## How often the programme's near pairs sit within 2 steps and its far pairs 3 or more apart, over a plan's
## assignment: {near_ok, near_n, far_ok, far_n}. Pairs count once per level where both purposes appear.
static func pair_report(plan: Dictionary, lib: Dictionary, assigned: Dictionary) -> Dictionary:
	var rep := {near_ok = 0, near_n = 0, far_ok = 0, far_n = 0}
	var levels: Array = plan.get("levels", [])
	for li in levels.size():
		var L: Dictionary = levels[li]
		var prog: Dictionary = (lib.get("programmes", {}) as Dictionary).get(_level_kind(plan, li), {})
		if prog.is_empty():
			continue
		var adj := _adjacency(L)
		var by_p := {}
		for id: Variant in (L.get("rooms", {}) as Dictionary):
			var p := String((assigned.get(id, {}) as Dictionary).get("purpose", ""))
			if not by_p.has(p):
				by_p[p] = []
			(by_p[p] as Array).append(String(id))
		for key: String in ["near", "far"]:
			for pair: Variant in prog.get(key, []):
				var A: Array = by_p.get(String(pair[0]), [])
				var B: Array = by_p.get(String(pair[1]), [])
				if A.is_empty() or B.is_empty():
					continue
				var best := 99
				for a: String in A:
					var dist := near_rooms(adj, a, 3)
					for b: String in B:
						if dist.has(b):
							best = mini(best, int(dist[b]))
				if key == "near":
					rep.near_n += 1
					if best <= 2:
						rep.near_ok += 1
				else:
					rep.far_n += 1
					if best >= 3:
						rep.far_ok += 1
	return rep
