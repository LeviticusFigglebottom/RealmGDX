class_name SiteContent
extends RefCounted
## What a planned dungeon offers besides walls and foes, and the floor under it (data/dungeons/content_floor.json):
##   riddles   its puzzles (SitePuzzles), and of how many families
##   hidden    rooms and ways behind a hidden door
##   finds     what he can carry home that is not the boss's hoard
##   ways      doors of the main way he can go round without a secret and without a key (another way to the same end)
##   own       what this place has and no other of its kind (mission.own: SiteOwn)
## The floor holds for every plan of every seed; what a plan lacks is mended in the planner. Pure.

const RULES_REL := "dungeons/content_floor.json"
const SHUT := ["secret", "walled", "oneway"]

static var _rules: Dictionary = {}
static var _lock := Mutex.new()


static func rules() -> Dictionary:
	_lock.lock()
	if _rules.is_empty():
		var v: Variant = DataRoot.load_json(RULES_REL)
		_rules = v if v is Dictionary else {}
	var out := _rules
	_lock.unlock()
	return out


## {riddles, families, hidden, finds, ways, own} of a finished plan.
static func of(plan: Dictionary) -> Dictionary:
	var fam := {}
	var pz: Array = SitePuzzles.generate(plan).puzzles
	for p: Dictionary in pz:
		fam[String(p.family)] = true
	var h := built_in(plan)
	h.merge({riddles = pz.size(), families = fam.size(), own = int(not (plan.mission.get("own", {}) as Dictionary).is_empty())})
	return h


## What the planner itself lays: {hidden, finds, ways}.
static func built_in(plan: Dictionary) -> Dictionary:
	var m: Dictionary = plan.mission
	var finds := 0
	for r: Dictionary in m.get("rewards", []):
		finds += int(not bool(r.get("boss", false)) and String(r.get("room", "")) != "")
	return {hidden = (m.get("secrets", []) as Array).size(), finds = finds, ways = ways(plan), bare = bare_levels(plan)}


## Levels without one ring to walk, in the kinds that should have one on every level (content_floor.json `ring`).
static func bare_levels(plan: Dictionary) -> Array:
	var want: Dictionary = rules().get("ring", {})
	var out: Array = []
	if String(plan.get("preset", "")) != "" or String(plan.size) == "den" or not (want.get("kinds", []) as Array).has(String(plan.kind)):
		return out
	for i in (plan.levels as Array).size():
		var level: Dictionary = plan.levels[i]
		if (level.rooms as Dictionary).size() < int(want.get("rooms", 4)):
			continue
		var ring := false
		for e: Dictionary in level.edges:
			if not SHUT.has(String(e.kind)) and _round(level, String(e.a), String(e.b)):
				ring = true
				break
		if not ring:
			out.append(i)
	return out


## Metres a way round a door may be and still be a choice, not a walk (content_floor.json `ring`).
static func round_m() -> float:
	return float((rules().get("ring", {}) as Dictionary).get("round_m", 80.0))


## The longest of the shortest ways round the doors of a plan, metres from room's middle to room's middle; 0 for kinds the
## ring rule does not speak of.
static func longest_round(plan: Dictionary) -> float:
	var out := 0.0
	if String(plan.get("preset", "")) != "" or String(plan.size) == "den" \
			or not ((rules().get("ring", {}) as Dictionary).get("kinds", []) as Array).has(String(plan.kind)):
		return out
	for level: Dictionary in plan.levels:
		var at := {}
		for id: String in level.rooms:
			var rm: Dictionary = level.rooms[id]
			at[id] = (SiteFurnish._v3(rm.lo) + SiteFurnish._v3(rm.hi)) * 0.5 / 16.0
		var next := {}                   # room -> [[room, metres, edge id]]
		for e: Dictionary in level.edges:
			if SHUT.has(String(e.kind)):
				continue
			var a := String(e.a)
			var b := String(e.b)
			var d := (at[a] as Vector3).distance_to(at[b] as Vector3)
			(next.get_or_add(a, []) as Array).append([b, d, String(e.id)])
			(next.get_or_add(b, []) as Array).append([a, d, String(e.id)])
		for e2: Dictionary in level.edges:
			if not SHUT.has(String(e2.kind)):
				out = maxf(out, _metres(next, String(e2.a), String(e2.b), String(e2.id)))
	return out


