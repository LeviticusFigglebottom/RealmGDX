class_name SitePuzzleSolver
extends RefCounted
## Proves site dungeon puzzles honest (docs/cloud/s/PUZZLES.md). `solve` is a breadth-first search over a puzzle's
## model (SitePuzzleModels) from its state: it returns the shortest logic solution (its length grades the puzzle).
## `check` runs every gate over a dungeon's puzzles: each puzzle has at least one non-skip way that, replayed through
## `SitePuzzles.act` from the start, reaches solved; the skip is always there and costs something; a puzzle on the main
## way keeps a force, skill or magic way; every clue and key lies in a room reached before the puzzle (walking the
## plan's graph and locks the way SiteDungeonLint does, with the puzzle's room shut and the locks it opens held back).
## Pure data.

const DEFAULT_MAX_STATES := 40000
const ALT_VIAS := ["force", "skill", "magic"]


## {ok, length, path [actions], states}: the shortest logic solution from `pz.state.v` (or `from_v`).
static func solve(pz: Dictionary, max_states := DEFAULT_MAX_STATES, from_v: Array = []) -> Dictionary:
	var model := String(pz.model)
	var P: Dictionary = pz.params
	var v0: Array = from_v if not from_v.is_empty() else ((pz.state as Dictionary).v as Array)
	if SitePuzzleModels.goal(model, P, v0):
		return {ok = true, length = 0, path = [], states = 1}
	var k0 := SitePuzzleModels.key(v0)
	var parent := {k0: ["", ""]}
	var q: Array = [v0]
	var head := 0
	while head < q.size():
		var v: Array = q[head]
		head += 1
		var kv := SitePuzzleModels.key(v)
		for a: String in SitePuzzleModels.moves(model, P, v):
			var r := SitePuzzleModels.step(model, P, v, a)
			var nv: Array = r.v
			var nk := SitePuzzleModels.key(nv)
			if parent.has(nk):
				continue
			parent[nk] = [kv, a]
			if SitePuzzleModels.goal(model, P, nv):
				var path: Array = []
				var c := nk
				while c != k0:
					var pr: Array = parent[c]
					path.push_front(pr[1])
					c = String(pr[0])
				return {ok = true, length = path.size(), path = path, states = parent.size()}
			if parent.size() >= max_states:
				return {ok = false, length = -1, path = [], states = parent.size(), capped = true}
			q.append(nv)
	return {ok = false, length = -1, path = [], states = parent.size()}


## Every state a model reaches from `v0` with its distance (generators pick goals from it). Capped.
static func reach_all(model: String, P: Dictionary, v0: Array, max_states := 4000) -> Dictionary:
	var dist := {SitePuzzleModels.key(v0): 0}
	var vals := {SitePuzzleModels.key(v0): v0}
	var q: Array = [v0]
	var head := 0
	while head < q.size() and dist.size() < max_states:
		var v: Array = q[head]
		head += 1
		var d := int(dist[SitePuzzleModels.key(v)])
		for a: String in SitePuzzleModels.moves(model, P, v):
			var nv: Array = SitePuzzleModels.step(model, P, v, a).v
			var nk := SitePuzzleModels.key(nv)
			if dist.has(nk):
				continue
			dist[nk] = d + 1
			vals[nk] = nv
			q.append(nv)
	return {dist = dist, vals = vals}


## grade 1..5 from a solution length and the family's grade_mul and info_bonus (puzzle_rules grade_bands).
static func grade_of(length: int, F: Dictionary, RU: Dictionary) -> int:
	var score := float(length) * float(F.get("grade_mul", 1.0)) + float(F.get("info_bonus", 0.0))
	var g := 1
	for t: Variant in (RU.get("grade_bands", {}) as Dictionary).get("thresholds", [4.0, 7.0, 10.0, 14.0]):
		if score >= float(t):
			g += 1
	return clampi(g, 1, 5)


## Proves one puzzle: {ok, logic (solve result), ways {via: bool}, skip_ok, violations}.
static func prove(pz: Dictionary, max_states := DEFAULT_MAX_STATES) -> Dictionary:
	var v: Array[String] = []
	var pid := String(pz.get("id", "?"))
	var logic := solve(pz, max_states)
	var ways := {}
	for sol: Dictionary in pz.get("solutions", []):
		var ok := replay(pz, sol.steps)
		ways[String(sol.via)] = bool(ways.get(String(sol.via), false)) or ok
		if not ok:
			v.append("SOLUTION_FAILS:%s:%s" % [pid, sol.via])
	var any := false
	for k: String in ways.keys():
		any = any or bool(ways[k])
	if not any:
		v.append("UNSOLVABLE:%s" % pid)
	# force and the skip are for who will not think: whoever thinks must have a way too, at every riddle
	if String(pz.model) != "lock" and not bool(logic.ok) and not bool(logic.get("capped", false)):
		v.append("NO_LOGIC_WAY:%s" % pid)
	# the declared logic solution is the shortest one the search finds
	for sol: Dictionary in pz.get("solutions", []):
		if String(sol.via) in ["logic", "knowledge"] and String(pz.model) != "lock":
			if not bool(logic.ok):
				v.append("LOGIC_UNSOLVABLE:%s" % pid)
			elif int(logic.length) != (sol.steps as Array).size():
				v.append("NOT_SHORTEST:%s" % pid)
	# skip: there, priced, a method without an item, and it opens from the start and from a state part-way
	var sk: Dictionary = pz.get("skip", {})
	var skip_ok := false
	var methods: Dictionary = sk.get("methods", {})
	for m: String in methods.keys():
		var pr: Dictionary = (methods[m] as Dictionary).get("price", {})
		if pr.is_empty() or pr.has("item"):
			continue
		var r1 := SitePuzzles.skip(pz, m)
		var mid := pz
		var first: Array = SitePuzzleModels.moves(String(pz.model), pz.params, (pz.state as Dictionary).v)
		if not first.is_empty():
			mid = SitePuzzles.act(pz, String(first[0])).puzzle
		var r2 := SitePuzzles.skip(mid, m)
		if bool(r1.solved) and bool(r2.solved) and not (r1.price as Dictionary).is_empty():
			skip_ok = true
	if not skip_ok:
		v.append("NO_SKIP:%s" % pid)
	# the main way never hangs on logic alone
	if bool(pz.get("main", false)):
		var alt := false
		for via: String in ALT_VIAS:
			alt = alt or bool(ways.get(via, false))
		if not alt:
			v.append("SPINE_NO_ALT:%s" % pid)
	var g := int(pz.get("grade", 0))
	if g < 1 or g > 5:
		v.append("BAD_GRADE:%s" % pid)
	return {ok = v.is_empty(), logic = logic, ways = ways, skip_ok = skip_ok, violations = v}


## Drives a puzzle by player commands only; true when it ends solved.
static func replay(pz: Dictionary, steps: Array) -> bool:
	var cur := pz
	for a: Variant in steps:
		var r := SitePuzzles.act(cur, String(a))
		cur = r.puzzle
		if bool(r.solved):
			return true
	return bool((cur.state as Dictionary).get("solved", false))


## Every gate over a dungeon's puzzles (`doc` as SitePuzzles.generate returns it). {ok, violations, proved}.
static func check(plan: Dictionary, doc: Dictionary, max_states := DEFAULT_MAX_STATES) -> Dictionary:
	var v: Array[String] = []
	var rooms := {}
	for L: Dictionary in plan.get("levels", []):
		for id: String in (L.rooms as Dictionary).keys():
			rooms[id] = L.rooms[id]
	var spine: Array = (plan.get("mission", {}) as Dictionary).get("spine", [])
	var boss := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	var entrance := String(plan.levels[0].entry) if not (plan.get("levels", []) as Array).is_empty() else ""
	var used := {}
	var proved := 0
	var ways := {}                       # riddle id -> its shortest way by thought (`solve`), so nobody searches for it again
	for pz: Dictionary in doc.get("puzzles", []):
		var pid := String(pz.id)
		var rid := String(pz.room)
		if not rooms.has(rid):
			v.append("NO_ROOM:%s" % pid)
			continue
		if used.has(rid):
			v.append("TWO_IN_ROOM:%s" % rid)
		used[rid] = true
		if rid == boss or rid == entrance:
			v.append("BAD_ROOM:%s" % pid)
		if spine.has(rid) and not bool(pz.get("main", false)):
			v.append("SPINE_NOT_MAIN:%s" % pid)
		var pr := prove(pz, max_states)
		v.append_array(pr.violations)
		ways[pid] = pr.logic
		if bool(pr.ok):
			proved += 1
		var before := before_rooms(plan, rid)
		for c: Dictionary in pz.get("clues", []):
			var cr := String(c.get("room", ""))
			if cr != rid and not before.has(cr):
				v.append("CLUE_BEHIND_PUZZLE:%s:%s" % [pid, cr])
		var kr := String((pz.params as Dictionary).get("key_room", ""))
		if kr != "" and not before.has(kr):
			v.append("KEY_BEHIND_PUZZLE:%s:%s" % [pid, kr])
	return {ok = v.is_empty(), violations = v, proved = proved, ways = ways}


## The rooms a player reaches before solving the puzzle in `room`: SiteDungeonLint.solve's walk with that room shut
## (no edge or link through it) and every lock whose key or lever lies in it held back; secret rooms left out.
static func before_rooms(plan: Dictionary, room: String) -> Dictionary:
	var entrance := String(plan.levels[0].entry)
	if entrance == room:
		return {}
	var key_of := {}
	for lock: Dictionary in (plan.mission as Dictionary).get("locks", []):
		if String(lock.key_room) != room:
			key_of[String(lock.id)] = String(lock.key_room)
	var edges: Array = []
	for L: Dictionary in plan.levels:
		edges.append_array(L.edges)
	var reached := {entrance: true}
	var changed := true
	while changed:
		changed = false
		var held := {}
		for lid: String in key_of.keys():
			if reached.has(key_of[lid]):
				held[lid] = true
		for e: Dictionary in edges:
			if String(e.a) == room or String(e.b) == room:
				continue
			var lock := String(e.get("lock", ""))
			if lock != "" and not held.has(lock):
				continue
			var kind := String(e.kind)
			if kind == "oneway":
				var from := String(e.get("from", e.a))
				var to := String(e.b) if from == String(e.a) else String(e.a)
				if reached.has(from) and not reached.has(to):
					reached[to] = true
					changed = true
				continue
			if not (kind in SiteDungeonLint.PASSABLE) or kind == "secret":
				continue
			for pair: Array in [[e.a, e.b], [e.b, e.a]]:
				if reached.has(pair[0]) and not reached.has(pair[1]):
					reached[pair[1]] = true
					changed = true
		for k: Dictionary in plan.links:
			if String(k.from_room) == "" or String(k.to_room) == "" or String(k.from_room) == room or String(k.to_room) == room:
				continue
			var pairs: Array = [[k.from_room, k.to_room]]
			if not bool(k.get("oneway", false)):
				pairs.append([k.to_room, k.from_room])
			for pair: Array in pairs:
				if reached.has(pair[0]) and not reached.has(pair[1]):
					reached[pair[1]] = true
					changed = true
	return reached