## Metres from `a` to `b` not using edge `but`; 0 when there is no such way.
static func _metres(next: Dictionary, a: String, b: String, but: String) -> float:
	var dist := {a: 0.0}
	var done := {}
	while true:
		var c := ""
		var best := INF
		for id: String in dist:
			var d0 := float(dist[id])
			if d0 < best and not done.has(id):
				best = d0
				c = id
		if c == "":
			return 0.0
		if c == b:
			return best
		done[c] = true
		for w: Array in next.get(c, []):
			var o := String(w[0])
			var d := best + float(w[1])
			if String(w[2]) != but and d < float(dist.get(o, INF)):
				dist[o] = d
	return 0.0


## In how many ways the main way can be gone round (by no hidden door, and none that opens from the far side only): on every
## level the rings of rooms that hold two rooms of the main way or more, each counted by its independent loops. A storey one
## only passes through (its stairs share one room) counts the rings about that room.
static func ways(plan: Dictionary) -> int:
	var on := {}
	var per := {}
	for id: String in plan.mission.get("spine", []):
		on[id] = true
		per[SiteMission._lvl(id)] = int(per.get(SiteMission._lvl(id), 0)) + 1
	var n := 0
	for lv: int in per:
		var level: Dictionary = plan.levels[lv]
		var next := {}
		var rung := 0
		for e: Dictionary in level.edges:
			if not SHUT.has(String(e.kind)) and _round(level, String(e.a), String(e.b)):
				(next.get_or_add(String(e.a), []) as Array).append(String(e.b))
				(next.get_or_add(String(e.b), []) as Array).append(String(e.a))
				rung += 1
		var seen := {}
		for from: String in next:
			if seen.has(from) or rung == 0:
				continue
			seen[from] = true
			var q: Array = [from]
			var rooms := 0
			var ends := 0
			var mine := 0
			while not q.is_empty():
				var c: String = q.pop_back()
				rooms += 1
				mine += int(on.has(c))
				for z: String in next[c]:
					ends += 1
					if not seen.has(z):
						seen[z] = true
						q.append(z)
			if mine >= mini(2, int(per[lv])):
				n += (ends >> 1) - rooms + 1
	return n


## Can this edge be gone round?
static func round_about(plan: Dictionary, e: Dictionary) -> bool:
	return _round(plan.levels[SiteMission._lvl(String(e.a))], String(e.a), String(e.b))


static func _round(level: Dictionary, a: String, b: String) -> bool:
	var next := {}
	for e: Dictionary in level.edges:
		var x := String(e.a)
		var y := String(e.b)
		if SHUT.has(String(e.kind)) or (x == a and y == b) or (x == b and y == a):
			continue
		(next.get_or_add(x, []) as Array).append(y)
		(next.get_or_add(y, []) as Array).append(x)
	var seen := {a: true}
	var q: Array = [a]
	while not q.is_empty():
		for z: String in next.get(q.pop_back(), []):
			if z == b:
				return true
			if not seen.has(z):
				seen[z] = true
				q.append(z)
	return false


## What the plan lacks: ["riddles 0 of 1", ...]; empty when it stands on the floor.
static func lacks(plan: Dictionary, have: Dictionary = {}) -> Array[String]:
	var h := have if not have.is_empty() else of(plan)
	var out: Array[String] = []
	var want: Dictionary = (rules().get("floor", {}) as Dictionary).get(String(plan.size), {})
	for k: String in want:
		if h.has(k) and int(h[k]) < int(want[k]):
			out.append("%s %d of %d" % [k, int(h[k]), int(want[k])])
	for i: int in h.get("bare", []):
		out.append("ring on level %d" % i)
	return out
